--!strict
-- PrepController: the client side of Training and Styling.
--   Training: timer, READY toggle, recruit/veteran tips, highlighted next target, drill feedback,
--             Scout Report, alliance invites, and the Rating reveal.
--   Styling:  the outfit picker for your alliance.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Outfits = require(Shared.Outfits)
local Remotes = require(Shared.Remotes)
local Kit = require(script.Parent:WaitForChild("UI"):WaitForChild("Kit"))

local player = Players.LocalPlayer

local PrepController = {}

local LIME = Color3.fromRGB(236, 214, 160) -- warm ivory-gold (capital accent)
local MAGENTA = Color3.fromRGB(196, 70, 64) -- muted red (warnings)
local GOLD = Color3.fromRGB(226, 190, 90)

local RECRUIT_ORDER = { "Blades", "Bows", "Survival", "Traps", "Climbing" }

local gui: ScreenGui
local timerPill: Frame
local timerText: TextLabel
local readyBtn: TextButton
local readyInfo: TextLabel
local tip: TextLabel
local toasts: Frame
local scoutPanel: Frame
local scoutText: TextLabel
local invite: Frame
local inviteText: TextLabel
local results: Frame
local resultsRating: TextLabel
local resultsEdge: TextLabel
local picker: Frame
local pickerHeader: TextLabel
local cards: { [number]: TextButton } = {}

local endsAt = 0
local timerLabel = "TRAINING"
local isReady = false
local recruit = false
local drills: { [string]: number } = {}
local highlight: Highlight? = nil
local inviteFrom: number? = nil

------------------------------------------------------------------------
-- UI

local function panel(props: { [string]: any }): Frame
	local f = Kit.new("Frame", {
		BackgroundColor3 = Color3.fromRGB(16, 12, 20),
		BackgroundTransparency = 0.08,
		Parent = gui,
	}) :: Frame
	for k, v in props do
		(f :: any)[k] = v
	end
	Kit.corner(f, 6)
	Kit.stroke(f, GOLD, 1)
	return f
end

local function toast(text: string, color: Color3?, seconds: number?)
	local card = Kit.new("Frame", {
		BackgroundColor3 = Color3.fromRGB(16, 12, 20),
		BackgroundTransparency = 0.1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Parent = toasts,
	}) :: Frame
	Kit.corner(card, 4)
	Kit.stroke(card, color or LIME, 1)
	Kit.pad(card, 8)
	Kit.label(card, text, 15, { TextColor3 = color or Color3.new(1, 1, 1), AutomaticSize = Enum.AutomaticSize.Y, TextXAlignment = Enum.TextXAlignment.Center })
	task.delay(seconds or 4, function()
		card:Destroy()
	end)
end

local function build()
	gui = Kit.new("ScreenGui", { Name = "Prep", ResetOnSpawn = false, IgnoreGuiInset = false, Parent = player:WaitForChild("PlayerGui") }) :: ScreenGui
	Kit.autoScale(gui)

	timerPill = panel({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 8), Size = UDim2.fromOffset(230, 58), Visible = false })
	timerText = Kit.label(timerPill, "", 22, { Font = Kit.Fonts.Display, Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -24, 0, 28), TextColor3 = LIME })
	readyInfo = Kit.label(timerPill, "", 12, { Position = UDim2.fromOffset(12, 34), Size = UDim2.new(1, -24, 0, 16), TextColor3 = Kit.Colors.Muted })

	readyBtn = Kit.button(gui, "READY", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 72),
		Size = UDim2.fromOffset(230, 52),
		Font = Kit.Fonts.Display,
		TextSize = 20,
		Visible = false,
	})
	readyBtn.Activated:Connect(function()
		isReady = not isReady
		readyBtn.Text = if isReady then "READY ✓" else "READY"
		Kit.setChip(readyBtn, isReady)
		Remotes.Event("ArenaAction"):FireServer({ action = "ready", value = isReady })
	end)

	tip = Kit.label(gui, "", 15, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -18),
		Size = UDim2.fromOffset(700, 22),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextColor3 = GOLD,
		TextStrokeTransparency = 0.5,
		Visible = false,
	})

	toasts = Kit.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 150), Size = UDim2.fromOffset(440, 300), BackgroundTransparency = 1, Parent = gui }) :: Frame
	Kit.new("UIListLayout", { Padding = UDim.new(0, 6), Parent = toasts })

	scoutPanel = panel({ AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 16, 0.5, 0), Size = UDim2.fromOffset(420, 280), Visible = false })
	Kit.label(scoutPanel, "SCOUT REPORT", 18, { Font = Kit.Fonts.Display, Position = UDim2.fromOffset(14, 10), Size = UDim2.new(1, -28, 0, 24), TextColor3 = Color3.fromRGB(40, 220, 200) })
	scoutText = Kit.label(scoutPanel, "", 14, { Position = UDim2.fromOffset(14, 42), Size = UDim2.new(1, -28, 1, -100), TextYAlignment = Enum.TextYAlignment.Top })
	local close = Kit.button(scoutPanel, "CLOSE", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.fromOffset(160, 44) })
	close.Activated:Connect(function()
		scoutPanel.Visible = false
	end)

	invite = panel({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.6), Size = UDim2.fromOffset(380, 150), Visible = false })
	inviteText = Kit.label(invite, "", 18, { Position = UDim2.fromOffset(14, 14), Size = UDim2.new(1, -28, 0, 60), TextXAlignment = Enum.TextXAlignment.Center })
	local accept = Kit.button(invite, "ACCEPT", { Position = UDim2.new(0, 14, 1, -60), Size = UDim2.new(0.5, -20, 0, 46), BackgroundColor3 = Color3.fromRGB(40, 80, 40) })
	local decline = Kit.button(invite, "DECLINE", { Position = UDim2.new(0.5, 6, 1, -60), Size = UDim2.new(0.5, -20, 0, 46) })
	accept.Activated:Connect(function()
		if inviteFrom then
			Remotes.Event("ArenaAction"):FireServer({ action = "allyAccept", fromId = inviteFrom })
		end
		invite.Visible = false
	end)
	decline.Activated:Connect(function()
		if inviteFrom then
			Remotes.Event("ArenaAction"):FireServer({ action = "allyDecline", fromId = inviteFrom })
		end
		invite.Visible = false
	end)

	results = panel({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(460, 230), Visible = false })
	Kit.label(results, "THE JUDGES HAVE SPOKEN", 14, { Font = Kit.Fonts.Bold, Position = UDim2.fromOffset(0, 16), Size = UDim2.new(1, 0, 0, 18), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = Kit.Colors.Muted })
	resultsRating = Kit.label(results, "", 64, { Font = Kit.Fonts.Display, Position = UDim2.fromOffset(0, 40), Size = UDim2.new(1, 0, 0, 80), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = LIME, TextStrokeColor3 = MAGENTA, TextStrokeTransparency = 0.3 })
	resultsEdge = Kit.label(results, "", 15, { Position = UDim2.fromOffset(20, 140), Size = UDim2.new(1, -40, 0, 70), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = GOLD })

	-- Outfit picker
	picker = panel({ AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0), Size = UDim2.fromOffset(470, 620), Visible = false })
	pickerHeader = Kit.label(picker, "", 14, { Position = UDim2.fromOffset(14, 10), Size = UDim2.new(1, -28, 0, 40), TextColor3 = GOLD })
	local scroll = Kit.new("ScrollingFrame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(10, 56),
		Size = UDim2.new(1, -20, 1, -66),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		ScrollBarThickness = 4,
		BorderSizePixel = 0,
		Parent = picker,
	})
	Kit.new("UIGridLayout", { CellSize = UDim2.fromOffset(218, 96), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = scroll })
	for _, o in Outfits.List do
		local b = Kit.button(scroll, "", { LayoutOrder = o.id, TextXAlignment = Enum.TextXAlignment.Left })
		for k, c in { o.primary, o.secondary, o.trim } do
			local sw = Kit.new("Frame", { BackgroundColor3 = c, Position = UDim2.fromOffset(10 + (k - 1) * 22, 10), Size = UDim2.fromOffset(18, 18), Parent = b })
			Kit.corner(sw, 9)
		end
		Kit.label(b, o.name:upper(), 13, { Font = Kit.Fonts.Bold, Position = UDim2.fromOffset(10, 32), Size = UDim2.new(1, -20, 0, 18) })
		Kit.label(b, o.blurb, 11, { Position = UDim2.fromOffset(10, 52), Size = UDim2.new(1, -20, 0, 36), TextColor3 = Kit.Colors.Muted, TextYAlignment = Enum.TextYAlignment.Top })
		b.Activated:Connect(function()
			Remotes.Event("ArenaAction"):FireServer({ action = "outfit", id = o.id })
		end)
		cards[o.id] = b
	end
end

local function selectCard(id: number)
	for oid, b in cards do
		Kit.setChip(b, oid == id)
	end
end

------------------------------------------------------------------------
-- Highlights

local function clearHighlight()
	if highlight then
		highlight:Destroy()
		highlight = nil
	end
end

local function highlightPart(part: Instance?, color: Color3)
	clearHighlight()
	if not part then
		return
	end
	local h = Instance.new("Highlight")
	h.FillColor = color
	h.FillTransparency = 0.5
	h.OutlineColor = Color3.new(1, 1, 1)
	h.Adornee = if part.Parent and part.Parent:IsA("Model") then part.Parent else part
	h.Parent = gui
	highlight = h
end

local function findTarget(station: string, order: number): Instance?
	for _, t in CollectionService:GetTagged("DrillTarget") do
		if t:GetAttribute("Station") == station and t:GetAttribute("Order") == order then
			return t
		end
	end
	return nil
end

local function findPillar(idx: number): Instance?
	local world = Workspace:FindFirstChild("ArenaWorld")
	if not world then
		return nil
	end
	for _, d in world:GetDescendants() do
		if d:GetAttribute("Assessment") == idx then
			return d
		end
	end
	return nil
end

local function refreshTip()
	if recruit then
		for _, name in RECRUIT_ORDER do
			if not drills[name] then
				tip.Text = ("RECRUIT · Next: the %s station (step on to its first target)"):format(name:upper())
				return
			end
		end
		tip.Text = "RECRUIT · Now take your Assessment in the glass chamber. The judges set your Rating."
	else
		tip.Text = "VETERAN · Your best station earns a Starting Edge. The Assessment sets your Rating."
	end
end

-- Hide the alliance prompt on your own character
local function hideOwnPrompt(character: Model)
	task.spawn(function()
		local root = character:WaitForChild("HumanoidRootPart", 10)
		if not root then
			return
		end
		local function check(d: Instance)
			if d:IsA("ProximityPrompt") and d.Name == "AlliancePrompt" then
				d.Enabled = false
			end
		end
		for _, d in root:GetChildren() do
			check(d)
		end
		root.ChildAdded:Connect(check)
	end)
end

------------------------------------------------------------------------

local function onStage(p: any)
	if type(p) ~= "table" then
		return
	end
	if p.phase == "Training" then
		endsAt = p.ends
		timerLabel = "TRAINING"
		timerPill.Visible = true
		readyBtn.Visible = true
		tip.Visible = true
		refreshTip()
	elseif p.phase == "TrainingReady" then
		readyInfo.Text = ("%d / %d ready"):format(p.ready or 0, p.total or 0)
	elseif p.phase == "TrainingEnd" then
		readyBtn.Visible = false
		tip.Visible = false
		scoutPanel.Visible = false
		invite.Visible = false
		clearHighlight()
	elseif p.phase == "Styling" then
		results.Visible = false
		endsAt = p.ends
		timerLabel = "STYLING"
		timerPill.Visible = true
		readyInfo.Text = "Pick your alliance's look"
		picker.Visible = true
	elseif p.phase == "StylingEnd" then
		picker.Visible = false
		timerPill.Visible = false
	end
end

local function onPersonal(p: any)
	if type(p) ~= "table" then
		return
	end
	local k = p.kind
	if k == "track" then
		recruit = p.recruit == true
		refreshTip()
	elseif k == "drill" then
		toast(("%s · target %d of %d"):format(tostring(p.station):upper(), (p.next or 2) - 1, p.total or 5), LIME, 2)
		highlightPart(findTarget(p.station, p.next), LIME)
	elseif k == "drillDone" then
		drills[p.station] = p.best
		toast(("%s done in %.1fs · score %d (best %d)"):format(tostring(p.station):upper(), p.time or 0, p.score or 0, p.best or 0), GOLD, 4)
		clearHighlight()
		refreshTip()
	elseif k == "drillWrong" then
		toast("Wrong target. Follow the highlight.", MAGENTA, 2)
	elseif k == "drillHint" then
		toast("Start this station's drill at its first target.", MAGENTA, 2.5)
		highlightPart(findTarget(p.station, 1), MAGENTA)
	elseif k == "drillTimeout" then
		toast("Too slow. Drill reset.", MAGENTA, 2.5)
		clearHighlight()
	elseif k == "assess" then
		highlightPart(findPillar(p.pillar), Color3.fromRGB(255, 220, 80))
		toast(("ASSESSMENT · hits %d"):format(p.hits or 0), GOLD, 1.2)
	elseif k == "assessDone" then
		clearHighlight()
		toast(("Assessment over: %d hits. The judges take notes."):format(p.hits or 0), GOLD, 5)
	elseif k == "scout" then
		scoutText.Text = tostring(p.text)
		scoutPanel.Visible = true
	elseif k == "allyInvite" then
		inviteFrom = p.fromId
		inviteText.Text = ("%s proposes an alliance."):format(tostring(p.from))
		invite.Visible = true
	elseif k == "allyFormed" then
		toast("ALLIANCE: " .. table.concat(p.members or {}, " · "), Color3.fromRGB(40, 220, 200), 6)
	elseif k == "allyDeclined" then
		toast(("%s declined your alliance."):format(tostring(p.by)), MAGENTA, 3)
	elseif k == "allyFull" then
		toast("That alliance is full (4 Champions).", MAGENTA, 3)
	elseif k == "results" then
		resultsRating.Text = ("RATING %d"):format(p.rating or 1)
		resultsEdge.Text = if p.edge then ("STARTING EDGE\n%s"):format(p.edge) else "No Starting Edge earned. Train at a station next time."
		results.Visible = true
		task.delay(7, function()
			results.Visible = false
		end)
	elseif k == "booth" then
		pickerHeader.Text = ("BOOTH %d · %s"):format(p.booth or 0, table.concat(p.members or {}, " · "))
		selectCard(p.outfit or 7)
	elseif k == "outfit" then
		selectCard(p.outfit or 7)
		local o = Outfits.Get(p.outfit)
		toast(("%s chose %s"):format(tostring(p.by), if o then o.name:upper() else "?"), GOLD, 3)
	end
end

function PrepController.Start()
	build()
	Remotes.Event("StageNews").OnClientEvent:Connect(onStage)
	Remotes.Event("PersonalNews").OnClientEvent:Connect(onPersonal)
	if player.Character then
		hideOwnPrompt(player.Character)
	end
	player.CharacterAdded:Connect(hideOwnPrompt)
	RunService.Heartbeat:Connect(function()
		if timerPill.Visible then
			local r = math.max(0, endsAt - Workspace:GetServerTimeNow())
			timerText.Text = ("%s %d:%02d"):format(timerLabel, r // 60, math.floor(r % 60))
		end
	end)
end

return PrepController
