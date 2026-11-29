--!strict
-- IRONVALE · Hold I · Mines
-- A soot-black mining town in a quarried valley. The cliff to the north holds Adit 7 and the
-- Shaft 3 headframe; ore runs by cart to the tipple and up the conveyor to the smelter, whose
-- three stacks smear orange smoke over everything. Bunkhouses line the road south to the station.
--
-- Local frame (see Shared/Layout): origin = centre of the square, -Z = north (the cliff),
-- +Z = south (station, and beyond it Aurelion). Ground level is y = 0.
--
-- Map (studs):
--            [mountains]
--   winding   headframe   ADIT 7 (z -196)
--   house      (-70,-160)   |rails|      ore bin + conveyor -> SMELTER (150,-88)  stacks (190)
--   (-118)    shift office  |     |
--               (-40,-88)   tipple (z -122)              slag heaps
--   PIT (-150,30)    [ration]  [ SQUARE + STAGE ]  [viewing screen]
--                    watchtower     victors' plinth   pact stone
--                         bunkhouses x10 along the road (z 60-190)
--                         checkpoint (z 212)
--                         station + ring-line track (z 240)

local Build = require(script.Parent.Parent.Build)
local HoldKit = require(script.Parent.Parent.HoldKit)
local Town = require(script.Parent.Parent.Town)
local Arch = require(script.Parent.Parent.Arch)
local Holds = require(game:GetService("ReplicatedStorage").Shared.Holds)

type HoldInfo = Holds.HoldInfo
type At = Build.At

local FRONT = Enum.NormalId.Back
local dim = HoldKit.dim

local Ironvale = {}

local SOOT = Color3.fromRGB(40, 38, 38)
local TIMBER = { Material = Enum.Material.Wood, Color = Color3.fromRGB(78, 60, 44) }

------------------------------------------------------------------------
-- Terrain

local function terrain(origin: CFrame, hold: HoldInfo)
	local pal = Build.palette()
	local at = Build.frame(origin)
	local rng = Random.new(1001)

	HoldKit.Ground(origin, hold, {
		rimRadius = 410,
		rimHeight = 100,
		ground = Enum.Material.Ground,
		patch = Enum.Material.Slate,
		rim = { Enum.Material.Basalt, pal.rock, Enum.Material.Slate },
	})

	-- The quarried cliff: a hard vertical face where the adit is cut, roughened above.
	Build.terrainBlock(at(0, 50, -262), Vector3.new(300, 100, 132), pal.rock)
	for x = -150, 150, 26 do
		local r = rng:NextNumber(34, 56)
		Build.terrainBall(at(x, 92 + rng:NextNumber(0, 26), -236 - rng:NextNumber(0, 50)).Position, r, pal.rock)
	end
	for _, s in { -1, 1 } do
		Build.terrainBall(at(s * 165, 30, -226).Position, 70, pal.rock)
		Build.terrainBall(at(s * 230, 10, -200).Position, 64, pal.groundAlt)
	end
	-- Talus at the cliff foot (kept clear of the portal and the headframe).
	for _, x in { -170, -40, 40, 70, 100, 132 } do
		Build.terrainBall(at(x, -6, -198 + rng:NextNumber(-4, 4)).Position, rng:NextNumber(18, 26), Enum.Material.Slate)
	end
	-- The mountains behind.
	for i = 0, 14 do
		local x = -460 + i * 66
		local r = rng:NextNumber(100, 150)
		Build.terrainBall(at(x, rng:NextNumber(-10, 40), -340 - rng:NextNumber(0, 80)).Position, r, pal.rock)
	end
	-- Carve Adit 7.
	Build.terrainBlock(at(0, 11, -232), Vector3.new(18, 22, 74), Enum.Material.Air)

	-- Slag heaps by the smelter, one still glowing.
	Build.terrainBall(at(126, -14, -28).Position, 26, pal.slag)
	Build.terrainBall(at(206, -18, -16).Position, 32, pal.slag)
	Build.terrainBall(at(118, -10, -150).Position, 20, pal.slag)
	Build.terrainBall(at(140, -3, -44).Position, 9, Enum.Material.CrackedLava)
	Build.terrainBall(at(214, -4, -40).Position, 12, Enum.Material.Slate)

	-- Ore spoil pile at the tipple.
	Build.terrainBall(at(22, -6, -118).Position, 14, Enum.Material.Slate)

	-- Worn paths.
	Build.paint(at(0, 0, -124), Vector3.new(26, 4, 146), pal.path) -- square -> adit
	Build.paint(at(0, 0, 140), Vector3.new(22, 4, 190), pal.path) -- bunkhouse road -> station
	Build.paint(at(88, 0, -88), Vector3.new(100, 4, 34), pal.path) -- smelter yard
	Build.paint(at(-60, 0, -150), Vector3.new(100, 4, 22), Enum.Material.Slate) -- winding yard
	Build.paint(at(-112, 0, 22), Vector3.new(80, 4, 10), pal.path) -- to the Pit
	Build.paint(at(0, 0, 240), Vector3.new(130, 4, 40), Enum.Material.Slate) -- station forecourt
	-- Soot: dark streaks across the town.
	for _ = 1, 18 do
		local x, z = rng:NextNumber(-200, 220), rng:NextNumber(-180, 220)
		if math.abs(x) > 80 or math.abs(z) > 60 then
			Build.paint(at(x, 0, z, rng:NextNumber(0, 180)), Vector3.new(rng:NextNumber(14, 40), 4, rng:NextNumber(6, 14)), Enum.Material.Slate)
		end
	end
end

------------------------------------------------------------------------
-- Mine pieces

local function mineRails(parent: Instance, a: Vector3, b: Vector3)
	local pal = Build.palette()
	local m = Build.model(parent, "MineRails")
	local length = (b - a).Magnitude
	local dir = (b - a).Unit
	local look = CFrame.lookAt((a + b) / 2, (a + b) / 2 + dir)
	for _, x in { -1.5, 1.5 } do
		Build.part(m, look * CFrame.new(x, 0.55, 0), Vector3.new(0.3, 0.3, length), {
			Material = Enum.Material.Metal,
			Color = Color3.fromRGB(110, 100, 92),
		})
	end
	for d = -length / 2 + 1, length / 2 - 1, 2.6 do
		Build.part(m, look * CFrame.new(0, 0.2, d), Vector3.new(4.6, 0.35, 0.9), { swatch = pal.wood, CastShadow = false })
	end
end

local function oreCart(parent: Instance, cf: CFrame, full: boolean)
	local pal = Build.palette()
	local m = Build.model(parent, "OreCart", Enum.ModelStreamingMode.Atomic)
	local at = Build.frame(cf)
	-- Tub with sloped sides
	Build.part(m, at(0, 1.6, 0), Vector3.new(3.2, 0.3, 4.6), { swatch = pal.rust })
	for _, s in { -1, 1 } do
		Build.part(m, at(s * 1.85, 2.8, 0) * CFrame.Angles(0, 0, math.rad(s * 10)), Vector3.new(0.25, 2.4, 5.2), { swatch = pal.rust })
		Build.part(m, at(0, 2.8, s * 2.6) * CFrame.Angles(math.rad(-s * 8), 0, 0), Vector3.new(3.8, 2.4, 0.25), { swatch = pal.rust })
	end
	Build.part(m, at(0, 4.05, 0), Vector3.new(4.3, 0.2, 5.6), { swatch = pal.darkMetal, CastShadow = false, Transparency = 0 }).Transparency = 1
	for _, z in { -1.6, 1.6 } do
		for _, x in { -1.5, 1.5 } do
			Build.cyl(m, at(x, 0.9, z), 0.35, 1.5, { Color = Color3.fromRGB(30, 30, 30), Material = Enum.Material.Metal })
		end
	end
	Build.part(m, at(0, 1.2, 2.9), Vector3.new(0.5, 0.4, 1.2), { swatch = pal.darkMetal })
	if full then
		local rng = Random.new(math.floor(cf.Position.Z * 10))
		for _ = 1, 5 do
			Build.ball(m, at(rng:NextNumber(-0.9, 0.9), 3.3 + rng:NextNumber(0, 0.6), rng:NextNumber(-1.4, 1.4)), rng:NextNumber(1.1, 1.7), {
				Material = Enum.Material.Basalt,
				Color = Color3.fromRGB(60, 50, 46),
				CastShadow = false,
			})
		end
		-- A fleck of ore glinting in the rock.
		Build.ball(m, at(0.3, 3.9, 0.4), 0.5, { Material = Enum.Material.Metal, Color = dim(Color3.fromRGB(176, 96, 48), 1.1), Reflectance = 0.3 })
	end
end

local function portal(parent: Instance, cf: CFrame, hold: HoldInfo)
	local pal = Build.palette()
	local m = Build.model(parent, "Adit7")
	local at = Build.frame(cf)
	local W, H = 18, 22
	-- Concrete headwall set into the cliff
	Build.part(m, at(-(W / 2 + 7), 15, -2), Vector3.new(14, 30, 4), { swatch = pal.concrete })
	Build.part(m, at(W / 2 + 7, 15, -2), Vector3.new(14, 30, 4), { swatch = pal.concrete })
	Build.part(m, at(0, H + 4, -2), Vector3.new(W, 8, 4), { swatch = pal.concrete })
	-- Soot stains streaking down the headwall
	for _, x in { -12, -4, 6, 13 } do
		Build.part(m, at(x, H + 2, 0.05), Vector3.new(1.6, 8, 0.1), { Color = SOOT, Transparency = 0.3, CanCollide = false, CastShadow = false })
	end
	-- Timber frame
	for _, s in { -1, 1 } do
		Build.part(m, at(s * (W / 2 - 1), H / 2, 0.6), Vector3.new(1.8, H, 1.8), TIMBER)
		Build.strut(m, at(s * (W / 2 - 1), H - 5, 0.6).Position, at(s * (W / 2 - 5), H - 0.9, 0.6).Position, 1, TIMBER)
	end
	Build.part(m, at(0, H, 0.6), Vector3.new(W + 2, 2, 2), TIMBER)
	-- Hazard band
	for i = 0, 9 do
		Build.part(m, at(-W / 2 + (i + 0.5) * W / 10, H + 1.6, 1.7) * CFrame.Angles(0, 0, math.rad(35)), Vector3.new(1.3, 0.9, 0.1), {
			Color = if i % 2 == 0 then Color3.fromRGB(150, 122, 40) else Color3.fromRGB(26, 26, 26),
			CanCollide = false,
			CastShadow = false,
		})
	end
	local sign = Build.part(m, at(0, H + 5, 0.1), Vector3.new(16, 3.6, 0.2), { Color = Color3.fromRGB(24, 22, 22) })
	Build.sign(sign, FRONT, "IRONVALE DEEP WORKS · ADIT 7", { TextColor3 = dim(hold.accent, 1.3) })
	local quota = Build.part(m, at(W / 2 + 7, 9, 0.1), Vector3.new(8, 6, 0.2), {
		Color = Color3.fromRGB(30, 30, 28),
		tags = { "QuotaBoard" },
		attrs = { Hold = hold.id },
	})
	Build.sign(quota, FRONT, "TODAY'S QUOTA\n0 / 4,000 t\nNO SHIFT, NO RATION", {
		Name = "Text",
		Font = Enum.Font.Code,
		TextColor3 = Color3.fromRGB(230, 170, 90),
	})
	HoldKit.Poster(m, at(-(W / 2 + 7), 10, 0.1), "WORK IS WORSHIP", "Aurelion sees every shift.", 5, 7)
	-- Caged lamps on the posts
	for _, s in { -1, 1 } do
		local lamp = Build.part(m, at(s * (W / 2 - 1), H - 3, 2), Vector3.new(1, 1.4, 1), {
			Material = Enum.Material.Neon,
			Color = pal.lamp,
			CanCollide = false,
			CastShadow = false,
		})
		Build.part(m, lamp.CFrame, Vector3.new(1.3, 1.7, 1.3), { swatch = pal.darkMetal, Transparency = 0.6, CanCollide = false, CastShadow = false })
		Build.light(lamp, "PointLight", { Range = 18, Brightness = 1.4, Color = pal.lamp, tags = if s < 0 then { "Flicker" } else nil })
	end
	-- Iron gates, swung open
	for _, s in { -1, 1 } do
		local hinge = at(s * (W / 2 - 1.8), 0, 1.6, s * -70)
		for i = 0, 5 do
			Build.part(m, hinge * CFrame.new(-s * (0.6 + i * 1.3), 4.5, 0), Vector3.new(0.2, 9, 0.2), { swatch = pal.darkMetal, CastShadow = false })
		end
		Build.part(m, hinge * CFrame.new(-s * 3.8, 8.6, 0), Vector3.new(7.6, 0.3, 0.2), { swatch = pal.darkMetal, CastShadow = false })
		Build.part(m, hinge * CFrame.new(-s * 3.8, 1, 0), Vector3.new(7.6, 0.3, 0.2), { swatch = pal.darkMetal, CastShadow = false })
	end
	-- Timber sets lining the tunnel, with a few hanging bulbs
	for i = 0, 7 do
		local z = -4 - i * 8
		for _, s in { -1, 1 } do
			Build.part(m, at(s * (W / 2 - 1.2), (H - 3) / 2, z), Vector3.new(1.4, H - 3, 1.4), TIMBER)
		end
		Build.part(m, at(0, H - 2.3, z), Vector3.new(W - 0.6, 1.4, 1.6), TIMBER)
		Build.part(m, at(0, H - 1.2, z - 4), Vector3.new(W - 2, 0.3, 8), { swatch = pal.planks, CastShadow = false })
		if i % 3 == 1 then
			Build.strut(m, at(0, H - 3, z - 3).Position, at(0, H - 6, z - 3).Position, 0.06, { Color = SOOT, CastShadow = false })
			local bulb = Build.ball(m, at(0, H - 6.3, z - 3), 0.6, { Material = Enum.Material.Neon, Color = pal.lamp, CanCollide = false })
			Build.light(bulb, "PointLight", { Range = 16, Brightness = 1.1, Color = pal.lamp, tags = { "Flicker" } })
		end
	end
	-- Rockfall sealing the far end (the deep works are for jobs later)
	local rng = Random.new(77)
	for _ = 1, 10 do
		Build.ball(m, at(rng:NextNumber(-7, 7), rng:NextNumber(1, 9), -66 + rng:NextNumber(-3, 3)), rng:NextNumber(4, 7), {
			Material = Enum.Material.Basalt,
			Color = Color3.fromRGB(56, 52, 50),
		})
	end
	Build.part(m, at(0, H / 2, -70), Vector3.new(W, H, 1), { Color = Color3.fromRGB(8, 8, 8) })
	return m
end

local function sheaveWheel(parent: Instance, center: CFrame, diameter: number, speed: number): Model
	local pal = Build.palette()
	local m = Build.model(parent, "SheaveWheel", Enum.ModelStreamingMode.Atomic)
	-- Axis along local Z.
	local axisCf = center * CFrame.Angles(0, math.rad(90), 0)
	Build.cyl(m, axisCf, 0.5, diameter, { Material = Enum.Material.Metal, Color = Color3.fromRGB(60, 58, 58), Transparency = 0 })
	Build.cyl(m, axisCf, 0.9, diameter * 0.86, { Material = Enum.Material.Metal, Color = Color3.fromRGB(36, 34, 34) })
	Build.cyl(m, axisCf, 1.4, 1.6, { swatch = pal.metal })
	for i = 0, 3 do
		Build.part(m, center * CFrame.Angles(0, 0, math.rad(i * 45)), Vector3.new(0.5, diameter * 0.84, 0.5), {
			Material = Enum.Material.Metal,
			Color = Color3.fromRGB(90, 88, 86),
			CastShadow = false,
		})
	end
	m.PrimaryPart = m:FindFirstChildWhichIsA("BasePart")
	m:SetAttribute("SpinAxis", "X") -- pivot is the rim cylinder, whose axis is its local X
	m:SetAttribute("SpinSpeed", speed)
	Build.tag(m, "Spinner")
	return m
end

local function headframe(parent: Instance, cf: CFrame, hold: HoldInfo)
	local pal = Build.palette()
	local m = Build.model(parent, "Headframe")
	local at = Build.frame(cf)
	local H, HW = 60, 6
	local steel = { Material = Enum.Material.Metal, Color = Color3.fromRGB(70, 62, 58) }
	local brace = { Material = Enum.Material.Metal, Color = Color3.fromRGB(70, 62, 58), CastShadow = false }

	-- Shaft collar
	Build.part(m, at(0, 0.5, 0), Vector3.new(18, 1, 18), { swatch = pal.concrete })
	Build.part(m, at(5, 1.02, 0), Vector3.new(5.4, 0.06, 5.4), { Color = Color3.fromRGB(6, 6, 6), CanCollide = false })
	-- Tower legs + bracing
	local corners = { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } }
	for _, c in corners do
		Build.part(m, at(c[1] * HW, H / 2 + 1, c[2] * HW), Vector3.new(1.2, H, 1.2), steel)
		Build.part(m, at(c[1] * HW, 1.5, c[2] * HW), Vector3.new(2.4, 1, 2.4), { swatch = pal.concrete })
	end
	for level = 0, 4 do
		local y0, y1 = 1 + level * 12, 1 + (level + 1) * 12
		for i = 1, 4 do
			local a, b = corners[i], corners[i % 4 + 1]
			local pa0 = at(a[1] * HW, y0, a[2] * HW).Position
			local pb1 = at(b[1] * HW, y1, b[2] * HW).Position
			local pb0 = at(b[1] * HW, y0, b[2] * HW).Position
			local pa1 = at(a[1] * HW, y1, a[2] * HW).Position
			Build.strut(m, pa0, pb1, 0.35, brace)
			Build.strut(m, pb0, pa1, 0.35, brace)
			Build.strut(m, pa1, pb1, 0.5, brace)
		end
	end
	-- Back legs leaning towards the winding house (-X)
	for _, z in { -HW, HW } do
		Build.strut(m, at(-HW, H - 2, z).Position, at(-34, 0, z).Position, 1.2, steel)
		Build.part(m, at(-34, 1, z), Vector3.new(3, 2, 3), { swatch = pal.concrete })
		Build.strut(m, at(-HW, H * 0.55, z).Position, at(-20, 0, z).Position, 0.5, brace)
	end
	Build.strut(m, at(-34, 0.5, -HW).Position, at(-34, 0.5, HW).Position, 0.6, steel)
	-- Top deck and the sheave wheels
	Build.part(m, at(0, H + 1.4, 0), Vector3.new(HW * 2 + 3, 0.6, HW * 2 + 3), { swatch = pal.plate })
	for _, s in { -1, 1 } do
		Build.part(m, at(0, H + 2.6, s * (HW + 1.3)), Vector3.new(HW * 2 + 3, 0.2, 0.2), brace)
	end
	local wheelY = H + 8
	for _, z in { -2.4, 2.4 } do
		sheaveWheel(m, at(-2, wheelY, z), 13, if z < 0 then 0.6 else -0.6)
		Build.part(m, at(-2, H + 4.3, z), Vector3.new(1.4, 6, 1.4), steel)
	end
	-- Ropes: down the shaft to the cage, and back to the winding drum.
	for _, z in { -2.4, 2.4 } do
		Build.strut(m, at(4.5, wheelY, z).Position, at(4.5, 9, z).Position, 0.18, { Color = SOOT, CastShadow = false, CanCollide = false })
		Build.strut(m, at(-7, wheelY + 3.6, z).Position, at(-51, 9, z).Position, 0.18, { Color = SOOT, CastShadow = false, CanCollide = false })
	end
	-- Cage
	Build.part(m, at(5, 4.5, 0), Vector3.new(4.2, 7, 4.2), { swatch = pal.darkMetal, Transparency = 0.45 })
	Build.part(m, at(5, 8.2, 0), Vector3.new(4.6, 0.4, 4.6), { swatch = pal.darkMetal })
	-- Red aviation light + the Hold's accent lamp
	local beacon = Build.ball(m, at(0, H + 3.4, HW + 1), 0.8, {
		Material = Enum.Material.Neon,
		Color = Color3.fromRGB(200, 40, 30),
		CanCollide = false,
		tags = { "Blinker" },
	})
	Build.light(beacon, "PointLight", { Range = 14, Brightness = 1.4, Color = Color3.fromRGB(255, 50, 30) })
	local plate = Build.part(m, at(0, 16, HW + 0.7), Vector3.new(8, 2.6, 0.2), { Color = Color3.fromRGB(26, 24, 22) })
	Build.sign(plate, FRONT, "SHAFT 3", { TextColor3 = dim(hold.accent, 1.3) })
	-- Floodlight down the shaft
	local flood = Build.part(m, at(HW, 20, HW), Vector3.new(1.4, 1, 1.4), { Material = Enum.Material.Neon, Color = pal.lamp, CanCollide = false })
	Build.light(flood, "SpotLight", { Face = Enum.NormalId.Bottom, Range = 30, Angle = 70, Brightness = 1.6, Color = pal.lamp })
end

local function windingHouse(parent: Instance, cf: CFrame)
	local pal = Build.palette()
	local m = Build.model(parent, "WindingHouse")
	local at = Build.frame(cf)
	local W, D, H = 22, 28, 16
	Build.part(m, at(0, 0.5, 0), Vector3.new(W + 2, 1, D + 2), { swatch = pal.concrete })
	Build.part(m, at(-W / 2, H / 2 + 1, 0), Vector3.new(1, H, D), { swatch = pal.brick })
	Build.part(m, at(0, H / 2 + 1, -D / 2), Vector3.new(W, H, 1), { swatch = pal.brick })
	Build.part(m, at(0, H / 2 + 1, D / 2), Vector3.new(W, H, 1), { swatch = pal.brick })
	-- Front (+X side in local = towards headframe) has tall windows and the rope slots.
	-- Here the front is +Z of cf; caller rotates it to face the headframe.
	Build.part(m, at(W / 2, 3, 0), Vector3.new(1, 4, D), { swatch = pal.brick })
	Build.part(m, at(W / 2, 14, 0), Vector3.new(1, 6, D), { swatch = pal.brick })
	for _, z in { -10, -3.5, 3.5, 10 } do
		Build.part(m, at(W / 2, 8, z), Vector3.new(1, 6, 2.4), { swatch = pal.brick })
	end
	for _, z in { -6.75, 0, 6.75 } do
		Build.part(m, at(W / 2, 8, z), Vector3.new(0.3, 6, 4.2), {
			Material = Enum.Material.Neon,
			Color = dim(pal.window, 0.45),
			Transparency = 0.2,
			CanCollide = false,
			CastShadow = false,
		})
	end
	-- Roof
	local roofY = H + 1 + 2.5
	Build.wedge(m, at(-W / 4 - 0.3, roofY, 0, 90), Vector3.new(D + 1.6, 5, W / 2 + 0.6), { swatch = pal.darkMetal })
	Build.wedge(m, at(W / 4 + 0.3, roofY, 0, -90), Vector3.new(D + 1.6, 5, W / 2 + 0.6), { swatch = pal.darkMetal })
	-- Winding drum visible through the windows
	Build.cyl(m, at(2, 7, 0, 90), 18, 7, { Material = Enum.Material.Metal, Color = Color3.fromRGB(64, 58, 54) })
	local inside = Build.part(m, at(0, 13, 0), Vector3.new(1, 1, 1), { Transparency = 1, CanCollide = false })
	Build.light(inside, "PointLight", { Range = 22, Brightness = 1, Color = pal.window })
	-- Chimney
	local chimney = Build.part(m, at(-6, H + 8, -10), Vector3.new(3, 12, 3), { swatch = pal.brick })
	local top = Instance.new("Attachment")
	top.Position = Vector3.new(0, 6, 0)
	top.Parent = chimney
	Build.smoke(top, { Rate = 2 })
	local sign = Build.part(m, at(W / 2 + 0.6, 12.2, 0), Vector3.new(0.2, 1.6, 12), { Color = Color3.fromRGB(26, 24, 22) })
	Build.sign(sign, Enum.NormalId.Right, "WINDING HOUSE", { TextColor3 = Color3.fromRGB(200, 186, 160) })
	HoldKit.Poster(m, at(0, 8, D / 2 + 0.55), "REPORT IDLERS", "Idleness starves the Hold.")
end

local function shiftOffice(parent: Instance, cf: CFrame, hold: HoldInfo)
	local pal = Build.palette()
	local m = Build.model(parent, "ShiftOffice")
	local at = Build.frame(cf)
	local W, D, H = 18, 12, 10
	Build.part(m, at(0, 0.5, 0), Vector3.new(W + 2, 1, D + 4), { swatch = pal.concrete })
	Build.part(m, at(0, H / 2 + 1, -D / 2), Vector3.new(W, H, 1), { swatch = pal.brick })
	Build.part(m, at(-W / 2, H / 2 + 1, 0), Vector3.new(1, H, D), { swatch = pal.brick })
	Build.part(m, at(W / 2, H / 2 + 1, 0), Vector3.new(1, H, D), { swatch = pal.brick })
	Build.part(m, at(-6, H / 2 + 1, D / 2), Vector3.new(6, H, 1), { swatch = pal.brick })
	Build.part(m, at(6, H / 2 + 1, D / 2), Vector3.new(6, H, 1), { swatch = pal.brick })
	Build.part(m, at(0, H - 0.5, D / 2), Vector3.new(6, 3, 1), { swatch = pal.brick })
	Build.part(m, at(0, 4, D / 2), Vector3.new(4, 6, 0.3), { swatch = pal.wood })
	for _, x in { -6, 6 } do
		Build.part(m, at(x, 6, D / 2 + 0.1), Vector3.new(3.4, 2.6, 0.4), {
			Material = Enum.Material.Neon,
			Color = dim(pal.window, 0.5),
			CanCollide = false,
			CastShadow = false,
		})
	end
	Build.part(m, at(0, H + 1.4, 0), Vector3.new(W + 2, 0.8, D + 2), { swatch = pal.rust })
	local sign = Build.part(m, at(0, H + 0.3, D / 2 + 0.6), Vector3.new(12, 1.6, 0.2), { Color = Color3.fromRGB(30, 28, 26) })
	Build.sign(sign, FRONT, "SHIFT OFFICE · FOREMAN", { TextColor3 = dim(hold.accent, 1.3) })
	-- Job board (the mining job starts here in build step 7)
	local board = Build.part(m, at(7, 3.6, D / 2 + 2.6), Vector3.new(5, 4, 0.3), {
		Material = Enum.Material.Wood,
		Color = Color3.fromRGB(70, 56, 44),
		tags = { "JobBoard" },
		attrs = { Hold = hold.id, Job = "Mining" },
	})
	Build.sign(board, FRONT, "SHIFT BOARD\nMINERS WANTED\nSHAFT 3 · ADIT 7", {
		Font = Enum.Font.SpecialElite,
		TextColor3 = Color3.fromRGB(226, 216, 190),
	})
	for _, x in { -2.2, 2.2 } do
		Build.part(m, at(7 + x, 1.8, D / 2 + 2.6), Vector3.new(0.4, 3.6, 0.4), { swatch = pal.wood })
	end
	local lamp = Build.part(m, at(0, 8, D / 2 + 0.7), Vector3.new(0.8, 0.5, 0.6), { Material = Enum.Material.Neon, Color = pal.lamp, CanCollide = false })
	Build.light(lamp, "PointLight", { Range = 12, Brightness = 1, Color = pal.lamp })
	-- Pickaxe rack
	for i = 0, 3 do
		local base = at(-7 + i * 1.1, 0, D / 2 + 1.8)
		Build.strut(m, (base * CFrame.new(0, 0.2, 0)).Position, (base * CFrame.new(0.2, 3.4, -0.3)).Position, 0.18, TIMBER)
		Build.part(m, base * CFrame.new(0.2, 3.4, -0.3) * CFrame.Angles(0, 0, math.rad(-8)), Vector3.new(0.2, 0.25, 1.8), { swatch = pal.darkMetal, CastShadow = false })
	end
end

local function tippleAndConveyor(parent: Instance, at: At, smelterIntake: Vector3)
	local pal = Build.palette()
	local m = Build.model(parent, "Tipple")
	-- Timber trestle over the rail end
	local cx, cz = 0, -124
	for _, c in { { -5, -4 }, { 5, -4 }, { -5, 4 }, { 5, 4 } } do
		Build.part(m, at(cx + c[1], 8, cz + c[2]), Vector3.new(1.4, 16, 1.4), TIMBER)
	end
	for _, z in { -4, 4 } do
		Build.strut(m, at(cx - 5, 1, cz + z).Position, at(cx + 5, 13, cz + z).Position, 0.7, TIMBER)
	end
	-- Ore bin + hopper
	Build.part(m, at(cx, 19, cz), Vector3.new(12, 6, 10), { swatch = pal.rust })
	Build.wedge(m, at(cx, 14.5, cz - 2.5), Vector3.new(12, 3, 5), { swatch = pal.rust })
	Build.wedge(m, at(cx, 14.5, cz + 2.5, 180), Vector3.new(12, 3, 5), { swatch = pal.rust })
	Build.part(m, at(cx, 12.4, cz), Vector3.new(3, 1.6, 3), { swatch = pal.darkMetal })
	-- Ore heaped in the bin
	local rng = Random.new(5)
	for _ = 1, 6 do
		Build.ball(m, at(cx + rng:NextNumber(-4, 4), 22 + rng:NextNumber(0, 0.8), cz + rng:NextNumber(-3, 3)), rng:NextNumber(2, 3), {
			Material = Enum.Material.Basalt,
			Color = Color3.fromRGB(58, 50, 46),
			CastShadow = false,
		})
	end
	-- Enclosed conveyor gallery up to the smelter, on steel trestles
	local AP = Arch.Palette
	local a = at(cx + 6, 21, cz).Position
	local b = smelterIntake
	local length = (b - a).Magnitude
	local look = CFrame.lookAt((a + b) / 2, b)
	Build.part(m, look * CFrame.new(0, 2, 0), Vector3.new(5, 4.4, length), AP.rust)
	Build.part(m, look * CFrame.new(0, 4.35, 0), Vector3.new(5.8, 0.4, length + 0.6), AP.metal)
	Build.part(m, look * CFrame.new(0, -0.35, 0), Vector3.new(5.6, 0.5, length), AP.metal)
	-- Grimy windows along both sides, a few lit by work lamps
	local n = math.floor(length / 6)
	for i = 0, n - 1 do
		local d = -length / 2 + 3 + i * 6
		for _, sx in { -1, 1 } do
			Build.part(m, look * CFrame.new(sx * 2.53, 2.6, d), Vector3.new(0.1, 1.2, 3.2), {
				Material = if i % 4 == 1 then Enum.Material.Neon else Enum.Material.Glass,
				Color = if i % 4 == 1 then Color3.fromRGB(110, 76, 44) else Color3.fromRGB(30, 30, 32),
				CastShadow = false,
			})
		end
		Build.part(m, look * CFrame.new(0, 2, d + 3), Vector3.new(5.3, 4.6, 0.4), { Material = AP.metal.Material, Color = AP.metal.Color, CastShadow = false })
	end
	-- Trestles every ~22 studs
	local groundY = at(0, 0, 0).Position.Y
	for d = -length / 2 + 14, length / 2 - 10, 22 do
		local p = (look * CFrame.new(0, -0.6, d)).Position
		local h = p.Y - groundY
		local base = CFrame.new(p.X, groundY, p.Z) * (look - look.Position)
		for _, sx in { -2.4, 2.4 } do
			Build.part(m, base * CFrame.new(sx, h / 2, 0) * CFrame.Angles(0, 0, 0), Vector3.new(0.8, h, 0.8), AP.metal)
			Build.part(m, base * CFrame.new(sx, 0.6, 0), Vector3.new(1.8, 1.2, 1.8), AP.concreteDark)
		end
		for k = 0, math.floor(h / 6) - 1 do
			local y0, y1 = 1.5 + k * 6, 1.5 + (k + 1) * 6
			if y1 < h then
				Build.strut(m, (base * CFrame.new(-2.4, y0, 0)).Position, (base * CFrame.new(2.4, y1, 0)).Position, 0.25, { Material = AP.metal.Material, Color = AP.metal.Color, CastShadow = false })
			end
		end
	end
end

local function smokestack(parent: Instance, base: CFrame, height: number, seed: number)
	local pal = Build.palette()
	local m = Build.model(parent, "Smokestack")
	local rng = Random.new(seed)
	local brickStack = { Material = Enum.Material.Brick, Color = Color3.fromRGB(86, 58, 50) }
	Build.part(m, base * CFrame.new(0, 2, 0), Vector3.new(15, 4, 15), { swatch = pal.concrete })
	local segs = 4
	for i = 0, segs - 1 do
		local h = height / segs
		local d = 11 - i * 0.8
		Build.vcyl(m, base * CFrame.new(0, 4 + h * (i + 0.5), 0), h + 0.05, d, brickStack)
		Build.vcyl(m, base * CFrame.new(0, 4 + h * (i + 1), 0), 0.8, d + 0.5, { swatch = pal.darkMetal, CastShadow = false })
	end
	local topY = 4 + height
	local lip = Build.vcyl(m, base * CFrame.new(0, topY + 0.6, 0), 1.2, 9.6, { Color = SOOT, Material = Enum.Material.Slate })
	-- Black soot rim + rising smoke tinted by the furnace
	local top = Instance.new("Attachment")
	top.Position = Vector3.new(0.6, 0, 0)
	top.Parent = lip
	local smoke = Build.smoke(top, {
		Rate = 3.5,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 8), NumberSequenceKeypoint.new(1, 46) }),
		Lifetime = NumberRange.new(14, 20),
		Speed = NumberRange.new(9, 13),
		EmissionDirection = Enum.NormalId.Right,
		Acceleration = Vector3.new(3, 0.6, 1.2),
	})
	smoke.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(150, 90, 60)),
		ColorSequenceKeypoint.new(0.3, Color3.fromRGB(80, 72, 68)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(110, 104, 100)),
	})
	local beacon = Build.ball(m, base * CFrame.new(5.2, topY - 2, 0), 0.9, {
		Material = Enum.Material.Neon,
		Color = Color3.fromRGB(200, 40, 30),
		CanCollide = false,
		tags = { "Blinker" },
		attrs = { BlinkOffset = rng:NextNumber() },
	})
	Build.light(beacon, "PointLight", { Range = 20, Brightness = 1.5, Color = Color3.fromRGB(255, 50, 30) })
	-- Service ladder
	Build.truss(m, base * CFrame.new(-5.8, 4 + height * 0.5, 0), height * 0.95, { swatch = pal.darkMetal })
end

local function smelter(parent: Instance, cf: CFrame, hold: HoldInfo): Vector3
	local pal = Build.palette()
	local m = Build.model(parent, "Smelter")
	local at = Build.frame(cf)
	local L, D, H = 60, 34, 24 -- L along local X, front (+Z) faces the mine yard
	local AP = Arch.Palette
	local LOW = 10 -- brick lower walls, corrugated above
	Build.part(m, at(0, 0.6, 0), Vector3.new(L + 2, 1.2, D + 2), AP.concreteDark)
	-- Lower brick walls (front has the furnace bay, 20 wide)
	Build.part(m, at(0, 1.2 + LOW / 2, -D / 2), Vector3.new(L, LOW, 1), AP.brick)
	Build.part(m, at(-L / 2, 1.2 + LOW / 2, 0), Vector3.new(1, LOW, D), AP.brick)
	Build.part(m, at(L / 2, 1.2 + LOW / 2, 0), Vector3.new(1, LOW, D), AP.brick)
	Build.part(m, at(-20, 1.2 + LOW / 2, D / 2), Vector3.new(20, LOW, 1), AP.brick)
	Build.part(m, at(20, 1.2 + LOW / 2, D / 2), Vector3.new(20, LOW, 1), AP.brick)
	-- Upper corrugated walls
	local up = H - LOW
	local wallY = 1.2 + LOW + up / 2
	Build.part(m, at(0, wallY, -D / 2), Vector3.new(L, up, 1), AP.rust)
	Build.part(m, at(-L / 2, wallY, 0), Vector3.new(1, up, D), AP.rust)
	Build.part(m, at(L / 2, wallY, 0), Vector3.new(1, up, D), AP.rust)
	Build.part(m, at(-20, wallY, D / 2), Vector3.new(20, up, 1), AP.rust)
	Build.part(m, at(20, wallY, D / 2), Vector3.new(20, up, 1), AP.rust)
	Build.part(m, at(0, 1.2 + LOW + 4 + (up - 4) / 2, D / 2), Vector3.new(20, up - 4, 1), AP.rust)
	for x = -L / 2 + 1.25, L / 2 - 1.25, 1.25 do
		Build.part(m, at(x, wallY, D / 2 + 0.55), Vector3.new(0.3, up, 0.15), { Material = AP.rust.Material, Color = AP.rust.Color, CastShadow = false })
	end
	-- Concrete frame: pilasters and a ring beam where brick meets iron
	for x = -L / 2, L / 2, 10 do
		Build.part(m, at(x, 1.2 + H / 2, D / 2 + 0.4), Vector3.new(1.4, H, 1), AP.concrete)
		Build.part(m, at(x, 1.2 + H / 2, -D / 2 - 0.4), Vector3.new(1.4, H, 1), AP.concrete)
	end
	for z = -D / 2, D / 2, D / 3 do
		for _, sx in { -1, 1 } do
			Build.part(m, at(sx * (L / 2 + 0.4), 1.2 + H / 2, z), Vector3.new(1, H, 1.4), AP.concrete)
		end
	end
	Build.part(m, at(0, 1.2 + LOW, 0), Vector3.new(L + 1.2, 0.8, D + 1.2), AP.concrete)
	Build.part(m, at(0, 1.2 + H + 0.4, 0), Vector3.new(L + 1.4, 0.8, D + 1.4), AP.concrete)
	-- Clerestory: a band of high windows glowing with furnace light
	local glow = { Material = Enum.Material.Neon, Color = dim(pal.fireGlow, 0.32), CastShadow = false, CanCollide = false }
	for x = -L / 2 + 5, L / 2 - 5, 10 do
		if math.abs(x) > 10 then
			Build.part(m, at(x, 1.2 + LOW + 6, D / 2 + 0.55), Vector3.new(7, 3, 0.1), glow)
		end
		Build.part(m, at(x, 1.2 + LOW + 6, -D / 2 - 0.55), Vector3.new(7, 3, 0.1), glow)
	end
	for z = -D / 2 + D / 6, D / 2, D / 3 do
		for _, sx in { -1, 1 } do
			Build.part(m, at(sx * (L / 2 + 0.55), 1.2 + LOW + 6, z), Vector3.new(0.1, 3, D / 3 - 3), glow)
		end
	end
	-- Furnace bay frame
	for _, sx in { -1, 1 } do
		Build.part(m, at(sx * 10.4, 1.2 + 9, D / 2 + 0.6), Vector3.new(1.6, 18, 1.4), AP.concreteDark)
	end
	Build.part(m, at(0, 1.2 + 18.4, D / 2 + 0.6), Vector3.new(22.4, 1.6, 1.4), AP.concreteDark)
	-- Roof: sawtooth bays with glazed north lights, plus a ridge monitor venting heat
	for i = 0, 3 do
		local x = -L / 2 + L / 8 + i * L / 4
		Build.wedge(m, at(x, H + 1.2 + 3.8, 0, 90), Vector3.new(D + 1, 6, L / 4), AP.roof)
		Build.part(m, at(x + L / 8 - 0.2, H + 1.2 + 3.8, 0), Vector3.new(0.3, 5.6, D), {
			Material = Enum.Material.Neon,
			Color = dim(pal.fireGlow, 0.28),
			Transparency = 0.3,
			CanCollide = false,
			CastShadow = false,
		})
	end
	-- Furnace inside the bay
	local mouth = Build.part(m, at(0, 6, -D / 2 + 6), Vector3.new(10, 8, 0.6), {
		Material = Enum.Material.Neon,
		Color = pal.fireGlow,
		CanCollide = false,
	})
	Build.part(m, at(0, 10, -D / 2 + 4), Vector3.new(18, 18, 6), { Color = Color3.fromRGB(44, 38, 36), Material = Enum.Material.Brick })
	Build.wedge(m, at(0, 21, -D / 2 + 4), Vector3.new(18, 4, 6), { Color = Color3.fromRGB(44, 38, 36), Material = Enum.Material.Brick })
	local fire = Instance.new("Fire")
	fire.Size = 8
	fire.Heat = 10
	fire.Color = Color3.fromRGB(255, 130, 40)
	fire.SecondaryColor = Color3.fromRGB(160, 40, 10)
	fire.Parent = mouth
	Build.light(mouth, "PointLight", { Range = 42, Brightness = 2.4, Color = pal.fireGlow, Shadows = true, tags = { "Flicker", "FireLight" } })
	Build.embers(mouth, { Rate = 14, Speed = NumberRange.new(6, 12), EmissionDirection = Enum.NormalId.Back })
	-- Molten channel running out of the bay
	Build.part(m, at(0, 1.05, 4), Vector3.new(2, 0.2, D - 2), {
		Material = Enum.Material.Neon,
		Color = dim(pal.fireGlow, 0.9),
		CanCollide = false,
		CastShadow = false,
	})
	for _, s in { -1, 1 } do
		Build.part(m, at(s * 1.4, 1.3, 4), Vector3.new(0.8, 0.6, D - 2), { swatch = pal.darkMetal })
	end
	-- Ingot moulds
	for i = 0, 5 do
		local hot = i < 2
		Build.part(m, at(-8 + i * 3.2, 1.4, D / 2 + 5), Vector3.new(2.4, 0.8, 4), {
			Material = if hot then Enum.Material.Neon else Enum.Material.Metal,
			Color = if hot then dim(pal.fireGlow, 0.8) else Color3.fromRGB(70, 66, 64),
		})
	end
	local sign = Build.part(m, at(0, H - 1.6, D / 2 + 0.7), Vector3.new(18, 3, 0.2), { Color = Color3.fromRGB(26, 24, 22) })
	Build.sign(sign, FRONT, "SMELTER No.1", { TextColor3 = dim(hold.accent, 1.3) })
	HoldKit.Poster(m, at(-20, 9, D / 2 + 0.7), "THE CALLING HONOURS US", "Be proud when you are chosen.", 6, 8)
	HoldKit.Poster(m, at(20, 9, D / 2 + 0.7), "AURELION PROVIDES", "Give thanks at every ration.", 6, 8)
	-- Flue pipes to the stacks behind (local -Z)
	for _, x in { -20, 0, 20 } do
		Build.cyl(m, at(x, 18, -D / 2 - 7, 90), 14, 3, { swatch = pal.rust })
	end
	for i, x in { -24, 0, 24 } do
		smokestack(m, at(x, 0, -D / 2 - 18), ({ 112, 128, 100 })[i], 300 + i)
	end
	-- The conveyor arrives through the roof on the yard-facing side
	return at(L / 2 - 6, H + 2, 6).Position
end

------------------------------------------------------------------------
-- Town details

local function waterPump(parent: Instance, cf: CFrame)
	local pal = Build.palette()
	local m = Build.model(parent, "WaterPump", Enum.ModelStreamingMode.Atomic)
	local at = Build.frame(cf)
	Build.part(m, at(0, 0.4, 0), Vector3.new(4, 0.8, 4), { swatch = pal.concrete })
	Build.vcyl(m, at(0, 2.6, 0), 3.6, 0.8, { swatch = pal.darkMetal })
	Build.strut(m, at(0, 4.4, 0).Position, at(0, 3.6, 2.6).Position, 0.3, { swatch = pal.darkMetal })
	Build.strut(m, at(0, 4.2, 0).Position, at(1.8, 5.0, -0.4).Position, 0.2, { swatch = pal.darkMetal })
	Build.part(m, at(0, 1, 4.2), Vector3.new(6, 1.6, 2.6), { swatch = pal.concrete })
	Build.part(m, at(0, 1.6, 4.2), Vector3.new(5.2, 0.2, 1.8), {
		Material = Enum.Material.Glass,
		Color = Color3.fromRGB(46, 52, 52),
		Transparency = 0.2,
		Reflectance = 0.2,
		CanCollide = false,
	})
end

local function timberStack(parent: Instance, cf: CFrame, seed: number)
	local m = Build.model(parent, "TimberStack", Enum.ModelStreamingMode.Atomic)
	local at = Build.frame(cf)
	local rng = Random.new(seed)
	for row = 0, 2 do
		for i = 0, 3 - row do
			Build.cyl(m, at(0, 0.7 + row * 1.25, (i - (3 - row) / 2) * 1.4), 10 + rng:NextNumber(-0.6, 0.6), 1.3, TIMBER)
		end
	end
	for _, x in { -3.5, 3.5 } do
		Build.part(m, at(x, 0.2, 0), Vector3.new(1, 0.4, 7), TIMBER)
	end
end

local function ashfall(parent: Instance, cf: CFrame)
	local emitterPart = Build.part(parent, cf, Vector3.new(300, 1, 300), {
		Name = "Ashfall",
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CastShadow = false,
	})
	local e = Instance.new("ParticleEmitter")
	e.Texture = Build.Textures.Smoke
	e.Color = ColorSequence.new(Color3.fromRGB(70, 66, 62))
	e.Size = NumberSequence.new(0.18)
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.3), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(10, 14)
	e.Rate = 28
	e.Speed = NumberRange.new(2, 4)
	e.EmissionDirection = Enum.NormalId.Bottom
	e.Acceleration = Vector3.new(1.2, -0.4, 0.6)
	e.SpreadAngle = Vector2.new(20, 20)
	e.RotSpeed = NumberRange.new(-60, 60)
	e.Parent = emitterPart
end

-- Wooden power poles with sagging wires, following a list of points.
local function powerLine(parent: Instance, at: At, points: { Vector2 })
	local m = Build.model(parent, "PowerLine")
	local tops: { { Vector3 } } = {}
	for i, pt in points do
		local nextPt = points[math.min(i + 1, #points)]
		local prevPt = points[math.max(i - 1, 1)]
		local dir = Vector3.new(nextPt.X - prevPt.X, 0, nextPt.Y - prevPt.Y)
		local yaw = if dir.Magnitude > 0 then math.deg(math.atan2(dir.X, dir.Z)) else 0
		local base = at(pt.X, 0, pt.Y, yaw)
		Build.vcyl(m, base * CFrame.new(0, 11, 0), 22, 0.9, TIMBER)
		Build.part(m, base * CFrame.new(0, 20.5, 0), Vector3.new(7, 0.6, 0.6), TIMBER)
		local wires = {}
		for _, x in { -3, 0, 3 } do
			local ins = base * CFrame.new(x, if x == 0 then 21.6 else 21.1, 0)
			Build.vcyl(m, ins, 0.7, 0.4, { Material = Enum.Material.Glass, Color = Color3.fromRGB(110, 130, 120), CastShadow = false })
			table.insert(wires, (ins * CFrame.new(0, 0.4, 0)).Position)
		end
		tops[i] = wires
	end
	local wire = { Color = Color3.fromRGB(26, 24, 24), CastShadow = false, CanCollide = false }
	for i = 1, #tops - 1 do
		for k = 1, 3 do
			local a, b = tops[i][k], tops[i + 1][k]
			local sag = (a + b) / 2 - Vector3.new(0, 2.2, 0)
			Build.strut(m, a, sag, 0.1, wire)
			Build.strut(m, sag, b, 0.1, wire)
		end
	end
end

-- A dead tree: everything that grew here was cut for pit props long ago.
local function deadTree(parent: Instance, cf: CFrame, seed: number)
	local m = Build.model(parent, "DeadTree", Enum.ModelStreamingMode.Atomic)
	local rng = Random.new(seed)
	local h = rng:NextNumber(14, 24)
	local bark = { Material = Enum.Material.Wood, Color = Color3.fromRGB(48, 42, 38) }
	local lean = CFrame.Angles(math.rad(rng:NextNumber(-6, 6)), 0, math.rad(rng:NextNumber(-6, 6)))
	local trunk = cf * lean
	Build.strut(m, trunk.Position, (trunk * CFrame.new(0, h, 0)).Position, 1.3, bark, true)
	for _ = 1, rng:NextInteger(3, 5) do
		local y = h * rng:NextNumber(0.45, 0.95)
		local yaw = rng:NextNumber(0, math.pi * 2)
		local len = rng:NextNumber(4, 8)
		local a = (trunk * CFrame.new(0, y, 0)).Position
		local b = a + Vector3.new(math.cos(yaw) * len, len * rng:NextNumber(0.3, 0.8), math.sin(yaw) * len)
		Build.strut(m, a, b, rng:NextNumber(0.35, 0.6), bark, true)
		local twig = b + Vector3.new(math.cos(yaw + 0.8) * len * 0.4, len * 0.3, math.sin(yaw + 0.8) * len * 0.4)
		Build.strut(m, b, twig, 0.25, bark, true)
	end
end

-- The first headframe, timber, abandoned when the seam flooded. Half-collapsed.
local function oldHeadframe(parent: Instance, cf: CFrame)
	local m = Build.model(parent, "OldShaft")
	local at = Build.frame(cf)
	local rotten = { Material = Enum.Material.Wood, Color = Color3.fromRGB(62, 52, 44) }
	Build.part(m, at(0, 0.4, 0), Vector3.new(12, 0.8, 12), { Material = Enum.Material.Cobblestone, Color = Color3.fromRGB(70, 68, 64) })
	Build.part(m, at(0, 0.82, 0), Vector3.new(5, 0.06, 5), { Color = Color3.fromRGB(6, 6, 6), CanCollide = false })
	Build.strut(m, at(-5, 0, -5).Position, at(-2, 30, 0).Position, 1.2, rotten)
	Build.strut(m, at(-5, 0, 5).Position, at(-2, 30, 0).Position, 1.2, rotten)
	Build.strut(m, at(5, 0, -5).Position, at(2, 26, -1).Position, 1.2, rotten)
	-- The fourth leg snapped and fell
	Build.strut(m, at(5, 0, 5).Position, at(8, 9, 7).Position, 1.2, rotten)
	Build.strut(m, at(9, 0.6, 9).Position, at(22, 1.4, 14).Position, 1.2, rotten)
	Build.strut(m, at(-5, 12, -5).Position, at(5, 10, -5).Position, 0.6, rotten)
	Build.strut(m, at(-5, 12, 5).Position, at(-5, 12, -5).Position, 0.6, rotten)
	Build.cyl(m, at(-1, 30, 0, 90), 0.6, 8, { Material = Enum.Material.CorrodedMetal, Color = Color3.fromRGB(96, 66, 50) })
	-- Fence and warning sign
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		Build.part(m, at(math.cos(a) * 9, 1.6, math.sin(a) * 9), Vector3.new(0.4, 3.2, 0.4), rotten)
	end
	local sign = Build.part(m, at(0, 2.6, 9.4), Vector3.new(4, 2, 0.15), { Color = Color3.fromRGB(150, 140, 110) })
	Build.sign(sign, FRONT, "SHAFT 1 · FLOODED · KEEP OUT", { TextColor3 = Color3.fromRGB(110, 30, 24), Font = Enum.Font.SpecialElite })
end

local function outskirts(parent: Instance, at: At, origin: CFrame)
	local pal = Build.palette()
	local m = Build.model(parent, "Outskirts")
	local rng = Random.new(4242)
	-- Power: from the smelter yard down the east side to the station, and across to the bunkhouses.
	powerLine(m, at, {
		Vector2.new(118, -50), Vector2.new(118, -10), Vector2.new(118, 30), Vector2.new(110, 70),
		Vector2.new(100, 110), Vector2.new(100, 150), Vector2.new(100, 190), Vector2.new(80, 222),
	})
	powerLine(m, at, {
		Vector2.new(-96, -118), Vector2.new(-92, -78), Vector2.new(-92, -38), Vector2.new(-92, 2), Vector2.new(-92, 42),
		Vector2.new(-96, 82), Vector2.new(-100, 122), Vector2.new(-100, 162), Vector2.new(-96, 200), Vector2.new(-80, 224),
	})
	-- Spoil heaps: centuries of waste rock.
	for _, p in { { -196, -70, 30 }, { -210, 120, 34 }, { 190, 150, 30 }, { 214, 60, 24 } } do
		Build.terrainBall((origin * CFrame.new(p[1], -p[3] * 0.45, p[2])).Position, p[3], Enum.Material.Slate)
		Build.terrainBall((origin * CFrame.new(p[1] + p[3] * 0.5, -p[3] * 0.5, p[2] + p[3] * 0.3)).Position, p[3] * 0.7, pal.rock)
	end
	-- Dead trees, mostly beyond the fence where nobody bothered to cut them.
	local spots = {
		{ -270, -60 }, { -300, 40 }, { -280, 150 }, { -300, 250 }, { -170, 300 }, { -60, 320 }, { 60, 315 },
		{ 160, 300 }, { 270, 240 }, { 290, 120 }, { 280, 10 }, { 262, -80 }, { -170, 60 }, { -150, 120 },
		{ 150, 120 }, { 180, 20 },
	}
	for i, s in spots do
		deadTree(m, at(s[1] + rng:NextNumber(-8, 8), 0, s[2] + rng:NextNumber(-8, 8)), i * 31)
	end
	oldHeadframe(m, at(-190, 0, -140, 25))
	-- A derelict ore cart left on its side
	local cart = Build.model(m, "DerelictCart")
	oreCart(cart, at(-170, 0, -100, 40) * CFrame.Angles(0, 0, math.rad(80)) * CFrame.new(-1.8, 0, 0), false)
end

------------------------------------------------------------------------

function Ironvale.Build(parent: Instance, hold: HoldInfo, origin: CFrame): Model
	local m = Build.model(parent, hold.id)
	m:SetAttribute("Hold", hold.id)
	local at = Build.frame(origin)

	terrain(origin, hold)

	-- The planned town centre (shared by every Hold), in Ironvale's colours
	Town.Build(m, at, hold)
	ashfall(m, at(0, 70, 20))

	-- The mine
	portal(m, at(0, 0, -196), hold)
	mineRails(m, at(0, 0, -262).Position, at(0, 0, -118).Position)
	oreCart(m, at(0, 0, -150), true)
	oreCart(m, at(0, 0, -157), true)
	oreCart(m, at(0, 0, -214), false)
	headframe(m, at(-70, 0, -160), hold)
	windingHouse(m, at(-132, 0, -160, 0))
	shiftOffice(m, at(-80, 0, -104, 90), hold)
	timberStack(m, at(-34, 0, -122, 90), 1)
	timberStack(m, at(-30, 0, -136, 80), 2)
	HoldKit.FireBarrel(m, at(-16, 0, -104))
	Arch.Lamp(m, at(-13, 0, -96, 90), true)
	Arch.Lamp(m, at(13, 0, -110, -90), false)
	Arch.Lamp(m, at(-13, 0, -150, 90), false)
	Arch.Lamp(m, at(-55, 0.25, -100, 90), false)
	for i = 0, 3 do
		HoldKit.Barrel(m, at(18 + i * 2.6, 0, -96))
	end
	HoldKit.Crate(m, at(22, 0, -102, 15), 3)
	HoldKit.Crate(m, at(25.5, 0, -101, -10), 2.6)

	-- Smelter (front faces west, into the mine yard)
	local intake = smelter(m, at(150, 0, -88, -90), hold)
	tippleAndConveyor(m, at, intake)

	-- The Pit
	HoldKit.Pit(m, at(-132, 0, -6), hold)

	waterPump(m, at(-40, 0, 167, 90))
	HoldKit.FireBarrel(m, at(-40, 0, 140))

	-- Checkpoint and station
	HoldKit.Checkpoint(m, at(0, 0, 210), 12)
	HoldKit.Station(m, at(0, 0, 240), hold, 200)

	outskirts(m, at, origin)

	-- Perimeter fence + flood towers
	local fy = 0
	HoldKit.Fence(m, at(-236, fy, -110).Position, at(-236, fy, 286).Position)
	HoldKit.Fence(m, at(236, fy, -110).Position, at(236, fy, 286).Position)
	HoldKit.Fence(m, at(-236, fy, 286).Position, at(236, fy, 286).Position)
	local center = at(0, 0, 60).Position
	for _, p in { { -226, 276 }, { 226, 276 }, { -226, -96 }, { 226, -96 } } do
		HoldKit.FloodTower(m, at(p[1], 0, p[2]), center)
	end

	return m
end

return Ironvale
