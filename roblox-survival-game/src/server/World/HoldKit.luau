--!strict
-- HoldKit: the set pieces every Hold shares (square, Calling stage, Pact Stone, ration office,
-- Viewing screen, bunkhouses, station, fences, towers, lamps, props).
--
-- Conventions:
--   * Every piece takes a CFrame `cf` at its base, on the ground. Its FRONT faces cf's +Z.
--   * Signs on +Z faces use Enum.NormalId.Back (the +Z face of a part).
--   * Colours/materials come from the Theme palette, plus the Hold's accent.

local Build = require(script.Parent.Build)
local Holds = require(game:GetService("ReplicatedStorage").Shared.Holds)

type HoldInfo = Holds.HoldInfo

local HoldKit = {}

local FRONT = Enum.NormalId.Back -- the +Z face

local function dim(c: Color3, f: number): Color3
	return Color3.new(c.R * f, c.G * f, c.B * f)
end
HoldKit.dim = dim

------------------------------------------------------------------------
-- Small props

function HoldKit.Lamp(parent: Instance, cf: CFrame, flicker: boolean?): Model
	local pal = Build.palette()
	local m = Build.model(parent, "Lamp", Enum.ModelStreamingMode.Atomic)
	local at = Build.frame(cf)
	Build.part(m, at(0, 0.5, 0), Vector3.new(1.6, 1, 1.6), { swatch = pal.concrete })
	Build.vcyl(m, at(0, 7.5, 0), 14, 0.5, { swatch = pal.darkMetal })
	Build.strut(m, at(0, 14.2, 0).Position, at(0, 14.8, 2.8).Position, 0.3, { swatch = pal.darkMetal })
	local housing = Build.part(m, at(0, 14.6, 3.2), Vector3.new(1.4, 0.6, 1.4), { swatch = pal.darkMetal })
	local bulb = Build.part(m, at(0, 14.2, 3.2), Vector3.new(1, 0.2, 1), {
		Material = Enum.Material.Neon,
		Color = pal.lamp,
		CastShadow = false,
		CanCollide = false,
	})
	Build.light(bulb, "SpotLight", {
		Face = Enum.NormalId.Bottom,
		Range = 26,
		Angle = 110,
		Brightness = 1.6,
		Color = pal.lamp,
		tags = if flicker then { "Flicker" } else nil,
	})
	if flicker then
		Build.tag(bulb, "FlickerBulb")
	end
	housing.CastShadow = false
	return m
end

function HoldKit.Crate(parent: Instance, cf: CFrame, size: number?): Part
	local pal = Build.palette()
	local s = size or 3
	local c = Build.part(parent, cf * CFrame.new(0, s / 2, 0), Vector3.one * s, { swatch = pal.planks })
	-- banding
	Build.part(parent, cf * CFrame.new(0, s / 2, 0), Vector3.new(s + 0.08, s * 0.14, s + 0.08), {
		swatch = pal.darkMetal,
		CastShadow = false,
	})
	return c
end

function HoldKit.Barrel(parent: Instance, cf: CFrame, color: Color3?): Part
	local pal = Build.palette()
	local b = Build.vcyl(parent, cf * CFrame.new(0, 1.6, 0), 3.2, 2.2, {
		Material = Enum.Material.CorrodedMetal,
		Color = color or pal.rust.color,
	})
	Build.vcyl(parent, cf * CFrame.new(0, 1.0, 0), 0.15, 2.3, { swatch = pal.darkMetal, CastShadow = false })
	Build.vcyl(parent, cf * CFrame.new(0, 2.2, 0), 0.15, 2.3, { swatch = pal.darkMetal, CastShadow = false })
	return b
end

function HoldKit.FireBarrel(parent: Instance, cf: CFrame): Model
	local pal = Build.palette()
	local m = Build.model(parent, "FireBarrel", Enum.ModelStreamingMode.Atomic)
	HoldKit.Barrel(m, cf, Color3.fromRGB(60, 52, 48))
	local coals = Build.part(m, cf * CFrame.new(0, 3.1, 0), Vector3.new(1.8, 0.2, 1.8), {
		Material = Enum.Material.Neon,
		Color = pal.fireGlow,
		CanCollide = false,
		CastShadow = false,
	})
	coals.Shape = Enum.PartType.Cylinder
	coals.CFrame = cf * CFrame.new(0, 3.1, 0) * CFrame.Angles(0, 0, math.rad(90))
	coals.Size = Vector3.new(0.2, 1.8, 1.8)
	local fire = Instance.new("Fire")
	fire.Size = 3
	fire.Heat = 7
	fire.Color = Color3.fromRGB(255, 140, 60)
	fire.SecondaryColor = Color3.fromRGB(150, 40, 10)
	fire.Parent = coals
	Build.embers(coals, { Rate = 3 })
	Build.light(coals, "PointLight", {
		Range = 16,
		Brightness = 1.6,
		Color = pal.fireGlow,
		tags = { "Flicker", "FireLight" },
	})
	return m
end

function HoldKit.Puddle(parent: Instance, cf: CFrame, w: number, d: number)
	local p = Build.part(parent, cf * CFrame.new(0, 0.03, 0), Vector3.new(w, 0.06, d), {
		Material = Enum.Material.Glass,
		Color = Color3.fromRGB(40, 42, 44),
		Transparency = 0.25,
		Reflectance = 0.25,
		CanCollide = false,
		CastShadow = false,
	})
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Scale = Vector3.new(1, 0.02, 1)
	mesh.Parent = p
end

-- Propaganda poster: a capital-coloured frame around a slogan. Faces cf's +Z.
function HoldKit.Poster(parent: Instance, cf: CFrame, title: string, line: string?, w: number?, h: number?)
	local pal = Build.palette()
	local pw, ph = w or 4, h or 5.6
	local board = Build.part(parent, cf, Vector3.new(pw, ph, 0.08), {
		Color = Color3.fromRGB(30, 26, 30),
		CanCollide = false,
		CastShadow = false,
	})
	local gui = Instance.new("SurfaceGui")
	gui.Face = FRONT
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 30
	gui.LightInfluence = 0.85
	gui.MaxDistance = 140
	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundColor3 = Color3.fromRGB(34, 28, 34)
	frame.BorderSizePixel = 0
	frame.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Color = dim(pal.capitalMagenta, 0.75)
	stroke.Thickness = 6
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = frame
	-- The capital sun emblem.
	local sun = Instance.new("Frame")
	sun.AnchorPoint = Vector2.new(0.5, 0)
	sun.Position = UDim2.fromScale(0.5, 0.08)
	sun.SizeConstraint = Enum.SizeConstraint.RelativeXX
	sun.Size = UDim2.fromScale(0.34, 0.34)
	sun.BackgroundColor3 = dim(pal.capitalGold, 0.8)
	sun.Parent = frame
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = sun
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Position = UDim2.fromScale(0.08, 0.5)
	t.Size = UDim2.fromScale(0.84, 0.28)
	t.Font = Enum.Font.Michroma
	t.TextScaled = true
	t.TextColor3 = dim(pal.capitalLime, 0.85)
	t.Text = title
	t.Parent = frame
	if line then
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Position = UDim2.fromScale(0.1, 0.8)
		l.Size = UDim2.fromScale(0.8, 0.1)
		l.Font = Enum.Font.Gotham
		l.TextScaled = true
		l.TextColor3 = Color3.fromRGB(200, 190, 196)
		l.Text = line
		l.Parent = frame
	end
	gui.Parent = board
end

HoldKit.Slogans = {
	{ "WORK IS WORSHIP", "Aurelion sees every shift." },
	{ "A FULL QUOTA IS A FULL TABLE", "Rations follow Standing." },
	{ "THE CALLING HONOURS US", "Be proud when you are chosen." },
	{ "REPORT IDLERS", "Idleness starves the Hold." },
	{ "CURFEW KEEPS YOU SAFE", "The night belongs to the Enforcers." },
	{ "AURELION PROVIDES", "Give thanks at every ration." },
}

-- PA speaker pole: the Herald's voice reaches every corner.
function HoldKit.Speaker(parent: Instance, cf: CFrame, height: number?)
	local pal = Build.palette()
	local h = height or 16
	local m = Build.model(parent, "Speaker", Enum.ModelStreamingMode.Atomic)
	local at = Build.frame(cf)
	Build.vcyl(m, at(0, h / 2, 0), h, 0.6, { swatch = pal.darkMetal })
	for _, ry in { 25, -25 } do
		local hornBase = at(0, h - 0.6, 0, ry) * CFrame.Angles(math.rad(-12), 0, 0)
		local horn = Build.cyl(m, hornBase * CFrame.new(0, 0, 1.2) * CFrame.Angles(0, math.rad(90), 0), 2.4, 1.6, {
			swatch = pal.metal,
		})
		horn.CastShadow = false
		Build.cyl(m, hornBase * CFrame.new(0, 0, 2.4) * CFrame.Angles(0, math.rad(90), 0), 0.2, 2.2, {
			swatch = pal.darkMetal,
			CastShadow = false,
		})
	end
end

------------------------------------------------------------------------
-- Barriers, fences

-- Crowd-control barriers between two world points (sections ~8 studs).
function HoldKit.CrowdBarrier(parent: Instance, a: Vector3, b: Vector3)
	local pal = Build.palette()
	local length = (b - a).Magnitude
	local n = math.max(1, math.floor(length / 8 + 0.5))
	local dir = (b - a).Unit
	for i = 0, n - 1 do
		local p0 = a + dir * (length * i / n + 0.2)
		local p1 = a + dir * (length * (i + 1) / n - 0.2)
		for _, p in { p0, p1 } do
			Build.part(parent, CFrame.lookAt(p + Vector3.new(0, 1.8, 0), p + Vector3.new(0, 1.8, 0) + dir), Vector3.new(0.25, 3.6, 0.25), {
				swatch = pal.metal,
				CastShadow = false,
			})
		end
		Build.strut(parent, p0 + Vector3.new(0, 3.5, 0), p1 + Vector3.new(0, 3.5, 0), 0.22, { swatch = pal.metal, CastShadow = false })
		Build.strut(parent, p0 + Vector3.new(0, 1.2, 0), p1 + Vector3.new(0, 1.2, 0), 0.18, { swatch = pal.metal, CastShadow = false })
	end
end

-- Chain-link perimeter fence with barbed top, between two world points on the ground.
function HoldKit.Fence(parent: Instance, a: Vector3, b: Vector3, height: number?)
	local pal = Build.palette()
	local h = height or 9
	local length = (b - a).Magnitude
	local n = math.max(1, math.floor(length / 14 + 0.5))
	local dir = (b - a).Unit
	local m = Build.model(parent, "Fence")
	for i = 0, n do
		local p = a + dir * (length * i / n)
		Build.part(m, CFrame.lookAt(p + Vector3.new(0, h / 2, 0), p + Vector3.new(0, h / 2, 0) + dir), Vector3.new(0.9, h, 0.9), {
			swatch = pal.concrete,
		})
		-- Angled barbed-wire arm
		local top = p + Vector3.new(0, h, 0)
		local side = dir:Cross(Vector3.yAxis)
		Build.strut(m, top, top + Vector3.new(0, 1.4, 0) + side * 1.2, 0.18, { swatch = pal.darkMetal, CastShadow = false })
	end
	local mid = (a + b) / 2
	local look = CFrame.lookAt(mid + Vector3.new(0, h / 2 - 0.5, 0), mid + Vector3.new(0, h / 2 - 0.5, 0) + dir)
	Build.part(m, look, Vector3.new(0.12, h - 1, length), {
		Material = Enum.Material.Metal,
		Color = Color3.fromRGB(70, 72, 74),
		Transparency = 0.72,
		CastShadow = false,
	})
	local side = dir:Cross(Vector3.yAxis)
	for _, k in { 0.5, 1.0 } do
		local off = Vector3.new(0, h + 1.4 * k, 0) + side * 1.2 * k
		Build.strut(m, a + off, b + off, 0.08, { swatch = pal.darkMetal, CastShadow = false })
	end
end

------------------------------------------------------------------------
-- The Square

-- Cobbled plaza with curbs, drains, and painted standing marks in the two Calling pens.
function HoldKit.Square(parent: Instance, cf: CFrame, w: number, d: number): Model
	local pal = Build.palette()
	local m = Build.model(parent, "Square")
	local at = Build.frame(cf)
	Build.part(m, at(0, 0.3, 0), Vector3.new(w, 1, d), { swatch = pal.plaza, Name = "Plaza" })
	for _, s in { -1, 1 } do
		Build.part(m, at(s * (w / 2 + 0.6), 0.45, 0), Vector3.new(1.2, 1.3, d + 2.4), { swatch = pal.curb })
		Build.part(m, at(0, 0.45, s * (d / 2 + 0.6)), Vector3.new(w, 1.3, 1.2), { swatch = pal.curb })
	end
	-- Drains
	for _, p in { { -w / 4, d / 3 }, { w / 4, d / 3 }, { -w / 4, -d / 3 }, { w / 4, -d / 3 } } do
		Build.part(m, at(p[1], 0.82, p[2]), Vector3.new(2.4, 0.06, 2.4), { swatch = pal.plate, CastShadow = false })
	end
	return m
end

-- Pens in front of the stage: barrier rails with a central aisle (the Champions' walk)
-- and painted standing marks. `front` is the z (local) of the pen front, `back` the far end.
function HoldKit.Pens(parent: Instance, cf: CFrame, halfWidth: number, front: number, back: number, aisle: number)
	local m = Build.model(parent, "CallingPens")
	local at = Build.frame(cf)
	local y = 0.8
	local function pt(x: number, z: number): Vector3
		return at(x, y, z).Position
	end
	HoldKit.CrowdBarrier(m, pt(-aisle, front), pt(-aisle, back))
	HoldKit.CrowdBarrier(m, pt(aisle, front), pt(aisle, back))
	HoldKit.CrowdBarrier(m, pt(-halfWidth, front), pt(-aisle - 2, front))
	HoldKit.CrowdBarrier(m, pt(aisle + 2, front), pt(halfWidth, front))
	HoldKit.CrowdBarrier(m, pt(-halfWidth, front), pt(-halfWidth, back))
	HoldKit.CrowdBarrier(m, pt(halfWidth, front), pt(halfWidth, back))
	-- Standing marks: where every worker must stand during the Calling.
	local markColor = Color3.fromRGB(118, 102, 60)
	for _, s in { -1, 1 } do
		local x0, x1 = aisle + 4, halfWidth - 3
		local cols = math.floor((x1 - x0) / 5)
		local rows = math.floor((back - front - 4) / 6)
		for c = 0, cols do
			for r = 0, rows do
				Build.part(m, at(s * (x0 + c * 5), y + 0.02, front + 3 + r * 6), Vector3.new(1.6, 0.04, 1.6), {
					Material = Enum.Material.SmoothPlastic,
					Color = markColor,
					Transparency = 0.55,
					CanCollide = false,
					CastShadow = false,
				})
			end
		end
	end
	-- The aisle line
	Build.part(m, at(0, y + 0.02, (front + back) / 2), Vector3.new(0.4, 0.04, back - front), {
		Color = markColor,
		Transparency = 0.3,
		CanCollide = false,
		CastShadow = false,
	})
end

------------------------------------------------------------------------
-- The Calling stage

-- backdrop = false leaves out the free-standing screen frame, banners and sun (use it when the
-- stage stands in front of the Hold Authority hall, which carries the screen itself).
function HoldKit.CallingStage(parent: Instance, cf: CFrame, hold: HoldInfo, backdrop: boolean?): Model
	local pal = Build.palette()
	local m = Build.model(parent, "CallingStage")
	local at = Build.frame(cf)
	local W, D, H = 56, 20, 6

	-- Platform and steps (front at local z = 0, crowd beyond +Z)
	Build.part(m, at(0, H / 2, -D / 2), Vector3.new(W, H, D), { swatch = pal.concrete })
	Build.part(m, at(0, H + 0.1, -D / 2), Vector3.new(W, 0.2, D), { swatch = pal.plate })
	Build.part(m, at(0, H / 2, 0.2), Vector3.new(W, H - 0.4, 0.4), { swatch = pal.rust })
	for i = 1, 4 do
		local top = H * i / 4
		Build.part(m, at(0, top / 2, 8 - i * 2 + 1), Vector3.new(14, top, 2), { swatch = pal.concrete })
	end
	-- Capital trim: a lime strip along the stage lip.
	Build.part(m, at(0, H + 0.22, -0.2), Vector3.new(W, 0.14, 0.2), {
		Material = Enum.Material.Neon,
		Color = dim(pal.capitalLime, 0.7),
		CanCollide = false,
		CastShadow = false,
	})

	local sz = -D + 1
	if backdrop ~= false then
	-- Screen and frame
	for _, s in { -1, 1 } do
		Build.part(m, at(s * 24, H + 17, sz - 0.5), Vector3.new(2, 34, 2), { swatch = pal.darkMetal })
		Build.part(m, at(s * 24, H + 2, sz - 2.5), Vector3.new(2, 4, 4), { swatch = pal.concrete })
	end
	Build.part(m, at(0, H + 33, sz - 0.5), Vector3.new(50, 2, 2), { swatch = pal.darkMetal })
	local screen = Build.part(m, at(0, H + 17, sz), Vector3.new(44, 24, 0.8), {
		Name = "PropagandaScreen",
		Color = Color3.fromRGB(10, 10, 14),
		tags = { "PropagandaScreen" },
		attrs = { Hold = hold.id },
	})
	local gui, label = Build.sign(screen, FRONT, "AURELION PROVIDES", {
		TextColor3 = pal.capitalLime,
		Name = "Slogan",
	})
	gui.LightInfluence = 0
	gui.Brightness = 1.6
	gui.MaxDistance = 600
	label.TextStrokeColor3 = pal.capitalMagenta
	label.TextStrokeTransparency = 0.4
	Build.light(screen, "SurfaceLight", {
		Face = FRONT,
		Range = 30,
		Angle = 80,
		Brightness = 0.9,
		Color = Color3.fromRGB(190, 230, 160),
	})
	-- Gilded bezel (the capital's taste, bolted onto the Hold's concrete)
	local gold = { Material = Enum.Material.Metal, Color = dim(pal.capitalGold, 0.8), Reflectance = 0.25, CastShadow = false }
	Build.part(m, at(0, H + 29.3, sz), Vector3.new(45.4, 0.7, 1.1), gold)
	Build.part(m, at(0, H + 4.7, sz), Vector3.new(45.4, 0.7, 1.1), gold)
	Build.part(m, at(-22.4, H + 17, sz), Vector3.new(0.7, 25.2, 1.1), gold)
	Build.part(m, at(22.4, H + 17, sz), Vector3.new(0.7, 25.2, 1.1), gold)

	-- Sun emblem over the screen
	local sunCf = at(0, H + 38, sz - 0.5)
	Build.cyl(m, sunCf * CFrame.Angles(0, math.rad(90), 0), 0.6, 7, {
		Material = Enum.Material.Neon,
		Color = dim(pal.capitalGold, 0.55),
		CastShadow = false,
	})
	for i = 0, 11 do
		local a = math.rad(i * 30)
		local ray = sunCf * CFrame.Angles(0, 0, a) * CFrame.new(0, 5.3, 0)
		Build.part(m, ray, Vector3.new(0.6, 3, 0.4), { Material = Enum.Material.Metal, Color = dim(pal.capitalGold, 0.8), CastShadow = false })
	end

	end

	-- The Calling Urns: one for boys, one for girls.
	for _, s in { -1, 1 } do
		local base = at(s * 15, H, -8)
		Build.vcyl(m, base * CFrame.new(0, 1.5, 0), 3, 5, { swatch = pal.darkMetal })
		Build.vcyl(m, base * CFrame.new(0, 3.1, 0), 0.3, 5.4, { Material = Enum.Material.Metal, Color = dim(pal.capitalGold, 0.75) })
		Build.vcyl(m, base * CFrame.new(0, 6.6, 0), 7, 4.4, {
			Material = Enum.Material.Glass,
			Color = Color3.fromRGB(200, 220, 220),
			Transparency = 0.6,
			Name = if s < 0 then "UrnBoys" else "UrnGirls",
		})
		Build.vcyl(m, base * CFrame.new(0, 10.3, 0), 0.6, 4.8, { Material = Enum.Material.Metal, Color = dim(pal.capitalGold, 0.75) })
		local rng = Random.new(hold.index * 10 + s)
		for _ = 1, 22 do
			local r = rng:NextNumber() * 1.7
			local a = rng:NextNumber() * math.pi * 2
			Build.ball(m, base * CFrame.new(math.cos(a) * r, 3.6 + rng:NextNumber() * 2.4, math.sin(a) * r), 0.55, {
				Material = Enum.Material.SmoothPlastic,
				Color = Color3.fromRGB(226, 220, 204),
				CanCollide = false,
				CastShadow = false,
			})
		end
		local plaque = Build.part(m, base * CFrame.new(0, 1.5, 2.55), Vector3.new(3.4, 1, 0.1), {
			Color = Color3.fromRGB(26, 24, 26),
			CanCollide = false,
		})
		Build.sign(plaque, FRONT, if s < 0 then "BOYS" else "GIRLS", { TextColor3 = dim(pal.capitalGold, 0.9) })
	end

	-- Herald's lectern and hologram pad
	local lectern = at(0, H, -3)
	Build.part(m, lectern * CFrame.new(0, 2, 0), Vector3.new(3, 4, 1.8), { swatch = pal.darkMetal })
	Build.part(m, lectern * CFrame.new(0, 4.1, -0.1) * CFrame.Angles(math.rad(-20), 0, 0), Vector3.new(3.4, 0.3, 2.2), {
		Material = Enum.Material.Metal,
		Color = dim(pal.capitalGold, 0.75),
	})
	Build.part(m, lectern * CFrame.new(0, 2.2, 0.92), Vector3.new(1.6, 1.6, 0.05), {
		Material = Enum.Material.Neon,
		Color = dim(pal.capitalMagenta, 0.6),
		CanCollide = false,
		CastShadow = false,
	})
	Build.strut(m, (lectern * CFrame.new(0.8, 4.2, -0.4)).Position, (lectern * CFrame.new(0.3, 5.6, 0.2)).Position, 0.12, {
		swatch = pal.darkMetal,
		CastShadow = false,
	})
	Build.ball(m, lectern * CFrame.new(0.3, 5.7, 0.25), 0.4, { swatch = pal.darkMetal, CastShadow = false })
	local pad = Build.vcyl(m, at(0, H + 0.3, -11), 0.2, 6, {
		Name = "HeraldPad",
		Material = Enum.Material.Neon,
		Color = dim(pal.capitalLime, 0.6),
		Transparency = 0.2,
		CanCollide = false,
		tags = { "HeraldPad" },
	})
	Build.light(pad, "PointLight", { Range = 12, Brightness = 1.2, Color = pal.capitalLime })
	local heraldPoint = Instance.new("Attachment")
	heraldPoint.Name = "HeraldPoint"
	heraldPoint.Parent = pad

	-- Capital banners
	for _, s in (if backdrop ~= false then { -1, 1 } else {}) :: { number } do
		local pole = at(s * 31, 0, -D + 2)
		Build.vcyl(m, pole * CFrame.new(0, 18, 0), 36, 0.7, { swatch = pal.darkMetal })
		Build.ball(m, pole * CFrame.new(0, 36.4, 0), 1.2, { Material = Enum.Material.Metal, Color = dim(pal.capitalGold, 0.8) })
		Build.part(m, pole * CFrame.new(-s * 3.2, 34.6, 0), Vector3.new(6.8, 0.4, 0.4), { swatch = pal.darkMetal })
		local banner = Build.part(m, pole * CFrame.new(-s * 3.2, 24, 0.2), Vector3.new(6, 21, 0.15), {
			Material = Enum.Material.Fabric,
			Color = dim(pal.capitalMagenta, 0.7),
			CastShadow = false,
		})
		banner.CanCollide = false
		Build.cyl(m, pole * CFrame.new(-s * 3.2, 28, 0.32) * CFrame.Angles(0, math.rad(90), 0), 0.1, 3.6, {
			Material = Enum.Material.Metal,
			Color = dim(pal.capitalGold, 0.85),
			CastShadow = false,
			CanCollide = false,
		})
		Build.part(m, pole * CFrame.new(-s * 3.2, 14.2, 0.3), Vector3.new(6, 0.8, 0.1), {
			Material = Enum.Material.Fabric,
			Color = dim(pal.capitalLime, 0.6),
			CastShadow = false,
			CanCollide = false,
		})
	end

	-- Floodlight rigs aimed at the stage
	for _, s in { -1, 1 } do
		local base = at(s * 40, 0, 5)
		Build.part(m, base * CFrame.new(0, 0.5, 0), Vector3.new(2.4, 1, 2.4), { swatch = pal.concrete })
		Build.vcyl(m, base * CFrame.new(0, 11, 0), 22, 0.8, { swatch = pal.darkMetal })
		local headPos = (base * CFrame.new(0, 22, 0)).Position
		local target = at(0, H + 6, -10).Position
		local head = Build.part(m, CFrame.lookAt(headPos, target), Vector3.new(3.6, 2.4, 1.6), { swatch = pal.darkMetal })
		local lens = Build.part(m, head.CFrame * CFrame.new(0, 0, -0.85), Vector3.new(3.2, 2, 0.1), {
			Material = Enum.Material.Neon,
			Color = Color3.fromRGB(255, 240, 214),
			CanCollide = false,
			CastShadow = false,
		})
		Build.light(lens, "SpotLight", {
			Face = Enum.NormalId.Front,
			Range = 60,
			Angle = 40,
			Brightness = 2.4,
			Color = Color3.fromRGB(255, 236, 206),
			Shadows = true,
		})
	end

	-- PA speakers on the frame
	HoldKit.Speaker(m, at(-27.5, 0, -D + 3), if backdrop ~= false then 26 else 16)
	HoldKit.Speaker(m, at(27.5, 0, -D + 3), if backdrop ~= false then 26 else 16)

	-- Hold name plate on the stage front
	local nameplate = Build.part(m, at(-18, H / 2, 0.45), Vector3.new(14, 2.6, 0.1), {
		Color = Color3.fromRGB(28, 26, 26),
		CanCollide = false,
	})
	Build.sign(nameplate, FRONT, hold.name:upper() .. "  ·  HOLD " .. hold.numeral, { TextColor3 = dim(hold.accent, 1.2) })
	local motto = Build.part(m, at(18, H / 2, 0.45), Vector3.new(14, 2.6, 0.1), {
		Color = Color3.fromRGB(28, 26, 26),
		CanCollide = false,
	})
	Build.sign(motto, FRONT, hold.motto:upper(), { TextColor3 = Color3.fromRGB(170, 164, 150), Font = Enum.Font.Gotham })

	return m
end

------------------------------------------------------------------------
-- Pact Stone

function HoldKit.PactStone(parent: Instance, cf: CFrame, hold: HoldInfo): Model
	local m = Build.model(parent, "PactStone", Enum.ModelStreamingMode.Atomic)
	local at = Build.frame(cf)
	local stone = { Material = Enum.Material.Slate, Color = Color3.fromRGB(70, 68, 66) }
	Build.part(m, at(0, 0.5, 0), Vector3.new(8, 1, 8), stone)
	Build.part(m, at(0, 1.4, 0), Vector3.new(6, 0.8, 6), stone)
	local mono = Build.part(m, at(0, 6.3, 0), Vector3.new(3.4, 9, 1.8), {
		Material = Enum.Material.Basalt,
		Color = Color3.fromRGB(46, 44, 46),
		Name = "Monolith",
		tags = { "PactStone" },
		attrs = { Hold = hold.id },
	})
	-- Slight lean, like it has stood here longer than the capital.
	mono.CFrame = mono.CFrame * CFrame.Angles(math.rad(2), 0, math.rad(-1.5))
	for _, x in { -0.75, 0.75 } do
		local hand = Build.part(m, mono.CFrame * CFrame.new(x, 0.6, 0.92), Vector3.new(0.9, 1.2, 0.05), {
			Material = Enum.Material.Neon,
			Color = dim(hold.accent, 0.7),
			CanCollide = false,
			CastShadow = false,
			Name = "Hand",
		})
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = hand
	end
	local glow = Build.part(m, mono.CFrame * CFrame.new(0, 0.6, 1.4), Vector3.new(0.2, 0.2, 0.2), {
		Transparency = 1,
		CanCollide = false,
	})
	Build.light(glow, "PointLight", { Range = 8, Brightness = 1, Color = hold.accent })
	local prompt = Instance.new("Attachment")
	prompt.Name = "PromptPoint"
	prompt.Position = Vector3.new(0, -3, 1.6)
	prompt.Parent = mono
	local plaque = Build.part(m, at(0, 1.4, 3.02), Vector3.new(4.6, 0.6, 0.05), {
		Color = Color3.fromRGB(56, 54, 52),
		CanCollide = false,
	})
	Build.sign(plaque, FRONT, "TWO HANDS · ONE FATE", { TextColor3 = dim(hold.accent, 1.1), Font = Enum.Font.Gotham })
	-- Votive tokens left by friends
	local rng = Random.new(hold.index * 7)
	for _ = 1, 9 do
		local a = rng:NextNumber() * math.pi * 2
		local r = 2.3 + rng:NextNumber() * 0.5
		Build.vcyl(m, at(math.cos(a) * r, 1.95, math.sin(a) * r), 0.3, 0.3 + rng:NextNumber() * 0.2, {
			Material = Enum.Material.Neon,
			Color = Color3.fromRGB(255, 200, 130),
			CanCollide = false,
			CastShadow = false,
		})
	end
	return m
end

------------------------------------------------------------------------
-- Ration office

function HoldKit.RationDepot(parent: Instance, cf: CFrame, hold: HoldInfo): Model
	local pal = Build.palette()
	local m = Build.model(parent, "RationOffice")
	local at = Build.frame(cf)
	local W, D, H = 34, 16, 16
	Build.part(m, at(0, 0.5, 0), Vector3.new(W + 2, 1, D + 2), { swatch = pal.concrete })
	-- Walls: front wall has the hatch opening.
	Build.part(m, at(0, H / 2 + 1, -D / 2), Vector3.new(W, H, 1), { swatch = pal.brick })
	Build.part(m, at(-W / 2, H / 2 + 1, 0), Vector3.new(1, H, D), { swatch = pal.brick })
	Build.part(m, at(W / 2, H / 2 + 1, 0), Vector3.new(1, H, D), { swatch = pal.brick })
	Build.part(m, at(-11, H / 2 + 1, D / 2), Vector3.new(12, H, 1), { swatch = pal.brick })
	Build.part(m, at(11, H / 2 + 1, D / 2), Vector3.new(12, H, 1), { swatch = pal.brick })
	Build.part(m, at(0, 3, D / 2), Vector3.new(10, 4, 1), { swatch = pal.brick })
	Build.part(m, at(0, 13, D / 2), Vector3.new(10, 8, 1), { swatch = pal.brick })
	-- Counter + half-open rolling shutter
	Build.part(m, at(0, 5.2, D / 2 + 0.6), Vector3.new(10.4, 0.4, 2), { swatch = pal.plate })
	for i = 0, 7 do
		Build.part(m, at(0, 8.4 - i * 0.42 + 0.9, D / 2 + 0.1), Vector3.new(10, 0.36, 0.3), { swatch = pal.rust, CastShadow = false })
	end
	local inside = Build.part(m, at(0, 6.5, D / 2 - 2), Vector3.new(9, 0.2, 0.2), { Transparency = 1, CanCollide = false })
	Build.light(inside, "PointLight", { Range = 12, Brightness = 1.2, Color = pal.window })
	Build.part(m, at(0, 1 + H + 0.5, 0), Vector3.new(W + 1, 1, D + 1), { swatch = pal.concrete })
	-- Parapet + roof junk
	for _, s in { -1, 1 } do
		Build.part(m, at(0, H + 2.5, s * (D / 2 + 0.25)), Vector3.new(W + 1, 1.2, 0.5), { swatch = pal.concrete })
		Build.part(m, at(s * (W / 2 + 0.25), H + 2.5, 0), Vector3.new(0.5, 1.2, D + 1), { swatch = pal.concrete })
	end
	Build.part(m, at(-8, H + 3, -2), Vector3.new(5, 3, 4), { swatch = pal.metal })
	Build.vcyl(m, at(9, H + 3.5, -3), 4, 1.6, { swatch = pal.rust })
	-- Signage
	local sign = Build.part(m, at(0, 13.5, D / 2 + 0.6), Vector3.new(18, 3, 0.3), { Color = Color3.fromRGB(30, 30, 30) })
	Build.sign(sign, FRONT, "RATION OFFICE", { TextColor3 = Color3.fromRGB(214, 200, 170) })
	local standing = Build.part(m, at(12.5, 7, D / 2 + 0.55), Vector3.new(6, 4, 0.1), {
		Color = Color3.fromRGB(20, 22, 20),
		tags = { "StandingBoard" },
		attrs = { Hold = hold.id },
	})
	Build.sign(standing, FRONT, "STANDING\nFAIR", { TextColor3 = Color3.fromRGB(170, 200, 140), Name = "Text" })
	HoldKit.Poster(m, at(-12.5, 7.5, D / 2 + 0.55), "A FULL QUOTA IS A FULL TABLE", "Rations follow Standing.")
	-- Queue rails: three switchback lanes in front of the hatch
	local y = 0.1
	for i = 0, 3 do
		local z = D / 2 + 4 + i * 3.2
		local x0 = if i % 2 == 0 then -14 else -8
		local x1 = if i % 2 == 0 then 8 else 14
		HoldKit.CrowdBarrier(m, at(x0, y, z).Position, at(x1, y, z).Position)
	end
	return m
end

------------------------------------------------------------------------
-- Viewing screen (Tithe broadcasts)

function HoldKit.ViewingScreen(parent: Instance, cf: CFrame, hold: HoldInfo): Model
	local pal = Build.palette()
	local m = Build.model(parent, "ViewingScreen")
	local at = Build.frame(cf)
	for _, s in { -1, 1 } do
		Build.part(m, at(s * 15, 0.75, 0), Vector3.new(3, 1.5, 4), { swatch = pal.concrete })
		Build.truss(m, at(s * 15, 15, 0), 28, { swatch = pal.darkMetal })
	end
	Build.part(m, at(0, 29, 0), Vector3.new(32, 2, 2), { swatch = pal.darkMetal })
	local screen = Build.part(m, at(0, 19.5, 0.6), Vector3.new(28, 16, 0.6), {
		Name = "Screen",
		Color = Color3.fromRGB(8, 10, 12),
		tags = { "ViewingScreen" },
		attrs = { Hold = hold.id },
	})
	local gui, label = Build.sign(screen, FRONT, "THE TITHE\nNEXT CALLING --:--", {
		Name = "Text",
		TextColor3 = Color3.fromRGB(230, 226, 214),
	})
	gui.LightInfluence = 0
	gui.Brightness = 1.4
	gui.MaxDistance = 500
	label.Font = Enum.Font.Michroma
	Build.light(screen, "SurfaceLight", { Face = FRONT, Range = 22, Angle = 70, Brightness = 0.6, Color = Color3.fromRGB(200, 210, 230) })
	Build.part(m, at(0, 11, 0.6), Vector3.new(28.6, 0.6, 1), { Material = Enum.Material.Metal, Color = dim(pal.capitalGold, 0.7) })
	-- Speaker stacks
	for _, s in { -1, 1 } do
		Build.part(m, at(s * 19, 3, 1), Vector3.new(3.6, 5, 3), { Color = Color3.fromRGB(24, 24, 26) })
		Build.cyl(m, at(s * 19, 3.8, 2.55, 90), 0.1, 2.4, { Color = Color3.fromRGB(50, 50, 52), CastShadow = false })
	end
	return m
end

------------------------------------------------------------------------
-- Bunkhouse: corrugated barracks. Door on the +Z long side.

function HoldKit.Bunkhouse(parent: Instance, cf: CFrame, hold: HoldInfo, number: number, seed: number): Model
	local pal = Build.palette()
	local rng = Random.new(seed)
	local m = Build.model(parent, ("Bunkhouse%02d"):format(number))
	local at = Build.frame(cf)
	local L, D, H = 36, 14, 9
	local roofH = 4.5
	local wall = { swatch = pal.rust }
	Build.part(m, at(0, 0.6, 0), Vector3.new(L + 1, 1.2, D + 1), { swatch = pal.concrete })
	-- Walls
	Build.part(m, at(0, 1.2 + H / 2, -D / 2), Vector3.new(L, H, 0.5), wall)
	Build.part(m, at(-L / 2, 1.2 + H / 2, 0), Vector3.new(0.5, H, D), wall)
	Build.part(m, at(L / 2, 1.2 + H / 2, 0), Vector3.new(0.5, H, D), wall)
	Build.part(m, at(-(L / 4 + 1.25), 1.2 + H / 2, D / 2), Vector3.new(L / 2 - 2.5, H, 0.5), wall)
	Build.part(m, at(L / 4 + 1.25, 1.2 + H / 2, D / 2), Vector3.new(L / 2 - 2.5, H, 0.5), wall)
	Build.part(m, at(0, 1.2 + H - 1, D / 2), Vector3.new(5, 2, 0.5), wall)
	-- Corrugation ribs on the long walls
	for x = -L / 2 + 2, L / 2 - 2, 3 do
		if math.abs(x) > 3 then
			Build.part(m, at(x, 1.2 + H / 2, D / 2 + 0.3), Vector3.new(0.3, H, 0.15), { swatch = pal.rust, CastShadow = false })
		end
		Build.part(m, at(x, 1.2 + H / 2, -D / 2 - 0.3), Vector3.new(0.3, H, 0.15), { swatch = pal.rust, CastShadow = false })
	end
	-- Gable roof (ridge along X)
	local roofY = 1.2 + H + roofH / 2
	local roof = { swatch = pal.darkMetal }
	Build.wedge(m, at(0, roofY, -D / 4 - 0.25), Vector3.new(L + 1.6, roofH, D / 2 + 0.5), roof)
	Build.wedge(m, at(0, roofY, D / 4 + 0.25, 180), Vector3.new(L + 1.6, roofH, D / 2 + 0.5), roof)
	for _, sx in { -1, 1 } do
		Build.wedge(m, at(sx * L / 2, roofY - 0.1, -D / 4), Vector3.new(0.5, roofH - 0.2, D / 2), wall)
		Build.wedge(m, at(sx * L / 2, roofY - 0.1, D / 4, 180), Vector3.new(0.5, roofH - 0.2, D / 2), wall)
	end
	-- Door, porch and lamp
	Build.part(m, at(0, 1.2 + 3.5, D / 2), Vector3.new(4.6, 7, 0.3), { swatch = pal.wood })
	Build.part(m, at(1.6, 1.2 + 3.5, D / 2 + 0.25), Vector3.new(0.3, 0.3, 0.2), { swatch = pal.metal, CastShadow = false })
	Build.part(m, at(0, 0.6, D / 2 + 1.6), Vector3.new(6, 1.2, 2.4), { swatch = pal.concrete })
	Build.part(m, at(0, 1.2 + 8.2, D / 2 + 1.4) * CFrame.Angles(math.rad(12), 0, 0), Vector3.new(7, 0.25, 3), { swatch = pal.rust })
	local lampPart = Build.part(m, at(0, 1.2 + 7.6, D / 2 + 0.5), Vector3.new(0.8, 0.5, 0.5), {
		Material = Enum.Material.Neon,
		Color = pal.lamp,
		CanCollide = false,
		CastShadow = false,
	})
	if rng:NextNumber() < 0.75 then
		Build.light(lampPart, "PointLight", {
			Range = 12,
			Brightness = 0.9,
			Color = pal.lamp,
			tags = if rng:NextNumber() < 0.35 then { "Flicker" } else nil,
		})
	else
		lampPart.Material = Enum.Material.Glass
		lampPart.Color = Color3.fromRGB(60, 56, 50)
	end
	local numberPlate = Build.part(m, at(-4.2, 1.2 + 6.5, D / 2 + 0.3), Vector3.new(2.6, 1.2, 0.1), {
		Color = Color3.fromRGB(200, 190, 160),
		CanCollide = false,
	})
	Build.sign(numberPlate, FRONT, ("B-%02d"):format(number), { TextColor3 = Color3.fromRGB(30, 28, 26) })
	-- Windows: some lit, some dark.
	for _, side in { -1, 1 } do
		for _, x in { -13, -7.5, 7.5, 13 } do
			local lit = rng:NextNumber() < 0.6
			Build.part(m, at(x, 1.2 + 5, side * (D / 2 + 0.05)), Vector3.new(3.4, 2.8, 0.5), { swatch = pal.darkMetal, CastShadow = false })
			Build.part(m, at(x, 1.2 + 5, side * (D / 2 + 0.12)), Vector3.new(2.8, 2.2, 0.5), {
				Material = if lit then Enum.Material.Neon else Enum.Material.Glass,
				Color = if lit then dim(pal.window, 0.55) else Color3.fromRGB(28, 30, 32),
				Transparency = if lit then 0.15 else 0.1,
				CanCollide = false,
				CastShadow = false,
			})
			Build.part(m, at(x, 1.2 + 5, side * (D / 2 + 0.2)), Vector3.new(0.2, 2.2, 0.1), { swatch = pal.darkMetal, CastShadow = false })
		end
	end
	-- Stovepipe with smoke
	local pipe = Build.vcyl(m, at(L / 2 - 6, roofY + 3, -2), 6, 1, { swatch = pal.darkMetal })
	Build.vcyl(m, at(L / 2 - 6, roofY + 6.2, -2), 0.4, 1.6, { swatch = pal.darkMetal })
	if rng:NextNumber() < 0.7 then
		local top = Instance.new("Attachment")
		top.Position = Vector3.new(3, 0, 0) -- along the cylinder's axis (local X) = up
		top.Parent = pipe
		local smoke = Build.smoke(top, {
			Rate = 1.2,
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(1, 8) }),
			Lifetime = NumberRange.new(6, 9),
			Speed = NumberRange.new(3, 5),
			EmissionDirection = Enum.NormalId.Right,
		})
		smoke.Color = ColorSequence.new(Color3.fromRGB(90, 86, 82), Color3.fromRGB(130, 126, 122))
	end
	-- Yard clutter
	if rng:NextNumber() < 0.6 then
		HoldKit.Barrel(m, at(-L / 2 + 2, 0, D / 2 + 2))
	end
	if rng:NextNumber() < 0.6 then
		HoldKit.Crate(m, at(L / 2 - 2.5, 0, D / 2 + 2.2, rng:NextNumber() * 30), 2.6)
	end
	-- Laundry line off the end wall
	if rng:NextNumber() < 0.55 then
		local p0 = at(L / 2 + 0.3, 1.2 + 7, D / 2 - 2).Position
		local poleBase = at(L / 2 + 9, 0, D / 2 - 2)
		Build.vcyl(m, poleBase * CFrame.new(0, 4, 0), 8, 0.35, { swatch = pal.wood })
		local p1 = (poleBase * CFrame.new(0, 7.6, 0)).Position
		Build.strut(m, p0, p1, 0.06, { Color = Color3.fromRGB(180, 176, 168), CastShadow = false, CanCollide = false })
		local cloths = { Color3.fromRGB(150, 142, 130), Color3.fromRGB(96, 88, 84), dim(hold.accent, 0.8), Color3.fromRGB(120, 116, 104) }
		for i = 1, 4 do
			local t = i / 5
			local p = p0:Lerp(p1, t)
			Build.part(m, CFrame.lookAt(p, p1) * CFrame.new(0, -1.1, 0), Vector3.new(0.05, 2, 1.4), {
				Material = Enum.Material.Fabric,
				Color = cloths[i],
				CanCollide = false,
				CastShadow = false,
			})
		end
	end
	return m
end

------------------------------------------------------------------------
-- Station + rail stub (the ring line connects the Holds later)

function HoldKit.Track(parent: Instance, a: Vector3, b: Vector3, gap: { number }?)
	local pal = Build.palette()
	local m = Build.model(parent, "Track")
	local length = (b - a).Magnitude
	local dir = (b - a).Unit
	local look = CFrame.lookAt((a + b) / 2, (a + b) / 2 + dir)
	Build.part(m, look * CFrame.new(0, 0.3, 0), Vector3.new(9, 0.6, length), {
		Material = Enum.Material.Pebble,
		Color = Color3.fromRGB(80, 76, 72),
	})
	for _, x in { -2.4, 2.4 } do
		Build.part(m, look * CFrame.new(x, 1.1, 0), Vector3.new(0.4, 0.5, length), {
			Material = Enum.Material.Metal,
			Color = Color3.fromRGB(120, 112, 104),
			Reflectance = 0.1,
		})
	end
	for d = -length / 2 + 1.5, length / 2 - 1.5, 3 do
		Build.part(m, look * CFrame.new(0, 0.75, d), Vector3.new(7.2, 0.4, 1.2), { swatch = pal.wood, CastShadow = false })
	end
	-- Buffer stops at both ends (until the ring line is built).
	for _, s in { -1, 1 } do
		local endCf = look * CFrame.new(0, 0, s * (length / 2 - 1))
		Build.part(m, endCf * CFrame.new(0, 1.8, 0), Vector3.new(7, 2.2, 1.6), { swatch = pal.darkMetal })
		Build.part(m, endCf * CFrame.new(0, 1.8, -s * 0.85), Vector3.new(6.4, 1, 0.1), {
			Material = Enum.Material.Neon,
			Color = Color3.fromRGB(150, 40, 30),
			CanCollide = false,
			CastShadow = false,
		})
	end
	return m
end

-- Station. cf = platform centre; the track runs along local X at z = +8.
function HoldKit.Station(parent: Instance, cf: CFrame, hold: HoldInfo, trackHalfLength: number): Model
	local pal = Build.palette()
	local m = Build.model(parent, "Station")
	local at = Build.frame(cf)
	local PL, PD, PH = 90, 12, 3
	Build.part(m, at(0, PH / 2, 0), Vector3.new(PL, PH, PD), { swatch = pal.concrete })
	Build.part(m, at(0, PH + 0.02, PD / 2 - 0.5), Vector3.new(PL, 0.06, 0.6), {
		Color = Color3.fromRGB(170, 150, 70),
		CanCollide = false,
		CastShadow = false,
	})
	for _, s in { -1, 1 } do
		Build.wedge(m, at(s * (PL / 2 + 4), PH / 2, 0, -s * 90), Vector3.new(PD, PH, 8), { swatch = pal.concrete })
	end
	-- Canopy
	for x = -PL / 2 + 6, PL / 2 - 6, 13 do
		Build.vcyl(m, at(x, PH + 5, -2), 10, 0.8, { swatch = pal.darkMetal })
	end
	Build.part(m, at(0, PH + 10.2, 0) * CFrame.Angles(math.rad(-4), 0, 0), Vector3.new(PL - 4, 0.5, 11), { swatch = pal.rust })
	for _, face in { 1, -1 } do
		local fascia = Build.part(m, at(0, PH + 9.4, face * 5.4), Vector3.new(30, 2.2, 0.3), { Color = Color3.fromRGB(28, 28, 30) })
		Build.sign(fascia, if face > 0 then FRONT else Enum.NormalId.Front, hold.name:upper() .. "  ·  HOLD " .. hold.numeral, {
			TextColor3 = dim(hold.accent, 1.25),
		})
	end
	-- Benches
	for x = -30, 30, 20 do
		Build.part(m, at(x, PH + 1.2, -3.5), Vector3.new(6, 0.4, 1.6), { swatch = pal.wood })
		Build.part(m, at(x, PH + 2.2, -4.3), Vector3.new(6, 1.6, 0.3), { swatch = pal.wood })
		for _, s in { -1, 1 } do
			Build.part(m, at(x + s * 2.6, PH + 0.6, -3.6), Vector3.new(0.3, 1.2, 1.4), { swatch = pal.darkMetal })
		end
	end
	-- Station hall behind the platform
	local hall = at(0, 0, -PD / 2 - 8)
	Build.part(m, hall * CFrame.new(0, 7, 0), Vector3.new(28, 14, 14), { swatch = pal.brick })
	Build.part(m, hall * CFrame.new(0, 14.4, 0), Vector3.new(29, 0.8, 15), { swatch = pal.concrete })
	Build.part(m, hall * CFrame.new(0, 3.5, -7.05), Vector3.new(6, 7, 0.2), { Color = Color3.fromRGB(20, 18, 16) })
	Build.part(m, hall * CFrame.new(0, 3.5, 7.05), Vector3.new(6, 7, 0.2), { Color = Color3.fromRGB(20, 18, 16) })
	local tower = hall * CFrame.new(11, 0, 0)
	Build.part(m, tower * CFrame.new(0, 13, 0), Vector3.new(6, 26, 6), { swatch = pal.brick })
	Build.part(m, tower * CFrame.new(0, 26.5, 0), Vector3.new(7, 1, 7), { swatch = pal.concrete })
	local board = Build.part(m, tower * CFrame.new(0, 21, 3.05), Vector3.new(5, 5, 0.1), {
		Color = Color3.fromRGB(12, 12, 12),
		tags = { "CallingBoard" },
	})
	local gui, label = Build.sign(board, FRONT, "NEXT CALLING\n--:--", { Name = "Text", TextColor3 = Color3.fromRGB(255, 170, 90) })
	gui.LightInfluence = 0
	label.Font = Enum.Font.Code
	local board2 = Build.part(m, tower * CFrame.new(0, 21, -3.05), Vector3.new(5, 5, 0.1), {
		Color = Color3.fromRGB(12, 12, 12),
		tags = { "CallingBoard" },
	})
	local gui2, label2 = Build.sign(board2, Enum.NormalId.Front, "NEXT CALLING\n--:--", { Name = "Text", TextColor3 = Color3.fromRGB(255, 170, 90) })
	gui2.LightInfluence = 0
	label2.Font = Enum.Font.Code
	-- Platform lamps
	for x = -PL / 2 + 12.5, PL / 2 - 12.5, 26 do
		local bulb = Build.part(m, at(x, PH + 9.6, 0), Vector3.new(1.2, 0.3, 1.2), {
			Material = Enum.Material.Neon,
			Color = pal.lamp,
			CanCollide = false,
			CastShadow = false,
		})
		Build.light(bulb, "PointLight", { Range = 16, Brightness = 1, Color = pal.lamp })
	end
	HoldKit.Track(m, at(-trackHalfLength, 0, PD / 2 + 6).Position, at(trackHalfLength, 0, PD / 2 + 6).Position)
	return m
end

------------------------------------------------------------------------
-- Watchtower with a sweeping searchlight

function HoldKit.Watchtower(parent: Instance, cf: CFrame, height: number?): Model
	local pal = Build.palette()
	local h = height or 34
	local m = Build.model(parent, "Watchtower")
	local at = Build.frame(cf)
	local foot, topw = 6, 4
	local legs = {}
	for _, c in { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } } do
		local a = at(c[1] * foot, 0, c[2] * foot).Position
		local b = at(c[1] * topw, h, c[2] * topw).Position
		Build.strut(m, a, b, 0.9, { swatch = pal.darkMetal })
		Build.part(m, CFrame.new(a + Vector3.new(0, 0.5, 0)), Vector3.new(2, 1, 2), { swatch = pal.concrete })
		table.insert(legs, { a, b })
	end
	-- X-bracing between neighbouring legs at two levels
	for i = 1, 4 do
		local l0, l1 = legs[i], legs[i % 4 + 1]
		for _, k in { { 0.05, 0.45 }, { 0.5, 0.9 } } do
			local a0 = l0[1]:Lerp(l0[2], k[1])
			local a1 = l0[1]:Lerp(l0[2], k[2])
			local b0 = l1[1]:Lerp(l1[2], k[1])
			local b1 = l1[1]:Lerp(l1[2], k[2])
			Build.strut(m, a0, b1, 0.3, { swatch = pal.darkMetal, CastShadow = false })
			Build.strut(m, b0, a1, 0.3, { swatch = pal.darkMetal, CastShadow = false })
		end
	end
	-- Cabin
	Build.part(m, at(0, h + 0.4, 0), Vector3.new(11, 0.8, 11), { swatch = pal.plate })
	for _, s in { -1, 1 } do
		Build.part(m, at(0, h + 1.8, s * 5.3), Vector3.new(10.6, 2, 0.4), { swatch = pal.darkMetal })
		Build.part(m, at(s * 5.3, h + 1.8, 0), Vector3.new(0.4, 2, 10.6), { swatch = pal.darkMetal })
		Build.part(m, at(0, h + 3.6, s * 5.3), Vector3.new(10.6, 1.6, 0.2), {
			Material = Enum.Material.Glass,
			Color = Color3.fromRGB(70, 80, 84),
			Transparency = 0.5,
			CastShadow = false,
		})
		Build.part(m, at(s * 5.3, h + 3.6, 0), Vector3.new(0.2, 1.6, 10.6), {
			Material = Enum.Material.Glass,
			Color = Color3.fromRGB(70, 80, 84),
			Transparency = 0.5,
			CastShadow = false,
		})
	end
	for _, c in { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } } do
		Build.part(m, at(c[1] * 5.2, h + 3.4, c[2] * 5.2), Vector3.new(0.5, 5.2, 0.5), { swatch = pal.darkMetal })
	end
	Build.wedge(m, at(0, h + 6.6, -3.3), Vector3.new(13, 1.6, 6.6), { swatch = pal.darkMetal })
	Build.wedge(m, at(0, h + 6.6, 3.3, 180), Vector3.new(13, 1.6, 6.6), { swatch = pal.darkMetal })
	Build.truss(m, at(0, h / 2, foot + 1), h, { swatch = pal.darkMetal })
	-- Searchlight (rotated on the client by the Searchlight tag)
	local mount = at(0, h + 7.8, 0)
	Build.vcyl(m, mount * CFrame.new(0, -0.3, 0), 0.8, 1.6, { swatch = pal.darkMetal })
	local lamp = Build.cyl(m, mount * CFrame.new(0, 0.6, 0) * CFrame.Angles(0, math.rad(90), 0) * CFrame.Angles(0, 0, math.rad(18)), 2.4, 2, {
		Name = "Searchlight",
		swatch = pal.metal,
		tags = { "Searchlight" },
	})
	local lens = Build.part(m, lamp.CFrame * CFrame.new(-1.22, 0, 0), Vector3.new(0.05, 1.8, 1.8), {
		Material = Enum.Material.Neon,
		Color = Color3.fromRGB(240, 246, 255),
		CanCollide = false,
		CastShadow = false,
		Shape = Enum.PartType.Cylinder,
	})
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = lamp
	weld.Part1 = lens
	weld.Parent = lens
	lens.Anchored = false
	lens.Massless = true
	Build.light(lamp, "SpotLight", {
		Face = Enum.NormalId.Left,
		Range = 120,
		Angle = 16,
		Brightness = 5,
		Color = Color3.fromRGB(230, 240, 255),
		Shadows = true,
	})
	return m
end

------------------------------------------------------------------------
-- Floodlight tower for fence corners

function HoldKit.FloodTower(parent: Instance, cf: CFrame, target: Vector3)
	local pal = Build.palette()
	local m = Build.model(parent, "FloodTower", Enum.ModelStreamingMode.Atomic)
	local at = Build.frame(cf)
	Build.part(m, at(0, 0.75, 0), Vector3.new(3, 1.5, 3), { swatch = pal.concrete })
	Build.truss(m, at(0, 13, 0), 24, { swatch = pal.darkMetal })
	local top = at(0, 26, 0).Position
	local frame = Build.part(m, CFrame.lookAt(top, Vector3.new(target.X, top.Y - 12, target.Z)), Vector3.new(7, 3, 1), { swatch = pal.darkMetal })
	for _, x in { -2.2, 0, 2.2 } do
		local lens = Build.part(m, frame.CFrame * CFrame.new(x, 0, -0.55), Vector3.new(1.8, 2.2, 0.1), {
			Material = Enum.Material.Neon,
			Color = Color3.fromRGB(255, 236, 200),
			CanCollide = false,
			CastShadow = false,
		})
		if x == 0 then
			Build.light(lens, "SpotLight", {
				Face = Enum.NormalId.Front,
				Range = 70,
				Angle = 60,
				Brightness = 1.6,
				Color = Color3.fromRGB(255, 232, 196),
			})
		end
	end
end

------------------------------------------------------------------------
-- Sparring Pit: practise duels when you're not drawn.

function HoldKit.Pit(parent: Instance, cf: CFrame, hold: HoldInfo): Model
	local pal = Build.palette()
	local m = Build.model(parent, "Pit")
	local at = Build.frame(cf)
	local R = 18
	Build.vcyl(m, at(0, 0.3, 0), 0.6, R * 2, { Material = Enum.Material.Sand, Color = Color3.fromRGB(110, 98, 84) })
	local n = 20
	for i = 0, n - 1 do
		local a = (i + 0.5) / n * math.pi * 2
		local p = at(math.cos(a) * R, 0, math.sin(a) * R)
		local face = CFrame.lookAt(p.Position, at(0, 0, 0).Position)
		Build.part(m, face * CFrame.new(0, 1.4, 0), Vector3.new(R * 2 * math.pi / n + 0.3, 2.8, 1.2), { swatch = pal.concrete })
		-- Old tyres stacked on the ring wall
		if i % 2 == 0 then
			Build.cyl(m, face * CFrame.new(0, 3.2, 0) * CFrame.Angles(0, 0, math.rad(90)), 0.9, 2.6, {
				Material = Enum.Material.Rubber,
				Color = Color3.fromRGB(28, 28, 28),
				CastShadow = false,
			})
		end
	end
	-- Steps up and over the ring wall
	Build.part(m, at(0, 1.5, R + 1.6), Vector3.new(4, 3, 2), { swatch = pal.concrete })
	Build.part(m, at(0, 0.75, R + 3.2), Vector3.new(4, 1.5, 1.4), { swatch = pal.concrete })
	-- Benches around
	for i = 0, 5 do
		local a = (i / 6) * math.pi * 2 + 0.4
		local p = at(math.cos(a) * (R + 7), 0, math.sin(a) * (R + 7))
		local face = CFrame.lookAt(p.Position, at(0, 0, 0).Position)
		Build.part(m, face * CFrame.new(0, 1.1, 0), Vector3.new(7, 0.5, 1.8), { swatch = pal.wood })
		Build.part(m, face * CFrame.new(-3, 0.45, 0), Vector3.new(0.4, 0.9, 1.6), { swatch = pal.darkMetal })
		Build.part(m, face * CFrame.new(3, 0.45, 0), Vector3.new(0.4, 0.9, 1.6), { swatch = pal.darkMetal })
	end
	-- Lamp on a cable between two poles
	local p0, p1 = at(-R - 4, 0, 0), at(R + 4, 0, 0)
	for _, p in { p0, p1 } do
		Build.vcyl(m, p * CFrame.new(0, 9, 0), 18, 0.7, { swatch = pal.wood })
	end
	Build.strut(m, (p0 * CFrame.new(0, 17.5, 0)).Position, (p1 * CFrame.new(0, 17.5, 0)).Position, 0.1, { swatch = pal.darkMetal, CastShadow = false })
	local shade = Build.part(m, at(0, 16.4, 0), Vector3.new(2.6, 1, 2.6), { swatch = pal.darkMetal })
	local bulb = Build.part(m, at(0, 15.8, 0), Vector3.new(1.2, 0.3, 1.2), { Material = Enum.Material.Neon, Color = pal.lamp, CanCollide = false })
	shade.CastShadow = false
	Build.light(bulb, "SpotLight", { Face = Enum.NormalId.Bottom, Range = 30, Angle = 100, Brightness = 2, Color = pal.lamp, tags = { "Flicker" } })
	-- Rank board
	local board = Build.part(m, at(R + 8, 4, -8, -60), Vector3.new(6, 5, 0.3), {
		Color = Color3.fromRGB(34, 40, 34),
		tags = { "PitBoard" },
		attrs = { Hold = hold.id },
	})
	Build.sign(board, FRONT, "THE PIT\nPIT RANKS", { TextColor3 = Color3.fromRGB(210, 206, 190), Font = Enum.Font.Gotham })
	for _, x in { -2.6, 2.6 } do
		Build.part(m, at(R + 8, 0, -8, -60) * CFrame.new(x, 2.2, -0.3), Vector3.new(0.4, 4.4, 0.4), { swatch = pal.wood })
	end
	return m
end

------------------------------------------------------------------------
-- Enforcer checkpoint: booth + boom gate across a road.

function HoldKit.Checkpoint(parent: Instance, cf: CFrame, roadWidth: number): Model
	local pal = Build.palette()
	local m = Build.model(parent, "Checkpoint")
	local at = Build.frame(cf)
	local bx = roadWidth / 2 + 4
	Build.part(m, at(bx, 0.4, 0), Vector3.new(7, 0.8, 7), { swatch = pal.concrete })
	Build.part(m, at(bx, 4.8, 0), Vector3.new(6, 8, 6), { swatch = pal.darkMetal })
	for _, s in { -1, 1 } do
		Build.part(m, at(bx + s * 3.02, 5.8, 0), Vector3.new(0.1, 2.4, 4), {
			Material = Enum.Material.Glass,
			Color = Color3.fromRGB(60, 70, 70),
			Transparency = 0.4,
		})
	end
	Build.part(m, at(bx, 9.2, 0), Vector3.new(7.4, 0.8, 7.4), { swatch = pal.concrete })
	local warn = Build.part(m, at(bx, 10, 0), Vector3.new(0.8, 0.8, 0.8), {
		Material = Enum.Material.Neon,
		Color = Color3.fromRGB(200, 40, 30),
		CanCollide = false,
		tags = { "Blinker" },
	})
	Build.light(warn, "PointLight", { Range = 10, Brightness = 1, Color = Color3.fromRGB(255, 50, 40) })
	-- Boom gate (raised during the day)
	local pivot = at(roadWidth / 2 + 0.5, 3, 0)
	Build.part(m, pivot * CFrame.new(0, -1.5, 0), Vector3.new(1.2, 3, 1.2), { swatch = pal.darkMetal })
	local armCf = pivot * CFrame.Angles(0, 0, math.rad(70)) * CFrame.new(-roadWidth / 2, 0, 0)
	for i = 0, 5 do
		local seg = armCf * CFrame.new(-roadWidth / 2 + (i + 0.5) * roadWidth / 6, 0, 0)
		Build.part(m, seg, Vector3.new(roadWidth / 6, 0.5, 0.5), {
			Color = if i % 2 == 0 then Color3.fromRGB(170, 40, 34) else Color3.fromRGB(210, 206, 196),
			CastShadow = false,
		})
	end
	-- Jersey barriers
	for _, s in { -1, 1 } do
		for k = 0, 1 do
			local cfB = at(s * (roadWidth / 2 + 10 + k * 6.5), 0, 0)
			Build.part(m, cfB * CFrame.new(0, 0.6, 0), Vector3.new(6, 1.2, 2.2), { swatch = pal.concrete })
			Build.part(m, cfB * CFrame.new(0, 1.9, 0), Vector3.new(6, 1.4, 1), { swatch = pal.concrete })
		end
	end
	local sign = Build.part(m, at(bx, 6.4, 3.05), Vector3.new(5, 1.6, 0.1), { Color = Color3.fromRGB(190, 180, 150) })
	Build.sign(sign, FRONT, "ENFORCER POST · PAPERS READY", { TextColor3 = Color3.fromRGB(30, 26, 24), Font = Enum.Font.GothamBold })
	return m
end

------------------------------------------------------------------------
-- Notice board (quotas, curfew)

function HoldKit.NoticeBoard(parent: Instance, cf: CFrame, hold: HoldInfo): Model
	local pal = Build.palette()
	local m = Build.model(parent, "NoticeBoard", Enum.ModelStreamingMode.Atomic)
	local at = Build.frame(cf)
	for _, x in { -3.6, 3.6 } do
		Build.part(m, at(x, 3.5, 0), Vector3.new(0.5, 7, 0.5), { swatch = pal.wood })
	end
	Build.part(m, at(0, 7.3, 0.2) * CFrame.Angles(math.rad(-15), 0, 0), Vector3.new(8.4, 0.3, 1.6), { swatch = pal.rust })
	local board = Build.part(m, at(0, 4.4, 0), Vector3.new(7, 4.6, 0.3), {
		Material = Enum.Material.Wood,
		Color = Color3.fromRGB(70, 56, 44),
		tags = { "QuotaBoard" },
		attrs = { Hold = hold.id },
	})
	Build.sign(board, FRONT, ("HOLD QUOTA\n%s\n0 / 4,000\nCURFEW 22:00"):format(hold.industry:upper()), {
		Name = "Text",
		Font = Enum.Font.SpecialElite,
		TextColor3 = Color3.fromRGB(226, 216, 190),
	})
	return m
end

------------------------------------------------------------------------
-- Victors' plinth (empty until the Hold has a Victor)

function HoldKit.VictorsPlinth(parent: Instance, cf: CFrame, hold: HoldInfo)
	local pal = Build.palette()
	local m = Build.model(parent, "VictorsPlinth", Enum.ModelStreamingMode.Atomic)
	local at = Build.frame(cf)
	Build.part(m, at(0, 0.6, 0), Vector3.new(8, 1.2, 8), { swatch = pal.concrete })
	Build.part(m, at(0, 2.6, 0), Vector3.new(5, 2.8, 5), { Material = Enum.Material.Marble, Color = Color3.fromRGB(150, 146, 140) })
	Build.part(m, at(0, 4.2, 0), Vector3.new(5.6, 0.4, 5.6), { Material = Enum.Material.Marble, Color = Color3.fromRGB(130, 126, 120) })
	local plaque = Build.part(m, at(0, 2.6, 2.52), Vector3.new(4, 1.8, 0.05), {
		Material = Enum.Material.Metal,
		Color = Color3.fromRGB(110, 92, 60),
		CanCollide = false,
	})
	Build.sign(plaque, FRONT, "VICTORS OF " .. hold.name:upper() .. "\n— none yet —", {
		TextColor3 = Color3.fromRGB(40, 32, 22),
		Font = Enum.Font.Garamond,
		Name = "Text",
	})
	Build.tag(m, "VictorPlinth")
	m:SetAttribute("Hold", hold.id)
end

------------------------------------------------------------------------
-- Ground + rim hills shared by every Hold. Returns nothing; writes to Terrain.

export type GroundOptions = {
	size: number?,
	rimRadius: number?,
	rimHeight: number?,
	ground: Enum.Material?,
	patch: Enum.Material?,
	rim: { Enum.Material }?,
}

function HoldKit.Ground(origin: CFrame, hold: HoldInfo, opts: GroundOptions?)
	local pal = Build.palette()
	local o: GroundOptions = opts or {}
	local size = o.size or 1000
	local at = Build.frame(origin)
	Build.terrainBlock(at(0, -30, 0), Vector3.new(size, 60, size), o.ground or pal.ground)
	local rng = Random.new(hold.index * 101)
	-- Patches of slate and mud so the ground isn't flat colour
	for _ = 1, 26 do
		local x = rng:NextNumber(-size / 2.4, size / 2.4)
		local z = rng:NextNumber(-size / 2.4, size / 2.4)
		local w = rng:NextNumber(20, 60)
		Build.paint(at(x, 0, z, rng:NextNumber(0, 90)), Vector3.new(w, 4, w * rng:NextNumber(0.5, 1)), if rng:NextNumber() < 0.5 then (o.patch or pal.groundAlt) else pal.path)
	end
	-- Rim hills so the Hold feels enclosed (and nobody walks into the void).
	local rimR = o.rimRadius or 440
	local rimH = o.rimHeight or 70
	for i = 0, 47 do
		local a = i / 48 * math.pi * 2
		local r = rimR + rng:NextNumber(-20, 30)
		local radius = rng:NextNumber(55, 90)
		local center = at(math.sin(a) * r, rimH * rng:NextNumber(0.2, 0.7) - radius * 0.35, math.cos(a) * r).Position
		local rim = o.rim or { pal.rock, pal.rock, pal.groundAlt }
		Build.terrainBall(center, radius, rim[rng:NextInteger(1, #rim)])
	end
end

------------------------------------------------------------------------
-- Default layout for a Hold that hasn't had its polish pass yet.

function HoldKit.BuildDefault(parent: Instance, hold: HoldInfo, origin: CFrame): Model
	-- Required lazily: Town depends on HoldKit.
	local Town = (require :: any)(script.Parent.Town)
	local m = Build.model(parent, hold.id)
	local at = Build.frame(origin)
	HoldKit.Ground(origin, hold)
	Town.Build(m, at, hold)
	HoldKit.Checkpoint(m, at(0, 0, 210), 12)
	HoldKit.Station(m, at(0, 0, 240), hold, 200)
	-- Marker for the Hold's industry until its polish pass.
	local marker = Build.part(m, at(0, 6, -120), Vector3.new(30, 8, 1), { Color = Color3.fromRGB(30, 30, 30) })
	Build.sign(marker, FRONT, ("%s WORKS\n(%s) · UNDER CONSTRUCTION"):format(hold.name:upper(), hold.industry:upper()), {
		TextColor3 = dim(hold.accent, 1.2),
	})
	return m
end

return HoldKit
