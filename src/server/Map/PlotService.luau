--!strict
-- Attribution dynamique des terrains (IMP-002). Serveur uniquement, aucun remote.
-- Arrivée : premier terrain libre. Départ : terrain libéré.
-- Réplication : attribut OwnerUserId sur le terrain, attribut PlotIndex sur le joueur.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapConfig = require(ReplicatedStorage.Shared.MapConfig)

local PenAppearance = require(ReplicatedStorage.Shared.Shop.PenAppearance)

local PlotService = {}

local plots: { Model } = {}
local owners: { [Player]: Model } = {}

local function setSignText(plot: Model, text: string)
	local sign = plot:FindFirstChild("Sign")
	local label = sign and sign:FindFirstChild("Owner", true)
	if label and label:IsA("TextLabel") then
		label.Text = text
	end
end

local function assign(player: Player)
	if owners[player] then
		return
	end
	for _, plot in plots do
		if plot:GetAttribute("OwnerUserId") == 0 then
			owners[player] = plot
			plot:SetAttribute("OwnerUserId", player.UserId)
			player:SetAttribute("PlotIndex", plot:GetAttribute("PlotIndex"))
			setSignText(plot, player.DisplayName)
			return
		end
	end
	warn(`[PlotService] Aucun terrain libre pour {player.Name} (serveur plein : régler Max Players à {#plots}).`)
end

local function release(player: Player)
	local plot = owners[player]
	if not plot then
		return
	end
	owners[player] = nil
	plot:SetAttribute("OwnerUserId", 0)
	setSignText(plot, MapConfig.Plot.FreeText)
	PenAppearance.set(plot, 1)
	-- Serveur plein : l'arrivant entre parfois avant que le partant libère son terrain. Il le reçoit ici.
	for _, waiting in Players:GetPlayers() do
		if waiting ~= player then
			assign(waiting)
		end
	end
end

function PlotService.getPlot(player: Player): Model?
	return owners[player]
end

function PlotService.start(plotsFolder: Folder)
	plots = {}
	for _, child in plotsFolder:GetChildren() do
		if child:IsA("Model") then
			table.insert(plots, child)
		end
	end
	table.sort(plots, function(a, b)
		return (a:GetAttribute("PlotIndex") :: number) < (b:GetAttribute("PlotIndex") :: number)
	end)

	Players.PlayerAdded:Connect(assign)
	Players.PlayerRemoving:Connect(release)
	-- Joueurs arrivés avant la connexion (Studio, démarrage lent).
	for _, player in Players:GetPlayers() do
		assign(player)
	end
end

return PlotService
