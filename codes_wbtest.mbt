///|
test "v37 distinguishes missing, reserved, local and unlisted values" {
  let v : Variable = { discipline: 0, category: 0, parameter: 0, }
  assert_true(
    v.code_status() == (Some(Assigned), Some(Assigned), Some(Assigned)),
  )
  assert_true(code_status("4.2.0.0", 14) == Some(Deprecated))
  assert_true(code_status("4.2.0.0", 255) == Some(MissingCode))
  assert_true(code_status("0.0", 192) == Some(LocalUse))
  assert_true(code_status("0.0", 11) == Some(Reserved))
  assert_true(code_status("4.230", 1) == None)
  assert_true(flag_status("3.3", 1, true) == Some(Reserved))
  assert_true(flag_status("3.3", 3, false) == Some(Assigned))
  assert_true(flag_status("3.3", 9, true) == None)
  assert_true(flag_status("4.1", 1, true) == None)
}
