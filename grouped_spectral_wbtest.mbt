///|
test "group packing round trips nonmonotone masked data across checkpoints" {
  let (grid, product) = writer_specs()
  let wide = { ..grid, columns: 601, i_increment_microdegrees: 500000, }
  let values : Array[UInt32?] = Array::makei(1202, i => {
    if i % 13 == 0 {
      None
    } else if i < 150 {
      Some(33U)
    } else {
      Some((i * i % 721).reinterpret_as_uint())
    }
  })
  let scale : IntegerPackingSpec = { binary_scale: 0, decimal_scale: 0, }
  for order in 0..<3 {
    let bytes = encode_grouped(wide, product, scale, values, order~)
    let field = open_archive(bytes).decode(0)
    for i = 1201; i >= 0; i = i - 1 {
      assert_eq(
        field.at(i / 601, i % 601).value,
        values[i].map(x => x.to_double()),
      )
    }
  }
}

///|
test "difference descriptors reject insufficient samples and signed overflow" {
  let (grid, product) = writer_specs()
  let scale : IntegerPackingSpec = { binary_scale: 0, decimal_scale: 0, }
  for
    values in [
      [None, Some(1U), None, None],
      [Some(4294967295U), Some(0U), None, None],
    ] {
    let rejected = try {
      ignore(encode_grouped(grid, product, scale, values, order=1))
      false
    } catch {
      _ => true
    }
    assert_true(rejected)
  }
}

///|
test "complex spectral random access crosses subset boundaries and rejects invalid components" {
  let (_, product) = writer_specs()
  let values = [
    42.125, 0.0, -1.5, 0.0, 3.5, 0.0, 1.25, 0.5, -4.0, 2.0, 6.0, -1.5,
  ]
  for subset in 0..<2 {
    let bytes = encode_spectral_complex(
      2,
      subset,
      product,
      values,
      laplacian_micro=1000000,
    )
    let field = open_archive(bytes).decode_spectral(0)
    assert_eq(field.coefficient_count(), 12)
    for i = 11; i >= 0; i = i - 1 {
      assert_true((field.coefficient(i) - values[i]).abs() < 0.0000001)
    }
  }
  values[1] = 1.0
  let rejected = try {
    ignore(encode_spectral_complex(2, 1, product, values))
    false
  } catch {
    _ => true
  }
  assert_true(rejected)
}
