--!strict
-- Config: every tunable number for The Tithe lives here.
-- Shared with clients, so never put secrets or server-only loot tables in this file.

local RunService = game:GetService("RunService")

local IS_STUDIO = RunService:IsStudio()

local Config = {}

Config.Version = "0.1.0"

Config.Data = {
	StoreName = "TitheProfiles_v1",
	SchemaVersion = 1,
	-- "Mock": Studio play sessions use an in-memory store, so you see character creation every time.
	-- "Real": Studio uses the real DataStore (needs "Enable Studio Access to API Services").
	StudioMode = "Mock" :: "Mock" | "Real",
	AutosaveSeconds = 60,
	-- A lock older than this is treated as abandoned (crashed server).
	LockExpirySeconds = 300,
	-- How long to wait for another server to release a fresh lock before taking it over.
	LockWaitSeconds = 30,
	LockRetryInterval = 5,
}

Config.Character = {
	NameMinLength = 3,
	NameMaxLength = 16,
	-- Letters plus single spaces, hyphens and apostrophes between letters.
	NamePattern = "^%a[%a%-' ]*%a$",
	PreviewRateLimitPerSecond = 6,
	DefaultWalkSpeed = 16,
}

Config.Holds = {
	-- Balanced random: a new player goes to one of the Holds with the fewest players in this server.
	AssignBalanced = true,
	-- Distance from Aurelion (world origin) to each Hold's square.
	RingRadius = 2200,
}

Config.Calling = {
	IntervalSeconds = 20 * 60,
	-- Shorter cycle in Studio play tests so the timer can be seen working. Set to nil to use the real interval.
	StudioIntervalSeconds = (if IS_STUDIO then 4 * 60 else nil) :: number?,
	BellsSeconds = 60,
	DrawSeconds = 35,
	VolunteerSeconds = 10,
	DepartureSeconds = 15,
	GrandEverySeconds = 2 * 60 * 60,

	SlotsPerGender = 2,
	GrandExtraSlotsPerHold = 1,
	FairDrawCap = 0.5,

	NewPlayerGraceSeconds = 10 * 60,
	StudioNewPlayerGraceSeconds = (if IS_STUDIO then 0 else nil) :: number?,
	RecoverCallings = 1,

	BaseEntries = 1,
	MissedEntryBonus = 1,
	MaxMissedBonus = 5,
	DebtMarkEntries = 2,
	WatchlistEntries = 3,
	HighRankMultiplier = 0.5,
}

Config.Bots = {
	Enabled = true,
	-- 0..1: share of empty Champion slots that bots may fill. Turn down as the game grows.
	Fill = 1.0,
	MinChampions = 12,
}

Config.Places = {
	-- Set this to the Arena place's id once the place is published (Game Settings > Places).
	-- 0 = not set up yet: the Calling announces Champions but nobody is teleported.
	ArenaPlaceId = 0,
}

Config.Arena = {
	WaitForPlayersSeconds = 20, -- how long the Arena server waits for teleported Champions
	StudioBotChampions = 11, -- solo Studio test: bots to ride alongside you
	TrainingSeconds = (if IS_STUDIO then 150 else 300) :: number, -- 5 minutes (shorter in Studio)
	StylingSeconds = (if IS_STUDIO then 45 else 75) :: number,
	DrillTimeout = 60,
	AssessmentSeconds = 30,
	MaxAlliance = 4,
	ParadeSeconds = 42, -- one lap of the track
	SpotlightSeconds = 2.6, -- per Champion on the centre stage
	HallCountdown = 10,
	RiseSeconds = 9,
	SurfaceCountdown = 10,
}

Config.World = {
	-- Bump this when the map code changes so saved/pre-built copies are rebuilt.
	BuildVersion = 6,
	-- Terrain is owned by the map code. Clear it before rebuilding.
	ClearTerrainOnBuild = true,
	-- Holds that get their full, hand-tuned build. Others get the shared kit until they are polished.
	PolishedHolds = { "Ironvale" },
}

Config.Ranks = { "Laborer", "Foreman", "Overseer", "Hold Warden", "Citizen of Aurelion" }

return Config
