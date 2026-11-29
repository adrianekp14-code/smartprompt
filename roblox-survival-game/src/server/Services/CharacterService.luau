--!strict
-- CharacterService: registration (name, boy/girl, look), Hold assignment, spawning,
-- the worker look (HumanoidDescription + part-built headwear) and nameplates.
--
-- Players.CharacterAutoLoads is off. The server decides when and where a character spawns:
--   not registered -> the Intake registry room (character creator)
--   registered     -> their Hold's square

local Players = game:GetService("Players")
local TextService = game:GetService("TextService")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Holds = require(Shared.Holds)
local Layout = require(Shared.Layout)
local Appearance = require(Shared.Appearance)
local Remotes = require(Shared.Remotes)

local DataService = require(script.Parent.DataService)
local HoldService = require(script.Parent.HoldService)
local RateLimit = require(script.Parent.Parent.Util.RateLimit)

local CharacterService = {}

local baseDescriptions: { [Player]: HumanoidDescription } = {}
local previewLimiter = RateLimit.new(Config.Character.PreviewRateLimitPerSecond, 4)
local submitLimiter = RateLimit.new(1, 2)
local previewAppearance: { [Player]: Appearance.Appearance } = {}

------------------------------------------------------------------------
-- Names

-- Returns the cleaned name, or nil + a message for the player.
local function validateName(player: Player, raw: unknown): (string?, string?)
	if type(raw) ~= "string" then
		return nil, "Enter a name."
	end
	local name = raw:gsub("^%s+", ""):gsub("%s+$", ""):gsub("%s+", " ")
	if #name < Config.Character.NameMinLength or #name > Config.Character.NameMaxLength then
		return nil,
			("Names must be %d-%d letters."):format(Config.Character.NameMinLength, Config.Character.NameMaxLength)
	end
	if not name:match(Config.Character.NamePattern) or name:find("[%-' ][%-' ]") then
		return nil, "Use letters only (spaces, hyphens and apostrophes between letters are fine)."
	end
	-- Capitalise each word: "ada bell" -> "Ada Bell"
	local words = {}
	for word in name:gmatch("%S+") do
		table.insert(words, word:sub(1, 1):upper() .. word:sub(2):lower())
	end
	name = table.concat(words, " ")

	-- Roblox text filtering: names are shown to everyone, so filter for broadcast.
	local ok, filtered = pcall(function()
		local result = TextService:FilterStringAsync(name, player.UserId, Enum.TextFilterContext.PublicChat)
		return result:GetNonChatStringForBroadcastAsync()
	end)
	if not ok then
		return nil, "The registry is busy. Try again in a moment."
	end
	if filtered ~= name then
		return nil, "That name isn't allowed. Try another."
	end
	return name, nil
end

------------------------------------------------------------------------
-- Look

local function getBaseDescription(player: Player): HumanoidDescription
	local cached = baseDescriptions[player]
	if cached then
		return cached
	end
	local ok, desc = pcall(function()
		return Players:GetHumanoidDescriptionFromUserId(math.max(player.UserId, 1))
	end)
	local base = if ok and desc then desc else Instance.new("HumanoidDescription")
	baseDescriptions[player] = base
	return base
end

local RIGID_ACCESSORY_FIELDS =
	{ "HatAccessory", "BackAccessory", "FaceAccessory", "FrontAccessory", "NeckAccessory", "ShouldersAccessory", "WaistAccessory" }

-- The worker look: the player's own head/hair/face if they choose, everything else Hold-issued.
function CharacterService.BuildDescription(player: Player, look: Appearance.Appearance): HumanoidDescription
	local base = getBaseDescription(player)
	local desc = Instance.new("HumanoidDescription")

	local skin = Appearance.SkinTones[look.skin]
	local uniform = Appearance.Uniforms[look.uniform]
	desc.HeadColor = skin
	desc.TorsoColor = uniform.shirt
	desc.LeftArmColor = uniform.shirt
	desc.RightArmColor = uniform.shirt
	desc.LeftLegColor = uniform.trousers
	desc.RightLegColor = uniform.trousers

	-- Plain blocky body: no bundles, clothing, emotes-as-outfits or layered clothing.
	desc.Shirt = 0
	desc.Pants = 0
	desc.GraphicTShirt = 0
	for _, field in RIGID_ACCESSORY_FIELDS do
		(desc :: any)[field] = ""
	end

	if look.hair == 1 then
		desc.HairAccessory = base.HairAccessory
	else
		desc.HairAccessory = ""
	end
	if look.face == 1 then
		desc.Face = base.Face
	else
		desc.Face = 0
	end

	local scale = Appearance.Heights[look.height].scale
	desc.HeightScale = scale
	desc.WidthScale = 1
	desc.DepthScale = 1
	desc.HeadScale = 1
	desc.BodyTypeScale = 0
	desc.ProportionScale = 0
	return desc
end

local function weld(a: BasePart, b: BasePart)
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = b
	w.Parent = b
end

local function gear(parent: Instance, head: BasePart, offset: CFrame, size: Vector3, props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Name = "Gear"
	p.Size = size
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.Anchored = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		(p :: any)[k] = v
	end
	p.CFrame = head.CFrame * offset
	p.Parent = parent
	weld(head, p)
	return p
end

-- Headwear and the Hold armband are simple welded parts (no catalog assets needed).
local function dressCharacter(character: Model, look: Appearance.Appearance, holdId: string?)
	local old = character:FindFirstChild("WorkerGear")
	if old then
		old:Destroy()
	end
	local head = character:FindFirstChild("Head")
	if not (head and head:IsA("BasePart")) then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "WorkerGear"
	folder.Parent = character

	local s = head.Size.Y / 1.2 -- R15 head is ~1.2 tall at scale 1
	local style = look.headwear
	if style == 2 then -- Flat cap
		local capColor = Color3.fromRGB(58, 54, 50)
		local crown = gear(folder, head, CFrame.new(0, 0.5 * s, 0.02 * s), Vector3.new(1.32, 0.34, 1.3) * s, {
			Color = capColor,
			Material = Enum.Material.Fabric,
		})
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = crown
		gear(folder, head, CFrame.new(0, 0.4 * s, -0.62 * s) * CFrame.Angles(math.rad(-8), 0, 0), Vector3.new(1.1, 0.08, 0.5) * s, {
			Color = capColor,
			Material = Enum.Material.Fabric,
		})
	elseif style == 3 then -- Work helmet with lamp
		local shell = gear(folder, head, CFrame.new(0, 0.42 * s, 0), Vector3.new(1.4, 0.8, 1.4) * s, {
			Color = Color3.fromRGB(150, 120, 52),
			Material = Enum.Material.SmoothPlastic,
		})
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Scale = Vector3.new(1, 0.9, 1)
		mesh.Parent = shell
		gear(folder, head, CFrame.new(0, 0.2 * s, 0) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(0.07, 1.56, 1.56) * s, {
			Color = Color3.fromRGB(130, 104, 46),
			Shape = Enum.PartType.Cylinder,
		})
		local lamp = gear(folder, head, CFrame.new(0, 0.48 * s, -0.68 * s), Vector3.new(0.28, 0.28, 0.12) * s, {
			Color = Color3.fromRGB(255, 236, 190),
			Material = Enum.Material.Neon,
		})
		local light = Instance.new("SpotLight")
		light.Brightness = 1.4
		light.Range = 26
		light.Angle = 50
		light.Color = Color3.fromRGB(255, 226, 170)
		light.Face = Enum.NormalId.Front
		light.Shadows = false
		light.Parent = lamp
	elseif style == 4 then -- Headscarf
		local scarf = gear(folder, head, CFrame.new(0, 0.3 * s, 0.05 * s), Vector3.new(1.3, 0.9, 1.32) * s, {
			Color = Color3.fromRGB(96, 74, 62),
			Material = Enum.Material.Fabric,
		})
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = scarf
		gear(folder, head, CFrame.new(0, -0.1 * s, 0.68 * s), Vector3.new(0.3, 0.3, 0.3) * s, {
			Color = Color3.fromRGB(86, 66, 56),
			Material = Enum.Material.Fabric,
		})
	elseif style == 5 then -- Goggles on the forehead
		gear(folder, head, CFrame.new(0, 0.32 * s, 0) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(0.12, 1.24, 1.24) * s, {
			Color = Color3.fromRGB(40, 36, 34),
			Material = Enum.Material.Fabric,
			Shape = Enum.PartType.Cylinder,
		})
		for _, x in { -0.24, 0.24 } do
			gear(folder, head, CFrame.new(x * s, 0.34 * s, -0.62 * s) * CFrame.Angles(0, math.rad(90), 0), Vector3.new(0.1, 0.36, 0.36) * s, {
				Color = Color3.fromRGB(120, 92, 54),
				Material = Enum.Material.Metal,
				Shape = Enum.PartType.Cylinder,
			})
			gear(folder, head, CFrame.new(x * s, 0.34 * s, -0.67 * s) * CFrame.Angles(0, math.rad(90), 0), Vector3.new(0.04, 0.28, 0.28) * s, {
				Color = Color3.fromRGB(90, 140, 130),
				Material = Enum.Material.Glass,
				Transparency = 0.3,
				Shape = Enum.PartType.Cylinder,
			})
		end
	end

	-- Hold armband (accent colour) on the left upper arm.
	local hold = if holdId then Holds.Get(holdId) else nil
	local arm = character:FindFirstChild("LeftUpperArm")
	if hold and arm and arm:IsA("BasePart") then
		local band = Instance.new("Part")
		band.Name = "Armband"
		band.Size = Vector3.new(arm.Size.X + 0.06, 0.22, arm.Size.Z + 0.06)
		band.Color = hold.accent
		band.Material = Enum.Material.Fabric
		band.CanCollide = false
		band.CanQuery = false
		band.CanTouch = false
		band.Massless = true
		band.CFrame = arm.CFrame * CFrame.new(0, arm.Size.Y * 0.18, 0)
		band.Parent = folder
		weld(arm, band)
	end
end

------------------------------------------------------------------------
-- Nameplate

local function addNameplate(character: Model, player: Player, displayName: string, holdId: string?)
	local head = character:FindFirstChild("Head")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not (head and humanoid) then
		return
	end
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	local hold = if holdId then Holds.Get(holdId) else nil

	local gui = Instance.new("BillboardGui")
	gui.Name = "Nameplate"
	gui.Size = UDim2.fromOffset(200, 46)
	gui.StudsOffset = Vector3.new(0, 2.6, 0)
	gui.MaxDistance = 70
	gui.LightInfluence = 0
	gui.AlwaysOnTop = false
	gui.ResetOnSpawn = false

	local nameLabel = Instance.new("TextLabel")
	nameLabel.BackgroundTransparency = 1
	nameLabel.Size = UDim2.new(1, 0, 0, 24)
	nameLabel.Font = Enum.Font.GothamBold
	nameLabel.TextScaled = true
	nameLabel.TextColor3 = Color3.fromRGB(232, 226, 216)
	nameLabel.TextStrokeTransparency = 0.4
	nameLabel.Text = displayName
	nameLabel.Parent = gui

	local sub = Instance.new("TextLabel")
	sub.BackgroundTransparency = 1
	sub.Position = UDim2.fromOffset(0, 24)
	sub.Size = UDim2.new(1, 0, 0, 16)
	sub.Font = Enum.Font.Gotham
	sub.TextScaled = true
	sub.TextColor3 = if hold then hold.accent:Lerp(Color3.new(1, 1, 1), 0.35) else Color3.fromRGB(170, 170, 170)
	sub.TextStrokeTransparency = 0.6
	sub.Text = (if hold then hold.name:upper() .. "  ·  " else "") .. "@" .. player.Name
	sub.Parent = gui

	gui.Parent = head
end

------------------------------------------------------------------------
-- Spawning

local function intakeSpawn(): CFrame
	return Layout.IntakeOrigin * CFrame.new(0, 3.5, 0) * CFrame.Angles(0, math.rad(180), 0)
end

local function spawnTarget(profile: DataService.Profile): CFrame
	if profile.registered and Holds.IsValid(profile.hold) then
		local jitter = CFrame.new((math.random() - 0.5) * 28, 0, (math.random() - 0.5) * 3)
		return Layout.HoldSpawn(profile.hold) * jitter
	end
	return intakeSpawn()
end

function CharacterService.Spawn(player: Player)
	local profile = DataService.Get(player)
	if not profile or player.Parent == nil then
		return
	end
	local target = spawnTarget(profile)
	pcall(function()
		player:RequestStreamAroundAsync(target.Position, 10)
	end)
	if not player:IsDescendantOf(Players) then
		return
	end
	local look = if profile.registered then profile.appearance else (previewAppearance[player] or profile.appearance)
	local desc = CharacterService.BuildDescription(player, look)
	local ok, err = pcall(function()
		player:LoadCharacterWithHumanoidDescriptionAsync(desc)
	end)
	if not ok then
		warn("[CharacterService] LoadCharacter failed:", err)
		player:LoadCharacterAsync()
	end
	local character = player.Character
	if not character then
		return
	end
	character:PivotTo(target)

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		humanoid.WalkSpeed = if profile.registered then Config.Character.DefaultWalkSpeed else 0
		humanoid.UseJumpPower = false
		if not profile.registered then
			humanoid.JumpHeight = 0
		end
		humanoid.Died:Once(function()
			task.wait(Players.RespawnTime)
			if player.Parent then
				CharacterService.Spawn(player)
			end
		end)
	end

	if profile.registered then
		dressCharacter(character, profile.appearance, profile.hold)
		addNameplate(character, player, profile.name, profile.hold)
	else
		dressCharacter(character, look, nil)
	end
end

------------------------------------------------------------------------
-- Registration

local function applyAttributes(player: Player, profile: DataService.Profile)
	player:SetAttribute("Registered", profile.registered)
	player:SetAttribute("Hold", if profile.registered then profile.hold else nil)
	player:SetAttribute("TitheName", if profile.registered then profile.name else nil)
	player:SetAttribute("Gender", if profile.registered then profile.gender else nil)
	player:SetAttribute("Marks", profile.marks)
	player:SetAttribute("Rank", Config.Ranks[profile.rank] or Config.Ranks[1])
	player:SetAttribute("ProfileLoaded", true)
end

local function onPreview(player: Player, raw: unknown)
	if not previewLimiter:Allow(player) then
		return
	end
	local profile = DataService.Get(player)
	if not profile or profile.registered then
		return
	end
	local look = Appearance.Sanitize(raw)
	if not look then
		return
	end
	previewAppearance[player] = look
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if character and humanoid then
		local ok = pcall(function()
			humanoid:ApplyDescriptionAsync(CharacterService.BuildDescription(player, look))
		end)
		if ok then
			dressCharacter(character, look, nil)
			character:PivotTo(intakeSpawn())
		end
	end
end

local function onSubmit(player: Player, payload: unknown): { ok: boolean, error: string?, hold: string? }
	if not submitLimiter:Allow(player) then
		return { ok = false, error = "Slow down." }
	end
	local profile = DataService.Get(player)
	if not profile then
		return { ok = false, error = "Your record is still loading." }
	end
	if profile.registered then
		return { ok = false, error = "You are already registered." }
	end
	if type(payload) ~= "table" then
		return { ok = false, error = "Bad request." }
	end
	local p = payload :: { [any]: any }
	local look = Appearance.Sanitize(p.appearance)
	if not look then
		return { ok = false, error = "Bad appearance." }
	end
	if not Appearance.IsGender(p.gender) then
		return { ok = false, error = "Choose boy or girl." }
	end
	local name, nameErr = validateName(player, p.name)
	if not name then
		return { ok = false, error = nameErr }
	end

	local hold: string
	local friendHold = HoldService.FriendHold(player)
	if p.joinFriend == true and friendHold then
		hold = friendHold
	else
		hold = HoldService.PickFor(player)
	end

	profile.registered = true
	profile.name = name
	profile.gender = p.gender
	profile.appearance = look
	profile.hold = hold
	previewAppearance[player] = nil
	applyAttributes(player, profile)
	task.spawn(DataService.Save, player)

	Remotes.Event("Assigned"):FireClient(player, { holdId = hold })
	-- Give the client time to play the assignment reveal, then send them home.
	task.delay(4.5, function()
		if player.Parent then
			CharacterService.Spawn(player)
		end
	end)
	return { ok = true, hold = hold }
end

local function onContext(player: Player): { friendHold: string? }
	return { friendHold = HoldService.FriendHold(player) }
end

------------------------------------------------------------------------

local function onProfileLoaded(player: Player, profile: DataService.Profile)
	-- Re-check a saved name against the current filter (filters change over time).
	if profile.registered then
		local ok, filtered = pcall(function()
			local result = TextService:FilterStringAsync(profile.name, player.UserId, Enum.TextFilterContext.PublicChat)
			return result:GetNonChatStringForBroadcastAsync()
		end)
		if ok and filtered ~= profile.name then
			profile.name = "Worker " .. tostring(player.UserId % 10000)
		end
		if not Holds.IsValid(profile.hold) then
			profile.hold = HoldService.PickFor(player)
		end
	end
	applyAttributes(player, profile)
	CharacterService.Spawn(player)
end

function CharacterService.Start()
	Players.CharacterAutoLoads = false

	Remotes.Event("CreatorPreview").OnServerEvent:Connect(onPreview)
	Remotes.Function("CreatorSubmit").OnServerInvoke = onSubmit
	Remotes.Function("CreatorContext").OnServerInvoke = onContext

	DataService.ProfileLoaded:Connect(onProfileLoaded)

	local function onJoin(player: Player)
		local profile = DataService.Load(player)
		if not profile and player.Parent then
			player:Kick("We couldn't load your record. Please rejoin in a minute.")
		end
	end
	Players.PlayerAdded:Connect(onJoin)
	for _, player in Players:GetPlayers() do
		task.spawn(onJoin, player)
	end

	Players.PlayerRemoving:Connect(function(player)
		baseDescriptions[player] = nil
		previewAppearance[player] = nil
		previewLimiter:Forget(player)
		submitLimiter:Forget(player)
	end)

	-- Keep the void from eating anyone who slips off the map.
	Workspace.FallenPartsDestroyHeight = -400
end

return CharacterService
