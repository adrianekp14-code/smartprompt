--!strict
-- Seasonal theme switch. The Hold builders read Theme.Palette for every
-- color/material, and the Ambience controller applies Theme.Lighting.
-- Change Theme.Active and rebuild the Holds to re-skin without editing maps.

local Theme = {}

Theme.Active = "Default"

local presets = {
	Default = {
		Palette = {
			Ground = { Color = Color3.fromRGB(74, 68, 60), Material = Enum.Material.Mud },
			Cobble = { Color = Color3.fromRGB(88, 84, 80), Material = Enum.Material.Cobblestone },
			Plank = { Color = Color3.fromRGB(86, 66, 50), Material = Enum.Material.WoodPlanks },
			Beam = { Color = Color3.fromRGB(60, 46, 36), Material = Enum.Material.Wood },
			Brick = { Color = Color3.fromRGB(78, 60, 52), Material = Enum.Material.Brick },
			Concrete = { Color = Color3.fromRGB(104, 102, 98), Material = Enum.Material.Concrete },
			Metal = { Color = Color3.fromRGB(70, 70, 72), Material = Enum.Material.DiamondPlate },
			Rust = { Color = Color3.fromRGB(78, 50, 38), Material = Enum.Material.CorrodedMetal },
			Roof = { Color = Color3.fromRGB(64, 60, 58), Material = Enum.Material.Slate },
			Soot = { Color = Color3.fromRGB(34, 32, 32), Material = Enum.Material.Slate },
			Rock = { Color = Color3.fromRGB(78, 72, 68), Material = Enum.Material.Rock },
			Cloth = { Color = Color3.fromRGB(94, 86, 72), Material = Enum.Material.Fabric },
			LampGlow = Color3.fromRGB(255, 170, 90),
			ScreenGlow = Color3.fromRGB(210, 255, 120), -- capital acid lime, leaking into the Holds
		},
		TerrainGround = Enum.Material.Mud,
		Lighting = {
			ClockTime = 16.6,
			Brightness = 2.4,
			Exposure = 0.35,
			Ambient = Color3.fromRGB(78, 74, 70),
			OutdoorAmbient = Color3.fromRGB(128, 120, 112),
			FogColor = Color3.fromRGB(120, 112, 104),
			AtmosphereDensity = 0.3,
			AtmosphereHaze = 1.5,
			AtmosphereColor = Color3.fromRGB(170, 156, 140),
			AtmosphereDecay = Color3.fromRGB(92, 78, 66),
			Saturation = -0.3,
			Contrast = 0.12,
			Tint = Color3.fromRGB(255, 240, 225),
		},
		Decor = {},
	},
	Winter = {
		PaletteOverrides = {
			Ground = { Color = Color3.fromRGB(206, 210, 214), Material = Enum.Material.Snow },
			Roof = { Color = Color3.fromRGB(214, 218, 222), Material = Enum.Material.Snow },
		},
		TerrainGround = Enum.Material.Snow,
		LightingOverrides = { FogColor = Color3.fromRGB(190, 196, 204), AtmosphereColor = Color3.fromRGB(200, 206, 214), ClockTime = 15 },
		Decor = { "Snowfall", "StringLights" },
	},
	Halloween = {
		PaletteOverrides = {},
		TerrainGround = Enum.Material.Mud,
		LightingOverrides = { ClockTime = 19.2, AtmosphereDensity = 0.55, FogColor = Color3.fromRGB(70, 60, 80), Tint = Color3.fromRGB(230, 210, 255) },
		Decor = { "Lanterns" },
	},
}

local function merge(base: { [string]: any }, over: { [string]: any }?): { [string]: any }
	local t = table.clone(base)
	if over then
		for k, v in over do
			t[k] = v
		end
	end
	return t
end

function Theme.Get(name: string?): { Palette: { [string]: any }, Lighting: { [string]: any }, TerrainGround: Enum.Material, Decor: { string } }
	local key = name or Theme.Active
	local base = presets.Default
	local p = presets[key] or base
	return {
		Palette = merge(base.Palette, (p :: any).PaletteOverrides),
		Lighting = merge(base.Lighting, (p :: any).LightingOverrides),
		TerrainGround = (p :: any).TerrainGround or base.TerrainGround,
		Decor = (p :: any).Decor or {},
	}
end

return Theme
