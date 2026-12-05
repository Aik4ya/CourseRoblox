--!strict
-- Création de pièces du décor, partagée par tous les builders de la map (IMP-003).
-- Studs = true : matériau Plastic + face supérieure à studs (look « brique Roblox » des références).
-- Les studs ne s'affichent que sur la face Top des blocs : les disques passent par makeStudDisc.

local PartUtil = {}

export type PartProps = {
	Name: string,
	Size: Vector3,
	CFrame: CFrame,
	Color: Color3,
	Shape: Enum.PartType?,
	Material: Enum.Material?,
	Studs: boolean?,
	Transparency: number?,
	CanCollide: boolean?,
	CastShadow: boolean?,
}

function PartUtil.makePart(props: PartProps, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = props.Name
	p.Anchored = true
	p.Shape = props.Shape or Enum.PartType.Block
	p.Size = props.Size
	p.CFrame = props.CFrame
	p.Color = props.Color
	p.Transparency = props.Transparency or 0
	p.CanCollide = if props.CanCollide == nil then true else props.CanCollide
	p.CanTouch = false -- décor : aucun événement Touched nécessaire
	p.CastShadow = if props.CastShadow == nil then true else props.CastShadow
	if props.Studs then
		p.Material = Enum.Material.Plastic
		p.TopSurface = Enum.SurfaceType.Studs
	else
		p.Material = props.Material or Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
	end
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- Petit décor non bloquant (feuillage, fleurs) : sans collision, sans requête, sans ombre.
function PartUtil.makeDecor(props: PartProps, parent: Instance): Part
	local p = PartUtil.makePart(props, parent)
	p.CanCollide = false
	p.CanQuery = false
	p.CastShadow = props.CastShadow == true
	return p
end

-- Disque horizontal (les cylindres Roblox sont orientés selon X). Face supérieure lisse.
function PartUtil.makeDisc(name: string, radius: number, thickness: number, topY: number, color: Color3, parent: Instance): Part
	return PartUtil.makePart({
		Name = name,
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(thickness, radius * 2, radius * 2),
		CFrame = CFrame.new(0, topY - thickness / 2, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = color,
	}, parent)
end

-- Disque à studs : bandes de blocs parallèles à X, coupées au cercle (corde prise au milieu de la bande).
-- Le bord est légèrement crénelé (style cubique) ; avec des bandes de 4 il dépasse le rayon d'au plus ~2 studs.
function PartUtil.makeStudDisc(name: string, radius: number, rowWidth: number, thickness: number, topY: number, color: Color3, parent: Instance): Folder
	local folder = Instance.new("Folder")
	folder.Name = name
	local rows = math.floor(radius * 2 / rowWidth)
	local start = -rows * rowWidth / 2
	for i = 0, rows - 1 do
		local zMid = start + (i + 0.5) * rowWidth
		local half = math.sqrt(math.max(0, radius * radius - zMid * zMid))
		if half >= 1 then
			PartUtil.makePart({
				Name = "Row",
				Size = Vector3.new(half * 2, thickness, rowWidth),
				CFrame = CFrame.new(0, topY - thickness / 2, zMid),
				Color = color,
				Studs = true,
			}, folder)
		end
	end
	folder.Parent = parent
	return folder
end

return PartUtil
