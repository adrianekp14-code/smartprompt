--!nocheck
-- Entry for mapcheck --world: build the Arena place (stadium, launch hall, arena surface) and dump it.
local ArenaWorld = require(game:GetService("ServerScriptService").Server.World.Capital.ArenaWorld)
local world = ArenaWorld.Build()
-- preview: three Hold floats on the parade path where the Flow puts them
local Stadium = require(game:GetService("ServerScriptService").Server.World.Capital.Stadium)
local Holds = require(game:GetService("ReplicatedStorage").Shared.Holds)
for i, id in { "Ironvale", "Saltmere", "Emberforge" } do
	local h = Holds.Get(id)
	Stadium.Float(world.stadium.model, world.stadium.path(world.stadium.gateT + 0.9 - (i - 1) * 0.32), h.accent, h.name:upper())
end
local n = 0
for _, d in world.model:GetDescendants() do if d:IsA("BasePart") then n += 1 end end
print("PARTS|" .. n)
local function fmt(n) return ("%.2f"):format(n) end
local function vec(v) return fmt(v.X) .. "," .. fmt(v.Y) .. "," .. fmt(v.Z) end
for _, d in world.model:GetDescendants() do
	if d:IsA("BasePart") then
		local cf = d.CFrame
		local s = d.Size
		local shape = tostring(d.Shape or "Block")
		local mesh = d:FindFirstChildOfClass("SpecialMesh")
		if mesh and tostring(mesh.MeshType) == "MeshType.Cylinder" then
			shape = "Cylinder"
		elseif mesh and tostring(mesh.MeshType) == "MeshType.Sphere" then
			shape = "Ball"
		end
		local c = d.Color or M.Color3.new(0.64, 0.64, 0.65)
		print(table.concat({ "P", "World", d.ClassName, shape, vec(cf.Position), vec(cf.RightVector * (s.X / 2)), vec(cf.UpVector * (s.Y / 2)),
			vec(cf.LookVector * (-s.Z / 2)), fmt(c.R), fmt(c.G), fmt(c.B), fmt(d.Transparency or 0), tostring(d.Material) }, "|"))
	elseif d:IsA("Light") and d.Parent and d.Parent:IsA("BasePart") then
		local c = d.Color or M.Color3.new(1, 1, 1)
		print(table.concat({ "L", "World", d.ClassName, vec(d.Parent.CFrame.Position), fmt(d.Range or 8), fmt(d.Brightness or 1), fmt(c.R), fmt(c.G), fmt(c.B) }, "|"))
	end
end
for _, op in M.TerrainOps do
	if op[1] == "Cylinder" then
		print(table.concat({ "T", "World", "Cylinder", vec(op[2].Position), fmt(op[3]), fmt(op[4]), tostring(op[5]) }, "|"))
	elseif op[1] == "Ball" then
		print(table.concat({ "T", "World", "Ball", vec(op[2]), fmt(op[3]), tostring(op[4]) }, "|"))
	end
end
print("PODS|" .. #world.pods)
print("DONE")
