--!strict
-- The Tithe · Arena place entry point (a reserved server per Tithe).
-- Builds (or reuses) the stadium, Launch Hall and arena, then runs the show for the Champions.

local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Remotes = require(Shared.Remotes)

local World = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("World")
local ArenaWorld = require(World.Capital.ArenaWorld)
local Materials = require(World.Materials)
local Flow = require(script.Parent.Flow)

Players.CharacterAutoLoads = false
Remotes.Init()
pcall(Materials.Apply)

local world = ArenaWorld.Build()
print(("[Arena] World built (%d pods)"):format(#world.pods))

task.spawn(function()
	Flow.Run(world)
end)

Workspace.FallenPartsDestroyHeight = -200
