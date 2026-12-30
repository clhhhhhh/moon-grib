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
  let variant = id % 40
  if span.length < (if variant == 3 { 96 } else { 84 }) {
    raise Invalid(at, "truncated rotation")
  }
  let axes = parse_angular_axes(b, span, id - variant)
  let basic = unsigned(b, at + 38, 4)
  let unit = if basic == 0UL {
    0.000001
  } else {
    basic.to_double() / unsigned(b, at + 42, 4).to_double()
  }
  let rotate = angular_transform(b, at, id, unit)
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
  if id == 90 || id == 110 || id == 120 {
    return view_grid(b, span, id)
  }
  if id == 150 {
    return healpix_grid(b, span)
  }
  if (id >= 1 && id <= 3) || (id >= 41 && id <= 43) {
    return rotated_projection(b, span, id)
  }
  let at = span.offset
  let extended = id == 13 || id == 23 || id == 33
  let id = if extended { id - 3 } else { id }
  let required = match id {
    12 => 84
    4 => 48
    5 => 60
    10 => 72
    140 => 64
    20 => 65
    _ => 81
  }
  if span.length < required + (if extended { 16 } else { 0 }) {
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
    } else if id == 10 || id == 12 {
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
  if id == 12 {
    let radius = projected_sphere(b, at)
    let m = ieee_single(unsigned(b, at + 47, 4), at + 47)
    if m <= 0.0 || lat.abs() > 90.0 || lon.abs() > 360.0 {
      raise Invalid(at, "invalid transverse Mercator reference")
    }
    let x0 = (
        signed_magnitude(b, at + 68, 4).to_double() -
        signed_magnitude(b, at + 51, 4).to_double()
      ) /
      100.0
    let y0 = (
        signed_magnitude(b, at + 72, 4).to_double() -
        signed_magnitude(b, at + 55, 4).to_double()
      ) /
      100.0
    let dx = unsigned(b, at + 60, 4).to_double() *
      (if (scan & 128) == 0 { 0.01 } else { -0.01 })
    let dy = unsigned(b, at + 64, 4).to_double() *
      (if (scan & 64) == 0 { -0.01 } else { 0.01 })
    let coordinates = (r : Int32, c : Int32) => {
      let x = (x0 + c.to_double() * dx) / (radius * m)
      let y = lat * RAD + (y0 + r.to_double() * dy) / (radius * m)
      let sh = (@math.exp(x) - @math.exp(-x)) / 2.0
      let cy = @math.cos(y)
      (
        @math.atan2(@math.sin(y), (sh * sh + cy * cy).sqrt()) / RAD,
        normalize_longitude(lon + @math.atan2(sh, cy) / RAD),
      )
    }
    return { axes, coordinates, }
  }
  let standard = degrees(if id == 140 { 46 } else { 47 })
  if lat.abs() > 90.0 || lon.abs() > 360.0 || standard.abs() > 90.0 {
    raise Invalid(at + 38, "projection angles out of range")
  }
  let (radius, ratio) = if id == 10 || id == 20 || id == 30 {
    earth_axes(b, at)
  } else {
    (projected_sphere(b, at), 1.0)
  }
  let eccentricity = (1.0 - 1.0 / ratio).sqrt()
  fn m(deg : Double) -> Double {
    let v = eccentricity * @math.sin(deg * RAD)
    @math.cos(deg * RAD) / (1.0 - v * v).sqrt()
  }
  fn correction(phi : Double) -> Double {
    if eccentricity == 0.0 {
      return 1.0
    }
    let v = eccentricity * @math.sin(phi)
    @math.pow((1.0 - v) / (1.0 + v), eccentricity / 2.0)
  }
  fn t(deg : Double) -> Double {
    @math.tan(PI / 4.0 - deg * RAD / 2.0) / correction(deg * RAD)
  }
  fn inverse_t(value : Double) -> Double {
    let mut phi = PI / 2.0 - 2.0 * @math.atan(value)
    if eccentricity == 0.0 {
      return phi
    }
    for _ in 0..<100 {
      let next = PI / 2.0 - 2.0 * @math.atan(value * correction(phi))
      if (next - phi).abs() < 1.0e-13 {
        return next
      }
      phi = next
    }
    phi
  }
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
    let scale = radius * m(standard)
    let y0 = @math.ln(t(lat))
    let coordinates = (r : Int32, c : Int32) => {
      let phi = inverse_t(@math.exp(y0 - r.to_double() * dy / scale))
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
  if id == 31 {
    let s1 = @math.sin(degrees(65) * RAD)
    let s2 = @math.sin(degrees(69) * RAD)
    let n = (s1 + s2) / 2.0
    let k = 1.0 + s1 * s2
    if n.abs() < 1.0e-12 || degrees(65).abs() > 90.0 || degrees(69).abs() > 90.0 {
      raise Invalid(at, "invalid Albers parallels")
    }
    let rho = radius * (k - 2.0 * n * @math.sin(lat * RAD)).sqrt() / n
    let x0 = rho * @math.sin(n * delta)
    let y0 = rho * @math.cos(n * delta)
    let coordinates = (r : Int32, c : Int32) => {
      let x = (x0 + c.to_double() * dx) * n / radius
      let y = (y0 - r.to_double() * dy) * n / radius
      let s = (k - x * x - y * y) / (2.0 * n)
      (
        @math.atan2(s, (1.0 - s * s).sqrt()) / RAD,
        normalize_longitude(orientation + @math.atan2(x, y) / (n * RAD)),
      )
    }
    return { axes, coordinates, }
  }
  let (cone, scale) = if id == 20 {
    if standard.abs() == 90.0 {
      (
        1.0,
        2.0 *
        radius /
        (@math.pow(1.0 + eccentricity, 1.0 + eccentricity) *
        @math.pow(1.0 - eccentricity, 1.0 - eccentricity)).sqrt(),
      )
    } else {
      (1.0, radius * m(standard.abs()) / t(standard.abs()))
    }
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
      @math.ln(m(a) / m(b2)) / @math.ln(t(a) / t(b2))
    }
    (n, radius * m(a) / (n * @math.pow(t(a), n)))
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
    let phi = inverse_t(@math.pow(length / scale, 1.0 / cone))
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

///|
/// Invert WMO 3.2 stretching along the pole vector in model space,
/// then undo the optional rotation (3.3/3.43).
fn angular_transform(
  b : Bytes,
  at : Int32,
  id : Int32,
  unit : Double,
) -> ((Double, Double) -> (Double, Double)) raise GribError {
  let variant = id % 40
  if variant == 1 {
    return rotation(b, at + 72, unit)
  }
  let pos = at + (if variant == 3 { 84 } else { 72 })
  let phi = signed_magnitude(b, pos, 4).to_double() * unit
  let lam = signed_magnitude(b, pos + 4, 4).to_double() * unit
  let raw = unsigned(b, pos + 8, 4)
  if phi.abs() > 90.0 || lam.abs() > 360.0 || raw == 0UL || raw == 4294967295UL {
    raise Invalid(pos, "invalid stretching pole or factor")
  }
  let c = raw.to_double() / 1000000.0
  let px = @math.cos(phi * RAD) * @math.cos(lam * RAD)
  let py = @math.cos(phi * RAD) * @math.sin(lam * RAD)
  let pz = @math.sin(phi * RAD)
  let apply : (Double, Double) -> (Double, Double) = if variant == 3 {
    rotation(b, at + 72, unit)
  } else {
    (x, y) => (x, normalize_longitude(y))
  }
  (lat, lon) => {
    let x = @math.cos(lat * RAD) * @math.cos(lon * RAD)
    let y = @math.cos(lat * RAD) * @math.sin(lon * RAD)
    let z = @math.sin(lat * RAD)
    let dot = px * x + py * y + pz * z
    let shift = (c - 1.0) * (c + 1.0 + (c - 1.0) * dot)
    let a = 2.0 * c * x + shift * px
    let d = 2.0 * c * y + shift * py
    let e = 2.0 * c * z + shift * pz
    apply(@math.atan2(e, (a * a + d * d).sqrt()) / RAD, @math.atan2(d, a) / RAD)
  }
}
