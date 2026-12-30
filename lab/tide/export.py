"""Bake the Harwich TICON subset and UTide satellite terms for Godot.
Requires Python UTide and NumPy only when regenerating. See README.md.
"""
from collections import defaultdict
from pathlib import Path
import json
import numpy as np
from utide.harmonics import const, sat, shallow, FUV
from utide.astronomy import _coefs

HERE = Path(__file__).resolve().parent
DATA = json.loads((HERE / "harwich.json").read_text())
NAMES = [(s.decode() if isinstance(s, bytes) else s).strip() for s in const.name]
ALIASES = {"EP2": "EPS2", "LAMBDA2": "LDA2"}
TERMS = {ALIASES.get(r["name"], r["name"]): r for r in DATA["harmonic_constituents"]}
KEYS = [k for k in TERMS if k in NAMES and k not in ("SA", "SSA", "S1")]
assert len(KEYS) == 36
LAT = DATA["latitude"]


def multiply(left, right):
    result = defaultdict(complex)
    for a, x in left.items():
        for b, y in right.items():
            result[tuple(i+j for i, j in zip(a, b))] += x*y
    return result


def expand(i):
    # Compose shallow-water terms. Negative powers reverse phase only.
    if np.isfinite(const.nshallow[i]):
        result = {(0,)*6: 1.}
        start = int(const.ishallow[i])-1
        for j in range(start, start+int(const.nshallow[i])):
            power = shallow.coef[j]
            assert power == int(power)
            parent = expand(shallow.iname[j]-1)
            if power < 0:
                parent = {tuple(-np.array(d)): np.conj(x) for d, x in parent.items()}
            for _ in range(abs(int(power))):
                result = multiply(result, parent)
        return result
    d = const.doodson[i].astype(int)
    unit = np.exp(2j*np.pi*const.semi[i])
    result = defaultdict(complex, {tuple(d): unit})
    sine = np.sin(np.deg2rad(LAT))
    for j in np.flatnonzero(sat.iconst == i+1):
        offset = d.copy()
        offset[3:] += sat.deldood[j].astype(int)
        factor = [1., .36309*(1-5*sine**2)/sine, 2.59808*sine][int(sat.ilatfac[j])]
        result[tuple(offset)] += unit*factor*sat.amprat[j]*np.exp(2j*np.pi*sat.phcorr[j])
    return result


def bake():
    # UTC days from 2000-01-01 00:00. Shift UTide's epoch before export.
    shift = np.polynomial.Polynomial([730120.-693595.5, 1.])
    base = [np.polynomial.Polynomial(c*[1., 1., 1e-8, 1e-12])(shift) for c in _coefs]
    args = [base[1]-base[0]+np.polynomial.Polynomial([0.,360.])] + base
    result = []
    for key in KEYS:
        row = TERMS[key]
        for d, v in expand(NAMES.index(key)).items():
            amp = row["amplitude"]*abs(v)
            if amp < 1.e-6:
                continue
            poly = sum(int(n)*p for n, p in zip(d, args))
            c = np.pad(poly.coef, (0, 4-len(poly.coef)))
            c[0] = (c[0]+np.degrees(np.angle(v))-row["phase"]) % 360
            result.append([key, amp, *np.deg2rad(c)])
    return result


def reference(seconds):
    f, u, v = FUV(np.asarray(seconds)/86400+719163, 0, [NAMES.index(k) for k in KEYS], LAT, [False]*4)
    return np.sum(f*np.cos(2*np.pi*(u+v)-np.deg2rad([TERMS[k]["phase"] for k in KEYS]))
                  * [TERMS[k]["amplitude"] for k in KEYS], axis=1)


if __name__ == "__main__":
    table = bake()
    out = HERE.parents[1] / "game/almanac/harmonics.json"
    out.write_text("[\n"+",\n".join(json.dumps(r) for r in table)+"\n]\n")
    t = np.linspace(946684800, 4102444799, 401)
    d = (t-946684800)/86400.
    model = sum(a*np.cos(c0+d*(c1+d*(c2+d*c3))) for _, a, c0, c1, c2, c3 in table)
    err = abs(model-reference(t)).max()
    print(len(table), "terms. Peak discrepancy from UTide in metres", err)
    assert err < .0001
