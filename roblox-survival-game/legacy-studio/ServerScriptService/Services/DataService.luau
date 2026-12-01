--!strict
-- DataService: load/save player progress with a session lock.
-- * UpdateAsync + lock {JobId, Time} so two servers never own one save
--   (matters for the Realm <-> Arena teleports).
-- * Autosave, save on leave, save on shutdown (BindToClose).
-- * In Studio without API access it falls back to session-only data.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local DataService = {}

local function template(): { [string]: any }
	return {
		Schema = Config.Data.SchemaVersion,
		Created = false,          -- finished character creation?
		Profile = {
			Name = "",
			Gender = "",          -- "Boy" | "Girl"
			Look = { Skin = 3, Shirt = 1, Pants = 1, KeepAccessories = true },
		},
		Hold = "",                -- Hold Id, assigned once
		Marks = Config.Data.StartingMarks,
		Rank = "Laborer",
		Jobs = {},                -- [jobId] = { Level, Xp }
		Stats = { TithesPlayed = 0, Wins = 0, Eliminations = 0, PitWins = 0 },
		Calling = {
			MissedStreak = 0,     -- +1 entry per Calling not drawn (max 5)
			DebtMarks = 0,
			Watchlist = false,
			ExemptionSeals = 0,
			PactCharms = 0,
			SitOut = 0,           -- Callings left to sit out after a Tithe
			Fugitive = 0,         -- Callings left with Fugitive status
			PendingFlee = false,  -- left mid-Calling; applied on next join
		},
		Pact = nil :: number?,    -- partner UserId
		FirstJoin = os.time(),
		Playtime = 0,
		LastSeen = os.time(),
	}
end

-- Fill missing keys from the template (lets the schema grow safely).
local function reconcile(data: { [string]: any }, tmpl: { [string]: any })
	for k, v in tmpl do
		if data[k] == nil then
			data[k] = if type(v) == "table" then table.clone(v) else v
		elseif type(v) == "table" and type(data[k]) == "table" and next(v) ~= nil then
			reconcile(data[k], v)
		end
	end
end

type Session = { Data: { [string]: any }, Loaded: boolean, Offline: boolean, JoinClock: number, Released: boolean }
local sessions: { [Player]: Session } = {}
local loadedSignal = Instance.new("BindableEvent")

local store: DataStore? = nil
local storeOk = pcall(function()
	store = DataStoreService:GetDataStore(Config.Data.StoreName)
	-- Probe once: in Studio with API access off this errors immediately.
	;(store :: DataStore):GetAsync("__probe")
end)
if not storeOk then
	store = nil
	warn("[DataService] DataStores unavailable (in Studio: Game Settings > Security > Enable Studio Access to API Services). Using session-only data.")
end

local function key(userId: number): string
	return "p_" .. userId
end

local function lockIsLive(lock: any): boolean
	return type(lock) == "table" and lock.JobId ~= game.JobId and (os.time() - (lock.Time or 0)) < Config.Data.SessionLockSeconds
end

-- Returns data, or nil if it could not be loaded (player gets kicked).
local function loadAsync(player: Player): ({ [string]: any }?, boolean)
	if not store then
		return template(), true
	end
	local s = store :: DataStore
	for attempt = 1, Config.Data.LoadRetries do
		local blocked = false
		local ok, result = pcall(function()
			return s:UpdateAsync(key(player.UserId), function(old: any)
				local data = if type(old) == "table" then old else template()
				if lockIsLive(data._Lock) then
					blocked = true
					return nil -- cancel write; another server still owns it
				end
				data._Lock = { JobId = game.JobId, Time = os.time() }
				return data
			end)
		end)
		if ok and not blocked and type(result) == "table" then
			reconcile(result, template())
			return result, false
		end
		if not ok then
			warn("[DataService] load failed for", player.Name, result)
		end
		-- Locked by a server that is mid-teleport/saving: wait and retry.
		task.wait(if blocked then 4 else 2 * attempt)
		if not player.Parent then
			return nil, false
		end
	end
	-- Lock never released (server crashed): steal it after retries.
	local ok, result = pcall(function()
		return s:UpdateAsync(key(player.UserId), function(old: any)
			local data = if type(old) == "table" then old else template()
			data._Lock = { JobId = game.JobId, Time = os.time() }
			return data
		end)
	end)
	if ok and type(result) == "table" then
		reconcile(result, template())
		return result, false
	end
	return nil, false
end

local function saveAsync(player: Player, release: boolean): boolean
	local sess = sessions[player]
	if not sess or not sess.Loaded or sess.Offline or not store or sess.Released then
		return true
	end
	local data = sess.Data
	data.Playtime += os.clock() - sess.JoinClock
	sess.JoinClock = os.clock()
	data.LastSeen = os.time()
	local s = store :: DataStore
	local ok, err = pcall(function()
		s:UpdateAsync(key(player.UserId), function(old: any)
			if type(old) == "table" and lockIsLive(old._Lock) then
				return nil -- someone else owns it now; never overwrite
			end
			data._Lock = if release then nil else { JobId = game.JobId, Time = os.time() }
			return data
		end)
	end)
	if not ok then
		warn("[DataService] save failed for", player.Name, err)
	elseif release then
		sess.Released = true
	end
	return ok
end

-- PUBLIC ---------------------------------------------------------------

function DataService.Get(player: Player): { [string]: any }?
	local s = sessions[player]
	return if s and s.Loaded then s.Data else nil
end

-- Yields until the player's data is loaded (or they leave).
function DataService.WaitFor(player: Player): { [string]: any }?
	while player.Parent and not (sessions[player] and sessions[player].Loaded) do
		loadedSignal.Event:Wait()
	end
	return DataService.Get(player)
end

function DataService.Save(player: Player)
	return saveAsync(player, false)
end

-- Save and release the lock (call right before teleporting a player out).
function DataService.SaveAndRelease(player: Player)
	return saveAsync(player, true)
end

function DataService.IsOffline(player: Player): boolean
	local s = sessions[player]
	return s ~= nil and s.Offline
end

DataService.Loaded = loadedSignal.Event -- (player, data)

function DataService.Start()
	local function onJoin(player: Player)
		local data, offline = loadAsync(player)
		if not player.Parent then
			return
		end
		if not data then
			player:Kick("The Tithe couldn't load your save. Please rejoin in a moment.")
			return
		end
		sessions[player] = { Data = data, Loaded = true, Offline = offline, JoinClock = os.clock(), Released = false }
		loadedSignal:Fire(player, data)
	end

	Players.PlayerAdded:Connect(onJoin)
	for _, p in Players:GetPlayers() do
		task.spawn(onJoin, p)
	end

	Players.PlayerRemoving:Connect(function(player)
		saveAsync(player, true)
		sessions[player] = nil
		loadedSignal:Fire(player, nil) -- wake any WaitFor
	end)

	task.spawn(function()
		while true do
			task.wait(Config.Data.AutosaveSeconds)
			for p in sessions do
				task.spawn(saveAsync, p, false)
			end
		end
	end)

	game:BindToClose(function()
		if RunService:IsStudio() and not store then
			return
		end
		local pending = 0
		for p in sessions do
			pending += 1
			task.spawn(function()
				saveAsync(p, true)
				pending -= 1
			end)
		end
		local t = os.clock()
		while pending > 0 and os.clock() - t < 25 do
			task.wait(0.2)
		end
	end)
end

return DataService
