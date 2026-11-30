--!strict
-- Remote registry. The server creates every remote at startup; clients wait for them.
-- Clients only ever send *intent*. The server validates every argument.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local EVENTS = {
	"CreatorPreview", -- client -> server: appearance table to try on (rate limited)
	"Notify", -- server -> client: { text, kind, duration }
	"CallingNews", -- server -> all: { kind, ... } ceremony updates
	"Assigned", -- server -> client: { holdId } after registration
	"StageNews", -- server -> all (Arena place): { phase, ... } show and launch updates
	"PersonalNews", -- server -> one Champion (Arena place): drills, rating, alliance invites, outfit
	"ArenaAction", -- client -> server (Arena place): { action = "ready" | "allyAccept" | "allyDecline" | "outfit", ... }
}

local FUNCTIONS = {
	"CreatorSubmit", -- client -> server: { name, gender, appearance, joinFriend } -> { ok, error? }
	"CreatorContext", -- client -> server: () -> { friendHold? } for the creator screen
}

local FOLDER_NAME = "Remotes"

local Remotes = {}

local function folder(): Folder
	if RunService:IsServer() then
		local existing = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
		if existing and existing:IsA("Folder") then
			return existing
		end
		local f = Instance.new("Folder")
		f.Name = FOLDER_NAME
		f.Parent = ReplicatedStorage
		return f
	end
	return ReplicatedStorage:WaitForChild(FOLDER_NAME) :: Folder
end

function Remotes.Init()
	assert(RunService:IsServer(), "Remotes.Init is server-only")
	local f = folder()
	for _, name in EVENTS do
		if not f:FindFirstChild(name) then
			local r = Instance.new("RemoteEvent")
			r.Name = name
			r.Parent = f
		end
	end
	for _, name in FUNCTIONS do
		if not f:FindFirstChild(name) then
			local r = Instance.new("RemoteFunction")
			r.Name = name
			r.Parent = f
		end
	end
end

function Remotes.Event(name: string): RemoteEvent
	local inst = if RunService:IsServer() then folder():FindFirstChild(name) else folder():WaitForChild(name)
	assert(inst and inst:IsA("RemoteEvent"), "Missing RemoteEvent " .. name)
	return inst
end

function Remotes.Function(name: string): RemoteFunction
	local inst = if RunService:IsServer() then folder():FindFirstChild(name) else folder():WaitForChild(name)
	assert(inst and inst:IsA("RemoteFunction"), "Missing RemoteFunction " .. name)
	return inst
end

return Remotes
