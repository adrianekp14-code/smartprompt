--!nocheck
-- Run with the Luau CLI from the project folder:  luau tests/Draw.spec.luau
-- Tests the Calling draw rules (GAME_DESIGN.md section 4) without Roblox.

local Draw = require("../src/server/Calling/Draw")

-- Deterministic stand-in for Roblox's Random.
local function mockRng(seed)
	local state = seed
	return {
		NextNumber = function(_self)
			state = (state * 1103515245 + 12345) % 2147483648
			return state / 2147483648
		end,
	}
end

local HOLDS = { "A", "B", "C" }
local failures, passes = 0, 0
local function check(name, cond)
	if cond then
		passes += 1
	else
		failures += 1
		print("FAIL: " .. name)
	end
end

local function opts(over)
	local o = { holds = HOLDS, slotsPerGender = 2, extraAnySlots = 0, fairCap = 0.5, allowBots = true, botFill = 1, rng = mockRng(7) }
	for k, v in over or {} do
		o[k] = v
	end
	return o
end

local function people(hold, boys, girls)
	local list = {}
	for i = 1, boys do
		table.insert(list, { id = hold .. "b" .. i, hold = hold, gender = "Boy", entries = 1 })
	end
	for i = 1, girls do
		table.insert(list, { id = hold .. "g" .. i, hold = hold, gender = "Girl", entries = 1 })
	end
	return list
end

local function concat(...)
	local out = {}
	for _, t in { ... } do
		for _, v in t do
			table.insert(out, v)
		end
	end
	return out
end

local function count(slots, pred)
	local n = 0
	for _, s in slots do
		if pred(s) then
			n += 1
		end
	end
	return n
end

-- 1. Full Holds: 2 boys + 2 girls each, all real players, no backups.
do
	local c = concat(people("A", 4, 4), people("B", 4, 4), people("C", 4, 4))
	local slots = Draw.Run(c, opts())
	check("12 slots", #slots == 12)
	check("all players", count(slots, function(s) return s.kind == "Player" end) == 12)
	check("no backups", count(slots, function(s) return s.backup ~= 0 end) == 0)
	local byId = {}
	for _, p in c do byId[p.id] = p end
	check("genders match slots", count(slots, function(s) return byId[s.id].gender == s.gender end) == 12)
	check("own hold", count(slots, function(s) return byId[s.id].hold == s.hold end) == 12)
end

-- 2. No duplicates.
do
	local c = concat(people("A", 4, 4), people("B", 4, 4), people("C", 4, 4))
	local seen, dup = {}, false
	for _, s in Draw.Run(c, opts()) do
		if s.id then
			if seen[s.id] then dup = true end
			seen[s.id] = true
		end
	end
	check("no player drawn twice", not dup)
end

-- 3. Backup 1: a Hold with only boys fills girl slots with its own boys (cap permitting).
do
	local c = concat(people("A", 8, 0), people("B", 4, 4), people("C", 4, 4))
	local slots = Draw.Run(c, opts())
	local aSlots = {}
	for _, s in slots do if s.hold == "A" then table.insert(aSlots, s) end end
	check("A has 4 players", count(aSlots, function(s) return s.kind == "Player" end) == 4)
	check("A used backup 1 twice", count(aSlots, function(s) return s.backup == 1 end) == 2)
end

-- 4. Fair-draw cap: 3 people in a Hold -> at most 2 drawn from it; rest from other Holds or bots.
do
	local c = concat(people("A", 2, 1), people("B", 6, 6), people("C", 6, 6))
	local slots = Draw.Run(c, opts())
	local fromA = 0
	for _, s in slots do
		if s.id and s.id:sub(1, 1) == "A" then fromA += 1 end
	end
	check("cap: at most 2 of 3 from A", fromA <= 2)
	local aSlots = 0
	for _, s in slots do if s.hold == "A" and s.kind ~= "Empty" then aSlots += 1 end end
	check("A's slots still filled (backup 2 or bots)", aSlots == 4)
	check("some on-behalf-of draws", count(slots, function(s) return s.onBehalfOf end) > 0)
end

-- 5. Empty server Hold -> bots fill; bots off -> empty.
do
	local c = concat(people("A", 4, 4), people("B", 4, 4))
	local slots = Draw.Run(c, opts())
	check("C filled by bots or B's spares", count(slots, function(s) return s.hold == "C" and s.kind ~= "Empty" end) == 4)
	local none = Draw.Run({}, opts({ allowBots = false }))
	check("no players, no bots -> all empty", count(none, function(s) return s.kind == "Empty" end) == 12)
	local allBots = Draw.Run({}, opts())
	check("no players -> all bots", count(allBots, function(s) return s.kind == "Bot" end) == 12)
end

-- 6. Grand Tithe extra slot.
do
	local c = concat(people("A", 4, 4), people("B", 4, 4), people("C", 4, 4))
	local slots = Draw.Run(c, opts({ extraAnySlots = 1 }))
	check("grand: 15 slots", #slots == 15)
end

-- 7. Entries formula.
do
	local cfg = { BaseEntries = 1, MissedEntryBonus = 1, MaxMissedBonus = 5, DebtMarkEntries = 2, WatchlistEntries = 3, HighRankMultiplier = 0.5 }
	check("base", Draw.Entries({ missedCallings = 0, debtMarks = 0, watchlist = false, highRank = false, boundFate = false }, cfg) == 1)
	check("missed capped at +5", Draw.Entries({ missedCallings = 9, debtMarks = 0, watchlist = false, highRank = false, boundFate = false }, cfg) == 6)
	check("debt + watchlist", Draw.Entries({ missedCallings = 0, debtMarks = 2, watchlist = true, highRank = false, boundFate = false }, cfg) == 8)
	check("high rank halves", Draw.Entries({ missedCallings = 1, debtMarks = 0, watchlist = false, highRank = true, boundFate = false }, cfg) == 1)
	check("bound fate triples", Draw.Entries({ missedCallings = 0, debtMarks = 0, watchlist = false, highRank = false, boundFate = true }, cfg) == 3)
end

-- 8. Weighting: someone with 6 entries is drawn far more often than someone with 1.
do
	local heavy, light = 0, 0
	for seed = 1, 400 do
		local c = {
			{ id = "heavy", hold = "A", gender = "Boy", entries = 6 },
			{ id = "light", hold = "A", gender = "Boy", entries = 1 },
		}
		for i = 1, 10 do table.insert(c, { id = "x" .. i, hold = "A", gender = "Girl", entries = 1 }) end
		local slots = Draw.Run(c, opts({ holds = { "A" }, slotsPerGender = 1, rng = mockRng(seed) }))
		for _, s in slots do
			if s.id == "heavy" then heavy += 1 elseif s.id == "light" then light += 1 end
		end
	end
	check(("weighting (heavy %d vs light %d)"):format(heavy, light), heavy > light * 3)
end

print(("Draw spec: %d passed, %d failed"):format(passes, failures))
if failures > 0 then
	error("tests failed")
end
