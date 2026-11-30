--!strict
-- Bodies: shared helpers for positioning Champions (players' characters and bot models).

local Players = game:GetService("Players")

local Bodies = {}

export type Champion = {
	name: string,
	hold: string,
	gender: string,
	player: Player?,
	bot: Model?,
	userId: number?,
	tithes: number,
	-- filled in during the Arena flow
	rating: number,
	edge: string?,
	alliance: number,
	outfit: number,
	drills: { [string]: number }, -- best score per station (0-100)
	assessment: number, -- 0-100
}

function Bodies.Model(c: Champion): Model?
	return if c.player then c.player.Character else c.bot
end

function Bodies.Root(c: Champion): BasePart?
	local model = Bodies.Model(c)
	local root = model and model:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

-- Put a Champion's feet on `cf` (a surface point). anchored = hold them there.
function Bodies.Place(c: Champion, cf: CFrame, anchored: boolean?)
	local root = Bodies.Root(c)
	if not root then
		return
	end
	local model = root.Parent :: Model
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local lift = if humanoid then humanoid.HipHeight + root.Size.Y / 2 else 3
	root.Anchored = anchored ~= false
	root.CFrame = cf * CFrame.new(0, lift, 0)
	if anchored == false then
		root.AssemblyLinearVelocity = Vector3.zero
	end
end

function Bodies.Release(c: Champion)
	local root = Bodies.Root(c)
	if root then
		root.Anchored = false
	end
end

function Bodies.ByPlayer(roster: { Champion }, player: Player): Champion?
	for _, c in roster do
		if c.player == player then
			return c
		end
	end
	return nil
end

function Bodies.ByUserId(roster: { Champion }, userId: number): Champion?
	for _, c in roster do
		if c.userId == userId or (c.player and c.player.UserId == userId) then
			return c
		end
	end
	return nil
end

function Bodies.IsReal(c: Champion): boolean
	return c.player ~= nil and c.player.Parent == Players
end

return Bodies
