"""Geometry, equilibrium and electrical checks. Run from this folder or repo root."""
import json
import unittest
from math import isclose
from tank import DEFAULT, lines, shell, submerged, roll_slope, evaluate, power


def bottom(mesh,x,z):
    # First intersection from below at a body-fixed plan position.
    hits = []
    for (a,b,c),(d,e,f),(g,h,i) in mesh:
        det = (d-a)*(i-c)-(g-a)*(f-c)
        if abs(det)<1e-12:
            continue
        s = ((x-a)*(i-c)-(z-c)*(g-a))/det
        t = ((z-c)*(d-a)-(x-a)*(f-c))/det
        if min(s,t,1-s-t)>=-1e-9:
            hits.append(b+s*(e-b)+t*(h-b))
    return min(hits)


def clearance(mesh,x0,x1,z0,z1,y):
    # Sample base of a rectangular envelope every ~25 mm or better.
    from math import ceil
    nx,nz = max(1,ceil((x1-x0)*40)),max(1,ceil((z1-z0)*40))
    return min(y-bottom(mesh,x0+(x1-x0)*i/nx,z0+(z1-z0)*j/nz)
               for i in range(nx+1) for j in range(nz+1))


def survey(spec):
    mesh = list(shell(lines(spec["hull"])))
    cases = {
        "full sole": (-.85,.85,-1.8915,.4035,-.36),
        "central aisle": (-.30,.30,-1.8,.40,-.34),
        "electronics shelf": (-.319,.409,-2.2155,-1.7905,-.278),
        "A1 electronics shelf": (-.319,.409,-2.2155,-1.7905,-.132),
        "A1 bulkhead": (-.74,.74,-2.254,-2.206,.03),
        "A1 cheeks": (-.921,.921,-1.825,-1.775,.026),
        "A1 door travel": (-.638,.728,-1.872,-1.836,-.049),
        "A1 side lining": (.846,.922,-1.891,.553,.02),
        "A1 lower shelf": (.442,.851,-.88,.38,-.135),
        "A1 sofa": (-.895,-.283,-1.763,.367,-.041),
        "A1 first step": (-.428,.428,.363,.553,-.33),
        "battery": (-.315,.315,1.16,1.48,-.24),
        "second battery": (-.315,.315,1.90,2.22,-.24)
    }
    return {name:clearance(mesh,*params) for name, params in cases.items()}


class Study(unittest.TestCase):
    def setUp(self):
        self.spec = json.loads(DEFAULT.read_text())
        self.e = self.spec["electrical"]

    def test_box(self):
        # 6 x 2 x 1 m submerged. A transverse slope moves B by Iu/V.
        mesh = list(shell([[(0,-1,z),(1,-1,z),(1,1,z)] for z in (-3,3)]))
        v,b = submerged(mesh,[0,.12,0])
        self.assertAlmostEqual(v,12)
        self.assertAlmostEqual(b[0],.04)
        self.assertAlmostEqual(b[1],-.5+.12**2/6)
        self.assertAlmostEqual(b[2],0)
        # Upright GM of box about centreline = 1/3 - (yG - yB).
        self.assertAlmostEqual(roll_slope(mesh,[0,0,0],(0,-.4,0)),1/3-.1,6)
        v,b = submerged(mesh,[.25,0,.1])
        self.assertAlmostEqual(v,15)
        self.assertAlmostEqual(b[2],.24)

    def test_original(self):
        mesh = list(shell(lines(self.spec["hull"],True)))
        v,b = submerged(mesh,[0,0,0])
        self.assertTrue(isclose(v,7.04708,rel_tol=.003))
        self.assertAlmostEqual(b[0],0.)

    def test_balance(self):
        for name in self.spec["cases"]:
            r = evaluate(self.spec,name)
            self.assertGreater(r["slope"],0)
            self.assertAlmostEqual(r["volume"]*self.spec["density_kg_m3"],r["kg"],4)
            from math import tan, radians
            for axis, angle in [("x","heel"),("z","trim")]:
                gap = r["b"+axis]-r["g"+axis]+tan(radians(r[angle]))*(r["by"]-r["gy"])
                self.assertAlmostEqual(gap,0,7)

    def test_transfer(self):
        def row(k):
            return evaluate(self.spec,k)
        self.assertAlmostEqual(row("party")["kg"]-row("solo")["kg"],460.)
        self.assertAlmostEqual(row("solo")["kg"]-row("strip_500")["kg"],500.)
        self.assertGreater(row("aft_500")["stern"],row("low_500")["stern"])
        self.assertGreater(row("party")["deepest"],row("party_bags_forward")["deepest"])
        self.assertGreater(row("low_500")["slope"],row("high_500")["slope"])
        self.assertGreater(row("foredeck")["bow"],row("solo")["bow"])
        self.assertGreater(row("starboard")["heel"],row("party")["heel"])
        # Mirror every lateral lever arm, including the helm.
        a = row("starboard")
        for items in [self.spec["components"],self.spec["cases"]["starboard"]]:
            for item in items.values():
                item[1] *= -1
        b = row("starboard")
        self.assertAlmostEqual(a["heel"],-b["heel"],6)
        self.assertAlmostEqual(a["trim"],b["trim"],6)

    def test_fit(self):
        gaps = survey(self.spec)
        print("Signed vertical gaps (mm)", {k:round(v*1000) for k,v in gaps.items()})
        self.assertLess(gaps["full sole"],0)
        self.assertLess(gaps["electronics shelf"],0)
        for key,gap in gaps.items():
            if key.startswith('A1 '):
                self.assertGreater(gap,.03,key)
        self.assertGreater(gaps["central aisle"],.03)
        self.assertGreater(gaps["battery"],.03)
        self.assertGreater(gaps["second battery"],.03)

    def test_energy(self):
        e = self.e
        self.assertAlmostEqual(e["battery_V"]*e["battery_Ah"],5120)
        self.assertAlmostEqual(power(e,3000)*3028,4096)
        self.assertAlmostEqual(power(e,1000,packs=2),2*power(e,1000))
        self.assertGreater(power(e,1000,.5),power(e,1000))
        self.assertLess((e["rated_input_W"]+e["house_W"])/41.6,e["max_discharge_A"])


if __name__ == "__main__":
    unittest.main()
