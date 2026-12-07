-- Point d'entrée client : système de course (IMP-008).
local RunController = require(script.Parent.Run.RunController)
local BagView = require(script.Parent.Creatures.BagView)
local PenView = require(script.Parent.Creatures.PenView)
local SanctuaryMenu = require(script.Parent.Creatures.SanctuaryMenu)
local HubAmbience = require(script.Parent.Hub.HubAmbience)
local SkyDrift = require(script.Parent.Hub.SkyDrift)

RunController.start()
BagView.start()
PenView.start()
SanctuaryMenu.start()
HubAmbience.start()
SkyDrift.start()
