///|
test "JPEG 2000 requires a codec only for nonempty nonconstant data" {
  let (grid, product) = writer_specs()
  let scales : IntegerPackingSpec = { binary_scale: 0, decimal_scale: 0, }
  let empty = encode_jpeg2000(grid, product, scales, [None, None, None, None], (
    _,
    _,
    _,
  ) => None)
  assert_eq(open_archive(empty).decode(0).at(0, 1).value, None)
  let rejected = try {
    ignore(
      encode_jpeg2000(grid, product, scales, [Some(65536U), None, None, None], (
        _,
        _,
        _,
      ) => None),
    )
    false
  } catch {
    Unsupported(_, _) => true
    _ => false
  }
  assert_true(rejected)
}

///|
test "bi-Fourier round trip with asymmetric rectangular dimensions" {
  let (_, product) = writer_specs()
  let grid : BinaryWriter = { bytes: [], }
  grid.section(3, 112)
  grid.octet(0)
  grid.integer(48UL, 4)
  grid.zeros(2)
  grid.integer(61UL, 2)
  grid.octet(2)
  grid.integer(3UL, 4)
  grid.integer(2UL, 4)
  grid.octet(77)
  grid.zeros(88)
  let section = Bytes::from_array(grid.bytes[:])
  let input = Array::makei(48, i => (i - 24).to_double() / 4.0)
  for unpack_axes in [true, false] {
    let subset : FourierSubset = {
      n: 1,
      m: 1,
      shape: 77,
      unpack_axes,
      laplacian_micro: 1000000,
    }
    let message = encode_bifourier(section, product, subset, input)
    let archive = open_archive(message)
    let actual = archive.decode_bifourier(0)
    assert_eq(actual.length(), 48)
    for i, v in actual {
      assert_true((v - input[i]).abs() < 1.0e-10)
    }
    assert_true(archive.validate(decode_values=true)[0].result is Ready)
    let bad = try {
      ignore(encode_bifourier(section, product, { ..subset, n: 4, }, input))
      false
    } catch {
      Invalid(_, _) => true
      _ => false
    }
    assert_true(bad)
  }
}
