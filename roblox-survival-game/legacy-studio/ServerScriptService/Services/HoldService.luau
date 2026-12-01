--!strict
-- HoldService: Hold assignment and where players spawn.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Holds = require(ReplicatedStorage.Shared.Holds)

local HoldService = {}

local function holdsFolder(): Instance?
	local realm = workspace:FindFirstChild("Realm")
	return realm and realm:FindFirstChild("Holds")
end

function HoldService.IsBuilt(holdId: string): boolean
	local f = holdsFolder()
	local m = f and f:FindFirstChild(holdId)
	return m ~= nil and m:FindFirstChild("SpawnPoints") ~= nil
end

function HoldService.CountInServer(holdId: string): number
	local n = 0
	for _, p in Players:GetPlayers() do
		if p:GetAttribute("Hold") == holdId then
			n += 1
		end
	end
	return n
end

-- Random Hold, weighted toward Holds with fewer players in this server so
-- the server's Holds stay balanced (every Hold needs people for the Calling).
function HoldService.PickRandom(): string
	local weights = {}
	local total = 0
	for _, h in Holds.List do
		local w = 1 / (1 + HoldService.CountInServer(h.Id)) ^ 2
		weights[h.Id] = w
		total += w
	end
	local r = math.random() * total
	for _, h in Holds.List do
		r -= weights[h.Id]
		if r <= 0 then
			return h.Id
		end
	end
	return Holds.List[1].Id
end

-- Friends in this server (or the friend whose invite brought them here)
-- whose Hold this player may join instead of a random one.
function HoldService.FriendOptions(player: Player): { { Name: string, Hold: string } }
	local options = {}
	local seen = {}
	local referrer: number? = nil
	pcall(function()
		local jd = player:GetJoinData()
		referrer = jd and jd.ReferredByPlayerId
	end)
	for _, other in Players:GetPlayers() do
		local hold = other:GetAttribute("Hold")
		if other ~= player and type(hold) == "string" and hold ~= "" and not seen[hold] then
			local isFriend = other.UserId == referrer
			if not isFriend then
				local ok, res = pcall(player.IsFriendsWith, player, other.UserId)
				isFriend = ok and res
			end
			if isFriend then
				seen[hold] = true
				table.insert(options, { Name = other:GetAttribute("RPName") or other.DisplayName, Hold = hold })
			end
		end
	end
	return options
end

-- A spawn CFrame inside the player's Hold. While some Holds are not built
-- yet, players from those Holds temporarily appear in the first built one.
function HoldService.SpawnCFrame(holdId: string): CFrame?
	local f = holdsFolder()
	if not f then
		return nil
	end
	local model = f:FindFirstChild(holdId)
	if not (model and model:FindFirstChild("SpawnPoints")) then
		for _, h in Holds.List do
			local m = f:FindFirstChild(h.Id)
			if m and m:FindFirstChild("SpawnPoints") then
				model = m
				break
			end
		end
	end
	if not model then
		return nil
	end
	local points = (model :: Instance):FindFirstChild("SpawnPoints") :: Instance
	local list = points:GetChildren()
	if #list == 0 then
		return nil
	end
	local p = list[math.random(1, #list)] :: BasePart
	return p.CFrame + Vector3.new(math.random(-3, 3), 3.5, math.random(-3, 3))
end

return HoldService
