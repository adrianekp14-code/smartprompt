--!strict
-- The 12 Holds. Order = Hold number (I..XII) and position on the ring.
local Config = require(script.Parent.Config)

export type HoldDef = {
	Id: string,
	Number: number,
	Numeral: string,
	Industry: string,
	Job: string,
	Perk: string,
	Accent: Color3,   -- dulled signature color
	Motto: string,    -- capital propaganda line shown on the Hold's screens
	Center: Vector3,
	Facing: number,   -- yaw (radians); the Hold's "front" faces Aurelion
}

local NUMERALS = { "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI", "XII" }

local raw = {
	{ "Ironvale", "Mines", "Timing-click mining", "+15% max health", Color3.fromRGB(176, 98, 46), "IRON FOR AURELION. PRIDE FOR IRONVALE." },
	{ "Saltmere", "Fishing", "Reel-tension fishing", "Fast swim, starts with a net", Color3.fromRGB(96, 150, 132), "THE SEA PROVIDES. AURELION RECEIVES." },
	{ "Thornwood", "Lumber", "Chop + direct the fall", "Quick barricade", Color3.fromRGB(104, 116, 64), "EVERY TREE A TOWER IN THE CAPITAL." },
	{ "Goldfield", "Grain", "Plant/harvest cycle", "Hunger drains slower", Color3.fromRGB(176, 150, 72), "YOUR HARVEST FEEDS THE FUTURE." },
	{ "Emberforge", "Smithing", "Forge rhythm game", "Repairs gear, sees rarity", Color3.fromRGB(158, 64, 48), "STRIKE TRUE. SERVE TRUE." },
	{ "Loomhaven", "Textiles", "Pattern weaving", "Crafts cloak + bandages", Color3.fromRGB(132, 88, 128), "THREAD BY THREAD, WE ARE BOUND." },
	{ "Voltspring", "Power", "Wire puzzles, tower repair", "Shock traps", Color3.fromRGB(176, 166, 78), "THE CAPITAL SHINES ON YOUR CURRENT." },
	{ "Glasscliff", "Glass/optics", "Glassblowing shapes", "Spyglass, marks nearest enemy", Color3.fromRGB(116, 150, 170), "AURELION SEES ALL. THROUGH YOUR GLASS." },
	{ "Hearthmoor", "Livestock", "Herding", "Tames one arena creature", Color3.fromRGB(140, 106, 74), "TEND THE HERD. KNOW YOUR PLACE." },
	{ "Cogsworth", "Machines", "Assembly line", "Opens locked crates", Color3.fromRGB(150, 120, 90), "A PART IN THE GREAT MACHINE." },
	{ "Mossmarsh", "Medicine", "Herb mixing", "Healing tonics, poison", Color3.fromRGB(82, 120, 88), "HEAL THE HOLDS. HONOR THE CAPITAL." },
	{ "Quarrystone", "Stone", "Block cutting + crane stacking", "Builds walls, climbs faster", Color3.fromRGB(140, 136, 128), "STONE ENDURES. SO SHALL ORDER." },
}

local Holds = {}
Holds.List = {} :: { HoldDef }
Holds.ById = {} :: { [string]: HoldDef }

for i, r in raw do
	local angle = (i - 1) * (math.pi * 2 / #raw)
	local center = Vector3.new(math.sin(angle), 0, math.cos(angle)) * Config.World.HoldRingRadius
	local def: HoldDef = {
		Id = r[1],
		Number = i,
		Numeral = NUMERALS[i],
		Industry = r[2],
		Job = r[3],
		Perk = r[4],
		Accent = r[5],
		Motto = r[6],
		Center = Vector3.new(center.X, Config.World.GroundY, center.Z),
		Facing = angle, -- CFrame.Angles(0, angle, 0).LookVector points at the capital
	}
	table.insert(Holds.List, def)
	Holds.ById[def.Id] = def
end

-- Which Hold's area (if any) contains a world position. Used by the client
-- for "entering Hold" titles and by the server for curfew/zones later.
function Holds.FromPosition(pos: Vector3): HoldDef?
	local half = Config.World.HoldSize / 2 + 40
	for _, h in Holds.List do
		local d = pos - h.Center
		if Vector3.new(d.X, 0, d.Z).Magnitude < half * 1.4 then
			return h
		end
	end
	return nil
end

-- The Hold's local frame: origin at its center, -Z points toward Aurelion.
function Holds.Frame(h: HoldDef): CFrame
	return CFrame.new(h.Center) * CFrame.Angles(0, h.Facing, 0)
end

return Holds
