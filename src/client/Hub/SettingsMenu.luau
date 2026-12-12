--!nonstrict
-- Fenêtre « Paramètres » du hub (IMP-082, style Folk Toybox depuis IMP-180) : une ligne par réglage, avec un bouton
-- OUI / NON, ou un volume qui baisse de 25 % à chaque appui puis repart à 100 % (IMP-222). Les valeurs viennent du serveur (attributs « Set<Nom> ») ; un appui envoie la commande « Setting » et
-- affiche tout de suite le nouvel état, puis revient à la valeur du serveur s'il a refusé.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.LihFolk.Net)
local Assets = require(ReplicatedStorage.Shared.UI.UiAssets)
local Toy = require(ReplicatedStorage.Shared.UI.Toy)
local K, S, M = Toy.K, Toy.S, Toy.M

local SettingsMenu = {}

local ROWS = {
	{ Id = "Music", Title = "Musique", Desc = "Volume de la musique.", Icon = Toy.ICON.music, Default = 100 },
	{ Id = "Sfx", Title = "Effets sonores", Desc = "Volume des bruitages.", Icon = Toy.ICON.sfx, Default = 100 },
	{ Id = "Calm", Title = "Animations calmes", Desc = "Moins de mouvements dans les menus.", Icon = Assets.Calm, Default = false },
	{ Id = "Hints", Title = "Aide aux contrôles", Desc = "Rappel des touches au départ d'une course.", Icon = Assets.Shoe, Default = true },
}
local W, HH = 760, K.HH
local ROW_H, ROW_GAP = 96, 16
local H = HH + 30 + #ROWS * (ROW_H + ROW_GAP) + 20

function SettingsMenu.new(): ScreenGui
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")
	local gui, pop = K.shell({ name = "Settings", parent = playerGui, W = W, H = H, title = "Réglages", titleW = 340, icon = Toy.ICON.gear, head = K.cs("E6ECF5", "A9B6C8", "6E7C92") })
	local rows = {}
	for i, r in ROWS do
		local y = HH + 30 + (i - 1) * (ROW_H + ROW_GAP)
		local f = K.panel(pop, "Set" .. r.Id, UDim2.fromOffset(28, y), Vector2.new(W - 56, ROW_H), K.C.dark, 3, 0.9)
		K.icon(f, r.Icon, 64, UDim2.fromOffset(52, ROW_H / 2), 6, -6)
		M.text(f, r.Title, 28, { name = "Title", pos = UDim2.fromOffset(98, 14), size = UDim2.fromOffset(W - 56 - 300, 36), alignX = Enum.TextXAlignment.Left, z = 6 })
		M.text(f, r.Desc, 18, { name = "Desc", pos = UDim2.fromOffset(98, 52), size = UDim2.fromOffset(W - 56 - 300, 26), alignX = Enum.TextXAlignment.Left, z = 6, w = 2, color = Toy.MUTED }).TextScaled = true
		M.new("UITextSizeConstraint", f.Desc, { MaxTextSize = 18 })
		K.button(f, "Toggle", UDim2.fromOffset(W - 56 - 176, 16), Vector2.new(156, ROW_H - 32), K.C.buy, "OUI", 30, 6)
		K.soft(f, 8, 0.25)
		rows[r.Id] = f
	end
	K.finish(gui, nil, playerGui)

	local state = {}
	local function set(id: string, value: boolean | number)
		state[id] = value
		local on = value ~= false and value ~= 0
		local b = rows[id].Toggle
		Toy.paint(gui, b, if on then K.C.buy else K.C.close)
		b.Label.Text = if type(value) == "number" then `{value} %` elseif on then "OUI" else "NON"
	end
	local function load()
		for _, r in ROWS do
			local v = player:GetAttribute("Set" .. r.Id)
			set(r.Id, if type(v) == type(r.Default) then v else r.Default) -- valeur par défaut tant que rien n'est chargé
		end
	end
	for _, r in ROWS do
		player:GetAttributeChangedSignal("Set" .. r.Id):Connect(load)
		S.press(rows[r.Id].Toggle, function()
			local old = state[r.Id]
			local value = if type(old) == "number" then (if old > 0 then old - 25 else 100) else not old
			set(r.Id, value)
			Net.Send("Setting", r.Id, value)
			task.delay(1.5, load) -- refus du serveur (trop vite, sauvegarde pas chargée) : on revient à sa valeur
		end, 1.06)
	end
	load()
	S.window(gui, Vector2.new(W, H), function()
		local list = {}
		for _, r in ROWS do
			table.insert(list, rows[r.Id])
		end
		S.cascade(list, 0.06)
	end)
	return gui
end

return SettingsMenu
