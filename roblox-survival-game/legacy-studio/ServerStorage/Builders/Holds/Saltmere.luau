--!strict
-- SALTMERE (Hold II) - Fishing. Sea-glass green.
-- The Hold's back edge is the sea, and even the sea is fenced: the back fence
-- runs out over the water with one guarded channel. Signature pieces: the
-- quay and its crane, three timber piers with moored trawlers (they bob, see
-- Ambience "Bob"), the gutting shed, smokehouse, net racks, the salt pans on
-- the west headland, the cannery facing the square, and a lighthouse whose
-- light sweeps the Hold rather than the sea ("Beacon").
local Saltmere = {}

local QUAY_Z = 122
local SALT = Color3.fromRGB(226, 224, 214)
local NET = Color3.fromRGB(66, 78, 72)
local FISH = Color3.fromRGB(142, 152, 156)
local LIME = Color3.fromRGB(176, 230, 60)
local WARM = Color3.fromRGB(255, 170, 90)
-- salt air turns metal green-grey rather than orange
local SEA_RUST = { Color = Color3.fromRGB(62, 76, 72), Material = Enum.Material.CorrodedMetal }

-- the boat channel through the sea fence
Saltmere.BackFenceGaps = { { 96, 136 } }

local function beam(kit: any, parent: Instance, name: string, a: Vector3, b: Vector3, t: number, style: any)
	local pa = kit:At(a.X, a.Y, a.Z).Position
	local pb = kit:At(b.X, b.Y, b.Z).Position
	return kit:Part(parent, name, Vector3.new(t, t, (pb - pa).Magnitude), CFrame.lookAt((pa + pb) / 2, pb), style)
end

local function light(part: Instance, color: Color3, range: number, brightness: number)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness
	l.Parent = part
	return l
end

local function sign(kit: any, parent: Instance, text: string, w: number, h: number, x: number, y: number, z: number, yaw: number, color: Color3?, style: any?)
	local b = kit:Box(parent, "Sign", w, h, 0.3, x, y, z, style or "Plank", yaw)
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Front
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 30
	local tl = Instance.new("TextLabel")
	tl.Size = UDim2.fromScale(1, 1)
	tl.BackgroundTransparency = 1
	tl.Font = Enum.Font.GothamBlack
	tl.TextScaled = true
	tl.TextWrapped = true
	tl.Text = text
	tl.TextColor3 = color or Color3.fromRGB(214, 218, 200)
	tl.Parent = sg
	sg.Parent = b
	return b
end

-- Terrain: the sea behind the Hold, a rocky headland to the west, breakwater.
local function sea(kit: any)
	local t = workspace.Terrain
	local function block(x1: number, x2: number, z1: number, z2: number, y1: number, y2: number, mat: Enum.Material)
		t:FillBlock(kit:At((x1 + x2) / 2, (y1 + y2) / 2, (z1 + z2) / 2), Vector3.new(x2 - x1, y2 - y1, z2 - z1), mat)
	end
	-- near water: carve the Hold's ground out first. The shared ground block is
	-- world-axis aligned, so on a rotated Hold its corners reach ~320 studs out.
	for _, r in { { -50, 340, QUAY_Z, 340 }, { -340, -50, 200, 340 } } do
		block(r[1], r[2], r[3], r[4], -34, 70, Enum.Material.Air)
	end
	-- open sea out past the fog line (beyond the ground footprint nothing to carve)
	for _, r in { { -50, 520, QUAY_Z, 620 }, { -520, -50, 200, 620 }, { -1600, 1600, 620, 3200 } } do
		block(r[1], r[2], r[3], r[4], -26, -20, Enum.Material.Sand)
		block(r[1], r[2], r[3], r[4], -20, -3, Enum.Material.Water)
	end
	local rng = Random.new(kit.Seed + 21)
	-- headland shore (east face, then north face)
	for z = QUAY_Z + 4, 204, 8 do
		t:FillBall(kit:At(-54 + rng:NextNumber(-3, 2), -5, z).Position, rng:NextNumber(6, 9), if rng:NextNumber() < 0.4 then Enum.Material.Slate else Enum.Material.Rock)
	end
	for x = -236, -54, 9 do
		t:FillBall(kit:At(x, -5 + rng:NextNumber(-1, 2), 200 + rng:NextNumber(-3, 3)).Position, rng:NextNumber(6, 10), if rng:NextNumber() < 0.4 then Enum.Material.Slate else Enum.Material.Rock)
	end
	-- dunes/rocks down the sides so the edge of the world stays out of view
	for _, side in { -1, 1 } do
		for i = 0, 11 do
			local z = -200 + i * 26
			if side == -1 or z < QUAY_Z - 10 then
				t:FillBall(kit:At(side * (205 + rng:NextNumber(0, 20)), rng:NextNumber(-6, 6), z).Position, rng:NextNumber(22, 34), if rng:NextNumber() < 0.5 then Enum.Material.Ground else Enum.Material.Rock)
			end
		end
	end
	-- rocky shore east of the quay, outside the fence
	for x = 172, 330, 9 do
		t:FillBall(kit:At(x, -5 + rng:NextNumber(-1, 2), QUAY_Z + rng:NextNumber(-2, 3)).Position, rng:NextNumber(6, 9), if rng:NextNumber() < 0.4 then Enum.Material.Slate else Enum.Material.Rock)
	end
	-- breakwater arm curling out to the lighthouse
	for i = 0, 12 do
		local a = i / 12
		local x = 206 - 56 * a + math.sin(a * math.pi) * 18
		local z = 140 + 100 * a
		t:FillBall(kit:At(x, -4, z).Position, rng:NextNumber(8, 11), if i % 3 == 0 then Enum.Material.Basalt else Enum.Material.Rock)
	end
	t:FillBall(kit:At(150, -6, 242).Position, 17, Enum.Material.Rock)
end

local function quay(kit: any, parent: Instance)
	local m = kit:Model("Quay", parent)
	local x1, x2 = -50, 168
	local len, cx = x2 - x1, (x1 + x2) / 2
	kit:Box(m, "QuayDeck", len, 1, 16, cx, 0.5, QUAY_Z - 8, "Concrete")
	kit:Box(m, "QuayWall", len, 17, 2, cx, -7.5, QUAY_Z, "Concrete")
	kit:Box(m, "Coping", len, 0.5, 1.4, cx, 1.2, QUAY_Z + 0.2, SEA_RUST)
	kit:Box(m, "Waterline", len + 0.2, 2.5, 2.2, cx, -2.4, QUAY_Z, { Color = Color3.fromRGB(46, 56, 50), Material = Enum.Material.Slate })
	local rng = Random.new(kit.Seed + 5)
	for x = x1 + 6, x2 - 4, 14 do
		kit:Pillar(m, "Bollard", 0.7, 1.8, x, 1, QUAY_Z - 1.2, "Soot")
		kit:Pillar(m, "BollardCap", 0.95, 0.4, x, 2.8, QUAY_Z - 1.2, "Soot")
		-- old tyre fender on the wall
		kit:Part(m, "Fender", Vector3.new(0.9, 2.8, 2.8), kit:At(x + 7, -0.6, QUAY_Z + 1.4, 90), { Color = Color3.fromRGB(24, 24, 24), Material = Enum.Material.Rubber }, { Shape = "Cylinder" })
	end
	-- crates, barrels and coiled rope along the back of the deck
	local stuff = kit:Model("DockClutter", m)
	for _ = 1, 22 do
		local x = rng:NextNumber(x1 + 4, x2 - 30)
		local z = rng:NextNumber(QUAY_Z - 15, QUAY_Z - 11)
		local roll = rng:NextNumber()
		if roll < 0.45 then
			local s = rng:NextNumber(1.6, 2.4)
			kit:Box(stuff, "Crate", s, s * 0.8, s, x, 1 + s * 0.4, z, "Plank", rng:NextNumber(0, 40))
		elseif roll < 0.8 then
			kit:Pillar(stuff, "Barrel", 0.9, 2.2, x, 1, z, if rng:NextNumber() < 0.5 then SEA_RUST else "Beam")
		else
			kit:Part(stuff, "Rope", Vector3.new(0.6, 2.2, 2.2), kit:At(x, 1.3, z, 0, 0, 90), { Color = Color3.fromRGB(120, 104, 78), Material = Enum.Material.Fabric }, { Shape = "Cylinder" })
		end
	end
	-- the lane down from the east road
	kit:Box(m, "Lane", 6, 0.4, 92, 58, 0.15, 60, "Cobble")
	return m
end

local function pier(kit: any, parent: Instance, id: number, x: number, length: number)
	local m = kit:Model("Pier" .. id, parent)
	local z1, z2 = QUAY_Z - 1, QUAY_Z + length
	local cz, len = (z1 + z2) / 2, z2 - z1
	local rng = Random.new(kit.Seed + id * 13)
	for i = 0, 5 do
		local shade = rng:NextNumber(-0.08, 0.08)
		local c = Color3.fromRGB(88, 70, 54)
		kit:Box(m, "Board", 0.95, 0.4, len, x - 2.5 + i, 1, cz, { Color = Color3.new(c.R + shade, c.G + shade, c.B + shade), Material = Enum.Material.WoodPlanks })
	end
	for _, s in { -1, 1 } do
		kit:Box(m, "Stringer", 0.6, 0.8, len, x + s * 2.6, 0.3, cz, "Beam")
	end
	local n = 0
	for z = z1 + 5, z2, 6 do
		n += 1
		for _, s in { -1, 1 } do
			kit:Pillar(m, "Piling", 0.45, 20, x + s * 3, -19, z, "Beam")
		end
		kit:Box(m, "CrossTie", 6.6, 0.5, 0.5, x, -0.4, z, "Beam")
		if n % 2 == 0 then
			kit:Part(m, "Brace", Vector3.new(0.35, 7.5, 0.35), kit:At(x, -3.4, z, 0, 0, 52), "Beam")
		end
	end
	-- end posts with a rope rail
	for _, s in { -1, 1 } do
		kit:Pillar(m, "EndPost", 0.4, 3.6, x + s * 2.8, 1, z2 - 0.4, "Beam")
	end
	kit:Box(m, "EndRope", 5.6, 0.15, 0.15, x, 3.6, z2 - 0.4, { Color = Color3.fromRGB(120, 104, 78), Material = Enum.Material.Fabric })
	return m, z2
end

local function boat(kit: any, parent: Instance, name: string, x: number, z: number, yaw: number, hull: Color3, opts: any?)
	local o = opts or {}
	local m = kit:Model(name, parent)
	m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local base = kit:At(x, o.Sink or 0, z, yaw, o.Pitch or 0, o.Roll or 0)
	local function p(n: string, size: Vector3, lx: number, ly: number, lz: number, style: any, props: any?, rot: CFrame?)
		return kit:Part(m, n, size, base * CFrame.new(lx, ly, lz) * (rot or CFrame.identity), style, props)
	end
	local W, L = 7, 20
	local hullStyle = { Color = hull, Material = if o.Patrol then Enum.Material.Metal else Enum.Material.WoodPlanks }
	local dark = { Color = hull:Lerp(Color3.new(0, 0, 0), 0.6), Material = Enum.Material.Slate }
	local bowRot = CFrame.Angles(0, math.rad(45), 0)
	local bw = W / math.sqrt(2)
	-- hull: a box with a diamond bow, dark below the waterline
	p("Hull", Vector3.new(W, 3.2, L - 4), 0, 0.4, -2, hullStyle)
	p("Bow", Vector3.new(bw, 3.2, bw), 0, 0.4, 8, hullStyle, nil, bowRot)
	p("Bottom", Vector3.new(W + 0.1, 1.1, L - 3.9), 0, -0.8, -2, dark)
	p("BowBottom", Vector3.new(bw + 0.1, 1.1, bw + 0.1), 0, -0.8, 8, dark, nil, bowRot)
	p("Stripe", Vector3.new(W + 0.15, 0.45, L - 4.2), 0, 1.45, -2, { Color = if o.Patrol then LIME else kit.Accent:Lerp(hull, 0.35), Material = if o.Patrol then Enum.Material.Neon else Enum.Material.SmoothPlastic })
	p("Deck", Vector3.new(W - 0.9, 0.3, L - 5), 0, 2.05, -2.3, "Plank")
	p("Transom", Vector3.new(W, 1, 0.4), 0, 2.4, -11.8, hullStyle)
	-- wheelhouse
	local cabin = if o.Patrol then { Color = Color3.fromRGB(196, 200, 204), Material = Enum.Material.Metal } else { Color = Color3.fromRGB(150, 146, 132), Material = Enum.Material.WoodPlanks }
	p("Cabin", Vector3.new(5, 4, 5), 0, 4.2, -7, cabin)
	p("CabinRoof", Vector3.new(5.6, 0.4, 5.8), 0, 6.4, -7, if o.Patrol then "Metal" else SEA_RUST)
	kit:Window(m, base * CFrame.new(0, 5, -4.4), 3.8, 1.5, o.Lit == true, WARM)
	for _, s in { -1, 1 } do
		kit:Window(m, base * CFrame.new(s * 2.55, 5, -7) * CFrame.Angles(0, math.rad(90), 0), 3, 1.4, false, WARM)
	end
	if o.Patrol then
		-- searchlight + capital emblem: the launch that watches the channel
		local lamp = p("Searchlight", Vector3.new(1.2, 1.2, 1.6), 0, 7.3, -6, { Color = Color3.fromRGB(230, 240, 255), Material = Enum.Material.Neon }, { CastShadow = false })
		local sl = Instance.new("SpotLight")
		sl.Face = Enum.NormalId.Front
		sl.Range = 50
		sl.Angle = 30
		sl.Brightness = 3
		sl.Color = Color3.fromRGB(220, 240, 255)
		sl.Parent = lamp
		p("Emblem", Vector3.new(0.3, 2.4, 2.4), W / 2 + 0.1, 1.2, 2, { Color = LIME, Material = Enum.Material.Neon }, { Shape = "Cylinder", CastShadow = false })
		p("Emblem", Vector3.new(0.3, 2.4, 2.4), -W / 2 - 0.1, 1.2, 2, { Color = LIME, Material = Enum.Material.Neon }, { Shape = "Cylinder", CastShadow = false })
		p("Antenna", Vector3.new(0.2, 6, 0.2), 1.8, 9.6, -8, "Metal")
	else
		-- mast, boom and a heap of net
		p("Mast", Vector3.new(13, 0.55, 0.55), 0, 8.5, 2.5, "Beam", { Shape = "Cylinder" }, CFrame.Angles(0, 0, math.rad(90)))
		p("Spar", Vector3.new(6, 0.3, 0.3), 0, 12.5, 2.5, "Beam")
		p("Boom", Vector3.new(0.35, 0.35, 10), 0, 7.6, 6.6, "Beam", nil, CFrame.Angles(math.rad(-22), 0, 0))
		p("NetHeap", Vector3.new(4.2, 1.5, 4), 0, 2.7, 3.5, { Color = NET, Material = Enum.Material.Fabric }, { Shape = "Ball" })
		for i = 0, 2 do
			p("Float", Vector3.new(0.7, 0.7, 0.7), -1.4 + i * 1.4, 3.4, 3.2, { Color = Color3.fromRGB(176, 110, 62), Material = Enum.Material.SmoothPlastic }, { Shape = "Ball" })
		end
		local lan = p("MastLamp", Vector3.new(0.5, 0.7, 0.5), 0, 15.2, 2.5, { Color = WARM, Material = Enum.Material.Neon }, { CastShadow = false, Tags = { "FlickerLamp" } })
		light(lan, WARM, 10, 0.8)
		for i = 0, 1 do
			p("FishCrate", Vector3.new(1.8, 1.1, 1.6), -1.4 + i * 2.8, 2.75, -10.5, "Plank")
		end
	end
	if not o.Wreck then
		kit:Tag(m, "Bob")
	end
	return m
end

local function fishShed(kit: any, parent: Instance)
	local m = kit:Model("GuttingShed", parent)
	local x, z = 84, 76
	kit:Box(m, "Slab", 34, 1, 22, x, 0.5, z, "Concrete")
	kit:Box(m, "Drain", 30, 0.2, 1, x, 1.05, z, "Soot")
	for _, px in { -16, 0, 16 } do
		for _, pz in { -10, 10 } do
			kit:Box(m, "Post", 1, 13, 1, x + px, 7, z + pz, "Metal")
		end
	end
	kit:Part(m, "RoofA", Vector3.new(36, 0.5, 12.4), kit:At(x, 14, z - 5.6, 0, -14, 0), SEA_RUST)
	kit:Part(m, "RoofB", Vector3.new(36, 0.5, 12.4), kit:At(x, 14, z + 5.6, 0, 14, 0), SEA_RUST)
	local rng = Random.new(kit.Seed + 9)
	-- gutting tables piled with the catch
	for i, tx in { -10, 0, 10 } do
		local tz = z + (if i % 2 == 0 then -4 else 4)
		kit:Box(m, "Table", 8, 0.5, 3.4, x + tx, 3.6, tz, "Metal")
		for _, lx in { -3.4, 3.4 } do
			kit:Box(m, "Leg", 0.5, 2.6, 0.5, x + tx + lx, 2.2, tz - 1.3, "Metal")
			kit:Box(m, "Leg", 0.5, 2.6, 0.5, x + tx + lx, 2.2, tz + 1.3, "Metal")
		end
		for _ = 1, 6 do
			kit:Part(m, "Fish", Vector3.new(0.5, 0.35, 1.6), kit:At(x + tx + rng:NextNumber(-3, 3), 4.05, tz + rng:NextNumber(-1, 1), rng:NextNumber(0, 360)), { Color = FISH:Lerp(Color3.fromRGB(90, 110, 100), rng:NextNumber(0, 0.5)), Material = Enum.Material.Metal })
		end
		kit:Box(m, "Pail", 1.4, 1.4, 1.4, x + tx + 4.8, 1.7, tz, SEA_RUST)
	end
	-- ice crates by the open side
	for i = 0, 3 do
		local cx, cz = x - 13 + i * 3.4, z + 8.5
		kit:Box(m, "IceCrate", 3, 1.4, 2.2, cx, 1.7, cz, "Plank")
		kit:Box(m, "Ice", 2.6, 0.3, 1.8, cx, 2.45, cz, { Color = Color3.fromRGB(196, 214, 218), Material = Enum.Material.Glass }, nil, { Transparency = 0.25 })
	end
	-- hanging scale
	kit:Box(m, "ScaleBar", 0.3, 0.3, 6, x + 16, 11.5, z, "Metal")
	kit:Box(m, "Scale", 1.6, 2, 0.4, x + 16, 9.4, z, "Metal")
	kit:Box(m, "ScalePan", 2.4, 0.2, 2.4, x + 16, 7, z, SEA_RUST)
	local lamp = kit:Box(m, "ShedLamp", 1.2, 0.8, 1.2, x, 12.8, z, { Color = WARM, Material = Enum.Material.Neon }, nil, { Tags = { "FlickerLamp" }, CastShadow = false })
	light(lamp, WARM, 26, 1.2)
	sign(kit, m, "CATCH TALLY \u{00B7} NOTHING LEAVES UNWEIGHED", 16, 1.8, x, 12.2, z - 11.2, 0)
	return m
end

local function smokehouse(kit: any, parent: Instance)
	local m = kit:Model("Smokehouse", parent)
	local x, z = 22, 72
	kit:Box(m, "Base", 15, 1, 13, x, 0.5, z, "Concrete")
	kit:Box(m, "Body", 14, 9, 12, x, 5.5, z, "Brick")
	kit:GableRoof(m, x, 10, z, 14, 12, 3.5, 0, "Roof")
	kit:Box(m, "Door", 3.2, 6, 0.3, x, 4, z - 6.1, { Color = Color3.fromRGB(20, 16, 14), Material = Enum.Material.SmoothPlastic })
	kit:Window(m, kit:At(x + 4, 3.2, z - 6.1), 2.2, 1.4, true, Color3.fromRGB(255, 110, 40))
	kit:Pillar(m, "Chimney", 1.2, 9, x - 4, 9, z + 2, "Brick")
	local cap = kit:Pillar(m, "ChimneyCap", 1.5, 0.6, x - 4, 18, z + 2, "Soot")
	kit:Smoke(cap, 4, Color3.fromRGB(96, 92, 86), 6)
	-- racks of fish drying outside
	local rng = Random.new(kit.Seed + 17)
	for r = 0, 1 do
		local rz = z - 10 - r * 4
		for _, s in { -1, 1 } do
			kit:Pillar(m, "RackPost", 0.25, 5.5, x + s * 5, 0, rz, "Beam")
		end
		kit:Box(m, "RackBar", 10.4, 0.25, 0.25, x, 5.4, rz, "Beam")
		for k = 0, 8 do
			local fx = x - 4 + k
			kit:Part(m, "DriedFish", Vector3.new(0.3, 1.5 + rng:NextNumber(0, 0.5), 0.5), kit:At(fx, 4.4, rz, rng:NextNumber(-15, 15)), { Color = Color3.fromRGB(122, 96, 64), Material = Enum.Material.Leather })
		end
	end
	return m
end

local function netRacks(kit: any, parent: Instance)
	local m = kit:Model("NetRacks", parent)
	local z = 98
	for i = 0, 4 do
		local x = -44 + i * 14
		for _, s in { -1, 1 } do
			kit:Pillar(m, "Pole", 0.25, 7.5, x + s * 6, 0, z, "Beam")
		end
		kit:Box(m, "Bar", 12.4, 0.3, 0.3, x, 7.4, z, "Beam")
		kit:Box(m, "Net", 11.6, 5.6, 0.1, x, 4.5, z, { Color = NET, Material = Enum.Material.Fabric }, nil, { Transparency = 0.35, CastShadow = false })
		for k = 0, 4 do
			kit:Part(m, "Float", Vector3.new(0.6, 0.6, 0.6), kit:At(x - 4.8 + k * 2.4, 7.1, z - 0.2), { Color = if k % 2 == 0 then Color3.fromRGB(176, 110, 62) else kit.Accent, Material = Enum.Material.SmoothPlastic }, { Shape = "Ball" })
		end
	end
	return m
end

local function saltPans(kit: any, parent: Instance)
	local m = kit:Model("SaltPans", parent)
	local mud = { Color = Color3.fromRGB(92, 86, 76), Material = Enum.Material.Mud }
	local rng = Random.new(kit.Seed + 31)
	for i = 0, 3 do
		for j = 0, 1 do
			local x, z = -140 + i * 22, 141 + j * 17
			local w, d = 18, 14
			kit:Box(m, "Wall", w, 0.8, 0.8, x, 0.4, z - d / 2, mud)
			kit:Box(m, "Wall", w, 0.8, 0.8, x, 0.4, z + d / 2, mud)
			kit:Box(m, "Wall", 0.8, 0.8, d, x - w / 2, 0.4, z, mud)
			kit:Box(m, "Wall", 0.8, 0.8, d, x + w / 2, 0.4, z, mud)
			if rng:NextNumber() < 0.55 then
				kit:Box(m, "SaltCrust", w - 0.8, 0.2, d - 0.8, x, 0.2, z, { Color = SALT, Material = Enum.Material.Sand })
			else
				kit:Box(m, "Brine", w - 0.8, 0.2, d - 0.8, x, 0.25, z, { Color = Color3.fromRGB(118, 140, 134), Material = Enum.Material.Glass }, nil, { Transparency = 0.2 })
			end
		end
	end
	-- raked salt heaps, a walkway, barrows
	kit:Box(m, "Walkway", 88, 0.3, 2.2, -107, 0.35, 149.5, "Plank")
	for _, h in { { -150, 133, 5 }, { -60, 136, 4 }, { -62, 164, 6 }, { -150, 164, 4 } } do
		kit:Part(m, "SaltHeap", Vector3.new(h[3] * 2, h[3], h[3] * 2), kit:At(h[1], 0, h[2]), { Color = SALT, Material = Enum.Material.Sand }, { Shape = "Ball" })
	end
	for i = 0, 1 do
		kit:Box(m, "Barrow", 2.4, 1.6, 4, -96 + i * 30, 1, 149.5 + (i * 2 - 1) * 3, SEA_RUST, 20 + i * 140)
	end
	kit:Part(m, "Rake", Vector3.new(0.2, 7, 0.2), kit:At(-120, 3.2, 133.6, 0, 0, 18), "Beam")
	sign(kit, m, "SALT IS COUNTED BY THE GRAIN", 11, 1.6, -107, 3, 132.8, 0)
	kit:Box(m, "SignPost", 0.4, 3, 0.4, -112, 1.5, 133, "Beam")
	kit:Box(m, "SignPost", 0.4, 3, 0.4, -102, 1.5, 133, "Beam")
	return m
end

local function cannery(kit: any, parent: Instance, def: any)
	local m = kit:Model("Cannery", parent)
	local x, z = 122, -18
	local w, d, h = 34, 26, 18
	kit:Box(m, "Base", w + 2, 1, d + 2, x, 0.5, z, "Concrete")
	kit:Box(m, "Body", w, h, d, x, 1 + h / 2, z, "Concrete")
	kit:Box(m, "Cladding", w + 0.4, 6, d + 0.4, x, h - 2, z, SEA_RUST)
	kit:GableRoof(m, x, 1 + h, z, d, w, 5, 90, SEA_RUST)
	for i = -1, 1 do
		kit:Box(m, "Pier", 2.4, h, 2.4, x + i * 12, 1 + h / 2, z - d / 2 - 0.8, "Brick")
	end
	-- rolling door + screen on the west face (toward the square)
	local fx = x - w / 2 - 0.3
	kit:Box(m, "Door", 0.6, 9, 11, fx, 5.5, z, "Metal")
	for k = 0, 5 do
		kit:Box(m, "DoorRib", 0.8, 0.25, 11, fx - 0.1, 2 + k * 1.5, z, "Soot")
	end
	local dl = kit:Box(m, "DoorLamp", 0.6, 0.6, 2, fx - 0.5, 10.6, z, { Color = WARM, Material = Enum.Material.Neon }, nil, { Tags = { "FlickerLamp" }, CastShadow = false })
	light(dl, WARM, 18, 1)
	kit:Screen(m, "CanneryScreen", 16, 6, kit:At(fx - 0.6, 14.4, z, 90), {
		"SALTMERE CATCH QUOTA: 12,000 CRATES. LANDED: 7,480.",
		"EMPTY NETS ARE NOTED.",
		def.Motto,
		"THE TIDE TURNS. THE QUOTA DOES NOT.",
	}, "CATCH QUOTA")
	-- painted name on the south wall (toward the gate road)
	sign(kit, m, "CANNERY No.2 \u{00B7} PROPERTY OF AURELION", 26, 2.4, x, 13, z - d / 2 - 2.1, 0, Color3.fromRGB(200, 206, 190), { Color = Color3.fromRGB(46, 50, 48), Material = Enum.Material.Metal })
	-- steam stack + pipe run
	kit:Pillar(m, "Stack", 2.2, 40, x + 10, 1, z + 7, "Brick")
	for k = 1, 2 do
		kit:Pillar(m, "StackBand", 2.45, 1, x + 10, 1 + k * 13, z + 7, "Soot")
	end
	local cap = kit:Pillar(m, "StackCap", 2.6, 1.4, x + 10, 41, z + 7, "Soot")
	kit:Smoke(cap, 6, Color3.fromRGB(150, 152, 148), 10)
	kit:Part(m, "Pipe", Vector3.new(w + 6, 1.1, 1.1), kit:At(x, 8, z + d / 2 + 0.9), SEA_RUST, { Shape = "Cylinder" })
	-- pallets of tins awaiting the train
	for pi, pz in { -6, 0, 6 } do
		local px = fx - 5
		kit:Box(m, "Pallet", 3.4, 0.4, 3.4, px, 1.2, z + pz, "Plank")
		local layers = if pi == 2 then 1 else 2
		for ly = 0, layers - 1 do
			for a = -1, 1 do
				for b = -1, 1 do
					kit:Pillar(m, "Tin", 0.45, 0.9, px + a * 1.05, 1.4 + ly * 0.9, z + pz + b * 1.05, "Metal")
				end
			end
		end
	end
	return m
end

local function crane(kit: any, parent: Instance)
	local m = kit:Model("DockCrane", parent)
	local x, z = 140, QUAY_Z - 8
	local top = 24
	kit:Box(m, "Base", 7, 1, 7, x, 1.5, z, "Concrete")
	local legs = {}
	for _, c in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
		local a = Vector3.new(x + c[1] * 3, 2, z + c[2] * 3)
		local b = Vector3.new(x + c[1] * 1.6, top, z + c[2] * 1.6)
		beam(kit, m, "Leg", a, b, 0.8, SEA_RUST)
		table.insert(legs, { a, b })
	end
	for _, pair in { { 1, 2 }, { 2, 4 }, { 4, 3 }, { 3, 1 } } do
		for k = 0, 3 do
			local t1, t2 = k / 4, (k + 1) / 4
			beam(kit, m, "Lattice", legs[pair[1]][1]:Lerp(legs[pair[1]][2], t1), legs[pair[2]][1]:Lerp(legs[pair[2]][2], t2), 0.3, "Metal")
		end
	end
	kit:Box(m, "Cab", 4, 3.4, 4, x, top + 1.9, z, { Color = kit.Accent:Lerp(Color3.fromRGB(70, 70, 66), 0.45), Material = Enum.Material.Metal })
	kit:Window(m, kit:At(x, top + 2.2, z + 2.05), 3, 1.4, true, WARM)
	beam(kit, m, "Jib", Vector3.new(x, top + 3.8, z), Vector3.new(x, top + 5, z + 34), 0.9, SEA_RUST)
	beam(kit, m, "JibTie", Vector3.new(x, top + 8, z), Vector3.new(x, top + 5, z + 34), 0.2, "Metal")
	beam(kit, m, "CounterJib", Vector3.new(x, top + 3.8, z), Vector3.new(x, top + 4, z - 10), 0.9, SEA_RUST)
	kit:Pillar(m, "Mast", 0.3, 5, x, top + 3.6, z, "Metal")
	kit:Box(m, "Counterweight", 3, 3, 3, x, top + 2.6, z - 9, "Concrete")
	local hookZ = z + 30
	beam(kit, m, "Cable", Vector3.new(x, top + 4.6, hookZ), Vector3.new(x, 9, hookZ + 0.01), 0.15, { Color = Color3.fromRGB(30, 28, 26), Material = Enum.Material.Metal })
	kit:Box(m, "Load", 4, 3, 4, x, 7.4, hookZ, "Plank")
	kit:Box(m, "LoadNet", 4.4, 3.4, 4.4, x, 7.4, hookZ, { Color = NET, Material = Enum.Material.Fabric }, nil, { Transparency = 0.5 })
	return m
end

local function lighthouse(kit: any, parent: Instance)
	local m = kit:Model("Lighthouse", parent)
	local x, z = 150, 242
	local white = { Color = Color3.fromRGB(176, 176, 168), Material = Enum.Material.Concrete }
	kit:Pillar(m, "Footing", 5.6, 4, x, 0, z, "Concrete")
	kit:Pillar(m, "TowerLow", 4.4, 12, x, 4, z, white)
	kit:Pillar(m, "Band", 4.5, 2, x, 12, z, { Color = kit.Accent:Lerp(Color3.fromRGB(60, 60, 56), 0.4), Material = Enum.Material.Concrete })
	kit:Pillar(m, "TowerHigh", 3.7, 14, x, 16, z, white)
	kit:Pillar(m, "Gallery", 4.6, 0.6, x, 30, z, "Metal")
	kit:Pillar(m, "Rail", 4.5, 1.4, x, 30.6, z, "Metal", { Transparency = 0.6 })
	kit:Pillar(m, "Lantern", 2.6, 4.2, x, 30.6, z, { Color = Color3.fromRGB(200, 226, 216), Material = Enum.Material.Glass }, { Transparency = 0.45 })
	kit:Pillar(m, "Cap", 3, 0.8, x, 34.8, z, "Soot")
	kit:Part(m, "Dome", Vector3.new(4.6, 2.4, 4.6), kit:At(x, 35.8, z), "Soot", { Shape = "Ball" })
	kit:Box(m, "Door", 2.4, 4.2, 0.4, x, 6.1, z - 4.4, { Color = Color3.fromRGB(24, 22, 20), Material = Enum.Material.SmoothPlastic })
	-- the lamp turns inland: it watches the Hold, not the sea
	local lamp = kit:Box(m, "Beacon", 1.6, 1.6, 2.2, x, 32.8, z, { Color = Color3.fromRGB(236, 244, 255), Material = Enum.Material.Neon }, nil, { CastShadow = false, Tags = { "Beacon" } })
	local sl = Instance.new("SpotLight")
	sl.Face = Enum.NormalId.Front
	sl.Range = 60
	sl.Angle = 22
	sl.Brightness = 5
	sl.Color = Color3.fromRGB(220, 238, 255)
	sl.Parent = lamp
	light(lamp, Color3.fromRGB(220, 238, 255), 16, 1)
	return m
end

local function seaFence(kit: any, parent: Instance)
	local m = kit:Model("SeaGate", parent)
	-- channel markers either side of the gap
	for _, x in { 96, 136 } do
		kit:Pillar(m, "Marker", 0.9, 12, x, -4, 168, SEA_RUST)
		local top = kit:Box(m, "MarkerLight", 1.2, 1.2, 1.2, x, 8.6, 168, { Color = Color3.fromRGB(210, 70, 56), Material = Enum.Material.Neon }, nil, { CastShadow = false, Tags = { "FlickerLamp" } })
		light(top, Color3.fromRGB(220, 80, 60), 14, 1)
	end
	sign(kit, m, "BOATS IN BY THE CURFEW BELL \u{00B7} THE LAUNCH IS WATCHING", 30, 2.2, 116, 10.6, 168, 0, Color3.fromRGB(232, 236, 220), { Color = Color3.fromRGB(40, 44, 42), Material = Enum.Material.Metal })
	kit:Box(m, "SignBeam", 40, 0.6, 0.6, 116, 9.2, 168.4, SEA_RUST)
	-- buoy line along the sea fence
	for x = -44, 166, 10 do
		if x < 94 or x > 138 then
			kit:Part(m, "Buoy", Vector3.new(1.3, 1.3, 1.3), kit:At(x + 5, -0.6, 167), { Color = Color3.fromRGB(150, 90, 54), Material = Enum.Material.SmoothPlastic }, { Shape = "Ball" })
		end
	end
	return m
end

local function seaMist(kit: any, parent: Instance)
	local p = kit:Box(parent, "SeaMist", 300, 1, 200, 100, 1, 220, "Soot", nil, { Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false })
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(176, 186, 182))
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 10), NumberSequenceKeypoint.new(1, 22) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 0.86), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(14, 20)
	e.Rate = 5
	e.Speed = NumberRange.new(0.5, 1.5)
	e.RotSpeed = NumberRange.new(-6, 6)
	e.EmissionDirection = Enum.NormalId.Top
	e.LightInfluence = 1
	e.Parent = p
end

function Saltmere.Build(kit: any, def: any)
	sea(kit)
	task.wait()
	local work = kit:Folder("Workplace")
	local lamps = kit.Parent:FindFirstChild("Lamps") or kit:Folder("Lamps")
	quay(kit, work)
	local piers = kit:Model("Piers", work)
	local _, e1 = pier(kit, piers, 1, 10, 36)
	local _, e2 = pier(kit, piers, 2, 50, 44)
	local _, e3 = pier(kit, piers, 3, 84, 36)
	kit:Lamp(lamps, 12.6, e1 - 2, 90, 9)
	kit:Lamp(lamps, 52.6, e2 - 2, 90, 9)
	kit:Lamp(lamps, 86.6, e3 - 2, 90, 9)
	-- the fishing job hook at the end of the long pier (build step 7)
	local spot = kit:Box(work, "FishingStation", 10, 6, 10, 50, 3, e2 - 4, "Soot", nil, { Transparency = 1, CanCollide = false, CanQuery = false })
	spot:SetAttribute("Job", "Fishing")
	kit:Tag(spot, "Workplace")
	sign(kit, work, "SHIFT QUOTA: 40 CRATES", 6, 1.2, 50, 3.4, e2 - 0.3, 180)
	task.wait()
	local boats = kit:Folder("Boats")
	boat(kit, boats, "Trawler1", 17, 140, 0, Color3.fromRGB(74, 86, 84), { Lit = true })
	boat(kit, boats, "Trawler2", 43, 146, 0, Color3.fromRGB(92, 70, 58))
	boat(kit, boats, "Trawler3", 57, 150, 0, Color3.fromRGB(60, 66, 74), { Lit = true })
	boat(kit, boats, "Trawler4", 77, 138, 0, Color3.fromRGB(104, 98, 86))
	boat(kit, boats, "Trawler5", -20, 150, 28, Color3.fromRGB(70, 78, 70))
	boat(kit, boats, "EnforcerLaunch", 116, 150, 0, Color3.fromRGB(176, 180, 184), { Patrol = true, Lit = true })
	boat(kit, boats, "Wreck", -36, 162, -50, Color3.fromRGB(64, 58, 50), { Wreck = true, Sink = -2.2, Roll = 14, Pitch = -6 })
	task.wait()
	fishShed(kit, work)
	smokehouse(kit, work)
	netRacks(kit, work)
	task.wait()
	saltPans(kit, work)
	cannery(kit, work, def)
	crane(kit, work)
	task.wait()
	lighthouse(kit, work)
	seaFence(kit, work)
	seaMist(kit, kit.Parent:FindFirstChild("Atmosphere") or kit:Folder("Atmosphere"))
	-- lamps: east work road, the lane and the quay
	for xx = 70, 140, 35 do
		kit:Lamp(lamps, xx, 16, 0)
	end
	for zz = 40, 100, 30 do
		kit:Lamp(lamps, 63, zz, 90)
	end
	for xx = -40, 160, 40 do
		kit:Lamp(lamps, xx, QUAY_Z - 14, 180)
	end
end

return Saltmere
