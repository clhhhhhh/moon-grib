///|
/// Geographic windows for regular and regional reduced grids.
/// Reduced rows use their own number of columns, including empty rows.
pub fn Archive::window(
  self : Archive,
  index : Int32,
  bounds : Bounds,
  max_points~ : Int32 = 1000000,
) -> Array[Sample] raise GribError {
  let result : Array[Sample] = []
  self.visit_grid_window(index, bounds, max_points, sample => {
    result.push(sample)
  })
  result
}

///|
fn Archive::visit_grid_window(
  self : Archive,
  index : Int32,
  bounds : Bounds,
  max_points : Int32,
  emit : (Sample) -> Unit,
  validate_only~ : Bool = false,
) -> Unit raise GribError {
  validate_bounds(bounds)
  if max_points < 0 {
    raise Invalid(0, "point limit must be nonnegative")
  }
  let span = self.field(index).grid_definition
  let at = span.offset
  let b = self.bytes
  let id = u16(b, at + 12)
  let width = byte_at(b, at + 10)
  let transformed = (id >= 1 && id <= 3) || (id >= 41 && id <= 43)
  if id == 90 ||
    id == 110 ||
    id == 120 ||
    id == 150 ||
    id == 4 ||
    id == 5 ||
    (transformed && width == 0) ||
    id == 12 ||
    id == 13 ||
    id == 23 ||
    id == 31 ||
    id == 33 ||
    id == 20 ||
    id == 30 ||
    id == 140 ||
    id == 10 {
    return self.visit_projected(
      index, span, id, bounds, max_points, emit, validate_only,
    )
  }
  let rotated = transformed
  if width == 0 || (!rotated && id != 0 && id != 40) {
    let field = self.decode(index)
    if !validate_only {
      field.visit_window(bounds, emit, max_points~)
    }
    return
  }
  let header = if id % 40 == 3 { 96 } else if rotated { 84 } else { 72 }
  if span.length < header {
    raise Invalid(at, "truncated reduced grid")
  }
  let scan = byte_at(b, at + 71)
  let ascending = (scan & 64) != 0
  let direction = if (scan & 128) != 0 { -1L } else { 1L }
  let regional = byte_at(b, at + 11) == 2
  if byte_at(b, at + 5) != 0 ||
    width > 4 ||
    (!regional && byte_at(b, at + 11) != 1) ||
    unsigned(b, at + 30, 4) != 4294967295UL ||
    unsigned(b, at + 38, 4) != 0UL ||
    (scan & 47) != 0 {
    raise Unsupported(
      at, "expected row lengths, microdegrees and unstaggered row scanning",
    )
  }
  let rows = bounded_int(unsigned(b, at + 34, 4), at + 34)
  if rows == 0 ||
    rows.to_int64() * width.to_int64() != (span.length - header).to_int64() {
    raise Invalid(at, "row length list disagrees with Nj")
  }
  let first = signed_magnitude(b, at + 46, 4).to_double() / 1000000.0
  let last = signed_magnitude(b, at + 55, 4).to_double() / 1000000.0
  let west = signed_magnitude(b, at + 50, 4).to_double() / 1000000.0
  let points = bounded_int(unsigned(b, at + 6, 4), at + 6)
  let west_micro = signed_magnitude(b, at + 50, 4).to_int64() * direction
  let east_micro = signed_magnitude(b, at + 59, 4).to_int64() * direction
  if west_micro < -360000000L ||
    west_micro > 360000000L ||
    east_micro < -360000000L ||
    east_micro > 360000000L {
    raise Invalid(at, "invalid longitude bounds")
  }
  let circle = 360000000L
  let origin = (west_micro + circle) % circle
  let extent = if east_micro - west_micro == circle {
    circle
  } else {
    (east_micro - west_micro + 2L * circle) % circle
  }
  fn line_shape(n : Int32) -> (Int32, Double, Double) {
    if n == 0 {
      return (0, west, 0.0)
    }
    if regional {
      let spacing = if n == 1 {
        0.0
      } else {
        extent.to_double() / (1000000.0 * (n - 1).to_double())
      }
      return (n, west, spacing * direction.to_double())
    }
    // PL counts points on the entire parallel. Select only Greenwich-aligned
    // nodes inside the closed longitude interval, once across the seam.
    let count = n.to_int64()
    let begin = (origin * count + circle - 1L - count / 2L) / circle
    let end = ((origin + extent) * count + count / 2L) / circle
    let length = if end - begin + 1L > count {
      n
    } else {
      (end - begin + 1L).to_int()
    }
    let step = 360.0 / n.to_double()
    (
      length,
      normalize_longitude(begin.to_double() * step * direction.to_double()),
      step * direction.to_double(),
    )
  }
  let mut total = 0
  let mut widest = 0
  for row in 0..<rows {
    let pos = at + header + row * width
    let n = bounded_int(unsigned(b, pos, width), pos)
    let (used, _, _) = line_shape(n)
    if used > points - total {
      raise Invalid(pos, "row lengths exceed the declared point count")
    }
    total += used
    if n > widest {
      widest = n
    }
  }
  if total != points ||
    widest == 0 ||
    first.abs() > 90.0 ||
    last.abs() > 90.0 ||
    (if ascending { first > last } else { first < last }) {
    raise Invalid(at, "inconsistent reduced grid shape")
  }
  let step = if rows > 1 {
    (last - first) / (rows - 1).to_double()
  } else {
    0.0
  }
  let transform = if rotated {
    Some(angular_transform(b, at, id, 0.000001))
  } else {
    None
  }
  let axis = if id >= 40 {
    let n = bounded_int(unsigned(b, at + 67, 4), at + 67)
    Some(
      select_gaussian_rows(
        n,
        rows,
        first,
        last,
        ascending,
        rows - 1,
        0.000001,
        at,
      ),
    )
  } else {
    let dj = unsigned(b, at + 67, 4)
    if rows > 1 &&
      dj != 4294967295UL &&
      (step.abs() - dj.to_double() / 1000000.0).abs() > 0.000001 {
      raise Invalid(at + 67, "reduced grid latitude increment mismatch")
    }
    None
  }
  let values = self.decode_scan(index)
  if validate_only {
    return
  }
  let cursor = values.difference.map(_ => difference_cursor())
  let mut remaining = max_points
  let mut offset = 0
  for row in 0..<rows {
    let reverse = (scan & 16) != 0 && row % 2 == 1
    let (columns, start_lon, spacing) = line_shape(
      unsigned(b, at + header + row * width, width).to_int(),
    )
    let latitude = match axis {
      Some(a) => a[row]
      None => first + step * row.to_double()
    }
    // Geographic latitude varies along a rotated row. Filter only after
    // inversion and keep the PL-based offset even for wholly excluded rows.
    if transform is Some(rotate) {
      for column in 0..<columns {
        let (lat, lon) = rotate(
          latitude,
          normalize_longitude(start_lon + spacing * column.to_double()),
        )
        if inside_projected(bounds, lat, lon) {
          if remaining == 0 {
            raise Unsupported(at, "window exceeds point limit")
          }
          remaining -= 1
          emit({
            row,
            column,
            latitude: lat,
            longitude: lon,
            value: values.read_value(
              offset + (if reverse { columns - 1 - column } else { column }),
              cursor,
            ),
          })
        }
      }
    } else if columns > 0 &&
      latitude >= bounds.south &&
      latitude <= bounds.north {
      let line : Grid = {
        columns,
        rows: 1,
        points: columns,
        first_latitude: latitude,
        first_longitude: start_lon,
        latitude_step: 0.0,
        latitudes: None,
        longitude_step: spacing,
        column_major: false,
        alternating: false,
      }
      for range in longitude_ranges(line, bounds) {
        if range.end - range.start > remaining {
          raise Unsupported(at, "window exceeds point limit")
        }
        remaining -= range.end - range.start
        for column in range.start..<range.end {
          emit({
            row,
            column,
            latitude,
            longitude: line.longitude(column),
            value: values.read_value(
              offset + (if reverse { columns - 1 - column } else { column }),
              cursor,
            ),
          })
        }
      }
    }
    offset += columns
  }
}
