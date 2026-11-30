--!strict
-- CallingService: the 20-minute Calling cycle (skeleton).
--
-- Callings are aligned to the wall clock (every :00, :20, :40 UTC), so every Realm server
-- agrees on when the next one is. That is what a pooled, cross-server Calling will need later.
-- Every 2 hours on the clock it is a Grand Tithe.
--
-- Phases (replicated as Workspace attributes so every client HUD can show them):
--   Waiting -> Bells (60s before) -> Drawing -> Volunteers -> Departure -> Waiting
--
-- Done here: timer, phases, eligibility, entries, the draw (with gender backups, fair cap, bots),
-- and updating missed/recovery counters. Still to build (build order step 3): the Herald
-- ceremony and cutscenes, volunteering and Pacts, fleeing, and the teleport to the Arena place.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Holds = require(Shared.Holds)
local Remotes = require(Shared.Remotes)

local DataService = require(script.Parent.DataService)
local Draw = require(script.Parent.Parent.Calling.Draw)
local TitheTeleport = require(script.Parent.TitheTeleport)

export type Phase = "Waiting" | "Bells" | "Drawing" | "Volunteers" | "Departure"

local CallingService = {}

local rng = Random.new()
local cfg = Config.Calling

local BOT_NAMES = {
	"Bram", "Tessaly", "Corvin", "Mirel", "Oskar", "Wren", "Dace", "Ilsa", "Tobin", "Hesper",
	"Garrick", "Sable", "Fenn", "Liora", "Marek", "Nell", "Rook", "Elsbet", "Ansel", "Junia",
}

local function interval(): number
	return cfg.StudioIntervalSeconds or cfg.IntervalSeconds
end

local function nextCallingAfter(t: number): number
	local i = interval()
	return (math.floor(t / i) + 1) * i
end

local function setPhase(phase: Phase, endsAt: number)
	Workspace:SetAttribute("CallingPhase", phase)
	Workspace:SetAttribute("CallingPhaseEnds", endsAt)
end

local function news(payload: { [string]: any })
	Remotes.Event("CallingNews"):FireAllClients(payload)
end

local function graceSeconds(): number
	return cfg.StudioNewPlayerGraceSeconds or cfg.NewPlayerGraceSeconds
end

-- Is this player in the draw right now? Returns false + reason when not.
function CallingService.Eligibility(player: Player): (boolean, string?)
	local profile = DataService.Get(player)
	if not profile or not profile.registered then
		return false, "unregistered"
	end
	if profile.victor or profile.rank >= #Config.Ranks then
		return false, "exempt"
	end
	if DataService.Playtime(player) < graceSeconds() then
		return false, "grace"
	end
	if profile.recoverCallings > 0 then
		return false, "recovering"
	end
	if player:GetAttribute("UseExemptionSeal") == true and profile.exemptionSeals > 0 then
		return false, "sealed"
	end
	return true, nil
end

-- Champions of the latest draw, handed to TitheTeleport at departure.
local lastRoster: { TitheTeleport.Entry } = {}

local function runDraw(isGrand: boolean): { Draw.Slot }
	table.clear(lastRoster)
	local candidates: { Draw.Candidate } = {}
	local byId: { [string]: Player } = {}
	local eligiblePlayers: { Player } = {}

	for _, player in Players:GetPlayers() do
		local profile = DataService.Get(player)
		local eligible, reason = CallingService.Eligibility(player)
		if profile and eligible then
			local id = tostring(player.UserId)
			byId[id] = player
			table.insert(eligiblePlayers, player)
			table.insert(candidates, {
				id = id,
				hold = profile.hold,
				gender = profile.gender :: Draw.Gender,
				entries = Draw.Entries({
					missedCallings = profile.missedCallings,
					debtMarks = profile.debtMarks,
					watchlist = profile.watchlist or profile.fugitiveCallings > 0,
					highRank = profile.rank >= 3,
					boundFate = false,
				}, cfg),
			})
		elseif profile and reason == "sealed" then
			profile.exemptionSeals -= 1
			player:SetAttribute("UseExemptionSeal", false)
		end
	end

	local holdIds: { string } = {}
	for _, h in Holds.List do
		table.insert(holdIds, h.id)
	end

	local slots = Draw.Run(candidates, {
		holds = holdIds,
		slotsPerGender = cfg.SlotsPerGender,
		extraAnySlots = if isGrand then cfg.GrandExtraSlotsPerHold else 0,
		fairCap = cfg.FairDrawCap,
		allowBots = Config.Bots.Enabled,
		botFill = Config.Bots.Fill,
		rng = rng,
	})

	-- Update counters: drawn players reset their missed count; everyone else eligible gains one.
	local drawn: { [string]: boolean } = {}
	for _, slot in slots do
		if slot.kind == "Player" and slot.id then
			drawn[slot.id] = true
		end
	end
	for _, player in eligiblePlayers do
		local profile = DataService.Get(player)
		if profile then
			if drawn[tostring(player.UserId)] then
				profile.missedCallings = 0
				player:SetAttribute("Called", true)
			else
				profile.missedCallings += 1
			end
		end
	end
	-- Recovery and fugitive timers tick down once per Calling for everyone.
	for _, player in Players:GetPlayers() do
		local profile = DataService.Get(player)
		if profile then
			if profile.recoverCallings > 0 and not drawn[tostring(player.UserId)] then
				profile.recoverCallings -= 1
			end
			if profile.fugitiveCallings > 0 then
				profile.fugitiveCallings -= 1
			end
		end
	end

	-- Announce (names only; the full Herald ceremony comes in build step 3).
	local announced: { { hold: string, name: string, bot: boolean, onBehalfOf: boolean } } = {}
	local botIndex = 0
	for _, slot in slots do
		if slot.kind == "Player" and slot.id then
			local player = byId[slot.id]
			local profile = player and DataService.Get(player)
			if profile then
				table.insert(announced, { hold = slot.hold, name = profile.name, bot = false, onBehalfOf = slot.onBehalfOf })
				table.insert(lastRoster, { name = profile.name, hold = slot.hold, gender = profile.gender, userId = player.UserId, bot = false, tithes = profile.stats.tithes })
			end
		elseif slot.kind == "Bot" then
			botIndex += 1
			local name = BOT_NAMES[(botIndex - 1) % #BOT_NAMES + 1]
			table.insert(announced, { hold = slot.hold, name = name, bot = true, onBehalfOf = false })
			table.insert(lastRoster, { name = name, hold = slot.hold, gender = if slot.gender == "Girl" then "Girl" else "Boy", bot = true })
		end
	end
	news({ kind = "Drawn", champions = announced, grand = isGrand })
	return slots
end

local function runCycle(callingAt: number)
	local isGrand = callingAt % cfg.GrandEverySeconds == 0
	Workspace:SetAttribute("CallingNext", callingAt)
	Workspace:SetAttribute("CallingGrand", isGrand)

	local bellsAt = callingAt - cfg.BellsSeconds
	setPhase("Waiting", bellsAt)
	local now = Workspace:GetServerTimeNow()
	if bellsAt > now then
		task.wait(bellsAt - now)
	end

	setPhase("Bells", callingAt)
	news({ kind = "Bells", grand = isGrand })
	now = Workspace:GetServerTimeNow()
	if callingAt > now then
		task.wait(callingAt - now)
	end

	local drawEnds = callingAt + cfg.DrawSeconds
	setPhase("Drawing", drawEnds)
	local ok, err = pcall(function()
		runDraw(isGrand)
	end)
	if not ok then
		warn("[CallingService] Draw failed:", err)
	end
	task.wait(math.max(0, drawEnds - Workspace:GetServerTimeNow()))

	local volunteersEnd = drawEnds + cfg.VolunteerSeconds
	setPhase("Volunteers", volunteersEnd)
	task.wait(math.max(0, volunteersEnd - Workspace:GetServerTimeNow()))

	local departEnd = volunteersEnd + cfg.DepartureSeconds
	setPhase("Departure", departEnd)
	-- Champions board the train to Aurelion (the Arena place). Walk-to-train cutscene comes with step 3.
	local roster = table.clone(lastRoster)
	task.spawn(function()
		local okSend, errSend = pcall(function()
			TitheTeleport.Send(roster)
		end)
		if not okSend then
			warn("[CallingService] Teleport failed:", errSend)
		end
	end)
	task.wait(math.max(0, departEnd - Workspace:GetServerTimeNow()))

	for _, player in Players:GetPlayers() do
		player:SetAttribute("Called", nil)
	end
end

function CallingService.Start()
	task.spawn(function()
		while true do
			local now = Workspace:GetServerTimeNow()
			-- If the next Calling is too close to run the bells properly, the cycle still runs
			-- (the bells phase is just shorter). This keeps all servers on the same clock.
			local ok, err = pcall(function()
				runCycle(nextCallingAfter(now))
			end)
			if not ok then
				warn("[CallingService] Cycle error:", err)
				task.wait(5)
			end
		end
	end)
end

return CallingService
