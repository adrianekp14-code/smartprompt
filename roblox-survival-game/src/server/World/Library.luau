--!strict
-- Library: the reusable asset library (trees, bushes, plants, rocks, garbage, street clutter).
-- 50 variants per category. Each variant is generated once into a Prefab template and cloned
-- wherever it is used: in every Hold, in the arena, in the capital stages.
--
--   Library.Place("Tree", 12, parent, cframe)              -- a specific variant
--   Library.Variants("Tree", { mood = "dead" })              -- variant numbers matching tags
--   Library.Scatter(parent, "Plant", { ... })               -- fill an area
--   Library.Showcase(parent, origin)                         -- gallery of everything (Studio)
--
-- Variants are deterministic: variant 12 is always the same tree, so maps stay stable.

local Prefab = require(script.Parent.Prefab)
local Build = require(script.Parent.Build)
local Kit = require(script.Parent.Assets.Kit)

type Meta = Kit.Meta
type Generator = { Count: number, Build: (m: Model, v: number, rng: Random) -> Meta }

local GENERATORS: { [string]: Generator } = {
	Tree = require(script.Parent.Assets.Trees),
	Bush = require(script.Parent.Assets.Bushes),
	Plant = require(script.Parent.Assets.Plants),
	Rock = require(script.Parent.Assets.Rocks),
	Garbage = require(script.Parent.Assets.Garbage),
	Clutter = require(script.Parent.Assets.Clutter),
	Citizen = require(script.Parent.Assets.Citizens),
}

local Library = {}

Library.Categories = { "Tree", "Bush", "Plant", "Rock", "Garbage", "Clutter", "Citizen" }

-- Gallery spacing per category (studs between variants).
local SPACING: { [string]: number } = { Tree = 34, Bush = 14, Plant = 7, Rock = 16, Garbage = 12, Clutter = 14, Citizen = 7 }

local metaCache: { [string]: Meta } = {}

local function key(category: string, v: number): string
	return "Lib_" .. category .. "_" .. v
end

local function builder(category: string, v: number): Prefab.Builder
	return function(m: Model)
		local gen = GENERATORS[category]
		local meta = gen.Build(m, v, Random.new(v * 7919 + #category * 104729))
		metaCache[key(category, v)] = meta
		for k, value in meta do
			m:SetAttribute(k, value)
		end
		m:SetAttribute("Category", category)
		m:SetAttribute("Variant", v)
	end
end

function Library.Count(category: string): number
	local gen = GENERATORS[category]
	assert(gen, "Unknown library category " .. category)
	return gen.Count
end

-- Tags of a variant (builds its template if needed).
function Library.Meta(category: string, v: number): Meta
	local k = key(category, v)
	if not metaCache[k] then
		Prefab.Template(k, builder(category, v))
	end
	return metaCache[k] or {}
end

-- Variant numbers whose tags match every entry in `filter` (values may be "a|b" alternatives).
function Library.Variants(category: string, filter: { [string]: string }?): { number }
	local out = {}
	for v = 1, Library.Count(category) do
		local meta = Library.Meta(category, v)
		local ok = true
		if filter then
			for k, want in filter do
				local have = meta[k]
				local match = false
				for alt in string.gmatch(want, "[^|]+") do
					if have == alt then
						match = true
					end
				end
				if not match then
					ok = false
					break
				end
			end
		end
		if ok then
			table.insert(out, v)
		end
	end
	return out
end

export type PlaceOptions = { name: string?, accent: Color3? }

function Library.Place(category: string, v: number, parent: Instance, cf: CFrame, opts: PlaceOptions?): Model
	assert(v >= 1 and v <= Library.Count(category), "Variant out of range")
	local o: PlaceOptions = opts or {}
	return Prefab.Place(key(category, v), builder(category, v), parent, cf, { name = o.name or (category .. v), accent = o.accent })
end

export type ScatterOptions = {
	center: CFrame, -- centre of the area, on the ground
	size: Vector2, -- width (X) and depth (Z) of the area
	count: number,
	seed: number?,
	variants: { number }?, -- restrict to these variants (e.g. from Library.Variants)
	spacing: number?, -- minimum distance between items
	avoid: ((Vector3) -> boolean)?, -- return true to reject a local position
	groundY: ((Vector3) -> number)?, -- world-space ground height at a world position
}

-- Scatter `count` items of a category over a rectangle, with random yaw and spacing.
function Library.Scatter(parent: Instance, category: string, o: ScatterOptions): { Model }
	local rng = Random.new(o.seed or 1)
	local pool = o.variants or Library.Variants(category)
	local spacing = o.spacing or 0
	local placed: { Vector3 } = {}
	local out: { Model } = {}
	local tries = 0
	while #out < o.count and tries < o.count * 30 do
		tries += 1
		local lp = Vector3.new(rng:NextNumber(-o.size.X / 2, o.size.X / 2), 0, rng:NextNumber(-o.size.Y / 2, o.size.Y / 2))
		local ok = not (o.avoid and o.avoid(lp))
		if ok and spacing > 0 then
			for _, q in placed do
				if (q - lp).Magnitude < spacing then
					ok = false
					break
				end
			end
		end
		if ok then
			local world = o.center * CFrame.new(lp)
			local y = if o.groundY then o.groundY(world.Position) else world.Position.Y
			local cf = CFrame.new(world.Position.X, y, world.Position.Z) * (o.center - o.center.Position) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
			table.insert(out, Library.Place(category, pool[rng:NextInteger(1, #pool)], parent, cf))
			table.insert(placed, lp)
		end
	end
	return out
end

-- Gallery: every variant of every category in labelled rows (10 per row) on a ground slab.
-- In Studio's Command Bar:  require(game.ServerScriptService.Server.World.Library).Showcase()
function Library.Showcase(parent: Instance?, origin: CFrame?, only: string?): Model
	local root = Instance.new("Model")
	root.Name = "AssetShowcase"
	local base = origin or CFrame.new(0, 0, -6000)
	local z = 0
	for _, category in Library.Categories do
		if only == nil or only == category then
			local s = SPACING[category]
			local rows = math.ceil(Library.Count(category) / 10)
			local folder = Build.model(root, category)
			local depth = rows * s
			Build.part(folder, base * CFrame.new(4.5 * s, -0.5, z + (rows - 1) * s / 2), Vector3.new(10 * s, 1, depth), {
				Material = Enum.Material.Concrete,
				Color = Color3.fromRGB(86, 84, 80),
			})
			for v = 1, Library.Count(category) do
				local col = (v - 1) % 10
				local row = (v - 1) // 10
				local cf = base * CFrame.new(col * s, 0, z + row * s)
				Library.Place(category, v, folder, cf)
				local plate = Build.part(folder, cf * CFrame.new(0, 0.05, s * 0.4), Vector3.new(3, 0.1, 1), {
					Color = Color3.fromRGB(30, 30, 32),
					CanCollide = false,
				})
				Build.sign(plate, Enum.NormalId.Top, category .. " " .. v, { TextColor3 = Color3.fromRGB(220, 214, 200) })
			end
			z += depth + s
		end
	end
	root.Parent = parent or workspace
	return root
end

return Library
