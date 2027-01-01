--!strict
-- Carrera propia: arranque (se agacha y empuja), zancada que avanza con el suelo y frenada.
-- Solo la usan las armas con `gait` en shared/Weapons; las demás siguen con la animación de tu juego.
-- Se escribe encima del Animator y antes que los golpes: pegando en marcha, las piernas son estas.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("CombatVFX")
local Weapons = require(Shared:WaitForChild("Weapons"))
local Joints = require(script.Parent.Joints)
local Moves = require(script.Parent.Moves)
local Poser = require(script.Parent.Poser)

local Gait = {
	enabled = true,
	-- Avisos de pisada y frenada: (personaje, nombre, sitio desde el centro del cuerpo).
	heard = nil :: ((Model, string, Vector3) -> ())?,
	armed = nil :: ((Model) -> boolean)?, -- ¿lleva la espada en la mano?
}

local WALK = 1.5 -- studs/s a partir de los que anda
local FADE_IN, FADE_OUT = 0.06, 0.2

type State = {
	rig: Poser.Rig, phase: number, age: number, clock: number, weight: number, speed: number, top: number,
	d: Vector3, pose: Moves.Pose?, brake: Moves.Clip?, since: number, mark: number,
}
local states: { [Model]: State } = {}

local function tell(model: Model, name: string, spot: Vector3)
	if Gait.heard then
		Gait.heard(model, name, spot)
	end
end

local function allowed(model: Model, root: BasePart): boolean
	if not Gait.enabled or model:GetAttribute("InUltimate") or model:GetAttribute("Stunned") or root:FindFirstChild("CombatDash") then
		return false
	end
	local humanoid = model:FindFirstChildWhichIsA("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0 and humanoid.FloorMaterial ~= Enum.Material.Air and not humanoid.Sit
end

function Gait.step(model: Model, root: BasePart, weaponId: string, near: boolean, dt: number)
	local known = states[model]
	local wanted = near and Weapons.get(weaponId).gait == true and allowed(model, root) and not Joints.throttled(model)
	local v = root.AssemblyLinearVelocity
	local flat = Vector3.new(v.X, 0, v.Z)
	local speed = flat.Magnitude
	if not known then
		if not wanted or speed < WALK then
			return
		end
		local fresh: State = {
			rig = Poser.rig(model), phase = 0.1, age = 0, clock = 0, weight = 0, speed = speed, top = 0,
			d = root.CFrame:VectorToObjectSpace(flat.Unit), pose = nil, brake = nil, since = 0, mark = 0,
		}
		known = fresh
		states[model] = fresh
		tell(model, "RunStart", Vector3.new(0, 0, 0.4))
	end
	local state = known :: State
	local rigid = state.rig.joints.RK == nil
	state.clock += dt
	local moving = wanted and speed >= WALK
	if moving then
		if state.brake then -- vuelve a salir en plena frenada
			state.brake, state.age, state.phase, state.top = nil, 0, 0.1, 0
		end
		state.age += dt
		state.top = math.max(state.top * math.exp(-dt * 3), speed)
		state.speed += (speed - state.speed) * (1 - math.exp(-dt * 20))
		local own: Vector3 = root.CFrame:VectorToObjectSpace(flat.Unit)
		local turned = state.d:Lerp(Vector3.new(own.X, 0, own.Z), 1 - math.exp(-dt * 16))
		state.d = if turned.Magnitude > 0.1 then turned.Unit else own
		local before = state.phase
		state.phase = (before + speed * dt / (Moves.stride(state.speed, rigid))) % 1
		if state.phase < before then
			tell(model, "FootDown_R", state.d * 0.9 + Vector3.new(0.3, 0, 0))
		elseif before < 0.5 and state.phase >= 0.5 then
			tell(model, "FootDown_L", state.d * 0.9 - Vector3.new(0.3, 0, 0))
		end
		state.pose = Moves.run(state.phase, state.speed, state.d, state.age, Gait.armed ~= nil and Gait.armed(model), rigid, Weapons.get(weaponId).build)
		state.weight = math.min(state.weight + dt / FADE_IN, 1)
	elseif wanted and state.pose and not state.brake and state.top > 9 and state.age > 0.15 then
		local lead = if state.phase > 0.35 and state.phase < 0.85 then "R" else "L" -- el que venía por el aire
		state.brake, state.since, state.mark = Moves.brake(state.pose :: Moves.Pose, state.d, lead, Weapons.get(weaponId).build), state.clock, 0
	end
	local brake = state.brake
	local pose = state.pose
	if brake then
		local t = state.clock - state.since
		pose = brake.at(t)
		state.pose = pose
		while brake.marks[state.mark + 1] and brake.marks[state.mark + 1].at <= t do
			state.mark += 1
			if brake.marks[state.mark].name == "Brake" then
				tell(model, "Brake", state.d * 1.2)
			end
		end
		if t >= brake.dur or not wanted then
			state.weight -= dt / FADE_OUT
		end
	elseif not moving then
		state.weight -= dt / FADE_OUT
	end
	if state.weight <= 0 or not pose or not model.Parent then
		states[model] = nil
		Poser.yield(state.rig)
		return
	end
	local w = state.weight
	Poser.apply(state.rig, table.clone(pose :: Moves.Pose), w * w * (3 - 2 * w), 1, nil, nil, nil, nil, state.clock)
end

-- Hacia dónde apunta el arma, en el mundo, y cuánto manda.
function Gait.blade(model: Model): (Vector3?, number)
	local state = states[model]
	local root = model:FindFirstChild("HumanoidRootPart")
	if not state or not state.pose or not state.pose.HB or not root or not root:IsA("BasePart") then
		return nil, 0
	end
	return root.CFrame:VectorToWorldSpace((state.pose.HB :: Vector3).Unit), math.clamp(state.weight, 0, 1)
end

-- ¿Están las piernas en sus manos? (MotionController deja entonces las suyas.)
function Gait.active(model: Model): boolean
	return states[model] ~= nil
end

function Gait.stop(model: Model)
	local state = states[model]
	if state then
		states[model] = nil
		Poser.release(state.rig)
	end
end

function Gait.count(): number
	local n = 0
	for _ in states do
		n += 1
	end
	return n
end

-- Quien se va del juego no deja nada detrás.
function Gait.sweep()
	for model in table.clone(states) do
		if not model.Parent then
			states[model] = nil
		end
	end
end

return Gait
