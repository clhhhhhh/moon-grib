///|
/// Check the single unsigned component and image size before invoking the codec.
fn check_j2k(
  data : Bytes,
  count : Int32,
  depth : Int32,
  at : Int32,
) -> Unit raise GribError {
  if data.length() < 47 ||
    !is_marker(data, 0, b"\xff\x4f\xff\x51") ||
    !is_marker(data, data.length() - 2, b"\xff\xd9") ||
    u16(data, 4) != 41 ||
    u16(data, 40) != 1 ||
    byte_at(data, 42) != depth - 1 ||
    byte_at(data, 43) != 1 ||
    byte_at(data, 44) != 1 {
    raise Invalid(
      at, "expected unsigned single-component JPEG 2000 codestream with matching precision",
    )
  }
  let w = unsigned(data, 8, 4).reinterpret_as_int64() -
    unsigned(data, 16, 4).reinterpret_as_int64()
  let h = unsigned(data, 12, 4).reinterpret_as_int64() -
    unsigned(data, 20, 4).reinterpret_as_int64()
  if w <= 0L ||
    h <= 0L ||
    w > count.to_int64() ||
    h > count.to_int64() ||
    w * h != count.to_int64() {
    raise Invalid(at, "JPEG 2000 dimensions disagree with packed count")
  }
}

///|
fn parse_jpeg(
  bytes : Bytes,
  field : Field,
  packing : Packing,
  codec : ((Bytes) -> Bytes?)?,
) -> FixedArray[UInt32]? raise GribError {
  let r = field.representation.offset
  let count = packing.count
  let at = field.data.offset + 5
  if field.representation.length != 23 || byte_at(bytes, r + 21) > 1 {
    raise Invalid(r, "invalid template 5.40 definition")
  }
  if packing.width > 16 || count > 10000000 {
    raise Unsupported(
      r, "JPEG 2000 supports up to 16 bits and 10 million samples",
    )
  }
  if packing.width == 0 || count == 0 {
    if field.data.length != 5 {
      raise Invalid(at, "unexpected constant JPEG payload")
    }
    return None
  }
  let stream = bytes[at:at + field.data.length - 5].to_owned()
  check_j2k(stream, count, packing.width, at)
  guard codec is Some(decode) else {
    raise Unsupported(at, "provide a JPEG 2000 decoder to open_archive")
  }
  guard decode(stream) is Some(raw) else {
    raise Unsupported(at, "OpenJPEG unavailable or failed to decode codestream")
  }
  if raw.length() != count * 2 {
    raise Invalid(at, "JPEG decoder returned incorrect byte count")
  }
  let values = FixedArray::make(count, 0U)
  for i in 0..<count {
    let v = u16(raw, i * 2)
    if v >= 1 << packing.width {
      raise Invalid(at, "JPEG sample exceeds precision")
    }
    values[i] = v.reinterpret_as_uint()
  }
  Some(values)
}

///|
/// Write lossless 5.40. The codec accepts unsigned big-endian 16-bit samples,
/// image width and height, and returns a raw J2K codestream.
pub fn encode_jpeg2000(
  grid : RegularGridSpec,
  product : ProductSpec,
  scales : IntegerPackingSpec,
  values : Array[UInt32?],
  codec : (Bytes, Int32, Int32) -> Bytes?,
) -> Bytes raise GribError {
  validate_grid_spec(grid, values.length())
  validate_product(product)
  validate_integer_scales(scales)
  let bitmap = build_presence(values)
  if bitmap.present > 10000000 || largest_packed_width(values) > 16 {
    raise Unsupported(
      0, "JPEG 2000 writer supports up to 10 million unsigned 16-bit values",
    )
  }
  let raw : BinaryWriter = { bytes: [], }
  for sample in values {
    if sample is Some(v) {
      raw.integer(v.to_uint64(), 2)
    }
  }
  let width = if bitmap.present == bitmap.points {
    grid.columns
  } else {
    bitmap.present
  }
  let data = if width == 0 {
    b""
  } else {
    guard codec(Bytes::from_array(raw.bytes[:]), width, bitmap.present / width)
      is Some(stream) else {
      raise Unsupported(0, "JPEG 2000 encoding failed")
    }
    check_j2k(stream, bitmap.present, 16, 0)
    stream
  }
  let size = 5 + data.length()
  let w = message_writer(grid, product, bitmap, 23, size)
  w.section(5, 23)
  w.integer(bitmap.present.to_uint64(), 4)
  w.integer(40UL, 2)
  w.zeros(4)
  w.integer(signed_code(scales.binary_scale, 2), 2)
  w.integer(signed_code(scales.decimal_scale, 2), 2)
  w.octet(if width == 0 { 0 } else { 16 })
  w.zeros(2)
  w.octet(255)
  w.presence(bitmap)
  w.section(7, size)
  w.literal(data)
  w.literal(b"7777")
  Bytes::from_array(w.bytes[:])
}
