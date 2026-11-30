--!strict
-- Training: the first five minutes in Aurelion (server-authoritative).
--   * Drill stations (Blades, Bows, Traps, Survival, Climbing): activate the five targets in order,
--     as fast as you can. Best score per station is kept; the best station earns a Starting Edge.
--   * Assessment chamber: 30 seconds in front of the judges. Six pillars light up in a random
--     order; hit as many as you can. Assessment + drills set the public Rating (1-12).
--   * Scout Report holo-table: a briefing on the arena.
--   * Alliances: propose to another Champion (a prompt on their back); they accept or decline.
--   * READY: when every real Champion is ready, training ends early.
-- Bots train "off camera" and get plausible scores.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Remotes = require(Shared.Remotes)

local Bodies = require(script.Parent.Bodies)

type Champion = Bodies.Champion

local Training = {}

local cfg = Config.Arena
local rng = Random.new()

local EDGES: { [string]: string } = {
	Blades = "Whetstone: your first strike lands harder",
	Bows = "Quiver: start with five extra arrows",
	Traps = "Snare kit: start with a ready-made snare",
	Survival = "Field kit: start with a bandage and a water flask",
	Climbing = "Rope: climb faster, start with a rope",
}

local SCOUT = table.concat({
	"ARENA: THE HOLLOW · a bowl valley 600 studs across.",
	"NORTH: dense pine forest. Good cover, good for bows.",
	"EAST: river and waterfall. The main water source; caves behind the falls.",
	"SOUTH: ruins of an older Tithe. Best mid-tier loot, lots of climbing.",
	"WEST: open meadow. Forage-rich, but you can be seen from everywhere.",
	"CENTRE: the Vault. The best loot, and where most Champions die in the first minute.",
}, "\n")

local function personal(c: Champion, payload: { [string]: any })
	if c.player then
		Remotes.Event("PersonalNews"):FireClient(c.player, payload)
	end
end

local function news(payload: { [string]: any })
	Remotes.Event("StageNews"):FireAllClients(payload)
end

-- Alliances are numbered groups; every Champion starts in their own.
local nextAlliance = 0
local function newAlliance(): number
	nextAlliance += 1
	return nextAlliance
end

function Training.AllianceMembers(roster: { Champion }, id: number): { Champion }
	local out = {}
	for _, c in roster do
		if c.alliance == id then
			table.insert(out, c)
		end
	end
	return out
end

local function merge(roster: { Champion }, a: Champion, b: Champion): boolean
	if a.alliance == b.alliance then
		return false
	end
	local A = Training.AllianceMembers(roster, a.alliance)
	local B = Training.AllianceMembers(roster, b.alliance)
	if #A + #B > cfg.MaxAlliance then
		return false
	end
	for _, m in B do
		m.alliance = a.alliance
	end
	local names = {}
	for _, m in Training.AllianceMembers(roster, a.alliance) do
		table.insert(names, m.name)
	end
	for _, m in Training.AllianceMembers(roster, a.alliance) do
		personal(m, { kind = "allyFormed", members = names, alliance = a.alliance })
	end
	return true
end

local function computeRating(c: Champion): number
	local total, count = 0, 0
	for _, score in c.drills do
		total += score
		count += 1
	end
	local drillAvg = if count > 0 then total / count / 100 else 0
	-- a little credit for trying many stations
	drillAvg = math.min(1, drillAvg * (0.7 + 0.06 * count))
	local r = 1 + 11 * (0.55 * (c.assessment / 100) + 0.45 * drillAvg)
	return math.clamp(math.floor(r + 0.5), 1, 12)
end

------------------------------------------------------------------------

function Training.Run(world: any, roster: { Champion })
	local info = world.training
	local spawnCf: CFrame = info.spawn
	for _, c in roster do
		c.alliance = newAlliance()
	end

	-- Bodies into the atrium; players free to roam, bots spread round the stations
	local stationNames = { "Blades", "Bows", "Traps", "Survival", "Climbing" }
	for i, c in roster do
		local a = (i / #roster) * math.pi * 2
		if c.player then
			Bodies.Place(c, spawnCf * CFrame.new(math.cos(a) * 6, 0, math.sin(a) * 6), false)
			local model = Bodies.Model(c)
			local humanoid = model and model:FindFirstChildOfClass("Humanoid")
			if humanoid then
				humanoid.WalkSpeed = 18
			end
		else
			local st = info.stations[stationNames[(i % #stationNames) + 1]]
			local p = (st.sign * CFrame.new(rng:NextNumber(-8, 8), 0, 12)).Position
			Bodies.Place(c, CFrame.new(p.X, spawnCf.Position.Y, p.Z) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0), true)
		end
	end

	-- Drill prompts on every target
	local drillState: { [Player]: { station: string, nextOrder: number, started: number } } = {}
	local prompts: { ProximityPrompt } = {}
	local function addPrompt(part: BasePart, action: string, object: string, distance: number): ProximityPrompt
		local p = Instance.new("ProximityPrompt")
		p.ActionText = action
		p.ObjectText = object
		p.HoldDuration = 0.2
		p.MaxActivationDistance = distance
		p.RequiresLineOfSight = false
		p.Parent = part
		table.insert(prompts, p)
		return p
	end

	for name, st in info.stations do
		local total = #st.targets
		for _, part in st.targets do
			local order = part:GetAttribute("Order") :: number
			local prompt = addPrompt(part, if order == 1 then "Start drill" else "Train", name, if name == "Bows" then 8 else 10)
			prompt.Triggered:Connect(function(player: Player)
				local c = Bodies.ByPlayer(roster, player)
				if not c then
					return
				end
				local s = drillState[player]
				if order == 1 and (not s or s.station ~= name) then
					drillState[player] = { station = name, nextOrder = 2, started = os.clock() }
					personal(c, { kind = "drill", station = name, next = 2, total = total })
					return
				end
				if not s or s.station ~= name then
					personal(c, { kind = "drillHint", station = name })
					return
				end
				if os.clock() - s.started > cfg.DrillTimeout then
					drillState[player] = nil
					personal(c, { kind = "drillTimeout", station = name })
					return
				end
				if order ~= s.nextOrder then
					personal(c, { kind = "drillWrong", station = name, next = s.nextOrder })
					return
				end
				if order < total then
					s.nextOrder += 1
					personal(c, { kind = "drill", station = name, next = s.nextOrder, total = total })
					return
				end
				-- finished
				local t = os.clock() - s.started
				drillState[player] = nil
				local par = if name == "Climbing" then 45 elseif name == "Bows" then 10 else 14
				local score = math.clamp(math.floor(100 * par / math.max(t, par * 0.6) + 0.5), 5, 100)
				local best = math.max(c.drills[name] or 0, score)
				c.drills[name] = best
				personal(c, { kind = "drillDone", station = name, time = t, score = score, best = best })
			end)
		end
	end

	-- Assessment: one attempt each, six pillars in a random order, 30 seconds
	local assessing: { [Player]: { order: { number }, step: number, hits: number, ends: number } } = {}
	local assessed: { [Player]: boolean } = {}
	local startPrompt = addPrompt(info.assessmentStart, "Begin assessment", "The judges are watching", 8)
	startPrompt.HoldDuration = 0.6
	startPrompt.Triggered:Connect(function(player: Player)
		local c = Bodies.ByPlayer(roster, player)
		if not c or assessed[player] or assessing[player] then
			return
		end
		local order = {}
		for i = 1, 12 do
			table.insert(order, rng:NextInteger(1, #info.assessment))
		end
		assessing[player] = { order = order, step = 1, hits = 0, ends = Workspace:GetServerTimeNow() + cfg.AssessmentSeconds }
		personal(c, { kind = "assess", pillar = order[1], ends = assessing[player].ends, hits = 0 })
		task.delay(cfg.AssessmentSeconds, function()
			local st = assessing[player]
			if st then
				assessing[player] = nil
				assessed[player] = true
				c.assessment = math.clamp(math.floor(st.hits / 10 * 100 + 0.5), 0, 100)
				personal(c, { kind = "assessDone", hits = st.hits, score = c.assessment })
			end
		end)
	end)
	for _, pillar in info.assessment do
		local idx = pillar:GetAttribute("Assessment") :: number
		local prompt = addPrompt(pillar, "Strike", "Pillar", 9)
		prompt.HoldDuration = 0
		prompt.Triggered:Connect(function(player: Player)
			local st = assessing[player]
			local c = Bodies.ByPlayer(roster, player)
			if not st or not c then
				return
			end
			if st.order[st.step] == idx then
				st.hits += 1
				st.step += 1
				local nextPillar = st.order[st.step]
				if not nextPillar then
					-- a perfect run: the judges are impressed, and they show it
					st.hits += 2
					assessing[player] = nil
					assessed[player] = true
					c.assessment = math.clamp(math.floor(st.hits / 10 * 100 + 0.5), 0, 100)
					personal(c, { kind = "assessDone", hits = st.hits, score = c.assessment })
					return
				end
				personal(c, { kind = "assess", pillar = nextPillar, ends = st.ends, hits = st.hits })
			end
		end)
	end

	-- Scout Report
	local scoutPart = info.model:FindFirstChild("ScoutReport", true)
	if scoutPart and scoutPart:IsA("BasePart") then
		local p = addPrompt(scoutPart, "Read", "Scout Report", 12)
		p.Triggered:Connect(function(player: Player)
			local c = Bodies.ByPlayer(roster, player)
			if c then
				personal(c, { kind = "scout", text = SCOUT })
			end
		end)
	end

	-- Alliance prompts on every Champion's back (the client hides your own)
	for _, target in roster do
		local root = Bodies.Root(target)
		if root then
			local p = Instance.new("ProximityPrompt")
			p.Name = "AlliancePrompt"
			p.ActionText = "Propose alliance"
			p.ObjectText = target.name
			p.HoldDuration = 0.5
			p.MaxActivationDistance = 9
			p.RequiresLineOfSight = false
			p.Parent = root
			table.insert(prompts, p)
			p.Triggered:Connect(function(player: Player)
				local from = Bodies.ByPlayer(roster, player)
				if not from or from == target or from.alliance == target.alliance then
					return
				end
				if target.player then
					personal(target, { kind = "allyInvite", from = from.name, fromId = player.UserId })
				else
					-- bots accept most offers
					if rng:NextNumber() < 0.7 and merge(roster, from, target) then
						return
					end
					personal(from, { kind = "allyDeclined", by = target.name })
				end
			end)
		end
	end

	-- Ready-up and alliance replies from clients
	local ready: { [Player]: boolean } = {}
	local function readyCount(): (number, number)
		local r, n = 0, 0
		for _, c in roster do
			if c.player and Bodies.IsReal(c) then
				n += 1
				if ready[c.player] then
					r += 1
				end
			end
		end
		return r, n
	end
	local conn = Remotes.Event("ArenaAction").OnServerEvent:Connect(function(player: Player, payload: any)
		if type(payload) ~= "table" then
			return
		end
		local c = Bodies.ByPlayer(roster, player)
		if not c then
			return
		end
		if payload.action == "ready" then
			ready[player] = payload.value ~= false
			local r, n = readyCount()
			news({ phase = "TrainingReady", ready = r, total = n })
		elseif payload.action == "allyAccept" and type(payload.fromId) == "number" then
			local from = Bodies.ByUserId(roster, payload.fromId)
			if from and from ~= c then
				if not merge(roster, from, c) then
					personal(c, { kind = "allyFull" })
				end
			end
		elseif payload.action == "allyDecline" and type(payload.fromId) == "number" then
			local from = Bodies.ByUserId(roster, payload.fromId)
			if from then
				personal(from, { kind = "allyDeclined", by = c.name })
			end
		end
	end)

	-- The clock
	local endsAt = Workspace:GetServerTimeNow() + cfg.TrainingSeconds
	news({ phase = "Training", ends = endsAt, seconds = cfg.TrainingSeconds })
	for _, c in roster do
		personal(c, { kind = "track", recruit = c.tithes < 2 })
	end
	while Workspace:GetServerTimeNow() < endsAt do
		local remaining = math.max(0, endsAt - Workspace:GetServerTimeNow())
		for _, scr in info.screens do
			local label = scr:FindFirstChild("Text", true)
			if label and label:IsA("TextLabel") then
				label.Text = ("TRAINING  %d:%02d"):format(remaining // 60, math.floor(remaining % 60))
			end
		end
		local r, n = readyCount()
		if n > 0 and r >= n then
			break
		end
		if n == 0 and #Players:GetPlayers() == 0 then
			break
		end
		task.wait(0.5)
	end
	conn:Disconnect()
	for _, p in prompts do
		p:Destroy()
	end

	-- Bots: plausible results, and they pair up among themselves
	local loneBots: { Champion } = {}
	for _, c in roster do
		if not c.player then
			for _, name in stationNames do
				if rng:NextNumber() < 0.7 then
					c.drills[name] = rng:NextInteger(35, 95)
				end
			end
			c.assessment = rng:NextInteger(20, 90)
			if #Training.AllianceMembers(roster, c.alliance) == 1 then
				table.insert(loneBots, c)
			end
		end
	end
	for i = 1, #loneBots - 1, 2 do
		if rng:NextNumber() < 0.6 then
			merge(roster, loneBots[i], loneBots[i + 1])
		end
	end

	-- Ratings and Starting Edges
	for _, c in roster do
		c.rating = computeRating(c)
		local bestStation, bestScore = nil, -1
		for name, score in c.drills do
			if score > bestScore then
				bestStation, bestScore = name, score
			end
		end
		c.edge = if bestStation then EDGES[bestStation] else nil
		personal(c, { kind = "results", rating = c.rating, edge = c.edge, drills = c.drills, assessment = c.assessment })
	end
	news({ phase = "TrainingEnd" })
end

return Training
