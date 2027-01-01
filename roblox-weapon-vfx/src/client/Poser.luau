--!strict
-- Anima personajes desde datos, sin subir animaciones: escribe Motor6D.Transform después
-- del Animator. Vale para R6 y R15. Es solo visual: el HumanoidRootPart no se mueve, así
-- que "volar" en una ulti no cambia la posición real de nadie.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Types = require(ReplicatedStorage:WaitForChild("CombatVFX"):WaitForChild("Types"))
local Sculpt = require(ReplicatedStorage:WaitForChild("CombatVFX"):WaitForChild("Sculpt"))

local Joints = require(script.Parent.Joints)
local Limits = require(script.Parent.Limits)

local Poser = {}

-- En R6 no hay codo ni rodilla: el miembro entero gira la mitad y apunta donde iría la mano.
local BEND: { [string]: string } = { RA = "RE", LA = "LE", RL = "RK", LL = "LK" }
local DEG = math.pi / 180

export type Pose = { [string]: Vector3 }
type Joint = Joints.Joint
export type Moves = { [string]: CFrame }
export type Rig = { joints: { [string]: Joint }, floor: number, moves: Moves, wrist: CFrame?, wristAt: number, limbs: { [string]: { at: number, move: CFrame } }, twist: { [string]: number }, at: number }

function Poser.rig(model: Model): Rig
	local joints = Joints.find(model)
	-- Altura del suelo vista desde el HumanoidRootPart.
	local humanoid, root = model:FindFirstChildWhichIsA("Humanoid"), model:FindFirstChild("HumanoidRootPart")
	local floor = -3
	if humanoid and humanoid.RigType == Enum.HumanoidRigType.R15 and root and root:IsA("BasePart") then
		floor = -(root.Size.Y / 2 + humanoid.HipHeight)
	end
	return { joints = joints, floor = floor, moves = {}, wrist = nil, wristAt = 0, limbs = {}, twist = {}, at = 0 }
end

local SPIN = { PS = true, YW = true, GR = true, AB = true, ST = true } -- canales que no son articulaciones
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

-- Un cuerpo que cruza la escena en dos cuadros no se lee como una carga, sino como un
-- teletransporte. Los tramos demasiado rápidos ganan tiempo a la pausa de antes y, si van
-- encadenados, acortan un poco el recorrido. Los cortes de cámara no se tocan.
local TOP_SPEED = 140 -- studs por segundo
local function pace(keys: { Types.PoseKey })
	local n = #keys
	local function span(i: number): (number, number)
		local a, b = keys[i - 1], keys[i]
		return ((b.pose.PS or Vector3.zero) - (a.pose.PS or Vector3.zero)).Magnitude, b.t - a.t
	end
	local function fast(i: number): boolean
		if i < 2 or i > n or keys[i].cut then
			return false
		end
		local far, dt = span(i)
		return far > TOP_SPEED * dt + 0.5
	end
	for i = 3, n do
		if fast(i) and not keys[i - 1].cut and not fast(i - 1) then
			local far, dt = span(i)
			local a = keys[i - 1]
			a.t -= math.min(far / TOP_SPEED - dt, (a.t - keys[i - 2].t) * 0.5)
		end
	end
	-- Los puntos de paso se acercan entre sí; donde el cuerpo se para, no se toca.
	local free: { boolean } = {}
	for i = 2, n - 1 do
		if not keys[i].cut and not keys[i + 1].cut then
			local d1, t1 = span(i)
			local d2, t2 = span(i + 1)
			free[i] = math.min(d1 / t1, d2 / t2) > TOP_SPEED * 0.6
		end
	end
	for _ = 1, 60 do
		for i = 2, n do
			if fast(i) and (free[i - 1] or free[i]) then
				local far, dt = span(i)
				local a, b = keys[i - 1].pose, keys[i].pose
				local pull = (b.PS - a.PS) * (1 - TOP_SPEED * dt / far) / (if free[i - 1] and free[i] then 2 else 1)
				if free[i - 1] then
					a.PS += pull
				end
				if free[i] then
					b.PS -= pull
				end
			end
		end
	end
end

-- Tres vueltas en 0,2 s no se ven girar: parpadean. Se quitan las vueltas enteras que no
-- caben, que no cambian la pose de llegada.
local TOP_SPIN = 2600 -- grados por segundo
local function unwind(keys: { Types.PoseKey })
	for _, channel in { "RT", "YW" } do
		local extra = Vector3.zero
		for i = 2, #keys do
			local a, b = keys[i - 1], keys[i]
			local pose = b.pose
			pose[channel] = (pose[channel] or Vector3.zero) - extra
			if not b.cut then
				local d = pose[channel] - (a.pose[channel] or Vector3.zero)
				local most = TOP_SPIN * (b.t - a.t) + 90
				local function spare(angle: number): number
					return if math.abs(angle) > most then math.sign(angle) * math.floor(math.max(math.abs(angle) - most, 0) / 360 + 0.999) * 360 else 0
				end
				local drop = Vector3.new(spare(d.X), spare(d.Y), spare(d.Z))
				-- Un giro de menos de una vuelta es parte de la pose: se respeta.
				drop = Vector3.new(if math.abs(d.X) < 360 then 0 else drop.X, if math.abs(d.Y) < 360 then 0 else drop.Y, if math.abs(d.Z) < 360 then 0 else drop.Z)
				pose[channel] -= drop
				extra += drop
			end
		end
	end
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
		out[i] = { t = key.t, pose = pose, ease = key.ease, made = key.made, hold = key.hold }
		last = pose
	end
	-- Escenas con fases (shared/Clip): giros como CFrame, sin muelles y con topes por articulación.
	-- ST lo lleva la propia pose, así que cualquiera que la reproduzca toma el mismo camino.
	if keys[1] and keys[1].steady then
		for i, key in out do -- ST.Y = 1 mientras dura el golpe
			local struck = (out[i - 1] and out[i - 1].hold) or (out[i - 2] and out[i - 2].hold)
			key.pose.ST = Vector3.new(1, if struck then 1 else 0, 0)
		end
	end
	out = bounce(out)
	for i = 2, #out do
		local a, b = out[i - 1], out[i]
		local far = ((b.pose.PS or Vector3.zero) - (a.pose.PS or Vector3.zero)).Magnitude
		b.cut = b.t - a.t <= 0.03 and far > 8 -- corte de cámara: nada de inercia
		if b.cut or b.made or i == 2 or b.t - a.t > 0.24 or a.t - out[i - 2].t < 0.16 / quick then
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
	unwind(out)
	pace(out)
	return out
end

local EASE: { [string]: { any } } = {
	Out = { Enum.EasingStyle.Quart, Enum.EasingDirection.Out },
	In = { Enum.EasingStyle.Quad, Enum.EasingDirection.In },
	InOut = { Enum.EasingStyle.Sine, Enum.EasingDirection.InOut },
	Glide = { Enum.EasingStyle.Quad, Enum.EasingDirection.Out }, -- "Out" para la masa del cuerpo: sin el tirón del primer cuadro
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

-- Canales que mueven el cuerpo entero: tienen inercia.
local MASS: { [string]: boolean } = { PS = true, YW = true, RT = true }
local SOFT = 0.07 -- segundos a cada lado

local function valueAt(keys: { Types.PoseKey }, channel: string, t: number): Vector3
	local a = keys[1]
	for i = 2, #keys do
		local b = keys[i]
		if t < b.t then
			local from, to = a.pose[channel] or Vector3.zero, b.pose[channel] or Vector3.zero
			return if b.cut then from else from:Lerp(to, Poser.ease(if b.ease == "Out" and MASS[channel] then "Glide" else b.ease, (t - a.t) / (b.t - a.t)))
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
	-- La masa del cuerpo no arranca ni se para en un cuadro: su recorrido se promedia en una
	-- ventana corta, que no cruza los cortes de cámara.
	local low, high = -math.huge, math.huge
	for _, key in keys do
		if key.cut then
			if key.t <= t then
				low = key.t
			elseif high == math.huge then
				high = key.t - 1e-4
			end
		end
	end
	for channel in MASS do
		if pose[channel] then
			local sum = Vector3.zero
			for i = -3, 3 do
				sum += valueAt(keys, channel, math.clamp(t + i * SOFT / 3 + (LEAD[channel] or 0), low, high)) * (4 - math.abs(i))
			end
			pose[channel] = sum / 16
		end
	end
	return pose
end

-- FASES --------------------------------------------------------------------------------
-- Camino nuevo de las escenas que pasan por shared/Clip. Cada articulación va de una pose clave a la
-- siguiente por el arco más corto (CFrame:Lerp) en vez de mezclar tres ángulos por separado, y llega
-- sin pasarse: el rebote de brazos y muñecas desaparece y una pausa es una pausa.

-- La cadera sale primero y la mano llega en el cuadro exacto del impacto (segundos de adelanto).
local EARLY: { [string]: number } = { PS = 0.02, YW = 0.03, RT = 0.04, WS = 0.03, RA = 0.015, LA = 0.01, HD = 0.02, RL = 0.03, LL = 0.03, RK = 0.03, LK = 0.03 }
local TIGHT = 0.045 -- ventana de la masa, a cada lado
local FOLLOW, TRAIL = 60, 5 -- cuánto persigue (1/s) y retraso máximo, en grados

local function euler(pose: Pose, channel: string): CFrame
	local r = pose[channel] or Vector3.zero
	return CFrame.Angles(r.X * DEG, r.Y * DEG, r.Z * DEG)
end

local function degrees(cf: CFrame): Vector3
	local x, y, z = cf:ToEulerAnglesXYZ()
	return Vector3.new(x, y, z) / DEG
end

local function apart(a: CFrame, b: CFrame): number
	local _, angle = Limits.axis(a:Inverse() * b)
	return angle / DEG
end

-- El arco más corto entre dos poses buenas puede pasar por detrás de la espalda. Si a mitad de camino
-- el hombro sufre, el brazo da el rodeo por delante, como haría una persona.
local FRONT: { [string]: CFrame } = { RA = CFrame.Angles(50 * DEG, 0, 14 * DEG), LA = CFrame.Angles(50 * DEG, 0, -14 * DEG) }
local detours: { [any]: { [string]: boolean } } = setmetatable({}, { __mode = "k" }) :: any
local function swing(b: Types.PoseKey, channel: string, from: CFrame, to: CFrame, alpha: number): CFrame
	local front = FRONT[channel]
	if not front then
		return from:Lerp(to, alpha)
	end
	local known = detours[b] or {}
	detours[b] = known
	if known[channel] == nil then
		local out, worst = if channel == "RA" then 1 else -1, 0
		for i = 1, 5 do
			worst = math.max(worst, Sculpt.strain(from:Lerp(to, i / 6), out))
		end
		known[channel] = worst > math.max(Sculpt.strain(from, out), Sculpt.strain(to, out)) + 3
	end
	if not known[channel] then
		return from:Lerp(to, alpha)
	end
	return from:Lerp(front, alpha):Lerp(front:Lerp(to, alpha), alpha)
end

local function turnAt(keys: { Types.PoseKey }, channel: string, t: number): CFrame
	local a = keys[1]
	for i = 2, #keys do
		local b = keys[i]
		if t < b.t then
			if b.cut then
				return euler(a.pose, channel)
			end
			local alpha = Poser.ease(if b.ease == "Out" and MASS[channel] then "Glide" else b.ease, (t - a.t) / (b.t - a.t))
			local from, to = a.pose[channel] or Vector3.zero, b.pose[channel] or Vector3.zero
			local d = to - from
			if channel == "RT" and math.max(math.abs(d.X), math.abs(d.Y), math.abs(d.Z)) > 150 then -- una voltereta: cuentan las vueltas
				local r = from:Lerp(to, alpha)
				return CFrame.Angles(r.X * DEG, r.Y * DEG, r.Z * DEG)
			end
			return swing(b, channel, euler(a.pose, channel), euler(b.pose, channel), alpha)
		end
		a = b
	end
	return euler(a.pose, channel)
end

-- Inclinación por aceleración: el cuerpo se echa hacia donde empuja y se echa atrás para frenar.
local LEAN, PUSH = 12, 420 -- grados como mucho; studs/s² a los que llega
local function lean(keys: { Types.PoseKey }, t: number, low: number, high: number): Vector3
	local function at(x: number): Vector3
		return valueAt(keys, "PS", math.clamp(x, low, high))
	end
	local push = (at(t + 0.12) - at(t) * 2 + at(t - 0.12)) / (0.12 * 0.12)
	local yaw = valueAt(keys, "YW", t).Y * DEG
	local way = CFrame.Angles(0, yaw, 0):VectorToObjectSpace(Vector3.new(push.X, 0, push.Z)) / PUSH
	way = if way.Magnitude > 1 then way.Unit else way
	return Vector3.new(way.Z * (if way.Z < 0 then LEAN else 8), 0, -way.X * LEAN * 0.7)
end

local function phased(keys: { Types.PoseKey }, t: number): (Pose, { [string]: CFrame })
	local low, high = -math.huge, math.huge
	for _, key in keys do
		if key.cut then
			if key.t <= t then
				low = key.t
			elseif high == math.huge then
				high = key.t - 1e-4
			end
		end
	end
	local pose: Pose = {}
	local turns: { [string]: CFrame } = {}
	for name in keys[1].pose do
		local channel = name :: any
		local now = t + (EARLY[channel] or 0)
		if channel == "RT" then
			local middle = turnAt(keys, channel, math.clamp(now, low, high))
			local mean: CFrame, weight = middle, 4
			for i = 1, 3 do -- por parejas, para que la media de un giro rápido siga en el centro
				local a = turnAt(keys, channel, math.clamp(now - i * TIGHT / 3, low, high))
				local b = turnAt(keys, channel, math.clamp(now + i * TIGHT / 3, low, high))
				if apart(a, middle) + apart(b, middle) < 150 then
					local more = 2 * (4 - i)
					weight += more
					mean = mean:Lerp(a:Lerp(b, 0.5), more / weight)
				end
			end
			turns.RT = mean
		elseif MASS[channel] then
			local sum = Vector3.zero
			for i = -3, 3 do
				sum += valueAt(keys, channel, math.clamp(now + i * TIGHT / 3, low, high)) * (4 - math.abs(i))
			end
			pose[channel] = sum / 16
		elseif SPIN[channel] then
			pose[channel] = valueAt(keys, channel, now)
		else
			turns[channel] = turnAt(keys, channel, now)
		end
	end
	if pose.GR.X > 0.5 then
		local tilt = lean(keys, t, low, high)
		turns.RT = CFrame.Angles(tilt.X * DEG, 0, tilt.Z * DEG) * turns.RT
	end
	return pose, turns
end

-- INERCIA ------------------------------------------------------------------------------
-- Cada articulación persigue su objetivo como un muelle: no se retrasa al acelerar, se
-- pasa al frenar y se asienta. { frecuencia Hz, amortiguación, exceso máximo en grados }
local SPRING: { [string]: { number } } = {
	RT = { 7, 0.85, 10 }, WS = { 6, 0.75, 14 }, HD = { 5, 0.7, 16 },
	RA = { 5.5, 0.7, 26 }, LA = { 5, 0.68, 28 }, RE = { 5, 0.66, 24 }, LE = { 4.6, 0.65, 24 },
	RW = { 4.2, 0.6, 26 }, LW = { 4.2, 0.6, 26 },
	RL = { 7.5, 0.85, 14 }, LL = { 7.5, 0.85, 14 }, RK = { 7, 0.8, 16 }, LK = { 7, 0.8, 16 }, RF = { 5, 0.7, 16 }, LF = { 5, 0.7, 16 },
}
local EAGER = 1.7
local STRIDE: { [string]: string } = { RA = "RA", LA = "LA", RL = "RL", LL = "LL" } -- los que se estiran al golpear

export type Motion = { at: number?, goal: Pose, now: Pose, speed: Pose, smear: { [string]: number }, snap: number, turns: { [string]: CFrame } }

function Poser.motion(snap: number?): Motion
	return { at = nil, goal = {}, now = {}, speed = {}, smear = {}, snap = snap or 1, turns = {} }
end

local function crossed(keys: { Types.PoseKey }, from: number, to: number): boolean
	for _, key in keys do
		if key.cut and key.t > from and key.t <= to then
			return true
		end
	end
	return false
end

local CALM, FIERCE = 1500, 2700 -- grados por segundo que aguanta un brazo: andando por casa y mientras golpea

local function limit(move: CFrame, most: number): CFrame
	local angle = math.acos(math.clamp((move.RightVector.X + move.UpVector.Y - move.LookVector.Z - 1) / 2, -1, 1))
	return if angle > most then CFrame.new():Lerp(move, most / angle) else move
end

-- Cada articulación persigue a la suya y nunca la adelanta (amortiguación crítica, sin rebote).
local function settle(motion: Motion, keys: { Types.PoseKey }, t: number, dt: number?): Pose
	local pose, turns = phased(keys, t)
	turns.WS *= CFrame.Angles(math.sin(t * 5.6) * 1.2 * DEG, 0, 0) -- respira
	local k = if dt then 1 - math.exp(-dt * FOLLOW) else 1
	for channel, goal in turns do
		local last = motion.turns[channel]
		if last and dt and channel ~= "RT" then
			local now = last:Lerp(goal, k)
			local late = apart(now, goal)
			now = (if late > TRAIL then goal:Lerp(now, TRAIL / late) else now):Orthonormalize()
			if channel == "WS" then -- de la cintura cuelga medio cuerpo: tampoco cambia en un cuadro
				now = (last * limit(last:Inverse() * now, (if pose.ST.Y > 0 then FIERCE else CALM) * DEG * dt)):Orthonormalize()
			end
			turns[channel] = now
			local limb = STRIDE[channel]
			if limb then -- el estirón dura lo que el tramo rápido: uno o dos cuadros
				local fast = math.clamp((apart(last, turns[channel]) / math.max(dt, 1 / 240) - 1100) / 900, 0, 1)
				motion.smear[limb] = math.max(fast * 1.3, (motion.smear[limb] or 0) - dt * 24, 0)
			end
		end
		pose[channel] = degrees(turns[channel])
	end
	motion.turns, motion.now = turns, pose
	return pose
end

-- Pose viva en el instante t. Con el reloj parado (hitstop) devuelve la misma.
function Poser.live(motion: Motion, keys: { Types.PoseKey }, t: number): Pose
	local before = motion.at
	local dt = if before then t - before else 0
	if before and dt <= 0 then
		return motion.now
	end
	if keys[1].pose.ST then
		motion.at = t
		return settle(motion, keys, t, if before and not crossed(keys, before, t) then dt else nil)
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
local STRETCH: { [string]: { any } } = { RA = { "RA", 0.1 }, LA = { "LA", 0.1 }, RE = { "RA", 0.06 }, LE = { "LA", 0.06 }, RL = { "RL", 0.06 }, LL = { "LL", 0.06 } }

local function bottom(cf: CFrame, size: Vector3): number
	local _, y, _, _, _, _, a, b, c = cf:GetComponents()
	return y - (math.abs(a) * size.X + math.abs(b) * size.Y + math.abs(c) * size.Z) / 2
end

-- Punto más bajo de pies, piernas y tronco con estas articulaciones.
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
	if z.Magnitude < 1e-3 then -- `back` no dice nada: vale cualquier perpendicular
		z = y:Cross(if math.abs(y.X) < 0.9 then Vector3.xAxis else Vector3.yAxis)
	end
	z = z.Unit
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
	-- El eje de la bisagra es X: con la rodilla muy doblada, Z y el miembro casi coinciden.
	local turn = basis(d, back) * basis(rest, rest:Cross(Vector3.xAxis)):Inverse()
	return own:Inverse() * turn, flex
end

-- La articulación que lleva el arma: la muñeca o, en R6, el brazo entero.
local function steady(rig: Rig, turn: CFrame): CFrame
	local now = os.clock()
	local before, dt = rig.wrist, now - rig.wristAt
	if before and dt < 0.15 then
		turn = before * limit(before:Inverse() * turn, WRIST_SPEED * dt)
	end
	turn = turn:Orthonormalize() -- sin esto el error se acumula y el arma acaba en el infinito
	rig.wrist, rig.wristAt = turn, now
	return turn
end

-- Brazo de R6 con un arma, que sale perpendicular a él: el brazo se abre lo que haga falta para
-- que la hoja apunte a `blade` y gira sobre sí mismo para encararla.
local function wield(chest: CFrame, shoulder: Joint, tip: Vector3, target: Vector3, blade: Vector3): CFrame
	local want = (target - (chest * shoulder.c0).Position).Unit + Vector3.new(0, -0.35, 0)
	local arm = (want - blade * want:Dot(blade) * 0.8).Unit
	local rest = tip - shoulder.c1.Position
	local own = chest - chest.Position
	return own:Inverse() * basis(arm, -blade) * basis(rest, Vector3.zAxis):Inverse()
end

-- Lo mismo para las poses que vienen en ángulos; todo en el espacio del pecho.
local function bare(move: CFrame, blade: Vector3): CFrame
	local rest = Vector3.new(0, -2, 0)
	local want = move:VectorToWorldSpace(rest).Unit + Vector3.new(0, -0.35, 0)
	local arm = want - blade * want:Dot(blade) * 0.8
	return basis(arm, -blade) * basis(rest, Vector3.zAxis):Inverse()
end

-- Piernas: cada suela a su sitio. Devuelve cuánto se ha metido una rodilla en el suelo.
local function stand(rig: Rig, pose: Pose, moves: Moves): number
	local joints = rig.joints
	local hips = place(CFrame.new(), joints.RT, moves.RT)
	local scale = -rig.floor / 3
	local sunk = 0
	for _, side in { "R", "L" } do
		local hip: Joint?, knee: Joint?, ankle: Joint? = joints[side .. "L"], joints[side .. "K"], joints[side .. "F"]
		local foot: Vector3? = pose["F" .. side]
		if not hip or not foot then
			continue
		end
		local toe = pose["T" .. side] or Vector3.zero
		local sole = CFrame.Angles(0, toe.Y * DEG, 0) * CFrame.Angles(toe.X * DEG, 0, 0)
		local target = Vector3.new(foot.X * scale, rig.floor + foot.Y * scale, foot.Z * scale)
		local back = CFrame.Angles(0, toe.Y * 0.6 * DEG, 0):VectorToWorldSpace(Vector3.zAxis)
		if knee and ankle and ankle.part then
			local size = ankle.part.Size
			target += Vector3.new(0, ankle.c1.Position.Y + size.Y / 2, 0)
			for _ = 1, 3 do -- si la suela no puede ir plana, sube lo justo para no atravesar el suelo
				local thigh, shin = reach(hips, hip, knee, ankle.c0.Position, target, back, -1)
				local leg = place(place(hips, hip, thigh), knee, shin)
				local turn = limit((leg - leg.Position):Inverse() * sole, 70 * DEG)
				moves[side .. "L"], moves[side .. "K"], moves[side .. "F"] = thigh, shin, turn
				local under = rig.floor - bottom(place(leg, ankle, turn), size)
				if knee.part then
					sunk = math.max(sunk, rig.floor - bottom(leg, knee.part.Size))
				end
				if under < 0.01 then
					break
				end
				target += Vector3.new(0, under, 0)
			end
		else
			-- Pierna rígida (R6): pisa justo donde se pide y la cadera baja lo que toque (GR).
			local tip = hip.c1.Position - Vector3.new(0, if hip.part then hip.part.Size.Y else 2, 0)
			local long, base = (tip - hip.c1.Position).Magnitude, (hips * hip.c0).Position
			local out = Vector3.new(target.X - base.X, 0, target.Z - base.Z)
			out = if out.Magnitude > long * 0.88 then out.Unit * long * 0.88 else out
			target = base + out - Vector3.new(0, math.sqrt(long * long - out.Magnitude ^ 2), 0)
			local leg = reach(hips, hip, nil, tip, target, back, -1)
			local short = pose.SK or Vector3.zero
			moves[side .. "L"] = leg * CFrame.new(0, (if side == "R" then short.X else short.Z) * scale, 0)
		end
	end
	return sunk
end

-- Cuánto hay que apartar la mano para que ni ella ni el arma atraviesen el pecho.
local function aside(chest: CFrame, hand: Vector3, blade: Vector3, scale: number): Vector3
	local push = Vector3.zero
	for _, along in { -0.9, 0, 0.9, 1.8 } do
		local p = chest:PointToObjectSpace(hand + blade * along * scale) / scale
		local x, z = 1.2 - math.abs(p.X), 0.72 + p.Z
		if x > 0 and z > 0 and p.Z < 0.72 and math.abs(p.Y) < 1.1 then
			local side = math.clamp((math.abs(p.X) - 0.55) / 0.5, 0, 1)
			local edge = math.clamp((1.1 - math.abs(p.Y)) / 0.25, 0, 1) -- entra y sale sin tirón
			local out = Vector3.new(math.sign(p.X) * x * side, 0, -z * (1 - side)) * edge
			push = if out.Magnitude > push.Magnitude then out else push
		end
	end
	local world: Vector3 = chest:VectorToWorldSpace(push * scale)
	return world
end

local function solve(rig: Rig, pose: Pose, moves: Moves)
	local joints = rig.joints
	local sunk = stand(rig, pose, moves)
	if sunk > 0.01 then -- agachado de más: la cadera sube y las rodillas ya no tocan el suelo
		moves.RT = CFrame.new(0, math.min(sunk, 0.6), 0) * moves.RT
		stand(rig, pose, moves)
	end
	local hips = place(CFrame.new(), joints.RT, moves.RT)
	local chest = hips
	if joints.WS then
		chest = place(hips, joints.WS, moves.WS)
	end
	local scale = -rig.floor / 3
	local right, left = joints.RA, joints.LA
	if not right or not left then
		return
	end
	local middle = chest * ((right.c0.Position + left.c0.Position) / 2)
	local hand: Vector3?, free: Vector3? = pose.HR, pose.HL
	local held: Vector3? = if hand then middle + hand * scale else nil
	local edge: Vector3? = pose.HB
	if held and edge then
		local out: Vector3 = held + aside(chest, held, edge.Unit, scale)
		held = Vector3.new(out.X, math.max(out.Y, rig.floor + 0.45 * scale), out.Z) -- ni por debajo del suelo
	end
	for _, side in { "R", "L" } do
		-- Mano
		local out = if side == "R" then 1 else -1
		local shoulder: Joint?, elbow: Joint?, wrist: Joint? = joints[side .. "A"], joints[side .. "E"], joints[side .. "W"]
		local target = held
		if side == "L" and free then
			target = middle + chest:VectorToWorldSpace(free * scale)
			local grip = pose.GL or Vector3.zero
			if held and grip.X > 0 then
				local on: Vector3 = (target :: Vector3):Lerp(held + pose.HB.Unit * grip.Y * scale, grip.X)
				target = Vector3.new(on.X, math.max(on.Y, rig.floor + 0.45 * scale), on.Z)
			end
		end
		if not target or not shoulder then
			continue
		end
		local tip = if elbow and wrist then wrist.c0.Position else shoulder.c1.Position - Vector3.new(-0.5 * out, 1.5, 0) * scale
		local low = chest:VectorToWorldSpace(Vector3.new(0.45 * out, -0.75, 0.6)) -- codo abajo, atrás y algo abierto
		local arm, fore = reach(chest, shoulder, elbow, tip, target, low, 1)
		if side == "R" and not elbow then
			if pose.HB then
				arm = wield(chest, shoulder, tip, target, (pose.HB :: Vector3).Unit)
			end
			local own = chest - chest.Position
			arm = own:Inverse() * steady(rig, own * arm)
		end
		moves[side .. "A"], moves[side .. "E"] = arm, fore
		if elbow and wrist then
			local turn = CFrame.new()
			local along: Vector3? = pose.HB
			local forearm = place(place(chest, shoulder, arm), elbow, fore)
			if side == "R" and along then
				-- La muñeca gira lo justo para que el arma (que sale hacia -Z de la mano) apunte ahí.
				local blade = forearm:VectorToObjectSpace(along.Unit)
				local pivot = (-Vector3.zAxis):Cross(blade)
				if pivot.Magnitude > 1e-3 then
					turn = CFrame.fromAxisAngle(pivot.Unit, math.min(math.acos(math.clamp(-blade.Z, -1, 1)), WRIST))
				end
			end
			if side == "R" then
				local own = forearm - forearm.Position -- se frena el arma, no la muñeca: el codo puede ir a su aire
				turn = limit(own:Inverse() * steady(rig, own * turn), WRIST)
			end
			moves[side .. "W"] = turn
		end
	end
end

-- PASOS ----------------------------------------------------------------------------------
-- Las poses de una ulti dicen dónde queda cada pie respecto al cuerpo; si el cuerpo se mueve
-- o cambia de pose, el pie resbalaría. Aquí el que está apoyado se queda clavado en su sitio
-- y, cuando se queda lejos de donde pide la pose, da un paso. De uno en uno si da tiempo.

-- `down`: está apoyado; `rise`: cuánto sube o baja ahí el suelo de verdad respecto al de la escena.
type Foot = { spot: Vector3, from: Vector3, step: number?, time: number, off: Vector3, rise: number, down: boolean, age: number, sole: CFrame? }
-- ground y heard los pone quien reproduce la escena (ver UltimateController): el suelo bajo un punto y
-- el aviso de cada pisada ("FootDown_R", "FootUp_L"...).
export type Feet = { at: number?, hips: Vector3, R: Foot?, L: Foot?, rise: number, ground: ((spot: Vector3) -> number)?, heard: ((name: string, spot: Vector3) -> ())? }

function Poser.feet(): Feet
	return { at = nil, hips = Vector3.zero, R = nil, L = nil, rise = 0, ground = nil, heard = nil }
end

local LEASH, RUNNING = 0.55, 24 -- cuánto se deja atrás un pie; a partir de qué velocidad ya corre

local function walk(rig: Rig, moves: Moves, feet: Feet, now: number, grounded: boolean, body: Vector3, phased: boolean)
	local joints = rig.joints
	local dt = if feet.at then now - feet.at else 0
	local jump = body - feet.hips
	local velocity = if dt > 1e-4 then Vector3.new(jump.X, 0, jump.Z) / dt else Vector3.zero
	if not feet.at or dt < 0 or jump.Magnitude > 8 then -- empieza, o corte de cámara
		feet.R, feet.L, velocity = nil, nil, Vector3.zero
	end
	feet.at, feet.hips = now, body
	if phased then -- en cuesta o escalón el cuerpo baja hasta el pie más hundido
		local r: Foot?, l: Foot? = feet.R, feet.L
		local want = if not grounded then 0 elseif r and r.down and l and l.down then math.min(r.rise, l.rise) elseif r and r.down then r.rise elseif l and l.down then l.rise else feet.rise
		feet.rise += (want - feet.rise) * (1 - math.exp(-dt * 18))
		moves.RT = CFrame.new(0, feet.rise, 0) * moves.RT
	end
	local floor = rig.floor + (if phased then feet.rise else 0)
	local hips = place(CFrame.new(), joints.RT, moves.RT)
	for _, side in { "R", "L" } do
		local hip, knee, ankle = joints[side .. "L"], joints[side .. "K"], joints[side .. "F"]
		if not hip then
			continue
		end
		local thigh = place(hips, hip, moves[side .. "L"])
		local last, tip = thigh, Vector3.new(0, hip.c1.Position.Y - 2, 0)
		local wanted = last * tip
		local sole = wanted.Y
		if knee and ankle and ankle.part then
			last = place(thigh, knee, moves[side .. "K"])
			tip = ankle.c0.Position
			wanted = last * tip
			sole = bottom(place(last, ankle, moves[side .. "F"]), ankle.part.Size)
		elseif hip.part then -- pierna rígida: inclinada, toca con el canto y el centro de la suela queda alto
			sole = bottom(thigh, hip.part.Size)
		end
		local foot: Foot = (feet :: any)[side] or { spot = wanted, from = wanted, step = nil, time = 0, off = Vector3.zero, rise = 0, down = false, age = 0, sole = nil };
		(feet :: any)[side] = foot
		local other: Foot? = (feet :: any)[if side == "R" then "L" else "R"]
		local shown = wanted
		if grounded and sole < floor + 0.4 and velocity.Magnitude < RUNNING then
			if foot.step == nil and foot.off.Magnitude > 0.02 and foot.time <= 0 then
				foot.spot = wanted + foot.off -- acaba de apoyar
			end
			if phased and foot.time <= 0 and feet.ground then
				foot.rise = feet.ground(foot.spot)
			end
			foot.time = 1
			local gap = Vector3.new(wanted.X - foot.spot.X, 0, wanted.Z - foot.spot.Z).Magnitude
			local busy = other and other.step and other.step < 0.6
			local leash = if phased then LEASH * 1.5 else LEASH
			if not foot.step and gap > (if busy then leash * (if phased then 1.6 else 2.4) else leash) then
				foot.step, foot.from = 0, foot.spot
			end
			if foot.step then
				foot.step += dt / math.clamp(0.17 - velocity.Magnitude * 0.004, 0.08, 0.17)
				local s = math.min(foot.step, 1)
				local ease = s * s * (3 - 2 * s)
				local target = wanted + velocity * 0.05
				local flat = foot.from:Lerp(target, ease)
				local far = Vector3.new(target.X - foot.from.X, 0, target.Z - foot.from.Z).Magnitude
				shown = Vector3.new(flat.X, wanted.Y + math.sin(s * math.pi) * (if phased and knee then math.min(0.22 + far * 0.2, 0.8) elseif knee then math.min(0.14 + far * 0.16, 0.6) else math.min(0.4 + far * 0.2, 1)), flat.Z)
				foot.spot = Vector3.new(shown.X, wanted.Y, shown.Z)
				if s >= 1 then
					foot.step = nil
					if phased and feet.ground then
						foot.rise = feet.ground(foot.spot)
					end
				end
			else
				shown = Vector3.new(foot.spot.X, wanted.Y, foot.spot.Z)
			end
			foot.off = shown - wanted
			if phased then -- la suela baja hasta su trozo de suelo
				shown += Vector3.new(0, foot.rise - feet.rise, 0)
			end
		else -- en el aire o corriendo manda la pose; lo que faltaba se funde
			foot.step, foot.time = nil, 0
			foot.off *= math.exp(-dt * 16)
			shown = wanted + foot.off
			foot.spot = shown
		end
		local planted = foot.time > 0 and foot.step == nil
		if phased and planted ~= foot.down and feet.heard then
			feet.heard((if planted then "FootDown_" else "FootUp_") .. side, foot.spot)
		end
		foot.down = planted
		foot.age = if planted then foot.age + dt else 0
		if (shown - wanted).Magnitude > (if phased then 1e-4 else 0.01) then
			local keep = last - last.Position
			local sole3 = if ankle then place(last, ankle, moves[side .. "F"]) else nil
			if sole3 and phased then -- apoyada, la suela no gira con la pierna: rueda despacio hacia la pose
				local now3, held = sole3 - sole3.Position, foot.sole
				local flat = if held and foot.time > 0 then held:Lerp(now3, 1 - math.exp(-dt * (if foot.step then 20 else 5))):Orthonormalize() else now3
				foot.sole, sole3 = flat, flat
			end
			local lift = 0
			if not knee then -- pierna de una pieza (R6): se encoge dentro del tronco lo que le sobra
				lift = math.clamp((tip - hip.c1.Position).Magnitude - (shown - (hips * hip.c0).Position).Magnitude, -0.35, 1.1)
			end
			local aim = shown - (hips * hip.c0).Position
			local up, down = reach(hips, hip, knee, tip, shown, aim:Cross(if phased then (hips.RightVector + thigh.RightVector * 0.5).Unit else thigh.RightVector), -1)
			local leg = if lift == 0 then up else up * CFrame.new((hip.c1.Position - tip).Unit * lift)
			moves[side .. "L"] = leg
			if phased and planted then -- donde llega de verdad una pierna con sus topes
				local real = place(hips, hip, Limits.ball(side .. "L", leg))
				real = if knee then place(real, knee, Limits.hinge(side .. "K", down)) else real
				local reached = real * tip
				if (reached - shown).Magnitude > 0.05 then
					if foot.age <= dt then -- acaba de pisar más allá de lo que alcanza: se queda donde llegó
						foot.spot = Vector3.new(reached.X, foot.spot.Y, reached.Z)
					else -- ya no da más de sí: suelta y da el paso
						foot.step, foot.from, foot.down = 0, foot.spot, false
						if feet.heard then
							feet.heard("FootUp_" .. side, foot.spot)
						end
					end
				end
			end
			if knee and ankle and sole3 then
				moves[side .. "K"] = down
				keep = place(place(hips, hip, up), knee, down)
				moves[side .. "F"] = limit((keep - keep.Position):Inverse() * (sole3 - sole3.Position), 70 * DEG)
			end
		end
	end
end

-- Lo que un cuerpo puede hacer. Se corrige la pose ya mezclada y con inercia: cuello y cintura tienen
-- tope, la mano no cruza el tronco ni se va a la espalda por el lado malo y el codo mira a su sitio.
local NECK, WAIST, HAND = 64 * DEG, 66 * DEG, 84 * DEG

-- Ni el latigazo más rápido pasa de aquí: el brazo llega un cuadro después, pero se ve el camino.
local PULL = 2500 * DEG

local function pull(rig: Rig, channel: string, move: CFrame, now: number): CFrame
	local last = rig.limbs[channel]
	local result: CFrame = move
	if last and now > last.at and now - last.at < 0.1 then
		result = (last.move * limit(last.move:Inverse() * move, PULL * (now - last.at))):Orthonormalize()
	elseif last and now == last.at then
		return last.move
	end
	rig.limbs[channel] = { at = now, move = result }
	return result
end

-- Al cruzar deprisa de delante atrás el brazo puede pasar recto por la espalda: se abre hacia su lado.
local function spread(arm: CFrame, out: number): CFrame
	local along = -arm.UpVector
	if along.Z <= 0.85 then
		return arm
	end
	local open = (Vector3.new(along.X + out * 0.6, along.Y, 0).Unit * 0.53 + Vector3.new(0, 0, 0.85)).Unit
	local hinge = along:Cross(open)
	return if hinge.Magnitude > 1e-3 then CFrame.fromAxisAngle(hinge.Unit, math.acos(math.clamp(along:Dot(open), -1, 1))) * arm else arm
end

-- Brazo entero de R6: sin codo, cruzado del todo se mete en el pecho; pasa por delante, en diagonal.
local function across(chest: CFrame, shoulder: Joint, middle: Vector3, scale: number, out: number, upper: CFrame, move: CFrame): CFrame
	local pivot = (chest * shoulder.c0).Position
	local tip = (upper * CFrame.new(0, -(shoulder.part :: BasePart).Size.Y / 2, 0)).Position
	local hand = Sculpt.within((chest:PointToObjectSpace(tip) - middle) / scale, out)
	local from, to = tip - pivot, chest * (middle + hand * scale) - pivot
	local way = chest:VectorToObjectSpace(to.Unit)
	local inward = -way.X * out - 0.68
	if inward > 0 and way.Y < 0.5 then
		way = Vector3.new(-0.68 * out, way.Y, math.min(way.Z, -0.35) - inward * 2)
		to = chest:VectorToWorldSpace(way.Unit * to.Magnitude)
	end
	local axis = from:Cross(to)
	if axis.Magnitude <= 1e-3 then
		return move
	end
	local own = chest - chest.Position
	local turn = CFrame.fromAxisAngle(axis.Unit, math.acos(math.clamp(from.Unit:Dot(to.Unit), -1, 1)))
	return own:Inverse() * turn * own * move
end

local function human(rig: Rig, moves: Moves, now: number)
	local joints = rig.joints
	if joints.HD then
		moves.HD = limit(moves.HD, NECK)
	end
	if joints.WS then
		moves.WS = limit(moves.WS, WAIST)
	end
	local right, left = joints.RA, joints.LA
	if not right or not left then
		return
	end
	local hips = place(CFrame.new(), joints.RT, moves.RT)
	local chest = if joints.WS then place(hips, joints.WS :: Joint, moves.WS) else hips
	local middle = (right.c0.Position + left.c0.Position) / 2
	local scale = -rig.floor / 3
	for _, side in { "R", "L" } do
		local out = if side == "R" then 1 else -1
		local shoulder = joints[side .. "A"] :: Joint
		local elbow: Joint?, wrist: Joint? = joints[side .. "E"], joints[side .. "W"]
		local upper = place(chest, shoulder, moves[side .. "A"])
		if elbow and wrist then
			local fore = place(upper, elbow, moves[side .. "E"])
			local palm = place(fore, wrist, moves[side .. "W"])
			local tip = wrist.c0.Position
			local hand = Sculpt.within((chest:PointToObjectSpace(fore * tip) - middle) / scale, out)
			local target = chest * (middle + hand * scale)
			local pole = Sculpt.elbow(hand - Vector3.new(out, 0, 0), out)
			local arm: CFrame, flex: CFrame = reach(chest, shoulder, elbow, tip, target, chest:VectorToWorldSpace(pole), 1)
			-- La mano fija aún deja girar el codo alrededor de la línea hombro-mano: se busca el sitio
			-- donde el hombro va más cómodo, sin alejarse mucho del cuadro anterior.
			local line = chest:VectorToObjectSpace(target - (chest * shoulder.c0).Position)
			local before = rig.limbs[side .. "A"]
			local last = if before and now - before.at < 0.1 then before.move else nil
			if line.Magnitude > 0.05 then
				local first: CFrame, best: CFrame, least = arm, arm, math.huge
				for i = -11, 12 do
					local try = CFrame.fromAxisAngle(line.Unit, i * 15 * DEG) * first
					local cost = Sculpt.strain(try, out)
					if last then
						cost += (1 - try.UpVector:Dot(last.UpVector)) * 0.5 + (1 - try.LookVector:Dot(last.LookVector)) * 0.3
					end
					if cost < least then
						best, least = try, cost
					end
				end
				arm = best
			end
			arm = spread(pull(rig, side .. "A", arm, now), out)
			rig.limbs[side .. "A"] = { at = now, move = arm }
			flex = pull(rig, side .. "E", flex, now)
			-- Un giro a medias puede dejar el hombro retorcido: se destuerce lo justo sobre su eje.
			if Sculpt.strain(arm, out) > 2 then
				local held: CFrame, ease = arm, Sculpt.strain(arm, out)
				for i = 1, 17 do
					for _, sign in { 1, -1 } do
						local try = held * CFrame.Angles(0, sign * i * 10 * DEG, 0)
						local cost = Sculpt.strain(try, out)
						if cost < ease - 0.2 then
							arm, ease = try, cost
						end
					end
					if ease < 2 then
						break
					end
				end
				rig.limbs[side .. "A"] = { at = now, move = arm }
			end
			moves[side .. "A"], moves[side .. "E"] = arm, flex
			fore = place(place(chest, shoulder, arm), elbow, flex)
			moves[side .. "W"] = limit((fore - fore.Position):Inverse() * (palm - palm.Position), HAND)
		elseif shoulder.part then -- R6: el brazo entero
			moves[side .. "A"] = across(chest, shoulder, middle, scale, out, upper, moves[side .. "A"])
			local arm = spread(pull(rig, side .. "A", moves[side .. "A"], now), out)
			rig.limbs[side .. "A"] = { at = now, move = arm }
			moves[side .. "A"] = arm
		end
	end
end

-- Escenas con fases: la pose ya viene bien mezclada; solo se cuida que la mano no cruce el tronco.
local function guard(rig: Rig, moves: Moves)
	local joints = rig.joints
	local right, left = joints.RA, joints.LA
	if not right or not left then
		return
	end
	local hips = place(CFrame.new(), joints.RT, moves.RT)
	local chest = if joints.WS then place(hips, joints.WS :: Joint, moves.WS) else hips
	local middle = (right.c0.Position + left.c0.Position) / 2
	local scale = -rig.floor / 3
	for _, side in { "R", "L" } do
		local out = if side == "R" then 1 else -1
		local shoulder = joints[side .. "A"] :: Joint
		local elbow: Joint?, wrist: Joint? = joints[side .. "E"], joints[side .. "W"]
		local upper = place(chest, shoulder, moves[side .. "A"])
		if elbow and wrist then
			local fore = place(upper, elbow, moves[side .. "E"])
			local tip = wrist.c0.Position
			local hand = (chest:PointToObjectSpace(fore * tip) - middle) / scale
			local free = Sculpt.within(hand, out)
			if (free - hand).Magnitude > 0.02 then
				local palm = fore * moves[side .. "W"]
				local target = chest * (middle + free * scale)
				local arm, flex = reach(chest, shoulder, elbow, tip, target, upper.ZVector, 1)
				moves[side .. "A"], moves[side .. "E"] = arm, flex
				fore = place(place(chest, shoulder, arm), elbow, flex)
				moves[side .. "W"] = (fore - fore.Position):Inverse() * (palm - palm.Position)
			end
		elseif shoulder.part then
			moves[side .. "A"] = across(chest, shoulder, middle, scale, out, upper, moves[side .. "A"])
		end
		moves[side .. "A"] = spread(moves[side .. "A"], out)
	end
end

-- Ningún brazo cambia de sitio en un cuadro: 25 grados como mucho y, solo mientras golpea, el doble
-- (ahí se estira y se ve la estela). La muñeca no da un latigazo por su cuenta.
local function bridle(rig: Rig, moves: Moves, now: number, strike: number)
	local arm = CALM + (FIERCE - CALM) * math.clamp(strike * 2, 0, 1)
	local speeds: { [string]: number } = { RA = arm, LA = arm, RE = arm, LE = arm, RW = Limits.WristSpeed, LW = Limits.WristSpeed, HD = CALM * 0.6 }
	for channel, most in speeds do
		local move: CFrame? = moves[channel]
		if move then
			local last = rig.limbs[channel]
			local dt = if last then now - last.at else 0
			local result: CFrame = move
			if last and dt > 0 and dt < 0.1 then
				result = (last.move * limit(last.move:Inverse() * move, most * DEG * dt)):Orthonormalize()
			elseif last and dt == 0 then
				result = last.move
			end
			if channel == "RA" or channel == "LA" then
				result = spread(result, if channel == "RA" then 1 else -1)
				if last and dt > 0 and dt < 0.1 then
					result = (last.move * limit(last.move:Inverse() * result, most * DEG * dt)):Orthonormalize()
				end
			end
			rig.limbs[channel] = { at = now, move = result }
			moves[channel] = result
		end
	end
end

-- Nada atraviesa el suelo: el brazo que se mete gira en el hombro hasta apoyarse y, si aún así
-- queda algo debajo (cabeza, rodilla), sube el cuerpo entero. Es continuo: no da tirones.
local SINK = 0.12 -- lo que se deja entrar: un apoyo exacto parece flotar

local function clear(rig: Rig, moves: Moves, rise: number)
	local joints = rig.joints
	local root: CFrame = moves.RT
	local hips = place(CFrame.new(), joints.RT, root)
	local chest = if joints.WS then place(hips, joints.WS :: Joint, moves.WS) else hips
	local ground = rig.floor - SINK + rise
	local least = lowest(rig, moves)
	local head = joints.HD :: Joint
	if head and head.part then
		least = math.min(least, bottom(place(chest, head, moves.HD), (head.part :: BasePart).Size))
	end
	for _, side in { "R", "L" } do
		local shoulder: Joint? = joints[side .. "A"]
		if not shoulder or not shoulder.part then
			continue
		end
		local pivot = (chest * shoulder.c0).Position
		local deep = ground
		local elbow: Joint?, wrist: Joint? = joints[side .. "E"], joints[side .. "W"]
		local palm: CFrame? = nil
		if elbow and wrist then
			palm = place(place(place(chest, shoulder, moves[side .. "A"]), elbow, moves[side .. "E"]), wrist, moves[side .. "W"])
		end
		for _ = 1, 4 do
			local cf = place(chest, shoulder, moves[side .. "A"])
			deep = bottom(cf, shoulder.part.Size)
			local tip = (cf * CFrame.new(0, -shoulder.part.Size.Y / 2, 0)).Position
			for _, channel in { side .. "E", side .. "W" } do
				local joint: Joint? = joints[channel]
				if joint and joint.part then
					cf = place(cf, joint, moves[channel])
					deep = math.min(deep, bottom(cf, joint.part.Size))
					tip = cf.Position
				end
			end
			if deep >= ground - 0.01 then
				break
			end
			local from, to = tip - pivot, tip + Vector3.new(0, ground - deep, 0) - pivot
			local axis = from:Cross(to)
			if axis.Magnitude < 1e-3 then
				break
			end
			local turn = CFrame.fromAxisAngle(axis.Unit, math.acos(math.clamp(from.Unit:Dot(to.Unit), -1, 1)))
			local own = chest - chest.Position
			moves[side .. "A"] = own:Inverse() * turn * own * moves[side .. "A"]
			if palm and elbow then -- la mano no gira con el brazo: la hoja sigue apuntando a donde iba
				local fore = place(place(chest, shoulder, moves[side .. "A"]), elbow, moves[side .. "E"])
				moves[side .. "W"] = limit((fore - fore.Position):Inverse() * (palm - palm.Position), WRIST)
			end
		end
		least = math.min(least, deep)
	end
	if least < ground then
		moves.RT = CFrame.new(0, ground - least, 0) * root
	end
end

-- La cabeza busca a `gaze` (desde el centro del personaje) si le queda delante; si no, sigue la pose.
local function look(rig: Rig, moves: Moves, gaze: Vector3)
	local head: Joint?, neck: CFrame? = rig.joints.HD, moves.HD
	if not head or not neck then
		return
	end
	local hips = place(CFrame.new(), rig.joints.RT, moves.RT)
	local waist: Joint? = rig.joints.WS
	local chest = if waist then place(hips, waist, moves.WS) else hips
	local d = chest:PointToObjectSpace(gaze) - head.c0.Position
	if d.Magnitude < 1 then
		return
	end
	local near = math.clamp((-d.Unit.Z - 0.15) / 0.5, 0, 1) -- a la espalda no se gira el cuello
	local back = -d.Unit
	local side = Vector3.yAxis:Cross(back)
	if near > 0 and side.Magnitude > 0.1 then
		moves.HD = neck:Lerp(CFrame.fromMatrix(Vector3.zero, side.Unit, back:Cross(side.Unit), back), 0.6 * near)
	end
end

-- weight mezcla con lo que haya puesto el Animator; legs, lo mismo solo para las piernas.
-- from y fade funden desde las articulaciones de otra animación (rig.moves).
function Poser.apply(rig: Rig, pose: Pose, weight: number?, legs: number?, smear: { [string]: number }?, from: Moves?, fade: number?, feet: Feet?, now: number?, gaze: Vector3?)
	local joints = rig.joints
	local moves: Moves = {}
	local still: CFrame? = nil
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
			local waist: Vector3? = pose.WS
			if not joints.WS and waist then -- R6 no tiene cintura: ese giro lo hace el tronco
				local ws: Vector3 = waist * (0.7 * DEG)
				local bent = CFrame.Angles(ws.X, ws.Y, ws.Z)
				if pose.FR then
					move *= bent
				elseif joint.part then -- gira sobre la cadera y las piernas se quedan donde estaban
					local low = CFrame.new(0, -joint.part.Size.Y / 2, 0)
					move *= low * bent * low:Inverse()
					still = bent:Inverse()
				end
			end
			-- YW gira el cuerpo entero antes de inclinarlo: sirve para correr en cualquier dirección.
			-- El giro es sobre el centro del cuerpo; en R15 la articulación está en la cadera.
			move = CFrame.new((pose.PS or Vector3.zero) - joint.pivot) * CFrame.Angles(0, (pose.YW or Vector3.zero).Y * DEG, 0) * move * CFrame.new(joint.pivot)
		end
		moves[channel] = move
	end
	local back = still
	if back then
		for _, channel in { "RL", "LL" } do
			if moves[channel] then
				moves[channel] = back * moves[channel]
			end
		end
	end
	local blade: Vector3? = pose.AB
	if blade and moves.RA and not joints.RE and blade.Magnitude > 0.05 then
		local arm = moves.RA :: CFrame
		local open: CFrame = bare(arm, blade.Unit)
		moves.RA = arm:Lerp(open, math.min(blade.Magnitude, 1))
	end
	local phased = pose.ST ~= nil
	if phased and now then
		if now < rig.at or now - rig.at > 0.1 then -- vuelve a empezar: nada que recordar
			rig.twist, rig.limbs = {}, {}
		end
		rig.at = now
	end
	if phased and joints.RT then
		guard(rig, moves)
	elseif blade and joints.RT then -- solo las poses esculpidas
		human(rig, moves, now or 0)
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
	if feet and now and joints.RT then
		walk(rig, moves, feet, now, grip > 0.5, pose.PS or Vector3.zero, phased)
		if phased then
			if gaze then
				look(rig, moves, gaze)
			end
			Limits.apply(moves, rig.twist)
		end
		clear(rig, moves, if phased then feet.rise else 0)
		if phased then
			bridle(rig, moves, now, pose.ST.Y)
		end
	elseif now and joints.RT then -- golpes, reacciones y carrera (SK: 0 tranquilo, 1 golpeando)
		if now < rig.at or now - rig.at > 0.1 then
			rig.twist, rig.limbs = {}, {}
		end
		rig.at = now
		Limits.apply(moves, rig.twist, planted) -- con el pie clavado manda el suelo, no el tope de la cadera
		clear(rig, moves, 0)
		bridle(rig, moves, now, (pose.SK or Vector3.zero).Y)
		for channel, move in moves do -- la animación siguiente sale de lo que se ha visto
			if channel ~= "RT" then
				rig.moves[channel] = move
			end
		end
	end
	for channel, joint in joints do
		Joints.write(joint, moves[channel], (weight or 1) * (if LEGS[channel] then legs or 1 else 1))
	end
end

-- Se acabó sin prisa: cada articulación se queda con lo que diga el Animator.
function Poser.yield(rig: Rig)
	Joints.yield(rig.joints)
end

function Poser.release(rig: Rig)
	Joints.release(rig.joints)
end

return Poser
