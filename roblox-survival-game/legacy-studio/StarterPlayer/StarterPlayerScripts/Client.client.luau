-- Client bootstrap.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Controllers = script.Parent:WaitForChild("Controllers")
local HUD = require(Controllers:WaitForChild("HUD"))
local CreationUI = require(Controllers:WaitForChild("CreationUI"))
local Ambience = require(Controllers:WaitForChild("Ambience"))

HUD.Start()
Ambience.Start()

local warnedOffline = false
Remotes.Event("ProfileUpdated").OnClientEvent:Connect(function(profile)
	HUD.SetProfile(profile)
	if profile.Offline and not warnedOffline then
		warnedOffline = true
		HUD.Toast("Studio test: saving is off (enable API access to test saves).", 7)
	end
end)

Remotes.Event("OpenCreation").OnClientEvent:Connect(function(opts)
	CreationUI.Open(opts)
end)

Remotes.Event("Notify").OnClientEvent:Connect(function(text, seconds)
	HUD.Toast(text, seconds)
end)
