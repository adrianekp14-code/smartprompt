--!strict
-- Flow: the Arena place's sequence for one Tithe (server-authoritative).
--   Arrival -> Parade (Hold floats round the stadium) -> Spotlight (each Champion bows on stage)
--   -> Launch Hall (pods, countdown) -> Rise (plates up the shafts) -> Countdown -> Begin
-- Training and Styling slot in before the parade once they're built.
-- Every phase is announced to clients through the StageNews remote (UI, camera, confetti).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Holds = require(Shared.Holds)
local Appearance = require(Shared.Appearance)
local Remotes = require(Shared.Remotes)

local World = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("World")
local ArenaWorld = require(World.Capital.ArenaWorld)
local Stadium = require(World.Capital.Stadium)
local LaunchHall = require(World.Capital.LaunchHall)

local Bodies = require(script.Parent.Bodies)
local Training = require(script.Parent.Training)
local Styling = require(script.Parent.Styling)

local Flow = {}

export type Champion = Bodies.Champion

local function champion(name: string, hold: string, gender: string, player: Player?, userId: number?, tithes: number?): Champion
	return {
		name = name, hold = hold, gender = gender, player = player, userId = userId, tithes = tithes or 0,
		rating = 0, edge = nil, alliance = 0, outfit = 7, drills = {}, assessment = 0,
	}
end

local cfg = Config.Arena
local rng = Random.new()

local function news(payload: { [string]: any })
	Remotes.Event("StageNews"):FireAllClients(payload)
end

local function rootOf(c: Champion): BasePart?
	local model = if c.player then c.player.Character else c.bot
	local root = model and model:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

-- Place a Champion so their feet stand on `cf` (a surface point), held in place.
local function hold(c: Champion, cf: CFrame)
	local root = rootOf(c)
	if not root then
		return
	end
	local model = root.Parent :: Model
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local lift = if humanoid then humanoid.HipHeight + root.Size.Y / 2 else 3
	root.Anchored = true
	root.CFrame = cf * CFrame.new(0, lift, 0)
end

local function release(c: Champion)
	local root = rootOf(c)
	if root then
		root.Anchored = false
	end
end

------------------------------------------------------------------------
-- Roster

local BOT_NAMES = { "Bram", "Tessaly", "Corvin", "Mirel", "Oskar", "Wren", "Dace", "Ilsa", "Tobin", "Hesper", "Garrick", "Sable", "Fenn", "Liora", "Marek", "Nell" }

local function spawnBot(c: Champion, at: CFrame)
	local desc = Instance.new("HumanoidDescription")
	local skin = Appearance.SkinTones[rng:NextInteger(1, #Appearance.SkinTones)]
	local uniform = Appearance.Uniforms[rng:NextInteger(1, #Appearance.Uniforms)]
	desc.HeadColor = skin
	desc.TorsoColor = uniform.shirt
	desc.LeftArmColor = uniform.shirt
	desc.RightArmColor = uniform.shirt
	desc.LeftLegColor = uniform.trousers
	desc.RightLegColor = uniform.trousers
	local ok, model = pcall(function()
		return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	end)
	if not ok or not model then
		return
	end
	model.Name = c.name
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayName = c.name
	end
	model:PivotTo(at)
	model.Parent = Workspace
	c.bot = model
end

-- Champions from the teleport data (sent by the Realm), or a Studio test roster.
local function gatherRoster(): { Champion }
	local roster: { Champion } = {}
	local deadline = os.clock() + cfg.WaitForPlayersSeconds
	local data: any = nil
	repeat
		for _, p in Players:GetPlayers() do
			local ok, jd = pcall(function()
				return p:GetJoinData()
			end)
			if ok and type(jd) == "table" and type((jd :: any).TeleportData) == "table" then
				data = (jd :: any).TeleportData
			end
		end
		if data or RunService:IsStudio() and #Players:GetPlayers() > 0 then
			break
		end
		task.wait(0.5)
	until os.clock() > deadline

	if type(data) == "table" and type(data.champions) == "table" then
		for _, e in data.champions do
			local player = if type(e.userId) == "number" then Players:GetPlayerByUserId(e.userId) else nil
			table.insert(roster, champion(
				tostring(e.name or "Champion"),
				if Holds.IsValid(e.hold) then e.hold else "Ironvale",
				tostring(e.gender or "Boy"),
				player,
				if type(e.userId) == "number" then e.userId else nil,
				if type(e.tithes) == "number" then e.tithes else 0
			))
		end
	else
		-- Studio solo test: you plus bots from random Holds
		for _, p in Players:GetPlayers() do
			table.insert(roster, champion(p.DisplayName, Holds.List[rng:NextInteger(1, 12)].id, "Boy", p, p.UserId, 0))
		end
		for i = 1, cfg.StudioBotChampions do
			table.insert(roster, champion(BOT_NAMES[(i - 1) % #BOT_NAMES + 1], Holds.List[(i * 5) % 12 + 1].id, if i % 2 == 0 then "Girl" else "Boy", nil, nil, 3))
		end
	end
	return roster
end

------------------------------------------------------------------------
-- Phases

local function setScreens(stadium: Stadium.Info, text: string)
	for _, s in stadium.screens do
		local label = s:FindFirstChild("Text", true)
		if label and label:IsA("TextLabel") then
			label.Text = text
		end
	end
end

local function setCountdown(world: ArenaWorld.World, text: string)
	for _, d in world.model:GetDescendants() do
		if d.Name == "Countdown" then
			local label = d:FindFirstChild("Text", true)
			if label and label:IsA("TextLabel") then
				label.Text = text
			end
		end
	end
end

local function parade(world: ArenaWorld.World, roster: { Champion })
	local stadium = world.stadium
	-- One float per Hold present, up to four Champions each
	type Group = { hold: string, members: { Champion } }
	local groups: { Group } = {}
	local byHold: { [string]: Group } = {}
	for _, c in roster do
		local existing = byHold[c.hold]
		local g: Group
		if existing and #existing.members < 4 then
			g = existing
		else
			g = { hold = c.hold, members = {} }
			byHold[c.hold] = g
			table.insert(groups, g)
		end
		table.insert(g.members, c)
	end
	local floats: { Model } = {}
	local spacing = 0.32 -- radians between floats on the track
	for i, g in groups do
		local info = Holds.Get(g.hold)
		local f = Stadium.Float(stadium.model, stadium.path(stadium.gateT - (i - 1) * spacing), if info then info.accent else Color3.new(1, 1, 1), if info then info.name:upper() else g.hold)
		table.insert(floats, f)
	end
	local function spots(f: Model): { Attachment }
		local out = {}
		for k = 1, 4 do
			local a = f:FindFirstChild("Spot" .. k, true)
			if a and a:IsA("Attachment") then
				table.insert(out, a)
			end
		end
		return out
	end

	news({ phase = "Parade", seconds = cfg.ParadeSeconds })
	setScreens(stadium, "THE SEND-OFF")
	local start = os.clock()
	while true do
		local t = math.min(1, (os.clock() - start) / cfg.ParadeSeconds)
		-- ease in/out over one full lap
		local e = t * t * (3 - 2 * t)
		for i, f in floats do
			local cf = stadium.path(stadium.gateT - (i - 1) * spacing + e * math.pi * 2)
			f:PivotTo(cf)
			local s = spots(f)
			for k, c in groups[i].members do
				if s[k] then
					hold(c, s[k].WorldCFrame)
				end
			end
		end
		if t >= 1 then
			break
		end
		RunService.Heartbeat:Wait()
	end
end

local function spotlight(world: ArenaWorld.World, roster: { Champion })
	local stadium = world.stadium
	for i, c in roster do
		hold(c, stadium.stage * CFrame.Angles(0, math.rad(180), 0))
		local info = Holds.Get(c.hold)
		local holdName = if info then info.name:upper() else c.hold
		setScreens(stadium, ("%s\n%s · RATING %d"):format(c.name:upper(), holdName, c.rating))
		news({ phase = "Spotlight", name = c.name, hold = c.hold, rating = c.rating, index = i, total = #roster, userId = c.userId or (if c.player then c.player.UserId else nil) })
		task.wait(cfg.SpotlightSeconds)
		-- step back off the mark so the next Champion has it
		hold(c, stadium.stage * CFrame.new((i % 2 * 2 - 1) * 9, 0, -4 + (i % 4)))
	end
end

local function launch(world: ArenaWorld.World, roster: { Champion })
	news({ phase = "Descent" })
	task.wait(1.5)
	-- Spread Champions evenly round the ring (Pact partners adjacent comes with Pacts)
	local assigned: { { c: Champion, pod: LaunchHall.Pod } } = {}
	local n = #roster
	for i, c in roster do
		local podIndex = math.floor((i - 1) * LaunchHall.PODS / n) + 1
		local pod = world.pods[podIndex]
		table.insert(assigned, { c = c, pod = pod })
		hold(c, pod.stand * CFrame.Angles(0, math.pi, 0)) -- face the column / the Vault
	end
	news({ phase = "LaunchHall", seconds = cfg.HallCountdown })
	for k = cfg.HallCountdown, 1, -1 do
		setCountdown(world, ("LAUNCH IN %d"):format(k))
		news({ phase = "HallCount", n = k })
		task.wait(1)
	end
	setCountdown(world, "RISE")
	for _, a in assigned do
		local lamp = a.pod.model:FindFirstChild("PodLamp")
		if lamp and lamp:IsA("BasePart") then
			lamp.Color = Color3.fromRGB(60, 230, 90)
		end
	end
	news({ phase = "Rise", seconds = cfg.RiseSeconds })
	local bases: { CFrame } = {}
	for i, a in assigned do
		bases[i] = a.pod.plate:GetPivot()
	end
	local start = os.clock()
	while true do
		local t = math.min(1, (os.clock() - start) / cfg.RiseSeconds)
		local e = t * t * (3 - 2 * t)
		local y = e * LaunchHall.RISE
		for i, a in assigned do
			a.pod.plate:PivotTo(bases[i] + Vector3.new(0, y, 0)) -- world up: the plate pivot is rolled
			hold(a.c, a.pod.stand * CFrame.new(0, y, 0) * CFrame.Angles(0, math.pi, 0))
		end
		if t >= 1 then
			break
		end
		RunService.Heartbeat:Wait()
	end
	for k = cfg.SurfaceCountdown, 1, -1 do
		news({ phase = "Countdown", n = k })
		task.wait(1)
	end
	news({ phase = "Begin" })
	for _, a in assigned do
		release(a.c)
	end
end

------------------------------------------------------------------------

function Flow.Run(world: ArenaWorld.World)
	local roster = gatherRoster()
	-- Bodies: players spawn in the Training Facility atrium, bots are created there
	local gate = world.training.spawn
	for i, c in roster do
		local at = gate * CFrame.new((i % 4) * 3 - 4.5, 4, -math.floor(i / 4) * 3)
		if c.player then
			pcall(function()
				(c.player :: Player):LoadCharacterAsync()
			end)
		else
			spawnBot(c, at)
		end
		hold(c, at)
	end
	news({ phase = "Arrival", total = #roster })
	task.wait(3)
	Training.Run(world, roster)
	Styling.Run(world, roster)
	news({ phase = "ToStadium" })
	task.wait(1.5)
	parade(world, roster)
	spotlight(world, roster)
	launch(world, roster)
	-- Tithe gameplay (loot, combat, storm, Recall) is build step 5.
end

return Flow
