///|
test "WMO layouts only expose bounded fields, preserving untouched bits" {
  let bytes = fixture(0, true)
  let archive = open_archive(bytes)
  for section in [3, 4, 5] {
    let fields = archive.template_scalars(0, section)
    assert_true(fields.length() > 0)
    for item in fields {
      assert_eq(
        archive.replace_template_scalar(0, section, item.octet, item.raw),
        bytes,
      )
    }
  }
  let changed = archive.replace_template_scalar(0, 4, 19, 0x80000007UL)
  assert_eq(open_archive(changed).metadata(0).forecast_offset, Some(-7))
  assert_eq(archive.bytes, bytes)
  for
    (section, octet, raw) in [
      (4, 11, 256UL),
      (4, 20, 1UL),
      (5, 1, 0UL),
      (6, 12, 0UL),
    ] {
    let rejected = try {
      ignore(archive.replace_template_scalar(0, section, octet, raw))
      false
    } catch {
      Invalid(_, _) => true
      _ => false
    }
    assert_true(rejected)
  }
}

///|
test "product repeat counts cannot read through a short section" {
  let bytes = fixture(0, true)
  let span = open_archive(bytes).field(0).product_definition
  let input = Array::makei(bytes.length(), i => bytes[i])
  input[span.offset + 8] = 57
  input[span.offset + 19] = 200
  let bad = Bytes::from_array(input[:])
  let source = ByteSource::new(bad.length(), (start, length) => {
    bad[start:start + length].to_owned()
  })
  for indexed in [false, true] {
    let rejected = try {
      if indexed {
        ignore(open_indexed(source).metadata(0))
      } else {
        ignore(open_archive(bad).metadata(0))
      }
      false
    } catch {
      Invalid(_, _) => true
      _ => false
    }
    assert_true(rejected)
  }
}
