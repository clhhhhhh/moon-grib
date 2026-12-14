///|
/// A GRIB2 spherical-harmonic field in its original coefficient order.
pub struct SpectralField {
  j : Int32
  k : Int32
  m : Int32
  representation_type : Int32
  representation_mode : Int32
  priv bytes : Bytes
  priv packing : Packing
  priv payload : Int32
  priv real_zero : Double
}

///|
/// Open a 3.50 / 5.50 field for random access to its coefficients.
pub fn Archive::decode_spectral(
  self : Archive,
  index : Int32,
) -> SpectralField raise GribError {
  let field = self.field(index)
  let grid = field.grid_definition.offset
  let representation = field.representation.offset
  if u16(self.bytes, grid + 12) != 50 ||
    u16(self.bytes, representation + 9) != 50 {
    raise Unsupported(
      representation + 9,
      "expected GRIB2 templates 3.50 and 5.50",
    )
  }
  if field.grid_definition.length != 28 || field.representation.length != 24 {
    raise Invalid(grid, "invalid spectral template length")
  }
  if byte_at(self.bytes, grid + 5) != 0 || byte_at(self.bytes, grid + 10) != 0 {
    raise Unsupported(
      grid + 5,
      "spectral definition needs an inline truncation",
    )
  }
  if field.bitmap.length != 6 ||
    byte_at(self.bytes, field.bitmap.offset + 5) != 255 {
    raise Invalid(field.bitmap.offset, "spectral fields cannot use a bitmap")
  }
  let packing = parse_packing(self.bytes, field)
  if packing.count == 0 ||
    packing.count.to_uint64() != unsigned(self.bytes, grid + 6, 4) {
    raise Invalid(grid + 6, "spectral coefficient counts disagree")
  }
  let packed_bits = (packing.count - 1).to_int64() * packing.width.to_int64()
  if (packed_bits + 7L) / 8L != (field.data.length - 5).to_int64() {
    raise Invalid(
      field.data.offset,
      "spectral payload length disagrees with count",
    )
  }
  let j = bounded_int(unsigned(self.bytes, grid + 14, 4), grid + 14)
  let k = bounded_int(unsigned(self.bytes, grid + 18, 4), grid + 18)
  let m = bounded_int(unsigned(self.bytes, grid + 22, 4), grid + 22)
  let representation_type = byte_at(self.bytes, grid + 26)
  let representation_mode = byte_at(self.bytes, grid + 27)
  if representation_type != 1 || representation_mode != 1 {
    raise Unsupported(
      grid + 26,
      "unsupported spectral representation or coefficient order",
    )
  }
  if j == k &&
    k == m &&
    (j.to_int64() + 1L) * (j.to_int64() + 2L) != packing.count.to_int64() {
    raise Invalid(
      grid + 14,
      "triangular truncation disagrees with coefficient count",
    )
  }
  {
    j,
    k,
    m,
    representation_type,
    representation_mode,
    bytes: self.bytes,
    packing,
    payload: field.data.offset + 5,
    real_zero: ieee_single(
      unsigned(self.bytes, representation + 20, 4),
      representation + 20,
    ),
  }
}

///|
pub fn SpectralField::coefficient_count(self : SpectralField) -> Int32 {
  self.packing.count
}

///|
/// Coefficient zero comes from Section 5. Remaining coefficients use Section 7.
pub fn SpectralField::coefficient(
  self : SpectralField,
  index : Int32,
) -> Double raise GribError {
  if index < 0 || index >= self.packing.count {
    raise Invalid(self.payload, "spectral coefficient index out of bounds")
  }
  if index == 0 {
    return self.real_zero
  }
  let code = packed_integer(
    self.bytes,
    self.payload,
    index - 1,
    self.packing.width,
  )
  decode_value(self.payload, self.packing, code)
}

///|
/// Encode a triangular 3.50 field in WMO coefficient order. The first real
/// coefficient is stored separately. Remaining codes use a zero reference.
pub fn encode_spectral_simple(
  truncation : Int32,
  product : ProductSpec,
  scales : IntegerPackingSpec,
  real_zero : Float,
  codes : Array[UInt32],
) -> Bytes raise GribError {
  validate_product(product)
  validate_integer_scales(scales)
  if real_zero.is_nan() || real_zero.is_inf() || truncation < 0 {
    raise Invalid(0, "invalid spectral truncation or (0,0) coefficient")
  }
  let order = truncation.to_int64()
  let count = (order + 1L) * (order + 2L)
  if count != codes.length().to_int64() + 1L {
    raise Invalid(0, "coefficient count disagrees with triangular truncation")
  }
  if count > 10000000L {
    raise Unsupported(
      0, "spectral encoder is limited to ten million coefficients",
    )
  }
  let mut maximum = 0UL
  for code in codes {
    maximum = maximum.max(code.to_uint64())
  }
  let width = bit_width(maximum)
  let data_length = 5 +
    ((codes.length().to_int64() * width.to_int64() + 7L) / 8L).to_int()
  let writer : BinaryWriter = { bytes: [], }
  writer.start_message(product, 16 + 21 + 28 + 34 + 24 + 6 + data_length + 4)
  writer.section(3, 28)
  writer.octet(0)
  writer.integer(count.reinterpret_as_uint64(), 4)
  writer.zeros(2)
  writer.integer(50UL, 2)
  for _ in 0..<3 {
    writer.integer(truncation.to_uint64(), 4)
  }
  writer.octet(1)
  writer.octet(1)
  writer.product(product)
  writer.section(5, 24)
  writer.integer(count.reinterpret_as_uint64(), 4)
  writer.integer(50UL, 2)
  writer.zeros(4)
  writer.integer(signed_code(scales.binary_scale, 2), 2)
  writer.integer(signed_code(scales.decimal_scale, 2), 2)
  writer.octet(width)
  writer.integer(real_zero.reinterpret_as_uint().to_uint64(), 4)
  writer.section(6, 6)
  writer.octet(255)
  writer.section(7, data_length)
  let bits : BitWriter = { target: writer, pending: 0UL, bits: 0, }
  for code in codes {
    bits.append(code.to_uint64(), width)
  }
  bits.finish()
  writer.literal(b"7777")
  Bytes::from_array(writer.bytes[:])
}
