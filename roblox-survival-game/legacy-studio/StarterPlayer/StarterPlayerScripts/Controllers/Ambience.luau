-- Ambience (client only, cheap): flickering lamps, cycling propaganda
-- screens, and wind/hum loops. Everything is found by CollectionService tag
-- so the Hold builders just tag parts.
--   "FlickerLamp"      : part with a PointLight/SpotLight child
--   "PropagandaScreen" : part with a SurfaceGui containing "Line" TextLabel
--                        and a "Lines" attribute (lines separated by '|')
--   "Bob"              : anchored Model that rocks gently on the water
--   "Beacon"           : part that turns slowly about its vertical axis
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Ambience = {}

local function flicker(part: Instance)
	local light = part:FindFirstChildWhichIsA("Light")
	if not light then
		return
	end
	local base = light.Brightness
	local baseColor = (part :: BasePart).Color
	task.spawn(function()
		while part.Parent do
			task.wait(math.random() * 6 + 1.5)
			-- a short burst of stutters, like a bad wire
			for _ = 1, math.random(2, 6) do
				if not part.Parent then
					return
				end
				local off = math.random() < 0.6
				light.Brightness = if off then base * 0.08 else base
				;(part :: BasePart).Color = if off then baseColor:Lerp(Color3.new(0, 0, 0), 0.7) else baseColor
				task.wait(math.random() * 0.09 + 0.03)
			end
			light.Brightness = base
			;(part :: BasePart).Color = baseColor
		end
	end)
end

local function screen(part: Instance)
	local raw = part:GetAttribute("Lines")
	local gui = part:FindFirstChildWhichIsA("SurfaceGui")
	local line = gui and gui:FindFirstChild("Line", true) :: TextLabel?
	if type(raw) ~= "string" or not line then
		return
	end
	local lines = string.split(raw, "|")
	task.spawn(function()
		local i = math.random(1, #lines)
		while part.Parent do
			line.Text = lines[i]
			-- brief static glitch between slides
			for _ = 1, 3 do
				line.TextTransparency = 0.6
				task.wait(0.05)
				line.TextTransparency = 0
				task.wait(0.05)
			end
			task.wait(6)
			i = i % #lines + 1
		end
	end)
end

local bobbing: { [Model]: { any } } = {}
local beacons: { [BasePart]: CFrame } = {}

local function bob(inst: Instance)
	if inst:IsA("Model") and not bobbing[inst] then
		bobbing[inst] = { inst:GetPivot(), math.random() * 10 }
	end
end

local function beacon(inst: Instance)
	if inst:IsA("BasePart") and not beacons[inst] then
		beacons[inst] = inst.CFrame
	end
end

local function step()
	local t = os.clock()
	for m, info in bobbing do
		if not m.Parent then
			bobbing[m] = nil
			continue
		end
		local ph = info[2]
		m:PivotTo(info[1] * CFrame.new(0, math.sin(t * 0.9 + ph) * 0.22, 0) * CFrame.Angles(math.sin(t * 0.6 + ph) * 0.02, 0, math.sin(t * 0.75 + ph) * 0.035))
	end
	for p, base in beacons do
		if not p.Parent then
			beacons[p] = nil
			continue
		end
		p.CFrame = base * CFrame.Angles(0, t * 0.5, 0)
	end
end

local function watch(tag: string, fn: (Instance) -> ())
	for _, inst in CollectionService:GetTagged(tag) do
		fn(inst)
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(fn) -- StreamingEnabled: parts stream in later
end

function Ambience.Start()
	watch("FlickerLamp", flicker)
	watch("PropagandaScreen", screen)
	watch("Bob", bob)
	watch("Beacon", beacon)
	RunService.Heartbeat:Connect(step)
end

return Ambience
