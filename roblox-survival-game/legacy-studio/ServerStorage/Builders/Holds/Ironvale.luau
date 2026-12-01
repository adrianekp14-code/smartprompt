--!strict
-- IRONVALE (Hold I) - Mines. Soot orange.
-- Signature pieces: the cliff + mine portal, the pit headframe and winding
-- house, the ore sorting shed with cart rails, the smelter and its stacks,
-- slag heaps. Everything sits in the Hold's east/back quarter.
local Ironvale = {}

local ORE = Color3.fromRGB(112, 66, 42)

-- Read by HoldBase before building the fence: leave the mine mouth open.
Ironvale.BackFenceGaps = { { 64, 96 } }

-- A straight beam between two LOCAL points.
local function beam(kit: any, parent: Instance, name: string, a: Vector3, b: Vector3, t: number, style: any)
	local pa = kit:At(a.X, a.Y, a.Z).Position
	local pb = kit:At(b.X, b.Y, b.Z).Position
	local mid = (pa + pb) / 2
	return kit:Part(parent, name, Vector3.new(t, t, (pb - pa).Magnitude), CFrame.lookAt(mid, pb), style)
end

local function backdrop(kit: any)
	local t = workspace.Terrain
	local rng = Random.new(kit.Seed + 11)
	-- the cliff the mine is cut into
	t:FillBlock(kit:At(0, 30, 205), Vector3.new(470, 76, 60), Enum.Material.Rock)
	for i = 0, 24 do
		local x = -230 + i * 19 + rng:NextNumber(-6, 6)
		t:FillBall(kit:At(x, 62 + rng:NextNumber(-6, 14), 200 + rng:NextNumber(-12, 12)).Position, rng:NextNumber(16, 28), if rng:NextNumber() < 0.3 then Enum.Material.Slate else Enum.Material.Rock)
		if math.abs(x - 80) > 24 then -- keep the mine mouth clear
			t:FillBall(kit:At(x, rng:NextNumber(4, 18), 178 + rng:NextNumber(-3, 4)).Position, rng:NextNumber(8, 14), Enum.Material.Rock)
		end
	end
	-- side ridges (keep the void out of view)
	for _, side in { -1, 1 } do
		for i = 0, 14 do
			local z = -200 + i * 28
			t:FillBall(kit:At(side * (205 + rng:NextNumber(0, 20)), rng:NextNumber(-4, 10), z).Position, rng:NextNumber(26, 40), if rng:NextNumber() < 0.5 then Enum.Material.Rock else Enum.Material.Ground)
		end
	end
	-- slag heaps inside the fence
	for _, s in { { 146, 64, 20 }, { 140, 118, 24 }, { 120, 150, 16 }, { 152, 96, 14 } } do
		t:FillBall(kit:At(s[1], -s[3] * 0.45, s[2]).Position, s[3], Enum.Material.Basalt)
		t:FillBall(kit:At(s[1] + 4, -s[3] * 0.45 + 3, s[2] - 3).Position, s[3] * 0.6, Enum.Material.Slate)
	end
	-- the tunnel bore
	t:FillBlock(kit:At(80, 9, 196), Vector3.new(14, 18, 44), Enum.Material.Air)
	t:FillBlock(kit:At(80, -1, 196), Vector3.new(14, 2, 44), Enum.Material.Ground)
end

local function minePortal(kit: any, parent: Instance)
	local m = kit:Model("MinePortal", parent)
	local z = 176
	-- timber frame
	for _, s in { -1, 1 } do
		kit:Box(m, "Post", 1.6, 16, 1.6, 80 + s * 6.4, 8, z, "Beam")
		kit:Box(m, "Brace", 1, 6, 1, 80 + s * 5, 13.5, z - 0.2, "Beam", 0, { CFrame = kit:At(80 + s * 4.8, 13.6, z - 0.2, 0, 0, s * 45) })
	end
	kit:Box(m, "Header", 16, 2, 2, 80, 16.5, z, "Beam")
	-- inner timber sets (tunnel supports receding into the dark)
	for i = 1, 4 do
		local tz = z + i * 7
		for _, s in { -1, 1 } do
			kit:Box(m, "Set", 1.2, 14, 1.2, 80 + s * 6, 7, tz, "Beam")
		end
		kit:Box(m, "Cap", 13.4, 1.2, 1.2, 80, 14.4, tz, "Beam")
		if i % 2 == 1 then
			local lan = kit:Box(m, "Lantern", 0.8, 1.1, 0.8, 80 + 5.2, 12, tz - 0.8, { Color = Color3.fromRGB(255, 150, 70), Material = Enum.Material.Neon }, nil, { Tags = { "FlickerLamp" }, CastShadow = false })
			local l = Instance.new("PointLight")
			l.Color = Color3.fromRGB(255, 150, 70)
			l.Range = 14
			l.Brightness = 1.2
			l.Parent = lan
		end
	end
	-- darkness at the end of the bore
	kit:Box(m, "Dark", 13, 17, 1, 80, 8.5, z + 34, { Color = Color3.new(0, 0, 0), Material = Enum.Material.SmoothPlastic })
	-- warning sign
	local sign = kit:Box(m, "Sign", 9, 2.2, 0.3, 80, 19, z - 1.1, "Plank")
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Front
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 30
	local tl = Instance.new("TextLabel")
	tl.Size = UDim2.fromScale(1, 1)
	tl.BackgroundTransparency = 1
	tl.Font = Enum.Font.GothamBlack
	tl.TextScaled = true
	tl.Text = "SHAFT 3 \u{00B7} QUOTA BEFORE SAFETY"
	tl.TextColor3 = Color3.fromRGB(232, 200, 120)
	tl.Parent = sg
	sg.Parent = sign
	-- job hook (Mining minigame, build step 7)
	local work = kit:Box(m, "MiningStation", 12, 12, 6, 80, 6, z + 6, "Soot", nil, { Transparency = 1, CanCollide = false, CanQuery = false })
	work:SetAttribute("Job", "Mining")
	kit:Tag(work, "Workplace")
	return m
end

local function cartRails(kit: any, parent: Instance)
	local m = kit:Model("CartRails", parent)
	local z1, z2 = 70, 196
	local len = z2 - z1
	for _, s in { -1, 1 } do
		kit:Box(m, "Rail", 0.4, 0.4, len, 80 + s * 2, 0.6, (z1 + z2) / 2, "Metal")
	end
	for z = z1, z2, 3 do
		kit:Box(m, "Tie", 6, 0.3, 0.9, 80, 0.25, z, "Beam")
	end
	-- three ore carts
	for i, cz in { 96, 122, 168 } do
		local c = kit:Model("OreCart" .. i, m)
		kit:Box(c, "Tub", 4.6, 3, 6, 80, 2.9, cz, "Rust")
		kit:Box(c, "Rim", 5, 0.4, 6.4, 80, 4.5, cz, "Metal")
		for _, wz in { -2, 2 } do
			for _, s in { -1, 1 } do
				kit:Part(c, "Wheel", Vector3.new(0.5, 1.6, 1.6), kit:At(80 + s * 2, 1.4, cz + wz), "Soot", { Shape = "Cylinder" })
			end
		end
		if i ~= 3 then
			kit:Part(c, "Ore", Vector3.new(4, 2.2, 5.2), kit:At(80, 4.6, cz), { Color = ORE, Material = Enum.Material.Rock }, { Shape = "Ball" })
		end
	end
	return m
end

local function sortingShed(kit: any, parent: Instance)
	local m = kit:Model("SortingShed", parent)
	local x, z = 80, 62
	kit:Box(m, "Slab", 34, 1, 22, x, 0.5, z, "Concrete")
	for _, px in { -16, 0, 16 } do
		for _, pz in { -10, 10 } do
			kit:Box(m, "Post", 1, 13, 1, x + px, 7, z + pz, "Metal")
		end
	end
	kit:Part(m, "RoofA", Vector3.new(36, 0.5, 12.4), kit:At(x, 14, z - 5.6, 0, -14, 0), "Rust")
	kit:Part(m, "RoofB", Vector3.new(36, 0.5, 12.4), kit:At(x, 14, z + 5.6, 0, 14, 0), "Rust")
	-- conveyor / sorting table
	kit:Box(m, "Conveyor", 24, 0.6, 4, x, 4, z, "Soot")
	kit:Box(m, "ConveyorSide", 24, 1, 0.4, x, 4.6, z - 2.1, "Metal")
	kit:Box(m, "ConveyorSide", 24, 1, 0.4, x, 4.6, z + 2.1, "Metal")
	for _, lx in { -10, -3, 4, 11 } do
		kit:Box(m, "Leg", 0.6, 3.5, 0.6, x + lx, 2, z - 1.6, "Metal")
		kit:Box(m, "Leg", 0.6, 3.5, 0.6, x + lx, 2, z + 1.6, "Metal")
	end
	local rng = Random.new(kit.Seed + 3)
	for i = 1, 9 do
		kit:Part(m, "OreLump", Vector3.new(1.3, 1, 1.2) * rng:NextNumber(0.8, 1.4), kit:At(x - 10 + i * 2.2, 4.9, z + rng:NextNumber(-1, 1), rng:NextNumber(0, 360)), { Color = ORE:Lerp(Color3.fromRGB(60, 56, 54), rng:NextNumber(0, 0.6)), Material = Enum.Material.Rock })
	end
	-- ore piles + coal bins
	for _, p in { { -22, -4, 6 }, { -24, 8, 5 }, { 22, -6, 5 } } do
		kit:Part(m, "OrePile", Vector3.new(p[3] * 2, p[3] * 1.1, p[3] * 2), kit:At(x + p[1], 0.6, z + p[2]), { Color = ORE, Material = Enum.Material.Rock }, { Shape = "Ball" })
	end
	for i = 0, 2 do
		kit:Box(m, "Bin", 5, 3, 5, x + 20 + (i % 2) * 6, 2, z + 6 + math.floor(i / 2) * 6, "Plank")
		kit:Box(m, "Coal", 4.4, 0.6, 4.4, x + 20 + (i % 2) * 6, 3.4, z + 6 + math.floor(i / 2) * 6, { Color = Color3.fromRGB(26, 24, 24), Material = Enum.Material.Slate })
	end
	local lamp = kit:Box(m, "ShedLamp", 1.2, 0.8, 1.2, x, 12.8, z, { Color = Color3.fromRGB(255, 170, 90), Material = Enum.Material.Neon }, nil, { Tags = { "FlickerLamp" }, CastShadow = false })
	local l = Instance.new("PointLight")
	l.Color = Color3.fromRGB(255, 170, 90)
	l.Range = 26
	l.Brightness = 1.2
	l.Parent = lamp
	return m
end

local function headframe(kit: any, parent: Instance)
	local m = kit:Model("Headframe", parent)
	local x, z = 30, 112
	-- shaft collar + dark shaft
	workspace.Terrain:FillBlock(kit:At(x, -6, z), Vector3.new(12, 12, 12), Enum.Material.Air)
	kit:Box(m, "ShaftDark", 11, 1, 11, x, -11, z, { Color = Color3.new(0, 0, 0), Material = Enum.Material.SmoothPlastic })
	for _, s in { -1, 1 } do
		kit:Box(m, "Collar", 16, 1.4, 2.5, x, 0.5, z + s * 6.8, "Concrete")
		kit:Box(m, "Collar", 2.5, 1.4, 11, x + s * 6.8, 0.5, z, "Concrete")
	end
	-- four legs leaning inward, lattice cross-bracing
	local top = 44
	local legs = {}
	for _, c in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
		local a = Vector3.new(x + c[1] * 7, 0, z + c[2] * 7)
		local b = Vector3.new(x + c[1] * 2.6, top, z + c[2] * 2.6)
		beam(kit, m, "Leg", a, b, 1.3, "Rust")
		table.insert(legs, { a, b })
	end
	local function legAt(i: number, t: number): Vector3
		return legs[i][1]:Lerp(legs[i][2], t)
	end
	for _, pair in { { 1, 2 }, { 2, 4 }, { 4, 3 }, { 3, 1 } } do
		for k = 0, 4 do
			local t1, t2 = k / 5, (k + 1) / 5
			beam(kit, m, "Strut", legAt(pair[1], t2), legAt(pair[2], t2), 0.5, "Rust")
			beam(kit, m, "Lattice", legAt(pair[1], t1), legAt(pair[2], t2), 0.35, "Metal")
		end
	end
	-- back strut toward the winding house
	beam(kit, m, "BackStrut", Vector3.new(x, 0, z + 26), Vector3.new(x, top - 2, z + 2), 1.2, "Rust")
	beam(kit, m, "BackStrut", Vector3.new(x - 5, 0, z + 24), Vector3.new(x - 2, top - 2, z + 2), 0.9, "Rust")
	beam(kit, m, "BackStrut", Vector3.new(x + 5, 0, z + 24), Vector3.new(x + 2, top - 2, z + 2), 0.9, "Rust")
	-- platform + sheave wheel
	kit:Box(m, "TopDeck", 7.5, 0.6, 7.5, x, top, z, "Metal")
	local wheelCf = kit:At(x, top + 6.6, z)
	local wheel = kit:Part(m, "Sheave", Vector3.new(0.8, 13, 13), wheelCf, "Rust", { Shape = "Cylinder", Tags = { "Sheave" } })
	kit:Part(m, "SheaveHub", Vector3.new(1.6, 2, 2), wheelCf, "Soot", { Shape = "Cylinder" })
	for k = 0, 3 do
		kit:Part(m, "Spoke", Vector3.new(1, 12, 0.5), wheelCf * CFrame.Angles(math.rad(k * 45), 0, 0), "Metal")
	end
	for _, s in { -1, 1 } do
		kit:Box(m, "Bearing", 1, 7, 1.2, x + s * 1.2, top + 3.4, z, "Metal")
	end
	_ = wheel
	-- cables: down the shaft and back to the winding house drum
	local cable = { Color = Color3.fromRGB(30, 28, 26), Material = Enum.Material.Metal }
	beam(kit, m, "Cable", Vector3.new(x, top + 6.6, z - 6.4), Vector3.new(x, -8, z - 6.4 + 0.01), 0.25, cable)
	beam(kit, m, "Cable", Vector3.new(x, top + 13, z), Vector3.new(x, 9, z + 34), 0.25, cable)
	beam(kit, m, "Cable", Vector3.new(x, top + 6.6, z + 6.4), Vector3.new(x, 7, z + 34), 0.25, cable)
	-- cage hanging in the shaft
	kit:Box(m, "Cage", 4, 5, 4, x, 3, z - 4.4, "Metal", nil, { Transparency = 0.3 })
	-- Hold accent banner on the frame
	kit:Box(m, "Pennant", 0.2, 8, 3.4, x - 4.2, 32, z - 1, { Color = kit.Accent, Material = Enum.Material.Fabric })

	-- winding house
	local wx, wz = x, z + 38
	kit:Box(m, "WH_Base", 20, 1, 16, wx, 0.5, wz, "Concrete")
	kit:Box(m, "WH_Front", 20, 12, 1, wx, 7, wz - 7.5, "Brick")
	kit:Box(m, "WH_Back", 20, 12, 1, wx, 7, wz + 7.5, "Brick")
	kit:Box(m, "WH_L", 1, 12, 14, wx - 9.5, 7, wz, "Brick")
	kit:Box(m, "WH_R", 1, 12, 14, wx + 9.5, 7, wz, "Brick")
	kit:GableRoof(m, wx, 13, wz, 20, 16, 4, 0, "Roof")
	for _, wxo in { -5, 5 } do
		kit:Window(m, kit:At(wx + wxo, 8, wz - 8.05), 3, 4, true, Color3.fromRGB(255, 160, 80))
	end
	local stack = kit:Pillar(m, "WH_Stack", 1.3, 12, wx + 6, 13, wz + 4, "Brick")
	local cap = kit:Pillar(m, "WH_StackCap", 1.6, 0.8, wx + 6, 25, wz + 4, "Soot")
	kit:Smoke(cap, 2, nil, 4)
	_ = stack
	return m
end

local function smelter(kit: any, parent: Instance, def: any)
	local m = kit:Model("Smelter", parent)
	local x, z = 116, -18
	local w, d, h = 34, 26, 20
	kit:Box(m, "Base", w + 2, 1, d + 2, x, 0.5, z, "Concrete")
	kit:Box(m, "Body", w, h, d, x, 1 + h / 2, z, "Brick")
	kit:Box(m, "SootBand", w + 0.4, 3, d + 0.4, x, h - 1, z, "Soot")
	kit:GableRoof(m, x, 1 + h, z, d, w, 6, 90, "Rust")
	-- buttresses
	for i = -1, 1 do
		kit:Box(m, "Buttress", 3, h * 0.7, 3, x + i * 12, h * 0.35 + 1, z - d / 2 - 1, "Brick")
	end
	-- furnace mouth on the west face (toward the square)
	local fx = x - w / 2 - 0.3
	kit:Box(m, "FurnaceArch", 1, 12, 14, fx, 7, z, "Soot")
	local mouth = kit:Box(m, "FurnaceGlow", 0.6, 7, 9, fx - 0.4, 5, z, { Color = Color3.fromRGB(255, 110, 30), Material = Enum.Material.Neon }, nil, { CastShadow = false })
	local fl = Instance.new("PointLight")
	fl.Color = Color3.fromRGB(255, 120, 40)
	fl.Range = 34
	fl.Brightness = 2.4
	fl.Parent = mouth
	local sparks = Instance.new("ParticleEmitter")
	sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparks.Color = ColorSequence.new(Color3.fromRGB(255, 170, 60), Color3.fromRGB(255, 80, 20))
	sparks.LightEmission = 1
	sparks.Size = NumberSequence.new(0.25, 0)
	sparks.Lifetime = NumberRange.new(0.8, 1.6)
	sparks.Rate = 14
	sparks.Speed = NumberRange.new(6, 12)
	sparks.SpreadAngle = Vector2.new(30, 30)
	sparks.Acceleration = Vector3.new(0, -14, 0)
	sparks.EmissionDirection = Enum.NormalId.Left
	sparks.Parent = mouth
	-- two great stacks
	for i, sx in { -8, 8 } do
		kit:Pillar(m, "Stack" .. i, 3.4, 58, x + sx, 1, z + 6, "Brick")
		for k = 1, 3 do
			kit:Pillar(m, "StackBand", 3.7, 1, x + sx, 1 + k * 15, z + 6, "Soot")
		end
		local cap = kit:Pillar(m, "StackCap", 4, 2, x + sx, 59, z + 6, "Soot")
		local ember = kit:Pillar(m, "StackEmber", 3, 0.4, x + sx, 61.05, z + 6, { Color = Color3.fromRGB(255, 120, 40), Material = Enum.Material.Neon }, { CastShadow = false })
		_ = ember
		kit:Smoke(cap, 7, Color3.fromRGB(34, 30, 28), 12)
	end
	-- propaganda screen above the furnace, facing the square
	kit:Screen(m, "SmelterScreen", 16, 8, kit:At(fx - 0.6, 16, z, 90), {
		"IRONVALE QUOTA: 9,400 T. DELIVERED: 6,120 T.",
		"MISSED QUOTAS ARE NOTED.",
		def.Motto,
		"A STRONG HOLD SENDS STRONG CHAMPIONS.",
	}, "QUOTA BOARD")
	-- coal heap + barrows outside
	kit:Part(m, "CoalHeap", Vector3.new(14, 6, 12), kit:At(x - 6, 0.8, z - d / 2 - 9), { Color = Color3.fromRGB(26, 24, 24), Material = Enum.Material.Slate }, { Shape = "Ball" })
	for i = 0, 1 do
		kit:Box(m, "Barrow", 2.4, 1.6, 4, x - 18 + i * 4, 1.6, z - d / 2 - 6, "Rust", 20 * i)
	end
	return m
end

function Ironvale.Build(kit: any, def: any)
	backdrop(kit)
	task.wait()
	local work = kit:Folder("Workplace")
	minePortal(kit, work)
	cartRails(kit, work)
	sortingShed(kit, work)
	task.wait()
	headframe(kit, work)
	task.wait()
	smelter(kit, work, def)
	-- lamps along the east work road
	local lamps = kit.Parent:FindFirstChild("Lamps") or kit:Folder("Lamps")
	for xx = 70, 140, 35 do
		kit:Lamp(lamps, xx, 16, 0)
	end
	kit:Lamp(lamps, 88, 100, 90)
	kit:Lamp(lamps, 88, 150, 90)
end

return Ironvale
