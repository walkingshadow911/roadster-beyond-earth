#!/usr/bin/env python3
"""Turns the generator's downloaded WAV files into the game's sounds in assets/audio/.
Not part of the game. Run: python3 tools/make_sounds.py [folder with the downloads]   (default ~/Downloads)
For each sound (matched by the start of its file name) it:
  - loops: takes the stretch `take` = (from, to) seconds (or all of it), then cross-fades the end into the start for `xf` seconds, so the
    loop point has no click (the loop is `xf` seconds shorter);
  - one-shots: cuts the silence off both ends, caps the length at `cap` seconds with a short fade-out;
  - then scales the peak to -3 dB, so every file starts at a similar level (the game sets each one's volume).
Output is 16-bit 48 kHz stereo WAV. Needs numpy.
"""
import sys, wave, glob, os
import numpy as np

SOUNDS = {
    # name: (kind, options)
    "engine_loop": ("loop", {"xf": 0.3}),
    "thruster_loop": ("loop", {"xf": 0.25}),
    "suction_loop": ("loop", {"take": (2.0, 8.0), "xf": 0.5}),
    "wheel_rock_loop": ("loop", {"xf": 0.25}),
    "boulder_rumble_loop": ("loop", {"xf": 0.4}),
    "ambience_earth_loop": ("loop", {"xf": 2.0}),
    "ambience_adrian_loop": ("loop", {"xf": 2.0}),
    "boost": ("shot", {"cap": 1.5}),
    "landing": ("shot", {"cap": 1.0}),
    "pickup_battery": ("shot", {"cap": 1.2}),
    "pickup_nitrogen": ("shot", {"cap": 1.2}),
    "crash": ("shot", {"cap": 3.0}),
    "glass_break": ("shot", {"cap": 2.5}),
    "bridge_collapse": ("shot", {"cap": 3.5}),
    "portal_swell": ("shot", {"cap": 4.0}),
    "title_card": ("shot", {"cap": 3.0}),
    "ui_click": ("shot", {"cap": 0.4}),
}
RATE = 48000
SILENCE = 10 ** (-50 / 20)           # below this (-50 dB) counts as silence

def read(path):
    with wave.open(path) as w:
        assert w.getsampwidth() == 2 and w.getframerate() == RATE, (path, w.getsampwidth(), w.getframerate())
        data = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(np.float32) / 32768.0
        return data.reshape(-1, w.getnchannels())

def write(path, x):
    x = np.clip(x, -1.0, 1.0)
    with wave.open(path, "wb") as w:
        w.setnchannels(x.shape[1]); w.setsampwidth(2); w.setframerate(RATE)
        w.writeframes((x * 32767).astype(np.int16).tobytes())

def loud_span(x):
    env = np.abs(x).max(axis=1)
    idx = np.where(env > SILENCE)[0]
    return (idx[0], idx[-1] + 1) if len(idx) else (0, len(x))

def make_loop(x, xf, take=None):
    if take:
        x = x[int(take[0] * RATE):int(take[1] * RATE)]
    n = int(xf * RATE)
    loop = x[n:].copy()
    fade = np.linspace(0.0, 1.0, n)[:, None]
    loop[-n:] = x[-n:] * (1.0 - fade) + x[:n] * fade           # the end melts into the start
    return loop

def make_shot(x, cap):
    a, b = loud_span(x)
    x = x[a:min(b + int(0.05 * RATE), a + int(cap * RATE))]
    n = min(int(0.04 * RATE), len(x))
    x[-n:] *= np.linspace(1.0, 0.0, n)[:, None]
    return x

def main():
    folder = os.path.expanduser(sys.argv[1] if len(sys.argv) > 1 else "~/Downloads")
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio")
    os.makedirs(out, exist_ok=True)
    for name, (kind, opt) in SOUNDS.items():
        found = sorted(glob.glob(os.path.join(folder, name + "*.wav")) + glob.glob(os.path.join(folder, name + ".ogg*.wav")))
        if not found:
            print("MISSING", name); continue
        x = read(found[-1])
        y = make_loop(x, opt["xf"], opt.get("take")) if kind == "loop" else make_shot(x, opt["cap"])
        y = y * (10 ** (-3 / 20) / max(np.abs(y).max(), 1e-6))
        write(os.path.join(out, name + ".wav"), y)
        print("%-22s %-5s %5.1fs -> %5.1fs" % (name, kind, len(x) / RATE, len(y) / RATE))

main()
