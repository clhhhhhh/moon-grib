///|
extern "js" fn read_input() -> Bytes =
  #| () => require("node:fs").readFileSync(0)

///|
extern "js" fn write_output(bytes : Bytes) -> Unit =
  #| bytes => process.stdout.write(bytes)

///|
/// One field per message. Relabel parameter 0 to 1 without repacking values.
fn main raise {
  let archive = @grib.open_archive(
    read_input(),
    jpeg_decoder=@grib.openjpeg_decode,
  )
  if @env.args()[2:] is ["--ieee"] {
    for i in 0..<archive.field_count() {
      write_output(archive.repack_ieee(i))
    }
    return
  }
  if @env.args()[2:] is ["--ensemble"] {
    fn code(value : Int32?) -> Int32 {
      value.unwrap_or(-1)
    }
    for i in 0..<archive.field_count() {
      match archive.ensemble_product(i) {
        Some(Member(t, n, size)) =>
          println("M,\{code(t)},\{code(n)},\{code(size)}")
        Some(LargeMember(t, n, size)) => {
          let member_id = n.map(x => x.to_string()).unwrap_or("-1")
          let total = size.map(x => x.to_string()).unwrap_or("-1")
          println("L,\{code(t)},\{member_id},\{total}")
        }
        Some(Derived(t, size)) => println("D,\{code(t)},\{code(size)}")
        None => println("-")
      }
    }
    return
  }
  if @env.args()[2:] is ["--windows"] {
    let bounds : @grib.Bounds = {
      west: -180.0,
      east: 180.0,
      south: -90.0,
      north: 90.0,
    }
    for i in 0..<archive.field_count() {
      let m = archive.metadata(i)
      let samples = archive.window(i, bounds)
      println("\{m.product_template},\{m.packing_template},\{samples.length()}")
      println(@grib.samples_csv(samples))
    }
    return
  }
  let mut stop = 0
  for i in 0..<archive.field_count() {
    let field = archive.field(i)
    if field.message.offset < stop {
      raise @grib.Invalid(
        field.message.offset,
        "expected single-field messages",
      )
    }
    stop = field.message.offset + field.message.length
    write_output(archive.replace_template_scalar(i, 4, 11, 1UL))
  }
}
