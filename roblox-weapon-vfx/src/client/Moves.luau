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
local Strikes = require(script.Parent.Strikes)

local Moves = {}
local V = Vector3.new
local DEG = math.pi / 180

export type Pose = { [string]: Vector3 }
type Key = { t: number, v: Vector3 }
type Tracks = { [string]: { Key } }
-- at(t): la postura en ese instante. planted: usa manos y pies como objetivos.
export type Clip = { dur: number, planted: boolean, at: (number) -> Pose }

-- reach: cuánto estira el brazo en el tajo. grip: separación de las manos si usa dos.
-- Las poses de cada golpe están en Strikes.
local STYLE: { [string]: { reach: number, grip: number? } } = {
	Espada = { reach = 1 },
	Hacha = { reach = 0.9, grip = 0.7 },
	Daga = { reach = 0.95 },
	Lanza = { reach = 0.95, grip = 0.9 },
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
		table.insert(keys, { t = (from + to) / 2, v = start:Lerp(target, 0.5) + V(0, math.min(0.3 + far * 0.35, 0.65), 0) })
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

-- Ritmo, en cuadros a 60 fps. Es a propósito desigual: llega rápido a la carga, se queda ahí
-- apretando, revienta en el tajo, se pasa de largo y vuelve un poco. La cadera tira del pecho,
-- el pecho de la mano y la mano de la hoja: cada uno sale un cuadro después.
local F = 1 / 60
local LATE = { hips = 0, chest = 1 * F, head = 1.6 * F, free = 3 * F }

local function shaped(a: Strikes.Shape, b: Strikes.Shape, k: number): Strikes.Shape
	local out: any = { toe = { a.toe[1] + (b.toe[1] - a.toe[1]) * k, a.toe[2] + (b.toe[2] - a.toe[2]) * k } }
	for _, name in { "hip", "chest", "lean", "bow", "tilt" } do
		local x: number, y: number = (a :: any)[name], (b :: any)[name]
		out[name] = x + (y - x) * k
	end
	for _, name in { "at", "L", "R", "free" } do
		local x: Vector3, y: Vector3 = (a :: any)[name], (b :: any)[name]
		out[name] = x + (y - x) * k
	end
	return out
end

function Moves.swing(weaponId: string, index: number, from: Pose?): Clip
	local weapon = Weapons.get(weaponId)
	local step = weapon.steps[index]
	local style = STYLE[weapon.id] or STYLE.Espada
	local strike = Strikes.get(weapon.id, index)
	local load, hit, follow = strike.load, strike.hit, strike.follow
	local thrust = Weapons.Profiles[step.profile].kind == "line"
	local frame = CFrame.fromOrientation((step.pitch or 0) * DEG, (step.yaw or 0) * DEG, 0) * CFrame.Angles(0, 0, step.roll * DEG)
	local function dir(u: number): Vector3
		return if thrust then V(0, 0, -1) else frame:VectorToWorldSpace(ShapeMath.path(step.profile, u, 1)).Unit
	end
	local w, a = step.windup, step.active
	local stop = w + a
	local dur = stop + step.recover + 0.3
	local tracks = begin(from)

	local function body(t: number, s: Strikes.Shape)
		local rt, ws = V(s.lean, s.hip, s.tilt * 0.5), V(s.bow, s.chest, s.tilt * 0.5)
		add(tracks, t + LATE.hips, { RT = rt, PS = s.at })
		add(tracks, t + LATE.chest, { WS = ws })
		add(tracks, t + LATE.head, { HD = gaze(rt, ws) })
		add(tracks, t + LATE.free, { HL = s.free })
	end
	local ready = w * 0.45 -- ya está cargado; hasta `go` solo aprieta un poco más
	local go = w - 3 * F
	local rest = math.max(step.cancel, stop + 7 * F)
	body(ready, load)
	body(go, shaped(load, hit, -0.07))
	body(w + a * 0.62, hit)
	body(stop + 2 * F, follow)
	body(rest, shaped(follow, hit, 0.22)) -- rebota y se asienta
	add(tracks, dur, { RT = STAND.RT, WS = STAND.WS, HD = STAND.HD, PS = STAND.PS, HL = STAND.HL })

	-- Pies: el que entra pisa justo antes del impacto; el otro empuja y levanta el talón.
	local plant = w + a * 0.4
	for _, side in { "L", "R" } do
		local channel, toes, n = "F" .. side, "T" .. side, if side == "L" then 1 else 2
		local s: Vector3, e: Vector3, f: Vector3 = (load :: any)[side], (hit :: any)[side], (follow :: any)[side]
		local function toe(t: number, shape: Strikes.Shape, sole: Vector3)
			add(tracks, t, { [toes] = V(-sole.Y * (if strike.leap and t < w then 20 else 62), shape.toe[n], 0) }) -- talón arriba, punta en el suelo
		end
		local start = tracks[channel][1].v
		local function near(p: Vector3, q: Vector3, most: number): boolean
			return V(p.X - q.X, 0, p.Z - q.Z).Magnitude < most
		end
		if s.Y == 0 and start.Y < 0.1 and near(s, start, 0.4) then
			s = V(start.X, 0, start.Z) -- ya estaba bien puesto: no se toca
		end
		if s.Y == 0 and near(s, e, 0.45) then
			e = V(s.X, e.Y, s.Z) -- el que empuja solo despega el talón
		end
		if near(e, f, 0.45) then
			f = V(e.X, f.Y, e.Z)
		end
		if s.Y > 0 and near(s, start, 0.3) then
			add(tracks, ready, { [channel] = s })
		else
			walk(tracks, channel, 0, ready, s)
		end
		add(tracks, go, { [channel] = s })
		if not near(s, e, 0.45) then -- la zancada va por el aire
			add(tracks, (go + plant) / 2, { [channel] = V((s.X + e.X) / 2, math.max(s.Y, e.Y) + 0.3, (s.Z + e.Z) / 2) })
		end
		add(tracks, plant, { [channel] = e })
		add(tracks, stop + 1 * F, { [channel] = f })
		add(tracks, rest, { [channel] = f })
		toe(ready, load, s)
		toe(go, load, s)
		toe(plant, hit, e)
		toe(stop + 1 * F, follow, f)
		toe(rest, follow, f)
	end
	add(tracks, ready, { GR = V(if strike.leap then 0 else 1, 0, 0) })
	add(tracks, go, { GR = V(if strike.leap then 0 else 1, 0, 0) })
	add(tracks, plant, { GR = V(1, 0, 0) })
	add(tracks, dur, { GR = STAND.GR })
	walk(tracks, "FR", rest + 0.03, dur - 0.16, STAND.FR)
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
	local wait, back = load.hand :: Vector3, load.blade :: Vector3
	hand(ready + 1 * F, wait, back)
	if thrust then
		local long = if step.finisher then 1.95 else 1.8
		hand(w - 0.5 * F, wait + V(0.03, 0, 0.12), back)
		hand(w + a * 0.5, V(0.25, 0, -long), V(0, 0.02, -1))
		hand(stop, V(0.2, 0.02, -long - 0.12), V(0, 0.03, -1))
		hand(rest, V(0.4, -0.12, -long * 0.8), V(0, 0.08, -1))
		if grip then
			add(tracks, go, { GL = V(1, 1.25, 0) })
			add(tracks, w + a * 0.5, { GL = V(0.2, 0.3, 0) }) -- la izquierda suelta y sale atrás
			add(tracks, stop, { GL = V(0, 0.3, 0) })
			add(tracks, rest, { GL = V(0, 0.3, 0) })
		end
	else
		local function at(u: number, reach: number): Vector3
			return V(0.3, -0.05, 0) + dir(u) * reach * style.reach
		end
		-- La hoja va por detrás de la mano hasta la mitad del tajo; ahí la alcanza y la pasa.
		hand(w - 1 * F, wait:Lerp(at(0, 1.35), 0.25), back:Lerp(dir(-0.05), 0.25))
		hand(w + a * 0.08, at(0.06, 1.5), dir(-0.02) + V(0, 0.04, 0.1))
		hand(w + a * 0.36, at(0.44, 1.8), dir(0.34))
		hand(w + a * 0.67, at(0.78, 1.7), dir(0.74))
		hand(stop, at(1, 1.45), dir(1.03))
		hand(stop + 2 * F, at(1.14, 1.2), dir(1.24) + V(0, 0, 0.35))
		hand(rest + 1 * F, at(1.08, 1.15) - V(0, 0.08, 0), dir(1.16) + V(0, 0, 0.25))
		if grip then
			add(tracks, go, { GL = V(1, -grip, 0) })
			add(tracks, rest, { GL = V(1, -grip, 0) })
		end
	end
	hand(dur, STAND.HR, STAND.HB)
	add(tracks, dur, { GL = STAND.GL })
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
		RT = tilt(30), WS = tilt(-34), HD = tilt(-8), RA = V(-6, 0, 30), RE = V(4, 0, 0), LA = V(50, 0, -12), LE = V(40, 0, 0),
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
	add(tracks, 0.075, { RT = tilt(12) + V(0, 20 * side, 5 * side), WS = tilt(22) + V(0, 32 * side, 8 * side), PS = a * 0.4 + V(0, -0.3, 0), HR = V(1.35, -0.2, -0.95), HL = V(-1.3, -0.1, -1) })
	add(tracks, 0.105, { HD = tilt(30) + V(0, 38 * side, 10 * side) })
	add(tracks, 0.2, { RT = tilt(-8) + V(0, 12 * side, 0), WS = tilt(-26) + V(0, 14 * side, 0), PS = a * 0.65 + V(0, -0.65, 0), HR = V(0.6, -0.6, -0.8), HL = V(-0.45, -0.55, -0.8) })
	add(tracks, 0.23, { HD = tilt(-16) + V(0, -10 * side, 0) })
	add(tracks, held * 0.8, { RT = tilt(-6) + V(0, 8 * side, 0), WS = tilt(-19) + V(0, 8 * side, 0), PS = a * 0.55 + V(0, -0.52, 0), HD = tilt(2), HR = V(0.6, -0.55, -0.85), HL = V(-0.45, -0.5, -0.85) })
	local foot, base = if side > 0 then "FR" else "FL", if side > 0 then STAND.FR else STAND.FL
	walk(tracks, foot, 0.03, 0.17, base + a * 1.15)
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
