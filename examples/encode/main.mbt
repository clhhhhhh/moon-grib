///|
extern "js" fn write_stdout(bytes : Bytes) -> Unit =
  #| bytes => process.stdout.write(bytes)

///|
extern "js" fn read_grid() -> Bytes =
  #| () => require('node:fs').readFileSync(0)

///|
fn main raise {
  let grid : @grib.RegularGridSpec = {
    rows: 2,
    columns: 3,
    latitude_microdegrees: 40000000,
    longitude_microdegrees: 100000000,
    i_increment_microdegrees: 1000000,
    j_increment_microdegrees: -1000000,
  }
  let product : @grib.ProductSpec = {
    variable: { discipline: 0, category: 0, parameter: 0, },
    reference: {
      year: 2024,
      month: 2,
      day: 28,
      hour: 23,
      minute: 0,
      second: 0,
    },
    centre: 98,
    subcentre: 0,
    forecast_unit: 1,
    forecast_offset: 2,
    level_kind: 103,
    level_value: Some(2),
  }
  if @env.args()[2:] is ["--precision"] {
    write_stdout(
      @grib.encode_ieee32(grid, product, [
        Some(-2.25),
        None,
        Some(0.1),
        Some(0.0),
        Some(12.75),
        Some(1.0e-40),
      ]),
    )
    for width in 2..<33 {
      write_stdout(
        @grib.encode_level_runs_bits(
          grid,
          product,
          1,
          [15U, 40U],
          [Some(1), Some(1), None, Some(2), Some(2), Some(2)],
          width,
        ),
      )
    }
    return
  }
  if @env.args()[2:] is ["--bifourier"] || @env.args()[2:] is ["--bifourier64"] {
    let section = read_grid()
    let values = Array::makei(48, i => (i - 24).to_double() / 4.0)
    write_stdout(
      @grib.encode_bifourier(
        section,
        product,
        { n: 1, m: 1, shape: 77, unpack_axes: true, laplacian_micro: 1000000, },
        values,
        double_subset=@env.args()[2:] is ["--bifourier64"],
      ),
    )
    return
  }
  if @env.args()[2:] is ["--png-widths"] {
    for width in 1..<33 {
      let high = 1U << (width - 1)
      write_stdout(
        @grib.encode_png(
          grid,
          product,
          { binary_scale: 0, decimal_scale: 0, },
          [
            Some(0U),
            None,
            Some(1U),
            Some(high),
            Some(high - 1U),
            Some(high | 1U),
          ],
        ),
      )
    }
    return
  }
  if @env.args()[2:] is ["--jpeg"] {
    write_stdout(
      @grib.encode_jpeg2000(
        grid,
        product,
        { binary_scale: -1, decimal_scale: 0, },
        [Some(550U), None, Some(552U), Some(554U), Some(556U), Some(558U)],
        @grib.openjpeg_encode,
      ),
    )
    return
  }
  if @env.args()[2:] is ["--grouped"] {
    let wide = { ..grid, columns: 73, }
    let values : Array[UInt32?] = Array::makei(146, i => {
      if i % 17 == 1 {
        None
      } else if i < 70 {
        Some(550U)
      } else {
        Some((500 + i * i % 91).reinterpret_as_uint())
      }
    })
    for order in 0..<3 {
      write_stdout(
        @grib.encode_grouped(
          wide,
          product,
          { binary_scale: -1, decimal_scale: 0, },
          values,
          order~,
        ),
      )
    }
    return
  }
  if @env.args()[2:] is ["--complex-spectral"] ||
    @env.args()[2:] is ["--complex-spectral64"] {
    write_stdout(
      @grib.encode_spectral_complex(
        2,
        1,
        product,
        [42.125, 0.0, -1.5, 0.0, 3.5, 0.0, 1.25, 0.5, -4.0, 2.0, 6.0, -1.5],
        laplacian_micro=1000000,
        double_subset=@env.args()[2:] is ["--complex-spectral64"],
      ),
    )
    return
  }
  if @env.args()[2:] is ["--spectral"] {
    write_stdout(
      @grib.encode_spectral_simple(
        1,
        product,
        { binary_scale: -1, decimal_scale: 0, },
        42.125,
        [0U, 1U, 15U, 0U, 21U],
      ),
    )
    return
  }
  let simple = @grib.encode_simple(
    grid,
    product,
    { binary_scale: -1, decimal_scale: 0, },
    [Some(550U), None, Some(552U), Some(554U), Some(556U), Some(558U)],
  )
  let ieee = @grib.encode_ieee(grid, product, [
    Some(275.0),
    None,
    Some(276.0),
    Some(277.0),
    Some(278.0),
    Some(279.0),
  ])
  let levels = @grib.encode_level_runs(grid, product, -1, [2U, 3U], [
    Some(1),
    None,
    Some(2),
    Some(2),
    Some(2),
    Some(1),
  ])
  let png = @grib.encode_png(
    grid,
    product,
    { binary_scale: -1, decimal_scale: 0, },
    [Some(550U), None, Some(552U), Some(554U), Some(556U), Some(558U)],
  )
  let ccsds = @grib.encode_ccsds(
    grid,
    product,
    { binary_scale: -1, decimal_scale: 0, },
    [Some(550U), None, Some(552U), Some(554U), Some(556U), Some(558U)],
  )
  write_stdout(simple + ieee + levels + png + ccsds)
}
