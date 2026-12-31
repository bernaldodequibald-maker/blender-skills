--!strict
-- Anima personajes desde datos, sin subir animaciones: escribe Motor6D.Transform después
-- del Animator. Vale para R6 y R15. Es solo visual: el HumanoidRootPart no se mueve, así
-- que "volar" en una ulti no cambia la posición real de nadie.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Types = require(ReplicatedStorage:WaitForChild("CombatVFX"):WaitForChild("Types"))

local Poser = {}

-- Canal -> nombre de la articulación en R6 y en R15.
local JOINTS: { [string]: { string } } = {
	RT = { "RootJoint", "Root" },
	HD = { "Neck", "Neck" },
	RA = { "Right Shoulder", "RightShoulder" },
	LA = { "Left Shoulder", "LeftShoulder" },
	RL = { "Right Hip", "RightHip" },
	LL = { "Left Hip", "LeftHip" },
	RE = { "RightElbow", "RightElbow" }, -- solo R15
	LE = { "LeftElbow", "LeftElbow" },
	RK = { "RightKnee", "RightKnee" },
	LK = { "LeftKnee", "LeftKnee" },
	WS = { "Waist", "Waist" },
	RW = { "RightWrist", "RightWrist" },
	LW = { "LeftWrist", "LeftWrist" },
	RF = { "RightAnkle", "RightAnkle" },
	LF = { "LeftAnkle", "LeftAnkle" },
}
-- En R6 no hay codo ni rodilla: el miembro entero gira la mitad y apunta donde iría la mano.
local BEND: { [string]: string } = { RA = "RE", LA = "LE", RL = "RK", LL = "LK" }
local DEG = math.pi / 180

export type Pose = { [string]: Vector3 }
type Joint = { object: any, turn: CFrame, pivot: Vector3, c0: CFrame, c1: CFrame, part: BasePart?, last: CFrame?, rest: CFrame }
export type Moves = { [string]: CFrame }
export type Rig = { joints: { [string]: Joint }, floor: number, moves: Moves, wrist: CFrame?, wristAt: number }

function Poser.rig(model: Model): Rig
	local joints: { [string]: Joint } = {}
	for _, item in model:GetDescendants() do
		local isMotor = item:IsA("Motor6D")
		if not isMotor and item.ClassName ~= "AnimationConstraint" then
			continue
		end
		for channel, names in JOINTS do
			if item.Name == names[1] or item.Name == names[2] then
				local object = item :: any
				local c0: CFrame = if isMotor then object.C0 else object.Attachment0.CFrame
				local c1: CFrame = if isMotor then object.C1 else object.Attachment1.CFrame
				joints[channel] = {
					object = object, turn = c0 - c0.Position, pivot = c0.Position, c0 = c0, c1 = c1,
					part = if isMotor then object.Part1 else object.Attachment1.Parent, last = nil, rest = CFrame.new(),
				}
			end
		end
	end
	-- Altura del suelo vista desde el HumanoidRootPart.
	local humanoid, root = model:FindFirstChildWhichIsA("Humanoid"), model:FindFirstChild("HumanoidRootPart")
	local floor = -3
	if humanoid and humanoid.RigType == Enum.HumanoidRigType.R15 and root and root:IsA("BasePart") then
		floor = -(root.Size.Y / 2 + humanoid.HipHeight)
	end
	return { joints = joints, floor = floor, moves = {}, wrist = nil, wristAt = 0 }
end

local SPIN = { PS = true, YW = true, GR = true } -- canales que no son articulaciones
local ANTICIPATION = 0.14

-- Quien cae tendido rebota: un bote alto con los miembros sueltos y otro pequeño.
local function bounce(keys: { Types.PoseKey }): { Types.PoseKey }
	local out: { Types.PoseKey } = {}
	for i, key in keys do
		table.insert(out, key)
		local before, after = keys[i - 1], keys[i + 1]
		if not before or not after or key.pose.PS.Y > -2 or before.pose.PS.Y < 3 or key.t - before.t < 0.05 or after.t - key.t < 0.7 then
			continue
		end
		for n, height in { 2.2, 0.6 } do
			local up = table.clone(key.pose)
			up.PS += Vector3.new(0, height, 0)
			up.GR = Vector3.zero
			up.RT += Vector3.new(14 / n, 0, 9 / n)
			up.WS, up.HD = Vector3.new(-26 / n, 0, 0), Vector3.new(-30 / n, 0, 0)
			up.RA, up.LA = Vector3.new(70 / n, 0, 50), Vector3.new(60 / n, 0, -50)
			up.RL, up.LL = Vector3.new(46 / n, 0, 12), Vector3.new(30 / n, 0, -14)
			local from = key.t + (if n == 1 then 0 else 0.38)
			table.insert(out, { t = from + 0.19 / n, pose = up, ease = "Out" })
			table.insert(out, { t = from + 0.38 / n, pose = key.pose, ease = "In" })
		end
	end
	return out
end

-- Prepara los keyframes:
--   * un canal que falta hereda el valor anterior;
--   * GR = pegado al suelo (se deduce de la altura si no se indica);
--   * anticipación: antes de un gesto rápido el cuerpo se va un poco al lado contrario.
function Poser.resolve(keys: { Types.PoseKey }, snap: number?): { Types.PoseKey }
	local quick = snap or 1
	local out: { Types.PoseKey } = {}
	local last: Pose = { PS = Vector3.zero, RT = Vector3.zero, WS = Vector3.zero, HD = Vector3.zero, RA = Vector3.zero, LA = Vector3.zero, RL = Vector3.zero, LL = Vector3.zero }
	for _, key in keys do -- todo canal existe desde el principio
		for channel in key.pose do
			last[channel] = Vector3.zero
		end
	end
	for i, key in keys do
		local pose = table.clone(last)
		for channel, value in key.pose do
			pose[channel] = value
		end
		if not key.pose.GR then
			pose.GR = Vector3.new(if (pose.PS or Vector3.zero).Y <= 0.3 then 1 else 0, 0, 0)
		end
		out[i] = { t = key.t, pose = pose, ease = key.ease }
		last = pose
	end
	out = bounce(out)
	for i = 2, #out do
		local a, b = out[i - 1], out[i]
		local far = ((b.pose.PS or Vector3.zero) - (a.pose.PS or Vector3.zero)).Magnitude
		b.cut = b.t - a.t <= 0.03 and far > 8 -- corte de cámara: nada de inercia
		if b.cut or i == 2 or b.t - a.t > 0.24 or a.t - out[i - 2].t < 0.16 / quick then
			continue
		end
		local wound = table.clone(a.pose)
		for channel, value in a.pose do
			if not SPIN[channel] then
				local d = (b.pose[channel] or Vector3.zero) - value
				local limit = if channel == "RT" then 70 else 150
				wound[channel] = value - Vector3.new(math.clamp(d.X, -limit, limit), math.clamp(d.Y, -limit, limit), math.clamp(d.Z, -limit, limit)) * ANTICIPATION * quick
			end
		end
		a.pose = wound
	end
	return out
end

local EASE: { [string]: { any } } = {
	Out = { Enum.EasingStyle.Quart, Enum.EasingDirection.Out },
	In = { Enum.EasingStyle.Quad, Enum.EasingDirection.In },
	InOut = { Enum.EasingStyle.Sine, Enum.EasingDirection.InOut },
	Linear = { Enum.EasingStyle.Linear, Enum.EasingDirection.Out },
	Back = { Enum.EasingStyle.Back, Enum.EasingDirection.Out }, -- se pasa y vuelve: golpes con peso
}

function Poser.ease(name: string?, alpha: number): number
	if name == "Hold" then
		return 0
	end
	local e = EASE[name or "InOut"]
	return TweenService:GetValue(math.clamp(alpha, 0, 1), e[1], e[2])
end

local function valueAt(keys: { Types.PoseKey }, channel: string, t: number): Vector3
	local a = keys[1]
	for i = 2, #keys do
		local b = keys[i]
		if t < b.t then
			local from, to = a.pose[channel] or Vector3.zero, b.pose[channel] or Vector3.zero
			return if b.cut then from else from:Lerp(to, Poser.ease(b.ease, (t - a.t) / (b.t - a.t)))
		end
		a = b
	end
	return a.pose[channel] or Vector3.zero
end

-- Cadena cinética: la cadera va por delante y la mano llega tarde (segundos).
local LEAD: { [string]: number } = { RT = 0.025, WS = 0.015, RE = -0.02, LE = -0.02, RW = -0.03, LW = -0.03, HD = -0.012, RF = -0.02, LF = -0.02 }

-- `keys` ya resueltos. El ease de un keyframe es el del tramo que LLEGA a él.
function Poser.sample(keys: { Types.PoseKey }, t: number): Pose
	local pose: Pose = {}
	for channel in keys[1].pose do
		pose[channel] = valueAt(keys, channel, t + (LEAD[channel] or 0))
	end
	return pose
end

-- INERCIA ------------------------------------------------------------------------------
-- Cada articulación persigue su objetivo como un muelle: no se retrasa al acelerar, se
-- pasa al frenar y se asienta. { frecuencia Hz, amortiguación, exceso máximo en grados }
local SPRING: { [string]: { number } } = {
	RT = { 7, 0.6, 14 }, WS = { 6, 0.5, 20 }, HD = { 5, 0.42, 24 },
	RA = { 5.5, 0.46, 32 }, LA = { 5, 0.42, 34 }, RE = { 5, 0.4, 30 }, LE = { 4.6, 0.38, 30 },
	RW = { 4.2, 0.32, 40 }, LW = { 4.2, 0.32, 40 },
	RL = { 7.5, 0.6, 16 }, LL = { 7.5, 0.6, 16 }, RK = { 7, 0.55, 18 }, LK = { 7, 0.55, 18 }, RF = { 5, 0.45, 20 }, LF = { 5, 0.45, 20 },
}
local EAGER = 1.7

export type Motion = { at: number?, goal: Pose, now: Pose, speed: Pose, smear: { [string]: number }, snap: number }

function Poser.motion(snap: number?): Motion
	return { at = nil, goal = {}, now = {}, speed = {}, smear = {}, snap = snap or 1 }
end

local function crossed(keys: { Types.PoseKey }, from: number, to: number): boolean
	for _, key in keys do
		if key.cut and key.t > from and key.t <= to then
			return true
		end
	end
	return false
end

-- Pose viva en el instante t. Con el reloj parado (hitstop) devuelve la misma.
function Poser.live(motion: Motion, keys: { Types.PoseKey }, t: number): Pose
	local before = motion.at
	local dt = if before then t - before else 0
	if before and dt <= 0 then
		return motion.now
	end
	local goal = Poser.sample(keys, t)
	-- Respiración: ninguna pausa queda congelada.
	local breath = math.sin(t * 5.6)
	goal.WS += Vector3.new(breath * 1.6, 0, 0)
	goal.RA += Vector3.new(0, 0, breath * 1.8)
	goal.LA -= Vector3.new(0, 0, breath * 1.8)
	motion.at = t
	if not before or crossed(keys, before, t) then
		motion.goal, motion.now, motion.speed = goal, table.clone(goal), {}
		return motion.now
	end
	local steps = math.clamp(math.ceil(dt * 60), 1, 6)
	local h = math.min(dt, 0.1) / steps
	local now: Pose = {}
	for channel, target in goal do
		local spring = SPRING[channel]
		if not spring then
			now[channel] = target
			continue
		end
		local w = 2 * math.pi * spring[1] * motion.snap
		local k1, k2, k3 = 2 * spring[2] / w, 1 / (w * w), EAGER * spring[2] / w
		k2 = math.max(k2, h * h / 2 + h * k1 / 2, h * k1)
		local from = motion.goal[channel] or target
		local rate = (target - from) / (h * steps)
		local y, v = motion.now[channel] or target, motion.speed[channel] or Vector3.zero
		for i = 1, steps do
			y += v * h
			v += (from:Lerp(target, i / steps) + rate * k3 - y - v * k1) * (h / k2)
		end
		local off, limit = y - target, spring[3]
		now[channel] = target + Vector3.new(math.clamp(off.X, -limit, limit), math.clamp(off.Y, -limit, limit), math.clamp(off.Z, -limit, limit))
		motion.speed[channel] = v
	end
	-- Codos y rodillas no doblan al revés.
	for _, channel in { "RE", "LE" } do
		now[channel] = Vector3.new(math.max(now[channel].X, -3), now[channel].Y, now[channel].Z)
	end
	for _, channel in { "RK", "LK" } do
		now[channel] = Vector3.new(math.min(now[channel].X, 3), now[channel].Y, now[channel].Z)
	end
	-- Estirón: a mucha velocidad el brazo o la pierna se alarga, como un "smear".
	for limb, joint in BEND do
		local rate = ((goal[limb] - (motion.goal[limb] or goal[limb])).Magnitude + (goal[joint] - (motion.goal[joint] or goal[joint])).Magnitude) / math.max(dt, 1 / 240)
		local wanted = math.clamp((rate - 700) / 2200, 0, 1)
		local held = motion.smear[limb] or 0
		motion.smear[limb] = if wanted * motion.snap > held then wanted * motion.snap else math.max(wanted, held - dt * 7)
	end
	motion.goal, motion.now = goal, now
	return now
end

-- APLICAR ------------------------------------------------------------------------------

local LEGS = { RL = true, LL = true, RK = true, LK = true, RF = true, LF = true }
local STRETCH: { [string]: { any } } = { RA = { "RA", 0.3 }, LA = { "LA", 0.3 }, RE = { "RA", 0.16 }, LE = { "LA", 0.16 }, RL = { "RL", 0.16 }, LL = { "LL", 0.16 } }

local function bottom(cf: CFrame, size: Vector3): number
	local _, y, _, _, _, _, a, b, c = cf:GetComponents()
	return y - (math.abs(a) * size.X + math.abs(b) * size.Y + math.abs(c) * size.Z) / 2
end

-- Punto más bajo de pies, piernas, tronco y cabeza con estas articulaciones.
local function lowest(rig: Rig, moves: { [string]: CFrame }): number
	local least = math.huge
	local function follow(parent: CFrame, chain: { string })
		local cf = parent
		for _, channel in chain do
			local joint = rig.joints[channel]
			if not joint then
				return
			end
			cf = cf * joint.c0 * (joint.turn:Inverse() * moves[channel] * joint.turn) * joint.c1:Inverse()
			if joint.part then
				least = math.min(least, bottom(cf, joint.part.Size))
			end
		end
	end
	local hips = rig.joints.RT
	if not hips then
		return rig.floor
	end
	follow(CFrame.new(), { "RT" })
	local base: CFrame = hips.c0 * (hips.turn:Inverse() * moves.RT * hips.turn) * hips.c1:Inverse()
	follow(base, { "RL", "RK", "RF" })
	follow(base, { "LL", "LK", "LF" })
	follow(base, { "WS" })
	return if least == math.huge then rig.floor else least
end

-- OBJETIVOS ----------------------------------------------------------------------------
-- Manos y pies van a un punto y el codo o la rodilla se dobla lo que haga falta. En R6, sin
-- codo ni rodilla, el miembro entero apunta ahí. Los canales están descritos en Moves.

local WRIST = 150 * DEG
local WRIST_SPEED = 2100 * DEG -- por segundo: una muñeca no da un vuelco en un cuadro

local function place(parent: CFrame, joint: Joint, move: CFrame): CFrame
	return parent * joint.c0 * (joint.turn:Inverse() * move * joint.turn) * joint.c1:Inverse()
end

local function basis(down: Vector3, back: Vector3): CFrame
	local y = -down.Unit
	local z = back - y * back:Dot(y)
	z = if z.Magnitude > 1e-3 then z.Unit else Vector3.zAxis
	return CFrame.fromMatrix(Vector3.zero, y:Cross(z), y, z)
end

-- `back`: hacia dónde mira la parte de atrás del miembro. bend: +1 codo, -1 rodilla.
local function reach(parent: CFrame, upper: Joint, lower: Joint?, tip: Vector3, target: Vector3, back: Vector3, bend: number): (CFrame, CFrame)
	local d = target - (parent * upper.c0).Position
	d = if d.Magnitude > 0.05 then d else Vector3.new(0, -0.05, 0)
	local rest, flex = tip - upper.c1.Position, CFrame.new()
	if lower then
		local a, b = lower.c0.Position - upper.c1.Position, tip - lower.c1.Position
		local side = a.X + b.X -- lo que el hombro queda por dentro del brazo no cambia al doblar
		local la, lb = math.sqrt(a.Y * a.Y + a.Z * a.Z), math.sqrt(b.Y * b.Y + b.Z * b.Z)
		local long = math.sqrt(math.max(d.Magnitude ^ 2 - side * side, 0))
		long = math.clamp(long, math.abs(la - lb) + 0.25, (la + lb) * 0.995)
		local k = math.pi - math.acos(math.clamp((la * la + lb * lb - long * long) / (2 * la * lb), -1, 1))
		flex = CFrame.Angles(k * bend, 0, 0)
		rest = a + flex:VectorToWorldSpace(b)
	end
	local own = parent - parent.Position
	if not lower and bend > 0 then -- brazo de R6: sin codo que orientar, el giro más corto
		local from, to = rest.Unit, own:VectorToObjectSpace(d.Unit)
		local pivot = from:Cross(to)
		return if pivot.Magnitude > 1e-3 then CFrame.fromAxisAngle(pivot.Unit, math.acos(math.clamp(from:Dot(to), -1, 1))) else CFrame.new(), flex
	end
	local turn = basis(d, back) * basis(rest, Vector3.zAxis):Inverse()
	return own:Inverse() * turn, flex
end

local function limit(move: CFrame, most: number): CFrame
	local angle = math.acos(math.clamp((move.RightVector.X + move.UpVector.Y - move.LookVector.Z - 1) / 2, -1, 1))
	return if angle > most then CFrame.new():Lerp(move, most / angle) else move
end

-- La articulación que lleva el arma: la muñeca o, en R6, el brazo entero.
local function steady(rig: Rig, turn: CFrame): CFrame
	local now = os.clock()
	local before, dt = rig.wrist, now - rig.wristAt
	if before and dt < 0.15 then
		turn = before * limit(before:Inverse() * turn, WRIST_SPEED * dt)
	end
	rig.wrist, rig.wristAt = turn, now
	return turn
end

local function solve(rig: Rig, pose: Pose, moves: Moves)
	local joints = rig.joints
	local hips = place(CFrame.new(), joints.RT, moves.RT)
	local chest = hips
	if joints.WS then
		chest = place(hips, joints.WS, moves.WS)
	end
	local scale = -rig.floor / 3
	for _, side in { "R", "L" } do
		-- Pie
		local hip: Joint?, knee: Joint?, ankle: Joint? = joints[side .. "L"], joints[side .. "K"], joints[side .. "F"]
		local foot: Vector3? = pose["F" .. side]
		if hip and foot then
			local toe = pose["T" .. side] or Vector3.zero
			local sole = CFrame.Angles(0, toe.Y * DEG, 0) * CFrame.Angles(toe.X * DEG, 0, 0)
			local target = Vector3.new(foot.X * scale, rig.floor + foot.Y * scale, foot.Z * scale)
			local tip: Vector3
			if knee and ankle and ankle.part then
				tip = ankle.c0.Position
				target += Vector3.new(0, ankle.c1.Position.Y + ankle.part.Size.Y / 2, 0)
			else
				tip = hip.c1.Position - Vector3.new(0, if hip.part then hip.part.Size.Y else 2, 0)
			end
			local back = CFrame.Angles(0, toe.Y * 0.6 * DEG, 0):VectorToWorldSpace(Vector3.zAxis)
			local thigh, shin = reach(hips, hip, knee, tip, target, back, -1)
			moves[side .. "L"] = thigh
			if knee and ankle then
				moves[side .. "K"] = shin
				local leg = place(place(hips, hip, thigh), knee, shin)
				moves[side .. "F"] = limit((leg - leg.Position):Inverse() * sole, 70 * DEG)
			end
		end
	end
	local right, left = joints.RA, joints.LA
	if not right or not left then
		return
	end
	local middle = chest * ((right.c0.Position + left.c0.Position) / 2)
	local hand: Vector3?, free: Vector3? = pose.HR, pose.HL
	local held: Vector3? = if hand then middle + hand * scale else nil
	for _, side in { "R", "L" } do
		-- Mano
		local out = if side == "R" then 1 else -1
		local shoulder: Joint?, elbow: Joint?, wrist: Joint? = joints[side .. "A"], joints[side .. "E"], joints[side .. "W"]
		local target = held
		if side == "L" and free then
			target = middle + chest:VectorToWorldSpace(free * scale)
			local grip = pose.GL or Vector3.zero
			if held and grip.X > 0 then
				target = (target :: Vector3):Lerp(held + pose.HB.Unit * grip.Y * scale, grip.X)
			end
		end
		if not target or not shoulder then
			continue
		end
		local tip = if elbow and wrist then wrist.c0.Position else shoulder.c1.Position - Vector3.new(-0.5 * out, 1.5, 0) * scale
		local low = chest:VectorToWorldSpace(Vector3.new(0.45 * out, -0.75, 0.6)) -- codo abajo, atrás y algo abierto
		local arm, fore = reach(chest, shoulder, elbow, tip, target, low, 1)
		if side == "R" and not elbow then
			arm = steady(rig, arm)
		end
		moves[side .. "A"], moves[side .. "E"] = arm, fore
		if elbow and wrist then
			local turn = CFrame.new()
			local along: Vector3? = pose.HB
			if side == "R" and along then
				-- La muñeca gira lo justo para que el arma (que sale hacia -Z de la mano) apunte ahí.
				local forearm = place(place(chest, shoulder, arm), elbow, fore)
				local blade = forearm:VectorToObjectSpace(along.Unit)
				local pivot = (-Vector3.zAxis):Cross(blade)
				if pivot.Magnitude > 1e-3 then
					turn = CFrame.fromAxisAngle(pivot.Unit, math.min(math.acos(math.clamp(-blade.Z, -1, 1)), WRIST))
				end
			end
			if side == "R" then
				turn = steady(rig, turn)
			end
			moves[side .. "W"] = turn
		end
	end
end

-- weight mezcla con lo que haya puesto el Animator; legs, lo mismo solo para las piernas.
-- from y fade funden desde las articulaciones de otra animación (rig.moves).
function Poser.apply(rig: Rig, pose: Pose, weight: number?, legs: number?, smear: { [string]: number }?, from: Moves?, fade: number?)
	local joints = rig.joints
	local moves: Moves = {}
	for channel, joint in joints do
		local r = pose[channel] or Vector3.zero
		local move = CFrame.Angles(r.X * DEG, r.Y * DEG, r.Z * DEG)
		local bend = BEND[channel]
		if bend and not joints[bend] then
			move *= CFrame.Angles((pose[bend] or Vector3.zero).X * DEG / 2, 0, 0)
		end
		local stretch = STRETCH[channel]
		if stretch and smear then
			move *= CFrame.new(0, -stretch[2] * (smear[stretch[1]] or 0), 0)
		end
		if channel == "RT" then
			-- YW gira el cuerpo entero antes de inclinarlo: sirve para correr en cualquier dirección.
			-- El giro es sobre el centro del cuerpo; en R15 la articulación está en la cadera.
			move = CFrame.new((pose.PS or Vector3.zero) - joint.pivot) * CFrame.Angles(0, (pose.YW or Vector3.zero).Y * DEG, 0) * move * CFrame.new(joint.pivot)
		end
		moves[channel] = move
	end
	local planted = pose.FR ~= nil and joints.RT ~= nil
	if planted then
		solve(rig, pose, moves)
	end
	if from and fade and fade < 1 then -- viene de otra animación: funde articulación a articulación
		for channel, move in moves do
			moves[channel] = (from[channel] or move):Lerp(move, fade)
		end
	end
	rig.moves = table.clone(moves)
	-- El cuerpo sube o baja lo justo para que lo más bajo toque el suelo.
	local grip = if planted and joints.RK then 0 else (pose.GR or Vector3.zero).X -- con rodillas ya llegan solos
	if grip > 0 and joints.RT then
		local hips: CFrame = moves.RT
		moves.RT = CFrame.new(0, (rig.floor - lowest(rig, moves)) * grip, 0) * hips
	end
	for channel, joint in joints do
		-- El Transform vive en los ejes de C0 (en R6 están girados): se cambia de base.
		local mine = joint.turn:Inverse() * moves[channel] * joint.turn
		local w = (weight or 1) * (if LEGS[channel] then legs or 1 else 1)
		if w < 1 then
			local current: CFrame = joint.object.Transform
			if current ~= joint.last then
				joint.rest = current -- lo escribió el Animator en este cuadro
			end
			mine = joint.rest:Lerp(mine, w)
		end
		joint.object.Transform = mine
		joint.last = joint.object.Transform
	end
end

function Poser.release(rig: Rig)
	for _, joint in rig.joints do
		joint.object.Transform = CFrame.new()
	end
end

return Poser
