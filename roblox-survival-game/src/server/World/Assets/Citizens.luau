--!strict
-- Citizens: 50 rich Aurelians for crowds (the Send-off stadium, the VIP box, the capital stages).
--   1-40  seated  (origin = the seat surface, facing +Z; feet hang forward and down)
--   41-50 standing (origin = the ground between the feet, facing +Z)
-- Exaggerated capital fashion: tinted skin, towering hair, ruffs and shoulder pads, face jewels,
-- monocles, fans, cocktails and pets in tiny outfits. Poses: cheer, clap, wave, point, fan, drink.
-- Tagged "Cheer" so the client can bob them during the show.

local Kit = require(script.Parent.Kit)

type Meta = Kit.Meta

local M = Kit.M
local rgb = Kit.rgb
local Build = Kit.Build

local Citizens = {}
Citizens.Count = 50

local SKIN = {
	rgb(206, 176, 232), rgb(176, 230, 206), rgb(232, 204, 130), rgb(250, 184, 206), rgb(176, 204, 244),
	rgb(240, 214, 190), rgb(196, 148, 112), rgb(120, 84, 62), rgb(236, 236, 240), rgb(200, 230, 120),
}
local HAIR = {
	rgb(196, 86, 140), rgb(150, 176, 90), rgb(245, 245, 250), rgb(60, 140, 140), rgb(226, 178, 40),
	rgb(130, 70, 220), rgb(255, 140, 60), rgb(30, 30, 36), rgb(120, 200, 255),
}
local CLOTH = {
	rgb(196, 86, 140), rgb(150, 176, 90), rgb(226, 178, 40), rgb(20, 18, 24), rgb(240, 236, 228),
	rgb(120, 60, 200), rgb(40, 200, 190), rgb(255, 120, 80), rgb(200, 30, 60), rgb(196, 200, 214),
}

local function box(m: Instance, cf: CFrame, size: Vector3, material: Enum.Material, color: Color3): Part
	return Kit.block(m, cf, size, material, color, false, true)
end

-- Box limb from a to b.
local function limb(m: Instance, a: Vector3, b: Vector3, thick: number, color: Color3, material: Enum.Material?)
	Build.strut(m, a, b, thick, Kit.props(material or M.smooth, color, false, true))
end

local function hair(m: Instance, head: CFrame, color: Color3, rng: Random, style: number)
	local c = Kit.vary(color, rng, 0.04)
	if style == 1 then -- beehive tower
		for i = 0, 3 do
			Kit.ellipsoid(m, head * CFrame.new(0, 0.8 + i * 0.75, -0.05), Vector3.new(1.5 - i * 0.18, 1.1, 1.4 - i * 0.18), M.smooth, c)
		end
	elseif style == 2 then -- radiating spikes
		Kit.ellipsoid(m, head * CFrame.new(0, 0.55, 0), Vector3.new(1.35, 0.6, 1.35), M.smooth, c)
		for i = 0, 6 do
			local a = (i / 6 - 0.5) * math.pi * 0.9
			Kit.wedge(m, head * CFrame.new(0, 0.7, 0) * CFrame.Angles(0, 0, a) * CFrame.new(0, 0.9, 0), Vector3.new(0.2, 1.4, 0.5), M.smooth, c)
		end
	elseif style == 3 then -- tall leaning cone
		Kit.ellipsoid(m, head * CFrame.new(0, 1.6, -0.2) * CFrame.Angles(math.rad(-12), 0, 0), Vector3.new(0.9, 3.2, 0.9), M.smooth, c)
		Kit.ellipsoid(m, head * CFrame.new(0, 0.5, 0), Vector3.new(1.4, 0.6, 1.4), M.smooth, c)
	elseif style == 4 then -- twin buns
		Kit.ellipsoid(m, head * CFrame.new(0, 0.55, 0), Vector3.new(1.35, 0.6, 1.35), M.smooth, c)
		for _, x in { -0.75, 0.75 } do
			Kit.ball(m, head * CFrame.new(x, 1.1, 0), 1.1, M.smooth, c, false, true)
		end
	elseif style == 5 then -- sculpted wave
		for i = 0, 2 do
			Kit.ellipsoid(m, head * CFrame.new(0.3 - i * 0.3, 0.8 + i * 0.45, -0.1) * CFrame.Angles(0, 0, math.rad(25 - i * 20)), Vector3.new(1.8, 0.7, 1.3), M.smooth, c)
		end
	else -- feather crest
		Kit.ellipsoid(m, head * CFrame.new(0, 0.55, 0), Vector3.new(1.3, 0.55, 1.3), M.smooth, c)
		for i = -2, 2 do
			Kit.ellipsoid(m, head * CFrame.new(i * 0.2, 1.6, 0.3) * CFrame.Angles(math.rad(-25), 0, math.rad(i * 12)), Vector3.new(0.18, 2.4, 0.6), M.smooth, Kit.vary(c, rng, 0.1))
		end
	end
end

local function face(m: Instance, head: CFrame, rng: Random)
	local front = head * CFrame.new(0, 0, 0.61)
	for _, x in { -0.25, 0.25 } do
		box(m, front * CFrame.new(x, 0.1, 0), Vector3.new(0.16, 0.12, 0.04), M.smooth, rgb(16, 16, 20))
	end
	box(m, front * CFrame.new(0, -0.28, 0), Vector3.new(0.34, 0.08, 0.04), M.smooth, Kit.pick(rng, { rgb(200, 20, 90), rgb(120, 30, 160), rgb(40, 40, 40), rgb(230, 120, 40) }))
	-- face jewels
	local jewel = Kit.pick(rng, { rgb(150, 176, 90), rgb(196, 86, 140), rgb(60, 140, 140), rgb(226, 178, 40) })
	for _ = 1, rng:NextInteger(1, 4) do
		Kit.ball(m, front * CFrame.new(rng:NextNumber(-0.42, 0.42), rng:NextNumber(-0.1, 0.42), 0.02), 0.1, M.neon, jewel, false, false)
	end
	if rng:NextNumber() < 0.18 then -- monocle
		Kit.hcyl(m, front * CFrame.new(0.25, 0.1, 0.04) * CFrame.Angles(0, math.rad(90), 0), 0.04, 0.36, M.metal, rgb(212, 170, 70))
	end
end

local function collar(m: Instance, neck: CFrame, color: Color3, rng: Random)
	local style = rng:NextInteger(1, 3)
	if style == 1 then -- ruff
		for i = 0, 7 do
			local a = i / 8 * math.pi * 2
			Kit.ellipsoid(m, neck * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, 0.7), Vector3.new(0.7, 0.4, 0.5), M.fabric, Kit.vary(rgb(240, 236, 228), rng, 0.03))
		end
	elseif style == 2 then -- tall fan collar behind the head
		Kit.ellipsoid(m, neck * CFrame.new(0, 0.9, -0.55) * CFrame.Angles(math.rad(-15), 0, 0), Vector3.new(2.4, 2, 0.15), M.fabric, color)
	else -- shoulder pads
		for _, x in { -1.1, 1.1 } do
			Kit.ellipsoid(m, neck * CFrame.new(x, -0.25, 0), Vector3.new(1.2, 0.55, 1.2), M.smooth, color)
		end
	end
end

local function pet(m: Instance, cf: CFrame, rng: Random)
	local fur = Kit.pick(rng, { rgb(240, 236, 228), rgb(200, 160, 120), rgb(40, 36, 34), rgb(250, 190, 210) })
	Kit.ellipsoid(m, cf, Vector3.new(0.6, 0.55, 0.9), M.fabric, fur)
	Kit.ball(m, cf * CFrame.new(0, 0.3, 0.45), 0.5, M.fabric, fur, false, false)
	Kit.ellipsoid(m, cf * CFrame.new(0, 0.05, 0), Vector3.new(0.66, 0.4, 0.6), M.fabric, Kit.pick(rng, CLOTH)) -- tiny outfit
	for _, x in { -0.15, 0.15 } do
		Kit.ellipsoid(m, cf * CFrame.new(x, 0.55, 0.42), Vector3.new(0.12, 0.25, 0.08), M.fabric, fur)
	end
end

-- Arms for a pose. shoulderL/R in model space; torsoFront = z of the chest front.
local function arms(m: Instance, sL: Vector3, sR: Vector3, color: Color3, skin: Color3, pose: string, rng: Random)
	local function arm(s: Vector3, elbow: Vector3, hand: Vector3)
		limb(m, s, elbow, 0.7, color)
		limb(m, elbow, hand, 0.62, color)
		Kit.ball(m, CFrame.new(hand), 0.55, M.smooth, skin, false, false)
	end
	local side = { sL, sR }
	for i, s in side do
		local x = if i == 1 then -1 else 1
		if pose == "cheer" or (pose == "wave" and i == 2) then
			arm(s, s + Vector3.new(x * 0.5, 1.2, 0.1), s + Vector3.new(x * 0.7, 2.5, 0.2))
		elseif pose == "clap" then
			arm(s, s + Vector3.new(x * 0.3, -0.8, 0.9), Vector3.new(x * 0.18, s.Y - 0.2, s.Z + 1.7))
		elseif pose == "point" and i == 2 then
			arm(s, s + Vector3.new(0.3, 0.3, 1.1), s + Vector3.new(0.3, 0.7, 2.4))
		elseif (pose == "fan" or pose == "drink") and i == 2 then
			local hand = s + Vector3.new(-0.1, 0.4, 1.3)
			arm(s, s + Vector3.new(0.2, -0.6, 0.7), hand)
			if pose == "fan" then
				Kit.wedge(m, CFrame.new(hand + Vector3.new(0, 0.6, 0.1)) * CFrame.Angles(0, 0, math.rad(15)), Vector3.new(0.05, 1.2, 1.2), M.fabric, Kit.pick(rng, CLOTH))
			else
				Kit.vcyl(m, CFrame.new(hand + Vector3.new(0, 0.45, 0)), 0.6, 0.35, M.glass, rgb(220, 240, 255))
				Kit.vcyl(m, CFrame.new(hand + Vector3.new(0, 0.4, 0)), 0.4, 0.28, M.glass, Kit.pick(rng, { rgb(150, 176, 90), rgb(196, 86, 140), rgb(60, 140, 140) }))
			end
		else -- resting on the lap
			arm(s, s + Vector3.new(x * 0.2, -1, 0.3), s + Vector3.new(x * 0.1, -1.4, 1.2))
		end
	end
end

local POSES = { "cheer", "cheer", "clap", "clap", "wave", "point", "fan", "drink" }

function Citizens.Build(m: Model, v: number, rng: Random): Meta
	local seated = v <= 40
	local skin = Kit.vary(Kit.pick(rng, SKIN), rng, 0.04)
	local top = Kit.pick(rng, CLOTH)
	local bottom = Kit.pick(rng, CLOTH)
	local trim = Kit.pick(rng, { rgb(212, 170, 70), rgb(196, 200, 214), rgb(196, 86, 140), rgb(150, 176, 90) })
	local pose = Kit.pick(rng, POSES)

	-- Legs and hips
	local hipY: number
	if seated then
		hipY = 0.4
		box(m, CFrame.new(0, hipY, 0.1), Vector3.new(1.9, 0.8, 1.2), M.fabric, bottom)
		for _, x in { -0.5, 0.5 } do
			box(m, CFrame.new(x, hipY, 1.0), Vector3.new(0.85, 0.8, 1.8), M.fabric, bottom)
			box(m, CFrame.new(x, -0.55, 1.75), Vector3.new(0.8, 1.9, 0.8), M.fabric, bottom)
			box(m, CFrame.new(x, -1.4, 1.95), Vector3.new(0.9, 0.45, 1.3), M.smooth, Kit.pick(rng, { trim, rgb(20, 18, 22), top }))
		end
	else
		hipY = 2.4
		box(m, CFrame.new(0, hipY, 0), Vector3.new(1.9, 0.8, 1.1), M.fabric, bottom)
		for _, x in { -0.5, 0.5 } do
			box(m, CFrame.new(x, 1.1, 0), Vector3.new(0.85, 2.2, 0.85), M.fabric, bottom)
			box(m, CFrame.new(x, 0.22, 0.15), Vector3.new(0.9, 0.45, 1.3), M.smooth, trim)
		end
		-- a flared gown on some standing citizens
		if rng:NextNumber() < 0.5 then
			Kit.wedge(m, CFrame.new(0, 1.2, 0.35), Vector3.new(2.6, 2.4, 1.2), M.fabric, bottom)
			Kit.wedge(m, CFrame.new(0, 1.2, -0.35) * CFrame.Angles(0, math.pi, 0), Vector3.new(2.6, 2.4, 1.2), M.fabric, bottom)
		end
	end

	-- Torso, sash, collar
	local chestY = hipY + 1.4
	box(m, CFrame.new(0, chestY, 0), Vector3.new(2, 2, 1.05), M.fabric, top)
	if rng:NextNumber() < 0.5 then
		Build.strut(m, Vector3.new(-0.9, chestY + 0.9, 0.56), Vector3.new(0.9, chestY - 0.9, 0.56), 0.35, Kit.props(M.fabric, trim, false, false))
	end
	for _ = 1, rng:NextInteger(0, 3) do
		Kit.ball(m, CFrame.new(rng:NextNumber(-0.6, 0.6), chestY + rng:NextNumber(-0.5, 0.7), 0.56), 0.18, M.neon, trim, false, false)
	end
	local neck = CFrame.new(0, chestY + 1.05, 0)
	collar(m, neck, Kit.pick(rng, CLOTH), rng)

	-- Head, face, hair, optional hat
	local head = CFrame.new(0, chestY + 1.7, 0)
	box(m, head, Vector3.new(1.2, 1.2, 1.2), M.smooth, skin)
	face(m, head, rng)
	if rng:NextNumber() < 0.2 then -- top hat instead of sculpted hair
		local hat = Kit.pick(rng, { rgb(20, 18, 22), rgb(196, 86, 140), rgb(212, 170, 70), rgb(240, 236, 228) })
		Kit.vcyl(m, head * CFrame.new(0, 0.62, 0), 0.12, 1.9, M.smooth, hat)
		Kit.vcyl(m, head * CFrame.new(0, 1.5, 0), 1.7, 1.2, M.smooth, hat)
		Kit.vcyl(m, head * CFrame.new(0, 1.0, 0), 0.25, 1.25, M.fabric, trim)
	else
		hair(m, head, Kit.pick(rng, HAIR), rng, rng:NextInteger(1, 6))
	end

	-- Arms
	arms(m, Vector3.new(-1.3, chestY + 0.75, 0), Vector3.new(1.3, chestY + 0.75, 0), top, skin, pose, rng)

	-- A pet on the lap of some seated citizens
	if seated and pose ~= "clap" and rng:NextNumber() < 0.15 then
		pet(m, CFrame.new(0, hipY + 0.75, 1.2), rng)
	end

	Build.tag(m, "Cheer")
	return { pose = if seated then "seated" else "standing", action = pose, setting = "capital" }
end

return Citizens
