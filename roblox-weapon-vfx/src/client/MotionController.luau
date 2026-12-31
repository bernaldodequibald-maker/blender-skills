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
local Types = require(Shared:WaitForChild("Types"))
local Weapons = require(Shared:WaitForChild("Weapons"))
local Moves = require(script.Parent.Moves)
local Poser = require(script.Parent.Poser)

local MotionController = {
	-- Con false, solo las ultis mueven el cuerpo.
	enabled = true,
}

local RANGE = 160
local FADE_IN, FADE_OUT = 0.05, 0.22

type Play = {
	rig: Poser.Rig,
	root: BasePart,
	motion: Poser.Motion,
	keys: { Types.PoseKey },
	clock: number,
	dur: number,
	left: number, -- hitstop pendiente
	weight: number,
	legs: number,
	shake: number,
	guard: boolean, -- pose de bloqueo: dura hasta que se suelta
}

local playing: { [Model]: Play } = {}
local rng = Random.new()

-- El mismo ángulo, en la vuelta más cercana a `to`.
local function near(angle: number, to: number): number
	return angle - math.round((angle - to) / 360) * 360
end

local function start(model: Model, clip: Moves.Clip, elapsed: number, shake: number, guard: boolean?)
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
	local motion = if old then old.motion else Poser.motion()
	motion.at = nil
	if old then -- encadena desde la pose actual en vez de volver a la guardia
		local first = table.clone(clip.keys[1].pose)
		local goal = clip.keys[math.min(2, #clip.keys)].pose
		for channel, value in old.motion.now do
			local to = goal[channel]
			if to and channel ~= "PS" and channel ~= "GR" then -- por el camino corto, no dando la vuelta
				value = Vector3.new(near(value.X, to.X), near(value.Y, to.Y), near(value.Z, to.Z))
			end
			first[channel] = value
		end
		local turned = (first.YW or Vector3.zero).Y -- una vuelta entera es la misma pose
		first.YW = Vector3.new(0, turned - math.round(turned / 360) * 360, 0)
		local keys = table.clone(clip.keys)
		keys[1] = { t = 0, pose = first }
		clip = { keys = keys, dur = clip.dur }
	end
	playing[model] = {
		rig = if old then old.rig else Poser.rig(model),
		root = root,
		motion = motion,
		keys = Poser.resolve(clip.keys),
		clock = elapsed,
		dur = clip.dur,
		left = 0,
		weight = if old then old.weight else 0,
		legs = if old then old.legs else 1,
		shake = shake,
		guard = guard == true,
	}
end

function MotionController.swing(model: Model, weaponId: string, index: number, elapsed: number)
	if not Assets.animation(weaponId, index) and Weapons.get(weaponId).steps[index] then
		start(model, Moves.swing(weaponId, index), elapsed, 0.02)
	end
end

function MotionController.react(victim: Model, attacker: Model, weaponId: string, index: number, order: number)
	local mine, other = victim:FindFirstChild("HumanoidRootPart"), attacker:FindFirstChild("HumanoidRootPart")
	local step = Weapons.get(weaponId).steps[index]
	if not step or not mine or not other or not mine:IsA("BasePart") or not other:IsA("BasePart") then
		return
	end
	local away = mine.CFrame:VectorToObjectSpace(mine.Position - other.Position)
	start(victim, Moves.react(away, if (index + order) % 2 == 0 then 1 else -1, step.finisher == true, step.stun), 0, 0.14)
end

function MotionController.dash(model: Model, direction: Vector3)
	local root = model:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") and direction.Magnitude > 0.1 then
		start(model, Moves.dash(root.CFrame:VectorToObjectSpace(direction.Unit)), 0, 0)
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
			start(model, Moves.Guard, 0, 0.1, true)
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
	end
end

-- now: suelta las articulaciones ya (una ulti toma el control); si no, se desvanece.
function MotionController.stop(model: Model, now: boolean?)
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

function MotionController.count(): number
	local n = 0
	for _ in playing do
		n += 1
	end
	return n
end

RunService.PreSimulation:Connect(function(dt: number)
	guards()
	for model, play in table.clone(playing) do
		local frozen = play.left > 0
		if frozen then
			play.left -= dt
		else
			play.clock += dt
		end
		local fading = play.clock > play.dur
		play.weight = math.clamp(play.weight + (if fading then -dt / FADE_OUT else dt / FADE_IN), 0, 1)
		if not model.Parent or (fading and play.weight <= 0) then
			playing[model] = nil
			Poser.release(play.rig)
			continue
		end
		-- Caminando mandan las piernas de tu animación; quieto, la zancada completa.
		-- (MoveDirection no se replica: la velocidad vale también para los demás jugadores.)
		local v = play.root.AssemblyLinearVelocity
		local moving = Vector3.new(v.X, 0, v.Z).Magnitude > 4
		play.legs = math.clamp(play.legs + (if moving then -dt else dt) * 8, 0.15, 1)
		local pose = table.clone(Poser.live(play.motion, play.keys, play.clock))
		if frozen then
			pose.PS += rng:NextUnitVector() * play.shake
		end
		pose.GR *= play.legs
		Poser.apply(play.rig, pose, play.weight, play.legs, play.motion.smear)
	end
end)

return MotionController
