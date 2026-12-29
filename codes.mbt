///|
#derive(Eq, Debug)
pub(all) enum CodeStatus {
  Assigned
  Reserved
  LocalUse
  MissingCode
  Deprecated
  Experimental
}

///|
/// WMO v37. Use 4.1.<discipline> for categories and
/// 4.2.<discipline>.<category> for parameters. None means no numeric entry.
pub fn code_status(table : String, code : Int32) -> CodeStatus? {
  lookup_v37(table, code)
}

///|
/// Flag bits are numbered from 1 (most significant bit).
pub fn flag_status(table : String, bit : Int32, set : Bool) -> CodeStatus? {
  let table = "flag." + table
  let key = table + (if set { ".1" } else { ".0" })
  match lookup_v37(key, bit) {
    Some(v) => Some(v)
    None => lookup_v37(table + ".*", bit)
  }
}

///|
/// Report classification without rejecting local producer extensions.
pub fn Variable::code_status(
  self : Variable,
) -> (CodeStatus?, CodeStatus?, CodeStatus?) {
  (
    lookup_v37("0.0", self.discipline),
    lookup_v37("4.1.\{self.discipline}", self.category),
    lookup_v37("4.2.\{self.discipline}.\{self.category}", self.parameter),
  )
}
