--!strict
-- DataService: session-locked player profiles on DataStoreService.
--
-- How the lock works:
--   * Loading writes { job = game.JobId, t = os.time() } into the profile with UpdateAsync.
--   * If another live server holds a fresh lock (e.g. the player is mid-teleport and the old
--     server is still saving), we wait and retry. After Config.Data.LockWaitSeconds we take
--     the lock over. The old server's late save then sees it no longer owns the lock and
--     refuses to write, so progress can never be duplicated.
--   * Autosave refreshes the lock timestamp. Leaving / shutdown saves and releases it.
--   * A lock older than LockExpirySeconds (crashed server) is taken immediately.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Appearance = require(game:GetService("ReplicatedStorage").Shared.Appearance)

export type Profile = {
	schema: number,
	registered: boolean,
	name: string,
	gender: string, -- "Boy" | "Girl" | ""
	appearance: Appearance.Appearance,
	hold: string,
	rank: number,
	marks: number,
	playtime: number, -- seconds, across all sessions
	firstJoin: number,
	-- Calling state
	missedCallings: number,
	recoverCallings: number,
	debtMarks: number,
	watchlist: boolean,
	exemptionSeals: number,
	pactCharms: number,
	fugitiveCallings: number,
	victor: boolean,
	stats: { tithes: number, victories: number, eliminations: number },
}

type Stored = Profile & { lock: { job: string, t: number }? }

local function newProfile(): Profile
	return {
		schema = Config.Data.SchemaVersion,
		registered = false,
		name = "",
		gender = "",
		appearance = Appearance.Default(),
		hold = "",
		rank = 1,
		marks = 0,
		playtime = 0,
		firstJoin = os.time(),
		missedCallings = 0,
		recoverCallings = 0,
		debtMarks = 0,
		watchlist = false,
		exemptionSeals = 0,
		pactCharms = 0,
		fugitiveCallings = 0,
		victor = false,
		stats = { tithes = 0, victories = 0, eliminations = 0 },
	}
end

-- Fill in fields added after a profile was first saved, and run schema migrations.
local function reconcile(data: { [string]: any }): Profile
	local template = newProfile() :: any
	for key, value in template do
		if data[key] == nil then
			data[key] = value
		elseif type(value) == "table" and type(data[key]) == "table" then
			for k, v in value do
				if data[key][k] == nil then
					data[key][k] = v
				end
			end
		end
	end
	-- Future migrations go here: if data.schema < 2 then ... end
	data.schema = Config.Data.SchemaVersion
	return data :: any
end

------------------------------------------------------------------------
-- Store adapter (real DataStore, or an in-memory mock for Studio)

type Store = {
	UpdateAsync: (self: Store, key: string, fn: (any) -> any) -> any,
}

local function makeMockStore(): Store
	local memory: { [string]: string } = {}
	local mock = {}
	function mock.UpdateAsync(_self: any, key: string, fn: (any) -> any): any
		local current = memory[key]
		local decoded = if current then HttpService:JSONDecode(current) else nil
		local result = fn(decoded)
		if result ~= nil then
			memory[key] = HttpService:JSONEncode(result)
		end
		return result
	end
	return mock :: any
end

local useMock = RunService:IsStudio() and Config.Data.StudioMode == "Mock"
local store: Store
if useMock then
	store = makeMockStore()
else
	local ok, real = pcall(function()
		return DataStoreService:GetDataStore(Config.Data.StoreName)
	end)
	if ok then
		store = real :: any
	else
		warn("[DataService] DataStore unavailable, falling back to memory (progress will NOT save):", real)
		useMock = true
		store = makeMockStore()
	end
end

------------------------------------------------------------------------

local DataService = {}

local profiles: { [Player]: Profile } = {}
local sessionStart: { [Player]: number } = {}
local loadedSignal = Instance.new("BindableEvent")

DataService.ProfileLoaded = loadedSignal.Event -- (player, profile)
DataService.IsMock = useMock

local function keyFor(userId: number): string
	return "player_" .. userId
end

local function updateWithRetry(key: string, fn: (any) -> any): (boolean, any)
	local lastErr: any = nil
	for attempt = 1, 4 do
		local ok, result = pcall(function()
			return store:UpdateAsync(key, fn)
		end)
		if ok then
			return true, result
		end
		lastErr = result
		task.wait(attempt * 1.5)
	end
	return false, lastErr
end

-- Try once to take the lock. Returns: "ok", profile | "locked", nil | "error", message
local function tryAcquire(userId: number, force: boolean): (string, any)
	local status = "ok"
	local now = os.time()
	local ok, result = updateWithRetry(keyFor(userId), function(old: any)
		local data: { [string]: any } = if type(old) == "table" then old else (newProfile() :: any)
		local lock = data.lock
		if
			not force
			and type(lock) == "table"
			and lock.job ~= game.JobId
			and now - (tonumber(lock.t) or 0) < Config.Data.LockExpirySeconds
		then
			status = "locked"
			return nil -- cancel the write
		end
		data.lock = { job = game.JobId, t = now }
		return data
	end)
	if not ok then
		return "error", result
	end
	if status == "locked" then
		return "locked", nil
	end
	return "ok", result
end

function DataService.Load(player: Player): Profile?
	local deadline = os.clock() + Config.Data.LockWaitSeconds
	local status, result
	repeat
		status, result = tryAcquire(player.UserId, false)
		if status == "locked" then
			task.wait(Config.Data.LockRetryInterval)
		end
	until status ~= "locked" or os.clock() > deadline or player.Parent == nil

	if status == "locked" and player.Parent ~= nil then
		warn(("[DataService] Taking over stale session lock for %d"):format(player.UserId))
		status, result = tryAcquire(player.UserId, true)
	end

	if status ~= "ok" then
		warn("[DataService] Failed to load", player.UserId, result)
		return nil
	end
	if player.Parent == nil then
		-- Left while loading: release the lock we just took.
		DataService.ReleaseRaw(player.UserId, nil)
		return nil
	end

	local stored = result :: { [string]: any }
	stored.lock = nil
	local profile = reconcile(stored)
	profiles[player] = profile
	sessionStart[player] = os.clock()
	loadedSignal:Fire(player, profile)
	return profile
end

local function commitPlaytime(player: Player, profile: Profile)
	local started = sessionStart[player]
	if started then
		local now = os.clock()
		profile.playtime += math.floor(now - started)
		sessionStart[player] = now
	end
end

-- Write `profile` if we still own the lock. release=true clears the lock.
local function save(userId: number, profile: Profile, release: boolean): boolean
	local owned = true
	local ok, err = updateWithRetry(keyFor(userId), function(old: any)
		if type(old) == "table" and type(old.lock) == "table" and old.lock.job ~= game.JobId then
			owned = false
			return nil
		end
		local data = table.clone(profile) :: any
		data.lock = if release then nil else { job = game.JobId, t = os.time() }
		return data
	end)
	if not ok then
		warn("[DataService] Save failed", userId, err)
		return false
	end
	if not owned then
		warn("[DataService] Lock lost for", userId, "- save skipped (another server owns this profile)")
		return false
	end
	return true
end

function DataService.ReleaseRaw(userId: number, profile: Profile?)
	updateWithRetry(keyFor(userId), function(old: any)
		if type(old) ~= "table" or (type(old.lock) == "table" and old.lock.job ~= game.JobId) then
			return nil
		end
		local data = if profile then (table.clone(profile) :: any) else old
		data.lock = nil
		return data
	end)
end

function DataService.Get(player: Player): Profile?
	return profiles[player]
end

-- Seconds of play including the current session (used for new-player grace).
function DataService.Playtime(player: Player): number
	local profile = profiles[player]
	if not profile then
		return 0
	end
	local started = sessionStart[player]
	return profile.playtime + (if started then os.clock() - started else 0)
end

function DataService.Save(player: Player)
	local profile = profiles[player]
	if profile then
		commitPlaytime(player, profile)
		save(player.UserId, profile, false)
	end
end

local function release(player: Player)
	local profile = profiles[player]
	if not profile then
		return
	end
	commitPlaytime(player, profile)
	profiles[player] = nil
	sessionStart[player] = nil
	save(player.UserId, profile, true)
end

function DataService.Start()
	Players.PlayerRemoving:Connect(release)

	task.spawn(function()
		while true do
			task.wait(Config.Data.AutosaveSeconds)
			for player in profiles do
				task.spawn(DataService.Save, player)
			end
		end
	end)

	game:BindToClose(function()
		local pending = 0
		for player in profiles do
			pending += 1
			task.spawn(function()
				release(player)
				pending -= 1
			end)
		end
		local deadline = os.clock() + 25
		while pending > 0 and os.clock() < deadline do
			task.wait(0.1)
		end
	end)

	if useMock then
		print("[DataService] Using in-memory store (Studio mock). Set Config.Data.StudioMode = \"Real\" to test saving.")
	end
end

return DataService
