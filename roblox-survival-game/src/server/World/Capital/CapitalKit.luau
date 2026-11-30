--!strict
-- CapitalKit: Aurelion's visual language for the capital stages.
--
-- Aurelion is rich in a way that looks wrong to us and fashionable to them: clashing acid lime,
-- bubblegum magenta, mustard and iridescent chrome; glossy black lacquer; gold on everything;
-- bulbous, "melted" ornaments; neon gradients. Underneath it (the Launch Hall) is the opposite:
-- raw, cold concrete and steel, where the show's machinery lives.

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
