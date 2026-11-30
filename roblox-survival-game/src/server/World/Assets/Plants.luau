--!strict
-- Plants: 50 small plants. Variant v uses type ((v - 1) % 8) + 1, so every block of 8 has one of each:
--   1 GrassTuft  2 Weeds  3 Fern  4 Flowers  5 Reeds  6 Mushrooms  7 PottedPlant  8 Succulent
-- Small and non-colliding: scatter them freely along walls, cracks, verges and arena floors.

local Kit = require(script.Parent.Kit)

type Meta = Kit.Meta

local M = Kit.M
local rgb = Kit.rgb

local Plants = {}
Plants.Count = 50

local GRASS = { rgb(84, 98, 52), rgb(96, 104, 56), rgb(110, 108, 62), rgb(74, 88, 48), rgb(124, 116, 72) }
local DRY = { rgb(140, 124, 82), rgb(128, 112, 74), rgb(150, 136, 92) }

-- A thin blade: a wedge standing up, leaning outwards. Base on the ground at `at`.
local function blade(m: Instance, at: Vector3, height: number, width: number, lean: number, yaw: number, color: Color3)
	local cf = CFrame.new(at) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(lean, 0, 0) * CFrame.new(0, height / 2, 0)
	Kit.wedge(m, cf, Vector3.new(0.08, height, width), M.grass, color)
end

local function grassTuft(m: Model, rng: Random): Meta
	local dry = rng:NextNumber() < 0.35
	local palette = if dry then DRY else GRASS
	local r = rng:NextNumber(0.3, 0.9)
	for _ = 1, rng:NextInteger(12, 22) do
		local p = Kit.disc(rng, r)
		local yaw = math.atan2(p.X, p.Z) + rng:NextNumber(-0.4, 0.4)
		blade(m, p, rng:NextNumber(0.8, 2.2), rng:NextNumber(0.25, 0.45), rng:NextNumber(0.15, 0.6), yaw, Kit.vary(Kit.pick(rng, palette), rng))
	end
	return { type = "grass", mood = if dry then "dry" else "healthy" }
end

local function weeds(m: Model, rng: Random): Meta
	local stem = Kit.vary(rgb(86, 96, 52), rng)
	for _ = 1, rng:NextInteger(3, 6) do
		local base = Kit.disc(rng, 0.6)
		local h = rng:NextNumber(1.2, 3.2)
		local top = base + Vector3.new(rng:NextNumber(-0.4, 0.4), h, rng:NextNumber(-0.4, 0.4))
		Kit.rod(m, base, top, 0.08, M.grass, stem)
		-- leaves along the stalk
		for i = 1, rng:NextInteger(2, 4) do
			local p = base:Lerp(top, i / 5)
			Kit.block(m, CFrame.lookAt(p, p + Kit.flat(rng)) * CFrame.Angles(math.rad(-30), 0, 0) * CFrame.new(0, 0, -0.35), Vector3.new(0.3, 0.04, 0.7), M.grass, Kit.vary(stem, rng))
		end
		local kind = rng:NextInteger(1, 3)
		if kind == 1 then -- seed puff
			Kit.ball(m, CFrame.new(top), rng:NextNumber(0.45, 0.7), M.fabric, rgb(214, 210, 196), false, false)
		elseif kind == 2 then -- thistle head
			Kit.ball(m, CFrame.new(top), 0.4, M.grass, rgb(80, 92, 56), false, false)
			Kit.vcyl(m, CFrame.new(top + Vector3.new(0, 0.25, 0)), 0.25, 0.4, M.fabric, rgb(150, 100, 160), false, false)
		else -- yellow weed flower
			Kit.ball(m, CFrame.new(top), 0.35, M.smooth, rgb(206, 176, 60), false, false)
		end
	end
	-- low rosette of leaves
	for i = 1, 6 do
		local yaw = i / 6 * math.pi * 2
		Kit.block(m, CFrame.Angles(0, yaw, 0) * CFrame.new(0, 0.06, -0.45) * CFrame.Angles(math.rad(-10), 0, 0), Vector3.new(0.35, 0.05, 0.9), M.grass, Kit.vary(stem, rng))
	end
	return { type = "weeds", mood = "unkempt" }
end

local function fern(m: Model, rng: Random): Meta
	local green = Kit.vary(Kit.pick(rng, { rgb(60, 88, 44), rgb(70, 94, 46), rgb(54, 78, 40) }), rng)
	local n = rng:NextInteger(7, 12)
	local len = rng:NextNumber(1.8, 3.2)
	for i = 1, n do
		local yaw = (i / n) * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		local lift = rng:NextNumber(0.5, 1.0)
		-- frond: three segments curling outward and down, leaflets either side
		local cf = CFrame.Angles(0, yaw, 0) * CFrame.new(0, 0.1, 0)
		local angles = { lift, lift * 0.45, -lift * 0.1 }
		for k = 1, 3 do
			local segLen = len / 3
			cf = cf * CFrame.Angles(angles[k] - (if k == 1 then 0 else angles[k - 1]), 0, 0)
			local mid = cf * CFrame.new(0, 0, -segLen / 2)
			Kit.block(m, mid, Vector3.new(0.06, 0.06, segLen), M.grass, green:Lerp(Color3.new(0, 0, 0), 0.2))
			local w = 0.9 * (1 - (k - 1) * 0.28)
			Kit.wedge(m, mid * CFrame.Angles(0, 0, math.rad(90)) * CFrame.Angles(0, math.pi, 0), Vector3.new(0.05, w, segLen), M.grass, Kit.vary(green, rng, 0.05))
			cf = cf * CFrame.new(0, 0, -segLen)
		end
	end
	return { type = "fern", mood = "healthy" }
end

local PETALS = { rgb(214, 204, 196), rgb(196, 70, 64), rgb(210, 180, 70), rgb(150, 110, 176), rgb(220, 150, 160), rgb(230, 230, 220) }

local function flowers(m: Model, rng: Random): Meta
	local petal = Kit.pick(rng, PETALS)
	local stem = rgb(74, 96, 48)
	for _ = 1, rng:NextInteger(3, 8) do
		local base = Kit.disc(rng, 0.8)
		local h = rng:NextNumber(0.9, 2.2)
		local top = base + Vector3.new(rng:NextNumber(-0.25, 0.25), h, rng:NextNumber(-0.25, 0.25))
		Kit.rod(m, base, top, 0.07, M.grass, stem)
		local head = CFrame.lookAt(top, top + Vector3.new(rng:NextNumber(-0.4, 0.4), 1, rng:NextNumber(-0.4, 0.4)))
		Kit.ball(m, head, 0.22, M.smooth, rgb(190, 150, 50), false, false)
		local np = rng:NextInteger(5, 7)
		local c = Kit.vary(petal, rng, 0.05)
		for k = 1, np do
			local a = k / np * math.pi * 2
			Kit.ellipsoid(m, head * CFrame.Angles(0, 0, a) * CFrame.new(0, 0.24, 0), Vector3.new(0.18, 0.32, 0.05), M.smooth, c)
		end
		Kit.block(m, CFrame.lookAt(base:Lerp(top, 0.35), base:Lerp(top, 0.35) + Kit.flat(rng)) * CFrame.new(0, 0, -0.25), Vector3.new(0.22, 0.04, 0.5), M.grass, stem)
	end
	grassTuft(m, rng)
	return { type = "flowers", mood = "healthy" }
end

local function reeds(m: Model, rng: Random): Meta
	local green = Kit.vary(rgb(98, 104, 60), rng)
	for _ = 1, rng:NextInteger(8, 14) do
		local base = Kit.disc(rng, 0.9)
		local h = rng:NextNumber(3, 5.5)
		local top = base + Vector3.new(rng:NextNumber(-0.5, 0.5), h, rng:NextNumber(-0.5, 0.5))
		Kit.rod(m, base, top, 0.1, M.grass, Kit.vary(green, rng))
		if rng:NextNumber() < 0.45 then
			local p = base:Lerp(top, 0.82)
			Kit.rod(m, p, base:Lerp(top, 0.95), 0.32, M.fabric, rgb(92, 64, 40))
		end
	end
	for _ = 1, 6 do
		local p = Kit.disc(rng, 0.8)
		blade(m, p, rng:NextNumber(2, 3.5), 0.35, rng:NextNumber(0.1, 0.4), rng:NextNumber(0, 6.28), Kit.vary(green, rng))
	end
	return { type = "reeds", mood = "healthy", setting = "wet" }
end

local CAPS = { rgb(120, 86, 60), rgb(150, 112, 74), rgb(168, 60, 44), rgb(196, 184, 160), rgb(96, 70, 54) }

local function mushrooms(m: Model, rng: Random): Meta
	local glow = rng:NextNumber() < 0.3
	local cap = if glow then Kit.pick(rng, { rgb(90, 220, 200), rgb(150, 230, 120), rgb(170, 120, 230) }) else Kit.pick(rng, CAPS)
	for _ = 1, rng:NextInteger(3, 8) do
		local base = Kit.disc(rng, 0.9)
		local h = rng:NextNumber(0.4, 1.6)
		local d = h * rng:NextNumber(0.9, 1.4)
		Kit.vcyl(m, CFrame.new(base + Vector3.new(0, h / 2, 0)), h, d * 0.25, M.smooth, rgb(214, 204, 186))
		local capCf = CFrame.new(base + Vector3.new(0, h, 0)) * CFrame.Angles(rng:NextNumber(-0.15, 0.15), 0, rng:NextNumber(-0.15, 0.15))
		local c = Kit.vary(cap, rng, 0.05)
		local p = Kit.ellipsoid(m, capCf, Vector3.new(d, d * 0.45, d), if glow then M.neon else M.smooth, c)
		if glow then
			p.Transparency = 0.1
		elseif cap == CAPS[3] then
			for _ = 1, 4 do
				local off = Kit.disc(rng, d * 0.3)
				Kit.ball(m, capCf * CFrame.new(off + Vector3.new(0, d * 0.2, 0)), d * 0.12, M.smooth, rgb(230, 226, 214), false, false)
			end
		end
	end
	if glow then
		local light = Kit.block(m, CFrame.new(0, 0.6, 0), Vector3.new(0.2, 0.2, 0.2), M.smooth, cap)
		light.Transparency = 1
		Kit.Build.light(light, "PointLight", { Range = 8, Brightness = 0.8, Color = cap })
	end
	return { type = "mushrooms", mood = if glow then "glowing" else "healthy", setting = if glow then "arena" else "any" }
end

local function potted(m: Model, rng: Random): Meta
	local style = rng:NextInteger(1, 3)
	local potH, potD
	if style == 1 then -- terracotta pot
		potH, potD = rng:NextNumber(1.2, 1.8), rng:NextNumber(1.2, 1.8)
		Kit.vcyl(m, CFrame.new(0, potH / 2, 0), potH, potD, M.concrete, Kit.vary(rgb(150, 86, 58), rng), true)
		Kit.vcyl(m, CFrame.new(0, potH - 0.1, 0), 0.25, potD + 0.25, M.concrete, rgb(140, 80, 54))
	elseif style == 2 then -- polished capital urn
		potH, potD = rng:NextNumber(1.8, 2.6), rng:NextNumber(1.4, 1.9)
		Kit.vcyl(m, CFrame.new(0, potH / 2, 0), potH, potD, M.smooth, Kit.pick(rng, { rgb(30, 30, 34), rgb(214, 210, 200), rgb(170, 30, 110) }), true)
		Kit.vcyl(m, CFrame.new(0, potH - 0.12, 0), 0.24, potD + 0.2, M.metal, rgb(190, 156, 70))
	else -- square steel planter
		potH, potD = rng:NextNumber(1.2, 1.6), rng:NextNumber(1.6, 2.2)
		Kit.block(m, CFrame.new(0, potH / 2, 0), Vector3.new(potD, potH, potD), M.metal, rgb(64, 66, 70), true)
	end
	local soil = potH + 0.02
	Kit.vcyl(m, CFrame.new(0, soil - 0.08, 0), 0.12, potD * 0.85, M.ground, rgb(52, 42, 34))
	local plant = rng:NextInteger(1, 3)
	local green = Kit.vary(rgb(60, 96, 46), rng)
	if plant == 1 then -- palm fronds
		Kit.vcyl(m, CFrame.new(0, soil + 1, 0), 2, 0.25, M.bark, rgb(96, 78, 56))
		for i = 1, 7 do
			local yaw = i / 7 * math.pi * 2
			local cf = CFrame.new(0, soil + 2, 0) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(math.rad(25), 0, 0)
			Kit.wedge(m, cf * CFrame.new(0, 0, -1.1) * CFrame.Angles(0, 0, math.rad(90)) * CFrame.Angles(0, math.pi, 0), Vector3.new(0.05, 0.9, 2.2), M.grass, Kit.vary(green, rng))
		end
	elseif plant == 2 then -- snake plant blades
		for _ = 1, rng:NextInteger(6, 10) do
			local p = Kit.disc(rng, potD * 0.3) + Vector3.new(0, soil, 0)
			blade(m, p, rng:NextNumber(1.6, 3), rng:NextNumber(0.35, 0.5), rng:NextNumber(0, 0.25), rng:NextNumber(0, 6.28), Kit.vary(rgb(70, 96, 54), rng))
		end
	else -- leafy bush
		for _ = 1, 5 do
			Kit.ball(m, CFrame.new(Kit.disc(rng, potD * 0.35) + Vector3.new(0, soil + rng:NextNumber(0.6, 1.4), 0)), rng:NextNumber(1, 1.6), M.leaf, Kit.vary(green, rng))
		end
	end
	return { type = "potted", mood = "manicured", setting = "indoor" }
end

local function succulent(m: Model, rng: Random): Meta
	if rng:NextNumber() < 0.35 then
		-- cactus: column with arms
		local green = Kit.vary(rgb(78, 104, 66), rng)
		local h = rng:NextNumber(3, 6)
		local d = rng:NextNumber(0.9, 1.3)
		Kit.vcyl(m, CFrame.new(0, h / 2, 0), h, d, M.grass, green, true)
		Kit.ball(m, CFrame.new(0, h, 0), d, M.grass, green)
		for _ = 1, rng:NextInteger(1, 3) do
			local y = rng:NextNumber(h * 0.3, h * 0.7)
			local dir = Kit.flat(rng)
			local out = Vector3.new(0, y, 0) + dir * (d * 1.1)
			Kit.rod(m, Vector3.new(0, y, 0), out, d * 0.6, M.grass, green)
			local up = rng:NextNumber(1, 2)
			Kit.rod(m, out, out + Vector3.new(0, up, 0), d * 0.6, M.grass, green)
			Kit.ball(m, CFrame.new(out + Vector3.new(0, up, 0)), d * 0.6, M.grass, green)
		end
		return { type = "cactus", mood = "healthy", setting = "desert" }
	end
	-- agave rosette: two rings of thick pointed leaves
	local green = Kit.vary(Kit.pick(rng, { rgb(110, 128, 112), rgb(96, 118, 96), rgb(120, 126, 92) }), rng)
	for ring = 1, 2 do
		local n = if ring == 1 then rng:NextInteger(7, 9) else rng:NextInteger(5, 7)
		local len = rng:NextNumber(1.6, 2.6) * (if ring == 1 then 1 else 0.7)
		for i = 1, n do
			local yaw = (i + ring * 0.5) / n * math.pi * 2
			local tilt = if ring == 1 then math.rad(rng:NextNumber(30, 50)) else math.rad(rng:NextNumber(10, 25))
			local cf = CFrame.Angles(0, yaw, 0) * CFrame.Angles(tilt, 0, 0) * CFrame.new(0, len / 2, 0)
			Kit.wedge(m, cf * CFrame.Angles(0, math.rad(90), 0), Vector3.new(0.25, len, 0.6), M.grass, Kit.vary(green, rng, 0.05))
		end
	end
	return { type = "agave", mood = "healthy", setting = "desert" }
end

local BUILDERS = { grassTuft, weeds, fern, flowers, reeds, mushrooms, potted, succulent }

function Plants.Build(m: Model, v: number, rng: Random): Meta
	return BUILDERS[(v - 1) % #BUILDERS + 1](m, rng)
end

return Plants
