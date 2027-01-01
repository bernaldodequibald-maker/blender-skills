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
--   FP sitio del arma suelta, desde el centro del cuerpo.            FK x = 1 va suelta en la cadena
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
-- marks: momentos con nombre (ver MotionController.heard). strike: cuándo puede dar el latigazo el brazo.
-- whole: manda también en las piernas aunque el cuerpo se desplace.
export type Mark = { at: number, name: string }
export type Clip = { dur: number, planted: boolean, whole: boolean?, marks: { Mark }, strike: { number }?, at: (number) -> Pose }

-- reach: cuánto estira el brazo en el tajo. grip: separación de las manos si usa dos. fists: pega con las dos.
-- Las poses de cada golpe están en Strikes.
local STYLE: { [string]: { reach: number, grip: number?, fists: boolean? } } = {
	Espada = { reach = 1 },
	Hacha = { reach = 0.9, grip = 0.7 },
	Daga = { reach = 0.95 },
	Lanza = { reach = 0.95, grip = 0.9 },
	Guantes = { reach = 1, fists = true },
	["Guadaña"] = { reach = 0.95, grip = 0.9 },
	Bate = { reach = 0.95, grip = 0.42 },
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
	HR = V(1.2, -1.45, -0.2), HB = V(0.05, 0.1, -1), HL = V(-1.2, -1.45, -0.15), GL = V(0, 0, 0), FP = V(1.2, -0.9, -0.2), FK = V(0, 0, 0),
	FL = V(-0.5, 0, 0), TL = V(0, 0, 0), FR = V(0.5, 0, 0), TR = V(0, 0, 0),
}

-- Giro del pecho de una postura: pasa de los ejes del pecho a los de la raíz.
local function trunk(rt: Vector3, ws: Vector3): CFrame
	return CFrame.Angles(rt.X * DEG, rt.Y * DEG, rt.Z * DEG) * CFrame.Angles(ws.X * DEG, ws.Y * DEG, ws.Z * DEG)
end

-- Sin arma que apuntar: la muñeca va recta con el antebrazo.
local function unarmed(clip: Clip): Clip
	local at = clip.at
	clip.at = function(t: number): Pose
		local pose = at(t);
		(pose :: any).HB = nil
		return pose
	end
	return clip
end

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

local marks: { Mark } = {} -- las del clip que se está montando
local function note(at: number, name: string)
	table.insert(marks, { at = at, name = name })
end

-- Todas las curvas salen de `from`: la postura en la que estaba el cuerpo.
local function begin(from: Pose?): Tracks
	marks = {}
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
		note(from, if channel == "FR" then "FootUp_R" else "FootUp_L")
		note(to, if channel == "FR" then "FootDown_R" else "FootDown_L")
		table.insert(keys, { t = (from + to) / 2, v = start:Lerp(target, 0.5) + V(0, math.min(0.3 + far * 0.35, 0.65), 0) })
	end
	table.insert(keys, { t = to, v = target })
end

local function finish(tracks: Tracks, dur: number): Clip
	table.sort(marks, function(a: Mark, b: Mark)
		return a.at < b.at
	end)
	return { dur = dur, planted = true, marks = marks, at = function(t: number): Pose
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
	-- Con los guantes las dos manos se escriben en ejes de la raíz: la que pega sigue su arco y la otra cubre.
	local fists, lefty = style.fists == true, strike.left == true
	if fists then
		local start = tracks.HL[1]
		start.v = trunk(tracks.RT[1].v, tracks.WS[1].v):VectorToWorldSpace(start.v)
	end

	local function body(t: number, s: Strikes.Shape)
		local rt, ws = V(s.lean, s.hip, s.tilt * 0.5), V(s.bow, s.chest, s.tilt * 0.5)
		add(tracks, t + LATE.hips, { RT = rt, PS = s.at })
		add(tracks, t + LATE.chest, { WS = ws })
		add(tracks, t + LATE.head, { HD = gaze(rt, ws) })
		if fists then
			add(tracks, t + LATE.free, { [if lefty then "HR" else "HL"] = trunk(rt, ws):VectorToWorldSpace(s.free) })
		else
			add(tracks, t + LATE.free, { HL = s.free })
		end
	end
	local go = w - 2.6 * F -- suelta; antes, `hold` de pausa en la que solo aprieta un poco más
	local ready = math.max(go - step.hold, w * 0.48)
	note(0, "WindupStart")
	note(ready, "Hold")
	note(w, "Smear")
	note(w + a * 0.4, "Impact")
	note(stop, "ImpactEnd")
	local rest = math.max(step.cancel, stop + 7 * F)
	body(ready, load)
	body(go, shaped(load, hit, -0.04))
	body(w + a * 0.74, hit)
	local peak = stop + (if strike.land then 5 elseif step.pull then 4 else 1) * F -- con `land`, el corte lo despega del suelo
	body(peak + 1 * F, follow)
	local pull = rest + 2 * F -- clavada: aguanta encima del mango, se hunde para hacer fuerza y tira
	if strike.stuck then
		body(pull - 11 * F, shaped(follow, hit, 0.04))
		body(pull - 3 * F, follow)
		local up = table.clone(follow)
		if thrust then -- desclava echándose atrás entero
			up.lean, up.bow, up.hip, up.chest, up.tilt, up.at, up.free = 6, 4, -26, -24, -4, follow.at + V(0.25, 0.3, 1.35), V(-0.2, -0.2, -1.2)
		else
		up.lean, up.bow, up.hip, up.chest, up.tilt, up.at, up.free = 12, 10, -14, -16, -6, follow.at + V(0.1, 0.75, 0.75), V(-0.3, 0.1, -1)
		end
		body(pull + 6 * F, up)
		note(pull, if thrust then "Draw" else "Pull")
	elseif strike.wrap then
		body(rest, follow)
		body(rest + 12 * F, shaped(follow, hit, 0.12))
	elseif strike.land then
		body(rest, strike.land) -- cae
		note(rest, "FootDown_L")
	else
		body(rest, shaped(follow, hit, 0.22)) -- rebota y se asienta
	end
	add(tracks, dur, { RT = STAND.RT, WS = STAND.WS, HD = STAND.HD, PS = STAND.PS, [if lefty then "HR" else "HL"] = STAND[if lefty then "HR" else "HL"] })

	-- Pies: el que entra pisa justo antes del impacto; el otro empuja y levanta el talón.
	local plant = w + a * 0.4
	local leave = math.max(w - 3.6 * F, ready) -- el pie sale antes que la cadera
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
		if leave > ready + 1e-3 then
			add(tracks, leave, { [channel] = s })
		end
		if not near(s, e, 0.45) or (s.Y > 0.1 and e.Y == 0) then
			note(plant, "FootDown_" .. side)
		end
		if not near(s, e, 0.45) then -- la zancada va por el aire
			add(tracks, (leave + plant) / 2, { [channel] = V((s.X + e.X) / 2, math.max(s.Y, e.Y) + 0.3, (s.Z + e.Z) / 2) })
		end
		add(tracks, plant, { [channel] = e })
		local g = if strike.land then V(f.X, 0, f.Z) else f
		add(tracks, peak, { [channel] = f })
		add(tracks, rest, { [channel] = g })
		toe(ready, load, s)
		toe(go, load, s)
		toe(plant, hit, e)
		if strike.land then -- en el aire las puntas cuelgan un poco
			add(tracks, peak, { [toes] = V(-24, follow.toe[n], 0) })
			toe(rest, strike.land, g)
		else
			toe(peak, follow, f)
			toe(rest, follow, f)
		end
	end
	add(tracks, ready, { GR = V(if strike.leap then 0 else 1, 0, 0) })
	add(tracks, go, { GR = V(if strike.leap then 0 else 1, 0, 0) })
	add(tracks, plant, { GR = V(1, 0, 0) })
	if strike.land then
		add(tracks, stop, { GR = V(0, 0, 0) })
		add(tracks, rest - 3 * F, { GR = V(0, 0, 0) })
		add(tracks, rest, { GR = V(1, 0, 0) })
	end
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
	if fists then
		local channel, out = if lefty then "HL" else "HR", if lefty then -1 else 1
		local keys = tracks[channel]
		local function fist(t: number, at: Vector3)
			table.insert(keys, { t = t, v = at })
		end
		local chin = V(0.5 * out, 0.1, -0.85)
		if wait.Z > 0.6 then -- para armarlo muy atrás abre el codo por fuera, no por encima del hombro
			fist((ready + 1 * F) * 0.55, V(1.55 * out, -0.15, -0.15))
		end
		fist(ready + 1 * F, wait)
		if thrust then
			local far = V(-0.05 * out, 0.12, if step.finisher then -2.1 else -1.95)
			fist(w - 0.5 * F, wait + V(0.04 * out, 0, 0.12))
			if wait.Z > 0.6 then
				fist(w + a * 0.1, V(1.45 * out, 0.15, -0.45)) -- y por fuera lo trae
			end
			fist(w + a * 0.5, far)
			fist(stop + (if step.finisher then 5 else 0) * F, far + V(-0.05 * out, -0.03, 0.03))
			fist(rest + (if step.finisher then 4 else 0) * F, chin) -- vuelve por donde vino
		else
			local function at(u: number, reach: number): Vector3
				return V(0.25 * out, 0, 0) + dir(u) * reach
			end
			fist(w - 1 * F, wait:Lerp(at(0, 1.2), 0.3))
			fist(w + a * 0.1, at(0.1, 1.35))
			fist(w + a * 0.38, at(0.46, 1.75))
			fist(w + a * 0.7, at(0.8, 1.6))
			fist(stop + 1 * F, at(1.05, 1.3))
			fist(rest + 2 * F, chin)
		end
		fist(dur, STAND[channel])
		local clip = finish(tracks, dur)
		clip.strike = { go, stop + 2 * F }
		local blend = clip.at
		clip.at = function(t: number): Pose
			local pose = blend(t)
			pose.HL = trunk(pose.RT, pose.WS):VectorToObjectSpace(pose.HL)
			return pose
		end
		return unarmed(clip)
	end
	hand(ready + 1 * F, wait, back)
	if step.pull then
		-- Sale de la mano, la cadena se tensa en lo más lejos, engancha y vuelve con el cuerpo tirando de ella.
		local away = V(0, 0.02, -1)
		hand(w - 0.5 * F, wait:Lerp(V(0.6, 0.5, -0.9), 0.35), back:Lerp(V(0, 0.9, -0.2), 0.5))
		hand(w + a * 0.4, V(0.35, 0.15, -1.75), away)
		hand(stop + 1 * F, V(0.3, 0, -1.6), away)
		hand(rest - 1 * F, V(0.75, -0.5, -0.55), V(0.05, 0.12, -1))
		hand(rest + 3 * F, V(0.95, -0.4, -0.3), V(0.1, 0.3, -1))
		add(tracks, go, { FK = V(0, 0, 0), FP = V(1, 1.3, 0.2), GL = V(0, 0, 0) })
		add(tracks, w, { FK = V(0.85, 0, 0), FP = V(0.5, 0.9, -2.8) })
		add(tracks, w + a * 0.4, { FK = V(1, 0, 0), FP = V(0.15, 0.3, -7) })
		add(tracks, stop, { FK = V(1, 0, 0), FP = V(0.1, 0.25, -9) })
		add(tracks, stop + 1.5 * F, { FK = V(1, 0, 0), FP = V(0.1, 0.25, -9) })
		add(tracks, rest - 1 * F, { FK = V(0.9, 0, 0), FP = V(0.6, 0.1, -2.4) })
		add(tracks, rest + 1 * F, { FK = V(0, 0, 0), FP = STAND.FP })
		note(stop + 1.5 * F, "Tug")
	elseif strike.whirl then
		-- La voltea por detrás con la cadena, le pasa por encima y cae: la hoja clavada y el asta en el aire.
		local low, flat = V(0.2, 0, -5.6), V(0, -0.05, -1)
		hand(w - 1 * F, wait + V(0, 0.1, 0.1), back)
		hand(w + a * 0.36, V(0.25, 0.9, -1.2), dir(0.42))
		hand(w + a * 0.72, V(0.25, -0.45, -1.55), flat)
		hand(stop, V(0.25, -0.5, -1.5), flat)
		hand(pull - 3 * F, V(0.25, -0.5, -1.5), flat)
		hand(pull + 3 * F, V(0.7, -0.35, -0.7), V(0, 0.35, -1)) -- tirón
		hand(pull + 9 * F, V(0.9, -0.3, -0.5), V(0.1, 0.5, -0.9))
		add(tracks, 2 * F, { FK = V(0.4, 0, 0), FP = V(1.9, 0.6, -0.7), GL = V(0, 0, 0) })
		add(tracks, ready, { FK = V(1, 0, 0), FP = V(2.2, 2, 1.2) })
		add(tracks, go, { FK = V(1, 0, 0), FP = V(1.2, 2.9, 2) })
		add(tracks, w, { FK = V(1, 0, 0), FP = V(0.5, 4, 0.4) })
		add(tracks, w + a * 0.36, { FK = V(1, 0, 0), FP = V(0.3, 3.2, -3.8) })
		add(tracks, w + a * 0.72, { FK = V(1, 0, 0), FP = low + V(0, 0.2, 0) })
		add(tracks, stop, { FK = V(1, 0, 0), FP = low })
		add(tracks, pull, { FK = V(1, 0, 0), FP = low })
		add(tracks, pull + 4 * F, { FK = V(0.95, 0, 0), FP = V(0.5, 0.9, -2.6) })
		add(tracks, pull + 9 * F, { FK = V(0, 0, 0), FP = STAND.FP })
	elseif thrust then
		-- Como un taco: la izquierda guía el asta delante y la derecha la empuja a través.
		local up = math.sin((step.pitch or 0) * DEG)
		local long, point = if step.finisher then 2 else 1.75, V(0, 0.02 + up, -1)
		local out = V(0.3, up * 1.2, -long)
		hand(w - 0.5 * F, wait + V(0.03, 0, 0.15), back) -- un último apretón hacia atrás
		hand(w + a * 0.5, out, point)
		hand(stop, out + V(-0.04, 0.02, -0.1), point)
		if strike.stuck then
			hand(pull - 3 * F, out + V(-0.04, 0.02, -0.06), point)
			hand(pull + 4 * F, V(1.15, -0.5, 0.35), V(0.04, 0.1, -1)) -- la saca de un tirón
		else
			hand(stop + 2 * F, out, point)
			hand(rest + 1 * F, V(1, -0.45, 0.05), V(-0.06, 0.08, -1)) -- y vuelve a la cadera, lista para otra
		end
		if grip then
			local free = step.finisher == true -- en el remate suelta la guía para llegar más lejos
			add(tracks, go, { GL = V(1, 1.5, 0) })
			add(tracks, w + a * 0.5, { GL = V(if free then 0 else 1, 0.6, 0) })
			add(tracks, stop + 2 * F, { GL = V(if free then 0 else 1, 0.6, 0) })
			add(tracks, if strike.stuck then pull + 4 * F else rest + 1 * F, { GL = V(1, 1.3, 0) })
		end
	else
		local function at(u: number, reach: number): Vector3
			return V(0.3, -0.05, 0) + dir(u) * reach * style.reach
		end
		-- La hoja va por detrás de la mano hasta la mitad del tajo; ahí la alcanza y la pasa.
		hand(w - 1 * F, wait:Lerp(at(0, 1.35), 0.25), back:Lerp(dir(-0.05), 0.25))
		hand(w + a * 0.08, at(0.06, 1.5), dir(-0.02) + V(0, 0.04, 0.1))
		hand(w + a * 0.36, at(0.44, 1.8), dir(0.34))
		if strike.stuck then
			-- El mango queda tumbado y media cabeza dentro del suelo.
			local low, flat = V(0.25, -0.85, -1.35), V(0, -0.02, -1)
			hand(w + a * 0.72, low + V(0, 0.12, 0), flat)
			hand(stop, low, flat)
			hand(pull - 3 * F, low, flat)
			hand(pull + 1 * F, low + V(0.05, 0.15, 0.25), V(0.02, 0.08, -1)) -- cede
			hand(pull + 6 * F, V(0.75, -0.15, -0.95), V(0.1, 0.75, -0.65)) -- y sale de golpe hacia arriba
			add(tracks, go, { GL = V(1, -(grip or 0.7), 0) })
			add(tracks, pull + 6 * F, { GL = V(1, -(grip or 0.7), 0) })
			hand(dur, STAND.HR, STAND.HB)
			add(tracks, dur, { GL = STAND.GL })
			local clip = finish(tracks, dur)
			clip.strike = { go, stop }
			return clip
		end
		hand(w + a * 0.67, at(0.78, 1.7), dir(0.74))
		hand(stop, at(1, 1.45), dir(1.03))
		hand(stop + 2 * F, at(1.14, 1.2), dir(1.24) + V(0, 0, 0.35))
		if strike.wrap then -- el bate da toda la vuelta y se queda a la espalda mientras mira cómo se va
			hand(stop + 5 * F, V(-0.95, 0.3, -0.45), V(-0.75, 0.35, 0.6))
			hand(rest + 12 * F, V(-0.9, 0.35, -0.4), V(-0.6, 0.35, 0.75))
			add(tracks, rest + 12 * F, { GL = V(1, -(grip or 0), 0) })
		elseif strike.land then
			hand(rest + 1 * F, V(1.55, -0.15, 0.35), V(0.75, 0.15, 0.65)) -- la hoja atrás, lista
		else
			hand(rest + 1 * F, at(1.08, 1.15) - V(0, 0.08, 0), dir(1.16) + V(0, 0, 0.25))
		end
		if grip then
			add(tracks, go, { GL = V(1, -grip, 0) })
			add(tracks, if strike.wrap then stop + 3 * F else rest, { GL = V(1, -grip, 0) })
		end
	end
	hand(dur, STAND.HR, STAND.HB)
	add(tracks, dur, { GL = STAND.GL })
	local clip = finish(tracks, dur)
	clip.strike = { go, stop + 2 * F }
	return clip
end

-- REACCIONES ---------------------------------------------------------------------------

-- Salir despedido no cabe en "pies plantados": aquí mandan los ángulos.
local function thrown(tilt: (number) -> Vector3, side: number, stun: number): Clip
	marks = {}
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
	key(0.06, { -- el golpe le dobla en dos; cabeza y brazos llegan tarde
		GR = V(1, 0, 0), RT = tilt(14) + V(0, 10 * side, 0), WS = tilt(-22) + V(0, 20 * side, 0), HD = tilt(-22), RA = V(70, 0, 16), RE = V(26, 0, 0), LA = V(74, 0, -16), LE = V(26, 0, 0),
		RL = V(34, 0, 8), RK = V(-24, 0, 0), LL = V(40, 0, -8), LK = V(-28, 0, 0),
	})
	key(0.24, { -- sale: la cadera tira de él y los miembros cuelgan detrás
		GR = V(0, 0, 0), RT = tilt(48) + V(0, 26 * side, 0), WS = tilt(-30) + V(0, 12 * side, 0), HD = tilt(-34), RA = V(96, 0, 22), RE = V(16, 0, 0), LA = V(84, 0, -26), LE = V(20, 0, 0),
		RL = V(58, 0, 10), RK = V(-20, 0, 0), LL = V(40, 0, -12), LK = V(-34, 0, 0),
	})
	key(0.42, { -- arriba se estira del todo
		GR = V(0, 0, 0), RT = tilt(72) + V(0, 20 * side, 0), WS = tilt(16), HD = tilt(26), RA = V(128, 0, 40), RE = V(24, 0, 0), LA = V(110, 0, -44), LE = V(30, 0, 0),
		RL = V(8, 0, 12), RK = V(-46, 0, 0), LL = V(30, 0, -14), LK = V(-62, 0, 0),
	})
	local land = math.max(stun * 0.62, 0.52)
	key(land, { -- cae de espaldas
		GR = V(1, 0, 0), RT = tilt(88) + V(0, 8 * side, 0), WS = tilt(-8), HD = tilt(-16), RA = V(34, 0, 62), RE = V(18, 0, 0), LA = V(26, 0, -66), LE = V(16, 0, 0),
		RL = V(20, 0, 14), RK = V(-26, 0, 0), LL = V(36, 0, -14), LK = V(-56, 0, 0),
	})
	note(land, "Land")
	key(land + 0.1, { -- rebota: piernas y brazos saltan un poco después que la espalda
		PS = V(0, 0.45, 0), GR = V(0.5, 0, 0), RT = tilt(80), WS = tilt(-20), HD = tilt(-26), RA = V(52, 0, 44), LA = V(44, 0, -48), RL = V(46, 0, 12), RK = V(-44, 0, 0), LL = V(56, 0, -12), LK = V(-70, 0, 0),
	})
	key(land + 0.2, { PS = V(0, 0, 0), GR = V(1, 0, 0), RT = tilt(88), WS = tilt(-2), HD = tilt(-6), RA = V(16, 0, 60), LA = V(12, 0, -62), RL = V(12, 0, 12), RK = V(-20, 0, 0), LL = V(34, 0, -12), LK = V(-60, 0, 0) })
	key(math.max(stun - 0.04, land + 0.24), { RT = tilt(88), WS = tilt(-4), HD = tilt(-14), RA = V(12, 0, 56), LA = V(10, 0, -58), RL = V(20, 0, 12), RK = V(-40, 0, 0), LL = V(40, 0, -12), LK = V(-70, 0, 0) })
	key(stun + 0.14, { -- se dobla y mete una pierna debajo, con una mano en el suelo
		RT = tilt(46) + V(0, 14 * side, 0), WS = tilt(-44), HD = tilt(-10), RA = V(-26, 0, 34), RE = V(6, 0, 0), LA = V(40, 0, -20), LE = V(30, 0, 0),
		RL = V(70, 0, 14), RK = V(-112, 0, 0), RF = V(10, 0, 0), LL = V(76, 0, -12), LK = V(-70, 0, 0), LF = V(4, 0, 0),
	})
	key(stun + 0.32, { -- rodilla al suelo y peso delante
		RT = tilt(-14) + V(0, 6 * side, 0), WS = tilt(-28), HD = tilt(14), RA = V(20, 0, 16), RE = V(30, 0, 0), LA = V(58, 0, -10), LE = V(64, 0, 0),
		RL = V(-8, 0, 10), RK = V(-98, 0, 0), RF = V(-30, 0, 0), LL = V(88, 0, -8), LK = V(-92, 0, 0), LF = V(6, 0, 0),
	})
	key(stun + 0.56, rest)
	local clip = finish(tracks, stun + 0.56)
	clip.planted, clip.whole = false, true
	return clip
end

-- Reacción de la víctima. away: hacia dónde la empujan, en sus propios ejes. side: hacia dónde la gira
-- el filo (+1 a su izquierda). rise: si el corte sube (+) o baja (-). size: 1 ligero, 2 medio.
function Moves.react(away: Vector3, side: number, heavy: boolean, stun: number?, from: Pose?, rise: number?, size: number?): Clip
	local a = V(away.X, 0, away.Z)
	a = if a.Magnitude > 0.05 then a.Unit else V(0, 0, 1)
	local function tilt(degrees: number): Vector3
		return V(a.Z * degrees, 0, -a.X * degrees)
	end
	if heavy then
		return thrown(tilt, side, math.max(stun or 1, 0.7))
	end
	local up = math.clamp(rise or 0, -0.75, 0.75)
	local k = if (size or 1) >= 2 then 1.15 else 1
	local lift, press = math.max(up, 0), math.max(-up, 0)
	local held = math.clamp(stun or 0.5, 0.35, 1) -- encogida mientras dura el aturdimiento
	local dur = held + 0.25
	local tracks = begin(from)
	local across = V(-side * 0.14, 0, 0)
	-- El pecho recibe el golpe, la cabeza lo sigue, y un pie va atrás a sujetar el peso.
	-- Si el corte sube, le abre el pecho y la barbilla; si baja, lo hunde.
	add(tracks, 0.075, {
		RT = tilt(12 * k - 10 * press) + V(0, 18 * side, 5 * side), WS = tilt(20 + 10 * lift - 26 * press) + V(0, 30 * side, 8 * side),
		PS = (a * 0.4 + across) * k + V(0, -0.3 + 0.22 * lift - 0.2 * press, 0), HR = V(1.35, -0.2 + 0.5 * lift, -0.95), HL = V(-1.3, -0.1 + 0.6 * lift, -1),
	})
	add(tracks, 0.105, { HD = tilt(28 + 14 * lift - 34 * press) + V(0, 34 * side, 10 * side) })
	add(tracks, 0.22, {
		RT = tilt(-8 + 10 * lift) + V(0, 12 * side, 0), WS = tilt((-26 + 22 * lift) * k) + V(0, 14 * side, 0), PS = (a * 0.65 + across) * k + V(0, -0.65 + 0.2 * lift, 0),
		HR = V(0.6 + 0.5 * lift, -0.6, -0.8), HL = V(-0.45 - 0.5 * lift, -0.55, -0.8),
	})
	add(tracks, 0.25, { HD = tilt(-16 + 20 * lift) + V(0, -10 * side, 0) })
	add(tracks, held * 0.8, { RT = tilt(-6) + V(0, 8 * side, 0), WS = tilt(-19) + V(0, 8 * side, 0), PS = a * 0.55 * k + V(0, -0.52, 0), HD = tilt(2), HR = V(0.6, -0.55, -0.85), HL = V(-0.45, -0.5, -0.85) })
	-- Retrocede el pie del lado que se va hacia atrás; en un golpe medio, también el otro.
	local foot, other = if side > 0 then "FL" else "FR", if side > 0 then "FR" else "FL"
	local base, beside: Vector3 = (STAND :: any)[foot], (STAND :: any)[other]
	walk(tracks, foot, 0.03, 0.18, base + a * 1.15 * k)
	walk(tracks, foot, held * 0.8, dur - 0.03, base)
	walk(tracks, other, 0.16, 0.34, beside + (if k > 1 then a * 0.45 else Vector3.zero))
	if k > 1 then
		walk(tracks, other, held * 0.8 - 0.12, held * 0.8 + 0.04, beside)
	end
	add(tracks, dur, { RT = STAND.RT, WS = STAND.WS, HD = STAND.HD, PS = STAND.PS, HR = STAND.HR, HL = STAND.HL, HB = STAND.HB, GL = STAND.GL, TR = STAND.TR, TL = STAND.TL })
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

-- El tronco se tumba hacia donde va (`d` en sus propios ejes) y los brazos quedan atrás: 3 cuadros
-- para encogerse, 12 de vuelo y 8 de frenada.
function Moves.dash(d: Vector3): Clip
	marks = {}
	note(0, "FootUp_R")
	note(15 * F, "Brake")
	local function posed(lean: number, bow: number, more: Pose): Pose
		local pose: Pose = { GR = V(1, 0, 0), RT = V(d.Z * lean, 0, -d.X * lean * 0.8), WS = V(d.Z * bow, -d.X * 20, -d.X * bow * 0.5), HD = V(-d.Z * (lean + bow) * 0.65, d.X * 16, d.X * 10) }
		for channel, value in more do
			pose[channel] = value
		end
		return pose
	end
	local coil = posed(14, 22, {
		PS = V(0, -0.75, 0), RA = V(20, 0, 16), RE = V(70, 0, 0), LA = V(40, 0, -12), LE = V(70, 0, 0),
		RL = V(40, 0, 8), RK = V(-84, 0, 0), RF = V(24, 0, 0), LL = V(56, 0, -8), LK = V(-80, 0, 0), LF = V(16, 0, 0),
	})
	local fly = posed(26, 14, {
		PS = V(0, -0.35, 0), RA = V(-44, 0, 22), RE = V(24, 0, 0), LA = V(-50, 0, -22), LE = V(24, 0, 0),
		RL = V(64, 0, 8), RK = V(-82, 0, 0), RF = V(8, 0, 0), LL = V(-38, 0, -8), LK = V(-18, 0, 0), LF = V(-28, 0, 0),
	})
	local brake = posed(-10, -2, { -- frena con el pie de delante
		PS = V(0, -0.45, 0), RA = V(34, 0, 20), RE = V(46, 0, 0), LA = V(38, 0, -22), LE = V(50, 0, 0),
		RL = V(-10, 0, 10), RK = V(-44, 0, 0), RF = V(26, 0, 0), LL = V(48, 0, -8), LK = V(-34, 0, 0), LF = V(6, 0, 0),
	})
	local still = posed(-2, 3, {
		PS = V(0, -0.1, 0), RA = V(14, 0, 10), RE = V(30, 0, 0), LA = V(18, 0, -10), LE = V(34, 0, 0),
		RL = V(-4, 0, 6), RK = V(-14, 0, 0), RF = V(10, 0, 0), LL = V(16, 0, -6), LK = V(-20, 0, 0), LF = V(4, 0, 0),
	})
	local tracks: Tracks = {}
	for channel, value in coil do
		tracks[channel] = { { t = 0, v = value }, { t = 3 * F, v = value:Lerp(fly[channel], 0.35) }, { t = 6 * F, v = fly[channel] }, { t = 14 * F, v = fly[channel] * 0.96 }, { t = 19 * F, v = brake[channel] }, { t = 25 * F, v = still[channel] } }
	end
	local clip = finish(tracks, 25 * F)
	clip.planted, clip.whole = false, true
	return clip
end

-- CARRERA (la lleva client/Gait) -----------------------------------------------------------

-- Cuánto avanza en una vuelta (dos pasos) y qué parte de la vuelta está apoyado cada pie.
-- rigid: R6. Sin rodillas no hay fase de vuelo: pasos más cortos y siempre un pie en el suelo.
function Moves.stride(speed: number, rigid: boolean?): (number, number)
	local v = math.clamp(speed, 2, 40)
	if rigid then
		return math.min(v * 0.34 * (16 / v) ^ 0.5, 5.6), 0.5
	end
	return math.min(v * 0.4 * (16 / v) ^ 0.42, 8), math.clamp(0.36 + (16 - v) * 0.022, 0.28, 0.6)
end

-- phase 0..1 (en 0 pisa el derecho). d: hacia dónde va, en sus ejes. age: segundos desde que arrancó.
-- El pie apoyado retrocede justo lo que avanza el cuerpo: en el mundo no se mueve.
function Moves.run(phase: number, speed: number, d: Vector3, age: number, armed: boolean, rigid: boolean?, build: string?): Pose
	local mass, light = if build == "heavy" then 1 else 0, if build == "light" then 1 else 0
	local stride, duty = Moves.stride(speed, rigid)
	local fast = math.clamp((speed - 4) / 12, 0, 1)
	local crouch = math.max(1 - math.abs(age / F - 3) / 5, 0) -- se agacha 4 cuadros y empuja
	local push = math.clamp(1 - math.abs(age / F - 8) / 9, 0, 1)
	local grow = math.clamp(age / (6 * F), 0, 1)
	local lean = (3 + (7 + 2 * mass + 2 * light) * fast) * grow + (6 + 4 * mass) * push
	-- De lado giran las caderas hacia donde va y el pecho sigue al frente; de espaldas, al revés.
	local toward = if d.Z < 0.2 then d else -d
	local yaw = math.clamp(math.deg(math.atan2(-toward.X, -toward.Z)), -60, 60)
	local perp = V(-d.Z, 0, d.X)
	if perp.X < 0 then
		perp = -perp
	end
	local wave = math.cos(2 * math.pi * phase) -- 1: pie derecho delante
	local hipY = -0.34 - 0.08 * fast - 0.1 * mass - 0.42 * crouch - (0.11 + 0.03 * mass) * fast * math.cos(4 * math.pi * (phase - duty / 2))
	local twist = 12 * fast * grow
	local pose: Pose = {
		PS = V(0, hipY, 0) + d * 0.12 * fast, GR = V(1, 0, 0),
		RT = V(d.Z * lean * 0.55, yaw * 0.75 + twist * wave, -d.X * lean * 0.5 + (3.5 + 1.2 * mass) * fast * math.sin(2 * math.pi * (phase - duty / 2 + 0.25))),
		WS = V(d.Z * (lean * 0.55 + (if rigid then 1 else 5) * light * fast * grow) - 5 * crouch, -yaw * 0.6 - twist * 2 * wave, -d.X * lean * 0.3),
		HD = V(-d.Z * lean * 0.8 + 4 * crouch, -yaw * 0.15 + twist * wave, d.X * lean * 0.5),
		GL = V(0, 0, 0), HB = V(0.05, 0.1, -1),
	}
	local function swing(w: number, out: number): Vector3 -- codo doblado: delante sube a la altura del pecho, atrás abre
		return V(out * (1.05 - 0.4 * math.max(w, 0)), -0.8 + (if w > 0 then 0.5 else 0.15) * math.abs(w) * fast, -0.35 - 0.8 * w * (0.35 + 0.65 * fast))
	end
	pose.HL = swing(wave, -1)
	pose.HR = swing(-wave, 1)
	if armed and light > 0 then -- brazos atrás, pegados al viento, y la hoja baja
		pose.HR = V(1.25, -0.75 + 0.05 * wave, 0.8 + 0.1 * wave)
		pose.HL = V(-1.25, -0.75 - 0.05 * wave, 0.8 - 0.1 * wave)
		pose.HB = V(0.2, -0.72, -0.6)
	elseif armed and build == "fists" then -- puños arriba, codos pegados
		pose.HR = V(0.75, -0.25 - 0.1 * wave, -0.75 + 0.3 * wave)
		pose.HL = V(-0.75, -0.25 + 0.1 * wave, -0.75 - 0.3 * wave);
		(pose :: any).HB = nil
	elseif armed and build == "reap" then -- el asta al hombro, la hoja detrás y la cadena colgando delante
		pose.HR = V(1.15, -0.3 + 0.06 * wave, -0.5 + 0.12 * wave)
		pose.HB = V(0.26, 0.34 + 0.04 * wave, 0.9)
	elseif armed and build == "long" then -- el asta a la cadera, con la punta por delante
		pose.HR = V(1.15, -0.8 + 0.05 * wave, 0.15 - 0.12 * wave)
		pose.HB = V(0.06, 0.16 + 0.03 * wave, -1)
	elseif armed then -- la espada al hombro: codo doblado y la hoja detrás. De aquí sale solo el primer tajo
		pose.HR = V(1.2, -0.28 + 0.07 * wave, -0.42 + 0.14 * wave)
		pose.HB = V(0.24, 0.72 + 0.04 * wave, 0.64)
	end
	local raise = math.clamp(age / (10 * F), 0, 1)
	raise = raise * raise * (3 - 2 * raise)
	for _, channel in { "HR", "HL", "HB" } do -- los brazos suben desde donde cuelgan
		if not pose[channel] then
			continue
		end
		pose[channel] = STAND[channel]:Lerp(pose[channel], raise) + (if channel == "HB" then V(0, 0.9 * raise * (1 - raise), 0) else Vector3.zero)
	end
	local span = stride * duty
	local short = { R = 0, L = 0 } -- en R6, sin rodilla, la pierna que pasa se encoge para no arrastrar
	for _, side in { "R", "L" } do
		local p = (phase + (if side == "R" then 0 else 0.5)) % 1
		local out = if side == "R" then 1 else -1
		local along, high, toe
		if p < duty then
			local s = p / duty
			along = span * (0.43 - s)
			local late = math.clamp((s - 0.55) / 0.45, 0, 1)
			toe = -48 * late * late * fast -- el talón sube girando sobre la punta, que sigue clavada
			high = -0.5 * math.sin(toe * DEG)
			along += 0.5 * (1 - math.cos(toe * DEG))
		else
			local s = (p - duty) / (1 - duty)
			-- Justo antes de pisar ya retrocede con el suelo: llega sin frenazo ni resbalón.
			local e = math.min(s / 0.9, 1)
			local ahead = span * 0.43 + stride * (1 - duty) * 0.1
			along = if s < 0.9 then -span * 0.57 + (span * 0.57 + ahead) * e * e * (3 - 2 * e) else span * 0.43 + stride * (1 - duty) * (1 - s)
			high = math.sin(math.pi * s ^ 0.8) * (0.3 + 0.95 * fast) * (0.45 + 0.55 * grow) + 0.37 * fast * (1 - s) ^ 3
			along += 0.165 * fast * (1 - s) ^ 3
			toe = (-48 * (1 - s) + 12 * s * s) * fast
			short[side] = 0.8 * math.sqrt(math.sin(math.pi * s))
		end
		pose["F" .. side] = d * along + perp * (0.3 * out) + V(0, high, 0)
		pose["T" .. side] = V(toe, yaw, 0)
	end
	pose.SK = V(short.R, 0, short.L)
	return pose
end

-- Frenada: clava un pie delante, el tronco se va atrás y luego recoge el otro. lead: el pie que pisa.
function Moves.brake(from: Pose, d: Vector3, lead: string, build: string?): Clip
	local more = if build == "heavy" then 1.5 else 1 -- el arma sigue tirando de él
	local tracks = begin(from)
	local other = if lead == "R" then "L" else "R"
	note(4 * F, "Brake")
	local own: Vector3, rear: Vector3 = (STAND :: any)["F" .. lead], (STAND :: any)["F" .. other]
	add(tracks, 5 * F, { PS = d * -0.1 + V(0, -0.4 - 0.1 * more, 0), RT = V(-d.Z * 7, 0, d.X * 7) * more, WS = V(-d.Z * 4, 0, d.X * 4) * more, HD = V(d.Z * 5, 0, 0), HL = V(-1.35, -0.45, -0.7), HR = V(1.45, -0.85, 0.2), HB = V(0.3, -0.1, -1), GL = V(0, 0, 0) })
	walk(tracks, "F" .. lead, 0, 4 * F, own + d * 1.15)
	walk(tracks, "F" .. other, 0, 7 * F, rear - d * 0.35)
	add(tracks, 5 * F, { ["T" .. lead] = V(0, 0, 0), ["T" .. other] = V(0, 0, 0) })
	add(tracks, 12 * F, { PS = V(0, -0.32, 0), RT = V(d.Z * 5 * more, 0, 0), WS = V(d.Z * 4 * more, 0, 0), HD = V(-d.Z * 5, 0, 0) }) -- el peso vuelve delante
	walk(tracks, "F" .. lead, 12 * F, 20 * F, own)
	walk(tracks, "F" .. other, 18 * F, 25 * F, rear)
	add(tracks, 26 * F, { PS = STAND.PS, RT = STAND.RT, WS = STAND.WS, HD = STAND.HD, HL = STAND.HL, HR = STAND.HR, HB = STAND.HB, TR = STAND.TR, TL = STAND.TL })
	local clip = finish(tracks, 26 * F)
	return if build == "fists" then unarmed(clip) else clip
end

return Moves
