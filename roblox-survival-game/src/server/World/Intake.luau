--!strict
-- Intake: the capital's registry room, where new arrivals are measured, named and assigned.
-- The character stands on the mark facing +Z; the creator camera looks back at them,
-- with the height chart on the wall behind.

local Build = require(script.Parent.Build)
local HoldKit = require(script.Parent.HoldKit)

local Intake = {}

function Intake.Build(parent: Instance, origin: CFrame): Model
	local pal = Build.palette()
	local m = Build.model(parent, "Intake", Enum.ModelStreamingMode.Persistent)
	local at = Build.frame(origin)
	local W, D, H = 34, 36, 18
	local wallSw = { Material = Enum.Material.Concrete, Color = Color3.fromRGB(78, 80, 82) }

	Build.part(m, at(0, -0.5, 0), Vector3.new(W, 1, D), { Material = Enum.Material.Concrete, Color = Color3.fromRGB(60, 60, 62) })
	Build.part(m, at(0, H + 0.5, 0), Vector3.new(W, 1, D), wallSw)
	Build.part(m, at(0, H / 2, -D / 2), Vector3.new(W, H, 1), wallSw)
	Build.part(m, at(0, H / 2, D / 2), Vector3.new(W, H, 1), wallSw)
	Build.part(m, at(-W / 2, H / 2, 0), Vector3.new(1, H, D), wallSw)
	Build.part(m, at(W / 2, H / 2, 0), Vector3.new(1, H, D), wallSw)

	-- The mark: where you stand to be measured.
	Build.vcyl(m, at(0, 0.03, 0), 0.06, 4, { Material = Enum.Material.SmoothPlastic, Color = Color3.fromRGB(150, 128, 64), CanCollide = false })
	-- Height chart on the back wall.
	local chart = Build.part(m, at(0, 6, -D / 2 + 0.6), Vector3.new(10, 11, 0.2), { Color = Color3.fromRGB(196, 196, 190) })
	chart.Material = Enum.Material.SmoothPlastic
	for i = 0, 10 do
		local y = 0.5 + i
		local major = i % 2 == 0
		Build.part(m, at(0, y, -D / 2 + 0.75), Vector3.new(if major then 9.6 else 4, 0.06, 0.05), {
			Color = Color3.fromRGB(40, 40, 40),
			CanCollide = false,
			CastShadow = false,
		})
		if major then
			local lbl = Build.part(m, at(-4.2, y + 0.35, -D / 2 + 0.76), Vector3.new(1.2, 0.6, 0.02), {
				Transparency = 1,
				CanCollide = false,
			})
			Build.sign(lbl, Enum.NormalId.Back, tostring(i), { TextColor3 = Color3.fromRGB(30, 30, 30), Font = Enum.Font.Code })
		end
	end
	local header = Build.part(m, at(0, 13.5, -D / 2 + 0.6), Vector3.new(18, 2.4, 0.1), { Color = Color3.fromRGB(26, 26, 28) })
	Build.sign(header, Enum.NormalId.Back, "REGISTRY OF AURELION · INTAKE", { TextColor3 = Color3.fromRGB(210, 205, 190) })
	HoldKit.Poster(m, at(-11, 7.5, -D / 2 + 0.6), "AURELION PROVIDES", "Every worker has a place.", 4, 5.6)
	HoldKit.Poster(m, at(11, 7.5, -D / 2 + 0.6), "THE CALLING HONOURS US", "Be proud when you are chosen.", 4, 5.6)

	-- Overhead interrogation lamp and soft fill
	local lamp = Build.part(m, at(0, H - 1, 3), Vector3.new(2.4, 0.4, 2.4), {
		Material = Enum.Material.Neon,
		Color = Color3.fromRGB(255, 244, 220),
		CanCollide = false,
	})
	Build.light(lamp, "SpotLight", { Face = Enum.NormalId.Bottom, Range = 26, Angle = 55, Brightness = 3.2, Shadows = true, Color = Color3.fromRGB(255, 240, 214) })
	local fill = Build.part(m, at(0, 8, 14), Vector3.new(1, 1, 1), { Transparency = 1, CanCollide = false })
	Build.light(fill, "PointLight", { Range = 26, Brightness = 0.6, Color = Color3.fromRGB(170, 190, 210) })
	-- Clerk's desk and a capital-lime rim light (the capital is watching)
	Build.part(m, at(10, 1.8, 10), Vector3.new(8, 3.6, 3.4), { swatch = pal.darkMetal })
	Build.part(m, at(10, 3.7, 10), Vector3.new(8.4, 0.2, 3.8), { Material = Enum.Material.Wood, Color = Color3.fromRGB(70, 52, 40) })
	local rim = Build.part(m, at(-W / 2 + 1, 0.4, 0), Vector3.new(0.2, 0.2, D - 2), {
		Material = Enum.Material.Neon,
		Color = HoldKit.dim(pal.capitalLime, 0.6),
		CanCollide = false,
	})
	Build.light(rim, "SurfaceLight", { Face = Enum.NormalId.Top, Range = 12, Angle = 90, Brightness = 0.6, Color = pal.capitalLime })

	-- Camera anchors the client reads.
	local camPoint = Build.part(m, at(0, 4.2, 12, 180), Vector3.new(1, 1, 1), {
		Name = "CameraPoint",
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
	})
	camPoint:SetAttribute("Focus", (at(0, 3.1, 0)).Position)
	return m
end

return Intake
