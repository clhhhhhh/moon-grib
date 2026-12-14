///|
priv struct CcsdsBits {
  bytes : Bytes
  start : Int32
  limit : Int64
  mut position : Int64
}

///|
fn CcsdsBits::read(self : CcsdsBits, width : Int32) -> UInt64 raise GribError {
  if self.position + width.to_int64() > self.limit {
    raise Invalid(self.start, "truncated CCSDS codeword")
  }
  let value = bits_at(self.bytes, self.start, self.position, width)
  self.position += width.to_int64()
  value
}

///|
fn CcsdsBits::unary(
  self : CcsdsBits,
  maximum : UInt64,
) -> UInt64 raise GribError {
  let mut zeros = 0UL
  while self.read(1) == 0UL {
    zeros += 1UL
    if zeros > maximum {
      raise Invalid(self.start, "CCSDS unary code exceeds its range")
    }
  }
  zeros
}

///|
fn ccsds_identifier_width(width : Int32, restricted : Bool) -> Int32 {
  if width > 16 {
    5
  } else if width > 8 {
    4
  } else if !restricted || width > 4 {
    3
  } else if width > 2 {
    2
  } else {
    1
  }
}

///|
fn ccsds_pair(code : UInt64) -> (UInt64, UInt64) {
  // Invert the triangular number in the second-extension pairing function.
  let sum = (((8.0 * code.to_double() + 1.0).sqrt() - 1.0) / 2.0).to_int64()
  let rank = sum.reinterpret_as_uint64()
  let second = code - rank * (rank + 1UL) / 2UL
  (rank - second, second)
}

///|
fn ccsds_unmap(previous : UInt64, code : UInt64, maximum : UInt64) -> UInt64 {
  let high = maximum - previous
  let room = previous.min(high)
  if code <= room * 2UL {
    if (code & 1UL) == 0UL {
      previous + (code >> 1)
    } else {
      previous - ((code + 1UL) >> 1)
    }
  } else if previous <= high {
    code
  } else {
    maximum - code
  }
}

///|
fn parse_ccsds(
  bytes : Bytes,
  field : Field,
  packing : Packing,
) -> FixedArray[UInt32]? raise GribError {
  let at = field.representation.offset
  let start = field.data.offset + 5
  let length = field.data.length - 5
  if field.representation.length != 25 {
    raise Invalid(at, "invalid CCSDS packing definition length")
  }
  if packing.width == 0 {
    if length != 0 {
      raise Invalid(start, "unexpected payload for constant CCSDS field")
    }
    return None
  }
  let flags = byte_at(bytes, at + 21)
  if (flags & 193) != 0 {
    raise Unsupported(
      at + 21,
      "CCSDS signed samples or nonstandard flags are unsupported",
    )
  }
  let size = byte_at(bytes, at + 22)
  let interval = u16(bytes, at + 23)
  if (size != 8 && size != 16 && size != 32 && size != 64) ||
    interval == 0 ||
    interval > 4096 ||
    ((flags & 16) != 0 && packing.width > 4) {
    raise Invalid(at + 21, "invalid CCSDS block parameters")
  }
  if packing.count > 10000000 {
    raise Unsupported(
      at + 5,
      "CCSDS decoder is limited to ten million packed values",
    )
  }
  let preprocessed = (flags & 8) != 0
  // The storage-endianness flags do not affect integer samples read directly from the bitstream.
  let id_width = ccsds_identifier_width(packing.width, (flags & 16) != 0)
  let raw_id = (1UL << id_width) - 1UL
  let maximum = (1UL << packing.width) - 1UL
  let reader : CcsdsBits = {
    bytes,
    start,
    limit: length.to_int64() * 8L,
    position: 0L,
  }
  let values = FixedArray::make(packing.count, 0U)
  let mapped = FixedArray::make(size, 0UL)
  let mut written = 0
  let mut blocks = 0
  let mut previous = 0UL
  while written < packing.count {
    let within = blocks % interval
    if blocks > 0 && within == 0 && (flags & 32) != 0 {
      let padding = ((8L - reader.position % 8L) % 8L).to_int()
      if padding != 0 {
        ignore(reader.read(padding))
      }
    }
    let reference = preprocessed && within == 0
    let skip = if reference { 1 } else { 0 }
    let id = reader.read(id_width)
    let mut run = 1
    if id == raw_id {
      for i in 0..<size {
        mapped[i] = reader.read(packing.width)
      }
    } else if id == 0UL {
      let second_extension = reader.read(1) == 1UL
      if reference {
        mapped[0] = reader.read(packing.width)
      }
      if second_extension {
        for pair in 0..<(size / 2) {
          let (first, second) = ccsds_pair(
            reader.unary(reader.limit.reinterpret_as_uint64()),
          )
          if first > maximum ||
            second > maximum ||
            (reference && pair == 0 && first != 0UL) {
            raise Invalid(start, "invalid CCSDS second-extension samples")
          }
          if !reference || pair != 0 {
            mapped[2 * pair] = first
          }
          mapped[2 * pair + 1] = second
        }
      } else {
        let zeros = reader.unary(interval.to_uint64())
        let segment = (interval - within).min(64 - within % 64)
        run = if zeros == 4UL {
          segment
        } else if zeros < 4UL {
          zeros.to_int() + 1
        } else {
          zeros.to_int()
        }
        if run > interval - within ||
          (run - 1) * size >= packing.count - written {
          raise Invalid(start, "CCSDS zero run exceeds remaining blocks")
        }
        for i in skip..<size {
          mapped[i] = 0UL
        }
      }
    } else {
      if reference {
        mapped[0] = reader.read(packing.width)
      }
      let split = id.to_int() - 1
      if split >= packing.width {
        raise Invalid(start, "CCSDS split exceeds sample width")
      }
      for i in skip..<size {
        mapped[i] = reader.unary(maximum >> split) << split
      }
      if split != 0 {
        for i in skip..<size {
          mapped[i] = mapped[i] | reader.read(split)
        }
      }
    }
    let first_block = size.min(packing.count - written)
    for i in 0..<first_block {
      previous = if preprocessed && !(reference && i == 0) {
        ccsds_unmap(previous, mapped[i], maximum)
      } else {
        mapped[i]
      }
      values[written + i] = previous.to_uint()
    }
    written += first_block
    if run > 1 {
      let until = (written + (run - 1) * size).min(packing.count)
      let repeated = if preprocessed { previous.to_uint() } else { 0U }
      for i in written..<until {
        values[i] = repeated
      }
      written = until
    }
    blocks += run
  }
  let trailing = reader.limit - reader.position
  if trailing > 7L || (trailing > 0L && reader.read(trailing.to_int()) != 0UL) {
    raise Invalid(start, "unexpected trailing CCSDS data")
  }
  Some(values)
}

///|
fn write_ccsds_block(
  bits : BitWriter,
  samples : FixedArray[UInt32],
  width : Int32,
) -> Unit {
  let id_width = ccsds_identifier_width(width, false)
  let raw_id = (1 << id_width) - 1
  let mut best_id = raw_id
  let mut best_cost = (samples.length() * width).to_int64()
  for split in 0..<(raw_id - 1).min(width) {
    let mut cost = (samples.length() * (1 + split)).to_int64()
    for sample in samples {
      cost += (sample.to_uint64() >> split).reinterpret_as_int64()
    }
    if cost < best_cost {
      best_cost = cost
      best_id = split + 1
    }
  }
  bits.append(best_id.to_uint64(), id_width)
  if best_id == raw_id {
    for sample in samples {
      bits.append(sample.to_uint64(), width)
    }
  } else {
    let split = best_id - 1
    let mask = (1UL << split) - 1UL
    for sample in samples {
      let quotient = (sample.to_uint64() >> split).to_int()
      for _ in 0..<quotient {
        bits.append(0UL, 1)
      }
      bits.append(1UL, 1)
    }
    if split > 0 {
      for sample in samples {
        bits.append(sample.to_uint64() & mask, split)
      }
    }
  }
}

///|
/// Encode a regular latitude/longitude field using unsigned CCSDS blocks.
/// Integers use a zero reference and the supplied binary and decimal scales.
pub fn encode_ccsds(
  grid : RegularGridSpec,
  product : ProductSpec,
  scales : IntegerPackingSpec,
  values : Array[UInt32?],
) -> Bytes raise GribError {
  validate_grid_spec(grid, values.length())
  validate_product(product)
  validate_integer_scales(scales)
  let bitmap = build_presence(values)
  let width = largest_packed_width(values)
  let size = 32
  let payload : BinaryWriter = { bytes: [], }
  if width != 0 {
    let bits : BitWriter = { target: payload, pending: 0UL, bits: 0, }
    let samples = FixedArray::make(size, 0U)
    let mut used = 0
    for candidate in values {
      if candidate is Some(value) {
        samples[used] = value
        used += 1
        if used == size {
          write_ccsds_block(bits, samples, width)
          used = 0
        }
      }
    }
    if used != 0 {
      for i in used..<size {
        samples[i] = samples[used - 1]
      }
      write_ccsds_block(bits, samples, width)
    }
    bits.finish()
  }
  let length = 5 + payload.bytes.length()
  let writer = message_writer(grid, product, bitmap, 25, length)
  writer.section(5, 25)
  writer.integer(bitmap.present.to_uint64(), 4)
  writer.integer(42UL, 2)
  writer.zeros(4)
  writer.integer(signed_code(scales.binary_scale, 2), 2)
  writer.integer(signed_code(scales.decimal_scale, 2), 2)
  writer.octet(width)
  writer.octet(0)
  // Big-endian output for external decoders, with three-byte storage when needed.
  writer.octet(if width > 16 && width <= 24 { 6 } else { 4 })
  writer.octet(size)
  writer.integer(128UL, 2)
  writer.presence(bitmap)
  writer.section(7, length)
  writer.literal(Bytes::from_array(payload.bytes[:]))
  writer.literal(b"7777")
  Bytes::from_array(writer.bytes[:])
}
