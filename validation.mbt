///|
pub(all) enum FieldStatus {
  Ready
  Malformed(Int32, String)
  UnsupportedField(Int32, String)
}

///|
pub(all) struct FieldDiagnostic {
  index : Int32
  result : FieldStatus
}

///|
pub fn Archive::validate(
  self : Archive,
  decode_values~ : Bool = false,
) -> Array[FieldDiagnostic] {
  let diagnostics : Array[FieldDiagnostic] = []
  for index in 0..<self.field_count() {
    let result = try {
      let metadata = self.metadata(index)
      let field = self.field(index)
      // A code can be reassigned between master table versions. Restrict
      // reserved-code checks to the exact table used to build our index.
      if byte_at(self.bytes, field.identification.offset + 9) == 37 {
        validate_v37(metadata, field)
      }
      ignore(self.aggregation_interval(index))
      ignore(self.ensemble_product(index))
      if metadata.packing_template == 53 {
        ignore(self.decode_bifourier(index))
      } else if metadata.packing_template == 50 ||
        metadata.packing_template == 51 {
        let field = self.decode_spectral(index)
        if decode_values {
          for i in 0..<field.coefficient_count() {
            ignore(field.coefficient(i))
          }
        }
      } else {
        self.visit_grid_window(
          index,
          { west: -180.0, east: 180.0, south: -90.0, north: 90.0, },
          2147483647,
          _ => (),
          validate_only=!decode_values,
        )
      }
      Ready
    } catch {
      Invalid(offset, reason) => Malformed(offset, reason)
      Unsupported(offset, reason) => UnsupportedField(offset, reason)
    }
    diagnostics.push({ index, result, })
  }
  diagnostics
}

///|
pub fn FieldDiagnostic::json(self : FieldDiagnostic) -> Json {
  let fields = Map([("field", number(self.index))])
  match self.result {
    Ready => fields.set("status", Json::string("ready"))
    Malformed(at, reason) => {
      fields.set("status", Json::string("malformed"))
      fields.set("offset", number(at))
      fields.set("reason", Json::string(reason))
    }
    UnsupportedField(at, reason) => {
      fields.set("status", Json::string("unsupported"))
      fields.set("offset", number(at))
      fields.set("reason", Json::string(reason))
    }
  }
  Json::object(fields)
}

///|
fn validate_v37(m : Metadata, field : Field) -> Unit raise GribError {
  let (discipline, category, parameter) = m.variable.code_status()
  if discipline == Some(Reserved) ||
    category == Some(Reserved) ||
    parameter == Some(Reserved) {
    raise Invalid(
      field.product_definition.offset,
      "reserved v37 discipline, category or parameter",
    )
  }
  let grid = m.grid_template
  let drt = m.packing_template
  if code_status("3.1", grid) == Some(Reserved) ||
    code_status("4.0", m.product_template) == Some(Reserved) ||
    code_status("5.0", drt) == Some(Reserved) {
    raise Invalid(field.message.offset, "reserved v37 template number")
  }
  if code_status("3.1", grid) == Some(Assigned) &&
    code_status("5.0", drt) == Some(Assigned) {
    let spherical = grid >= 50 && grid <= 53
    let fourier = grid >= 61 && grid <= 63
    if ((drt == 50 || drt == 51) && !spherical) || (drt == 53 && !fourier) {
      raise Invalid(
        field.representation.offset + 9,
        "spectral packing and grid disagree",
      )
    }
  }
}
