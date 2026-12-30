"""Check observed Harwich events and the game transfer. Requires SciPy as well as UTide."""
import json
from datetime import datetime, timezone
import numpy as np
from scipy.signal import find_peaks
from export import HERE, reference


def utc(day):
    return datetime.fromisoformat(day).replace(tzinfo=timezone.utc).timestamp()


def show(t):
    return datetime.fromtimestamp(t,timezone.utc).strftime("%d %b %H:%M UTC")


def peaks(z, sign):
    return find_peaks(z*sign, distance=28, prominence=1)[0]


def check_gauge():
    js = (HERE.parent / "fixture.js").read_text()
    obs = np.array(json.loads(js.split(" = ")[1].strip().rstrip(";"))["levels"])
    assert len(obs) == 1345
    pred = reference(utc("2026-12-11")+np.arange(len(obs))*900)
    print("Harwich, correlation %.4f, centred RMS difference %.3f m" %
          (np.corrcoef(obs,pred)[0,1], np.std(obs-pred)))
    assert np.corrcoef(obs,pred)[0,1] > .95
    for name, sign in [("high",1),("low",-1)]:
        i, j = peaks(obs,sign), peaks(pred,sign)
        assert len(i)==len(j) and max(abs(i-j))<12
        print(name,len(i),"mean absolute time difference %.2f min" % (15*np.mean(abs(i-j))))
    print("Highest observed in fortnight",show(utc("2026-12-11")+obs.argmax()*900),max(obs))


def check_year(year):
    table = json.loads((HERE.parents[1] / "game/almanac/harmonics.json").read_text())

    def local(t):
        d = (t-946684800)/86400
        gains = {"M2":1.95/1.31757243, "S2":.45/.3659488}
        return sum(gains.get(k,1.25)*a*np.cos(c0+d*(c1+d*(c2+d*c3))) for k,a,c0,c1,c2,c3 in table)

    t = np.arange(utc(f"{year}-01-01"),utc(f"{year+1}-01-01"),900)
    z = .05 + local(t-2160+720*np.tanh(local(t-2160)/1.3))
    # Compare consecutive turns and sample the fortnightly envelope.
    i = np.sort(np.r_[peaks(z,1),peaks(z,-1)])
    change = abs(np.diff(z[i]))
    a, b = i[change.argmax():change.argmax()+2]
    print(year, "game estimate, 15 min grid, m AOD")
    print("Largest range",show(t[a]),show(t[b]),max(change))
    print("Highest water",show(t[z.argmax()]),max(z))
    for name, sign in [("high",1), ("low",-1)]:
        pair = np.convolve(z[peaks(z,sign)],[.5,.5],"valid")
        print(name,"spring / neap proxies",*[np.mean(pair[find_peaks(s*pair,distance=22)[0]]) for s in [sign,-sign]])


if __name__ == "__main__":
    check_gauge()
    check_year(2026)
