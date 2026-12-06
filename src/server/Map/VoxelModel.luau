--!strict
-- Raccourci des builders du hub vers le constructeur voxel partagé (déplacé dans Shared en IMP-034 : la course,
-- construite par le client, s'en sert aussi).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local VoxelModel = require(ReplicatedStorage.Shared.VoxelModel)

export type VoxelData = VoxelModel.VoxelData
export type Options = VoxelModel.Options

return VoxelModel
