--!strict
-- Orchestration côté client d'une course (IMP-008).
--
-- Le serveur décide du départ et de la fin ; il envoie la graine du parcours. Le client construit
-- SON parcours (un parcours par joueur, choix validé), fait avancer le personnage, compte la
-- distance et affiche l'interface.
--
-- Départ (IMP-009) : le serveur envoie RunPrepare quand le joueur entre dans la zone devant la
-- ligne. Le client joue la séquence (arrêt, posture, élan). Quand le personnage franchit la
-- ligne, la course commence : génération du parcours, distance à 0, interface, monde courbé.
-- Le serveur confirme de son côté (RunStarted) et annule la séquence si elle n'aboutit pas.
--
-- Hors course : le segment 0 est affiché derrière la ligne de départ (aperçu de la forêt).
-- Les autres coureurs sont affichés en transparence (ils courent sur leur propre parcours).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Janitor = require(ReplicatedStorage.LihFolk.Janitor)
local Net = require(ReplicatedStorage.LihFolk.Net)
local BiomeManager = require(ReplicatedStorage.Shared.Run.BiomeManager)
local BlackHole = require(ReplicatedStorage.Shared.Run.BlackHole)
local BonusConfig = require(ReplicatedStorage.Shared.Run.BonusConfig)
local BonusManager = require(script.Parent.BonusManager)
local CheckpointConfig = require(ReplicatedStorage.Shared.Run.CheckpointConfig)
local CaptureScene = require(script.Parent.CaptureScene)
local CheckpointGate = require(script.Parent.CheckpointGate)
local Endurance = require(ReplicatedStorage.Shared.Run.Endurance)
local CheckpointMenu = require(script.Parent.CheckpointMenu)
local CoinGenerator = require(ReplicatedStorage.Shared.Run.CoinGenerator)
local CoinManager = require(script.Parent.CoinManager)
local CreatureConfig = require(ReplicatedStorage.Shared.Creatures.CreatureConfig)
local CreatureManager = require(script.Parent.Parent.Creatures.CreatureManager)
local DistanceManager = require(ReplicatedStorage.Shared.Run.DistanceManager)
local Difficulty = require(ReplicatedStorage.Shared.Run.Difficulty)
local GuardianPursuit = require(ReplicatedStorage.Shared.Run.GuardianPursuit)
local GuardianEntrance = require(script.Parent.GuardianEntrance)
local GuardianView = require(script.Parent.GuardianView)
local DangerView = require(script.Parent.DangerView)
local GemManager = require(script.Parent.GemManager)
local Hyperspace = require(script.Parent.Hyperspace)
local RunnerController = require(script.Parent.RunnerController)
local RunHud = require(script.Parent.RunHud)
local RunResult = require(script.Parent.RunResult)
local RunVFX = require(script.Parent.RunVFX)
local SegmentManager = require(script.Parent.SegmentManager)
local SkyPath = require(ReplicatedStorage.Shared.Run.SkyPath)
local SkyPathView = require(script.Parent.SkyPathView)
local StartMenu = require(script.Parent.StartMenu)
local TrackGenerator = require(script.Parent.TrackGenerator)
local WorldBend = require(script.Parent.WorldBend)
local RunConfig = require(ReplicatedStorage.Shared.Run.RunConfig)
local RunRules = require(ReplicatedStorage.Shared.Run.RunRules)
local EventConfig = require(ReplicatedStorage.Shared.Events.EventConfig)
local UI = require(ReplicatedStorage.Shared.UI.FolkStud)

local player = Players.LocalPlayer

local RunController = {}

-- Tutoriel (IMP-220) : appelé à chaque image de course, après tout le reste, pour que le guide suive le coureur sans retard.
export type Frame = {
	Runner: RunnerController.RunnerController,
	Track: TrackGenerator.TrackGenerator,
	Creatures: CreatureManager.CreatureManager,
	Menu: CheckpointMenu.CheckpointMenu?,
	Meters: number,
}
RunController.OnFrame = nil :: ((dt: number, frame: Frame) -> ())?

type Current = {
	RunId: number,
	Seed: number,
	Rules: RunRules.Rules, -- choisies par le serveur (IMP-083)
	Janitor: Janitor.Janitor,
	Runner: RunnerController.RunnerController,
	Distance: DistanceManager.DistanceManager?, -- créée au franchissement de la ligne
	CrossedAt: number?,
	Ambience: ColorCorrectionEffect?, -- teinte du biome (IMP-014), propre à ce joueur, retirée en fin de course
	Guardian: GuardianView.GuardianView,
	Pursuit: GuardianPursuit.GuardianPursuit?, -- dès la ligne franchie (IMP-043)
	Gate: CheckpointGate.CheckpointGate?,
	Menu: CheckpointMenu.CheckpointMenu?, -- décision en cours (IMP-042)
	Sky: SkyPathView.SkyPathView?, -- voie céleste (IMP-180)
	SkyGone: boolean?, -- tombé ou redescendu
	SkyPaths: { SkyPath.Path }?, -- les suivantes
	Portals: { BlackHole.Portal }?, -- portails trou noir à venir (IMP-195)
	PortalView: BasePart?, -- le prochain, affiché à l'approche
	Warp: Hyperspace.Hyperspace?, -- hyperespace en cours
	Vfx: RunVFX.RunVFX?, -- ambiance et effets du coureur (IMP-036)
}

local segments: SegmentManager.SegmentManager
local track: TrackGenerator.TrackGenerator
local bend: WorldBend.WorldBend
local coins: CoinManager.CoinManager -- pièces de course (IMP-033)
local bonuses: BonusManager.BonusManager -- bonus temporaires (IMP-035)
local creatures: CreatureManager.CreatureManager -- créatures du parcours (IMP-050)
local gems: GemManager.GemManager -- gemmes du parcours (IMP-075)
local current: Current? = nil
local ghostHidden: { [Player]: boolean } = {}
local showAllGhosts: () -> () -- défini plus bas
local testBendScale = 1 -- banc de test Studio : comparer avec / sans courbure
-- Banc de test Studio (IMP-147) : course accélérée jusqu'à `Until` mètres, sans chocs, « Continuer » automatique.
local bench: { Until: number }? = nil
local BENCH_SPEED = 6

local GHOST_TRANSPARENCY = 0.6

-- Tempête (IMP-127) : l'atmosphère du jeu se couvre, chez ce joueur seulement. `weight` : 0 = temps normal, 1 = ciel couvert.
local STORM = { Density = 0.38, Haze = 2.6, Offset = 0.5, Color = Color3.fromRGB(206, 218, 234), Decay = Color3.fromRGB(176, 192, 214) }
local clear: { [string]: any }? = nil
local stormWeight = 0

local function setStorm(weight: number)
	local atmosphere = game:GetService("Lighting"):FindFirstChildOfClass("Atmosphere") :: any
	if weight == stormWeight or not atmosphere then
		return
	end
	stormWeight = weight
	local base = clear or { Density = atmosphere.Density, Haze = atmosphere.Haze, Offset = atmosphere.Offset, Color = atmosphere.Color, Decay = atmosphere.Decay }
	clear = base
	for name, value in STORM :: { [string]: any } do
		atmosphere[name] = if typeof(value) == "Color3" then base[name]:Lerp(value, weight) else math.lerp(base[name], value, weight)
	end
end

-- Courbure appliquée aux obstacles animés (rocher roulant, IMP-014).
local function bendCFrame(flat: CFrame, z: number): CFrame
	return bend:bendCFrame(flat, z)
end

local function endLocal()
	local run = current
	if not run then
		return
	end
	current = nil
	run.Janitor:Cleanup()
	showAllGhosts()
	bend:clear() -- tout à plat avant le retour des segments en réserve
	track:showPreview()
end

local function startLocal(runId: number, seed: number, rules: RunRules.Rules, startZone: number)
	endLocal()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 then
		return
	end

	local janitor = Janitor.new()
	local runner = RunnerController.new(character, track)
	runner.OneLife = rules.OneLife
	runner.StartShift = CheckpointConfig.startMeters(startZone) * RunConfig.StudsPerMeter
	janitor:Add(function()
		runner:stop()
	end)
	-- Gardien (IMP-043) : hors de vue pendant la séquence de départ ; il arrive ligne franchie (GuardianEntrance, IMP-137).
	local guardian = GuardianView.new(workspace, rules.RedEyes)
	guardian:update(0, RunConfig.StartLineZ + 5000, RunConfig.StartLineZ, 0, 0, 0)
	janitor:Add(function()
		guardian:Destroy()
	end)
	local run: Current = { Guardian = guardian, Pursuit = nil, RunId = runId, Seed = seed, Rules = rules, Janitor = janitor, Runner = runner, Distance = nil, CrossedAt = nil }
	current = run

	runner.LineCrossed:Connect(function()
		if current ~= run then
			return
		end
		run.CrossedAt = os.clock()
		RunController._beginRun(run)
	end)

	janitor:Add(RunService.Heartbeat:Connect(function(dt: number)
		local distance = run.Distance
		if not distance or not run.CrossedAt then
			return -- séquence de départ : rien n'est compté ni généré
		end
		track:update(runner.Z)
		distance:updateFromZ(runner.Z)
		bend.Strength = math.min(1, (os.clock() - run.CrossedAt) / RunConfig.BendRampTime) * testBendScale
		bend.CenterAt = if runner.ForkSide ~= 0 then function(z: number): number
			return runner:centerXAt(z)
		end else nil
		bend.Side = runner.ForkSide
		bend:update(runner.Z)
		track:animate(runner.Z, bendCFrame, runner.FurthestZ)
		if run.Gate then
			run.Gate:update(runner.Z, bendCFrame)
		end
		if run.SkyPaths and not runner.Sky and (not run.Sky or run.Sky.Done) then
			local path = table.remove(run.SkyPaths, 1) -- voie céleste suivante
			runner:setSkyPath(path)
			run.Sky, run.SkyGone = if path then SkyPathView.new(workspace, path) else nil, false
			if not path then
				run.SkyPaths = nil
			end
		end
		if run.Sky then
			run.Sky:update(dt, RunConfig.StartLineZ - runner.Z, runner.Sky, run.SkyGone == true, bendCFrame, runner.Z)
		end
		if run.Menu then
			run.Menu:update(dt)
		end
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") and not runner.Warped then -- bonus en pause dans l'hyperespace (le serveur aussi)
			bonuses:update(dt, runner, root.CFrame, bendCFrame, coins) -- règle aussi l'aimant et la traînée du Jetpack
		end
		coins:update(dt, runner, bendCFrame)
		creatures:update(runner, bendCFrame)
		gems:update(runner, bendCFrame)
		if run.Ambience then
			local tint, storm = BiomeManager.ambienceAt(distance.Meters)
			run.Ambience.TintColor = tint
			setStorm(storm)
		end
		if run.Vfx then
			run.Vfx:update(dt, distance.Biome.Entry.Id)
		end
		RunController._updateGhosts(runner.Z)
		local onFrame = RunController.OnFrame
		if onFrame then
			onFrame(dt, { Runner = runner, Track = track, Creatures = creatures, Menu = run.Menu, Meters = distance.Meters })
		end
	end))
	janitor:Add(humanoid.Died:Connect(endLocal))
	janitor:Add(character.AncestryChanged:Connect(function(_, parent)
		if not parent then
			endLocal()
		end
	end))

	runner:start()
end

-- Lancement officiel, au franchissement de la ligne par le personnage.
function RunController._beginRun(run: Current)
	local runner = run.Runner
	local janitor = run.Janitor
	track.OnLoad = function(segment)
		bend:add(segment)
		coins:load(segment)
		bonuses:load(segment)
		creatures:load(segment)
	end
	track.OnUnload = function(segment)
		coins:unload(segment)
		bonuses:unload(segment)
		creatures:unload(segment)
		bend:remove(segment)
	end
	coins:startRun(run.Seed)
	bonuses:startRun(run.Seed)
	creatures:startRun(run.Seed)
	janitor:Add(function()
		track.OnLoad = nil
		track.OnUnload = nil
		coins:finish() -- derniers ramassages envoyés, pièces rangées
		bonuses:finish(runner)
		creatures:startRun(nil)
		gems:clear()
	end)
	-- L'océan du hub est plat : il trahirait la courbure. Masqué pour ce joueur pendant la course.
	local map = workspace:FindFirstChild("Map")
	local water = map and map:FindFirstChild("Water")
	if water and water:IsA("BasePart") then
		water.LocalTransparencyModifier = 1
		janitor:Add(function()
			water.LocalTransparencyModifier = 0
		end)
	end
	-- Îles lointaines du hub (IMP-027) : plates elles aussi, et sans l'eau elles flotteraient. Masquées de même.
	local scenery = map and map:FindFirstChild("Scenery")
	if scenery then
		for _, d in scenery:GetDescendants() do
			if d:IsA("BasePart") then
				d.LocalTransparencyModifier = 1
			elseif d:IsA("Smoke") then
				d.Enabled = false
			end
		end
		janitor:Add(function()
			for _, d in scenery:GetDescendants() do
				if d:IsA("BasePart") then
					d.LocalTransparencyModifier = 0
				elseif d:IsA("Smoke") then
					d.Enabled = true
				end
			end
		end)
	end
	-- Teinte d'ambiance du biome : effet local au client, créé ici et détruit en fin de course.
	local ambience = Instance.new("ColorCorrectionEffect")
	ambience.Name = "RunAmbience"
	ambience.TintColor = BiomeManager.ambienceAt(0)
	ambience.Parent = game:GetService("Lighting")
	run.Ambience = ambience
	janitor:Add(ambience)
	janitor:Add(function()
		setStorm(0)
	end)
	track:startRun(run.Seed, run.Rules)
	track:update(runner.Z) -- segment du départ installé tout de suite (même image)
	local distance = DistanceManager.new(runner.StartShift / RunConfig.StudsPerMeter)
	run.Distance = distance
	local vfx = RunVFX.new(runner)
	run.Vfx = vfx
	janitor:Add(function()
		vfx:Destroy()
	end)
	local hud = RunHud.new(run.Rules.OneLife)
	janitor:Add(function()
		hud:Destroy()
		distance:Destroy()
	end)

	-- Voie céleste (IMP-180).
	local allSky = SkyPath.forRun(run.Seed, run.Rules)
	local skyPaths = {}
	for _, path in allSky do
		if path.Spring.At >= runner.StartShift then -- derrière le départ choisi : sautée
			table.insert(skyPaths, path)
			creatures:addReward(path)
		end
	end
	run.SkyPaths = skyPaths
	run.Portals = BlackHole.forRun(run.Seed, run.Rules, allSky) -- même liste que le serveur : mêmes portails
	janitor:Add(function()
		if run.Sky then
			run.Sky:Destroy()
		end
		if run.PortalView then
			run.PortalView:Destroy()
		end
		if run.Warp then
			run.Warp:Destroy()
		end
	end)
	runner.SkyChanged:Connect(function(change: string)
		if change == "Up" then
			hud:toast("Voie céleste !", 1.5, UI.LIME)
			return
		end
		run.SkyGone = true
		if change == "Done" then
			hud:toast("Voie céleste réussie !", 2, UI.LIME)
		end
	end)

	-- Poursuite (IMP-043) : calculée au même pas que le coureur (même horloge : une image lente ne change
	-- pas la distance). La capture est annoncée au serveur, qui termine la course et perd les pièces.
	local endurance = player:GetAttribute("EnduranceLevel")
	local pursuit = GuardianPursuit.new(runner.Z, run.Rules.GuardianClose, if type(endurance) == "number" then endurance else 0)
	run.Pursuit = pursuit
	local entrance = GuardianEntrance.new(run.Guardian, bendCFrame)
	janitor:Add(function()
		entrance:Destroy()
	end)
	local caught = false
	local updatePortal: () -> ()
	-- Capture (IMP-123) : scène d'environ une seconde, puis `finish` annonce la fin de course au serveur.
	local scene: CaptureScene.CaptureScene? = nil
	local function capture(finish: () -> ())
		caught = true
		coins:_send(true)
		runner:capture()
		track:hideAround(runner.Z, 40, 60)
		creatures:hide()
		local new = CaptureScene.new(run.Guardian, runner, finish)
		scene = new
		janitor:Add(function()
			new:Destroy()
		end)
	end
	runner.Hit:Connect(function(_box, category: string)
		if bench and RunConfig.metersAt(runner.Z) < bench.Until then
			return -- banc de test : chocs ignorés pendant le trajet accéléré
		end
		if caught or category == "Ground" then
			return -- piège au sol : ralentissement seulement (IMP-159)
		end
		if run.Rules.OneLife then -- fin de course (IMP-084)
			capture(function()
				Net.Send("RunHit", category)
			end)
			return
		end
		Net.Send("RunHit", category) -- créatures perdues (IMP-050)
		pursuit:hit()
	end)
	-- Après une dernière chance (IMP-095) : bords rouges et jauge jusqu'à EscapeGap, puis « Tu l'as semé ! ».
	local danger = DangerView.new()
	janitor:Add(function()
		danger:Destroy()
	end)
	local wasDanger = false
	local escapedUntil = 0
	local lostUntil = 0 -- nom de la créature perdue affiché (IMP-107)
	local function showDanger(dt: number)
		local progress = pursuit:escape()
		if wasDanger and not progress and not pursuit.Safe then
			escapedUntil = os.clock() + 1.5
			danger:escaped()
			hud:toast("Tu l'as semé !", 1.5, UI.LIME)
		end
		wasDanger = progress ~= nil
		runner:setWary(wasDanger)
		danger:update(dt, progress)
		hud:setEscape(progress or if os.clock() < escapedUntil and not pursuit.Safe then 1 else nil)
	end
	-- Portail trou noir (IMP-195) : affiché à l'approche, pris en passant dessus, au sol. L'hyperespace met la course en pause.
	local function enterPortal(portal: BlackHole.Portal, view: BasePart?)
		Net.Send("RunPortalEnter", portal.Index)
		runner:warp(true)
		local warp: Hyperspace.Hyperspace
		warp = Hyperspace.new(runner, function(got: boolean)
			Net.Send("RunPortalDone", if got then 1 else 0)
			runner.OnWarp, runner.WarpInput = nil, nil
			runner:warp(false, BlackHole.FallHeight, BlackHole.LandProtection)
			warp:Destroy()
			run.Warp = nil
			hud:toast(if got then "Caisse cosmique dans le sac !" else "Caisse perdue…", 2.5, if got then UI.COLOR.pink[1] else nil)
		end, view)
		run.Warp = warp
		runner.OnWarp = function(dt: number)
			warp:step(dt)
		end
		runner.WarpInput = function(name: string)
			warp:input(name)
		end
	end
	function updatePortal()
		local portal = run.Portals and run.Portals[1]
		if not portal then
			return
		end
		local dist = RunConfig.StartLineZ - runner.Z
		local enter = not runner.Aloft and not runner.Flying and not runner.Locked and BlackHole.touches(portal, dist, runner.X, runner.Y)
		if enter or dist > portal.At + 20 then
			table.remove(run.Portals :: { BlackHole.Portal }, 1)
			local view = run.PortalView
			run.PortalView = nil
			if enter then
				enterPortal(portal, view) -- l'hyperespace reprend le portail pour l'aspiration (IMP-205)
			elseif view then
				view:Destroy()
			end
			return
		end
		if dist > portal.At - 700 then
			local view = run.PortalView or Hyperspace.portal(workspace)
			run.PortalView = view
			view.CFrame = bendCFrame(CFrame.new(RunConfig.laneX(portal.Lane), RunConfig.FloorTop + BlackHole.Size / 2 + 0.5, RunConfig.StartLineZ - portal.At), runner.Z)
		end
	end
	runner.OnStep = function(dt: number)
		if scene then
			danger:update(dt, nil)
			scene:update(dt)
			return
		end
		local meters = RunConfig.metersAt(runner.Z)
		if bench and meters >= bench.Until then
			bench = nil -- arrivé : vitesse et chocs normaux
			RunConfig.TestSpeedMultiplier = 1
		end
		local speed = Difficulty.speedAt(meters) * runner.Pace * RunConfig.TestSpeedMultiplier
		local hadCharge = pursuit.Charge
		caught = pursuit:step(dt, runner.Z, (Difficulty.zoneAt(meters)), speed, runner.Locked)
		if runner.Aloft then -- hors de portée sur la voie céleste (IMP-180)
			pursuit.Z = math.max(pursuit.Z, runner.Z + GuardianPursuit.LastGap)
			pursuit.Gap = pursuit.Z - runner.Z
			pursuit.Charge = hadCharge -- la dernière chance ne s'y use pas
			caught = false
		end
		if hadCharge and not pursuit.Charge then
			runner:protect()
			hud:toast("Il est juste derrière toi !", 2)
		end
		runner.GuardianGap = pursuit.Gap
		track:fadePassed(runner.Z, pursuit.Gap < RunConfig.CameraDangerGap[1])
		-- Nouvelle zone, nouveau gardien (IMP-098) : changé quand il est trop loin pour être vu.
		if pursuit.Gap + entrance.Away > RunConfig.CameraDangerGap[1] then
			run.Guardian:setZone((Difficulty.zoneAt(meters)))
		end
		entrance:update(dt, runner.Locked, pursuit.Z, runner.Z, runner.X, runner:centerXAt(runner.Z), runner.ForkSide, if runner.Flying then runner.Y else 0)
		hud:setGuardian(pursuit.Gap, pursuit.Gap < RunConfig.CameraDangerGap[1] and not pursuit.Safe, run.Guardian.Zone, run.Rules.RedEyes == true)
		showDanger(dt)
		if caught then
			capture(function()
				Net.Send("RunCaught")
			end)
			return
		end
		updatePortal()
	end
	janitor:Add(function()
		runner.OnStep = nil
		track:fadePassed(runner.Z, false)
	end)

	-- Checkpoints (IMP-042) : ralentissement et menu tout de suite ; le serveur détecte le passage de son
	-- côté, tient son propre délai et décide seul du versement.
	local gate = CheckpointGate.new(workspace)
	run.Gate = gate
	janitor:Add(function()
		gate:Destroy()
		if run.Menu then
			run.Menu:Destroy()
			run.Menu = nil
		end
	end)
	local coinTotal = 0 -- pièces de la course, pour la rangée « En jeu » du checkpoint (IMP-082)
	CheckpointConfig.watch(distance, function(zone: number)
		if run.Menu or caught or current ~= run then
			return
		end
		runner:enterCheckpoint()
		hud:setDeciding(true)
		local menu: CheckpointMenu.CheckpointMenu
		menu = CheckpointMenu.new(zone, function(choice: string)
			coins:_send(true) -- dernières pièces comptées avant la décision
			Net.Send("RunCheckpointChoice", zone, choice)
			if choice == "Continue" then
				menu:Destroy()
				run.Menu = nil
				hud:setDeciding(false)
				runner:leaveCheckpoint()
			else
				-- Filet : si le serveur n'a pas terminé la course (distance refusée), on l'abandonne.
				task.delay(5, function()
					if current == run then
						Net.Send("RunEndRequest")
					end
				end)
			end
		end, {
			Creatures = #CreatureConfig.decodeBag(player:GetAttribute("RunBag")),
			Coins = coinTotal,
			Gems = (player:GetAttribute("RunGems") :: number?) or 0,
		}, run.Rules.OneLife, { Level = pursuit.Endurance, Advised = Endurance.advised(zone + 1) })
		run.Menu = menu
		if bench then
			task.delay(0.3, menu.choose, menu, "Continue")
		end
	end)

	hud:setBiome(distance.Biome.Entry.DisplayName)
	distance.Changed:Connect(function(meters: number)
		hud:setDistance(meters)
	end)
	distance.HundredCrossed:Connect(function(meters: number)
		if os.clock() >= math.max(escapedUntil, lostUntil) then -- ne remplace pas « Tu l'as semé ! » ni « Tu as perdu »
			hud:toast(`{meters} m !`, 1.2)
		end
	end)
	distance.BiomeChanged:Connect(function(info)
		hud:setBiome(if info.NextExpected then `{info.Entry.DisplayName} (bientôt)` else info.Entry.DisplayName)
	end)
	distance.NextBiomeExpected:Connect(function(entry)
		hud:toast(`Prochain biome : {entry.DisplayName} (en construction)`, 4)
	end)
	runner.Hit:Connect(function()
		if not run.Rules.OneLife then
			hud:setHits(runner.Hits)
		end
	end)
	janitor:Add(coins.Collected:Connect(function(total: number)
		coinTotal = total
		hud:setCoins(total)
	end))
	janitor:Add(bonuses.Changed:Connect(function(kind: string, remaining: number?, total: number?)
		hud:setBonus(kind, remaining, total, if kind == "Shield" then runner.Shield else nil)
	end))
	-- Emplacement de bonus (IMP-067).
	janitor:Add(bonuses.SlotChanged:Connect(function(kind: string?, remaining: number)
		hud:setSlot(kind, remaining)
	end))
	runner.BonusRequested:Connect(function()
		bonuses:use()
	end)
	hud.BonusPressed:Connect(function()
		runner:action("RunBonus")
	end)
	-- Sac magique (IMP-050) : contenu tenu par le serveur.
	local carried: { CreatureConfig.Carried } = {}
	local function showBag()
		local bag = CreatureConfig.decodeBag(player:GetAttribute("RunBag"))
		local capacity = player:GetAttribute("BagCapacity")
		hud:setBag(CreatureConfig.usedSlots(bag), if type(capacity) == "number" then capacity else CreatureConfig.BagBase)
		local reward, last = creatures.Reward, bag[#bag]
		if reward and last and CreatureConfig.key(last) == CreatureConfig.key(reward) then
			creatures.Reward = nil -- créature de la voie céleste (IMP-180) : elle a pu en remplacer d'autres
			hud:toast("Bloc scellé dans le sac !", 2)
		elseif #bag > #carried then
			hud:toast("Bloc scellé dans le sac !", 1.5)
		elseif #bag == #carried - 1 and not caught and not runner.Locked then
			-- Choc : une seule créature (IMP-106), dans son bloc, et elle tombe (IMP-107). Fin de course : sac vidé sans chute.
			local lost = CreatureConfig.missing(carried, bag)[1]
			lostUntil = os.clock() + 2
			hud:toast("Tu as perdu un bloc scellé !", 2)
			creatures:drop(lost, runner)
		end
		carried = bag
	end
	showBag()
	janitor:Add(player:GetAttributeChangedSignal("RunBag"):Connect(showBag))
	janitor:Add(creatures.Full:Connect(function()
		hud:toast("Sac magique plein !", 1.5)
	end))
	-- Gemmes de la course (IMP-075), comptées par le serveur.
	janitor:Add(player:GetAttributeChangedSignal("RunGems"):Connect(function()
		local count = player:GetAttribute("RunGems")
		if type(count) == "number" then
			hud:setGems(count)
			if count > 0 then
				hud:toast("Gemme trouvée !", 2)
			end
		end
	end))
	runner.ShieldHit:Connect(function(charges: number)
		hud:toast(if charges > 0 then `Bouclier ! Encore {charges}` else "Bouclier détruit !", 1)
	end)
	hud.ReturnRequested:Connect(function()
		coins:_send(true) -- pièces ramassées juste avant : comptées avant la fin
		Net.Send("RunEndRequest")
	end)
end

local function setGhost(other: Player)
	if other == player or not other.Character then
		return
	end
	local value = if ghostHidden[other] then 1 elseif other:GetAttribute("RunState") == "Running" then GHOST_TRANSPARENCY else 0
	for _, part in other.Character:GetDescendants() do
		if part:IsA("BasePart") then
			part.LocalTransparencyModifier = value
		end
	end
end

-- Monde courbé : un autre coureur loin devant flotterait au-dessus du parcours courbé (il n'est
-- pas courbé, lui) ; il est masqué au-delà de la zone sans courbure.
function RunController._updateGhosts(z: number)
	for _, other in Players:GetPlayers() do
		if other ~= player and other.Character then
			local root = other.Character:FindFirstChild("HumanoidRootPart")
			local hide = root ~= nil and root:IsA("BasePart") and z - root.Position.Z > RunConfig.BendStart
			if (ghostHidden[other] == true) ~= hide then
				ghostHidden[other] = hide
				setGhost(other)
			end
		end
	end
end

function showAllGhosts()
	for other in ghostHidden do
		ghostHidden[other] = nil
		setGhost(other)
	end
end

local function watchPlayer(other: Player)
	if other == player then
		return
	end
	other:GetAttributeChangedSignal("RunState"):Connect(function()
		setGhost(other)
	end)
	other.CharacterAdded:Connect(function()
		task.defer(setGhost, other)
	end)
end

-- Banc de test Studio uniquement : piloter et lire la course depuis les outils de test.
local function installStudioTestHooks()
	if not RunService:IsStudio() then
		return
	end
	local input = Instance.new("BindableEvent")
	input.Name = "RunTestInput"
	input.Event:Connect(function(name: string, value: any)
		if name == "GoToZone" then
			-- Course accélérée jusqu'à 100 m après le début de la zone `value`, lancée depuis le hub si besoin.
			-- Côté serveur, régler l'attribut TestDistanceTolerance du workspace (6 au moins) pendant le Play.
			if type(value) ~= "number" or value < 1 then
				return
			end
			local start = 0
			while (Difficulty.zoneAt(start)) < value do
				start = select(3, Difficulty.zoneAt(start))
			end
			bench = { Until = start + 100 }
			RunConfig.TestSpeedMultiplier = BENCH_SPEED
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if not current and root and humanoid then
				root.CFrame = CFrame.new(0, RunConfig.FloorTop + 4, RunConfig.StartLineZ + RunConfig.PrepZoneDepth + 25)
				task.delay(1, function()
					humanoid:MoveTo(Vector3.new(0, RunConfig.FloorTop + 3, RunConfig.StartLineZ - 30))
				end)
			end
			return
		end
		if name == "StopBench" then
			bench = nil
			RunConfig.TestSpeedMultiplier = 1
			return
		end
		if name == "BendScale" then
			testBendScale = value
			return
		end
		if name == "SetConfig" then
			-- Réglage en direct d'une valeur de RunConfig (caméra, courbure) pour les essais.
			local key, number = value[1], value[2]
			if type(key) == "string" and type(number) == "number" and type((RunConfig :: any)[key]) == "number" then
				(RunConfig :: any)[key] = number
			end
			return
		end
		if name == "Bonus" then
			-- Banc de test : active un bonus sans le ramasser (IMP-035).
			if current and type(value) == "string" and BonusConfig.BaseDuration[value] then
				bonuses:activate(value, current.Runner)
			end
			return
		end
		if name == "GuardianGap" then
			-- Banc de test : place le gardien à `value` studs (IMP-043).
			local pursuit = current and current.Pursuit
			if current and pursuit and type(value) == "number" then
				pursuit.Z = current.Runner.Z + value
			end
			return
		end
		if name == "Checkpoint" then
			-- Banc de test : choix au checkpoint (IMP-042).
			if current and current.Menu then
				current.Menu:choose(value)
			end
			return
		end
		if current then
			current.Runner:action(name)
		end
	end)
	input.Parent = script
	local state = Instance.new("BindableFunction")
	state.Name = "RunTestState"
	state.OnInvoke = function()
		local created, pooled = segments:stats()
		local active = 0
		for _ in track.Active do
			active += 1
		end
		local run = current
		local parts = #segments.Container:GetDescendants()
		if not run then
			return { Running = false, Created = created, Pooled = pooled, Active = active, Instances = parts }
		end
		local r = run.Runner
		return {
			Running = true,
			Phase = r.Phase,
			Locked = r.Locked,
			Pace = r.Pace,
			Menu = run.Menu ~= nil,
			Gap = if run.Pursuit then run.Pursuit.Gap else -1,
			Safe = run.Pursuit ~= nil and run.Pursuit.Safe,
			GuardianX = run.Guardian.X,
			Charge = run.Pursuit ~= nil and run.Pursuit.Charge,
			Holding = run.Pursuit ~= nil and run.Pursuit.Holding,
			GuardianZ = if run.Pursuit then run.Pursuit.Z else 0,
			Transition = r.Transition,
			Bend = bend.Strength,
			Moved = bend.Moved,
			BendCost = bend.Cost,
			BendMoveCost = bend.MoveCost,
			Fov = workspace.CurrentCamera.FieldOfView,
			RunId = run.RunId,
			Seed = run.Seed,
			Event = run.Rules.Id,
			Bench = if bench then bench.Until else nil,
			Z = r.Z,
			X = r.X,
			Y = r.Y,
			Lane = r.Lane,
			ForkSide = r.ForkSide,
			Sky = r.Sky,
			Path = r.Path,
			Sliding = r.Sliding,
			Speed = r._speed,
			Hits = r.Hits,
			FurthestZ = r.FurthestZ,
			Coins = coins.Count,
			Bonuses = table.clone(bonuses.Active),
			Slot = if bonuses.Slot then table.clone(bonuses.Slot) else nil,
			Shield = r.Shield,
			JetPhase = r._jetPhase,
			Magnet = coins.MagnetRadius,
			ServerCoins = player:GetAttribute("RunCoins"),
			Knockback = r._knockTime,
			Slow = r._slowTime,
			Invulnerable = r._invulnerable,
			Meters = if run.Distance then run.Distance.Meters else -1,
			Biome = if run.Distance then run.Distance.Biome.Entry.Id else "",
			NextExpected = if run.Distance then run.Distance.Biome.NextExpected else false,
			BuiltAhead = track:builtAhead(r.Z),
			Active = active,
			Created = created,
			Pooled = pooled,
			Instances = parts,
		}
	end
	state.Parent = script
end

function RunController.start()
	segments = SegmentManager.new(workspace)
	track = TrackGenerator.new(segments)
	bend = WorldBend.new()
	coins = CoinManager.new(workspace)
	bonuses = BonusManager.new(workspace)
	creatures = CreatureManager.new(workspace)
	gems = GemManager.new(workspace)
	track:showPreview()

	-- Départ au choix (P-004) : fenêtre ouverte en arrivant dans l'allée, avant la zone de préparation.
	local inLane = false
	RunService.Heartbeat:Connect(function()
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local p = if root and root:IsA("BasePart") then root.Position else nil
		local near = current == nil and p ~= nil and math.abs(p.X) <= RunConfig.trackHalfWidth()
			and p.Z > RunConfig.StartLineZ + RunConfig.PrepZoneDepth + 5 and p.Z < RunConfig.StartLineZ + RunConfig.PrepZoneDepth + 45
		if near and not inLane and StartMenu.maxStart() > 1 then
			StartMenu.open()
		end
		inLane = near
	end)

	Net.On("RunPrepare", function(runId: number, seed: number, eventId: string, startZone: number?)
		RunResult.close() -- le bilan précédent ne gêne pas la nouvelle course
		StartMenu.close()
		startLocal(runId, seed, EventConfig.rulesFor(eventId), startZone or 1)
	end)
	Net.On("RunStarted", function(_runId: number)
		-- Confirmation serveur du franchissement : le client a déjà lancé la course localement.
	end)
	Net.On("RunCreature", function(runId: number, segment: number, species: string, size: number, variant: string?, odds: number?)
		if current and current.RunId == runId then
			creatures:announce(segment, species, size, variant, odds)
		end
	end)
	Net.On("RunGem", function(runId: number, segment: number, x: number, z: number)
		if current and current.RunId == runId then
			gems:announce(segment, x, z)
		end
	end)
	-- Bonus stocké (IMP-067) : `expiresAt` est une heure serveur (GetServerTimeNow).
	Net.On("RunBonusSlot", function(runId: number, id: number?, kind: string?, expiresAt: number?)
		if current and current.RunId == runId then
			bonuses:setSlot(if id and kind and expiresAt
				then { Id = id, Kind = kind, Remaining = math.clamp(expiresAt - workspace:GetServerTimeNow(), 0, BonusConfig.StoreTime) }
				else nil)
		end
	end)
	Net.On("RunBonusUsed", function(runId: number, kind: string, trail: { CoinGenerator.AirCoin }?)
		if current and current.RunId == runId then
			bonuses:activate(kind, current.Runner)
			if trail then
				coins:setAir(trail)
			end
		end
	end)
	Net.On("RunEnded", function(runId: number, summary: RunResult.Summary?)
		if current and current.RunId == runId then
			endLocal()
		end
		if summary then -- nil : séquence de départ interrompue, pas de course à annoncer
			RunResult.show(summary)
		end
	end)

	for _, other in Players:GetPlayers() do
		watchPlayer(other)
	end
	Players.PlayerAdded:Connect(watchPlayer)
	installStudioTestHooks()
end

return RunController
