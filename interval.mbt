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
  // Reference/verification periods have their own variable descriptors. Keep
  // these tails opaque while bounding the primary interval independently.
  let valid_length = match template {
    105 | 106 | 107 | 112 | 122 | 123 | 134 | 135 | 147 | 149 | 151 =>
      end_offset < field.product_definition.length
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
