--!strict
-- The Tithe · Arena place client. Cosmetic only: ambience, the show UI, camera and crowd.

local Client = script.Parent

for _, path in { { "Controllers", "AmbienceController" }, { "StageController" }, { "PrepController" } } do
	local node: Instance? = Client
	for _, name in path do
		node = node and node:WaitForChild(name, 10)
	end
	if node and node:IsA("ModuleScript") then
		local ok, err = pcall(function()
			(require(node) :: any).Start()
		end)
		if not ok then
			warn("[ArenaClient] " .. node.Name .. " failed: " .. tostring(err))
		end
	end
end
