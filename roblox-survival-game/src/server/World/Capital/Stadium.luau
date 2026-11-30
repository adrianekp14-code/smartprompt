--!strict
-- The Send-off Stadium: Aurelion's show before the Tithe.
-- Champions ride Hold floats round the parade track, past a roaring crowd of rich Aurelians,
-- then each takes a bow alone in the spotlight on the centre stage.
--
-- Local frame: origin = centre of the field, ground y = 0. The Champions' Gate is at -X.
-- Stadium.Build returns an info table the Flow uses (track path, stage, gate, screens).

local Build = require(script.Parent.Parent.Build)
local Prefab = require(script.Parent.Parent.Prefab)
local Library = require(script.Parent.Parent.Library)
local CapitalKit = require(script.Parent.CapitalKit)

local C = CapitalKit.C

local Stadium = {}

-- Track centre line (parade path) and other ellipses (semi-axes a along X, b along Z)
Stadium.TRACK_A, Stadium.TRACK_B, Stadium.TRACK_W = 62, 38, 9
Stadium.WALL_A, Stadium.WALL_B = 70, 46
Stadium.STAND_A, Stadium.STAND_B = 74, 50
Stadium.ROWS, Stadium.ROW_DEPTH, Stadium.ROW_RISE, Stadium.FIRST_ROW = 11, 3.4, 1.9, 6
Stadium.SEGMENTS = 60

export type Info = {
	model: Model,
	origin: CFrame,
	path: (t: number) -> CFrame, -- t in radians around the track; +Z of the CFrame faces along travel
	gateT: number,
	stage: CFrame, -- top centre of the stage, facing the VIP box (+Z)
	screens: { BasePart },
}

-- Seating: deep red upholstered benches (opera-house red, Berlin-style stone bowl), with the
-- rows nearest the stage in emerald for the patrons. Alternate rows a shade darker.
local function seatColor(_t: number, row: number): Color3
	local c = if row < 2 then C.emerald else C.velvet
	return if row % 2 == 0 then c else c:Lerp(Color3.new(0, 0, 0), 0.18)
end

-- Is angle t inside a reserved zone (gate, screens, VIP box, aisles)?
local function zone(t: number): string?
	local d = function(target: number): number
		local x = math.abs((t - target + math.pi) % (math.pi * 2) - math.pi)
		return x
	end
	if d(math.pi) < 0.16 then
		return "gate"
	elseif d(0) < 0.14 then
		return "screen"
	elseif d(math.pi / 2) < 0.2 then
		return "vip"
	end
	return nil
end

------------------------------------------------------------------------
-- Low-detail crowd figure for the back rows (seated, ~5 parts)

-- The capital's crowd still dresses loud, but in jewel tones and pastels, not neon.
local HAIRS = { Color3.fromRGB(214, 150, 176), Color3.fromRGB(236, 226, 206), Color3.fromRGB(150, 186, 196), C.brass, Color3.fromRGB(124, 96, 150), Color3.fromRGB(30, 30, 36), Color3.fromRGB(90, 56, 36) }
local SKINS = { Color3.fromRGB(206, 176, 232), Color3.fromRGB(176, 230, 206), Color3.fromRGB(232, 204, 130), Color3.fromRGB(250, 184, 206), Color3.fromRGB(240, 214, 190), Color3.fromRGB(150, 108, 80) }
local CLOTHES = { C.velvet, C.emerald, C.ivory, C.lacquer, Color3.fromRGB(184, 140, 160), Color3.fromRGB(70, 60, 110), Color3.fromRGB(196, 160, 96), Color3.fromRGB(40, 70, 96) }

local function buildFigure(v: number): Prefab.Builder
	return function(m: Model)
		local rng = Random.new(v * 31 + 5)
		local cloth = CLOTHES[rng:NextInteger(1, #CLOTHES)]
		local skin = SKINS[rng:NextInteger(1, #SKINS)]
		Build.part(m, CFrame.new(0, 0.6, 0.6), Vector3.new(1.9, 1.2, 2.2), { Material = Enum.Material.Fabric, Color = cloth:Lerp(Color3.new(0, 0, 0), 0.3), CanCollide = false })
		Build.part(m, CFrame.new(0, 2.2, 0), Vector3.new(2, 2, 1), { Material = Enum.Material.Fabric, Color = cloth, CanCollide = false })
		Build.part(m, CFrame.new(0, 3.85, 0), Vector3.new(1.2, 1.2, 1.2), { Color = skin, CanCollide = false })
		local hair = Build.part(m, CFrame.new(0, 5 + rng:NextNumber(0, 0.6), -0.1), Vector3.new(1.3, 1.6 + rng:NextNumber(0, 1.6), 1.3), { Color = HAIRS[rng:NextInteger(1, #HAIRS)], CanCollide = false, CastShadow = false })
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = hair
		if rng:NextNumber() < 0.6 then -- one or two arms up
			for _, x in (if rng:NextNumber() < 0.5 then { 1.3 } else { -1.3, 1.3 }) :: { number } do
				Build.strut(m, Vector3.new(x, 3, 0), Vector3.new(x * 1.3, 5.4, 0.2), 0.6, { Material = Enum.Material.Fabric, Color = cloth, CanCollide = false, CastShadow = false })
			end
		end
		Build.tag(m, "Cheer")
	end
end

------------------------------------------------------------------------
-- Parade float (one per Hold). Front faces +Z; Spot1..4 attachments for Champions on the deck.

local function buildFloat(m: Model)
	local L, W = 14, 7
	CapitalKit.lacquer(m, CFrame.new(0, 1.2, 0), Vector3.new(W, 2.4, L))
	-- pleated velvet skirt in the Hold's colour, hiding the wheels
	local skirt = Build.part(m, CFrame.new(0, 0.55, 0), Vector3.new(W + 0.3, 1.1, L + 0.3), { Material = Enum.Material.Fabric, Color = C.velvet })
	skirt:SetAttribute("Role", "Accent")
	CapitalKit.gold(m, CFrame.new(0, 2.5, 0), Vector3.new(W + 0.4, 0.2, L + 0.4))
	Build.part(m, CFrame.new(0, 2.55, 0), Vector3.new(W - 0.6, 0.1, L - 0.6), { Material = Enum.Material.Marble, Color = C.ivory })
	-- gold railings
	for _, s in { -1, 1 } do
		CapitalKit.gold(m, CFrame.new(s * (W / 2 - 0.2), 4.1, 0), Vector3.new(0.2, 0.2, L - 0.4))
		for z = -L / 2 + 0.6, L / 2 - 0.6, 2.2 do
			CapitalKit.gold(m, CFrame.new(s * (W / 2 - 0.2), 3.3, z), Vector3.new(0.15, 1.6, 0.15))
		end
	end
	-- prow: a giant chrome bulb with the capital sun
	-- prow: a carved travertine plinth carrying the capital sun in brass
	CapitalKit.travertine(m, CFrame.new(0, 2.6, L / 2 + 0.9), Vector3.new(4, 3.2, 1.8))
	local sun = Build.cyl(m, CFrame.new(0, 3.2, L / 2 + 1.9) * CFrame.Angles(0, math.rad(90), 0), 0.2, 2.6, { Material = Enum.Material.Metal, Color = C.brass })
	sun.CastShadow = false
	-- Hold banner on a pole at the back
	CapitalKit.gold(m, CFrame.new(0, 7, -L / 2 + 0.6), Vector3.new(0.3, 9, 0.3))
	local banner = Build.part(m, CFrame.new(0, 9, -L / 2 + 0.6), Vector3.new(5.4, 2.6, 0.12), { Material = Enum.Material.Fabric, Color = C.velvet, Name = "HoldName" })
	banner:SetAttribute("Role", "Accent")
	local sign = Build.part(m, CFrame.new(0, 9, -L / 2 + 0.7), Vector3.new(5.2, 2.4, 0.02), { Transparency = 1, CanCollide = false, Name = "HoldLabel" })
	sign:SetAttribute("Role", "Sign")
	Build.sign(sign, Enum.NormalId.Back, "", { TextColor3 = C.ivory, Font = Enum.Font.Michroma })
	-- wheels hidden under the skirt and spots for the Champions
	for i = 1, 4 do
		local a = Instance.new("Attachment")
		a.Name = "Spot" .. i
		a.Position = Vector3.new(if i % 2 == 0 then 1.6 else -1.6, 1.45, if i <= 2 then 2.4 else -2.2)
		a.Parent = m:FindFirstChildWhichIsA("BasePart") :: BasePart
	end
	Build.tag(m, "Float")
end

function Stadium.Float(parent: Instance, cf: CFrame, accent: Color3, holdName: string): Model
	return Prefab.Place("ParadeFloat", buildFloat, parent, cf, { accent = accent, signs = { HoldLabel = holdName }, name = "Float" })
end

------------------------------------------------------------------------

function Stadium.Build(parent: Instance, origin: CFrame): Info
	local m = Build.model(parent, "SendoffStadium")
	local at = Build.frame(origin)
	local TA, TB, TW = Stadium.TRACK_A, Stadium.TRACK_B, Stadium.TRACK_W

	-- Ground: glossy black plaza under everything
	CapitalKit.ovalDisc(m, at(0, -0.5, 0), 330, 1, 260, { Material = Enum.Material.SmoothPlastic, Color = Color3.fromRGB(26, 22, 30), Reflectance = 0.06 })

	-- Field: "too perfect" striped turf and the capital's sun logo
	for i = 0, 6 do
		local k = 1 - i * 0.13
		CapitalKit.ovalDisc(m, at(0, 0.05 + i * 0.02, 0), (TA - TW / 2) * 2 * k, 0.1, (TB - TW / 2) * 2 * k, {
			Material = Enum.Material.Grass,
			Color = if i % 2 == 0 then Color3.fromRGB(70, 150, 60) else Color3.fromRGB(84, 168, 70),
			CastShadow = false,
		})
	end
	-- Track: brick-red athletics surface with painted white lane lines and a stone kerb
	local trackProps = { Material = Enum.Material.Fabric, Color = Color3.fromRGB(150, 64, 50) }
	CapitalKit.ring(m, TA, TB, 72, TW, 0.4, 0.3, trackProps, origin)
	for _, off in { -TW / 2 + 0.3, 0, TW / 2 - 0.3 } do
		CapitalKit.ring(m, TA + off, TB + off, 72, 0.2, 0.05, 0.33, { Material = Enum.Material.SmoothPlastic, Color = C.courtLine, CastShadow = false, CanCollide = false }, origin)
	end
	CapitalKit.ring(m, TA - TW / 2 - 0.4, TB - TW / 2 - 0.4, 72, 0.8, 0.6, 0.6, { Material = Enum.Material.Limestone, Color = C.travertine }, origin)

	-- Centre stage: black lacquer dais, gold rim, ivory marble top, a floating double halo
	local stageTop = 3
	CapitalKit.ovalDisc(m, at(0, stageTop / 2, 0), 26, stageTop, 18, { Material = Enum.Material.SmoothPlastic, Color = C.lacquer, Reflectance = 0.1 })
	CapitalKit.ovalDisc(m, at(0, stageTop + 0.1, 0), 26.6, 0.2, 18.6, { Material = Enum.Material.Metal, Color = C.brass })
	CapitalKit.ovalDisc(m, at(0, stageTop + 0.2, 0), 24, 0.1, 16, { Material = Enum.Material.Marble, Color = C.ivory })
	-- brass compass-rose inlay where each Champion stands
	local spotMark = CapitalKit.ovalDisc(m, at(0, stageTop + 0.27, 0), 4, 0.04, 4, { Material = Enum.Material.Metal, Color = C.brass, Reflectance = 0.15, CanCollide = false })
	for k = 0, 3 do
		Build.part(m, at(0, stageTop + 0.28, 0) * CFrame.Angles(0, k * math.pi / 4, 0), Vector3.new(0.18, 0.04, 6.4), { Material = Enum.Material.Metal, Color = C.brass, CanCollide = false, CastShadow = false })
	end
	spotMark.Name = "SpotMark"
	for i = 0, 3 do -- steps on four sides
		local a = i * math.pi / 2
		local p = Vector3.new(math.sin(a) * 12.4, 0, math.cos(a) * 8.6)
		for k = 1, 2 do
			Build.part(m, origin * CFrame.lookAt(p * (1 + k * 0.08) + Vector3.new(0, k * 0.5 - 0.25, 0), Vector3.new(0, k * 0.5 - 0.25, 0)), Vector3.new(6, stageTop - k, 1.6), { Material = Enum.Material.SmoothPlastic, Color = C.lacquer })
		end
	end
	-- Four bronze torchères round the dais: fluted shaft, brass bowl, open flame (the only fire light)
	for k = 0, 3 do
		local a = math.pi / 4 + k * math.pi / 2
		local base = at(math.sin(a) * 15, 0, math.cos(a) * 10.5)
		CapitalKit.travertine(m, base * CFrame.new(0, 0.6, 0), Vector3.new(2.4, 1.2, 2.4))
		Build.vcyl(m, base * CFrame.new(0, 5.2, 0), 8, 0.8, { Material = Enum.Material.Metal, Color = Color3.fromRGB(96, 72, 44) })
		local bowl = Build.vcyl(m, base * CFrame.new(0, 9.6, 0), 0.9, 2.6, { Material = Enum.Material.Metal, Color = C.brass, Reflectance = 0.12 })
		Build.vcyl(m, base * CFrame.new(0, 9.0, 0), 0.4, 1.6, { Material = Enum.Material.Metal, Color = C.brass })
		local fire = Instance.new("Fire")
		fire.Size = 5
		fire.Heat = 9
		fire.Color = Color3.fromRGB(255, 170, 70)
		fire.SecondaryColor = Color3.fromRGB(255, 90, 30)
		fire.Parent = bowl
		Build.light(bowl, "PointLight", { Range = 18, Brightness = 1.2, Color = Color3.fromRGB(255, 180, 110) })
	end

	-- Floodlight masts at the four corners of the field: steel column, a bank of lamps aimed at the stage
	local steelGrey = { Material = Enum.Material.Metal, Color = Color3.fromRGB(96, 100, 104) }
	for _, c in { { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 } } do
		local base = at(c[1] * 46, 0, c[2] * 28)
		CapitalKit.travertine(m, base * CFrame.new(0, 1, 0), Vector3.new(3.2, 2, 3.2), true)
		Build.part(m, base * CFrame.new(0, 15, 0), Vector3.new(1.2, 26, 1.2), steelGrey)
		local headPos = (base * CFrame.new(0, 28.5, 0)).Position
		local aim = CFrame.lookAt(headPos, at(0, stageTop + 4, 0).Position)
		Build.part(m, aim * CFrame.new(0, 0, 0.5), Vector3.new(6.4, 4.4, 0.4), steelGrey)
		for gx = -1, 1 do
			for gy = 0, 1 do
				local lamp = aim * CFrame.new(gx * 2, gy * 2 - 1, -0.2)
				Build.part(m, lamp, Vector3.new(1.8, 1.8, 0.8), { Material = Enum.Material.Metal, Color = Color3.fromRGB(44, 46, 48) })
				local lens = Build.part(m, lamp * CFrame.new(0, 0, -0.42), Vector3.new(1.4, 1.4, 0.05), { Material = Enum.Material.Neon, Color = Color3.fromRGB(255, 246, 228), CastShadow = false, CanCollide = false })
				if gx == 0 and gy == 0 then
					Build.light(lens, "SpotLight", { Face = Enum.NormalId.Front, Range = 70, Angle = 24, Brightness = 3, Color = Color3.fromRGB(255, 240, 214), Shadows = true })
				end
			end
		end
	end

	-- Field wall: a travertine parapet with a brass handrail and carved, gilded slogans
	local slogans = { "GLORY TO THE TITHE", "AURELION PROVIDES", "WHO WILL RISE?", "THE HOLDS GIVE, THE CAPITAL THANKS", "PLACE YOUR PREDICTIONS" }
	local wallCfs = CapitalKit.ring(m, Stadium.WALL_A, Stadium.WALL_B, Stadium.SEGMENTS, 1.4, 5, 5, { Material = Enum.Material.Limestone, Color = C.travertine }, origin)
	CapitalKit.ring(m, Stadium.WALL_A, Stadium.WALL_B, Stadium.SEGMENTS, 1.8, 0.4, 5.4, { Material = Enum.Material.Limestone, Color = C.travertineDark }, origin)
	for i, cf in wallCfs do
		local t = (i - 0.5) / Stadium.SEGMENTS * math.pi * 2
		if zone(t) ~= "gate" then
			CapitalKit.brass(m, cf * CFrame.new(0, 2.99, 0), Vector3.new(7.4, 0.18, 0.18))
			if i % 6 == 3 then
				local panel = Build.part(m, cf * CFrame.new(0, 0.2, 0.71), Vector3.new(7, 2.4, 0.02), { Transparency = 1, CanCollide = false })
				Build.sign(panel, Enum.NormalId.Back, slogans[(i // 6) % #slogans + 1], { TextColor3 = C.brass, Font = Enum.Font.Bodoni })
			end
		end
	end

	-- Stands: stepped rows, seats in a gradient around the bowl, aisles with gold rails
	local SA, SB = Stadium.STAND_A, Stadium.STAND_B
	local D, RISE = Stadium.ROW_DEPTH, Stadium.ROW_RISE
	local seats: { { cf: CFrame, row: number } } = {}
	local n = Stadium.SEGMENTS
	for r = 0, Stadium.ROWS - 1 do
		local top = Stadium.FIRST_ROW + r * RISE
		local ra, rb = SA + r * D + D / 2, SB + r * D + D / 2
		for i = 0, n - 1 do
			local t0 = i / n * math.pi * 2
			local t1 = (i + 1) / n * math.pi * 2
			local tm = (t0 + t1) / 2
			local zn = zone(tm)
			local p0 = CapitalKit.ellipse(ra, rb, t0)
			local p1 = CapitalKit.ellipse(ra, rb, t1)
			local mid = (p0 + p1) / 2
			local len = (p1 - p0).Magnitude + 0.25
			local outward = Vector3.new(mid.X / (ra * ra), 0, mid.Z / (rb * rb)).Unit
			local cf = origin * CFrame.lookAt(mid, mid + outward) -- +Z faces the field
			if zn == "gate" and r < 4 then
				continue -- the tunnel cuts through the lower rows
			end
			Build.part(m, cf * CFrame.new(0, top / 2, 0), Vector3.new(len, top, D), { Material = Enum.Material.Limestone, Color = if r % 2 == 0 then C.travertine else C.travertineDark })
			local aisle = i % 10 == 0
			if aisle then
				CapitalKit.brass(m, cf * CFrame.new(len / 2 - 0.3, top + 1.4, 0), Vector3.new(0.15, 0.15, D))
				continue
			end
			if zn == nil or (zn == "vip" and r > 7) or (zn == "screen" and r < 7) then
				local col = seatColor(tm, r)
				-- bench (seat surface 1.6 above the tread) and backrest at the back of the row
				Build.part(m, cf * CFrame.new(0, top + 0.8, -D / 2 + 0.9), Vector3.new(len, 1.6, 1.2), { Material = Enum.Material.Fabric, Color = col })
				Build.part(m, cf * CFrame.new(0, top + 2.2, -D / 2 + 0.25), Vector3.new(len, 1.6, 0.3), { Material = Enum.Material.Fabric, Color = col:Lerp(Color3.new(0, 0, 0), 0.15) })
				-- seat positions along this segment
				local count = math.max(1, math.floor(len / 3.2))
				for k = 0, count - 1 do
					local x = -len / 2 + (k + 0.5) * len / count
					table.insert(seats, { cf = cf * CFrame.new(x, top + 1.6, -D / 2 + 0.9), row = r })
				end
			end
		end
	end

	-- Back wall: a travertine arcade (EUR-style stacked round arches) under a plain cornice,
	-- with marble statues standing on the parapet above every third bay.
	local topRow = Stadium.FIRST_ROW + (Stadium.ROWS - 1) * RISE
	local outerA, outerB = SA + Stadium.ROWS * D, SB + Stadium.ROWS * D
	local wallH = topRow + 10
	local backCfs = CapitalKit.ring(m, outerA + 0.8, outerB + 0.8, n, 1.6, wallH, wallH, { Material = Enum.Material.Limestone, Color = C.travertine }, origin)
	CapitalKit.ring(m, outerA + 0.8, outerB + 0.8, n, 2.6, 1.2, wallH + 1.2, { Material = Enum.Material.Limestone, Color = C.travertineDark }, origin)
	local statue = Library.Variants("Citizen", { pose = "standing" })
	for i, cf in backCfs do
		-- two tiers of arched openings on the inner face: dark recess, round head
		local len = 2 * math.pi * math.sqrt((outerA * outerA + outerB * outerB) / 2) / n
		local bw = math.min(len * 0.55, 5)
		local recess = { Material = Enum.Material.Limestone, Color = Color3.fromRGB(70, 64, 56), CastShadow = false }
		local archY = topRow + 3.5 - wallH / 2 -- relative to the segment centre
		Build.part(m, cf * CFrame.new(0, archY, 0.82), Vector3.new(bw, 5, 0.1), recess)
		Build.cyl(m, cf * CFrame.new(0, archY + 2.5, 0.82) * CFrame.Angles(0, math.rad(90), 0), 0.1, bw, recess)
		-- outer face: stacked tiers of arches the full height of the wall, with a string course per tier
		local outerW = math.min(len * 0.6, 6)
		local tierH = 11
		for base = 1, wallH - tierH + 1, tierH do
			local y0 = base - wallH / 2
			Build.part(m, cf * CFrame.new(0, y0 + 3.6, -0.82), Vector3.new(outerW, 7.2, 0.1), recess)
			Build.cyl(m, cf * CFrame.new(0, y0 + 7.2, -0.82) * CFrame.Angles(0, math.rad(90), 0), 0.1, outerW, recess)
			Build.part(m, cf * CFrame.new(0, y0 + tierH - 0.6, -0.9), Vector3.new(len + 0.1, 0.6, 0.2), { Material = Enum.Material.Limestone, Color = C.travertineDark, CastShadow = false })
		end
		if i % 3 == 0 then
			local base = cf * CFrame.new(0, wallH / 2 + 1.2, 0) -- on the cornice, facing the field
			CapitalKit.travertine(m, base * CFrame.new(0, 0.6, 0), Vector3.new(2.4, 1.2, 2.4), true)
			local fig = Library.Place("Citizen", statue[(i // 3) % #statue + 1], m, base * CFrame.new(0, 1.2, 0), { name = "Statue" })
			for _, d in fig:GetDescendants() do
				if d:IsA("BasePart") then
					d.Material = Enum.Material.Marble
					d.Color = Color3.fromRGB(232, 228, 218)
				elseif d:IsA("Decal") or d:IsA("SurfaceGui") or d:IsA("Light") or d:IsA("ParticleEmitter") then
					d:Destroy()
				end
			end
			fig:SetAttribute("Statue", true)
			game:GetService("CollectionService"):RemoveTag(fig, "Cheer") -- statues don't cheer
		end
		if i % 5 == 0 then
			local cannon = Build.part(m, cf * CFrame.new(0, wallH / 2 - 1, 1.6), Vector3.new(1, 1, 1), { Transparency = 1, CanCollide = false, Name = "Confetti" })
			local e = Instance.new("ParticleEmitter")
			e.Texture = Build.Textures.Spark
			e.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, C.brass), ColorSequenceKeypoint.new(0.5, C.ivory), ColorSequenceKeypoint.new(1, C.velvet) })
			e.Size = NumberSequence.new(0.6)
			e.Lifetime = NumberRange.new(4, 6)
			e.Speed = NumberRange.new(30, 45)
			e.SpreadAngle = Vector2.new(20, 20)
			e.Acceleration = Vector3.new(0, -12, 0)
			e.Rate = 60
			e.RotSpeed = NumberRange.new(-200, 200)
			e.LightEmission = 0.1
			e.EmissionDirection = Enum.NormalId.Top
			e.Enabled = false
			e.Parent = cannon
			Build.tag(cannon, "Confetti")
		end
	end

	-- Giant screens on pylons at both ends (one over the gate, one opposite)
	local screens: { BasePart } = {}
	for _, s in { 1, -1 } do
		local x = s * (outerA + 4)
		local base = origin * CFrame.lookAt(Vector3.new(x, 0, 0), Vector3.new(x + s, 0, 0))
		for _, px in { -14, 14 } do
			CapitalKit.travertine(m, base * CFrame.new(px, (topRow + 30) / 2, 0), Vector3.new(3, topRow + 30, 3))
		end
		local screen = Build.part(m, base * CFrame.new(0, topRow + 22, 1), Vector3.new(36, 20, 1), { Color = Color3.fromRGB(8, 8, 12), Name = "StadiumScreen", tags = { "StadiumScreen" } })
		local gui, label = Build.sign(screen, Enum.NormalId.Back, "THE TITHE", { Name = "Text", TextColor3 = C.ivory, Font = Enum.Font.Bodoni })
		gui.LightInfluence = 0
		gui.Brightness = 1.8
		gui.MaxDistance = 1000
		label.TextStrokeColor3 = C.brass
		label.TextStrokeTransparency = 0.6
		for _, e in { { 0, 10.4, 37.4, 0.8 }, { 0, -10.4, 37.4, 0.8 } } do
			CapitalKit.brass(m, base * CFrame.new(e[1], topRow + 22 + e[2], 1.2), Vector3.new(e[3], e[4], 1.2))
		end
		for _, ex in { -18.4, 18.4 } do
			CapitalKit.brass(m, base * CFrame.new(ex, topRow + 22, 1.2), Vector3.new(0.8, 21.6, 1.2))
		end
		CapitalKit.travertine(m, base * CFrame.new(0, topRow + 33.6, 0), Vector3.new(34, 2, 3.4), true)
		local sunDisc = Build.cyl(m, base * CFrame.new(0, topRow + 37, 0) * CFrame.Angles(0, math.rad(90), 0), 0.4, 5, { Material = Enum.Material.Metal, Color = C.brass, Reflectance = 0.12 })
		sunDisc.CastShadow = false
		table.insert(screens, screen)
	end

	-- Champions' Gate: a travertine triumphal arch through the lower stands at -X, a carved inscription
	-- above and a pair of brass lanterns either side.
	local gate = origin * CFrame.lookAt(Vector3.new(-SA - 6, 0, 0), Vector3.new(-SA - 7, 0, 0)) -- +Z toward the field
	for _, sx in { -1, 1 } do
		CapitalKit.travertine(m, gate * CFrame.new(sx * 7.5, 7, 0), Vector3.new(3, 14, 18))
		-- engaged pilaster and lantern on the field face
		CapitalKit.travertine(m, gate * CFrame.new(sx * 7.5, 7, 9.15), Vector3.new(2.2, 14, 0.3), true)
		CapitalKit.sconce(m, gate * CFrame.new(sx * 7.5, 8, 9.3), true)
	end
	CapitalKit.travertine(m, gate * CFrame.new(0, 15.5, 0), Vector3.new(18, 3, 18))
	CapitalKit.travertine(m, gate * CFrame.new(0, 17.4, 0.4), Vector3.new(19, 0.8, 18.8), true)
	-- round arch: voussoir blocks on a semicircle (inner radius 6, springing at y 8) fill the corners
	for k = 0, 8 do
		local a = k / 8 * math.pi
		local c = Vector3.new(math.cos(a) * 7.5, 8 + math.sin(a) * 7.5, 0)
		Build.part(m, gate * CFrame.new(c) * CFrame.Angles(0, 0, a), Vector3.new(3, 2.9, 17.8), { Material = Enum.Material.Limestone, Color = C.travertine })
	end
	CapitalKit.travertine(m, gate * CFrame.new(0, 14.4, 9.05), Vector3.new(2, 3, 0.1), true) -- keystone
	local gateSign = Build.part(m, gate * CFrame.new(0, 15.6, 9.02), Vector3.new(16, 2, 0.02), { Transparency = 1, CanCollide = false })
	Build.sign(gateSign, Enum.NormalId.Back, "CHAMPIONS", { TextColor3 = C.brass, Font = Enum.Font.Bodoni })

	-- VIP box on the +Z side: a glass pavilion of standing citizens, topiary and gold
	local vipT = math.pi / 2
	local vp = CapitalKit.ellipse(SA + 5 * D, SB + 5 * D, vipT)
	local vip = origin * CFrame.lookAt(vp, vp + Vector3.new(0, 0, 1)) -- +Z faces the field (-Z world)
	local floorY = Stadium.FIRST_ROW + 5 * RISE + 2
	CapitalKit.lacquer(m, vip * CFrame.new(0, floorY - 1, 0), Vector3.new(32, 2, 12))
	Build.part(m, vip * CFrame.new(0, floorY + 0.05, 0), Vector3.new(31, 0.1, 11), { Material = Enum.Material.Marble, Color = C.blackMarble })
	Build.part(m, vip * CFrame.new(0, floorY + 4.5, 5.9), Vector3.new(32, 8, 0.3), { Material = Enum.Material.Glass, Color = Color3.fromRGB(220, 226, 222), Transparency = 0.6, CastShadow = false })
	CapitalKit.brass(m, vip * CFrame.new(0, floorY + 8.6, 6), Vector3.new(32.4, 0.6, 0.6))
	for x = -15.8, 15.8, 7.9 do
		CapitalKit.brass(m, vip * CFrame.new(x, floorY + 4.3, 6), Vector3.new(0.5, 8.6, 0.5))
	end
	-- flat travertine canopy with a brass fascia; three opal pendants inside
	CapitalKit.travertine(m, vip * CFrame.new(0, floorY + 9.6, 0), Vector3.new(34, 1.4, 14))
	CapitalKit.brass(m, vip * CFrame.new(0, floorY + 9.6, 7.05), Vector3.new(34, 0.5, 0.1))
	Build.part(m, vip * CFrame.new(0, floorY + 8.86, 0), Vector3.new(32, 0.1, 12), { Material = Enum.Material.Wood, Color = Color3.fromRGB(92, 58, 36), CastShadow = false })
	for x = -10, 10, 10 do
		CapitalKit.pendant(m, vip * CFrame.new(x, floorY + 8.8, 0), 1.2, 1.8, x == 0)
	end
	local standing = Library.Variants("Citizen", { pose = "standing" })
	local topiary = Library.Variants("Bush", { type = "topiary" })
	local potted = Library.Variants("Plant", { type = "potted" })
	local rng = Random.new(77)
	for k = 0, 6 do
		local x = -13 + k * 4.3
		Library.Place("Citizen", standing[rng:NextInteger(1, #standing)], m, vip * CFrame.new(x, floorY + 0.1, 3) * CFrame.Angles(0, rng:NextNumber(-0.3, 0.3), 0))
	end
	for _, x in { -15, 15 } do
		Library.Place("Bush", topiary[rng:NextInteger(1, #topiary)], m, vip * CFrame.new(x, floorY + 0.1, -3.5))
	end
	for _, x in { -6, 6 } do
		Library.Place("Plant", potted[rng:NextInteger(1, #potted)], m, vip * CFrame.new(x, floorY + 0.1, -4))
	end

	-- The crowd: full citizens in the front rows, light figures behind
	local seated = Library.Variants("Citizen", { pose = "seated" })
	local crowd = Build.model(m, "Crowd")
	for _, seat in seats do
		if rng:NextNumber() < (if seat.row < 2 then 0.92 else 0.8) then
			local cf = seat.cf * CFrame.Angles(0, rng:NextNumber(-0.15, 0.15), 0)
			if seat.row < 2 then
				Library.Place("Citizen", seated[rng:NextInteger(1, #seated)], crowd, cf)
			else
				local v = rng:NextInteger(1, 12)
				Prefab.Place("CrowdFigure" .. v, buildFigure(v), crowd, cf, { name = "Figure" })
			end
		end
	end

	local info: Info = {
		model = m,
		origin = origin,
		path = function(t: number): CFrame
			local p, yaw = CapitalKit.ellipse(TA, TB, t)
			return origin * CFrame.new(p + Vector3.new(0, 0.5, 0)) * CFrame.Angles(0, yaw + math.pi, 0)
		end,
		gateT = math.pi,
		stage = at(0, stageTop + 0.25, 0),
		screens = screens,
	}
	return info
end

return Stadium
