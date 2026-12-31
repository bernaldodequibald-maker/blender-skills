--!strict
-- Animaciones de los golpes normales, calculadas. No se guardan ángulos de brazos y piernas,
-- sino a dónde van las manos y los pies; Poser dobla codos y rodillas para que lleguen. Así:
--   * los pies están clavados al suelo y solo cambian de sitio dando un paso;
--   * la mano recorre el mismo arco que dibuja el VFX, y el arma corta por donde se ve;
--   * cada golpe parte de la postura en la que esté el cuerpo, sin volver antes a la guardia.
--
-- Canales, además de los de Poser (grados):
--   PS cadera (studs)      GR 1 = pegado al suelo (R6)
--   HR mano derecha, desde el centro del pecho, en ejes de la raíz.  HB filo.
--   HL mano izquierda, desde el centro del pecho y girando con él.   GL x = 1 agarra el mango, a y studs
--   FR, FL suela de cada pie: x, altura sobre el suelo, z.           TR, TL punta: x inclina, y gira

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("CombatVFX")
local Weapons = require(Shared:WaitForChild("Weapons"))
local ShapeMath = require(script.Parent.ShapeMath)

local Moves = {}
local V = Vector3.new
local DEG = math.pi / 180

export type Pose = { [string]: Vector3 }
type Key = { t: number, v: Vector3 }
type Tracks = { [string]: { Key } }
-- at(t): la postura en ese instante. planted: usa manos y pies como objetivos.
export type Clip = { dur: number, planted: boolean, at: (number) -> Pose }

-- turn: cuánto gira el tronco. sink: cuánto se agacha. grip: separación de las manos si usa dos.
local STYLE: { [string]: { turn: number, sink: number, reach: number, grip: number? } } = {
	Espada = { turn = 1, sink = 1, reach = 1 },
	Hacha = { turn = 1.1, sink = 1.25, reach = 0.92, grip = 0.7 },
	Daga = { turn = 0.9, sink = 1.1, reach = 0.9 },
	Lanza = { turn = 1, sink = 1.05, reach = 0.95, grip = 0.9 },
}

-- Pie izquierdo delante, derecho atrás y abierto, rodillas flojas, arma delante del pecho.
local GUARD: Pose = {
	PS = V(0, -0.26, 0), GR = V(1, 0, 0), RT = V(-3, -14, 0), WS = V(-7, -10, 0), HD = V(6, 20, 0),
	HR = V(0.75, -0.6, -0.9), HB = V(-0.2, 0.72, -0.66), HL = V(-0.5, -0.5, -0.95), GL = V(0, 0, 0),
	FL = V(-0.55, 0, -0.65), TL = V(0, 8, 0), FR = V(0.62, 0, 0.7), TR = V(0, -34, 0),
}
-- De pie, relajado: de aquí sale el primer golpe y aquí acaba el último, para que el paso
-- a tu animación de reposo no se note.
local STAND: Pose = {
	PS = V(0, -0.02, 0), GR = V(1, 0, 0), RT = V(0, 0, 0), WS = V(0, 0, 0), HD = V(0, 0, 0),
	HR = V(1.2, -1.45, -0.2), HB = V(0.05, 0.1, -1), HL = V(-1.2, -1.45, -0.15), GL = V(0, 0, 0),
	FL = V(-0.5, 0, 0), TL = V(0, 0, 0), FR = V(0.5, 0, 0), TR = V(0, 0, 0),
}

-- CURVAS -------------------------------------------------------------------------------
-- Pasa por todas las posturas sin pararse en cada una y sin pasarse: velocidad continua,
-- que es lo que distingue un gesto de una serie de poses.

local function slope(before: number, after: number): number
	return if before * after <= 0 then 0 else 2 * before * after / (before + after)
end

local function axis(a: number, b: number, before: number?, after: number?, h: number, s: number): number
	local d = (b - a) / h
	local m0 = if before then slope(before, d) else 0
	local m1 = if after then slope(d, after) else 0
	local s2, s3 = s * s, s * s * s
	return (2 * s3 - 3 * s2 + 1) * a + (s3 - 2 * s2 + s) * h * m0 + (3 * s2 - 2 * s3) * b + (s3 - s2) * h * m1
end

local function curve(keys: { Key }, t: number): Vector3
	local n = #keys
	if t <= keys[1].t then
		return keys[1].v
	elseif t >= keys[n].t then
		return keys[n].v
	end
	local i = 1
	while keys[i + 1].t <= t do
		i += 1
	end
	local a, b = keys[i], keys[i + 1]
	local h = b.t - a.t
	local s = (t - a.t) / h
	local p, q = keys[i - 1], keys[i + 2]
	local before = if p then (a.v - p.v) / (a.t - p.t) else nil
	local after = if q then (q.v - b.v) / (q.t - b.t) else nil
	return V(
		axis(a.v.X, b.v.X, before and before.X, after and after.X, h, s),
		axis(a.v.Y, b.v.Y, before and before.Y, after and after.Y, h, s),
		axis(a.v.Z, b.v.Z, before and before.Z, after and after.Z, h, s)
	)
end

-- Todas las curvas salen de `from`: la postura en la que estaba el cuerpo.
local function begin(from: Pose?): Tracks
	local tracks: Tracks = {}
	for channel, value in STAND do
		tracks[channel] = { { t = 0, v = (from or STAND)[channel] or value } }
	end
	return tracks
end

local function add(tracks: Tracks, t: number, values: Pose)
	for channel, value in values do
		table.insert(tracks[channel], { t = t, v = value })
	end
end

-- Un paso: el pie se levanta, viaja y se planta. Antes y después está quieto.
local function walk(tracks: Tracks, channel: string, from: number, to: number, target: Vector3)
	local keys = tracks[channel]
	local start = keys[#keys].v
	local far = (V(target.X, 0, target.Z) - V(start.X, 0, start.Z)).Magnitude
	if from > keys[#keys].t then
		table.insert(keys, { t = from, v = start })
	end
	if far > 0.06 then
		table.insert(keys, { t = (from + to) / 2, v = start:Lerp(target, 0.5) + V(0, math.min(0.12 + far * 0.35, 0.5), 0) })
	end
	table.insert(keys, { t = to, v = target })
end

local function finish(tracks: Tracks, dur: number): Clip
	return { dur = dur, planted = true, at = function(t: number): Pose
		local pose: Pose = {}
		for channel, keys in tracks do
			pose[channel] = curve(keys, t)
		end
		return pose
	end }
end

-- La mirada no se despega del rival aunque gire el tronco.
local function gaze(rt: Vector3, ws: Vector3): Vector3
	return V(-(rt.X + ws.X) * 0.7, math.clamp(-(rt.Y + ws.Y) * 0.85, -70, 70), -(rt.Z + ws.Z) * 0.6)
end

-- GOLPES -------------------------------------------------------------------------------

function Moves.swing(weaponId: string, index: number, from: Pose?): Clip
	local weapon = Weapons.get(weaponId)
	local step = weapon.steps[index]
	local style = STYLE[weapon.id] or STYLE.Espada
	local thrust = Weapons.Profiles[step.profile].kind == "line"
	local power = if step.finisher then 1.3 else 1
	local frame = CFrame.fromOrientation((step.pitch or 0) * DEG, (step.yaw or 0) * DEG, 0) * CFrame.Angles(0, 0, step.roll * DEG)
	local function dir(u: number): Vector3
		return if thrust then V(0, 0, -1) else frame:VectorToWorldSpace(ShapeMath.path(step.profile, u, 1)).Unit
	end
	local w, a = step.windup, step.active
	local stop = w + a
	local dur = stop + step.recover + 0.3
	local tracks = begin(from)

	-- Cadera, luego pecho, luego brazo: cada uno arranca un poco después que el anterior.
	local open = dir(0)
	local side = if thrust then 1 else math.clamp(open.X * 1.4, -1, 1) -- de qué lado sale el golpe
	local rise = if thrust then 0 else open.Y -- y desde qué altura
	local k = style.turn * power
	local lean = -9 - math.max(rise, 0) * 12 + math.max(-rise, 0) * 10
	local function trunk(rt: Vector3, ws: Vector3, tr: number, tw: number)
		add(tracks, tr, { RT = rt })
		add(tracks, tw, { WS = ws, HD = gaze(rt, ws) })
	end
	trunk(V(rise * 5, -side * 24 * k, -side * 3), V(rise * 9, -side * 30 * k, -side * 5), w * 0.62, w * 0.75)
	trunk(V(lean * 0.4, side * 12 * k, 0), V(lean * 0.8 * power, side * 10 * k, side * 2), w + a * 0.45, w + a * 0.62)
	trunk(V(lean * 0.6, side * 22 * k, side * 3), V(lean * 1.2 * power, side * 28 * k, side * 5), stop + 0.02, stop + 0.045)
	trunk(V(lean * 0.6, side * 23 * k, side * 3), V(lean * 1.25 * power, side * 31 * k, side * 5), step.cancel, step.cancel)
	add(tracks, dur, { RT = STAND.RT, WS = STAND.WS, HD = STAND.HD })

	-- El peso va al pie de atrás al cargar y al de delante al golpear.
	local low = -0.26 - 0.1 * style.sink
	local deep = -0.26 - 0.26 * style.sink * power
	local ahead = -0.36 * power
	if step.slam then -- el hacha remata cayendo de un salto corto
		add(tracks, w * 0.22, { PS = V(0, -0.5, 0.1), GR = V(1, 0, 0) })
		add(tracks, w * 0.85, { PS = V(0, 0.65, -0.1), GR = V(0, 0, 0) })
		add(tracks, stop, { PS = V(0, deep, ahead), GR = V(1, 0, 0) })
	else
		add(tracks, w * 0.62, { PS = V(side * 0.1, low, 0.24 * power) })
		add(tracks, w + a * 0.6, { PS = V(0, deep, ahead) })
	end
	add(tracks, step.cancel, { PS = V(-side * 0.08, deep + 0.04, ahead * 1.1) })
	add(tracks, dur, { PS = STAND.PS, GR = STAND.GR })

	-- Pies: el de delante entra con el golpe; el de atrás empuja y levanta el talón.
	local front = V(-0.55, 0, if step.finisher then -1.35 elseif index % 2 == 1 then -1.1 else -0.9)
	if step.slam then
		for channel, target in { FL = front, FR = V(0.65, 0, 0.6) } :: Pose do
			add(tracks, w * 0.22, { [channel] = tracks[channel][1].v })
			add(tracks, w * 0.85, { [channel] = V(target.X, 0.65, target.Z * 0.7) })
			add(tracks, w + a * 0.6, { [channel] = target })
			add(tracks, step.cancel, { [channel] = target })
		end
	else
		walk(tracks, "FL", w * 0.35, w + a * 0.4, front)
		walk(tracks, "FR", 0, w * 0.75, V(0.62, 0, 0.62)) -- desde parado, abre la base
		add(tracks, w + a * 0.6, { FR = V(0.62, 0.2, 0.62) })
		add(tracks, step.cancel, { FR = V(0.62, 0.2, 0.62) })
	end
	add(tracks, w * 0.6, { TR = V(0, -40, 0) })
	add(tracks, w + a * 0.6, { TR = V(-26, -14, 0), TL = V(0, 4, 0) })
	add(tracks, step.cancel, { TR = V(-26, -14, 0), TL = V(0, 4, 0) })
	walk(tracks, "FR", step.cancel + 0.03, dur - 0.16, STAND.FR)
	walk(tracks, "FL", dur - 0.28, dur - 0.04, STAND.FL)
	add(tracks, dur, { TR = STAND.TR, TL = STAND.TL })

	-- Mano del arma.
	local function hand(t: number, at: Vector3, blade: Vector3)
		local keys = tracks.HB
		local last = keys[#keys]
		local before = last.v.Unit
		if before:Dot(blade.Unit) < 0.3 then -- media vuelta: el arma pasa por arriba, no por dentro del cuerpo
			table.insert(keys, { t = (last.t + t) / 2, v = ((before + blade.Unit) / 2 + V(0, 0.6, -0.35)).Unit })
		end
		add(tracks, t, { HR = at, HB = blade.Unit })
	end
	local grip = style.grip
	if thrust then
		hand(w * 0.72, V(1.1, -0.75, 0.2), V(-0.12, 0.02, -1))
		hand(w, V(1, -0.6, -0.1), V(-0.08, 0.01, -1))
		hand(w + a * 0.6, V(0.3, -0.08, -1.45 * power), V(0, 0.02, -1))
		hand(stop + 0.03, V(0.28, -0.06, -1.5 * power), V(0, 0.03, -1))
		hand(step.cancel, V(0.45, -0.2, -1.2), V(0, 0.1, -1))
		if grip then
			add(tracks, w, { GL = V(1, 1.25, 0) })
			add(tracks, w + a * 0.6, { GL = V(1, 0.3, 0) })
			add(tracks, step.cancel, { GL = V(1, 0.45, 0) })
		end
	else
		local function at(u: number, reach: number): Vector3
			return V(0.35, -0.12, 0) + dir(u) * reach * style.reach
		end
		-- Al cargar la hoja se queda atrás; en el tajo va por detrás de la mano y la alcanza.
		hand(w * 0.72, at(-0.1, 1.1) + V(math.max(side, 0) * 0.3, 0.1, -0.1), dir(-0.12) + V(0, 0.3, 0.55))
		hand(w, at(0.06, 1.3), dir(-0.04) + V(0, 0.08, 0.12))
		hand(w + a * 0.34, at(0.4, 1.45), dir(0.32))
		hand(w + a * 0.67, at(0.72, 1.45), dir(0.7))
		hand(stop, at(0.97, 1.3), dir(1))
		hand(stop + 0.05, at(1.08, 1.15), dir(1.12) + V(0, 0, 0.15))
		hand(step.cancel, at(1.1, 1.08) - V(0, 0.06, 0), dir(1.15) + V(0, 0, 0.2))
		if grip then
			add(tracks, w, { GL = V(1, -grip, 0) })
			add(tracks, step.cancel, { GL = V(1, -grip, 0) })
		end
	end
	hand(dur, STAND.HR, STAND.HB)

	-- La libre apunta al rival y se recoge al golpear: tira del hombro y equilibra.
	add(tracks, w, { HL = V(if side > 0 then -1.05 else -0.45, -0.3, if side > 0 then -0.75 else -0.95) })
	add(tracks, stop, { HL = V(-1.05, -0.55, -0.45) })
	add(tracks, stop + 0.1, { HL = V(-1.2, -0.6, 0.05) })
	add(tracks, step.cancel, { HL = V(-1.15, -0.65, 0) })
	add(tracks, dur, { HL = STAND.HL, GL = STAND.GL })
	return finish(tracks, dur)
end

-- REACCIONES ---------------------------------------------------------------------------

-- Salir despedido no cabe en "pies plantados": aquí mandan los ángulos.
local function thrown(tilt: (number) -> Vector3, side: number, stun: number): Clip
	local tracks: Tracks = {}
	local function key(t: number, pose: Pose)
		for channel, value in pose do
			tracks[channel] = tracks[channel] or {}
			table.insert(tracks[channel], { t = t, v = value })
		end
	end
	local rest: Pose = {
		PS = V(0, 0, 0), GR = V(1, 0, 0), RT = V(-4, 0, 0), WS = V(-8, 0, 0), HD = V(6, 0, 0),
		RA = V(24, 0, 10), RE = V(50, 0, 0), LA = V(28, 0, -10), LE = V(56, 0, 0),
		RL = V(-10, 0, 7), RK = V(-22, 0, 0), RF = V(16, 0, 0), LL = V(24, 0, -7), LK = V(-30, 0, 0), LF = V(6, 0, 0),
	}
	key(0, rest)
	key(0.07, { -- el golpe le dobla; cabeza y brazos llegan tarde
		GR = V(1, 0, 0), RT = tilt(12), WS = tilt(-14) + V(0, 14 * side, 0), HD = tilt(-16), RA = V(62, 0, 14), RE = V(30, 0, 0), LA = V(66, 0, -14), LE = V(30, 0, 0),
		RL = V(28, 0, 8), RK = V(-20, 0, 0), LL = V(34, 0, -8), LK = V(-24, 0, 0),
	})
	key(0.3, { -- en el aire: el tronco se tumba y los miembros cuelgan detrás
		GR = V(0, 0, 0), RT = tilt(56), WS = tilt(-20) + V(0, 10 * side, 0), HD = tilt(-22), RA = V(82, 0, 26), RE = V(22, 0, 0), LA = V(74, 0, -30), LE = V(26, 0, 0),
		RL = V(40, 0, 10), RK = V(-34, 0, 0), LL = V(24, 0, -12), LK = V(-46, 0, 0),
	})
	key(stun * 0.72, { -- cae de espaldas
		GR = V(1, 0, 0), RT = tilt(86), WS = tilt(-6), HD = tilt(-10), RA = V(20, 0, 58), RE = V(18, 0, 0), LA = V(14, 0, -62), LE = V(16, 0, 0),
		RL = V(14, 0, 12), RK = V(-22, 0, 0), LL = V(30, 0, -12), LK = V(-52, 0, 0),
	})
	key(stun, { RT = tilt(88), WS = tilt(0), HD = tilt(-4), LL = V(34, 0, -12), LK = V(-60, 0, 0) })
	key(stun + 0.26, { -- se incorpora apoyándose
		RT = tilt(30), WS = tilt(-34), HD = tilt(-8), RA = V(-24, 0, 26), RE = V(14, 0, 0), LA = V(50, 0, -12), LE = V(40, 0, 0),
		RL = V(58, 0, 12), RK = V(-96, 0, 0), RF = V(10, 0, 0), LL = V(78, 0, -10), LK = V(-92, 0, 0), LF = V(6, 0, 0),
	})
	key(stun + 0.6, rest)
	local clip = finish(tracks, stun + 0.6)
	clip.planted = false
	return clip
end

-- Reacción de la víctima. `away`: hacia dónde la empujan, en sus propios ejes. side: ±1.
function Moves.react(away: Vector3, side: number, heavy: boolean, stun: number?, from: Pose?): Clip
	local a = V(away.X, 0, away.Z)
	a = if a.Magnitude > 0.05 then a.Unit else V(0, 0, 1)
	local function tilt(degrees: number): Vector3
		return V(a.Z * degrees, 0, -a.X * degrees)
	end
	if heavy then
		return thrown(tilt, side, math.max(stun or 1, 0.7))
	end
	local held = math.clamp(stun or 0.5, 0.35, 1) -- encogida mientras dura el aturdimiento
	local dur = held + 0.25
	local tracks = begin(from)
	-- El pecho recibe el golpe, la cabeza lo sigue, y un pie va atrás a sujetar el peso.
	add(tracks, 0.06, { RT = tilt(7) + V(0, 8 * side, 0), WS = tilt(15) + V(0, 18 * side, 0), PS = a * 0.2 + V(0, -0.32, 0), HR = V(1.05, -0.45, -0.75), HL = V(-0.95, -0.35, -0.8) })
	add(tracks, 0.085, { HD = tilt(20) + V(0, 20 * side, 0) })
	add(tracks, 0.2, { RT = tilt(-3) + V(0, 6 * side, 0), WS = tilt(-20) + V(0, 10 * side, 0), PS = a * 0.36 + V(0, -0.5, 0), HR = V(0.6, -0.6, -0.8), HL = V(-0.45, -0.55, -0.8) })
	add(tracks, 0.23, { HD = tilt(-8) + V(0, -8 * side, 0) })
	add(tracks, held * 0.8, { RT = tilt(-3) + V(0, 4 * side, 0), WS = tilt(-17) + V(0, 6 * side, 0), PS = a * 0.33 + V(0, -0.46, 0), HD = tilt(2), HR = V(0.6, -0.55, -0.85), HL = V(-0.45, -0.5, -0.85) })
	local foot, base = if side > 0 then "FR" else "FL", if side > 0 then STAND.FR else STAND.FL
	walk(tracks, foot, 0.03, 0.19, base + a * 0.5)
	walk(tracks, foot, held * 0.8, dur - 0.03, base)
	add(tracks, dur, { RT = STAND.RT, WS = STAND.WS, HD = STAND.HD, PS = STAND.PS, HR = STAND.HR, HL = STAND.HL, HB = STAND.HB, GL = STAND.GL, TR = STAND.TR, TL = STAND.TL })
	local other = if side > 0 then "FL" else "FR"
	walk(tracks, other, 0.1, 0.28, if side > 0 then STAND.FL else STAND.FR)
	return finish(tracks, dur)
end

-- BLOQUEO Y DASH -----------------------------------------------------------------------

-- Arma cruzada delante de la cara, la otra mano detrás, peso bajo y barbilla abajo.
function Moves.guard(from: Pose?): Clip
	local tracks = begin(from)
	add(tracks, 0.1, {
		PS = V(0, -0.45, 0.12), GR = V(1, 0, 0), RT = V(-4, -10, 0), WS = V(-10, -8, 0), HD = V(4, 14, 0),
		HR = V(0.55, 0.05, -1), HB = V(-0.92, 0.38, -0.1), HL = V(-0.4, 0.1, -0.85), GL = V(0, 0, 0), TR = GUARD.TR, TL = GUARD.TL,
	})
	walk(tracks, "FL", 0, 0.14, V(-0.6, 0, -0.7))
	walk(tracks, "FR", 0.02, 0.17, V(0.7, 0, 0.75))
	local clip = finish(tracks, math.huge)
	local still = clip.at
	clip.at = function(t: number): Pose -- respira
		local pose = still(t)
		pose.PS += V(0, math.sin(t * 3.4) * 0.03, 0)
		return pose
	end
	return clip
end

-- El tronco se tumba hacia donde va (`d` en sus propios ejes) y los brazos quedan atrás.
function Moves.dash(d: Vector3): Clip
	local lean: Pose = {
		PS = V(0, -0.3, 0), GR = V(1, 0, 0), RT = V(d.Z * 22, 0, -d.X * 18), WS = V(d.Z * 16, -d.X * 20, -d.X * 8), HD = V(-d.Z * 24, d.X * 16, d.X * 10),
		RA = V(-38, 0, 20), RE = V(34, 0, 0), LA = V(-38, 0, -20), LE = V(34, 0, 0),
		RL = V(50, 0, 8), RK = V(-66, 0, 0), RF = V(8, 0, 0), LL = V(-36, 0, -8), LK = V(-26, 0, 0), LF = V(-20, 0, 0),
	}
	local brake: Pose = { -- frena con el pie de delante
		PS = V(0, -0.3, 0), GR = V(1, 0, 0), RT = V(d.Z * -6, 0, d.X * 6), WS = V(-6, 0, 0), HD = V(4, 0, 0),
		RA = V(26, 0, 14), RE = V(50, 0, 0), LA = V(30, 0, -14), LE = V(56, 0, 0),
		RL = V(-14, 0, 9), RK = V(-26, 0, 0), RF = V(18, 0, 0), LL = V(34, 0, -8), LK = V(-36, 0, 0), LF = V(4, 0, 0),
	}
	local tracks: Tracks = {}
	for channel, value in lean do
		tracks[channel] = { { t = 0, v = value }, { t = 0.18, v = value }, { t = 0.38, v = brake[channel] } }
	end
	local clip = finish(tracks, 0.42)
	clip.planted = false
	return clip
end

return Moves
