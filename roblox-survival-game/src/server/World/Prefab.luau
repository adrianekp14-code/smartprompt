--!strict
-- Prefab: build a structure once as a template, then stamp out clones.
--
-- The Holds are a planned, repetitive dystopia: the same tenement, the same barracks, the same
-- lamp, everywhere. So each archetype is built ONE time (at the origin, front facing +Z) and every
-- placement is a Clone() moved into place. Per-copy variety is applied after cloning:
--   * parts with attribute Role = "Accent" take the Hold's accent colour
--   * parts with Role = "Window" are lit or dark (seeded per copy)
--   * parts with Role = "Sign" get text from `signs[part.Name]`
-- Change a template once and every copy in every Hold changes with it.

local Build = require(script.Parent.Build)

local Prefab = {}

export type Builder = (model: Model) -> ()

export type PlaceOptions = {
	accent: Color3?,
	litChance: number?, -- 0..1, default 0.55
	boardedChance: number?, -- 0..1 share of windows boarded up with planks
	seed: number?,
	signs: { [string]: string }?,
	name: string?,
}

local templates: { [string]: Model } = {}

-- Forget all templates (call before a full rebuild so edited builders take effect).
function Prefab.Clear()
	for _, m in templates do
		m:Destroy()
	end
	table.clear(templates)
end

function Prefab.Template(key: string, builder: Builder): Model
	local existing = templates[key]
	if existing then
		return existing
	end
	local m = Instance.new("Model")
	m.Name = key
	builder(m)
	m.WorldPivot = CFrame.new()
	templates[key] = m
	return m
end

local WINDOW_LIT = Color3.fromRGB(122, 80, 44)
local WINDOW_DARK = Color3.fromRGB(26, 28, 31)

function Prefab.Place(key: string, builder: Builder, parent: Instance, cf: CFrame, opts: PlaceOptions?): Model
	local template = Prefab.Template(key, builder)
	local o: PlaceOptions = opts or {}
	local copy = template:Clone()
	copy.Name = o.name or key
	local rng = Random.new(o.seed or 1)
	local lit = o.litChance or 0.55
	for _, d in copy:GetDescendants() do
		if d:IsA("BasePart") then
			local role = d:GetAttribute("Role")
			if role == "Accent" and o.accent then
				Build.setColor(d, o.accent)
			elseif role == "Window" then
				local roll = rng:NextNumber()
				if roll < (o.boardedChance or 0) then
					d.Material = Enum.Material.WoodPlanks
					Build.setColor(d, Color3.fromRGB(78, 64, 50))
					d.Transparency = 0
				elseif rng:NextNumber() < lit then
					d.Material = Enum.Material.Neon
					-- slight variation in warmth, like different bulbs behind dirty glass
					d.Color = WINDOW_LIT:Lerp(Color3.fromRGB(92, 82, 66), rng:NextNumber() * 0.5)
					d.Transparency = 0.1
				else
					d.Material = Enum.Material.Glass
					d.Color = WINDOW_DARK
					d.Transparency = 0.05
				end
			elseif role == "Sign" and o.signs then
				local text = o.signs[d.Name]
				local label = d:FindFirstChildWhichIsA("SurfaceGui")
				local tl = label and label:FindFirstChildWhichIsA("TextLabel")
				if text and tl then
					tl.Text = text
				elseif tl and not text then
					tl.Text = ""
				end
			end
		end
	end
	copy:PivotTo(cf)
	copy.Parent = parent
	return copy
end

-- Stable key for a builder parameterised by a few options.
function Prefab.Key(name: string, parts: { any }): string
	local out = { name }
	for _, v in parts do
		table.insert(out, tostring(v))
	end
	return table.concat(out, "_")
end

return Prefab
