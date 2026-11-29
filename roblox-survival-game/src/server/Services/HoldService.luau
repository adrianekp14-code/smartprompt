--!strict
-- HoldService: random (balanced) Hold assignment and where each Hold's people spawn.

local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Holds = require(Shared.Holds)

local HoldService = {}

local rng = Random.new()

-- Registered players per Hold in this server.
function HoldService.Counts(): { [string]: number }
	local counts: { [string]: number } = {}
	for _, hold in Holds.List do
		counts[hold.id] = 0
	end
	for _, player in Players:GetPlayers() do
		local id = player:GetAttribute("Hold")
		if type(id) == "string" and counts[id] then
			counts[id] += 1
		end
	end
	return counts
end

-- Pick a Hold for a newly registered player.
-- Balanced: random among the Holds with the fewest players here, so a quiet server
-- clusters people together instead of scattering one player per Hold.
function HoldService.PickFor(_player: Player): string
	if not Config.Holds.AssignBalanced then
		return Holds.List[rng:NextInteger(1, #Holds.List)].id
	end
	local counts = HoldService.Counts()
	-- With few players online, prefer Holds that already have someone (but not too many),
	-- so nobody starts alone in an empty Hold when others are online.
	local total = 0
	for _, n in counts do
		total += n
	end
	local candidates: { string } = {}
	if total > 0 and total < #Holds.List * 2 then
		-- Fill up to 2 per Hold before opening a new Hold.
		for id, n in counts do
			if n > 0 and n < 2 then
				table.insert(candidates, id)
			end
		end
	end
	if #candidates == 0 then
		local fewest = math.huge
		for _, n in counts do
			fewest = math.min(fewest, n)
		end
		for id, n in counts do
			if n == fewest then
				table.insert(candidates, id)
			end
		end
	end
	table.sort(candidates) -- deterministic order before the random pick
	return candidates[rng:NextInteger(1, #candidates)]
end

-- If the player joined through a friend's invite and that friend is here, return the friend's Hold.
function HoldService.FriendHold(player: Player): string?
	local ok, joinData = pcall(function()
		return player:GetJoinData()
	end)
	if not ok or type(joinData) ~= "table" then
		return nil
	end
	local referrer = (joinData :: any).ReferredByPlayerId
	if type(referrer) ~= "number" or referrer == 0 then
		return nil
	end
	local friend = Players:GetPlayerByUserId(referrer)
	if not friend then
		return nil
	end
	local id = friend:GetAttribute("Hold")
	if Holds.IsValid(id) then
		return id :: string
	end
	return nil
end

return HoldService
