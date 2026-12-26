///|
pub(all) struct Bounds {
  west : Double
  south : Double
  east : Double
  north : Double
}

///|
pub(all) struct Sample {
  row : Int32
  column : Int32
  latitude : Double
  longitude : Double
  value : Double?
}

///|
pub struct DecodedField {
  bytes : Bytes
  grid : Grid
  payload : Int32
  values : ScanValues
}

///|
/// Physical scan order, independent of the coordinate projection.
pub struct ScanValues {
  bytes : Bytes
  points : Int32
  priv bitmap : Bitmap?
  priv packing : Packing
  priv grouped : GroupedPacking?
  priv difference : DifferenceIndex?
  priv level_runs : Array[LevelRun]?
  priv compressed_values : FixedArray[UInt32]?
  priv ieee_width : Int32
  payload : Int32
}

///|
pub fn Archive::decode(
  self : Archive,
  index : Int32,
) -> DecodedField raise GribError {
  let field = self.field(index)
  let grid = parse_grid(self.bytes, field.grid_definition)
  let values = self.decode_scan(index)
  { bytes: self.bytes, grid, payload: values.payload, values, }
}

///|
/// Decode gridded data in Section 7 order. No geographic coordinates are
/// inferred. Spectral coefficients require their dedicated decoders.
pub fn Archive::decode_scan(
  self : Archive,
  index : Int32,
) -> ScanValues raise GribError {
  let field = self.field(index)
  let at = field.grid_definition.offset + 6
  let points = bounded_int(unsigned(self.bytes, at, 4), at)
  if points == 0 {
    raise Invalid(at, "empty scan")
  }
  let template = u16(self.bytes, field.representation.offset + 9)
  let (packing, ieee_width) = if template == 4 {
    let (width, count) = ieee_precision(
      self.bytes,
      field.representation,
      field.data.length,
    )
    (ieee_packing(width, count), width)
  } else if template == 200 {
    (
      ieee_packing(
        0,
        bounded_int(
          unsigned(self.bytes, field.representation.offset + 5, 4),
          field.representation.offset + 5,
        ),
      ),
      0,
    )
  } else {
    (parse_packing(self.bytes, field), 0)
  }
  let payload = field.data.offset + 5
  let bitmap = parse_bitmap(self.bytes, field, points, packing.count)
  let (grouped, difference) = match template {
    2 => (Some(parse_groups(self.bytes, field, packing, 0)), None)
    3 => {
      let (spec, prefix) = parse_difference(self.bytes, field)
      let groups = parse_groups(self.bytes, field, packing, prefix)
      (
        Some(groups),
        Some(
          build_difference_index(
            spec,
            groups,
            self.bytes,
            payload,
            packing.count,
          ),
        ),
      )
    }
    _ => (None, None)
  }
  {
    bytes: self.bytes,
    points,
    bitmap,
    packing,
    grouped,
    difference,
    level_runs: if template == 200 {
      Some(parse_level_runs(self.bytes, field, packing.count))
    } else {
      None
    },
    compressed_values: match template {
      40 => parse_jpeg(self.bytes, field, packing, self.jpeg_decoder)
      41 => parse_png(self.bytes, field.data, packing)
      42 => parse_ccsds(self.bytes, field, packing)
      _ => None
    },
    ieee_width,
    payload,
  }
}

///|
pub fn DecodedField::dimensions(self : DecodedField) -> (Int32, Int32) {
  (self.grid.rows, self.grid.columns)
}

///|
pub fn DecodedField::at(
  self : DecodedField,
  row : Int32,
  column : Int32,
) -> Sample raise GribError {
  if row < 0 ||
    row >= self.grid.rows ||
    column < 0 ||
    column >= self.grid.columns {
    raise Invalid(self.values.payload, "grid index out of bounds")
  }
  self.at_cursor(row, column, None)
}

///|
fn DecodedField::at_cursor(
  self : DecodedField,
  row : Int32,
  column : Int32,
  cursor : DifferenceCursor?,
) -> Sample raise GribError {
  let scan = self.grid.scan_index(row, column)
  {
    row,
    column,
    latitude: self.grid.latitude(row),
    longitude: self.grid.longitude(column),
    value: self.values.read_value(scan, cursor),
  }
}

///|
pub fn ScanValues::length(self : ScanValues) -> Int32 {
  self.points
}

///|
pub fn ScanValues::at(
  self : ScanValues,
  scan : Int32,
) -> Double? raise GribError {
  if scan < 0 || scan >= self.points {
    raise Invalid(self.payload, "scan index out of bounds")
  }
  self.read_value(scan, None)
}

///|
fn ScanValues::read_value(
  self : ScanValues,
  scan : Int32,
  cursor : DifferenceCursor?,
) -> Double? raise GribError {
  let ordinal = match self.bitmap {
    Some(bitmap) => bitmap.ordinal(self.bytes, scan)
    None => Some(scan)
  }
  match ordinal {
    Some(index) if self.ieee_width > 0 =>
      Some(
        ieee_value(
          self.bytes,
          self.payload + index * self.ieee_width,
          self.ieee_width,
        ),
      )
    Some(index) if self.level_runs is Some(runs) => level_run_value(runs, index)
    Some(index) if self.compressed_values is Some(values) =>
      Some(decode_value(self.payload, self.packing, values[index].to_uint64()))
    Some(index) => {
      let integer = match self.grouped {
        None =>
          Some(
            packed_integer(self.bytes, self.payload, index, self.packing.width),
          )
        Some(groups) =>
          match self.difference {
            Some(index_data) =>
              index_data.value(
                groups,
                self.bytes,
                self.payload,
                index,
                match cursor {
                  Some(state) => state
                  None => difference_cursor()
                },
              )
            None => groups.value(self.bytes, self.payload, index)
          }
      }
      match integer {
        Some(value) => Some(decode_value(self.payload, self.packing, value))
        None => None
      }
    }
    None => None
  }
}

///|
fn validate_bounds(bounds : Bounds) -> Unit raise GribError {
  if !(bounds.south >= -90.0 &&
    bounds.south <= bounds.north &&
    bounds.north <= 90.0 &&
    bounds.west >= -180.0 &&
    bounds.west <= 180.0 &&
    bounds.east >= -180.0 &&
    bounds.east <= 180.0) {
    raise Invalid(0, "invalid geographic window")
  }
}

///|
pub fn DecodedField::window(
  self : DecodedField,
  bounds : Bounds,
  max_points~ : Int32 = 1000000,
) -> Array[Sample] raise GribError {
  let result : Array[Sample] = []
  self.visit_window(bounds, sample => result.push(sample), max_points~)
  result
}

///|
pub fn DecodedField::visit_window(
  self : DecodedField,
  bounds : Bounds,
  emit : (Sample) -> Unit,
  max_points~ : Int32 = 1000000,
) -> Unit raise GribError {
  let (rows, columns) = window_ranges(self.grid, bounds, max_points)
  let cursor = self.values.difference.map(_ => difference_cursor())
  for row in rows.start..<rows.end {
    for interval in columns {
      for column in interval.start..<interval.end {
        emit(self.at_cursor(row, column, cursor))
      }
    }
  }
}

///|
fn window_ranges(
  grid : Grid,
  bounds : Bounds,
  max_points : Int32,
) -> (IndexRange, Array[IndexRange]) raise GribError {
  validate_bounds(bounds)
  if max_points < 0 {
    raise Invalid(0, "point limit must be nonnegative")
  }
  let columns = longitude_ranges(grid, bounds)
  let rows = latitude_range(grid, bounds)
  if columns.is_empty() {
    return ({ start: rows.start, end: rows.start, }, columns)
  }
  let mut width = 0
  for interval in columns {
    width += interval.end - interval.start
  }
  let count = width.to_int64() * (rows.end - rows.start).to_int64()
  if count > max_points.to_int64() {
    raise Unsupported(0, "window exceeds point limit")
  }
  (rows, columns)
}
