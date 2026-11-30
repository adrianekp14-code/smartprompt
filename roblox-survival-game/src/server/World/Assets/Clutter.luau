--!strict
-- Clutter: 50 variants of street and yard objects, 5 of each kind.
--   1-5   Dumpster      steel skip, lids open/closed, wheels
--   6-10  Bin           ribbed metal bin, lid on/off/ajar, some overflowing
--   11-15 Drums         oil drums standing, tipped and grouped (rust, blue, hazard yellow)
--   16-20 Crates        slatted wooden crates in stacks
--   21-25 Pallets       pallets stacked or leaning
--   26-30 Sandbags      curved sandbag walls
--   31-35 GasCylinders  chained cylinders
--   36-40 Barrow        wheelbarrow or handcart
--   41-45 Cabinet       electrical cabinet with conduit and warning plate
--   46-50 Pipes         concrete or steel pipe stacks
-- Most of these collide (they are solid cover in the arena too).

local Kit = require(script.Parent.Kit)

type Meta = Kit.Meta

local M = Kit.M
local rgb = Kit.rgb

local Clutter = {}
Clutter.Count = 50

local PAINT = { rgb(56, 74, 60), rgb(60, 66, 82), rgb(110, 88, 44), rgb(96, 50, 40), rgb(70, 70, 72) }

local function dumpster(m: Model, rng: Random): Meta
	local c = Kit.vary(Kit.pick(rng, PAINT), rng)
	local L, D, H = 7, 4, 3.6
	local cf = CFrame.new(0, 0.7, 0)
	Kit.block(m, cf * CFrame.new(0, H / 2, 0), Vector3.new(L, H, D), M.metal, c, true)
	-- sloped front lip and reinforcing ribs
	Kit.wedge(m, cf * CFrame.new(0, H * 0.35, D / 2 + 0.5) * CFrame.Angles(0, math.pi, 0), Vector3.new(L, H * 0.7, 1), M.metal, c, true)
	for _, x in { -L / 2 + 0.2, -1.2, 1.2, L / 2 - 0.2 } do
		Kit.block(m, cf * CFrame.new(x, H / 2, -D / 2 - 0.1), Vector3.new(0.3, H, 0.2), M.metal, c:Lerp(Color3.new(0, 0, 0), 0.2))
	end
	Kit.block(m, cf * CFrame.new(0, H - 0.1, 0), Vector3.new(L + 0.2, 0.25, D + 0.2), M.metal, c:Lerp(Color3.new(0, 0, 0), 0.25))
	for _, sx in { -1, 1 } do -- side trunnions
		Kit.hcyl(m, cf * CFrame.new(sx * (L / 2 + 0.25), H * 0.6, 0), 0.5, 0.6, M.metal, rgb(40, 40, 42))
	end
	for _, sx in { -1, 1 } do -- wheels
		for _, sz in { -1, 1 } do
			Kit.hcyl(m, CFrame.new(sx * (L / 2 - 0.8), 0.35, sz * (D / 2 - 0.6)) * CFrame.Angles(0, math.rad(90), 0), 0.3, 0.7, M.rubber, rgb(24, 24, 24))
		end
	end
	-- two lids: closed, propped open or thrown back
	for i, x in { -L / 4, L / 4 } do
		local state = rng:NextInteger(1, 3)
		local hinge = cf * CFrame.new(x, H + 0.05, -D / 2)
		local angle = if state == 1 then 0 elseif state == 2 then math.rad(rng:NextNumber(30, 60)) else math.rad(170)
		local lid = hinge * CFrame.Angles(angle, 0, 0) * CFrame.new(0, 0.06, D / 2)
		Kit.block(m, lid, Vector3.new(L / 2 - 0.1, 0.12, D), M.plastic, rgb(30, 32, 30), i == 1)
	end
	-- overflow
	if rng:NextNumber() < 0.5 then
		Kit.ellipsoid(m, cf * CFrame.new(rng:NextNumber(-2, 2), H + 0.3, 0), Vector3.new(2, 1.4, 1.8), M.plastic, rgb(30, 30, 32))
	end
	return { type = "dumpster" }
end

local function bin(m: Model, rng: Random): Meta
	local c = Kit.vary(rgb(90, 92, 94), rng)
	local H, D = rng:NextNumber(2.8, 3.4), rng:NextNumber(1.8, 2.2)
	Kit.vcyl(m, CFrame.new(0, H / 2, 0), H, D, M.metal, c, true)
	for i = 1, 3 do
		Kit.vcyl(m, CFrame.new(0, H * i / 4, 0), 0.14, D + 0.1, M.metal, c:Lerp(Color3.new(0, 0, 0), 0.25))
	end
	for _, sx in { -1, 1 } do
		Kit.block(m, CFrame.new(sx * (D / 2 + 0.1), H - 0.4, 0), Vector3.new(0.15, 0.3, 0.8), M.metal, c)
	end
	local state = rng:NextInteger(1, 3)
	if state == 1 then
		Kit.vcyl(m, CFrame.new(0, H + 0.1, 0), 0.2, D + 0.2, M.metal, c)
		Kit.vcyl(m, CFrame.new(0, H + 0.3, 0), 0.2, 0.6, M.metal, c)
	elseif state == 2 then -- ajar, resting on a bag
		Kit.ellipsoid(m, CFrame.new(0, H + 0.3, 0), Vector3.new(D * 0.9, 1, D * 0.9), M.plastic, rgb(32, 32, 34))
		Kit.vcyl(m, CFrame.new(0.3, H + 0.75, 0) * CFrame.Angles(0, 0, math.rad(20)), 0.2, D + 0.2, M.metal, c)
	else -- lid on the ground, rubbish spilling over the rim
		Kit.vcyl(m, CFrame.new(D * 0.9, 0.1, 0.3), 0.2, D + 0.2, M.metal, c)
		for _ = 1, 3 do
			Kit.ball(m, CFrame.new(Kit.disc(rng, D * 0.3) + Vector3.new(0, H + 0.2, 0)), rng:NextNumber(0.5, 0.9), M.plastic, Kit.pick(rng, { rgb(200, 196, 182), rgb(32, 32, 34), rgb(150, 118, 80) }), false, false)
		end
	end
	return { type = "bin" }
end

local DRUM = { rgb(112, 60, 44), rgb(46, 70, 110), rgb(176, 140, 40), rgb(60, 86, 56), rgb(80, 80, 84) }

local function drum(m: Instance, cf: CFrame, color: Color3, rng: Random, hazard: boolean)
	local H, D = 3, 2
	Kit.vcyl(m, cf * CFrame.new(0, H / 2, 0), H, D, M.rust, Kit.vary(color, rng, 0.06), true)
	for _, y in { 0.06, H * 0.35, H * 0.65, H - 0.06 } do
		Kit.vcyl(m, cf * CFrame.new(0, y, 0), 0.12, D + 0.08, M.metal, color:Lerp(Color3.new(0, 0, 0), 0.3))
	end
	if hazard then
		Kit.vcyl(m, cf * CFrame.new(0, H * 0.5, 0), 0.6, D + 0.04, M.plastic, rgb(28, 28, 28))
	end
	Kit.vcyl(m, cf * CFrame.new(D * 0.25, H + 0.04, 0), 0.08, 0.35, M.metal, rgb(40, 40, 40))
end

local function drums(m: Model, rng: Random): Meta
	local color = Kit.pick(rng, DRUM)
	local hazard = color == DRUM[3]
	local n = rng:NextInteger(1, 4)
	for i = 1, n do
		local p = if i == 1 then Vector3.zero else Kit.flat(rng) * 2.1 * ((i - 1) * 0.6 + 0.8)
		drum(m, CFrame.new(p) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0), color, rng, hazard)
	end
	if rng:NextNumber() < 0.6 then -- one tipped over
		local p = Kit.flat(rng) * 3.5
		drum(m, CFrame.new(p + Vector3.new(0, 1, 0)) * CFrame.Angles(0, rng:NextNumber(0, 6.28), math.rad(90)) * CFrame.new(0, -1.5, 0), color, rng, hazard)
		if rng:NextNumber() < 0.5 then -- leaking puddle
			Kit.ellipsoid(m, CFrame.new(p + Kit.flat(rng) * 1.8 + Vector3.new(0, 0.04, 0)), Vector3.new(2.6, 0.08, 1.8), M.glass, rgb(20, 18, 16)).Transparency = 0.1
		end
	end
	return { type = "drums", mood = if hazard then "hazard" else "plain" }
end

local function crate(m: Instance, cf: CFrame, s: number, rng: Random)
	local wood = Kit.vary(rgb(120, 94, 66), rng)
	local dark = wood:Lerp(Color3.new(0, 0, 0), 0.25)
	Kit.block(m, cf * CFrame.new(0, s / 2, 0), Vector3.new(s, s, s) * 0.96, M.wood, wood, true)
	-- frame boards on each vertical edge and around top and bottom
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			Kit.block(m, cf * CFrame.new(sx * (s / 2 - 0.12), s / 2, sz * (s / 2 - 0.12)), Vector3.new(0.3, s, 0.3), M.wood, dark)
		end
	end
	for _, y in { 0.12, s - 0.12 } do
		Kit.block(m, cf * CFrame.new(0, y, 0), Vector3.new(s, 0.24, s), M.wood, dark)
	end
	-- diagonal brace on two faces
	for _, f in { 0, math.pi / 2 } do
		local face = cf * CFrame.Angles(0, f, 0) * CFrame.new(0, s / 2, s / 2)
		Kit.block(m, face * CFrame.Angles(0, 0, math.rad(45)), Vector3.new(s * 1.25, 0.24, 0.1), M.wood, dark)
	end
end

local function crates(m: Model, rng: Random): Meta
	local s = rng:NextNumber(2.4, 3.4)
	local n = rng:NextInteger(1, 3)
	for i = 1, n do
		crate(m, CFrame.new((i - 1) * (s + 0.1) - (n - 1) * s / 2, 0, rng:NextNumber(-0.3, 0.3)) * CFrame.Angles(0, rng:NextNumber(-0.15, 0.15), 0), s, rng)
	end
	if n >= 2 and rng:NextNumber() < 0.7 then
		crate(m, CFrame.new(rng:NextNumber(-0.5, 0.5), s, 0) * CFrame.Angles(0, rng:NextNumber(-0.4, 0.4), 0), s * 0.85, rng)
	end
	return { type = "crates" }
end

local function pallet(m: Instance, cf: CFrame, rng: Random)
	local wood = Kit.vary(rgb(140, 116, 84), rng)
	for i = 0, 6 do
		Kit.block(m, cf * CFrame.new(-1.8 + i * 0.6, 0.62, 0), Vector3.new(0.45, 0.12, 4), M.wood, wood, true)
	end
	for _, z in { -1.8, 0, 1.8 } do
		Kit.block(m, cf * CFrame.new(0, 0.36, z), Vector3.new(4, 0.4, 0.45), M.wood, wood:Lerp(Color3.new(0, 0, 0), 0.15))
		for _, x in { -1.75, 0, 1.75 } do
			Kit.block(m, cf * CFrame.new(x, 0.08, z), Vector3.new(0.5, 0.16, 0.5), M.wood, wood:Lerp(Color3.new(0, 0, 0), 0.25))
		end
	end
end

local function pallets(m: Model, rng: Random): Meta
	local stack = rng:NextInteger(1, 6)
	local yaw = rng:NextNumber(0, 6.28)
	for i = 0, stack - 1 do
		pallet(m, CFrame.new(rng:NextNumber(-0.2, 0.2), i * 0.7, rng:NextNumber(-0.2, 0.2)) * CFrame.Angles(0, yaw + rng:NextNumber(-0.1, 0.1), 0), rng)
	end
	if rng:NextNumber() < 0.5 then -- one leaning against the stack
		pallet(m, CFrame.Angles(0, yaw, 0) * CFrame.new(3, 0, 0) * CFrame.Angles(0, 0, math.rad(70)), rng)
	end
	return { type = "pallets" }
end

local function sandbags(m: Model, rng: Random): Meta
	local cloth = Kit.vary(rgb(150, 136, 104), rng)
	local rows = rng:NextInteger(2, 4)
	local arc = math.rad(rng:NextNumber(0, 70))
	local count = rng:NextInteger(5, 7)
	for r = 0, rows - 1 do
		local n = count - (r % 2)
		for i = 0, n - 1 do
			local t = (i + (r % 2) * 0.5) / (count - 1) - 0.5
			local a = t * arc
			local R = if arc > 0.01 then 7 / arc else 1e6
			local x = if arc > 0.01 then math.sin(a) * R else t * 7
			local z = if arc > 0.01 then (1 - math.cos(a)) * R else 0
			local cf = CFrame.new(x, 0.45 + r * 0.8, z) * CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, rng:NextNumber(-0.05, 0.05))
			Kit.ellipsoid(m, cf, Vector3.new(1.55, 0.95, 1), M.fabric, Kit.vary(cloth, rng, 0.05), true)
		end
	end
	return { type = "sandbags" }
end

local function gasCylinders(m: Model, rng: Random): Meta
	local color = Kit.pick(rng, { rgb(56, 70, 100), rgb(110, 40, 36), rgb(60, 84, 60), rgb(160, 150, 130) })
	local n = rng:NextInteger(2, 6)
	for i = 0, n - 1 do
		local x = (i - (n - 1) / 2) * 1.15
		local h = rng:NextNumber(4, 4.6)
		Kit.vcyl(m, CFrame.new(x, h / 2, 0), h, 1.05, M.metal, Kit.vary(color, rng, 0.05), true)
		Kit.ball(m, CFrame.new(x, h, 0), 1.05, M.metal, color)
		Kit.vcyl(m, CFrame.new(x, h + 0.55, 0), 0.4, 0.35, M.metal, rgb(170, 150, 90))
		Kit.vcyl(m, CFrame.new(x, h * 0.7, 0), 0.25, 1.1, M.plastic, rgb(214, 210, 196))
	end
	-- a chain holding them against the wall line behind
	Kit.block(m, CFrame.new(0, 3.2, -0.55), Vector3.new(n * 1.15, 0.12, 0.12), M.metal, rgb(50, 50, 50))
	return { type = "gas" }
end

local function barrow(m: Model, rng: Random): Meta
	local metal = Kit.vary(Kit.pick(rng, PAINT), rng)
	if rng:NextNumber() < 0.5 then -- wheelbarrow
		local cf = CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
		Kit.wedge(m, cf * CFrame.new(0, 1.6, 0.4) * CFrame.Angles(0, math.pi, 0), Vector3.new(2.2, 1.2, 2.6), M.metal, metal, true)
		Kit.block(m, cf * CFrame.new(0, 2.25, -0.4), Vector3.new(2.4, 0.1, 3.4), M.metal, metal:Lerp(Color3.new(0, 0, 0), 0.2))
		Kit.hcyl(m, cf * CFrame.new(0, 0.7, 2.2) * CFrame.Angles(0, math.rad(90), 0) * CFrame.Angles(0, math.rad(90), 0), 0.35, 1.4, M.rubber, rgb(24, 24, 24))
		for _, sx in { -0.8, 0.8 } do
			Kit.rod(m, (cf * CFrame.new(sx, 0.7, 2.2)).Position, (cf * CFrame.new(sx * 1.1, 1.8, -3)).Position, 0.15, M.metal, rgb(50, 50, 50))
			Kit.rod(m, (cf * CFrame.new(sx, 1.4, -0.4)).Position, (cf * CFrame.new(sx, 0, -1)).Position, 0.12, M.metal, rgb(50, 50, 50))
		end
	else -- two-wheeled handcart with a load of sacks
		local cf = CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
		local wood = Kit.vary(rgb(110, 86, 62), rng)
		Kit.block(m, cf * CFrame.new(0, 1.6, 0), Vector3.new(3.2, 0.2, 4.4), M.wood, wood, true)
		for _, sx in { -1, 1 } do
			Kit.block(m, cf * CFrame.new(sx * 1.55, 2.1, 0), Vector3.new(0.15, 0.8, 4.4), M.wood, wood)
			Kit.hcyl(m, cf * CFrame.new(sx * 1.8, 1.2, 0.4), 0.3, 2.4, M.wood, wood:Lerp(Color3.new(0, 0, 0), 0.3))
			Kit.rod(m, (cf * CFrame.new(sx * 1.2, 1.6, -2.2)).Position, (cf * CFrame.new(sx * 1.2, 0.8, -4.6)).Position, 0.2, M.wood, wood)
		end
		for _ = 1, rng:NextInteger(2, 4) do
			Kit.ellipsoid(m, cf * CFrame.new(rng:NextNumber(-0.8, 0.8), 2.3, rng:NextNumber(-1.4, 1.4)) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), Vector3.new(1.6, 1, 1.1), M.fabric, Kit.vary(rgb(150, 136, 104), rng))
		end
	end
	return { type = "barrow" }
end

local function cabinet(m: Model, rng: Random): Meta
	local c = Kit.vary(Kit.pick(rng, { rgb(78, 86, 80), rgb(84, 84, 86), rgb(96, 90, 70) }), rng)
	local W, H, D = rng:NextNumber(2.4, 4), rng:NextNumber(3.6, 5), 1.4
	Kit.block(m, CFrame.new(0, 0.25, 0), Vector3.new(W + 0.4, 0.5, D + 0.4), M.concrete, rgb(100, 98, 94), true)
	Kit.block(m, CFrame.new(0, 0.5 + H / 2, 0), Vector3.new(W, H, D), M.metal, c, true)
	Kit.block(m, CFrame.new(0, 0.5 + H + 0.1, 0), Vector3.new(W + 0.3, 0.2, D + 0.3), M.metal, c:Lerp(Color3.new(0, 0, 0), 0.2))
	-- doors, handle, vents, warning plate
	Kit.block(m, CFrame.new(0, 0.5 + H / 2, D / 2 + 0.01), Vector3.new(0.06, H - 0.4, 0.04), M.metal, c:Lerp(Color3.new(0, 0, 0), 0.4), false, false)
	Kit.block(m, CFrame.new(0.3, 0.5 + H / 2, D / 2 + 0.08), Vector3.new(0.12, 0.6, 0.12), M.metal, rgb(40, 40, 40))
	for i = 0, 3 do
		Kit.block(m, CFrame.new(-W / 4, 0.5 + H - 0.6 - i * 0.25, D / 2 + 0.04), Vector3.new(W * 0.3, 0.08, 0.08), M.metal, c:Lerp(Color3.new(0, 0, 0), 0.35), false, false)
	end
	local plate = Kit.block(m, CFrame.new(W / 4, 0.5 + H * 0.65, D / 2 + 0.05), Vector3.new(0.8, 0.7, 0.04), M.smooth, rgb(200, 170, 40), false, false)
	Kit.Build.sign(plate, Enum.NormalId.Back, "⚡", { TextColor3 = rgb(20, 20, 20) })
	-- conduit running into the ground
	Kit.rod(m, Vector3.new(-W / 2 + 0.4, 0.5, -D / 2 - 0.25), Vector3.new(-W / 2 + 0.4, 0.5 + H * 0.7, -D / 2 - 0.25), 0.35, M.metal, rgb(70, 70, 72))
	if rng:NextNumber() < 0.5 then -- graffiti-scratched and dented
		Kit.block(m, CFrame.new(rng:NextNumber(-W / 4, W / 4), 0.5 + H * 0.3, D / 2 + 0.03), Vector3.new(1.2, 0.5, 0.04), M.smooth, rgb(150, 40, 40), false, false)
	end
	return { type = "cabinet" }
end

local function pipes(m: Model, rng: Random): Meta
	if rng:NextNumber() < 0.5 then -- big concrete culvert sections
		local n = rng:NextInteger(1, 3)
		local d = rng:NextNumber(3.5, 5)
		for i = 0, n - 1 do
			local cf = CFrame.new((i - (n - 1) / 2) * (d + 0.2), d / 2, rng:NextNumber(-0.5, 0.5)) * CFrame.Angles(0, math.rad(90), 0)
			Kit.hcyl(m, cf, 5, d, M.concrete, Kit.vary(rgb(124, 120, 112), rng), true)
			Kit.hcyl(m, cf, 5.05, d * 0.78, M.concrete, rgb(30, 30, 30))
		end
		if n >= 2 then
			Kit.hcyl(m, CFrame.new(0, d * 1.35, 0) * CFrame.Angles(0, math.rad(90), 0), 5, d, M.concrete, Kit.vary(rgb(124, 120, 112), rng), true)
			Kit.hcyl(m, CFrame.new(0, d * 1.35, 0) * CFrame.Angles(0, math.rad(90), 0), 5.05, d * 0.78, M.concrete, rgb(30, 30, 30))
		end
	else -- steel pipe bundle on timber chocks
		local c = Kit.vary(Kit.pick(rng, { rgb(90, 70, 56), rgb(70, 72, 76) }), rng)
		local L = rng:NextNumber(10, 14)
		for _, x in { -L / 3, L / 3 } do
			Kit.block(m, CFrame.new(x, 0.25, 0), Vector3.new(0.6, 0.5, 4.6), M.wood, rgb(100, 80, 60), true)
		end
		local d = rng:NextNumber(0.8, 1.2)
		local rows = rng:NextInteger(2, 3)
		for r = 0, rows - 1 do
			for i = 0, 3 - r do
				Kit.hcyl(m, CFrame.new(rng:NextNumber(-0.3, 0.3), 0.5 + d / 2 + r * d * 0.87, (i - (3 - r) / 2) * d), L, d, if rng:NextNumber() < 0.5 then M.rust else M.metal, Kit.vary(c, rng, 0.06), true)
			end
		end
	end
	return { type = "pipes" }
end

local BUILDERS = { dumpster, bin, drums, crates, pallets, sandbags, gasCylinders, barrow, cabinet, pipes }

function Clutter.Build(m: Model, v: number, rng: Random): Meta
	return BUILDERS[(v - 1) // 5 + 1](m, rng)
end

return Clutter
