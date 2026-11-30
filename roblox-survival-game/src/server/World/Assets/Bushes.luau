--!strict
-- Bushes: 50 variants, 10 of each type.
--   1-10  Shrub       rounded clumps of foliage on a dense core
--   11-20 Hedge       6-stud hedge segments; odd = clipped (capital), even = overgrown (Holds)
--   21-30 Flowering   shrubs dotted with small blossoms
--   31-40 Bramble     dead, tangled brush with a few dry leaves
--   41-50 Topiary     the capital's sculpted greenery in stone planters (sphere, cone, spiral...)

local Kit = require(script.Parent.Kit)

type Meta = Kit.Meta

local M = Kit.M
local rgb = Kit.rgb

local Bushes = {}
Bushes.Count = 50

local GREENS = {
	healthy = { rgb(56, 78, 40), rgb(64, 88, 44), rgb(48, 68, 38), rgb(72, 92, 50) },
	sickly = { rgb(94, 96, 54), rgb(104, 100, 58), rgb(84, 88, 50) },
	blighted = { rgb(90, 84, 68), rgb(98, 88, 66) },
	manicured = { rgb(56, 98, 44), rgb(62, 106, 48) },
}

local function moodOf(rng: Random): string
	return Kit.pick(rng, { "healthy", "healthy", "healthy", "sickly", "sickly", "blighted" })
end

-- A clump: a dark core plus overlapping lobes, wider than tall.
local function clump(m: Instance, center: Vector3, w: number, h: number, palette: { Color3 }, rng: Random, lobes: number)
	Kit.ellipsoid(m, CFrame.new(center + Vector3.new(0, -h * 0.1, 0)), Vector3.new(w * 0.8, h * 0.75, w * 0.8), M.leaf, palette[1]:Lerp(Color3.new(0, 0, 0), 0.2))
	for _ = 1, lobes do
		local dir = Kit.flat(rng)
		local r = rng:NextNumber(0.2, 0.42) * w
		local d = rng:NextNumber(0.42, 0.62) * w
		local p = center + dir * r + Vector3.new(0, rng:NextNumber(-0.15, 0.3) * h, 0)
		Kit.ellipsoid(m, CFrame.new(p) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0), Vector3.new(d, d * rng:NextNumber(0.7, 0.95), d * rng:NextNumber(0.85, 1)), M.leaf, Kit.vary(Kit.pick(rng, palette), rng))
	end
end

local function shrub(m: Model, rng: Random): Meta
	local md = moodOf(rng)
	local w = rng:NextNumber(3, 6.5)
	local h = w * rng:NextNumber(0.55, 0.85)
	clump(m, Vector3.new(0, h * 0.5, 0), w, h, GREENS[md], rng, rng:NextInteger(5, 8))
	-- a smaller companion clump on some
	if rng:NextNumber() < 0.45 then
		local dir = Kit.flat(rng)
		local w2 = w * rng:NextNumber(0.45, 0.65)
		clump(m, dir * w * 0.55 + Vector3.new(0, w2 * 0.35, 0), w2, w2 * 0.7, GREENS[md], rng, 4)
	end
	return { type = "shrub", mood = md }
end

local function hedge(m: Model, rng: Random, clipped: boolean): Meta
	local L, W = 6, rng:NextNumber(2.4, 3.2)
	local H = rng:NextNumber(3, 4.6)
	local palette = if clipped then GREENS.manicured else GREENS[moodOf(rng)]
	local base = Kit.vary(palette[1], rng, 0.04)
	Kit.block(m, CFrame.new(0, H / 2, 0), Vector3.new(L, H, W), M.leaf, base, true)
	if clipped then
		-- crisp rounded top edge
		Kit.hcyl(m, CFrame.new(0, H, 0), L, W, M.leaf, base)
		Kit.block(m, CFrame.new(0, 0.2, 0), Vector3.new(L + 0.2, 0.4, W + 0.2), M.concrete, rgb(110, 106, 100))
	else
		-- lumpy, with growth bursting out of the top and sides
		for _ = 1, rng:NextInteger(6, 10) do
			local x = rng:NextNumber(-L / 2 + 0.6, L / 2 - 0.6)
			local onTop = rng:NextNumber() < 0.6
			local p = if onTop then Vector3.new(x, H + rng:NextNumber(-0.3, 0.2), rng:NextNumber(-W * 0.25, W * 0.25)) else Vector3.new(x, rng:NextNumber(H * 0.3, H * 0.9), (if rng:NextNumber() < 0.5 then -1 else 1) * W * 0.5)
			local d = rng:NextNumber(1.4, 2.6)
			Kit.ellipsoid(m, CFrame.new(p), Vector3.new(d * 1.3, d, d), M.leaf, Kit.vary(Kit.pick(rng, palette), rng))
		end
	end
	return { type = "hedge", mood = if clipped then "manicured" else "overgrown", setting = if clipped then "capital" else "any" }
end

local BLOSSOMS = { rgb(214, 196, 200), rgb(200, 170, 186), rgb(226, 220, 196), rgb(200, 176, 92), rgb(150, 120, 170), rgb(186, 74, 70) }

local function flowering(m: Model, rng: Random): Meta
	local w = rng:NextNumber(3, 5.5)
	local h = w * rng:NextNumber(0.6, 0.9)
	local palette = GREENS.healthy
	clump(m, Vector3.new(0, h * 0.5, 0), w, h, palette, rng, rng:NextInteger(5, 7))
	local bloom = Kit.pick(rng, BLOSSOMS)
	for _ = 1, rng:NextInteger(14, 26) do
		local dir = (Kit.flat(rng) * rng:NextNumber(0.3, 1) + Vector3.new(0, rng:NextNumber(0.2, 1), 0)).Unit
		local p = Vector3.new(0, h * 0.5, 0) + Vector3.new(dir.X * w * 0.5, dir.Y * h * 0.55, dir.Z * w * 0.5)
		Kit.ball(m, CFrame.new(p), rng:NextNumber(0.35, 0.6), M.smooth, Kit.vary(bloom, rng, 0.05), false, false)
	end
	return { type = "flowering", mood = "healthy" }
end

local function bramble(m: Model, rng: Random): Meta
	local col = Kit.vary(Kit.pick(rng, { rgb(78, 66, 54), rgb(66, 60, 54), rgb(90, 78, 62) }), rng)
	local w = rng:NextNumber(3, 6)
	for _ = 1, rng:NextInteger(12, 20) do
		local dir = (Kit.flat(rng) + Vector3.new(0, rng:NextNumber(0.6, 1.6), 0)).Unit
		local pts = Kit.limb(m, Kit.disc(rng, 0.5), dir, rng:NextNumber(w * 0.4, w * 0.8), 0.18, 0.06, 3, 0.35, rng, M.bark, col, false, -0.15)
		if rng:NextNumber() < 0.4 then
			Kit.ellipsoid(m, CFrame.new(pts[#pts]), Vector3.new(0.6, 0.3, 0.5), M.leaf, Kit.vary(rgb(110, 92, 60), rng))
		end
	end
	return { type = "bramble", mood = "dead" }
end

local function planter(m: Model, rng: Random, size: number): number
	local stone = rgb(150, 144, 134)
	local h = size * 0.45
	Kit.block(m, CFrame.new(0, h / 2, 0), Vector3.new(size, h, size), M.concrete, stone, true)
	Kit.block(m, CFrame.new(0, h + 0.15, 0), Vector3.new(size + 0.4, 0.3, size + 0.4), M.concrete, stone:Lerp(Color3.new(1, 1, 1), 0.1))
	Kit.block(m, CFrame.new(0, h + 0.32, 0), Vector3.new(size - 0.4, 0.06, size - 0.4), M.ground, rgb(54, 44, 36))
	-- gilded band: Aurelion likes everything gilded
	Kit.block(m, CFrame.new(0, h * 0.7, 0), Vector3.new(size + 0.06, 0.25, size + 0.06), M.metal, rgb(170, 140, 70))
	return h + 0.35
end

local function topiary(m: Model, rng: Random, v: number): Meta
	local green = Kit.vary(GREENS.manicured[1], rng, 0.04)
	local style = (v - 41) % 5
	local top = planter(m, rng, rng:NextNumber(2.8, 3.6))
	local trunk = rgb(70, 56, 44)
	if style == 0 then -- sphere
		local d = rng:NextNumber(3, 4.2)
		Kit.ball(m, CFrame.new(0, top + d / 2, 0), d, M.leaf, green)
	elseif style == 1 then -- stacked cone of spheres
		local y = top
		for i, d in { 3.4, 2.6, 1.8, 1.1 } do
			Kit.ball(m, CFrame.new(0, y + d / 2 - 0.2, 0), d, M.leaf, green:Lerp(Color3.new(1, 1, 1), i * 0.02))
			y += d * 0.75
		end
	elseif style == 2 then -- lollipop
		local stem = rng:NextNumber(2.5, 4)
		Kit.vcyl(m, CFrame.new(0, top + stem / 2, 0), stem, 0.35, M.bark, trunk)
		local d = rng:NextNumber(2.6, 3.4)
		Kit.ball(m, CFrame.new(0, top + stem + d / 2 - 0.3, 0), d, M.leaf, green)
	elseif style == 3 then -- spiral
		local turns, H = 2.5, rng:NextNumber(5, 7)
		local n = 18
		for i = 0, n do
			local t = i / n
			local a = t * turns * math.pi * 2
			local r = 1.2 * (1 - t) + 0.3
			Kit.ball(m, CFrame.new(math.cos(a) * r, top + t * H + 0.6, math.sin(a) * r), 1.6 * (1 - t * 0.6), M.leaf, green)
		end
		Kit.vcyl(m, CFrame.new(0, top + H / 2, 0), H, 0.3, M.bark, trunk)
	else -- cube
		local s = rng:NextNumber(2.6, 3.2)
		Kit.block(m, CFrame.new(0, top + s / 2, 0), Vector3.new(s, s, s), M.leaf, green)
	end
	return { type = "topiary", mood = "manicured", setting = "capital" }
end

function Bushes.Build(m: Model, v: number, rng: Random): Meta
	local t = (v - 1) // 10 + 1
	if t == 1 then
		return shrub(m, rng)
	elseif t == 2 then
		return hedge(m, rng, v % 2 == 1)
	elseif t == 3 then
		return flowering(m, rng)
	elseif t == 4 then
		return bramble(m, rng)
	end
	return topiary(m, rng, v)
end

return Bushes
