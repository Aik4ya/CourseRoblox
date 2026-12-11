--!strict
-- Checkpoints de fin de zone (IMP-042, validé par le propriétaire le 2026-12-06). Partagé client / serveur.
-- Un checkpoint à chaque limite de zone (Difficulty.zoneAt), y compris après le dernier biome construit.
--
-- Trajet sans commandes : freinage (SlowTime) puis SlowFactor jusqu'à la fin de DecisionTime, soit 44
-- studs en zone 1 et 60 en zone 20, plus la reprise (27 à 36 studs). La zone dégagée (RunConfig.CheckpointClear,
-- étirée comme le segment) couvre l'ensemble.

local Difficulty = require(script.Parent.Difficulty)
local DistanceManager = require(script.Parent.DistanceManager)

local CheckpointConfig = {}

CheckpointConfig.Choices = { "Secure", "Continue" }
CheckpointConfig.DecisionTime = 5 -- s pour choisir ; sans choix : "Secure"
CheckpointConfig.ServerGrace = 1 -- s de plus côté serveur (latence)
CheckpointConfig.DrainTime = 0.5 -- s au plus pour valider les dernières pièces avant le versement
CheckpointConfig.EarlyMeters = 60 -- un choix peut arriver un peu avant que le serveur voie le passage
CheckpointConfig.SlowFactor = 0.2 -- part de la vitesse gardée pendant la décision
CheckpointConfig.SlowTime = 1.2 -- s de freinage
CheckpointConfig.ResumeTime = 1.5 -- s de reprise

-- Départ au choix (P-004, décision du propriétaire du 2026-12-11) : un checkpoint déjà atteint, au plus StartBack zones
-- avant la meilleure zone ; la zone 1 reste toujours possible.
CheckpointConfig.StartBack = 5

local TAG = "Checkpoint"

-- Zone de départ la plus loin permise quand la meilleure zone atteinte est `best`.
function CheckpointConfig.maxStart(best: number): number
	return math.max(1, best - CheckpointConfig.StartBack)
end

-- Début de la zone `zone`, en mètres depuis la ligne.
function CheckpointConfig.startMeters(zone: number): number
	local start = 0
	for _ = 2, zone do
		start = select(3, Difficulty.zoneAt(start))
	end
	return start
end

-- Appelle `fn(zone)` au franchissement de chaque fin de zone, une seule fois par zone (la distance ne
-- recule jamais). `zone` : numéro de la zone terminée.
function CheckpointConfig.watch(distance: DistanceManager.DistanceManager, fn: (number) -> ())
	local start = 0
	for _ = 1, Difficulty.ZoneCount + 10 do
		local _, _, finish = Difficulty.zoneAt(start)
		distance:addThreshold(finish, TAG)
		start = finish
	end
	distance.ThresholdCrossed:Connect(function(meters: number, tag: string)
		if tag == TAG then
			fn((Difficulty.zoneAt(meters)) - 1)
		end
	end)
end

return CheckpointConfig
