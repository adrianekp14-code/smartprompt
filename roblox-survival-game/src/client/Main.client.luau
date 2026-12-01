--!strict
-- The Tithe · client entry point. Controllers are cosmetic/UI only; the server decides everything.

local Controllers = script.Parent:WaitForChild("Controllers")

for _, name in { "AmbienceController", "HudController", "CreatorController" } do
	local module = Controllers:FindFirstChild(name)
	if module and module:IsA("ModuleScript") then
		local ok, err = pcall(function()
			(require(module) :: any).Start()
		end)
		if not ok then
			warn(("[Client] %s failed to start: %s"):format(name, tostring(err)))
		end
	end
end
