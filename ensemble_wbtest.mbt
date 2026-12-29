///|
test "ensemble member, derived, missing, coordinates and range bounds" {
  let bytes = Array::make(80, b'\x00')
  put(bytes, 34, 1, 3UL)
  put(bytes, 35, 1, 0UL)
  put(bytes, 36, 1, 255UL)
  for (id, size) in [(1, 37), (2, 36), (11, 61), (12, 60)] {
    put(bytes, 7, 2, id.to_uint64())
    if id > 2 {
      put(bytes, size - 17, 1, 1UL)
    }
    let data = Bytes::from_array(bytes[:])
    let expected : EnsembleProduct = if id == 1 || id == 11 {
      Member(Some(3), Some(0), None)
    } else {
      Derived(Some(3), Some(0))
    }
    assert_true(ensemble_fields(data, 0, size) == Some(expected))
    assert_true(
      try {
        ignore(ensemble_fields(data, 0, size - 1))
        false
      } catch {
        Invalid(_, _) => true
        _ => false
      },
    )
    put(bytes, 5, 2, 1UL)
    assert_true(
      try {
        ignore(ensemble_fields(Bytes::from_array(bytes[:]), 0, size))
        false
      } catch {
        Invalid(_, _) => true
        _ => false
      },
    )
    put(bytes, 5, 2, 0UL)
    if id > 2 {
      put(bytes, size - 17, 1, 2UL)
      assert_true(
        try {
          ignore(ensemble_fields(Bytes::from_array(bytes[:]), 0, size))
          false
        } catch {
          Invalid(_, _) => true
          _ => false
        },
      )
    }
  }
}

///|
test "large member identifiers retain unsigned values and missing sentinels" {
  let bytes = Array::make(43, b'\x00')
  put(bytes, 7, 2, 117UL)
  put(bytes, 34, 1, 3UL)
  put(bytes, 35, 4, 4294967294UL)
  put(bytes, 39, 4, 4294967295UL)
  assert_true(
    ensemble_fields(Bytes::from_array(bytes[:]), 0, 43) ==
    Some(LargeMember(Some(3), Some(4294967294UL), None)),
  )
}
