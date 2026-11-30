--!strict
-- CapitalKit: Aurelion's visual language for the capital stages.
--
-- Built from real references, not neon: EUR / Olympiastadion travertine arcades and statues for the
-- Send-off stadium; Art Deco hotel salons (emerald silk, black marble, brass, crystal) for the
-- Styling Suite; daylit timber-and-maple athletic centres for Training; and the painted steel,
-- caged work lights and safety yellow of Cold War launch sites for the Launch Hall.
-- Rule: only real light sources glow (bulbs, tubes, lamp lenses, screens, flames), white or warm.
-- The old acid palette (lime, magenta, teal, violet) stays only for legacy callers.

local Build = require(script.Parent.Parent.Build)

local CapitalKit = {}

export type Props = { [string]: any }

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

CapitalKit.C = {
	lime = rgb(170, 255, 40),
	magenta = rgb(255, 50, 180),
	mustard = rgb(226, 178, 40),
	gold = rgb(212, 170, 70),
	chrome = rgb(196, 200, 214),
	lacquer = rgb(18, 16, 22),
	ivory = rgb(236, 230, 216),
	violet = rgb(120, 60, 200),
	teal = rgb(40, 220, 200),
	-- Reference palette (EUR travertine, Art Deco brass and velvet, institutional paint)
	travertine = rgb(214, 204, 184),
	travertineDark = rgb(176, 166, 148),
	brass = rgb(176, 136, 66),
	velvet = rgb(96, 26, 38),
	emerald = rgb(34, 74, 58),
	blackMarble = rgb(26, 24, 26),
	courtLine = rgb(226, 222, 210),
	safetyYellow = rgb(206, 166, 40),
	institutional = rgb(98, 110, 102), -- launch-site green-grey paint
	warmLight = rgb(255, 214, 160),
	tubeLight = rgb(236, 244, 255),
	-- Launch Hall (the machinery under the show)
	bunker = rgb(78, 80, 82),
	bunkerDark = rgb(46, 48, 50),
	steel = rgb(120, 124, 130),
	hazard = rgb(210, 170, 30),
	cold = rgb(190, 220, 255),
	warn = rgb(230, 40, 30),
}
local C = CapitalKit.C

function CapitalKit.neon(m: Instance, cf: CFrame, size: Vector3, color: Color3, transparency: number?): Part
	return Build.part(m, cf, size, {
		Material = Enum.Material.Neon,
		Color = color,
		CastShadow = false,
		CanCollide = false,
		Transparency = transparency or 0,
	})
end

function CapitalKit.chrome(m: Instance, cf: CFrame, size: Vector3, color: Color3?): Part
	return Build.part(m, cf, size, { Material = Enum.Material.Foil, Color = color or C.chrome, Reflectance = 0.25 })
end

function CapitalKit.gold(m: Instance, cf: CFrame, size: Vector3): Part
	return Build.part(m, cf, size, { Material = Enum.Material.Metal, Color = C.gold, Reflectance = 0.15 })
end

function CapitalKit.lacquer(m: Instance, cf: CFrame, size: Vector3, color: Color3?): Part
	return Build.part(m, cf, size, { Material = Enum.Material.SmoothPlastic, Color = color or C.lacquer, Reflectance = 0.08 })
end

------------------------------------------------------------------------
-- Real materials and fixtures. Light comes from fixtures, never from coloured strips.

function CapitalKit.travertine(m: Instance, cf: CFrame, size: Vector3, dark: boolean?): Part
	return Build.part(m, cf, size, { Material = Enum.Material.Limestone, Color = if dark then C.travertineDark else C.travertine })
end

function CapitalKit.brass(m: Instance, cf: CFrame, size: Vector3): Part
	return Build.part(m, cf, size, { Material = Enum.Material.Metal, Color = C.brass, Reflectance = 0.12 })
end

-- Painted floor marking (court lines, safety lines). Thin, matte, no glow.
function CapitalKit.paint(m: Instance, cf: CFrame, size: Vector3, color: Color3): Part
	return Build.part(m, cf, Vector3.new(size.X, math.max(size.Y, 0.05), size.Z), {
		Material = Enum.Material.SmoothPlastic,
		Color = color,
		CastShadow = false,
		CanCollide = false,
	})
end

-- Caged fluorescent work light (launch-site style): steel housing, wire cage, one white tube.
-- cf = centre of the fixture on its mounting surface, tube along X, light shining -Y (down).
function CapitalKit.workLight(m: Instance, cf: CFrame, length: number, light: boolean?)
	local steel = { Material = Enum.Material.Metal, Color = Color3.fromRGB(70, 74, 76) }
	Build.part(m, cf * CFrame.new(0, -0.15, 0), Vector3.new(length, 0.3, 0.8), steel)
	local tube = Build.cyl(m, cf * CFrame.new(0, -0.5, 0), length - 0.4, 0.28, { Material = Enum.Material.Neon, Color = C.tubeLight, CastShadow = false, CanCollide = false })
	for x = -length / 2 + 0.3, length / 2 - 0.3, 0.9 do
		Build.part(m, cf * CFrame.new(x, -0.55, 0), Vector3.new(0.06, 0.5, 0.7), { Material = Enum.Material.Metal, Color = Color3.fromRGB(50, 52, 54), CastShadow = false, CanCollide = false })
	end
	if light ~= false then
		Build.light(tube, "SurfaceLight", { Face = Enum.NormalId.Bottom, Range = 18, Angle = 120, Brightness = 1.1, Color = C.tubeLight })
	end
end

-- Art Deco wall sconce: brass back plate and arm, frosted glass shade, warm light.
-- cf = on the wall surface, facing out (+Z).
function CapitalKit.sconce(m: Instance, cf: CFrame, light: boolean?)
	CapitalKit.brass(m, cf * CFrame.new(0, 0, 0.1), Vector3.new(0.8, 1.6, 0.2))
	CapitalKit.brass(m, cf * CFrame.new(0, -0.2, 0.5), Vector3.new(0.15, 0.15, 0.8))
	local shade = Build.part(m, cf * CFrame.new(0, 0.3, 0.95), Vector3.new(1.1, 1.4, 1.1), {
		Material = Enum.Material.Glass,
		Color = Color3.fromRGB(250, 236, 214),
		Transparency = 0.15,
		CastShadow = false,
	})
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = shade
	Build.ball(m, cf * CFrame.new(0, 0.3, 0.95), 0.45, { Material = Enum.Material.Neon, Color = C.warmLight, CastShadow = false, CanCollide = false })
	if light ~= false then
		Build.light(shade, "PointLight", { Range = 14, Brightness = 0.9, Color = C.warmLight })
	end
end

-- Pendant light: cable, brass canopy, opal glass globe. cf = ceiling point.
function CapitalKit.pendant(m: Instance, cf: CFrame, drop: number, size: number?, light: boolean?)
	local d = size or 2.4
	Build.strut(m, cf.Position, (cf * CFrame.new(0, -drop, 0)).Position, 0.08, { Color = Color3.fromRGB(30, 30, 30), CastShadow = false, CanCollide = false })
	CapitalKit.brass(m, cf * CFrame.new(0, -drop, 0), Vector3.new(d * 0.4, 0.3, d * 0.4))
	local globe = Build.ball(m, cf * CFrame.new(0, -drop - d / 2, 0), d, { Material = Enum.Material.Glass, Color = Color3.fromRGB(248, 240, 226), Transparency = 0.1, CastShadow = false, CanCollide = false })
	Build.ball(m, cf * CFrame.new(0, -drop - d / 2, 0), d * 0.45, { Material = Enum.Material.Neon, Color = C.warmLight, CastShadow = false, CanCollide = false })
	if light ~= false then
		Build.light(globe, "PointLight", { Range = 20, Brightness = 1, Color = C.warmLight })
	end
end

-- Theatre spotlight can on a yoke, aimed at `target`.
function CapitalKit.spot(m: Instance, at: Vector3, target: Vector3, range: number?)
	local cf = CFrame.lookAt(at, target)
	local can = Build.cyl(m, cf * CFrame.Angles(0, math.rad(90), 0), 2.2, 1.4, { Material = Enum.Material.Metal, Color = Color3.fromRGB(30, 30, 32) })
	local lens = Build.part(m, cf * CFrame.new(0, 0, -1.12), Vector3.new(1.1, 1.1, 0.06), { Material = Enum.Material.Neon, Color = Color3.fromRGB(255, 246, 228), CastShadow = false, CanCollide = false })
	Build.light(lens, "SpotLight", { Face = Enum.NormalId.Front, Range = range or 60, Angle = 24, Brightness = 2.4, Color = Color3.fromRGB(255, 240, 214) })
	local _ = can
end

-- Ellipsoid ornament (the "melted" bulbs Aurelion puts on every roofline).
function CapitalKit.bulb(m: Instance, cf: CFrame, size: Vector3, props: Props): Part
	local p = Build.part(m, cf, size, props)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return p
end

-- Elliptical disc (cylinder mesh stretched to the part's size): fields, daises, rings.
function CapitalKit.ovalDisc(m: Instance, cf: CFrame, width: number, height: number, depth: number, props: Props): Part
	local p = Build.part(m, cf, Vector3.new(width, height, depth), props)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Cylinder
	-- Cylinder meshes run along X; rotate the part so the disc lies flat.
	p.Size = Vector3.new(height, width, depth)
	p.CFrame = cf * CFrame.Angles(0, 0, math.rad(90))
	mesh.Parent = p
	return p
end

-- Point on an ellipse (radii a along X, b along Z) and its tangent angle (yaw facing along the path).
function CapitalKit.ellipse(a: number, b: number, t: number): (Vector3, number)
	local p = Vector3.new(math.cos(t) * a, 0, math.sin(t) * b)
	local tangent = Vector3.new(-math.sin(t) * a, 0, math.cos(t) * b)
	return p, math.atan2(-tangent.X, -tangent.Z)
end

-- Place boxes along an ellipse ring: n segments, each `width` (radial) by `height`, top at `top`.
-- Each segment's front (+Z) faces the centre. Returns the segment CFrames.
function CapitalKit.ring(m: Instance, a: number, b: number, n: number, width: number, height: number, top: number, props: Props, origin: CFrame?): { CFrame }
	local o = origin or CFrame.new()
	local out = {}
	for i = 0, n - 1 do
		local t0 = i / n * math.pi * 2
		local t1 = (i + 1) / n * math.pi * 2
		local p0 = CapitalKit.ellipse(a, b, t0)
		local p1 = CapitalKit.ellipse(a, b, t1)
		local mid = (p0 + p1) / 2
		local len = (p1 - p0).Magnitude + 0.2
		local inward = -Vector3.new(mid.X / (a * a), 0, mid.Z / (b * b)).Unit
		local cf = o * CFrame.lookAt(mid + Vector3.new(0, top - height / 2, 0), mid + Vector3.new(0, top - height / 2, 0) - inward)
		-- lookAt faces -Z towards the target; we want +Z to face the centre, so look away from it.
		Build.part(m, cf, Vector3.new(len, height, width), props)
		table.insert(out, cf)
	end
	return out
end

return CapitalKit
