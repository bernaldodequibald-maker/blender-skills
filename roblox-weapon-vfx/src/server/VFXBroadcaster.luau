--!strict
-- Única puerta de salida del VFX. Si ya tienes tu propio sistema de hitboxes, borra
-- CombatService y llama a estas dos funciones desde el tuyo:
--   VFXBroadcaster.swing(player, stepIndex, seq, early?)    al aceptar el ataque
--   VFXBroadcaster.hit(player, stepIndex, seq, víctimas)    al confirmar el daño
--   VFXBroadcaster.ultimate(player, víctima, ultId, stage)  al arrancar una ulti

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("CombatVFX")
local Hitbox = require(Shared:WaitForChild("Hitbox"))
local Skins = require(Shared:WaitForChild("Skins"))
local Weapons = require(Shared:WaitForChild("Weapons"))

local RANGE = 260 -- studs: más lejos no se manda nada
local MAX_VICTIMS = 8 -- mantiene el paquete por debajo de 1000 bytes

local Broadcaster = {}

local folder = Instance.new("Folder")
folder.Name = "CombatVFXRemotes"

local function remote(className: string, name: string): any
	local r = Instance.new(className :: any)
	r.Name = name
	r.Parent = folder
	return r
end

Broadcaster.SwingRequest = remote("RemoteEvent", "SwingRequest") :: RemoteEvent
Broadcaster.DashRequest = remote("RemoteEvent", "DashRequest") :: RemoteEvent
Broadcaster.BlockRequest = remote("RemoteEvent", "BlockRequest") :: RemoteEvent
Broadcaster.UltimateRequest = remote("RemoteEvent", "UltimateRequest") :: RemoteEvent
Broadcaster.SkillRequest = remote("RemoteEvent", "SkillRequest") :: RemoteEvent
local UltimateFX = remote("RemoteEvent", "UltimateFX") :: RemoteEvent
local UltimateStop = remote("RemoteEvent", "UltimateStop") :: RemoteEvent
Broadcaster.SwingRejected = remote("RemoteEvent", "SwingRejected") :: RemoteEvent
local SwingFX = remote("UnreliableRemoteEvent", "SwingFX") :: UnreliableRemoteEvent
local HitFX = remote("UnreliableRemoteEvent", "HitFX") :: UnreliableRemoteEvent
local HitFXReliable = remote("RemoteEvent", "HitFXReliable") :: RemoteEvent
local BlockFX = remote("RemoteEvent", "BlockFX") :: RemoteEvent
local DashFX = remote("UnreliableRemoteEvent", "DashFX") :: UnreliableRemoteEvent
folder.Parent = ReplicatedStorage

-- Arma y skin salen de atributos que solo escribe el servidor (un cambio hecho en el
-- cliente no se replica hacia aquí). Se normalizan contra las tablas.
function Broadcaster.equipped(player: Player): (string, string)
	return Weapons.get(player:GetAttribute("WeaponId")).id, Skins.get(player:GetAttribute("SkinId")).id
end

local function rootPosition(model: Model?): Vector3?
	local root = model and model:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.Position else nil
end

local function near(player: Player, position: Vector3): boolean
	local other = rootPosition(player.Character)
	return other ~= nil and (other - position).Magnitude <= RANGE
end

-- early: segundos que la hitbox se adelanta; el tajo ajeno se adelanta igual.
function Broadcaster.swing(player: Player, step: number, seq: number, early: number?)
	local character = player.Character
	local origin = rootPosition(character)
	if not character or not origin then
		return
	end
	local weaponId, skinId = Broadcaster.equipped(player)
	local now = Workspace:GetServerTimeNow() - (early or 0)
	for _, other in Players:GetPlayers() do
		if other ~= player and near(other, origin) then -- el atacante ya lo predijo
			SwingFX:FireClient(other, character, weaponId, skinId, step, seq, now)
		end
	end
end

function Broadcaster.hit(player: Player, step: number, seq: number, victims: { Model })
	local character = player.Character
	local origin = rootPosition(character)
	if not character or not origin then
		return
	end
	local models: { Model }, positions: { Vector3 } = {}, {}
	local concerned: { [Player]: boolean } = { [player] = true }
	for _, victim in victims do
		local position = rootPosition(victim)
		if position and #models < MAX_VICTIMS then
			table.insert(models, victim)
			table.insert(positions, Hitbox.contact(origin, position))
			local victimPlayer = Players:GetPlayerFromCharacter(victim)
			if victimPlayer then
				concerned[victimPlayer] = true
			end
		end
	end
	if #models == 0 then
		return
	end
	local weaponId, skinId = Broadcaster.equipped(player)
	for _, other in Players:GetPlayers() do
		if concerned[other] then -- quien pelea nunca pierde su impacto por la red
			HitFXReliable:FireClient(other, character, weaponId, skinId, step, seq, models, positions)
		elseif near(other, origin) then
			HitFX:FireClient(other, character, weaponId, skinId, step, seq, models, positions)
		end
	end
end

function Broadcaster.blocked(player: Player, victim: Model, step: number, seq: number)
	local origin = rootPosition(victim)
	for _, other in Players:GetPlayers() do
		if origin and near(other, origin) then
			BlockFX:FireClient(other, player.Character, victim, step, seq)
		end
	end
end

function Broadcaster.dash(player: Player, direction: Vector3)
	local origin = rootPosition(player.Character)
	for _, other in Players:GetPlayers() do
		if other ~= player and origin and near(other, origin) then
			DashFX:FireClient(other, player.Character, direction)
		end
	end
end

-- stage: marco de la escena (origen en el atacante, -Z hacia la víctima).
function Broadcaster.ultimate(player: Player, victim: Model, ultId: string, stage: CFrame)
	local now = Workspace:GetServerTimeNow()
	for _, other in Players:GetPlayers() do
		if other == player or other.Character == victim or near(other, stage.Position) then
			UltimateFX:FireClient(other, player.Character, victim, ultId, stage, now)
		end
	end
end

function Broadcaster.stopUltimate(attacker: Model)
	for _, other in Players:GetPlayers() do
		UltimateStop:FireClient(other, attacker)
	end
end

return Broadcaster
