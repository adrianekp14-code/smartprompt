--!strict
-- Materials: installs the texture pack as MaterialVariants and overrides the base materials,
-- so every Brick/Concrete/CorrodedMetal/... surface in the game (parts AND terrain) uses it.
--
-- MaterialVariant maps can only be set from Studio (edit mode / Command Bar / plugins), so run:
--   require(game.ServerScriptService.Server.World.Materials).Apply()
-- after pasting ids into ReplicatedStorage.Shared.TextureIds, then save the place.
-- At runtime this is attempted too; if Roblox refuses, the saved variants are used.

local MaterialService = game:GetService("MaterialService")
local Workspace = game:GetService("Workspace")

local TexturePack = require(game:GetService("ReplicatedStorage").Shared.TexturePack)

local Materials = {}

local PREFIX = "Tithe_"

-- Designed terrain colours (textured result averages to these).
local TERRAIN_COLORS: { [Enum.Material]: Color3 } = {
	[Enum.Material.Ground] = Color3.fromRGB(74, 66, 56),
	[Enum.Material.Mud] = Color3.fromRGB(58, 50, 42),
}

function Materials.Apply(): number
	local applied = 0
	for name, entry in TexturePack.Data do
		local color = TexturePack.Id(name, "color")
		if color ~= "" then
			local ok, err = pcall(function()
				local variant = MaterialService:FindFirstChild(PREFIX .. name)
				if not (variant and variant:IsA("MaterialVariant")) then
					variant = Instance.new("MaterialVariant")
					variant.Name = PREFIX .. name
				end
				local mv = variant :: MaterialVariant
				mv.BaseMaterial = entry.base
				mv.StudsPerTile = entry.studs
				mv.MaterialPattern = Enum.MaterialPattern.Regular
				mv.ColorMap = color
				mv.NormalMap = TexturePack.Id(name, "normal")
				mv.RoughnessMap = TexturePack.Id(name, "roughness")
				mv.MetalnessMap = TexturePack.Id(name, "metalness")
				mv.Parent = MaterialService
				MaterialService:SetBaseMaterialOverride(entry.base, mv.Name)
				-- Terrain multiplies by its material colour too.
				local terrainColor = TERRAIN_COLORS[entry.base]
				if terrainColor then
					Workspace.Terrain:SetMaterialColor(entry.base, TexturePack.Tint(entry.base, terrainColor))
				end
			end)
			if ok then
				applied += 1
			else
				warn(("[Materials] Could not apply %s (run Apply() from the Studio Command Bar): %s"):format(name, tostring(err)))
				break
			end
		end
	end
	if applied > 0 then
		print(("[Materials] Texture pack applied: %d materials"):format(applied))
	end
	return applied
end

return Materials
