--!strict
-- Single registry of every remote. The server creates them, the client waits.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EVENTS = {
	"ProfileUpdated",     -- S->C: public slice of the player's save
	"OpenCreation",       -- S->C: show the character creator
	"Notify",             -- S->C: toast message
}
local FUNCTIONS = {
	"SubmitCharacter",    -- C->S: { Name, Gender, Look } -> (ok, err)
	"PreviewName",        -- C->S: name -> (ok, err)  (filter check while typing)
}

local folder: Folder
if RunService:IsServer() then
	folder = ReplicatedStorage:FindFirstChild("Remotes") :: Folder or Instance.new("Folder")
	folder.Name = "Remotes"
	for _, n in EVENTS do
		if not folder:FindFirstChild(n) then
			local r = Instance.new("RemoteEvent")
			r.Name = n
			r.Parent = folder
		end
	end
	for _, n in FUNCTIONS do
		if not folder:FindFirstChild(n) then
			local r = Instance.new("RemoteFunction")
			r.Name = n
			r.Parent = folder
		end
	end
	folder.Parent = ReplicatedStorage
else
	folder = ReplicatedStorage:WaitForChild("Remotes") :: Folder
end

local Remotes = {}

function Remotes.Event(name: string): RemoteEvent
	return folder:WaitForChild(name) :: RemoteEvent
end

function Remotes.Func(name: string): RemoteFunction
	return folder:WaitForChild(name) :: RemoteFunction
end

return Remotes
