--!strict
-- Piezas que comparten las ultis: poses base y capas de energía.

local C = require(script.Parent.Curves)
local num, col, range = C.num, C.col, C.range
local V = Vector3.new

local Kit = {}

local FRONT, TOP = Enum.NormalId.Front, Enum.NormalId.Top
local FLAT = Enum.ParticleOrientation.VelocityPerpendicular
local ALONG = Enum.ParticleOrientation.VelocityParallel
local LINEAR = Enum.EasingStyle.Linear

-- Poses completas: todo canal queda definido, así un keyframe nunca hereda basura.
local function pose(t: { [string]: Vector3 }): { [string]: Vector3 }
	for _, channel in { "RA", "LA", "RL", "LL", "HD", "RT", "PS", "RE", "LE", "RK", "LK", "YW" } do
		t[channel] = t[channel] or Vector3.zero
	end
	return t
end

Kit.IDLE = pose({ RA = V(12, 0, 6), LA = V(-6, 0, -8), RL = V(8, 0, 5), LL = V(-8, 0, -5) })
Kit.HURT = pose({ RA = V(40, 0, 45), LA = V(40, 0, -45), RL = V(14, 0, 10), LL = V(-6, 0, -10), HD = V(20, 0, 0), RT = V(14, 0, 0) })
Kit.FLOAT = pose({ RA = V(-30, 0, 70), LA = V(-30, 0, -70), RL = V(-18, 0, 14), LL = V(-34, 0, -14), HD = V(35, 0, 0), RT = V(30, 0, 0), RK = V(-30, 0, 0), LK = V(-50, 0, 0) })
Kit.FLAT = pose({ RA = V(10, 0, 80), LA = V(10, 0, -80), RL = V(0, 0, 14), LL = V(0, 0, -14), RT = V(88, 0, 0), PS = V(0, -2.4, 1) })
Kit.CROUCH = pose({ RA = V(-35, 0, 25), LA = V(35, 0, -15), RL = V(75, 0, 8), LL = V(-10, 0, -8), HD = V(15, 0, 0), RT = V(-28, 0, 0), PS = V(0, -0.9, 0), RK = V(-90, 0, 0), LK = V(-55, 0, 0) })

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

Kit.PUNCH = pose({ RA = V(92, 0, -8), LA = V(-45, 0, -25), RL = V(35, 0, 6), LL = V(-40, 0, -6), RT = V(-12, 25, 0), LK = V(-35, 0, 0) })
Kit.HOOK = pose({ RA = V(-45, 0, 25), LA = V(95, 0, 10), RL = V(-40, 0, 6), LL = V(35, 0, -6), RT = V(-12, -30, 0), RK = V(-35, 0, 0) })
Kit.UPPER = pose({ RA = V(172, 0, 5), LA = V(-40, 0, -30), RL = V(25, 0, 8), LL = V(-35, 0, -8), RT = V(14, 15, 0), HD = V(25, 0, 0) })
Kit.KICK = pose({ RA = V(-40, 0, 45), LA = V(-30, 0, -55), RL = V(95, 0, 4), LL = V(55, 0, -6), RT = V(35, 0, 0), LK = V(-95, 0, 0) })
Kit.READY = pose({ RA = V(-60, 0, 25), LA = V(-50, 0, -25), RL = V(70, 0, 8), LL = V(-25, 0, -8), RT = V(-48, 0, 0), HD = V(35, 0, 0), RK = V(-80, 0, 0), LK = V(-40, 0, 0) })

export type Move = { keys: { any }, spot: Vector3, yaw: number, victim: boolean }

function Kit.actor(victim: boolean?): Move
	return { keys = {}, spot = if victim then V(0, 0, -6) else Vector3.zero, yaw = 0, victim = victim == true }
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
	return pose({ RA = V(-25, 0, 35), LA = V(-25, 0, -35), RL = V(-8, 0, 4), LL = V(12, 0, -4), HD = V(math.clamp(45 - up / 2, 0, 45), 0, 0), RT = V(up - 78, 0, 0), LK = V(-45, 0, 0) })
end

-- Zancada: `step` alterna la pierna.
function Kit.run(step: number): { [string]: Vector3 }
	local s = if step % 2 == 0 then 1 else -1
	return pose({ RA = V(-55 * s, 0, 14), LA = V(55 * s, 0, -14), RL = V(62 * s, 0, 0), LL = V(-62 * s, 0, 0), RT = V(-28, 8 * s, 0), HD = V(18, 0, 0), RK = V(if s > 0 then -30 else -80, 0, 0), LK = V(if s > 0 then -80 else -30, 0, 0) })
end

-- Recta de luz de un punto a otro; `dark` le pone un filo negro dentro.
function Kit.line(from: Vector3, to: Vector3, color: any, width: number, dur: number, dark: Color3?): { any }
	local function one(tone: any, w: number, front: number?): any
		return { kind = "Bolt", frame = "stage", offset = from, to = to - from, count = 1, nodes = 1, jag = 0, every = 0, front = front, width = w, dur = dur, color = tone, trans = { 0, 0, 0.3, 1 } }
	end
	local layers = { one(color, width) }
	if dark then
		table.insert(layers, one(dark, width * 0.45, width))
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

-- Carga por una lista de puntos. hops = { { t, Vector3 } }; cada tramo deja recta y silueta.
-- Devuelve los beats para sumarlos a los de la ulti.
function Kit.rush(m: Move, hops: { any }, each: (from: Vector3, to: Vector3, i: number) -> any): { any }
	local beats = {}
	local before = m.keys[#m.keys].t
	for i, hop in hops do
		local from, to = m.spot, hop[2]
		local start = before
		Kit.go(m, hop[1], to, Kit.fly(from, to), "InOut", to + (to - from))
		local beat = each(from, to, i)
		beat.at = beat.at or (start + hop[1]) / 2
		table.insert(beats, beat)
		before = hop[1]
	end
	return beats
end

Kit.pose = pose
return Kit
