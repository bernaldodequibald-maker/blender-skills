--!strict
-- Peso de las ultis: el mismo lenguaje en las doce, cada una con sus colores. Carga (aire y brasas
-- que se cierran sobre el cuerpo), arranque (polvo hacia atrás y aire cortado), y golpe en tres
-- tamaños: toque, golpe y remate. El remate lleva dos cuadros de impacto: negro y claro.

local C = require(script.Parent.Curves)
local num, col, range = C.num, C.col, C.range
local V = Vector3.new

local Impact = {}

export type Palette = { light: Color3, color: Color3, dark: Color3, dust: Color3 }

local FRONT, BACK, TOP = Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Top
local FLAT = Enum.ParticleOrientation.VelocityPerpendicular
local ALONG = Enum.ParticleOrientation.VelocityParallel
local ALL = Vector2.new(180, 180)
local BLACK = Color3.new(0, 0, 0)

-- Destello de púas con sombra detrás: se lee sobre cualquier fondo.
local function star(p: Palette, size: number): { any }
	return {
		{ kind = "Emit", texture = "TX_Impact_Spiky", props = { Lifetime = range(0.16), Speed = range(0), Rotation = range(-180, 180), Size = num(size * 0.6, size * 1.25, size * 1.4), Transparency = num(0.1, 0.2, 1), Color = col(p.dark, p.dark), ZOffset = 1 } },
		{ kind = "Emit", texture = "TX_Impact_Spiky", props = { Lifetime = range(0.13), Speed = range(0), Rotation = range(-180, 180), Size = num(size * 0.5, size, size * 0.3), Transparency = num(0, 0, 0.4), Color = col(p.light, p.light, p.color), LightEmission = 0.8, Brightness = 3, ZOffset = 2 } },
	}
end

-- Agujas de luz que salen disparadas en todas direcciones.
local function needles(p: Palette, count: number, size: number, speed: number): any
	return { kind = "Emit", texture = "TX_Shard", count = count, props = { Lifetime = range(0.12, 0.26), Speed = range(speed * 0.5, speed), Drag = 7, SpreadAngle = ALL, Orientation = ALONG, Size = num(size, size * 0.8, 0), Squash = num(2.2, 3), Transparency = num(0, 0.1, 1), Color = col(p.light, p.color), LightEmission = 0.8, Brightness = 3, ZOffset = 2 } }
end

-- Brasas que quedan flotando: lo último que se apaga.
local function embers(p: Palette, count: number, speed: number, life: number): any
	return { kind = "Emit", tier = 2, texture = "TX_Ember", count = count, props = { Lifetime = range(life * 0.5, life), Speed = range(speed * 0.25, speed), Drag = 4, Acceleration = V(0, -9, 0), SpreadAngle = ALL, Size = num(0.5, 0.35, 0), Transparency = num(0, 0.1, 1), Color = col(p.light, p.color, p.color), LightEmission = 0.8, Brightness = 4 } }
end

-- Falda de polvo a ras de suelo.
local function skirt(p: Palette, count: number, size: number, speed: number): any
	return { kind = "Emit", frame = "ground", offset = V(0, 1, 0), ring = 2.5, texture = "TX_Dust_4x4", count = count, props = { Lifetime = range(0.5, 1), Speed = range(speed * 0.5, speed), Drag = 4.5, EmissionDirection = FRONT, SpreadAngle = Vector2.new(20, 9), Rotation = range(-180, 180), Size = num(size * 0.35, size, size * 1.25), Transparency = num(0.1, 0.35, 1), Color = col(p.dust, p.dust), LightInfluence = 0.6 } }
end

local function ring(color: Color3, size: number, dur: number, at: number?): any
	return { kind = "Emit", at = at, texture = "TX_ShockRing", props = { Lifetime = range(dur), Speed = range(0), Rotation = range(-180, 180), Size = num(size * 0.15, size * 0.8, size), Transparency = num(0.05, 0.45, 1), Color = col(color, color), LightEmission = 0.5 } }
end

local function floorRing(color: Color3, size: number, dur: number, at: number?): any
	return { kind = "Emit", at = at, frame = "ground", offset = V(0, 0.4, 0), texture = "TX_ShockRing", props = { Lifetime = range(dur), Speed = range(0.01), EmissionDirection = TOP, Orientation = FLAT, Rotation = range(-180, 180), Size = num(size * 0.12, size * 0.8, size), Transparency = num(0, 0.3, 1), Color = col(color, color), LightEmission = 0.5 } }
end

local function light(p: Palette, power: number, reach: number, dur: number): any
	return { kind = "Light", tier = 2, offset = V(0, 2, 0), color = p.color, brightness = { power, power * 0.4, 0 }, range = { reach, reach }, dur = dur }
end

local function join(list: { any }, extra: { any }): { any }
	for _, layer in extra do
		table.insert(list, layer)
	end
	return list
end

local SIZES: { (Palette) -> { any } } = {
	-- Toque: uno de muchos en una ráfaga.
	function(p)
		return join(star(p, 7), { needles(p, 7, 2.2, 95), ring(p.light, 9, 0.16) })
	end,
	-- Golpe: levanta polvo y deja brasas.
	function(p)
		return join(star(p, 15), { needles(p, 18, 3.6, 150), ring(p.light, 24, 0.24), floorRing(p.light, 34, 0.4), skirt(p, 14, 7, 55), embers(p, 16, 46, 1.1), light(p, 5, 24, 0.3) })
	end,
	-- Remate: dos ondas, muro de polvo que corre por el suelo y brasas cayendo un buen rato.
	function(p)
		return join(star(p, 30), {
			needles(p, 34, 6, 240), ring(p.light, 52, 0.32), ring(p.color, 74, 0.45, 0.07), floorRing(p.light, 80, 0.55), floorRing(p.color, 110, 0.8, 0.12),
			skirt(p, 28, 15, 105), embers(p, 44, 80, 2.6), light(p, 9, 46, 0.6),
			{ kind = "Emit", tier = 2, at = 0.1, frame = "ground", offset = V(0, 2, 0), ring = 7, texture = "TX_WindArc", count = 9, props = { Lifetime = range(0.3, 0.5), Speed = range(20, 45), EmissionDirection = FRONT, Rotation = range(-180, 180), RotSpeed = range(200, 380), Size = num(10, 24, 32), Transparency = num(0.35, 0.6, 1), Color = col(p.light, p.light) } },
			{ kind = "Debris", floor = true, count = 20, speed = 58, up = 48, size = 1.1, dur = 2.2, ring = 4 },
		})
	end,
}

-- Arranque: el pie revienta el suelo y el polvo sale hacia atrás.
local function kick(p: Palette): { any }
	return {
		{ kind = "Emit", offset = V(0, -2.2, 0.8), frame = "attacker", texture = "TX_Dust_4x4", count = 14, props = { Lifetime = range(0.45, 0.95), Speed = range(18, 52), Drag = 4, EmissionDirection = BACK, SpreadAngle = Vector2.new(34, 16), Rotation = range(-180, 180), Size = num(1.8, 5, 7), Transparency = num(0.05, 0.35, 1), Color = col(p.dust, p.dust), LightInfluence = 0.6 } },
		{ kind = "Emit", offset = V(0, -1.6, 0.5), frame = "attacker", texture = "TX_Shard", count = 9, props = { Lifetime = range(0.12, 0.22), Speed = range(60, 120), Drag = 6, EmissionDirection = BACK, SpreadAngle = Vector2.new(28, 14), Orientation = ALONG, Size = num(1.8, 0), Squash = num(3), Color = col(p.light, p.color), LightEmission = 0.7, Brightness = 2.5 } },
		{ kind = "Emit", offset = V(0, 0, 0.6), frame = "attacker", texture = "TX_ShockRing", props = { Lifetime = range(0.22), Speed = range(0.01), EmissionDirection = BACK, Orientation = FLAT, Rotation = range(-180, 180), Size = num(3, 11, 15), Transparency = num(0.1, 0.4, 1), Color = col(p.light, p.light), LightEmission = 0.5 } },
		floorRing(p.light, 20, 0.3),
		{ kind = "Debris", floor = true, count = 9, speed = 20, up = 26, size = 0.6, dur = 1.1, ring = 1 },
	}
end

-- Aire cortado y polvo de las pisadas mientras corre.
local function run(p: Palette, dur: number): { any }
	return {
		{ kind = "Emit", frame = "attacker", follow = true, over = dur, offset = V(0, 0.2, -1), texture = "TX_Shard", count = math.ceil(dur * 46), props = { Lifetime = range(0.1, 0.2), Speed = range(50, 95), EmissionDirection = BACK, SpreadAngle = Vector2.new(13, 13), Orientation = ALONG, Size = num(1.3, 0.5), Squash = num(3), Transparency = num(0.15, 0.3, 1), Color = col(p.light, p.light), LightEmission = 0.6, Brightness = 2 } },
		{ kind = "Emit", frame = "attacker", follow = true, over = dur, offset = V(0, -2.5, 0.8), texture = "TX_Dust_4x4", count = math.ceil(dur * 26), props = { Lifetime = range(0.35, 0.7), Speed = range(6, 20), Drag = 3, EmissionDirection = BACK, SpreadAngle = Vector2.new(40, 20), Rotation = range(-180, 180), Size = num(1, 3.4, 4.6), Transparency = num(0.15, 0.45, 1), Color = col(p.dust, p.dust), LightInfluence = 0.6 } },
	}
end

-- Carga: todo se cierra sobre el cuerpo, cada vez más deprisa, y un aura lo envuelve.
local function charge(p: Palette, dur: number): { any }
	return {
		{ kind = "Emit", frame = "attacker", follow = true, over = dur, texture = "TX_Shard", count = math.ceil(dur * 34), props = { Lifetime = range(0.2, 0.32), Speed = range(-46, -28), Shape = Enum.ParticleEmitterShape.Sphere, SpreadAngle = ALL, Orientation = ALONG, Size = num(0.4, 1.2, 0.2), Squash = num(3), Transparency = num(1, 0.1, 0.3), Color = col(p.light, p.color), LightEmission = 0.8, Brightness = 3 } },
		{ kind = "Emit", frame = "attacker", follow = true, over = dur, offset = V(0, -1.8, 0), texture = "TX_Wisp", count = math.ceil(dur * 24), props = { Lifetime = range(0.25, 0.5), Speed = range(9, 20), EmissionDirection = TOP, SpreadAngle = Vector2.new(24, 24), Rotation = range(-20, 20), Size = num(2.4, 3.8, 1.4), Transparency = num(0.3, 0.4, 1), Color = col(p.light, p.color), LightEmission = 0.7, Brightness = 2, ZOffset = -1 } },
		floorRing(p.light, 13, 0.35),
		floorRing(p.light, 18, 0.35, dur * 0.55),
	}
end

-- Dos cuadros de impacto: silueta clara sobre negro y, al tocar, silueta negra sobre claro.
local function frames(p: Palette, at: number): { any }
	return {
		{ kind = "Lines", flash = true, at = at - 0.06, dur = 0.06, color = p.color },
		{ kind = "Void", flash = true, at = at - 0.06, dur = 0.06, color = BLACK, dist = 2, attacker = p.light, victim = p.light },
		{ kind = "Lines", flash = true, at = at, dur = 0.07, color = BLACK },
		{ kind = "Void", flash = true, at = at, dur = 0.07, color = p.light, dist = 2, attacker = BLACK, victim = BLACK },
	}
end

-- Despeja al rival: los destellos pasan por detrás del cuerpo, que queda recortado a contraluz,
-- y los trazos y luces bajan para no quemar la escena.
local BEHIND = { TX_Impact_Spiky = true, TX_Burst_4x4 = true }
local function clear(layer: any): any
	local copy = table.clone(layer)
	if layer.kind == "Slash" then
		copy.width = layer.width * 0.72
	elseif layer.kind == "Light" then
		copy.brightness = { layer.brightness[1] * 0.4, layer.brightness[2] * 0.4, 0 }
	elseif BEHIND[layer.texture] then
		local props = table.clone(layer.props)
		local points = {}
		for i, k in (props.Size :: NumberSequence).Keypoints do
			points[i] = NumberSequenceKeypoint.new(k.Time, k.Value * 0.6, k.Envelope * 0.6)
		end
		props.Size = NumberSequence.new(points)
		props.ZOffset = (props.ZOffset or 0) - 7
		props.Brightness = math.min(props.Brightness or 1, 1.2)
		props.LightEmission = math.min(props.LightEmission or 0, 0.35)
		copy.props = props
	end
	return copy
end

-- o.clear = true despeja al rival; o.palette; charge = { { de, a } }; kicks = { instantes }; runs = { { de, a } };
-- frames = { instantes con cuadros de impacto }.
-- Los golpes salen solos de ult.hits: el daño decide el tamaño.
function Impact.finish(ult: any, o: any): any
	local p: Palette = o.palette
	local sizes = {}
	for i, make in SIZES do
		sizes[i] = make(p)
	end
	for _, hit in ult.hits do
		local size = if hit.damage >= 18 then 3 elseif hit.damage >= 4 then 2 else 1
		table.insert(ult.beats, { at = hit.at, pos = "victim", layers = sizes[size], camera = { shake = ({ 0.3, 0.6, 1 })[size], roughness = 15 } })
	end
	local push = kick(p)
	for _, at in o.kicks or {} do
		table.insert(ult.beats, { at = at, pos = "attacker", layers = push, camera = { shake = 0.4, roughness = 13, fov = 6 } })
	end
	for _, span in o.runs or {} do
		table.insert(ult.beats, { at = span[1], pos = "attacker", layers = run(p, span[2] - span[1]) })
	end
	for _, span in o.charge or {} do
		table.insert(ult.beats, { at = span[1], pos = "attacker", layers = charge(p, span[2] - span[1]), camera = { shake = 0.2, roughness = 18 } })
	end
	for _, at in o.frames or {} do
		join(ult.screen, frames(p, at))
	end
	ult.palette = p
	if o.clear then
		local done: { [any]: any } = {} -- varios golpes comparten capas
		for _, beat in ult.beats do
			local layers = {}
			for i, layer in beat.layers or {} do
				done[layer] = done[layer] or clear(layer)
				layers[i] = done[layer]
			end
			beat.layers = layers
		end
	end
	return ult
end

return Impact
