--!strict
-- Autoridad del combate: cadencia, hitbox, daño, aturdimiento, dash y bloqueo. Del cliente
-- entran un número de secuencia (para emparejar mensajes) y el golpe que está dibujando, que
-- solo vale si coincide con el que toca.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Hitbox = require(ReplicatedStorage:WaitForChild("CombatVFX"):WaitForChild("Hitbox"))
local Types = require(ReplicatedStorage:WaitForChild("CombatVFX"):WaitForChild("Types"))
local Weapons = require(ReplicatedStorage:WaitForChild("CombatVFX"):WaitForChild("Weapons"))
local Broadcaster = require(script.Parent.VFXBroadcaster)
local ComboGate = require(script.Parent.ComboGate)
local KO = require(script.Parent.KO)
local Status = require(script.Parent.Status)

local CombatService = {}

local MAX_COMPENSATION = 0.1 -- lo máximo que la hitbox se adelanta por el ping
local DASH_TIME, DASH_COOLDOWN = 0.25, 1.4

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

-- Aturdido o dentro de una ulti: no pega ni recibe.
local function locked(model: Model): boolean
	return model:GetAttribute("Stunned") == true or model:GetAttribute("InUltimate") == true
end

local function gateOf(player: Player): ComboGate.Gate
	local gate = gates[player] or ComboGate.new()
	gates[player] = gate
	return gate
end

local function land(player: Player, attacker: BasePart, step: Types.Step, target: Hitbox.Target)
	local victim = target.model
	KO.hurt(victim, target.humanoid, step.damage) -- el golpe que gana lo deja con 1 de vida
	Status.stun(victim, step.stun + step.hitstop, step.finisher)
	if step.push > 0 then -- sale cuando acaba el hitstop: primero pesa, luego vuela
		Status.launch(victim, target.root.Position - attacker.Position, step.push, step.hitstop)
	end
	if step.pull then
		Status.drag(victim, attacker.Position, step.pull, step.hitstop)
	end
	local onDamage = CombatService.OnDamage
	if onDamage then
		onDamage(player, victim, step.damage)
	end
end

local function runSwing(player: Player, character: Model, step: Types.Step, index: number, seq: number, early: number)
	task.wait(step.windup - early)
	local done: { [Model]: boolean } = {}
	local untilTime = os.clock() + step.active
	-- Muestrea toda la ventana activa: un objetivo que entra tarde también cuenta.
	repeat
		local root = Hitbox.root(character)
		if player.Character ~= character or not root or not alive(character) or locked(character) then
			return
		end
		local targets = Hitbox.sweep(character, step, done, function(victim)
			return not victim:GetAttribute("Downed") and CombatService.CanDamage(player, victim)
		end)
		local victims = {}
		for _, target in targets do
			if target.blocked and not step.finisher then -- el remate rompe la guardia
				Broadcaster.blocked(player, target.model, index, seq)
			else
				land(player, root, step, target)
				table.insert(victims, target.model)
			end
		end
		if #victims > 0 then
			Broadcaster.hit(player, index, seq, victims)
		end
		RunService.Heartbeat:Wait()
	until os.clock() >= untilTime
end

local function onSwing(player: Player, seq: any, wanted: any)
	if not ComboGate.validSeq(seq) then
		return
	end
	local gate = gateOf(player)
	local character = player.Character
	local weapon = Weapons.get(player:GetAttribute("WeaponId"))
	local index = if character and alive(character) and not locked(character) and not character:GetAttribute("Blocking")
		then ComboGate.try(gate, seq, wanted, os.clock(), weapon.steps :: any, weapon.comboReset)
		else nil
	if not character or not index then
		Broadcaster.SwingRejected:FireClient(player, gate.step)
		return
	end
	-- El clic salió hace un rato: la hitbox se adelanta lo que mide el SERVIDOR, con tope.
	local step = weapon.steps[index]
	local early = math.clamp(player:GetNetworkPing(), 0, math.min(MAX_COMPENSATION, step.windup * 0.6))
	Broadcaster.swing(player, index, seq, early)
	runSwing(player, character, step, index, seq, early)
end

local dashedAt: { [Player]: number } = {}

local function onDash(player: Player, direction: any)
	local character = player.Character
	local now = os.clock()
	if typeof(direction) ~= "Vector3" or direction ~= direction or not character or not alive(character) or locked(character) then
		return
	end
	local gate = gateOf(player)
	if now - (dashedAt[player] or -math.huge) < DASH_COOLDOWN - 0.1 or not ComboGate.open(gate, now) then
		return
	end
	dashedAt[player] = now
	ComboGate.hold(gate, now + DASH_TIME)
	Status.block(character, false)
	Broadcaster.dash(player, direction)
end

local function onBlock(player: Player, on: any)
	local character = player.Character
	if not character or not alive(character) then
		return
	end
	if on ~= true then
		Status.block(character, false)
	elseif not locked(character) and ComboGate.open(gateOf(player), os.clock()) then
		Status.block(character, true)
	end
end

function CombatService.start()
	Broadcaster.SwingRequest.OnServerEvent:Connect(onSwing)
	Broadcaster.DashRequest.OnServerEvent:Connect(onDash)
	Broadcaster.BlockRequest.OnServerEvent:Connect(onBlock)
	Players.PlayerRemoving:Connect(function(player: Player)
		gates[player] = nil
		dashedAt[player] = nil
	end)
end

return CombatService
