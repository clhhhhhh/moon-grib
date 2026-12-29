///|
test "external mesh coordinates bind the whole section and preserve bitmap offsets" {
  let original = fixture(0, true)
  let at = open_archive(original).field(0).grid_definition.offset
  for id in [100, 101] {
    let len = if id == 100 { 38 } else { 35 }
    let data = Array::makei(original.length() - 72 + len, i => {
      if i < at + 14 {
        original[i]
      } else if i < at + len {
        b'\x00'
      } else {
        original[i + 72 - len]
      }
    })
    put(data, 8, 8, data.length().to_uint64())
    put(data, at, 4, len.to_uint64())
    put(data, at + 12, 2, id.to_uint64())
    if id == 100 {
      put(data, at + 34, 4, 6UL)
    }
    let archive = open_archive(Bytes::from_array(data[:]))
    let coords = Array::makei(6, i => (0.0, 150.0 + 10.0 * i.to_double()))
    let bounds : Bounds = {
      west: 170.0,
      east: -170.0,
      north: 90.0,
      south: -90.0,
    }
    let samples = archive.located_window(
      0,
      Bytes::from_array(data[at:at + len]),
      coords,
      bounds,
    )
    assert_eq(samples.length(), 3)
    for i in 0..<3 {
      assert_eq(samples[i].value, archive.decode_scan(0).at(i + 2))
    }
    data[at + 19] = b'\x01'
    let rejected = try {
      ignore(
        archive.located_window(
          0,
          Bytes::from_array(data[at:at + len]),
          coords,
          bounds,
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
