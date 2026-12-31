"""Prepare a nearby clap and two distinct rolling tails from stereo WAVs.
Run from the repository root with the close and distant takes in that order.
"""
from pathlib import Path
import subprocess
import sys

import numpy as np
from scipy import signal
from scipy.io import wavfile

RATE = 32000


def excerpt(path, start, end, name, high, attack, release):
    sr, raw = wavfile.read(path)
    mono = raw[int(start*sr):int(end*sr)].astype(float).mean(axis=1)
    x = signal.resample_poly(mono, RATE, sr)
    x = signal.sosfilt(signal.butter(2, [29, high], fs=RATE, btype='band', output='sos'), x)
    t = np.arange(x.size)/RATE
    x *= np.minimum(t/attack, 1)*np.minimum(t[::-1]/release, 1)**2
    x = .83*np.tanh(x*1.45/np.max(np.abs(x)))
    out = Path('game/audio')/(name+'.vorbis')
    subprocess.run(['ffmpeg','-loglevel','error','-y','-f','f32le','-ar',str(RATE),
                    '-ac','1','-i','-', '-c:a','libvorbis','-q:a','5','-f','ogg',
                    str(out)],input=x.astype('<f4').tobytes(),check=True)


if __name__ == '__main__':
    excerpt(sys.argv[1], .156, 3.55, 'clap', 12900, .004, .79)
    excerpt(sys.argv[2], .786, 6.55, 'rumble', 1200, .042, 1.35)
    excerpt(sys.argv[2], 2.82, 8.95, 'echo', 580, .087, 1.97)
