#!/usr/bin/env python3
"""mapcheck: run the Realm map builders outside Roblox and render a top-down view of a Hold.

It bundles src/ (mapped like default.project.json) with a small Roblox API mock, runs it with
the Luau CLI, then draws every part and terrain fill seen from above. It catches runtime errors
in the builder code and makes layout problems (overlaps, gaps, things off the map) obvious.

Usage:
    python3 tools/mapcheck/mapcheck.py --luau /path/to/luau --hold Ironvale --out ironvale.png

Needs: the Luau CLI (https://github.com/luau-lang/luau/releases) and Pillow.
"""
from __future__ import annotations

import argparse
import math
import os
import re
import subprocess
import sys
import tempfile
from collections import Counter, defaultdict

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))

# src folder -> instance path (keep in sync with default.project.json)
MAPPING = {
    "src/shared": ["ReplicatedStorage", "Shared"],
    "src/server": ["ServerScriptService", "Server"],
}


def module_name(filename: str) -> str:
    name = filename[: -len(".luau")]
    for suffix in (".server", ".client"):
        if name.endswith(suffix):
            name = name[: -len(suffix)]
    return name


def bundle(textures: bool = False, gallery: str | None = None, world: bool = False) -> str:
    out: list[str] = []
    if textures:
        out.append("local _G = { __TEXTURE_PREVIEW = true }")
    mock = open(os.path.join(HERE, "RobloxMock.luau"), encoding="utf-8").read()
    out.append("local M = (function()\n" + mock + "\nend)()")
    out.append(
        """
local game, workspace = M.game, M.workspace
local Vector3, CFrame, Color3, Enum = M.Vector3, M.CFrame, M.Color3, M.Enum
local UDim2, UDim, Vector2 = M.UDim2, M.UDim, M.Vector2
local NumberSequence, NumberSequenceKeypoint = M.NumberSequence, M.NumberSequenceKeypoint
local ColorSequence, ColorSequenceKeypoint, NumberRange = M.ColorSequence, M.ColorSequenceKeypoint, M.NumberRange
local Instance = { new = M.InstanceNew }
local Random = { new = M.RandomNew }
local task = { wait = function() end, spawn = function(f, ...) f(...) end, delay = function() end, defer = function(f, ...) f(...) end }
local function warn(...) print("WARN", ...) end
local loaders, cache = {}, {}
local function require(mod)
	if cache[mod] ~= nil then return cache[mod] end
	local f = loaders[mod]
	assert(f, "mapcheck: no module for " .. tostring(mod))
	local r = f(mod)
	cache[mod] = r
	return r
end
local function node(parent, name, class)
	local existing = parent:FindFirstChild(name)
	if existing then return existing end
	local i = Instance.new(class)
	i.Name = name
	i.Parent = parent
	return i
end
"""
    )
    for src_rel, inst_path in MAPPING.items():
        src_dir = os.path.join(ROOT, src_rel)
        for dirpath, _dirs, files in os.walk(src_dir):
            rel = os.path.relpath(dirpath, src_dir)
            parts = inst_path + ([] if rel == "." else rel.split(os.sep))
            expr = f'game:GetService("{parts[0]}")'
            for p in parts[1:]:
                expr = f'node({expr}, "{p}", "Folder")'
            for f in sorted(files):
                if not f.endswith(".luau"):
                    continue
                if f.endswith(".server.luau") or f.endswith(".client.luau"):
                    continue  # entry scripts are not modules
                src = open(os.path.join(dirpath, f), encoding="utf-8").read()
                # `export type` is only legal at the top level; inside the loader it becomes a local type.
                src = re.sub(r"^export type ", "type ", src, flags=re.M)
                name = module_name(f)
                out.append(f'do\n\tlocal inst = node({expr}, "{name}", "ModuleScript")\n\tloaders[inst] = function(script)\n{src}\n\tend\nend')
    if world:
        out.append(open(os.path.join(HERE, "world.luau"), encoding="utf-8").read())
    elif gallery:
        out.append(f'local __GALLERY_CATEGORY = "{gallery}"')
        out.append(open(os.path.join(HERE, "gallery.luau"), encoding="utf-8").read())
    else:
        out.append(open(os.path.join(HERE, "dump.luau"), encoding="utf-8").read())
    return "\n".join(out)


def vec(s: str) -> tuple[float, float, float]:
    x, y, z = (float(v) for v in s.split(","))
    return x, y, z


MATERIAL_COLORS = {
    "Ground": (92, 80, 66), "Slate": (70, 72, 74), "Mud": (70, 58, 46), "Basalt": (48, 46, 46),
    "Rock": (100, 98, 94), "CrackedLava": (150, 70, 30), "Air": (92, 80, 66), "Snow": (220, 220, 225),
    "Ice": (170, 200, 220), "Grass": (80, 100, 60), "Sand": (150, 130, 100),
}


def render(lines: list[str], hold: str, out_path: str, half: float, ppu: float) -> None:
    from PIL import Image, ImageDraw

    size = int(half * 2 * ppu)
    img = Image.new("RGB", (size, size), (18, 18, 20))
    draw = ImageDraw.Draw(img)

    def px(x: float, z: float) -> tuple[float, float]:
        # top-down, north (-Z) up
        return ((x + half) * ppu, (z + half) * ppu)

    for line in lines:
        f = line.split("|")
        if f[0] != "T" or f[1] != hold:
            continue
        mat = f[-1].split(".")[-1]
        col = MATERIAL_COLORS.get(mat, (90, 90, 90))
        if f[2] == "Ball":
            cx, cy, cz = vec(f[3])
            r = float(f[4])
            top = cy + r
            shade = max(0.55, min(1.5, 0.8 + top / 200))
            c = tuple(min(255, int(v * shade)) for v in col)
            # Only the part above ground level shows from above.
            if top > 0:
                rr = math.sqrt(max(0.0, r * r - max(0.0, -cy) ** 2)) if cy < 0 else r
                x0, y0 = px(cx - rr, cz - rr)
                x1, y1 = px(cx + rr, cz + rr)
                draw.ellipse([x0, y0, x1, y1], fill=c)
        elif f[2] == "Block":
            p = vec(f[3])
            ax, ay, az = vec(f[4]), vec(f[5]), vec(f[6])
            top = p[1] + abs(ay[1]) + abs(ax[1]) + abs(az[1])
            if top < -6 and mat != "Air":
                continue
            corners = []
            for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                corners.append(px(p[0] + sx * ax[0] + sz * az[0], p[2] + sx * ax[2] + sz * az[2]))
            shade = max(0.6, min(1.5, 0.85 + top / 200))
            c = tuple(min(255, int(v * shade)) for v in col)
            draw.polygon(corners, fill=c)

    parts = []
    for line in lines:
        f = line.split("|")
        if f[0] != "P" or f[1] != hold:
            continue
        cls, shape = f[2], f[3]
        p = vec(f[4])
        ax, ay, az = vec(f[5]), vec(f[6]), vec(f[7])
        r, g, b = float(f[8]), float(f[9]), float(f[10])
        transp = float(f[11])
        mat = f[12].split(".")[-1]
        if transp >= 0.95:
            continue
        top = p[1] + abs(ax[1]) + abs(ay[1]) + abs(az[1])
        parts.append((top, cls, shape, p, ax, ay, az, (r, g, b), transp, mat))
    parts.sort(key=lambda t: t[0])
    for top, cls, shape, p, ax, ay, az, (r, g, b), transp, mat in parts:
        shade = max(0.55, min(1.35, 0.75 + top / 120))
        if mat == "Neon":
            shade = 1.4
        col = (int(min(255, r * 255 * shade)), int(min(255, g * 255 * shade)), int(min(255, b * 255 * shade)))
        if "Ball" in shape:
            rad = math.sqrt(ax[0] ** 2 + ax[1] ** 2 + ax[2] ** 2)
            x0, y0 = px(p[0] - rad, p[2] - rad)
            x1, y1 = px(p[0] + rad, p[2] + rad)
            draw.ellipse([x0, y0, x1, y1], fill=col)
            continue
        pts = []
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz in (-1, 1):
                    pts.append((p[0] + sx * ax[0] + sy * ay[0] + sz * az[0], p[2] + sx * ax[2] + sy * ay[2] + sz * az[2]))
        hull = convex_hull(pts)
        if len(hull) >= 3:
            draw.polygon([px(x, z) for x, z in hull], fill=col, outline=tuple(max(0, int(v * 0.6)) for v in col))
    # grid + compass
    for d in range(-int(half) // 50 * 50, int(half) + 1, 50):
        a = px(d, -half)
        b2 = px(d, half)
        draw.line([a, b2], fill=(40, 40, 44) if d else (70, 60, 50), width=1)
        a = px(-half, d)
        b2 = px(half, d)
        draw.line([a, b2], fill=(40, 40, 44) if d else (70, 60, 50), width=1)
    draw.text((8, 8), f"{hold}  (north = up, grid 50 studs)", fill=(230, 220, 200))
    img.save(out_path)


def convex_hull(points):
    pts = sorted(set((round(x, 3), round(z, 3)) for x, z in points))
    if len(pts) <= 2:
        return pts

    def cross(o, a, b):
        return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])

    lower, upper = [], []
    for p in pts:
        while len(lower) >= 2 and cross(lower[-2], lower[-1], p) <= 0:
            lower.pop()
        lower.append(p)
    for p in reversed(pts):
        while len(upper) >= 2 and cross(upper[-2], upper[-1], p) <= 0:
            upper.pop()
        upper.append(p)
    return lower[:-1] + upper[:-1]


SPACING = {"Tree": 34, "Bush": 14, "Plant": 7, "Rock": 16, "Garbage": 12, "Clutter": 14, "Citizen": 7}


def world_shots(lines, args) -> int:
    sys.path.insert(0, HERE)
    from render3d import load_scene, render as render_shot, enable_textures
    from shots import WORLD_SHOTS
    if args.textures:
        enable_textures()
    for l in lines:
        if not l.startswith(("P|", "T|", "L|")):
            print(l)
    os.makedirs(args.shots or ".", exist_ok=True)
    cache = {}
    for name, (pos, target, fov, region, night) in WORLD_SHOTS.items():
        if args.only_shot and name != args.only_shot:
            continue
        if region not in cache:
            cx, cz, r = region
            def keep(l, cx=cx, cz=cz, r=r):
                if not l.startswith(("P|", "L|")):
                    return True
                f = l.split("|")
                x, _, z = (float(v) for v in f[4 if l.startswith("P|") else 3].split(","))
                return abs(x - cx) < r and abs(z - cz) < r
            cache[region] = load_scene([l for l in lines if keep(l)], "World", terrain_half=0, terrain_center=(cx, cz), terrain_extent=r)
        out = os.path.join(args.shots or ".", f"world_{name}.png")
        render_shot(cache[region], pos, target, out, W=args.width, H=args.width * 9 // 16, fov=fov, night=night, fog_density=0.0016, shadow_center=target)
        print("Rendered", out)
    return 0


def gallery_shots(lines, args) -> int:
    sys.path.insert(0, HERE)
    from render3d import load_scene, render as render_shot, enable_textures
    if args.textures:
        enable_textures()
    if not any(l.startswith("P|") for l in lines):
        print("\n".join(lines[-20:]))
        return 1
    os.makedirs(args.shots or ".", exist_ok=True)
    s = SPACING[args.gallery]
    rows = range(5) if not args.rows else [int(r) for r in args.rows.split(",")]
    for row in rows:
        z = row * s
        # keep only this row (and the ground slab) so other rows don't clutter the shot
        def keep(l):
            if not l.startswith("P|"):
                return True
            f = l.split("|")
            pz = float(f[4].split(",")[2])
            sx = abs(float(f[5].split(",")[0])) + abs(float(f[7].split(",")[0]))
            return sx > s * 3 or (z - s / 2 <= pz < z + s / 2)
        scene = load_scene([l for l in lines if keep(l)], "Gallery", terrain_half=0)
        pos = (4.5 * s, s * 0.75, z + s * 4.2)  # in front: assets face +Z
        target = (4.5 * s, s * 0.2, z)
        out = os.path.join(args.shots or ".", f"gallery_{args.gallery.lower()}_{row}.png")
        render_shot(scene, pos, target, out, W=args.width, H=args.width * 9 // 16, fov=50, fog_density=0.0012)
        print("Rendered", out)
    return 0


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--luau", default=os.environ.get("LUAU", "luau"))
    ap.add_argument("--hold", default="Ironvale")
    ap.add_argument("--out", default=None)
    ap.add_argument("--half", type=float, default=520, help="half-width of the render in studs")
    ap.add_argument("--ppu", type=float, default=1.6, help="pixels per stud")
    ap.add_argument("--shots", default=None, help="directory to write 3D preview shots into")
    ap.add_argument("--only-shot", default=None, help="render just this shot name")
    ap.add_argument("--width", type=int, default=1280)
    ap.add_argument("--textures", action="store_true", help="preview with the texture pack active")
    ap.add_argument("--gallery", default=None, help="render the asset library showcase for a category")
    ap.add_argument("--rows", default=None, help="comma list of gallery rows to render (0-based)")
    ap.add_argument("--world", action="store_true", help="build the Arena place (stadium + launch hall) and render its shots")
    args = ap.parse_args()

    with tempfile.TemporaryDirectory() as tmp:
        path = os.path.join(tmp, "bundle.luau")
        with open(path, "w", encoding="utf-8") as fh:
            fh.write(bundle(args.textures, args.gallery, args.world))
        proc = subprocess.run([args.luau, path], capture_output=True, text=True)
    lines = proc.stdout.splitlines()
    if proc.returncode != 0 or "DONE" not in lines:
        print(proc.stdout[-4000:])
        print(proc.stderr[-4000:], file=sys.stderr)
        print("mapcheck: build FAILED", file=sys.stderr)
        return 1

    failed = False
    if args.gallery:
        return gallery_shots(lines, args)
    if args.world:
        return world_shots(lines, args)
    for line in lines:
        if not line.startswith(("P|", "T|", "L|")):
            print(line)
            if line.startswith("WARN") and "failed" in line:
                failed = True
    counts = Counter(l.split("|")[1] for l in lines if l.startswith("P|"))
    print("Parts per Hold:", dict(sorted(counts.items(), key=lambda kv: -kv[1])))
    by_class = defaultdict(int)
    for l in lines:
        if l.startswith(f"P|{args.hold}|"):
            by_class[l.split("|")[2]] += 1
    print(f"{args.hold} by class:", dict(by_class))
    if args.out:
        render(lines, args.hold, args.out, args.half, args.ppu)
        print("Rendered", args.out)
    if args.shots:
        sys.path.insert(0, HERE)
        from render3d import load_scene, render as render_shot, enable_textures
        if args.textures:
            enable_textures()
        from shots import SHOTS, DEFAULT
        os.makedirs(args.shots, exist_ok=True)
        scene = load_scene(lines, args.hold)
        print(f"Scene: {len(scene.T)} triangles, {len(scene.lights)} lights")
        for name, (pos, target, fov) in SHOTS.get(args.hold, DEFAULT).items():
            if args.only_shot and name != args.only_shot:
                continue
            out = os.path.join(args.shots, f"{args.hold.lower()}_{name}.png")
            render_shot(scene, pos, target, out, W=args.width, H=args.width * 9 // 16, fov=fov)
            print("Rendered", out)
    if failed:
        print("mapcheck: a builder raised an error (see WARN above)", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
