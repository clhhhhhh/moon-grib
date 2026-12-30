///|
pub(all) struct StatisticalRange {
  process : Int32
  increment_type : Int32
  range_unit : Int32
  range_length : UInt64?
  increment_unit : Int32
  increment : UInt64?
}

///|
pub(all) struct AggregationInterval {
  start : ReferenceTime?
  end : ReferenceTime
  missing_inputs : UInt64?
  ranges : Array[StatisticalRange]
}

///|
fn available_uint(bytes : Bytes, offset : Int32) -> UInt64? {
  let value = unsigned(bytes, offset, 4)
  if value == 4294967295UL {
    None
  } else {
    Some(value)
  }
}

///|
fn interval_start(metadata : Metadata) -> ReferenceTime? raise GribError {
  guard metadata.forecast_offset is Some(offset) &&
    metadata.forecast_unit is Some(unit) &&
    seconds_per_unit(unit) is Some(scale) else {
    return None
  }
  Some(from_seconds(to_seconds(metadata.origin) + offset.to_int64() * scale))
}

///|
pub fn Archive::aggregation_interval(
  self : Archive,
  index : Int32,
) -> AggregationInterval? raise GribError {
  let field = self.field(index)
  let at = field.product_definition.offset
  let template = u16(self.bytes, at + 7)
  let (_, _, time_start) = product_offsets(
    self.bytes,
    at,
    field.product_definition.length,
  )
  if time_start < 0 {
    return None
  }
  let descriptor_start = time_start + 12
  if field.product_definition.length < descriptor_start {
    raise Invalid(at, "truncated statistical product template")
  }
  let end = parse_time(self.bytes, at + time_start)
  let descriptor_count = at + time_start + 7
  let descriptors = byte_at(self.bytes, descriptor_count)
  let coordinates = u16(self.bytes, at + 5)
  let end_offset = descriptor_start + descriptors * 12 + coordinates * 4
  // Cluster products may include a member list after the ranges.
  let trailing = match template {
    13 => byte_at(self.bytes, at + 57)
    14 => byte_at(self.bytes, at + 53)
    _ => 0
  }
  let v37 = byte_at(self.bytes, field.identification.offset + 9) == 37
  let valid_length = match template {
    105 | 106 | 107 | 112 | 122 | 123 | 134 | 135 | 147 | 149 | 151 =>
      end_offset < field.product_definition.length &&
      valid_period_tail(
        self.bytes,
        field.product_definition,
        template,
        end_offset - coordinates * 4,
        field.product_definition.length - coordinates * 4,
        v37,
      )
    _ => end_offset + trailing == field.product_definition.length
  }
  if descriptors == 0 || !valid_length {
    raise Invalid(
      descriptor_count, "statistical descriptors or coordinate list disagree with section length",
    )
  }
  let start = interval_start(self.metadata(index))
  if start is Some(time) && to_seconds(time) > to_seconds(end) {
    raise Invalid(at + time_start, "statistical interval ends before it starts")
  }
  let ranges : Array[StatisticalRange] = []
  for i in 0..<descriptors {
    let start = at + descriptor_start + i * 12
    if v37 {
      for (delta, table) in [(0, "4.10"), (1, "4.11"), (2, "4.4"), (7, "4.4")] {
        check_fixed_code(
          self.bytes,
          field.product_definition,
          start - at + delta,
          1,
          table,
        )
      }
    }
    ranges.push({
      process: byte_at(self.bytes, start),
      increment_type: byte_at(self.bytes, start + 1),
      range_unit: byte_at(self.bytes, start + 2),
      range_length: available_uint(self.bytes, start + 3),
      increment_unit: byte_at(self.bytes, start + 7),
      increment: available_uint(self.bytes, start + 8),
    })
  }
  Some({
    start,
    end,
    missing_inputs: available_uint(self.bytes, descriptor_count + 1),
    ranges,
  })
}

///|
fn optional_unsigned(value : UInt64?) -> Json {
  value.map(value => Json::number(value.to_double())).unwrap_or(Json::null())
}

///|
pub fn StatisticalRange::json(self : StatisticalRange) -> Json {
  Json::object(
    Map([
      ("process", number(self.process)),
      ("increment_type", number(self.increment_type)),
      ("range_unit", number(self.range_unit)),
      ("range_length", optional_unsigned(self.range_length)),
      ("increment_unit", number(self.increment_unit)),
      ("increment", optional_unsigned(self.increment)),
    ]),
  )
}

///|
pub fn AggregationInterval::json(self : AggregationInterval) -> Json {
  Json::object(
    Map([
      (
        "start",
        self.start.map(time => Json::string(time.iso())).unwrap_or(Json::null()),
      ),
      ("end", Json::string(self.end.iso())),
      ("missing_inputs", optional_unsigned(self.missing_inputs)),
      ("ranges", Json::array(self.ranges.map(range => range.json()))),
    ]),
  )
}

///|
/// Section-relative offsets exclude the optional vertical coordinate list.
fn valid_period_tail(
  b : Bytes,
  span : Span,
  template : Int32,
  base : Int32,
  limit : Int32,
  v37 : Bool,
) -> Bool raise GribError {
  let at = span.offset
  let mut pos = base
  if template == 147 || template == 149 || template == 151 {
    if limit - pos < 15 {
      return false
    }
    if v37 {
      check_fixed_code(b, span, pos, 2, "4.120")
      for
        (delta, table) in [(2, "4.121"), (3, "4.10"), (4, "4.91"), (5, "4.122")] {
        check_fixed_code(b, span, pos + delta, 1, table)
      }
    }
    pos += 15 + 5 * byte_at(b, at + pos + 6)
    if pos > limit {
      return false
    }
    let count = byte_at(b, at + pos - 1)
    if limit - pos != 11 * count + 2 {
      return false
    }
    if v37 {
      for i in 0..<count {
        for (delta, table) in [(0, "4.10"), (1, "4.4"), (6, "4.4")] {
          check_fixed_code(b, span, pos + 11 * i + delta, 1, table)
        }
      }
    }
    return true
  }
  if template != 122 {
    // Ensemble and probability descriptors precede the reference dataset.
    pos += match template {
      106 => 3
      107 => 2
      112 => 13
      123 => 18
      _ => 0
    }
    if limit - pos < 15 {
      return false
    }
    if v37 {
      check_fixed_code(b, span, pos, 1, "4.100")
      check_fixed_code(b, span, pos + 1, 1, "4.101")
    }
    pos += 15 + 5 * byte_at(b, at + pos + 2)
    if pos > limit {
      return false
    }
    let count = byte_at(b, at + pos - 1)
    if limit - pos < 6 * count {
      return false
    }
    if v37 {
      for i in 0..<count {
        check_fixed_code(b, span, pos + 6 * i, 1, "4.102")
        check_fixed_code(b, span, pos + 6 * i + 1, 1, "4.4")
      }
    }
    pos += 6 * count
  }
  if template == 122 || template == 123 {
    if limit - pos < 18 {
      return false
    }
    let size = 4 * byte_at(b, at + pos + 1)
    if limit - pos != 18 + size {
      return false
    }
    if v37 {
      check_fixed_code(b, span, pos, 1, "4.103")
      for
        (delta, table) in [(2, "4.104"), (7, "4.105"), (8, "4.104"), (9, "4.4")] {
        check_fixed_code(b, span, pos + size + delta, 1, table)
      }
    }
    pos += 18 + size
  }
  pos == limit
}
