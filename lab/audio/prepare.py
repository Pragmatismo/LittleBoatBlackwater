"""Offline voicing for Aquarius. Requires numpy, scipy and FFmpeg with libvorbis.
Supply three stereo WAVs (lapping, underway, roof rain) as positional arguments.
With no arguments only rebuild the synthesised sounds. Run from the repo root.
"""
import sys
import subprocess
from pathlib import Path

import numpy as np
from scipy import signal
from scipy.io import wavfile

RATE = 32000
OUT = Path('game/audio')
OUT.mkdir(exist_ok=True)
rng = np.random.default_rng(1913)


def band(x, a, b):
    return signal.sosfilt(signal.butter(2, (a, b), fs=RATE, btype='bandpass', output='sos'), x, axis=0)


def unit(x):
    return x / np.sqrt(np.mean(x*x, axis=0))


def time(seconds):
    return np.arange(int(RATE*seconds)) / RATE


def noise(t, lo, hi):
    return unit(band(rng.normal(size=len(t)), lo, hi))


def wave(t, hz):
    return np.sin(2*np.pi*t*hz)


def write(name, x, blend=0., level=.115):
    # Equal-power splice for uncorrelated textures. Periodic tones are exact
    # cycles. Impacts retain their dynamics and decay into a silent tail.
    if blend:
        n = int(blend*RATE)
        a = np.linspace(0, np.pi/2, n).reshape((-1,)+(1,)*(x.ndim-1))
        x = np.concatenate([x[n:-n], x[-n:]*np.cos(a)+x[:n]*np.sin(a)])
    elif name != "drive":
        x[-320:] *= np.linspace(1, 0, 320)
    x = .84*np.tanh(x * level / np.sqrt(np.mean(x*x)) / .84)
    subprocess.run(['ffmpeg','-loglevel','error','-y','-f','f32le','-ar',str(RATE),
                    '-ac',str(1 if x.ndim == 1 else 2),'-i','-', '-c:a','libvorbis',
                    '-q:a','4','-f','ogg',str(OUT/(name+'.vorbis'))], input=x.astype('<f4').tobytes(),check=True)


if len(sys.argv) > 1:
    for name, path in zip(('lap','rush','rain'), sys.argv[1:], strict=True):
        rate, raw = wavfile.read(path)
        x = signal.resample_poly(raw.astype(float), RATE, rate, axis=0)
        x = unit(band(x[RATE//5:-RATE//2], 55, 13900))
        if name == 'lap':
            # A few very close plops otherwise dominate the sheltered mix.
            envelope = signal.fftconvolve(np.mean(x*x,axis=1), np.ones(6400)/6400,mode='same')
            x /= np.maximum(1., envelope[:,None])**.34
        write(name, x, 1.35)

# Loaded electric drive. Torque ripple, slot whine and blade-frequency wash
# have different gain curves at runtime. Frequencies are design choices.
t = time(4)
shaft = t+.00013*wave(t,1.25)+.00003*wave(t,7.5)
tone = (.67*wave(shaft,96)+.26*wave(shaft,192)+.10*wave(shaft,384)+
        .044*wave(shaft,768)+.014*wave(shaft,1152))*(1+.12*wave(t,32))
# Join at a zero of the carrier without a fade or a tonal beat.
write('drive',tone,level=.10)
t = time(5)
wash = (noise(t,50,290)+.36*noise(t,300,1700))*(1+.28*wave(t,72)+.08*wave(t,24))
write('screw',wash,1.)
t = time(9.5)
write('gust',noise(t,32,120)+.24*noise(t,110,320),1.5)

# Vortex-like breath in a cluster of stays. Keep a wide, changing band,
# without a fixed note that follows the listener out to sea.
t = time(10)
wire = sum(noise(t,hz*.94,hz*1.06)*(.55+.45*wave(t,lfo))
           for hz,lfo in [(245,.32),(412,.25),(681,.49),(887,.16)])
write('stays',wire+1.9*noise(t,190,1600),1.7)

# Short rope contact, a hard fitting, then a hollow, inharmonic spar decay.
for name, modes in [('mast',[(383,11),(836,6),(1352,9),(2910,15),(4850,34)]),
                    ('wood',[(148,23),(318,18),(620,14),(1345,24),(2200,33)])]:
    t = time(.91)
    tap = sum(wave(t,f)*np.exp(-t*k)*a for (f,k),a in zip(modes,[.7,.55,.33,.21,.12]))
    tap += 1.25*noise(t,350,6800)*np.exp(-t*135)+.33*noise(t,110,1350)*np.exp(-t*54)
    write(name,tap*(1-np.exp(-1800*t)),level=.065)

for i in range(2):
    t = time(1.25)
    # Low panel knock followed by broken water, bubbles and draining spray.
    hit = (wave(t,68+14*i+41*np.exp(-t*14))+.7*noise(t,45,240))*np.exp(-15*t)
    hit += .42*noise(t,170,1800)*np.exp(-5*t)+.12*noise(t,2000,9800)*np.exp(-4*t)
    for j in range(135):
        u = np.maximum(0,t-rng.uniform(.02,.7))
        hz = rng.uniform(380,2700)
        hit += wave(u,hz*(1+.9*u))*np.exp(-u*hz*.09-t*4)*rng.uniform(.03,.28)
    write('bow'+str(i),hit*(1-np.exp(-270*t)),level=.095)

t = time(.83)
spray = noise(t,1100,11600)*.28 + noise(t,360,1800)*.32
for j in range(180):
    u = np.maximum(0,t-min(.62,rng.exponential(.105)))
    spray += wave(u,rng.uniform(660,5200))*np.exp(-u*370)*rng.uniform(.25,1.)
write('pane',spray*np.exp(-t*5)*(1-np.exp(-t*59)),level=.086)
