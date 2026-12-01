--!strict
-- Build: small helpers for code-driven construction.
-- Every map piece is made from these, so materials/colours can be re-themed in one place
-- (see Shared/Theme) and layouts can be tweaked by editing numbers.

local CollectionService = game:GetService("CollectionService")
local Workspace = game:GetService("Workspace")

local Theme = require(game:GetService("ReplicatedStorage").Shared.Theme)
local TexturePack = require(game:GetService("ReplicatedStorage").Shared.TexturePack)

export type Props = { [string]: any }
export type At = (x: number, y: number, z: number, ry: number?) -> CFrame

local Build = {}

local terrain = Workspace.Terrain

-- Apply props. `swatch = Theme swatch` sets Material + Color in one go.
local function apply(inst: Instance, props: Props?)
	if not props then
		return
	end
	for key, value in props do
		if key == "swatch" then
			(inst :: any).Material = value.material;
			(inst :: any).Color = value.color
		elseif key == "tags" then
			for _, tag in value do
				CollectionService:AddTag(inst, tag)
			end
		elseif key == "attrs" then
			for k, v in value do
				inst:SetAttribute(k, v)
			end
		else
			(inst :: any)[key] = value
		end
	end
end
Build.apply = apply

local function base(inst: BasePart, parent: Instance, cf: CFrame, size: Vector3, props: Props?): BasePart
	inst.Anchored = true
	inst.TopSurface = Enum.SurfaceType.Smooth
	inst.BottomSurface = Enum.SurfaceType.Smooth
	inst.Size = size
	inst.CFrame = cf
	inst.Material = Enum.Material.SmoothPlastic
	apply(inst, props)
	if TexturePack.Active then
		inst.Color = TexturePack.Tint(inst.Material, inst.Color)
	end
	inst.Parent = parent
	return inst
end

function Build.part(parent: Instance, cf: CFrame, size: Vector3, props: Props?): Part
	return base(Instance.new("Part"), parent, cf, size, props) :: Part
end

function Build.wedge(parent: Instance, cf: CFrame, size: Vector3, props: Props?): WedgePart
	return base(Instance.new("WedgePart"), parent, cf, size, props) :: WedgePart
end

function Build.corner(parent: Instance, cf: CFrame, size: Vector3, props: Props?): CornerWedgePart
	return base(Instance.new("CornerWedgePart"), parent, cf, size, props) :: CornerWedgePart
end

function Build.truss(parent: Instance, cf: CFrame, height: number, props: Props?): TrussPart
	local t = Instance.new("TrussPart")
	t.Anchored = true
	t.Size = Vector3.new(2, math.max(2, math.floor(height / 2) * 2), 2)
	t.CFrame = cf
	apply(t, props)
	if TexturePack.Active then
		t.Color = TexturePack.Tint(t.Material, t.Color)
	end
	t.Parent = parent
	return t
end

-- Cylinder whose axis runs along cf's X axis.
function Build.cyl(parent: Instance, cf: CFrame, length: number, diameter: number, props: Props?): Part
	local p = Build.part(parent, cf, Vector3.new(length, diameter, diameter), props)
	p.Shape = Enum.PartType.Cylinder
	return p
end

-- Upright cylinder: `cf` is the centre, axis along cf's Y.
function Build.vcyl(parent: Instance, cf: CFrame, height: number, diameter: number, props: Props?): Part
	return Build.cyl(parent, cf * CFrame.Angles(0, 0, math.rad(90)), height, diameter, props)
end

function Build.ball(parent: Instance, cf: CFrame, diameter: number, props: Props?): Part
	local p = Build.part(parent, cf, Vector3.one * diameter, props)
	p.Shape = Enum.PartType.Ball
	return p
end

-- A beam-like part spanning two points (pipes, cables, braces, rails).
function Build.strut(parent: Instance, a: Vector3, b: Vector3, thickness: number, props: Props?, round: boolean?): Part
	local length = (b - a).Magnitude
	local mid = (a + b) / 2
	if round then
		-- Cylinder axis is X, so point X along a->b.
		local cf = CFrame.lookAt(mid, b) * CFrame.Angles(0, math.rad(90), 0)
		return Build.cyl(parent, cf, length, thickness, props)
	end
	return Build.part(parent, CFrame.lookAt(mid, b), Vector3.new(thickness, thickness, length), props)
end

function Build.model(parent: Instance, name: string, streaming: Enum.ModelStreamingMode?): Model
	local m = Instance.new("Model")
	m.Name = name
	if streaming then
		m.ModelStreamingMode = streaming
	end
	m.Parent = parent
	return m
end

function Build.folder(parent: Instance, name: string): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

function Build.light(parent: Instance, className: "PointLight" | "SpotLight" | "SurfaceLight", props: Props?): Light
	local l = Instance.new(className) :: Light
	l.Shadows = false
	apply(l, props)
	l.Parent = parent
	return l
end

-- Text on a part face. Returns the SurfaceGui and its TextLabel.
function Build.sign(part: BasePart, face: Enum.NormalId, text: string, props: Props?): (SurfaceGui, TextLabel)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 24
	gui.LightInfluence = 0.6
	gui.MaxDistance = 260
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.Michroma
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(220, 214, 200)
	label.Text = text
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0.06, 0)
	pad.PaddingRight = UDim.new(0.06, 0)
	pad.PaddingTop = UDim.new(0.1, 0)
	pad.PaddingBottom = UDim.new(0.1, 0)
	pad.Parent = label
	apply(label, props)
	label.Parent = gui
	gui.Parent = part
	return gui, label
end

-- Particle presets using Roblox's built-in particle textures (no uploads needed).
Build.Textures = {
	Smoke = "rbxasset://textures/particles/smoke_main.dds",
	Fire = "rbxasset://textures/particles/fire_main.dds",
	Spark = "rbxasset://textures/particles/sparkles_main.dds",
}

function Build.smoke(parent: BasePart | Attachment, props: Props?): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture = Build.Textures.Smoke
	e.Color = ColorSequence.new(Color3.fromRGB(70, 66, 64), Color3.fromRGB(120, 116, 112))
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.15, 0.55),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 6), NumberSequenceKeypoint.new(1, 22) })
	e.Lifetime = NumberRange.new(9, 14)
	e.Rate = 3
	e.Speed = NumberRange.new(6, 9)
	e.SpreadAngle = Vector2.new(10, 10)
	e.Acceleration = Vector3.new(2.5, 1.5, 0.8) -- drift with the wind
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-12, 12)
	e.LightInfluence = 1
	e.LightEmission = 0
	e.EmissionDirection = Enum.NormalId.Top
	apply(e, props)
	e.Parent = parent
	return e
end

function Build.embers(parent: BasePart | Attachment, props: Props?): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture = Build.Textures.Spark
	e.Color = ColorSequence.new(Color3.fromRGB(255, 170, 70), Color3.fromRGB(255, 90, 30))
	e.LightEmission = 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
	e.Lifetime = NumberRange.new(1.5, 3)
	e.Rate = 8
	e.Speed = NumberRange.new(4, 9)
	e.SpreadAngle = Vector2.new(30, 30)
	e.Acceleration = Vector3.new(1, 2, 0)
	e.EmissionDirection = Enum.NormalId.Top
	apply(e, props)
	e.Parent = parent
	return e
end

function Build.tag(inst: Instance, tag: string): Instance
	CollectionService:AddTag(inst, tag)
	return inst
end

-- Local frame helper: at(x, y, z, yawDegrees) -> world CFrame relative to `origin`.
function Build.frame(origin: CFrame): At
	return function(x: number, y: number, z: number, ry: number?): CFrame
		return origin * CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(ry or 0), 0)
	end
end

------------------------------------------------------------------------
-- Terrain
-- Roblox smooths terrain so a fill topped at y = 0 renders about 2 studs high.
-- Every fill is sunk to compensate, keeping paving and roads above the ground.
local SURFACE_FIX = Vector3.new(0, -2, 0)

function Build.terrainBlock(cf: CFrame, size: Vector3, material: Enum.Material)
	terrain:FillBlock(cf + SURFACE_FIX, size, material)
end

function Build.terrainBall(center: Vector3, radius: number, material: Enum.Material)
	terrain:FillBall(center + SURFACE_FIX, radius, material)
end

function Build.terrainCylinder(cf: CFrame, height: number, radius: number, material: Enum.Material)
	terrain:FillCylinder(cf + SURFACE_FIX, height, radius, material)
end

function Build.terrainWedge(cf: CFrame, size: Vector3, material: Enum.Material)
	terrain:FillWedge(cf + SURFACE_FIX, size, material)
end

-- Repaint the top layer of the ground (paths, patches) without changing its height.
function Build.paint(cf: CFrame, size: Vector3, material: Enum.Material)
	terrain:FillBlock(cf * CFrame.new(0, -2, 0) + SURFACE_FIX, Vector3.new(size.X, 4, size.Z), material)
end

-- Recolour an existing part, keeping the texture-pack tint rule.
function Build.setColor(part: BasePart, color: Color3)
	part.Color = if TexturePack.Active then TexturePack.Tint(part.Material, color) else color
end

function Build.palette(): Theme.Palette
	return Theme.Get()
end

return Build
