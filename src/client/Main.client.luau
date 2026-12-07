-- Point d'entrée client : système de course (IMP-008).
local RunController = require(script.Parent.Run.RunController)
local BagView = require(script.Parent.Creatures.BagView)
local HubAmbience = require(script.Parent.Hub.HubAmbience)
local SkyDrift = require(script.Parent.Hub.SkyDrift)

RunController.start()
BagView.start()
HubAmbience.start()
SkyDrift.start()
