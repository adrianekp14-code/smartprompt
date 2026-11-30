--!strict
-- StageController: the client side of the show. Reacts to StageNews from the server.
--   banners for each phase, the spotlight name card, the descent fade, countdown numbers,
--   confetti cannons, a stage camera during the bows, and the crowd bobbing as it cheers.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Holds = require(Shared.Holds)
local Remotes = require(Shared.Remotes)
local Kit = require(script.Parent:WaitForChild("UI"):WaitForChild("Kit"))

local player = Players.LocalPlayer

local StageController = {}

local LIME = Color3.fromRGB(236, 214, 160) -- warm ivory-gold (capital accent)
local MAGENTA = Color3.fromRGB(196, 70, 64) -- muted red (warnings)
local GOLD = Color3.fromRGB(226, 190, 90)

local gui: ScreenGui
local banner: TextLabel
local sub: TextLabel
local big: TextLabel
local card: Frame
local cardName: TextLabel
local cardHold: TextLabel
local fade: Frame

local function build()
	gui = Kit.new("ScreenGui", { Name = "Stage", ResetOnSpawn = false, IgnoreGuiInset = true, Parent = player:WaitForChild("PlayerGui") }) :: ScreenGui
	Kit.autoScale(gui)
	banner = Kit.label(gui, "", 40, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 70),
		Size = UDim2.fromOffset(900, 50),
		Font = Kit.Fonts.Display,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextColor3 = LIME,
		TextStrokeColor3 = MAGENTA,
		TextStrokeTransparency = 0.3,
		TextTransparency = 1,
	})
	sub = Kit.label(gui, "", 16, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 122),
		Size = UDim2.fromOffset(900, 22),
		Font = Kit.Fonts.Bold,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextTransparency = 1,
	})
	big = Kit.label(gui, "", 120, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.42),
		Size = UDim2.fromOffset(400, 140),
		Font = Kit.Fonts.Display,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextColor3 = Color3.fromRGB(255, 255, 255),
		TextStrokeTransparency = 0.4,
		TextTransparency = 1,
	})
	-- Spotlight name card (lower third)
	card = Kit.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -60),
		Size = UDim2.fromOffset(520, 96),
		BackgroundColor3 = Color3.fromRGB(16, 12, 20),
		BackgroundTransparency = 0.1,
		Visible = false,
		Parent = gui,
	}) :: Frame
	Kit.corner(card, 4)
	Kit.stroke(card, GOLD, 2)
	cardName = Kit.label(card, "", 34, { Position = UDim2.fromOffset(20, 10), Size = UDim2.new(1, -40, 0, 40), Font = Kit.Fonts.Display })
	cardHold = Kit.label(card, "", 16, { Position = UDim2.fromOffset(20, 56), Size = UDim2.new(1, -40, 0, 22), Font = Kit.Fonts.Bold })
	fade = Kit.new("Frame", { BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 10, Parent = gui }) :: Frame
end

local function show(label: TextLabel, text: string, seconds: number?)
	label.Text = text
	TweenService:Create(label, TweenInfo.new(0.35), { TextTransparency = 0 }):Play()
	local token = {}
	label:SetAttribute("Token", tostring(token))
	if seconds then
		task.delay(seconds, function()
			if label:GetAttribute("Token") == tostring(token) then
				TweenService:Create(label, TweenInfo.new(0.5), { TextTransparency = 1 }):Play()
			end
		end)
	end
end

local function setConfetti(on: boolean)
	for _, e in CollectionService:GetTagged("Confetti") do
		local emitter = e:FindFirstChildWhichIsA("ParticleEmitter")
		if emitter then
			emitter.Enabled = on
		end
	end
end

-- Camera framing the stage during the bows
local stageCam: RBXScriptConnection? = nil
local function stageCamera(on: boolean)
	local camera = Workspace.CurrentCamera
	if stageCam then
		stageCam:Disconnect()
		stageCam = nil
	end
	if not on then
		camera.CameraType = Enum.CameraType.Custom
		return
	end
	local world = Workspace:FindFirstChild("ArenaWorld")
	local stadium = world and world:FindFirstChild("SendoffStadium")
	local mark = stadium and stadium:FindFirstChild("SpotMark", true)
	if not (mark and mark:IsA("BasePart")) then
		return
	end
	local t0 = os.clock()
	stageCam = RunService.RenderStepped:Connect(function()
		camera.CameraType = Enum.CameraType.Scriptable
		local t = os.clock() - t0
		local focus = mark.Position + Vector3.new(0, 4, 0)
		local pos = focus + Vector3.new(math.sin(t * 0.15) * 6, 3 + math.sin(t * 0.2), 18)
		camera.CFrame = CFrame.lookAt(pos, focus)
	end)
end

-- Crowd: bob cheering spectators near the camera, a slice per frame so big crowds stay cheap
local cheering = false
local function crowdLoop()
	local bases: { [Model]: CFrame } = {}
	local list: { Model } = {}
	local function add(inst: Instance)
		if inst:IsA("Model") then
			table.insert(list, inst)
		end
	end
	for _, m in CollectionService:GetTagged("Cheer") do
		add(m)
	end
	CollectionService:GetInstanceAddedSignal("Cheer"):Connect(add)
	local cursor = 1
	RunService.Heartbeat:Connect(function()
		local n = #list
		if n == 0 then
			return
		end
		local camPos = Workspace.CurrentCamera.CFrame.Position
		local now = os.clock()
		for _ = 1, math.min(80, n) do
			cursor = cursor % n + 1
			local m = list[cursor]
			if m.Parent then
				local base = bases[m]
				if not base then
					base = m:GetPivot()
					bases[m] = base
				end
				if (base.Position - camPos).Magnitude < 160 then
					local amp = if cheering then 0.45 else 0.08
					local phase = (cursor * 0.37) % (math.pi * 2)
					m:PivotTo(base * CFrame.new(0, math.max(0, math.sin(now * (if cheering then 7 else 2) + phase)) * amp, 0))
				end
			end
		end
	end)
end

local function onNews(p: any)
	if type(p) ~= "table" then
		return
	end
	local phase = p.phase
	if phase == "Arrival" then
		show(banner, "AURELION WELCOMES ITS CHAMPIONS", 3)
		show(sub, ("%d CHAMPIONS · ONE VICTOR"):format(p.total or 0), 3)
	elseif phase == "ToStadium" then
		TweenService:Create(fade, TweenInfo.new(0.8), { BackgroundTransparency = 0 }):Play()
		task.delay(1.6, function()
			TweenService:Create(fade, TweenInfo.new(1.2), { BackgroundTransparency = 1 }):Play()
		end)
	elseif phase == "Parade" then
		cheering = true
		setConfetti(true)
		show(banner, "THE SEND-OFF", 5)
		show(sub, "The capital salutes the Holds", 5)
	elseif phase == "Spotlight" then
		setConfetti(true)
		stageCamera(true)
		local info = Holds.Get(p.hold)
		card.Visible = true
		cardName.Text = tostring(p.name):upper()
		cardHold.Text = (if info then ("CHAMPION OF %s · HOLD %s"):format(info.name:upper(), info.numeral) else tostring(p.hold)) .. ("   ·   RATING %d   ·   %d / %d"):format(p.rating or 0, p.index or 0, p.total or 0)
		cardHold.TextColor3 = if info then info.accent:Lerp(Color3.new(1, 1, 1), 0.3) else GOLD
		if p.userId == player.UserId then
			show(banner, "THIS IS YOU", 2)
		end
	elseif phase == "Descent" then
		card.Visible = false
		cheering = false
		setConfetti(false)
		stageCamera(false)
		TweenService:Create(fade, TweenInfo.new(1.2), { BackgroundTransparency = 0 }):Play()
		task.delay(2, function()
			TweenService:Create(fade, TweenInfo.new(1.5), { BackgroundTransparency = 1 }):Play()
		end)
	elseif phase == "LaunchHall" then
		show(banner, "THE LAUNCH HALL", 4)
		show(sub, "Stand still. Stepping off early means Recall.", 4)
	elseif phase == "HallCount" or phase == "Countdown" then
		big.TextColor3 = if phase == "HallCount" then Color3.fromRGB(255, 80, 70) else Color3.fromRGB(255, 255, 255)
		show(big, tostring(p.n), 0.8)
	elseif phase == "Rise" then
		show(banner, "RISE", 3)
	elseif phase == "Begin" then
		show(big, "GO", 1.5)
		show(banner, "THE TITHE HAS BEGUN", 4)
		show(sub, "Last one standing becomes Victor", 4)
	end
end

function StageController.Start()
	build()
	Remotes.Event("StageNews").OnClientEvent:Connect(onNews)
	task.spawn(crowdLoop)
end

return StageController
