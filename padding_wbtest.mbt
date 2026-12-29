///|
test "record padding preserves indexed offsets and rejects partial or corrupt fills" {
  let msg = fixture(0, true)
  let stride = (msg.length() + 119) / 120 * 120
  let data = Array::makei(2 * stride, i => {
    if i % stride < msg.length() {
      msg[i % stride]
    } else {
      b'\x00'
    }
  })
  let raw = Bytes::from_array(data[:])
  let archive = open_archive(raw, padded_records=true)
  assert_eq(archive.field_count(), 2)
  assert_eq(archive.field(1).message.offset, stride)
  let src = ByteSource::new(raw.length(), (p, n) => raw[p:p + n].to_owned())
  let indexed = open_indexed(src, padded_records=true)
  assert_eq(indexed.raw_message(1), msg)
  let strict = try {
    ignore(open_archive(raw))
    false
  } catch {
    Invalid(_, _) => true
    _ => false
  }
  assert_true(strict)
  data[stride - 1] = b'\x01'
  for bad in [raw[:stride - 1].to_owned(), Bytes::from_array(data[:])] {
    let rejected = try {
      ignore(open_archive(bad, padded_records=true))
      false
    } catch {
      Invalid(_, _) => true
      _ => false
    }
    assert_true(rejected)
  }
}
