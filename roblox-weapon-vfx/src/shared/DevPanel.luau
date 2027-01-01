--!strict
-- SOLO STUDIO: botones para probar cualquier combinación de arma y skin.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Skins = require(script.Parent.Skins)
local Ultimates = require(script.Parent.Ultimates)
local Weapons = require(script.Parent.Weapons)

local equip = ReplicatedStorage:WaitForChild("CombatVFXRemotes"):WaitForChild("DevEquip", 5) :: RemoteEvent?
local player = Players.LocalPlayer

if equip then
	local gui = Instance.new("ScreenGui")
	gui.Name = "CombatVFX_Dev"
	gui.ResetOnSpawn = false
	local function row(ids: { string }, y: number, pick: (string) -> ())
		table.sort(ids)
		for i, id in ids do
			local button = Instance.new("TextButton")
			button.Size = UDim2.fromOffset(88, 30)
			button.Position = UDim2.new(0, 12 + (i - 1) * 94, 0, y)
			button.BackgroundColor3 = Color3.fromRGB(28, 28, 32)
			button.TextColor3 = Color3.fromRGB(240, 240, 240)
			button.TextSize = 15
			button.Text = id
			button.Parent = gui
			button.Activated:Connect(function()
				pick(id)
			end)
		end
	end
	local function keys(t: { [string]: any }): { string }
		local list = {}
		for id in t do
			table.insert(list, id)
		end
		return list
	end
	row(keys(Weapons.List), 60, function(id)
		equip:FireServer(id, player:GetAttribute("SkinId"))
	end)
	row(keys(Skins.List), 96, function(id)
		equip:FireServer(player:GetAttribute("WeaponId"), id)
	end)
	local ult = ReplicatedStorage:WaitForChild("CombatVFXRemotes"):WaitForChild("DevUltimate", 5) :: RemoteEvent?
	row({ "ULTI 1", "ULTI 2" }, 132, function(name)
		if ult then
			ult:FireServer(if name == "ULTI 2" then 2 else 1)
		end
	end)
	local skill = ReplicatedStorage:WaitForChild("CombatVFXRemotes"):WaitForChild("DevSkill", 5) :: RemoteEvent?
	for i, fighter in { "Ibis", "FightKard" } do
		local names = {}
		for n in Ultimates.Fighters[fighter].skills do
			names[n] = `{if i == 1 then "IBIS" else "KARD"} {n}`
		end
		row(names, 132 + i * 36, function(name)
			if skill then
				skill:FireServer(fighter, tonumber(name:sub(-1)))
			end
		end)
	end
	gui.Parent = player:WaitForChild("PlayerGui")
end

return true
