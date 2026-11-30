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

-- Rectangle helper in local coordinates: x0..x1, z0..z1.
local function rect(at: At, x0: number, x1: number, z0: number, z1: number): (CFrame, number, number)
	return at((x0 + x1) / 2, 0, (z0 + z1) / 2), x1 - x0, z1 - z0
end

-- The Calling pens: barrier units (6 studs) and raised standing plates, all on one grid.
-- Pens span x ±4..±46 and z -18..36 (7 x 9 units).
local function pens(m: Instance, at: At)
	local p = Build.model(m, "CallingPens")
	local y = 0.85
	for _, s in { -1, 1 } do
		local inner, outer = s * 4, s * 46
		local x0 = math.min(inner, outer)
		Arch.Run(p, "Barrier", at(x0, y, -18), 7) -- front rail
		Arch.Run(p, "Barrier", at(inner, y, -18, -90), 9) -- aisle side
		Arch.Run(p, "Barrier", at(outer, y, -18, -90), 9) -- outer side
		for c = 0, 6 do
			for r = 0, 8 do
				Build.part(p, at(s * (7 + c * 6), y + 0.05, -15 + r * 6), Vector3.new(1.4, 0.1, 1.4), {
					Material = Enum.Material.Plastic,
					Color = Color3.fromRGB(104, 90, 54),
					CastShadow = false,
					CanCollide = false,
				})
			end
		end
	end
end

function Town.Build(m: Model, at: At, hold: HoldInfo)
	local accent = HoldKit.dim(hold.accent, 0.85)
	local streets = Build.model(m, "Streets")

	-- Paving: exact, non-overlapping rectangles (roads top 0.25, sidewalks/plaza top 0.85)
	Arch.Plaza(streets, rect(at, -50, 50, -49, 46))
	for _, s in { -1, 1 } do
		local function sx(a: number, b: number): (number, number)
			return math.min(s * a, s * b), math.max(s * a, s * b)
		end
		local a0, a1 = sx(50, 60)
		Arch.Road(streets, rect(at, a0, a1, -90, 46))
		local b0, b1 = sx(60, 66)
		Arch.Sidewalk(streets, rect(at, b0, b1, -90, 58))
		local c0, c1 = sx(40, 50)
		Arch.Sidewalk(streets, rect(at, c0, c1, -90, -49))
		local d0, d1 = sx(6, 66)
		Arch.Sidewalk(streets, rect(at, d0, d1, 58, 62))
		local e0, e1 = sx(6, 10)
		Arch.Sidewalk(streets, rect(at, e0, e1, 62, 214))
	end
	Arch.Road(streets, rect(at, -60, 60, 46, 58))
	Arch.Road(streets, rect(at, -6, 6, 58, 214))

	-- Hold Authority hall and the Calling stage in front of it
	Arch.Hall(m, at(0, 0, -69), accent, hold.name:upper() .. " HOLD AUTHORITY")
	HoldKit.CallingStage(m, at(0, 0.85, -28), hold, false)
	pens(m, at)

	-- Tenement frontage around the square
	local n = 0
	local function tenement(cf: CFrame, o: Arch.TenementOptions, signs: { [string]: string }?, banners: boolean?)
		n += 1
		local s: { [string]: string } = signs or {}
		s.Block = s.Block or tostring(n)
		s.Number = s.Number or tostring(n)
		local t = Arch.Tenement(m, cf, o, accent, hold.index * 100 + n, s)
		local W = o.bays * Arch.BAY
		local front = (o.depth or 12) / 2
		local top = Arch.PLINTH + o.floors * Arch.STOREY
		if banners then
			for _, b in { 2, o.bays - 2 } do
				Arch.Banner(m, cf * CFrame.new(-W / 2 + b * Arch.BAY, top - 0.6, front))
			end
		end
		-- Surveillance on both front corners, angled across the street
		for _, sgn in { -1, 1 } do
			Arch.Camera(m, cf * CFrame.new(sgn * (W / 2 - 0.6), Arch.PLINTH + Arch.STOREY + 3, front + Arch.Layers.PILASTER) * CFrame.Angles(0, math.rad(-sgn * 30), 0))
		end
		return t
	end
	tenement(at(-72, 0, -22, 90), {
		bays = 8, floors = 4, wall = "brick", variant = 1,
		ground = { "window", "shop", "door", "poster", "shut", "shop", "door", "window" },
	}, { Shop2 = "TAILOR · MENDING", Shop6 = "RATION OFFICE" }, true)
	tenement(at(-72, 0, 26, 90), {
		bays = 6, floors = 3, wall = "render", variant = 2,
		ground = { "window", "door", "shop", "shut", "door", "poster" },
	}, { Shop3 = "INFIRMARY" })
	tenement(at(72, 0, -22, -90), {
		bays = 8, floors = 4, wall = "brick", variant = 3,
		ground = { "window", "shop", "door", "window", "poster", "shop", "door", "window" },
	}, { Shop2 = "TELEGRAPH", Shop6 = "WORK ASSIGNMENTS" }, true)
	tenement(at(72, 0, 26, -90), {
		bays = 6, floors = 3, wall = "brick", variant = 4,
		ground = { "poster", "door", "shut", "shop", "door", "window" },
	}, { Shop4 = "COMMISSARY" })
	for _, s in { -1, 1 } do
		tenement(at(s * 34, 0, 68, 180), {
			bays = 8, floors = 3, wall = if s < 0 then "render" else "brick", variant = 5 + (s + 1) / 2,
			ground = { "window", "door", "poster", "shop", "shut", "window", "door", "window" },
		}, { Shop4 = if s < 0 then "BAKERY · BY CARD" else "BOOTS · REPAIRS" })
		tenement(at(s * 16, 0, 100, if s < 0 then 90 else -90), {
			bays = 8, floors = 3, wall = "brick", variant = 7 + (s + 1) / 2,
			ground = { "door", "window", "poster", "door", "window", "window", "door", "window" },
		})
	end

	-- Viewing screen on the roof of the east block, looking over the square
	HoldKit.ViewingScreen(m, at(70, Arch.TenementHeight(4), -22, -90), hold)

	-- Ration queue lanes on the sidewalk outside the ration office
	Arch.Run(m, "Barrier", at(-64.4, 0.85, -37, -90), 2)
	Arch.Run(m, "Barrier", at(-61.8, 0.85, -37, -90), 2)

	-- Concrete barriers fence the square off from the side streets (one gap each side)
	for _, s in { -1, 1 } do
		Arch.Run(m, "Jersey", at(s * 48.9, 0.85, -34, -90), 2)
		Arch.Run(m, "Jersey", at(s * 48.9, 0.85, -14, -90), 8)
		Arch.Booth(m, at(s * 46, 0.85, 41, if s < 0 then 90 else -90))
	end

	-- Laundry strung across the avenue and the alleys: the only colour the Hold owns
	local cloth = {
		Color3.fromRGB(150, 142, 128), Color3.fromRGB(96, 90, 86), Color3.fromRGB(120, 112, 98),
		HoldKit.dim(hold.accent, 0.9), Color3.fromRGB(160, 154, 140),
	}
	for i, z in { 84, 96, 108, 118 } do
		local y = Arch.PLINTH + (if i % 2 == 0 then 2 else 1) * Arch.STOREY + 3
		laundryLine(m, at(-9.7, y, z).Position, at(9.7, y, z).Position, cloth, hold.index * 10 + i)
	end

	-- Square furniture
	HoldKit.PactStone(m, at(36, 0.85, 41, -150), hold)
	HoldKit.VictorsPlinth(m, at(-28, 0.85, 41, 180), hold)
	HoldKit.Watchtower(m, at(-45, 0.85, -42), 40)
	HoldKit.NoticeBoard(m, at(44, 0.85, -44, -120), hold)
	for _, p in { { 46, -48 }, { -36, -47 } } do
		HoldKit.Speaker(m, at(p[1], 0.85, p[2]), 18)
	end
	for _, x in { -14, 14 } do
		Arch.Bench(m, at(x, 0.85, 44.2, 180))
	end
	HoldKit.FireBarrel(m, at(-20, 0.85, 60))
	HoldKit.FireBarrel(m, at(52, 0.85, 60))

	-- Sodium lamps along every street, on the curb line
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
