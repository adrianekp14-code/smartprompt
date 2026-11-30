--!nocheck
-- Entry for mapcheck --gallery: build the asset library showcase for one category and dump it.
local Library = require(game:GetService("ServerScriptService").Server.World.Library)
local root = Library.Showcase(workspace, CFrame.new(0, 0, 0), __GALLERY_CATEGORY)
local function fmt(n) return ("%.2f"):format(n) end
local function vec(v) return fmt(v.X) .. "," .. fmt(v.Y) .. "," .. fmt(v.Z) end
for _, d in root:GetDescendants() do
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
		print(table.concat({ "P", "Gallery", d.ClassName, shape, vec(cf.Position), vec(cf.RightVector * (s.X / 2)), vec(cf.UpVector * (s.Y / 2)),
			vec(cf.LookVector * (-s.Z / 2)), fmt(c.R), fmt(c.G), fmt(c.B), fmt(d.Transparency or 0), tostring(d.Material) }, "|"))
	elseif d:IsA("Light") and d.Parent and d.Parent:IsA("BasePart") then
		local c = d.Color or M.Color3.new(1, 1, 1)
		print(table.concat({ "L", "Gallery", d.ClassName, vec(d.Parent.CFrame.Position), fmt(d.Range or 8), fmt(d.Brightness or 1), fmt(c.R), fmt(c.G), fmt(c.B) }, "|"))
	end
end
print("DONE")
