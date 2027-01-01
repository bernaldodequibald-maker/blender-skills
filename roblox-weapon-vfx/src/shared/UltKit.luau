--!strict
-- Piezas que comparten las ultis: poses base y capas de energía.

local C = require(script.Parent.Curves)
local Forms = require(script.Parent.Forms)
local Sculpt = require(script.Parent.Sculpt)
local num, col, range = C.num, C.col, C.range
local V = Vector3.new

local Kit = {}

local FRONT, TOP = Enum.NormalId.Front, Enum.NormalId.Top
local FLAT = Enum.ParticleOrientation.VelocityPerpendicular
local ALONG = Enum.ParticleOrientation.VelocityParallel
local LINEAR = Enum.EasingStyle.Linear

-- Poses completas: todo canal queda definido, así un keyframe nunca hereda basura.
local function pose(t: { [string]: Vector3 }): { [string]: Vector3 }
	for _, channel in { "RA", "LA", "RL", "LL", "HD", "RT", "PS", "RE", "LE", "RK", "LK", "WS", "RW", "LW", "RF", "LF", "YW" } do
		t[channel] = t[channel] or Vector3.zero
	end
	return t
end

-- RA/LA hombro (x+ delante, z abre), RE/LE codo (x+ dobla), RW/LW muñeca, WS cintura,
-- RL/LL cadera, RK/LK rodilla (x- dobla), RF/LF tobillo, HD cuello, RT cuerpo entero.
Kit.IDLE = pose({ RA = V(8, 0, 9), RE = V(26, 0, 0), LA = V(-4, 0, -10), LE = V(30, 0, 0), RL = V(9, 0, 6), RK = V(-14, 0, 0), RF = V(5, 0, 0), LL = V(-8, 0, -6), LK = V(-12, 0, 0), LF = V(20, 0, 0), WS = V(-5, 0, 0), HD = V(5, 0, 0) })
-- Golpe recibido: el cuerpo se arquea y los miembros llegan tarde.
Kit.HURT = pose({ RA = V(64, 0, 38), RE = V(34, 0, 0), RW = V(30, 0, 0), LA = V(52, 0, -44), LE = V(48, 0, 0), LW = V(30, 0, 0), RL = V(38, 0, 10), RK = V(-42, 0, 0), RF = V(-25, 0, 0), LL = V(12, 0, -10), LK = V(-58, 0, 0), LF = V(-25, 0, 0), HD = V(26, 0, 0), WS = V(16, 0, 0), RT = V(12, 0, 0) })
-- Doblado sobre el puño.
Kit.GUT = pose({ RA = V(60, 0, 6), RE = V(38, 0, 0), RW = V(-30, 0, 0), LA = V(52, 0, -10), LE = V(50, 0, 0), LW = V(-30, 0, 0), RL = V(36, 0, 6), RK = V(-34, 0, 0), LL = V(30, 0, -8), LK = V(-46, 0, 0), HD = V(-24, 0, 0), WS = V(-42, 0, 0), RT = V(-14, 0, 0), PS = V(0, 0.2, 0.5) })
Kit.FLOAT = pose({ RA = V(-22, 0, 62), RE = V(36, 0, 0), RW = V(20, 0, 0), LA = V(28, 0, -70), LE = V(52, 0, 0), LW = V(20, 0, 0), RL = V(30, 0, 12), RK = V(-62, 0, 0), RF = V(-30, 0, 0), LL = V(-22, 0, -12), LK = V(-36, 0, 0), LF = V(-30, 0, 0), HD = V(30, 0, 0), WS = V(14, 0, 0), RT = V(24, 0, 0) })
Kit.FLAT = pose({ RA = V(6, 0, 72), RE = V(24, 0, 0), LA = V(16, 0, -96), LE = V(40, 0, 0), RL = V(4, 0, 14), RK = V(-8, 0, 0), LL = V(26, 0, -14), LK = V(-52, 0, 0), HD = V(6, 14, 0), RT = V(88, 0, 0), PS = V(0, -2.45, 1) })
-- Una rodilla al suelo.
Kit.CROUCH = pose({ RA = V(24, 0, 16), RE = V(52, 0, 0), LA = V(-30, 0, -22), LE = V(26, 0, 0), RL = V(84, 0, 9), RK = V(-88, 0, 0), RF = V(6, 0, 0), LL = V(-6, 0, -9), LK = V(-84, 0, 0), LF = V(-20, 0, 0), HD = V(18, 0, 0), WS = V(-16, 0, 0), RT = V(-10, 0, 0), PS = V(0, -1.05, 0) })

-- Copia una pose cambiando solo algunos canales.
function Kit.with(base: { [string]: Vector3 }, changes: { [string]: Vector3 }): { [string]: Vector3 }
	local copy = table.clone(base)
	for channel, value in changes do
		copy[channel] = value
	end
	return copy
end

-- Halo suave, un solo sprite.
function Kit.glow(frame: string, a: Color3, b: Color3, sizes: NumberSequence, dur: number, extra: { [string]: any }?): any
	local layer: any = { kind = "Emit", frame = frame, texture = "TX_Glow", props = { Lifetime = range(dur), Speed = range(0), Size = sizes, Transparency = num(0.1, 0.2, 1), Color = col(a, b), LightEmission = 1, Brightness = 3 } }
	for key, value in extra or {} do
		layer[key] = value
	end
	return layer
end

-- Partículas que nacen lejos y se clavan en el centro: carga.
function Kit.gather(frame: string, color: Color3, tail: Color3, count: number, over: number): any
	return { kind = "Emit", frame = frame, follow = true, over = over, texture = "TX_Ember", count = count, props = { Lifetime = range(0.25, 0.45), Speed = range(-34, -18), Shape = Enum.ParticleEmitterShape.Sphere, SpreadAngle = Vector2.new(180, 180), Orientation = ALONG, Rotation = range(0), Size = num(0.6, 0.2), Squash = num(2.2), Transparency = num(1, 0.1, 0.2), Color = col(color, tail), LightEmission = 0.7, Brightness = 4 } }
end

-- Aire que sale del suelo alrededor de un punto.
function Kit.gust(frame: string, color: Color3, count: number, over: number): any
	return { kind = "Emit", frame = frame, over = over, offset = V(0, -2.4, 0), texture = "TX_Fog_4x4", count = count, props = { Lifetime = range(0.6, 1.1), Speed = range(12, 26), Drag = 3, EmissionDirection = FRONT, SpreadAngle = Vector2.new(180, 6), Rotation = range(-180, 180), Size = num(2, 6, 9), Transparency = num(0.4, 0.65, 1), Color = col(color, color), LightInfluence = 0.4 } }
end

-- Aro en el suelo que crece.
function Kit.ring(light: Color3, size: number, dur: number, at: number?): any
	return { kind = "Emit", at = at, frame = "ground", offset = V(0, 0.4, 0), texture = "TX_ShockRing", props = { Lifetime = range(dur), Speed = range(0.01), EmissionDirection = TOP, Orientation = FLAT, Rotation = range(-180, 180), Size = num(size * 0.12, size * 0.75, size), Transparency = num(0, 0.3, 1), Color = col(light, light), LightEmission = 0.4 } }
end

-- Aura que sube pegada al cuerpo.
function Kit.aura(texture: string, a: Color3, b: Color3, count: number, over: number, size: number): any
	return { kind = "Emit", frame = "attacker", follow = true, over = over, offset = V(0, -1.6, 0), texture = texture, count = count, props = { Lifetime = range(0.35, 0.7), Speed = range(8, 18), EmissionDirection = TOP, SpreadAngle = Vector2.new(22, 22), Rotation = range(-25, 25), Size = num(size * 0.7, size, size * 0.4), Transparency = num(0.25, 0.35, 1), Color = col(a, b), LightEmission = 0.5, Brightness = 2, ZOffset = -1 } }
end

-- Cúpula: esfera sólida que crece y se apaga.
function Kit.dome(frame: string, colors: any, sizes: { number }, dur: number, trans: any): any
	return { kind = "Mesh", shape = "Ball", frame = frame, dur = dur, ease = LINEAR, scale = sizes, color = colors, trans = trans }
end

-- Luz que barre el suelo del mapa oscurecido.
function Kit.lamp(frame: string, color: Color3, power: any, reach: any, dur: number): any
	return { kind = "Light", frame = frame, offset = V(0, 2.5, 0), color = color, brightness = power, range = reach, dur = dur }
end

-- MOVIMIENTO -----------------------------------------------------------------------------
-- Todo se escribe en el espacio de la escena (atacante en 0,0,0; víctima en 0,0,-6).

-- Directo: la fuerza sale del pie de atrás, gira la cintura y el otro puño se recoge.
Kit.PUNCH = pose({ RA = V(110, 0, 34), RE = V(4, 0, 0), LA = V(-8, 0, -14), LE = V(112, 0, 0), LL = V(56, 0, -8), LK = V(-66, 0, 0), LF = V(10, 0, 0), RL = V(-36, 0, 10), RK = V(-16, 0, 0), RF = V(-28, 0, 0), WS = V(-10, 40, 0), RT = V(-12, 6, 0), HD = V(18, -36, 0), PS = V(0, -0.6, 0) })
Kit.HOOK = pose({ LA = V(110, 0, -34), LE = V(4, 0, 0), RA = V(-8, 0, 14), RE = V(112, 0, 0), RL = V(56, 0, 8), RK = V(-66, 0, 0), RF = V(10, 0, 0), LL = V(-36, 0, -10), LK = V(-16, 0, 0), LF = V(-28, 0, 0), WS = V(-10, -40, 0), RT = V(-12, -6, 0), HD = V(18, 36, 0), PS = V(0, -0.6, 0) })
-- Puño atrás, a punto de salir.
Kit.COCK = pose({ RA = V(-42, 0, 34), RE = V(104, 0, 0), RW = V(-10, 0, 0), LA = V(70, 0, -4), LE = V(42, 0, 0), LL = V(44, 0, -8), LK = V(-60, 0, 0), RL = V(-26, 0, 12), RK = V(-40, 0, 0), RF = V(10, 0, 0), WS = V(-8, -46, 0), RT = V(-8, -14, 0), HD = V(10, 50, 0), PS = V(0, -0.55, 0) })
Kit.UPPER = pose({ RA = V(158, 0, 14), RE = V(26, 0, 0), RW = V(-12, 0, 0), LA = V(-26, 0, -22), LE = V(84, 0, 0), RL = V(-12, 0, 6), RK = V(-6, 0, 0), RF = V(-34, 0, 0), LL = V(34, 0, -8), LK = V(-74, 0, 0), LF = V(-20, 0, 0), WS = V(20, 34, 0), RT = V(8, 10, 0), HD = V(24, -24, 0) })
-- Talón por delante, la otra pierna recogida.
Kit.KICK = pose({ RL = V(76, 0, 2), RK = V(0, 0, 0), RF = V(24, 0, 0), LL = V(44, 0, -12), LK = V(-118, 0, 0), RA = V(-34, 0, 54), RE = V(38, 0, 0), LA = V(24, 0, -62), LE = V(66, 0, 0), WS = V(-20, 14, 0), RT = V(30, 0, 0), HD = V(-10, -10, 0) })
-- Agachado para salir disparado.
Kit.READY = pose({ RA = V(-58, 0, 20), RE = V(44, 0, 0), LA = V(44, 0, -8), LE = V(82, 0, 0), RL = V(96, 0, 8), RK = V(-112, 0, 0), RF = V(16, 0, 0), LL = V(4, 0, -8), LK = V(-66, 0, 0), LF = V(-24, 0, 0), WS = V(-20, 10, 0), RT = V(-30, 0, 0), HD = V(44, 0, 0), PS = V(0, -1.1, 0) })
-- De pie, brazos separados: "ya has perdido".
Kit.STAND = pose({ RA = V(-6, 0, 26), RE = V(20, 0, 0), LA = V(-6, 0, -26), LE = V(20, 0, 0), RL = V(2, 0, 9), RK = V(-4, 0, 0), LL = V(-4, 0, -9), LK = V(-4, 0, 0), WS = V(4, 0, 0), HD = V(-6, 0, 0) })
-- Brazos en cruz, flotando.
Kit.SPREAD = pose({ RA = V(6, 0, 86), RE = V(14, 0, 0), RW = V(10, 0, 0), LA = V(6, 0, -86), LE = V(14, 0, 0), RL = V(4, 0, 6), RK = V(-14, 0, 0), RF = V(-34, 0, 0), LL = V(26, 0, -6), LK = V(-58, 0, 0), LF = V(-34, 0, 0), WS = V(8, 0, 0), HD = V(-14, 0, 0) })
-- Encogido contra una pared o una roca, listo para saltar.
Kit.CLING = pose({ RA = V(40, 0, 40), RE = V(30, 0, 0), LA = V(-30, 0, -46), LE = V(50, 0, 0), RL = V(112, 0, 16), RK = V(-128, 0, 0), RF = V(18, 0, 0), LL = V(84, 0, -18), LK = V(-124, 0, 0), LF = V(18, 0, 0), WS = V(-26, 0, 0), HD = V(38, 0, 0), RT = V(-24, 0, 0) })
-- Exageradas, para cargar y rematar. SUMO: sentadilla ancha que reúne fuerza.
Kit.SUMO = pose({ RA = V(24, 0, 62), RE = V(92, 0, 0), RW = V(-10, 0, 0), LA = V(24, 0, -62), LE = V(92, 0, 0), RL = V(58, 0, 46), RK = V(-96, 0, 0), RF = V(30, 0, 0), LL = V(58, 0, -46), LK = V(-96, 0, 0), LF = V(30, 0, 0), WS = V(-22, 0, 0), HD = V(26, 0, 0), RT = V(-8, 0, 0) })
-- Hecho una bola, para girar en el aire.
Kit.TUCK = pose({ RA = V(74, 0, -14), RE = V(96, 0, 0), LA = V(74, 0, 14), LE = V(96, 0, 0), RL = V(118, 0, 6), RK = V(-132, 0, 0), LL = V(112, 0, -6), LK = V(-128, 0, 0), WS = V(-44, 0, 0), HD = V(-30, 0, 0) })
-- Arma cargada hasta detrás de la espalda, todo el cuerpo retorcido.
Kit.WIND = pose({ RA = V(-72, 0, 48), RE = V(62, 0, 0), RW = V(30, 0, 0), LA = V(92, 0, 22), LE = V(58, 0, 0), RL = V(-22, 0, 26), RK = V(-72, 0, 0), RF = V(26, 0, 0), LL = V(78, 0, -14), LK = V(-86, 0, 0), LF = V(12, 0, 0), WS = V(-20, -58, 0), RT = V(-14, -34, 0), HD = V(18, 74, 0) })
-- Aterriza a tres apoyos: mano y rodilla en el suelo, el arma abierta detrás.
Kit.LAND = pose({ RA = V(-58, 0, 66), RE = V(12, 0, 0), RW = V(-20, 0, 0), LA = V(76, 0, -8), LE = V(4, 0, 0), RL = V(104, 0, 22), RK = V(-122, 0, 0), RF = V(14, 0, 0), LL = V(8, 0, -28), LK = V(-68, 0, 0), LF = V(-24, 0, 0), WS = V(-34, 12, 0), HD = V(44, 0, 0), RT = V(-26, 0, 0) })

export type Move = { keys: { any }, spot: Vector3, yaw: number, victim: boolean, spin: Vector3? }

function Kit.actor(victim: boolean?): Move
	return { keys = {}, spot = if victim then V(0, 0, -6) else Vector3.zero, yaw = 0, victim = victim == true, spin = nil }
end

-- Lleva al actor a `spot` en el instante t. `face`: punto al que mira (nil = igual que antes).
function Kit.go(m: Move, t: number, spot: Vector3, base: { [string]: Vector3 }, ease: string?, face: Vector3?)
	if face then
		local d = face - spot
		if V(d.X, 0, d.Z).Magnitude > 0.1 then
			local yaw = math.deg(math.atan2(-d.X, -d.Z)) + (if m.victim then 180 else 0)
			m.yaw += (yaw - m.yaw + 180) % 360 - 180 -- por el camino corto
		end
	end
	m.spot = spot
	-- La víctima mira al atacante: sus ejes van girados 180 grados.
	local shift = if m.victim then V(-spot.X, spot.Y, -6 - spot.Z) else spot
	local copy = table.clone(base)
	copy.PS = shift + (if spot.Y < 0.5 then base.PS or Vector3.zero else Vector3.zero)
	copy.YW = V(0, m.yaw, 0)
	table.insert(m.keys, { t = t, pose = copy, ease = ease })
end

-- Vuelve a la posición de partida mirando al frente.
function Kit.home(m: Move, t: number, base: { [string]: Vector3 }?, ease: string?)
	m.yaw = math.round(m.yaw / 360) * 360
	Kit.go(m, t, if m.victim then V(0, 0, -6) else Vector3.zero, base or Kit.IDLE, ease)
end

-- Cuerpo en vuelo, alineado con la dirección del viaje; brazos atrás.
function Kit.fly(from: Vector3, to: Vector3): { [string]: Vector3 }
	local d = to - from
	local up = if d.Magnitude < 0.01 then 0 else math.deg(math.asin(d.Unit.Y))
	return pose({ RA = V(-38, 0, 22), RE = V(22, 0, 0), LA = V(-22, 0, -30), LE = V(46, 0, 0), RL = V(-6, 0, 4), RK = V(-22, 0, 0), RF = V(-40, 0, 0), LL = V(34, 0, -4), LK = V(-88, 0, 0), LF = V(-30, 0, 0), WS = V(-8, 0, 0), HD = V(math.clamp(48 - up / 2, 0, 48), 0, 0), RT = V(up - 72, 0, 0) })
end

-- Zancada: `step` alterna la pierna.
function Kit.run(step: number): { [string]: Vector3 }
	local s = if step % 2 == 0 then 1 else -1
	local function pick(front: Vector3, back: Vector3, right: boolean): Vector3
		return if (s > 0) == right then front else back
	end
	local thigh, shin, foot = V(74, 0, 0), V(-82, 0, 0), V(12, 0, 0)
	local thighBack, shinBack, footBack = V(-38, 0, 0), V(-34, 0, 0), V(-38, 0, 0)
	return pose({
		RL = pick(thigh, thighBack, true), RK = pick(shin, shinBack, true), RF = pick(foot, footBack, true),
		LL = pick(thigh, thighBack, false), LK = pick(shin, shinBack, false), LF = pick(foot, footBack, false),
		RA = pick(V(-58, 0, 10), V(46, 0, 4), true), RE = V(88, 0, 0),
		LA = pick(V(-58, 0, -10), V(46, 0, -4), false), LE = V(88, 0, 0),
		WS = V(-10, 16 * s, 0), RT = V(-20, 0, 0), HD = V(20, -12 * s, 0),
	})
end

-- Carrera agachada: cuerpo casi horizontal, el arma arrastrada detrás.
function Kit.low(step: number): { [string]: Vector3 }
	local p = table.clone(Kit.run(step))
	p.RA, p.RE, p.RW = V(-64, 0, 26), V(10, 0, 0), V(60, 0, 0)
	p.LA, p.LE = V(38, 0, -20), V(64, 0, 0)
	p.RT, p.HD, p.PS = V(-46, 0, 0), V(44, 0, 0), V(0, -0.75, 0)
	return p
end

-- Tajo dibujado de un punto a otro: afilado en las puntas, con hebras de pincel.
-- extra: arc, lean, hairs, sweep, stay, at, tail, ink...
function Kit.slash(from: Vector3, to: Vector3, color: any, tail: any, width: number, dur: number, extra: { [string]: any }?): any
	local layer: any = { kind = "Slash", frame = "stage", offset = from, to = to - from, width = width, dur = dur, color = color, tail = tail }
	for key, value in extra or {} do
		layer[key] = value
	end
	return layer
end

-- Estela de una carga; `dark` = núcleo de tinta con el halo de color.
function Kit.line(from: Vector3, to: Vector3, color: any, width: number, dur: number, dark: Color3?): { any }
	local list = if type(color) == "table" then color :: any else { color }
	return { Kit.slash(from, to, dark or list[1], list[2] or list[1], width, dur, { ink = dark ~= nil, arc = (to - from).Magnitude * 0.03 }) }
end

-- Enjambre de tajos curvos alrededor de un punto, cada uno en un plano distinto.
function Kit.swarm(center: Vector3, count: number, radius: number, over: number, color: any, tail: any, width: number, seed: number?): { any }
	local rng = Random.new(seed or 3)
	local layers = {}
	for i = 1, count do
		local out = rng:NextUnitVector()
		out = V(out.X, out.Y * 0.8, out.Z).Unit
		local shift = rng:NextUnitVector() * radius * 0.25
		local r = radius * rng:NextNumber(0.75, 1.15)
		table.insert(layers, Kit.slash(center + shift - out * r, center + shift + out * r, color, tail, width * rng:NextNumber(0.6, 1.2), 0.34, {
			at = over * (i - 1) / count, arc = r * rng:NextNumber(0.35, 0.95), lean = rng:NextNumber(0, 6.28), hairs = 2,
		}))
	end
	return layers
end

-- Rayos de velocidad que pasan junto a un recorrido: `radius` a su alrededor.
function Kit.rays(from: Vector3, to: Vector3, count: number, radius: number, colors: { Color3 }, width: number, over: number, seed: number?): { any }
	local rng = Random.new(seed or 5)
	local along = (to - from).Unit
	local side = along:Cross(if math.abs(along.Y) > 0.9 then Vector3.xAxis else Vector3.yAxis).Unit
	local up = side:Cross(along)
	local layers = {}
	for i = 1, count do
		local a, r = i * 2.4, radius * rng:NextNumber(0.7, 1.7)
		local shift = side * math.cos(a) * r + up * math.sin(a) * r
		table.insert(layers, Kit.slash(from + shift, to + shift, colors[i % #colors + 1], colors[(i + 1) % #colors + 1], width * rng:NextNumber(0.4, 1.2), 0.5, { at = over * (i - 1) / count, hairs = 1, sweep = 0.45, stay = 0 }))
	end
	return layers
end

-- Relámpago quebrado de un punto a otro.
function Kit.zap(from: Vector3, to: Vector3, color: any, width: number, dur: number): any
	return { kind = "Bolt", frame = "stage", offset = from, to = to - from, count = 1, nodes = 7, jag = 0.08, width = width, dur = dur, color = color, trans = { 0, 0, 1 } }
end

function Kit.ghost(color: Color3, dur: number?): any
	return { kind = "Ghost", color = color, trans = { 0.25, 1 }, dur = dur or 0.32 }
end

-- Estela continua: humo o fuego que se queda donde pasó el cuerpo.
function Kit.wake(frame: string, texture: string, colors: { Color3 }, count: number, over: number, size: number): any
	return { kind = "Emit", frame = frame, follow = true, over = over, texture = texture, count = count, props = { Lifetime = range(0.3, 0.6), Speed = range(1, 5), SpreadAngle = Vector2.new(180, 180), Rotation = range(-180, 180), Size = num(size, size * 1.3, size * 0.4), Transparency = num(0.05, 0.25, 1), Color = col(table.unpack(colors)), LightEmission = 0.6, Brightness = 3 } }
end

-- Carga por una lista de puntos. hops = { { t, Vector3, pose de llegada? } }; cada tramo deja recta y silueta.
-- Devuelve los beats para sumarlos a los de la ulti.
function Kit.rush(m: Move, hops: { any }, each: (from: Vector3, to: Vector3, i: number) -> any): { any }
	local beats = {}
	local before = m.keys[#m.keys].t
	for i, hop in hops do
		local from, to = m.spot, hop[2]
		local start = before
		local face = to + (to - from)
		if hop[3] then -- vuela estirado y llega con su propia pose
			Kit.go(m, start + (hop[1] - start) * 0.55, from:Lerp(to, 0.6), Kit.fly(from, to), "InOut", face)
			Kit.go(m, hop[1], to, hop[3], "Out", face)
		else
			Kit.go(m, hop[1], to, Kit.fly(from, to), "InOut", face)
		end
		local beat = each(from, to, i)
		beat.at = beat.at or (start + hop[1]) / 2
		table.insert(beats, beat)
		before = hop[1]
	end
	return beats
end

-- ESCULPIDO --------------------------------------------------------------------------------
-- Las poses de Forms puestas en escena con ritmo de golpe: carga rápida, pausa viva, latigazo
-- de 5 o 6 cuadros, exceso y asiento. Nunca se vuelve a la postura neutra entre dos golpes.
Kit.F = Forms.Stances
Kit.B = Forms.Blows
Kit.BL = Forms.Left

type Pose = { [string]: Vector3 }

-- Entre dos poses, sin que un miembro dé la vuelta por el camino largo.
function Kit.mix(a: Pose, b: Pose, k: number): Pose
	local to = table.clone(b)
	Sculpt.follow(to, a)
	local out: Pose = {}
	for channel, value in a do
		out[channel] = value:Lerp(to[channel] or Vector3.zero, k)
	end
	return out
end

-- Un keyframe. o: face = punto al que mira; turn = grados que gira de más (+ izquierda);
-- spin = vuelo del cuerpo en grados, se suma a la inclinación y se queda hasta que se cambie.
function Kit.act(m: Move, t: number, spot: Vector3, base: Pose, ease: string?, o: { [string]: any }?)
	local extra: { [string]: any } = o or {}
	local last = m.keys[#m.keys]
	if extra.face then
		local d = extra.face - spot
		if V(d.X, 0, d.Z).Magnitude > 0.1 then
			local yaw = math.deg(math.atan2(-d.X, -d.Z)) + (if m.victim then 180 else 0)
			m.yaw += (yaw - m.yaw + 180) % 360 - 180
		end
	end
	m.yaw += extra.turn or 0
	local spin: Vector3 = extra.spin or m.spin or Vector3.zero
	m.spin = spin
	m.spot = spot
	local copy = table.clone(base)
	if last then
		Sculpt.follow(copy, last.pose)
	end
	local shift = if m.victim then V(-spot.X, spot.Y, -6 - spot.Z) else spot
	copy.PS = shift + (if spot.Y <= 0.3 then CFrame.Angles(0, math.rad(m.yaw), 0):VectorToWorldSpace(base.PS) else Vector3.zero)
	copy.YW = V(0, m.yaw, 0)
	copy.RT = base.RT + spin
	table.insert(m.keys, { t = t, pose = copy, ease = ease, made = true })
end

-- Un golpe que conecta en `at`, yendo de `from` a `to`. o: ready = cuándo llega a la carga;
-- past = dónde acaba; rest = cuándo se asienta; face; turn y spin (de la carga), snap = spin del golpe,
-- whip = turn del golpe; still = golpea plantado, sin que el cuerpo avance.
function Kit.blow(m: Move, at: number, blow: Forms.Blow, from: Vector3, to: Vector3, o: { [string]: any }?)
	local extra: { [string]: any } = o or {}
	local last = m.keys[#m.keys].t
	local go = at - 0.085
	local dir = if extra.still then Vector3.zero elseif (to - from).Magnitude > 0.1 then (to - from).Unit else -Vector3.zAxis
	local ready = extra.ready or at - 0.32
	local turned = false
	if ready > last + 0.04 and ready < go - 0.04 then
		Kit.act(m, ready, from, Kit.mix(blow.load, blow.hit, 0.14), "Out", { face = extra.face, turn = extra.turn, spin = extra.spin })
		turned = true
	end
	if go > last + 0.02 then
		Kit.act(m, go, from - V(dir.X, 0, dir.Z) * 0.3, blow.load, if turned then "Linear" else "Out", { face = extra.face, turn = if turned then 0 else extra.turn, spin = extra.spin })
	end
	Kit.act(m, at + 0.015, to, blow.hit, "In", { turn = extra.whip, spin = extra.snap })
	local past = extra.past or to + dir * 0.35
	Kit.act(m, at + 0.08, past, blow.follow, "Out")
	if extra.rest then
		Kit.act(m, extra.rest, past, Kit.mix(blow.follow, blow.hit, 0.3), "InOut")
	end
end

-- Carrera con arranque: se agacha y se echa atrás hasta `go`, sale empujando con el cuerpo casi
-- tumbado y corre hasta `to`, que pisa en `at`. o: coil = cuándo llega abajo; face; back = cuánto
-- retrocede al cargar; step = segundos por media zancada; forms = { apoyo, empuje, apoyo, empuje }.
function Kit.sprint(m: Move, go: number, at: number, to: Vector3, o: { [string]: any }?)
	local extra: { [string]: any } = o or {}
	local from = m.spot
	local flat = V(to.X - from.X, 0, to.Z - from.Z)
	local dir = if flat.Magnitude > 0.1 then flat.Unit else -Vector3.zAxis
	local face = extra.face or to + dir * 20
	if extra.coil then
		local low = from - dir * (extra.back or 0.4)
		Kit.act(m, extra.coil, low, Kit.mix(Kit.F.COIL, Kit.F.PUSH, 0.12), "Out", { face = face })
		Kit.act(m, go, low - dir * 0.15, Kit.F.COIL, "Linear", { face = face })
		from = low
	end
	local forms = extra.forms or { Kit.F.STRIDE, Kit.F.DRIVE, Kit.F.STRIDE_L, Kit.F.DRIVE_L }
	local push = math.min(0.07, (at - go) * 0.5)
	local part = push / (at - go) * 0.7 -- el primer empujón cuesta: aún va frenado
	Kit.act(m, go + push, from:Lerp(to, part), Kit.F.PUSH, "In", { face = face })
	local count = math.max(math.floor((at - go - push) / (extra.step or 0.062) + 0.5), 1)
	for i = 1, count do
		local k = i / count
		Kit.act(m, go + push + (at - go - push) * k, from:Lerp(to, part + (1 - part) * k), forms[(i - 1) % 4 + 1], "Linear", { face = face })
	end
end

-- Brazos de una pose sobre las piernas y la inclinación de otra: golpear sin dejar de correr.
function Kit.over(arms: Pose, legs: Pose): Pose
	local out = table.clone(legs)
	for _, channel in { "RA", "RE", "RW", "LA", "LE", "LW", "WS", "AB" } do
		out[channel] = arms[channel]
	end
	return out
end

-- La víctima encaja: quieta hasta `at` y en tres cuadros ya está en el extremo de la reacción.
function Kit.reel(m: Move, at: number, base: Pose, spot: Vector3, o: { [string]: any }?)
	local last = m.keys[#m.keys]
	if last.t < at - 0.03 and not (o and o.moving) then
		table.insert(m.keys, { t = at, pose = table.clone(last.pose), ease = "Linear", made = true })
	end
	Kit.act(m, at + 0.05, spot, base, "Out", o)
end

-- Vuelve a su sitio y a la postura de pie.
function Kit.rest(m: Move, t: number, spin: Vector3?)
	m.yaw = math.round(m.yaw / 360) * 360
	Kit.act(m, t, if m.victim then V(0, 0, -6) else Vector3.zero, Kit.IDLE, "InOut", { spin = spin or m.spin })
end

-- Cruces encadenados. hops = { { t, Vector3, Blow } }: golpea a mitad del tramo, al pasar por la
-- víctima, y el final de cada golpe es la carga del siguiente. Devuelve los beats.
function Kit.cross(m: Move, hops: { any }, each: (from: Vector3, to: Vector3, i: number) -> any): { any }
	local beats = {}
	local before = m.keys[#m.keys].t
	for i, hop in hops do
		local from, to, blow = m.spot, hop[2], hop[3]
		local start, len = before, hop[1] - before
		local face = to + (to - from)
		if len > 0.2 then
			-- En el suelo sale empujando; en el aire, con la carga entera.
			Kit.act(m, start + len * 0.28, from:Lerp(to, 0.12), if from.Y < 0.5 then Kit.over(blow.load, if i % 2 == 0 then Kit.F.PUSH_L else Kit.F.PUSH) else blow.load, "Out", { face = face })
		end
		local slow = len > 0.1 -- por debajo no caben dos siluetas en el tramo
		if slow then
			Kit.act(m, start + len * 0.6, from:Lerp(to, 0.6), blow.hit, if len > 0.15 then "InOut" else "Linear", { face = face })
		end
		Kit.act(m, hop[1], to, if slow then blow.follow else Kit.mix(blow.follow, blow.hit, 0.5), if len > 0.15 then "Out" else "Linear", { face = face })
		local beat = each(from, to, i)
		beat.at = beat.at or (start + hop[1]) / 2
		table.insert(beats, beat)
		before = hop[1]
	end
	return beats
end

Kit.pose = pose
return Kit
