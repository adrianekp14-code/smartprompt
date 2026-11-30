--!strict
-- Styling: each alliance gathers at its vanity booth and chooses one Tithe outfit together.
-- Any member can pick; the choice applies to every member at once (the last pick wins).
-- Everyone also wears their alliance's colour as an arm band. Bots' alliances pick for them.

local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Outfits = require(Shared.Outfits)
local Remotes = require(Shared.Remotes)

local World = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("World")
local OutfitGear = require(World.Capital.OutfitGear)

local Bodies = require(script.Parent.Bodies)
local Training = require(script.Parent.Training)

type Champion = Bodies.Champion

local Styling = {}

local rng = Random.new()

local function personal(c: Champion, payload: { [string]: any })
	if c.player then
		Remotes.Event("PersonalNews"):FireClient(c.player, payload)
	end
end

function Styling.Dress(c: Champion, allianceIndex: number)
	local model = Bodies.Model(c)
	local outfit = Outfits.Get(c.outfit) or Outfits.List[7]
	if model then
		OutfitGear.Apply(model, outfit, Outfits.AllianceColor(allianceIndex))
	end
end

function Styling.Run(world: any, roster: { Champion })
	local info = world.styling
	-- Number the alliances in a stable order and give each a booth
	local order: { number } = {}
	local seen: { [number]: number } = {}
	for _, c in roster do
		if not seen[c.alliance] then
			table.insert(order, c.alliance)
			seen[c.alliance] = #order
		end
	end
	for slot, id in order do
		local members = Training.AllianceMembers(roster, id)
		local booth: CFrame = info.booths[(slot - 1) % #info.booths + 1]
		local hasPlayer = false
		for _, m in members do
			if m.player then
				hasPlayer = true
			end
		end
		local pick = if hasPlayer then 7 else rng:NextInteger(1, #Outfits.List)
		local names = {}
		for _, m in members do
			table.insert(names, m.name)
		end
		for k, m in members do
			m.outfit = pick
			Bodies.Place(m, booth * CFrame.new((k - (#members + 1) / 2) * 3, 0, 0), m.player == nil)
			Styling.Dress(m, slot)
			personal(m, { kind = "booth", booth = (slot - 1) % #info.booths + 1, members = names, outfit = pick })
		end
	end

	local conn = Remotes.Event("ArenaAction").OnServerEvent:Connect(function(player: Player, payload: any)
		if type(payload) ~= "table" or payload.action ~= "outfit" then
			return
		end
		local c = Bodies.ByPlayer(roster, player)
		local outfit = Outfits.Get(payload.id)
		if not c or not outfit then
			return
		end
		local slot = seen[c.alliance]
		for _, m in Training.AllianceMembers(roster, c.alliance) do
			m.outfit = outfit.id
			Styling.Dress(m, slot)
			personal(m, { kind = "outfit", outfit = outfit.id, by = c.name })
		end
	end)

	local endsAt = Workspace:GetServerTimeNow() + Config.Arena.StylingSeconds
	Remotes.Event("StageNews"):FireAllClients({ phase = "Styling", ends = endsAt })
	task.wait(Config.Arena.StylingSeconds)
	conn:Disconnect()
	Remotes.Event("StageNews"):FireAllClients({ phase = "StylingEnd" })
	-- The alliance colour sticks for the rest of the Tithe
	for _, c in roster do
		c.alliance = seen[c.alliance] or c.alliance
	end
end

return Styling
