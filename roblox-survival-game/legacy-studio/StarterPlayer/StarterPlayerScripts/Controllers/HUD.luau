-- HUD: worker card (name, Hold, rank, Marks), "entering Hold" titles, toasts.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Holds = require(ReplicatedStorage.Shared.Holds)

local player = Players.LocalPlayer
local HUD = {}

local TEXT = Color3.fromRGB(226, 218, 204)
local DIM = Color3.fromRGB(150, 142, 130)

local sg = Instance.new("ScreenGui")
sg.Name = "HUD"
sg.ResetOnSpawn = false
sg.DisplayOrder = 10

local card = Instance.new("Frame")
card.Name = "WorkerCard"
card.Position = UDim2.fromOffset(14, 14)
card.Size = UDim2.fromOffset(230, 58)
card.BackgroundColor3 = Color3.fromRGB(20, 19, 18)
card.BackgroundTransparency = 0.25
card.BorderSizePixel = 0
card.Visible = false
card.Parent = sg
Instance.new("UICorner", card).CornerRadius = UDim.new(0, 4)

local bar = Instance.new("Frame")
bar.Size = UDim2.new(0, 4, 1, 0)
bar.BorderSizePixel = 0
bar.Parent = card

local function lbl(y: number, size: number, font: Enum.Font, color: Color3): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Position = UDim2.fromOffset(14, y)
	t.Size = UDim2.new(1, -22, 0, size + 2)
	t.Font = font
	t.TextSize = size
	t.TextColor3 = color
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.Parent = card
	return t
end
local nameL = lbl(7, 16, Enum.Font.GothamBold, TEXT)
local holdL = lbl(26, 12, Enum.Font.RobotoMono, DIM)
local marksL = lbl(40, 12, Enum.Font.RobotoMono, DIM)

function HUD.SetProfile(p: { [string]: any })
	if not p.Created then
		card.Visible = false
		return
	end
	local def = Holds.ById[p.Hold]
	card.Visible = true
	nameL.Text = p.Name
	bar.BackgroundColor3 = def and def.Accent or DIM
	holdL.Text = def and ("%s \u{00B7} HOLD %s \u{00B7} %s"):format(def.Id:upper(), def.Numeral, (p.Rank or ""):upper()) or ""
	marksL.Text = ("%d MARKS"):format(p.Marks or 0)
end

-- Toasts -----------------------------------------------------------------
local toastHolder = Instance.new("Frame")
toastHolder.AnchorPoint = Vector2.new(0.5, 1)
toastHolder.Position = UDim2.new(0.5, 0, 1, -90)
toastHolder.Size = UDim2.fromOffset(420, 200)
toastHolder.BackgroundTransparency = 1
toastHolder.Parent = sg
local ll = Instance.new("UIListLayout")
ll.HorizontalAlignment = Enum.HorizontalAlignment.Center
ll.VerticalAlignment = Enum.VerticalAlignment.Bottom
ll.Padding = UDim.new(0, 6)
ll.Parent = toastHolder

function HUD.Toast(text: string, seconds: number?)
	local t = Instance.new("TextLabel")
	t.AutomaticSize = Enum.AutomaticSize.XY
	t.BackgroundColor3 = Color3.fromRGB(20, 19, 18)
	t.BackgroundTransparency = 0.2
	t.Font = Enum.Font.GothamMedium
	t.TextSize = 14
	t.TextColor3 = TEXT
	t.Text = text
	t.Parent = toastHolder
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight, pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 12), UDim.new(0, 12), UDim.new(0, 6), UDim.new(0, 6)
	pad.Parent = t
	Instance.new("UICorner", t).CornerRadius = UDim.new(0, 4)
	task.delay(seconds or 5, function()
		TweenService:Create(t, TweenInfo.new(0.6), { TextTransparency = 1, BackgroundTransparency = 1 }):Play()
		task.wait(0.7)
		t:Destroy()
	end)
end

-- Entering a Hold --------------------------------------------------------
local title = Instance.new("CanvasGroup")
title.AnchorPoint = Vector2.new(0.5, 0.5)
title.Position = UDim2.fromScale(0.5, 0.28)
title.Size = UDim2.fromOffset(600, 90)
title.BackgroundTransparency = 1
title.GroupTransparency = 1
title.Visible = false
title.Parent = sg
local tBig = Instance.new("TextLabel")
tBig.BackgroundTransparency = 1
tBig.Size = UDim2.new(1, 0, 0, 56)
tBig.Font = Enum.Font.GothamBlack
tBig.TextScaled = true
tBig.TextColor3 = TEXT
tBig.Text = ""
tBig.Parent = title
local tSmall = Instance.new("TextLabel")
tSmall.BackgroundTransparency = 1
tSmall.Position = UDim2.fromOffset(0, 60)
tSmall.Size = UDim2.new(1, 0, 0, 18)
tSmall.Font = Enum.Font.RobotoMono
tSmall.TextSize = 14
tSmall.TextColor3 = DIM
tSmall.Text = ""
tSmall.Parent = title

local currentHold: string? = nil
local function showTitle(def)
	tBig.Text = def.Id:upper()
	tBig.TextColor3 = def.Accent:Lerp(Color3.new(1, 1, 1), 0.2)
	tSmall.Text = ("HOLD %s  \u{00B7}  %s"):format(def.Numeral, def.Industry:upper())
	title.Visible = true
	TweenService:Create(title, TweenInfo.new(0.8), { GroupTransparency = 0 }):Play()
	task.delay(3, function()
		if tBig.Text == def.Id:upper() then
			TweenService:Create(title, TweenInfo.new(1.2), { GroupTransparency = 1 }):Play()
		end
	end)
end

function HUD.Start()
	sg.Parent = player:WaitForChild("PlayerGui")
	task.spawn(function()
		while true do
			task.wait(0.5)
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root and not player.PlayerGui:FindFirstChild("CharacterCreation") then
				local def = Holds.FromPosition(root.Position)
				local id = def and def.Id or nil
				if id ~= currentHold then
					currentHold = id
					if def then
						showTitle(def)
					end
				end
			end
		end
	end)
end

return HUD
