--!strict
-- Tutoriel d'introduction, côté joueur (IMP-219) : fait jouer au guide l'étape publiée par le serveur (attribut
-- TutorialStep, voir TutorialService). Ne valide rien : le serveur seul fait avancer les étapes.
-- En course (IMP-220) : il court à côté du joueur ; les consignes passent par le bandeau.
-- Flèche de direction, contour et anneau : TutorialMarks.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BlockView = require(script.Parent.Parent.Creatures.BlockView)
local CreatureTemplates = require(script.Parent.Parent.Creatures.CreatureTemplates)
local Difficulty = require(ReplicatedStorage.Shared.Run.Difficulty)
local HubHud = require(script.Parent.Parent.Hub.HubHud)
local RunConfig = require(ReplicatedStorage.Shared.Run.RunConfig)
local RunController = require(script.Parent.Parent.Run.RunController)
local SanctuaryMenu = require(script.Parent.Parent.Creatures.SanctuaryMenu)
local TutorialBanner = require(script.Parent.TutorialBanner)
local TutorialGuide = require(script.Parent.TutorialGuide)
local TutorialMarks = require(script.Parent.TutorialMarks)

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

-- Bandeau de la course.
local RUN_TEXT = {
	Block = "Passe sur la voie du bloc pour le sauver !",
	Danger = "Un choc te fait perdre un bloc, et le gardien te poursuit !",
	Secure = "Sécuriser garde tes blocs. Continuer mène à la zone suivante, mais tu risques tout !",
	Empty = "Tu n'as pas encore sauvé ton bloc : choisis Continuer !",
}

local START_SPOT = Vector3.new(14, RunConfig.FloorTop, RunConfig.StartLineZ + 30) -- à côté du tapis, avant la zone de départ
local LINE = Vector3.new(0, RunConfig.FloorTop, RunConfig.StartLineZ)
local PLOT_SPOT = Vector3.new(-26, 0, -31) -- dans le terrain, au bout de la première rangée de blocs : rien ne le cache
local BLOCK_SIDE = 6 -- studs : à l'ouverture, il se place devant le bloc, un peu de côté
local FRONT_Z = -37 -- entre l'entrée du terrain et la première rangée de blocs
local GREET_TIME = 2.5 -- s sur place avant de partir, pour laisser lire
local CARD_TIME = 4 -- s : la carte de la créature d'abord, la bulle ensuite
local REMIND = 12 -- s sans progrès : il répète sa phrase
local APPEAR_AHEAD, APPEAR_SIDE = 11, 9 -- studs devant le joueur, et sur le côté : sinon son personnage le cache
local LOST = 120 -- studs : trop loin (réapparition, retour de course), il revient près du joueur
local BYE_TIME = 5
local DEPOSIT_SPOT = Vector3.new(0, 0, -36) -- entrée du terrain, montrée par la flèche
-- En course.
local RUN_SPOT = Vector2.new(6.5, 1) -- studs : à droite du joueur et à sa hauteur, il ne cache pas plus la piste que lui ; à gauche sur la dernière voie
local RUN_JOIN = 5 -- par seconde : vitesse à laquelle il rejoint sa place, changements de voie compris
local HOP_AHEAD = 10 -- studs : il décolle avant l'obstacle (à la vitesse de la zone 1)
local ARROW_AIM = 12 -- studs : en course, la flèche vise un point aussi proche, pour que la voie du bloc se voie bien
local BLOCK_RANGE = 210 -- studs : 7 s avant le bloc
local DANGER_TIME = 8 -- s
local CHECKPOINT_METERS = 130 -- m avant la fin de la zone : 13 s pour lire
local GRACE = 0.3 -- s sans image de course avant de le faire partir

local guide: TutorialGuide.TutorialGuide? = nil
local step = ""
local since = 0 -- début de l'étape (os.clock)
local said, saidAt = "", 0
local running = false -- course du tutoriel en cours
local runAt = 0 -- dernière image de course (os.clock)
local away = 0 -- depuis quand il n'a plus rien à faire là, 0 sinon
local cheer = false -- saut de joie à faire dès que l'écran est libre
local blockAt = 0 -- dernière fois qu'un bloc était en vue
local lastZ = 0
local spot = Vector2.zero -- sa place sur le parcours : x, et distance devant le coureur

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
	local root = rootOf()
	local marks: TutorialMarks.Show = { From = root and root.Position }
	local text = (TEXT :: { [string]: string })[step]
	if player:GetAttribute("RunState") ~= "Idle" then
		text = "" -- départ imminent : la caméra est sur le joueur
	elseif (player:WaitForChild("PlayerGui")):GetAttribute("MenuOpen") == true then
		-- Fenêtre ouverte (bilan de course, réglages) : il attend, sans rien montrer.
		since = os.clock()
		g:point(nil)
		TutorialMarks.clear()
		say(g, "")
		return
	elseif cheer and os.clock() - since > 0.5 then
		cheer = false
		g:joy()
	end
	if step == "Start" or step == "Line" then
		goal, target = START_SPOT, LINE
		marks.To = LINE
	elseif step == "Deposit" or step == "Open" then
		local origin = BlockView.plotOrigin(player)
		goal = origin and origin * PLOT_SPOT
		local block = BlockView.blockOf(player:GetAttribute("TutorialBlock") :: string?)
		target = if block then block:GetPivot().Position else goal
		if step == "Open" and block then
			local at = block:GetPivot().Position
			marks.To, marks.Outline = at, block
			if origin then
				goal = origin * Vector3.new(origin:PointToObjectSpace(at).X + BLOCK_SIDE, 0, FRONT_Z)
			end
		elseif origin then
			marks.To = origin * DEPOSIT_SPOT
		end
		if step == "Open" and not g.Arrived then
			text = TEXT.OpenFar
		end
	elseif step == "Menu" then
		if os.clock() - since < CARD_TIME then
			text = ""
		else
			marks.Ring = HubHud.rail and HubHud.rail:FindFirstChild("OpenSanctuary") :: GuiObject?
		end
	end
	if goal and os.clock() - since >= GREET_TIME then
		g:goTo(goal)
	end
	g:point(target)
	TutorialMarks.show(marks)
	say(g, text or "")
	if said ~= "" and os.clock() - saidAt > REMIND and (g.Arrived or g.Waiting) then
		saidAt = os.clock()
		g:say(said) -- même phrase, la bulle rebondit
	end
end

-- Consigne du moment, d'après l'étape du serveur et ce qui arrive devant le coureur.
local function advice(meters: number, block: Vector3?): string
	local _, _, finish = Difficulty.zoneAt(meters)
	local close = finish - meters < CHECKPOINT_METERS
	if step == "Secure" then
		return if close then RUN_TEXT.Secure elseif os.clock() - since < DANGER_TIME then RUN_TEXT.Danger else ""
	end
	if block then
		blockAt = os.clock()
	end
	-- Juste après le bloc : le temps que le serveur confirme qu'il est dans le sac.
	return if os.clock() - blockAt < 0.8 then RUN_TEXT.Block elseif close then RUN_TEXT.Empty else TutorialBanner.controls()
end

-- Hauteur du guide à `x`, `z` : par-dessus les obstacles, baissé sous ceux qui passent au-dessus.
local boxes: { any } = {}
local function hop(frame: RunController.Frame, x: number, z: number, speed: number): number
	local top, duck = 0, 0
	local ahead = HOP_AHEAD * math.max(1, speed)
	for _, box in frame.Track:hitboxesNear(z, ahead + 2, boxes, frame.Runner.FurthestZ) do
		if x + 2 > box.MinX and x - 2 < box.MaxX and box.BackZ < z + 2 and box.FrontZ > z - ahead then
			if box.Kind == "High" then
				duck = math.min(duck, (box.Bottom or 0) - TutorialGuide.Height)
			elseif box.Category ~= "Ground" then
				top = math.max(top, box.Height or 0)
			end
		end
	end
	return RunConfig.FloorTop + (if top > 0 then top else duck)
end

-- Chaque image de la course du tutoriel.
local function onRun(dt: number, frame: RunController.Frame)
	local runner = frame.Runner
	if step ~= "Line" and step ~= "Run" and step ~= "Secure" then
		return -- bloc déjà sécurisé, le joueur repart courir : rien à lui apprendre
	end
	runAt = os.clock()
	local busy = runner.Captured or runner.Warped or runner.Aloft
	if busy or not CreatureTemplates.isSettled(CreatureTemplates.First) then
		dismiss()
		TutorialMarks.clear()
		TutorialBanner.set("")
		return
	end
	local menu = frame.Menu
	local block = if step ~= "Secure" and not menu then frame.Creatures:nextSpot(runner, BLOCK_RANGE) else nil
	local choice = menu and menu:button(if step == "Secure" then "Secure" else "Continue")
	TutorialBanner.set(if menu then "" else advice(frame.Meters, block))
	local side = if runner.Lane < RunConfig.LaneCount then 1 else -1 -- côté du guide : toujours sur les voies
	local root = rootOf()
	local from = root and root.Position
	TutorialMarks.show({
		From = from,
		To = if from and block then Vector3.new(block.X, from.Y, math.max(block.Z, runner.Z - ARROW_AIM)) else nil,
		Close = true,
		Side = -side,
		Ring = choice,
	})

	local g = guide
	if g and (g:position() - Vector3.new(runner.X, 0, runner.Z)).Magnitude > LOST then
		dismiss()
		g = nil
	end
	local goal = Vector2.new(runner.X + side * RUN_SPOT.X, RUN_SPOT.Y)
	goal += Vector2.new(0, math.max(0, RUN_SPOT.X - math.abs(spot.X - runner.X))) -- il change de côté en passant devant
	local function place(): Vector3
		return Vector3.new(spot.X, RunConfig.FloorTop, runner.Z - spot.Y)
	end
	if not g then
		spot = goal
		g = TutorialGuide.new(place(), workspace)
		guide = g
	elseif not running then -- il arrive du hub : il rattrape le joueur en courant
		local at = g:position()
		spot = Vector2.new(at.X, runner.Z - at.Z)
	end
	running = true
	local guideNow = g :: TutorialGuide.TutorialGuide
	spot = spot:Lerp(goal, 1 - math.exp(-dt * RUN_JOIN))
	local at = place()
	say(guideNow, "")
	guideNow:point(block)
	local facing = if menu then Vector3.new(runner.X, 0, runner.Z) - Vector3.new(at.X, 0, at.Z) else -Vector3.zAxis
	local speed = math.max(0, lastZ - runner.Z) / math.max(dt, 1e-3) / RunConfig.Speed
	guideNow:run(dt, Vector3.new(at.X, hop(frame, at.X, at.Z, speed), at.Z), facing, speed)
	lastZ = runner.Z
end

local function leaveRun()
	if running then
		running = false
		dismiss()
		TutorialBanner.set("")
		TutorialMarks.clear()
	end
end

-- Fin : félicitations une fois la fenêtre du Sanctuaire refermée, puis il s'en va pour toujours.
local function farewell(g: TutorialGuide.TutorialGuide)
	TutorialMarks.clear()
	RunController.OnFrame = nil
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
	elseif new == "Menu" or (new == "Secure" and old == "Run") then
		g:joy()
	end
end

function TutorialController.start()
	RunController.OnFrame = onRun
	player:GetAttributeChangedSignal("TutorialStep"):Connect(onStep)
	onStep()
	RunService.Heartbeat:Connect(function(dt: number)
		local root = rootOf()
		if step == "" then
			if guide and root then
				guide:step(dt, root.Position) -- adieux
			end
			return
		elseif os.clock() - runAt < GRACE then
			return -- onRun s'en occupe
		end
		leaveRun()
		local state = player:GetAttribute("RunState")
		if state == "Running" or step == "Run" or step == "Secure" or (root and root.Position.Z < RunConfig.StartLineZ) then
			away = if away == 0 then os.clock() else away
			if os.clock() - away > GRACE then -- la ligne vient peut-être d'être franchie : onRun prend la suite
				dismiss()
				TutorialMarks.clear()
			end
			return
		elseif not root or not CreatureTemplates.isSettled(CreatureTemplates.First) then
			return
		end
		away = 0
		local g = guide
		if not g or (root.Position - g:position()).Magnitude > LOST then
			g = summon(root)
			cheer = step == "Deposit"
		end
		direct(g)
		g:step(dt, root.Position)
	end)
end

return TutorialController
