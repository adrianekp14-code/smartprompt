--!strict
-- World layout shared by server (building, spawning) and client (atmosphere, map).
-- Aurelion sits at the world origin. The 12 Holds sit on a ring around it.
-- Each Hold has a local frame: origin = centre of its square at ground level,
-- local -Z ("north") points away from Aurelion, local +Z ("south") faces the capital and the rail line.

local Config = require(script.Parent.Config)
local Holds = require(script.Parent.Holds)

local Layout = {}

Layout.AurelionCenter = Vector3.new(0, 0, 0)
-- Hidden registry room where new players create their character.
Layout.IntakeOrigin = CFrame.new(0, 600, 3600)

local origins: { [string]: CFrame } = {}

for _, hold in Holds.List do
	local angle = math.rad((hold.index - 1) * 30)
	local pos = Vector3.new(math.sin(angle), 0, math.cos(angle)) * Config.Holds.RingRadius
	local awayFromCapital = (pos - Layout.AurelionCenter).Unit
	origins[hold.id] = CFrame.lookAt(pos, pos + awayFromCapital)
end

function Layout.HoldOrigin(holdId: string): CFrame
	local cf = origins[holdId]
	assert(cf, "Unknown Hold " .. holdId)
	return cf
end

-- Where players of this Hold appear (in the square, facing the Calling stage).
function Layout.HoldSpawn(holdId: string): CFrame
	return Layout.HoldOrigin(holdId) * CFrame.new(0, 4, 47)
end

-- Rough radius of a Hold's built area, for "which Hold am I in" checks.
Layout.HoldRadius = 420

function Layout.NearestHold(position: Vector3): (string?, number)
	local best: string? = nil
	local bestDist = math.huge
	for id, cf in origins do
		local d = (cf.Position - position).Magnitude
		if d < bestDist then
			best, bestDist = id, d
		end
	end
	return best, bestDist
end

return Layout
