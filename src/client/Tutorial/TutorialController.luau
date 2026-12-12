--!strict
-- Tutoriel d'introduction, côté joueur (IMP-219) : fait jouer au guide l'étape publiée par le serveur (attribut
-- TutorialStep, voir TutorialService). Ne valide rien : le serveur seul fait avancer les étapes.
-- Au hub seulement ; en course, le guide n'est pas là.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BlockView = require(script.Parent.Parent.Creatures.BlockView)
local CreatureTemplates = require(script.Parent.Parent.Creatures.CreatureTemplates)
local RunConfig = require(ReplicatedStorage.Shared.Run.RunConfig)
local SanctuaryMenu = require(script.Parent.Parent.Creatures.SanctuaryMenu)
local TutorialGuide = require(script.Parent.TutorialGuide)

local TutorialController = {}

local player = Players.LocalPlayer

local TEXT = {
	Start = "Bienvenue ! Suis-moi, des créatures ont besoin de toi !",
	Line = "Franchis la ligne : tu courras tout seul !",
	Deposit = "Bravo ! Ramenons ton bloc chez toi.",
	Open = "Frappe-le 5 fois !",
	OpenFar = "Ton bloc t'attend chez toi, suis-moi !", -- reconnexion : le joueur est loin de son terrain
	Menu = "Ouvre ton Sanctuaire pour voir ta créature. Elle te rapporte des pièces !",
	Bye = "Tu sais tout. À toi de jouer !",
}

local START_SPOT = Vector3.new(14, RunConfig.FloorTop, RunConfig.StartLineZ + 30) -- à côté du tapis, avant la zone de départ
local LINE = Vector3.new(0, RunConfig.FloorTop, RunConfig.StartLineZ)
local PLOT_SPOT = Vector3.new(-26, 0, -31) -- dans le terrain, au bout de la première rangée de blocs : rien ne le cache
local GREET_TIME = 2.5 -- s sur place avant de partir, pour laisser lire
local CARD_TIME = 4 -- s : la carte de la créature d'abord, la bulle ensuite
local REMIND = 12 -- s sans progrès : il répète sa phrase
local APPEAR_AHEAD, APPEAR_SIDE = 11, 9 -- studs devant le joueur, et sur le côté : sinon son personnage le cache
local LOST = 120 -- studs : trop loin (réapparition, retour de course), il revient près du joueur
local BYE_TIME = 5

local guide: TutorialGuide.TutorialGuide? = nil
local step = ""
local since = 0 -- début de l'étape (os.clock)
local said, saidAt = "", 0

local function rootOf(): BasePart?
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function say(g: TutorialGuide.TutorialGuide, text: string)
	if text ~= said then
		said, saidAt = text, os.clock()
		g:say(text)
	end
end

local function dismiss()
	if guide then
		guide:Destroy()
		guide, said = nil, ""
	end
end

local function summon(root: BasePart): TutorialGuide.TutorialGuide
	dismiss()
	local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	local ahead = if look.Magnitude > 0.1 then look.Unit else -Vector3.zAxis
	local side = if root.Position:Dot(ahead:Cross(Vector3.yAxis)) > 0 then -1 else 1 -- vers le milieu de l'île
	local g = TutorialGuide.new(root.Position + ahead * APPEAR_AHEAD + ahead:Cross(Vector3.yAxis) * side * APPEAR_SIDE, workspace)
	guide, since = g, os.clock()
	return g
end

-- Où va le guide, ce qu'il montre, ce qu'il dit.
local function direct(g: TutorialGuide.TutorialGuide)
	local goal: Vector3? = nil
	local target: Vector3? = nil
	local text = (TEXT :: { [string]: string })[step]
	if step == "Start" or step == "Line" then
		goal, target = START_SPOT, LINE
	elseif step == "Deposit" or step == "Open" then
		local origin = BlockView.plotOrigin(player)
		goal = origin and origin * PLOT_SPOT
		local block = BlockView.blockOf(player:GetAttribute("TutorialBlock") :: string?)
		target = if block then block:GetPivot().Position else goal
		if step == "Open" and not g.Arrived then
			text = TEXT.OpenFar
		end
	elseif step == "Menu" and os.clock() - since < CARD_TIME then
		text = ""
	end
	if goal and os.clock() - since >= GREET_TIME then
		g:goTo(goal)
	end
	g:point(target)
	say(g, text or "")
	if said ~= "" and os.clock() - saidAt > REMIND and (g.Arrived or g.Waiting) then
		saidAt = os.clock()
		g:say(said) -- même phrase, la bulle rebondit
	end
end

-- Fin : félicitations une fois la fenêtre du Sanctuaire refermée, puis il s'en va pour toujours.
local function farewell(g: TutorialGuide.TutorialGuide)
	g:point(nil)
	say(g, "")
	while SanctuaryMenu.gui and SanctuaryMenu.gui:GetAttribute("Open") == true do
		task.wait(0.2)
	end
	if guide ~= g then
		return
	end
	local root = rootOf()
	if root and (root.Position - g:position()).Magnitude > LOST / 2 then
		g = summon(root)
	end
	g:joy()
	say(g, TEXT.Bye)
	task.wait(BYE_TIME)
	if guide == g then
		dismiss()
	end
end

local function onStep()
	local new = player:GetAttribute("TutorialStep")
	new = if type(new) == "string" then new else ""
	if new == step then
		return
	end
	local old = step
	step, since = new, os.clock()
	local g = guide
	if not g then
		return
	elseif new == "" then
		task.spawn(farewell, g)
	elseif new == "Line" and old == "Start" then
		since = 0 -- déjà en route : pas de nouvelle pause
	elseif new == "Open" and old == "Deposit" then
		since = 0
	elseif new == "Menu" then
		g:joy()
	end
end

function TutorialController.start()
	player:GetAttributeChangedSignal("TutorialStep"):Connect(onStep)
	onStep()
	RunService.Heartbeat:Connect(function(dt: number)
		local root = rootOf()
		if step == "" then
			if guide and root then
				guide:step(dt, root.Position) -- adieux
			end
			return
		elseif player:GetAttribute("RunState") ~= "Idle" or step == "Run" or step == "Secure" then
			dismiss()
			return
		elseif not root or not CreatureTemplates.isSettled(CreatureTemplates.First) then
			return
		elseif root.Position.Z < RunConfig.StartLineZ then
			return -- course finie, pas encore revenu au hub
		end
		local g = guide
		if not g or (root.Position - g:position()).Magnitude > LOST then
			g = summon(root)
			if step == "Deposit" then
				g:joy()
			end
		end
		direct(g)
		g:step(dt, root.Position)
	end)
end

return TutorialController
