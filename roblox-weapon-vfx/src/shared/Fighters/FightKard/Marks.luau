--!strict
-- El trazo de cada arma: con ver el dibujo del golpe ya se sabe cuál es.
--   Espada  corte larguísimo y limpio        Hacha    cuña ancha que abre el suelo
--   Daga    tres cortes en zigzag            Lanza    rayo recto con aros
--   Guantes aire que sale hacia delante      Guadaña  media luna alrededor del rival
--   Bate    golpe seco: estrella y aro

local C = require(script.Parent.Parent.Parent.Curves)
local Kit = require(script.Parent.Parent.Parent.UltKit)
local num, col, range = C.num, C.col, C.range
local V = Vector3.new

local FRONT, TOP = Enum.NormalId.Front, Enum.NormalId.Top
local FLAT = Enum.ParticleOrientation.VelocityPerpendicular
local ALONG = Enum.ParticleOrientation.VelocityParallel

local Marks = {}

function Marks.sound(name: string, pitch: number, volume: number?): any
	return { kind = "Sound", sound = name, pitch = pitch, volume = volume or 0.9 }
end

-- Espada: una recta que cruza media pantalla, con el filo blanco y su sombra de color al lado.
function Marks.cut(center: Vector3, dir: Vector3, long: number, color: Color3, tail: Color3, width: number, at: number?): { any }
	local d = dir.Unit * long / 2
	return {
		Kit.slash(center - d, center + d, Color3.new(1, 1, 1), color, width, 0.42, { at = at, hairs = 3, sweep = 0.14, stay = 0.5, arc = long * 0.04 }),
		Kit.slash(center - d * 0.8 + V(0, 0.5, 0), center + d * 1.1 + V(0, 0.5, 0), color, tail, width * 0.5, 0.55, { at = (at or 0) + 0.03, hairs = 2, sweep = 0.2, stay = 0.3, arc = -long * 0.03 }),
	}
end

-- Hacha: abanico macizo; varias hojas gruesas que salen del mismo punto.
function Marks.wedge(from: Vector3, to: Vector3, color: Color3, tail: Color3, width: number, arc: number, lean: number?): { any }
	local layers = {}
	for i = 0, 2 do
		local k = 1 - i * 0.2
		table.insert(layers, Kit.slash(from, from:Lerp(to, k), if i == 0 then Color3.new(1, 1, 1) else color, if i == 0 then color else tail, width * (0.62 - i * 0.13), 0.28 + i * 0.05, { at = i * 0.02, arc = arc * k, lean = lean or 0, hairs = 2, sweep = 0.2, stay = 0.2 }))
	end
	return layers
end

-- Daga: tres cortes cortos en zigzag que se encienden uno tras otro.
function Marks.zigzag(center: Vector3, size: number, color: Color3, tail: Color3, width: number, at: number?): { any }
	local layers, side = {}, 1
	for i = 0, 2 do
		local y = size * (0.55 - i * 0.55)
		table.insert(layers, Kit.slash(center + V(-size * side, y + size * 0.3, 0), center + V(size * side, y - size * 0.3, 0), Color3.new(1, 1, 1), if i == 1 then tail else color, width, 0.3, { at = (at or 0) + i * 0.035, hairs = 1, sweep = 0.16, stay = 0.4, arc = size * 0.1 * side }))
		side = -side
	end
	return layers
end

-- Lanza: rayo recto con aros ensartados, cada uno mayor y más tarde.
function Marks.ray(from: Vector3, to: Vector3, color: Color3, tail: Color3, width: number, rings: number, size: number): { any }
	local layers: { any } = Kit.line(from, to, { Color3.new(1, 1, 1), color }, width, 0.45)
	local back = (from - to).Unit
	local side = (if math.abs(back.Y) > 0.95 then Vector3.zAxis else Vector3.yAxis):Cross(back).Unit
	local x, y, z = CFrame.fromMatrix(from, side, back:Cross(side), back):ToEulerAnglesXYZ()
	for i = 1, rings do
		local k = i / rings
		table.insert(layers, { kind = "Emit", at = k * 0.09, frame = "stage", offset = from:Lerp(to, k), rot = V(math.deg(x), math.deg(y), math.deg(z)), texture = "TX_ShockRing", props = { Lifetime = range(0.3 + k * 0.12), Speed = range(0.01), EmissionDirection = FRONT, Orientation = FLAT, Rotation = range(-180, 180), Size = num(size * 0.3, size * (0.6 + 0.5 * k), size * (0.7 + 0.7 * k)), Transparency = num(0, 0.3, 1), Color = col(color, tail), LightEmission = 0.6, Brightness = 2 } })
	end
	return layers
end

-- Guantes: el aire estalla hacia delante, con su aro y sus líneas. dir: 1 = hacia -Z, -1 = hacia +Z.
function Marks.air(color: Color3, tail: Color3, size: number, dir: number?): { any }
	local way = if dir == -1 then Enum.NormalId.Back else FRONT
	return {
		{ kind = "Emit", texture = "TX_Shard", count = 10, props = { Lifetime = range(0.14, 0.26), Speed = range(size * 7, size * 16), Drag = 6, EmissionDirection = way, SpreadAngle = Vector2.new(24, 24), Orientation = ALONG, Size = num(size * 0.45, size * 0.3, 0), Squash = num(2.5, 3.2), Transparency = num(0, 0.1, 1), Color = col(Color3.new(1, 1, 1), color), LightEmission = 0.7, Brightness = 3, ZOffset = 1 } },
		{ kind = "Emit", texture = "TX_ShockRing", props = { Lifetime = range(0.22), Speed = range(size * 2), EmissionDirection = way, Orientation = FLAT, Rotation = range(-180, 180), Size = num(size * 0.3, size, size * 1.35), Transparency = num(0, 0.35, 1), Color = col(color, tail), LightEmission = 0.5, Brightness = 2 } },
		{ kind = "Emit", tier = 2, texture = "TX_Fog_4x4", count = 5, props = { Lifetime = range(0.25, 0.5), Speed = range(size * 3, size * 7), Drag = 5, EmissionDirection = way, SpreadAngle = Vector2.new(20, 20), Rotation = range(-180, 180), Size = num(size * 0.2, size * 0.6, size * 0.8), Transparency = num(0.3, 0.55, 1), Color = col(Color3.new(1, 1, 1), tail) } },
	}
end

-- Guadaña: media luna alrededor de un punto, tumbada, y su eco detrás.
function Marks.moon(center: Vector3, radius: number, color: Color3, tail: Color3, width: number, turn: number?, at: number?): { any }
	local layers = {}
	local way = CFrame.Angles(0, math.rad(turn or 0), 0)
	for i = 0, 1 do
		local r, w = radius * (1 + i * 0.35), width * (1 - i * 0.45)
		for half = -1, 1, 2 do -- dos cuartos: uno solo no da tanta vuelta
			local side = way:VectorToWorldSpace(V(r * half, 0, 0))
			local front = way:VectorToWorldSpace(V(0, 0, -r))
			local from, to = if half == 1 then center + side else center + front, if half == 1 then center + front else center + side
			table.insert(layers, Kit.slash(from, to, if i == 0 then Color3.new(1, 1, 1) else color, if i == 0 then color else tail, w, 0.36 + i * 0.16, { at = (at or 0) + i * 0.07 + (if half == 1 then 0 else 0.035), arc = -r * 0.3, hairs = 2, sweep = 0.16, stay = 0.45 }))
		end
	end
	return layers
end

-- Bate: púas cortas y gordas, aro seco y nada más.
function Marks.dry(color: Color3, tail: Color3, size: number): { any }
	return {
		{ kind = "Emit", texture = "TX_Impact_Spiky", props = { Lifetime = range(0.2), Speed = range(0), Rotation = range(-180, 180), Size = num(size * 0.7, size * 1.15, size * 1.25), Transparency = num(0, 0, 1), Color = col(tail, tail), ZOffset = 1 } },
		{ kind = "Emit", texture = "TX_Impact_Spiky", props = { Lifetime = range(0.16), Speed = range(0), Rotation = range(-180, 180), Size = num(size * 0.5, size * 0.8, size * 0.4), Transparency = num(0, 0, 0.3), Color = col(Color3.new(1, 1, 1), color), LightEmission = 0.5, Brightness = 3, ZOffset = 2 } },
		{ kind = "Emit", texture = "TX_ShockRing", count = 2, props = { Lifetime = range(0.18, 0.3), Speed = range(0), Rotation = range(-180, 180), Size = num(size * 0.5, size * 1.6, size * 2), Transparency = num(0, 0.25, 1), Color = col(color, color), LightEmission = 0.3, Brightness = 2 } },
	}
end

-- Cartas que salen volando y caen dando vueltas.
function Marks.cards(frame: string, a: Color3, b: Color3, count: number, speed: number, over: number?): { any }
	local layers = {}
	for i, tone in { a, b } do
		table.insert(layers, { kind = "Emit", tier = if i == 1 then 1 else 2, frame = frame, over = over, texture = "TX_Square", count = math.ceil(count / 2), props = { Lifetime = range(0.7, 1.5), Speed = range(speed * 0.35, speed), Drag = 2.6, Acceleration = V(0, -16, 0), SpreadAngle = Vector2.new(180, 180), Rotation = range(-180, 180), RotSpeed = range(-620, 620), Size = num(0.9, 0.9, 0.7), Squash = num(0.55, -0.3, 0.55, -0.3, 0.55), Transparency = num(0, 0, 0, 1), Color = col(tone, tone), LightEmission = 0.1, LightInfluence = 0.3 } })
	end
	return layers
end

-- Zarcillos del arma en vuelo o girando.
function Marks.trail(color: Color3, tail: Color3, count: number, over: number, size: number): any
	return { kind = "Emit", frame = "blade", follow = true, over = over, texture = "TX_Wisp", count = count, props = { Lifetime = range(0.18, 0.34), Speed = range(1, 6), SpreadAngle = Vector2.new(180, 180), Rotation = range(-180, 180), Size = num(size, size * 0.8, size * 0.2), Transparency = num(0.05, 0.3, 1), Color = col(Color3.new(1, 1, 1), color, tail), LightEmission = 0.8, Brightness = 2.5 } }
end

-- Suelo roto grande: dos cráteres, losas y grietas encendidas.
function Marks.ground(scale: number, glow: Color3, dark: Color3): { any }
	return {
		{ kind = "Crater", count = 15, outer = 10, radius = 6.5 * scale, size = 2.6 * scale, tilt = 38, hold = 1.6 },
		{ kind = "Cracks", at = 0.02, branches = 9, nodes = 4, length = 20 * scale, width = 0.55 * scale, color = { Color3.new(1, 1, 1), glow, dark }, dur = 1.6 },
		{ kind = "Debris", floor = true, count = 26, speed = 40 * scale, up = 52, size = 1.2 * scale, dur = 1.9, ring = 5 * scale },
	}
end

-- Columna de aire que sube desde el suelo.
function Marks.updraft(color: Color3, count: number): any
	return { kind = "Emit", frame = "ground", offset = V(0, 0.5, 0), ring = 1.5, texture = "TX_Shard", count = count, props = { Lifetime = range(0.2, 0.4), Speed = range(50, 130), Drag = 4, EmissionDirection = TOP, SpreadAngle = Vector2.new(9, 9), Orientation = ALONG, Size = num(2.5, 0.4), Squash = num(3.2), Transparency = num(0.05, 0.2, 1), Color = col(Color3.new(1, 1, 1), color), LightEmission = 0.7, Brightness = 2.5 } }
end

return Marks
