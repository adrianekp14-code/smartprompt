-- Character creation: the capital's "Worker Registration" form.
-- Name, Boy/Girl, look (skin, shirt, trousers, keep avatar accessories),
-- and Hold placement (random, or a friend's Hold when one is here).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Holds = require(ReplicatedStorage.Shared.Holds)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local player = Players.LocalPlayer
local CreationUI = {}

local C = {
	Ink = Color3.fromRGB(14, 13, 12),
	Panel = Color3.fromRGB(28, 26, 24),
	Field = Color3.fromRGB(40, 37, 34),
	Line = Color3.fromRGB(70, 64, 58),
	Text = Color3.fromRGB(226, 218, 204),
	Dim = Color3.fromRGB(140, 132, 120),
	Accent = Color3.fromRGB(198, 112, 52),
	Bad = Color3.fromRGB(214, 92, 72),
	Good = Color3.fromRGB(150, 190, 110),
}

local function make(class: string, props: { [string]: any }, children: { Instance }?): Instance
	local i = Instance.new(class)
	for k, v in props do
		if k ~= "Parent" then
			(i :: any)[k] = v
		end
	end
	for _, c in children or {} do
		c.Parent = i
	end
	if props.Parent then
		i.Parent = props.Parent
	end
	return i
end

local function corner(r: number): UICorner
	return make("UICorner", { CornerRadius = UDim.new(0, r) }) :: UICorner
end
local function stroke(color: Color3, t: number?): UIStroke
	return make("UIStroke", { Color = color, Thickness = t or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) :: UIStroke
end

local function label(text: string, props: { [string]: any }): TextLabel
	local base = {
		BackgroundTransparency = 1,
		Font = Enum.Font.RobotoMono,
		TextColor3 = C.Dim,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = text,
		Size = UDim2.new(1, 0, 0, 16),
	}
	for k, v in props do
		base[k] = v
	end
	return make("TextLabel", base) :: TextLabel
end

local state = {
	Name = "",
	Gender = nil :: string?,
	Skin = 3,
	Shirt = 1,
	Pants = 1,
	KeepAccessories = true,
	FriendHold = nil :: string?,
}

-- Live preview: recolour the local character (visual only; server applies
-- the real look on submit).
local function preview()
	local char = player.Character
	if not char then
		return
	end
	local skin = Config.Creation.SkinTones[state.Skin]
	local shirt = Config.Creation.ShirtColors[state.Shirt]
	local pants = Config.Creation.PantsColors[state.Pants]
	for _, p in char:GetChildren() do
		if p:IsA("BasePart") then
			local n = p.Name
			if n == "Head" then
				p.Color = skin
			elseif n:find("Torso") or n:find("Arm") or n:find("Hand") then
				p.Color = shirt
			elseif n:find("Leg") or n:find("Foot") then
				p.Color = pants
			end
		elseif p:IsA("Shirt") or p:IsA("Pants") or p:IsA("ShirtGraphic") then
			p:Destroy()
		elseif p:IsA("BodyColors") then
			p:Destroy()
		elseif p:IsA("Accessory") then
			local h = p:FindFirstChild("Handle") :: BasePart?
			if h then
				h.LocalTransparencyModifier = if state.KeepAccessories then 0 else 1
			end
		end
	end
end

local camConn: RBXScriptConnection? = nil
local function startCamera()
	local cam = workspace.CurrentCamera
	camConn = RunService.RenderStepped:Connect(function()
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root then
			return
		end
		cam.CameraType = Enum.CameraType.Scriptable
		cam.FieldOfView = 40
		-- Frame the character on the right ~third of the screen (the form is on
		-- the left). From the front, the character's +X is the viewer's left,
		-- so aim the camera at a point on the character's +X side.
		local vp = cam.ViewportSize
		local dist = if vp.X / math.max(vp.Y, 1) < 1.2 then 16 else 13
		local halfW = dist * math.tan(math.rad(cam.FieldOfView / 2)) * (vp.X / math.max(vp.Y, 1))
		local shift = halfW * (if vp.X < 700 then 0.35 else 0.42)
		local rcf = root.CFrame
		local target = rcf * CFrame.new(shift, -0.2, 0)
		local eye = rcf * CFrame.new(shift, 1.4, -dist)
		cam.CFrame = CFrame.lookAt(eye.Position, target.Position)
	end)
end
local function stopCamera()
	if camConn then
		camConn:Disconnect()
		camConn = nil
	end
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Custom
	cam.FieldOfView = 70
end

local gui: ScreenGui? = nil

function CreationUI.Close()
	stopCamera()
	if gui then
		local g = gui
		gui = nil
		local root = g:FindFirstChild("Root") :: CanvasGroup?
		if root then
			TweenService:Create(root, TweenInfo.new(0.6), { GroupTransparency = 1 }):Play()
		end
		task.delay(0.7, function()
			g:Destroy()
		end)
	end
end

function CreationUI.Open(opts: { FriendOptions: { { Name: string, Hold: string } }? }?)
	if gui then
		return
	end
	local friendOptions = opts and opts.FriendOptions or {}

	local sg = make("ScreenGui", {
		Name = "CharacterCreation",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 50,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}) :: ScreenGui
	gui = sg

	local root = make("CanvasGroup", {
		Name = "Root",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		GroupTransparency = 1,
		Parent = sg,
	}) :: CanvasGroup

	-- Left vignette so the form reads over the world.
	make("Frame", {
		Size = UDim2.fromScale(0.62, 1),
		BackgroundColor3 = C.Ink,
		BorderSizePixel = 0,
		Parent = root,
	}, {
		make("UIGradient", {
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.05),
				NumberSequenceKeypoint.new(0.6, 0.25),
				NumberSequenceKeypoint.new(1, 1),
			}),
		}),
	})

	local panel = make("ScrollingFrame", {
		Name = "Form",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 48, 0.5, 0),
		Size = UDim2.new(0, 400, 1, -96),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = C.Line,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = root,
	}, {
		make("UIListLayout", { Padding = UDim.new(0, 14), SortOrder = Enum.SortOrder.LayoutOrder }),
		make("UISizeConstraint", { MaxSize = Vector2.new(400, math.huge) }),
	}) :: ScrollingFrame

	-- small screens (phones): shrink the form
	local function fit()
		local vp = workspace.CurrentCamera.ViewportSize
		if vp.X < 700 then
			panel.Position = UDim2.new(0, 16, 0.5, 0)
			panel.Size = UDim2.new(0.62, -16, 1, -40)
		else
			panel.Position = UDim2.new(0, 48, 0.5, 0)
			panel.Size = UDim2.new(0, 400, 1, -96)
		end
	end
	fit()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)

	local order = 0
	local function add(inst: Instance): Instance
		order += 1;
		(inst :: any).LayoutOrder = order
		inst.Parent = panel
		return inst
	end

	-- Header
	add(make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 92) }, {
		label("AURELION OFFICE OF HOLD LABOR  \u{00B7}  FORM T-12", { TextColor3 = C.Accent, TextSize = 12 }),
		make("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(0, 20),
			Size = UDim2.new(1, 0, 0, 44),
			Font = Enum.Font.GothamBlack,
			Text = "WORKER REGISTRATION",
			TextColor3 = C.Text,
			TextScaled = true,
			TextXAlignment = Enum.TextXAlignment.Left,
		}),
		label("Every worker serves a Hold. Every Hold serves the capital.", { Position = UDim2.fromOffset(0, 70), TextSize = 13 }),
	}))

	-- Divider
	local function divider()
		add(make("Frame", { Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = C.Line, BorderSizePixel = 0 }))
	end
	divider()

	-- Name
	local nameBlock = add(make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 70) })) :: Frame
	label("01  GIVEN NAME", { Parent = nameBlock })
	local box = make("TextBox", {
		Position = UDim2.fromOffset(0, 22),
		Size = UDim2.new(1, 0, 0, 34),
		BackgroundColor3 = C.Field,
		BorderSizePixel = 0,
		Font = Enum.Font.GothamMedium,
		PlaceholderText = "e.g. Mara Voss",
		PlaceholderColor3 = C.Dim,
		Text = "",
		TextColor3 = C.Text,
		TextSize = 18,
		ClearTextOnFocus = false,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = nameBlock,
	}, { corner(4), stroke(C.Line), make("UIPadding", { PaddingLeft = UDim.new(0, 10) }) }) :: TextBox
	local nameHint = label("", { Parent = nameBlock, Position = UDim2.fromOffset(0, 58), TextSize = 12, Size = UDim2.new(1, 0, 0, 14) })

	local checkToken = 0
	local nameOk = false
	local submitBtn: TextButton

	local function refreshSubmit()
		local ready = nameOk and state.Gender ~= nil
		if submitBtn then
			submitBtn.AutoButtonColor = ready
			submitBtn.BackgroundColor3 = if ready then C.Accent else C.Field
			submitBtn.TextColor3 = if ready then C.Ink else C.Dim
		end
	end

	box:GetPropertyChangedSignal("Text"):Connect(function()
		if #box.Text > Config.Creation.NameMax then
			box.Text = box.Text:sub(1, Config.Creation.NameMax)
			return
		end
		state.Name = box.Text
		nameOk = false
		refreshSubmit()
		checkToken += 1
		local my = checkToken
		nameHint.TextColor3 = C.Dim
		nameHint.Text = if #box.Text > 0 then "checking..." else ""
		task.delay(0.9, function()
			if my ~= checkToken or #state.Name == 0 then
				return
			end
			local ok, err = Remotes.Func("PreviewName"):InvokeServer(state.Name)
			if my ~= checkToken or ok == nil then
				return
			end
			nameOk = ok
			nameHint.Text = if ok then "accepted by the registry" else (err or "not allowed")
			nameHint.TextColor3 = if ok then C.Good else C.Bad
			refreshSubmit()
		end)
	end)

	-- Generic segmented choice
	local function choiceRow(title: string, items: { string }, onPick: (string) -> ())
		local block = add(make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 58) })) :: Frame
		label(title, { Parent = block })
		local row = make("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 22), Size = UDim2.new(1, 0, 0, 34), Parent = block }, {
			make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8) }),
		})
		local buttons = {}
		for _, it in items do
			local b = make("TextButton", {
				Size = UDim2.new(1 / #items, -8 * (#items - 1) / #items, 1, 0),
				BackgroundColor3 = C.Field,
				BorderSizePixel = 0,
				Font = Enum.Font.GothamBold,
				Text = it:upper(),
				TextColor3 = C.Dim,
				TextSize = 14,
				Parent = row,
			}, { corner(4), stroke(C.Line) }) :: TextButton
			buttons[it] = b
			b.Activated:Connect(function()
				for k, other in buttons do
					local on = k == it
					other.BackgroundColor3 = if on then C.Text else C.Field
					other.TextColor3 = if on then C.Ink else C.Dim
				end
				onPick(it)
			end)
		end
		return buttons
	end

	choiceRow("02  REGISTERED AS", Config.Creation.Genders, function(g)
		state.Gender = g
		refreshSubmit()
	end)
	add(label("Each Hold sends 2 boys and 2 girls to every Tithe.", { TextSize = 12, Size = UDim2.new(1, 0, 0, 12) }))

	-- Swatch rows
	local function swatchRow(title: string, colors: { Color3 }, current: number, onPick: (number) -> ())
		local block = add(make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 58) })) :: Frame
		label(title, { Parent = block })
		local row = make("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 22), Size = UDim2.new(1, 0, 0, 32), Parent = block }, {
			make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8) }),
		})
		local strokes = {}
		for i, col in colors do
			local st = stroke(C.Line, 1)
			strokes[i] = st
			local b = make("TextButton", {
				Size = UDim2.fromOffset(32, 32),
				BackgroundColor3 = col,
				BorderSizePixel = 0,
				Text = "",
				AutoButtonColor = true,
				Parent = row,
			}, { corner(16), st })
			;(b :: TextButton).Activated:Connect(function()
				for j, s in strokes do
					s.Color = if j == i then C.Text else C.Line
					s.Thickness = if j == i then 2.5 else 1
				end
				onPick(i)
				preview()
			end)
		end
		strokes[current].Color = C.Text
		strokes[current].Thickness = 2.5
	end

	divider()
	swatchRow("03  COMPLEXION", Config.Creation.SkinTones, state.Skin, function(i) state.Skin = i end)
	swatchRow("04  WORK SHIRT (ISSUED)", Config.Creation.ShirtColors, state.Shirt, function(i) state.Shirt = i end)
	swatchRow("05  TROUSERS (ISSUED)", Config.Creation.PantsColors, state.Pants, function(i) state.Pants = i end)

	local acc = choiceRow("06  PERSONAL EFFECTS (HAIR, HATS)", { "Keep", "Remove" }, function(v)
		state.KeepAccessories = v == "Keep"
		preview()
	end)
	acc.Keep.BackgroundColor3 = C.Text
	acc.Keep.TextColor3 = C.Ink

	-- Hold placement
	divider()
	local holdItems = { "Assigned by lottery" }
	local holdByLabel: { [string]: string } = {}
	for _, f in friendOptions do
		local def = Holds.ById[f.Hold]
		if def then
			local txt = ("Join %s in %s"):format(f.Name, def.Id)
			table.insert(holdItems, txt)
			holdByLabel[txt] = f.Hold
		end
	end
	if #holdItems > 1 then
		local block = add(make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 22 + 40 * #holdItems) })) :: Frame
		label("07  HOLD PLACEMENT", { Parent = block })
		local list = make("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 22), Size = UDim2.new(1, 0, 1, -22), Parent = block }, {
			make("UIListLayout", { Padding = UDim.new(0, 6) }),
		})
		local btns = {}
		for _, it in holdItems do
			local b = make("TextButton", {
				Size = UDim2.new(1, 0, 0, 34),
				BackgroundColor3 = C.Field,
				BorderSizePixel = 0,
				Font = Enum.Font.GothamMedium,
				Text = it,
				TextColor3 = C.Dim,
				TextSize = 14,
				Parent = list,
			}, { corner(4), stroke(C.Line) }) :: TextButton
			btns[it] = b
			b.Activated:Connect(function()
				for k, o in btns do
					o.BackgroundColor3 = if k == it then C.Text else C.Field
					o.TextColor3 = if k == it then C.Ink else C.Dim
				end
				state.FriendHold = holdByLabel[it]
			end)
		end
		btns[holdItems[1]].BackgroundColor3 = C.Text
		btns[holdItems[1]].TextColor3 = C.Ink
	else
		add(make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 40) }, {
			label("07  HOLD PLACEMENT", {}),
			label("Assigned by lottery on registration.", { Position = UDim2.fromOffset(0, 20), TextColor3 = C.Text }),
		}))
	end

	-- Submit
	local err = label("", { TextColor3 = C.Bad, TextSize = 13 })
	submitBtn = make("TextButton", {
		Size = UDim2.new(1, 0, 0, 46),
		BackgroundColor3 = C.Field,
		BorderSizePixel = 0,
		Font = Enum.Font.GothamBlack,
		Text = "REGISTER",
		TextColor3 = C.Dim,
		TextSize = 18,
		AutoButtonColor = false,
	}, { corner(4) }) :: TextButton
	add(submitBtn)
	add(err)
	add(label("By registering you consent to the Calling. There is no opting out.", { TextSize = 11, Size = UDim2.new(1, 0, 0, 28), TextWrapped = true }))

	local busy = false
	submitBtn.Activated:Connect(function()
		if busy or not (nameOk and state.Gender) then
			if not state.Gender then
				err.Text = "Choose how you are registered."
			elseif not nameOk then
				err.Text = "Your name must be accepted first."
			end
			return
		end
		busy = true
		submitBtn.Text = "FILING..."
		local ok, res = Remotes.Func("SubmitCharacter"):InvokeServer({
			Name = state.Name,
			Gender = state.Gender,
			Look = { Skin = state.Skin, Shirt = state.Shirt, Pants = state.Pants, KeepAccessories = state.KeepAccessories },
			FriendHold = state.FriendHold,
		})
		busy = false
		if ok then
			CreationUI.ShowAssignment(res)
			CreationUI.Close()
		else
			submitBtn.Text = "REGISTER"
			err.Text = res or "The registry refused your form."
		end
	end)

	sg.Parent = player:WaitForChild("PlayerGui")
	TweenService:Create(root, TweenInfo.new(0.8), { GroupTransparency = 0 }):Play()
	startCamera()
	preview()
	player.CharacterAdded:Connect(function()
		if gui then
			task.wait(0.5)
			preview()
		end
	end)
end

-- "YOU HAVE BEEN ASSIGNED TO IRONVALE" card after registering.
function CreationUI.ShowAssignment(holdId: string)
	local def = Holds.ById[holdId]
	if not def then
		return
	end
	local sg = make("ScreenGui", { Name = "Assignment", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 60 }) :: ScreenGui
	local cg = make("CanvasGroup", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.Ink, BackgroundTransparency = 0, GroupTransparency = 1, Parent = sg }) :: CanvasGroup
	label("BY ORDER OF AURELION, YOU ARE ASSIGNED TO", {
		Parent = cg, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.40),
		Size = UDim2.new(0.9, 0, 0, 18), TextXAlignment = Enum.TextXAlignment.Center, TextSize = 14,
	})
	make("TextLabel", {
		Parent = cg, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0.9, 0, 0, 90), Font = Enum.Font.GothamBlack, TextScaled = true,
		Text = def.Id:upper(), TextColor3 = def.Accent:Lerp(Color3.new(1, 1, 1), 0.15),
	}, { make("UISizeConstraint", { MaxSize = Vector2.new(900, 90) }) })
	label(("HOLD %s  \u{00B7}  %s"):format(def.Numeral, def.Industry:upper()), {
		Parent = cg, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.6),
		Size = UDim2.new(0.9, 0, 0, 18), TextXAlignment = Enum.TextXAlignment.Center, TextSize = 14, TextColor3 = C.Text,
	})
	sg.Parent = player:WaitForChild("PlayerGui")
	TweenService:Create(cg, TweenInfo.new(0.5), { GroupTransparency = 0 }):Play()
	task.delay(3.2, function()
		TweenService:Create(cg, TweenInfo.new(1.2), { GroupTransparency = 1 }):Play()
		task.wait(1.3)
		sg:Destroy()
	end)
end

return CreationUI
