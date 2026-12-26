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
  data[at + 73] = 3
  let malformed = open_archive(Bytes::from_array(data[:]))
  assert_true(malformed.validate()[0].result is Malformed(_, _))
}
