"""Static flotation experiment. Python 3.10+, standard library. SI throughout."""
import argparse
import csv
import json
import math
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
DEFAULT = HERE / "aquarius.json"


def inventory(s, case):
    """Each override is a replacement by ID, never an implicit second item."""
    items = s["components"].copy()
    overrides = s["cases"][case].copy()
    if "include" in overrides:
        items.update(s["cases"][overrides.pop("include")])
    items.update(overrides)
    if any(len(row) != 4 or row[0] < 0 or not all(map(math.isfinite, row))
           for row in items.values()):
        raise ValueError("Expected [nonnegative mass, x, y, z] for each component")
    mass = sum(row[0] for row in items.values())
    return mass, tuple(sum(row[0]*row[i] for row in items.values())/mass for i in (1, 2, 3))


def lines(h, original=False):
    """From keel out to starboard. Preserve the five edge bands and the flare."""
    result = []
    for i, (z, w, top, r) in enumerate(h["stations_z_halfbeam_sheer_rake"]):
        if original:
            bottom = h["original_bands_y_width_rake"]
        else:
            keel, chine = h["candidate_keel_chine_y"][i]
            bottom = [(keel, 0, .90), (chine, h["candidate_chine_fraction"], .86)]
        section = [(w*f, y, z+k*r) for y, f, k in bottom]
        section += [(w*.903, .105, z+.82*r), (w*.985, top-.181, z+.14*r),
                    (w*.99, top-.166, z+.13*r), (w*1.006, top-.068, z+.036*r),
                    (w, top-.025, z), (w*.84, top, z)]
        result.append(section)
    return result


def shell(sections):
    """Oriented triangles. End plates follow the rake. Open at the sheer."""
    def mirror(p):
        return (-p[0], p[1], p[2])

    def centre(p):
        return (0., p[1], p[2])

    def quad(a, b, c, d):
        for tri in ((a,b,c), (a,c,d)):
            yield tri
            yield tuple(map(mirror, reversed(tri)))

    for fore, aft in zip(sections, sections[1:]):
        for i in range(len(fore)-1):
            yield from quad(fore[i], fore[i+1], aft[i+1], aft[i])
    for end in (sections[0], sections[-1]):
        for a,b in zip(end, end[1:]):
            if end is sections[0]:
                a,b = b,a
            yield from quad(centre(a), a, b, centre(b))


def level(p, plane):
    h, u, v = plane
    return p[1] - h - u*p[0] - v*p[2]


def submerged(mesh, plane):
    """Clip each face. With tetrahedron apex on the cut, cap volume is zero."""
    h = plane[0]
    total = mx = my = mz = 0.
    for tri in mesh:
        a = tri[-1]
        da = level(a, plane)
        poly = []
        for b in tri:
            db = level(b, plane)
            if (da < 0) != (db < 0):
                t = da/(da-db)
                poly.append(tuple(x+t*(y-x) for x,y in zip(a,b)))
            if db < 0:
                poly.append(b)
            a, da = b, db
        if len(poly) < 3:
            continue
        x,y,z = poly[0]
        for (i,j,k),(l,m,n) in zip(poly[1:],poly[2:]):
            d = x*((j-h)*n-k*(m-h)) + (y-h)*(k*l-i*n) + z*(i*(m-h)-(j-h)*l)
            total += d
            mx += d*(x+i+l)
            my += d*(y+j+m+h)
            mz += d*(z+k+n)
    if total <= 0:
        raise ValueError("Dry or inverted mesh")
    return total/6, (mx/(4*total), my/(4*total), mz/(4*total))


def linear(a, b):
    rows = [list(row)+[value] for row,value in zip(a,b)]
    for j in range(3):
        k = max(range(j,3), key=lambda i: abs(rows[i][j]))
        rows[k],rows[j] = rows[j],rows[k]
        pivot = rows[j][j]
        if abs(pivot)<1e-10:
            raise ValueError("Singular flotation problem")
        rows[j] = [x/pivot for x in rows[j]]
        for i in range(3):
            if i != j:
                rows[i] = [x-rows[i][j]*y for x,y in zip(rows[i],rows[j])]
    return [row[-1] for row in rows]


def solve(mesh, mass, gravity, rho):
    target = mass/rho
    gx,gy,gz = gravity

    def residual(p):
        vol,(x,y,z) = submerged(mesh,p)
        # G and B must share a world vertical, normal to the waterplane.
        return vol-target, x-gx+p[1]*(y-gy), z-gz+p[2]*(y-gy)

    p = [-.12, 0., 0.]
    for _ in range(30):
        r = residual(p)
        if max(map(abs,r)) < 1e-8:
            return p
        columns = []
        for j in range(3):
            q = p.copy()
            q[j] += 1e-5
            columns.append([(x-y)*1e5 for x,y in zip(residual(q),r)])
        step = linear(zip(*columns),r)
        factor = 1/max(1., abs(step[0])/.10, abs(step[1])/.12, abs(step[2])/.05)
        p = [x-factor*dx for x,dx in zip(p,step)]
    raise ValueError("No nearby flotation solution")


def roll_slope(mesh, p, g):
    """Derivative of the restoring lever with trim held and volume preserved."""
    def state(plane):
        volume,b = submerged(mesh,plane)
        arm = (b[0]-g[0]+plane[1]*(b[1]-g[1]))/math.hypot(1,*plane[1:])
        return volume,arm

    def diff(axis):
        a,c = list(p),list(p)
        a[axis] -= .0001
        c[axis] += .0001
        return [(y-x)/.0002 for x,y in zip(state(a),state(c))]

    vh,ah = diff(0)
    vu,au = diff(1)
    return (au-ah*vu/vh)*(1+p[1]**2)


def evaluate(s, name, original=False):
    h = s["hull"]
    sections = lines(h,original)
    mesh = list(shell(sections))
    mass, g = inventory(s,name)
    rho = s["density_kg_m3"]
    p = solve(mesh,mass,g,rho)
    vol,b = submerged(mesh,p)
    norm = math.hypot(1,p[1],p[2])

    def height(point):
        return level(point,p)/norm

    rim = [point for sec in sections for point in (sec[-2],sec[-1])]
    free = min(height((sign*x,y,z)) for x,y,z in rim for sign in (-1,1))
    if free <= 0:
        raise ValueError("Sheer immersed, beyond open mesh")
    draught = -min(height(point) for tri in mesh for point in tri)
    skeg = -height(h["skeg_tip_m"])
    radius = s["electrical"]["prop_diameter_in"]*.0127
    # Vertical projection of the disc normal to the shaft (body z).
    extent = radius*math.hypot(1,p[1])/norm
    hub = -height(h["prop_centre_m"])
    slope = roll_slope(mesh,p,g)
    return dict(case=name, kg=mass, gx=g[0], gy=g[1], gz=g[2], volume=vol,
                bx=b[0], by=b[1], bz=b[2], line=p[0],
                heel=math.degrees(math.atan(p[1])), trim=math.degrees(math.atan(p[2])),
                bow=-height(sections[0][0]), stern=-height(sections[-1][0]),
                hull=draught, deepest=max(draught,skeg,hub+extent), rim=free, cover=hub-extent, slope=slope)


def power(e, motor, sun=0., soc=1., packs=1):
    usable = e["battery_V"]*e["battery_Ah"]*packs*max(0.,soc-e["reserve_fraction"])
    solar = e["solar_derate"]*sun*(e["roof_Wp"]+e["bow_Wp"])
    drain = motor+e["house_W"]-solar
    return usable/drain if drain > 0 else math.inf


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--spec",type=Path,default=DEFAULT)
    parser.add_argument("--original",action="store_true",help="legacy shell floated freely with study weights")
    parser.add_argument("--csv",action="store_true")
    parser.add_argument("cases",nargs="*")
    args = parser.parse_args()
    s = json.loads(args.spec.read_text())
    rows = [evaluate(s,name,args.original) for name in args.cases or s["cases"]]
    if args.csv:
        out = csv.DictWriter(sys.stdout,fieldnames=rows[0].keys(),lineterminator="\n")
        out.writeheader()
        for row in rows:
            out.writerow({k:round(v,6) if k!="case" else v for k,v in row.items()})
    else:
        print("Positive heel = starboard down, positive trim = stern down. Angles in degrees, lengths in m.")
        fields = "kg line heel trim bow stern hull deepest rim cover slope".split()
        print("case".ljust(17), *(f"{k:>8}" for k in fields))
        for row in rows:
            print(row["case"].ljust(17),*(f"{row[k]:8.3f}" for k in fields))


if __name__ == "__main__":
    main()
