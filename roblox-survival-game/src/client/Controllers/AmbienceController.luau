--!strict
-- AmbienceController: purely cosmetic, client-side life in the map.
--   Flicker        lights that stutter like bad wiring
--   Blinker        red aviation/warning beacons
--   Spinner        models that rotate (headframe sheave wheels)
--   Searchlight    watchtower lights that sweep the town
--   PropagandaScreen  slogans that cycle with a glitch
--   CallingBoard / ViewingScreen  live "next Calling" countdowns
-- Plus a per-Hold atmosphere tint (Ironvale's orange smog etc.).
-- Works with StreamingEnabled: tagged instances are picked up as they stream in.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Holds = require(Shared.Holds)
local Layout = require(Shared.Layout)
local Kit = require(script.Parent.Parent.UI.Kit)

local AmbienceController = {}

local rng = Random.new()

-- Track tagged instances as they stream in and out.
local function track<T>(tag: string, make: (Instance) -> T?): { [Instance]: T }
	local set: { [Instance]: T } = {}
	local function add(inst: Instance)
		local state = make(inst)
		if state ~= nil then
			set[inst] = state
		end
	end
	for _, inst in CollectionService:GetTagged(tag) do
		add(inst)
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(add)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(function(inst)
		set[inst] = nil
	end)
	return set
end

type FlickerState = { light: Light, base: number, nextAt: number, offUntil: number }
type SpinState = { model: Model, base: CFrame, axis: string, speed: number, angle: number }
type SweepState = { part: BasePart, base: CFrame, phase: number }

local SLOGANS = {
	"AURELION PROVIDES",
	"WORK IS WORSHIP",
	"THE CALLING HONOURS US",
	"A FULL QUOTA IS A FULL TABLE",
	"THE CAPITAL SEES YOUR EFFORT",
	"OBEY THE CURFEW",
	"GLORY TO THE VICTORS",
}

function AmbienceController.Start()
	local flickers: { [Instance]: FlickerState } = track("Flicker", function(inst): FlickerState?
		if inst:IsA("Light") then
			return { light = inst, base = inst.Brightness, nextAt = os.clock() + rng:NextNumber(1, 6), offUntil = 0 }
		end
		return nil
	end)

	local blinkers: { [Instance]: number } = track("Blinker", function(inst): number?
		if inst:IsA("BasePart") then
			local off = inst:GetAttribute("BlinkOffset")
			return if type(off) == "number" then off else rng:NextNumber()
		end
		return nil
	end)

	local spinners: { [Instance]: SpinState } = track("Spinner", function(inst): SpinState?
		if inst:IsA("Model") then
			local axis = inst:GetAttribute("SpinAxis")
			local speed = inst:GetAttribute("SpinSpeed")
			return {
				model = inst,
				base = inst:GetPivot(),
				axis = if type(axis) == "string" then axis else "Y",
				speed = if type(speed) == "number" then speed else 1,
				angle = 0,
			}
		end
		return nil
	end)

	local sweeps: { [Instance]: SweepState } = track("Searchlight", function(inst): SweepState?
		if inst:IsA("BasePart") then
			return { part = inst, base = inst.CFrame, phase = rng:NextNumber(0, math.pi * 2) }
		end
		return nil
	end)

	local screens = track("PropagandaScreen", function(inst): TextLabel?
		local label = inst:FindFirstChild("Slogan", true)
		return if label and label:IsA("TextLabel") then label else nil
	end)

	local function textOf(inst: Instance): TextLabel?
		local label = inst:FindFirstChild("Text", true)
		return if label and label:IsA("TextLabel") then label else nil
	end
	local callingBoards = track("CallingBoard", textOf)
	local viewingScreens = track("ViewingScreen", textOf)

	-- Per-frame: flicker, blink, spin, sweep.
	RunService.RenderStepped:Connect(function(dt: number)
		local now = os.clock()
		for _, s in flickers do
			if now >= s.nextAt then
				s.offUntil = now + rng:NextNumber(0.04, 0.16)
				s.nextAt = now + (if rng:NextNumber() < 0.3 then rng:NextNumber(0.1, 0.4) else rng:NextNumber(2, 9))
			end
			if now < s.offUntil then
				s.light.Brightness = s.base * 0.12
			else
				s.light.Brightness = s.base * (0.92 + math.noise(now * 3, s.base) * 0.16)
			end
		end
		for part, offset in blinkers do
			local p = part :: BasePart
			local on = ((now * 0.6 + offset) % 1) < 0.35
			p.Transparency = if on then 0 else 0.85
			local light = p:FindFirstChildWhichIsA("Light")
			if light then
				light.Enabled = on
			end
		end
		for _, s in spinners do
			s.angle += s.speed * dt * math.pi * 2
			local rot = if s.axis == "Z"
				then CFrame.Angles(0, 0, s.angle)
				elseif s.axis == "X" then CFrame.Angles(s.angle, 0, 0)
				else CFrame.Angles(0, s.angle, 0)
			s.model:PivotTo(s.base * rot)
		end
		for _, s in sweeps do
			local yaw = math.sin(now * 0.25 + s.phase) * math.rad(70)
			local tilt = math.sin(now * 0.17 + s.phase) * math.rad(6)
			local pos = s.base.Position
			s.part.CFrame = CFrame.new(pos) * CFrame.Angles(0, yaw, 0) * (s.base - pos) * CFrame.Angles(0, 0, tilt)
		end
	end)

	-- Slower updates: slogans and countdown boards.
	task.spawn(function()
		local i = 1
		local tick = 0
		while true do
			task.wait(0.5)
			tick += 1
			if tick % 14 == 0 then
				i = i % #SLOGANS + 1
				for _, label in screens do
					task.spawn(function()
						-- glitch: scramble briefly, then the new slogan
						label.Text = string.rep("▓", math.random(6, 14))
						label.TextColor3 = Kit.Colors.Magenta
						task.wait(0.12)
						label.Text = SLOGANS[i]
						label.TextColor3 = if i % 2 == 0 then Kit.Colors.Magenta else Kit.Colors.Lime
					end)
				end
			end
			local nextAt = Workspace:GetAttribute("CallingNext")
			local phase = Workspace:GetAttribute("CallingPhase")
			local text
			if phase == "Drawing" or phase == "Volunteers" then
				text = "THE CALLING\nIN PROGRESS"
			elseif type(nextAt) == "number" then
				text = "NEXT CALLING\n" .. Kit.formatTime(nextAt - Workspace:GetServerTimeNow())
			else
				text = "NEXT CALLING\n--:--"
			end
			for _, label in callingBoards do
				label.Text = text
			end
			for _, label in viewingScreens do
				label.Text = "THE TITHE · LIVE\n" .. text
			end
		end
	end)

	-- Per-Hold atmosphere tint: the air takes on the colour of the Hold's industry.
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	if atmosphere then
		local baseColor = atmosphere.Color
		local baseDecay = atmosphere.Decay
		local current = 0
		local target: Color3 = baseColor
		RunService.Heartbeat:Connect(function(dt: number)
			local character = Players.LocalPlayer.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if not (root and root:IsA("BasePart")) then
				return
			end
			local id, dist = Layout.NearestHold(root.Position)
			local hold = if id then Holds.Get(id) else nil
			local weight = if hold then math.clamp(1 - (dist - Layout.HoldRadius * 0.6) / (Layout.HoldRadius * 0.6), 0, 1) else 0
			if hold then
				target = hold.accent
			end
			current += (weight - current) * math.min(1, dt * 0.8)
			atmosphere.Color = baseColor:Lerp(baseColor:Lerp(target, 0.45), current)
			atmosphere.Decay = baseDecay:Lerp(baseDecay:Lerp(target, 0.35), current)
		end)
	end
end

return AmbienceController
