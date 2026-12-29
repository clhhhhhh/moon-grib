"""Coordinate checks independent of MoonGRIB, with identical bitmap fields."""
import csv
import io
import struct
import subprocess
import tempfile
from pathlib import Path

import eccodes as ec
import numpy as np
from pyproj import Transformer
from verify_projected import build, CLI


def check(path, grid):
    source = {2:1,3:1,42:41,43:41,12:10,13:10,23:20,31:30,33:30}[grid]
    data = build(source)
    h = ec.codes_new_from_message(data)
    try:
        a = ec.codes_get(h, "offsetSection3")
        b = ec.codes_get(h, "offsetSection4")
        width = ec.codes_get(h, "Ni")
        values = ec.codes_get_values(h)
        if source not in (1,41,30) or grid == 33:
            lon = ec.codes_get_array(h, "longitudes")
            lat = ec.codes_get_array(h, "latitudes")
    finally:
        ec.codes_release(h)
    section = bytearray(data[a:b])
    section[13] = grid
    if grid in (13,23,33):
        section.extend(struct.pack(">IIII", 8, 2, 12, 2))
    elif grid in (2,3,42,43):
        base = ec.codes_grib_new_from_samples("regular_gg_sfc_grib2" if grid>40 else "regular_ll_sfc_grib2")
        try:
            lon = ec.codes_get_array(base, "longitudes")
            lat = ec.codes_get_array(base, "latitudes")
        finally:
            ec.codes_release(base)
        # North-pole stretch, independent inverse half-angle formula.
        section[84 if grid%2 else 72:] = struct.pack(">III",90000000,0,2000000)
        lat = 90 - np.degrees(2*np.arctan(np.tan(np.radians(90-lat)/2)/2))
        if grid%2:
            tr = Transformer.from_pipeline(
                "+proj=pipeline +step +proj=unitconvert +xy_in=deg +xy_out=rad "
                "+step +inv +proj=ob_tran +o_proj=longlat +o_lon_p=0 +o_lat_p=37 +lon_0=165 "
                "+step +proj=unitconvert +xy_in=rad +xy_out=deg")
            lon, lat = tr.transform(lon,lat)
    elif grid in (12,31):
        section[14] = 6
        j,i = np.divmod(np.arange(len(values)),width)
        if grid == 12:
            section[38:] = struct.pack(">IIBfIIBIIIIII",45000000,170000000,48,1.,0,0,64,
                                      3200000,2700000,0,0,3200000*int(i.max()),2700000*int(j.max()))
            tr = Transformer.from_pipeline("+proj=tmerc +R=6371229 +lat_0=45 +lon_0=170")
            x,y = 0,0
        else:
            tr = Transformer.from_pipeline("+proj=aea +R=6371229 +lat_1=30 +lat_2=60 +lon_0=170")
            x,y = tr.transform(177,45)
        lon,lat = tr.transform(x+i*32000, y+j*27000, direction="INVERSE")
    struct.pack_into(">I",section,0,len(section))
    message = bytearray(data[:a]+section+data[b:])
    struct.pack_into(">Q",message,8,len(message))
    path.write_bytes(message)
    output = subprocess.check_output(["node",CLI,"window",path,"0","-180","-90","180","90"],text=True)
    rows = list(csv.DictReader(io.StringIO(output)))
    assert len(rows) == len(values)
    for idx,row in enumerate(rows):
        assert (int(row["row"]),int(row["column"])) == divmod(idx,width)
        assert abs(float(row["latitude"])-lat[idx]) < 2e-5, (grid,idx,row,lat[idx])
        assert abs((float(row["longitude"])-lon[idx]+180)%360-180) < 2e-5
        assert (float(row["value"]) if row["value"] else 9999) == values[idx]
    print(grid,len(rows),flush=True)


def verify_points(path, grid, order="ring"):
    h = ec.codes_grib_new_from_samples("regular_ll_sfc_grib2")
    try:
        ec.codes_set(h,"gridDefinitionTemplateNumber",grid)
        if grid == 150:
            ec.codes_set(h,"Nside",4)
            ec.codes_set(h,"orderingConvention",order)
            ec.codes_set(h,"longitudeOfFirstGridPointInDegrees",45)
        n = 192 if grid == 150 else 9
        ec.codes_set_values(h, np.arange(n,dtype=float))
        data = ec.codes_get_message(h)
        start = ec.codes_get(h,"offsetSection3")
        end = ec.codes_get(h,"offsetSection4")
        if grid == 150:
            lat = ec.codes_get_array(h,"latitudes")
            lon = ec.codes_get_array(h,"longitudes")
    finally:
        ec.codes_release(h)
    sec = bytearray(data[start:end])
    struct.pack_into(">I",sec,6,n)
    j,i = np.divmod(np.arange(n),3)
    if grid in (90,110):
        sec[14] = 6
        struct.pack_into(">IIII",sec,30,3,3,0,0)
        if grid == 90:
            struct.pack_into(">IIIIBIIII",sec,47,20,20,1000,1000,64,0,0xffffffff,0,0)
            tr = Transformer.from_pipeline("+proj=ortho +R=6371229 +lat_0=0 +lon_0=0")
            lon,lat = tr.transform((i-1)*637122.9,(j-1)*637122.9,direction="INVERSE")
        else:
            struct.pack_into(">IIBB",sec,47,2000000,2000000,0,64)
            tr = Transformer.from_pipeline("+proj=aeqd +R=6371229 +lat_0=0 +lon_0=0")
            lon,lat = tr.transform((i-1)*2000,(j-1)*2000,direction="INVERSE")
    elif grid == 120:
        from pyproj import Geod
        sec = sec[:39]
        struct.pack_into(">IIIIIIB",sec,14,3,3,0,0,2000,100,0)
        for angle in (0,90,180):
            sec.extend(struct.pack(">HH",angle*10,200))
        lon,lat,_ = Geod(a=6371229,b=6371229).fwd(np.zeros(n),np.zeros(n),j*90.+1,(i+0.5)*2000+100)
    struct.pack_into(">I",sec,0,len(sec))
    msg = bytearray(data[:start]+sec+data[end:])
    struct.pack_into(">Q",msg,8,len(msg))
    path.write_bytes(msg)
    out = subprocess.check_output(["node",CLI,"window",path,"0","-180","-90","180","90"],text=True)
    rows = list(csv.DictReader(io.StringIO(out)))
    assert len(rows)==n
    for idx,row in enumerate(rows):
        assert float(row["value"])==idx
        assert abs(float(row["latitude"])-lat[idx])<1e-6, (grid,idx,row,lat[idx])
        assert abs((float(row["longitude"])-lon[idx]+180)%360-180)<1e-6, (grid,idx,row,lon[idx])
    print(grid,order,n,flush=True)


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as directory:
        for grid in (2,3,42,43,12,13,23,31,33):
            check(Path(directory)/"field.grib2",grid)

        for grid in (90,110,120,150):
            verify_points(Path(directory)/"points.grib2",grid)
        verify_points(Path(directory)/"points.grib2",150,"nested")
