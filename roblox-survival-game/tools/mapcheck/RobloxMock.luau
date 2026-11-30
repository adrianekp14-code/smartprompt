--!nocheck
-- A minimal mock of the Roblox API: just enough to run the map builders outside Studio.
-- Used by tools/mapcheck to catch runtime errors and dump part positions for a top-down render.
-- Not a full emulation: lighting, physics and rendering are not modelled.

local M = {}

------------------------------------------------------------------------
-- Vector3

local Vector3 = {}
local V3 = {}
V3.__index = function(v, k)
	if k == "X" then return rawget(v, 1) end
	if k == "Y" then return rawget(v, 2) end
	if k == "Z" then return rawget(v, 3) end
	if k == "Magnitude" then
		return math.sqrt(v[1] * v[1] + v[2] * v[2] + v[3] * v[3])
	end
	if k == "Unit" then
		local m = math.sqrt(v[1] * v[1] + v[2] * v[2] + v[3] * v[3])
		if m == 0 then return Vector3.new(0, 0, 0) end
		return Vector3.new(v[1] / m, v[2] / m, v[3] / m)
	end
	return Vector3[k]
end
local function isV(v) return type(v) == "table" and getmetatable(v) == V3 end
function Vector3.new(x, y, z) return setmetatable({ x or 0, y or 0, z or 0 }, V3) end
V3.__add = function(a, b) return Vector3.new(a[1] + b[1], a[2] + b[2], a[3] + b[3]) end
V3.__sub = function(a, b) return Vector3.new(a[1] - b[1], a[2] - b[2], a[3] - b[3]) end
V3.__unm = function(a) return Vector3.new(-a[1], -a[2], -a[3]) end
V3.__mul = function(a, b)
	if type(a) == "number" then a, b = b, a end
	if type(b) == "number" then return Vector3.new(a[1] * b, a[2] * b, a[3] * b) end
	return Vector3.new(a[1] * b[1], a[2] * b[2], a[3] * b[3])
end
V3.__div = function(a, b)
	if type(b) == "number" then return Vector3.new(a[1] / b, a[2] / b, a[3] / b) end
	return Vector3.new(a[1] / b[1], a[2] / b[2], a[3] / b[3])
end
V3.__eq = function(a, b) return a[1] == b[1] and a[2] == b[2] and a[3] == b[3] end
V3.__tostring = function(v) return ("%g, %g, %g"):format(v[1], v[2], v[3]) end
function Vector3.Lerp(a, b, t) return a + (b - a) * t end
function Vector3.Cross(a, b)
	return Vector3.new(a[2] * b[3] - a[3] * b[2], a[3] * b[1] - a[1] * b[3], a[1] * b[2] - a[2] * b[1])
end
function Vector3.Dot(a, b) return a[1] * b[1] + a[2] * b[2] + a[3] * b[3] end
Vector3.zero = Vector3.new(0, 0, 0)
Vector3.one = Vector3.new(1, 1, 1)
Vector3.xAxis = Vector3.new(1, 0, 0)
Vector3.yAxis = Vector3.new(0, 1, 0)
Vector3.zAxis = Vector3.new(0, 0, 1)
M.Vector3 = Vector3

------------------------------------------------------------------------
-- CFrame: rotation matrix r (row-major 3x3) + position p

local CFrame = {}
local CF = {}
local function mk(r, p) return setmetatable({ r = r, p = p }, CF) end
local IDENT = { 1, 0, 0, 0, 1, 0, 0, 0, 1 }
local function matmul(a, b)
	local o = {}
	for i = 0, 2 do
		for j = 0, 2 do
			o[i * 3 + j + 1] = a[i * 3 + 1] * b[j + 1] + a[i * 3 + 2] * b[3 + j + 1] + a[i * 3 + 3] * b[6 + j + 1]
		end
	end
	return o
end
local function rotv(r, v)
	return Vector3.new(r[1] * v[1] + r[2] * v[2] + r[3] * v[3], r[4] * v[1] + r[5] * v[2] + r[6] * v[3], r[7] * v[1] + r[8] * v[2] + r[9] * v[3])
end
CF.__index = function(c, k)
	if k == "Position" then return c.p end
	if k == "X" then return c.p[1] end
	if k == "Y" then return c.p[2] end
	if k == "Z" then return c.p[3] end
	if k == "RightVector" then return Vector3.new(c.r[1], c.r[4], c.r[7]) end
	if k == "UpVector" then return Vector3.new(c.r[2], c.r[5], c.r[8]) end
	if k == "LookVector" then return Vector3.new(-c.r[3], -c.r[6], -c.r[9]) end
	if k == "Rotation" then return mk(c.r, Vector3.new(0, 0, 0)) end
	return CFrame[k]
end
function CFrame.new(x, y, z)
	if isV(x) then return mk(IDENT, x) end
	return mk(IDENT, Vector3.new(x or 0, y or 0, z or 0))
end
local function rx(a) local c, s = math.cos(a), math.sin(a) return { 1, 0, 0, 0, c, -s, 0, s, c } end
local function ry(a) local c, s = math.cos(a), math.sin(a) return { c, 0, s, 0, 1, 0, -s, 0, c } end
local function rz(a) local c, s = math.cos(a), math.sin(a) return { c, -s, 0, s, c, 0, 0, 0, 1 } end
function CFrame.Angles(a, b, c)
	return mk(matmul(matmul(rx(a or 0), ry(b or 0)), rz(c or 0)), Vector3.new(0, 0, 0))
end
CFrame.fromEulerAnglesXYZ = CFrame.Angles
function CFrame.lookAt(at, target, up)
	up = up or Vector3.yAxis
	local look = (target - at).Unit
	local right = look:Cross(up)
	if right.Magnitude < 1e-6 then
		right = Vector3.xAxis
	else
		right = right.Unit
	end
	local u = right:Cross(look).Unit
	-- columns: right, up, back(-look)
	return mk({ right[1], u[1], -look[1], right[2], u[2], -look[2], right[3], u[3], -look[3] }, at)
end
CF.__mul = function(a, b)
	if isV(b) then return rotv(a.r, b) + a.p end
	return mk(matmul(a.r, b.r), rotv(a.r, b.p) + a.p)
end
function CFrame.Inverse(c)
	local r = c.r
	local t = { r[1], r[4], r[7], r[2], r[5], r[8], r[3], r[6], r[9] }
	return mk(t, -rotv(t, c.p))
end
CF.__add = function(a, v) return mk(a.r, a.p + v) end
CF.__sub = function(a, v) return mk(a.r, a.p - v) end
CF.__tostring = function(c) return "CFrame(" .. tostring(c.p) .. ")" end
M.CFrame = CFrame
M.CFrameMeta = CF

------------------------------------------------------------------------
-- Value types

local Color3 = {}
local C3 = { __index = function(c, k)
	if k == "R" then return c[1] end
	if k == "G" then return c[2] end
	if k == "B" then return c[3] end
	return Color3[k]
end }
function Color3.new(r, g, b) return setmetatable({ r or 0, g or 0, b or 0 }, C3) end
function Color3.fromRGB(r, g, b) return Color3.new((r or 0) / 255, (g or 0) / 255, (b or 0) / 255) end
function Color3.ToHSV(c)
	local r, g, b = c[1], c[2], c[3]
	local mx, mn = math.max(r, g, b), math.min(r, g, b)
	local d = mx - mn
	local h = 0
	if d > 0 then
		if mx == r then h = ((g - b) / d) % 6
		elseif mx == g then h = (b - r) / d + 2
		else h = (r - g) / d + 4 end
		h = h / 6
	end
	local s = if mx > 0 then d / mx else 0
	return h, s, mx
end
function Color3.fromHSV(h, s, v)
	local i = math.floor(h * 6) % 6
	local f = h * 6 - math.floor(h * 6)
	local p, q, t = v * (1 - s), v * (1 - f * s), v * (1 - (1 - f) * s)
	local r, g, b
	if i == 0 then r, g, b = v, t, p elseif i == 1 then r, g, b = q, v, p
	elseif i == 2 then r, g, b = p, v, t elseif i == 3 then r, g, b = p, q, v
	elseif i == 4 then r, g, b = t, p, v else r, g, b = v, p, q end
	return Color3.new(r, g, b)
end
function Color3.Lerp(a, b, t) return Color3.new(a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t) end
M.Color3 = Color3

local function opaque(name)
	return setmetatable({}, { __index = function(_, k)
		return function(...) return { __type = name .. "." .. k, ... } end
	end })
end
M.UDim2 = opaque("UDim2")
M.UDim = opaque("UDim")
local V2 = { __index = function(v, k)
	if k == "X" then return v[1] end
	if k == "Y" then return v[2] end
	return nil
end }
M.Vector2 = { new = function(x, y) return setmetatable({ x or 0, y or 0 }, V2) end }
M.NumberSequence = opaque("NumberSequence")
M.NumberSequenceKeypoint = opaque("NumberSequenceKeypoint")
M.ColorSequence = opaque("ColorSequence")
M.ColorSequenceKeypoint = opaque("ColorSequenceKeypoint")
M.NumberRange = opaque("NumberRange")

M.Enum = setmetatable({}, { __index = function(_, cat)
	return setmetatable({}, { __index = function(_, item) return cat .. "." .. item end })
end })

-- Random: Park-Miller style, deterministic.
local Random = {}
Random.__index = Random
function M.RandomNew(seed)
	-- scramble the seed so neighbouring seeds don't give correlated first values (Roblox's PCG doesn't)
	local x = math.floor(math.abs(seed or 1)) % 2147483646 + 1
	for _ = 1, 3 do
		x = (x * 48271 + 11) % 2147483647
	end
	local r = setmetatable({ s = (x * 69621) % 2147483646 + 1 }, Random)
	for _ = 1, 8 do r:NextNumber() end
	return r
end
function Random:NextNumber(a, b)
	self.s = (self.s * 16807) % 2147483647
	local u = self.s / 2147483647
	if a then return a + (b - a) * u end
	return u
end
function Random:NextInteger(a, b)
	return math.floor(self:NextNumber(a, b + 1 - 1e-9))
end

------------------------------------------------------------------------
-- Instances

local BASEPARTS = { Part = true, WedgePart = true, CornerWedgePart = true, TrussPart = true, SpawnLocation = true }
local LIGHTS = { PointLight = true, SpotLight = true, SurfaceLight = true }

local Inst = {}
local tags = {}
local allInstances = {}
M.All = allInstances

local methods = {}
function methods:IsA(class)
	local c = rawget(self, "__class")
	if c == class or class == "Instance" then return true end
	if class == "BasePart" then return BASEPARTS[c] == true end
	if class == "Light" then return LIGHTS[c] == true end
	if class == "GuiButton" then return c == "TextButton" or c == "ImageButton" end
	if class == "LayerCollector" then return c == "ScreenGui" or c == "SurfaceGui" or c == "BillboardGui" end
	return false
end
function methods:SetAttribute(k, v) rawget(self, "__attrs")[k] = v end
function methods:GetAttribute(k) return rawget(self, "__attrs")[k] end
function methods:GetChildren() return table.clone(rawget(self, "__children")) end
function methods:GetDescendants()
	local out = {}
	local function walk(i)
		for _, c in rawget(i, "__children") do
			table.insert(out, c)
			walk(c)
		end
	end
	walk(self)
	return out
end
function methods:FindFirstChild(name, recursive)
	for _, c in (if recursive then self:GetDescendants() else rawget(self, "__children")) do
		if c.Name == name then return c end
	end
	return nil
end
function methods:FindFirstChildOfClass(class)
	for _, c in rawget(self, "__children") do
		if rawget(c, "__class") == class then return c end
	end
	return nil
end
function methods:FindFirstChildWhichIsA(class)
	for _, c in rawget(self, "__children") do
		if c:IsA(class) then return c end
	end
	return nil
end
function methods:WaitForChild(name) return self:FindFirstChild(name) end
function methods:Destroy() self.Parent = nil end
function methods:GetPivot()
	local props = rawget(self, "__props")
	if props.CFrame then return props.CFrame end
	if props.WorldPivot then return props.WorldPivot end
	local pp = props.PrimaryPart
	if pp then return pp.CFrame end
	return CFrame.new(0, 0, 0)
end
function methods:PivotTo(cf)
	local delta = cf * self:GetPivot():Inverse()
	local props = rawget(self, "__props")
	if props.CFrame then
		props.CFrame = cf
	end
	for _, d in self:GetDescendants() do
		local p = rawget(d, "__props")
		if p.CFrame and d:IsA("BasePart") then
			p.CFrame = delta * p.CFrame
		end
	end
	if props.WorldPivot then
		props.WorldPivot = cf
	end
end
function methods:Clone()
	local function copy(src)
		local c = M.InstanceNew(rawget(src, "__class"))
		local props = rawget(c, "__props")
		for k, v in rawget(src, "__props") do
			if k ~= "Parent" then props[k] = v end
		end
		for k, v in rawget(src, "__attrs") do
			rawget(c, "__attrs")[k] = v
			if type(k) == "string" and k:sub(1, 6) == "__tag_" then
				local tag = k:sub(7)
				tags[tag] = (tags[tag] or 0) + 1
			end
		end
		for k, v in src do
			if type(k) == "string" and k:sub(1, 2) ~= "__" then rawset(c, k, v) end
		end
		for _, child in rawget(src, "__children") do
			local cc = copy(child)
			rawget(cc, "__props").Parent = c
			table.insert(rawget(c, "__children"), cc)
		end
		return c
	end
	local map = {}
	local function walk(a, b)
		map[a] = b
		local ka, kb = rawget(a, "__children"), rawget(b, "__children")
		for i = 1, #ka do walk(ka[i], kb[i]) end
	end
	local c = copy(self)
	walk(self, c)
	for old, new in map do
		local p = rawget(new, "__props")
		if p.PrimaryPart and map[p.PrimaryPart] then p.PrimaryPart = map[p.PrimaryPart] end
		for _, k in { "Part0", "Part1" } do
			if p[k] and map[p[k]] then p[k] = map[p[k]] end
		end
	end
	return c
end
function methods:GetPropertyChangedSignal() return { Connect = function() end } end

Inst.__index = function(self, k)
	local m = methods[k]
	if m then return m end
	local props = rawget(self, "__props")
	if k == "Position" and props.CFrame then return props.CFrame.p end
	if k == "ClassName" then return rawget(self, "__class") end
	local v = props[k]
	if v == nil then
		local child = self:FindFirstChild(k)
		if child then return child end
	end
	return v
end
Inst.__newindex = function(self, k, v)
	local props = rawget(self, "__props")
	if k == "Parent" then
		local old = props.Parent
		if old then
			local kids = rawget(old, "__children")
			local i = table.find(kids, self)
			if i then table.remove(kids, i) end
		end
		if v then table.insert(rawget(v, "__children"), self) end
		props.Parent = v
		return
	end
	if k == "Position" and props.CFrame then
		props.CFrame = mk(props.CFrame.r, v)
		return
	end
	props[k] = v
end
Inst.__tostring = function(self) return rawget(self, "__props").Name end

function M.InstanceNew(class)
	local i = setmetatable({ __class = class, __props = { Name = class }, __children = {}, __attrs = {} }, Inst)
	table.insert(allInstances, i)
	return i
end

------------------------------------------------------------------------
-- Services

local terrainOps = {}
M.TerrainOps = terrainOps
local function service(name)
	local s = M.InstanceNew(name)
	return s
end
local workspace = service("Workspace")
local terrain = M.InstanceNew("Terrain")
terrain.Name = "Terrain"
terrain.Parent = workspace
rawset(terrain, "FillBlock", function(_, cf, size, mat) table.insert(terrainOps, { "Block", cf, size, mat }) end)
rawset(terrain, "FillBall", function(_, c, r, mat) table.insert(terrainOps, { "Ball", c, r, mat }) end)
rawset(terrain, "FillCylinder", function(_, cf, h, r, mat) table.insert(terrainOps, { "Cylinder", cf, h, r, mat }) end)
rawset(terrain, "FillWedge", function(_, cf, size, mat) table.insert(terrainOps, { "Wedge", cf, size, mat }) end)
rawset(terrain, "Clear", function() table.clear(terrainOps) end)
local camera = M.InstanceNew("Camera")
camera.Parent = workspace
workspace.CurrentCamera = camera

local services = {
	Workspace = workspace,
	ReplicatedStorage = service("ReplicatedStorage"),
	ServerScriptService = service("ServerScriptService"),
	Players = service("Players"),
	Lighting = service("Lighting"),
}
local collection = service("CollectionService")
M.Tags = tags
rawset(collection, "AddTag", function(_, inst, tag)
	tags[tag] = (tags[tag] or 0) + 1
	rawget(inst, "__attrs")["__tag_" .. tag] = true
end)
rawset(collection, "RemoveTag", function(_, inst, tag)
	local a = rawget(inst, "__attrs")
	if a["__tag_" .. tag] then
		a["__tag_" .. tag] = nil
		tags[tag] = (tags[tag] or 1) - 1
	end
end)
services.CollectionService = collection
local run = service("RunService")
rawset(run, "IsStudio", function() return true end)
rawset(run, "IsServer", function() return true end)
services.RunService = run

local game = M.InstanceNew("DataModel")
rawset(game, "GetService", function(_, name)
	local s = services[name]
	assert(s, "mock has no service " .. tostring(name))
	return s
end)
for name, s in services do
	s.Name = name
	s.Parent = game
end
M.game = game
M.workspace = workspace

return M
