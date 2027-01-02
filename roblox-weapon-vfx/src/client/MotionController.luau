--!strict
-- Reproduce los golpes normales y las reacciones sobre el Animator, con entrada y salida
-- suaves. Si un arma tiene IDs en Assets.Animations, manda tu animación y esto se aparta.
-- API: swing, react, dash, guard, freeze, stop

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("CombatVFX")
local Assets = require(Shared:WaitForChild("Assets"))
local Weapons = require(Shared:WaitForChild("Weapons"))
local Gait = require(script.Parent.Gait)
local Moves = require(script.Parent.Moves)
local Poser = require(script.Parent.Poser)

local MotionController = {
	-- Con false, solo las ultis mueven el cuerpo.
	enabled = true,
	-- Marcadores de la animación: (personaje, nombre). Ver Moves.Clip.marks.
	heard = nil :: ((Model, string) -> ())?,
}

local RANGE = 160
local FADE_IN, FADE_OUT = 0.035, 0.25

local BLEND = 0.1 -- fundido entre animaciones que no comparten canales

type Play = {
	rig: Poser.Rig,
	root: BasePart,
	clip: Moves.Clip,
	pose: Moves.Pose,
	from: Poser.Moves?, -- articulaciones de la animación anterior, para fundir
	since: number,
	clock: number,
	dur: number,
	left: number, -- hitstop pendiente
	weight: number,
	legs: number,
	shake: Vector3, -- hacia dónde vibra en el hitstop, en studs
	stop: number, -- lo que dura ese hitstop
	now: number, -- reloj que no se para con el hitstop
	mark: number,
	guard: boolean, -- pose de bloqueo: dura hasta que se suelta
}

local playing: { [Model]: Play } = {}

-- `make` recibe la postura actual para que la animación nueva salga de ahí.
local function start(model: Model, make: (Moves.Pose?) -> Moves.Clip, elapsed: number, shake: Vector3, guard: boolean?)
	local root = model:FindFirstChild("HumanoidRootPart")
	if not MotionController.enabled then
		return
	end
	if model:GetAttribute("InUltimate") or not root or not root:IsA("BasePart") then
		return
	end
	if (Workspace.CurrentCamera.CFrame.Position - root.Position).Magnitude > RANGE then
		return
	end
	local old = playing[model]
	local known = if old and old.clip.planted then old.pose else nil
	local clip = make(known)
	local rig = if old then old.rig else Poser.rig(model)
	local jumps = old and (not known or not clip.planted or elapsed > 0.02)
	playing[model] = {
		rig = rig,
		root = root,
		clip = clip,
		pose = clip.at(elapsed),
		from = if jumps then table.clone(rig.moves) else nil,
		since = elapsed,
		clock = elapsed,
		dur = clip.dur,
		left = 0,
		weight = if old then old.weight else 0,
		legs = if old then old.legs else 1,
		shake = shake,
		stop = 0,
		now = if old then old.now else 0,
		mark = 0,
		guard = guard == true,
	}
end

function MotionController.swing(model: Model, weaponId: string, index: number, elapsed: number)
	if not Assets.animation(weaponId, index) and Weapons.get(weaponId).steps[index] then
		start(model, function(from)
			return Moves.swing(weaponId, index, from)
		end, elapsed, Vector3.new(0.03, 0, 0))
	end
end

function MotionController.react(victim: Model, attacker: Model, weaponId: string, index: number, order: number)
	local mine, other = victim:FindFirstChild("HumanoidRootPart"), attacker:FindFirstChild("HumanoidRootPart")
	local step = Weapons.get(weaponId).steps[index]
	if not step or not mine or not other or not mine:IsA("BasePart") or not other:IsA("BasePart") then
		return
	end
	local away = mine.CFrame:VectorToObjectSpace(mine.Position - other.Position)
	-- El filo viaja en el plano del golpe: eso decide hacia dónde gira, si le abre el pecho o lo hunde.
	local side, rise = if (index + order) % 2 == 0 then 1 else -1, 0
	if Weapons.Profiles[step.profile].kind == "arc" then
		local roll = math.rad(step.roll)
		local cut = mine.CFrame:VectorToObjectSpace(other.CFrame:VectorToWorldSpace(Vector3.new(-math.cos(roll), 0, 0)))
		if math.abs(cut.X) > 0.2 then
			side = if cut.X > 0 then -1 else 1
		end
		rise = -math.sin(roll)
	end
	if step.pull then -- tiran de él: el cuerpo va hacia el que pega
		away, side = -away, side * 0.6 -- más doblado que girado
	end
	local heavy = step.finisher == true
	start(victim, function(from)
		return Moves.react(away, side, heavy, step.stun, from, rise, if index >= 3 then 2 else 1)
	end, 0, if heavy then Vector3.new(0, 0.3, 0) else Vector3.new(0.2, 0, 0))
end

-- Levantarse tras un KO: el final de la caída de siempre, sin la caída. front: estaba boca abajo.
local LYING, SLOW = 0.66, 2 -- dónde está tumbado en ese clip, y cuánto más despacio se levanta
function MotionController.rise(model: Model, front: boolean)
	start(model, function()
		local fall = Moves.react(Vector3.new(0, 0, if front then -1 else 1), 1, true, LYING + 0.04)
		return { dur = (fall.dur - LYING) * SLOW, planted = false, whole = true, marks = {}, at = function(t: number): Moves.Pose
			return fall.at(LYING + t / SLOW)
		end }
	end, 0, Vector3.zero)
	local play = playing[model]
	if play then
		play.weight = 1 -- ya está en el suelo: sin fundido desde la pose de pie
	end
end

function MotionController.dash(model: Model, direction: Vector3)
	local root = model:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") and direction.Magnitude > 0.1 then
		local own = root.CFrame:VectorToObjectSpace(direction.Unit)
		start(model, function()
			return Moves.dash(own)
		end, 0, Vector3.zero)
	end
end

-- El jugador local levanta la guardia al pulsar; la de los demás llega por el atributo.
local predicted: { [Model]: boolean } = {}
function MotionController.guard(model: Model?, on: boolean)
	if model then
		predicted[model] = if on then true else nil
	end
end

local function guards()
	for _, player in Players:GetPlayers() do
		local model = player.Character
		if not model then
			continue
		end
		local wanted = predicted[model] or (player ~= Players.LocalPlayer and model:GetAttribute("Blocking") == true)
		local play = playing[model]
		if wanted and not (play and (play.guard or play.clock < play.dur)) then
			start(model, Moves.guard, 0, Vector3.new(0.06, 0, 0.06), true)
		elseif play and play.guard and not wanted then
			play.dur = math.min(play.dur, play.clock)
			play.guard = false
		end
	end
end

function MotionController.freeze(model: Model, seconds: number)
	local play = playing[model]
	if play then
		play.left = math.max(play.left, seconds)
		play.stop = math.max(play.left, 1 / 60)
	end
end

-- now: suelta las articulaciones ya (una ulti toma el control); si no, se desvanece.
function MotionController.stop(model: Model, now: boolean?)
	if now then
		Gait.stop(model)
	end
	local play = playing[model]
	if not play then
		return
	end
	if now then
		playing[model] = nil
		Poser.release(play.rig)
	else
		play.clock, play.left = math.max(play.clock, play.dur), 0
	end
end

-- Hacia dónde tiene que apuntar el arma ahora, en el mundo, y cuánto manda (0..1). Si va suelta en la
-- cadena (canales FP y FK), también dónde está y cuánto se ha ido de la mano.
function MotionController.blade(model: Model): (Vector3?, number, Vector3?, number)
	local way, power = Gait.blade(model)
	local play = playing[model]
	if play and play.clip.planted and play.pose.HB then
		local own = play.root.CFrame:VectorToWorldSpace((play.pose.HB :: Vector3).Unit)
		local mixed = if way then way:Lerp(own, play.weight) else own
		local free: Vector3?, at: Vector3? = play.pose.FK, play.pose.FP
		local loose = if free then free.X * play.weight else 0
		local spot = if at and loose > 0.01 then play.root.CFrame * at else nil
		return if mixed.Magnitude > 0.05 then mixed.Unit else own, math.max(power, play.weight), spot, loose
	end
	return way, power, nil, 0
end

function MotionController.count(): number
	local n = 0
	for _ in playing do
		n += 1
	end
	return n
end

-- La carrera va primero: lo que escriba es la base sobre la que se mezclan los golpes.
local function gaits(dt: number)
	local eye = Workspace.CurrentCamera.CFrame.Position
	for _, player in Players:GetPlayers() do
		local model = player.Character
		local root = model and model:FindFirstChild("HumanoidRootPart")
		if model and root and root:IsA("BasePart") then
			local near = MotionController.enabled and (eye - root.Position).Magnitude < RANGE
			Gait.step(model, root, tostring(player:GetAttribute("WeaponId") or Weapons.Default), near, dt)
		end
	end
	Gait.sweep()
end

-- Vibración del hitstop: de lado en el suelo, de arriba abajo en el aire; un vaivén cada dos cuadros
-- que se apaga antes de que vuelva a moverse.
local function tremble(play: Play): Vector3
	local left = math.clamp(play.left / play.stop, 0, 1)
	local way = if math.floor((play.stop - play.left) * 30) % 2 == 0 then 1 else -1
	return play.shake * (way * left * math.clamp(play.stop / 0.12, 0.5, 1))
end

RunService.PreSimulation:Connect(function(dt: number)
	gaits(dt)
	guards()
	for model, play in table.clone(playing) do
		local frozen = play.left > 0
		if frozen then
			play.left -= dt
		else
			play.clock += dt
		end
		play.now += dt
		while play.clip.marks[play.mark + 1] and play.clip.marks[play.mark + 1].at <= play.clock do
			play.mark += 1
			local heard = MotionController.heard
			if heard then
				heard(model, play.clip.marks[play.mark].name)
			end
		end
		local fading = play.clock > play.dur
		play.weight = math.clamp(play.weight + (if fading then -dt / FADE_OUT else dt / FADE_IN), 0, 1)
		if not model.Parent or (fading and play.weight <= 0) then
			playing[model] = nil
			Poser.yield(play.rig)
			continue
		end
		-- Caminando mandan las piernas de tu animación; quieto, la zancada completa.
		-- (MoveDirection no se replica: la velocidad vale también para los demás jugadores.)
		local v = play.root.AssemblyLinearVelocity
		local moving = not play.clip.whole and (Gait.active(model) or Vector3.new(v.X, 0, v.Z).Magnitude > 4)
		play.legs = math.clamp(play.legs + (if moving then -dt else dt) * 8, if Gait.active(model) then 0 else 0.15, 1)
		local pose = play.clip.at(play.clock)
		play.pose = table.clone(pose)
		if frozen then
			pose.PS += tremble(play)
		end
		pose.GR *= play.legs
		local strike = play.clip.strike
		pose.SK = Vector3.new(0, if strike and play.clock >= strike[1] and play.clock <= strike[2] then 1 else 0, 0)
		local alpha = math.clamp((play.clock - play.since) / BLEND, 0, 1)
		Poser.apply(play.rig, pose, play.weight, play.legs, nil, play.from, alpha * alpha * (3 - 2 * alpha), nil, play.now)
	end
end)

return MotionController
