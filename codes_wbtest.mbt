///|
test "v37 distinguishes missing, reserved, local and unlisted values" {
  assert_true(code_status("4.225", 61) == Some(Assigned))
  assert_true(code_status("4.233", 65535) == Some(MissingCode))
  assert_true(code_status("4.230", 63000) == Some(LocalUse))
  let v : Variable = { discipline: 0, category: 0, parameter: 0, }
  assert_true(
    v.code_status() == (Some(Assigned), Some(Assigned), Some(Assigned)),
  )
  assert_true(code_status("4.2.0.0", 14) == Some(Deprecated))
  assert_true(code_status("4.2.0.0", 255) == Some(MissingCode))
  assert_true(code_status("0.0", 192) == Some(LocalUse))
  assert_true(code_status("0.0", 11) == Some(Reserved))
  assert_true(code_status("4.230", 1) == Some(Assigned))
  assert_true(flag_status("3.3", 1, true) == Some(Reserved))
  assert_true(flag_status("3.3", 3, false) == Some(Assigned))
  assert_true(flag_status("3.3", 9, true) == None)
  assert_true(flag_status("4.1", 1, true) == None)
}

///|
test "reserved v37 codes and incompatible spectral templates are rejected" {
  let raw = fixture(0, true)
  let field = open_archive(raw).field(0)
  let bytes = Array::makei(raw.length(), i => raw[i])
  put(bytes, field.identification.offset + 9, 1, 37UL)
  // The zero-filled fixture uses reserved surface type zero.
  assert_true(
    open_archive(Bytes::from_array(bytes[:])).validate()[0].result
    is Malformed(_, _),
  )
  put(bytes, field.product_definition.offset + 22, 1, 1UL)
  put(bytes, field.product_definition.offset + 28, 1, 255UL)
  put(bytes, 6, 1, 11UL)
  assert_true(
    open_archive(Bytes::from_array(bytes[:])).validate()[0].result
    is Malformed(_, _),
  )
  put(bytes, 6, 1, 192UL)
  assert_true(
    open_archive(Bytes::from_array(bytes[:])).validate()[0].result is Ready,
  )
  let process = field.product_definition.offset + 11
  put(bytes, process, 1, 100UL)
  assert_true(
    open_archive(Bytes::from_array(bytes[:])).validate()[0].result
    is Malformed(_, _),
  )
  put(bytes, process, 1, 192UL)
  assert_true(
    open_archive(Bytes::from_array(bytes[:])).validate()[0].result is Ready,
  )
  put(bytes, process, 1, raw[process].to_uint64())
  put(bytes, field.representation.offset + 9, 2, 51UL)
  assert_true(
    open_archive(Bytes::from_array(bytes[:])).validate()[0].result
    is Malformed(_, _),
  )
}
