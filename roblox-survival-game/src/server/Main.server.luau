--!strict
-- The Tithe · Realm server entry point.
-- Boot order matters: remotes -> world -> data -> characters -> Calling.

local ServerScriptService = game:GetService("ServerScriptService")

local Server = ServerScriptService:WaitForChild("Server")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")

local Config = require(Shared.Config)
local Remotes = require(Shared.Remotes)

local RealmBuilder = require(Server.World.RealmBuilder)
local DataService = require(Server.Services.DataService)
local CharacterService = require(Server.Services.CharacterService)
local CallingService = require(Server.Services.CallingService)

print(("[The Tithe] Realm server v%s starting"):format(Config.Version))

Remotes.Init()

if not RealmBuilder.IsCurrent() then
	RealmBuilder.Build()
else
	print("[The Tithe] Using the pre-built Realm saved in the place")
end

DataService.Start()
CharacterService.Start()
CallingService.Start()

print("[The Tithe] Ready")
