///|
let png_signature : Bytes = b"\x89PNG\x0d\x0a\x1a\x0a"

///|
priv struct PngPass {
  x : Int32
  y : Int32
  dx : Int32
  dy : Int32
  columns : Int32
  rows : Int32
  row_bytes : Int32
}

///|
fn png_passes(
  columns : Int32,
  rows : Int32,
  width : Int32,
  interlace : Int32,
) -> Array[PngPass] {
  let layout = if interlace == 0 {
    [(0, 0, 1, 1)]
  } else {
    [
      (0, 0, 8, 8),
      (4, 0, 8, 8),
      (0, 4, 4, 8),
      (2, 0, 4, 4),
      (0, 2, 2, 4),
      (1, 0, 2, 2),
      (0, 1, 1, 2),
    ]
  }
  let passes = []
  for (x, y, dx, dy) in layout {
    if x < columns && y < rows {
      let pass_columns = (columns - x + dx - 1) / dx
      passes.push({
        x,
        y,
        dx,
        dy,
        columns: pass_columns,
        rows: (rows - y + dy - 1) / dy,
        row_bytes: (pass_columns * width + 7) / 8,
      })
    }
  }
  passes
}

///|
fn png_layout(width : Int32, at : Int32) -> (Int32, Int32) raise GribError {
  match width {
    1 | 2 | 4 | 8 | 16 => (width, 0)
    24 => (8, 2)
    32 => (8, 6)
    _ => raise Invalid(at, "invalid PNG packing width")
  }
}

///|
let png_crc_table : FixedArray[UInt32] = FixedArray::makei(256, i => {
  let mut crc = i.reinterpret_as_uint()
  for _ in 0..<8 {
    crc = if (crc & 1U) == 0U { crc >> 1 } else { (crc >> 1) ^ 0xEDB88320U }
  }
  crc
})

///|
fn png_crc(data : BytesView) -> UInt64 {
  let mut crc = 0xFFFFFFFFU
  for i in 0..<data.length() {
    let index = ((crc ^ data[i].to_int().reinterpret_as_uint()) & 255U).reinterpret_as_int()
    crc = (crc >> 8) ^ png_crc_table[index]
  }
  (crc ^ 0xFFFFFFFFU).to_uint64()
}

///|
fn png_idat(
  bytes : Bytes,
  start : Int32,
  stop : Int32,
) -> Bytes raise GribError {
  let idat : Array[Byte] = []
  let mut at = start
  let mut seen_idat = false
  let mut finished_idat = false
  let mut seen_palette = false
  let color = byte_at(bytes, start + 17)
  while stop - at >= 12 {
    let length = bounded_int(unsigned(bytes, at, 4), at)
    if length > stop - at - 12 {
      raise Invalid(at, "truncated PNG chunk")
    }
    let data = at + 8
    let end = data + length
    if png_crc(bytes[at + 4:end]) != unsigned(bytes, end, 4) {
      raise Invalid(at, "PNG chunk CRC mismatch")
    }
    match unsigned(bytes, at + 4, 4) {
      0x49484452UL => // IHDR
        if at != start {
          raise Invalid(at, "duplicate PNG header")
        }
      0x504C5445UL => { // PLTE
        if color == 0 ||
          seen_palette ||
          seen_idat ||
          length == 0 ||
          length > 768 ||
          length % 3 != 0 {
          raise Invalid(at, "invalid PNG palette")
        }
        seen_palette = true
      }
      0x49444154UL => { // IDAT
        if finished_idat {
          raise Invalid(at, "nonconsecutive PNG image data")
        }
        seen_idat = true
        for i in data..<end {
          idat.push(bytes[i])
        }
      }
      0x49454E44UL => { // IEND
        if length != 0 || end + 4 != stop || !seen_idat {
          raise Invalid(at, "invalid PNG end chunk")
        }
        return Bytes::from_array(idat[:])
      }
      _ => {
        if (byte_at(bytes, at + 4) & 32) == 0 {
          raise Unsupported(at, "unknown critical PNG chunk")
        }
        finished_idat = seen_idat
      }
    }
    at = end + 4
  }
  raise Invalid(at, "missing PNG end chunk")
}

///|
fn inflate_png(
  data : Bytes,
  size : Int32,
  at : Int32,
) -> FixedArray[Byte] raise GribError {
  let decoder = @zlib.Decoder()
  // One extra byte distinguishes a completed stream from excess scanline data.
  let output = FixedArray::make(size + 1, b'\x00')
  let mut read = 0
  let mut written = 0
  while !decoder.is_finished() {
    let step = decoder.step(data[read:], output.mut_view(start=written)) catch {
      _ => raise Invalid(at, "invalid PNG zlib stream")
    }
    read += step.consumed
    written += step.produced
    if written > size {
      raise Invalid(at, "PNG scanline length exceeds expected size")
    }
    if step.consumed == 0 && step.produced == 0 && !decoder.is_finished() {
      raise Invalid(at, "truncated PNG zlib stream")
    }
  }
  if read != data.length() || decoder.unused_input().length() != 0 {
    raise Invalid(at, "trailing bytes in PNG zlib stream")
  }
  if written != size {
    raise Invalid(at, "PNG scanline length mismatch")
  }
  output
}

///|
fn png_paeth(left : Int32, above : Int32, diagonal : Int32) -> Int32 {
  let guess = left + above - diagonal
  let dl = (guess - left).abs()
  let da = (guess - above).abs()
  let dd = (guess - diagonal).abs()
  if dl <= da && dl <= dd {
    left
  } else if da <= dd {
    above
  } else {
    diagonal
  }
}

///|
fn png_pixel(row : FixedArray[Int32], column : Int32, width : Int32) -> UInt32 {
  if width < 8 {
    let bit = column * width
    return ((row[bit / 8] >> (8 - bit % 8 - width)) & ((1 << width) - 1)).reinterpret_as_uint()
  }
  let bytes = width / 8
  let mut sample = 0U
  for i in 0..<bytes {
    sample = (sample << 8) | row[column * bytes + i].reinterpret_as_uint()
  }
  sample
}

///|
fn unfilter_png(
  data : FixedArray[Byte],
  passes : Array[PngPass],
  columns : Int32,
  width : Int32,
  output : FixedArray[UInt32],
  start : Int32,
) -> Unit raise GribError {
  let stride = (width + 7) / 8
  let mut offset = 0
  for pass in passes {
    let mut previous = FixedArray::make(pass.row_bytes, 0)
    let mut current = FixedArray::make(pass.row_bytes, 0)
    for y in 0..<pass.rows {
      let filter = data[offset].to_int()
      if filter > 4 {
        raise Invalid(start, "unknown PNG scanline filter")
      }
      offset += 1
      for x in 0..<pass.row_bytes {
        let left = if x >= stride { current[x - stride] } else { 0 }
        let above = previous[x]
        let diagonal = if x >= stride { previous[x - stride] } else { 0 }
        let predictor = match filter {
          1 => left
          2 => above
          3 => (left + above) / 2
          4 => png_paeth(left, above, diagonal)
          _ => 0
        }
        current[x] = (data[offset + x].to_int() + predictor) & 255
      }
      offset += pass.row_bytes
      let base = (pass.y + y * pass.dy) * columns + pass.x
      for x in 0..<pass.columns {
        output[base + x * pass.dx] = png_pixel(current, x, width)
      }
      let next = previous
      previous = current
      current = next
    }
  }
}

///|
fn parse_png(
  bytes : Bytes,
  section : Span,
  packing : Packing,
) -> FixedArray[UInt32]? raise GribError {
  let start = section.offset + 5
  let stop = section.offset + section.length
  if packing.width == 0 {
    if start != stop {
      raise Invalid(start, "unexpected payload for constant PNG field")
    }
    return None
  }
  if packing.count > 10000000 {
    raise Unsupported(
      start, "PNG decoder is limited to ten million packed values",
    )
  }
  if stop - start < 33 ||
    bytes[start:start + 8] != png_signature[:] ||
    unsigned(bytes, start + 8, 4) != 13UL ||
    bytes[start + 12:start + 16] != b"IHDR"[:] {
    raise Invalid(start, "invalid PNG signature or header")
  }
  let columns = bounded_int(unsigned(bytes, start + 16, 4), start + 16)
  let rows = bounded_int(unsigned(bytes, start + 20, 4), start + 20)
  if columns == 0 ||
    rows == 0 ||
    columns.to_int64() * rows.to_int64() != packing.count.to_int64() {
    raise Invalid(start, "PNG dimensions disagree with packed value count")
  }
  // ecCodes rounds the PNG pixel to whole octets while retaining the
  // significant bit count in Section 5. Also accept native sub-byte PNG.
  let storage = if packing.width <= 4 &&
    byte_at(bytes, start + 24) == packing.width {
    packing.width
  } else {
    (packing.width + 7) / 8 * 8
  }
  let (depth, color) = png_layout(storage, start)
  let interlace = byte_at(bytes, start + 28)
  if byte_at(bytes, start + 24) != depth ||
    byte_at(bytes, start + 25) != color ||
    byte_at(bytes, start + 26) != 0 ||
    byte_at(bytes, start + 27) != 0 ||
    interlace > 1 {
    raise Invalid(start, "PNG layout disagrees with GRIB packing")
  }
  let passes = png_passes(columns, rows, storage, interlace)
  let mut size = 0
  for pass in passes {
    size += pass.rows * (pass.row_bytes + 1)
  }
  let compressed = png_idat(bytes, start + 8, stop)
  let output = FixedArray::make(packing.count, 0U)
  unfilter_png(
    inflate_png(compressed, size, start),
    passes,
    columns,
    storage,
    output,
    start,
  )
  if storage > packing.width {
    for value in output {
      if value >> packing.width != 0U {
        raise Invalid(start, "PNG sample exceeds declared precision")
      }
    }
  }
  Some(output)
}

///|
fn BinaryWriter::png_chunk(
  self : BinaryWriter,
  kind : Bytes,
  data : Bytes,
) -> Unit {
  self.integer(data.length().to_uint64(), 4)
  self.literal(kind)
  self.literal(data)
  let chunk = kind + data
  self.integer(png_crc(chunk[:]), 4)
}

///|
fn png_image(
  columns : Int32,
  rows : Int32,
  width : Int32,
  values : Array[UInt32?],
) -> Bytes raise GribError {
  let (depth, color) = png_layout(width, 0)
  let header : BinaryWriter = { bytes: [], }
  header.integer(columns.to_uint64(), 4)
  header.integer(rows.to_uint64(), 4)
  header.octet(depth)
  header.octet(color)
  header.zeros(3)
  let raw : BinaryWriter = { bytes: [], }
  let bits : BitWriter = { target: raw, pending: 0UL, bits: 0, }
  let mut column = 0
  for candidate in values {
    if candidate is Some(value) {
      if column == 0 {
        raw.octet(0)
      }
      bits.append(value.to_uint64(), width)
      column += 1
      if column == columns {
        bits.finish()
        bits.pending = 0UL
        bits.bits = 0
        column = 0
      }
    }
  }
  let scanlines = Bytes::from_array(raw.bytes[:])
  let png : BinaryWriter = { bytes: [], }
  png.literal(png_signature)
  png.png_chunk(b"IHDR", Bytes::from_array(header.bytes[:]))
  png.png_chunk(b"IDAT", @zlib.compress(scanlines[:]))
  png.png_chunk(b"IEND", b"")
  Bytes::from_array(png.bytes[:])
}

///|
/// Encode a regular latitude/longitude field with GRIB2 template 5.41.
/// Input integers use a zero reference and the supplied binary and decimal scales.
pub fn encode_png(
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
  let storage = (width + 7) / 8 * 8
  let image = if width == 0 {
    b""
  } else if bitmap.present == bitmap.points {
    png_image(grid.columns, grid.rows, storage, values)
  } else {
    png_image(bitmap.present, 1, storage, values)
  }
  let data_length = 5 + image.length()
  let writer = message_writer(grid, product, bitmap, 21, data_length)
  writer.integer_representation(41, bitmap.present, scales, width)
  writer.presence(bitmap)
  writer.section(7, data_length)
  writer.literal(image)
  writer.literal(b"7777")
  Bytes::from_array(writer.bytes[:])
}
