--!strict
-- Outfits: the 12 Tithe outfits chosen in the Styling Suite. Purely cosmetic.
-- An alliance picks one outfit together; each member also wears their alliance's colour as a band.

export type Outfit = {
	id: number,
	name: string,
	blurb: string,
	primary: Color3, -- torso and arms
	secondary: Color3, -- legs
	trim: Color3, -- gear accents
	hood: boolean,
	pauldrons: boolean,
	cape: boolean,
	sash: boolean,
	mask: boolean,
	belt: boolean,
	gauntlets: boolean,
}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local function o(id: number, name: string, blurb: string, p: Color3, s: Color3, t: Color3, parts: { string }): Outfit
	local set: { [string]: boolean } = {}
	for _, k in parts do
		set[k] = true
	end
	return {
		id = id, name = name, blurb = blurb, primary = p, secondary = s, trim = t,
		hood = set.hood == true, pauldrons = set.pauldrons == true, cape = set.cape == true, sash = set.sash == true,
		mask = set.mask == true, belt = set.belt == true, gauntlets = set.gauntlets == true,
	}
end

local list: { Outfit } = {
	o(1, "Forest Stalker", "Moss and bark. Made to vanish between trees.", rgb(70, 92, 56), rgb(52, 60, 44), rgb(120, 104, 70), { "hood", "belt", "gauntlets" }),
	o(2, "Ash Runner", "Grey as the storm. Light and quick.", rgb(120, 118, 114), rgb(70, 68, 66), rgb(200, 196, 186), { "mask", "belt" }),
	o(3, "Ember Guard", "Lacquered red plates for a fighter who stands their ground.", rgb(150, 44, 36), rgb(60, 32, 30), rgb(212, 170, 70), { "pauldrons", "belt", "gauntlets" }),
	o(4, "River Shade", "Slate blue, made for water and stone.", rgb(60, 86, 110), rgb(40, 52, 66), rgb(140, 180, 200), { "hood", "sash" }),
	o(5, "Gilded Favourite", "The capital's darling. Sponsors love gold.", rgb(226, 190, 90), rgb(240, 232, 214), rgb(255, 255, 255), { "cape", "pauldrons", "sash" }),
	o(6, "Night Wolf", "Black on black. Nobody sees you coming.", rgb(28, 28, 32), rgb(20, 20, 24), rgb(90, 90, 100), { "hood", "mask", "gauntlets" }),
	o(7, "Hold Pride", "Work clothes, worn with pride. The crowd notices.", rgb(112, 88, 66), rgb(64, 52, 44), rgb(176, 96, 48), { "belt", "sash" }),
	o(8, "Lime Spectacle", "Acid lime. Impossible to miss, impossible to forget.", rgb(150, 190, 60), rgb(30, 30, 34), rgb(200, 60, 140), { "cape", "pauldrons" }),
	o(9, "Magenta Storm", "Bubblegum armour for a Champion who wants the cameras.", rgb(200, 60, 140), rgb(60, 20, 54), rgb(150, 190, 60), { "pauldrons", "mask", "belt" }),
	o(10, "Desert Wanderer", "Sand and sun-bleached linen.", rgb(196, 170, 120), rgb(150, 126, 88), rgb(110, 70, 40), { "hood", "sash", "belt" }),
	o(11, "Steel Sentinel", "Brushed steel plates. Heavy, proud, loud.", rgb(150, 154, 160), rgb(80, 82, 88), rgb(40, 40, 44), { "pauldrons", "gauntlets", "belt", "mask" }),
	o(12, "Phantom Silk", "White silk and a long cape. Elegant and eerie.", rgb(236, 232, 226), rgb(210, 206, 200), rgb(120, 60, 200), { "cape", "hood", "sash" }),
}

-- Alliance band colours (one per alliance, in order of forming).
local ALLIANCE_COLORS: { Color3 } = {
	rgb(40, 220, 200), rgb(255, 140, 60), rgb(130, 70, 220), rgb(255, 230, 90), rgb(70, 160, 255), rgb(255, 80, 110),
	rgb(120, 230, 120), rgb(240, 240, 240), rgb(200, 120, 255), rgb(255, 180, 200), rgb(160, 120, 80), rgb(90, 90, 100),
}

local Outfits = {}

Outfits.List = list

function Outfits.Get(id: unknown): Outfit?
	if type(id) == "number" and list[id] then
		return list[id]
	end
	return nil
end

function Outfits.AllianceColor(index: number): Color3
	return ALLIANCE_COLORS[(index - 1) % #ALLIANCE_COLORS + 1]
end

return Outfits
