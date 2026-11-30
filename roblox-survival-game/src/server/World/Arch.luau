--!strict
-- Arch: the architecture kit for every Hold. One design language, many copies.
--
-- The Holds were planned by Aurelion's ministries: the same worker tenement, the same barracks,
-- the same Hold Authority hall and the same sodium lamp were built in every Hold, then left to
-- rot in each Hold's own soot. So the kit is a small set of modules (window, door, shopfront,
-- balcony, roof kit) composed into archetypes, each built once as a Prefab template and cloned.
--
-- Design language ("Ministry Brutalist"):
--   * concrete plinth, ground storey clad in darker concrete, concrete floor bands and pilasters
--   * infill of soot brick or stained render
--   * recessed windows (jambs, sill, lintel), dark or dimly lit
--   * doors, awnings and shutters in the Hold's accent colour (Role = "Accent")
--   * flat roofs with parapets, water tanks, chimneys, vents and masts
-- Grid: bays are 6 studs wide, storeys 10 studs tall. Every building's front faces +Z.

local Build = require(script.Parent.Build)
local Prefab = require(script.Parent.Prefab)
local HoldKit = require(script.Parent.HoldKit)

local Arch = {}

Arch.BAY = 6
Arch.STOREY = 10
Arch.PLINTH = 1.2

local function sw(material: Enum.Material, r: number, g: number, b: number): { [string]: any }
	return { Material = material, Color = Color3.fromRGB(r, g, b) }
end

-- The shared palette. Kept small on purpose: the towns read as one place.
-- With the texture pack active these are the colours the textured surfaces average to.
local P = {
	concrete = sw(Enum.Material.Concrete, 104, 101, 96),
	concreteDark = sw(Enum.Material.Concrete, 76, 74, 71),
	concreteLight = sw(Enum.Material.Concrete, 118, 114, 107),
	brick = sw(Enum.Material.Brick, 84, 56, 48),
	render = sw(Enum.Material.Plaster, 110, 102, 90),
	metal = sw(Enum.Material.Metal, 54, 54, 57),
	steel = sw(Enum.Material.Metal, 92, 94, 96),
	rust = sw(Enum.Material.CorrodedMetal, 92, 74, 62),
	roof = sw(Enum.Material.Limestone, 50, 50, 52),
	timber = sw(Enum.Material.WoodPlanks, 84, 66, 50),
	accent = sw(Enum.Material.Plastic, 150, 90, 56),
	pavement = sw(Enum.Material.Pavement, 100, 97, 92),
	asphalt = sw(Enum.Material.Asphalt, 48, 48, 50),
	cobble = sw(Enum.Material.Cobblestone, 82, 78, 73),
	fabric = sw(Enum.Material.Fabric, 160, 154, 140),
}
Arch.Palette = P

-- How far each kind of facade element stands proud of the wall plane (studs).
-- Every element uses one of these, so nothing ends up 0.05 off its neighbour.
local L = {
	GLASS = 0.15, -- window glass face
	MULLION = 0.25,
	BARS = 0.35,
	PILASTER = 0.3,
	FRAME = 0.45, -- jambs, lintels, door frames
	SILL = 0.6,
	BAND = 0.6, -- floor bands
	CLAD = 0.15, -- ground storey cladding
	CORNICE = 1.0,
	BANNER = 0.9,
}
Arch.Layers = L

local function with(base: { [string]: any }, extra: { [string]: any }): { [string]: any }
	local t = table.clone(base)
	for k, v in extra do
		t[k] = v
	end
	return t
end

local function detail(base: { [string]: any }): { [string]: any }
	return with(base, { CastShadow = false })
end

local function role(p: BasePart, r: string): BasePart
	p:SetAttribute("Role", r)
	return p
end

-- A slab standing `depth` proud of the plane at `cf` (cf faces +Z, on the wall plane).
local function proud(m: Instance, cf: CFrame, x: number, y: number, w: number, h: number, depth: number, props: { [string]: any }): Part
	return Build.part(m, cf * CFrame.new(x, y, depth / 2), Vector3.new(w, h, depth), props)
end

------------------------------------------------------------------------
-- Modules (cf = centre of the opening on the wall plane, facing +Z)

-- Window: glass, mullion + transom, jambs, lintel, sill. Total frame w + 0.7 wide.
function Arch.Window(m: Instance, cf: CFrame, w: number, h: number, full: boolean)
	role(Build.part(m, cf, Vector3.new(w, h, L.GLASS * 2), {
		Material = Enum.Material.Glass,
		Color = Color3.fromRGB(26, 28, 31),
		CastShadow = false,
		Name = "Window",
	}), "Window")
	proud(m, cf, 0, -h / 2 - 0.175, w + 1.1, 0.35, L.SILL, P.concreteLight)
	if full then
		Build.part(m, cf * CFrame.new(0, 0, (L.GLASS + L.MULLION) / 2), Vector3.new(0.16, h, L.MULLION - L.GLASS), detail(P.metal))
		Build.part(m, cf * CFrame.new(0, h * 0.2, (L.GLASS + L.MULLION) / 2), Vector3.new(w, 0.16, L.MULLION - L.GLASS), detail(P.metal))
		for _, s in { -1, 1 } do
			proud(m, cf, s * (w / 2 + 0.175), 0, 0.35, h, L.FRAME, detail(P.concrete))
		end
		proud(m, cf, 0, h / 2 + 0.175, w + 0.7, 0.35, L.FRAME, P.concreteLight)
	end
end

-- Barred ground-floor window.
function Arch.BarredWindow(m: Instance, cf: CFrame, w: number, h: number)
	Arch.Window(m, cf, w, h, true)
	for i = 1, 4 do
		Build.part(m, cf * CFrame.new(-w / 2 + i * w / 5, 0, (L.MULLION + L.BARS) / 2), Vector3.new(0.12, h, L.BARS - L.MULLION), detail(P.metal))
	end
end

-- Entrance on a wall plane: dark doorway, accent doors, frame, canopy, lamp, number plate.
-- cf is at the bottom centre of the doorway. The step is placed `stepOut` in front of the plane.
function Arch.Entrance(m: Instance, cf: CFrame, lampLight: boolean, stepOut: number?, stepDrop: number?)
	proud(m, cf, 0, 3.5, 3.6, 7, 0.2, { Color = Color3.fromRGB(14, 14, 15), CastShadow = false })
	for _, s in { -1, 1 } do
		role(Build.part(m, cf * CFrame.new(s * 0.9, 3.4, 0.25), Vector3.new(1.76, 6.8, 0.1), with(P.accent, { Name = "Door" })), "Accent")
		proud(m, cf, s * 2.1, 3.8, 0.6, 7.6, L.FRAME + 0.15, P.concrete)
	end
	proud(m, cf, 0, 7.9, 4.8, 0.6, L.FRAME + 0.15, P.concrete)
	proud(m, cf, 0, 8.6, 6.4, 0.5, 2.6, P.concreteDark)
	local lamp = Build.part(m, cf * CFrame.new(0, 8.2, 1.7), Vector3.new(1, 0.3, 0.6), {
		Material = Enum.Material.Neon,
		Color = Color3.fromRGB(255, 184, 110),
		CastShadow = false,
		Name = "DoorLamp",
	})
	if lampLight then
		Build.light(lamp, "PointLight", { Range = 13, Brightness = 1.1, Color = Color3.fromRGB(255, 180, 110) })
	end
	local num = role(Build.part(m, cf * CFrame.new(2.1, 6.2, L.FRAME + 0.2), Vector3.new(0.5, 0.5, 0.1), {
		Color = Color3.fromRGB(196, 186, 156),
		CastShadow = false,
		Name = "Number",
	}), "Sign")
	Build.sign(num, Enum.NormalId.Back, "", { TextColor3 = Color3.fromRGB(30, 26, 22), Font = Enum.Font.GothamBold })
	local drop = stepDrop or Arch.PLINTH
	if drop > 0.1 then
		Build.part(m, cf * CFrame.new(0, -drop + drop / 4, (stepOut or 0.5) + 0.8), Vector3.new(5.2, drop / 2, 1.6), P.concreteDark)
	end
end

-- Shopfront in one 6-stud bay: riser, glass, frame, half-drawn shutter, fascia, accent awning.
function Arch.Shopfront(m: Instance, cf: CFrame, signName: string, open: boolean)
	local W = 4.4
	proud(m, cf, 0, 0.9, W + 0.4, 1.8, 0.4, P.concreteDark)
	Build.part(m, cf * CFrame.new(0, 3.9, 0), Vector3.new(W, 4.2, L.GLASS * 2), {
		Material = if open then Enum.Material.Neon else Enum.Material.Glass,
		Color = if open then Color3.fromRGB(116, 80, 46) else Color3.fromRGB(28, 30, 32),
		CastShadow = false,
	})
	for _, s in { -1, 1 } do
		proud(m, cf, s * (W / 2 + 0.2), 3.9, 0.4, 4.2, L.FRAME, P.metal)
	end
	proud(m, cf, 0, 6.2, W + 0.8, 0.4, L.FRAME, P.metal)
	-- Rolling shutter (corrugated texture runs across it), lower on closed shops.
	local drop = if open then 1.3 else 4.1
	Build.part(m, cf * CFrame.new(0, 6.0 - drop / 2, 0.3), Vector3.new(drop, W, 0.2) , with(P.rust, { CastShadow = false })).CFrame =
		cf * CFrame.new(0, 6.0 - drop / 2, 0.3) * CFrame.Angles(0, 0, math.rad(90))
	local fascia = role(proud(m, cf, 0, 7.1, W + 1.2, 1.3, L.FRAME, with(P.metal, { Name = signName })), "Sign")
	local _, label = Build.sign(fascia, Enum.NormalId.Back, "", {
		TextColor3 = Color3.fromRGB(222, 210, 182),
		Font = Enum.Font.Michroma,
	})
	label.TextScaled = true
	role(Build.part(m, cf * CFrame.new(0, 6.15, 1.3 + L.FRAME) * CFrame.Angles(math.rad(20), 0, 0), Vector3.new(W + 1, 0.15, 2.6), with(P.fabric, {
		Color = P.accent.Color,
	})), "Accent")
	if open then
		local inside = Build.part(m, cf * CFrame.new(0, 4.5, -1.5), Vector3.new(0.2, 0.2, 0.2), { Transparency = 1, CanCollide = false })
		Build.light(inside, "PointLight", { Range = 11, Brightness = 0.8, Color = Color3.fromRGB(255, 190, 120) })
	end
end

-- Iron balcony hung under a window (cf = window centre on the wall plane, window height h).
function Arch.Balcony(m: Instance, cf: CFrame, w: number, h: number)
	local y = -h / 2 - 0.35 - 0.2
	proud(m, cf, 0, y, w + 1.1, 0.4, 1.8, P.concreteDark)
	local top = y + 0.2 + 3
	Build.part(m, cf * CFrame.new(0, top, 1.7), Vector3.new(w + 1.1, 0.14, 0.14), detail(P.metal))
	local n = 7
	for i = 0, n - 1 do
		local x = -(w + 1.1) / 2 + 0.07 + i * ((w + 1.1 - 0.14) / (n - 1))
		Build.part(m, cf * CFrame.new(x, y + 0.2 + 1.5, 1.7), Vector3.new(0.12, 3, 0.12), detail(P.metal))
	end
	for _, s in { -1, 1 } do
		Build.part(m, cf * CFrame.new(s * ((w + 1.1) / 2 - 0.07), top, 0.85), Vector3.new(0.14, 0.14, 1.7), detail(P.metal))
	end
end

-- Rooftop clutter on a flat roof (cf at roof surface centre). Everything sits on a 1-stud grid.
function Arch.RoofKit(m: Instance, cf: CFrame, w: number, d: number, rng: Random)
	local B = Arch.BAY
	local bays = math.floor(w / B)
	local tankBay = rng:NextInteger(1, math.max(1, bays - 1))
	local tx = -w / 2 + tankBay * B
	local tank = cf * CFrame.new(tx, 0, 0)
	for _, c in { { -2, -2 }, { 2, -2 }, { 2, 2 }, { -2, 2 } } do
		Build.part(m, tank * CFrame.new(c[1], 2, c[2]), Vector3.new(0.4, 4, 0.4), detail(P.metal))
	end
	Build.part(m, tank * CFrame.new(0, 4.1, 0), Vector3.new(4.8, 0.2, 4.8), detail(P.metal))
	Build.vcyl(m, tank * CFrame.new(0, 7.2, 0), 6, 5.6, P.rust)
	Build.vcyl(m, tank * CFrame.new(0, 10.5, 0), 0.6, 6, P.metal)
	-- Chimney stacks on bay lines, front and back edges
	for b = 1, bays - 1 do
		local x = -w / 2 + b * B
		if math.abs(x - tx) > 4 and rng:NextNumber() < 0.45 then
			local z = if b % 2 == 0 then -d / 2 + 1.5 else d / 2 - 1.5
			Build.part(m, cf * CFrame.new(x, 2, z), Vector3.new(2, 4, 1.6), P.brick)
			Build.part(m, cf * CFrame.new(x, 4.2, z), Vector3.new(2.4, 0.4, 2), detail(P.concreteDark))
			for _, dx in { -0.5, 0.5 } do
				Build.vcyl(m, cf * CFrame.new(x + dx, 4.8, z), 0.8, 0.5, detail(P.concreteDark))
			end
		end
	end
	if rng:NextNumber() < 0.5 then
		local mx = -tx
		Build.vcyl(m, cf * CFrame.new(mx, 6, 0), 12, 0.25, detail(P.metal))
		for i = 1, 3 do
			Build.part(m, cf * CFrame.new(mx, 4 + i * 2.4, 0), Vector3.new(2.8 - i * 0.6, 0.1, 0.1), detail(P.metal))
		end
	end
end

------------------------------------------------------------------------
-- Archetype: worker tenement

export type TenementOptions = {
	bays: number,
	floors: number,
	depth: number?,
	wall: ("brick" | "render")?,
	ground: { string }?, -- per bay: "door" | "shop" | "shut" | "window" | "poster" | "blank"
	variant: number?, -- roof/balcony variation
}

local POSTERS = {
	{ "WORK IS WORSHIP", "Aurelion sees every shift." },
	{ "REPORT IDLERS", "Idleness starves the Hold." },
	{ "CURFEW KEEPS YOU SAFE", "The night belongs to the Enforcers." },
	{ "THE CALLING HONOURS US", "Be proud when you are chosen." },
}

local function buildTenement(m: Model, o: TenementOptions)
	local B, S, PL = Arch.BAY, Arch.STOREY, Arch.PLINTH
	local W = o.bays * B
	local D = o.depth or 12
	local F = o.floors
	local H = F * S
	local wall = if o.wall == "render" then P.render else P.brick
	local rng = Random.new((o.variant or 1) * 977 + o.bays * 13 + F)
	local front = D / 2
	local top = PL + H

	-- Masses
	Build.part(m, CFrame.new(0, PL / 2, 0), Vector3.new(W + 1, PL, D + 1), P.concreteDark)
	Build.part(m, CFrame.new(0, PL + H / 2, 0), Vector3.new(W, H, D), wall)
	Build.part(m, CFrame.new(0, PL + S / 2, 0), Vector3.new(W + L.CLAD * 2, S, D + L.CLAD * 2), P.concreteDark)
	for k = 1, F - 1 do
		Build.part(m, CFrame.new(0, PL + k * S, 0), Vector3.new(W + L.BAND * 2, 0.8, D + L.BAND * 2), P.concrete)
	end
	Build.part(m, CFrame.new(0, top + 0.6, 0), Vector3.new(W + L.CORNICE * 2, 1.2, D + L.CORNICE * 2), P.concrete)
	for _, s in { -1, 1 } do
		Build.part(m, CFrame.new(0, top + 1.9, s * (D / 2 + L.CORNICE - 0.25)), Vector3.new(W + L.CORNICE * 2, 1.4, 0.5), P.concrete)
		Build.part(m, CFrame.new(s * (W / 2 + L.CORNICE - 0.25), top + 1.9, 0), Vector3.new(0.5, 1.4, D + L.CORNICE * 2 - 1), P.concrete)
	end

	-- Pilasters on the front, upper storeys
	local frontPlane = CFrame.new(0, 0, front)
	for i = 0, o.bays do
		local x = -W / 2 + i * B
		local edge = i == 0 or i == o.bays
		proud(m, frontPlane, x, PL + S + (H - S) / 2, if edge then 1.2 else 0.9, H - S, L.PILASTER, P.concrete)
	end

	-- Upper windows: front (full) and back (simple)
	local WW, WH = 2.8, 4.8
	for f = 2, F do
		local y = PL + (f - 1) * S + 5
		for b = 1, o.bays do
			local x = -W / 2 + (b - 0.5) * B
			Arch.Window(m, CFrame.new(x, y, front), WW, WH, true)
			Arch.Window(m, CFrame.new(x, y, -front) * CFrame.Angles(0, math.pi, 0), WW, WH, false)
			if f < F and rng:NextNumber() < 0.14 then
				Arch.Balcony(m, CFrame.new(x, y, front), WW, WH)
			end
		end
	end

	-- Ground storey (on the cladding plane)
	local g = front + L.CLAD
	local ground = o.ground or {}
	local doorN = 0
	for b = 1, o.bays do
		local x = -W / 2 + (b - 0.5) * B
		local kind = ground[b] or "window"
		local cf = CFrame.new(x, PL, g)
		if kind == "door" then
			doorN += 1
			Arch.Entrance(m, cf, doorN == 1, 0.5 - L.CLAD, PL)
		elseif kind == "shop" or kind == "shut" then
			Arch.Shopfront(m, cf, "Shop" .. b, kind == "shop")
		elseif kind == "window" then
			Arch.BarredWindow(m, cf * CFrame.new(0, 5, 0), 2.4, 2.8)
		elseif kind == "poster" then
			local pick = POSTERS[(b + (o.variant or 1)) % #POSTERS + 1]
			HoldKit.Poster(m, cf * CFrame.new(0, 4.6, 0.2), pick[1], pick[2], 3.6, 5)
		end
		Arch.BarredWindow(m, CFrame.new(x, PL + 5, -front - L.CLAD) * CFrame.Angles(0, math.pi, 0), 2.2, 2.6)
	end

	-- Side walls: drainpipes and a painted block number
	for _, s in { -1, 1 } do
		Build.vcyl(m, CFrame.new(s * (W / 2 + 0.4), (top + 1) / 2, front - 0.8), top + 1, 0.5, detail(P.metal))
	end
	local side = role(Build.part(m, CFrame.new(-W / 2 - 0.1, PL + S + (H - S) * 0.6, 0), Vector3.new(0.2, 6, 6), {
		Material = Enum.Material.Concrete,
		Color = Color3.fromRGB(84, 82, 78),
		CastShadow = false,
		Name = "Block",
	}), "Sign")
	local gui = Build.sign(side, Enum.NormalId.Left, "", { TextColor3 = Color3.fromRGB(196, 188, 170), Font = Enum.Font.Michroma })
	gui.LightInfluence = 1

	Arch.RoofKit(m, CFrame.new(0, top + 1.2, 0), W, D, rng)
end

-- Place a tenement. `signs` may name: Shop<bay> (fascia text), Number (door plate), Block (side wall).
function Arch.Tenement(parent: Instance, cf: CFrame, o: TenementOptions, accent: Color3, seed: number, signs: { [string]: string }?): Model
	local key = Prefab.Key("Tenement", { o.bays, o.floors, o.depth or 12, o.wall or "brick", table.concat(o.ground or {}, "."), o.variant or 1 })
	return Prefab.Place(key, function(m)
		buildTenement(m, o)
	end, parent, cf, { accent = accent, seed = seed, signs = signs, name = "Tenement", litChance = 0.28, boardedChance = 0.1 })
end

function Arch.TenementHeight(floors: number): number
	return Arch.PLINTH + floors * Arch.STOREY + 1.2
end

------------------------------------------------------------------------
-- Repeating units: crowd barriers, perimeter fence, jersey barriers.
-- Each unit is exactly `length` long along local X from its cf (cf = left end, on the ground).
-- Arch.Run places N units end to end and caps the line, so lines are always neat.

Arch.BarrierLength = 6
Arch.FenceLength = 12
Arch.JerseyLength = 6

local function buildBarrier(m: Model)
	local Lx = Arch.BarrierLength
	local steel = P.steel
	Build.part(m, CFrame.new(0.09, 1.75, 0), Vector3.new(0.18, 3.5, 0.18), steel)
	Build.part(m, CFrame.new(Lx / 2, 3.4, 0), Vector3.new(Lx, 0.16, 0.16), steel)
	Build.part(m, CFrame.new(Lx / 2, 0.7, 0), Vector3.new(Lx, 0.16, 0.16), steel)
	for i = 1, 9 do
		Build.part(m, CFrame.new(i * Lx / 10, 2.05, 0), Vector3.new(0.08, 2.54, 0.08), detail(steel))
	end
	for _, x in { 0.6, Lx - 0.6 } do
		Build.part(m, CFrame.new(x, 0.05, 0), Vector3.new(0.2, 0.1, 2.2), detail(steel))
		Build.part(m, CFrame.new(x, 0.38, 0), Vector3.new(0.12, 0.6, 0.12), detail(steel))
	end
end

local function buildFence(m: Model)
	local Lx = Arch.FenceLength
	Build.part(m, CFrame.new(0.4, 5, 0), Vector3.new(0.8, 10, 0.8), P.concrete)
	Build.part(m, CFrame.new(Lx / 2 + 0.4, 9.1, 0), Vector3.new(Lx - 0.8, 0.2, 0.2), detail(P.steel))
	Build.part(m, CFrame.new(Lx / 2 + 0.4, 0.5, 0), Vector3.new(Lx - 0.8, 0.2, 0.2), detail(P.steel))
	Build.part(m, CFrame.new(Lx / 2 + 0.4, 4.8, 0), Vector3.new(Lx - 0.8, 8.4, 0.08), {
		Material = Enum.Material.Metal,
		Color = Color3.fromRGB(70, 72, 74),
		Transparency = 0.7,
		CastShadow = false,
	})
	-- Barbed arm leaning out (+Z) and two strands to the next post
	Build.part(m, CFrame.new(0.4, 10.6, 0.6) * CFrame.Angles(math.rad(40), 0, 0), Vector3.new(0.15, 2, 0.15), detail(P.metal))
	for _, k in { 0.5, 1 } do
		Build.part(m, CFrame.new(Lx / 2, 10 + 1.3 * k, 1.1 * k), Vector3.new(Lx, 0.06, 0.06), detail(P.metal))
	end
end

local function buildJersey(m: Model)
	local Lx = Arch.JerseyLength
	Build.part(m, CFrame.new(Lx / 2, 0.5, 0), Vector3.new(Lx - 0.1, 1, 2.2), P.concrete)
	Build.part(m, CFrame.new(Lx / 2, 1.8, 0), Vector3.new(Lx - 0.1, 1.6, 1.1), P.concrete)
	Build.wedge(m, CFrame.new(Lx / 2, 1.3, 0.83), Vector3.new(Lx - 0.1, 0.6, 0.55), P.concrete).CFrame =
		CFrame.new(Lx / 2, 1.3, 0.83) * CFrame.Angles(0, math.pi, 0)
	Build.wedge(m, CFrame.new(Lx / 2, 1.3, -0.83), Vector3.new(Lx - 0.1, 0.6, 0.55), P.concrete)
end

local UNITS: { [string]: { length: number, builder: Prefab.Builder, cap: ((Instance, CFrame) -> ())? } } = {
	Barrier = {
		length = Arch.BarrierLength,
		builder = buildBarrier,
		cap = function(parent: Instance, cf: CFrame)
			Build.part(parent, cf * CFrame.new(-0.09, 1.75, 0), Vector3.new(0.18, 3.5, 0.18), P.steel)
		end,
	},
	Fence = {
		length = Arch.FenceLength,
		builder = buildFence,
		cap = function(parent: Instance, cf: CFrame)
			Build.part(parent, cf * CFrame.new(-0.4, 5, 0), Vector3.new(0.8, 10, 0.8), P.concrete)
		end,
	},
	Jersey = { length = Arch.JerseyLength, builder = buildJersey },
}

-- Place `count` units of `kind` starting at `cf` (left end), running along cf's +X.
function Arch.Run(parent: Instance, kind: string, cf: CFrame, count: number): Model
	local unit = UNITS[kind]
	local m = Build.model(parent, kind .. "Run")
	for i = 0, count - 1 do
		Prefab.Place(kind, unit.builder, m, cf * CFrame.new(i * unit.length, 0, 0), { name = kind })
	end
	if unit.cap then
		unit.cap(m, cf * CFrame.new(count * unit.length, 0, 0))
	end
	return m
end

------------------------------------------------------------------------
-- Surveillance: camera on a wall bracket, red light blinking.

local function buildCamera(m: Model)
	Build.part(m, CFrame.new(0, 0, 0.1), Vector3.new(0.8, 0.8, 0.2), P.metal)
	Build.part(m, CFrame.new(0, 0, 0.8), Vector3.new(0.25, 0.25, 1.4), detail(P.metal))
	local body = CFrame.new(0, -0.35, 1.6) * CFrame.Angles(math.rad(-25), 0, 0)
	Build.part(m, body, Vector3.new(0.9, 0.8, 1.8), P.steel)
	Build.part(m, body * CFrame.new(0, 0.5, 0.1), Vector3.new(1.1, 0.12, 2.2), detail(P.metal))
	Build.part(m, body * CFrame.new(0, 0, 0.95), Vector3.new(0.6, 0.6, 0.1), detail({ Material = Enum.Material.Glass, Color = Color3.fromRGB(16, 16, 20) }))
	Build.part(m, body * CFrame.new(0.3, 0.25, 0.92), Vector3.new(0.14, 0.14, 0.1), {
		Material = Enum.Material.Neon,
		Color = Color3.fromRGB(220, 30, 24),
		CastShadow = false,
		tags = { "Blinker" },
	})
end

function Arch.Camera(parent: Instance, cf: CFrame): Model
	return Prefab.Place("Camera", buildCamera, parent, cf, { name = "Camera" })
end

-- Long capital banner hung on a facade (cf = top centre on the wall plane).
local function buildBanner(m: Model)
	Build.part(m, CFrame.new(0, 0, L.BANNER), Vector3.new(5.4, 0.3, 0.3), detail(P.metal))
	for _, s in { -1, 1 } do
		Build.part(m, CFrame.new(s * 2.4, 0, L.BANNER / 2), Vector3.new(0.2, 0.2, L.BANNER), detail(P.metal))
	end
	Build.part(m, CFrame.new(0, -11.2, L.BANNER + 0.05), Vector3.new(4.6, 22, 0.1), {
		Material = Enum.Material.Fabric,
		Color = Color3.fromRGB(104, 24, 66),
		CastShadow = true,
	})
	Build.cyl(m, CFrame.new(0, -6, L.BANNER + 0.15) * CFrame.Angles(0, math.rad(90), 0), 0.1, 3, {
		Material = Enum.Material.Metal,
		Color = Color3.fromRGB(150, 118, 54),
		CastShadow = false,
	})
	Build.part(m, CFrame.new(0, -20.6, L.BANNER + 0.12), Vector3.new(4.6, 0.8, 0.05), {
		Material = Enum.Material.Fabric,
		Color = Color3.fromRGB(96, 124, 34),
		CastShadow = false,
	})
end

function Arch.Banner(parent: Instance, cf: CFrame): Model
	return Prefab.Place("FacadeBanner", buildBanner, parent, cf, { name = "Banner" })
end

-- Enforcer booth: concrete pillbox with slit windows, a steel door and a warning light.
local function buildBooth(m: Model)
	Build.part(m, CFrame.new(0, 0.3, 0), Vector3.new(6.4, 0.6, 6.4), P.concreteDark)
	Build.part(m, CFrame.new(0, 4.6, 0), Vector3.new(5, 8, 5), P.concrete)
	Build.part(m, CFrame.new(0, 8.9, 0), Vector3.new(6.4, 0.6, 6.4), P.concreteDark)
	for _, f in { 0, 90, 180, 270 } do
		local plane = CFrame.Angles(0, math.rad(f), 0) * CFrame.new(0, 0, 2.5)
		Build.part(m, plane * CFrame.new(0, 6.4, 0), Vector3.new(3.4, 0.8, L.GLASS * 2), {
			Material = Enum.Material.Glass,
			Color = Color3.fromRGB(30, 34, 34),
			CastShadow = false,
		})
		proud(m, plane, 0, 5.85, 3.9, 0.3, L.SILL, P.concreteLight)
	end
	proud(m, CFrame.new(0, 0, 2.5), 0, 3.6, 2.2, 6, 0.2, P.steel)
	local lamp = Build.part(m, CFrame.new(0, 9.6, 0), Vector3.new(0.8, 0.8, 0.8), {
		Material = Enum.Material.Neon,
		Color = Color3.fromRGB(200, 34, 26),
		CastShadow = false,
		tags = { "Blinker" },
	})
	Build.light(lamp, "PointLight", { Range = 12, Brightness = 1, Color = Color3.fromRGB(255, 50, 40) })
	local sign = proud(m, CFrame.new(0, 0, 2.5), 0, 7.6, 4, 0.9, 0.1, { Color = Color3.fromRGB(176, 166, 140), CastShadow = false })
	Build.sign(sign, Enum.NormalId.Back, "ENFORCER POST", { TextColor3 = Color3.fromRGB(30, 26, 24), Font = Enum.Font.GothamBold })
end

function Arch.Booth(parent: Instance, cf: CFrame): Model
	return Prefab.Place("Booth", buildBooth, parent, cf, { name = "EnforcerPost" })
end

------------------------------------------------------------------------
-- Archetype: barracks (single-storey corrugated workers' housing)

local function buildBarracks(m: Model, length: number, variant: number)
	local Len, D, H = length, 14, 9
	local PL = 1.2
	local rng = Random.new(variant * 31 + length)
	local wall = P.rust -- corrugated iron (the texture carries the ribs)
	Build.part(m, CFrame.new(0, PL / 2, 0), Vector3.new(Len + 1, PL, D + 1), P.concreteDark)
	Build.part(m, CFrame.new(0, PL + H / 2, 0), Vector3.new(Len, H, D), wall)
	-- Concrete frame: corner posts and a base course
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			Build.part(m, CFrame.new(sx * (Len / 2 - 0.3), PL + H / 2, sz * (D / 2 - 0.3)), Vector3.new(1.2, H, 1.2), P.concrete)
		end
	end
	Build.part(m, CFrame.new(0, PL + 0.5, 0), Vector3.new(Len + L.BAND, 1, D + L.BAND), P.concreteDark)
	-- Gable roof, ridge along X
	local roofH = 4.6
	local ry = PL + H + roofH / 2
	Build.wedge(m, CFrame.new(0, ry, -D / 4 - 0.4), Vector3.new(Len + 2, roofH, D / 2 + 0.8), P.roof)
	Build.wedge(m, CFrame.new(0, ry, D / 4 + 0.4) * CFrame.Angles(0, math.pi, 0), Vector3.new(Len + 2, roofH, D / 2 + 0.8), P.roof)
	Build.part(m, CFrame.new(0, PL + H + roofH + 0.2, 0), Vector3.new(Len + 2, 0.4, 1), detail(P.metal))
	for _, sx in { -1, 1 } do
		Build.wedge(m, CFrame.new(sx * (Len / 2 - 0.25), ry, -D / 4), Vector3.new(0.5, roofH, D / 2), wall)
		Build.wedge(m, CFrame.new(sx * (Len / 2 - 0.25), ry, D / 4) * CFrame.Angles(0, math.pi, 0), Vector3.new(0.5, roofH, D / 2), wall)
	end
	-- Door (front, centre)
	Arch.Entrance(m, CFrame.new(0, PL, D / 2), true, 0.5, PL)
	-- Windows on a 5.5-stud rhythm either side of the door
	for _, s in { -1, 1 } do
		for _, x in { -13.5, -8, 8, 13.5 } do
			local cf = CFrame.new(x, PL + 5, s * D / 2)
			if s < 0 then
				cf = cf * CFrame.Angles(0, math.pi, 0)
			end
			Arch.Window(m, cf, 2.4, 2.4, true)
		end
	end
	-- Stovepipes
	for i = 1, 2 do
		local x = (i - 1.5) * Len * 0.5
		local pipe = Build.vcyl(m, CFrame.new(x, PL + H + roofH + 1.5, -2), 6, 0.9, P.metal)
		Build.vcyl(m, CFrame.new(x, PL + H + roofH + 4.7, -2), 0.4, 1.5, detail(P.metal))
		if rng:NextNumber() < 0.75 then
			local a = Instance.new("Attachment")
			a.Position = Vector3.new(3.2, 0, 0)
			a.Parent = pipe
			Build.smoke(a, {
				Rate = 1,
				Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.4), NumberSequenceKeypoint.new(1, 7) }),
				Lifetime = NumberRange.new(6, 9),
				Speed = NumberRange.new(3, 5),
				EmissionDirection = Enum.NormalId.Right,
			})
		end
	end
end

function Arch.Barracks(parent: Instance, cf: CFrame, accent: Color3, seed: number, number: string): Model
	local variant = seed % 2 + 1
	return Prefab.Place(Prefab.Key("Barracks", { 36, variant }), function(m)
		buildBarracks(m, 36, variant)
	end, parent, cf, { accent = accent, seed = seed, signs = { Number = number }, name = "Barracks", litChance = 0.4 })
end

------------------------------------------------------------------------
-- Archetype: the Hold Authority hall (one per Hold, behind the Calling stage)

Arch.HallSize = Vector3.new(72, 36, 26)

local function buildHall(m: Model)
	local W, H, D = 72, 32, 26
	local PL = 2
	local front = D / 2
	Build.part(m, CFrame.new(0, PL / 2, 0), Vector3.new(W + 8, PL, D + 8), P.concreteDark)
	for i = 1, 3 do
		Build.part(m, CFrame.new(0, PL * (i / 3) / 2, front + 4 + (4 - i) * 1.1), Vector3.new(W + 8, PL * i / 3, 1.1), P.concreteDark)
	end
	Build.part(m, CFrame.new(0, PL + H / 2, 0), Vector3.new(W, H, D), P.concrete)
	-- Attic band with the title
	Build.part(m, CFrame.new(0, PL + H + 2, 0), Vector3.new(W + 2, 4, D + 2), P.concrete)
	local title = role(Build.part(m, CFrame.new(0, PL + H + 2, front + 1.2), Vector3.new(40, 2.6, 0.05), {
		Transparency = 1,
		CanCollide = false,
		CastShadow = false,
		Name = "Title",
	}), "Sign")
	local gui, label = Build.sign(title, Enum.NormalId.Back, "HOLD AUTHORITY", { TextColor3 = Color3.fromRGB(70, 66, 62), Font = Enum.Font.Michroma })
	gui.LightInfluence = 1
	label.TextTransparency = 0
	-- Facade fins with stacked office windows between them
	local finStep = 3.2
	local x = -W / 2 + 2
	while x <= W / 2 - 2 do
		if math.abs(x) > 10 then
			Build.part(m, CFrame.new(x, PL + 3 + (H - 5) / 2, front + 1.1), Vector3.new(1, H - 5, 2.2), P.concreteLight)
			local nx = x + finStep
			if nx <= W / 2 - 2 and math.abs(nx) > 10 then
				for f = 0, 2 do
					local wy = PL + 5 + f * ((H - 8) / 3) + ((H - 8) / 3) / 2
					role(Build.part(m, CFrame.new(x + finStep / 2, wy, front), Vector3.new(finStep - 1, (H - 8) / 3 - 1.2, L.GLASS * 2), {
						Material = Enum.Material.Glass,
						Color = Color3.fromRGB(26, 28, 31),
						CastShadow = false,
						Name = "Window",
					}), "Window")
					Build.part(m, CFrame.new(x + finStep / 2, wy - ((H - 8) / 3) / 2 + 0.3, front + L.SILL / 2), Vector3.new(finStep - 1, 0.6, L.SILL), detail(P.concrete))
				end
			end
		end
		x += finStep
	end
	-- Portal: grand recessed doors (the Herald and the Champions walk out of here onto the stage)
	Build.part(m, CFrame.new(0, PL + 6, front + 0.1), Vector3.new(16, 12, 0.2), { Color = Color3.fromRGB(12, 12, 13), CastShadow = false })
	for _, s in { -1, 1 } do
		role(Build.part(m, CFrame.new(s * 2.1, PL + 5, front + 0.35), Vector3.new(4, 10, 0.2), with(P.accent, { Name = "Door" })), "Accent")
		Build.part(m, CFrame.new(s * 9.4, PL + 8, front + 1.5), Vector3.new(2.8, 16, 3), P.concrete)
	end
	Build.part(m, CFrame.new(0, PL + 16.6, front + 1.5), Vector3.new(21.6, 2.4, 3), P.concrete)
	-- The propaganda screen, mounted above the portal
	local sy = PL + 26
	local screen = Build.part(m, CFrame.new(0, sy, front + 2.7), Vector3.new(34, 13, 0.6), {
		Name = "PropagandaScreen",
		Color = Color3.fromRGB(10, 10, 14),
		tags = { "PropagandaScreen" },
	})
	local sgui, slabel = Build.sign(screen, Enum.NormalId.Back, "AURELION PROVIDES", { TextColor3 = Color3.fromRGB(240, 232, 210), Name = "Slogan" })
	sgui.LightInfluence = 0
	sgui.Brightness = 1.6
	sgui.MaxDistance = 600
	slabel.TextStrokeColor3 = Color3.fromRGB(255, 60, 190)
	slabel.TextStrokeTransparency = 0.4
	Build.light(screen, "SurfaceLight", { Face = Enum.NormalId.Back, Range = 26, Angle = 80, Brightness = 0.8, Color = Color3.fromRGB(190, 230, 160) })
	local gold = { Material = Enum.Material.Metal, Color = Color3.fromRGB(150, 120, 56), Reflectance = 0.1, CastShadow = false }
	Build.part(m, CFrame.new(0, sy + 6.85, front + 2.8), Vector3.new(35.4, 0.7, 0.9), gold)
	Build.part(m, CFrame.new(0, sy - 6.85, front + 2.8), Vector3.new(35.4, 0.7, 0.9), gold)
	Build.part(m, CFrame.new(-17.35, sy, front + 2.8), Vector3.new(0.7, 14.4, 0.9), gold)
	Build.part(m, CFrame.new(17.35, sy, front + 2.8), Vector3.new(0.7, 14.4, 0.9), gold)
	-- The capital's sun, crowning the roof
	local sun = CFrame.new(0, PL + H + 9.5, front - 1)
	Build.cyl(m, sun * CFrame.Angles(0, math.rad(90), 0), 0.6, 6, {
		Material = Enum.Material.Metal,
		Color = Color3.fromRGB(140, 110, 50),
		CastShadow = false,
	})
	for i = 0, 11 do
		Build.part(m, sun * CFrame.Angles(0, 0, math.rad(i * 30)) * CFrame.new(0, 4.6, 0), Vector3.new(0.5, 2.6, 0.4), gold)
	end
	Build.part(m, CFrame.new(0, PL + H + 5, front - 1), Vector3.new(1, 2, 1), detail(P.metal))

	-- Corner pylons with searchlights
	for _, s in { -1, 1 } do
		local px = s * (W / 2 + 3)
		Build.part(m, CFrame.new(px, PL + 22, front - 3), Vector3.new(6, 44, 6), P.concrete)
		Build.part(m, CFrame.new(px, PL + 44.5, front - 3), Vector3.new(7, 1, 7), P.concreteDark)
		for i = 0, 5 do
			Build.part(m, CFrame.new(px, PL + 6 + i * 6.5, front), Vector3.new(1.6, 4, L.GLASS * 2), detail({
				Material = Enum.Material.Glass,
				Color = Color3.fromRGB(26, 28, 31),
			}))
		end
		local lamp = Build.cyl(m, CFrame.new(px, PL + 46, front - 3) * CFrame.Angles(0, math.rad(90 - s * 25), 0) * CFrame.Angles(0, 0, math.rad(15)), 2.4, 2, {
			Material = Enum.Material.Metal,
			Color = Color3.fromRGB(70, 70, 72),
			Name = "Searchlight",
			tags = { "Searchlight" },
		})
		Build.light(lamp, "SpotLight", { Face = Enum.NormalId.Left, Range = 110, Angle = 14, Brightness = 4, Color = Color3.fromRGB(226, 236, 255) })
	end
	-- Roof: masts and the capital's flags
	for _, s in { -1, 1 } do
		Build.vcyl(m, CFrame.new(s * 20, PL + H + 4 + 9, -4), 18, 0.5, P.metal)
		Build.part(m, CFrame.new(s * 20 + 2.6, PL + H + 4 + 15, -4), Vector3.new(5, 3.2, 0.1), {
			Material = Enum.Material.Fabric,
			Color = Color3.fromRGB(104, 24, 66),
			CastShadow = false,
		})
	end
	-- Long capital banners on the facade
	for _, s in { -1, 1 } do
		local bx = s * 22
		Build.part(m, CFrame.new(bx, PL + 18, front + 2.4), Vector3.new(4.4, 24, 0.12), {
			Material = Enum.Material.Fabric,
			Color = Color3.fromRGB(104, 24, 66),
			CastShadow = false,
		})
		Build.part(m, CFrame.new(bx, PL + 7.2, front + 2.42), Vector3.new(4.4, 1.2, 0.1), {
			Material = Enum.Material.Fabric,
			Color = Color3.fromRGB(96, 124, 34),
			CastShadow = false,
		})
		Build.cyl(m, CFrame.new(bx, PL + 24, front + 2.5) * CFrame.Angles(0, math.rad(90), 0), 0.1, 3, {
			Material = Enum.Material.Metal,
			Color = Color3.fromRGB(210, 170, 70),
			CastShadow = false,
		})
		Build.part(m, CFrame.new(bx, PL + 30.2, front + 2.4), Vector3.new(5.2, 0.4, 0.4), detail(P.metal))
	end
	-- Floodlights washing the facade
	for _, s in { -1, 1 } do
		local f = Build.part(m, CFrame.new(s * 28, PL + 0.6, front + 5), Vector3.new(1.6, 1.2, 1.2), detail(P.metal))
		Build.light(f, "SpotLight", { Face = Enum.NormalId.Top, Range = 36, Angle = 50, Brightness = 1.4, Color = Color3.fromRGB(255, 226, 190) })
	end
end

function Arch.Hall(parent: Instance, cf: CFrame, accent: Color3, title: string): Model
	return Prefab.Place("Hall", buildHall, parent, cf, { accent = accent, seed = 7, signs = { Title = title }, name = "HoldAuthority", litChance = 0.18 })
end

------------------------------------------------------------------------
-- Street furniture

local function buildLamp(m: Model)
	Build.part(m, CFrame.new(0, 0.8, 0), Vector3.new(1.3, 1.6, 1.3), P.concreteDark)
	Build.part(m, CFrame.new(0, 6, 0), Vector3.new(0.55, 9, 0.55), P.metal)
	Build.part(m, CFrame.new(0, 12.5, 0), Vector3.new(0.4, 4, 0.4), P.metal)
	Build.strut(m, Vector3.new(0, 14.2, 0), Vector3.new(0, 14.6, 3.4), 0.32, P.metal)
	Build.part(m, CFrame.new(0, 14.6, 3.6) * CFrame.Angles(math.rad(-6), 0, 0), Vector3.new(1.3, 0.5, 2.4), P.metal)
	local bulb = Build.part(m, CFrame.new(0, 14.28, 3.6) * CFrame.Angles(math.rad(-6), 0, 0), Vector3.new(1, 0.15, 1.9), {
		Material = Enum.Material.Neon,
		Color = Color3.fromRGB(255, 170, 90),
		CastShadow = false,
		Name = "Bulb",
	})
	Build.light(bulb, "SpotLight", { Face = Enum.NormalId.Bottom, Range = 24, Angle = 120, Brightness = 1.5, Color = Color3.fromRGB(255, 176, 100) })
end

function Arch.Lamp(parent: Instance, cf: CFrame, flicker: boolean?): Model
	local m = Prefab.Place("StreetLamp", buildLamp, parent, cf, { name = "StreetLamp" })
	if flicker then
		local bulb = m:FindFirstChild("Bulb")
		local light = bulb and bulb:FindFirstChildWhichIsA("Light")
		if light then
			Build.tag(light, "Flicker")
		end
	end
	return m
end

local function buildBench(m: Model)
	for _, x in { -2.2, 2.2 } do
		Build.part(m, CFrame.new(x, 0.9, 0), Vector3.new(0.5, 1.8, 1.8), P.concreteDark)
	end
	Build.part(m, CFrame.new(0, 1.9, 0), Vector3.new(5.6, 0.3, 1.8), P.timber)
	Build.part(m, CFrame.new(0, 2.9, -0.8), Vector3.new(5.6, 1.2, 0.25), P.timber)
end

function Arch.Bench(parent: Instance, cf: CFrame): Model
	return Prefab.Place("Bench", buildBench, parent, cf, { name = "Bench" })
end

------------------------------------------------------------------------
-- Ground: roads, sidewalks, paving (all slabs sit on terrain at y = 0)

-- Road: top surface at y = 0.25.
function Arch.Road(parent: Instance, cf: CFrame, width: number, length: number)
	Build.part(parent, cf * CFrame.new(0, 0.05, 0), Vector3.new(width, 0.4, length), P.asphalt)
end

-- Sidewalk with a curb: top at y = 0.85.
function Arch.Sidewalk(parent: Instance, cf: CFrame, width: number, length: number)
	Build.part(parent, cf * CFrame.new(0, 0.35, 0), Vector3.new(width, 1, length), P.pavement)
end

-- Cobbled plaza: top at y = 0.85.
function Arch.Plaza(parent: Instance, cf: CFrame, width: number, length: number)
	Build.part(parent, cf * CFrame.new(0, 0.35, 0), Vector3.new(width, 1, length), P.cobble)
end

return Arch
