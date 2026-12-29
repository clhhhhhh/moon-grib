///|
/// Point clouds are returned in scan order. Column is the zero-based point index.
pub fn Archive::located_window(
  self : Archive,
  index : Int32,
  section3 : Bytes,
  coordinates : Array[(Double, Double)],
  bounds : Bounds,
  max_points~ : Int32 = 1000000,
) -> Array[Sample] raise GribError {
  let span = self.field(index).grid_definition
  let id = u16(self.bytes, span.offset + 12)
  if id != 100 && id != 101 {
    raise Unsupported(span.offset, "expected triangular or unstructured mesh")
  }
  if span.length != (if id == 100 { 38 } else { 35 }) ||
    section3.length() != span.length {
    raise Invalid(span.offset, "invalid mesh definition length")
  }
  for j in 0..<span.length {
    if section3[j] != self.bytes[span.offset + j] {
      raise Invalid(span.offset + j, "coordinate mesh identity mismatch")
    }
  }
  let n = coordinates.length()
  if unsigned(section3, 6, 4) != n.to_uint64() ||
    (id == 100 && unsigned(section3, 34, 4) != n.to_uint64()) {
    raise Invalid(span.offset, "mesh coordinate count mismatch")
  }
  validate_bounds(bounds)
  if max_points < 0 {
    raise Invalid(span.offset, "negative point limit")
  }
  let values = self.decode_scan(index)
  let cursor = values.difference.map(_ => difference_cursor())
  let result = []
  for i in 0..<n {
    let (latitude, lon) = coordinates[i]
    if !(latitude.abs() <= 90.0 && lon.abs() <= 360.0) {
      raise Invalid(i, "invalid mesh point")
    }
    let longitude = normalize_longitude(lon)
    if inside_projected(bounds, latitude, longitude) {
      if result.length() >= max_points {
        raise Unsupported(i, "window exceeds point limit")
      }
      result.push(Sample::{
        row: 0,
        column: i,
        latitude,
        longitude,
        value: values.read_value(i, cursor),
      })
    }
  }
  result
}

///|
fn healpix_position(n : Int32, nested : Bool, i : Int32) -> (Double, Double) {
  let cap = 2 * n * (n - 1)
  let (ring, angle) = if nested {
    let face = i / (n * n)
    let mut bits = i % (n * n)
    let mut x = 0
    let mut y = 0
    let mut stride = 1
    while bits > 0 {
      x += stride * (bits % 2)
      y += stride * (bits / 2 % 2)
      bits /= 4
      stride *= 2
    }
    let ring = (2 + face / 4) * n - x - y - 1
    let nr = if ring < n {
      ring
    } else if ring > 3 * n {
      4 * n - ring
    } else {
      n
    }
    let phase = 2 * (face % 4) + (if face / 4 == 1 { 0 } else { 1 })
    (ring, 45.0 * (phase.to_double() + (x - y).to_double() / nr.to_double()))
  } else if i < cap || i >= 12 * n * n - cap {
    let south = i >= cap
    let j = if south { 12 * n * n - 1 - i } else { i }
    let r = ((1.0 + (1.0 + 2.0 * j.to_double()).sqrt()) / 2.0).to_int()
    let a = (j - 2 * r * (r - 1)).to_double() + 0.5
    (
      if south {
        4 * n - r
      } else {
        r
      },
      (if south { -90.0 } else { 90.0 }) * a / r.to_double(),
    )
  } else {
    let ring = n + (i - cap) / (4 * n)
    let phase = if (ring + n) % 2 == 0 { 0.5 } else { 0.0 }
    (ring, 90.0 * (((i - cap) % (4 * n)).to_double() + phase) / n.to_double())
  }
  let r = ring.to_double() / n.to_double()
  let z = if r < 1.0 {
    1.0 - r * r / 3.0
  } else if r > 3.0 {
    (4.0 - r) * (4.0 - r) / 3.0 - 1.0
  } else {
    (2.0 - r) * 2.0 / 3.0
  }
  (@math.atan2(z, (1.0 - z * z).sqrt()) / RAD, angle)
}

///|
fn healpix_grid(b : Bytes, span : Span) -> Projection raise GribError {
  let at = span.offset
  if span.length != 42 {
    raise Invalid(at, "invalid HEALPix definition length")
  }
  let n = bounded_int(unsigned(b, at + 31, 4), at + 31)
  let points = bounded_int(unsigned(b, at + 6, 4), at + 6)
  let order = byte_at(b, at + 40)
  if n < 1 ||
    n > 13377 ||
    12 * n * n != points ||
    (order == 1 && (n & (n - 1)) != 0) {
    raise Invalid(at, "HEALPix dimensions or ordering")
  }
  if order > 1 || byte_at(b, at + 39) != 4 || byte_at(b, at + 41) != 0 {
    raise Unsupported(at, "HEALPix requires pixel centres and scan 0")
  }
  let origin = signed_magnitude(b, at + 35, 4).to_double() / 1000000.0
  let axes : Grid = {
    rows: 1,
    columns: points,
    points,
    first_latitude: 0.0,
    first_longitude: 0.0,
    latitude_step: 0.0,
    longitude_step: 0.0,
    latitudes: None,
    column_major: false,
    alternating: false,
  }
  let coordinates = (_row : Int32, i : Int32) => {
    let (lat, lon) = healpix_position(n, order == 1, i)
    (lat, normalize_longitude(lon + origin - 45.0))
  }
  { axes, coordinates, }
}

///|
/// Resolve local east/north/front unit vectors in the geographic frame.
fn local_frame(
  lat : Double,
  lon : Double,
) -> (Double, Double, Double) -> (Double, Double) {
  let s = @math.sin(lat * RAD)
  let c = @math.cos(lat * RAD)
  (east, north, front) => {
    let x = front * c - north * s
    let z = front * s + north * c
    (
      @math.atan2(z, (x * x + east * east).sqrt()) / RAD,
      normalize_longitude(lon + @math.atan2(east, x) / RAD),
    )
  }
}

///|
fn view_grid(b : Bytes, span : Span, id : Int32) -> Projection raise GribError {
  let at = span.offset
  let radial = id == 120
  let required = if radial { 39 } else if id == 90 { 80 } else { 57 }
  if span.length < required {
    raise Invalid(at, "truncated view grid")
  }
  fn u(offset : Int32) -> Double {
    unsigned(b, at + offset, 4).to_double()
  }
  let pos = if radial { 14 } else { 30 }
  let columns = bounded_int(unsigned(b, at + pos, 4), at + pos)
  let rows = bounded_int(unsigned(b, at + pos + 4, 4), at + pos + 4)
  let points = bounded_int(unsigned(b, at + 6, 4), at + 6)
  if points == 0 ||
    rows.to_int64() * columns.to_int64() != points.to_int64() ||
    (radial && 39L + 4L * rows.to_int64() != span.length.to_int64()) {
    raise Invalid(at, "inconsistent view dimensions")
  }
  let scan = byte_at(b, at + (if id == 90 { 63 } else { required - 1 }))
  if (scan & 15) != 0 || (radial && scan != 0) {
    raise Unsupported(at, "unsupported view scan")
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
  let lat = signed_magnitude(b, at + pos + 8, 4).to_double() / 1000000.0
  let lon = signed_magnitude(b, at + pos + 12, 4).to_double() / 1000000.0
  if lat.abs() > 90.0 || lon.abs() > 360.0 {
    raise Invalid(at, "invalid view centre")
  }
  let frame = local_frame(lat, lon)
  let dx = if (scan & 128) == 0 { 1.0 } else { -1.0 }
  let dy = if (scan & 64) == 0 { -1.0 } else { 1.0 }
  if radial {
    if u(30) == 0.0 || u(30) == 4294967295.0 || u(34) == 4294967295.0 {
      raise Invalid(at, "invalid bin spacing")
    }
    let angles : Array[Double] = []
    for row in 0..<rows {
      let p = at + 39 + 4 * row
      let start = u16(b, p)
      let width = signed_magnitude(b, p + 2, 2)
      if start > 3600 || unsigned(b, p + 2, 2) == 65535UL {
        raise Invalid(p, "invalid radial azimuth")
      }
      angles.push((start.to_double() / 10.0 + width.to_double() / 200.0) * RAD)
    }
    let coordinates = (r : Int32, c : Int32) => {
      let a = (u(34) + (c.to_double() + 0.5) * u(30)) / 6371229.0
      frame(
        @math.sin(a) * @math.sin(angles[r]),
        @math.sin(a) * @math.cos(angles[r]),
        @math.cos(a),
      )
    }
    return { axes, coordinates, }
  }
  if u(47) == 0.0 ||
    u(51) == 0.0 ||
    u(47) == 4294967295.0 ||
    u(51) == 4294967295.0 {
    raise Invalid(at, "invalid view spacing")
  }
  if id == 110 {
    let radius = projected_sphere(b, at)
    if byte_at(b, at + 55) != 0 {
      raise Unsupported(at, "unsupported azimuthal centre flag")
    }
    let coordinates = (r : Int32, c : Int32) => {
      let x = (c.to_double() - (columns - 1).to_double() / 2.0) *
        dx *
        u(47) /
        1000.0 /
        radius
      let y = (r.to_double() - (rows - 1).to_double() / 2.0) *
        dy *
        u(51) /
        1000.0 /
        radius
      let a = (x * x + y * y).sqrt()
      let scale = if a == 0.0 { 1.0 } else { @math.sin(a) / a }
      frame(x * scale, y * scale, @math.cos(a))
    }
    return { axes, coordinates, }
  }
  let ratio = satellite_axis_ratio(b, at)
  if ratio != 1.0 && lat != 0.0 {
    raise Unsupported(at + 38, "ellipsoid satellite requires equatorial view")
  }
  for offset in [55, 59, 72, 76] {
    if u(offset) == 4294967295.0 {
      raise Invalid(at + offset, "missing satellite grid origin")
    }
  }
  let ortho = u(68) == 4294967295.0
  let h = u(68) / 1000000.0
  if !ortho && h <= 1.0 {
    raise Invalid(at, "invalid satellite height")
  }
  if u(64) != 0.0 {
    raise Unsupported(at, "rotated satellite image")
  }
  let arc = if ortho {
    2.0
  } else {
    2.0 * @math.atan2(1.0, (h * h - 1.0).sqrt())
  }
  let coordinates = (r : Int32, c : Int32) => {
    let x = (u(72) + dx * c.to_double() - u(55) / 1000.0) * arc / u(47)
    let y = (u(76) + dy * r.to_double() - u(59) / 1000.0) * arc / u(51)
    if ortho {
      let z = 1.0 - x * x - ratio * y * y
      if z < 0.0 {
        (999.0, 0.0)
      } else {
        frame(x, y * ratio, z.sqrt())
      }
    } else {
      // Sweep y. Intersect the camera ray with X虏+Y虏+(a/b)虏 Z虏=1.
      // Evaluate the discriminant from transverse components near the limb.
      let east = @math.sin(x) * @math.cos(y)
      let north = @math.sin(y)
      let forward = @math.cos(x) * @math.cos(y)
      let transverse = east * east + ratio * north * north
      let disc = forward * forward - (h * h - 1.0) * transverse
      if disc < 0.0 ||
        forward <= 0.0 ||
        x.abs() >= PI / 2.0 ||
        y.abs() >= PI / 2.0 {
        (999.0, 0.0)
      } else {
        let t = (h * h - 1.0) / (h * forward + disc.sqrt())
        // Ellipsoidal geodetic latitude follows the surface normal.
        frame(t * east, t * north * ratio, h - t * forward)
      }
    }
  }
  { axes, coordinates, }
}

///|
/// Squared equatorial-to-polar axis ratio, WMO table 3.2.
fn satellite_axis_ratio(b : Bytes, at : Int32) -> Double raise GribError {
  fn axis(offset : Int32) -> Double raise GribError {
    let raw = unsigned(b, at + offset + 1, 4)
    if byte_at(b, at + offset) == 255 || raw == 0UL || raw == 4294967295UL {
      raise Invalid(at + offset, "invalid satellite Earth axis")
    }
    raw.to_double() * pow_int(10.0, -signed_magnitude(b, at + offset, 1))
  }
  let (major, minor) = match byte_at(b, at + 14) {
    2 => (6378160.0, 6356775.0)
    3 | 7 => (axis(20), axis(25))
    4 => (6378137.0, 6356752.314)
    5 => (6378137.0, 6356752.314245179)
    _ => {
      ignore(projected_sphere(b, at))
      return 1.0
    }
  }
  if minor > major || minor < major * 0.5 {
    raise Invalid(at + 14, "inconsistent Earth axes")
  }
  let q = major / minor
  q * q
}
