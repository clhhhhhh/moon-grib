///|
test "reduced rows use cumulative offsets and enforce the window budget" {
  let original = fixture(0, true)
  let at = open_archive(original).field(0).grid_definition.offset
  let data = Array::makei(original.length() + 2, i => {
    if i < at + 72 {
      original[i]
    } else {
      original[i - 2]
    }
  })
  put(data, 8, 8, data.length().to_uint64())
  put(data, at, 4, 74UL)
  put(data, at + 10, 2, 257UL)
  put(data, at + 30, 4, 4294967295UL)
  put(data, at + 50, 4, 0UL)
  put(data, at + 59, 4, 270000000UL)
  put(data, at + 63, 4, 4294967295UL)
  put(data, at + 72, 2, 0x0204UL)
  let archive = open_archive(Bytes::from_array(data[:]))
  let bounds : Bounds = {
    west: 170.0,
    east: -170.0,
    north: 90.0,
    south: -90.0,
  }
  let samples = archive.window(0, bounds, max_points=2)
  assert_eq(samples.length(), 2)
  assert_eq(samples[0].column, 1)
  assert_eq(samples[1].column, 2)
  assert_eq(samples[1].value, archive.decode_scan(0).at(4))
  assert_true(archive.validate(decode_values=true)[0].result is Ready)
  let rejected = try {
    ignore(archive.window(0, bounds, max_points=1))
    false
  } catch {
    Unsupported(_, _) => true
    _ => false
  }
  assert_true(rejected)
  put(data, at + 71, 1, 16UL)
  let alternating = open_archive(Bytes::from_array(data[:])).window(0, bounds)
  assert_eq(alternating[1].value, archive.decode_scan(0).at(3))
  for i in 0..<4 {
    data[at + 46 + i] = original[at + 55 + i]
    data[at + 55 + i] = original[at + 46 + i]
  }
  put(data, at + 71, 1, 192UL)
  put(data, at + 59, 4, 90000000UL)
  let reversed = open_archive(Bytes::from_array(data[:])).window(0, {
    ..bounds,
    west: -91.0,
    east: -89.0,
  })
  assert_eq(reversed.length(), 1)
  assert_eq(reversed[0].latitude, samples[0].latitude)
  assert_eq(reversed[0].value, archive.decode_scan(0).at(3))
  data[at + 73] = 3
  let malformed = open_archive(Bytes::from_array(data[:]))
  assert_true(malformed.validate()[0].result is Malformed(_, _))
}

///|
test "regional PL uses effective offsets and wraps both mesh conventions" {
  let original = fixture(0, true)
  let at = open_archive(original).field(0).grid_definition.offset
  let data = Array::makei(original.length() + 2, i => {
    if i < at + 72 {
      original[i]
    } else {
      original[i - 2]
    }
  })
  put(data, 8, 8, data.length().to_uint64())
  put(data, at, 4, 74UL)
  put(data, at + 10, 2, 257UL)
  put(data, at + 30, 4, 4294967295UL)
  put(data, at + 50, 4, 0UL)
  put(data, at + 59, 4, 270000000UL)
  put(data, at + 63, 4, 4294967295UL)
  put(data, at + 72, 2, 0x0204UL)
  let all : Bounds = { west: -180.0, east: 180.0, south: -90.0, north: 90.0, }
  put(data, at + 50, 4, 270000000UL)
  put(data, at + 59, 4, 90000000UL)
  // Two full circles yield one and five nodes inside this sector.
  put(data, at + 72, 2, 0x0208UL)
  let archive = open_archive(Bytes::from_array(data[:]))
  let samples = archive.window(0, all)
  assert_eq(samples.length(), 6)
  let expected = [0.0, -90.0, -45.0, 0.0, 45.0, 90.0]
  for i in 0..<6 {
    assert_eq(samples[i].longitude, expected[i])
    assert_eq(samples[i].value, archive.decode_scan(0).at(i))
  }
  put(data, at + 11, 1, 2UL)
  put(data, at + 72, 2, 0x0204UL)
  put(data, at + 50, 4, 150000000UL)
  put(data, at + 59, 4, 210000000UL)
  let region = open_archive(Bytes::from_array(data[:]))
  let cut = region.window(0, { ..all, west: 169.0, east: -169.0, })
  assert_eq(cut.length(), 2)
  assert_eq(cut[0].longitude, 170.0)
  assert_eq(cut[1].longitude, -170.0)
  assert_eq(cut[1].value, region.decode_scan(0).at(4))
}
