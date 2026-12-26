///|
/// Fixed octets from WMO v37, counted from one within the section.
/// Raw bits preserve missing values, sign flags and floating-point encodings.
pub(all) struct TemplateScalar {
  octet : Int32
  width : Int32
  raw : UInt64
}

///|
fn template_span(
  field : Field,
  section : Int32,
) -> (Span, Int32) raise GribError {
  match section {
    3 => (field.grid_definition, 12)
    4 => (field.product_definition, 7)
    5 => (field.representation, 9)
    _ => raise Invalid(section, "expected section 3, 4 or 5")
  }
}

///|
/// Only fixed positions are returned. A template may have an opaque tail.
pub fn Archive::template_scalars(
  self : Archive,
  index : Int32,
  section : Int32,
) -> Array[TemplateScalar] raise GribError {
  let (span, id_offset) = template_span(self.field(index), section)
  let id = u16(self.bytes, span.offset + id_offset)
  guard scalar_layout(section, id) is Some(layout) else {
    raise Unsupported(span.offset, "unknown WMO template layout")
  }
  let length = if section == 4 {
    span.length - u16(self.bytes, span.offset + 5) * 4
  } else {
    span.length
  }
  let result = []
  for i in 0..<(layout.length() / 2) {
    let offset = byte_at(layout, 2 * i)
    let width = byte_at(layout, 2 * i + 1)
    if offset + width > length {
      raise Invalid(span.offset, "fixed template field exceeds section")
    }
    result.push(TemplateScalar::{
      octet: offset + 1,
      width,
      raw: unsigned(self.bytes, span.offset + offset, width),
    })
  }
  result
}

///|
/// Return the containing message with one raw scalar changed. Shared sections
/// affect all fields that reference them. The caller checks semantic constraints.
pub fn Archive::replace_template_scalar(
  self : Archive,
  index : Int32,
  section : Int32,
  octet : Int32,
  raw : UInt64,
) -> Bytes raise GribError {
  let field = self.field(index)
  let (span, _) = template_span(field, section)
  for scalar in self.template_scalars(index, section) {
    if scalar.octet != octet {
      continue
    }
    if scalar.width < 8 && raw >> (8 * scalar.width) != 0UL {
      raise Invalid(octet, "value does not fit fixed field")
    }
    let at = span.offset + (octet - 1)
    let stop = field.message.offset + field.message.length
    let out = BinaryWriter::{ bytes: [], }
    out.literal(self.bytes[field.message.offset:at].to_owned())
    for i in 0..<scalar.width {
      out.octet(((raw >> (8 * (scalar.width - i - 1))) & 255UL).to_int())
    }
    out.literal(self.bytes[at + scalar.width:stop].to_owned())
    return Bytes::from_array(out.bytes[:])
  }
  raise Invalid(octet, "not the start of a fixed template field")
}
