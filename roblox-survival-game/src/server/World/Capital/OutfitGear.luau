--!strict
-- OutfitGear: dresses an R15 character (or a display mannequin with R15 part names) in a Tithe
-- outfit: recolours the body, strips catalogue clothing and non-hair accessories, and welds on
-- the outfit's gear (hood, pauldrons, cape, sash, mask, belt, gauntlets) plus the alliance band.

local Build = require(script.Parent.Parent.Build)
local Outfits = require(game:GetService("ReplicatedStorage").Shared.Outfits)

local OutfitGear = {}

local TOP = { "UpperTorso", "LowerTorso", "LeftUpperArm", "LeftLowerArm", "RightUpperArm", "RightLowerArm" }
local BOTTOM = { "LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot" }
local HANDS = { "LeftHand", "RightHand" }

local function part(model: Model, name: string): BasePart?
	local p = model:FindFirstChild(name)
	return if p and p:IsA("BasePart") then p else nil
end

local function gear(folder: Instance, anchor: BasePart, offset: CFrame, size: Vector3, props: { [string]: any }, sphere: boolean?): Part
	local p = Build.part(folder, anchor.CFrame * offset, size, props)
	p.Anchored = anchor.Anchored
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CastShadow = true
	if sphere then
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
	end
	if not anchor.Anchored then
		local w = Instance.new("WeldConstraint")
		w.Part0 = anchor
		w.Part1 = p
		w.Parent = p
	end
	return p
end

function OutfitGear.Apply(model: Model, outfit: Outfits.Outfit, allianceColor: Color3?)
	-- clean previous gear and catalogue clothing
	local old = model:FindFirstChild("OutfitGear")
	if old then
		old:Destroy()
	end
	for _, d in model:GetChildren() do
		if d:IsA("Shirt") or d:IsA("Pants") or d:IsA("ShirtGraphic") then
			d:Destroy()
		elseif d:IsA("Accessory") then
			local handle = d:FindFirstChild("Handle")
			local attach = handle and handle:FindFirstChildWhichIsA("Attachment")
			if not (attach and attach.Name:find("Hair")) then
				d:Destroy()
			end
		end
	end
	for _, n in TOP do
		local p = part(model, n)
		if p then
			p.Color = outfit.primary
			p.Material = Enum.Material.Fabric
		end
	end
	for _, n in BOTTOM do
		local p = part(model, n)
		if p then
			p.Color = outfit.secondary
			p.Material = Enum.Material.Fabric
		end
	end

	local folder = Instance.new("Folder")
	folder.Name = "OutfitGear"
	folder.Parent = model
	local trim = { Material = Enum.Material.Metal, Color = outfit.trim, Reflectance = 0.1 }
	local cloth = { Material = Enum.Material.Fabric, Color = outfit.primary:Lerp(Color3.new(0, 0, 0), 0.15) }

	local head = part(model, "Head")
	local torso = part(model, "UpperTorso")
	local lower = part(model, "LowerTorso")
	if head and outfit.hood then
		gear(folder, head, CFrame.new(0, 0.12, 0.08), Vector3.new(1.4, 1.35, 1.4), cloth, true)
		gear(folder, head, CFrame.new(0, 0.55, 0.5) * CFrame.Angles(math.rad(25), 0, 0), Vector3.new(0.9, 0.6, 0.7), cloth, true)
	end
	if head and outfit.mask then
		gear(folder, head, CFrame.new(0, -0.22, -0.58), Vector3.new(1.08, 0.5, 0.12), { Material = Enum.Material.Fabric, Color = outfit.trim:Lerp(Color3.new(0, 0, 0), 0.4) })
	end
	if torso and outfit.pauldrons then
		for _, x in { -1, 1 } do
			gear(folder, torso, CFrame.new(x * 1.0, 0.65, 0) * CFrame.Angles(0, 0, x * math.rad(-18)), Vector3.new(1.2, 0.5, 1.3), trim, true)
		end
	end
	if torso and outfit.cape then
		gear(folder, torso, CFrame.new(0, -0.6, 0.62) * CFrame.Angles(math.rad(6), 0, 0), Vector3.new(1.9, 2.8, 0.1), { Material = Enum.Material.Fabric, Color = outfit.trim })
	end
	if torso and outfit.sash then
		gear(folder, torso, CFrame.new(0, 0, -0.52) * CFrame.Angles(0, 0, math.rad(40)), Vector3.new(0.35, 2.4, 0.08), { Material = Enum.Material.Fabric, Color = outfit.trim })
	end
	if lower and outfit.belt then
		gear(folder, lower, CFrame.new(0, 0.1, 0), Vector3.new(2.05, 0.3, 1.1), { Material = Enum.Material.Leather, Color = Color3.fromRGB(60, 44, 34) })
		gear(folder, lower, CFrame.new(0, 0.1, -0.56), Vector3.new(0.4, 0.3, 0.06), trim)
	end
	if outfit.gauntlets then
		for _, n in HANDS do
			local h = part(model, n)
			if h then
				gear(folder, h, CFrame.new(0, 0.15, 0), h.Size + Vector3.new(0.12, 0.1, 0.12), trim)
			end
		end
	end
	-- Alliance band on the right upper arm
	local arm = part(model, "RightUpperArm")
	if arm and allianceColor then
		gear(folder, arm, CFrame.new(0, 0.1, 0), Vector3.new(arm.Size.X + 0.08, 0.28, arm.Size.Z + 0.08), { Material = Enum.Material.Fabric, Color = allianceColor })
	end
end

-- A static display mannequin with R15 part names (for the Styling Suite racks).
function OutfitGear.Mannequin(parent: Instance, cf: CFrame): Model
	local m = Instance.new("Model")
	m.Name = "Mannequin"
	local skin = { Material = Enum.Material.SmoothPlastic, Color = Color3.fromRGB(236, 232, 226) }
	local parts: { { any } } = {
		{ "LowerTorso", Vector3.new(0, 4.2, 0), Vector3.new(2, 0.4, 1) },
		{ "UpperTorso", Vector3.new(0, 5.4, 0), Vector3.new(2, 1.6, 1) },
		{ "Head", Vector3.new(0, 6.8, 0), Vector3.new(1.2, 1.2, 1.2) },
		{ "LeftUpperArm", Vector3.new(-1.5, 5.6, 0), Vector3.new(1, 1.2, 1) },
		{ "LeftLowerArm", Vector3.new(-1.5, 4.6, 0), Vector3.new(1, 1, 1) },
		{ "LeftHand", Vector3.new(-1.5, 3.9, 0), Vector3.new(1, 0.4, 1) },
		{ "RightUpperArm", Vector3.new(1.5, 5.6, 0), Vector3.new(1, 1.2, 1) },
		{ "RightLowerArm", Vector3.new(1.5, 4.6, 0), Vector3.new(1, 1, 1) },
		{ "RightHand", Vector3.new(1.5, 3.9, 0), Vector3.new(1, 0.4, 1) },
		{ "LeftUpperLeg", Vector3.new(-0.5, 3.3, 0), Vector3.new(1, 1.4, 1) },
		{ "LeftLowerLeg", Vector3.new(-0.5, 1.9, 0), Vector3.new(1, 1.4, 1) },
		{ "LeftFoot", Vector3.new(-0.5, 1.0, 0), Vector3.new(1, 0.4, 1) },
		{ "RightUpperLeg", Vector3.new(0.5, 3.3, 0), Vector3.new(1, 1.4, 1) },
		{ "RightLowerLeg", Vector3.new(0.5, 1.9, 0), Vector3.new(1, 1.4, 1) },
		{ "RightFoot", Vector3.new(0.5, 1.0, 0), Vector3.new(1, 0.4, 1) },
	}
	for _, spec in parts do
		local p = Build.part(m, cf * CFrame.new(spec[2]), spec[3], skin)
		p.Name = spec[1]
	end
	-- display stand
	Build.vcyl(m, cf * CFrame.new(0, 0.4, 0), 0.8, 3, { Material = Enum.Material.Marble, Color = Color3.fromRGB(26, 24, 26) })
	m.Parent = parent
	return m
end

return OutfitGear
