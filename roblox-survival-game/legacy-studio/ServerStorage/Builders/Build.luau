--!strict
-- Build entry point. Run from the Studio command bar (edit mode):
--   require(game.ServerStorage.Builders.Build).World()          -- lighting + Realm folders
--   require(game.ServerStorage.Builders.Build).Hold("Ironvale")  -- (re)build one Hold
--   require(game.ServerStorage.Builders.Build).Hold("Ironvale", "Winter") -- themed rebuild
-- Rebuilding deletes that Hold's model and regenerates it from code.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")

local Holds = require(ReplicatedStorage.Shared.Holds)
local Theme = require(ReplicatedStorage.Shared.Theme)
local Kit = require(script.Parent.Kit)
local HoldBase = require(script.Parent.HoldBase)

local Build = {}

local function realmFolders(): (Folder, Folder)
	local realm = workspace:FindFirstChild("Realm") :: Folder?
	if not realm then
		local f = Instance.new("Folder")
		f.Name = "Realm"
		f.Parent = workspace
		realm = f
	end
	local holds = (realm :: Folder):FindFirstChild("Holds") :: Folder?
	if not holds then
		local f = Instance.new("Folder")
		f.Name = "Holds"
		f.Parent = realm
		holds = f
	end
	return realm :: Folder, holds :: Folder
end

local function ensure(className: string, name: string, parent: Instance): Instance
	local i = parent:FindFirstChild(name)
	if not i then
		i = Instance.new(className)
		i.Name = name
		i.Parent = parent
	end
	return i :: Instance
end

function Build.World(themeName: string?)
	local theme = Theme.Get(themeName)
	local L = theme.Lighting
	realmFolders()
	Lighting.ClockTime = L.ClockTime
	Lighting.Brightness = L.Brightness
	Lighting.ExposureCompensation = L.Exposure or 0
	Lighting.Ambient = L.Ambient
	Lighting.OutdoorAmbient = L.OutdoorAmbient
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.5
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.3
	local atmo = ensure("Atmosphere", "Atmosphere", Lighting) :: Atmosphere
	atmo.Density = L.AtmosphereDensity
	atmo.Haze = L.AtmosphereHaze
	atmo.Color = L.AtmosphereColor
	atmo.Decay = L.AtmosphereDecay
	atmo.Glare = 0.2
	atmo.Offset = 0.1
	local cc = ensure("ColorCorrectionEffect", "HoldGrade", Lighting) :: ColorCorrectionEffect
	cc.Saturation = L.Saturation
	cc.Contrast = L.Contrast
	cc.TintColor = L.Tint
	cc.Brightness = 0
	local bloom = ensure("BloomEffect", "Bloom", Lighting) :: BloomEffect
	bloom.Intensity = 0.6
	bloom.Size = 26
	bloom.Threshold = 1.6
	local rays = ensure("SunRaysEffect", "SunRays", Lighting) :: SunRaysEffect
	rays.Intensity = 0.04
	rays.Spread = 0.6
	local sky = ensure("Sky", "Sky", Lighting) :: Sky
	sky.SunAngularSize = 14
	sky.CelestialBodiesShown = true
	-- cold, murky water (Saltmere's harbour and any other sea)
	local t = workspace.Terrain
	t.WaterColor = Color3.fromRGB(44, 62, 58)
	t.WaterTransparency = 0.55
	t.WaterReflectance = 0.45
	t.WaterWaveSize = 0.12
	t.WaterWaveSpeed = 8
end

function Build.Hold(holdId: string, themeName: string?): Model
	local def = Holds.ById[holdId]
	assert(def, "unknown Hold " .. tostring(holdId))
	local holdModule = script.Parent.Holds:FindFirstChild(holdId)
	assert(holdModule, "no builder for " .. holdId .. " yet")
	local theme = Theme.Get(themeName)
	local _, holdsFolder = realmFolders()

	local old = holdsFolder:FindFirstChild(holdId)
	if old then
		old:Destroy()
	end
	-- clear this Hold's terrain footprint before rebuilding
	local frame = Holds.Frame(def)
	workspace.Terrain:FillBlock(frame * CFrame.new(0, 30, 0), Vector3.new(480, 140, 480), Enum.Material.Air)

	local model = Instance.new("Model")
	model.Name = holdId
	model:SetAttribute("HoldNumber", def.Number)
	model:SetAttribute("Theme", themeName or Theme.Active)
	model.Parent = holdsFolder

	local kit = Kit.new(frame, theme.Palette, model)
	kit.Seed = def.Number * 1000
	kit.Accent = def.Accent
	local holdBuilder = require(holdModule) :: any
	kit.BackFenceGaps = holdBuilder.BackFenceGaps

	HoldBase.Build(kit, def, theme)
	holdBuilder.Build(kit, def)

	model.WorldPivot = frame
	print(("[Build] %s built: %d parts"):format(holdId, kit.Count))
	return model
end

return Build
