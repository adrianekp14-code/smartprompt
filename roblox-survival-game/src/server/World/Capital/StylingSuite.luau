--!strict
-- The Styling Suite: a glossy capital dressing hall where each alliance chooses its Tithe outfit.
-- Twelve vanity booths (one per alliance) line the mirrored walls; the twelve outfits stand on
-- mannequins along a velvet runway that ends at a black-marble reveal arch. Art Deco salon:
-- emerald silk wall panels, brass ribs, black marble, crystal chandeliers, warm light only.
--
-- Local frame: origin = centre of the floor (y = 0). The runway runs along Z; the arch is at -Z.

local Build = require(script.Parent.Parent.Build)
local Prefab = require(script.Parent.Parent.Prefab)
local Library = require(script.Parent.Parent.Library)
local CapitalKit = require(script.Parent.CapitalKit)
local OutfitGear = require(script.Parent.OutfitGear)
local Outfits = require(game:GetService("ReplicatedStorage").Shared.Outfits)

local C = CapitalKit.C

local StylingSuite = {}

StylingSuite.W, StylingSuite.D, StylingSuite.H = 124, 84, 26

export type Info = {
	model: Model,
	spawn: CFrame,
	booths: { CFrame }, -- where an alliance stands, facing its mirror
	arch: CFrame, -- top of the runway at the arch, facing down the runway
}

local marble = { Material = Enum.Material.Marble, Color = Color3.fromRGB(236, 228, 232) }
local silk = { Material = Enum.Material.Fabric, Color = C.emerald }
local blackMarble = { Material = Enum.Material.Marble, Color = C.blackMarble, Reflectance = 0.06 }
local walnut = { Material = Enum.Material.Wood, Color = Color3.fromRGB(78, 50, 32) }

------------------------------------------------------------------------
-- Vanity booth (prefab). Front (+Z) faces the room; mirror at the back.

local function buildBooth(m: Model)
	-- back panel, mirror with a frame of bulbs
	Build.part(m, CFrame.new(0, 6, -2.2), Vector3.new(9, 12, 0.6), walnut)
	CapitalKit.brass(m, CFrame.new(0, 12.1, -2.2), Vector3.new(9.2, 0.2, 0.7))
	Build.part(m, CFrame.new(0, 6.6, -1.8), Vector3.new(6, 7, 0.1), { Material = Enum.Material.Glass, Color = Color3.fromRGB(220, 226, 236), Reflectance = 0.55, CastShadow = false })
	for i = 0, 13 do
		local t = i / 14
		local x, y
		if t < 0.25 then
			x, y = -3.3 + t * 4 * 6.6, 10.4
		elseif t < 0.5 then
			x, y = 3.3, 10.4 - (t - 0.25) * 4 * 7.6
		elseif t < 0.75 then
			x, y = 3.3 - (t - 0.5) * 4 * 6.6, 2.8
		else
			x, y = -3.3, 2.8 + (t - 0.75) * 4 * 7.6
		end
		-- frosted round vanity bulbs: glass globe over a small warm filament
		Build.ball(m, CFrame.new(x, y, -1.7), 0.5, { Material = Enum.Material.Glass, Color = Color3.fromRGB(252, 244, 230), Transparency = 0.1, CanCollide = false, CastShadow = false })
		Build.ball(m, CFrame.new(x, y, -1.7), 0.2, { Material = Enum.Material.Neon, Color = C.warmLight, CanCollide = false, CastShadow = false })
	end
	local glow = Build.part(m, CFrame.new(0, 6.6, -1), Vector3.new(0.2, 0.2, 0.2), { Transparency = 1, CanCollide = false })
	Build.light(glow, "PointLight", { Range = 12, Brightness = 1.2, Color = Color3.fromRGB(255, 230, 210) })
	-- vanity table with bottles and a stool
	Build.part(m, CFrame.new(0, 2.6, -0.8), Vector3.new(7, 0.3, 2.2), { Material = Enum.Material.Marble, Color = Color3.fromRGB(240, 236, 230) })
	for _, x in { -3.2, 3.2 } do
		CapitalKit.gold(m, CFrame.new(x, 1.25, -0.8), Vector3.new(0.25, 2.5, 0.25))
	end
	local bottleColors = { Color3.fromRGB(196, 130, 60), Color3.fromRGB(220, 170, 180), Color3.fromRGB(90, 90, 96), Color3.fromRGB(236, 236, 230), Color3.fromRGB(120, 60, 50) } -- amber, rose, smoke, clear, cognac
	for i, c in bottleColors do
		local x = -2.6 + i * 0.9
		Build.vcyl(m, CFrame.new(x, 3.1 + (i % 2) * 0.15, -1.2), 0.7 + (i % 2) * 0.3, 0.4, { Material = Enum.Material.Glass, Color = c, Transparency = 0.25 })
	end
	Build.vcyl(m, CFrame.new(0, 1.4, 1.6), 0.3, 2, { Material = Enum.Material.Fabric, Color = C.velvet })
	CapitalKit.brass(m, CFrame.new(0, 0.7, 1.6), Vector3.new(0.3, 1.4, 0.3))
	-- clothing rail beside the booth with hanging garments
	CapitalKit.brass(m, CFrame.new(5.6, 4.5, -0.2), Vector3.new(0.2, 9, 0.2))
	CapitalKit.brass(m, CFrame.new(5.6, 8.6, 1.4), Vector3.new(0.2, 0.2, 3.4))
	local rng = Random.new(9)
	for k = 0, 4 do
		local c = Outfits.List[rng:NextInteger(1, #Outfits.List)].primary
		Build.part(m, CFrame.new(5.6, 6.9, 0 + k * 0.7), Vector3.new(2, 3.2, 0.12), { Material = Enum.Material.Fabric, Color = c, CanCollide = false })
	end
end

------------------------------------------------------------------------

function StylingSuite.Build(parent: Instance, origin: CFrame): Info
	local m = Build.model(parent, "StylingSuite")
	local at = Build.frame(origin)
	local W, D, H = StylingSuite.W, StylingSuite.D, StylingSuite.H

	-- Shell: marble floor, emerald silk walls between brass ribs, black marble skirting, plaster coffers
	Build.part(m, at(0, -0.5, 0), Vector3.new(W, 1, D), marble)
	for _, side in { { 0, -D / 2, 0 }, { 0, D / 2, 180 }, { -W / 2, 0, 90 }, { W / 2, 0, -90 } } do
		local len = if side[3] % 180 == 0 then W else D
		local wall = at(side[1], 0, side[2], side[3])
		Build.part(m, wall * CFrame.new(0, H / 2, -0.5), Vector3.new(len, H, 1), silk)
		for x = -len / 2 + 4, len / 2 - 4, 8 do
			CapitalKit.brass(m, wall * CFrame.new(x, H / 2, 0.3), Vector3.new(0.5, H, 0.6))
			if math.floor(x / 8) % 2 == 0 then
				CapitalKit.sconce(m, wall * CFrame.new(x + 4, 15, 0), math.floor(x / 8) % 4 == 0)
			end
		end
		-- ivory plaster frieze and cornice, black marble skirting
		Build.part(m, wall * CFrame.new(0, H - 2, 0.15), Vector3.new(len, 4, 0.3), { Material = Enum.Material.SmoothPlastic, Color = C.ivory })
		CapitalKit.brass(m, wall * CFrame.new(0, H - 4.1, 0.4), Vector3.new(len, 0.2, 0.5))
		Build.part(m, wall * CFrame.new(0, 1, 0.2), Vector3.new(len, 2, 0.4), blackMarble)
	end
	Build.part(m, at(0, H + 0.5, 0), Vector3.new(W, 1, D), { Material = Enum.Material.SmoothPlastic, Color = Color3.fromRGB(232, 224, 208) })
	-- coffered ceiling: plaster beams both ways
	for x = -W / 2 + 12, W / 2 - 12, 12 do
		Build.part(m, at(x, H - 0.6, 0), Vector3.new(1.2, 1.2, D), { Material = Enum.Material.SmoothPlastic, Color = C.ivory })
	end
	for z = -D / 2 + 12, D / 2 - 12, 12 do
		Build.part(m, at(0, H - 0.55, z), Vector3.new(W, 1.1, 1.2), { Material = Enum.Material.SmoothPlastic, Color = C.ivory })
	end

	-- Chandeliers: crystal clusters with warm light
	for _, z in { -24, 0, 24 } do
		local c = at(0, H - 6, z)
		CapitalKit.brass(m, c * CFrame.new(0, 3, 0), Vector3.new(0.2, 6, 0.2))
		CapitalKit.brass(m, c, Vector3.new(0.6, 0.6, 0.6))
		Build.vcyl(m, c * CFrame.new(0, -0.6, 0), 0.15, 7, { Material = Enum.Material.Metal, Color = C.brass, CastShadow = false })
		local rng = Random.new(z + 100)
		for k = 0, 17 do
			local a = k / 18 * math.pi * 2
			local r = 2 + (k % 3) * 1.1
			Build.ball(m, c * CFrame.new(math.cos(a) * r, -(k % 3) * 0.9 - rng:NextNumber(0, 0.4), math.sin(a) * r), 0.7, { Material = Enum.Material.Glass, Color = Color3.fromRGB(250, 246, 238), Transparency = 0.3, Reflectance = 0.2, CastShadow = false, CanCollide = false })
		end
		-- candle bulbs on the hoop (small warm points, not a glowing core)
		for k = 0, 7 do
			local a = (k + 0.5) / 8 * math.pi * 2
			Build.ball(m, c * CFrame.new(math.cos(a) * 3.3, -0.3, math.sin(a) * 3.3), 0.35, { Material = Enum.Material.Neon, Color = C.warmLight, CastShadow = false, CanCollide = false })
		end
		local light = Build.part(m, c * CFrame.new(0, -2, 0), Vector3.new(1, 1, 1), { Transparency = 1, CanCollide = false })
		Build.light(light, "PointLight", { Range = 36, Brightness = 1.6, Color = C.warmLight })
	end

	-- Runway: black marble plinth with a velvet carpet and brass edge trim, ending at a stepped arch
	local runLen = 52
	Build.part(m, at(0, 0.5, 2), Vector3.new(7, 1, runLen), blackMarble)
	Build.part(m, at(0, 1.05, 2), Vector3.new(6, 0.1, runLen), { Material = Enum.Material.Carpet, Color = C.velvet })
	for _, s in { -1, 1 } do
		CapitalKit.brass(m, at(s * 3.3, 1.02, 2), Vector3.new(0.4, 0.06, runLen))
	end
	local archBase = at(0, 1.2, 2 - runLen / 2 - 3)
	Build.part(m, archBase * CFrame.new(0, -0.1, 0), Vector3.new(14, 0.2, 6), blackMarble)
	for _, s in { -1, 1 } do
		-- stepped Deco piers: black marble with brass reeding
		Build.part(m, archBase * CFrame.new(s * 6, 7, 0), Vector3.new(1.6, 14, 1.6), blackMarble)
		Build.part(m, archBase * CFrame.new(s * 6.6, 6, 0), Vector3.new(1, 12, 2.2), blackMarble)
		for k = -1, 1 do
			CapitalKit.brass(m, archBase * CFrame.new(s * 6 + k * 0.4, 7, 0.85), Vector3.new(0.12, 13, 0.1))
		end
	end
	Build.part(m, archBase * CFrame.new(0, 14.6, 0), Vector3.new(14, 1.4, 2), blackMarble)
	CapitalKit.brass(m, archBase * CFrame.new(0, 14.6, 1.05), Vector3.new(13, 0.3, 0.1))
	-- a brass sunburst crest
	for k = 0, 8 do
		local a = math.rad(-80 + k * 20)
		CapitalKit.brass(m, archBase * CFrame.new(0, 15.3, 0.2) * CFrame.Angles(0, 0, a) * CFrame.new(0, 1.2, 0), Vector3.new(0.25, 2.4, 0.15))
	end
	Build.part(m, archBase * CFrame.new(0, 7, -2.6), Vector3.new(10.6, 13, 0.2), { Material = Enum.Material.Glass, Color = Color3.fromRGB(230, 224, 240), Reflectance = 0.6, CastShadow = false })
	local spot = Build.part(m, archBase * CFrame.new(0, 16, 6), Vector3.new(1, 1, 1), { Transparency = 1, CanCollide = false })
	Build.light(spot, "SpotLight", { Face = Enum.NormalId.Bottom, Range = 24, Angle = 45, Brightness = 2.4, Color = Color3.fromRGB(255, 240, 230) })

	-- The twelve outfits on mannequins along the runway, with name plates
	for i, outfit in Outfits.List do
		local side = if i <= 6 then -1 else 1
		local k = (i - 1) % 6
		local z = -20 + k * 8
		local cf = at(side * 9, 0, z, if side < 0 then 90 else -90) -- +Z faces the runway
		local stand = Build.vcyl(m, cf * CFrame.new(0, 0.3, 0), 0.6, 3.6, { Material = Enum.Material.Marble, Color = Color3.fromRGB(250, 246, 240) })
		stand.Name = "Pedestal"
		local mannequin = OutfitGear.Mannequin(m, cf * CFrame.new(0, 0.6, 0) * CFrame.Angles(0, math.pi, 0))
		OutfitGear.Apply(mannequin, outfit, nil)
		local plate = Build.part(m, cf * CFrame.new(0, 0.9, 1.9), Vector3.new(3.6, 0.6, 0.1), { Material = Enum.Material.Metal, Color = C.brass, CanCollide = false })
		Build.sign(plate, Enum.NormalId.Back, outfit.name:upper(), { TextColor3 = Color3.fromRGB(36, 26, 16), Font = Enum.Font.Bodoni })
	end

	-- Vanity booths along both long walls (prefab clones), a stylist at each
	local booths: { CFrame } = {}
	local standing = Library.Variants("Citizen", { pose = "standing" })
	for i = 1, 12 do
		local side = if i <= 6 then -1 else 1
		local k = (i - 1) % 6
		local z = -28 + k * 11
		local cf = at(side * (W / 2 - 3), 0, z, if side < 0 then 90 else -90)
		Prefab.Place("VanityBooth", buildBooth, m, cf, { name = ("Booth%02d"):format(i) })
		Library.Place("Citizen", standing[(i * 3) % #standing + 1], m, cf * CFrame.new(-3.6, 0, 2.4) * CFrame.Angles(0, math.rad(150), 0))
		local num = Build.part(m, cf * CFrame.new(0, 11.4, -1.85), Vector3.new(2, 1, 0.1), { Material = Enum.Material.Metal, Color = C.brass, CanCollide = false })
		Build.sign(num, Enum.NormalId.Back, tostring(i), { TextColor3 = Color3.fromRGB(36, 26, 16), Font = Enum.Font.Bodoni })
		-- where the alliance stands: in front of the booth, facing the mirror
		table.insert(booths, cf * CFrame.new(0, 0, 4.5) * CFrame.Angles(0, math.pi, 0))
	end

	-- Topiary, potted plants and bolts of fabric dress the corners
	local topiary = Library.Variants("Bush", { type = "topiary" })
	local potted = Library.Variants("Plant", { type = "potted" })
	for k, p in { { -16, -34 }, { 16, -34 }, { -16, 36 }, { 16, 36 } } do
		Library.Place("Bush", topiary[(k * 2) % #topiary + 1], m, at(p[1], 0, p[2]))
	end
	for k, p in { { -24, 38 }, { 24, 38 }, { -30, -38 }, { 30, -38 } } do
		Library.Place("Plant", potted[(k * 3) % #potted + 1], m, at(p[1], 0, p[2]))
	end
	for k = 0, 5 do
		Build.cyl(m, at(-40 + k * 3, 0.9 + (k % 2) * 1.6, 38, 90), 6, 1.6, { Material = Enum.Material.Fabric, Color = Outfits.List[k * 2 + 1].primary })
	end

	-- Entrance doors at +Z: walnut leaves with brass push plates in a black marble surround
	Build.part(m, at(0, 7, D / 2 - 0.2), Vector3.new(14, 14, 0.4), blackMarble)
	for _, s in { -1, 1 } do
		Build.part(m, at(s * 3, 6, D / 2 - 0.55), Vector3.new(5.6, 12, 0.3), walnut)
		CapitalKit.brass(m, at(s * 1, 6, D / 2 - 0.75), Vector3.new(0.5, 3, 0.1))
	end

	return {
		model = m,
		spawn = at(0, 0.1, D / 2 - 8, 180),
		booths = booths,
		arch = archBase * CFrame.new(0, 0.2, 2),
	}
end

return StylingSuite
