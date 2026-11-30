#!/usr/bin/env python3
"""render3d: a small software renderer for previewing Hold builds without Roblox Studio.

Reads the part/terrain/light dump produced by mapcheck (the map builders run against a Roblox
mock) and renders perspective shots with: z-buffered geometry, sun lighting with a shadow map,
point lights (lamps, fires, windows), distance fog and a dusk grade roughly matching the Realm's
Lighting settings. It is an approximation of Studio, good enough to judge massing, silhouettes,
colour harmony, spacing and composition.
"""
from __future__ import annotations

import math

import numpy as np
from PIL import Image

# ---------------------------------------------------------------- geometry

def _block():
    v = [(-1, -1, -1), (1, -1, -1), (1, 1, -1), (-1, 1, -1), (-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)]
    q = [(0, 1, 2, 3), (5, 4, 7, 6), (4, 0, 3, 7), (1, 5, 6, 2), (3, 2, 6, 7), (4, 5, 1, 0)]
    return v, q


def _wedge():
    # Roblox WedgePart: full height at the back (+Z), slope down to the front-bottom edge (-Z).
    v = [(-1, -1, -1), (1, -1, -1), (1, -1, 1), (-1, -1, 1), (-1, 1, 1), (1, 1, 1)]
    q = [(0, 1, 2, 3), (3, 2, 5, 4), (0, 1, 5, 4), (0, 3, 4), (1, 2, 5)]
    return v, q


def _cylinder(n=12):
    v = []
    for x in (-1, 1):
        for i in range(n):
            a = i / n * math.tau
            v.append((x, math.cos(a), math.sin(a)))
    q = [tuple(range(n - 1, -1, -1)), tuple(range(n, 2 * n))]
    for i in range(n):
        j = (i + 1) % n
        q.append((i, j, n + j, n + i))
    return v, q


def _sphere(rings=6, segs=10):
    v = [(0, 1, 0)]
    for r in range(1, rings):
        phi = r / rings * math.pi
        for s in range(segs):
            th = s / segs * math.tau
            v.append((math.sin(phi) * math.cos(th), math.cos(phi), math.sin(phi) * math.sin(th)))
    v.append((0, -1, 0))
    q = []
    for s in range(segs):
        q.append((0, 1 + s, 1 + (s + 1) % segs))
    for r in range(rings - 2):
        for s in range(segs):
            a = 1 + r * segs + s
            b = 1 + r * segs + (s + 1) % segs
            q.append((a, b, b + segs, a + segs))
    last = len(v) - 1
    base = 1 + (rings - 2) * segs
    for s in range(segs):
        q.append((base + s, last, base + (s + 1) % segs))
    return v, q


SHAPES = {"block": _block(), "wedge": _wedge(), "cyl": _cylinder(), "ball": _sphere()}


def _tris(shape):
    v, q = SHAPES[shape]
    v = np.array(v, dtype=np.float64)
    tris = []
    for face in q:
        for k in range(1, len(face) - 1):
            tris.append((face[0], face[k], face[k + 1]))
    return v, np.array(tris)


SHAPE_TRIS = {k: _tris(k) for k in SHAPES}

TERRAIN_COLORS = {
    "Ground": (88, 76, 62), "Slate": (74, 76, 78), "Mud": (66, 55, 44), "Basalt": (50, 48, 48),
    "Rock": (104, 102, 98), "CrackedLava": (130, 64, 30), "Snow": (225, 225, 230), "Ice": (170, 200, 220),
    "Grass": (76, 92, 56), "Sand": (150, 132, 104), "Pebble": (96, 92, 86), "Asphalt": (52, 52, 54),
    "Concrete": (110, 108, 104), "Cobblestone": (90, 86, 80),
}

MATERIAL_TINT = {
    "Neon": None,  # emissive
    "Glass": 1.0,
    "Metal": 0.95,
    "CorrodedMetal": 0.9,
    "DiamondPlate": 0.95,
}


# ---------------------------------------------------------------- textures

import os as _os
_TEX_DIR = _os.path.abspath(_os.path.join(_os.path.dirname(__file__), "..", "..", "textures"))
TEXTURES_ON = False
_MAT_NAMES: list[str] = []
_TEX: dict[int, tuple[np.ndarray, float]] = {}


def material_id(name: str) -> int:
    if name not in _MAT_NAMES:
        _MAT_NAMES.append(name)
    return _MAT_NAMES.index(name)


def enable_textures():
    """Load the generated texture pack, keyed by the Roblox base material it overrides."""
    global TEXTURES_ON
    import sys as _sys
    _sys.path.insert(0, _os.path.join(_os.path.dirname(__file__), "..", "textures"))
    from make_textures import MATERIALS
    for name, (_gen, base, studs, _st) in MATERIALS.items():
        path = _os.path.join(_TEX_DIR, f"{name}_color.png")
        if _os.path.exists(path):
            img = np.asarray(Image.open(path).convert("RGB")).astype(np.float64) / 255
            _TEX[material_id(base)] = (srgb_to_lin(img), float(studs))
    TEXTURES_ON = True


def apply_textures(albedo, mats, world, N):
    out = albedo.copy()
    ax = np.abs(N)
    dom = np.argmax(ax, axis=-1)
    for mid, (tex, studs) in _TEX.items():
        mask = mats == mid
        if not mask.any():
            continue
        w = world[mask]
        d = dom[mask]
        u = np.where(d == 1, w[:, 0], np.where(d == 0, w[:, 2], w[:, 0]))
        v = np.where(d == 1, w[:, 2], -w[:, 1])
        h, wd = tex.shape[:2]
        ui = ((u / studs) % 1 * wd).astype(int) % wd
        vi = ((v / studs) % 1 * h).astype(int) % h
        out[mask] = albedo[mask] * tex[vi, ui]
    return out


def vec(s):
    return tuple(float(x) for x in s.split(","))


def srgb_to_lin(c):
    return np.power(np.clip(c, 0, 1), 2.2)


# ---------------------------------------------------------------- scene

class Scene:
    def __init__(self):
        self.tri = []  # list of (3x3 array)
        self.col = []
        self.emit = []
        self.alpha = []
        self.mat = []
        self.lights = []

    def add_part(self, shape, p, ax, ay, az, color, transparency, material, matid=-1):
        v, t = SHAPE_TRIS[shape]
        m = np.array([ax, ay, az])  # rows are axis vectors
        world = v @ m + np.array(p)
        tris = world[t]
        n = len(tris)
        self.tri.append(tris)
        c = np.array(color)
        emissive = material == "Neon"
        if material == "Glass":
            transparency = max(transparency, 0.35)
        self.col.append(np.repeat(c[None], n, 0))
        self.emit.append(np.full(n, emissive))
        self.alpha.append(np.full(n, 1.0 - transparency))
        self.mat.append(np.full(n, matid))

    def add_terrain(self, ops, half, step=4.0, center=(0.0, 0.0)):
        xs = np.arange(-half, half + step, step)
        X, Z = np.meshgrid(xs + center[0], xs + center[1])
        H = np.full(X.shape, -80.0)
        M = np.full(X.shape, "", dtype=object)
        for op in ops:
            if op[0] == "Cylinder":
                c, h, r, mat = op[1], op[2], op[3], op[4]
                d2 = (X - c[0]) ** 2 + (Z - c[2]) ** 2
                mask = d2 < r * r
                top, bottom = c[1] + h / 2, c[1] - h / 2
                if mat == "Air":
                    upd = mask & (H > bottom) & (H <= top + 60)
                    H[upd] = bottom
                else:
                    upd = mask & (top >= H - 0.05)
                    H[upd] = np.maximum(H[upd], top)
                    M[upd] = mat
                continue
            if op[0] == "Ball":
                c, r, mat = op[1], op[2], op[3]
                d2 = (X - c[0]) ** 2 + (Z - c[2]) ** 2
                mask = d2 < r * r
                top = c[1] + np.sqrt(np.maximum(r * r - d2, 0))
                upd = mask & (top > H)
                H[upd] = top[upd]
                M[upd] = mat
            else:
                c, ax, ay, az, mat = op[1], op[2], op[3], op[4], op[5]
                dx, dz = X - c[0], Z - c[2]
                lax = ax[0] ** 2 + ax[2] ** 2
                laz = az[0] ** 2 + az[2] ** 2
                u = (dx * ax[0] + dz * ax[2]) / max(lax, 1e-9)
                w = (dx * az[0] + dz * az[2]) / max(laz, 1e-9)
                mask = (np.abs(u) <= 1) & (np.abs(w) <= 1)
                hy = abs(ay[1]) + abs(ax[1]) + abs(az[1])
                top, bottom = c[1] + hy, c[1] - hy
                if mat == "Air":
                    upd = mask & (H > bottom) & (H <= top + 60)
                    H[upd] = bottom
                else:
                    upd = mask & (top >= H - 0.05)
                    H[upd] = np.maximum(H[upd], top)
                    M[upd] = mat
        rng = np.random.default_rng(3)
        tris, cols, mats = [], [], []
        ny, nx = H.shape
        for i in range(ny - 1):
            for j in range(nx - 1):
                h00, h10, h01, h11 = H[i, j], H[i, j + 1], H[i + 1, j], H[i + 1, j + 1]
                if min(h00, h10, h01, h11) < -60:
                    continue
                x0, x1, z0, z1 = X[i, j], X[i, j + 1], Z[i, j], Z[i + 1, j]
                mat = M[i, j] or "Ground"
                base = np.array(TERRAIN_COLORS.get(mat, (90, 88, 84))) / 255
                c = base * (0.93 + rng.random() * 0.14)
                a, b, cc, d = (x0, h00, z0), (x1, h10, z0), (x0, h01, z1), (x1, h11, z1)
                tris.append((a, b, d))
                tris.append((a, d, cc))
                cols.append(c)
                cols.append(c)
                mid = material_id(mat)
                mats.append(mid)
                mats.append(mid)
        if tris:
            t = np.array(tris)
            self.tri.append(t)
            self.col.append(np.array(cols))
            self.emit.append(np.zeros(len(t), bool))
            self.alpha.append(np.ones(len(t)))
            self.mat.append(np.array(mats))

    def finalize(self):
        self.T = np.concatenate(self.tri)
        self.C = srgb_to_lin(np.concatenate(self.col))
        self.E = np.concatenate(self.emit)
        self.A = np.concatenate(self.alpha)
        self.M = np.concatenate(self.mat).astype(int)
        n = np.cross(self.T[:, 1] - self.T[:, 0], self.T[:, 2] - self.T[:, 0])
        ln = np.linalg.norm(n, axis=1, keepdims=True)
        self.N = n / np.maximum(ln, 1e-9)
        self.valid = ln[:, 0] > 1e-9


def load_scene(lines, hold, terrain_half=460, terrain_center=(0.0, 0.0), terrain_extent=None):
    s = Scene()
    ops = []
    for line in lines:
        f = line.split("|")
        if len(f) < 3 or f[1] != hold:
            continue
        if f[0] == "P":
            cls, shape = f[2], f[3]
            transp = float(f[11])
            if transp >= 0.9:
                continue
            mat = f[12].split(".")[-1]
            kind = "block"
            if cls in ("WedgePart", "CornerWedgePart"):
                kind = "wedge"
            elif "Cylinder" in shape:
                kind = "cyl"
            elif "Ball" in shape:
                kind = "ball"
            s.add_part(kind, vec(f[4]), vec(f[5]), vec(f[6]), vec(f[7]), (float(f[8]), float(f[9]), float(f[10])), transp, mat, material_id(mat))
        elif f[0] == "L":
            s.lights.append((vec(f[3]), float(f[4]), float(f[5]), (float(f[6]), float(f[7]), float(f[8])), f[2]))
        elif f[0] == "T":
            mat = f[-1].split(".")[-1]
            if f[2] == "Ball":
                ops.append(("Ball", vec(f[3]), float(f[4]), mat))
            elif f[2] == "Cylinder":
                ops.append(("Cylinder", vec(f[3]), float(f[4]), float(f[5]), mat))
            elif f[2] == "Block":
                ops.append(("Block", vec(f[3]), vec(f[4]), vec(f[5]), vec(f[6]), mat))
    if terrain_extent:
        s.add_terrain(ops, terrain_extent, center=terrain_center)
    elif terrain_half:
        s.add_terrain(ops, terrain_half)
    s.finalize()
    return s


# ---------------------------------------------------------------- raster

def clip_near(tri_cam, near):
    """Clip camera-space triangles (z forward positive) against z = near. Returns list of (tri, src_index)."""
    out_t, out_i = [], []
    z = tri_cam[:, :, 2]
    inside = z > near
    full = inside.all(1)
    out_t.append(tri_cam[full])
    out_i.append(np.nonzero(full)[0])
    partial = np.nonzero(inside.any(1) & ~full)[0]
    extra_t, extra_i = [], []
    for idx in partial:
        poly = list(tri_cam[idx])
        res = []
        for k in range(3):
            a, b = poly[k], poly[(k + 1) % 3]
            ia, ib = a[2] > near, b[2] > near
            if ia:
                res.append(a)
            if ia != ib:
                t = (near - a[2]) / (b[2] - a[2])
                res.append(a + (b - a) * t)
        for k in range(1, len(res) - 1):
            extra_t.append([res[0], res[k], res[k + 1]])
            extra_i.append(idx)
    if extra_t:
        out_t.append(np.array(extra_t))
        out_i.append(np.array(extra_i))
    return np.concatenate(out_t), np.concatenate(out_i)


def rasterize(sx, sy, depth_val, W, H, zbuf, idbuf, ids, closer_is_greater=True):
    """sx, sy: (n,3) screen coords; depth_val: (n,3) value interpolated linearly in screen space."""
    for k in range(len(sx)):
        x0, x1 = sx[k], sy[k]
        minx = max(int(math.floor(x0.min())), 0)
        maxx = min(int(math.ceil(x0.max())), W - 1)
        miny = max(int(math.floor(x1.min())), 0)
        maxy = min(int(math.ceil(x1.max())), H - 1)
        if minx > maxx or miny > maxy:
            continue
        ax, ay = x0[0], x1[0]
        bx, by = x0[1], x1[1]
        cx, cy = x0[2], x1[2]
        area = (bx - ax) * (cy - ay) - (by - ay) * (cx - ax)
        if abs(area) < 1e-9:
            continue
        px = np.arange(minx, maxx + 1) + 0.5
        py = np.arange(miny, maxy + 1) + 0.5
        PX, PY = np.meshgrid(px, py)
        w0 = ((bx - PX) * (cy - PY) - (by - PY) * (cx - PX)) / area
        w1 = ((cx - PX) * (ay - PY) - (cy - PY) * (ax - PX)) / area
        w2 = 1 - w0 - w1
        m = (w0 >= -1e-6) & (w1 >= -1e-6) & (w2 >= -1e-6)
        if not m.any():
            continue
        d = depth_val[k]
        z = w0 * d[0] + w1 * d[1] + w2 * d[2]
        sub = zbuf[miny:maxy + 1, minx:maxx + 1]
        better = m & ((z > sub) if closer_is_greater else (z < sub))
        sub[better] = z[better]
        if idbuf is not None:
            idsub = idbuf[miny:maxy + 1, minx:maxx + 1]
            idsub[better] = ids[k]


def look_basis(pos, target):
    f = np.array(target, float) - np.array(pos, float)
    f /= np.linalg.norm(f)
    r = np.cross(f, [0, 1, 0])
    r /= np.linalg.norm(r)
    u = np.cross(r, f)
    return r, u, f


# ---------------------------------------------------------------- render

SUN_DIR = np.array([-0.55, 0.42, 0.72])  # towards the sun (low, from the south-west in Hold space)
SUN_DIR = SUN_DIR / np.linalg.norm(SUN_DIR)


def render(scene: Scene, pos, target, out_path, W=1280, H=720, fov=60, tint=(0.6, 0.45, 0.32), night=0.0, fog_density=0.0042, shadow_center=None):
    pos = np.array(pos, float)
    r, u, f = look_basis(pos, target)
    focal = (H / 2) / math.tan(math.radians(fov) / 2)

    T = scene.T[scene.valid]
    src_index = np.nonzero(scene.valid)[0]
    rel = T - pos
    cam = np.stack([rel @ r, rel @ u, rel @ f], axis=-1)
    opaque = scene.A[src_index] >= 0.95
    near = 0.5

    zbuf = np.zeros((H, W))
    idbuf = np.full((H, W), -1, dtype=np.int64)

    ct, ci = clip_near(cam[opaque], near)
    ci = src_index[np.nonzero(opaque)[0]][ci]
    sx = W / 2 + ct[:, :, 0] / ct[:, :, 2] * focal
    sy = H / 2 - ct[:, :, 1] / ct[:, :, 2] * focal
    inv = 1.0 / ct[:, :, 2]
    # cull far / off-screen early
    keep = (sx.max(1) >= 0) & (sx.min(1) < W) & (sy.max(1) >= 0) & (sy.min(1) < H) & (ct[:, :, 2].min(1) < 1500)
    rasterize(sx[keep], sy[keep], inv[keep], W, H, zbuf, idbuf, ci[keep])

    # Reconstruct world positions
    hit = idbuf >= 0
    zc = np.where(hit, 1.0 / np.maximum(zbuf, 1e-9), 0)
    PX, PY = np.meshgrid(np.arange(W) + 0.5, np.arange(H) + 0.5)
    xc = (PX - W / 2) / focal * zc
    yc = -(PY - H / 2) / focal * zc
    world = pos + xc[..., None] * r + yc[..., None] * u + zc[..., None] * f

    ids = np.where(hit, idbuf, 0)
    N = scene.N[ids]
    # face the camera
    view = pos - world
    flip = (np.sum(N * view, -1) < 0)[..., None]
    N = np.where(flip, -N, N)
    albedo = scene.C[ids]
    emissive = scene.E[ids]
    if TEXTURES_ON:
        mats = np.where(hit, scene.M[ids], -1)
        albedo = apply_textures(albedo, mats, world, N)

    # Shadow map (orthographic from the sun)
    sr, su, sf = look_basis(np.zeros(3), -SUN_DIR)
    SM = 2048
    extent = 520.0
    sc = np.array(shadow_center if shadow_center is not None else (0, 0, 0), float)
    tri_all = scene.T[scene.valid][opaque] - sc
    ls = np.stack([tri_all @ sr, tri_all @ su, tri_all @ sf], -1)
    ssx = (ls[:, :, 0] / extent * 0.5 + 0.5) * SM
    ssy = (0.5 - ls[:, :, 1] / extent * 0.5) * SM
    sdepth = np.full((SM, SM), 1e9)
    rasterize(ssx, ssy, ls[:, :, 2], SM, SM, sdepth, None, None, closer_is_greater=False)
    wsc = world - sc
    wl = np.stack([wsc @ sr, wsc @ su, wsc @ sf], -1)
    mx = np.clip(((wl[..., 0] / extent * 0.5 + 0.5) * SM).astype(int), 0, SM - 1)
    my = np.clip(((0.5 - wl[..., 1] / extent * 0.5) * SM).astype(int), 0, SM - 1)
    lit = (wl[..., 2] <= sdepth[my, mx] + 0.6).astype(float)

    sun_col = np.array([1.0, 0.78, 0.55]) * (2.3 * (1 - night))
    sky_col = np.array([0.42, 0.44, 0.50]) * (0.55 * (1 - night * 0.7))
    ndl = np.clip(np.sum(N * SUN_DIR, -1), 0, 1)
    sky_term = 0.55 + 0.45 * N[..., 1]
    light = sun_col * (ndl * lit)[..., None] + sky_col * sky_term[..., None]

    # Point lights
    for lp, lrange, lbright, lcol, lclass in scene.lights:
        lp = np.array(lp)
        d = lp - world
        dist = np.linalg.norm(d, axis=-1)
        rng = max(lrange, 1.0)
        mask = hit & (dist < rng)
        if not mask.any():
            continue
        ldir = d / np.maximum(dist[..., None], 1e-6)
        ndotl = np.clip(np.sum(N * ldir, -1), 0, 1)
        att = np.clip(1 - dist / rng, 0, 1) ** 2
        k = 1.6 if lclass == "SpotLight" else 1.0
        contrib = (ndotl * att * lbright * k)[..., None] * srgb_to_lin(np.array(lcol))
        light += np.where(mask[..., None], contrib, 0)

    color = albedo * light
    color = np.where(emissive[..., None], albedo * 3.2, color)

    # Fog (Atmosphere-ish), tinted towards the Hold's smog colour
    fog_col = srgb_to_lin(np.array([0.50, 0.47, 0.44]) * (1 - night * 0.8)) * 0.9 + srgb_to_lin(np.array(tint)) * 0.12
    dist = np.linalg.norm(world - pos, axis=-1)
    fog = 1 - np.exp(-np.maximum(dist - 30, 0) * fog_density)
    color = color * (1 - fog[..., None]) + fog_col * fog[..., None]

    # Sky
    sky_top = srgb_to_lin(np.array([0.36, 0.37, 0.42]) * (1 - night * 0.8))
    sky_hor = fog_col * 1.05
    t = np.clip((PY / H) * 1.2, 0, 1)[..., None]
    sky = sky_top * (1 - t) + sky_hor * t
    color = np.where(hit[..., None], color, sky)

    # Transparent pass (glass etc.), back to front, flat shaded
    trans = ~opaque
    if trans.any():
        tt, ti = clip_near(cam[trans], near)
        ti = src_index[np.nonzero(trans)[0]][ti]
        order = np.argsort(-tt[:, :, 2].mean(1))
        for k in order:
            tri = tt[k]
            sxk = W / 2 + tri[:, 0] / tri[:, 2] * focal
            syk = H / 2 - tri[:, 1] / tri[:, 2] * focal
            invk = 1 / tri[:, 2]
            sub = np.zeros((H, W))
            idb = np.full((H, W), -1, dtype=np.int64)
            minx, maxx = int(max(sxk.min(), 0)), int(min(sxk.max() + 1, W))
            miny, maxy = int(max(syk.min(), 0)), int(min(syk.max() + 1, H))
            if minx >= maxx or miny >= maxy or (maxx - minx) * (maxy - miny) > W * H:
                continue
            rasterize(sxk[None], syk[None], invk[None], W, H, sub, idb, np.array([1]))
            m = (idb == 1) & (sub > zbuf)
            src = ti[k]
            a = scene.A[src]
            c = scene.C[src] * (sky_col * 1.4 + sun_col * 0.25) + (scene.C[src] * 2.5 if scene.E[src] else 0)
            color[m] = color[m] * (1 - a) + c * a

    # Grade: tonemap, desaturate a touch, gamma
    color = 1 - np.exp(-color * 1.15)
    lum = (color @ np.array([0.299, 0.587, 0.114]))[..., None]
    color = lum + (color - lum) * 0.82
    color = np.clip(color, 0, 1) ** (1 / 2.2)
    color = np.clip((color - 0.5) * 1.08 + 0.5, 0, 1)
    Image.fromarray((color * 255).astype(np.uint8)).save(out_path)
