--!strict
-- CreatorController: the registry screen for new players.
-- Name, boy/girl and look are chosen here; the server validates, filters the name,
-- assigns a Hold and sends the player home. Previews are applied by the server to the
-- real character standing on the Intake mark, so what you see is exactly what you get.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Appearance = require(Shared.Appearance)
local Holds = require(Shared.Holds)
local Remotes = require(Shared.Remotes)
local Config = require(Shared.Config)
local Kit = require(script.Parent.Parent.UI.Kit)

local player = Players.LocalPlayer

local CreatorController = {}

local gui: ScreenGui? = nil
local cameraConn: RBXScriptConnection? = nil

local look: Appearance.Appearance = Appearance.Default()
local gender: Appearance.Gender? = nil
local joinFriend = true

local previewQueued = false
local function sendPreview()
	if previewQueued then
		return
	end
	previewQueued = true
	task.delay(0.2, function()
		previewQueued = false
		Remotes.Event("CreatorPreview"):FireServer(look)
	end)
end

------------------------------------------------------------------------
-- Camera

local function startCamera(isPortrait: () -> boolean)
	local camera = Workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	local t0 = os.clock()
	cameraConn = RunService.RenderStepped:Connect(function()
		local realm = Workspace:FindFirstChild("Realm")
		local intake = realm and realm:FindFirstChild("Intake")
		local point = intake and intake:FindFirstChild("CameraPoint")
		if not (point and point:IsA("BasePart")) then
			return
		end
		local focus = point:GetAttribute("Focus")
		if typeof(focus) ~= "Vector3" then
			return
		end
		camera.CameraType = Enum.CameraType.Scriptable
		-- Several new arrivals can share the mark: hide everyone else in the room.
		for _, other in Players:GetPlayers() do
			if other ~= player and other.Character then
				local root = other.Character:FindFirstChild("HumanoidRootPart")
				local near = root and root:IsA("BasePart") and (root.Position - focus).Magnitude < 30
				for _, d in other.Character:GetDescendants() do
					if d:IsA("BasePart") or d:IsA("Decal") then
						d.LocalTransparencyModifier = if near then 1 else 0
					end
				end
			end
		end
		local t = os.clock() - t0
		local sway = Vector3.new(math.sin(t * 0.4) * 0.25, math.sin(t * 0.3) * 0.12, 0)
		local base = CFrame.lookAt(point.Position + sway, focus)
		if isPortrait() then
			-- Panel at the bottom: lower and pull back so the subject sits in the top half.
			camera.CFrame = base * CFrame.new(0, -2.2, 3.2)
			camera.FieldOfView = 50
		else
			-- Panel on the left: slide left so the subject sits right of centre.
			camera.CFrame = base * CFrame.new(-2.6, 0, 0.5)
			camera.FieldOfView = 46
		end
	end)
end

local function stopCamera()
	if cameraConn then
		cameraConn:Disconnect()
		cameraConn = nil
	end
	local camera = Workspace.CurrentCamera
	camera.FieldOfView = 70
	camera.CameraType = Enum.CameraType.Custom
end

------------------------------------------------------------------------
-- UI building blocks

local function section(parent: Instance, title: string, order: number): Frame
	local f = Kit.new("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = order,
		Parent = parent,
	}) :: Frame
	Kit.new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = f })
	Kit.label(f, title, 12, { Font = Kit.Fonts.Bold, TextColor3 = Kit.Colors.Muted, LayoutOrder = 0 })
	return f
end

-- A wrapping row of chips. Returns a function to refresh the selection.
local function chipRow(
	parent: Instance,
	options: { string },
	getSelected: () -> number,
	onPick: (number) -> (),
	colors: { Color3 }?,
	cellWidth: number?
): () -> ()
	local row = Kit.new("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = 1,
		Parent = parent,
	})
	local w = cellWidth or 110
	Kit.new("UIGridLayout", {
		CellSize = UDim2.fromOffset(if colors and options[1] == "" then 44 else w, 44),
		CellPadding = UDim2.fromOffset(6, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = row,
	})
	local buttons: { TextButton } = {}
	for i, text in options do
		local b = Kit.button(row, text, { LayoutOrder = i, TextSize = 14, Font = Kit.Fonts.Body })
		if colors then
			local swatch = (Kit.new("Frame", {
				BackgroundColor3 = colors[i],
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 8, 0.5, 0),
				Size = UDim2.fromOffset(if text == "" then 28 else 18, if text == "" then 28 else 18),
				Parent = b,
			}) :: Frame)
			Kit.corner(swatch, 14)
			if text == "" then
				swatch.Position = UDim2.new(0.5, -14, 0.5, 0)
			else
				b.TextXAlignment = Enum.TextXAlignment.Left
				Kit.new("UIPadding", { PaddingLeft = UDim.new(0, 32), Parent = b })
			end
		end
		b.Activated:Connect(function()
			onPick(i)
		end)
		buttons[i] = b
	end
	local function refresh()
		local sel = getSelected()
		for i, b in buttons do
			Kit.setChip(b, i == sel)
		end
	end
	refresh()
	return refresh
end

------------------------------------------------------------------------
-- Assignment reveal

local function reveal(holdId: string)
	local hold = Holds.Get(holdId)
	if not hold then
		return
	end
	local screen = Kit.new("ScreenGui", {
		Name = "AssignedReveal",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 50,
		Parent = player:WaitForChild("PlayerGui"),
	}) :: ScreenGui
	local bg = Kit.new("Frame", {
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Parent = screen,
	}) :: Frame
	local holder = Kit.new("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(600, 260),
		Parent = bg,
	}) :: Frame
	Kit.autoScale(screen)
	Kit.new("UIListLayout", {
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = holder,
	})
	local labels: { TextLabel } = {}
	local function line(text: string, size: number, color: Color3, font: Enum.Font, order: number)
		local l = Kit.label(holder, text, size, {
			TextXAlignment = Enum.TextXAlignment.Center,
			TextColor3 = color,
			Font = font,
			TextTransparency = 1,
			LayoutOrder = order,
		})
		table.insert(labels, l)
	end
	line("BY ORDER OF AURELION, YOU ARE ASSIGNED TO", 14, Kit.Colors.Muted, Kit.Fonts.Bold, 1)
	line(hold.name:upper(), 54, hold.accent:Lerp(Color3.new(1, 1, 1), 0.25), Kit.Fonts.Display, 2)
	local bar = Kit.new("Frame", {
		BackgroundColor3 = hold.accent,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(0, 3),
		LayoutOrder = 3,
		Parent = holder,
	}) :: Frame
	line(("HOLD %s · %s"):format(hold.numeral, hold.industry:upper()), 16, Kit.Colors.Text, Kit.Fonts.Bold, 4)
	line("\"" .. hold.motto .. "\"", 15, Kit.Colors.Muted, Kit.Fonts.Body, 5)

	local fade = TweenInfo.new(0.6, Enum.EasingStyle.Quad)
	TweenService:Create(bg, fade, { BackgroundTransparency = 0.05 }):Play()
	task.wait(0.4)
	for _, l in labels do
		TweenService:Create(l, fade, { TextTransparency = 0 }):Play()
		task.wait(0.15)
	end
	TweenService:Create(bar, TweenInfo.new(0.8, Enum.EasingStyle.Quart), { Size = UDim2.fromOffset(320, 3) }):Play()
	-- Stay up until the server has moved us home (it respawns us ~4.5s after registering).
	local done = false
	local conn = player.CharacterAdded:Connect(function()
		done = true
	end)
	local deadline = os.clock() + 9
	while not done and os.clock() < deadline do
		task.wait(0.1)
	end
	conn:Disconnect()
	task.wait(0.8)
	for _, l in labels do
		TweenService:Create(l, fade, { TextTransparency = 1 }):Play()
	end
	TweenService:Create(bg, TweenInfo.new(1.2), { BackgroundTransparency = 1 }):Play()
	task.wait(1.3)
	screen:Destroy()
end

------------------------------------------------------------------------
-- The creator screen

local function build()
	local context = { friendHold = nil :: string? }
	local okCtx, ctx = pcall(function()
		return Remotes.Function("CreatorContext"):InvokeServer()
	end)
	if okCtx and type(ctx) == "table" and type(ctx.friendHold) == "string" then
		context.friendHold = ctx.friendHold
	end

	local screen = Kit.new("ScreenGui", {
		Name = "Creator",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = player:WaitForChild("PlayerGui"),
	}) :: ScreenGui
	gui = screen
	local scale = Kit.autoScale(screen)

	local panel = Kit.new("Frame", {
		Name = "Panel",
		BackgroundColor3 = Kit.Colors.Panel,
		BackgroundTransparency = 0.08,
		Parent = screen,
	}) :: Frame
	Kit.corner(panel, 10)
	Kit.stroke(panel, Kit.Colors.PanelEdge, 1)

	local camera = Workspace.CurrentCamera
	local function isPortrait(): boolean
		local vp = camera.ViewportSize
		return vp.X < vp.Y * 1.05
	end
	local function layout()
		local vp = camera.ViewportSize / scale.Scale
		if isPortrait() then
			panel.AnchorPoint = Vector2.new(0.5, 1)
			panel.Position = UDim2.new(0.5, 0, 1, -10)
			panel.Size = UDim2.fromOffset(math.min(vp.X - 20, 520), vp.Y * 0.56)
		else
			panel.AnchorPoint = Vector2.new(0, 0.5)
			panel.Position = UDim2.new(0, 24, 0.5, 0)
			panel.Size = UDim2.fromOffset(math.min(430, vp.X * 0.46), math.min(vp.Y - 48, 760))
		end
	end
	layout()
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)

	local scroll = Kit.new("ScrollingFrame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 1, -76),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 4,
		ScrollBarImageColor3 = Kit.Colors.PanelEdge,
		BorderSizePixel = 0,
		Parent = panel,
	}) :: ScrollingFrame
	Kit.pad(scroll, 18)
	Kit.new("UIListLayout", { Padding = UDim.new(0, 14), SortOrder = Enum.SortOrder.LayoutOrder, Parent = scroll })

	-- Header
	local header = Kit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 64), LayoutOrder = 0, Parent = scroll })
	Kit.label(header, "REGISTRY OF AURELION", 12, { Font = Kit.Fonts.Bold, TextColor3 = Kit.Colors.Lime:Lerp(Kit.Colors.Muted, 0.4) })
	Kit.label(header, "STATE YOUR NAME", 24, { Font = Kit.Fonts.Display, Position = UDim2.fromOffset(0, 22) })

	-- Name
	local nameSec = section(scroll, "NAME", 1)
	local box = Kit.new("TextBox", {
		BackgroundColor3 = Kit.Colors.Chip,
		Size = UDim2.new(1, 0, 0, 48),
		Font = Kit.Fonts.Bold,
		TextSize = 18,
		TextColor3 = Kit.Colors.Text,
		PlaceholderText = "Your first name",
		PlaceholderColor3 = Kit.Colors.Muted,
		Text = "",
		ClearTextOnFocus = false,
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = 1,
		Parent = nameSec,
	}) :: TextBox
	Kit.corner(box, 6)
	Kit.stroke(box, Kit.Colors.PanelEdge, 1)
	Kit.new("UIPadding", { PaddingLeft = UDim.new(0, 12), Parent = box })
	box:GetPropertyChangedSignal("Text"):Connect(function()
		local t = box.Text:gsub("[^%a%-' ]", "")
		if #t > Config.Character.NameMaxLength then
			t = t:sub(1, Config.Character.NameMaxLength)
		end
		if t ~= box.Text then
			box.Text = t
		end
	end)
	Kit.label(nameSec, "Letters only. This is the name the Herald will call.", 12, { TextColor3 = Kit.Colors.Muted, LayoutOrder = 2 })

	-- Boy / girl
	local gSec = section(scroll, "YOU ARE A", 2)
	local refreshGender = chipRow(gSec, { "BOY", "GIRL" }, function()
		return if gender == "Boy" then 1 elseif gender == "Girl" then 2 else 0
	end, function(i)
		gender = Appearance.Genders[i] :: Appearance.Gender
	end, nil, 150)
	Kit.label(gSec, "The Calling draws two boys and two girls from every Hold.", 12, { TextColor3 = Kit.Colors.Muted, LayoutOrder = 2 })

	local refreshers: { () -> () } = { refreshGender }
	local function pickFn(field: string): (number) -> ()
		return function(i: number)
			(look :: any)[field] = i
			sendPreview()
			for _, r in refreshers do
				r()
			end
		end
	end
	local function getFn(field: string): () -> number
		return function()
			return (look :: any)[field]
		end
	end

	local skinOptions = table.create(#Appearance.SkinTones, "")
	table.insert(refreshers, chipRow(section(scroll, "SKIN", 3), skinOptions, getFn("skin"), pickFn("skin"), Appearance.SkinTones))
	table.insert(refreshers, chipRow(section(scroll, "HAIR", 4), Appearance.HairOptions, getFn("hair"), pickFn("hair"), nil, 170))
	table.insert(refreshers, chipRow(section(scroll, "FACE", 5), Appearance.FaceOptions, getFn("face"), pickFn("face"), nil, 170))
	table.insert(refreshers, chipRow(section(scroll, "HEADWEAR", 6), Appearance.HeadwearOptions, getFn("headwear"), pickFn("headwear")))
	local uniformNames, uniformColors = {}, {}
	for i, u in Appearance.Uniforms do
		uniformNames[i] = u.name
		uniformColors[i] = u.shirt
	end
	table.insert(refreshers, chipRow(section(scroll, "WORK CLOTHES", 7), uniformNames, getFn("uniform"), pickFn("uniform"), uniformColors))
	local heightNames = {}
	for i, h in Appearance.Heights do
		heightNames[i] = h.name
	end
	table.insert(refreshers, chipRow(section(scroll, "HEIGHT", 8), heightNames, getFn("height"), pickFn("height")))

	local friendHold = context.friendHold
	if friendHold then
		local fh = Holds.Get(friendHold)
		local fSec = section(scroll, "YOUR FRIEND", 9)
		local fb = Kit.button(fSec, "", { LayoutOrder = 1, TextSize = 14 })
		local function refreshFriend()
			fb.Text = (if joinFriend then "✓  " else "    ") .. "Join your friend's Hold: " .. (if fh then fh.name else friendHold)
			Kit.setChip(fb, joinFriend)
		end
		fb.Activated:Connect(function()
			joinFriend = not joinFriend
			refreshFriend()
		end)
		refreshFriend()
	end

	-- Footer: error + register
	local footer = Kit.new("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 18, 1, -14),
		Size = UDim2.new(1, -36, 0, 62),
		Parent = panel,
	})
	local err = Kit.label(footer, "", 13, { TextColor3 = Kit.Colors.Danger, Position = UDim2.fromOffset(0, -6), Size = UDim2.new(1, 0, 0, 18) })
	local submit = Kit.button(footer, "REGISTER", {
		Position = UDim2.fromOffset(0, 14),
		BackgroundColor3 = Color3.fromRGB(70, 56, 36),
		Font = Kit.Fonts.Display,
		TextSize = 18,
	})
	local busy = false
	submit.Activated:Connect(function()
		if busy then
			return
		end
		if not gender then
			err.Text = "Choose boy or girl."
			return
		end
		if #box.Text < Config.Character.NameMinLength then
			err.Text = "Enter your name."
			return
		end
		busy = true
		err.Text = ""
		submit.Text = "FILING…"
		local ok, result = pcall(function()
			return Remotes.Function("CreatorSubmit"):InvokeServer({
				name = box.Text,
				gender = gender,
				appearance = look,
				joinFriend = joinFriend and friendHold ~= nil,
			})
		end)
		busy = false
		submit.Text = "REGISTER"
		if not ok or type(result) ~= "table" then
			err.Text = "The registry didn't answer. Try again."
			return
		end
		if not result.ok then
			err.Text = tostring(result.error or "Something went wrong.")
			return
		end
		-- Accepted: the Assigned event drives the reveal.
		screen.Enabled = false
	end)

	-- Show the default look immediately.
	sendPreview()
	startCamera(isPortrait)
end

function CreatorController.Start()
	Remotes.Event("Assigned").OnClientEvent:Connect(function(payload: any)
		if type(payload) ~= "table" or type(payload.holdId) ~= "string" then
			return
		end
		task.spawn(reveal, payload.holdId)
		task.delay(3.8, function()
			stopCamera()
			if gui then
				gui:Destroy()
				gui = nil
			end
		end)
	end)

	local function check()
		if player:GetAttribute("ProfileLoaded") == true and player:GetAttribute("Registered") == false and not gui then
			build()
		end
	end
	player:GetAttributeChangedSignal("ProfileLoaded"):Connect(check)
	player:GetAttributeChangedSignal("Registered"):Connect(check)
	check()
end

return CreatorController
