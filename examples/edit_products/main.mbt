///|
extern "js" fn read_input() -> Bytes =
  #| () => require("node:fs").readFileSync(0)

///|
extern "js" fn write_output(bytes : Bytes) -> Unit =
  #| bytes => process.stdout.write(bytes)

///|
/// One field per message. Relabel parameter 0 to 1 without repacking values.
fn main raise {
  let archive = @grib.open_archive(read_input())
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
