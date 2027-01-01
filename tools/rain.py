#!/usr/bin/env python3
"""Cuts the loops of the rain out of real recordings: rain.wav (on the road), patter.wav (on the helmet) and spray.wav (tyres on a wet road).
   python3 tools/rain.py       loads the clips and writes to godot/sound
They are CC0, from Freesound by way of FSD50K, where every clip is a small mono WAV. Needs numpy and scipy."""
import io, os, sys, urllib.request, wave
import numpy as np
from scipy import signal
SR = 32000; OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'godot', 'sound')
CLIPS = 'https://huggingface.co/datasets/Fhrozen/FSD50k/resolve/main/clips/'

def clip(name):
    w = wave.open(io.BytesIO(urllib.request.urlopen(CLIPS + name + '.wav').read())); x = np.frombuffer(w.readframes(w.getnframes()), '<i2').astype(float) / 32768
    return signal.resample_poly(x, 320, w.getframerate() // 100)

def even(x, secs):      # The same loudness all along, so that nobody hears where it begins again
    n = int(SR * secs); loud = np.sqrt(signal.fftconvolve(np.pad(x * x, n, mode='reflect'), np.hanning(n) / np.hanning(n).sum(), 'same')[n:-n]); return x / loud

def loop(x, start, secs, blend=0.7):      # The end runs into the beginning
    a, n, b = int(SR * start), int(SR * secs), int(SR * blend); y = x[a:a + n + b].copy(); assert len(y) == n + b; t = np.linspace(0, np.pi / 2, b); y[:b] = y[:b] * np.sin(t) + y[n:] * np.cos(t); return y[:n]

def band(x, low, high): return signal.sosfilt(signal.butter(2, (low, high), 'band', fs=SR, output='sos'), x)

def save(name, x, top):      # top: how far single drops stand out of the rest before they are rounded off
    x = x / np.std(x); x = top * np.tanh(x / top); x *= 0.9 / abs(x).max(); print(f'{name}: {len(x) / SR:.1f} s, {20 * np.log10(np.std(x)):.1f} dB')
    with wave.open(os.path.join(OUT, name + '.wav'), 'wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype('<i2').tobytes())

save('rain', loop(even(band(clip('dev/50059'), 110, 12000), 1.0), 0.5, 9.3), 5.0)
save('patter', loop(even(band(clip('eval/348024'), 160, 9000), 1.2), 0.2, 6.1), 6.0)
save('spray', loop(even(band(clip('eval/396489'), 140, 11000), 0.6), 2.0, 5.2), 4.0)
