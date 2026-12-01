--!strict
-- TeleportHub: the two-place system (GAME_DESIGN section 2).
--   Realm -> Arena: SendToArena(champions, titheInfo)
--     Reserves a fresh private Arena server per Tithe, saves each player's
--     home server (JobId) in their teleport data, releases their save lock.
--   Arena -> Realm: ReturnHome(players)
--     Sends everyone back to the exact Realm server they came from; if that
--     server is full or gone, falls back to any public Realm server.
--   Spectators: WatchInPerson(player, accessCode) joins a running Arena.
-- The same module is meant to be copied into the Arena place.

local TeleportService = game:GetService("TeleportService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local DataService = require(script.Parent.DataService)

local TeleportHub = {}

export type TitheInfo = {
	TitheId: string,
	Edict: string?,
	Grand: boolean?,
	Pacts: { [string]: number }?, -- userId -> partner userId
}

-- Arrival info for players who just teleported in (both places use this).
local arrivals: { [Player]: { [string]: any } } = {}

local function canTeleport(): (boolean, string?)
	if RunService:IsStudio() then
		return false, "Teleports don't run in Studio playtests."
	end
	return true, nil
end

local function teleportWithRetry(placeId: number, players: { Player }, options: TeleportOptions): (boolean, string?)
	local lastErr = nil
	for attempt = 1, Config.Teleport.Retries do
		local ok, err = pcall(TeleportService.TeleportAsync, TeleportService, placeId, players, options)
		if ok then
			return true, nil
		end
		lastErr = err
		warn(("[TeleportHub] attempt %d failed: %s"):format(attempt, tostring(err)))
		task.wait(Config.Teleport.RetryDelay)
	end
	return false, tostring(lastErr)
end

-- REALM -> ARENA -------------------------------------------------------
-- Returns (ok, accessCodeOrError). The access code is what spectators use.
function TeleportHub.SendToArena(champions: { Player }, info: TitheInfo): (boolean, string?)
	if Config.PlaceIds.Arena == 0 then
		return false, "Arena place not created yet (Config.PlaceIds.Arena = 0)."
	end
	local okEnv, why = canTeleport()
	if not okEnv then
		return false, why
	end

	local okReserve, code, privateId = pcall(TeleportService.ReserveServer, TeleportService, Config.PlaceIds.Arena)
	if not okReserve then
		return false, "ReserveServer failed: " .. tostring(code)
	end

	for _, p in champions do
		DataService.SaveAndRelease(p)
	end

	local options = Instance.new("TeleportOptions")
	options.ReservedServerAccessCode = code :: string
	options:SetTeleportData({
		Kind = "Champion",
		HomePlaceId = game.PlaceId,
		HomeJobId = game.JobId,
		AccessCode = code,
		PrivateServerId = privateId,
		Tithe = info,
	})
	local ok, err = teleportWithRetry(Config.PlaceIds.Arena, champions, options)
	if not ok then
		return false, err
	end
	return true, code :: string
end

-- Spectator joins a running Arena server as an audience member.
function TeleportHub.WatchInPerson(player: Player, accessCode: string): (boolean, string?)
	local okEnv, why = canTeleport()
	if not okEnv then
		return false, why
	end
	DataService.SaveAndRelease(player)
	local options = Instance.new("TeleportOptions")
	options.ReservedServerAccessCode = accessCode
	options:SetTeleportData({ Kind = "Spectator", HomePlaceId = game.PlaceId, HomeJobId = game.JobId })
	return teleportWithRetry(Config.PlaceIds.Arena, { player }, options)
end

-- ARENA -> REALM -------------------------------------------------------
function TeleportHub.ReturnHome(players: { Player })
	local okEnv, why = canTeleport()
	if not okEnv then
		warn("[TeleportHub]", why)
		return
	end
	-- Group by home server so each group travels together.
	local groups: { [string]: { Player } } = {}
	for _, p in players do
		local a = arrivals[p]
		local home = a and a.HomeJobId or ""
		groups[home] = groups[home] or {}
		table.insert(groups[home], p)
	end
	for jobId, group in groups do
		for _, p in group do
			DataService.SaveAndRelease(p)
		end
		task.spawn(function()
			local sent = false
			if jobId ~= "" then
				local options = Instance.new("TeleportOptions")
				options.ServerInstanceId = jobId
				options:SetTeleportData({ Kind = "Returning" })
				sent = (teleportWithRetry(Config.PlaceIds.Realm, group, options))
			end
			if not sent then
				-- Home server full or closed: any public Realm server.
				local options = Instance.new("TeleportOptions")
				options:SetTeleportData({ Kind = "Returning", HomeLost = true })
				teleportWithRetry(Config.PlaceIds.Realm, group, options)
			end
		end)
	end
end

-- If a teleport fails after it started, Roblox fires this; retry once.
TeleportService.TeleportInitFailed:Connect(function(player, result, message, placeId, options)
	warn(("[TeleportHub] TeleportInitFailed for %s: %s %s"):format(player.Name, tostring(result), message))
	if result == Enum.TeleportResult.Flooded or result == Enum.TeleportResult.Failure then
		task.wait(Config.Teleport.RetryDelay)
		pcall(TeleportService.TeleportAsync, TeleportService, placeId, { player }, options)
	end
end)

function TeleportHub.ArrivalInfo(player: Player): { [string]: any }?
	return arrivals[player]
end

function TeleportHub.Start()
	local function onJoin(player: Player)
		local ok, jd = pcall(player.GetJoinData, player)
		local td = ok and jd and jd.TeleportData
		if type(td) == "table" then
			arrivals[player] = td
			player:SetAttribute("ArrivedAs", td.Kind)
		end
	end
	Players.PlayerAdded:Connect(onJoin)
	for _, p in Players:GetPlayers() do
		onJoin(p)
	end
	Players.PlayerRemoving:Connect(function(p)
		arrivals[p] = nil
	end)
end

return TeleportHub
