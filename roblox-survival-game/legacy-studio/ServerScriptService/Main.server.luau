--!strict
-- Boots every server service in order.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
require(ReplicatedStorage.Shared.Remotes) -- creates the remotes first

local Services = script.Parent:WaitForChild("Services")
local order = { "DataService", "TeleportHub", "CharacterService" }

for _, name in order do
	local mod = require(Services:WaitForChild(name)) :: any
	if mod.Start then
		mod.Start()
	end
end

print(("[The Tithe] %s server ready (%s)"):format(Config.GetPlaceKind(), game.JobId ~= "" and game.JobId or "studio"))
