--!strict
-- The Training Facility: Aurelion's polished training hall for Champions.
-- Seven stations round a central atrium; each drill station has five targets (DrillTarget parts,
-- attributes Station + Order) that the Training logic turns into prompts.
--   Blades · Bows · Traps · Survival · Climbing (drills)   Sparring Ring   Assessment Chamber
--   Scout Report holo-table in the atrium
--
-- Local frame: origin = centre of the hall floor (y = 0). Entrance/spawn at +Z of the atrium.

local Build = require(script.Parent.Parent.Build)
local Prefab = require(script.Parent.Parent.Prefab)
local Library = require(script.Parent.Parent.Library)
local CapitalKit = require(script.Parent.CapitalKit)

local C = CapitalKit.C

local TrainingFacility = {}

TrainingFacility.W, TrainingFacility.D, TrainingFacility.H = 170, 130, 28

export type Info = {
	model: Model,
	spawn: CFrame,
	stations: { [string]: { sign: CFrame, targets: { BasePart } } },
	assessment: { BasePart },
	assessmentStart: BasePart,
	judges: CFrame,
	screens: { BasePart },
}

local ivory = { Material = Enum.Material.SmoothPlastic, Color = C.ivory }
local lacquer = { Material = Enum.Material.SmoothPlastic, Color = Color3.fromRGB(22, 20, 26), Reflectance = 0.08 }
local padding = { Material = Enum.Material.Fabric, Color = Color3.fromRGB(150, 120, 90) }
local steel = { Material = Enum.Material.Metal, Color = Color3.fromRGB(150, 154, 160) }
local wood = { Material = Enum.Material.WoodPlanks, Color = Color3.fromRGB(140, 110, 80) }

local function target(p: BasePart, station: string, order: number): BasePart
	p:SetAttribute("Station", station)
	p:SetAttribute("Order", order)
	Build.tag(p, "DrillTarget")
	return p
end

-- Hanging station sign: a lacquer board with lime lettering.
local function sign(m: Instance, cf: CFrame, text: string)
	local board = CapitalKit.lacquer(m, cf, Vector3.new(16, 3, 0.4))
	local gui = Build.sign(board, Enum.NormalId.Back, text, { TextColor3 = C.lime, Font = Enum.Font.Michroma })
	gui.LightInfluence = 0
	CapitalKit.neon(m, cf * CFrame.new(0, -1.6, 0.1), Vector3.new(16, 0.15, 0.2), C.magenta)
	for _, x in { -6, 6 } do
		CapitalKit.chrome(m, cf * CFrame.new(x, 6, 0), Vector3.new(0.12, 9, 0.12))
	end
end

------------------------------------------------------------------------
-- Prefabs

local function buildDummy(m: Model)
	Build.vcyl(m, CFrame.new(0, 0.25, 0), 0.5, 3.4, steel)
	Build.vcyl(m, CFrame.new(0, 2.2, 0), 3.4, 0.5, steel)
	local body = Build.vcyl(m, CFrame.new(0, 4.6, 0), 3.4, 2.2, padding)
	body.Name = "Body"
	Build.vcyl(m, CFrame.new(0, 3.4, 0), 0.3, 2.3, { Material = Enum.Material.Leather, Color = Color3.fromRGB(70, 50, 36) })
	Build.vcyl(m, CFrame.new(0, 5.6, 0), 0.3, 2.3, { Material = Enum.Material.Leather, Color = Color3.fromRGB(70, 50, 36) })
	Build.ball(m, CFrame.new(0, 7, 0), 1.6, padding)
	for _, x in { -1, 1 } do
		Build.strut(m, Vector3.new(x * 0.9, 5.6, 0), Vector3.new(x * 2.4, 5.2, -0.4), 0.5, padding, true)
	end
	-- painted strike marks
	for _, y in { 4.2, 5.0 } do
		Build.part(m, CFrame.new(0, y, -1.08), Vector3.new(0.5, 0.5, 0.08), { Material = Enum.Material.SmoothPlastic, Color = C.magenta, CanCollide = false })
	end
end

local function buildRack(m: Model)
	Build.part(m, CFrame.new(0, 0.2, 0), Vector3.new(7, 0.4, 1.6), lacquer)
	for _, x in { -3.2, 3.2 } do
		CapitalKit.chrome(m, CFrame.new(x, 2.6, 0), Vector3.new(0.3, 5, 0.3))
	end
	CapitalKit.chrome(m, CFrame.new(0, 4.6, 0), Vector3.new(6.8, 0.2, 0.3))
	-- swords, spears and axes resting in the rack
	for i = 0, 5 do
		local x = -2.5 + i
		local kind = i % 3
		if kind == 0 then -- sword
			Build.part(m, CFrame.new(x, 2.6, 0.2), Vector3.new(0.2, 3.4, 0.05), steel)
			Build.part(m, CFrame.new(x, 0.9, 0.2), Vector3.new(0.7, 0.15, 0.15), { Material = Enum.Material.Metal, Color = C.gold })
		elseif kind == 1 then -- spear
			Build.vcyl(m, CFrame.new(x, 2.8, 0.2), 4.6, 0.15, wood)
			Build.wedge(m, CFrame.new(x, 5.35, 0.2), Vector3.new(0.05, 0.6, 0.3), steel)
		else -- axe
			Build.vcyl(m, CFrame.new(x, 2.2, 0.2), 3.2, 0.18, wood)
			Build.part(m, CFrame.new(x + 0.3, 3.6, 0.2), Vector3.new(0.6, 0.7, 0.08), steel)
		end
	end
end

local function buildArcheryTarget(m: Model)
	for _, x in { -0.9, 0.9 } do
		Build.strut(m, Vector3.new(x, 0, 0.8), Vector3.new(x * 0.6, 5.4, 0), 0.25, wood)
	end
	local rings: { { any } } = { { 4.6, Color3.fromRGB(236, 232, 220) }, { 3.6, Color3.fromRGB(40, 40, 44) }, { 2.6, C.teal }, { 1.6, C.magenta }, { 0.7, C.lime } }
	for i, r in rings do
		Build.cyl(m, CFrame.new(0, 4, -0.1 - i * 0.03) * CFrame.Angles(0, math.rad(90), 0), 0.4, r[1], { Material = Enum.Material.Fabric, Color = r[2] })
	end
end

local function buildClimbingWall(m: Model)
	local W, H = 30, 24
	Build.part(m, CFrame.new(0, H / 2, -0.5), Vector3.new(W, H, 1), { Material = Enum.Material.Concrete, Color = Color3.fromRGB(110, 106, 120) })
	Build.part(m, CFrame.new(0, H + 0.3, -2.5), Vector3.new(W, 0.6, 5), lacquer)
	CapitalKit.gold(m, CFrame.new(0, H + 1.4, 0), Vector3.new(W, 0.2, 0.2))
	local colors = { C.lime, C.magenta, C.mustard, C.teal, C.violet }
	local rng = Random.new(5)
	for route = 1, 5 do
		local x = -12 + (route - 1) * 6
		-- climbable truss hidden behind brightly coloured holds
		Build.truss(m, CFrame.new(x, H / 2, 0.6), H, { Transparency = 0.85, Color = colors[route] })
		for k = 1, 9 do
			Build.ball(m, CFrame.new(x + rng:NextNumber(-1.2, 1.2), k * (H / 10), 0.2), rng:NextNumber(0.5, 0.9), { Material = Enum.Material.SmoothPlastic, Color = colors[route], CanCollide = false })
		end
	end
	-- crash mats
	Build.part(m, CFrame.new(0, 0.5, 3), Vector3.new(W, 1, 5), { Material = Enum.Material.Fabric, Color = Color3.fromRGB(60, 70, 110) })
end

------------------------------------------------------------------------

function TrainingFacility.Build(parent: Instance, origin: CFrame): Info
	local m = Build.model(parent, "TrainingFacility")
	local at = Build.frame(origin)
	local W, D, H = TrainingFacility.W, TrainingFacility.D, TrainingFacility.H

	-- Shell: glossy floor, ivory finned walls with light strips, skylight roof
	Build.part(m, at(0, -0.5, 0), Vector3.new(W, 1, D), lacquer)
	for _, side in { { 0, -D / 2, 0 }, { 0, D / 2, 180 }, { -W / 2, 0, 90 }, { W / 2, 0, -90 } } do
		local len = if side[3] % 180 == 0 then W else D
		local wallCf = at(side[1], 0, side[2], side[3])
		Build.part(m, wallCf * CFrame.new(0, H / 2, -0.5), Vector3.new(len, H, 1), ivory)
		for x = -len / 2 + 5, len / 2 - 5, 10 do
			Build.part(m, wallCf * CFrame.new(x, H / 2, 0.6), Vector3.new(1.2, H, 1.2), ivory)
		end
		CapitalKit.neon(m, wallCf * CFrame.new(0, 3, 0.05), Vector3.new(len, 0.25, 0.1), C.lime, 0.2)
		CapitalKit.neon(m, wallCf * CFrame.new(0, H - 2, 0.05), Vector3.new(len, 0.2, 0.1), C.magenta, 0.3)
	end
	for x = -W / 2, W / 2, 17 do
		Build.part(m, at(x, H + 0.6, 0), Vector3.new(1.2, 1.2, D), ivory)
	end
	for z = -D / 2, D / 2, 13 do
		Build.part(m, at(0, H + 0.6, z), Vector3.new(W, 1.2, 1.2), ivory)
	end
	Build.part(m, at(0, H + 0.3, 0), Vector3.new(W, 0.2, D), { Material = Enum.Material.Glass, Color = Color3.fromRGB(220, 235, 245), Transparency = 0.6, CastShadow = false })

	-- Station bays marked out in lime on the floor
	local function bay(cx: number, cz: number, w: number, d: number)
		for _, s in { -1, 1 } do
			CapitalKit.neon(m, at(cx, 0.02, cz + s * d / 2), Vector3.new(w, 0.04, 0.3), C.lime, 0.4)
			CapitalKit.neon(m, at(cx + s * w / 2, 0.02, cz), Vector3.new(0.3, 0.04, d), C.lime, 0.4)
		end
	end
	local stations: { [string]: { sign: CFrame, targets: { BasePart } } } = {}
	local function station(name: string, cx: number, cz: number, w: number, d: number, faceDeg: number)
		bay(cx, cz, w, d)
		local s = at(cx, H - 9, cz - d / 2 + 1, faceDeg)
		sign(m, s, name:upper())
		stations[name] = { sign = s, targets = {} }
		local light = Build.part(m, at(cx, H - 2, cz), Vector3.new(1, 1, 1), { Transparency = 1, CanCollide = false })
		Build.light(light, "PointLight", { Range = 34, Brightness = 1.2, Color = Color3.fromRGB(255, 246, 236) })
	end

	-- Blades (north-west): five dummies in an arc, weapon racks behind
	station("Blades", -55, -38, 46, 40, 0)
	for i = 1, 5 do
		local a = math.rad(-50 + (i - 1) * 25)
		local cf = at(-55 + math.sin(a) * 14, 0, -38 - math.cos(a) * 8 + 4, math.deg(a) + 180)
		local dummy = Prefab.Place("TrainingDummy", buildDummy, m, cf, { name = "Dummy" })
		target(dummy:FindFirstChild("Body") :: BasePart, "Blades", i)
	end
	for _, x in { -68, -42 } do
		Prefab.Place("WeaponRack", buildRack, m, at(x, 0, -56, 0), { name = "Rack" })
	end

	-- Bows (north): firing line with five lane posts, targets down the range
	station("Bows", 0, -38, 46, 40, 0)
	for i = 1, 5 do
		local x = -16 + (i - 1) * 8
		local post = Build.part(m, at(x, 1.6, -24), Vector3.new(1.2, 3.2, 1.2), lacquer)
		CapitalKit.neon(m, at(x, 3.3, -24), Vector3.new(1.3, 0.2, 1.3), C.lime)
		target(post, "Bows", i)
		Prefab.Place("ArcheryTarget", buildArcheryTarget, m, at(x, 0, -44 - (i % 3) * 6, 0), { name = "Target" })
		if i < 5 then
			Build.part(m, at(x + 4, 1.2, -38), Vector3.new(0.3, 2.4, 26), ivory)
		end
	end
	CapitalKit.neon(m, at(0, 0.03, -26), Vector3.new(44, 0.04, 0.4), C.magenta)

	-- Traps (north-east): sand pit with five trap kits
	station("Traps", 55, -38, 46, 40, 0)
	Build.part(m, at(55, 0.15, -40), Vector3.new(38, 0.3, 30), { Material = Enum.Material.Sand, Color = Color3.fromRGB(176, 156, 120) })
	local trapSpots = { { 44, -48 }, { 55, -50 }, { 66, -48 }, { 48, -34 }, { 62, -34 } }
	for i, p in trapSpots do
		local base = at(p[1], 0.3, p[2])
		local kind = i
		local t: BasePart
		if kind == 1 then -- pressure plate
			t = Build.part(m, base * CFrame.new(0, 0.1, 0), Vector3.new(3, 0.2, 3), steel)
		elseif kind == 2 then -- snare
			t = Build.vcyl(m, base * CFrame.new(0, 2, 0), 4, 0.3, wood)
			Build.strut(m, (base * CFrame.new(0, 4, 0)).Position, (base * CFrame.new(2, 0.1, 0)).Position, 0.06, { Color = Color3.fromRGB(200, 190, 160) })
		elseif kind == 3 then -- net frame
			t = Build.part(m, base * CFrame.new(0, 2.5, 0), Vector3.new(4, 4, 0.2), { Material = Enum.Material.Fabric, Color = Color3.fromRGB(120, 110, 90), Transparency = 0.4 })
		elseif kind == 4 then -- pit cover
			t = Build.part(m, base * CFrame.new(0, 0.1, 0), Vector3.new(4, 0.2, 4), wood)
		else -- spike board
			t = Build.part(m, base * CFrame.new(0, 0.15, 0), Vector3.new(4, 0.3, 2), wood)
			for k = 0, 5 do
				Build.wedge(m, base * CFrame.new(-1.5 + k * 0.6, 0.6, 0), Vector3.new(0.2, 0.6, 0.4), steel)
			end
		end
		target(t, "Traps", i)
	end

	-- Survival (east): campfire, water pump, ration crate, crafting bench, herb bed
	station("Survival", 58, 6, 40, 36, -90)
	local fire = Build.part(m, at(52, 0.3, 0), Vector3.new(4, 0.6, 4), { Material = Enum.Material.Slate, Color = Color3.fromRGB(70, 66, 62) })
	local flame = Instance.new("Fire")
	flame.Size = 4
	flame.Parent = fire
	target(fire, "Survival", 1)
	local pump = Build.vcyl(m, at(64, 2, -6), 4, 0.8, steel)
	target(pump, "Survival", 2)
	local crate = Build.part(m, at(66, 1.5, 6), Vector3.new(3, 3, 3), wood)
	target(crate, "Survival", 3)
	local bench = Build.part(m, at(56, 1.6, 14), Vector3.new(7, 0.4, 3), wood)
	for _, x in { -3, 3 } do
		Build.part(m, at(56 + x, 0.7, 14), Vector3.new(0.4, 1.4, 2.6), wood)
	end
	target(bench, "Survival", 4)
	local bed = Build.part(m, at(68, 0.6, 16), Vector3.new(6, 1.2, 4), { Material = Enum.Material.Ground, Color = Color3.fromRGB(70, 56, 42) })
	target(bed, "Survival", 5)
	local herbs = Library.Variants("Plant", { type = "fern|flowers|mushrooms" })
	for k = 0, 2 do
		Library.Place("Plant", herbs[k * 2 + 1], m, at(66 + k * 2, 1.2, 16))
	end

	-- Climbing (south-east): the wall, five bells at the top of the routes
	station("Climbing", 55, 44, 46, 40, 180)
	local wallCf = at(55, 0, 60, 180)
	Prefab.Place("ClimbingWall", buildClimbingWall, m, wallCf, { name = "ClimbingWall" })
	for i = 1, 5 do
		local x = -12 + (i - 1) * 6
		local bell = Build.ball(m, wallCf * CFrame.new(x, 24 + 1.6, -2), 1.2, { Material = Enum.Material.Metal, Color = C.gold })
		target(bell, "Climbing", i)
	end

	-- Sparring ring (south): raised octagon with ropes and a spotlight
	station("Sparring", 0, 44, 46, 40, 180)
	local ringC = at(0, 0, 44)
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		Build.part(m, ringC * CFrame.Angles(0, a, 0) * CFrame.new(0, 1, 7.4), Vector3.new(6.4, 2, 1), lacquer)
		CapitalKit.chrome(m, ringC * CFrame.Angles(0, a + math.pi / 8, 0) * CFrame.new(0, 3.5, 8), Vector3.new(0.5, 3, 0.5))
		for _, y in { 3, 4.4 } do
			Build.part(m, ringC * CFrame.Angles(0, a, 0) * CFrame.new(0, y, 7.6), Vector3.new(6.2, 0.15, 0.15), { Material = Enum.Material.Fabric, Color = if y < 4 then C.magenta else C.lime, CanCollide = false })
		end
	end
	Build.vcyl(m, ringC * CFrame.new(0, 1.1, 0), 2.2, 15, { Material = Enum.Material.Fabric, Color = Color3.fromRGB(60, 50, 80) })

	-- Assessment chamber (south-west): a glass box watched by capital judges from a gallery
	local chamber = at(-55, 0, 44)
	bay(-55, 44, 46, 40)
	sign(m, at(-55, H - 9, 25, 180), "ASSESSMENT")
	for _, s in { { 0, -12, 0 }, { -14, 0, 90 }, { 14, 0, -90 } } do
		local cf = chamber * CFrame.new(s[1], 0, s[2]) * CFrame.Angles(0, math.rad(s[3]), 0)
		Build.part(m, cf * CFrame.new(0, 6, 0), Vector3.new(if s[3] == 0 then 28 else 24, 12, 0.3), { Material = Enum.Material.Glass, Color = Color3.fromRGB(210, 230, 240), Transparency = 0.6, CastShadow = false })
	end
	-- open gilded frame over the glass box
	for _, e in { { 0, -12, 28.4, 0.6 }, { 0, 12, 28.4, 0.6 } } do
		CapitalKit.gold(m, chamber * CFrame.new(e[1], 12.1, e[2]), Vector3.new(e[3], 0.5, e[4]))
	end
	for _, x in { -14, 14 } do
		CapitalKit.gold(m, chamber * CFrame.new(x, 12.1, 0), Vector3.new(0.6, 0.5, 24.4))
	end
	local assessment: { BasePart } = {}
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2
		local p = Build.vcyl(m, chamber * CFrame.new(math.sin(a) * 8, 2, math.cos(a) * 6), 4, 1.6, lacquer)
		CapitalKit.neon(m, chamber * CFrame.new(math.sin(a) * 8, 4.1, math.cos(a) * 6), Vector3.new(1.4, 0.2, 1.4), C.mustard)
		p:SetAttribute("Assessment", i + 1)
		table.insert(assessment, p)
	end
	local start = Build.part(m, chamber * CFrame.new(0, 0.6, 10), Vector3.new(3, 1.2, 1.6), { Material = Enum.Material.Metal, Color = C.gold, Name = "AssessmentStart" })
	-- judges' gallery behind the chamber, raised, with seated citizens at a long gilded desk
	local gallery = chamber * CFrame.new(0, 8, -18)
	Build.part(m, gallery, Vector3.new(30, 1, 8), lacquer)
	CapitalKit.gold(m, gallery * CFrame.new(0, 1.1, 3.6), Vector3.new(30, 1.2, 0.6))
	for _, x in { -12, 12 } do
		Build.part(m, gallery * CFrame.new(x, -4, 0), Vector3.new(1, 8, 1), lacquer)
	end
	local seated = Library.Variants("Citizen", { pose = "seated" })
	for k = 0, 4 do
		local x = -10 + k * 5
		Build.part(m, gallery * CFrame.new(x, 1.3, 1), Vector3.new(2.6, 1.6, 2), { Material = Enum.Material.SmoothPlastic, Color = C.magenta })
		Library.Place("Citizen", seated[(k * 7) % #seated + 1], m, gallery * CFrame.new(x, 2.1, 1.2)) -- facing the chamber
	end

	-- Scout Report in the atrium: a holo-table with a miniature of the arena hovering over it
	local holo = at(-30, 0, 4)
	Build.vcyl(m, holo * CFrame.new(0, 1.6, 0), 3.2, 10, lacquer)
	local rim = Build.vcyl(m, holo * CFrame.new(0, 3.25, 0), 0.2, 10.6, { Material = Enum.Material.Metal, Color = C.gold })
	rim.Name = "HoloRim"
	local mini = Build.vcyl(m, holo * CFrame.new(0, 5.2, 0), 0.15, 8, { Material = Enum.Material.Neon, Color = C.teal, Transparency = 0.55, CanCollide = false })
	mini.Name = "HoloArena"
	for i = 0, 11 do -- the Vault's pillars in miniature
		local a = i / 12 * math.pi * 2
		CapitalKit.neon(m, holo * CFrame.new(math.sin(a) * 1.2, 5.6, math.cos(a) * 1.2), Vector3.new(0.15, 0.7, 0.15), C.teal, 0.3)
	end
	local rng = Random.new(3)
	for _ = 1, 16 do -- forest blips
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(2, 3.8)
		CapitalKit.neon(m, holo * CFrame.new(math.sin(a) * r, 5.5, math.cos(a) * r), Vector3.new(0.3, 0.5, 0.3), C.lime, 0.3)
	end
	local scoutLight = Build.part(m, holo * CFrame.new(0, 6, 0), Vector3.new(1, 1, 1), { Transparency = 1, CanCollide = false })
	Build.light(scoutLight, "PointLight", { Range = 16, Brightness = 1.4, Color = C.teal })
	local scoutSign = Build.part(m, holo * CFrame.new(0, 9, -3), Vector3.new(10, 2, 0.3), lacquer)
	Build.sign(scoutSign, Enum.NormalId.Back, "SCOUT REPORT", { TextColor3 = C.teal, Font = Enum.Font.Michroma }).LightInfluence = 0
	local report = Build.part(m, holo * CFrame.new(0, 3.5, 5.6), Vector3.new(0.2, 0.2, 0.2), { Transparency = 1, CanCollide = false, Name = "ScoutReport", tags = { "ScoutReport" } })

	-- Atrium: spawn ring, hanging timer screens and a lime halo
	local spawnC = at(0, 0, 10)
	CapitalKit.ovalDisc(m, spawnC * CFrame.new(0, 0.05, 0), 18, 0.1, 18, { Material = Enum.Material.Marble, Color = Color3.fromRGB(230, 224, 214), CanCollide = false })
	CapitalKit.ovalDisc(m, spawnC * CFrame.new(0, 0.08, 0), 19, 0.04, 19, { Material = Enum.Material.Neon, Color = C.lime, CanCollide = false })
	local screens: { BasePart } = {}
	for i = 0, 3 do
		local face = spawnC * CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new(0, 16, 6)
		local scr = Build.part(m, face, Vector3.new(10, 5, 0.4), { Color = Color3.fromRGB(8, 8, 12), Name = "TrainingScreen", tags = { "TrainingScreen" } })
		local g, label = Build.sign(scr, Enum.NormalId.Back, "TRAINING", { Name = "Text", TextColor3 = C.lime, Font = Enum.Font.Michroma })
		g.LightInfluence = 0
		g.Brightness = 1.6
		label.TextStrokeColor3 = C.magenta
		label.TextStrokeTransparency = 0.4
		table.insert(screens, scr)
	end
	CapitalKit.chrome(m, spawnC * CFrame.new(0, 22, 0), Vector3.new(1, 12, 1))
	for i = 0, 23 do
		local a = i / 24 * math.pi * 2
		CapitalKit.neon(m, spawnC * CFrame.new(0, 19.5, 0) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, 8), Vector3.new(2.3, 0.4, 0.4), C.lime)
	end
	local atriumLight = Build.part(m, spawnC * CFrame.new(0, 18, 0), Vector3.new(1, 1, 1), { Transparency = 1, CanCollide = false })
	Build.light(atriumLight, "PointLight", { Range = 40, Brightness = 1.4, Color = Color3.fromRGB(255, 246, 236) })
	-- Topiary and potted plants dress the atrium edges (from the library)
	local topiary = Library.Variants("Bush", { type = "topiary" })
	local potted = Library.Variants("Plant", { type = "potted" })
	for k, p in { { -14, 22 }, { 14, 22 }, { -14, -6 }, { 14, -6 } } do
		Library.Place("Bush", topiary[(k * 3) % #topiary + 1], m, at(p[1], 0, p[2]))
	end
	for k, p in { { -22, 26 }, { 22, 26 }, { -40, 20 }, { 40, 20 } } do
		Library.Place("Plant", potted[(k * 5) % #potted + 1], m, at(p[1], 0, p[2]))
	end

	-- collect drill targets per station
	for _, d in m:GetDescendants() do
		local st = d:GetAttribute("Station")
		if d:IsA("BasePart") and type(st) == "string" and stations[st] then
			table.insert(stations[st].targets, d)
		end
	end
	for _, st in stations do
		table.sort(st.targets, function(x, y)
			return (x:GetAttribute("Order") :: number) < (y:GetAttribute("Order") :: number)
		end)
	end
	local _ = report

	return {
		model = m,
		spawn = spawnC * CFrame.new(0, 0.1, 0),
		stations = stations,
		assessment = assessment,
		assessmentStart = start,
		judges = gallery,
		screens = screens,
	}
end

return TrainingFacility
