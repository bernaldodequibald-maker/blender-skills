--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("CombatVFX")
local Skins = require(Shared:WaitForChild("Skins"))
local Weapons = require(Shared:WaitForChild("Weapons"))
local CombatService = require(script.Parent.CombatService)
local KO = require(script.Parent.KO)
local UltimateService = require(script.Parent.UltimateService)

-- Sustituye esto por tu inventario: basta con que el SERVIDOR escriba los atributos.
local function equipDefaults(player: Player)
	if player:GetAttribute("WeaponId") == nil then
		player:SetAttribute("WeaponId", Weapons.Default)
	end
	player:SetAttribute("UltCharge", 0)
	if player:GetAttribute("SkinId") == nil then
		player:SetAttribute("SkinId", Skins.Default)
	end
end

Players.PlayerAdded:Connect(equipDefaults)
for _, player in Players:GetPlayers() do
	equipDefaults(player)
end

CombatService.start()
UltimateService.start()
KO.start()
