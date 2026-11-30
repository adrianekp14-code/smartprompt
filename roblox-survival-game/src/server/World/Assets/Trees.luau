--!strict
-- Trees: 50 variants, 10 of each species.
--   1-10  Pine      tiered, soft conifer crowns
--   11-20 Broadleaf spreading oak-like crown on bending limbs, root flares
--   21-30 Birch     slender pale trunks with dark bands, light airy crowns
--   31-40 Dead      gnarled, leafless, broken stubs, fungus shelves
--   41-50 Cypress   tall columnar crowns; even numbers are clipped "too perfect" (capital/arena)
-- Mood tags: healthy | sickly | autumn | blighted | dead | manicured.

local Kit = require(script.Parent.Kit)

type Meta = Kit.Meta

local M = Kit.M
local rgb = Kit.rgb

local Trees = {}
Trees.Count = 50

local LEAVES = {
	healthy = { rgb(52, 74, 38), rgb(62, 84, 42), rgb(44, 64, 36), rgb(70, 90, 48) },
	sickly = { rgb(96, 98, 54), rgb(108, 104, 60), rgb(86, 90, 52) },
	autumn = { rgb(140, 84, 40), rgb(122, 60, 36), rgb(150, 114, 50), rgb(108, 72, 38) },
	blighted = { rgb(92, 86, 70), rgb(104, 92, 70), rgb(84, 82, 72) },
	manicured = { rgb(58, 96, 44), rgb(64, 104, 48) },
}
local NEEDLES = {
	healthy = { rgb(36, 56, 36), rgb(42, 62, 40), rgb(32, 50, 34) },
	sickly = { rgb(70, 76, 46), rgb(78, 80, 50) },
	blighted = { rgb(98, 76, 50), rgb(90, 70, 48) },
}
local BARK = { rgb(66, 54, 44), rgb(58, 48, 40), rgb(74, 62, 50) }

local function mood(rng: Random, weights: { { string } }): string
	return Kit.pick(rng, weights[1])
end

local function rootFlares(m: Instance, d: number, rng: Random, color: Color3)
	for _ = 1, rng:NextInteger(3, 5) do
		local dir = Kit.flat(rng)
		local a = Vector3.new(0, d * 0.9, 0) + dir * d * 0.2
		local b = dir * d * rng:NextNumber(1.1, 1.6) + Vector3.new(0, -0.2, 0)
		Kit.rod(m, a, b, d * rng:NextNumber(0.35, 0.5), M.bark, color)
	end
end

------------------------------------------------------------------------

local function pine(m: Model, rng: Random): Meta
	local md = mood(rng, { { "healthy", "healthy", "healthy", "healthy", "sickly", "blighted" } })
	local H = rng:NextNumber(24, 40)
	local d = rng:NextNumber(1.2, 2)
	local bark = Kit.vary(Kit.pick(rng, BARK), rng)
	local pts = Kit.limb(m, Vector3.zero, Vector3.yAxis, H * 0.92, d, d * 0.35, 4, 0.025, rng, M.bark, bark, true)
	local top = pts[#pts]
	rootFlares(m, d, rng, bark)
	local tiers = rng:NextInteger(9, 13)
	local R0 = rng:NextNumber(5.5, 8.5)
	local base = H * rng:NextNumber(0.18, 0.28)
	local palette = NEEDLES[md] or NEEDLES.healthy
	local step = (H - base) * 0.95 / (tiers - 1)
	local leanX = top - Vector3.new(0, top.Y, 0)
	for i = 0, tiers - 1 do
		local t = i / (tiers - 1)
		local y = base + step * i
		-- Irregular cone: radius shrinks with height, every tier a little different
		local r = (R0 * (1 - t) ^ 0.95 + 0.8) * rng:NextNumber(0.88, 1.08)
		local axis = Vector3.zero:Lerp(leanX, y / H)
		local c = Kit.vary(palette[(i % #palette) + 1], rng, 0.06)
		c = c:Lerp(Color3.new(0, 0, 0), (1 - t) * 0.14)
		local off = Kit.disc(rng, 0.25 + r * 0.06)
		local thick = step * rng:NextNumber(1.7, 2.1)
		local cf = CFrame.new(axis + off + Vector3.new(0, y, 0)) * CFrame.Angles(rng:NextNumber(-0.06, 0.06), rng:NextNumber(0, 6.28), rng:NextNumber(-0.06, 0.06))
		Kit.ellipsoid(m, cf, Vector3.new(r * 2, thick, r * 2 * rng:NextNumber(0.85, 1)), M.leaf, c)
		-- Drooping lower edge on the wider tiers
		if r > 2.5 then
			Kit.ellipsoid(m, cf * CFrame.new(0, -thick * 0.35, 0), Vector3.new(r * 2.15, thick * 0.45, r * 2.05), M.leaf, c:Lerp(Color3.new(0, 0, 0), 0.18))
		end
		-- A couple of tufts sticking out of the silhouette
		if r > 2 and rng:NextNumber() < 0.5 then
			local dir = Kit.flat(rng)
			Kit.ellipsoid(m, cf * CFrame.new(dir * r * 0.9), Vector3.new(r * 0.8, thick * 0.6, r * 0.8), M.leaf, c)
		end
	end
	Kit.ellipsoid(m, CFrame.new(top + Vector3.new(0, 1.2, 0)), Vector3.new(1.4, 3.4, 1.4), M.leaf, Kit.vary(palette[1], rng))
	return { species = "pine", mood = md }
end

local function broadleaf(m: Model, rng: Random): Meta
	local md = mood(rng, { { "healthy", "healthy", "healthy", "sickly", "autumn", "blighted" } })
	local H = rng:NextNumber(18, 30)
	local d = rng:NextNumber(1.6, 2.6)
	local bark = Kit.vary(Kit.pick(rng, BARK), rng)
	local trunkLen = H * rng:NextNumber(0.32, 0.45)
	local pts, dir = Kit.limb(m, Vector3.zero, Vector3.yAxis, trunkLen, d, d * 0.75, 3, 0.08, rng, M.bark, bark, true)
	rootFlares(m, d, rng, bark)
	local crown = pts[#pts]
	local palette = LEAVES[md]
	local tips: { Vector3 } = {}
	local n = rng:NextInteger(3, 5)
	local start = rng:NextNumber(0, math.pi * 2)
	for i = 1, n do
		local a = start + (i / n) * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
		local out = Vector3.new(math.cos(a), rng:NextNumber(0.7, 1.3), math.sin(a)).Unit
		local from = pts[math.max(2, #pts - rng:NextInteger(0, 1))]
		local bpts, bdir = Kit.limb(m, from, (out + dir * 0.4).Unit, H * rng:NextNumber(0.3, 0.42), d * 0.6, d * 0.25, 3, 0.12, rng, M.bark, bark, false, 0.05)
		local tip = bpts[#bpts]
		table.insert(tips, tip)
		-- one sub-branch
		local sub = bpts[math.max(2, #bpts - 1)]
		local sp = Kit.limb(m, sub, (bdir + Kit.flat(rng) * 0.8 + Vector3.new(0, 0.4, 0)).Unit, H * 0.18, d * 0.25, d * 0.12, 2, 0.15, rng, M.bark, bark)
		table.insert(tips, sp[#sp])
	end
	-- Foliage clusters: big lobes at the tips, a core lobe over the trunk
	local R = H * 0.16
	for _, tip in tips do
		for _ = 1, rng:NextInteger(3, 4) do
			local s = R * rng:NextNumber(0.7, 1.15)
			Kit.ball(m, CFrame.new(tip + Kit.disc(rng, R * 0.6) + Vector3.new(0, rng:NextNumber(-0.5, 1.2), 0)), s * 2, M.leaf, Kit.vary(Kit.pick(rng, palette), rng))
		end
	end
	Kit.ball(m, CFrame.new(crown + Vector3.new(0, R * 1.4, 0)), R * 2.6, M.leaf, Kit.vary(palette[1], rng):Lerp(Color3.new(0, 0, 0), 0.1))
	return { species = "broadleaf", mood = md }
end

local function birch(m: Model, rng: Random): Meta
	local md = mood(rng, { { "healthy", "healthy", "autumn", "autumn", "sickly" } })
	local H = rng:NextNumber(24, 36)
	local d = rng:NextNumber(0.85, 1.25)
	local white = Kit.vary(rgb(196, 192, 182), rng, 0.04)
	local dark = rgb(34, 32, 30)
	local trunks = if rng:NextNumber() < 0.35 then 2 else 1
	local palette = if md == "autumn" then { rgb(176, 146, 58), rgb(160, 128, 48), rgb(186, 160, 70) } else LEAVES[md]
	for k = 1, trunks do
		local lean = Vector3.new(rng:NextNumber(-0.12, 0.12), 1, rng:NextNumber(-0.12, 0.12)).Unit
		if trunks == 2 then
			lean = (lean + Vector3.new(if k == 1 then 0.15 else -0.15, 0, 0)).Unit
		end
		local h = H * (if k == 1 then 1 else 0.8)
		local pts = Kit.limb(m, Vector3.new(if trunks == 2 then (k - 1.5) * 0.9 else 0, 0, 0), lean, h, d, d * 0.4, 5, 0.04, rng, M.bark, white, true)
		-- Dark bark bands
		for i = 1, #pts - 1 do
			for _ = 1, rng:NextInteger(1, 2) do
				local t = rng:NextNumber(0.15, 0.85)
				local a, b = pts[i], pts[i + 1]
				local p = a:Lerp(b, t)
				local axis = (b - a).Unit
				local dia = d * (1 - 0.6 * (i - 0.5) / #pts) * 1.06
				Kit.rod(m, p - axis * 0.12, p + axis * 0.12, dia, M.bark, dark, false, false)
			end
		end
		-- Thin upward branches with clusters of small leaves along them
		for i = 3, #pts do
			for _ = 1, rng:NextInteger(2, 3) do
				local out = (Kit.flat(rng) + Vector3.new(0, rng:NextNumber(0.5, 1.2), 0)).Unit
				local bp = Kit.limb(m, pts[i], out, H * rng:NextNumber(0.12, 0.22), d * 0.3, d * 0.1, 3, 0.12, rng, M.bark, white)
				for j = 2, #bp do
					local w = rng:NextNumber(3.2, 4.8)
					Kit.ellipsoid(m, CFrame.new(bp[j] + Kit.disc(rng, 1) + Vector3.new(0, rng:NextNumber(-0.4, 0.4), 0)) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0), Vector3.new(w, w * rng:NextNumber(0.5, 0.65), w * 0.85), M.leaf, Kit.vary(Kit.pick(rng, palette), rng))
				end
			end
		end
		-- A soft crown at the top so the tree doesn't end in a stick
		local top = pts[#pts]
		for _ = 1, rng:NextInteger(3, 5) do
			Kit.ball(m, CFrame.new(top + Kit.disc(rng, 2) + Vector3.new(0, rng:NextNumber(-1, 1.5), 0)), rng:NextNumber(2.4, 3.6), M.leaf, Kit.vary(Kit.pick(rng, palette), rng))
		end
	end
	return { species = "birch", mood = md }
end

local function dead(m: Model, rng: Random): Meta
	local H = rng:NextNumber(14, 28)
	local d = rng:NextNumber(1.2, 2.2)
	local bark = Kit.vary(Kit.pick(rng, { rgb(70, 64, 58), rgb(58, 54, 50), rgb(82, 76, 68) }), rng)
	local pts, dir = Kit.limb(m, Vector3.zero, Vector3.yAxis, H * rng:NextNumber(0.55, 0.75), d, d * 0.45, 4, 0.14, rng, M.bark, bark, true)
	rootFlares(m, d, rng, bark)
	for i = 2, #pts do
		for _ = 1, rng:NextInteger(1, 2) do
			local out = (Kit.flat(rng) + Vector3.new(0, rng:NextNumber(0.1, 0.9), 0)).Unit
			local len = H * rng:NextNumber(0.18, 0.34)
			local bp, bdir = Kit.limb(m, pts[i], out, len, d * 0.42, d * 0.12, 3, 0.2, rng, M.bark, bark)
			-- twigs
			for j = 2, #bp do
				if rng:NextNumber() < 0.7 then
					Kit.limb(m, bp[j], (bdir + Kit.flat(rng) + Vector3.new(0, 0.5, 0)).Unit, len * 0.4, d * 0.12, d * 0.05, 2, 0.25, rng, M.bark, bark)
				end
			end
		end
	end
	-- Broken top, a hollow and fungus shelves
	local top = pts[#pts]
	Kit.rod(m, top, top + dir * 1.2 + Kit.flat(rng) * 0.3, d * 0.42, M.bark, bark:Lerp(Color3.new(0, 0, 0), 0.2))
	if rng:NextNumber() < 0.5 then
		local p = pts[2]
		Kit.ellipsoid(m, CFrame.lookAt(p, p + Kit.flat(rng)) * CFrame.new(0, 0, -d * 0.42), Vector3.new(d * 0.5, d * 0.8, 0.3), M.smooth, rgb(14, 12, 10))
	end
	for _ = 1, rng:NextInteger(0, 3) do
		local p = pts[rng:NextInteger(1, math.max(1, #pts - 1))] + Vector3.new(0, rng:NextNumber(0, 2), 0)
		local f = Kit.flat(rng)
		Kit.ellipsoid(m, CFrame.new(p + f * d * 0.5), Vector3.new(1.4, 0.35, 1.4), M.smooth, Kit.vary(rgb(150, 132, 100), rng))
	end
	return { species = "dead", mood = "dead" }
end

local function cypress(m: Model, rng: Random, clipped: boolean): Meta
	local md = if clipped then "manicured" else mood(rng, { { "healthy", "healthy", "sickly" } })
	local H = rng:NextNumber(18, 30)
	local d = rng:NextNumber(0.9, 1.4)
	local bark = Kit.vary(Kit.pick(rng, BARK), rng)
	local lean = if clipped then Vector3.yAxis else Vector3.new(rng:NextNumber(-0.05, 0.05), 1, rng:NextNumber(-0.05, 0.05)).Unit
	local pts = Kit.limb(m, Vector3.zero, lean, H * 0.35, d, d * 0.8, 2, if clipped then 0 else 0.03, rng, M.bark, bark, true)
	local base = pts[#pts]
	local palette = if clipped then LEAVES.manicured else (if md == "sickly" then LEAVES.sickly else NEEDLES.healthy)
	local W = rng:NextNumber(5, 7.5)
	local crownH = H * 0.85
	if clipped then
		-- One perfect, symmetrical column
		Kit.ellipsoid(m, CFrame.new(base + Vector3.new(0, crownH * 0.5 - 1.5, 0)), Vector3.new(W, crownH, W), M.leaf, palette[1])
	else
		local lobes = rng:NextInteger(3, 5)
		for i = 1, lobes do
			local t = (i - 0.5) / lobes
			local w = W * (1 - t * 0.55) * rng:NextNumber(0.9, 1.05)
			local p = base + lean * (crownH * t) + Kit.disc(rng, 0.4)
			Kit.ellipsoid(m, CFrame.new(p) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0), Vector3.new(w, crownH / lobes * 1.7, w * 0.92), M.leaf, Kit.vary(Kit.pick(rng, palette), rng))
		end
	end
	return { species = "cypress", mood = md, setting = if clipped then "capital" else "any" }
end

function Trees.Build(m: Model, v: number, rng: Random): Meta
	local species = (v - 1) // 10 + 1
	if species == 1 then
		return pine(m, rng)
	elseif species == 2 then
		return broadleaf(m, rng)
	elseif species == 3 then
		return birch(m, rng)
	elseif species == 4 then
		return dead(m, rng)
	end
	return cypress(m, rng, v % 2 == 0)
end

return Trees
