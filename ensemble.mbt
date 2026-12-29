///|
/// Member describes a single forecast with a one-octet perturbation number.
/// Templates 4.2 and 4.12 describe a derived ensemble forecast.
/// Missing octets are None. Local code values are retained.
#derive(Eq, Debug)
pub(all) enum EnsembleProduct {
  Member(Int32?, Int32?, Int32?) // type, perturbation number, ensemble size
  LargeMember(Int32?, UInt64?, UInt64?)
  Derived(Int32?, Int32?) // derived forecast code, ensemble size
}

///|
fn ensemble_fields(
  bytes : Bytes,
  at : Int32,
  length : Int32,
) -> EnsembleProduct? raise GribError {
  let id = u16(bytes, at + 7)
  let derived = id == 2 || id == 12
  let (_, surface, interval) = product_offsets(bytes, at, length)
  let wide = match id {
    115
    | 116
    | 117
    | 118
    | 140
    | 142
    | 143
    | 145
    | 148
    | 149
    | 152
    | 153
    | 154
    | 155
    | 157
    | 159
    | 205
    | 206 => 9
    119
    | 120
    | 121
    | 122
    | 123
    | 136
    | 162
    | 163
    | 188
    | 189
    | 190
    | 191
    | 192
    | 193
    | 194
    | 195
    | 196
    | 197
    | 198
    | 201
    | 202 => 5
    _ => 0
  }
  let start = match id {
    115
    | 116
    | 117
    | 118
    | 119
    | 120
    | 121
    | 122
    | 136
    | 140
    | 143
    | 145
    | 148
    | 149
    | 152
    | 153
    | 154
    | 155
    | 157
    | 159
    | 162
    | 163
    | 188
    | 189
    | 190
    | 191
    | 192
    | 193
    | 194
    | 195
    | 196
    | 197
    | 198
    | 201
    | 202 => surface + 12
    142 => 30
    205 | 206 => {
      if length <= 22 {
        raise Invalid(at, "missing band count")
      }
      23 + 19 * byte_at(bytes, at + 22)
    }
    106 | 123 => {
      if length <= 41 {
        raise Invalid(at, "missing interval count")
      }
      46 + 12 * byte_at(bytes, at + 41)
    }
    1
    | 2
    | 11
    | 12
    | 41
    | 43
    | 45
    | 47
    | 49
    | 54
    | 58
    | 59
    | 60
    | 61
    | 63
    | 68
    | 71
    | 73
    | 77
    | 79
    | 81
    | 83
    | 84
    | 85
    | 92
    | 94
    | 96
    | 98
    | 104
    | 109
    | 111
    | 125
    | 127
    | 129 => surface + 12
    33 | 34 => {
      if length <= 22 {
        raise Invalid(at, "missing satellite band count")
      }
      23 + 11 * byte_at(bytes, at + 22)
    }
    100 | 102 => 30
    _ => return None
  }
  let coordinates = u16(bytes, at + 5)
  let body = length - 4 * coordinates
  let stop = start + (if derived { 2 } else if wide > 0 { wide } else { 3 })
  if body < stop || (interval >= 0 && interval < stop && id != 106 && id != 123) {
    raise Invalid(at, "truncated ensemble product")
  }
  if interval >= 0 {
    if body < interval + 12 {
      raise Invalid(at, "truncated ensemble interval")
    }
    let count = byte_at(bytes, at + interval + 7)
    if count == 0 || body < interval + 12 + count * 12 {
      raise Invalid(at, "invalid ensemble statistical range count")
    }
  }
  fn field(i : Int32) -> Int32? {
    let raw = byte_at(bytes, at + i)
    if raw == 255 {
      None
    } else {
      Some(raw)
    }
  }
  if wide > 0 {
    let number = if wide == 9 {
      available_uint(bytes, at + start + 1)
    } else {
      None
    }
    return Some(
      LargeMember(field(start), number, available_uint(bytes, at + stop - 4)),
    )
  }
  if derived {
    Some(Derived(field(start), field(start + 1)))
  } else {
    Some(Member(field(start), field(start + 1), field(start + 2)))
  }
}

///|
/// Return None for unsupported layouts, preserving 32-bit fields in LargeMember for supported layouts.
pub fn Archive::ensemble_product(
  self : Archive,
  index : Int32,
) -> EnsembleProduct? raise GribError {
  let section = self.field(index).product_definition
  ensemble_fields(self.bytes, section.offset, section.length)
}
