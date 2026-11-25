#!/usr/bin/env python3
"""Turns the generator's downloaded pictures into game assets in assets/ (cut-outs, crops, soft edges). Not part of the game.
Run: python3 tools/make_art.py [folder with the downloads]   (default ~/Downloads)
Each entry in ART names the download (by the start of its file name), the result's name and how to cut the background:
  alpha    the picture already has transparency: just crop to what is drawn
  black    glowing things on black: alpha = the brightest channel (clouds, fog, rings), colours un-multiplied
  blackfill black background cut from the outside in, so dark parts inside stay solid (the portal, props)
  magenta  solid magenta background keyed out (the near ruins)
  opaque   used as it is (a full painted scene)
`fade` softens the left and right edges over that many px, so neighbouring pictures overlap without a hard edge.
Needs numpy and Pillow.
"""
import os, sys
import numpy as np
from PIL import Image

ART = [
    # (download starts with, result, mode, options)
    ("Apocalyptic City Under a Ringed Eclipse.png", "backdrop_ruins", "opaque", {}),
    ("Molten Stormcloud Horizon-1", "clouds_red1", "black", {}),
    ("Crimson Firelight Storm Clouds-2", "clouds_red2", "black", {}),
    ("Crimson Storm Clouds with Fiery Light-3", "clouds_red3", "black", {}),
    ("Towering Charcoal Smoke Plume-1", "smoke_column1", "alpha", {}),
    ("Towering Charcoal Smoke Plume-2", "smoke_column2", "alpha", {}),
    ("Crimson Fog Across the Darkness", "fog_band", "black", {"fade": 450}),
    ("Fiery Post-Apocalyptic Tower Ruins-1", "ruins_near1", "magenta", {"fade": 260}),
    ("Flaming Collapsed Tower on Magenta-3", "ruins_near2", "magenta", {"fade": 260}),
    ("Fiery Solar Eclipse Ring", "sun_eclipse", "alpha", {}),
    ("Molten Cosmic Portal Gate", "portal", "blackfill", {}),
    ("Molten Magenta Volcanic Boulder-1", "boulder1", "alpha", {}),
    ("Glowing Neon Lava Boulder-2", "boulder2", "alpha", {}),
    ("Molten Veins Volcanic Boulder-3", "boulder3", "alpha", {}),
    ("Neon Aqua Energy Ring", "ring", "black", {}),
    ("Cracked Magenta Bridge Slab with Rebar", "bridge_slab", "alpha", {}),
    ("Ruined Magenta Hazard-Striped Pillar", "bridge_pillar", "alpha", {}),
    ("Molten Lavafall in Darkness", "lava_fall", "black", {}),
    ("Rusty Abandoned Sedan Wreck-1", "wreck_car1", "alpha", {}),
    ("Post-Apocalyptic Rusted Hatchback-2", "wreck_car2", "alpha", {}),
    ("Rust-Covered Post-Apocalyptic Semi-Truck", "wreck_truck", "alpha", {}),
    ("Rusty Crumpled Highway Guardrail Segment", "guardrail", "alpha", {}),
    ("Gnarled Ancient Tree on Rocky Roots-1", "dead_tree_big", "alpha", {}),
    ("Twisted Ancient Dead Tree-2", "dead_tree_small", "alpha", {}),
]

def load(folder, start):
    names = sorted(f for f in os.listdir(folder) if f.startswith(start))
    names = [n for n in names if "(1)" not in n] or names
    return Image.open(os.path.join(folder, names[0])).convert("RGBA")

def smooth(x, a, b):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3 - 2 * t)

def crop_to_alpha(rgb, a, pad=2):
    ys, xs = np.where(a > 0.25)
    y0, y1, x0, x1 = max(ys.min() - pad, 0), ys.max() + 1 + pad, max(xs.min() - pad, 0), xs.max() + 1 + pad
    return rgb[y0:y1, x0:x1], a[y0:y1, x0:x1]

def cut_black(rgb):
    a = rgb.max(axis=2) / 255.0
    a = np.clip(a * 1.15, 0, 1)
    colour = rgb / np.maximum(rgb.max(axis=2, keepdims=True) / 255.0 * 1.0, 1e-3)
    return np.clip(colour, 0, 255), a

def cut_black_fill(rgb, limit=10):
    cand = rgb.max(axis=2) < limit
    bg = np.zeros_like(cand)
    bg[0, :], bg[-1, :], bg[:, 0], bg[:, -1] = cand[0, :], cand[-1, :], cand[:, 0], cand[:, -1]
    for _ in range(4000):
        n = bg.copy()
        n[1:] |= bg[:-1]; n[:-1] |= bg[1:]; n[:, 1:] |= bg[:, :-1]; n[:, :-1] |= bg[:, 1:]
        n &= cand
        if (n == bg).all():
            break
        bg = n
    return rgb, blur(blur((~bg).astype(np.float32)))

def blur(a):
    p = np.pad(a, 1, mode="edge")
    return sum(p[i:i + a.shape[0], j:j + a.shape[1]] for i in range(3) for j in range(3)) / 9

def cut_magenta(rgb):
    d = np.sqrt(((rgb - np.array([255.0, 0.0, 255.0])) ** 2).sum(axis=2))
    a = smooth(d, 90.0, 190.0)
    # spill: pixels that are still pinkish (red and blue high, green low) are swapped for a dark smoky grey of the same brightness
    pink = np.clip(((rgb[..., 0] + rgb[..., 2]) / 2.0 - rgb[..., 1] - 35.0) / 60.0, 0.0, 1.0)
    lum = rgb.mean(axis=2, keepdims=True)
    grey = np.dstack([lum[..., 0] * 0.55, lum[..., 0] * 0.42, lum[..., 0] * 0.42])
    rgb = rgb * (1.0 - pink[..., None]) + grey * pink[..., None]
    return rgb, a

def fade_edges(a, px):
    w = a.shape[1]
    ramp = np.minimum(np.minimum(np.arange(w), np.arange(w)[::-1]) / px, 1.0)[None, :]
    return a * (ramp * ramp * (3 - 2 * ramp))

def main():
    folder = os.path.expanduser(sys.argv[1] if len(sys.argv) > 1 else "~/Downloads")
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets")
    for start, name, mode, opt in ART:
        try:
            im = load(folder, start)
        except IndexError:
            print("MISSING", start); continue
        arr = np.asarray(im).astype(np.float32)
        rgb, a = arr[..., :3], arr[..., 3] / 255.0
        if mode == "opaque":
            a = np.ones_like(a)
        elif mode == "black":
            rgb, a = cut_black(rgb)
        elif mode == "blackfill":
            rgb, a = cut_black_fill(rgb)
        elif mode == "magenta":
            rgb, a = cut_magenta(rgb)
        if mode != "opaque":
            rgb, a = crop_to_alpha(rgb, a)
        if opt.get("fade"):
            a = fade_edges(a, opt["fade"])
        res = np.dstack([np.clip(rgb, 0, 255), np.clip(a, 0, 1) * 255]).astype(np.uint8)
        Image.fromarray(res).save(os.path.join(out, name + ".png"))
        print("%-16s %-9s %s" % (name, mode, res.shape[1::-1]))

main()
