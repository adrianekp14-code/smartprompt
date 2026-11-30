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

Config.World = {
	-- Bump this when the map code changes so saved/pre-built copies are rebuilt.
	BuildVersion = 5,
	-- Terrain is owned by the map code. Clear it before rebuilding.
	ClearTerrainOnBuild = true,
	-- Holds that get their full, hand-tuned build. Others get the shared kit until they are polished.
	PolishedHolds = { "Ironvale" },
}

Config.Ranks = { "Laborer", "Foreman", "Overseer", "Hold Warden", "Citizen of Aurelion" }

return Config
