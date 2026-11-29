--!strict
-- Town: the planned town centre every Hold shares (Aurelion drew one plan and built it twelve
-- times). Each Hold adds its own industry around it.
--
-- Local layout (studs; -Z = north towards the Hold's works, +Z = south towards the station):
--
--                 [ HOLD AUTHORITY HALL ]            z -82 .. -52
--        road     [  stage  ]                road
--   tenements |   [         SQUARE        ]   | tenements     x ±66..±78, z -46 .. 44
--   (west)    |   [  pens · standing marks ]  |  (east, Viewing screen on the roof)
--             ---------- cross street -------------         z 46 .. 58
--     [ south block ]      avenue      [ south block ]       z 62 .. 74
--         [ avenue block ] | laundry | [ avenue block ]      z 76 .. 124
--   barracks   barracks    |         |   barracks  barracks  z 130 .. 204
--                     checkpoint (z 210) · station (z 240)

local Build = require(script.Parent.Build)
local Arch = require(script.Parent.Arch)
local HoldKit = require(script.Parent.HoldKit)
local Holds = require(game:GetService("ReplicatedStorage").Shared.Holds)

type HoldInfo = Holds.HoldInfo
type At = Build.At

local Town = {}

local function laundryLine(m: Instance, a: Vector3, b: Vector3, colors: { Color3 }, seed: number)
	local rng = Random.new(seed)
	local sag = (a + b) / 2 - Vector3.new(0, 1.4, 0)
	local wire = { Color = Color3.fromRGB(150, 146, 138), CastShadow = false, CanCollide = false }
	Build.strut(m, a, sag, 0.07, wire)
	Build.strut(m, sag, b, 0.07, wire)
	local n = rng:NextInteger(4, 7)
	for i = 1, n do
		local t = i / (n + 1)
		local p = if t < 0.5 then a:Lerp(sag, t * 2) else sag:Lerp(b, (t - 0.5) * 2)
		local w = rng:NextNumber(1.2, 2.2)
		local h = rng:NextNumber(1.4, 2.6)
		Build.part(m, CFrame.lookAt(p, b) * CFrame.new(0, -h / 2, 0), Vector3.new(0.05, h, w), {
			Material = Enum.Material.Fabric,
			Color = colors[rng:NextInteger(1, #colors)],
			CanCollide = false,
			CastShadow = false,
		})
	end
end

function Town.Build(m: Model, at: At, hold: HoldInfo)
	local accent = HoldKit.dim(hold.accent, 0.85)
	local streets = Build.model(m, "Streets")

	-- Paving
	Arch.Plaza(streets, at(0, 0, -1.5), 100, 95)
	for _, s in { -1, 1 } do
		Arch.Road(streets, at(s * 55, 0, -15), 10, 150)
		Arch.Sidewalk(streets, at(s * 63, 0, -15), 6, 150)
		Arch.Sidewalk(streets, at(s * 38, 0, 60), 56, 4)
		Arch.Sidewalk(streets, at(s * 8, 0, 137), 4, 154)
	end
	Arch.Road(streets, at(0, 0, 52), 132, 12)
	-- Paving seams: the square was laid in great concrete-edged bays
	local seam = { Material = Enum.Material.Concrete, Color = Color3.fromRGB(70, 68, 65), CastShadow = false, CanCollide = false }
	for x = -40, 40, 20 do
		Build.part(streets, at(x, 0.86, -1.5), Vector3.new(0.6, 0.04, 95), seam)
	end
	for z = -30, 40, 14 do
		Build.part(streets, at(0, 0.86, z), Vector3.new(100, 0.04, 0.6), seam)
	end
	Build.part(streets, at(0, 0.86, -1.5), Vector3.new(101, 0.03, 96), {
		Material = Enum.Material.Concrete, Color = Color3.fromRGB(80, 78, 74), Transparency = 0.85, CastShadow = false, CanCollide = false,
	})
	Arch.Road(streets, at(0, 0, 136), 12, 156)

	-- Hold Authority hall and the Calling stage in front of it
	Arch.Hall(m, at(0, 0, -69), accent, hold.name:upper() .. " HOLD AUTHORITY")
	HoldKit.CallingStage(m, at(0, 0.85, -28), hold, false)
	HoldKit.Pens(m, at(0, 0.1, 0), 44, -18, 34, 4)

	-- Tenement frontage around the square
	local n = 0
	local function tenement(cf: CFrame, o: Arch.TenementOptions, signs: { [string]: string }?)
		n += 1
		local s: { [string]: string } = signs or {}
		s.Block = s.Block or tostring(n)
		s.Number = s.Number or tostring(n)
		return Arch.Tenement(m, cf, o, accent, hold.index * 100 + n, s)
	end
	tenement(at(-72, 0, -22, 90), {
		bays = 8, floors = 4, wall = "brick", variant = 1,
		ground = { "window", "shop", "door", "window", "shut", "shop", "door", "window" },
	}, { Shop2 = "TAILOR · MENDING", Shop6 = "RATION OFFICE" })
	tenement(at(-72, 0, 26, 90), {
		bays = 6, floors = 3, wall = "render", variant = 2,
		ground = { "window", "door", "shop", "shut", "door", "window" },
	}, { Shop3 = "INFIRMARY" })
	tenement(at(72, 0, -22, -90), {
		bays = 8, floors = 4, wall = "brick", variant = 3,
		ground = { "window", "shop", "door", "window", "shut", "shop", "door", "window" },
	}, { Shop2 = "TELEGRAPH", Shop6 = "WORK ASSIGNMENTS" })
	tenement(at(72, 0, 26, -90), {
		bays = 6, floors = 3, wall = "brick", variant = 4,
		ground = { "window", "door", "shut", "shop", "door", "window" },
	}, { Shop4 = "COMMISSARY" })
	for _, s in { -1, 1 } do
		tenement(at(s * 34, 0, 68, 180), {
			bays = 8, floors = 3, wall = if s < 0 then "render" else "brick", variant = 5 + (s + 1) / 2,
			ground = { "window", "door", "window", "shop", "shut", "window", "door", "window" },
		}, { Shop4 = if s < 0 then "BAKERY · BY CARD" else "BOOTS · REPAIRS" })
		tenement(at(s * 16, 0, 100, if s < 0 then 90 else -90), {
			bays = 8, floors = 3, wall = "brick", variant = 7 + (s + 1) / 2,
			ground = { "door", "window", "window", "door", "window", "window", "door", "window" },
		})
	end

	-- Viewing screen on the roof of the east block, looking over the square
	HoldKit.ViewingScreen(m, at(70, Arch.PLINTH + 4 * Arch.STOREY + 1.05, -22, -90), hold)

	-- Ration queue on the sidewalk outside the ration office
	HoldKit.CrowdBarrier(m, at(-63.5, 0.85, -16).Position, at(-63.5, 0.85, 0).Position)
	HoldKit.CrowdBarrier(m, at(-61, 0.85, -16).Position, at(-61, 0.85, 0).Position)

	-- Laundry strung across the avenue and the alleys: the only colour the Hold owns
	local cloth = {
		Color3.fromRGB(150, 142, 128), Color3.fromRGB(96, 90, 86), Color3.fromRGB(120, 112, 98),
		HoldKit.dim(hold.accent, 0.9), Color3.fromRGB(160, 154, 140),
	}
	for i, z in { 84, 96, 108, 118 } do
		local y = Arch.PLINTH + (if i % 2 == 0 then 2 else 1) * Arch.STOREY + 3
		laundryLine(m, at(-9.7, y, z).Position, at(9.7, y, z).Position, cloth, hold.index * 10 + i)
	end
	for _, s in { -1, 1 } do
		laundryLine(m, at(s * 70, 24, 2.2).Position, at(s * 72, 26, 7.8).Position, cloth, hold.index + s)
	end

	-- Square furniture
	HoldKit.PactStone(m, at(40, 0.85, 40, -130), hold)
	HoldKit.VictorsPlinth(m, at(-28, 0.85, 41, 180), hold)
	HoldKit.Watchtower(m, at(-45, 0.85, 41), 40)
	HoldKit.NoticeBoard(m, at(46, 0.85, -42, -120), hold)
	for _, p in { { 48, -46 }, { -48, -46 }, { 48, 44 } } do
		HoldKit.Speaker(m, at(p[1], 0.85, p[2]), 18)
	end
	for _, x in { -14, 14, 26 } do
		Arch.Bench(m, at(x, 0.85, 44.2, 180))
	end
	HoldKit.FireBarrel(m, at(-20, 0.85, 64.5))
	HoldKit.FireBarrel(m, at(52, 0.85, 64.5))
	HoldKit.Puddle(m, at(22, 0.85, 20), 6, 3.5)
	HoldKit.Puddle(m, at(-56, 0.25, 30), 5, 9)

	-- Sodium lamps along every street
	for i, z in { -76, -52, -28, -4, 20, 42 } do
		Arch.Lamp(m, at(-60.6, 0.85, z, 90), i == 4)
		Arch.Lamp(m, at(60.6, 0.85, z, -90), i == 2)
	end
	for i, z in { 78, 102, 126, 150, 174, 198 } do
		Arch.Lamp(m, at(-6.6, 0.85, z, 90), i == 3)
		Arch.Lamp(m, at(6.6, 0.85, z, -90), false)
	end
	for _, x in { -40, -20, 20, 40 } do
		Arch.Lamp(m, at(x, 0.85, 58.6, 180), false)
	end

	-- Barracks south of the tenements
	local b = 0
	for _, z in { 148, 186 } do
		for _, s in { -1, 1 } do
			b += 1
			Arch.Barracks(m, at(s * 24, 0, z, if s < 0 then 90 else -90), accent, hold.index * 50 + b, ("B-%02d"):format(b))
			b += 1
			Arch.Barracks(m, at(s * 58, 0, z, if s < 0 then 90 else -90), accent, hold.index * 50 + b, ("B-%02d"):format(b))
		end
	end
end

return Town
