///|
test "finite scaling survives overflow before decimal adjustment" {
  let (grid, product) = writer_specs()
  let bytes = encode_simple(
    grid,
    product,
    { binary_scale: 1023, decimal_scale: 308, },
    [Some(4U), Some(1U), Some(0U), None],
  )
  let value = open_archive(bytes).decode(0).at(0, 0).value.unwrap()
  assert_true((value - 3.595386269724632).abs() < 0.000000000001)
}

///|
test "truly overflowing values still fail" {
  let (grid, product) = writer_specs()
  let bytes = encode_simple(
    grid,
    product,
    { binary_scale: 1023, decimal_scale: 0, },
    [Some(4U), Some(1U), Some(0U), None],
  )
  let field = open_archive(bytes).decode(0)
  let rejected = try {
    ignore(field.at(0, 0))
    false
  } catch {
    Unsupported(_, _) => true
    _ => false
  }
  assert_true(rejected)
}

///|
test "level values round-trip including wholly missing fields" {
  let (grid, product) = writer_specs()
  let data = encode_level_runs(grid, product, 1, [15U, 40U], [
    Some(1),
    Some(1),
    None,
    Some(2),
  ])
  let decoded = open_archive(data).decode(0)
  assert_eq(decoded.at(0, 0).value, Some(1.5))
  assert_eq(decoded.at(0, 1).value, Some(1.5))
  assert_eq(decoded.at(1, 0).value, None)
  assert_eq(decoded.at(1, 1).value, Some(4.0))
  let missing = encode_level_runs(grid, product, 0, [1U], [
    None,
    None,
    None,
    None,
  ])
  assert_eq(open_archive(missing).decode(0).at(1, 1).value, None)
}

///|
test "IEEE32 rounding, sparse positions, range reads and overflow" {
  let (grid, product) = writer_specs()
  let encoded = encode_ieee32(grid, product, [
    None,
    Some(0.1),
    Some(-0.25),
    Some(1.0e-40),
  ])
  let decoded = open_archive(encoded).decode(0)
  assert_eq(decoded.at(0, 1).value, Some(Float::from_double(0.1).to_double()))
  assert_eq(decoded.at(0, 0).value, None)
  let src = ByteSource::new(encoded.length(), (i, n) => {
    encoded[i:i + n].to_owned()
  })
  let bounds : Bounds = { west: 2.0, east: 3.0, south: 0.0, north: 1.0, }
  let ranged = open_indexed(src).decode(0).window(bounds)
  assert_eq(ranged.payload_bytes, 12L)
  assert_eq(samples_csv(ranged.samples), samples_csv(decoded.window(bounds)))
  let rejected = try {
    ignore(encode_ieee32(grid, product, [Some(1.0e100), None, None, None]))
    false
  } catch {
    Invalid(_, _) => true
    _ => false
  }
  assert_true(rejected)
}

///|
test "level widths cover long tables, radix one, multiple digits and invalid indexes" {
  let (grid, product) = writer_specs()
  for width in 2..<33 {
    let rep = if width >= 10 { 300 } else { 1 }
    let table = Array::make(rep, 65535U)
    let data = encode_level_runs_bits(
      grid,
      product,
      0,
      table,
      Array::make(4, Some(rep)),
      width,
    )
    let decoded = open_archive(data).decode(0)
    assert_eq(decoded.at(1, 1).value, Some(65535.0))
  }
  for width in [0, 1, 33] {
    let rejected = try {
      ignore(
        encode_level_runs_bits(
          grid,
          product,
          0,
          [10U, 20U],
          Array::make(4, Some(2)),
          width,
        ),
      )
      false
    } catch {
      Invalid(_, _) => true
      _ => false
    }
    assert_true(rejected)
  }
}

///|
test "level range reads cross non-aligned chunks and stop early" {
  let (grid, product) = writer_specs()
  let data = encode_level_runs_bits(
    grid,
    product,
    0,
    [1U, 2U],
    [Some(1), None, Some(2), Some(1)],
    25,
  )
  let src = ByteSource::new(data.length(), (at, n) => data[at:at + n].to_owned())
  let field = open_indexed(src).decode(0)
  let options : RangeOptions = { max_read: 8, max_points: 4, merge_gap: 0, }
  let first = field.window(
    { west: 2.0, east: 2.0, south: 1.0, north: 1.0, },
    options~,
  )
  assert_eq(first.payload_reads, 1)
  assert_eq(first.payload_bytes, 8L)
  assert_eq(first.samples[0].value, Some(1.0))
  let bounds : Bounds = { west: 2.0, east: 3.0, south: 0.0, north: 1.0, }
  let full = field.window(bounds, options~)
  assert_eq(full.payload_reads, 2)
  assert_eq(full.payload_bytes, 15L)
  assert_eq(full.decoded_values, 3)
  assert_eq(
    samples_csv(full.samples),
    samples_csv(open_archive(data).decode(0).window(bounds)),
  )
}
