///|
priv struct LevelIndex {
  stops : Array[Int32]
  codes : Array[Int32]
  table : Array[Double]
}

///|
fn parse_level_runs(
  bytes : Bytes,
  field : Field,
  count : Int32,
) -> LevelIndex raise GribError {
  let def = level_definition(
    bytes,
    field.representation.offset,
    field.representation.length,
    field.data.length - 5,
  )
  let runs : LevelIndex = { stops: [], codes: [], table: def.table, }
  let reader : LevelReader = {
    source: None,
    bytes,
    base: 0,
    start: field.data.offset + 5,
    length: field.data.length - 5,
    chunk: 0,
    reads: 0,
    loaded: 0L,
  }
  visit_levels(def, reader, count, count, (stop, level) => {
    if runs.codes.length() == 10000000 {
      raise Unsupported(reader.start, "level run index exceeds resource limit")
    }
    runs.stops.push(stop)
    runs.codes.push(level)
  })
  runs
}

///|
priv struct LevelDefinition {
  width : Int32
  maximum : Int32
  radix : Int64
  table : Array[Double]
}

///|
fn level_definition(
  bytes : Bytes,
  at : Int32,
  length : Int32,
  available : Int32,
) -> LevelDefinition raise GribError {
  if length < 17 {
    raise Invalid(at, "truncated level packing definition")
  }
  let width = byte_at(bytes, at + 11)
  let maximum = u16(bytes, at + 12)
  let levels = u16(bytes, at + 14)
  if maximum > levels || length != 17 + 2 * levels {
    raise Invalid(at, "invalid representative level table")
  }
  if maximum == 0 && available == 0 {
    return { width: 0, maximum, radix: 0L, table: [], }
  }
  if width == 0 || width > 32 {
    raise Unsupported(at + 11, "level packing width must be 1 through 32 bits")
  }
  let radix = (1L << width) - 1L - maximum.to_int64()
  if radix <= 0L {
    raise Invalid(at + 12, "maximum level leaves no repetition codes")
  }
  let scale = pow_int(10.0, -signed_magnitude(bytes, at + 16, 1))
  {
    width,
    maximum,
    radix,
    table: Array::makei(maximum, i => {
      u16(bytes, at + 17 + 2 * i).to_double() * scale
    }),
  }
}

///|
priv struct LevelReader {
  source : ByteSource?
  mut bytes : Bytes
  mut base : Int32
  start : Int32
  length : Int32
  chunk : Int32
  mut reads : Int32
  mut loaded : Int64
}

///|
/// A code may cross a byte or a chunk boundary. Restart at its first byte
/// and count the overlapping bytes in the actual I/O metrics.
fn LevelReader::code(
  self : LevelReader,
  bit : Int64,
  width : Int32,
) -> UInt64 raise GribError {
  guard self.source is Some(src) else {
    return bits_at(self.bytes, self.start, bit, width)
  }
  let first = (bit / 8L).to_int()
  let stop = ((bit + width.to_int64() + 7L) / 8L).to_int()
  if first < self.base || stop - self.base > self.bytes.length() {
    let n = self.chunk.min(self.length - first)
    self.bytes = src.read_exact(self.start + first, n)
    self.base = first
    self.loaded += n.to_int64()
    self.reads += 1
  }
  bits_at(self.bytes, 0, bit - self.base.to_int64() * 8L, width)
}

///|
fn visit_levels(
  def : LevelDefinition,
  reader : LevelReader,
  count : Int32,
  needed : Int32,
  emit : (Int32, Int32) -> Unit raise GribError,
) -> Unit raise GribError {
  let start = reader.start
  let available = reader.length.to_int64() * 8L
  let width = def.width
  let maximum = def.maximum
  let radix = def.radix
  if width == 0 {
    emit(count, 0)
    return
  }
  let mut bit = 0L
  let mut end = 0
  let step = width.to_int64()
  while end < count {
    if available - bit < step {
      raise Invalid(start, "level runs do not reach declared point count")
    }
    let level = reader.code(bit, width).to_int()
    if level < 0 || level > maximum {
      raise Invalid(start, "level run must start with a level code")
    }
    bit += step
    let mut length = 1L
    let remaining = (count - end).to_int64()
    let mut factor = 1L
    while available - bit >= step {
      let code = reader.code(bit, width).reinterpret_as_int64()
      if code <= maximum.to_int64() {
        break
      }
      let digit = code - maximum.to_int64() - 1L
      if digit > (remaining - length) / factor {
        raise Invalid(start, "level run exceeds declared point count")
      }
      length += digit * factor
      factor = if factor > remaining / radix {
        remaining + 1L
      } else {
        factor * radix
      }
      bit += step
    }
    end += length.to_int()
    emit(end, level)
    if end >= needed && end < count {
      return
    }
  }
  let padding = available - bit
  if padding > 7L || (padding > 0L && reader.code(bit, padding.to_int()) != 0UL) {
    raise Invalid(start, "unexpected data after final level run")
  }
}

///|
fn level_run_value(runs : LevelIndex, index : Int32) -> Double? {
  let mut low = 0
  let mut high = runs.stops.length()
  while low < high {
    let middle = low + (high - low) / 2
    if runs.stops[middle] <= index {
      low = middle + 1
    } else {
      high = middle
    }
  }
  let code = runs.codes[low]
  if code == 0 {
    None
  } else {
    Some(runs.table[code - 1])
  }
}

///|
/// Encode an eight-bit GRIB2 template 5.200 field. Level indexes start at
/// one, None denotes missing, and representatives are scaled by 10^-scale.
pub fn encode_level_runs(
  grid : RegularGridSpec,
  product : ProductSpec,
  scale : Int32,
  representatives : Array[UInt32],
  values : Array[Int32?],
) -> Bytes raise GribError {
  encode_level_runs_bits(grid, product, scale, representatives, values, 8)
}

///|
/// Pack level indexes and base-radix repetition digits MSB first.
pub fn encode_level_runs_bits(
  grid : RegularGridSpec,
  product : ProductSpec,
  scale : Int32,
  representatives : Array[UInt32],
  values : Array[Int32?],
  width : Int32,
) -> Bytes raise GribError {
  if width < 1 || width > 32 {
    raise Invalid(0, "invalid level bit width")
  }
  validate_grid_spec(grid, values.length())
  validate_product(product)
  if scale < -127 ||
    scale > 127 ||
    representatives.is_empty() ||
    representatives.length() > 65535 {
    raise Invalid(
      0, "5.200 encoding requires 1 through 65535 levels and a scale of -127 through 127",
    )
  }
  for i, representative in representatives {
    if representative > 65535U {
      raise Invalid(i, "representative level exceeds 16 bits")
    }
  }
  let mut maximum = 0
  for i, candidate in values {
    if candidate is Some(level) {
      if level < 1 || level > representatives.length() {
        raise Invalid(i, "unknown representative level index")
      }
      if level > maximum {
        maximum = level
      }
    }
  }
  let data : BinaryWriter = { bytes: [], }
  let bits : BitWriter = { target: data, pending: 0UL, bits: 0, }
  if maximum > 0 {
    let base = (1L << width) - 1L - maximum.to_int64()
    if base <= 0L {
      raise Invalid(0, "insufficient bits for representative levels")
    }
    let mut start = 0
    while start < values.length() {
      let value = values[start]
      let mut end = start + 1
      while end < values.length() && values[end] == value {
        end += 1
      }
      let code = value.unwrap_or(0).to_uint64()
      bits.append(code, width)
      let mut repeats = (end - start - 1).to_int64()
      while repeats > 0L {
        if base == 1L {
          // The only digit would be zero. Emit literal levels instead.
          bits.append(code, width)
          repeats -= 1L
          continue
        }
        bits.append(
          (maximum.to_int64() + 1L + repeats % base).reinterpret_as_uint64(),
          width,
        )
        repeats = repeats / base
      }
      start = end
    }
  }
  bits.finish()
  let bitmap : Presence = {
    points: values.length(),
    present: values.length(),
    mask: [],
  }
  let definition_size = 17 + 2 * representatives.length()
  let data_size = 5 + data.bytes.length()
  let writer = message_writer(grid, product, bitmap, definition_size, data_size)
  writer.section(5, definition_size)
  writer.integer(bitmap.present.to_uint64(), 4)
  writer.integer(200UL, 2)
  writer.octet(width)
  writer.integer(maximum.to_uint64(), 2)
  writer.integer(representatives.length().to_uint64(), 2)
  writer.integer(signed_code(scale, 1), 1)
  for representative in representatives {
    writer.integer(representative.to_uint64(), 2)
  }
  writer.presence(bitmap)
  writer.section(7, data_size)
  writer.literal(Bytes::from_array(data.bytes[:]))
  writer.literal(b"7777")
  Bytes::from_array(writer.bytes[:])
}
