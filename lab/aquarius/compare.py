"""Reproduce the dimension, uncertainty and power comparisons in the study."""
from copy import deepcopy
import json
import math
from tank import DEFAULT, evaluate, inventory, lines, power, shell, submerged


def area(triangle):
    a,b,c = (math.dist(x,y) for x,y in zip(triangle,triangle[1:]+triangle[:1]))
    half = .5*(a+b+c)
    return math.sqrt(max(0.,half*(half-a)*(half-b)*(half-c)))


def speed(motor, e):
    """Deep, still water extrapolation of the legacy drag law, in knots."""
    lo,hi = 0.,10.
    for _ in range(50):
        v = (lo+hi)/2
        thrust = min(940*(motor/e["rated_input_W"])**.71,
                     e["effective_fraction"]*motor/max(.45,v))
        if v*(28+60*v+6*v**3) > thrust:
            hi = v
        else:
            lo = v
    return (lo+hi)*.5*1.943844


def report(s):
    rho = s["density_kg_m3"]
    for original in [True,False]:
        mesh = list(shell(lines(s["hull"],original)))
        print("Legacy" if original else "Candidate", "m² incl. rim and ends", sum(map(area,mesh)))
        print("Volume at paint line", submerged(mesh,[0,0,0])[0])
        if original:
            lo,hi = -.66,0.
            for _ in range(40):
                h = (lo+hi)/2
                if submerged(mesh,[h,0,0])[0]*rho > 1120:
                    hi = h
                else:
                    lo = h
            print("Legacy at 1120 kg, held level, m below paint", -h)
    print("Mass and CG",inventory(s,"solo"))
    for density in [1000,1020,1025]:
        r = evaluate(dict(s,density_kg_m3=density),"solo")
        print("Density",density,"deepest",r["deepest"])
    for factor in [.85,1.15]:
        variant = deepcopy(s)
        for k in ("shell","structure","deck","coachroof_and_glass"):
            variant["components"][k][0] *= factor
        r = evaluate(variant,"solo")
        print("Structure multiplier",factor,"kg",r["kg"],"deepest",r["deepest"])
    e = s["electrical"]
    print("Input W | knots | hours dark | nm dark | hours half sun | hours dark from 78%")
    for watts in [300,750,1500,e["rated_input_W"]]:
        kn = speed(watts,e)
        hours = power(e,watts)
        print(watts,*(f"{x:.2f}" for x in (kn,hours,kn*hours,power(e,watts,.5),power(e,watts,0,.78))))


if __name__ == "__main__":
    report(json.loads(DEFAULT.read_text()))
