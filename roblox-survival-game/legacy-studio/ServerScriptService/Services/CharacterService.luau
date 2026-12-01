--!strict
-- CharacterService: character creation (name, boy/girl, look), the avatar
-- the player wears in the Holds, nameplates, and spawning in their Hold.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local Config = require(ReplicatedStorage.Shared.Config)
local Holds = require(ReplicatedStorage.Shared.Holds)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local DataService = require(script.Parent.DataService)
local HoldService = require(script.Parent.HoldService)

local CharacterService = {}

local RESPAWN_SECONDS = 4
local lastCall: { [Player]: { [string]: number } } = {}

local function rateLimited(player: Player, action: string, gap: number): boolean
	local now = os.clock()
	local t = lastCall[player] or {}
	lastCall[player] = t
	if t[action] and now - t[action] < gap then
		return true
	end
	t[action] = now
	return false
end

-- NAME -----------------------------------------------------------------
local function cleanName(raw: any): string?
	if type(raw) ~= "string" then
		return nil
	end
	local s = raw:gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
	if #s < Config.Creation.NameMin or #s > Config.Creation.NameMax then
		return nil
	end
	if not s:match("^%a[%a '%-]*$") then
		return nil
	end
	-- Capitalise each word: "mara voss" -> "Mara Voss"
	s = s:gsub("(%a)([%w'%-]*)", function(a, b)
		return a:upper() .. b:lower()
	end)
	return s
end

-- Returns (filteredName?, error?)
local function validateName(player: Player, raw: any): (string?, string?)
	local s = cleanName(raw)
	if not s then
		return nil, ("Use %d-%d letters (spaces, ' and - allowed)."):format(Config.Creation.NameMin, Config.Creation.NameMax)
	end
	local ok, filtered = pcall(function()
		local r = TextService:FilterStringAsync(s, player.UserId, Enum.TextFilterContext.PublicChat)
		return r:GetNonChatStringForBroadcastAsync()
	end)
	if not ok then
		return nil, "Name check is busy, try again."
	end
	if filtered ~= s then
		return nil, "That name isn't allowed."
	end
	return s, nil
end

-- LOOK -----------------------------------------------------------------
local function clampIndex(v: any, list: { any }, default: number): number
	if type(v) == "number" and v == math.floor(v) and v >= 1 and v <= #list then
		return v
	end
	return default
end

function CharacterService.BuildDescription(player: Player, data: { [string]: any }): HumanoidDescription
	local look = data.Profile.Look
	local desc: HumanoidDescription
	local ok, res = pcall(Players.GetHumanoidDescriptionFromUserId, Players, math.max(player.UserId, 1))
	desc = if ok then res else Instance.new("HumanoidDescription")

	if not look.KeepAccessories then
		for _, prop in { "HatAccessory", "HairAccessory", "FaceAccessory", "NeckAccessory", "ShouldersAccessory", "FrontAccessory", "BackAccessory", "WaistAccessory" } do
			(desc :: any)[prop] = ""
		end
		pcall(function()
			desc:SetAccessories({}, true)
		end)
	end
	-- Hold clothes: worn, single-colour work clothes. No capital fashion here.
	desc.Shirt = 0
	desc.Pants = 0
	desc.GraphicTShirt = 0
	local skin = Config.Creation.SkinTones[clampIndex(look.Skin, Config.Creation.SkinTones, 3)]
	local shirt = Config.Creation.ShirtColors[clampIndex(look.Shirt, Config.Creation.ShirtColors, 1)]
	local pants = Config.Creation.PantsColors[clampIndex(look.Pants, Config.Creation.PantsColors, 1)]
	desc.HeadColor = skin
	desc.TorsoColor = shirt
	desc.LeftArmColor = shirt
	desc.RightArmColor = shirt
	desc.LeftLegColor = pants
	desc.RightLegColor = pants
	return desc
end

-- NAMEPLATE ------------------------------------------------------------
local function addNameplate(player: Player, character: Model)
	local head = character:WaitForChild("Head", 10) :: BasePart?
	local hum = character:FindFirstChildOfClass("Humanoid")
	if not head then
		return
	end
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
	local holdId = player:GetAttribute("Hold")
	local def = type(holdId) == "string" and Holds.ById[holdId] or nil

	local bb = Instance.new("BillboardGui")
	bb.Name = "Nameplate"
	bb.Size = UDim2.fromOffset(200, 46)
	bb.StudsOffset = Vector3.new(0, 2.6, 0)
	bb.MaxDistance = 70
	bb.LightInfluence = 0
	bb.AlwaysOnTop = false

	local name = Instance.new("TextLabel")
	name.BackgroundTransparency = 1
	name.Size = UDim2.new(1, 0, 0.6, 0)
	name.Font = Enum.Font.GothamBold
	name.TextScaled = true
	name.TextColor3 = Color3.fromRGB(232, 226, 216)
	name.TextStrokeTransparency = 0.4
	name.Text = player:GetAttribute("RPName") or player.DisplayName
	name.Parent = bb

	local hold = Instance.new("TextLabel")
	hold.BackgroundTransparency = 1
	hold.Position = UDim2.fromScale(0, 0.6)
	hold.Size = UDim2.new(1, 0, 0.4, 0)
	hold.Font = Enum.Font.GothamMedium
	hold.TextScaled = true
	hold.TextColor3 = def and def.Accent:Lerp(Color3.new(1, 1, 1), 0.25) or Color3.fromRGB(160, 160, 160)
	hold.TextStrokeTransparency = 0.5
	hold.Text = def and ("%s \u{00B7} HOLD %s"):format(def.Id:upper(), def.Numeral) or "UNASSIGNED"
	hold.Parent = bb

	bb.Parent = head
end

-- SPAWNING -------------------------------------------------------------
local function placeInHold(player: Player, character: Model)
	local holdId = player:GetAttribute("Hold")
	local cf = HoldService.SpawnCFrame(if type(holdId) == "string" and holdId ~= "" then holdId else Holds.List[1].Id)
	if cf then
		character:PivotTo(cf)
	end
end

local function spawnPlayer(player: Player)
	if not player.Parent then
		return
	end
	local data = DataService.Get(player)
	if not data then
		return
	end
	if data.Created then
		local desc = CharacterService.BuildDescription(player, data)
		player:LoadCharacterWithHumanoidDescription(desc)
	else
		player:LoadCharacter()
	end
end

local function publicProfile(player: Player, data: { [string]: any }): { [string]: any }
	return {
		Created = data.Created,
		Name = data.Profile.Name,
		Gender = data.Profile.Gender,
		Look = data.Profile.Look,
		Hold = data.Hold,
		Marks = data.Marks,
		Rank = data.Rank,
		Offline = DataService.IsOffline(player),
	}
end

function CharacterService.PushProfile(player: Player)
	local data = DataService.Get(player)
	if data then
		Remotes.Event("ProfileUpdated"):FireClient(player, publicProfile(player, data))
	end
end

local function applyAttributes(player: Player, data: { [string]: any })
	player:SetAttribute("Hold", data.Hold)
	player:SetAttribute("RPName", if data.Profile.Name ~= "" then data.Profile.Name else nil)
	player:SetAttribute("Gender", if data.Profile.Gender ~= "" then data.Profile.Gender else nil)
	player:SetAttribute("Rank", data.Rank)
end

-- REMOTES --------------------------------------------------------------
local function onSubmit(player: Player, payload: any): (boolean, string?)
	if rateLimited(player, "Submit", 1.5) then
		return false, "Slow down."
	end
	local data = DataService.Get(player)
	if not data then
		return false, "Still loading your save."
	end
	if data.Created then
		return false, "Your character already exists."
	end
	if type(payload) ~= "table" then
		return false, "Bad request."
	end
	local name, err = validateName(player, payload.Name)
	if not name then
		return false, err
	end
	if not table.find(Config.Creation.Genders, payload.Gender) then
		return false, "Choose boy or girl."
	end
	local look = type(payload.Look) == "table" and payload.Look or {}

	-- Hold: a friend's Hold if offered and chosen, otherwise random.
	local hold = HoldService.PickRandom()
	if type(payload.FriendHold) == "string" then
		for _, opt in HoldService.FriendOptions(player) do
			if opt.Hold == payload.FriendHold then
				hold = opt.Hold
			end
		end
	end

	data.Profile.Name = name
	data.Profile.Gender = payload.Gender
	data.Profile.Look = {
		Skin = clampIndex(look.Skin, Config.Creation.SkinTones, 3),
		Shirt = clampIndex(look.Shirt, Config.Creation.ShirtColors, 1),
		Pants = clampIndex(look.Pants, Config.Creation.PantsColors, 1),
		KeepAccessories = look.KeepAccessories ~= false,
	}
	if data.Hold == "" then
		data.Hold = hold
	end
	data.Created = true
	applyAttributes(player, data)
	task.spawn(DataService.Save, player)
	task.spawn(spawnPlayer, player)
	CharacterService.PushProfile(player)
	return true, data.Hold
end

function CharacterService.Start()
	Players.CharacterAutoLoads = false

	Remotes.Func("SubmitCharacter").OnServerInvoke = onSubmit
	Remotes.Func("PreviewName").OnServerInvoke = function(player: Player, raw: any)
		if rateLimited(player, "PreviewName", 0.6) then
			return nil, nil -- silently ignore spam
		end
		local name, err = validateName(player, raw)
		return name ~= nil, err
	end

	local function onLoaded(player: Player, data: { [string]: any }?)
		if not data or not player.Parent then
			return
		end
		applyAttributes(player, data)

		player.CharacterAdded:Connect(function(character)
			placeInHold(player, character)
			local d = DataService.Get(player)
			if d and d.Created then
				task.spawn(addNameplate, player, character)
			else
				-- unregistered: no name shown until the form is filed
				local hum = character:WaitForChild("Humanoid", 10) :: Humanoid?
				if hum then
					hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
				end
			end
			local hum = character:WaitForChild("Humanoid", 10) :: Humanoid?
			if hum then
				hum.Died:Connect(function()
					task.wait(RESPAWN_SECONDS)
					if player.Character == character then
						spawnPlayer(player)
					end
				end)
			end
		end)

		spawnPlayer(player)
		CharacterService.PushProfile(player)
		if not data.Created then
			Remotes.Event("OpenCreation"):FireClient(player, {
				FriendOptions = HoldService.FriendOptions(player),
			})
		end
	end

	DataService.Loaded:Connect(onLoaded)
	for _, p in Players:GetPlayers() do
		local d = DataService.Get(p)
		if d then
			task.spawn(onLoaded, p, d)
		end
	end
	Players.PlayerRemoving:Connect(function(p)
		lastCall[p] = nil
	end)
end

return CharacterService
