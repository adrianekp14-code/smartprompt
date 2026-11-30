--!strict
-- Garbage: 50 variants, 5 of each kind. The Holds are poor and nobody collects anything.
--   1-5   TrashBags     piles of tied bin bags
--   6-10  Cardboard     tumbled boxes with open flaps
--   11-15 Litter        papers, cans, bottles, wrappers spread over the ground
--   16-20 Tires         stacked and fallen tyres
--   21-25 Scrap         corrugated sheets, pipes, a bent frame
--   26-30 Rubble        broken concrete, bricks and rusting rebar
--   31-35 Furniture     a dumped chair, table, mattress or sofa
--   36-40 BurnPile      charred planks and ash, some still smouldering
--   41-45 Bottles       a crate of bottles and broken glass
--   46-50 SpilledBin    a knocked-over bin spilling its contents

local Kit = require(script.Parent.Kit)

type Meta = Kit.Meta

local M = Kit.M
local rgb = Kit.rgb

local Garbage = {}
Garbage.Count = 50

local BAGS = { rgb(28, 28, 30), rgb(34, 40, 34), rgb(52, 52, 56), rgb(70, 64, 50), rgb(40, 44, 58) }
local CARD = rgb(150, 118, 80)
local LITTER = { rgb(200, 196, 182), rgb(180, 60, 50), rgb(60, 90, 140), rgb(200, 170, 60), rgb(220, 220, 214), rgb(90, 130, 70) }

local function bag(m: Instance, at: Vector3, rng: Random, color: Color3?)
	local s = rng:NextNumber(1.4, 2.2)
	local c = Kit.vary(color or Kit.pick(rng, BAGS), rng, 0.05)
	local cf = CFrame.new(at + Vector3.new(0, s * 0.42, 0)) * CFrame.Angles(rng:NextNumber(-0.4, 0.4), rng:NextNumber(0, 6.28), rng:NextNumber(-0.4, 0.4))
	Kit.ellipsoid(m, cf, Vector3.new(s * 1.1, s * 0.9, s), M.plastic, c)
	-- knot and two ears
	local top = cf * CFrame.new(0, s * 0.45, 0)
	Kit.ball(m, top, s * 0.22, M.plastic, c, false, false)
	for _, x in { -1, 1 } do
		Kit.ellipsoid(m, top * CFrame.new(x * s * 0.13, s * 0.1, 0) * CFrame.Angles(0, 0, x * 0.6), Vector3.new(s * 0.1, s * 0.25, s * 0.06), M.plastic, c)
	end
end

local function trashBags(m: Model, rng: Random): Meta
	local n = rng:NextInteger(3, 7)
	for i = 1, n do
		local p = if i == 1 then Vector3.zero else Kit.disc(rng, 1.6 + n * 0.15)
		bag(m, p, rng)
	end
	-- one bag on top of the pile
	if n > 3 then
		bag(m, Vector3.new(0, 1.1, 0), rng)
	end
	return { type = "bags" }
end

local function box(m: Instance, cf: CFrame, s: Vector3, rng: Random, open: boolean)
	local c = Kit.vary(CARD, rng, 0.08)
	Kit.block(m, cf * CFrame.new(0, s.Y / 2, 0), s, M.cardboard, c, true)
	-- tape seam
	Kit.block(m, cf * CFrame.new(0, s.Y + 0.01, 0), Vector3.new(0.3, 0.04, s.Z), M.plastic, rgb(176, 150, 100), false, false)
	if open then
		for _, sx in { -1, 1 } do
			Kit.block(m, cf * CFrame.new(sx * s.X / 2, s.Y, 0) * CFrame.Angles(0, 0, sx * math.rad(rng:NextNumber(30, 110))) * CFrame.new(sx * s.X * 0.22, 0, 0), Vector3.new(s.X * 0.45, 0.06, s.Z), M.cardboard, c:Lerp(Color3.new(0, 0, 0), 0.1))
		end
	end
end

local function cardboard(m: Model, rng: Random): Meta
	local n = rng:NextInteger(2, 5)
	for i = 1, n do
		local s = Vector3.new(rng:NextNumber(1.4, 3), rng:NextNumber(1.2, 2.4), rng:NextNumber(1.4, 2.6))
		local p = if i == 1 then Vector3.zero else Kit.disc(rng, 2.4)
		local cf = CFrame.new(p) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
		if rng:NextNumber() < 0.3 then -- tipped over
			cf = cf * CFrame.Angles(0, 0, math.rad(90)) * CFrame.new(-s.Y / 2 + s.X / 2, 0, 0)
		end
		box(m, cf, s, rng, rng:NextNumber() < 0.5)
	end
	-- flattened box lying on the ground
	Kit.block(m, CFrame.new(Kit.disc(rng, 2) + Vector3.new(0, 0.04, 0)) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0), Vector3.new(3, 0.08, 2.2), M.cardboard, Kit.vary(CARD, rng):Lerp(Color3.new(0, 0, 0), 0.2), false, false)
	return { type = "cardboard" }
end

local function can(m: Instance, at: Vector3, rng: Random)
	local c = Kit.pick(rng, LITTER)
	Kit.hcyl(m, CFrame.new(at + Vector3.new(0, 0.18, 0)) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0), 0.6, 0.36, M.metal, c)
end

local function bottle(m: Instance, at: Vector3, rng: Random)
	local c = Kit.pick(rng, { rgb(60, 100, 60), rgb(110, 70, 30), rgb(170, 190, 180) })
	local cf = CFrame.new(at + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
	local p = Kit.hcyl(m, cf, 0.9, 0.4, M.glass, c)
	p.Transparency = 0.3
	Kit.hcyl(m, cf * CFrame.new(0.65, 0, 0), 0.45, 0.16, M.glass, c).Transparency = 0.3
end

local function litter(m: Model, rng: Random): Meta
	local r = rng:NextNumber(2.5, 4.5)
	for _ = 1, rng:NextInteger(10, 18) do
		local p = Kit.disc(rng, r)
		local kind = rng:NextInteger(1, 4)
		if kind == 1 then -- paper
			Kit.block(m, CFrame.new(p + Vector3.new(0, 0.03, 0)) * CFrame.Angles(rng:NextNumber(-0.15, 0.15), rng:NextNumber(0, 6.28), rng:NextNumber(-0.15, 0.15)), Vector3.new(rng:NextNumber(0.6, 1.2), 0.04, rng:NextNumber(0.8, 1.4)), M.smooth, Kit.vary(rgb(206, 200, 184), rng), false, false)
		elseif kind == 2 then
			can(m, p, rng)
		elseif kind == 3 then
			bottle(m, p, rng)
		else -- crumpled wrapper
			Kit.ball(m, CFrame.new(p + Vector3.new(0, 0.2, 0)), rng:NextNumber(0.3, 0.55), M.plastic, Kit.pick(rng, LITTER), false, false)
		end
	end
	return { type = "litter" }
end

local function tire(m: Instance, cf: CFrame, rng: Random)
	local d = rng:NextNumber(2.2, 3)
	Kit.hcyl(m, cf, 0.9, d, M.rubber, Kit.vary(rgb(30, 30, 30), rng, 0.05), true)
	Kit.hcyl(m, cf, 0.95, d * 0.55, M.rubber, rgb(12, 12, 12))
	Kit.hcyl(m, cf, 0.6, d * 0.5, M.metal, rgb(70, 66, 62))
end

local function tires(m: Model, rng: Random): Meta
	local stack = rng:NextInteger(1, 4)
	for i = 1, stack do
		tire(m, CFrame.new(rng:NextNumber(-0.15, 0.15), 0.45 + (i - 1) * 0.9, rng:NextNumber(-0.15, 0.15)) * CFrame.Angles(0, rng:NextNumber(0, 6.28), math.rad(90)), rng)
	end
	for _ = 1, rng:NextInteger(1, 3) do
		local p = Kit.flat(rng) * rng:NextNumber(2.4, 3.4)
		if rng:NextNumber() < 0.5 then -- leaning upright
			tire(m, CFrame.new(p + Vector3.new(0, 1.2, 0)) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0) * CFrame.Angles(0, 0, rng:NextNumber(-0.25, 0.25)), rng)
		else -- lying flat
			tire(m, CFrame.new(p + Vector3.new(0, 0.45, 0)) * CFrame.Angles(0, 0, math.rad(90)), rng)
		end
	end
	return { type = "tires" }
end

local function scrap(m: Model, rng: Random): Meta
	for _ = 1, rng:NextInteger(3, 6) do -- corrugated sheets
		local cf = CFrame.new(Kit.disc(rng, 2) + Vector3.new(0, rng:NextNumber(0.3, 1.2), 0)) * CFrame.Angles(rng:NextNumber(-0.6, 0.6), rng:NextNumber(0, 6.28), rng:NextNumber(-0.4, 0.4))
		Kit.block(m, cf, Vector3.new(rng:NextNumber(3, 5), 0.12, rng:NextNumber(2, 3)), M.rust, Kit.vary(rgb(110, 80, 60), rng), true)
	end
	for _ = 1, rng:NextInteger(2, 4) do -- pipes
		local a = Kit.disc(rng, 2.5) + Vector3.new(0, 0.3, 0)
		local b = a + Kit.flat(rng) * rng:NextNumber(3, 5) + Vector3.new(0, rng:NextNumber(0, 1), 0)
		Kit.rod(m, a, b, rng:NextNumber(0.3, 0.6), M.rust, Kit.vary(rgb(90, 70, 56), rng), true)
	end
	-- bent frame
	local base = Kit.disc(rng, 1.5)
	local pts = { base, base + Vector3.new(0, 2.5, 0), base + Vector3.new(1.8, 2.8, 0.4), base + Vector3.new(2.6, 1.2, 0.8) }
	for i = 1, #pts - 1 do
		Kit.rod(m, pts[i], pts[i + 1], 0.2, M.metal, rgb(60, 58, 56))
	end
	return { type = "scrap" }
end

local function rubble(m: Model, rng: Random): Meta
	local r = rng:NextNumber(2.5, 4)
	for _ = 1, rng:NextInteger(6, 10) do -- concrete chunks
		local p = Kit.disc(rng, r)
		local s = rng:NextNumber(0.8, 2.2) * (1.2 - p.Magnitude / r * 0.6)
		Kit.block(m, CFrame.new(p + Vector3.new(0, s * 0.35, 0)) * Kit.tumble(rng), Vector3.new(s, s * 0.6, s * 0.8), M.concrete, Kit.vary(rgb(116, 112, 106), rng), true)
	end
	for _ = 1, rng:NextInteger(5, 10) do -- bricks
		local p = Kit.disc(rng, r * 1.2)
		Kit.block(m, CFrame.new(p + Vector3.new(0, 0.2, 0)) * Kit.tumble(rng), Vector3.new(0.9, 0.3, 0.45), M.brick, Kit.vary(rgb(110, 62, 48), rng), false, false)
	end
	for _ = 1, rng:NextInteger(2, 4) do -- rebar sticking out
		local a = Kit.disc(rng, r * 0.5) + Vector3.new(0, 0.5, 0)
		local b = a + (Kit.flat(rng) + Vector3.new(0, rng:NextNumber(0.5, 1.5), 0)).Unit * rng:NextNumber(1.5, 3)
		Kit.rod(m, a, b, 0.12, M.rust, rgb(96, 60, 40))
	end
	Kit.ellipsoid(m, CFrame.new(0, 0, 0), Vector3.new(r * 2.2, 0.6, r * 2), M.concrete, rgb(96, 92, 86))
	return { type = "rubble" }
end

local function furniture(m: Model, rng: Random): Meta
	local kind = rng:NextInteger(1, 4)
	local wood = Kit.vary(rgb(96, 72, 52), rng)
	if kind == 1 then -- chair on its side
		local cf = CFrame.new(0, 0.9, 0) * CFrame.Angles(0, rng:NextNumber(0, 6.28), math.rad(90))
		Kit.block(m, cf, Vector3.new(1.8, 0.2, 1.8), M.wood, wood, true)
		Kit.block(m, cf * CFrame.new(0, 1.3, -0.8), Vector3.new(1.8, 2.6, 0.2), M.wood, wood)
		for _, c in { { -0.8, -0.8 }, { 0.8, -0.8 }, { -0.8, 0.8 }, { 0.8, 0.8 } } do
			Kit.block(m, cf * CFrame.new(c[1], -0.9, c[2]), Vector3.new(0.2, 1.8, 0.2), M.wood, wood)
		end
	elseif kind == 2 then -- table with a broken leg
		local tilt = math.rad(rng:NextNumber(10, 18))
		local cf = CFrame.new(0, 2, 0) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0) * CFrame.Angles(tilt, 0, 0)
		Kit.block(m, cf, Vector3.new(4, 0.25, 2.6), M.wood, wood, true)
		for _, c in { { -1.8, -1.1, 3.8 }, { 1.8, -1.1, 3.8 }, { -1.8, 1.1, 2.6 }, { 1.8, 1.1, 2.6 } } do
			Kit.block(m, cf * CFrame.new(c[1], -c[3] / 2, c[2]), Vector3.new(0.25, c[3], 0.25), M.wood, wood)
		end
	elseif kind == 3 then -- stained mattress
		local cf = CFrame.new(0, 0.35, 0) * CFrame.Angles(0, rng:NextNumber(0, 6.28), rng:NextNumber(-0.05, 0.05))
		Kit.block(m, cf, Vector3.new(6, 0.7, 3.6), M.fabric, Kit.vary(rgb(176, 168, 150), rng), true)
		for _ = 1, 3 do
			Kit.ellipsoid(m, cf * CFrame.new(rng:NextNumber(-2, 2), 0.36, rng:NextNumber(-1, 1)), Vector3.new(rng:NextNumber(0.8, 1.8), 0.04, rng:NextNumber(0.6, 1.2)), M.fabric, rgb(120, 104, 70))
		end
	else -- slumped sofa
		local c = Kit.vary(Kit.pick(rng, { rgb(96, 60, 52), rgb(70, 78, 70), rgb(90, 84, 70) }), rng)
		local cf = CFrame.new(0, 0, 0) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
		Kit.block(m, cf * CFrame.new(0, 0.8, 0), Vector3.new(6, 1.6, 2.6), M.fabric, c, true)
		Kit.block(m, cf * CFrame.new(0, 2, -1) * CFrame.Angles(math.rad(-12), 0, 0), Vector3.new(6, 2, 0.7), M.fabric, c)
		for _, sx in { -1, 1 } do
			Kit.block(m, cf * CFrame.new(sx * 2.7, 1.6, 0), Vector3.new(0.6, 1.4, 2.6), M.fabric, c)
		end
		Kit.block(m, cf * CFrame.new(1.2, 1.7, 0.3) * CFrame.Angles(0, 0, math.rad(15)), Vector3.new(2.4, 0.4, 2), M.fabric, c:Lerp(Color3.new(0, 0, 0), 0.15))
	end
	return { type = "furniture" }
end

local function burnPile(m: Model, rng: Random): Meta
	local char = rgb(30, 26, 24)
	Kit.ellipsoid(m, CFrame.new(0, 0.1, 0), Vector3.new(4.5, 0.6, 4), M.ground, rgb(60, 58, 56))
	for _ = 1, rng:NextInteger(6, 10) do
		local a = Kit.disc(rng, 1.8) + Vector3.new(0, 0.3, 0)
		local b = a + (Kit.flat(rng) + Vector3.new(0, rng:NextNumber(0.2, 0.9), 0)).Unit * rng:NextNumber(1.5, 3)
		Kit.rod(m, a, b, rng:NextNumber(0.3, 0.5), M.wood, Kit.vary(char, rng, 0.2))
	end
	local live = rng:NextNumber() < 0.6
	if live then
		local ember = Kit.ball(m, CFrame.new(0, 0.4, 0), 1.2, M.neon, rgb(255, 110, 40), false, false)
		ember.Transparency = 0.2
		local smoke = Instance.new("Attachment")
		smoke.Parent = ember
		Kit.Build.smoke(smoke, { Rate = 1.5, Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 6) }) })
		Kit.Build.light(ember, "PointLight", { Range = 10, Brightness = 1.2, Color = rgb(255, 120, 50), tags = { "Flicker" } })
	end
	return { type = "burn", mood = if live then "smouldering" else "cold" }
end

local function bottles(m: Model, rng: Random): Meta
	local crate = Kit.vary(Kit.pick(rng, { rgb(60, 90, 60), rgb(150, 110, 50), rgb(70, 70, 76) }), rng)
	local cf = CFrame.new(0, 0, 0) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
	Kit.block(m, cf * CFrame.new(0, 0.1, 0), Vector3.new(2.6, 0.2, 1.8), M.plastic, crate, true)
	for _, s in { -1, 1 } do
		Kit.block(m, cf * CFrame.new(s * 1.25, 0.6, 0), Vector3.new(0.1, 1, 1.8), M.plastic, crate)
		Kit.block(m, cf * CFrame.new(0, 0.6, s * 0.85), Vector3.new(2.6, 1, 0.1), M.plastic, crate)
	end
	for i = 0, 3 do
		for j = 0, 2 do
			if rng:NextNumber() < 0.75 then
				local p = cf * CFrame.new(-0.9 + i * 0.6, 0.9, -0.55 + j * 0.55)
				local c = Kit.pick(rng, { rgb(60, 100, 60), rgb(110, 70, 30) })
				Kit.vcyl(m, p, 1.4, 0.4, M.glass, c).Transparency = 0.3
				Kit.vcyl(m, p * CFrame.new(0, 0.95, 0), 0.5, 0.16, M.glass, c).Transparency = 0.3
			end
		end
	end
	for _ = 1, rng:NextInteger(6, 12) do -- broken glass
		local p = Kit.disc(rng, 2.5)
		Kit.wedge(m, CFrame.new(p + Vector3.new(0, 0.03, 0)) * CFrame.Angles(0, rng:NextNumber(0, 6.28), math.rad(90)), Vector3.new(0.05, rng:NextNumber(0.2, 0.5), rng:NextNumber(0.2, 0.5)), M.glass, rgb(140, 170, 150))
	end
	bottle(m, Kit.disc(rng, 2), rng)
	return { type = "bottles" }
end

local function spilledBin(m: Model, rng: Random): Meta
	local yaw = rng:NextNumber(0, 6.28)
	local cf = CFrame.Angles(0, yaw, 0) * CFrame.new(0, 1, 0) * CFrame.Angles(0, 0, math.rad(90))
	local metal = Kit.vary(rgb(84, 86, 88), rng)
	Kit.vcyl(m, cf, 3.2, 2, M.metal, metal, true)
	for _, y in { -1, 0, 1 } do
		Kit.vcyl(m, cf * CFrame.new(0, y, 0), 0.15, 2.1, M.metal, metal:Lerp(Color3.new(0, 0, 0), 0.2))
	end
	-- the lid rolled away
	Kit.hcyl(m, CFrame.Angles(0, yaw + rng:NextNumber(0.5, 1.5), 0) * CFrame.new(3, 0.12, 0) * CFrame.Angles(0, 0, math.rad(90)), 0.2, 2.2, M.metal, metal)
	-- contents spilling out of the open end
	local mouth = (CFrame.Angles(0, yaw, 0) * CFrame.new(-1.8, 0, 0)).Position
	for _ = 1, rng:NextInteger(2, 3) do
		bag(m, mouth + Kit.disc(rng, 1.2), rng)
	end
	for _ = 1, rng:NextInteger(5, 9) do
		local p = mouth + Kit.disc(rng, 2.2) + mouth.Unit * 1.2
		if rng:NextNumber() < 0.5 then
			can(m, p, rng)
		else
			Kit.block(m, CFrame.new(p + Vector3.new(0, 0.03, 0)) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0), Vector3.new(0.9, 0.04, 1.1), M.smooth, Kit.vary(rgb(206, 200, 184), rng), false, false)
		end
	end
	return { type = "spilledbin" }
end

local BUILDERS = { trashBags, cardboard, litter, tires, scrap, rubble, furniture, burnPile, bottles, spilledBin }

function Garbage.Build(m: Model, v: number, rng: Random): Meta
	local meta = BUILDERS[(v - 1) // 5 + 1](m, rng)
	meta.setting = meta.setting or "hold"
	return meta
end

return Garbage
