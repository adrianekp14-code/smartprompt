--!strict
-- THE TITHE: global config. Every tunable number lives here.
-- Shared by server and client (nothing secret in this file).

local Config = {}

-- PLACES ---------------------------------------------------------------
-- Realm = start place (12 Holds + Aurelion). Arena = reserved-server place.
-- Set Arena to the new place's id once it is created in the universe
-- (Creator Hub > The Tithe > Places > Add place). 0 = not created yet.
Config.PlaceIds = {
	Realm = 107250248095194,
	Arena = 0,
}

function Config.GetPlaceKind(): string
	if game.PlaceId == Config.PlaceIds.Arena and Config.PlaceIds.Arena ~= 0 then
		return "Arena"
	end
	return "Realm"
end

-- DATA -----------------------------------------------------------------
Config.Data = {
	StoreName = "TithePlayers_v1",
	SchemaVersion = 1,
	AutosaveSeconds = 90,
	SessionLockSeconds = 60 * 6, -- a lock older than this is considered dead
	LoadRetries = 5,
	StartingMarks = 25,
}

-- CHARACTER CREATION ---------------------------------------------------
Config.Creation = {
	NameMin = 3,
	NameMax = 16,
	Genders = { "Boy", "Girl" },
	-- Look palettes (indexes are what gets saved).
	SkinTones = {
		Color3.fromRGB(255, 224, 196), Color3.fromRGB(241, 194, 158), Color3.fromRGB(224, 172, 128),
		Color3.fromRGB(198, 134, 96), Color3.fromRGB(160, 102, 70), Color3.fromRGB(124, 78, 52),
		Color3.fromRGB(92, 58, 40), Color3.fromRGB(64, 42, 30),
	},
	-- Worn, patched Hold clothes (dull colors on purpose).
	ShirtColors = {
		Color3.fromRGB(92, 84, 76), Color3.fromRGB(110, 92, 70), Color3.fromRGB(70, 74, 78),
		Color3.fromRGB(96, 70, 60), Color3.fromRGB(72, 82, 66), Color3.fromRGB(58, 58, 64),
		Color3.fromRGB(124, 112, 92), Color3.fromRGB(84, 64, 54),
	},
	PantsColors = {
		Color3.fromRGB(52, 48, 44), Color3.fromRGB(66, 58, 48), Color3.fromRGB(44, 48, 56),
		Color3.fromRGB(78, 66, 52), Color3.fromRGB(40, 40, 40), Color3.fromRGB(60, 54, 62),
	},
}

-- THE CALLING (used in build step 3, defined now so data has the fields)
Config.Calling = {
	IntervalSeconds = 20 * 60,
	GrandTitheEveryHours = 2,
	SlotsPerHold = { Boy = 2, Girl = 2 },
	NewPlayerGraceSeconds = 10 * 60,
	FairDrawCap = 0.5,
	MaxMissedBonus = 5,
}

-- TELEPORT -------------------------------------------------------------
Config.Teleport = {
	Retries = 4,
	RetryDelay = 3,
}

-- WORLD ----------------------------------------------------------------
Config.World = {
	HoldRingRadius = 1400, -- studs from Aurelion (origin) to each Hold center
	HoldSize = 320,       -- square footprint of a Hold
	GroundY = 0,
}

Config.BotFill = 1.0 -- 0..1, turned down globally as the game grows

return Config
