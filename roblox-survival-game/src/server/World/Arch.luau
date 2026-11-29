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

local Arch = {}

Arch.BAY = 6
Arch.STOREY = 10
Arch.PLINTH = 1.2

local function sw(material: Enum.Material, r: number, g: number, b: number): { [string]: any }
	return { Material = material, Color = Color3.fromRGB(r, g, b) }
end

-- The shared palette. Kept small on purpose: the towns read as one place.
local P = {
	concrete = sw(Enum.Material.Concrete, 102, 99, 94),
	concreteDark = sw(Enum.Material.Concrete, 74, 72, 69),
	concreteLight = sw(Enum.Material.Concrete, 116, 112, 105),
	brick = sw(Enum.Material.Brick, 78, 53, 46),
	render = sw(Enum.Material.Plaster, 106, 99, 88),
	metal = sw(Enum.Material.Metal, 50, 50, 52),
	rust = sw(Enum.Material.CorrodedMetal, 100, 76, 60),
	roof = sw(Enum.Material.Slate, 50, 50, 52),
	timber = sw(Enum.Material.WoodPlanks, 84, 66, 50),
	accent = sw(Enum.Material.SmoothPlastic, 150, 90, 56),
	pavement = sw(Enum.Material.Pavement, 104, 101, 96),
	asphalt = sw(Enum.Material.Asphalt, 50, 50, 52),
	cobble = sw(Enum.Material.Cobblestone, 88, 84, 79),
}
Arch.Palette = P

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

------------------------------------------------------------------------
-- Modules (cf = centre of the opening on the wall plane, facing +Z)

-- Recessed window: glass, mullion, transom, jambs, sill, lintel.
function Arch.Window(m: Instance, cf: CFrame, w: number, h: number, full: boolean)
	role(Build.part(m, cf * CFrame.new(0, 0, 0.03), Vector3.new(w, h, 0.1), {
		Material = Enum.Material.Glass,
		Color = Color3.fromRGB(26, 28, 31),
		CastShadow = false,
		Name = "Window",
	}), "Window")
	Build.part(m, cf * CFrame.new(0, -h / 2 - 0.18, 0.3), Vector3.new(w + 0.8, 0.36, 0.7), detail(P.concreteLight))
	if full then
		Build.part(m, cf * CFrame.new(0, 0, 0.12), Vector3.new(0.16, h, 0.1), detail(P.metal))
		Build.part(m, cf * CFrame.new(0, h * 0.22, 0.12), Vector3.new(w, 0.16, 0.1), detail(P.metal))
		Build.part(m, cf * CFrame.new(0, h / 2 + 0.24, 0.16), Vector3.new(w + 0.8, 0.48, 0.42), detail(P.concreteLight))
		for _, s in { -1, 1 } do
			Build.part(m, cf * CFrame.new(s * (w / 2 + 0.16), 0, 0.14), Vector3.new(0.32, h, 0.38), detail(P.concrete))
		end
	end
end

-- Barred ground-floor window.
function Arch.BarredWindow(m: Instance, cf: CFrame, w: number, h: number)
	Arch.Window(m, cf, w, h, false)
	for i = 1, 4 do
		Build.part(m, cf * CFrame.new(-w / 2 + i * w / 5, 0, 0.22), Vector3.new(0.12, h, 0.12), detail(P.metal))
	end
	Build.part(m, cf * CFrame.new(0, h / 2 + 0.2, 0.18), Vector3.new(w + 0.4, 0.4, 0.4), detail(P.concrete))
end

-- Recessed entrance with accent doors, concrete canopy and a lamp.
function Arch.Entrance(m: Instance, cf: CFrame, lampLight: boolean)
	Build.part(m, cf * CFrame.new(0, 3.6, 0.02), Vector3.new(4.2, 7.2, 0.1), { Color = Color3.fromRGB(14, 14, 15), CastShadow = false })
	for _, s in { -1, 1 } do
		role(Build.part(m, cf * CFrame.new(s * 0.92, 3.3, 0.1), Vector3.new(1.76, 6.6, 0.16), with(P.accent, { Name = "Door" })), "Accent")
		Build.part(m, cf * CFrame.new(s * 0.92, 4.6, 0.2), Vector3.new(1.1, 1.6, 0.05), detail({ Material = Enum.Material.Glass, Color = Color3.fromRGB(40, 40, 38) }))
		Build.part(m, cf * CFrame.new(s * 2.45, 3.8, 0.3), Vector3.new(0.7, 7.6, 0.7), P.concrete)
	end
	Build.part(m, cf * CFrame.new(0, 7.85, 0.3), Vector3.new(5.6, 0.7, 0.7), P.concrete)
	Build.part(m, cf * CFrame.new(0, 8.6, 1.4), Vector3.new(6.4, 0.45, 2.8), P.concreteDark)
	for _, s in { -1, 1 } do
		Build.strut(m, (cf * CFrame.new(s * 2.8, 8.8, 2.6)).Position, (cf * CFrame.new(s * 2.8, 11.2, 0.1)).Position, 0.12, detail(P.metal))
	end
	local lamp = Build.part(m, cf * CFrame.new(0, 8.25, 1.6), Vector3.new(1, 0.25, 0.6), {
		Material = Enum.Material.Neon,
		Color = Color3.fromRGB(255, 184, 110),
		CastShadow = false,
		Name = "DoorLamp",
	})
	if lampLight then
		Build.light(lamp, "PointLight", { Range = 13, Brightness = 1.1, Color = Color3.fromRGB(255, 180, 110) })
	end
	local num = role(Build.part(m, cf * CFrame.new(2.45, 6.2, 0.67), Vector3.new(0.6, 0.6, 0.04), {
		Color = Color3.fromRGB(200, 190, 160),
		CastShadow = false,
		Name = "Number",
	}), "Sign")
	Build.sign(num, Enum.NormalId.Back, "", { TextColor3 = Color3.fromRGB(30, 26, 22), Font = Enum.Font.GothamBold })
	-- Step
	Build.part(m, cf * CFrame.new(0, -Arch.PLINTH + 0.3, 1.2), Vector3.new(5.4, 0.6, 1.6), P.concreteDark)
end

-- Shopfront: lit window, frame, half-drawn shutter, fascia sign and accent awning.
function Arch.Shopfront(m: Instance, cf: CFrame, signName: string, open: boolean)
	local W = Arch.BAY - 1.2
	Build.part(m, cf * CFrame.new(0, 0.9, 0.1), Vector3.new(W, 1.8, 0.3), P.concreteDark)
	local glass = Build.part(m, cf * CFrame.new(0, 3.9, 0.04), Vector3.new(W - 0.4, 4.2, 0.1), {
		Material = if open then Enum.Material.Neon else Enum.Material.Glass,
		Color = if open then Color3.fromRGB(118, 82, 48) else Color3.fromRGB(28, 30, 32),
		CastShadow = false,
	})
	glass.Transparency = if open then 0.15 else 0.05
	for _, x in { -W / 2 + 0.1, W / 2 - 0.1 } do
		Build.part(m, cf * CFrame.new(x, 3.9, 0.15), Vector3.new(0.25, 4.6, 0.25), detail(P.metal))
	end
	Build.part(m, cf * CFrame.new(0, 1.85, 0.2), Vector3.new(W, 0.2, 0.4), detail(P.metal))
	-- shutter (ribbed), lower on closed shops
	local drop = if open then 1.4 else 4.3
	for i = 0, math.floor(drop / 0.36) do
		Build.part(m, cf * CFrame.new(0, 6.0 - i * 0.36, 0.22), Vector3.new(W - 0.3, 0.3, 0.12), detail(P.rust))
	end
	local fascia = role(Build.part(m, cf * CFrame.new(0, 7.1, 0.25), Vector3.new(W + 0.6, 1.3, 0.3), with(P.metal, { Name = signName })), "Sign")
	local _, label = Build.sign(fascia, Enum.NormalId.Back, "", {
		TextColor3 = Color3.fromRGB(226, 214, 186),
		Font = Enum.Font.Michroma,
	})
	label.TextScaled = true
	role(Build.part(m, cf * CFrame.new(0, 6.25, 1.2) * CFrame.Angles(math.rad(22), 0, 0), Vector3.new(W + 0.4, 0.15, 2.6), {
		Material = Enum.Material.Fabric,
		Color = P.accent.Color,
		CastShadow = true,
	}), "Accent")
	if open then
		local inside = Build.part(m, cf * CFrame.new(0, 4.5, -1.5), Vector3.new(0.2, 0.2, 0.2), { Transparency = 1, CanCollide = false })
		Build.light(inside, "PointLight", { Range = 11, Brightness = 0.8, Color = Color3.fromRGB(255, 190, 120) })
	end
end

-- Small iron balcony under a window.
function Arch.Balcony(m: Instance, cf: CFrame)
	Build.part(m, cf * CFrame.new(0, 0, 0.8), Vector3.new(3.8, 0.3, 1.6), P.concreteDark)
	Build.part(m, cf * CFrame.new(0, 2.6, 1.55), Vector3.new(3.8, 0.14, 0.14), detail(P.metal))
	for i = 0, 6 do
		Build.part(m, cf * CFrame.new(-1.8 + i * 0.6, 1.35, 1.55), Vector3.new(0.1, 2.5, 0.1), detail(P.metal))
	end
	for _, s in { -1, 1 } do
		Build.part(m, cf * CFrame.new(s * 1.85, 1.35, 0.8), Vector3.new(0.1, 2.5, 1.5), detail(with(P.metal, { Transparency = 0.6 })))
	end
end

-- Rooftop clutter on a flat roof of size w x d whose surface is at local y = 0.
function Arch.RoofKit(m: Instance, cf: CFrame, w: number, d: number, rng: Random)
	-- Water tank on legs
	local tx = rng:NextNumber(-w / 2 + 5, w / 2 - 5)
	local tz = rng:NextNumber(-d / 2 + 4, d / 2 - 4)
	local tank = cf * CFrame.new(tx, 0, tz)
	for _, c in { { -1.8, -1.8 }, { 1.8, -1.8 }, { 1.8, 1.8 }, { -1.8, 1.8 } } do
		Build.part(m, tank * CFrame.new(c[1], 2, c[2]), Vector3.new(0.4, 4, 0.4), detail(P.metal))
	end
	Build.vcyl(m, tank * CFrame.new(0, 7, 0), 6, 5.4, P.rust)
	Build.vcyl(m, tank * CFrame.new(0, 10.3, 0), 0.6, 5.8, P.metal)
	Build.part(m, tank * CFrame.new(0, 4.1, 0), Vector3.new(4.6, 0.25, 4.6), detail(P.metal))
	-- Chimney stacks
	for _ = 1, rng:NextInteger(2, 3) do
		local x = rng:NextNumber(-w / 2 + 2, w / 2 - 2)
		local z = if rng:NextNumber() < 0.5 then -d / 2 + 1.6 else d / 2 - 1.6
		if math.abs(x - tx) > 5 then
			local h = rng:NextNumber(3.5, 5.5)
			Build.part(m, cf * CFrame.new(x, h / 2, z), Vector3.new(2.2, h, 1.8), P.brick)
			Build.part(m, cf * CFrame.new(x, h + 0.2, z), Vector3.new(2.6, 0.4, 2.2), detail(P.concreteDark))
			for _, dx in { -0.5, 0.5 } do
				Build.vcyl(m, cf * CFrame.new(x + dx, h + 0.8, z), 0.9, 0.5, detail(P.concreteDark))
			end
		end
	end
	-- Vent boxes and a stair hut
	for _ = 1, rng:NextInteger(1, 3) do
		Build.part(m, cf * CFrame.new(rng:NextNumber(-w / 2 + 3, w / 2 - 3), 0.8, rng:NextNumber(-d / 2 + 2, d / 2 - 2)), Vector3.new(2, 1.6, 1.4), detail(P.metal))
	end
	local hx = if tx > 0 then -w / 2 + 4 else w / 2 - 4
	Build.part(m, cf * CFrame.new(hx, 1.6, 0), Vector3.new(4.4, 3.2, 4), P.concreteDark)
	Build.part(m, cf * CFrame.new(hx, 1.3, 2.02), Vector3.new(1.8, 2.6, 0.1), detail(P.metal))
	-- Radio mast on some roofs
	if rng:NextNumber() < 0.5 then
		local mx = rng:NextNumber(-w / 4, w / 4)
		Build.vcyl(m, cf * CFrame.new(mx, 6, -d / 4), 12, 0.25, detail(P.metal))
		for i = 1, 3 do
			Build.part(m, cf * CFrame.new(mx, 4 + i * 2.4, -d / 4), Vector3.new(2.8 - i * 0.6, 0.1, 0.1), detail(P.metal))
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
	ground: { string }?, -- per bay: "door" | "shop" | "shut" | "window" | "blank"
	variant: number?, -- roof/balcony variation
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

	Build.part(m, CFrame.new(0, PL / 2, 0), Vector3.new(W + 0.8, PL, D + 0.8), P.concreteDark)
	Build.part(m, CFrame.new(0, PL + H / 2, 0), Vector3.new(W, H, D), wall)
	Build.part(m, CFrame.new(0, PL + S / 2, 0), Vector3.new(W + 0.3, S, D + 0.3), P.concreteDark)
	for k = 1, F - 1 do
		Build.part(m, CFrame.new(0, PL + k * S, 0), Vector3.new(W + 0.7, 0.7, D + 0.7), P.concrete)
	end
	local top = PL + H
	Build.part(m, CFrame.new(0, top + 0.5, 0), Vector3.new(W + 1.4, 1, D + 1.4), P.concrete)
	Build.part(m, CFrame.new(0, top + 1.02, 0), Vector3.new(W, 0.1, D), detail(P.roof))
	for _, s in { -1, 1 } do
		Build.part(m, CFrame.new(0, top + 1.8, s * (D / 2 + 0.4)), Vector3.new(W + 1.4, 1.6, 0.6), P.concrete)
		Build.part(m, CFrame.new(s * (W / 2 + 0.4), top + 1.8, 0), Vector3.new(0.6, 1.6, D + 0.2), P.concrete)
	end

	-- Pilasters between bays on the front, upper storeys
	for i = 0, o.bays do
		local x = -W / 2 + i * B
		local edge = i == 0 or i == o.bays
		Build.part(m, CFrame.new(x, PL + S + (H - S) / 2, front + 0.2), Vector3.new(if edge then 1.4 else 0.9, H - S, 0.4), P.concrete)
	end

	-- Upper windows, front (full detail) and back (simple)
	for f = 2, F do
		local y = PL + (f - 1) * S + 5.2
		for b = 1, o.bays do
			local x = -W / 2 + (b - 0.5) * B
			Arch.Window(m, CFrame.new(x, y, front), 2.8, 4.8, true)
			Arch.Window(m, CFrame.new(x, y, -front) * CFrame.Angles(0, math.pi, 0), 2.6, 4.4, false)
			if rng:NextNumber() < 0.16 then
				Arch.Balcony(m, CFrame.new(x, y - 2.6, front + 0.15))
			end
		end
	end

	-- Ground storey
	local ground = o.ground or {}
	local doorN, shopN = 0, 0
	for b = 1, o.bays do
		local x = -W / 2 + (b - 0.5) * B
		local kind = ground[b] or "window"
		local cf = CFrame.new(x, PL, front + 0.15)
		if kind == "door" then
			doorN += 1
			Arch.Entrance(m, cf, doorN == 1)
		elseif kind == "shop" or kind == "shut" then
			shopN += 1
			Arch.Shopfront(m, cf, "Shop" .. b, kind == "shop")
		elseif kind == "window" then
			Arch.BarredWindow(m, cf * CFrame.new(0, 5, 0), 2.4, 2.8)
		end
		Arch.BarredWindow(m, CFrame.new(x, PL + 5, -front - 0.15) * CFrame.Angles(0, math.pi, 0), 2.2, 2.6)
	end

	-- Side walls: drainpipes and a painted block number
	for _, s in { -1, 1 } do
		Build.vcyl(m, CFrame.new(s * (W / 2 + 0.35), (top + 1) / 2, front - 0.8), top + 1, 0.5, detail(P.metal))
		Build.part(m, CFrame.new(s * (W / 2 + 0.35), top - 0.4, front - 0.8), Vector3.new(0.9, 0.9, 0.9), detail(P.metal))
	end
	local side = role(Build.part(m, CFrame.new(-W / 2 - 0.06, PL + S + (H - S) * 0.6, 0), Vector3.new(0.05, 7, 7), {
		Transparency = 1,
		CanCollide = false,
		CastShadow = false,
		Name = "Block",
	}), "Sign")
	local gui, label = Build.sign(side, Enum.NormalId.Left, "", { TextColor3 = Color3.fromRGB(200, 192, 176), Font = Enum.Font.Michroma })
	gui.LightInfluence = 1
	label.TextTransparency = 0.25

	-- Grime: soot under the cornice, street dirt along the base, rain stains under some sills.
	local soot = { Color = Color3.fromRGB(30, 27, 25), Transparency = 0.45, CastShadow = false, CanCollide = false, Material = Enum.Material.Concrete }
	Build.part(m, CFrame.new(0, top - 0.9, 0), Vector3.new(W + 0.08, 1.8, D + 0.08), soot)
	Build.part(m, CFrame.new(0, PL + 0.9, 0), Vector3.new(W + 0.4, 1.8, D + 0.4), with(soot, { Transparency = 0.55 }))
	for f = 2, F do
		for b = 1, o.bays do
			if rng:NextNumber() < 0.3 then
				local x = -W / 2 + (b - 0.5) * B + rng:NextNumber(-0.6, 0.6)
				local y = PL + (f - 1) * S + 5.2 - 2.4 - 1.9
				Build.part(m, CFrame.new(x, y, front + 0.03), Vector3.new(rng:NextNumber(0.5, 1.2), 3.4, 0.05), with(soot, { Transparency = 0.6 }))
			end
		end
	end

	Arch.RoofKit(m, CFrame.new(0, top + 1.05, 0), W, D, rng)
end

-- Place a tenement. `signs` may name: Shop<bay> (fascia text), Number (door plate), Block (side wall).
function Arch.Tenement(parent: Instance, cf: CFrame, o: TenementOptions, accent: Color3, seed: number, signs: { [string]: string }?): Model
	local key = Prefab.Key("Tenement", { o.bays, o.floors, o.depth or 12, o.wall or "brick", table.concat(o.ground or {}, "."), o.variant or 1 })
	return Prefab.Place(key, function(m)
		buildTenement(m, o)
	end, parent, cf, { accent = accent, seed = seed, signs = signs, name = "Tenement", litChance = 0.3 })
end

function Arch.TenementSize(o: TenementOptions): Vector3
	return Vector3.new(o.bays * Arch.BAY, Arch.PLINTH + o.floors * Arch.STOREY + 2.6, o.depth or 12)
end

------------------------------------------------------------------------
-- Archetype: barracks (single-storey corrugated workers' housing)

local function buildBarracks(m: Model, length: number, variant: number)
	local L, D, H = length, 14, 9
	local PL = 1.2
	local rng = Random.new(variant * 31 + length)
	local wall = P.rust
	Build.part(m, CFrame.new(0, PL / 2, 0), Vector3.new(L + 1, PL, D + 1), P.concreteDark)
	Build.part(m, CFrame.new(0, PL + H / 2, 0), Vector3.new(L, H, D), wall)
	-- Ribbed cladding on both long walls
	for x = -L / 2 + 1.5, L / 2 - 1.5, 1.5 do
		for _, s in { -1, 1 } do
			Build.part(m, CFrame.new(x, PL + H / 2, s * (D / 2 + 0.1)), Vector3.new(0.35, H, 0.2), detail(wall))
		end
	end
	-- Concrete corner posts and a sill band
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			Build.part(m, CFrame.new(sx * L / 2, PL + H / 2, sz * D / 2), Vector3.new(0.9, H, 0.9), P.concrete)
		end
	end
	Build.part(m, CFrame.new(0, PL + 0.4, 0), Vector3.new(L + 0.4, 0.8, D + 0.4), P.concreteDark)
	-- Gable roof, ridge along X
	local roofH = 4.6
	local ry = PL + H + roofH / 2
	Build.wedge(m, CFrame.new(0, ry, -D / 4 - 0.4), Vector3.new(L + 1.8, roofH, D / 2 + 0.8), P.roof)
	Build.wedge(m, CFrame.new(0, ry, D / 4 + 0.4) * CFrame.Angles(0, math.pi, 0), Vector3.new(L + 1.8, roofH, D / 2 + 0.8), P.roof)
	Build.part(m, CFrame.new(0, PL + H + roofH + 0.1, 0), Vector3.new(L + 1.8, 0.35, 0.8), detail(P.metal))
	for _, sx in { -1, 1 } do
		Build.wedge(m, CFrame.new(sx * L / 2, ry - 0.1, -D / 4), Vector3.new(0.5, roofH - 0.2, D / 2), wall)
		Build.wedge(m, CFrame.new(sx * L / 2, ry - 0.1, D / 4) * CFrame.Angles(0, math.pi, 0), Vector3.new(0.5, roofH - 0.2, D / 2), wall)
	end
	-- Door (front, centre) with porch
	Arch.Entrance(m, CFrame.new(0, PL, D / 2 + 0.2), true)
	-- Windows
	for _, s in { -1, 1 } do
		for _, x in { -13, -7.5, 7.5, 13 } do
			if math.abs(x) < L / 2 - 2 then
				local cf = CFrame.new(x, PL + 5, s * (D / 2 + 0.2))
				if s < 0 then
					cf = cf * CFrame.Angles(0, math.pi, 0)
				end
				Arch.Window(m, cf, 2.4, 2.4, true)
			end
		end
	end
	-- Stovepipes
	for i = 1, 2 do
		local x = (i - 1.5) * L * 0.5
		local pipe = Build.vcyl(m, CFrame.new(x, PL + H + roofH + 1.5, -2), 6, 0.9, P.metal)
		Build.vcyl(m, CFrame.new(x, PL + H + roofH + 4.6, -2), 0.4, 1.5, detail(P.metal))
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
	local title = role(Build.part(m, CFrame.new(0, PL + H + 2, front + 1.02), Vector3.new(40, 2.6, 0.05), {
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
					role(Build.part(m, CFrame.new(x + finStep / 2, wy, front + 0.06), Vector3.new(finStep - 1, (H - 8) / 3 - 1.2, 0.1), {
						Material = Enum.Material.Glass,
						Color = Color3.fromRGB(26, 28, 31),
						CastShadow = false,
						Name = "Window",
					}), "Window")
					Build.part(m, CFrame.new(x + finStep / 2, wy - ((H - 8) / 3) / 2 + 0.3, front + 0.3), Vector3.new(finStep - 1, 0.6, 0.6), detail(P.concrete))
				end
			end
		end
		x += finStep
	end
	-- Portal: grand recessed doors (the Herald and the Champions walk out of here onto the stage)
	Build.part(m, CFrame.new(0, PL + 6, front + 0.05), Vector3.new(16, 12, 0.1), { Color = Color3.fromRGB(12, 12, 13), CastShadow = false })
	for _, s in { -1, 1 } do
		role(Build.part(m, CFrame.new(s * 2.1, PL + 5, front + 0.15), Vector3.new(4, 10, 0.2), with(P.accent, { Name = "Door" })), "Accent")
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
	local sgui, slabel = Build.sign(screen, Enum.NormalId.Back, "AURELION PROVIDES", { TextColor3 = Color3.fromRGB(170, 255, 40), Name = "Slogan" })
	sgui.LightInfluence = 0
	sgui.Brightness = 1.6
	sgui.MaxDistance = 600
	slabel.TextStrokeColor3 = Color3.fromRGB(255, 60, 190)
	slabel.TextStrokeTransparency = 0.4
	Build.light(screen, "SurfaceLight", { Face = Enum.NormalId.Back, Range = 26, Angle = 80, Brightness = 0.8, Color = Color3.fromRGB(190, 230, 160) })
	local gold = { Material = Enum.Material.Metal, Color = Color3.fromRGB(196, 158, 66), Reflectance = 0.2, CastShadow = false }
	Build.part(m, CFrame.new(0, sy + 6.85, front + 2.8), Vector3.new(35.4, 0.7, 0.9), gold)
	Build.part(m, CFrame.new(0, sy - 6.85, front + 2.8), Vector3.new(35.4, 0.7, 0.9), gold)
	Build.part(m, CFrame.new(-17.35, sy, front + 2.8), Vector3.new(0.7, 14.4, 0.9), gold)
	Build.part(m, CFrame.new(17.35, sy, front + 2.8), Vector3.new(0.7, 14.4, 0.9), gold)
	-- The capital's sun, crowning the roof
	local sun = CFrame.new(0, PL + H + 9.5, front - 1)
	Build.cyl(m, sun * CFrame.Angles(0, math.rad(90), 0), 0.6, 6, {
		Material = Enum.Material.Neon,
		Color = Color3.fromRGB(150, 118, 40),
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
			Build.part(m, CFrame.new(px, PL + 6 + i * 6.5, front + 0.05), Vector3.new(1.6, 4, 0.1), detail({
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
			Color = Color3.fromRGB(190, 50, 140),
			CastShadow = false,
		})
	end
	-- Long capital banners on the facade
	for _, s in { -1, 1 } do
		local bx = s * 19
		Build.part(m, CFrame.new(bx, PL + 18, front + 2.4), Vector3.new(4.4, 24, 0.12), {
			Material = Enum.Material.Fabric,
			Color = Color3.fromRGB(176, 46, 132),
			CastShadow = false,
		})
		Build.part(m, CFrame.new(bx, PL + 7.2, front + 2.42), Vector3.new(4.4, 1.2, 0.1), {
			Material = Enum.Material.Fabric,
			Color = Color3.fromRGB(140, 200, 40),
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
