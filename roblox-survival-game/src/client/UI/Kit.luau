--!strict
-- Tiny UI kit: consistent dark-dystopia styling, mobile-friendly sizes (44px+ touch targets).

local Kit = {}

Kit.Colors = {
	Panel = Color3.fromRGB(16, 16, 18),
	PanelEdge = Color3.fromRGB(64, 60, 56),
	Text = Color3.fromRGB(226, 220, 208),
	Muted = Color3.fromRGB(140, 134, 124),
	Chip = Color3.fromRGB(32, 31, 32),
	ChipOn = Color3.fromRGB(70, 62, 50),
	ChipEdgeOn = Color3.fromRGB(210, 170, 100),
	Danger = Color3.fromRGB(214, 84, 64),
	Lime = Color3.fromRGB(170, 255, 40),
	Magenta = Color3.fromRGB(255, 60, 190),
	Gold = Color3.fromRGB(230, 190, 90),
}

Kit.Fonts = {
	Display = Enum.Font.Michroma,
	Body = Enum.Font.Gotham,
	Bold = Enum.Font.GothamBold,
}

type Props = { [string]: any }

function Kit.new(className: string, props: Props?, children: { Instance }?): Instance
	local inst = Instance.new(className)
	if props then
		for k, v in props do
			if k ~= "Parent" then
				(inst :: any)[k] = v
			end
		end
	end
	if children then
		for _, c in children do
			c.Parent = inst
		end
	end
	if props and props.Parent then
		inst.Parent = props.Parent
	end
	return inst
end

function Kit.corner(parent: Instance, radius: number?): UICorner
	return Kit.new("UICorner", { CornerRadius = UDim.new(0, radius or 8), Parent = parent }) :: UICorner
end

function Kit.stroke(parent: Instance, color: Color3?, thickness: number?, transparency: number?): UIStroke
	return Kit.new("UIStroke", {
		Color = color or Kit.Colors.PanelEdge,
		Thickness = thickness or 1,
		Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = parent,
	}) :: UIStroke
end

function Kit.pad(parent: Instance, px: number)
	Kit.new("UIPadding", {
		PaddingLeft = UDim.new(0, px),
		PaddingRight = UDim.new(0, px),
		PaddingTop = UDim.new(0, px),
		PaddingBottom = UDim.new(0, px),
		Parent = parent,
	})
end

function Kit.label(parent: Instance, text: string, size: number, props: Props?): TextLabel
	local l = Kit.new("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, size + 6),
		Font = Kit.Fonts.Body,
		TextSize = size,
		TextColor3 = Kit.Colors.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = true,
		Text = text,
		Parent = parent,
	}) :: TextLabel
	if props then
		for k, v in props do
			(l :: any)[k] = v
		end
	end
	return l
end

function Kit.button(parent: Instance, text: string, props: Props?): TextButton
	local b = Kit.new("TextButton", {
		AutoButtonColor = true,
		BackgroundColor3 = Kit.Colors.Chip,
		Size = UDim2.new(1, 0, 0, 48),
		Font = Kit.Fonts.Bold,
		TextSize = 16,
		TextColor3 = Kit.Colors.Text,
		Text = text,
		Parent = parent,
	}) :: TextButton
	Kit.corner(b, 6)
	Kit.stroke(b, Kit.Colors.PanelEdge, 1)
	if props then
		for k, v in props do
			(b :: any)[k] = v
		end
	end
	return b
end

-- Mark a chip as selected or not.
function Kit.setChip(b: GuiButton, on: boolean)
	b.BackgroundColor3 = if on then Kit.Colors.ChipOn else Kit.Colors.Chip
	local s = b:FindFirstChildOfClass("UIStroke")
	if s then
		s.Color = if on then Kit.Colors.ChipEdgeOn else Kit.Colors.PanelEdge
		s.Thickness = if on then 2 else 1
	end
end

-- UIScale that keeps UI readable from small phones to big monitors.
function Kit.autoScale(gui: LayerCollector): UIScale
	local scale = Instance.new("UIScale")
	scale.Parent = gui
	local camera = workspace.CurrentCamera
	local function update()
		local vp = camera.ViewportSize
		local short = math.min(vp.X, vp.Y)
		scale.Scale = math.clamp(short / 720, 0.72, 1.25)
	end
	update()
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(update)
	return scale
end

function Kit.formatTime(seconds: number): string
	local s = math.max(0, math.floor(seconds))
	return ("%d:%02d"):format(s // 60, s % 60)
end

return Kit
