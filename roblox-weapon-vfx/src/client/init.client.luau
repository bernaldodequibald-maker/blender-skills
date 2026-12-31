--!strict
-- Entrada, predicción visual y recepción. El cliente NO decide golpes: envía
-- "quiero atacar" y dibuja al instante; el servidor confirma o ignora.

local ContentProvider = game:GetService("ContentProvider")
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("CombatVFX")
local Assets = require(Shared:WaitForChild("Assets"))
local Weapons = require(Shared:WaitForChild("Weapons"))
local Ultimates = require(Shared:WaitForChild("Ultimates"))
local UltimateController = require(script.UltimateController)
local VFXController = require(script.VFXController)

local Remotes = ReplicatedStorage:WaitForChild("CombatVFXRemotes")
local SwingRequest = Remotes:WaitForChild("SwingRequest") :: RemoteEvent
local SwingRejected = Remotes:WaitForChild("SwingRejected") :: RemoteEvent
local SwingFX = Remotes:WaitForChild("SwingFX") :: UnreliableRemoteEvent
local UltimateRequest = Remotes:WaitForChild("UltimateRequest") :: RemoteEvent
local SkillRequest = Remotes:WaitForChild("SkillRequest") :: RemoteEvent
local UltimateFX = Remotes:WaitForChild("UltimateFX") :: RemoteEvent
local UltimateStop = Remotes:WaitForChild("UltimateStop") :: RemoteEvent
local HitFX = Remotes:WaitForChild("HitFX") :: UnreliableRemoteEvent
local HitFXReliable = Remotes:WaitForChild("HitFXReliable") :: RemoteEvent

local player = Players.LocalPlayer

local step, seq = 0, 0
local readyAt, lastAt = 0, -math.huge

local function equipped(): (string, string)
	return tostring(player:GetAttribute("WeaponId") or ""), tostring(player:GetAttribute("SkinId") or "")
end

local tracks: { [string]: AnimationTrack } = {}

local function playAnimation(character: Model, weaponId: string, index: number)
	local id = Assets.animation(weaponId, index)
	local animator = character:FindFirstChildWhichIsA("Animator", true)
	if not id or not animator then
		return
	end
	local track = tracks[id]
	if not track then
		local animation = Instance.new("Animation")
		animation.AnimationId = id
		track = animator:LoadAnimation(animation)
		track.Priority = Enum.AnimationPriority.Action
		tracks[id] = track
	end
	track:Play(0.05)
end

local function attack()
	local character = player.Character
	local humanoid = character and character:FindFirstChildWhichIsA("Humanoid")
	local now = os.clock()
	if not character or not humanoid or humanoid.Health <= 0 or now < readyAt or character:GetAttribute("Stunned") or character:GetAttribute("InUltimate") then
		return
	end
	local weaponId, skinId = equipped()
	local weapon = Weapons.get(weaponId)
	step = if now - lastAt > weapon.comboReset then 1 else step % #weapon.steps + 1
	local data = weapon.steps[step]
	readyAt = now + data.windup + data.active + data.recover
	lastAt = readyAt
	seq += 1

	SwingRequest:FireServer(seq)
	playAnimation(character, weaponId, step)
	VFXController.swing({ character = character, weaponId = weaponId, skinId = skinId, step = step, seq = seq })
end

ContextActionService:BindAction("CombatVFX_Attack", function(_, state: Enum.UserInputState)
	if state == Enum.UserInputState.Begin then
		attack()
	end
	return Enum.ContextActionResult.Pass
end, true, Enum.UserInputType.MouseButton1, Enum.KeyCode.ButtonX)
ContextActionService:SetTitle("CombatVFX_Attack", "M1")

-- G y H (o arriba y abajo en la cruceta). El servidor decide si hay carga y a quién alcanza.
local function bindUltimate(name: string, slot: number, title: string, ...: Enum.KeyCode)
	ContextActionService:BindAction(name, function(_, state: Enum.UserInputState)
		if state == Enum.UserInputState.Begin and (player:GetAttribute("UltCharge") or 0) :: number >= Ultimates.MaxCharge then
			UltimateRequest:FireServer(slot)
		end
		return Enum.ContextActionResult.Pass
	end, true, ...)
	ContextActionService:SetTitle(name, title)
end
bindUltimate("CombatVFX_Ultimate", 1, "ULTI", Enum.KeyCode.G, Enum.KeyCode.DPadUp)
bindUltimate("CombatVFX_Ultimate2", 2, "ULTI 2", Enum.KeyCode.H, Enum.KeyCode.DPadDown)

-- 1 a 5: habilidades del luchador, si el jugador tiene uno. El servidor vigila la recarga.
for index, key in { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four, Enum.KeyCode.Five } do
	ContextActionService:BindAction(`CombatVFX_Skill{index}`, function(_, state: Enum.UserInputState)
		if not Ultimates.skill(player:GetAttribute("Fighter"), index) then
			return Enum.ContextActionResult.Pass
		end
		if state == Enum.UserInputState.Begin then
			SkillRequest:FireServer(index)
		end
		return Enum.ContextActionResult.Sink
	end, false, key)
end

UltimateFX.OnClientEvent:Connect(function(attacker: Model?, victim: Model?, ultId: string, stage: CFrame, startedAt: number)
	if attacker and victim then
		VFXController.cancel(attacker)
		UltimateController.play({
			attacker = attacker,
			victim = victim,
			skinId = ultId,
			stage = stage,
			elapsed = Workspace:GetServerTimeNow() - startedAt,
		})
	end
end)
UltimateStop.OnClientEvent:Connect(function(attacker: Model?)
	if attacker then
		UltimateController.cancel(attacker)
	end
end)

-- El servidor manda sobre el índice del combo.
SwingRejected.OnClientEvent:Connect(function(serverStep: number)
	step = serverStep
	if player.Character then
		VFXController.cancel(player.Character)
	end
end)

SwingFX.OnClientEvent:Connect(function(character: Model?, weaponId: string, skinId: string, index: number, swingSeq: number, startedAt: number)
	if character and character ~= player.Character then
		VFXController.swing({
			character = character,
			weaponId = weaponId,
			skinId = skinId,
			step = index,
			seq = swingSeq,
			elapsed = Workspace:GetServerTimeNow() - startedAt,
		})
	end
end)

local function onHit(character: Model?, weaponId: string, skinId: string, index: number, hitSeq: number, victims: { Model }, positions: { Vector3 })
	if character then
		if character == player.Character then
			step = index -- si el combo se desfasó por latencia, aquí se corrige
		end
		VFXController.hit({
			character = character,
			weaponId = weaponId,
			skinId = skinId,
			step = index,
			seq = hitSeq,
			victims = victims,
			positions = positions,
		})
	end
end
HitFX.OnClientEvent:Connect(onHit)
HitFXReliable.OnClientEvent:Connect(onHit)

player.CharacterAdded:Connect(function()
	table.clear(tracks)
	step = 0
end)

-- PRECARGA: el equipamiento de todos, para que el primer golpe ajeno tampoco falle.
local function prepareFor(other: Player)
	local function refresh()
		VFXController.prepare(tostring(other:GetAttribute("WeaponId") or ""), tostring(other:GetAttribute("SkinId") or ""))
		UltimateController.prepare(tostring(other:GetAttribute("SkinId") or ""), other:GetAttribute("Fighter") :: string?)
	end
	other:GetAttributeChangedSignal("WeaponId"):Connect(refresh)
	other:GetAttributeChangedSignal("SkinId"):Connect(refresh)
	other:GetAttributeChangedSignal("Fighter"):Connect(refresh)
	refresh()
end
Players.PlayerAdded:Connect(prepareFor)
for _, other in Players:GetPlayers() do
	prepareFor(other)
end

task.spawn(function()
	local content = {}
	for name in Assets.Textures do
		local texture = Assets.texture(name)
		if texture then
			local decal = Instance.new("Decal")
			decal.Texture = texture
			table.insert(content, decal)
		end
	end
	ContentProvider:PreloadAsync(content)
end)

local dev = Shared:FindFirstChild("DevPanel")
if dev and game:GetService("RunService"):IsStudio() then
	(require :: any)(dev)
end
