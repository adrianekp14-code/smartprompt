--!strict
-- RealmBuilder: builds the whole Realm map (12 Holds + Intake; Aurelion and the rail network
-- come in build step 2b) into Workspace.Realm.
--
-- Run it in EDIT mode from Studio's Command Bar to look at / polish the map without playing:
--   require(game.ServerScriptService.Server.World.RealmBuilder).Build()
--   require(game.ServerScriptService.Server.World.RealmBuilder).Build({ only = "Ironvale" })
-- Then fly to a Hold with:
--   require(game.ServerScriptService.Server.World.RealmBuilder).Focus("Ironvale")

local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Holds = require(Shared.Holds)
local Layout = require(Shared.Layout)

local HoldKit = require(script.Parent.HoldKit)
local Intake = require(script.Parent.Intake)
local Prefab = require(script.Parent.Prefab)

type Builder = (parent: Instance, hold: Holds.HoldInfo, origin: CFrame) -> Model

-- Hand-built Holds. Each module exposes Build(parent, hold, origin).
local CUSTOM: { [string]: Builder } = {
	Ironvale = require(script.Parent.Holds.Ironvale).Build,
}

local RealmBuilder = {}

export type Options = { only: string? }

function RealmBuilder.Build(opts: Options?): Model
	local only = opts and opts.only
	local started = os.clock()
	local failed = false

	local existing = Workspace:FindFirstChild("Realm")
	if existing then
		existing:Destroy()
	end
	Prefab.Clear()
	if Config.World.ClearTerrainOnBuild then
		Workspace.Terrain:Clear()
	end

	local realm = Instance.new("Model")
	realm.Name = "Realm"
	realm.Parent = Workspace

	Intake.Build(realm, Layout.IntakeOrigin)

	local holdsFolder = Instance.new("Folder")
	holdsFolder.Name = "Holds"
	holdsFolder.Parent = realm

	for _, hold in Holds.List do
		if only == nil or only == hold.id then
			local origin = Layout.HoldOrigin(hold.id)
			local builder = CUSTOM[hold.id]
			local ok, err = pcall(function()
				if builder then
					builder(holdsFolder, hold, origin)
				else
					HoldKit.BuildDefault(holdsFolder, hold, origin)
				end
			end)
			if not ok then
				failed = true
				warn(("[RealmBuilder] %s failed: %s"):format(hold.id, tostring(err)))
			end
			task.wait() -- yield between Holds so the server stays responsive
		end
	end

	-- Only a complete, error-free map may be reused by the server (not a one-Hold preview).
	if only == nil and not failed then
		realm:SetAttribute("BuildVersion", Config.World.BuildVersion)
	end

	local parts = 0
	for _, d in realm:GetDescendants() do
		if d:IsA("BasePart") then
			parts += 1
		end
	end
	print(("[RealmBuilder] Built %s in %.2fs (%d parts)"):format(only or "the Realm", os.clock() - started, parts))
	return realm
end

-- Is there an up-to-date pre-built Realm in the place file?
function RealmBuilder.IsCurrent(): boolean
	local existing = Workspace:FindFirstChild("Realm")
	return existing ~= nil and existing:GetAttribute("BuildVersion") == Config.World.BuildVersion
end

-- Edit-mode helper: move the Studio camera to look at a Hold's square.
function RealmBuilder.Focus(holdId: string)
	local origin = Layout.HoldOrigin(holdId)
	local cam = Workspace.CurrentCamera
	cam.CFrame = CFrame.lookAt((origin * CFrame.new(0, 60, 150)).Position, origin.Position)
end

return RealmBuilder
