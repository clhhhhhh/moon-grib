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
  priv layout : SpectralLayout
}

///|
priv enum SpectralLayout {
  Simple(Double)
  Complex(
    subset~ : Int32,
    precision~ : Int32,
    codes~ : Int32,
    exponent~ : Double,
  )
}

///|
/// Open a 3.50 field with simple or complex spherical harmonic packing.
pub fn Archive::decode_spectral(
  self : Archive,
  index : Int32,
) -> SpectralField raise GribError {
  let field = self.field(index)
  let grid = field.grid_definition.offset
  let representation = field.representation.offset
  let template = u16(self.bytes, representation + 9)
  let grid_id = u16(self.bytes, grid + 12)
  if grid_id < 50 || grid_id > 53 || (template != 50 && template != 51) {
    raise Unsupported(
      representation + 9,
      "expected GRIB2 template 3.50 through 3.53 with 5.50 or 5.51",
    )
  }
  let definition_size = if template == 50 { 24 } else { 35 }
  // Rotation and stretching change the coordinate basis, not coefficient order.
  let expected_grid = match grid_id {
    50 => 28
    53 => 52
    _ => 40
  }
  if field.grid_definition.length != expected_grid ||
    field.representation.length != definition_size {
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
  let packing = parse_integer_header(
    self.bytes,
    field.representation,
    field.data.length,
  )
  if packing.count == 0 ||
    packing.count.to_uint64() != unsigned(self.bytes, grid + 6, 4) {
    raise Invalid(grid + 6, "spectral coefficient counts disagree")
  }
  for i in 0..<((expected_grid - 28) / 12) {
    let pole = grid + 28 + i * 12
    let lat = signed_magnitude(self.bytes, pole, 4)
    if lat < -90000000 || lat > 90000000 {
      raise Invalid(pole, "invalid spectral pole latitude")
    }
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
  let payload = field.data.offset + 5
  let (layout, skipped, prefix) = if template == 50 {
    let zero = ieee_value(self.bytes, representation + 20, 4)
    (Simple(zero), 1, 0)
  } else {
    let subset = u16(self.bytes, representation + 24)
    if j != k ||
      j != m ||
      subset != u16(self.bytes, representation + 26) ||
      subset != u16(self.bytes, representation + 28) {
      raise Unsupported(
        representation + 24,
        "complex spectral packing requires triangular truncations",
      )
    }
    let count = bounded_int(
      unsigned(self.bytes, representation + 30, 4),
      representation + 30,
    )
    if subset > j ||
      (subset.to_int64() + 1L) * (subset.to_int64() + 2L) != count.to_int64() {
      raise Invalid(representation + 30, "invalid spectral subset size")
    }
    let precision = match byte_at(self.bytes, representation + 34) {
      1 => 4
      2 => 8
      _ =>
        raise Unsupported(
          representation + 34,
          "unsupported spectral subset precision",
        )
    }
    if count > (field.data.length - 5) / precision {
      raise Invalid(payload, "truncated spectral subset")
    }
    let exponent = signed_magnitude(self.bytes, representation + 20, 4).to_double() /
      1000000.0
    let codes = payload + count * precision
    (Complex(subset~, precision~, codes~, exponent~), count, count * precision)
  }
  let packed_bits = (packing.count - skipped).to_int64() *
    packing.width.to_int64()
  if (packed_bits + 7L) / 8L != (field.data.length - 5 - prefix).to_int64() {
    raise Invalid(
      field.data.offset,
      "spectral payload length disagrees with count",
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
    payload,
    layout,
  }
}

///|
pub fn SpectralField::coefficient_count(self : SpectralField) -> Int32 {
  self.packing.count
}

///|
/// Real and imaginary components alternate in increasing degree within each order.
pub fn SpectralField::coefficient(
  self : SpectralField,
  index : Int32,
) -> Double raise GribError {
  if index < 0 || index >= self.packing.count {
    raise Invalid(self.payload, "spectral coefficient index out of bounds")
  }
  match self.layout {
    Simple(zero) => {
      if index == 0 {
        return zero
      }
      let code = packed_integer(
        self.bytes,
        self.payload,
        index - 1,
        self.packing.width,
      )
      decode_value(self.payload, self.packing, code)
    }
    Complex(subset~, precision~, codes~, exponent~) => {
      // Each order m contributes 2*(J-m+1) consecutive components.
      let mut order = 0
      let mut end = self.j + 1
      while order + 1 < end {
        let mid = (order + end) / 2
        if mid * (2 * self.j + 3 - mid) <= index {
          order = mid
        } else {
          end = mid
        }
      }
      let within = index - order * (2 * self.j + 3 - order)
      let degree = order + within / 2
      let before = order.min(subset + 1)
      let prefix = before * (2 * subset + 3 - before)
      if degree <= subset {
        return ieee_value(
          self.bytes,
          self.payload + (prefix + within) * precision,
          precision,
        )
      }
      // For real fields, zonal harmonics have no imaginary component.
      // Quantizing zero against a negative reference can introduce a residual.
      if order == 0 && index % 2 == 1 {
        return 0.0
      }
      let packed = index - prefix - 2 * (subset + 1 - order).max(0)
      let code = packed_integer(self.bytes, codes, packed, self.packing.width)
      let scaled = decode_value(codes, self.packing, code)
      let n = degree.to_double()
      let result = scaled * @math.pow(n * (n + 1.0), -exponent)
      if result.is_nan() || result.is_inf() {
        raise Invalid(
          codes, "nonfinite spectral coefficient after Laplacian scaling",
        )
      }
      result
    }
  }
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
  writer.triangular_grid(truncation, count)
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

///|
fn BinaryWriter::triangular_grid(
  self : BinaryWriter,
  truncation : Int32,
  count : Int64,
) -> Unit {
  self.section(3, 28)
  self.octet(0)
  self.integer(count.reinterpret_as_uint64(), 4)
  self.zeros(2)
  self.integer(50UL, 2)
  for _ in 0..<3 {
    self.integer(truncation.to_uint64(), 4)
  }
  self.octet(1)
  self.octet(1)
}

///|
/// Write a triangular 5.51 spectrum in alternating real/imaginary order.
/// The inner triangle defaults to IEEE32. The remaining degrees are quantized to
/// width bits after applying the optional Laplacian exponent in millionths.
pub fn encode_spectral_complex(
  truncation : Int32,
  subset : Int32,
  product : ProductSpec,
  coefficients : Array[Double],
  double_subset~ : Bool = false,
  width~ : Int32 = 16,
  laplacian_micro~ : Int32 = 0,
) -> Bytes raise GribError {
  validate_product(product)
  if subset < 0 ||
    subset >= truncation ||
    width < 1 ||
    width > 32 ||
    laplacian_micro == -2147483648 {
    raise Invalid(0, "invalid complex spectral encoding parameters")
  }
  let order = truncation.to_int64()
  let count = (order + 1L) * (order + 2L)
  if count != coefficients.length().to_int64() || count > 10000000L {
    raise Invalid(
      0, "complex spectral count disagrees with truncation or exceeds limit",
    )
  }
  let subset_count = (subset + 1) * (subset + 2)
  let packed_count = coefficients.length() - subset_count
  let scaled = FixedArray::make(packed_count, 0.0)
  let factors = FixedArray::make(truncation + 1, 1.0)
  for degree in (subset + 1)..<(truncation + 1) {
    let n = degree.to_double()
    let factor = @math.pow(
      n * (n + 1.0),
      laplacian_micro.to_double() / 1000000.0,
    )
    if factor == 0.0 || factor.is_inf() || (1.0 / factor).is_inf() {
      raise Invalid(degree, "Laplacian multiplier outside Double range")
    }
    factors[degree] = factor
  }
  let prefix : BinaryWriter = { bytes: [], }
  let mut index = 0
  let mut packed = 0
  let mut minimum = 0.0
  let mut maximum = 0.0
  for m in 0..<(truncation + 1) {
    for n in m..<(truncation + 1) {
      for part in 0..<2 {
        let value = coefficients[index]
        if value.is_nan() ||
          value.is_inf() ||
          (m == 0 && part == 1 && value != 0.0) {
          raise Invalid(index, "invalid spherical harmonic component")
        }
        if n <= subset {
          if double_subset {
            prefix.integer(value.reinterpret_as_uint64(), 8)
          } else {
            let single = Float::from_double(value)
            if single.is_inf() {
              raise Invalid(index, "subset value exceeds IEEE32")
            }
            prefix.integer(single.reinterpret_as_uint().to_uint64(), 4)
          }
        } else {
          let sample = value * factors[n]
          if sample.is_inf() {
            raise Invalid(index, "scaled coefficient overflow")
          }
          scaled[packed] = sample
          if sample < minimum {
            minimum = sample
          }
          if sample > maximum {
            maximum = sample
          }
          packed += 1
        }
        index += 1
      }
    }
  }
  let (reference, exponent, step) = spectral_scale(minimum, maximum, width)
  let length = 5 + prefix.bytes.length() + (packed_count * width + 7) / 8
  let writer : BinaryWriter = { bytes: [], }
  writer.start_message(product, 16 + 21 + 28 + 34 + 35 + 6 + length + 4)
  writer.triangular_grid(truncation, count)
  writer.product(product)
  writer.section(5, 35)
  writer.integer(count.reinterpret_as_uint64(), 4)
  writer.integer(51UL, 2)
  writer.integer(reference.reinterpret_as_uint().to_uint64(), 4)
  writer.integer(signed_code(exponent, 2), 2)
  writer.zeros(2)
  writer.octet(width)
  writer.integer(signed_code(laplacian_micro, 4), 4)
  for _ in 0..<3 {
    writer.integer(subset.to_uint64(), 2)
  }
  writer.integer(subset_count.to_uint64(), 4)
  writer.octet(if double_subset { 2 } else { 1 })
  writer.section(6, 6)
  writer.octet(255)
  writer.section(7, length)
  writer.literal(Bytes::from_array(prefix.bytes[:]))
  let bits : BitWriter = { target: writer, pending: 0UL, bits: 0, }
  for sample in scaled {
    let code = ((sample - reference.to_double()) / step).round()
    bits.append(code.to_uint64(), width)
  }
  bits.finish()
  writer.literal(b"7777")
  Bytes::from_array(writer.bytes[:])
}

///|
/// Both spectral encoders include zero in their range. Round the nonpositive
/// reference down to the nearest IEEE32 value so every residual is unsigned.
fn spectral_scale(
  minimum : Double,
  maximum : Double,
  width : Int32,
) -> (Float, Int32, Double) raise GribError {
  let mut reference = Float::from_double(minimum)
  if reference.to_double() > minimum {
    reference = Float::reinterpret_from_uint(
      reference.reinterpret_as_uint() + 1U,
    )
  }
  if reference.is_inf() {
    raise Invalid(0, "spectral reference exceeds IEEE32")
  }
  let range = maximum - reference.to_double()
  if range.is_inf() {
    raise Invalid(0, "spectral range exceeds Double")
  }
  let limit = ((1UL << width) - 1UL).to_double()
  let mut exponent = 0
  let mut step = 1.0
  if range > 0.0 {
    while range / step > limit {
      exponent += 1
      step *= 2.0
      if step.is_inf() {
        raise Invalid(0, "spectral binary scale overflow")
      }
    }
    while exponent > -1074 && range / (step * 0.5) <= limit {
      exponent -= 1
      step *= 0.5
    }
  }
  (reference, exponent, step)
}
