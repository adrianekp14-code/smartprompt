--!strict
-- HudController: Hold badge, the Calling countdown, and ceremony announcements.
-- Reads Workspace attributes set by CallingService; never decides anything itself.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Holds = require(Shared.Holds)
local Remotes = require(Shared.Remotes)
local Kit = require(script.Parent.Parent.UI.Kit)

local player = Players.LocalPlayer

local HudController = {}

local PHASE_TEXT = {
	Waiting = "THE CALLING IN",
	Bells = "THE BELLS · CALLING IN",
	Drawing = "THE CALLING",
	Volunteers = "VOLUNTEERS",
	Departure = "CHAMPIONS DEPART",
}

local function phaseInfo(): (string, number, boolean)
	local phase = Workspace:GetAttribute("CallingPhase")
	local ends = Workspace:GetAttribute("CallingPhaseEnds")
	local grand = Workspace:GetAttribute("CallingGrand") == true
	local p = if type(phase) == "string" then phase else "Waiting"
	local remaining = 0
	if p == "Waiting" then
		local nextAt = Workspace:GetAttribute("CallingNext")
		if type(nextAt) == "number" then
			remaining = nextAt - Workspace:GetServerTimeNow()
		end
	elseif type(ends) == "number" then
		remaining = ends - Workspace:GetServerTimeNow()
	end
	return p, remaining, grand
end
HudController.PhaseInfo = phaseInfo

local function toast(parent: Instance, text: string, color: Color3?, duration: number?)
	local holder = parent:FindFirstChild("Toasts")
	if not holder then
		return
	end
	local card = Kit.new("Frame", {
		BackgroundColor3 = Kit.Colors.Panel,
		BackgroundTransparency = 0.1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Parent = holder,
	}) :: Frame
	Kit.corner(card, 6)
	Kit.stroke(card, color or Kit.Colors.PanelEdge, 1)
	Kit.pad(card, 10)
	Kit.label(card, text, 14, { TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = color or Kit.Colors.Text, AutomaticSize = Enum.AutomaticSize.Y })
	task.delay(duration or 5, function()
		TweenService:Create(card, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
		task.wait(0.5)
		card:Destroy()
	end)
end

local function build(): ScreenGui
	local screen = Kit.new("ScreenGui", {
		Name = "Hud",
		ResetOnSpawn = false,
		IgnoreGuiInset = false,
		Parent = player:WaitForChild("PlayerGui"),
	}) :: ScreenGui
	Kit.autoScale(screen)

	-- Calling pill (top centre)
	local pill = Kit.new("Frame", {
		Name = "Calling",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 8),
		Size = UDim2.fromOffset(300, 46),
		BackgroundColor3 = Kit.Colors.Panel,
		BackgroundTransparency = 0.12,
		Parent = screen,
	}) :: Frame
	Kit.corner(pill, 23)
	local pillStroke = Kit.stroke(pill, Kit.Colors.PanelEdge, 1)
	local title = Kit.label(pill, "THE CALLING IN", 11, {
		Name = "Title",
		Font = Kit.Fonts.Bold,
		TextColor3 = Kit.Colors.Muted,
		TextXAlignment = Enum.TextXAlignment.Center,
		Position = UDim2.fromOffset(0, 4),
	})
	local timer = Kit.label(pill, "--:--", 20, {
		Name = "Timer",
		Font = Kit.Fonts.Display,
		TextXAlignment = Enum.TextXAlignment.Center,
		Position = UDim2.fromOffset(0, 17),
	})

	-- Hold badge (top left, clear of the Roblox menu buttons)
	local badge = Kit.new("Frame", {
		Name = "Badge",
		Position = UDim2.fromOffset(12, 8),
		Size = UDim2.fromOffset(200, 46),
		BackgroundColor3 = Kit.Colors.Panel,
		BackgroundTransparency = 0.12,
		Visible = false,
		Parent = screen,
	}) :: Frame
	Kit.corner(badge, 6)
	local accent = Kit.new("Frame", { BorderSizePixel = 0, Size = UDim2.new(0, 4, 1, 0), Parent = badge }) :: Frame
	local holdName = Kit.label(badge, "", 15, { Font = Kit.Fonts.Display, Position = UDim2.fromOffset(12, 4), Size = UDim2.new(1, -16, 0, 20) })
	local sub = Kit.label(badge, "", 12, { TextColor3 = Kit.Colors.Muted, Position = UDim2.fromOffset(12, 24), Size = UDim2.new(1, -16, 0, 16) })

	local function refreshBadge()
		local id = player:GetAttribute("Hold")
		local hold = if type(id) == "string" then Holds.Get(id) else nil
		badge.Visible = hold ~= nil
		if hold then
			accent.BackgroundColor3 = hold.accent
			holdName.Text = hold.name:upper()
			holdName.TextColor3 = hold.accent:Lerp(Color3.new(1, 1, 1), 0.3)
			local rank = player:GetAttribute("Rank")
			local marks = player:GetAttribute("Marks")
			sub.Text = ("%s · %d Marks"):format(if type(rank) == "string" then rank else "Laborer", if type(marks) == "number" then marks else 0)
		end
	end
	for _, attr in { "Hold", "Rank", "Marks" } do
		player:GetAttributeChangedSignal(attr):Connect(refreshBadge)
	end
	refreshBadge()

	-- Toast stack (under the pill)
	local toasts = Kit.new("Frame", {
		Name = "Toasts",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 62),
		Size = UDim2.fromOffset(420, 300),
		BackgroundTransparency = 1,
		Parent = screen,
	})
	Kit.new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = toasts })

	-- Live countdown
	local lastPhase = ""
	RunService.Heartbeat:Connect(function()
		local phase, remaining, grand = phaseInfo()
		local label = PHASE_TEXT[phase] or "THE CALLING IN"
		title.Text = (if grand then "GRAND TITHE · " else "") .. label
		if phase == "Drawing" then
			timer.Text = "NOW"
		else
			timer.Text = Kit.formatTime(remaining)
		end
		local alarm = phase == "Bells" or phase == "Drawing"
		local pulse = if alarm then (math.sin(os.clock() * 6) + 1) / 2 else 0
		pillStroke.Color = Kit.Colors.PanelEdge:Lerp(Kit.Colors.Danger, if alarm then 0.5 + pulse * 0.5 else 0)
		pillStroke.Thickness = if alarm then 2 else 1
		timer.TextColor3 = if alarm then Kit.Colors.Text:Lerp(Kit.Colors.Danger, pulse) else Kit.Colors.Text
		if phase ~= lastPhase then
			lastPhase = phase
		end
	end)

	-- Hide the HUD while the creator is open.
	local function refreshVisible()
		screen.Enabled = player:GetAttribute("Registered") == true
	end
	player:GetAttributeChangedSignal("Registered"):Connect(refreshVisible)
	refreshVisible()

	return screen
end

function HudController.Start()
	local screen = build()

	Remotes.Event("Notify").OnClientEvent:Connect(function(payload: any)
		if type(payload) == "table" and type(payload.text) == "string" then
			toast(screen, payload.text, nil, payload.duration)
		end
	end)

	Remotes.Event("CallingNews").OnClientEvent:Connect(function(payload: any)
		if type(payload) ~= "table" then
			return
		end
		if payload.kind == "Bells" then
			toast(screen, "The bells are ringing. Go to your Hold's square.", Kit.Colors.Danger, 8)
		elseif payload.kind == "Drawn" and type(payload.champions) == "table" then
			local myHold = player:GetAttribute("Hold")
			local myName = player:GetAttribute("TitheName")
			local names = {}
			local total = 0
			for _, c in payload.champions do
				total += 1
				if c.hold == myHold then
					table.insert(names, c.name .. (if c.bot then " (bot)" else ""))
				end
			end
			local hold = if type(myHold) == "string" then Holds.Get(myHold) else nil
			if hold and #names > 0 then
				toast(screen, ("CHAMPIONS OF %s\n%s"):format(hold.name:upper(), table.concat(names, " · ")), hold.accent, 12)
			end
			toast(screen, ("%d Champions called across the Holds."):format(total), nil, 8)
			if player:GetAttribute("Called") == true then
				toast(screen, ("%s. You have been Called."):format(if type(myName) == "string" then myName:upper() else "YOU"), Kit.Colors.Danger, 12)
			end
		end
	end)
end

return HudController
