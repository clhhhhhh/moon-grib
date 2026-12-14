///|
/// Encode general group splitting (5.2), or 5.3 with order 1 or 2.
/// Missing points use Section 6 and do not participate in differences.
pub fn encode_grouped(
  grid : RegularGridSpec,
  product : ProductSpec,
  scales : IntegerPackingSpec,
  values : Array[UInt32?],
  order~ : Int32 = 0,
) -> Bytes raise GribError {
  validate_grid_spec(grid, values.length())
  validate_product(product)
  validate_integer_scales(scales)
  let bitmap = build_presence(values)
  let count = bitmap.present
  if order < 0 || order > 2 || count <= order || count > 20000000 {
    raise Invalid(
      0, "grouped packing needs 0..2 differences and more present points than order, up to 20 million",
    )
  }
  let codes : Array[Int64] = []
  for sample in values {
    if sample is Some(value) {
      codes.push(value.to_uint64().reinterpret_as_int64())
    }
  }
  let data : BinaryWriter = { bytes: [], }
  if order > 0 {
    for i in 0..<order {
      data.integer(codes[i].reinterpret_as_uint64(), 4)
    }
    // Work backwards to preserve both neighbors until their last use.
    let mut minimum = 9223372036854775807L
    for i = count - 1; i >= order; i = i - 1 {
      let delta = if order == 1 {
        codes[i] - codes[i - 1]
      } else {
        codes[i] - 2L * codes[i - 1] + codes[i - 2]
      }
      codes[i] = delta
      minimum = minimum.min(delta)
    }
    if minimum < -2147483647L || minimum > 2147483647L {
      raise Unsupported(
        0, "minimum difference exceeds signed magnitude descriptor",
      )
    }
    data.integer(signed_code(minimum.to_int(), 4), 4)
    for i in 0..<count {
      codes[i] = if i < order { 0L } else { codes[i] - minimum }
    }
  }
  let stride = count.min(64)
  let groups = (count + stride - 1) / stride
  let references : Array[Int64] = []
  let widths : Array[Int32] = []
  let mut ref_bits = 1
  let mut width_bits = 1
  for group in 0..<groups {
    let start = group * stride
    let mut low = codes[start]
    let mut high = low
    for i in (start + 1)..<(start + stride).min(count) {
      low = low.min(codes[i])
      high = high.max(codes[i])
    }
    let width = bit_width((high - low).reinterpret_as_uint64())
    ref_bits = ref_bits.max(bit_width(low.reinterpret_as_uint64()))
    if width > 32 || ref_bits > 32 {
      raise Unsupported(start, "group reference or residual exceeds 32 bits")
    }
    width_bits = width_bits.max(bit_width(width.to_uint64()))
    references.push(low)
    widths.push(width)
  }
  // Descriptor arrays are independently octet aligned. The residual
  // stream, by contrast, is continuous across all group boundaries.
  let refs : BitWriter = { target: data, pending: 0UL, bits: 0, }
  for base in references {
    refs.append(base.reinterpret_as_uint64(), ref_bits)
  }
  refs.finish()
  let sizes : BitWriter = { target: data, pending: 0UL, bits: 0, }
  for width in widths {
    sizes.append(width.to_uint64(), width_bits)
  }
  sizes.finish()
  let body : BitWriter = { target: data, pending: 0UL, bits: 0, }
  for i, code in codes {
    let group = i / stride
    body.append(
      (code - references[group]).reinterpret_as_uint64(),
      widths[group],
    )
  }
  body.finish()
  let length = 5 + data.bytes.length()
  let size = if order == 0 { 47 } else { 49 }
  let writer = message_writer(grid, product, bitmap, size, length)
  writer.section(5, size)
  writer.integer(count.to_uint64(), 4)
  writer.integer(if order == 0 { 2UL } else { 3UL }, 2)
  writer.zeros(4)
  writer.integer(signed_code(scales.binary_scale, 2), 2)
  writer.integer(signed_code(scales.decimal_scale, 2), 2)
  writer.octet(ref_bits)
  writer.octet(0)
  writer.octet(1)
  writer.zeros(9)
  writer.integer(groups.to_uint64(), 4)
  writer.octet(0)
  writer.octet(width_bits)
  writer.integer(stride.to_uint64(), 4)
  writer.octet(1)
  writer.integer((count - (groups - 1) * stride).to_uint64(), 4)
  writer.octet(0)
  if order > 0 {
    writer.octet(order)
    writer.octet(4)
  }
  writer.presence(bitmap)
  writer.section(7, length)
  writer.literal(Bytes::from_array(data.bytes[:]))
  writer.literal(b"7777")
  Bytes::from_array(writer.bytes[:])
}
