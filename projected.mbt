///|
const RAD : Double = 0.017453292519943295

///|
priv struct Projection {
  axes : Grid
  coordinates : (Int32, Int32) -> (Double, Double)
}

///|
fn projected_sphere(b : Bytes, at : Int32) -> Double raise GribError {
  match byte_at(b, at + 14) {
    0 => 6367470.0
    6 => 6371229.0
    8 => 6371200.0
    1 => {
      let raw = unsigned(b, at + 16, 4)
      let scale = signed_magnitude(b, at + 15, 1)
      if raw == 0UL || raw == 4294967295UL || byte_at(b, at + 15) == 255 {
        raise Invalid(at + 15, "missing spherical radius")
      }
      raw.to_double() * pow_int(10.0, -scale)
    }
    _ => raise Unsupported(at + 14, "projected grid requires spherical Earth")
  }
}

///|
fn rotated_projection(
  b : Bytes,
  span : Span,
  id : Int32,
) -> Projection raise GribError {
  let at = span.offset
  if span.length < 84 {
    raise Invalid(at, "truncated rotation")
  }
  let axes = parse_angular_axes(b, span, id - 1)
  let basic = unsigned(b, at + 38, 4)
  let unit = if basic == 0UL {
    0.000001
  } else {
    basic.to_double() / unsigned(b, at + 42, 4).to_double()
  }
  let rotate = rotation(b, at + 72, unit)
  let coordinates = (row, column) => {
    rotate(axes.latitude(row), axes.longitude(column))
  }
  { axes, coordinates, }
}

///|
fn rotation(
  b : Bytes,
  start : Int32,
  unit : Double,
) -> ((Double, Double) -> (Double, Double)) raise GribError {
  let pole = signed_magnitude(b, start, 4).to_double() * unit
  let origin = signed_magnitude(b, start + 4, 4).to_double() * unit
  let angle = ieee_single(unsigned(b, start + 8, 4), start + 8)
  if pole.abs() > 90.0 || origin.abs() > 360.0 || angle.abs() > 360.0 {
    raise Invalid(start, "invalid rotation angles")
  }
  let tilt = (90.0 + pole) * RAD
  let ct = @math.cos(tilt)
  let st = @math.sin(tilt)
  (latitude, longitude) => {
    let lat = latitude * RAD
    let lon = longitude * RAD
    let x = @math.cos(lat) * @math.cos(lon)
    let y = @math.cos(lat) * @math.sin(lon)
    let z = @math.sin(lat)
    let east = ct * x - st * z
    let north = st * x + ct * z
    let latitude = @math.atan2(north, (east * east + y * y).sqrt()) / RAD
    (latitude, normalize_longitude(origin - angle + @math.atan2(y, east) / RAD))
  }
}

///|
fn projected_grid(
  eccodes_grid5 : Bool,
  b : Bytes,
  span : Span,
  id : Int32,
) -> Projection raise GribError {
  if id == 1 || id == 41 {
    return rotated_projection(b, span, id)
  }
  let at = span.offset
  let required = match id {
    4 => 48
    5 => 60
    10 => 72
    140 => 64
    20 => 65
    _ => 81
  }
  if span.length < required {
    raise Invalid(at, "truncated projection definition")
  }
  if byte_at(b, at + 5) != 0 || byte_at(b, at + 10) != 0 {
    raise Unsupported(at, "expected explicit rectangular projection")
  }
  let columns = bounded_int(unsigned(b, at + 30, 4), at + 30)
  let rows = bounded_int(unsigned(b, at + 34, 4), at + 34)
  let points = bounded_int(unsigned(b, at + 6, 4), at + 6)
  if points == 0 || rows.to_int64() * columns.to_int64() != points.to_int64() {
    raise Invalid(at + 6, "projected dimensions disagree with point count")
  }
  let scan = byte_at(
    b,
    at +
    (if id == 4 || id == 5 {
      47
    } else if id == 140 {
      63
    } else if id == 10 {
      59
    } else {
      64
    }),
  )
  if (scan & 15) != 0 {
    raise Unsupported(at, "staggered projected scan")
  }
  let axes : Grid = {
    rows,
    columns,
    points,
    first_latitude: 0.0,
    first_longitude: 0.0,
    latitude_step: 0.0,
    longitude_step: 0.0,
    latitudes: None,
    column_major: (scan & 32) != 0,
    alternating: (scan & 16) != 0,
  }
  if id == 4 || id == 5 {
    let size = required.to_int64() + 4L * (columns.to_int64() + rows.to_int64())
    if size != span.length.to_int64() {
      raise Invalid(at, "variable grid coordinate list length")
    }
    let basic = unsigned(b, at + 38, 4)
    let parts = unsigned(b, at + 42, 4)
    if basic == 4294967295UL ||
      (basic != 0UL && (parts == 0UL || parts == 4294967295UL)) {
      raise Invalid(at + 38, "invalid variable grid angle unit")
    }
    let unit = if basic == 0UL {
      0.000001
    } else {
      basic.to_double() / parts.to_double()
    }
    // Both layouts have identical length, so require explicit producer selection.
    let trailing = id == 5 && eccodes_grid5
    let start = at + (if trailing { 48 } else { required })
    let read = i => signed_magnitude(b, start + 4 * i, 4).to_double() * unit
    for i in 0..<(columns + rows) {
      if unsigned(b, start + 4 * i, 4) == 4294967295UL ||
        read(i).abs() > (if i < columns { 360.0 } else { 90.0 }) {
        raise Invalid(start + 4 * i, "invalid variable coordinate")
      }
    }
    let rotate = if id == 5 {
      rotation(b, if trailing { at + span.length - 12 } else { at + 48 }, unit)
    } else {
      (lat, lon) => (lat, normalize_longitude(lon))
    }
    let coordinates = (row, column) => rotate(read(columns + row), read(column))
    return { axes, coordinates, }
  }
  let degrees = offset => {
    signed_magnitude(b, at + offset, 4).to_double() / 1000000.0
  }
  let lat = degrees(38)
  let lon = degrees(42)
  let standard = degrees(if id == 140 { 46 } else { 47 })
  if lat.abs() > 90.0 || lon.abs() > 360.0 || standard.abs() > 90.0 {
    raise Invalid(at + 38, "projection angles out of range")
  }
  let radius = projected_sphere(b, at)
  let pos = at + (if id == 10 { 64 } else { 55 })
  let x = unsigned(b, pos, 4)
  let y = unsigned(b, pos + 4, 4)
  if x == 4294967295UL ||
    y == 4294967295UL ||
    (columns > 1 && x == 0UL) ||
    (rows > 1 && y == 0UL) {
    raise Invalid(pos, "invalid grid spacing")
  }
  let dx = x.to_double() * (if (scan & 128) == 0 { 0.001 } else { -0.001 })
  let dy = y.to_double() * (if (scan & 64) == 0 { -0.001 } else { 0.001 })
  if id == 140 {
    let origin = degrees(50)
    if origin.abs() > 360.0 {
      raise Invalid(at + 50, "invalid central longitude")
    }
    // Lambert azimuthal equal area, normalized to the unit sphere.
    let sin0 = @math.sin(standard * RAD)
    let cos0 = @math.cos(standard * RAD)
    let delta = normalize_longitude(lon - origin) * RAD
    let a = @math.cos(lat * RAD) * @math.cos(delta)
    let b = @math.sin(lat * RAD)
    let denom = 1.0 + sin0 * b + cos0 * a
    if denom <= 1.0e-14 {
      raise Invalid(at + 38, "first point at projection antipode")
    }
    let scale = (2.0 / denom).sqrt()
    let x0 = scale * @math.cos(lat * RAD) * @math.sin(delta)
    let y0 = scale * (cos0 * b - sin0 * a)
    let u = dx / radius
    let v = dy / radius
    // The disk is convex, so checking all four corners covers the rectangle.
    for i in [0, columns - 1] {
      for j in [0, rows - 1] {
        let xx = x0 + i.to_double() * u
        let yy = y0 + j.to_double() * v
        if xx * xx + yy * yy >= 4.0 {
          raise Invalid(at + 55, "grid outside Lambert azimuthal disk")
        }
      }
    }
    let coordinates = (r : Int32, c : Int32) => {
      let xx = x0 + c.to_double() * u
      let yy = y0 + r.to_double() * v
      let d = xx * xx + yy * yy
      let cos_c = 1.0 - d / 2.0
      let f = (1.0 - d / 4.0).sqrt()
      let east = xx * f
      let north = cos_c * sin0 + yy * f * cos0
      let front = cos_c * cos0 - yy * f * sin0
      (
        @math.atan2(north, (east * east + front * front).sqrt()) / RAD,
        normalize_longitude(origin + @math.atan2(east, front) / RAD),
      )
    }
    return { axes, coordinates, }
  }
  if id == 10 {
    if degrees(60) != 0.0 || lat.abs() >= 90.0 || standard.abs() >= 90.0 {
      raise Unsupported(at, "expected unrotated Mercator away from the poles")
    }
    let scale = radius * @math.cos(standard * RAD)
    let y0 = @math.ln(@math.tan(PI / 4.0 + lat * RAD / 2.0))
    let coordinates = (r : Int32, c : Int32) => {
      let phi = 2.0 * @math.atan(@math.exp(y0 + r.to_double() * dy / scale)) -
        PI / 2.0
      (phi / RAD, normalize_longitude(lon + c.to_double() * dx / scale / RAD))
    }
    return { axes, coordinates, }
  }
  let orientation = degrees(51)
  let flag = byte_at(b, at + 63)
  if (flag & 127) != 0 || orientation.abs() > 360.0 {
    raise Unsupported(at + 63, "invalid orientation or bipolar projection")
  }
  let sign = if (flag & 128) == 0 { 1.0 } else { -1.0 }
  let delta = normalize_longitude(lon - orientation) * RAD
  let t = (a : Double) => @math.tan(PI / 4.0 - a * RAD / 2.0)
  let (cone, scale) = if id == 20 {
    (1.0, radius * (1.0 + @math.sin(standard.abs() * RAD)))
  } else {
    let a = sign * degrees(65)
    let b2 = sign * degrees(69)
    if a.abs() >= 90.0 ||
      b2.abs() >= 90.0 ||
      a + b2 <= 0.0 ||
      (degrees(73) != 0.0 && degrees(73) != -90.0) ||
      degrees(77) != 0.0 {
      raise Unsupported(at + 65, "invalid or rotated Lambert cone")
    }
    let n = if a == b2 {
      @math.sin(a * RAD)
    } else {
      @math.ln(@math.cos(a * RAD) / @math.cos(b2 * RAD)) /
      @math.ln(t(a) / t(b2))
    }
    (n, radius * @math.cos(a * RAD) / (n * @math.pow(t(a), n)))
  }
  if lat * sign <= -90.0 || !(cone > 0.0 && scale > 0.0) {
    raise Invalid(at, "singular projection")
  }
  let rho = scale * @math.pow(t(sign * lat), cone)
  let x0 = rho * @math.sin(cone * delta)
  let y0 = rho * @math.cos(cone * delta)
  let coordinates = (r : Int32, c : Int32) => {
    let u = x0 + dx * c.to_double()
    let v = y0 - sign * dy * r.to_double()
    let length = (u * u + v * v).sqrt()
    let phi = PI / 2.0 - 2.0 * @math.atan(@math.pow(length / scale, 1.0 / cone))
    (
      sign * phi / RAD,
      normalize_longitude(orientation + @math.atan2(u, v) / (cone * RAD)),
    )
  }
  { axes, coordinates, }
}

///|
fn Archive::visit_projected(
  self : Archive,
  index : Int32,
  span : Span,
  id : Int32,
  bounds : Bounds,
  max_points : Int32,
  emit : (Sample) -> Unit,
  validate_only : Bool,
) -> Unit raise GribError {
  let projection = projected_grid(self.eccodes_grid5, self.bytes, span, id)
  let values = self.decode_scan(index)
  if validate_only {
    return
  }
  let cursor = values.difference.map(_ => difference_cursor())
  let mut remaining = max_points
  for row in 0..<projection.axes.rows {
    for column in 0..<projection.axes.columns {
      let (latitude, longitude) = (projection.coordinates)(row, column)
      if inside_projected(bounds, latitude, longitude) {
        if remaining == 0 {
          raise Unsupported(span.offset, "window exceeds point limit")
        }
        remaining -= 1
        let value = values.read_value(
          projection.axes.scan_index(row, column),
          cursor,
        )
        emit({ row, column, latitude, longitude, value, })
      }
    }
  }
}

///|
fn inside_projected(
  bounds : Bounds,
  latitude : Double,
  longitude : Double,
) -> Bool {
  if latitude < bounds.south - 1.0e-9 || latitude > bounds.north + 1.0e-9 {
    return false
  }
  let east = if bounds.east < bounds.west {
    bounds.east + 360.0
  } else {
    bounds.east
  }
  let check = if longitude < bounds.west - 1.0e-9 {
    longitude + 360.0
  } else {
    longitude
  }
  check <= east + 1.0e-9
}
