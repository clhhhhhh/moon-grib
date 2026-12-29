///|
extern "js" fn read_bytes(path : String) -> Bytes? =
  #| path => {
  #|   try {
  #|     const fs = require("node:fs");
  #|     const stat = fs.statSync(path);
  #|     if (!stat.isFile() || stat.size > 536870912) return undefined;
  #|     return fs.readFileSync(path);
  #|   } catch (_) { return undefined; }
  #| }

///|
extern "js" fn report_error(message : String) -> Unit =
  #| message => { console.error(message); process.exitCode = 2; }

///|
fn load(
  path : String,
  eccodes_grid5~ : Bool = false,
) -> @grib.Archive raise @grib.GribError {
  match read_bytes(path) {
    Some(bytes) =>
      @grib.open_archive(
        bytes,
        padded_records=true,
        eccodes_grid5~,
        jpeg_decoder=@grib.openjpeg_decode,
      )
    None =>
      raise @grib.Invalid(0, "could not read a regular file up to 512 MiB")
  }
}

///|
fn parse_index(text : String) -> Int32 raise @grib.GribError {
  @string.parse_int(text[:]) catch {
    _ => raise @grib.Invalid(0, "field index must be an integer")
  }
}

///|
fn parse_numeric(text : String) -> Double raise @grib.GribError {
  @string.parse_double(text[:]) catch {
    _ => raise @grib.Invalid(0, "coordinate must be a decimal number")
  }
}

///|
fn main {
  let args = @env.args()
  try {
    match args[2:] {
      ["range-inventory", path] => range_inventory(path)
      ["scan-values", path, index] => {
        let scan = load(path).decode_scan(parse_index(index))
        println("index,value")
        for i in 0..<scan.length() {
          let value = scan.at(i).map(v => v.to_string()).unwrap_or("")
          println(i.to_string() + "," + value)
        }
      }
      ["set-scalar", path, index, section, octet, raw] => {
        let value = @string.parse_uint64(raw[:]) catch {
          _ => raise @grib.Invalid(0, "expected unsigned raw value")
        }
        write_bytes_stdout(
          load(path).replace_template_scalar(
            parse_index(index),
            parse_index(section),
            parse_index(octet),
            value,
          ),
        )
      }
      ["scalars", path, index, section] => {
        println("octet,width,raw")
        for
          item in load(path).template_scalars(
            parse_index(index),
            parse_index(section),
          ) {
          println(
            item.octet.to_string() +
            "," +
            item.width.to_string() +
            "," +
            item.raw.to_string(),
          )
        }
      }
      ["extract-message", path, index] =>
        extract_message(path, parse_index(index))
      ["field-span", path, index] => print_field_span(path, parse_index(index))
      ["inventory", path] => {
        let archive = load(path)
        for i in 0..<archive.field_count() {
          println(archive.metadata(i).json().stringify())
        }
      }
      ["spectral", path, index] => {
        let archive = load(path)
        let id = parse_index(index)
        if archive.metadata(id).packing_template == 53 {
          let values = archive.decode_bifourier(id)
          println("index,coefficient")
          for i, v in values {
            println(i.to_string() + "," + v.to_string())
          }
          return
        }
        let field = archive.decode_spectral(id)
        println("index,coefficient")
        for i in 0..<field.coefficient_count() {
          println(i.to_string() + "," + field.coefficient(i).to_string())
        }
      }
      [
        "window"
        | "window-eccodes"
        | "stats"
        | "range-window"
        | "scan-window" as command,
        path,
        index,
        west,
        south,
        east,
        north,
      ] => {
        let bounds = coordinates(west, south, east, north)
        let field_index = parse_index(index)
        if command == "range-window" {
          range_window(path, field_index, bounds)
        } else if command == "window" || command == "window-eccodes" {
          write_stdout(
            @grib.samples_csv(
              load(path, eccodes_grid5=command == "window-eccodes").window(
                field_index, bounds,
              ),
            ),
          )
        } else {
          let field = load(path).decode(field_index)
          if command == "stats" {
            println(field.statistics(bounds).json().stringify())
          } else {
            let samples = field.scan_window(bounds)
            write_stdout(@grib.samples_csv(samples))
          }
        }
      }
      ["estimate", path, index, lat, lon, mode] =>
        estimate_at(path, index, lat, lon, mode)
      ["profile", path, index, lat1, lon1, lat2, lon2, size, mode] =>
        profile_at(path, index, lat1, lon1, lat2, lon2, size, mode)
      ["compare", left, li, right, ri, west, south, east, north, tolerance] =>
        report_comparison(
          left,
          li,
          right,
          ri,
          coordinates(west, south, east, north),
          tolerance,
        )
      ["select", path, discipline, category, parameter, level] =>
        search_inventory(path, discipline, category, parameter, level)
      ["point-series", path, d, c, p, lat, lon, start, end, mode] =>
        point_series(path, d, c, p, lat, lon, start, end, mode)
      ["regional-series", path, d, c, p, west, south, east, north, start, end] =>
        regional_series(
          path,
          d,
          c,
          p,
          coordinates(west, south, east, north),
          start,
          end,
        )
      ["interval", path, "all"] => {
        let archive = load(path)
        for i in 0..<archive.field_count() {
          let result = archive.aggregation_interval(i)
          println(
            result
            .map(value => value.json())
            .unwrap_or(Json::null())
            .stringify(),
          )
        }
      }
      ["interval", path, index] => print_interval(path, index)
      ["raster", path, index, west, south, east, north, format] =>
        print_raster(path, index, coordinates(west, south, east, north), format)
      [
        "resample",
        path,
        index,
        rows,
        columns,
        north,
        west,
        dy,
        dx,
        mode,
        format,
      ] =>
        resample_raster(
          path, index, rows, columns, north, west, dy, dx, mode, format,
        )
      ["area-stats", path, index, west, south, east, north] => {
        let field = load(path).decode(parse_index(index))
        println(
          field
          .area_statistics(coordinates(west, south, east, north))
          .json()
          .stringify(),
        )
      }
      ["verify", path] =>
        for diagnostic in load(path).validate(decode_values=true) {
          println(diagnostic.json().stringify())
          if !(diagnostic.result is @grib.Ready) {
            report_error("field verification failed")
          }
        }
      ["point", path, index, row, column] =>
        println(
          load(path)
          .decode(parse_index(index))
          .at(parse_index(row), parse_index(column))
          .json()
          .stringify(),
        )
      _ =>
        raise @grib.Invalid(
          0, "Usage: resample FILE FIELD ROWS COLUMNS NORTH WEST DY DX MODE FORMAT | area-stats FILE FIELD WEST SOUTH EAST NORTH | point-series FILE DISC CAT PARAM LAT LON START END MODE | regional-series FILE DISC CAT PARAM WEST SOUTH EAST NORTH START END | interval FILE FIELD | raster FILE FIELD WEST SOUTH EAST NORTH FORMAT | spectral FILE FIELD | inventory FILE | range-inventory FILE | extract-message FILE FIELD | field-span FILE FIELD | select FILE DISCIPLINE CATEGORY PARAMETER LEVEL | estimate FILE FIELD LAT LON MODE | profile FILE FIELD LAT1 LON1 LAT2 LON2 POINTS MODE | compare LEFT LFIELD RIGHT RFIELD WEST SOUTH EAST NORTH TOLERANCE | verify FILE | point FILE FIELD ROW COLUMN | window|stats|range-window|scan-window FILE FIELD WEST SOUTH EAST NORTH",
        )
    }
  } catch {
    @grib.Invalid(offset, reason) =>
      report_error("invalid at " + offset.to_string() + " " + reason)
    @grib.Unsupported(offset, reason) =>
      report_error("unsupported at " + offset.to_string() + " " + reason)
  }
}
