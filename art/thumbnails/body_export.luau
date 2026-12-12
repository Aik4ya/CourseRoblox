-- À lancer dans Studio (mode Edit) : écrit la géométrie du corps de base « Homme » de Roblox, lue avec EditableMesh.
-- Le résultat va dans art/thumbnails/roblox/body.txt (ignoré par Git : ces pièces appartiennent à Roblox).
local Players, Assets = game:GetService("Players"), game:GetService("AssetService")
local d = Instance.new("HumanoidDescription")
d.HeadScale, d.BodyTypeScale, d.ProportionScale = 1, 0, 0
d.Torso, d.LeftArm, d.RightArm, d.LeftLeg, d.RightLeg = 86500008, 86500054, 86500036, 86500064, 86500078
local m = Players:CreateHumanoidModelFromDescriptionAsync(d, Enum.HumanoidRigType.R15)
m:PivotTo(CFrame.new())
local out = {}
local function row(v: Vector3)
	return string.format("%.3f %.3f %.3f", v.X, v.Y, v.Z)
end
for _, n in { "UpperTorso", "LowerTorso", "RightUpperArm", "RightLowerArm", "RightHand", "RightUpperLeg", "RightLowerLeg", "RightFoot" } do
	local x = m[n] :: MeshPart
	local e = Assets:CreateEditableMeshAsync(x.MeshContent)
	table.insert(out, `PART {n} {row(x.Position)}`)
	for _, a in x:GetChildren() do
		if a:IsA("Attachment") and a.Name:find("Rig") then
			table.insert(out, `AT {a.Name} {row(a.Position)}`)
		end
	end
	local ids, vs, fs = {}, {}, {}
	for i, v in e:GetVertices() do
		ids[v] = i - 1
		table.insert(vs, row(e:GetPosition(v) * x.Size / x.MeshSize))
	end
	for _, f in e:GetFaces() do
		local v = e:GetFaceVertices(f)
		table.insert(fs, `{ids[v[1]]} {ids[v[2]]} {ids[v[3]]}`)
	end
	table.insert(out, "V " .. table.concat(vs, ","))
	table.insert(out, "F " .. table.concat(fs, ","))
	e:Destroy()
end
m:Destroy()
return table.concat(out, "\n")
