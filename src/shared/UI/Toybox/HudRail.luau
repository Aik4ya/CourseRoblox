-- Kit Folk Toybox (LihFolk v2_vault, folk-toybox-ui), copié pour GREEDRUSH (IMP-179). Adaptations marquées « GREEDRUSH ».
-- Folk Toybox: HUD rail builder. 2 columns of studded 104 px squares on the right edge.
-- Edit mode: require(clone.HudRail).build() -> StarterGui.HUD (squares named Open<Key>; screen clients find them by name).
local K = require(script.Parent:WaitForChild("ScreenKit"))
local M = K.M
local new = M.new
local R = {}
-- {key, label, icon, colour ramp}; squares fill left column first, row by row. Swap icons for your own.
R.ITEMS = {
	{"Shop", "SHOP", "rbxassetid://100502433134221", K.cs("FFD08A", "FF9A30", "E0601A")},
	{"Backpack", "PETS", "rbxassetid://78304869865198", K.cs("E8B8FF", "B26CF0", "7A2FC8")},
	{"Index", "INDEX", "rbxassetid://88251876852077", K.cs("B8FF8A", "54D12F", "1EA81E")},
	{"Rewards", "GIFTS", "rbxassetid://132412812403924", K.cs("FFB0E0", "F05AB4", "C02A86")},
	{"Daily", "DAILY", "rbxassetid://76107714179216", K.cs("FFD08A", "FF9A30", "E0601A")},
	{"Quests", "QUESTS", "rbxassetid://132069584048529", K.cs("A8F4FF", "3CC8E0", "1C8FB0")},
	{"Settings", "SETTINGS", "rbxassetid://124331924736766", K.cs("E6ECF5", "A9B6C8", "6E7C92")},
	{"Free", "FREE", "rbxassetid://103876842715011", K.cs("C9FF92", "66E63C", "2FB21F")},
}
-- GREEDRUSH (IMP-180) : carrés arrondis séparés par un espace, mot sous le carré (il ne tenait pas dedans), dernier
-- carré seul centré. L'ancienne grille collée (contours superposés) faisait « pas beau ».
R.SIZE, R.GAP, R.LABEL = 92, 26, 26
function R.build(items, parent) -- GREEDRUSH : parent = PlayerGui (construit à l'exécution)
	items = items or R.ITEMS
	local sg = parent or game:GetService("StarterGui")
	local keep = not parent and sg:FindFirstChild("HUD") and sg.HUD:FindFirstChild("HudRailClient")
	if keep then keep.Parent = nil end
	if not parent and sg:FindFirstChild("HUD") then sg.HUD:Destroy() end
	local gui = new("ScreenGui", nil, {Name = "HUD", ResetOnSpawn = false, DisplayOrder = 5, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets})
	local s, cw = R.SIZE, R.SIZE + R.GAP
	local ch = s + R.LABEL + R.GAP
	local rows = math.ceil(#items / 2)
	-- one holder carries the screen-fit UIScale (a GuiObject honours only one UIScale; squares keep theirs for press)
	local rail = new("Frame", gui, {Name = "Rail", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0),
		Size = UDim2.fromOffset(2 * cw, rows * ch), BackgroundTransparency = 1})
	new("UIScale", rail, {Name = "Fit"})
	for i, it in items do
		local col, row = (i - 1) % 2, math.floor((i - 1) / 2)
		local cx = if i == #items and col == 0 then cw else cw / 2 + col * cw -- seul sur sa ligne : centré
		local cy = R.GAP / 2 + s / 2 + row * ch
		local b = K.button(rail, "Open" .. it[1], UDim2.fromOffset(cx, cy), Vector2.new(s, s), it[4], nil, nil, 2)
		b.AnchorPoint = Vector2.new(0.5, 0.5) -- positions above are square centres
		b.Base:Destroy() -- rail squares: gloss top, no base band
		M.hudStuds(b)
		local ic = K.icon(b, it[3], 74, UDim2.fromScale(0.5, 0.5), 6, -6)
		ic.Name = "Icon"
		local lb = M.text(rail, it[2], 18, {name = "Label" .. it[1], pos = UDim2.fromOffset(cx, cy + s / 2 + R.LABEL / 2 + 2), size = UDim2.fromOffset(cw - 8, R.LABEL), anchor = Vector2.new(0.5, 0.5), z = 9, w = 3})
		lb.TextScaled = true
		new("UITextSizeConstraint", lb, {MaxTextSize = 18})
	end
	return K.finish(gui, keep, parent) -- edges on top, centred anchors, parent to StarterGui
end
return R
