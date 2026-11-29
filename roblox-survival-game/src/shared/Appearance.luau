--!strict
-- Character appearance options. Shared so the creator UI and the server agree on the choices.
-- Every choice is stored as a small integer index and validated on the server.

export type Gender = "Boy" | "Girl"

export type Appearance = {
	skin: number,
	hair: number, -- 1 = your avatar's hair, 2 = cropped (none)
	face: number, -- 1 = your avatar's face, 2 = plain
	headwear: number,
	uniform: number,
	height: number,
}

export type UniformOption = { name: string, shirt: Color3, trousers: Color3 }

local Appearance = {}

Appearance.SkinTones = {
	Color3.fromRGB(255, 224, 196),
	Color3.fromRGB(241, 196, 160),
	Color3.fromRGB(224, 172, 128),
	Color3.fromRGB(198, 140, 98),
	Color3.fromRGB(165, 108, 72),
	Color3.fromRGB(132, 84, 56),
	Color3.fromRGB(100, 64, 44),
	Color3.fromRGB(70, 46, 34),
}

Appearance.HairOptions = { "Your avatar's hair", "Cropped" }
Appearance.FaceOptions = { "Your avatar's face", "Plain" }
Appearance.HeadwearOptions = { "None", "Flat cap", "Work helmet", "Headscarf", "Goggles" }

-- Hold-issued work clothes. Drab on purpose: the capital decides what colour you wear.
Appearance.Uniforms = {
	{ name = "Ash", shirt = Color3.fromRGB(112, 108, 102), trousers = Color3.fromRGB(58, 56, 54) },
	{ name = "Soot", shirt = Color3.fromRGB(62, 60, 60), trousers = Color3.fromRGB(38, 37, 38) },
	{ name = "Rust", shirt = Color3.fromRGB(122, 78, 56), trousers = Color3.fromRGB(64, 52, 44) },
	{ name = "Olive", shirt = Color3.fromRGB(92, 96, 70), trousers = Color3.fromRGB(54, 52, 42) },
	{ name = "Canvas", shirt = Color3.fromRGB(150, 138, 112), trousers = Color3.fromRGB(70, 64, 56) },
}

Appearance.Heights = {
	{ name = "Short", scale = 0.92 },
	{ name = "Average", scale = 1.0 },
	{ name = "Tall", scale = 1.06 },
}

Appearance.Genders = { "Boy", "Girl" }

function Appearance.Default(): Appearance
	return { skin = 3, hair = 1, face = 1, headwear = 1, uniform = 1, height = 2 }
end

local function validIndex(value: unknown, count: number): boolean
	return type(value) == "number" and value == math.floor(value) and value >= 1 and value <= count
end

-- Returns a clean copy if `raw` is a valid appearance table, else nil.
function Appearance.Sanitize(raw: unknown): Appearance?
	if type(raw) ~= "table" then
		return nil
	end
	local t = raw :: { [any]: any }
	if
		validIndex(t.skin, #Appearance.SkinTones)
		and validIndex(t.hair, #Appearance.HairOptions)
		and validIndex(t.face, #Appearance.FaceOptions)
		and validIndex(t.headwear, #Appearance.HeadwearOptions)
		and validIndex(t.uniform, #Appearance.Uniforms)
		and validIndex(t.height, #Appearance.Heights)
	then
		return {
			skin = t.skin,
			hair = t.hair,
			face = t.face,
			headwear = t.headwear,
			uniform = t.uniform,
			height = t.height,
		}
	end
	return nil
end

function Appearance.IsGender(value: unknown): boolean
	return value == "Boy" or value == "Girl"
end

return Appearance
