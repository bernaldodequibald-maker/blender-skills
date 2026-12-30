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
	for _, channel in { "RA", "LA", "RL", "LL", "HD", "RT", "PS", "RE", "LE", "RK", "LK" } do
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

Kit.pose = pose
return Kit
