-- Point d'entrée client : système de course (IMP-008).
local RunController = require(script.Parent.Run.RunController)
local HubAmbience = require(script.Parent.Hub.HubAmbience)

RunController.start()
HubAmbience.start()
