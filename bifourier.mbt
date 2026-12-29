///|
pub(all) struct FourierSubset {
  n : Int32
  m : Int32
  shape : Int32
  unpack_axes : Bool
  laplacian_micro : Int32
}

///|
priv struct FourierRow {
  last : Int32
  plain : Int32
}

///|
/// Inclusive last horizontal wavenumber at a fixed vertical wavenumber.
fn last_wave(
  n : Int32,
  m : Int32,
  shape : Int32,
  y : Int32,
) -> Int32 raise GribError {
  if y > m {
    return -1
  }
  match shape {
    77 => n
    88 => {
      if m == 0 {
        return n
      }
      let ratio = y.to_double() / m.to_double()
      (n.to_double() * (1.0 - ratio * ratio).sqrt() + 1.0e-10).to_int()
    }
    99 =>
      if m == 0 {
        n
      } else {
        n - (n.to_int64() * y.to_int64() / m.to_int64()).to_int()
      }
    _ => raise Unsupported(23, "unknown bi-Fourier truncation")
  }
}

///|
fn fourier_rows(
  grid : Bytes,
  subset : FourierSubset,
  count : Int32,
) -> (Array[FourierRow], Int32) raise GribError {
  if grid.length() < 24 ||
    unsigned(grid, 0, 4) != grid.length().to_uint64() ||
    byte_at(grid, 4) != 3 ||
    byte_at(grid, 5) != 0 ||
    byte_at(grid, 10) != 0 ||
    byte_at(grid, 14) != 2 {
    raise Invalid(0, "expected an inline bi-Fourier grid section")
  }
  let size = match u16(grid, 12) {
    61 => 112
    62 => 106
    63 => 121
    _ => raise Unsupported(12, "expected spectral grid 3.61, 3.62 or 3.63")
  }
  if grid.length() != size ||
    count < 4 ||
    count > 10000000 ||
    unsigned(grid, 6, 4) != count.to_uint64() {
    raise Invalid(6, "invalid bi-Fourier grid size or coefficient count")
  }
  let n = bounded_int(unsigned(grid, 15, 4), 15)
  let m = bounded_int(unsigned(grid, 19, 4), 19)
  let shape = byte_at(grid, 23)
  if n >= count / 4 ||
    m >= count / 4 ||
    subset.n < 0 ||
    subset.m < 0 ||
    subset.n > n ||
    subset.m > m ||
    subset.n > 65535 ||
    subset.m > 65535 ||
    subset.laplacian_micro == -2147483648 {
    raise Invalid(15, "invalid bi-Fourier truncation parameters")
  }
  let rows : Array[FourierRow] = []
  let mut points = 0
  let mut prefix = 0
  for y in 0..<(m + 1) {
    let last = last_wave(n, m, shape, y)
    let limit = last_wave(subset.n, subset.m, subset.shape, y)
    let plain = if subset.unpack_axes {
      if y == 0 {
        last
      } else {
        limit.max(0)
      }
    } else {
      limit
    }
    if plain > last || last + 1 > count / 4 - points {
      raise Invalid(15, "bi-Fourier truncation exceeds grid")
    }
    rows.push({ last, plain, })
    prefix += 4 * (plain + 1)
    points += last + 1
  }
  if points * 4 != count {
    raise Invalid(6, "bi-Fourier count disagrees with truncation")
  }
  (rows, prefix)
}

///|
fn fourier_factor(x : Int32, y : Int32, p : Int32) -> Double raise GribError {
  let wave = x.to_double() * x.to_double() + y.to_double() * y.to_double()
  let factor = @math.pow(wave, p.to_double() / 1000000.0)
  if factor == 0.0 || factor.is_inf() || (1.0 / factor).is_inf() {
    raise Invalid(22, "invalid bi-Fourier scaling")
  }
  factor
}

///|
/// Returns four real coefficients per wave pair, with N varying fastest.
pub fn Archive::decode_bifourier(
  self : Archive,
  index : Int32,
) -> Array[Double] raise GribError {
  let f = self.field(index)
  let b = self.bytes
  let r = f.representation.offset
  if u16(b, r + 9) != 53 {
    raise Unsupported(r, "expected 5.53")
  }
  if f.representation.length != 35 ||
    f.bitmap.length != 6 ||
    byte_at(b, f.bitmap.offset + 5) != 255 ||
    byte_at(b, r + 21) > 1 {
    raise Invalid(r, "invalid bi-Fourier definition, bitmap or axes mode")
  }
  let precision = match byte_at(b, r + 34) {
    1 => 4
    2 => 8
    _ => raise Unsupported(r + 34, "expected IEEE32 or IEEE64 subset")
  }
  let packing = parse_integer_header(b, f.representation, f.data.length)
  let subset : FourierSubset = {
    n: u16(b, r + 26),
    m: u16(b, r + 28),
    shape: byte_at(b, r + 20),
    unpack_axes: byte_at(b, r + 21) == 1,
    laplacian_micro: signed_magnitude(b, r + 22, 4),
  }
  let g = f.grid_definition
  let (rows, plain) = fourier_rows(
    b[g.offset:g.offset + g.length].to_owned(),
    subset,
    packing.count,
  )
  let size = plain * precision +
    ((packing.count - plain) * packing.width + 7) / 8
  if plain.to_uint64() != unsigned(b, r + 30, 4) || f.data.length != 5 + size {
    raise Invalid(r + 30, "bi-Fourier subset or payload length mismatch")
  }
  let mut pos = f.data.offset + 5
  let codes = pos + plain * precision
  let mut ordinal = 0
  let out : Array[Double] = []
  for y, row in rows {
    for x in 0..<(row.last + 1) {
      if x <= row.plain {
        for _ in 0..<4 {
          out.push(ieee_value(b, pos, precision))
          pos += precision
        }
      } else {
        let factor = fourier_factor(x, y, subset.laplacian_micro)
        for _ in 0..<4 {
          let code = packed_integer(b, codes, ordinal, packing.width)
          let value = decode_value(codes, packing, code) / factor
          if value.is_inf() || value.is_nan() {
            raise Invalid(codes, "nonfinite bi-Fourier coefficient")
          }
          out.push(value)
          ordinal += 1
        }
      }
    }
  }
  out
}

///|
/// Reuse a complete Section 3 to preserve the projection and modelling subdomains.
pub fn encode_bifourier(
  grid_section : Bytes,
  product : ProductSpec,
  subset : FourierSubset,
  values : Array[Double],
  double_subset~ : Bool = false,
  width~ : Int32 = 16,
) -> Bytes raise GribError {
  validate_product(product)
  if width < 1 || width > 32 {
    raise Invalid(19, "invalid bi-Fourier bit width")
  }
  let (rows, plain) = fourier_rows(grid_section, subset, values.length())
  let prefix : BinaryWriter = { bytes: [], }
  let scaled : Array[Double] = []
  let mut lo = 0.0
  let mut hi = 0.0
  let mut index = 0
  for y, row in rows {
    for x in 0..<(row.last + 1) {
      let factor = if x <= row.plain {
        1.0
      } else {
        fourier_factor(x, y, subset.laplacian_micro)
      }
      for _ in 0..<4 {
        let value = values[index] * factor
        if value.is_nan() || value.is_inf() {
          raise Invalid(index, "invalid bi-Fourier coefficient")
        }
        if x <= row.plain {
          if double_subset {
            prefix.integer(value.reinterpret_as_uint64(), 8)
          } else {
            let single = Float::from_double(value)
            if single.is_inf() {
              raise Invalid(index, "subset exceeds IEEE32")
            }
            prefix.integer(single.reinterpret_as_uint().to_uint64(), 4)
          }
        } else {
          scaled.push(value)
          if value < lo {
            lo = value
          }
          if value > hi {
            hi = value
          }
        }
        index += 1
      }
    }
  }
  let (base, exp, step) = spectral_scale(lo, hi, width)
  let size = 5 + prefix.bytes.length() + (scaled.length() * width + 7) / 8
  let w : BinaryWriter = { bytes: [], }
  w.start_message(
    product,
    16 + 21 + grid_section.length() + 34 + 35 + 6 + size + 4,
  )
  w.literal(grid_section)
  w.product(product)
  w.section(5, 35)
  w.integer(values.length().to_uint64(), 4)
  w.integer(53UL, 2)
  w.integer(base.reinterpret_as_uint().to_uint64(), 4)
  w.integer(signed_code(exp, 2), 2)
  w.zeros(2)
  w.octet(width)
  w.octet(subset.shape)
  w.octet(if subset.unpack_axes { 1 } else { 0 })
  w.integer(signed_code(subset.laplacian_micro, 4), 4)
  w.integer(subset.n.to_uint64(), 2)
  w.integer(subset.m.to_uint64(), 2)
  w.integer(plain.to_uint64(), 4)
  w.octet(if double_subset { 2 } else { 1 })
  w.section(6, 6)
  w.octet(255)
  w.section(7, size)
  w.literal(Bytes::from_array(prefix.bytes[:]))
  let bits : BitWriter = { target: w, pending: 0UL, bits: 0, }
  for sample in scaled {
    bits.append(((sample - base.to_double()) / step).round().to_uint64(), width)
  }
  bits.finish()
  w.literal(b"7777")
  Bytes::from_array(w.bytes[:])
}
