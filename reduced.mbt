///|
/// Geographic windows for regular and full-longitude reduced grids.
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
  if id == 4 ||
    id == 5 ||
    ((id == 1 || id == 41) && width == 0) ||
    id == 20 ||
    id == 30 ||
    id == 140 ||
    id == 10 {
    return self.visit_projected(
      index, span, id, bounds, max_points, emit, validate_only,
    )
  }
  let rotated = id == 1 || id == 41
  if width == 0 || (!rotated && id != 0 && id != 40) {
    let field = self.decode(index)
    if !validate_only {
      field.visit_window(bounds, emit, max_points~)
    }
    return
  }
  let header = if rotated { 84 } else { 72 }
  if span.length < header {
    raise Invalid(at, "truncated reduced grid")
  }
  if byte_at(b, at + 5) != 0 ||
    width > 4 ||
    byte_at(b, at + 11) != 1 ||
    unsigned(b, at + 30, 4) != 4294967295UL ||
    unsigned(b, at + 38, 4) != 0UL ||
    byte_at(b, at + 71) != 0 {
    raise Unsupported(at, "expected row lengths, microdegrees and scan mode 0")
  }
  let rows = bounded_int(unsigned(b, at + 34, 4), at + 34)
  if rows == 0 ||
    rows.to_int64() * width.to_int64() != (span.length - header).to_int64() {
    raise Invalid(at, "row length list disagrees with Nj")
  }
  let first = signed_magnitude(b, at + 46, 4).to_double() / 1000000.0
  let last = signed_magnitude(b, at + 55, 4).to_double() / 1000000.0
  let west = signed_magnitude(b, at + 50, 4).to_double() / 1000000.0
  let east = signed_magnitude(b, at + 59, 4).to_double() / 1000000.0
  let points = bounded_int(unsigned(b, at + 6, 4), at + 6)
  let mut total = 0
  let mut widest = 0
  for row in 0..<rows {
    let pos = at + header + row * width
    let n = bounded_int(unsigned(b, pos, width), pos)
    if n > points - total {
      raise Invalid(pos, "row lengths exceed the declared point count")
    }
    total += n
    if n > widest {
      widest = n
    }
  }
  if total != points ||
    widest == 0 ||
    first > 90.0 ||
    last < -90.0 ||
    first < last {
    raise Invalid(at, "inconsistent reduced grid shape")
  }
  if west != 0.0 ||
    (east - (360.0 - 360.0 / widest.to_double())).abs() > 0.000001 {
    raise Unsupported(
      at, "only full longitude rows starting at Greenwich are supported",
    )
  }
  let step = if rows > 1 {
    (last - first) / (rows - 1).to_double()
  } else {
    0.0
  }
  let transform = if rotated {
    Some(rotation(b, at + 72, 0.000001))
  } else {
    None
  }
  let axis = if id == 40 || id == 41 {
    let n = bounded_int(unsigned(b, at + 67, 4), at + 67)
    Some(
      select_gaussian_rows(n, rows, first, last, false, rows - 1, 0.000001, at),
    )
  } else {
    let dj = unsigned(b, at + 67, 4)
    if rows > 1 &&
      dj != 4294967295UL &&
      (step + dj.to_double() / 1000000.0).abs() > 0.000001 {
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
    let columns = unsigned(b, at + header + row * width, width).to_int()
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
          normalize_longitude(360.0 * column.to_double() / columns.to_double()),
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
            value: values.read_value(offset + column, cursor),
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
        first_longitude: west,
        latitude_step: 0.0,
        latitudes: None,
        longitude_step: 360.0 / columns.to_double(),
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
            value: values.read_value(offset + column, cursor),
          })
        }
      }
    }
    offset += columns
  }
}
