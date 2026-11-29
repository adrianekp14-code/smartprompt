--!strict
-- Draw: the Calling's selection rules, as a pure function (no Roblox services) so it can be tested.
--
-- Per Hold: slots for each gender (2 boys + 2 girls by default, plus "Any" extra slots in a Grand Tithe).
-- Unfilled slots are backed up in this order (GAME_DESIGN.md section 4):
--   1. the other gender from the same Hold
--   2. the same gender from another Hold with spare eligible players ("Called on behalf of")
--   3. a bot (if allowed)
--   4. left empty
-- Fair-draw cap: no Hold gives up more than ceil(cap * its eligible players) people in one Calling.

export type Gender = "Boy" | "Girl"

export type Candidate = {
	id: string, -- player key (e.g. tostring(UserId))
	hold: string,
	gender: Gender,
	entries: number, -- > 0
}

export type Slot = {
	hold: string,
	gender: Gender | "Any",
	kind: "Player" | "Bot" | "Empty",
	id: string?, -- candidate id when kind == "Player"
	onBehalfOf: boolean, -- drawn from another Hold to fill this one
	backup: number, -- 0 = normal draw, 1/2/3 = which backup rule filled it
}

export type Options = {
	holds: { string },
	slotsPerGender: number,
	extraAnySlots: number,
	fairCap: number,
	allowBots: boolean,
	botFill: number, -- 0..1 share of otherwise-empty slots bots may take
	rng: Random,
}

local Draw = {}

local BOTH: { Gender } = { "Boy", "Girl" }

local function weightedPick(pool: { Candidate }, rng: Random): number?
	local total = 0
	for _, c in pool do
		total += c.entries
	end
	if total <= 0 then
		return nil
	end
	local roll = rng:NextNumber() * total
	for i, c in pool do
		roll -= c.entries
		if roll <= 0 then
			return i
		end
	end
	return #pool
end

function Draw.Run(candidates: { Candidate }, opts: Options): { Slot }
	-- pools[hold][gender] = remaining candidates
	local pools: { [string]: { [Gender]: { Candidate } } } = {}
	local capLeft: { [string]: number } = {}
	for _, hold in opts.holds do
		pools[hold] = { Boy = {}, Girl = {} }
	end
	local eligibleCount: { [string]: number } = {}
	for _, c in candidates do
		local pool = pools[c.hold]
		if pool and c.entries > 0 then
			table.insert(pool[c.gender], c)
			eligibleCount[c.hold] = (eligibleCount[c.hold] or 0) + 1
		end
	end
	for _, hold in opts.holds do
		capLeft[hold] = math.ceil((eligibleCount[hold] or 0) * opts.fairCap)
	end

	-- Build the slot list.
	local slots: { Slot } = {}
	for _, hold in opts.holds do
		for _, gender: Gender in BOTH do
			for _ = 1, opts.slotsPerGender do
				local slot: Slot = { hold = hold, gender = gender, kind = "Empty", onBehalfOf = false, backup = 0 }
				table.insert(slots, slot)
			end
		end
		for _ = 1, opts.extraAnySlots do
			local slot: Slot = { hold = hold, gender = "Any", kind = "Empty", onBehalfOf = false, backup = 0 }
			table.insert(slots, slot)
		end
	end

	local function take(slot: Slot, fromHold: string, gender: Gender, backup: number): boolean
		if capLeft[fromHold] <= 0 then
			return false
		end
		local pool = pools[fromHold][gender]
		local i = weightedPick(pool, opts.rng)
		if not i then
			return false
		end
		local c = table.remove(pool, i) :: Candidate
		capLeft[fromHold] -= 1
		slot.kind = "Player"
		slot.id = c.id
		slot.onBehalfOf = fromHold ~= slot.hold
		slot.backup = backup
		return true
	end

	-- Normal draw: own Hold, own gender ("Any" slots take either gender, boys and girls alternate).
	for _, slot in slots do
		if slot.gender == "Any" then
			local first: Gender = if opts.rng:NextNumber() < 0.5 then "Boy" else "Girl"
			local second: Gender = if first == "Boy" then "Girl" else "Boy"
			local _ = take(slot, slot.hold, first, 0) or take(slot, slot.hold, second, 0)
		else
			take(slot, slot.hold, slot.gender :: Gender, 0)
		end
	end

	-- Backup 1: other gender, same Hold.
	for _, slot in slots do
		if slot.kind == "Empty" and slot.gender ~= "Any" then
			local other: Gender = if slot.gender == "Boy" then "Girl" else "Boy"
			take(slot, slot.hold, other, 1)
		end
	end

	-- Backup 2: same gender from another Hold with spare eligible players (most spare first).
	for _, slot in slots do
		if slot.kind == "Empty" then
			local genders: { Gender } = if slot.gender == "Any" then BOTH else { slot.gender :: Gender }
			local best: string? = nil
			local bestGender: Gender? = nil
			local bestSpare = 0
			for _, hold in opts.holds do
				if hold ~= slot.hold and capLeft[hold] > 0 then
					for _, g: Gender in genders do
						local spare = #pools[hold][g]
						if spare > bestSpare then
							best, bestGender, bestSpare = hold, g, spare
						end
					end
				end
			end
			if best and bestGender then
				take(slot, best, bestGender, 2)
			end
		end
	end

	-- Backup 3: bots.
	if opts.allowBots then
		for _, slot in slots do
			if slot.kind == "Empty" and opts.rng:NextNumber() < opts.botFill then
				slot.kind = "Bot"
				slot.backup = 3
			end
		end
	end

	return slots
end

-- Entries for one player (GAME_DESIGN.md section 4, "Odds").
export type EntryFactors = {
	missedCallings: number,
	debtMarks: number,
	watchlist: boolean,
	highRank: boolean,
	boundFate: boolean,
}

export type EntryConfig = {
	BaseEntries: number,
	MissedEntryBonus: number,
	MaxMissedBonus: number,
	DebtMarkEntries: number,
	WatchlistEntries: number,
	HighRankMultiplier: number,
}

function Draw.Entries(f: EntryFactors, cfg: EntryConfig): number
	local entries = cfg.BaseEntries
		+ math.min(f.missedCallings * cfg.MissedEntryBonus, cfg.MaxMissedBonus)
		+ f.debtMarks * cfg.DebtMarkEntries
		+ (if f.watchlist then cfg.WatchlistEntries else 0)
	if f.highRank then
		entries *= cfg.HighRankMultiplier
	end
	if f.boundFate then
		entries *= 3
	end
	return entries
end

return Draw
