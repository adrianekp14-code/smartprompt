--!strict
-- TitheTeleport: sends the Champions of a Calling to a fresh reserved Arena server.
-- The full roster (players and bots) travels in the teleport data so the Arena knows who rides
-- which float and which pod to fill with a bot.
-- Needs Config.Places.ArenaPlaceId (the published Arena place). Teleports don't work in Studio.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Remotes = require(Shared.Remotes)

local DataService = require(script.Parent.DataService)

export type Entry = { name: string, hold: string, gender: string, userId: number?, bot: boolean, tithes: number? }

local TitheTeleport = {}

local function notify(player: Player, text: string)
	Remotes.Event("Notify"):FireClient(player, { text = text, duration = 6 })
end

function TitheTeleport.Send(roster: { Entry })
	local travellers: { Player } = {}
	for _, e in roster do
		if e.userId then
			local p = Players:GetPlayerByUserId(e.userId)
			if p then
				table.insert(travellers, p)
			end
		end
	end
	if #travellers == 0 then
		return
	end
	-- Mark them now: they sit out the next Calling, and the Tithe counts even if the teleport fails.
	for _, p in travellers do
		local profile = DataService.Get(p)
		if profile then
			profile.recoverCallings = Config.Calling.RecoverCallings
			profile.stats.tithes += 1
		end
		task.spawn(DataService.Save, p)
	end

	local placeId = Config.Places.ArenaPlaceId
	if placeId == 0 or RunService:IsStudio() then
		for _, p in travellers do
			notify(p, if placeId == 0
				then "You have been Called. (The Arena place isn't set up yet: set Config.Places.ArenaPlaceId.)"
				else "You have been Called. (Teleporting to the Arena only works in a published game.)")
		end
		return
	end

	local ok, err = pcall(function()
		local code, serverId = TeleportService:ReserveServer(placeId)
		local options = Instance.new("TeleportOptions")
		-- Current API: ReservedServerId. Older engines used ReservedServerAccessCode.
		local okNew = pcall(function()
			options.ReservedServerId = serverId
		end)
		if not okNew then
			(options :: any).ReservedServerAccessCode = code
		end
		options:SetTeleportData({ champions = roster, originJobId = game.JobId, originPlaceId = game.PlaceId })
		TeleportService:TeleportAsync(placeId, travellers, options)
	end)
	if not ok then
		warn("[TitheTeleport] Teleport failed:", err)
		for _, p in travellers do
			notify(p, "The train to Aurelion was delayed. You'll ride with the next Calling.")
		end
	end
end

return TitheTeleport
