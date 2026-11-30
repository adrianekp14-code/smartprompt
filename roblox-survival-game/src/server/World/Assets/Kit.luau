--!strict
-- Kit: shared helpers for the asset library generators (trees, bushes, plants, rocks, garbage,
-- clutter). Every generator builds one variant at the origin, standing on y = 0, centred on its
-- footprint, from a seeded Random, so the same variant number always gives the same model.

local Build = require(script.Parent.Parent.Build)

local Kit = {}

export type Props = { [string]: any }
export type Meta = { [string]: string } -- tags such as mood = "dead", setting = "capital"

Kit.Build = Build

-- Materials used by the library (all built-in, textured; some are overridden by the pack).
Kit.M = {
	leaf = Enum.Material.LeafyGrass,
	grass = Enum.Material.Grass,
	bark = Enum.Material.Wood,
	wood = Enum.Material.WoodPlanks,
	rock = Enum.Material.Rock,
	slate = Enum.Material.Slate,
	basalt = Enum.Material.Basalt,
	concrete = Enum.Material.Concrete,
	metal = Enum.Material.Metal,
	rust = Enum.Material.CorrodedMetal,
	plastic = Enum.Material.Plastic,
	smooth = Enum.Material.SmoothPlastic,
	fabric = Enum.Material.Fabric,
	cardboard = Enum.Material.Cardboard,
	rubber = Enum.Material.Rubber,
	glass = Enum.Material.Glass,
	neon = Enum.Material.Neon,
	brick = Enum.Material.Brick,
	ground = Enum.Material.Ground,
}

function Kit.rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

-- Pick one of a list.
function Kit.pick<T>(rng: Random, list: { T }): T
	return list[rng:NextInteger(1, #list)]
end

-- Colour with a small random shift in brightness and hue.
function Kit.vary(c: Color3, rng: Random, amount: number?): Color3
	local a = amount or 0.08
	local h, s, v = c:ToHSV()
	h = (h + rng:NextNumber(-a, a) * 0.15) % 1
	s = math.clamp(s * (1 + rng:NextNumber(-a, a)), 0, 1)
	v = math.clamp(v * (1 + rng:NextNumber(-a, a) * 1.5), 0, 1)
	return Color3.fromHSV(h, s, v)
end

local function props(material: Enum.Material, color: Color3, collide: boolean?, shadow: boolean?): Props
	return { Material = material, Color = color, CanCollide = collide == true, CastShadow = shadow ~= false }
end
Kit.props = props

function Kit.block(m: Instance, cf: CFrame, size: Vector3, material: Enum.Material, color: Color3, collide: boolean?, shadow: boolean?): Part
	return Build.part(m, cf, size, props(material, color, collide, shadow))
end

function Kit.wedge(m: Instance, cf: CFrame, size: Vector3, material: Enum.Material, color: Color3, collide: boolean?): WedgePart
	return Build.wedge(m, cf, size, props(material, color, collide))
end

function Kit.ball(m: Instance, cf: CFrame, d: number, material: Enum.Material, color: Color3, collide: boolean?, shadow: boolean?): Part
	return Build.ball(m, cf, d, props(material, color, collide, shadow))
end

-- Ellipsoid: a block with a Sphere SpecialMesh, which stretches to the part's size.
function Kit.ellipsoid(m: Instance, cf: CFrame, size: Vector3, material: Enum.Material, color: Color3, collide: boolean?): Part
	local p = Build.part(m, cf, size, props(material, color, collide))
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return p
end

-- Upright cylinder centred at cf.
function Kit.vcyl(m: Instance, cf: CFrame, h: number, d: number, material: Enum.Material, color: Color3, collide: boolean?, shadow: boolean?): Part
	return Build.vcyl(m, cf, h, d, props(material, color, collide, shadow))
end

-- Cylinder from a to b.
function Kit.rod(m: Instance, a: Vector3, b: Vector3, d: number, material: Enum.Material, color: Color3, collide: boolean?, shadow: boolean?): Part
	return Build.strut(m, a, b, d, props(material, color, collide, shadow), true)
end

-- Cylinder lying along local X at cf.
function Kit.hcyl(m: Instance, cf: CFrame, length: number, d: number, material: Enum.Material, color: Color3, collide: boolean?): Part
	return Build.cyl(m, cf, length, d, props(material, color, collide))
end

local function perpendicular(dir: Vector3): Vector3
	local up = if math.abs(dir.Y) < 0.95 then Vector3.yAxis else Vector3.xAxis
	return dir:Cross(up).Unit
end

-- A bending limb (trunk or branch) made of cylinder segments with ball joints.
-- Returns the list of points along it and the final direction.
function Kit.limb(
	m: Instance,
	start: Vector3,
	dir: Vector3,
	length: number,
	d0: number,
	d1: number,
	segments: number,
	wander: number,
	rng: Random,
	material: Enum.Material,
	color: Color3,
	collide: boolean?,
	lift: number?
): ({ Vector3 }, Vector3)
	local pts = { start }
	local p = start
	local d = dir.Unit
	local seg = length / segments
	for i = 1, segments do
		local side = perpendicular(d)
		local other = d:Cross(side).Unit
		local twist = side * rng:NextNumber(-wander, wander) + other * rng:NextNumber(-wander, wander)
		d = (d + twist + Vector3.new(0, lift or 0, 0)).Unit
		local q = p + d * seg
		local dia = d0 + (d1 - d0) * (i - 0.5) / segments
		Kit.rod(m, p, q, dia, material, color, collide)
		if i < segments then
			Kit.ball(m, CFrame.new(q), dia * 1.02, material, color, collide, false)
		end
		table.insert(pts, q)
		p = q
	end
	return pts, d
end

-- Random unit vector in the horizontal plane.
function Kit.flat(rng: Random): Vector3
	local a = rng:NextNumber(0, math.pi * 2)
	return Vector3.new(math.cos(a), 0, math.sin(a))
end

-- Random point in a disc of radius r (horizontal).
function Kit.disc(rng: Random, r: number): Vector3
	local a = rng:NextNumber(0, math.pi * 2)
	local d = math.sqrt(rng:NextNumber()) * r
	return Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
end

-- CFrame at a position with a random yaw and an optional tilt (degrees).
function Kit.place(pos: Vector3, rng: Random, tilt: number?): CFrame
	local t = math.rad(tilt or 0)
	return CFrame.new(pos)
		* CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
		* CFrame.Angles(rng:NextNumber(-t, t), 0, rng:NextNumber(-t, t))
end

-- A random rotation.
function Kit.tumble(rng: Random): CFrame
	return CFrame.Angles(rng:NextNumber(0, math.pi * 2), rng:NextNumber(0, math.pi * 2), rng:NextNumber(0, math.pi * 2))
end

return Kit
