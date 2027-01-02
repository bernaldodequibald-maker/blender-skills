--!strict
-- SOLO STUDIO: tres muñecos R15 y cambio rápido de arma/skin (panel en pantalla).
-- Bórralo junto con shared/DevPanel cuando ya no lo necesites.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

if not RunService:IsStudio() then
	return
end

local Shared = ReplicatedStorage:WaitForChild("CombatVFX")
local Skins = require(Shared:WaitForChild("Skins"))
local Ultimates = require(Shared:WaitForChild("Ultimates"))
local Weapons = require(Shared:WaitForChild("Weapons"))
local KO = require(script.Parent.KO)
local UltimateService = require(script.Parent.UltimateService)

local equip = Instance.new("RemoteEvent")
equip.Name = "DevEquip"
equip.Parent = ReplicatedStorage:WaitForChild("CombatVFXRemotes")
equip.OnServerEvent:Connect(function(player: Player, weaponId: any, skinId: any)
	player:SetAttribute("WeaponId", Weapons.get(weaponId).id)
	player:SetAttribute("SkinId", Skins.get(skinId).id)
end)

local fillUlt = Instance.new("RemoteEvent")
fillUlt.Name = "DevUltimate"
fillUlt.Parent = equip.Parent
fillUlt.OnServerEvent:Connect(function(player: Player, slot: any)
	player:SetAttribute("UltCharge", Ultimates.MaxCharge)
	UltimateService.try(player, slot)
end)

-- Botones IBIS 1-5 y KARD 1-7: ponen al luchador y lanzan la habilidad.
local devSkill = Instance.new("RemoteEvent")
devSkill.Name = "DevSkill"
devSkill.Parent = equip.Parent
devSkill.OnServerEvent:Connect(function(player: Player, fighter: any, index: any)
	if not Ultimates.Fighters[fighter] then
		return
	end
	player:SetAttribute("Fighter", fighter)
	player:SetAttribute("UltCharge", Ultimates.MaxCharge)
	UltimateService.skill(player, index)
end)

local function spawnDummy(position: Vector3)
	local model = Players:CreateHumanoidModelFromDescriptionAsync(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
	model.Name = "Dummy"
	model:PivotTo(CFrame.new(position))
	model.Parent = workspace
	local humanoid = model:FindFirstChildWhichIsA("Humanoid") :: Humanoid
	humanoid.MaxHealth, humanoid.Health = 1e6, 1e6
	KO.watch(model) -- para probarlo: atributo KO del muñeco a true, y a false para que se levante
end

local player = Players:GetPlayers()[1] or Players.PlayerAdded:Wait()
player:SetAttribute("Fighter", "FightKard")
local character = player.Character or player.CharacterAdded:Wait()
character:WaitForChild("HumanoidRootPart")
task.wait(1)
local pivot = character:GetPivot()
for i = -1, 1 do
	spawnDummy((pivot * CFrame.new(i * 9, 0, -12)).Position)
end
