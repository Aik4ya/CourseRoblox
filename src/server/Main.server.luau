-- Point d'entrée serveur : génère le hub au démarrage, puis attribue les terrains.
local IslandBuilder = require(script.Parent.Map.IslandBuilder)
local PlotBuilder = require(script.Parent.Map.PlotBuilder)
local PlotService = require(script.Parent.Map.PlotService)

local map = IslandBuilder.build()
local plots = PlotBuilder.build(map)
PlotService.start(plots)
