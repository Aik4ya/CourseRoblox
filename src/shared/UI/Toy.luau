--!nonstrict
-- Raccourcis du style Folk Toybox pour GREEDRUSH (IMP-179) : le kit (Toybox/), nos icônes et couleurs communes, et
-- paint, qui change un dégradé en gardant la correction de couleur du kit.

local Toybox = script.Parent.Toybox
local K = require(Toybox.ScreenKit)
local S = require(Toybox.ScreenMotion)

local Toy = { K = K, S = S, M = K.M }

-- Icônes du kit Toybox (publiées par l'auteur du kit : à remplacer par nos propres copies avant la sortie).
Toy.ICON = {
	bag = "rbxassetid://100502433134221", trophy = "rbxassetid://94922324878489", coins = "rbxassetid://78190095108772",
	clock = "rbxassetid://109263089239848", cash = "rbxassetid://77689842675584", moneybag = "rbxassetid://135411772831771",
	paw = "rbxassetid://78304869865198", chest = "rbxassetid://79466628555036", gem = "rbxassetid://136245131144281",
	bolt = "rbxassetid://82448039577598", book = "rbxassetid://88251876852077", gear = "rbxassetid://124331924736766",
	strength = "rbxassetid://121134385003943", speed = "rbxassetid://124057758130514", lock = "rbxassetid://81851082928770",
	music = "rbxassetid://124496008605478", sfx = "rbxassetid://94659535052457", scroll = "rbxassetid://132069584048529",
	calendar = "rbxassetid://76107714179216", gifts = "rbxassetid://132412812403924",
}

Toy.TAB = K.cs("2E6FC4", "1F57A8", "17418A") -- onglet au repos (actif : K.C.gold)
Toy.SLATE = K.cs("8C9AB3", "66748C", "4A566B") -- en attente, indisponible
Toy.MUTED = Color3.fromHex("B9C6DD") -- texte secondaire sur le fond bleu nuit
Toy.CREAM = Color3.fromHex("FFF3B0")
Toy.GOOD = Color3.fromHex("8CFF6A")
Toy.BAD = Color3.fromHex("FF6A6A")

-- Change le dégradé d'un objet. Une fois la fenêtre passée en 3D (Card3D) ou le HUD sur son plan (Flat3D), le kit
-- a corrigé toutes les couleurs une fois pour toutes : une nouvelle couleur doit être corrigée ici.
function Toy.paint(gui: Instance, o: GuiObject, seq: ColorSequence)
	if gui:FindFirstChild("Card3D") or gui:FindFirstChild("Flat3D") then
		local ks = {}
		for _, k in seq.Keypoints do
			table.insert(ks, ColorSequenceKeypoint.new(k.Time, S.gradeColor(k.Value)))
		end
		seq = ColorSequence.new(ks)
	end
	K.grad(o, seq)
end

return Toy
