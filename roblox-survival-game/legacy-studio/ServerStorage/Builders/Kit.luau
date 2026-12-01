--!strict
-- Kit: building blocks for code-driven map construction.
-- All builders work in a LOCAL frame (a Hold's center, -Z toward Aurelion),
-- and colors/materials come from Theme palette keys, so a whole Hold can be
-- moved, tweaked or re-themed by editing numbers and re-running the build.
local CollectionService = game:GetService("CollectionService")

local Kit = {}
Kit.__index = Kit

export type Style = string | { Color: Color3, Material: Enum.Material }

function Kit.new(frame: CFrame, palette: { [string]: any }, parent: Instance)
	local self = setmetatable({}, Kit)
	self.Frame = frame
	self.Palette = palette
	self.Parent = parent
	self.Count = 0
	return self
end

-- Local position/yaw -> world CFrame
function Kit:At(x: number, y: number, z: number, yawDeg: number?, pitchDeg: number?, rollDeg: number?): CFrame
	return self.Frame * CFrame.new(x, y, z) * CFrame.Angles(math.rad(pitchDeg or 0), math.rad(yawDeg or 0), math.rad(rollDeg or 0))
end

function Kit:Style(style: Style): (Color3, Enum.Material)
	if type(style) == "string" then
		local s = self.Palette[style]
		assert(s, "unknown palette key " .. style)
		return s.Color, s.Material
	end
	return style.Color, style.Material
end

function Kit:Folder(name: string, parent: Instance?): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent or self.Parent
	return f
end

function Kit:Model(name: string, parent: Instance?): Model
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent or self.Parent
	return m
end

-- Core: anchored part. cf is a WORLD CFrame (use self:At).
function Kit:Part(parent: Instance, name: string, size: Vector3, cf: CFrame, style: Style, props: { [string]: any }?): BasePart
	local shape = props and props.Shape
	local p: BasePart
	if shape == "Wedge" then
		p = Instance.new("WedgePart")
	elseif shape == "Corner" then
		p = Instance.new("CornerWedgePart")
	else
		local part = Instance.new("Part")
		if shape == "Cylinder" then
			part.Shape = Enum.PartType.Cylinder
		elseif shape == "Ball" then
			part.Shape = Enum.PartType.Ball
		end
		p = part
	end
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	local c, m = self:Style(style)
	p.Color = c
	p.Material = m
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CastShadow = true
	if props then
		for k, v in props do
			if k ~= "Shape" and k ~= "Tags" then
				(p :: any)[k] = v
			end
		end
		if props.Tags then
			for _, t in props.Tags do
				CollectionService:AddTag(p, t)
			end
		end
	end
	p.Parent = parent
	self.Count += 1
	return p
end

-- Box using local coords directly.
function Kit:Box(parent: Instance, name: string, sx: number, sy: number, sz: number, x: number, y: number, z: number, style: Style, yaw: number?, props: { [string]: any }?): BasePart
	return self:Part(parent, name, Vector3.new(sx, sy, sz), self:At(x, y, z, yaw), style, props)
end

-- Cylinder standing upright (Roblox cylinders lie along X, so roll 90).
function Kit:Pillar(parent: Instance, name: string, radius: number, height: number, x: number, y: number, z: number, style: Style, props: { [string]: any }?): BasePart
	local p = props and table.clone(props) or {}
	p.Shape = "Cylinder"
	return self:Part(parent, name, Vector3.new(height, radius * 2, radius * 2), self:At(x, y + height / 2, z, 0, 0, 90), style, p)
end

-- Gable roof made of two tilted slabs + end wedges. (x,z) = house center,
-- y = eave height, w along local X, d along local Z, ridge runs along Z.
function Kit:GableRoof(parent: Instance, x: number, y: number, z: number, w: number, d: number, rise: number, yaw: number, style: Style)
	local half = w / 2
	local slope = math.sqrt(half * half + rise * rise)
	local ang = math.deg(math.atan2(rise, half))
	local base = self:At(x, y, z, yaw)
	for side = -1, 1, 2 do
		local cf = base * CFrame.new(side * half / 2, rise / 2, 0) * CFrame.Angles(0, 0, math.rad(-side * ang))
		self:Part(parent, "Roof", Vector3.new(slope + 1.2, 0.6, d + 1.6), cf, style)
	end
end

-- Window pane: dark glass, optionally lit from inside.
function Kit:Window(parent: Instance, cf: CFrame, w: number, h: number, lit: boolean, glow: Color3)
	local p = self:Part(parent, "Window", Vector3.new(w, h, 0.3), cf, { Color = if lit then glow else Color3.fromRGB(28, 30, 32), Material = if lit then Enum.Material.Neon else Enum.Material.Glass }, {
		Transparency = if lit then 0.35 else 0.2,
		CastShadow = false,
	})
	return p
end

-- Street lamp with a flickering bulb.
function Kit:Lamp(parent: Instance, x: number, z: number, yaw: number?, height: number?)
	local h = height or 13
	local m = self:Model("Lamp", parent)
	self:Pillar(m, "Post", 0.35, h, x, 0, z, "Metal")
	local arm = self:Part(m, "Arm", Vector3.new(0.4, 0.4, 3), self:At(x, h - 0.4, z, yaw) * CFrame.new(0, 0, -1.3), "Metal")
	local hood = self:Part(m, "Hood", Vector3.new(1.6, 0.5, 1.6), arm.CFrame * CFrame.new(0, -0.2, -1.4), "Soot")
	local bulb = self:Part(m, "Bulb", Vector3.new(0.8, 0.6, 0.8), hood.CFrame * CFrame.new(0, -0.5, 0), { Color = self.Palette.LampGlow, Material = Enum.Material.Neon }, {
		CastShadow = false,
		CanCollide = false,
		Tags = { "FlickerLamp" },
	})
	local light = Instance.new("PointLight")
	light.Color = self.Palette.LampGlow
	light.Range = 22
	light.Brightness = 1.4
	light.Shadows = false
	light.Parent = bulb
	return m
end

-- Propaganda screen: big black panel with a SurfaceGui that cycles lines.
function Kit:Screen(parent: Instance, name: string, w: number, h: number, cf: CFrame, lines: { string }, headline: string?)
	local frame = self:Part(parent, name .. "Frame", Vector3.new(w + 1, h + 1, 0.8), cf, "Soot")
	local scr = self:Part(parent, name, Vector3.new(w, h, 0.2), cf * CFrame.new(0, 0, -0.45), { Color = Color3.fromRGB(10, 12, 10), Material = Enum.Material.SmoothPlastic }, {
		CanCollide = false,
		Tags = { "PropagandaScreen" },
	})
	scr:SetAttribute("Lines", table.concat(lines, "|"))
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Front
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 24
	sg.LightInfluence = 0
	sg.Brightness = 1.6
	sg.MaxDistance = 400
	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.fromRGB(8, 10, 8)
	bg.BorderSizePixel = 0
	bg.Parent = sg
	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new(Color3.fromRGB(40, 12, 40), Color3.fromRGB(10, 30, 14))
	grad.Rotation = 90
	grad.Parent = bg
	local top = Instance.new("TextLabel")
	top.Name = "Headline"
	top.BackgroundTransparency = 1
	top.Position = UDim2.fromScale(0.04, 0.06)
	top.Size = UDim2.fromScale(0.92, 0.18)
	top.Font = Enum.Font.GothamBlack
	top.TextScaled = true
	top.TextColor3 = Color3.fromRGB(255, 92, 196) -- capital magenta
	top.Text = headline or "AURELION BROADCAST"
	top.Parent = bg
	local line = Instance.new("TextLabel")
	line.Name = "Line"
	line.BackgroundTransparency = 1
	line.Position = UDim2.fromScale(0.06, 0.32)
	line.Size = UDim2.fromScale(0.88, 0.56)
	line.Font = Enum.Font.GothamBold
	line.TextScaled = true
	line.TextWrapped = true
	line.TextColor3 = self.Palette.ScreenGlow
	line.Text = lines[1]
	line.Parent = bg
	sg.Parent = scr
	local glow = Instance.new("SurfaceLight")
	glow.Face = Enum.NormalId.Front
	glow.Color = Color3.fromRGB(200, 120, 220)
	glow.Brightness = 0.8
	glow.Range = 18
	glow.Angle = 100
	glow.Parent = scr
	return scr, frame
end

-- Smoke / ash emitters.
function Kit:Smoke(parent: BasePart, rate: number, color: Color3?, size: number?)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(color or Color3.fromRGB(46, 42, 40), Color3.fromRGB(90, 84, 80))
	local s = size or 8
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, s * 0.4), NumberSequenceKeypoint.new(1, s * 2.2) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(7, 11)
	e.Rate = rate
	e.Speed = NumberRange.new(6, 9)
	e.SpreadAngle = Vector2.new(12, 12)
	e.Acceleration = Vector3.new(3, 0.6, 1.5) -- drifts with the wind
	e.RotSpeed = NumberRange.new(-20, 20)
	e.Rotation = NumberRange.new(0, 360)
	e.LightInfluence = 0.8
	e.EmissionDirection = Enum.NormalId.Top
	e.Parent = parent
	return e
end

function Kit:Tag(inst: Instance, tag: string)
	CollectionService:AddTag(inst, tag)
end

return Kit
