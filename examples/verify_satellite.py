"""Independent PROJ checks for GRIB 3.90 finite-distance views."""
import hashlib
import urllib.request
import csv
import io
import struct
import subprocess
import tempfile
from pathlib import Path

import eccodes as ec
import numpy as np
from pyproj import Transformer

from verify_scan import CLI


def fixture():
    h = ec.codes_grib_new_from_samples("regular_ll_sfc_grib2")
    try:
        ec.codes_set(h, "gridDefinitionTemplateNumber", 90)
        ec.codes_set(h, "bitmapPresent", 1)
        ec.codes_set(h, "missingValue", 9999)
        values = np.arange(21 * 17, dtype=float)
        values[::11] = 9999
        ec.codes_set_values(h, values)
        start = ec.codes_get(h, "offsetSection3")
        return bytearray(ec.codes_get_message(h)), start, values
    finally:
        ec.codes_release(h)


def verify(path, shape, scan, a, b):
    msg, at, values = fixture()
    msg[at+14] = shape
    if shape in (3, 7):
        scale = 3 if shape == 3 else 0
        struct.pack_into(">BIBI", msg, at+20, scale, int(a), scale, int(b))
    struct.pack_into(">IIII", msg, at+30, 21, 17, 0, 172000000)
    x0 = 5
    y0 = 3
    struct.pack_into(">IIIIBIIII", msg, at+47, 18, 14, 15250, 11250,
                     scan, 0, 6610000, x0, y0)
    path.write_bytes(msg)
    height = 5.61 * a
    proj = Transformer.from_pipeline(
        f"+proj=geos +sweep=y +a={a} +b={b} +lon_0=172 +h={height}")
    row, col = np.divmod(np.arange(len(values)), 21)
    diameter = 2 * np.arcsin(1 / 6.61) * height
    x = (-1 if scan & 128 else 1) * (x0 + col - 15.25) * diameter / 18
    y = (1 if scan & 64 else -1) * (y0 + row - 11.25) * b/a * diameter / 14
    lon, lat = proj.transform(x, y, direction="INVERSE")
    visible = np.isfinite(lat) & np.isfinite(lon)
    assert 0 < visible.sum() < len(values)
    for bounds in [(-180,-90,180,90), (165,-40,-155,50)]:
        w,s,e,n = bounds
        keep = visible & (lat >= s) & (lat <= n)
        if w > e:
            keep &= (lon >= w) | (lon <= e)
        output = subprocess.check_output(
            ["node", CLI, "window", path, "0", *map(str,bounds)], text=True)
        rows = csv.DictReader(io.StringIO(output))
        for rec, i in zip(rows, np.flatnonzero(keep), strict=True):
            assert (int(rec["row"]),int(rec["column"])) == (row[i],col[i])
            assert abs(float(rec["latitude"]) - lat[i]) < 2e-6
            assert abs((float(rec["longitude"]) - lon[i]+180)%360-180) < 2e-6
            assert (float(rec["value"]) if rec["value"] else 9999) == values[i]
    print(shape, scan, int(visible.sum()), "visible samples")
    for offset, raw in [(68,1000000), (55,0xffffffff), (47,0), (64,360000001)]:
        bad = msg.copy()
        struct.pack_into(">I", bad, at+offset, raw)
        path.write_bytes(bad)
        r = subprocess.run(["node",CLI,"window",path,"0","-180","-90","180","90"],
                           capture_output=True)
        assert r.returncode == 2 and not r.stdout


def oblique(path, latitude, angle, ortho, shift=0.25):
    msg, at, values = fixture()
    def signed(deg):
        return int(abs(deg)*1e6) | (0x80000000 if deg < 0 else 0)
    msg[at+14] = 5
    struct.pack_into(">IIII",msg,at+30,21,17,signed(latitude),172000000)
    struct.pack_into(">IIIIBIIII",msg,at+47,18,14,int((10+shift)*1000),int((8+shift)*1000),64,
                     signed(angle),0xffffffff if ortho else 6610000,0,0)
    path.write_bytes(msg)
    a = 6378137.
    row,col = np.divmod(np.arange(len(values)),21)
    x,y = (col-10-shift)/9, (row-8-shift)/7 * (6356752.314245179/a)
    t = np.radians(angle)
    cos,sin = np.cos(t),np.sin(t)
    if ortho:
        proj = Transformer.from_pipeline(
            f"+proj=ortho +ellps=WGS84 +lat_0={latitude} +lon_0=172")
        lon,lat = proj.transform((x*cos+y*sin)*a, (y*cos-x*sin)*a,direction="INVERSE")
    else:
        # Independent ECEF construction via PROJ, solve both roots numerically.
        cart = Transformer.from_crs(4979,4978,always_xy=True)
        foot = np.array(cart.transform(172.,latitude,0.))
        up = np.array(cart.transform(172.,latitude,a))-foot
        up /= np.linalg.norm(up)
        east = np.cross([0.,0.,1.],up)
        east /= np.linalg.norm(east)
        north = np.cross(up,east)
        height = max(np.roots([1.,2*foot@up,foot@foot-(6.61*a)**2]))
        camera = foot+height*up
        axes = np.array([a,a,6356752.314245179])
        u,v = x*np.arcsin(1/6.61), y*np.arcsin(1/6.61)
        rays = (np.outer(np.sin(u)*np.cos(v),east*cos-north*sin)
                + np.outer(np.sin(v),east*sin+north*cos)
                - np.outer(np.cos(u)*np.cos(v),up))
        lat,lon = np.full(len(x),np.nan),np.full(len(x),np.nan)
        for i,ray in enumerate(rays):
            p,d = camera/axes,ray/axes
            roots = np.roots([d@d,2*p@d,p@p-1])
            if np.isreal(roots).all() and min(roots)>0:
                lon[i],lat[i],_ = cart.transform(*(camera+min(roots)*ray),direction="INVERSE")
    if shift == 0 and angle == 0:
        # At the two exact equatorial tangencies, roots coalesce and
        # np.roots loses precision. Use the right triangle at the limb.
        assert latitude == 0 and angle == 0 and not ortho
        limb = (row == 8) & (abs(col - 10) == 9)
        lat[limb] = 0.
        lon[limb] = 172 + np.sign(x[limb])*np.degrees(np.arccos(1/6.61))
    visible = np.flatnonzero(np.isfinite(lat)&np.isfinite(lon))
    assert 0 < len(visible) < len(values)
    out = subprocess.check_output(["node",CLI,"window",path,"0","-180","-90","180","90"],text=True)
    for rec,i in zip(csv.DictReader(io.StringIO(out)),visible,strict=True):
        assert (int(rec["row"]),int(rec["column"])) == (row[i],col[i])
        assert abs(float(rec["latitude"])-lat[i]) < 2e-6, (i,rec,lat[i])
        delta = abs((float(rec["longitude"])-lon[i]+180)%360-180)
        assert delta < 2e-6, (i,rec,lon[i],delta)
        assert (float(rec["value"]) if rec["value"] else 9999) == values[i]
    print("oblique",latitude,angle,ortho,len(visible))


def external(path):
    # Mixed-edition stream. Pin and isolate its first GRIB2 field.
    url = ("https://raw.githubusercontent.com/ecmwf/eccodes/"
           "108e8b98c5796ebddfa6e85ba4413440a86a3204/tests/grib_to_gridspec/space_view.grib")
    with urllib.request.urlopen(url, timeout=30) as response:
        raw = response.read(183)
    assert hashlib.sha256(raw).hexdigest() == "feb864b7e3ba0a1942e55f0fa665a340ebce0eb90238755053c82df921e1ec21"
    path.write_bytes(raw)
    h = ec.codes_new_from_message(raw)
    try:
        lat = ec.codes_get_array(h, "latitudes")
        lon = (ec.codes_get_array(h, "longitudes")+180)%360-180
        values = ec.codes_get_values(h)
        for w,s,e,n in [(-0.5,44.5,0.5,45.5),(9,36,10,37),(-12,51,-11,52)]:
            indices = np.flatnonzero((lon>=w)&(lon<=e)&(lat>=s)&(lat<=n))
            assert len(indices)
            out = subprocess.check_output(["node",CLI,"window",path,"0",*map(str,(w,s,e,n))],text=True)
            for rec,i in zip(csv.DictReader(io.StringIO(out)),indices,strict=True):
                assert int(rec["row"])*1900+int(rec["column"]) == i
                assert abs(float(rec["latitude"])-lat[i]) < 2e-6
                assert abs(float(rec["longitude"])-lon[i]) < 2e-6
                assert float(rec["value"]) == values[i]
            print("ECMWF window", w,s,len(indices))
    finally:
        ec.codes_release(h)


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as directory:
        external(Path(directory)/"external.grib2")
        for args in [(6,64,6371229,6371229), (2,128,6378160,6356775),
                     (3,0,6378137,6356752), (4,192,6378137,6356752.314),
                     (5,64,6378137,6356752.314245179), (7,128,6378137,6356752)]:
            verify(Path(directory)/"geos.grib2", *args)

        oblique(Path(directory)/"limb.grib2",0,0,False,0)
        for lat,angle in [(38,27),(-55,-42),(15,0),(0,90)]:
            for ortho in (False,True):
                oblique(Path(directory)/"oblique.grib2",lat,angle,ortho)
