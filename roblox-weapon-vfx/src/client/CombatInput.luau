--!strict
-- M1, dash y bloqueo del jugador local. Todo se dibuja al pulsar; el servidor confirma.
--   M1: guarda la pulsación si llega algo antes de tiempo, y encadena si se mantiene.
--   Q: dash.  F (mantener): bloqueo.  Ambos cortan la recuperación desde `step.cancel`.

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("CombatVFX")
local Assets = require(Shared:WaitForChild("Assets"))
local Hitbox = require(Shared:WaitForChild("Hitbox"))
local Types = require(Shared:WaitForChild("Types"))
local Weapons = require(Shared:WaitForChild("Weapons"))
local MotionController = require(script.Parent.MotionController)
local VFXController = require(script.Parent.VFXController)

local Remotes = ReplicatedStorage:WaitForChild("CombatVFXRemotes")
local SwingRequest = Remotes:WaitForChild("SwingRequest") :: RemoteEvent
local DashRequest = Remotes:WaitForChild("DashRequest") :: RemoteEvent
local BlockRequest = Remotes:WaitForChild("BlockRequest") :: RemoteEvent

local CombatInput = {}

local BUFFER = 0.25 -- una pulsación hasta esto de adelantada sale en cuanto se pueda
local DASH_TIME, DASH_COOLDOWN, DASH_SPEED = 0.25, 1.4, 68
local BLOCK_RETRY = 0.4

local player = Players.LocalPlayer
local step, seq = 0, 0
local readyAt, cancelAt = 0, 0
local pressedAt, dashedAt = -math.huge, -math.huge
local attackHeld, blockHeld = false, false
local blocking, blockSentAt = false, -math.huge
local swingId = 0 -- cambia al cortar un golpe: el que esté en marcha deja de buscar víctimas
local extended = 0 -- último golpe al que ya se sumó su hitstop

local function fighter(): Model?
	local character = player.Character
	local humanoid = character and character:FindFirstChildWhichIsA("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 or character:GetAttribute("Stunned") or character:GetAttribute("InUltimate") then
		return nil
	end
	return character
end

local tracks: { [string]: AnimationTrack } = {}

local function stopTracks()
	for _, track in tracks do
		track:Stop(0.1)
	end
end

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
	stopTracks()
	track:Play(0.05)
end

-- Corta lo que esté a medias. El cuerpo se funde con lo siguiente en vez de saltar.
local function interrupt()
	swingId += 1
	pressedAt = -math.huge
	stopTracks()
end

-- El hitstop alarga el golpe: el siguiente espera lo mismo que estuvo congelado el cuerpo.
function CombatInput.landed(hitSeq: number, hitstop: number)
	if hitSeq == seq and hitSeq > extended then
		extended = hitSeq
		readyAt += hitstop
		cancelAt += hitstop
	end
end

-- Busca víctimas con la misma caja que el servidor y dibuja el impacto ya. No daña a nadie.
local function predict(character: Model, info: Types.SwingInfo, data: Types.Step, id: number)
	local began = Workspace:GetServerTimeNow()
	task.wait(data.windup)
	local done: { [Model]: boolean } = {}
	local untilTime = os.clock() + data.active
	repeat
		local root = Hitbox.root(character)
		if id ~= swingId or fighter() ~= character or not root then
			return
		end
		local victims, positions = {}, {}
		for _, target in Hitbox.sweep(character, data, done, function(victim)
			-- Derribado antes de este golpe no cuenta; si lo derriba este mismo, sí.
			local down = victim:GetAttribute("Downed")
			return not (type(down) == "number" and down < began) and victim:FindFirstChildWhichIsA("ForceField") == nil
		end) do
			if not target.blocked or data.finisher then
				table.insert(victims, target.model)
				table.insert(positions, Hitbox.contact(root.Position, target.root.Position))
			end
		end
		if #victims > 0 then
			CombatInput.landed(info.seq, data.hitstop)
			VFXController.hit({
				character = character, weaponId = info.weaponId, skinId = info.skinId, step = info.step, seq = info.seq,
				victims = victims, positions = positions,
			})
		end
		RunService.Heartbeat:Wait()
	until os.clock() >= untilTime
end

local function attack(character: Model, now: number)
	local weaponId, skinId = tostring(player:GetAttribute("WeaponId") or ""), tostring(player:GetAttribute("SkinId") or "")
	local weapon = Weapons.get(weaponId)
	step = if now - readyAt > weapon.comboReset then 1 else step % #weapon.steps + 1
	local data = weapon.steps[step]
	readyAt = now + data.windup + data.active + data.recover
	cancelAt = now + data.cancel
	pressedAt = -math.huge
	seq += 1
	swingId += 1
	SwingRequest:FireServer(seq, step)
	playAnimation(character, weaponId, step)
	local info: Types.SwingInfo = { character = character, weaponId = weaponId, skinId = skinId, step = step, seq = seq }
	VFXController.swing(info)
	task.spawn(predict, character, info, data, swingId)
end

local function setBlock(on: boolean)
	if blocking ~= on then
		blocking = on
		BlockRequest:FireServer(on)
		blockSentAt = os.clock()
	end
end

local function dash(character: Model, now: number)
	local root = Hitbox.root(character)
	local humanoid = character:FindFirstChildWhichIsA("Humanoid")
	if not root or not humanoid or now - dashedAt < DASH_COOLDOWN or now < math.min(cancelAt, readyAt) then
		return
	end
	local wanted = humanoid.MoveDirection
	local flat = if wanted.Magnitude > 0.1 then wanted else root.CFrame.LookVector
	local direction = Vector3.new(flat.X, 0, flat.Z).Unit
	dashedAt = now
	readyAt = math.max(readyAt, now + DASH_TIME)
	interrupt()
	setBlock(false)
	DashRequest:FireServer(direction)
	VFXController.dash(character, direction)
	-- La física del personaje es del cliente: el empuje va aquí, solo en horizontal.
	local attachment = Instance.new("Attachment")
	attachment.Name = "CombatDash"
	attachment.Parent = root
	local push = Instance.new("LinearVelocity")
	push.Attachment0 = attachment
	push.RelativeTo = Enum.ActuatorRelativeTo.World
	push.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	push.PrimaryTangentAxis = Vector3.xAxis
	push.SecondaryTangentAxis = Vector3.zAxis
	push.ForceLimitsEnabled = false
	local way = Vector2.new(direction.X, direction.Z) * DASH_SPEED
	push.PlaneVelocity = way
	push.Parent = attachment
	-- Arranca fuerte y frena: a velocidad fija y con parada en seco parece un teletransporte.
	local began = os.clock()
	local easing: RBXScriptConnection
	easing = RunService.PreSimulation:Connect(function()
		if not attachment.Parent then
			easing:Disconnect()
			return
		end
		local alpha = math.clamp((os.clock() - began) / DASH_TIME, 0, 1)
		push.PlaneVelocity = way * (1.35 - 1.1 * alpha)
	end)
	task.delay(DASH_TIME, function()
		attachment:Destroy()
	end)
end

-- El servidor manda sobre el índice: se vuelve al suyo y se puede atacar ya.
function CombatInput.rejected(serverStep: number)
	step = serverStep
	readyAt = math.min(readyAt, os.clock())
	cancelAt = readyAt
	interrupt()
	if player.Character then
		VFXController.cancel(player.Character)
	end
end

function CombatInput.start()
	ContextActionService:BindAction("CombatVFX_Attack", function(_, state: Enum.UserInputState)
		if state == Enum.UserInputState.Begin then
			attackHeld, pressedAt = true, os.clock()
		else
			attackHeld = false
		end
		return Enum.ContextActionResult.Pass
	end, true, Enum.UserInputType.MouseButton1, Enum.KeyCode.ButtonX)
	ContextActionService:SetTitle("CombatVFX_Attack", "M1")

	ContextActionService:BindAction("CombatVFX_Dash", function(_, state: Enum.UserInputState)
		local character = fighter()
		if state == Enum.UserInputState.Begin and character then
			dash(character, os.clock())
		end
		return Enum.ContextActionResult.Pass
	end, true, Enum.KeyCode.Q, Enum.KeyCode.ButtonB)
	ContextActionService:SetTitle("CombatVFX_Dash", "DASH")

	ContextActionService:BindAction("CombatVFX_Block", function(_, state: Enum.UserInputState)
		blockHeld = state == Enum.UserInputState.Begin
		return Enum.ContextActionResult.Pass
	end, true, Enum.KeyCode.F, Enum.KeyCode.ButtonL2)
	ContextActionService:SetTitle("CombatVFX_Block", "BLOCK")

	local stopped = false
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		local character = fighter()
		if not character then -- aturdido, muerto o en una ulti
			if not stopped then
				stopped = true
				interrupt()
			end
			pressedAt = -math.huge
			setBlock(false)
			MotionController.guard(player.Character, false)
			return
		end
		stopped = false
		local dashing = now - dashedAt < DASH_TIME
		setBlock(blockHeld and not dashing and (blocking or now >= math.min(cancelAt, readyAt)))
		if blocking and not character:GetAttribute("Blocking") and now - blockSentAt > BLOCK_RETRY then
			blockSentAt = now -- la guardia se rompió o el aviso llegó pronto
			BlockRequest:FireServer(true)
		end
		MotionController.guard(character, blocking)
		if blocking then
			if now < readyAt then
				swingId += 1
			end
			pressedAt = -math.huge
		elseif now >= readyAt and (attackHeld or now - pressedAt <= BUFFER) then
			attack(character, now)
		end
	end)

	player.CharacterAdded:Connect(function()
		table.clear(tracks)
		step = 0
	end)
end

return CombatInput
