--!strict
-- Theme: the material/colour palette used by the map builders.
-- Seasonal reskins (snow, Halloween fog...) override entries here, so the map is rebuilt
-- with new looks without touching layout code. Set Theme.Active to switch.

export type Swatch = { material: Enum.Material, color: Color3 }

export type Palette = {
	ground: Enum.Material,
	groundAlt: Enum.Material,
	path: Enum.Material,
	plaza: Swatch,
	curb: Swatch,
	concrete: Swatch,
	brick: Swatch,
	metal: Swatch,
	rust: Swatch,
	darkMetal: Swatch,
	plate: Swatch,
	wood: Swatch,
	planks: Swatch,
	rock: Enum.Material,
	slag: Enum.Material,
	window: Color3,
	lamp: Color3,
	fireGlow: Color3,
	-- Aurelion's colours intruding into the Holds (banners, screens). Garish on purpose.
	capitalLime: Color3,
	capitalMagenta: Color3,
	capitalGold: Color3,
	snowCover: boolean,
}

local function sw(material: Enum.Material, r: number, g: number, b: number): Swatch
	return { material = material, color = Color3.fromRGB(r, g, b) }
end

local Default: Palette = {
	ground = Enum.Material.Ground,
	groundAlt = Enum.Material.Slate,
	path = Enum.Material.Mud,
	plaza = sw(Enum.Material.Cobblestone, 92, 88, 84),
	curb = sw(Enum.Material.Concrete, 108, 104, 98),
	concrete = sw(Enum.Material.Concrete, 120, 116, 110),
	brick = sw(Enum.Material.Brick, 104, 70, 58),
	metal = sw(Enum.Material.Metal, 96, 98, 100),
	rust = sw(Enum.Material.CorrodedMetal, 112, 82, 64),
	darkMetal = sw(Enum.Material.Metal, 46, 46, 48),
	plate = sw(Enum.Material.DiamondPlate, 84, 84, 86),
	wood = sw(Enum.Material.Wood, 92, 70, 50),
	planks = sw(Enum.Material.WoodPlanks, 98, 78, 58),
	rock = Enum.Material.Basalt,
	slag = Enum.Material.Basalt,
	window = Color3.fromRGB(255, 196, 120),
	lamp = Color3.fromRGB(255, 186, 110),
	fireGlow = Color3.fromRGB(255, 120, 50),
	capitalLime = Color3.fromRGB(170, 255, 40),
	capitalMagenta = Color3.fromRGB(255, 60, 190),
	capitalGold = Color3.fromRGB(255, 205, 70),
	snowCover = false,
}

local Theme = {}

Theme.Palettes = {
	Default = Default,
	-- Example seasonal override. Copy Default and change what the season needs.
	Winter = (table.clone(Default) :: Palette),
}
Theme.Palettes.Winter.ground = Enum.Material.Snow
Theme.Palettes.Winter.path = Enum.Material.Ice
Theme.Palettes.Winter.snowCover = true

Theme.Active = "Default"

function Theme.Get(): Palette
	return (Theme.Palettes :: any)[Theme.Active] or Default
end

return Theme
