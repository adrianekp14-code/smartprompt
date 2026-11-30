--!nocheck
-- Entry for the mapcheck bundle: build the Realm against the mock, then dump parts + terrain.
-- (Bundled by mapcheck.py; `M`, `game`, `require` and the module tree are provided there.)
local Server = game:GetService("ServerScriptService").Server
local Shared = game:GetService("ReplicatedStorage").Shared
local Layout = require(Shared.Layout)
local Holds = require(Shared.Holds)
local RealmBuilder = require(Server.World.RealmBuilder)

local realm = RealmBuilder.Build(nil)

local function fmt(n) return ("%.2f"):format(n) end
local function vec(v) return fmt(v.X) .. "," .. fmt(v.Y) .. "," .. fmt(v.Z) end

local holdsFolder = realm:FindFirstChild("Holds")
for _, holdModel in holdsFolder:GetChildren() do
	local id = holdModel.Name
	local inv = Layout.HoldOrigin(id):Inverse()
	for _, d in holdModel:GetDescendants() do
		if d:IsA("BasePart") then
			local cf = inv * d.CFrame
			local s = d.Size
			local ax = cf.RightVector * (s.X / 2)
			local ay = cf.UpVector * (s.Y / 2)
			local az = cf.LookVector * (-s.Z / 2)
			local c = d.Color or M.Color3.new(0.6, 0.6, 0.6)
			local shape = tostring(d.Shape or "Block")
			local mesh = d:FindFirstChildOfClass("SpecialMesh")
			if mesh and tostring(mesh.MeshType) == "MeshType.Cylinder" then
			shape = "Cylinder"
		elseif mesh and tostring(mesh.MeshType) == "MeshType.Sphere" then
				shape = "Ball"
			end
			print(table.concat({ "P", id, d.ClassName, shape, vec(cf.Position), vec(ax), vec(ay), vec(az),
				fmt(c.R), fmt(c.G), fmt(c.B), fmt(d.Transparency or 0), tostring(d.Material) }, "|"))
		elseif d:IsA("Light") and d.Parent and d.Parent:IsA("BasePart") then
			local pos = inv * d.Parent.CFrame.Position
			local c = d.Color or M.Color3.new(1, 1, 1)
			print(table.concat({ "L", id, d.ClassName, vec(pos), fmt(d.Range or 8), fmt(d.Brightness or 1), fmt(c.R), fmt(c.G), fmt(c.B) }, "|"))
		end
	end
end
for _, op in M.TerrainOps do
	local kind = op[1]
	local center = if kind == "Ball" then op[2] else op[2].Position
	local id, dist = Layout.NearestHold(center)
	if id and dist < 700 then
		local inv = Layout.HoldOrigin(id):Inverse()
		if kind == "Ball" then
			print(table.concat({ "T", id, "Ball", vec(inv * op[2]), fmt(op[3]), tostring(op[4]) }, "|"))
		elseif kind == "Block" then
			local cf = inv * op[2]
			local s = op[3]
			print(table.concat({ "T", id, "Block", vec(cf.Position), vec(cf.RightVector * (s.X / 2)), vec(cf.UpVector * (s.Y / 2)), vec(cf.LookVector * (-s.Z / 2)), tostring(op[4]) }, "|"))
		end
	end
end
local tagCounts = {}
for tag, n in M.Tags do
	table.insert(tagCounts, tag .. "=" .. n)
end
table.sort(tagCounts)
print("TAGS|" .. table.concat(tagCounts, ","))
print("DONE")
