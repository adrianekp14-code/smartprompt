--!strict
-- The Launch Hall: the cold concrete machine room under the arena.
-- A ring of 48 pods (one per Champion) around the Vault's foundation column. Each Champion
-- stands on a steel plate inside a glass tube; at launch the plates ride their pistons up the
-- shafts and stop flush with the arena floor, in a ring around the Vault.
--
-- Local frame: origin = centre of the hall floor (y = 0). Pods face the centre (+Z inward).
-- Build returns the pods so the Flow can move them:  pods[i] = { model, plate (Model), stand (CFrame) }

local Build = require(script.Parent.Parent.Build)
local Prefab = require(script.Parent.Parent.Prefab)
local CapitalKit = require(script.Parent.CapitalKit)

local C = CapitalKit.C

local LaunchHall = {}

LaunchHall.PODS = 48
LaunchHall.RING = 46 -- pod ring radius (matches the lift ring around the Vault above)
LaunchHall.RADIUS = 62
LaunchHall.CEILING = 24
LaunchHall.RISE = 80 -- floor of the hall to the arena floor

export type Pod = { index: number, model: Model, plate: Model, stand: CFrame }

local concrete = { Material = Enum.Material.Concrete, Color = C.bunker }
local concreteDark = { Material = Enum.Material.Concrete, Color = C.bunkerDark }
local steel = { Material = Enum.Material.Metal, Color = C.steel }
local tread = { Material = Enum.Material.DiamondPlate, Color = Color3.fromRGB(92, 94, 98) }

------------------------------------------------------------------------
-- One pod (prefab). Floor at y = 0, front (+Z) faces the column.

local function buildPod(m: Model)
	local R = LaunchHall.RISE
	-- Floor pad with a hazard ring
	Build.vcyl(m, CFrame.new(0, 0.15, 0), 0.3, 7.2, tread)
	for i = 0, 15 do
		local a = i / 16 * math.pi * 2
		Build.part(m, CFrame.Angles(0, a, 0) * CFrame.new(0, 0.33, 3.3), Vector3.new(1.25, 0.06, 0.45), {
			Color = if i % 2 == 0 then C.hazard else Color3.fromRGB(24, 24, 24),
			CastShadow = false,
			CanCollide = false,
		})
	end

	-- The plate: a sub-model the Flow lifts. The piston hangs below, hidden under the floor,
	-- and slides into view as the plate rises.
	local plate = Instance.new("Model")
	plate.Name = "Plate"
	plate.Parent = m
	local disc = Build.vcyl(plate, CFrame.new(0, 0.6, 0), 0.6, 4.4, steel)
	disc.Name = "Disc"
	Build.vcyl(plate, CFrame.new(0, 0.92, 0), 0.04, 3.4, { Material = Enum.Material.DiamondPlate, Color = Color3.fromRGB(80, 82, 86), CastShadow = false })
	-- safety-yellow edge band painted round the plate
	Build.vcyl(plate, CFrame.new(0, 0.62, 0), 0.5, 4.5, { Material = Enum.Material.SmoothPlastic, Color = C.safetyYellow, CastShadow = false })
	Build.vcyl(plate, CFrame.new(0, 0.3 - (R + 2) / 2, 0), R + 2, 1.6, { Material = Enum.Material.Metal, Color = Color3.fromRGB(150, 154, 160), Reflectance = 0.2 })
	local stand = Instance.new("Attachment")
	stand.Name = "Stand"
	stand.Position = Vector3.new(0, 0.3, 0)
	stand.Parent = disc
	plate.PrimaryPart = disc

	-- Glass tube (visual) with steel rings and ribs; invisible walls keep the Champion on the plate
	local glass = Build.vcyl(m, CFrame.new(0, 5.3, 0), 10, 5.4, {
		Material = Enum.Material.Glass,
		Color = Color3.fromRGB(190, 215, 230),
		Transparency = 0.72,
		CanCollide = false,
		CastShadow = false,
	})
	glass.Name = "Tube"
	for _, y in { 0.5, 10.3 } do
		Build.vcyl(m, CFrame.new(0, y, 0), 0.5, 5.9, steel)
	end
	for i = 0, 3 do
		local a = i / 4 * math.pi * 2 + math.pi / 4
		Build.part(m, CFrame.Angles(0, a, 0) * CFrame.new(0, 5.3, 2.75), Vector3.new(0.3, 10, 0.3), steel)
	end
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		Build.part(m, CFrame.Angles(0, a, 0) * CFrame.new(0, 5.3, 2.6), Vector3.new(2.2, 10, 0.3), {
			Transparency = 1,
			CanCollide = true,
			CastShadow = false,
			Name = "Wall",
		})
	end
	-- Light ring at the top of the tube
	-- downlight housing on a bracket above the tube
	Build.part(m, CFrame.new(0, 11.4, 0), Vector3.new(0.3, 1.2, 0.3), steel)
	Build.vcyl(m, CFrame.new(0, 11.8, 0), 0.6, 1.6, { Material = Enum.Material.Metal, Color = Color3.fromRGB(60, 62, 64) })
	local ringLight = Build.vcyl(m, CFrame.new(0, 11.48, 0), 0.06, 1.2, { Material = Enum.Material.Neon, Color = C.tubeLight, CastShadow = false, CanCollide = false })
	ringLight.Name = "TubeLight"

	-- Status lamp beside the pod (red = locked, green = launch)
	Build.part(m, CFrame.new(3.8, 2, 0.8), Vector3.new(0.5, 4, 0.5), concreteDark)
	Build.part(m, CFrame.new(3.8, 4.05, 0.8), Vector3.new(0.7, 0.1, 0.7), steel)
	local lamp = Build.ball(m, CFrame.new(3.8, 4.25, 0.8), 0.45, { Material = Enum.Material.Neon, Color = C.warn, CastShadow = false, CanCollide = false })
	lamp.Name = "PodLamp"
	Build.tag(lamp, "PodLamp")

	-- Number plate on the floor in front of the pod
	local plaque = Build.part(m, CFrame.new(0, 0.32, 4.4), Vector3.new(2.4, 0.05, 1.2), { Color = Color3.fromRGB(20, 20, 22), CanCollide = false, Name = "Number" })
	plaque:SetAttribute("Role", "Sign")
	Build.sign(plaque, Enum.NormalId.Top, "", { TextColor3 = C.cold, Font = Enum.Font.Michroma })

	-- Shaft up to the arena (from the ceiling to the surface)
	local H = LaunchHall.CEILING
	local shaftH = R - H
	for i = 0, 3 do
		local face = CFrame.Angles(0, i * math.pi / 2, 0)
		Build.part(m, face * CFrame.new(0, H + shaftH / 2, 3.4), Vector3.new(7.4, shaftH, 0.6), concreteDark)
		if i % 2 == 0 then
			for y = H + 8, R - 6, 14 do
				CapitalKit.workLight(m, face * CFrame.new(0, y, 3.1) * CFrame.Angles(math.rad(90), 0, 0), 2.2, false)
			end
		end
	end
end

------------------------------------------------------------------------
-- The hall

function LaunchHall.Build(parent: Instance, origin: CFrame): ({ Pod }, Model)
	local m = Build.model(parent, "LaunchHall")
	local at = Build.frame(origin)
	local R, Rad, H = LaunchHall.RING, LaunchHall.RADIUS, LaunchHall.CEILING

	-- Floor and radial guide lines from the column to every pod
	Build.vcyl(m, at(0, -1, 0), 2, Rad * 2 + 2, concreteDark)
	Build.vcyl(m, at(0, 0.02, 0), 0.04, 30, { Material = Enum.Material.DiamondPlate, Color = Color3.fromRGB(70, 72, 76), CastShadow = false })

	-- Central column: the Vault's foundation, lift doors, countdown screens
	Build.vcyl(m, at(0, H / 2, 0), H, 20, concrete)
	Build.vcyl(m, at(0, 0.6, 0), 1.2, 24, concreteDark)
	for _, y in { 4.5, 16 } do
		-- painted safety band: yellow with black edge lines
		Build.vcyl(m, at(0, y, 0), 1.4, 20.12, { Material = Enum.Material.SmoothPlastic, Color = C.safetyYellow, CastShadow = false })
		for _, dy in { -0.8, 0.8 } do
			Build.vcyl(m, at(0, y + dy, 0), 0.2, 20.12, { Material = Enum.Material.SmoothPlastic, Color = Color3.fromRGB(26, 26, 26), CastShadow = false })
		end
	end
	for i = 0, 7 do
		local face = at(0, 0, 0, i * 45) * CFrame.new(0, 0, 10.05)
		local screen = Build.part(m, face * CFrame.new(0, 10.5, 0.2), Vector3.new(6.4, 3.6, 0.3), {
			Color = Color3.fromRGB(8, 8, 10),
			Name = "Countdown",
			tags = { "LaunchCountdown" },
		})
		local gui, label = Build.sign(screen, Enum.NormalId.Back, "STAND STILL", { Name = "Text", TextColor3 = C.warn, Font = Enum.Font.Michroma })
		gui.LightInfluence = 0
		gui.Brightness = 1.6
		label.TextStrokeTransparency = 0.6
		Build.part(m, face * CFrame.new(0, 10.5, 0.1), Vector3.new(7, 4.2, 0.2), steel)
	end
	-- Lift doors (where the Champions are brought down) on one face
	local doorFace = at(0, 0, 0) * CFrame.new(0, 0, 10.05)
	for _, s in { -1, 1 } do
		Build.part(m, doorFace * CFrame.new(s * 1.6, 4, 0.25), Vector3.new(3.1, 8, 0.4), steel)
	end
	CapitalKit.workLight(m, doorFace * CFrame.new(0, 9.2, 0.6), 4, true)
	local doorSign = Build.part(m, doorFace * CFrame.new(0, 10.4, 0.3), Vector3.new(6, 1, 0.1), { Color = C.safetyYellow, CanCollide = false })
	Build.sign(doorSign, Enum.NormalId.Back, "LIFT · AUTHORISED ONLY", { TextColor3 = Color3.fromRGB(20, 20, 20), Font = Enum.Font.GothamBold })
	for i = 0, 3 do
		local a = i / 4 * math.pi * 2 + math.pi / 4
		local housing = at(0, H - 1.5, 0) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, 11)
		Build.part(m, housing * CFrame.new(0, 0.3, 0), Vector3.new(1.8, 0.6, 1.8), { Material = Enum.Material.Metal, Color = Color3.fromRGB(60, 62, 64) })
		local lp = Build.part(m, housing * CFrame.new(0, -0.02, 0), Vector3.new(1.4, 0.06, 1.4), {
			Material = Enum.Material.Neon,
			Color = C.tubeLight,
			CanCollide = false,
			CastShadow = false,
		})
		Build.light(lp, "SpotLight", { Face = Enum.NormalId.Bottom, Range = 30, Angle = 80, Brightness = 1.4, Color = C.cold })
	end

	-- Pods (prefab clones) and the guide lines leading to them
	local pods: { Pod } = {}
	for i = 1, LaunchHall.PODS do
		local a = (i - 1) / LaunchHall.PODS * math.pi * 2
		local pos = Vector3.new(math.sin(a) * R, 0, math.cos(a) * R)
		local cf = origin * CFrame.lookAt(pos, pos + pos.Unit) -- +Z faces the column
		local pod = Prefab.Place("LaunchPod", buildPod, m, cf, { name = ("Pod%02d"):format(i), signs = { Number = ("%02d"):format(i) } })
		local light = pod:FindFirstChild("TubeLight")
		if light and light:IsA("BasePart") and i % 2 == 0 then
			Build.light(light, "SpotLight", { Face = Enum.NormalId.Left, Range = 14, Angle = 60, Brightness = 1.2, Color = C.cold })
		end
		local plate = pod:FindFirstChild("Plate") :: Model
		local disc = plate:FindFirstChild("Disc") :: BasePart
		-- The disc is a cylinder rolled 90 degrees; undo that so `stand` is upright.
		table.insert(pods, { index = i, model = pod, plate = plate, stand = disc.CFrame * CFrame.Angles(0, 0, math.rad(-90)) * CFrame.new(0, 0.3, 0) })
		-- guide line on the floor
		local mid = pos.Unit * ((R - 4 + 12) / 2)
		CapitalKit.paint(m, origin * CFrame.lookAt(mid + Vector3.new(0, 0.03, 0), pos + Vector3.new(0, 0.03, 0)), Vector3.new(0.3, 0.05, R - 4 - 12), C.safetyYellow)
	end

	-- Ceiling: inner disc inside the shaft ring, outer ring segments beyond it
	Build.vcyl(m, at(0, H + 1, 0), 2, (R - 3.6) * 2, concreteDark)
	local segs = 48
	for i = 0, segs - 1 do
		local a = (i + 0.5) / segs * math.pi * 2
		local rMid = (R + 3.7 + Rad) / 2
		Build.part(m, at(0, H + 1, 0) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, rMid), Vector3.new(2 * math.pi * Rad / segs + 0.5, 2, Rad - R - 3.7), concreteDark)
	end

	-- Walls: ribbed concrete panels, a cold light band low and a red band high, stencilled warnings
	local wallSegs = 48
	local warnings = {
		[3] = "STAND STILL",
		[9] = "DO NOT STEP OFF YOUR PLATE",
		[15] = "LAUNCH HALL · ARENA LEVEL -1",
		[21] = "AURELION THANKS YOU",
		[27] = "STEPPING OFF EARLY = RECALL",
		[33] = "STAND STILL",
		[39] = "YOUR PEOPLE ARE WATCHING",
		[45] = "GLORY TO THE TITHE",
	}
	for i = 0, wallSegs - 1 do
		local a = (i + 0.5) / wallSegs * math.pi * 2
		local seg = at(0, 0, 0) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, Rad + 1)
		local w = 2 * math.pi * (Rad + 1) / wallSegs + 0.4
		local panel = Build.part(m, seg * CFrame.new(0, H / 2, 0), Vector3.new(w, H, 2), concrete)
		-- painted wall: green-grey above, dark wainscot below, a black kick line
		Build.part(m, seg * CFrame.new(0, 10 + (H - 10) / 2, -1.05), Vector3.new(w, H - 10, 0.1), { Material = Enum.Material.Concrete, Color = C.institutional, CastShadow = false })
		Build.part(m, seg * CFrame.new(0, 5, -1.05), Vector3.new(w, 10, 0.1), { Material = Enum.Material.Concrete, Color = Color3.fromRGB(56, 62, 58), CastShadow = false })
		Build.part(m, seg * CFrame.new(w / 2, H / 2, -1.3), Vector3.new(0.8, H, 0.6), steel)
		-- cable tray running round the hall
		Build.part(m, seg * CFrame.new(0, H - 4, -1.6), Vector3.new(w, 0.3, 1), { Material = Enum.Material.Metal, Color = Color3.fromRGB(110, 114, 118), CastShadow = false })
		Build.part(m, seg * CFrame.new(0, H - 3.7, -1.6), Vector3.new(w, 0.35, 0.8), { Material = Enum.Material.Rubber, Color = Color3.fromRGB(30, 30, 30), CastShadow = false })
		if i % 3 == 0 then
			CapitalKit.workLight(m, seg * CFrame.new(0, H - 6.5, -1.5) * CFrame.Angles(math.rad(90), 0, 0) * CFrame.Angles(math.rad(180), 0, 0), 4, i % 6 == 0)
		end
		local text = warnings[i]
		if text then
			local sign = Build.part(m, seg * CFrame.new(0, 12, -1.1), Vector3.new(w - 1, 2.4, 0.1), { Color = Color3.fromRGB(30, 30, 32), CanCollide = false })
			-- the panel's -Z face looks into the hall
			Build.sign(sign, Enum.NormalId.Front, text, { TextColor3 = C.hazard, Font = Enum.Font.Michroma })
		end
		panel.Name = "Wall"
	end

	return pods, m
end

return LaunchHall
