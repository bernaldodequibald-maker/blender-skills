--!strict
-- Autoridad del combate: cadencia, hitbox y daño. Del cliente solo entra un número de
-- secuencia, que sirve para emparejar mensajes y nada más.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Types = require(ReplicatedStorage:WaitForChild("CombatVFX"):WaitForChild("Types"))
local Weapons = require(ReplicatedStorage:WaitForChild("CombatVFX"):WaitForChild("Weapons"))
local Broadcaster = require(script.Parent.VFXBroadcaster)
local ComboGate = require(script.Parent.ComboGate)

local CombatService = {}

-- Engánchalo a tu juego: devuelve false para anular (bloqueo, equipo, i-frames...).
CombatService.CanDamage = function(_attacker: Player, victim: Model): boolean
	return victim:FindFirstChildWhichIsA("ForceField") == nil
end

-- La usa UltimateService para llenar la carga.
CombatService.OnDamage = nil :: ((attacker: Player, victim: Model, damage: number) -> ())?

local gates: { [Player]: ComboGate.Gate } = {}

local function alive(model: Model?): Humanoid?
	local humanoid = model and model:FindFirstChildWhichIsA("Humanoid")
	return if humanoid and humanoid.Health > 0 then humanoid else nil
end

-- Una pared entre ambos anula el golpe.
local function clear(from: Vector3, to: Vector3, attacker: Model, victim: Model): boolean
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { attacker, victim }
	params.RespectCanCollide = true
	local hit = Workspace:Raycast(from, to - from, params)
	if not hit then
		return true
	end
	local model = hit.Instance:FindFirstAncestorWhichIsA("Model")
	return model ~= nil and model:FindFirstChildWhichIsA("Humanoid") ~= nil
end

-- Aturdido o dentro de una ulti: no pega ni recibe.
local function locked(model: Model): boolean
	return model:GetAttribute("Stunned") == true or model:GetAttribute("InUltimate") == true
end

local function sweep(player: Player, character: Model, step: Types.Step, done: { [Model]: boolean }): { Model }
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local victims = {}
	if not root then
		return victims
	end
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	local parts = Workspace:GetPartBoundsInBox(root.CFrame * CFrame.new(step.hitboxOffset), step.hitboxSize, params)
	for _, part in parts do
		local victim = part:FindFirstAncestorWhichIsA("Model")
		if not victim or done[victim] then
			continue
		end
		local humanoid = alive(victim)
		local target = victim:FindFirstChild("HumanoidRootPart")
		if not humanoid or not target or not target:IsA("BasePart") then
			continue
		end
		if victim:GetAttribute("InUltimate") then
			continue
		end
		if clear(root.Position, target.Position, character, victim) and CombatService.CanDamage(player, victim) then
			done[victim] = true
			humanoid:TakeDamage(step.damage)
			local onDamage = CombatService.OnDamage
			if onDamage then
				onDamage(player, victim, step.damage)
			end
			table.insert(victims, victim)
		end
	end
	return victims
end

local function runSwing(player: Player, character: Model, step: Types.Step, index: number, seq: number)
	task.wait(step.windup)
	local done: { [Model]: boolean } = {}
	local untilTime = os.clock() + step.active
	-- Muestrea toda la ventana activa: un objetivo que entra tarde también cuenta.
	repeat
		if player.Character ~= character or not alive(character) or locked(character) then
			return
		end
		local victims = sweep(player, character, step, done)
		if #victims > 0 then
			Broadcaster.hit(player, index, seq, victims)
		end
		RunService.Heartbeat:Wait()
	until os.clock() >= untilTime
end

function CombatService.start()
	Broadcaster.SwingRequest.OnServerEvent:Connect(function(player: Player, seq: any)
		if not ComboGate.validSeq(seq) then
			return
		end
		local gate = gates[player]
		if not gate then
			gate = ComboGate.new()
			gates[player] = gate
		end
		local character = player.Character
		local weapon = Weapons.get(player:GetAttribute("WeaponId"))
		local index = if character and alive(character) and not locked(character)
			then ComboGate.try(gate, seq, os.clock(), weapon.steps :: any, weapon.comboReset)
			else nil
		if not character or not index then
			Broadcaster.SwingRejected:FireClient(player, gate.step)
			return
		end
		Broadcaster.swing(player, index, seq)
		runSwing(player, character, weapon.steps[index], index, seq)
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		gates[player] = nil
	end)
end

return CombatService
