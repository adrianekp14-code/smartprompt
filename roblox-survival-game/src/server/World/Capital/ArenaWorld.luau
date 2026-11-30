--!strict
-- ArenaWorld: builds everything in the Arena place.
--   * the Send-off Stadium at the origin
--   * the Launch Hall, 80 studs under the arena centre
--   * the arena surface above it (a stand-in until The Hollow is built in build step 4):
--     the lift ring flush with the turf, the Vault's pillar ring, and an engineered forest
--     drawn from the asset library ("too perfect" trees, rocks, flowers)
--
-- Studio Command Bar (edit mode):  require(game.ServerScriptService.Server.World.Capital.ArenaWorld).Build()

local Workspace = game:GetService("Workspace")

local Build = require(script.Parent.Parent.Build)
local Prefab = require(script.Parent.Parent.Prefab)
local Library = require(script.Parent.Parent.Library)
local Stadium = require(script.Parent.Stadium)
local LaunchHall = require(script.Parent.LaunchHall)
local TrainingFacility = require(script.Parent.TrainingFacility)
local StylingSuite = require(script.Parent.StylingSuite)

local ArenaWorld = {}

ArenaWorld.ArenaCenter = CFrame.new(0, 0, 1600)
ArenaWorld.StadiumOrigin = CFrame.new(0, 0, 0)
ArenaWorld.TrainingOrigin = CFrame.new(0, 0, -700)
ArenaWorld.StylingOrigin = CFrame.new(320, 0, -700)

export type World = {
	model: Model,
	stadium: Stadium.Info,
	pods: { LaunchHall.Pod },
	arenaCenter: CFrame,
	training: TrainingFacility.Info,
	styling: StylingSuite.Info,
}

local function surface(parent: Instance, center: CFrame)
	local m = Build.model(parent, "ArenaSurface")
	local at = Build.frame(center)
	local terrain = Workspace.Terrain
	-- Ground: a broad turf bowl with the lift shafts cut through it
	terrain:FillCylinder(at(0, -6, 0), 12, 260, Enum.Material.Grass)
	terrain:FillCylinder(at(0, -6, 0) * CFrame.new(0, 0, 0), 12, 50, Enum.Material.Ground)
	for i = 1, LaunchHall.PODS do
		local a = (i - 1) / LaunchHall.PODS * math.pi * 2
		local p = Vector3.new(math.sin(a) * LaunchHall.RING, 0, math.cos(a) * LaunchHall.RING)
		terrain:FillCylinder(center * CFrame.new(p + Vector3.new(0, -6, 0)), 14, 3.5, Enum.Material.Air)
		-- steel collar flush with the turf around each shaft
		for k = 0, 7 do
			local ka = k / 8 * math.pi * 2
			Build.part(m, center * CFrame.new(p) * CFrame.Angles(0, ka, 0) * CFrame.new(0, -0.15, 3.7), Vector3.new(3, 0.3, 0.6), {
				Material = Enum.Material.DiamondPlate,
				Color = Color3.fromRGB(110, 114, 120),
			})
		end
	end
	-- The Vault (stand-in): a ring of stone pillars round a sunken loot pit
	terrain:FillCylinder(at(0, -3, 0), 6, 14, Enum.Material.Air)
	terrain:FillCylinder(at(0, -6.5, 0), 1, 14, Enum.Material.Cobblestone)
	for i = 0, 11 do
		local a = i / 12 * math.pi * 2
		local pc = at(math.sin(a) * 22, 0, math.cos(a) * 22)
		Build.part(m, pc * CFrame.new(0, 7, 0), Vector3.new(3.2, 14, 3.2), { Material = Enum.Material.Limestone, Color = Color3.fromRGB(190, 184, 170) })
		Build.part(m, pc * CFrame.new(0, 14.4, 0), Vector3.new(4.2, 0.8, 4.2), { Material = Enum.Material.Limestone, Color = Color3.fromRGB(176, 170, 156) })
	end
	-- Engineered nature: a "too perfect" forest of manicured and healthy trees, plus rocks and flowers
	local trees = Library.Variants("Tree", { mood = "healthy|manicured" })
	local rocks = Library.Variants("Rock", { tone = "grey" })
	local flowers = Library.Variants("Plant", { type = "flowers|grass|fern" })
	local function outside(r: number): (Vector3) -> boolean
		return function(p: Vector3): boolean
			return p.Magnitude < r
		end
	end
	Library.Scatter(m, "Tree", { center = center, size = Vector2.new(420, 420), count = 70, seed = 11, variants = trees, spacing = 18, avoid = outside(80) })
	Library.Scatter(m, "Rock", { center = center, size = Vector2.new(380, 380), count = 24, seed = 12, variants = rocks, spacing = 20, avoid = outside(64) })
	Library.Scatter(m, "Plant", { center = center, size = Vector2.new(300, 300), count = 70, seed = 13, variants = flowers, spacing = 5, avoid = outside(30) })
end

function ArenaWorld.Build(): World
	local existing = Workspace:FindFirstChild("ArenaWorld")
	if existing then
		existing:Destroy()
	end
	Prefab.Clear()
	Workspace.Terrain:Clear()
	local root = Instance.new("Model")
	root.Name = "ArenaWorld"
	root.Parent = Workspace
	local stadium = Stadium.Build(root, ArenaWorld.StadiumOrigin)
	local hallOrigin = ArenaWorld.ArenaCenter * CFrame.new(0, -LaunchHall.RISE, 0)
	local pods = LaunchHall.Build(root, hallOrigin)
	surface(root, ArenaWorld.ArenaCenter)
	local training = TrainingFacility.Build(root, ArenaWorld.TrainingOrigin)
	local styling = StylingSuite.Build(root, ArenaWorld.StylingOrigin)
	return { model = root, stadium = stadium, pods = pods, arenaCenter = ArenaWorld.ArenaCenter, training = training, styling = styling }
end

return ArenaWorld
