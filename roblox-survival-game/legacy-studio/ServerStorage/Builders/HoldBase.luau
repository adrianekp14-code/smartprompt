--!strict
-- HoldBase: the layout every Hold shares. Each Hold's own module adds its
-- workplace and backdrop on top (see Builders.Holds.<HoldId>).
--
-- Local layout (studs; -Z faces Aurelion, Hold is ~320 x 320):
--   z -165  rail line + station platform (front edge)
--   z -150..-60  main road + Hold gate arch
--   z  -60..30   the Square (Calling crowd), Pact Stone, bell tower
--   z   25..48   Calling stage + broadcast screen
--   x < -55      bunkhouse rows + the Pit
--   x >  55      ration depot + the Hold's workplace (signature module)

local HoldBase = {}

local SQUARE = { X = 0, Z = -15, W = 104, D = 90 }

local function terrainGround(kit: any, material: Enum.Material)
	local t = workspace.Terrain
	-- Smooth terrain renders its surface ~2 studs above a block's top, so a
	-- block topped at y = -2 gives a ground surface flush with y = 0.
	local c = kit:At(0, 0, 0).Position
	t:FillBlock(CFrame.new(math.floor(c.X / 4 + 0.5) * 4, -12, math.floor(c.Z / 4 + 0.5) * 4), Vector3.new(464, 20, 464), material)
	-- material-only patches (shape untouched) so the ground isn't one flat colour
	local rng = Random.new(kit.Seed)
	for _ = 1, 30 do
		local p = kit:At(rng:NextNumber(-200, 200), 0, rng:NextNumber(-200, 200)).Position
		local sx, sz = rng:NextNumber(8, 22), rng:NextNumber(8, 22)
		local region = Region3.new(p - Vector3.new(sx, 4, sz), p + Vector3.new(sx, 0, sz)):ExpandToGrid(4)
		t:ReplaceMaterial(region, 4, material, if rng:NextNumber() < 0.6 then Enum.Material.Ground else Enum.Material.Pavement)
	end
end

local function road(kit: any, parent: Instance, x1: number, z1: number, x2: number, z2: number, width: number)
	local dx, dz = x2 - x1, z2 - z1
	local len = math.sqrt(dx * dx + dz * dz)
	local yaw = math.deg(math.atan2(dx, dz))
	kit:Part(parent, "Road", Vector3.new(width, 0.4, len + width * 0.5), kit:At((x1 + x2) / 2, 0.1, (z1 + z2) / 2, yaw), "Cobble")
	-- worn edges
	for side = -1, 1, 2 do
		kit:Part(parent, "Kerb", Vector3.new(0.8, 0.6, len + width * 0.5), kit:At((x1 + x2) / 2, 0.2, (z1 + z2) / 2, yaw) * CFrame.new(side * (width / 2 + 0.4), 0, 0), "Concrete")
	end
end

-- A worker bunkhouse. (x,z) center, w along local X (long side), d along Z.
function HoldBase.Bunkhouse(kit: any, parent: Instance, id: number, x: number, z: number, yaw: number, lightsOn: number)
	local m = kit:Model("Bunkhouse" .. id, parent)
	m:SetAttribute("BunkId", id)
	m:SetAttribute("Tier", 1) -- upgradeable later (jobs & economy step)
	local w, d, h = 26, 14, 10
	local base = kit:At(x, 0, z, yaw)
	local function box(name: string, sx: number, sy: number, sz: number, lx: number, ly: number, lz: number, style: any, props: any?)
		return kit:Part(m, name, Vector3.new(sx, sy, sz), base * CFrame.new(lx, ly, lz), style, props)
	end
	-- foundation + floor
	box("Foundation", w + 1, 1.2, d + 1, 0, 0.6, 0, "Concrete")
	-- walls (front wall faces -Z with a door gap)
	box("WallBack", w, h, 1, 0, 1.2 + h / 2, d / 2 - 0.5, "Brick")
	box("WallL", 1, h, d, -w / 2 + 0.5, 1.2 + h / 2, 0, "Brick")
	box("WallR", 1, h, d, w / 2 - 0.5, 1.2 + h / 2, 0, "Brick")
	local doorW = 4.5
	box("WallFrontL", (w - doorW) / 2, h, 1, -(w + doorW) / 4, 1.2 + h / 2, -d / 2 + 0.5, "Brick")
	box("WallFrontR", (w - doorW) / 2, h, 1, (w + doorW) / 4, 1.2 + h / 2, -d / 2 + 0.5, "Brick")
	box("Lintel", doorW, h - 7.5, 1, 0, 1.2 + 7.5 + (h - 7.5) / 2, -d / 2 + 0.5, "Brick")
	box("Door", doorW - 0.6, 7.3, 0.4, 0, 1.2 + 3.65, -d / 2 + 0.2, { Color = kit.Accent:Lerp(Color3.fromRGB(40, 36, 32), 0.55), Material = Enum.Material.WoodPlanks })
	-- trim band (soot line)
	box("Trim", w + 0.4, 0.6, d + 0.4, 0, 1.2 + h - 0.3, 0, "Soot")
	-- windows, some lit
	local glow = kit.Palette.LampGlow
	local n = 0
	for _, wx in { -9, -5, 5, 9 } do
		n += 1
		local lit = n <= lightsOn
		kit:Window(m, base * CFrame.new(wx, 6.8, -d / 2 - 0.05), 2.4, 3, lit, glow)
		kit:Part(m, "Sill", Vector3.new(3, 0.4, 0.8), base * CFrame.new(wx, 5.1, -d / 2 - 0.2), "Concrete")
	end
	for _, wx in { -8, 0, 8 } do
		kit:Window(m, base * CFrame.new(wx, 6.8, d / 2 + 0.05), 2.4, 3, false, glow)
	end
	-- roof + chimney
	kit:GableRoof(m, x, 1.2 + h, z, d, w, 4.5, yaw + 90, "Roof")
	local chim = box("Chimney", 2.4, 7, 2.4, w / 2 - 4, 1.2 + h + 4, 2, "Brick")
	local cap = box("ChimneyCap", 2.8, 0.5, 2.8, w / 2 - 4, 1.2 + h + 7.6, 2, "Soot")
	if lightsOn > 0 then
		kit:Smoke(cap, 1.2, nil, 3)
	end
	-- interior light glow through lit windows
	if lightsOn > 0 then
		local l = Instance.new("PointLight")
		l.Color = glow
		l.Range = 14
		l.Brightness = 0.9
		l.Parent = chim
	end
	-- step + lean-to junk
	box("Step", 6, 0.6, 2, 0, 0.3, -d / 2 - 1.2, "Concrete")
	box("Crate", 2.4, 2.4, 2.4, -w / 2 + 2, 2.4, -d / 2 - 2, "Plank")
	box("Barrel", 2, 2.6, 2, w / 2 - 2, 2.5, -d / 2 - 1.8, "Rust")
	return m
end

local function callingStage(kit: any, parent: Instance, def: any)
	local m = kit:Model("CallingStage", parent)
	local sz = 36 -- stage center z
	-- platform
	kit:Box(m, "Platform", 46, 5, 20, 0, 2.5, sz, "Concrete")
	kit:Box(m, "PlatformEdge", 46.6, 0.6, 20.6, 0, 5.1, sz, "Soot")
	kit:Box(m, "Apron", 46, 0.4, 0.6, 0, 4.6, sz - 10.2, { Color = Color3.fromRGB(196, 255, 72), Material = Enum.Material.Neon }) -- capital lime strip
	for i = 0, 4 do
		kit:Box(m, "Step", 14, 1, 2, 0, 0.5 + i, sz - 10 - (4 - i) * 2 - 1, "Concrete")
	end
	-- podium for the Herald hologram
	kit:Box(m, "Podium", 4, 4, 3, 0, 7, sz - 5, "Metal")
	kit:Box(m, "PodiumTop", 4.6, 0.4, 3.4, 0, 9.2, sz - 5, { Color = Color3.fromRGB(255, 92, 196), Material = Enum.Material.Neon })
	-- hologram projector disc (the Herald appears here in build step 3)
	local disc = kit:Pillar(m, "HeraldProjector", 3.2, 0.5, 12, 5, sz - 2, { Color = Color3.fromRGB(120, 255, 230), Material = Enum.Material.Neon })
	kit:Tag(disc, "HeraldSpot")
	local beam = kit:Pillar(m, "HoloBeam", 2.8, 10, 12, 5.5, sz - 2, { Color = Color3.fromRGB(120, 255, 230), Material = Enum.Material.ForceField }, { Transparency = 0.2, CanCollide = false, CastShadow = false })
	beam.Name = "HoloBeam"
	-- the Draw Drum: a slowly rotating cage of name tiles
	local drumStand = kit:Box(m, "DrumLegL", 0.8, 8, 0.8, -16, 9, sz - 2, "Metal")
	kit:Box(m, "DrumLegR", 0.8, 8, 0.8, -8, 9, sz - 2, "Metal")
	local drum = kit:Part(m, "DrawDrum", Vector3.new(7, 7, 7), kit:At(-12, 12, sz - 2, 0, 0, 0), { Color = Color3.fromRGB(230, 200, 90), Material = Enum.Material.Glass }, { Shape = "Cylinder", Transparency = 0.45, Tags = { "DrawDrum" } })
	kit:Part(m, "DrumAxle", Vector3.new(8, 0.6, 0.6), drum.CFrame, "Metal", { Shape = "Cylinder" })
	for _, s in { -1, 1 } do
		kit:Part(m, "DrumRim", Vector3.new(0.6, 7.6, 7.6), drum.CFrame * CFrame.new(s * 3.5, 0, 0), { Color = Color3.fromRGB(212, 176, 70), Material = Enum.Material.Foil }, { Shape = "Cylinder" })
	end
	_ = drumStand
	-- broadcast screen behind the stage (the Viewing + the Calling)
	for _, s in { -1, 1 } do
		kit:Box(m, "ScreenPylon", 2, 30, 2, s * 21, 15, sz + 9, "Metal")
	end
	kit:Screen(m, "BroadcastScreen", 38, 18, kit:At(0, 21, sz + 9.2), {
		def.Motto,
		"THE CALLING IS AN HONOR.",
		"WATCH. CHEER. SPONSOR.",
		"THE TITHE KEEPS THE PEACE.",
		"QUOTAS MET ARE RATIONS EARNED.",
		"CURFEW AT DUSK. ENFORCERS PROTECT YOU.",
	}, ("HOLD %s \u{00B7} %s"):format(def.Numeral, def.Id:upper()))
	-- capital banners: garish colours that don't belong in the Hold
	for _, s in { -1, 1 } do
		local x = s * 27
		kit:Pillar(m, "BannerPole", 0.5, 26, x, 0, sz - 6, "Metal")
		kit:Box(m, "Banner", 6, 14, 0.2, x + s * 3.4, 17, sz - 6, { Color = if s < 0 then Color3.fromRGB(226, 70, 170) else Color3.fromRGB(176, 230, 60), Material = Enum.Material.Fabric })
		kit:Box(m, "BannerTrim", 6.2, 1, 0.25, x + s * 3.4, 10.4, sz - 6, { Color = Color3.fromRGB(220, 190, 90), Material = Enum.Material.Foil })
		kit:Box(m, "BannerBar", 7, 0.4, 0.4, x + s * 3.4, 24.2, sz - 6, "Metal")
		local spot = kit:Box(m, "Floodlight", 2, 1.4, 2, x, 26.5, sz - 6, "Soot")
		local sl = Instance.new("SpotLight")
		sl.Face = Enum.NormalId.Front
		sl.Range = 40
		sl.Angle = 50
		sl.Brightness = 2
		sl.Color = Color3.fromRGB(255, 236, 210)
		sl.Parent = spot
		spot.CFrame = CFrame.lookAt(spot.Position, kit:At(0, 6, sz - 6).Position)
	end
	-- Calling marker for scripts (crowd focus point)
	local focus = kit:Box(m, "CallingFocus", 1, 1, 1, 0, 6, sz - 5, "Soot", nil, { Transparency = 1, CanCollide = false, CanQuery = false })
	kit:Tag(focus, "CallingFocus")
	return m
end

local function bellTower(kit: any, parent: Instance, x: number, z: number)
	local m = kit:Model("BellTower", parent)
	kit:Box(m, "Base", 12, 2, 12, x, 1, z, "Concrete")
	kit:Box(m, "Shaft", 9, 34, 9, x, 19, z, "Brick")
	for i = 1, 3 do
		kit:Box(m, "Band", 9.6, 0.8, 9.6, x, 2 + i * 10, z, "Soot")
	end
	-- open belfry: 4 corner posts
	for _, c in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
		kit:Box(m, "BelfryPost", 1.6, 9, 1.6, x + c[1] * 3.7, 40.5, z + c[2] * 3.7, "Brick")
	end
	kit:Box(m, "BelfryDeck", 10, 1, 10, x, 45.5, z, "Soot")
	-- pyramid cap from four wedges + a spike
	for k = 0, 3 do
		kit:Part(m, "Spire", Vector3.new(10, 5, 5), kit:At(x, 48.5, z, k * 90) * CFrame.new(0, 0, -2.5), "Roof", { Shape = "Wedge" })
	end
	kit:Box(m, "Spike", 0.4, 6, 0.4, x, 54, z, "Metal")
	local bell = kit:Part(m, "Bell", Vector3.new(4, 4.5, 4), kit:At(x, 42, z), { Color = Color3.fromRGB(120, 96, 58), Material = Enum.Material.CorrodedMetal }, { Shape = "Ball", Tags = { "CallingBell" } })
	_ = bell
	return m
end

local function pactStone(kit: any, parent: Instance, x: number, z: number, accent: Color3)
	local m = kit:Model("PactStone", parent)
	kit:Box(m, "Plinth", 7, 1, 7, x, 0.5, z, "Cobble")
	kit:Part(m, "Stone", Vector3.new(3.2, 8, 2.2), kit:At(x, 5, z, 18, 0, 4), "Rock")
	-- two hands carved into the stone, glowing seam
	local seam = kit:Part(m, "Seam", Vector3.new(0.3, 6, 2.3), kit:At(x, 5, z, 18, 0, 4), { Color = accent:Lerp(Color3.new(1, 1, 1), 0.3), Material = Enum.Material.Neon }, { CanCollide = false })
	local pl = Instance.new("PointLight")
	pl.Color = accent
	pl.Range = 10
	pl.Brightness = 1
	pl.Parent = seam
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "PactPrompt"
	prompt.ActionText = "Form a Pact"
	prompt.ObjectText = "Pact Stone"
	prompt.MaxActivationDistance = 10
	prompt.HoldDuration = 1
	prompt.Enabled = false -- turned on when Pacts ship (build step 3)
	prompt.Parent = m:FindFirstChild("Stone")
	kit:Tag(m, "PactStone")
	return m
end

local function sparringPit(kit: any, parent: Instance, x: number, z: number)
	local m = kit:Model("ThePit", parent)
	local r = 14
	-- sunken floor via terrain carve + sand floor part
	workspace.Terrain:FillBlock(kit:At(x, -2, z), Vector3.new(r * 2 + 4, 4, r * 2 + 4), Enum.Material.Air)
	kit:Pillar(m, "Floor", r + 2, 1, x, -4, z, { Color = Color3.fromRGB(110, 98, 82), Material = Enum.Material.Sand })
	-- ring wall of sleepers
	local seg = 20
	for i = 0, seg - 1 do
		if i == 5 then
			continue -- gap for the ramp
		end
		local a = i / seg * 360
		local cf = kit:At(x, 0, z, a) * CFrame.new(0, -1, r + 0.8)
		kit:Part(m, "Wall", Vector3.new(4.8, 4.5, 1.2), cf, "Beam")
		if i % 4 == 0 then
			kit:Part(m, "Post", Vector3.new(0.6, 5, 0.6), cf * CFrame.new(0, 3.5, 0), "Metal")
		end
	end
	-- rope (thin cylinders between posts)
	for i = 0, seg - 1, 4 do
		local a1, a2 = math.rad(i / seg * 360), math.rad((i + 4) / seg * 360)
		local p1 = kit:At(x + math.sin(a1) * (r + 0.8), 4.5, z + math.cos(a1) * (r + 0.8)).Position
		local p2 = kit:At(x + math.sin(a2) * (r + 0.8), 4.5, z + math.cos(a2) * (r + 0.8)).Position
		local mid = (p1 + p2) / 2
		kit:Part(m, "Rope", Vector3.new(0.25, 0.25, (p2 - p1).Magnitude), CFrame.lookAt(mid, p2), { Color = Color3.fromRGB(150, 128, 92), Material = Enum.Material.Fabric }, { CanCollide = false })
	end
	-- ramp in
	kit:Part(m, "Ramp", Vector3.new(5, 4.5, 8), kit:At(x + r + 3, -2.2, z, 90), "Plank", { Shape = "Wedge" })
	local sign = kit:Box(m, "Sign", 6, 2, 0.4, x, 6, z - r - 3, "Plank")
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Front
	sg.PixelsPerStud = 30
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.GothamBlack
	t.TextScaled = true
	t.Text = "THE PIT"
	t.TextColor3 = Color3.fromRGB(230, 220, 200)
	t.Parent = sg
	sg.Parent = sign
	kit:Pillar(m, "SignPost", 0.3, 5, x, 0, z - r - 3.3, "Beam")
	kit:Tag(m, "SparringPit")
	return m
end

local function rationDepot(kit: any, parent: Instance, x: number, z: number)
	local m = kit:Model("RationDepot", parent)
	kit:Box(m, "Floor", 18, 1, 14, x, 0.5, z, "Concrete")
	kit:Box(m, "Back", 18, 10, 1, x, 6, z + 6.5, "Metal")
	kit:Box(m, "SideL", 1, 10, 14, x - 8.5, 6, z, "Metal")
	kit:Box(m, "SideR", 1, 10, 14, x + 8.5, 6, z, "Metal")
	kit:Box(m, "Counter", 16, 3.5, 2, x, 2.75, z - 4, "Plank")
	kit:Box(m, "Shutter", 16, 4, 0.4, x, 9, z - 6.6, "Rust")
	kit:Box(m, "Roof", 20, 0.8, 16, x, 11.4, z, "Rust", 0, nil)
	for i = 1, 5 do
		kit:Box(m, "Sack", 2.4, 1.6, 1.6, x - 6 + i * 2.2, 5.3, z - 4, "Cloth")
	end
	-- queue rails (the rationing queue, snaking out into the square)
	for row = 0, 2 do
		local rz = z - 10 - row * 4
		for i = 0, 3 do
			kit:Pillar(m, "QueuePost", 0.25, 3.4, x - 7 + i * 4.6, 0.4, rz, "Metal")
		end
		kit:Box(m, "QueueRail", 14, 0.3, 0.3, x - 0.1, 3.4, rz, "Metal")
	end
	local sign = kit:Box(m, "Sign", 14, 2.4, 0.4, x, 13.2, z - 7.5, "Soot")
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Front
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 30
	sg.LightInfluence = 0.3
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.RobotoMono
	t.TextScaled = true
	t.Text = "RATIONS \u{00B7} BY STANDING ONLY"
	t.TextColor3 = Color3.fromRGB(230, 210, 160)
	t.Parent = sg
	sg.Parent = sign
	kit:Tag(m, "RationDepot")
	return m
end

local function station(kit: any, parent: Instance, def: any)
	local m = kit:Model("Station", parent)
	local z = -158
	-- through-rails along local X (the Realm rail network will connect here)
	for _, rz in { z - 13, z - 7.5 } do
		kit:Box(m, "Rail", 460, 0.5, 0.4, 0, 0.75, rz - 1.6, "Metal")
		kit:Box(m, "Rail", 460, 0.5, 0.4, 0, 0.75, rz + 1.6, "Metal")
	end
	for i = -45, 45 do
		kit:Box(m, "Sleeper", 1.2, 0.4, 11.5, i * 5, 0.3, z - 10.25, "Beam")
	end
	kit:Box(m, "Ballast", 460, 0.3, 13, 0, 0.12, z - 10.25, { Color = Color3.fromRGB(70, 66, 62), Material = Enum.Material.Pebble })
	-- platform
	kit:Box(m, "Platform", 90, 2.4, 10, 0, 1.2, z + 2, "Concrete")
	kit:Box(m, "PlatformEdge", 90, 0.2, 0.8, 0, 2.5, z - 2.6, { Color = Color3.fromRGB(190, 160, 60), Material = Enum.Material.SmoothPlastic })
	-- canopy
	for i = -3, 3 do
		kit:Box(m, "CanopyPost", 0.8, 11, 0.8, i * 12, 7.9, z + 4.5, "Metal")
	end
	kit:Box(m, "Canopy", 88, 0.6, 9, 0, 13.6, z + 2.5, "Rust", nil)
	-- station sign
	local sign = kit:Box(m, "StationSign", 26, 3.6, 0.6, 0, 16.4, z + 4.5, "Soot")
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Front
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 24
	sg.LightInfluence = 0.2
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.GothamBlack
	t.TextScaled = true
	t.Text = ("%s  \u{00B7}  HOLD %s"):format(def.Id:upper(), def.Numeral)
	t.TextColor3 = def.Accent:Lerp(Color3.new(1, 1, 1), 0.35)
	t.Parent = sg
	sg.Parent = sign
	local back = sg:Clone()
	back.Face = Enum.NormalId.Back
	back.Parent = sign
	kit:Screen(m, "StationScreen", 12, 6, kit:At(30, 8, z + 6.2), {
		"TRAVEL BETWEEN HOLDS REQUIRES A PERMIT.",
		"CHAMPIONS DEPART FROM THIS PLATFORM.",
		"REPORT SMUGGLERS. EARN MARKS.",
	})
	local arrive = kit:Box(m, "TrainStop", 4, 1, 4, 0, 3, z + 2, "Soot", nil, { Transparency = 1, CanCollide = false, CanQuery = false })
	kit:Tag(arrive, "TrainStop")
	for i = -1, 1, 2 do
		kit:Lamp(m, i * 40, z + 5.5, 0, 11)
	end
	return m
end

local function gateArch(kit: any, parent: Instance, def: any, z: number)
	local m = kit:Model("HoldGate", parent)
	for _, s in { -1, 1 } do
		kit:Box(m, "GatePillar", 4, 20, 4, s * 11, 10, z, "Brick")
		kit:Box(m, "PillarCap", 5, 1, 5, s * 11, 20.5, z, "Soot")
		-- Hold accent banner hanging from each pillar
		kit:Box(m, "HoldBanner", 3, 9, 0.2, s * 11, 13, z - 2.15, { Color = def.Accent, Material = Enum.Material.Fabric })
	end
	local beam = kit:Box(m, "GateBeam", 26, 3, 2, 0, 19, z, "Metal")
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Front
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 24
	sg.LightInfluence = 0.4
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.GothamBlack
	t.TextScaled = true
	t.Text = def.Id:upper()
	t.TextColor3 = Color3.fromRGB(214, 204, 186)
	t.Parent = sg
	sg.Parent = beam
	-- Enforcer checkpoint booth
	kit:Box(m, "Booth", 6, 8, 6, 19, 4, z + 4, "Concrete")
	kit:Box(m, "BoothRoof", 7, 0.6, 7, 19, 8.3, z + 4, "Metal")
	kit:Window(m, kit:At(19, 5.5, z + 0.95), 4, 2.4, true, Color3.fromRGB(170, 230, 255))
	kit:Box(m, "BarrierArm", 9, 0.5, 0.5, 4.5, 3.2, z - 6, { Color = Color3.fromRGB(200, 60, 50), Material = Enum.Material.SmoothPlastic }, nil, { CanCollide = false })
	kit:Box(m, "BarrierPost", 1, 3.4, 1, 9.5, 1.7, z - 6, "Metal")
	local cp = kit:Box(m, "Checkpoint", 22, 10, 4, 0, 5, z, "Soot", nil, { Transparency = 1, CanCollide = false, CanQuery = false })
	kit:Tag(cp, "EnforcerCheckpoint")
	return m
end

local function watchtower(kit: any, parent: Instance, x: number, z: number)
	local m = kit:Model("EnforcerTower", parent)
	for _, c in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
		kit:Box(m, "Leg", 1, 26, 1, x + c[1] * 3, 13, z + c[2] * 3, "Metal")
	end
	for _, bz in { -3, 3 } do
		kit:Box(m, "Brace", 7, 0.6, 0.6, x, 10, z + bz, "Metal")
		kit:Box(m, "Brace", 7, 0.6, 0.6, x, 20, z + bz, "Metal")
	end
	kit:Box(m, "Cabin", 9, 6, 9, x, 29, z, "Concrete")
	kit:Box(m, "CabinRoof", 10.5, 0.8, 10.5, x, 32.4, z, "Metal")
	for _, yaw in { 0, 90, 180, 270 } do
		kit:Window(m, kit:At(x, 29.5, z, yaw) * CFrame.new(0, 0, -4.55), 6, 2, true, Color3.fromRGB(170, 230, 255))
	end
	local lamp = kit:Box(m, "Searchlight", 2, 2, 3, x, 33.8, z, "Soot")
	lamp.CFrame = CFrame.lookAt(lamp.Position, kit:At(0, 0, -15).Position)
	local sl = Instance.new("SpotLight")
	sl.Face = Enum.NormalId.Front
	sl.Range = 60
	sl.Angle = 25
	sl.Brightness = 3
	sl.Color = Color3.fromRGB(220, 240, 255)
	sl.Parent = lamp
	kit:Tag(lamp, "Searchlight")
	-- capital emblem: a lime ring
	kit:Part(m, "Emblem", Vector3.new(0.3, 3, 3), kit:At(x, 29, z - 4.7, 90), { Color = Color3.fromRGB(176, 230, 60), Material = Enum.Material.Neon }, { Shape = "Cylinder" })
	return m
end

local function victorPlinth(kit: any, parent: Instance, def: any)
	local m = kit:Model("VictorPlinth", parent)
	kit:Box(m, "Base", 8, 1.2, 8, -34, 0.6, 16, "Concrete")
	kit:Box(m, "Plinth", 5, 6, 5, -34, 4.2, 16, "Concrete")
	local plate = kit:Box(m, "Plaque", 4, 1.6, 0.2, -34, 4.4, 13.4, "Metal")
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Front
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 40
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.RobotoMono
	t.TextScaled = true
	t.TextWrapped = true
	t.Text = ("RESERVED FOR %s'S NEXT VICTOR"):format(def.Id:upper())
	t.TextColor3 = Color3.fromRGB(210, 196, 160)
	t.Parent = sg
	sg.Parent = plate
	kit:Tag(m, "VictorStatueSpot")
	return m
end

local function perimeter(kit: any, parent: Instance)
	local m = kit:Model("Perimeter", parent)
	local half = 168
	local step = 12
	local function fenceLine(x1: number, z1: number, x2: number, z2: number)
		local dx, dz = x2 - x1, z2 - z1
		local len = math.sqrt(dx * dx + dz * dz)
		local n = math.max(1, math.floor(len / step))
		local yaw = math.deg(math.atan2(dx, dz))
		for i = 0, n do
			local t = i / n
			local px, pz = x1 + dx * t, z1 + dz * t
			kit:Box(m, "FencePost", 0.8, 12, 0.8, px, 6, pz, "Metal")
			kit:Box(m, "Barb", 0.4, 0.4, 3, px, 12.3, pz, "Rust", yaw + 90)
		end
		-- mesh panels (transparent chain-link look)
		kit:Part(m, "FenceMesh", Vector3.new(0.2, 10, len), kit:At((x1 + x2) / 2, 6, (z1 + z2) / 2, yaw), { Color = Color3.fromRGB(90, 92, 94), Material = Enum.Material.DiamondPlate }, { Transparency = 0.72, CastShadow = false })
		kit:Part(m, "FenceTopWire", Vector3.new(0.2, 0.2, len), kit:At((x1 + x2) / 2, 11.5, (z1 + z2) / 2, yaw), "Rust")
	end
	-- sides and back (front is open to the station, with the gate)
	fenceLine(-half, -140, -half, half)
	fenceLine(half, -140, half, half)
	-- back fence leaves gaps where a Hold's workplace needs one (e.g. a mine)
	local gaps = kit.BackFenceGaps or {}
	local xs = { -half }
	for _, g in gaps do
		table.insert(xs, g[1])
		table.insert(xs, g[2])
	end
	table.insert(xs, half)
	for i = 1, #xs - 1, 2 do
		fenceLine(xs[i], half, xs[i + 1], half)
	end
	fenceLine(-half, -140, -14, -140)
	fenceLine(14, -140, half, -140)
	return m
end

-- Spawn points ring in the front half of the square.
local function spawnPoints(kit: any, parent: Instance)
	local f = kit:Folder("SpawnPoints", parent)
	for i = 0, 9 do
		local x = -30 + (i % 5) * 15
		local z = -48 + math.floor(i / 5) * 12
		kit:Box(f, "Spawn" .. i, 4, 1, 4, x, 0.6, z, "Cobble", 0, { Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false })
	end
	return f
end

local function ashfall(kit: any, parent: Instance)
	local p = kit:Box(parent, "Ashfall", 340, 1, 340, 0, 70, 0, "Soot", nil, { Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false })
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(120, 114, 108))
	e.Size = NumberSequence.new(0.18)
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.3), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(14, 18)
	e.Rate = 60
	e.Speed = NumberRange.new(4, 6)
	e.EmissionDirection = Enum.NormalId.Bottom
	e.Acceleration = Vector3.new(1.5, 0, 0.8)
	e.LightInfluence = 1
	e.Parent = p
end

-- Build the shared structure. Returns the Hold model.
function HoldBase.Build(kit: any, def: any, theme: any): Model
	local hold = kit.Parent :: Model
	terrainGround(kit, theme.TerrainGround)
	task.wait()

	local civic = kit:Folder("Civic")
	-- the Square
	kit:Box(civic, "Square", SQUARE.W, 1, SQUARE.D, SQUARE.X, 0, SQUARE.Z, "Cobble")
	kit:Box(civic, "SquareBorder", SQUARE.W + 3, 0.8, SQUARE.D + 3, SQUARE.X, -0.05, SQUARE.Z, "Concrete")
	-- worn drain gutters across the square
	for i = -1, 1 do
		kit:Box(civic, "Gutter", 1.2, 0.2, SQUARE.D - 4, SQUARE.X + i * 30, 0.42, SQUARE.Z, "Soot")
	end
	callingStage(kit, civic, def)
	bellTower(kit, civic, -45, -52)
	pactStone(kit, civic, 40, -44, def.Accent)
	rationDepot(kit, civic, 72, -36)
	sparringPit(kit, civic, -74, -38)
	victorPlinth(kit, civic, def)
	task.wait()

	-- roads
	local roads = kit:Folder("Roads")
	road(kit, roads, 0, -152, 0, -60, 14)
	road(kit, roads, -52, -10, -150, -10, 8)
	road(kit, roads, 52, 10, 150, 10, 8)
	road(kit, roads, -112, -130, -112, 130, 6)
	gateArch(kit, civic, def, -138)
	task.wait()

	-- lamps around the square and along the main road
	local lamps = kit:Folder("Lamps")
	for _, p in { { -54, -58 }, { 54, -58 }, { -54, 28 }, { 54, 28 }, { -54, -15 }, { 54, -15 } } do
		kit:Lamp(lamps, p[1], p[2], if p[1] < 0 then -90 else 90)
	end
	for z = -125, -75, 25 do
		kit:Lamp(lamps, -9, z, -90)
		kit:Lamp(lamps, 9, z, 90)
	end
	for x = -140, -70, 35 do
		kit:Lamp(lamps, x, -16, 180)
	end
	task.wait()

	-- bunkhouses: two columns west of the square
	local bunks = kit:Folder("Bunkhouses")
	local id = 0
	local rng = Random.new(kit.Seed + 7)
	for _, bx in { -140, -84 } do
		for _, bz in { -118, -72, 22, 64, 106 } do
			id += 1
			-- face the side road (doors toward x = -112)
			local yaw = if bx < -112 then -90 else 90
			HoldBase.Bunkhouse(kit, bunks, id, bx, bz, yaw, rng:NextInteger(0, 3))
		end
		task.wait()
	end

	station(kit, kit:Folder("Rail"), def)
	perimeter(kit, kit:Folder("Fence"))
	local towers = kit:Folder("Towers")
	watchtower(kit, towers, -160, -132)
	watchtower(kit, towers, 160, -132)
	watchtower(kit, towers, -160, 160)
	spawnPoints(kit, hold)
	ashfall(kit, kit:Folder("Atmosphere"))
	task.wait()
	return hold
end

return HoldBase
