--!strict
-- PASTE YOUR TEXTURE IDS HERE.
--
-- 1. In Studio: View > Asset Manager > Bulk Import, select every PNG in roblox-survival-game/textures/
--    (skip contact_sheet.png). Wait for the upload to finish.
-- 2. In Asset Manager > Images, right-click each image > Copy ID to Clipboard, and paste it below
--    next to its file name, e.g.  Brick_color = "rbxassetid://1234567890",
--    Only *_color and *_normal are required; roughness/metalness make it look better.
-- 3. In the Command Bar run:  require(game.ServerScriptService.Server.World.Materials).Apply()
--    then save the place. (Rebuilding the map also applies them.)

return {
	Brick_color = "",
	Brick_normal = "",
	Brick_roughness = "",

	Concrete_color = "",
	Concrete_normal = "",
	Concrete_roughness = "",

	Corrugated_color = "",
	Corrugated_normal = "",
	Corrugated_roughness = "",
	Corrugated_metalness = "",

	SteelPaint_color = "",
	SteelPaint_normal = "",
	SteelPaint_roughness = "",
	SteelPaint_metalness = "",

	ChippedPaint_color = "",
	ChippedPaint_normal = "",
	ChippedPaint_roughness = "",

	Cobble_color = "",
	Cobble_normal = "",
	Cobble_roughness = "",

	Asphalt_color = "",
	Asphalt_normal = "",
	Asphalt_roughness = "",

	Pavement_color = "",
	Pavement_normal = "",
	Pavement_roughness = "",

	Plaster_color = "",
	Plaster_normal = "",
	Plaster_roughness = "",

	Roofing_color = "",
	Roofing_normal = "",
	Roofing_roughness = "",

	Planks_color = "",
	Planks_normal = "",
	Planks_roughness = "",

	TreadPlate_color = "",
	TreadPlate_normal = "",
	TreadPlate_roughness = "",
	TreadPlate_metalness = "",

	Canvas_color = "",
	Canvas_normal = "",
	Canvas_roughness = "",

	CoalGround_color = "",
	CoalGround_normal = "",
	CoalGround_roughness = "",

	Mud_color = "",
	Mud_normal = "",
	Mud_roughness = "",
}
