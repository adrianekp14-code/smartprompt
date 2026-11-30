#!/usr/bin/env python3
"""Generate The Tithe's texture pack: tileable PBR maps for Roblox MaterialVariants.

Every texture is built from periodic noise (FFT-filtered), so it tiles with no seams.
Outputs to roblox-survival-game/textures/:  <Name>_color.png, <Name>_normal.png,
<Name>_roughness.png (and <Name>_metalness.png for metals), plus contact_sheet.png.

Colour maps carry the real colour of the surface. In game they are multiplied by the part's
Color, so parts using the pack are tinted white/grey (see Shared/TexturePack.luau).

Usage:  python3 tools/textures/make_textures.py [--size 512]
"""
from __future__ import annotations

import argparse
import os

import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "textures")

# ------------------------------------------------------------------ noise helpers

def fbm(n, beta=2.0, seed=0, lo=0.025):
    """Tileable fractal noise in [0,1]. beta: 1 = rough, 3 = smooth blobs. lo: cut low freqs."""
    rng = np.random.default_rng(seed)
    white = rng.standard_normal((n, n))
    f = np.fft.fft2(white)
    fx = np.fft.fftfreq(n)[:, None]
    fy = np.fft.fftfreq(n)[None, :]
    r = np.sqrt(fx * fx + fy * fy)
    r[0, 0] = 1
    amp = 1 / r ** (beta / 2)
    if lo:
        amp *= 1 - np.exp(-(r / lo) ** 2)
    amp[0, 0] = 0
    out = np.real(np.fft.ifft2(f * amp))
    out -= out.min()
    return out / max(out.max(), 1e-9)


def aniso(n, sx, sy, seed=0, lo=0.06):
    """Tileable noise stretched along one axis (thin streaks). sx, sy: relative frequency scales.
    Low frequencies are cut so streaks are many and thin instead of a few wide bands."""
    rng = np.random.default_rng(seed)
    f = np.fft.fft2(rng.standard_normal((n, n)))
    fx = np.fft.fftfreq(n)[:, None] * sy  # rows = y
    fy = np.fft.fftfreq(n)[None, :] * sx
    r = np.sqrt(fx * fx + fy * fy)
    r[0, 0] = 1
    amp = 1 / r ** 1.6
    amp *= 1 - np.exp(-(r / lo) ** 2)
    amp[0, 0] = 0
    out = np.real(np.fft.ifft2(f * amp))
    out -= out.min()
    return out / max(out.max(), 1e-9)


def smoothstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def blur(img, k=1):
    out = img.copy()
    for _ in range(k):
        out = (out + np.roll(out, 1, 0) + np.roll(out, -1, 0) + np.roll(out, 1, 1) + np.roll(out, -1, 1)) / 5
    return out


def normal_map(h, strength=4.0):
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5 * strength
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 0.5 * strength
    nz = np.ones_like(h)
    n = np.stack([-dx, dy, nz], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return ((n * 0.5 + 0.5) * 255).astype(np.uint8)


def rgb(c):
    return np.array(c, dtype=np.float64) / 255


def mix(a, b, t):
    t = t[..., None] if np.ndim(t) == 2 else t
    return a * (1 - t) + b * t


def cells(n, cols, rows, seed, stagger=0.5, jitter=0.0):
    """Running-bond grid. Returns (cell_id, u, v) with u,v in [0,1) within each cell."""
    y = np.arange(n)[:, None] / n * rows
    x = np.arange(n)[None, :] / n * cols
    row = np.floor(y).astype(int)
    xs = x + (row % 2) * stagger
    col = np.floor(xs).astype(int) % cols
    u = xs - np.floor(xs)
    v = y - row
    cid = row * cols + col
    return cid, u + 0 * v, v + 0 * u


def per_cell(cid, seed, count):
    rng = np.random.default_rng(seed)
    vals = rng.random(count + 1)
    return vals[np.clip(cid, 0, count)]


# ------------------------------------------------------------------ materials

def brick(n):
    cols, rows = 8, 24
    cid, u, v = cells(n, cols, rows, 1)
    mort_u, mort_v = 0.07, 0.16
    edge = np.minimum(np.minimum(u, 1 - u) / mort_u, np.minimum(v, 1 - v) / mort_v)
    face = smoothstep(0.6, 1.4, edge)
    chips = fbm(n, 1.2, 11)
    face = np.clip(face - smoothstep(0.75, 0.95, chips) * (edge < 2.2) * 0.8, 0, 1)
    tone = per_cell(cid, 3, cols * rows)
    base = mix(rgb((112, 58, 44)), rgb((74, 42, 36)), tone)
    base = mix(base, rgb((92, 70, 58)), (per_cell(cid, 7, cols * rows) > 0.86) * 0.7)
    grain = fbm(n, 1.0, 5)[..., None] * 0.18 + 0.91
    col = base * grain
    mortar = rgb((58, 54, 50)) * (0.85 + fbm(n, 1.4, 9)[..., None] * 0.3)
    col = mix(mortar, col, face)
    soot = smoothstep(0.35, 0.85, fbm(n, 2.6, 21))
    streak = smoothstep(0.55, 0.9, aniso(n, 1, 12, 22))
    col = col * (1 - 0.3 * soot[..., None]) * (1 - 0.22 * streak[..., None])
    efflo = smoothstep(0.78, 0.95, fbm(n, 2.2, 31)) * (1 - face) * 0.6
    col = mix(col, rgb((150, 146, 136)), efflo)
    height = face * 0.8 + chips * 0.2 * face
    rough = 0.82 + 0.15 * (1 - face) - 0.1 * soot
    return col, height, rough, None


def concrete(n):
    base = rgb((132, 128, 120))
    blot = fbm(n, 2.8, 41)
    fine = fbm(n, 0.9, 42)
    col = base * (0.82 + 0.25 * blot[..., None]) * (0.94 + 0.12 * fine[..., None])
    streak = smoothstep(0.5, 0.95, aniso(n, 1, 18, 43))
    col = col * (1 - 0.35 * streak[..., None])
    damp = smoothstep(0.62, 0.9, fbm(n, 3.0, 44))
    col = mix(col, rgb((70, 68, 62)), damp * 0.55)
    # formwork board lines (subtle horizontal) and tie holes
    y = np.arange(n)[:, None] / n * 4
    lines = smoothstep(0.96, 1.0, 1 - np.abs((y % 1) - 0.5) * 2) * np.ones((1, n))
    col = col * (1 - 0.12 * lines[..., None])
    gx = (np.arange(n)[None, :] / n * 4 + 0.5) % 1
    gy = (np.arange(n)[:, None] / n * 4) % 1
    holes = (((gx - 0.5) ** 2 + (gy - 0.5) ** 2) < 0.0009).astype(float)
    col = col * (1 - 0.6 * holes[..., None])
    pits = smoothstep(0.88, 0.97, fbm(n, 0.6, 45))
    col = col * (1 - 0.3 * pits[..., None])
    height = 0.5 + 0.2 * blot - 0.4 * pits - 0.2 * holes - 0.05 * lines
    rough = 0.9 - 0.15 * damp
    return col, height, rough, None


def corrugated(n):
    ribs = 12
    x = np.arange(n)[None, :] / n
    wave = 0.5 + 0.5 * np.cos(x * ribs * 2 * np.pi) * np.ones((n, 1))
    paint = rgb((96, 92, 86))
    rust_mask = smoothstep(0.45, 0.8, fbm(n, 2.4, 51) * 0.7 + aniso(n, 1, 10, 52) * 0.5)
    rust = mix(rgb((104, 66, 44)), rgb((64, 42, 32)), fbm(n, 1.2, 53))
    col = mix(paint * (0.9 + 0.15 * fbm(n, 1.0, 54)[..., None]), rust, rust_mask)
    streak = smoothstep(0.5, 0.92, aniso(n, 1, 16, 55))
    col = mix(col, rgb((84, 54, 36)), streak * 0.4)
    col = col * (0.8 + 0.25 * wave[..., None])
    grime = smoothstep(0.45, 0.9, fbm(n, 2.5, 56))
    col = col * (1 - 0.3 * grime[..., None])
    height = wave * 0.9 + 0.1 * fbm(n, 1, 57) * rust_mask
    rough = 0.55 + 0.4 * rust_mask
    metal = 0.6 * (1 - rust_mask)
    return col, height, rough, metal


def painted_metal(n):
    base = rgb((88, 88, 90))
    col = base * (0.85 + 0.2 * fbm(n, 2.4, 61)[..., None])
    scratches = smoothstep(0.85, 0.95, aniso(n, 30, 1, 62)) * smoothstep(0.5, 0.8, fbm(n, 2, 63))
    col = mix(col, rgb((150, 150, 150)), scratches * 0.6)
    grime = smoothstep(0.5, 0.9, fbm(n, 2.6, 64))
    col = col * (1 - 0.4 * grime[..., None])
    rust = smoothstep(0.8, 0.95, fbm(n, 1.8, 65))
    col = mix(col, rgb((110, 60, 32)), rust)
    height = 0.5 - scratches * 0.2 + rust * 0.2
    rough = 0.45 + 0.4 * grime + 0.3 * rust
    metal = 0.85 - 0.6 * rust - 0.3 * grime
    return col, height, rough, metal


def chipped_paint(n):
    """Neutral light paint over dark metal; part Color tints the paint (Hold accent doors/shutters)."""
    paint = rgb((228, 226, 220)) * (0.88 + 0.12 * fbm(n, 2, 71)[..., None])
    chips = smoothstep(0.7, 0.76, fbm(n, 1.5, 72))
    under = rgb((70, 62, 56))
    col = mix(paint, under, chips)
    streak = smoothstep(0.5, 0.95, aniso(n, 1, 14, 73))
    col = col * (1 - 0.3 * streak[..., None])
    grime = smoothstep(0.55, 0.95, fbm(n, 2.8, 74))
    col = col * (1 - 0.35 * grime[..., None])
    height = 0.6 - chips * 0.4
    rough = 0.6 + 0.3 * chips + 0.1 * grime
    return col, height, rough, None


def cobble(n):
    cols, rows = 12, 16
    cid, u, v = cells(n, cols, rows, 81, stagger=0.37)
    jit = per_cell(cid, 82, cols * rows)
    du = np.minimum(u, 1 - u) / 0.1
    dv = np.minimum(v, 1 - v) / 0.14
    d = np.minimum(du, dv)
    dome = smoothstep(0.2, 2.2, d)
    lumps = fbm(n, 1.6, 83)
    stone = mix(rgb((96, 92, 86)), rgb((64, 62, 60)), jit) * (0.88 + 0.24 * lumps[..., None])
    joint = rgb((48, 45, 42))
    col = mix(joint, stone, smoothstep(0.05, 0.5, dome))
    soot = smoothstep(0.4, 0.9, fbm(n, 2.6, 84))
    col = col * (1 - 0.35 * soot[..., None])
    wet = smoothstep(0.75, 0.92, fbm(n, 3, 85))
    col = col * (1 - 0.25 * wet[..., None])
    height = dome * 0.9 + lumps * 0.1
    rough = 0.85 - 0.45 * wet - 0.1 * dome
    return col, height, rough, None


def asphalt(n):
    agg = fbm(n, 0.4, 91)
    col = rgb((58, 58, 60)) * (0.75 + 0.5 * agg[..., None])
    patch = smoothstep(0.6, 0.62, fbm(n, 3.2, 92))
    col = mix(col, rgb((40, 40, 42)) * (0.8 + 0.4 * agg[..., None]), patch)
    crack_n = fbm(n, 2.0, 93, lo=0.02)
    cracks = smoothstep(0.012, 0.0, np.abs(crack_n - 0.5)) * smoothstep(0.4, 0.7, fbm(n, 2.5, 94))
    col = col * (1 - 0.6 * cracks[..., None])
    oil = smoothstep(0.82, 0.95, fbm(n, 2.8, 95))
    col = col * (1 - 0.3 * oil[..., None])
    height = 0.5 + 0.2 * agg - 0.5 * cracks
    rough = 0.92 - 0.4 * oil
    return col, height, rough, None


def pavement(n):
    slabs = 4
    x = np.arange(n)[None, :] / n * slabs
    y = np.arange(n)[:, None] / n * slabs
    gu = np.minimum(x % 1, 1 - x % 1) * np.ones((n, 1))
    gv = np.minimum(y % 1, 1 - y % 1) * np.ones((1, n))
    joint = 1 - smoothstep(0.0, 0.025, np.minimum(gu, gv))
    sid = (np.floor(y) * slabs + np.floor(x)).astype(int)
    tone = per_cell(sid, 101, slabs * slabs)
    col = mix(rgb((122, 118, 110)), rgb((96, 92, 86)), tone) * (0.88 + 0.22 * fbm(n, 1.1, 102)[..., None])
    stains = smoothstep(0.55, 0.9, fbm(n, 3, 103))
    col = col * (1 - 0.35 * stains[..., None])
    crack_n = fbm(n, 2.0, 104, lo=0.03)
    cracks = smoothstep(0.01, 0.0, np.abs(crack_n - 0.5)) * smoothstep(0.55, 0.75, fbm(n, 2.5, 105))
    col = col * (1 - 0.55 * np.maximum(joint, cracks)[..., None])
    height = 0.6 - 0.5 * joint - 0.3 * cracks
    rough = 0.88 - 0.2 * stains
    return col, height, rough, None


def plaster(n):
    base = rgb((150, 140, 122))
    col = base * (0.85 + 0.2 * fbm(n, 2.4, 111)[..., None]) * (0.95 + 0.08 * fbm(n, 0.8, 112)[..., None])
    damp = smoothstep(0.6, 0.88, fbm(n, 3, 113))
    col = mix(col, rgb((86, 80, 70)), damp * 0.6)
    streak = smoothstep(0.55, 0.92, aniso(n, 1, 14, 114))
    col = col * (1 - 0.3 * streak[..., None])
    peel = smoothstep(0.78, 0.8, fbm(n, 2.2, 115))
    # exposed brick underneath where the render has fallen off
    bcol, _, _, _ = brick(n)
    col = mix(col, bcol * 0.9, peel)
    crack_n = fbm(n, 2.0, 116, lo=0.03)
    cracks = smoothstep(0.008, 0.0, np.abs(crack_n - 0.5)) * smoothstep(0.5, 0.8, fbm(n, 2.5, 117))
    col = col * (1 - 0.5 * cracks[..., None])
    height = 0.6 - 0.35 * peel - 0.3 * cracks + 0.05 * fbm(n, 0.8, 118)
    rough = 0.9
    return col, height, rough * np.ones((n, n)), None


def roofing(n):
    rows = 8
    y = np.arange(n)[:, None] / n * rows
    seam = smoothstep(0.93, 1.0, y % 1) * np.ones((1, n))
    gran = fbm(n, 0.3, 121)
    col = rgb((52, 50, 50)) * (0.8 + 0.4 * gran[..., None])
    patch = smoothstep(0.65, 0.67, fbm(n, 3, 122))
    col = mix(col, rgb((38, 36, 36)), patch * 0.8)
    moss = smoothstep(0.8, 0.95, fbm(n, 2.6, 123))
    col = mix(col, rgb((60, 62, 46)), moss * 0.5)
    col = col * (1 - 0.35 * seam[..., None])
    height = 0.5 + 0.3 * seam + 0.1 * gran
    rough = 0.95 * np.ones((n, n))
    return col, height, rough, None


def planks(n):
    rows = 10
    y = np.arange(n)[:, None] / n * rows
    row = np.floor(y).astype(int) * np.ones((1, n), dtype=int)
    gap = 1 - smoothstep(0.0, 0.06, np.minimum(y % 1, 1 - y % 1)) * np.ones((1, n))
    tone = per_cell(row, 131, rows)
    grain = aniso(n, 40, 1, 132)
    col = mix(rgb((104, 84, 64)), rgb((70, 58, 48)), tone) * (0.8 + 0.3 * grain[..., None])
    weather = smoothstep(0.4, 0.9, fbm(n, 2.4, 133))
    col = mix(col, rgb((96, 94, 88)), weather * 0.45)
    col = col * (1 - 0.7 * gap[..., None])
    height = 0.6 - 0.5 * gap + 0.1 * grain
    rough = 0.85 * np.ones((n, n))
    return col, height, rough, None


def tread(n):
    k = 8
    x = (np.arange(n)[None, :] / n * k) % 1
    y = (np.arange(n)[:, None] / n * k) % 1
    a = np.abs((x - 0.5) * 0.7 + (y - 0.5) * 0.7)
    b = np.abs((x - 0.5) * 0.7 - (y - 0.5) * 0.7)
    up = (np.floor(np.arange(n)[:, None] / n * k) + np.floor(np.arange(n)[None, :] / n * k)) % 2
    bump = np.where(up == 0, smoothstep(0.08, 0.04, b) * smoothstep(0.3, 0.2, a), smoothstep(0.08, 0.04, a) * smoothstep(0.3, 0.2, b))
    col = rgb((96, 96, 98)) * (0.85 + 0.2 * fbm(n, 2, 141)[..., None])
    grime = smoothstep(0.4, 0.9, fbm(n, 2.6, 142))
    col = col * (1 - 0.45 * grime[..., None]) * (0.85 + 0.25 * bump[..., None])
    height = bump
    rough = 0.5 + 0.4 * grime
    metal = 0.8 - 0.5 * grime
    return col, height, rough, metal


def canvas(n):
    k = 64
    x = np.arange(n)[None, :] / n * k
    y = np.arange(n)[:, None] / n * k
    weave = 0.5 + 0.25 * np.sin(x * 2 * np.pi) * np.ones((n, 1)) + 0.25 * np.sin(y * 2 * np.pi) * np.ones((1, n))
    col = rgb((200, 194, 180)) * (0.8 + 0.2 * weave[..., None]) * (0.85 + 0.2 * fbm(n, 2.2, 151)[..., None])
    dirt = smoothstep(0.5, 0.9, fbm(n, 2.6, 152))
    col = col * (1 - 0.4 * dirt[..., None])
    height = weave
    rough = 0.95 * np.ones((n, n))
    return col, height, rough, None


def coal_ground(n):
    base = fbm(n, 1.6, 161)
    col = mix(rgb((70, 62, 54)), rgb((42, 38, 36)), smoothstep(0.3, 0.7, fbm(n, 2.6, 162)))
    col = col * (0.8 + 0.35 * base[..., None])
    pebble = smoothstep(0.8, 0.9, fbm(n, 0.5, 163))
    col = mix(col, rgb((90, 88, 84)), pebble * 0.6)
    coal = smoothstep(0.82, 0.9, fbm(n, 0.7, 164))
    col = mix(col, rgb((20, 20, 22)), coal * 0.8)
    height = 0.5 * base + 0.4 * pebble + 0.2 * coal
    rough = 0.95 - 0.3 * coal
    return col, height, rough, None


def mud(n):
    base = fbm(n, 2.2, 171)
    col = mix(rgb((60, 50, 40)), rgb((38, 32, 28)), base) * (0.9 + 0.2 * fbm(n, 0.8, 172)[..., None])
    wet = smoothstep(0.6, 0.8, fbm(n, 3, 173))
    col = col * (1 - 0.35 * wet[..., None])
    ruts = smoothstep(0.85, 1.0, aniso(n, 1, 6, 174))
    height = 0.5 * base - 0.3 * ruts
    rough = 0.9 - 0.6 * wet
    return col, height, rough, None


# name -> (generator, base material, studs per tile, normal strength)
MATERIALS = {
    "Brick": (brick, "Brick", 8, 6),
    "Concrete": (concrete, "Concrete", 12, 3),
    "Corrugated": (corrugated, "CorrodedMetal", 8, 10),
    "SteelPaint": (painted_metal, "Metal", 6, 2),
    "ChippedPaint": (chipped_paint, "Plastic", 6, 3),
    "Cobble": (cobble, "Cobblestone", 7, 8),
    "Asphalt": (asphalt, "Asphalt", 16, 3),
    "Pavement": (pavement, "Pavement", 8, 4),
    "Plaster": (plaster, "Plaster", 10, 4),
    "Roofing": (roofing, "Limestone", 8, 4),
    "Planks": (planks, "WoodPlanks", 6, 5),
    "TreadPlate": (tread, "DiamondPlate", 4, 6),
    "Canvas": (canvas, "Fabric", 4, 2),
    "CoalGround": (coal_ground, "Ground", 12, 4),
    "Mud": (mud, "Mud", 12, 3),
}


def write_luau_data(n):
    """Write src/shared/TexturePackData.luau: base materials, tile sizes and average colours."""
    lines = [
        "--!strict",
        "-- GENERATED by tools/textures/make_textures.py. Do not edit; re-run the script instead.",
        "-- avg = average colour of each colour map, used to tint parts so the textured result keeps",
        "-- the colour the builders asked for.",
        "",
        "export type Entry = { base: Enum.Material, studs: number, avg: Color3, maps: { string } }",
        "",
        "local Data: { [string]: Entry } = {",
    ]
    for name, (_gen, base, spt, _s) in MATERIALS.items():
        img = np.asarray(Image.open(os.path.join(OUT, f"{name}_color.png"))).astype(float)
        r, g, b = img.reshape(-1, 3).mean(0)
        maps = ["color", "normal", "roughness"]
        if os.path.exists(os.path.join(OUT, f"{name}_metalness.png")):
            maps.append("metalness")
        maps_s = ", ".join(f'"{m}"' for m in maps)
        lines.append(f"\t{name} = {{ base = Enum.Material.{base}, studs = {spt}, avg = Color3.fromRGB({int(r)}, {int(g)}, {int(b)}), maps = {{ {maps_s} }} }},")
    lines += ["}", "", "return Data", ""]
    with open(os.path.join(ROOT, "src", "shared", "TexturePackData.luau"), "w") as fh:
        fh.write("\n".join(lines))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--size", type=int, default=512)
    args = ap.parse_args()
    n = args.size
    os.makedirs(OUT, exist_ok=True)
    thumbs = []
    for name, (gen, _base, _spt, strength) in MATERIALS.items():
        col, height, rough, metal = gen(n)
        # Normalise brightness so every map averages ~0.66 luminance. In game the part Color
        # multiplies the map, and Color can't exceed white, so maps must not be darker than
        # the colours we want; the hue/darkness comes from the tint.
        lum = (col @ np.array([0.299, 0.587, 0.114])).mean()
        col = np.clip(col * (0.66 / max(lum, 1e-6)), 0, 1)
        Image.fromarray((col * 255).astype(np.uint8)).save(os.path.join(OUT, f"{name}_color.png"), optimize=True)
        Image.fromarray(normal_map(blur(height, 1), strength)).save(os.path.join(OUT, f"{name}_normal.png"), optimize=True)
        Image.fromarray((np.clip(rough, 0, 1) * 255).astype(np.uint8)).save(os.path.join(OUT, f"{name}_roughness.png"), optimize=True)
        if metal is not None:
            Image.fromarray((np.clip(metal, 0, 1) * 255).astype(np.uint8)).save(os.path.join(OUT, f"{name}_metalness.png"), optimize=True)
        tile = Image.fromarray((col * 255).astype(np.uint8)).resize((256, 256))
        big = Image.new("RGB", (512, 512))
        for i in range(2):
            for j in range(2):
                big.paste(tile, (i * 256, j * 256))
        thumbs.append((name, big))
        print("made", name)
    write_luau_data(n)
    # contact sheet (2x2 tiled to show seamlessness)
    from PIL import ImageDraw
    cols = 5
    rows = (len(thumbs) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * 260, rows * 280), (20, 20, 22))
    d = ImageDraw.Draw(sheet)
    for k, (name, img) in enumerate(thumbs):
        x, y = (k % cols) * 260, (k // cols) * 280
        sheet.paste(img.resize((256, 256)), (x + 2, y + 2))
        d.text((x + 6, y + 260), name, fill=(230, 220, 200))
    sheet.save(os.path.join(OUT, "contact_sheet.png"))


if __name__ == "__main__":
    main()
