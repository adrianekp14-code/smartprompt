--!strict
-- The 12 Holds. Order sets their position on the ring around Aurelion.

export type HoldInfo = {
	id: string,
	name: string,
	numeral: string,
	index: number,
	industry: string,
	accent: Color3,
	perk: string,
	motto: string,
}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local list: { HoldInfo } = {
	{ id = "Ironvale", name = "Ironvale", numeral = "I", index = 1, industry = "Mines", accent = rgb(176, 96, 48), perk = "+15% max health", motto = "Deep veins, strong backs." },
	{ id = "Saltmere", name = "Saltmere", numeral = "II", index = 2, industry = "Fishing", accent = rgb(108, 150, 132), perk = "Fast swim, starts with a net", motto = "The tide gives. The tide takes." },
	{ id = "Thornwood", name = "Thornwood", numeral = "III", index = 3, industry = "Lumber", accent = rgb(96, 112, 64), perk = "Quick barricade", motto = "Every tree falls for the capital." },
	{ id = "Goldfield", name = "Goldfield", numeral = "IV", index = 4, industry = "Grain", accent = rgb(176, 150, 82), perk = "Hunger drains slower", motto = "We feed the shining city." },
	{ id = "Emberforge", name = "Emberforge", numeral = "V", index = 5, industry = "Smithing", accent = rgb(156, 60, 42), perk = "Repairs gear, sees rarity", motto = "Struck, tempered, true." },
	{ id = "Loomhaven", name = "Loomhaven", numeral = "VI", index = 6, industry = "Textiles", accent = rgb(118, 96, 134), perk = "Crafts cloak + bandages", motto = "One thread, one nation." },
	{ id = "Voltspring", name = "Voltspring", numeral = "VII", index = 7, industry = "Power", accent = rgb(72, 122, 154), perk = "Shock traps", motto = "Our current lights Aurelion." },
	{ id = "Glasscliff", name = "Glasscliff", numeral = "VIII", index = 8, industry = "Glass/optics", accent = rgb(150, 176, 182), perk = "Spyglass, marks nearest enemy", motto = "Clear eyes for the capital." },
	{ id = "Hearthmoor", name = "Hearthmoor", numeral = "IX", index = 9, industry = "Livestock", accent = rgb(142, 104, 76), perk = "Tames one arena creature", motto = "The herd endures." },
	{ id = "Cogsworth", name = "Cogsworth", numeral = "X", index = 10, industry = "Machines", accent = rgb(152, 128, 70), perk = "Opens locked crates", motto = "Every part in its place." },
	{ id = "Mossmarsh", name = "Mossmarsh", numeral = "XI", index = 11, industry = "Medicine", accent = rgb(80, 112, 94), perk = "Healing tonics, poison", motto = "What grows in the dark, heals." },
	{ id = "Quarrystone", name = "Quarrystone", numeral = "XII", index = 12, industry = "Stone", accent = rgb(150, 140, 124), perk = "Builds walls, climbs faster", motto = "We raise the capital's walls." },
}

local byId: { [string]: HoldInfo } = {}
for _, hold in list do
	byId[hold.id] = hold
end

local Holds = {}

Holds.List = list

function Holds.Get(id: string): HoldInfo?
	return byId[id]
end

function Holds.IsValid(id: unknown): boolean
	return type(id) == "string" and byId[id] ~= nil
end

return Holds
