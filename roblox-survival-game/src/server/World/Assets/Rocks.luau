--!strict
-- Rocks: 50 variants, 10 of each type. Built from overlapping, randomly rotated chunks so every
-- rock is faceted and irregular. Bases sink slightly into the ground so nothing floats.
--   1-10  Boulder   one big chunky rock
--   11-20 Slab      wide, layered strata
--   21-30 Cluster   a few rocks of different sizes together
--   31-40 Spire     tall standing rock
--   41-50 Scree     a spill of small stones and gravel
-- Material moods: grey (Rock/Slate), dark (Basalt), warm (sandy desert/arena).

local Kit = require(script.Parent.Kit)

type Meta = Kit.Meta

local M = Kit.M
local rgb = Kit.rgb

local Rocks = {}
Rocks.Count = 50

local TONES = {
	grey = { mat = { M.rock, M.slate }, colors = { rgb(122, 120, 114), rgb(108, 106, 102), rgb(132, 128, 120) } },
	dark = { mat = { M.basalt, M.slate }, colors = { rgb(78, 76, 74), rgb(88, 84, 80), rgb(70, 70, 72) } },
	warm = { mat = { M.rock, M.slate }, colors = { rgb(140, 120, 96), rgb(126, 108, 88), rgb(150, 132, 104) } },
}

local function tone(rng: Random): (string, { mat: { Enum.Material }, colors: { Color3 } })
	local name = Kit.pick(rng, { "grey", "grey", "grey", "dark", "dark", "warm" })
	return name, TONES[name]
end

-- One faceted rock: several fully tumbled chunks of different proportions, overlapping, plus a
-- few wedges for sharp facets. The union of rotated boxes reads as broken stone, not as a box.
local function chunk(m: Instance, at: Vector3, size: Vector3, t: { mat: { Enum.Material }, colors: { Color3 } }, rng: Random, pieces: number?)
	local mat = Kit.pick(rng, t.mat)
	local base = Kit.pick(rng, t.colors)
	local n = pieces or rng:NextInteger(4, 6)
	for i = 1, n do
		local k = if i == 1 then 0.78 else rng:NextNumber(0.45, 0.72)
		local s = Vector3.new(size.X * k * rng:NextNumber(0.75, 1.15), size.Y * k * rng:NextNumber(0.75, 1.15), size.Z * k * rng:NextNumber(0.75, 1.15))
		local off = Vector3.new(rng:NextNumber(-0.22, 0.22) * size.X, size.Y * rng:NextNumber(0.22, 0.45), rng:NextNumber(-0.22, 0.22) * size.Z)
		Kit.block(m, CFrame.new(at + off) * Kit.tumble(rng), s, mat, Kit.vary(base, rng, 0.05), true)
	end
	for _ = 1, math.max(1, n // 2) do
		local s = size * rng:NextNumber(0.35, 0.55)
		local off = Vector3.new(rng:NextNumber(-0.3, 0.3) * size.X, size.Y * rng:NextNumber(0.35, 0.6), rng:NextNumber(-0.3, 0.3) * size.Z)
		Kit.wedge(m, CFrame.new(at + off) * Kit.tumble(rng), s, mat, Kit.vary(base, rng, 0.05), true)
	end
end

local function boulder(m: Model, rng: Random): Meta
	local name, t = tone(rng)
	local s = rng:NextNumber(3.5, 9)
	chunk(m, Vector3.zero, Vector3.new(s, s * rng:NextNumber(0.6, 0.85), s * rng:NextNumber(0.75, 1)), t, rng, rng:NextInteger(5, 7))
	-- moss on the top of some grey boulders
	if name == "grey" and rng:NextNumber() < 0.4 then
		Kit.ellipsoid(m, CFrame.new(0, s * 0.75, 0), Vector3.new(s * 0.6, s * 0.12, s * 0.5), M.grass, rgb(78, 92, 54))
	end
	return { type = "boulder", tone = name }
end

local function slab(m: Model, rng: Random): Meta
	local name, t = tone(rng)
	local w = rng:NextNumber(7, 14)
	local mat = Kit.pick(rng, t.mat)
	local base = Kit.pick(rng, t.colors)
	local y = -0.4
	local layers = rng:NextInteger(2, 4)
	for i = 1, layers do
		local h = rng:NextNumber(0.8, 1.8)
		local k = 1 - (i - 1) * rng:NextNumber(0.15, 0.25)
		local cf = CFrame.new(rng:NextNumber(-0.6, 0.6), y + h / 2, rng:NextNumber(-0.6, 0.6)) * CFrame.Angles(rng:NextNumber(-0.06, 0.06), rng:NextNumber(0, 6.28), rng:NextNumber(-0.06, 0.06))
		Kit.block(m, cf, Vector3.new(w * k, h, w * k * rng:NextNumber(0.5, 0.75)), mat, Kit.vary(base, rng, 0.06), true)
		y += h * 0.85
	end
	return { type = "slab", tone = name }
end

local function cluster(m: Model, rng: Random): Meta
	local name, t = tone(rng)
	local n = rng:NextInteger(3, 6)
	for i = 1, n do
		local s = if i == 1 then rng:NextNumber(3, 5.5) else rng:NextNumber(1, 3)
		local p = if i == 1 then Vector3.zero else Kit.disc(rng, 4)
		chunk(m, p, Vector3.new(s, s * 0.7, s * 0.85), t, rng, if s > 2 then 4 else 2)
	end
	return { type = "cluster", tone = name }
end

local function spire(m: Model, rng: Random): Meta
	local name, t = tone(rng)
	local h = rng:NextNumber(8, 16)
	local w = rng:NextNumber(2.5, 4.5)
	local mat = Kit.pick(rng, t.mat)
	local base = Kit.pick(rng, t.colors)
	local y = -0.5
	local lean = Vector3.new(rng:NextNumber(-0.08, 0.08), 0, rng:NextNumber(-0.08, 0.08))
	local segs = rng:NextInteger(3, 5)
	for i = 1, segs do
		local sh = h / segs * 1.3
		local k = 1 - (i - 1) / segs * 0.55
		local p = Vector3.new(0, y + sh / 2, 0) + lean * y
		Kit.block(m, CFrame.new(p) * CFrame.Angles(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, 6.28), rng:NextNumber(-0.3, 0.3)), Vector3.new(w * k, sh, w * k * 0.85), mat, Kit.vary(base, rng, 0.05), true)
		Kit.wedge(m, CFrame.new(p + Vector3.new(0, sh * 0.2, 0)) * CFrame.Angles(rng:NextNumber(-0.4, 0.4), rng:NextNumber(0, 6.28), rng:NextNumber(-0.4, 0.4)), Vector3.new(w * k * 0.8, sh * 0.8, w * k * 0.9), mat, Kit.vary(base, rng, 0.05), true)
		y += h / segs
	end
	-- fallen pieces at the foot
	for _ = 1, rng:NextInteger(1, 3) do
		chunk(m, Kit.flat(rng) * w * 0.9, Vector3.new(1.2, 0.9, 1), t, rng, 2)
	end
	return { type = "spire", tone = name }
end

local function scree(m: Model, rng: Random): Meta
	local name, t = tone(rng)
	local r = rng:NextNumber(2.5, 5)
	local mat = Kit.pick(rng, t.mat)
	local base = Kit.pick(rng, t.colors)
	for _ = 1, rng:NextInteger(10, 18) do
		local p = Kit.disc(rng, r)
		local s = rng:NextNumber(0.4, 1.4) * (1 - p.Magnitude / r * 0.5)
		Kit.block(m, CFrame.new(p + Vector3.new(0, s * 0.3, 0)) * Kit.tumble(rng), Vector3.new(s, s * 0.7, s * 0.9), mat, Kit.vary(base, rng, 0.07), false, false)
	end
	Kit.ellipsoid(m, CFrame.new(0, 0, 0), Vector3.new(r * 1.6, 0.5, r * 1.4), M.slate, base:Lerp(Color3.new(0, 0, 0), 0.15))
	return { type = "scree", tone = name }
end

function Rocks.Build(m: Model, v: number, rng: Random): Meta
	local t = (v - 1) // 10 + 1
	if t == 1 then
		return boulder(m, rng)
	elseif t == 2 then
		return slab(m, rng)
	elseif t == 3 then
		return cluster(m, rng)
	elseif t == 4 then
		return spire(m, rng)
	end
	return scree(m, rng)
end

return Rocks
