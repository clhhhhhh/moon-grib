// Generated from WMO v37 by examples/generate_codes.py. See WMO-, CCT- and BUFR4-LICENSE.md.

///|
fn lookup_v37(key : String, code : Int32) -> CodeStatus? {
  match key {
    "0.0" => {
      if code == 10 {
        return Some(Assigned)
      }
      if code == 20 {
        return Some(Assigned)
      }
      if code == 191 {
        return Some(Assigned)
      }
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 4 {
        return Some(Assigned)
      }
      if code >= 5 && code <= 9 {
        return Some(Reserved)
      }
      if code >= 11 && code <= 19 {
        return Some(Reserved)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 21 && code <= 190 {
        return Some(Reserved)
      }
      None
    }
    "1.0" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 254 {
        return Some(Deprecated)
      }
      None
    }
    "1.1" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 254 {
        return Some(Assigned)
      }
      None
    }
    "1.2" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 6 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 7 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "1.3" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 17 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 18 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "1.4" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 10 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 11 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "1.5" => {
      if code == 65535 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 2 {
        return Some(Assigned)
      }
      if code >= 3 && code <= 32767 {
        return Some(Reserved)
      }
      if code >= 32768 && code <= 65534 {
        return Some(LocalUse)
      }
      None
    }
    "1.6" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 3 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 4 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "3.0" => {
      if code == 255 {
        return Some(Assigned)
      }
      if code >= 0 && code <= 1 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 2 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "3.1" => {
      if code == 10 {
        return Some(Assigned)
      }
      if code == 11 {
        return Some(Reserved)
      }
      if code == 20 {
        return Some(Assigned)
      }
      if code == 23 {
        return Some(Assigned)
      }
      if code == 32 {
        return Some(Reserved)
      }
      if code == 33 {
        return Some(Assigned)
      }
      if code == 90 {
        return Some(Assigned)
      }
      if code == 110 {
        return Some(Assigned)
      }
      if code == 120 {
        return Some(Assigned)
      }
      if code == 140 {
        return Some(Assigned)
      }
      if code == 150 {
        return Some(Assigned)
      }
      if code == 1000 {
        return Some(Experimental)
      }
      if code == 1100 {
        return Some(Experimental)
      }
      if code == 1200 {
        return Some(Experimental)
      }
      if code == 65535 {
        return Some(MissingCode)
      }
      if code >= 12 && code <= 13 {
        return Some(Assigned)
      }
      if code >= 21 && code <= 22 {
        return Some(Reserved)
      }
      if code >= 30 && code <= 31 {
        return Some(Assigned)
      }
      if code >= 100 && code <= 101 {
        return Some(Assigned)
      }
      if code >= 61 && code <= 63 {
        return Some(Assigned)
      }
      if code >= 6 && code <= 9 {
        return Some(Reserved)
      }
      if code >= 40 && code <= 43 {
        return Some(Assigned)
      }
      if code >= 50 && code <= 53 {
        return Some(Assigned)
      }
      if code >= 0 && code <= 5 {
        return Some(Assigned)
      }
      if code >= 14 && code <= 19 {
        return Some(Reserved)
      }
      if code >= 24 && code <= 29 {
        return Some(Reserved)
      }
      if code >= 34 && code <= 39 {
        return Some(Reserved)
      }
      if code >= 44 && code <= 49 {
        return Some(Reserved)
      }
      if code >= 54 && code <= 60 {
        return Some(Reserved)
      }
      if code >= 102 && code <= 109 {
        return Some(Reserved)
      }
      if code >= 91 && code <= 99 {
        return Some(Reserved)
      }
      if code >= 111 && code <= 119 {
        return Some(Reserved)
      }
      if code >= 141 && code <= 149 {
        return Some(Reserved)
      }
      if code >= 121 && code <= 139 {
        return Some(Reserved)
      }
      if code >= 64 && code <= 89 {
        return Some(Reserved)
      }
      if code >= 1001 && code <= 1099 {
        return Some(Reserved)
      }
      if code >= 1101 && code <= 1199 {
        return Some(Reserved)
      }
      if code >= 151 && code <= 999 {
        return Some(Reserved)
      }
      if code >= 1201 && code <= 32767 {
        return Some(Reserved)
      }
      if code >= 32768 && code <= 65534 {
        return Some(LocalUse)
      }
      None
    }
    "3.11" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 3 {
        return Some(Assigned)
      }
      if code >= 4 && code <= 254 {
        return Some(Reserved)
      }
      None
    }
    "3.12" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 1 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 2 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "3.15" => {
      if code == 20 {
        return Some(Assigned)
      }
      if code == 160 {
        return Some(Assigned)
      }
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 100 && code <= 113 {
        return Some(Assigned)
      }
      if code >= 0 && code <= 19 {
        return Some(Reserved)
      }
      if code >= 161 && code <= 191 {
        return Some(Reserved)
      }
      if code >= 114 && code <= 159 {
        return Some(Reserved)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 21 && code <= 99 {
        return Some(Reserved)
      }
      None
    }
    "3.2" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 11 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 12 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "3.20" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 1 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 2 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "3.21" => {
      if code == 11 {
        return Some(Assigned)
      }
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 1 {
        return Some(Assigned)
      }
      if code >= 2 && code <= 10 {
        return Some(Reserved)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 12 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "3.25" => {
      if code == 77 {
        return Some(Assigned)
      }
      if code == 88 {
        return Some(Assigned)
      }
      if code == 99 {
        return Some(Assigned)
      }
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 78 && code <= 87 {
        return Some(Reserved)
      }
      if code >= 89 && code <= 98 {
        return Some(Reserved)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 0 && code <= 76 {
        return Some(Reserved)
      }
      if code >= 100 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "3.6" => {
      if code >= 1 && code <= 2 {
        return Some(Assigned)
      }
      None
    }
    "3.7" => {
      if code == 0 {
        return Some(Reserved)
      }
      if code == 1 {
        return Some(Assigned)
      }
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 2 && code <= 254 {
        return Some(Reserved)
      }
      None
    }
    "3.8" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 5 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 6 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.0" => {
      if code == 10 {
        return Some(Experimental)
      }
      if code == 20 {
        return Some(Assigned)
      }
      if code == 30 {
        return Some(Deprecated)
      }
      if code == 44 {
        return Some(Deprecated)
      }
      if code == 52 {
        return Some(Reserved)
      }
      if code == 56 {
        return Some(Deprecated)
      }
      if code == 69 {
        return Some(Reserved)
      }
      if code == 254 {
        return Some(Assigned)
      }
      if code == 65535 {
        return Some(MissingCode)
      }
      if code >= 67 && code <= 68 {
        return Some(Assigned)
      }
      if code >= 74 && code <= 75 {
        return Some(Reserved)
      }
      if code >= 1100 && code <= 1101 {
        return Some(Experimental)
      }
      if code >= 53 && code <= 55 {
        return Some(Assigned)
      }
      if code >= 64 && code <= 66 {
        return Some(Reserved)
      }
      if code >= 1000 && code <= 1002 {
        return Some(Experimental)
      }
      if code >= 16 && code <= 19 {
        return Some(Reserved)
      }
      if code >= 36 && code <= 39 {
        return Some(Reserved)
      }
      if code >= 40 && code <= 43 {
        return Some(Assigned)
      }
      if code >= 70 && code <= 73 {
        return Some(Assigned)
      }
      if code >= 11 && code <= 15 {
        return Some(Assigned)
      }
      if code >= 31 && code <= 35 {
        return Some(Assigned)
      }
      if code >= 45 && code <= 51 {
        return Some(Assigned)
      }
      if code >= 57 && code <= 63 {
        return Some(Assigned)
      }
      if code >= 21 && code <= 29 {
        return Some(Reserved)
      }
      if code >= 0 && code <= 9 {
        return Some(Assigned)
      }
      if code >= 208 && code <= 253 {
        return Some(Reserved)
      }
      if code >= 1003 && code <= 1099 {
        return Some(Reserved)
      }
      if code >= 76 && code <= 207 {
        return Some(Assigned)
      }
      if code >= 255 && code <= 999 {
        return Some(Reserved)
      }
      if code >= 1102 && code <= 32767 {
        return Some(Reserved)
      }
      if code >= 32768 && code <= 65534 {
        return Some(LocalUse)
      }
      None
    }
    "4.1.0" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 190 && code <= 191 {
        return Some(Assigned)
      }
      if code >= 8 && code <= 12 {
        return Some(Deprecated)
      }
      if code >= 0 && code <= 7 {
        return Some(Assigned)
      }
      if code >= 13 && code <= 22 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 23 && code <= 189 {
        return Some(Reserved)
      }
      None
    }
    "4.1.1" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 2 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 3 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.1.10" => {
      if code == 191 {
        return Some(Assigned)
      }
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 4 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 5 && code <= 190 {
        return Some(Reserved)
      }
      None
    }
    "4.1.191" => {
      if code == 0 {
        return Some(Assigned)
      }
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 1 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.1.2" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 7 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 8 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.1.20" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 5 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 6 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.1.3" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 6 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 7 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.1.4" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 10 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 11 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.10" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 100 && code <= 102 {
        return Some(Assigned)
      }
      if code >= 0 && code <= 13 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 14 && code <= 99 {
        return Some(Reserved)
      }
      if code >= 103 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.100" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 5 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 6 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.101" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 3 {
        return Some(Assigned)
      }
      if code >= 20 && code <= 24 {
        return Some(Assigned)
      }
      if code >= 4 && code <= 19 {
        return Some(Reserved)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 25 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.102" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 4 {
        return Some(Assigned)
      }
      if code >= 20 && code <= 31 {
        return Some(Assigned)
      }
      if code >= 5 && code <= 19 {
        return Some(Reserved)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 32 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.103" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 4 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 5 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.104" => {
      if code == 0 {
        return Some(Assigned)
      }
      if code == 1 {
        return Some(Reserved)
      }
      if code == 5 {
        return Some(Reserved)
      }
      if code == 6 {
        return Some(Assigned)
      }
      if code == 11 {
        return Some(Assigned)
      }
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 190 && code <= 191 {
        return Some(Assigned)
      }
      if code >= 2 && code <= 4 {
        return Some(Assigned)
      }
      if code >= 7 && code <= 10 {
        return Some(Reserved)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 12 && code <= 189 {
        return Some(Reserved)
      }
      None
    }
    "4.105" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 1 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 2 && code <= 189 {
        return Some(Reserved)
      }
      None
    }
    "4.106" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 12 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 13 && code <= 189 {
        return Some(Reserved)
      }
      None
    }
    "4.11" => {
      if code == 0 {
        return Some(Reserved)
      }
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 1 && code <= 5 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 6 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.12" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 2 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 3 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.120" => {
      if code == 65535 {
        return Some(MissingCode)
      }
      if code >= 100 && code <= 105 {
        return Some(Assigned)
      }
      if code >= 0 && code <= 6 {
        return Some(Assigned)
      }
      if code >= 7 && code <= 99 {
        return Some(Reserved)
      }
      if code >= 63000 && code <= 65534 {
        return Some(LocalUse)
      }
      if code >= 106 && code <= 62999 {
        return Some(Reserved)
      }
      None
    }
    "4.121" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 4 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 5 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.122" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 2 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 3 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.13" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 1 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 2 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.14" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 1 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 2 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.15" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 6 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 7 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.16" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 5 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 6 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.0.0" => {
      if code == 14 {
        return Some(Deprecated)
      }
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 4 && code <= 5 {
        return Some(Deprecated)
      }
      if code >= 0 && code <= 3 {
        return Some(Assigned)
      }
      if code >= 6 && code <= 13 {
        return Some(Assigned)
      }
      if code >= 15 && code <= 32 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 33 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.0.1" => {
      if code == 11 {
        return Some(Assigned)
      }
      if code == 63 {
        return Some(Reserved)
      }
      if code == 89 {
        return Some(Reserved)
      }
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 27 && code <= 29 {
        return Some(Deprecated)
      }
      if code >= 7 && code <= 10 {
        return Some(Deprecated)
      }
      if code >= 12 && code <= 15 {
        return Some(Deprecated)
      }
      if code >= 47 && code <= 50 {
        return Some(Deprecated)
      }
      if code >= 0 && code <= 6 {
        return Some(Assigned)
      }
      if code >= 16 && code <= 26 {
        return Some(Assigned)
      }
      if code >= 51 && code <= 62 {
        return Some(Assigned)
      }
      if code >= 30 && code <= 46 {
        return Some(Assigned)
      }
      if code >= 172 && code <= 191 {
        return Some(Reserved)
      }
      if code >= 64 && code <= 88 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 90 && code <= 171 {
        return Some(Assigned)
      }
      None
    }
    "4.2.0.13" => {
      if code == 0 {
        return Some(Assigned)
      }
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 1 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.0.14" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 2 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 3 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.0.15" => {
      if code == 5 {
        return Some(Deprecated)
      }
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 4 {
        return Some(Assigned)
      }
      if code >= 6 && code <= 20 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 21 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.0.16" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 8 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 9 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.0.17" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 5 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 6 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.0.18" => {
      if code == 9 {
        return Some(Reserved)
      }
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 8 {
        return Some(Assigned)
      }
      if code >= 10 && code <= 26 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 27 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.0.19" => {
      if code == 17 {
        return Some(Deprecated)
      }
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 16 {
        return Some(Assigned)
      }
      if code >= 18 && code <= 52 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 53 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.0.190" => {
      if code == 0 {
        return Some(Assigned)
      }
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 1 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.0.191" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 7 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 8 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.0.2" => {
      if code == 21 {
        return Some(Deprecated)
      }
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 37 && code <= 38 {
        return Some(Deprecated)
      }
      if code >= 22 && code <= 36 {
        return Some(Assigned)
      }
      if code >= 0 && code <= 20 {
        return Some(Assigned)
      }
      if code >= 39 && code <= 70 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 71 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.0.20" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 100 && code <= 113 {
        return Some(Assigned)
      }
      if code >= 85 && code <= 99 {
        return Some(Reserved)
      }
      if code >= 0 && code <= 21 {
        return Some(Assigned)
      }
      if code >= 22 && code <= 49 {
        return Some(Reserved)
      }
      if code >= 50 && code <= 84 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 114 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.0.21" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 22 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 23 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.0.22" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 6 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 7 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.0.3" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 46 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 47 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.0.4" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 2 {
        return Some(Deprecated)
      }
      if code >= 3 && code <= 15 {
        return Some(Assigned)
      }
      if code >= 50 && code <= 63 {
        return Some(Assigned)
      }
      if code >= 16 && code <= 49 {
        return Some(Reserved)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 64 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.0.5" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 2 {
        return Some(Deprecated)
      }
      if code >= 3 && code <= 13 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 14 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.0.6" => {
      if code == 23 {
        return Some(Deprecated)
      }
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 21 && code <= 22 {
        return Some(Assigned)
      }
      if code >= 17 && code <= 20 {
        return Some(Deprecated)
      }
      if code >= 47 && code <= 51 {
        return Some(Assigned)
      }
      if code >= 41 && code <= 46 {
        return Some(Reserved)
      }
      if code >= 0 && code <= 16 {
        return Some(Assigned)
      }
      if code >= 24 && code <= 40 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 52 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.0.7" => {
      if code == 14 {
        return Some(Reserved)
      }
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 15 && code <= 27 {
        return Some(Assigned)
      }
      if code >= 0 && code <= 13 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 28 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.1.0" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 24 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 25 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.1.1" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 2 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 3 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.1.2" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 23 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 24 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.10.0" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 105 && code <= 191 {
        return Some(Reserved)
      }
      if code >= 0 && code <= 104 {
        return Some(Assigned)
      }
      None
    }
    "4.2.10.1" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 6 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 7 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.10.191" => {
      if code == 2 {
        return Some(Reserved)
      }
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 1 {
        return Some(Assigned)
      }
      if code >= 3 && code <= 4 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 5 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.10.2" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 31 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 32 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.10.3" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 22 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 23 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.10.4" => {
      if code == 17 {
        return Some(Deprecated)
      }
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 8 && code <= 10 {
        return Some(Reserved)
      }
      if code >= 11 && code <= 16 {
        return Some(Assigned)
      }
      if code >= 0 && code <= 7 {
        return Some(Assigned)
      }
      if code >= 18 && code <= 58 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 59 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.191.0" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 5 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 6 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.2.0" => {
      if code == 17 {
        return Some(Deprecated)
      }
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 1 {
        return Some(Assigned)
      }
      if code >= 2 && code <= 3 {
        return Some(Deprecated)
      }
      if code >= 9 && code <= 10 {
        return Some(Deprecated)
      }
      if code >= 22 && code <= 23 {
        return Some(Deprecated)
      }
      if code >= 18 && code <= 21 {
        return Some(Assigned)
      }
      if code >= 4 && code <= 8 {
        return Some(Assigned)
      }
      if code >= 11 && code <= 16 {
        return Some(Assigned)
      }
      if code >= 24 && code <= 63 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 64 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.2.3" => {
      if code == 0 {
        return Some(Assigned)
      }
      if code == 6 {
        return Some(Assigned)
      }
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 7 && code <= 9 {
        return Some(Deprecated)
      }
      if code >= 1 && code <= 5 {
        return Some(Deprecated)
      }
      if code >= 10 && code <= 30 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 31 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.2.4" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 44 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 45 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.2.5" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 1 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 2 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.2.6" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 8 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 9 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.2.7" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 2 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 3 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.20.0" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 12 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 13 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.20.1" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 9 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 10 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.20.2" => {
      if code == 0 {
        return Some(Assigned)
      }
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 1 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.20.3" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 9 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 10 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.20.4" => {
      if code == 0 {
        return Some(Reserved)
      }
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 1 && code <= 60 {
        return Some(Assigned)
      }
      if code >= 191 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 61 && code <= 190 {
        return Some(Reserved)
      }
      None
    }
    "4.2.20.5" => {
      if code == 0 {
        return Some(Reserved)
      }
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 1 && code <= 24 {
        return Some(Assigned)
      }
      if code >= 191 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 25 && code <= 190 {
        return Some(Reserved)
      }
      None
    }
    "4.2.3.0" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 9 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 10 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.3.1" => {
      if code == 18 {
        return Some(Reserved)
      }
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 25 && code <= 26 {
        return Some(Reserved)
      }
      if code >= 98 && code <= 99 {
        return Some(Assigned)
      }
      if code >= 19 && code <= 24 {
        return Some(Assigned)
      }
      if code >= 27 && code <= 32 {
        return Some(Assigned)
      }
      if code >= 0 && code <= 17 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 33 && code <= 97 {
        return Some(Reserved)
      }
      if code >= 100 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.3.2" => {
      if code == 30 {
        return Some(Assigned)
      }
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 31 && code <= 40 {
        return Some(Deprecated)
      }
      if code >= 0 && code <= 11 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 41 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.3.3" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 2 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 3 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.3.4" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 8 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 9 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.3.5" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 5 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 6 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.3.6" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 5 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 6 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.4.0" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 5 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 6 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.4.1" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 3 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 4 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.4.10" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 7 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 8 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.4.2" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 13 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 14 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.4.3" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 7 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 8 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.4.4" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 6 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 7 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.4.5" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 3 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 4 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.4.6" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 6 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 7 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.4.7" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 3 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 4 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.4.8" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 8 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 9 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.2.4.9" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 2 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 3 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.201" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 14 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 15 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.202" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 0 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.203" => {
      if code == 191 {
        return Some(Assigned)
      }
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 20 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 21 && code <= 190 {
        return Some(Reserved)
      }
      None
    }
    "4.204" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 4 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 5 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.205" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 1 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 2 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.206" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 1 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 2 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.207" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 5 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 6 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.208" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 4 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 5 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.209" => {
      if code == 0 {
        return Some(Reserved)
      }
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 1 && code <= 4 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 5 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.210" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 1 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 2 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.211" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 2 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 3 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.212" => {
      if code == 0 {
        return Some(Reserved)
      }
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 1 && code <= 13 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 14 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.213" => {
      if code == 0 {
        return Some(Reserved)
      }
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 1 && code <= 11 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 12 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.214" => {
      if code == 191 {
        return Some(Assigned)
      }
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 5 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 6 && code <= 190 {
        return Some(Reserved)
      }
      None
    }
    "4.215" => {
      if code == 50 {
        return Some(Assigned)
      }
      if code == 100 {
        return Some(Assigned)
      }
      if code == 250 {
        return Some(Assigned)
      }
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 251 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 51 && code <= 99 {
        return Some(Reserved)
      }
      if code >= 0 && code <= 49 {
        return Some(Reserved)
      }
      if code >= 101 && code <= 249 {
        return Some(Reserved)
      }
      None
    }
    "4.216" => {
      if code == 254 {
        return Some(Assigned)
      }
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 90 {
        return Some(Assigned)
      }
      if code >= 91 && code <= 253 {
        return Some(Reserved)
      }
      None
    }
    "4.217" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 3 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 4 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.218" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 97 && code <= 112 {
        return Some(Assigned)
      }
      if code >= 0 && code <= 24 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 25 && code <= 96 {
        return Some(Reserved)
      }
      if code >= 113 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.219" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 3 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 4 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.220" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 1 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 2 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.221" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 1 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 2 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.222" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 1 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 2 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.223" => {
      if code == 3 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 2 {
        return Some(Assigned)
      }
      None
    }
    "4.224" => {
      if code == 0 {
        return Some(Assigned)
      }
      if code == 1 {
        return Some(Reserved)
      }
      if code == 2 {
        return Some(Assigned)
      }
      if code == 3 {
        return Some(Reserved)
      }
      if code == 4 {
        return Some(Assigned)
      }
      if code == 5 {
        return Some(Reserved)
      }
      if code == 6 {
        return Some(Assigned)
      }
      if code == 7 {
        return Some(Reserved)
      }
      if code == 8 {
        return Some(Assigned)
      }
      if code == 11 {
        return Some(Assigned)
      }
      if code == 14 {
        return Some(Assigned)
      }
      if code == 18 {
        return Some(Assigned)
      }
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 9 && code <= 10 {
        return Some(Reserved)
      }
      if code >= 12 && code <= 13 {
        return Some(Reserved)
      }
      if code >= 15 && code <= 17 {
        return Some(Reserved)
      }
      if code >= 19 && code <= 254 {
        return Some(Reserved)
      }
      None
    }
    "4.225" => {
      if code == 118 {
        return Some(Assigned)
      }
      if code == 119 {
        return Some(Reserved)
      }
      if code == 149 {
        return Some(Reserved)
      }
      if code == 159 {
        return Some(Reserved)
      }
      if code == 169 {
        return Some(Reserved)
      }
      if code == 179 {
        return Some(Reserved)
      }
      if code == 188 {
        return Some(Reserved)
      }
      if code == 511 {
        return Some(MissingCode)
      }
      if code >= 197 && code <= 198 {
        return Some(Reserved)
      }
      if code >= 110 && code <= 112 {
        return Some(Assigned)
      }
      if code >= 508 && code <= 510 {
        return Some(Assigned)
      }
      if code >= 106 && code <= 109 {
        return Some(Reserved)
      }
      if code >= 136 && code <= 139 {
        return Some(Reserved)
      }
      if code >= 113 && code <= 117 {
        return Some(Reserved)
      }
      if code >= 180 && code <= 187 {
        return Some(Assigned)
      }
      if code >= 189 && code <= 196 {
        return Some(Assigned)
      }
      if code >= 140 && code <= 148 {
        return Some(Assigned)
      }
      if code >= 150 && code <= 158 {
        return Some(Assigned)
      }
      if code >= 160 && code <= 168 {
        return Some(Assigned)
      }
      if code >= 170 && code <= 178 {
        return Some(Assigned)
      }
      if code >= 120 && code <= 135 {
        return Some(Assigned)
      }
      if code >= 199 && code <= 299 {
        return Some(Assigned)
      }
      if code >= 0 && code <= 105 {
        return Some(Assigned)
      }
      if code >= 300 && code <= 507 {
        return Some(Reserved)
      }
      None
    }
    "4.227" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 4 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 5 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.228" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 4 {
        return Some(Assigned)
      }
      if code >= 5 && code <= 254 {
        return Some(Reserved)
      }
      None
    }
    "4.230" => {
      if code == 30000 {
        return Some(Assigned)
      }
      if code == 62019 {
        return Some(Reserved)
      }
      if code == 62024 {
        return Some(Reserved)
      }
      if code == 62027 {
        return Some(Reserved)
      }
      if code == 65535 {
        return Some(MissingCode)
      }
      if code >= 10500 && code <= 10501 {
        return Some(Assigned)
      }
      if code >= 62025 && code <= 62026 {
        return Some(Assigned)
      }
      if code >= 10000 && code <= 10002 {
        return Some(Assigned)
      }
      if code >= 62298 && code <= 62300 {
        return Some(Assigned)
      }
      if code >= 40000 && code <= 40003 {
        return Some(Assigned)
      }
      if code >= 62020 && code <= 62023 {
        return Some(Assigned)
      }
      if code >= 62200 && code <= 62205 {
        return Some(Assigned)
      }
      if code >= 30001 && code <= 30009 {
        return Some(Reserved)
      }
      if code >= 62400 && code <= 62411 {
        return Some(Assigned)
      }
      if code >= 62100 && code <= 62115 {
        return Some(Assigned)
      }
      if code >= 62000 && code <= 62018 {
        return Some(Assigned)
      }
      if code >= 62028 && code <= 62046 {
        return Some(Assigned)
      }
      if code >= 20001 && code <= 20022 {
        return Some(Assigned)
      }
      if code >= 60000 && code <= 60037 {
        return Some(Assigned)
      }
      if code >= 0 && code <= 46 {
        return Some(Assigned)
      }
      if code >= 62047 && code <= 62099 {
        return Some(Reserved)
      }
      if code >= 10004 && code <= 10072 {
        return Some(Assigned)
      }
      if code >= 62116 && code <= 62199 {
        return Some(Reserved)
      }
      if code >= 62206 && code <= 62297 {
        return Some(Reserved)
      }
      if code >= 62301 && code <= 62399 {
        return Some(Reserved)
      }
      if code >= 30010 && code <= 30370 {
        return Some(Assigned)
      }
      if code >= 10073 && code <= 10499 {
        return Some(Reserved)
      }
      if code >= 62412 && code <= 62999 {
        return Some(Reserved)
      }
      if code >= 60038 && code <= 61999 {
        return Some(Reserved)
      }
      if code >= 63000 && code <= 65534 {
        return Some(LocalUse)
      }
      if code >= 10502 && code <= 20000 {
        return Some(Reserved)
      }
      if code >= 30371 && code <= 39999 {
        return Some(Reserved)
      }
      if code >= 47 && code <= 9999 {
        return Some(Reserved)
      }
      if code >= 20023 && code <= 29999 {
        return Some(Reserved)
      }
      if code >= 40004 && code <= 59999 {
        return Some(Reserved)
      }
      None
    }
    "4.233" => {
      if code == 30000 {
        return Some(Assigned)
      }
      if code == 62019 {
        return Some(Reserved)
      }
      if code == 62024 {
        return Some(Reserved)
      }
      if code == 62027 {
        return Some(Reserved)
      }
      if code == 65535 {
        return Some(MissingCode)
      }
      if code >= 10500 && code <= 10501 {
        return Some(Assigned)
      }
      if code >= 62025 && code <= 62026 {
        return Some(Assigned)
      }
      if code >= 10000 && code <= 10002 {
        return Some(Assigned)
      }
      if code >= 62298 && code <= 62300 {
        return Some(Assigned)
      }
      if code >= 40000 && code <= 40003 {
        return Some(Assigned)
      }
      if code >= 62020 && code <= 62023 {
        return Some(Assigned)
      }
      if code >= 62200 && code <= 62205 {
        return Some(Assigned)
      }
      if code >= 30001 && code <= 30009 {
        return Some(Reserved)
      }
      if code >= 62400 && code <= 62411 {
        return Some(Assigned)
      }
      if code >= 62100 && code <= 62115 {
        return Some(Assigned)
      }
      if code >= 62000 && code <= 62018 {
        return Some(Assigned)
      }
      if code >= 62028 && code <= 62046 {
        return Some(Assigned)
      }
      if code >= 20001 && code <= 20022 {
        return Some(Assigned)
      }
      if code >= 60000 && code <= 60037 {
        return Some(Assigned)
      }
      if code >= 0 && code <= 46 {
        return Some(Assigned)
      }
      if code >= 62047 && code <= 62099 {
        return Some(Reserved)
      }
      if code >= 10004 && code <= 10072 {
        return Some(Assigned)
      }
      if code >= 62116 && code <= 62199 {
        return Some(Reserved)
      }
      if code >= 62206 && code <= 62297 {
        return Some(Reserved)
      }
      if code >= 62301 && code <= 62399 {
        return Some(Reserved)
      }
      if code >= 30010 && code <= 30370 {
        return Some(Assigned)
      }
      if code >= 10073 && code <= 10499 {
        return Some(Reserved)
      }
      if code >= 62412 && code <= 62999 {
        return Some(Reserved)
      }
      if code >= 60038 && code <= 61999 {
        return Some(Reserved)
      }
      if code >= 63000 && code <= 65534 {
        return Some(LocalUse)
      }
      if code >= 10502 && code <= 20000 {
        return Some(Reserved)
      }
      if code >= 30371 && code <= 39999 {
        return Some(Reserved)
      }
      if code >= 47 && code <= 9999 {
        return Some(Reserved)
      }
      if code >= 20023 && code <= 29999 {
        return Some(Reserved)
      }
      if code >= 40004 && code <= 59999 {
        return Some(Reserved)
      }
      None
    }
    "4.234" => {
      if code >= 1 && code <= 20 {
        return Some(Assigned)
      }
      None
    }
    "4.236" => {
      if code >= 1 && code <= 7 {
        return Some(Assigned)
      }
      None
    }
    "4.238" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 43 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 44 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.239" => {
      if code == 0 {
        return Some(Reserved)
      }
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 1 && code <= 12 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 13 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.240" => {
      if code == 65535 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 8 {
        return Some(Assigned)
      }
      if code >= 49152 && code <= 65534 {
        return Some(LocalUse)
      }
      if code >= 9 && code <= 49151 {
        return Some(Reserved)
      }
      None
    }
    "4.241" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 7 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 8 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.242" => {
      if code == 0 {
        return Some(Reserved)
      }
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 1 && code <= 5 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 6 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.243" => {
      if code == 0 {
        return Some(Reserved)
      }
      if code >= 1 && code <= 39 {
        return Some(Assigned)
      }
      if code >= 40 && code <= 32767 {
        return Some(Reserved)
      }
      if code >= 32768 && code <= 65534 {
        return Some(LocalUse)
      }
      None
    }
    "4.244" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 2 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 3 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.246" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 3 {
        return Some(Assigned)
      }
      if code >= 4 && code <= 254 {
        return Some(Reserved)
      }
      None
    }
    "4.247" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 3 {
        return Some(Assigned)
      }
      if code >= 4 && code <= 254 {
        return Some(Reserved)
      }
      None
    }
    "4.248" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 1 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 2 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.249" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 3 {
        return Some(Assigned)
      }
      if code >= 4 && code <= 254 {
        return Some(Reserved)
      }
      None
    }
    "4.250" => {
      if code == 0 {
        return Some(Reserved)
      }
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 1 && code <= 9 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 10 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.251" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 2 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 3 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.252" => {
      if code == 0 {
        return Some(Reserved)
      }
      if code == 3501 {
        return Some(Assigned)
      }
      if code == 65535 {
        return Some(MissingCode)
      }
      if code >= 2501 && code <= 2502 {
        return Some(Assigned)
      }
      if code >= 1 && code <= 6 {
        return Some(Assigned)
      }
      if code >= 3001 && code <= 3022 {
        return Some(Assigned)
      }
      if code >= 4001 && code <= 4022 {
        return Some(Assigned)
      }
      if code >= 2001 && code <= 2024 {
        return Some(Assigned)
      }
      if code >= 1501 && code <= 1531 {
        return Some(Assigned)
      }
      if code >= 1001 && code <= 1040 {
        return Some(Assigned)
      }
      if code >= 1041 && code <= 1500 {
        return Some(Reserved)
      }
      if code >= 1532 && code <= 2000 {
        return Some(Reserved)
      }
      if code >= 2025 && code <= 2500 {
        return Some(Reserved)
      }
      if code >= 3023 && code <= 3500 {
        return Some(Reserved)
      }
      if code >= 2503 && code <= 3000 {
        return Some(Reserved)
      }
      if code >= 3502 && code <= 4000 {
        return Some(Reserved)
      }
      if code >= 7 && code <= 1000 {
        return Some(Reserved)
      }
      if code >= 4023 && code <= 32767 {
        return Some(Reserved)
      }
      if code >= 32768 && code <= 65534 {
        return Some(LocalUse)
      }
      None
    }
    "4.253" => {
      if code == 0 {
        return Some(Assigned)
      }
      if code == 65535 {
        return Some(MissingCode)
      }
      if code >= 1 && code <= 65534 {
        return Some(Reserved)
      }
      None
    }
    "4.254" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 6 {
        return Some(Assigned)
      }
      if code >= 7 && code <= 254 {
        return Some(Reserved)
      }
      None
    }
    "4.3" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 23 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 24 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.333" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 1 && code <= 9 {
        return Some(Assigned)
      }
      if code >= 10 && code <= 254 {
        return Some(Reserved)
      }
      None
    }
    "4.335" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 1 && code <= 4 {
        return Some(Assigned)
      }
      if code >= 5 && code <= 254 {
        return Some(Reserved)
      }
      None
    }
    "4.336" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 1 && code <= 10 {
        return Some(Assigned)
      }
      if code >= 11 && code <= 254 {
        return Some(Reserved)
      }
      None
    }
    "4.4" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 8 && code <= 9 {
        return Some(Reserved)
      }
      if code >= 10 && code <= 13 {
        return Some(Assigned)
      }
      if code >= 0 && code <= 7 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 14 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.5" => {
      if code == 0 {
        return Some(Reserved)
      }
      if code == 110 {
        return Some(Reserved)
      }
      if code == 111 {
        return Some(Assigned)
      }
      if code == 112 {
        return Some(Reserved)
      }
      if code == 116 {
        return Some(Reserved)
      }
      if code == 178 {
        return Some(Reserved)
      }
      if code == 190 {
        return Some(Reserved)
      }
      if code == 191 {
        return Some(Assigned)
      }
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 113 && code <= 115 {
        return Some(Assigned)
      }
      if code >= 117 && code <= 119 {
        return Some(Assigned)
      }
      if code >= 150 && code <= 152 {
        return Some(Assigned)
      }
      if code >= 153 && code <= 159 {
        return Some(Reserved)
      }
      if code >= 100 && code <= 109 {
        return Some(Assigned)
      }
      if code >= 179 && code <= 189 {
        return Some(Assigned)
      }
      if code >= 160 && code <= 177 {
        return Some(Assigned)
      }
      if code >= 120 && code <= 149 {
        return Some(Reserved)
      }
      if code >= 1 && code <= 37 {
        return Some(Assigned)
      }
      if code >= 38 && code <= 99 {
        return Some(Reserved)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      None
    }
    "4.6" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 9 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 10 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.7" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 10 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 11 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.8" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 1 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 2 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.9" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 10 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 11 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "4.91" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 11 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 12 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "5.0" => {
      if code == 0 {
        return Some(Assigned)
      }
      if code == 1 {
        return Some(Experimental)
      }
      if code == 52 {
        return Some(Reserved)
      }
      if code == 53 {
        return Some(Assigned)
      }
      if code == 61 {
        return Some(Experimental)
      }
      if code == 200 {
        return Some(Assigned)
      }
      if code == 65535 {
        return Some(MissingCode)
      }
      if code >= 50 && code <= 51 {
        return Some(Assigned)
      }
      if code >= 2 && code <= 4 {
        return Some(Assigned)
      }
      if code >= 40 && code <= 42 {
        return Some(Assigned)
      }
      if code >= 43 && code <= 49 {
        return Some(Reserved)
      }
      if code >= 54 && code <= 60 {
        return Some(Reserved)
      }
      if code >= 5 && code <= 39 {
        return Some(Reserved)
      }
      if code >= 62 && code <= 199 {
        return Some(Reserved)
      }
      if code >= 49152 && code <= 65534 {
        return Some(LocalUse)
      }
      if code >= 201 && code <= 49151 {
        return Some(Reserved)
      }
      None
    }
    "5.1" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 1 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 2 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "5.2" => {
      if code == 11 {
        return Some(Assigned)
      }
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 1 {
        return Some(Assigned)
      }
      if code >= 2 && code <= 10 {
        return Some(Reserved)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 12 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "5.25" => {
      if code == 77 {
        return Some(Assigned)
      }
      if code == 88 {
        return Some(Assigned)
      }
      if code == 99 {
        return Some(Assigned)
      }
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 78 && code <= 87 {
        return Some(Reserved)
      }
      if code >= 89 && code <= 98 {
        return Some(Reserved)
      }
      if code >= 0 && code <= 76 {
        return Some(Reserved)
      }
      if code >= 100 && code <= 254 {
        return Some(Reserved)
      }
      None
    }
    "5.26" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 1 {
        return Some(Assigned)
      }
      if code >= 2 && code <= 254 {
        return Some(Reserved)
      }
      None
    }
    "5.3" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 1 && code <= 3 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 4 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "5.4" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 1 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 2 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "5.40" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 1 {
        return Some(Assigned)
      }
      if code >= 2 && code <= 254 {
        return Some(Reserved)
      }
      None
    }
    "5.5" => {
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 0 && code <= 2 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 3 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "5.6" => {
      if code == 0 {
        return Some(Reserved)
      }
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 1 && code <= 2 {
        return Some(Assigned)
      }
      if code >= 192 && code <= 254 {
        return Some(LocalUse)
      }
      if code >= 3 && code <= 191 {
        return Some(Reserved)
      }
      None
    }
    "5.7" => {
      if code == 0 {
        return Some(Reserved)
      }
      if code == 255 {
        return Some(MissingCode)
      }
      if code >= 1 && code <= 3 {
        return Some(Assigned)
      }
      if code >= 4 && code <= 254 {
        return Some(Reserved)
      }
      None
    }
    "6.0" => {
      if code >= 0 && code <= 255 {
        return Some(Assigned)
      }
      None
    }
    "flag.3.10.*" => {
      if code >= 4 && code <= 8 {
        return Some(Reserved)
      }
      None
    }
    "flag.3.10.0" => {
      if code >= 1 && code <= 3 {
        return Some(Assigned)
      }
      None
    }
    "flag.3.10.1" => {
      if code >= 1 && code <= 3 {
        return Some(Assigned)
      }
      None
    }
    "flag.3.13.*" => {
      if code >= 4 && code <= 8 {
        return Some(Reserved)
      }
      None
    }
    "flag.3.13.0" => {
      if code >= 1 && code <= 3 {
        return Some(Assigned)
      }
      None
    }
    "flag.3.13.1" => {
      if code >= 1 && code <= 3 {
        return Some(Assigned)
      }
      None
    }
    "flag.3.3.*" => {
      if code >= 1 && code <= 2 {
        return Some(Reserved)
      }
      if code >= 6 && code <= 8 {
        return Some(Reserved)
      }
      None
    }
    "flag.3.3.0" => {
      if code >= 3 && code <= 5 {
        return Some(Assigned)
      }
      None
    }
    "flag.3.3.1" => {
      if code >= 3 && code <= 5 {
        return Some(Assigned)
      }
      None
    }
    "flag.3.4.0" => {
      if code >= 1 && code <= 8 {
        return Some(Assigned)
      }
      None
    }
    "flag.3.4.1" => {
      if code >= 1 && code <= 8 {
        return Some(Assigned)
      }
      None
    }
    "flag.3.5.0" => {
      if code >= 1 && code <= 2 {
        return Some(Assigned)
      }
      None
    }
    "flag.3.5.1" => {
      if code >= 1 && code <= 2 {
        return Some(Assigned)
      }
      None
    }
    "flag.3.9.*" => {
      if code >= 2 && code <= 8 {
        return Some(Reserved)
      }
      None
    }
    "flag.3.9.0" => {
      if code == 1 {
        return Some(Assigned)
      }
      None
    }
    "flag.3.9.1" => {
      if code == 1 {
        return Some(Assigned)
      }
      None
    }
    _ => None
  }
}
