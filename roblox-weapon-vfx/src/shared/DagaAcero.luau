--!strict
-- La DAGA con la skin Acero: velocidad. Filos muy finos color jade con sombra casi negra; cada golpe
-- deja dos cortes cruzados, el segundo un pestañeo después. Orden de cada golpe:
--   contacto   una chispa mínima
--   +0,04 s    (ya pasado el hitstop) primer corte; +0,09 s, el que lo cruza
--   remate     las heridas se abren tarde: tres cortes seguidos sobre la víctima en el aire
-- Tope de tamaño: 5 studs en los golpes 1 y 2, 6 en el 3 y 10 en el remate.

local Beats = require(script.Parent.Beats)
local C = require(script.Parent.Curves)
local num, col, hex, range = C.num, C.col, C.hex, C.range

local CORE, JADE, DEEP = hex("#e6fff4"), hex("#22e39a"), hex("#0b7f5c")
local DARK, DUST = hex("#06130f"), hex("#8f9a95")
local AFTER = 0.04 -- lo que lleve esto sale al soltarse el hitstop
local V = Vector3.new

local function line(steps: { number }?, at: number, roll: number, size: number, dur: number): { any }
	return {
		{ kind = "Mesh", steps = steps, at = at, shape = "Needle", frame = "impact", rot = V(90, roll, 0), offset = V(0, 0, -0.25), dur = dur * 1.7, scale = { size * 0.46, size * 0.6 }, color = DARK, material = Enum.Material.SmoothPlastic, trans = { 0.1, 0.35, 1 }, flat = 2 },
		{ kind = "Mesh", steps = steps, at = at, shape = "Needle", frame = "impact", rot = V(90, roll, 0), dur = dur, scale = { size * 0.3, size * 0.56 }, color = { CORE, JADE }, trans = { 0, 0, 1 } },
	}
end

local function crossed(steps: { number }, roll: number, size: number): { any }
	return Beats.join(line(steps, AFTER, roll, size, 0.1), line(steps, AFTER + 0.05, roll + 74, size * 0.75, 0.1))
end

local function spark(steps: { number }, size: number): any
	return { kind = "Emit", steps = steps, texture = "TX_Impact_Spiky", props = { Lifetime = range(0.06), Speed = range(0), Rotation = range(-180, 180), Size = num(size * 0.6, size), Transparency = num(0, 0.2), Color = col(CORE, JADE), Brightness = 2, LightEmission = 0.3, ZOffset = 1 } }
end

local function slivers(steps: { number }?, at: number, count: number, speed: number, size: number): any
	return { kind = "Emit", steps = steps, at = at, texture = "TX_Shard", count = count, props = { Lifetime = range(0.12, 0.26), Speed = range(speed * 0.5, speed), Drag = 5, EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(55, 55), Orientation = Enum.ParticleOrientation.VelocityParallel, Size = num(size, size * 0.15), Transparency = num(0, 0, 1), Color = col(CORE, JADE, DEEP), LightEmission = 0.5, Brightness = 2 } }
end

local LIGHT, ALL_LIGHT, THIRD, LAST = { 1, 2 }, { 1, 2, 3 }, { 3 }, { 4 }

return {
	glow = JADE,
	phases = {
		anticipation = {
			{ kind = "Sound", steps = ALL_LIGHT, sound = "SFX_Daga_Corte", at = 0.11, pitch = 1.75, pitchPerStep = 0.12, jitter = 0.05, volume = 0.4 },
			{ kind = "Sound", steps = LAST, sound = "SFX_Daga_Filo", at = 0.02, pitch = 2, jitter = 0.03, volume = 0.25 },
			{ kind = "Sound", steps = LAST, sound = "SFX_Daga_Corte", at = 0.14, pitch = 1.3, jitter = 0.03, volume = 0.6 },
			{ kind = "Emit", steps = LAST, at = 0.07, frame = "root", offset = V(-1.6, -1.8, 0.6), texture = "TX_Flare4", props = { Lifetime = range(0.1), Speed = range(0), Rotation = range(0, 20), Size = num(0.3, 2.2, 0.2), Color = col(CORE, JADE), LightEmission = 1, Brightness = 3, ZOffset = 2 } },
		},
		slash = {
			-- Un solo hilo de luz con su sombra: dura la mitad que el de la Espada.
			{ kind = "Mesh", shape = "Clean", dur = 0.17, spin = 80, scale = { 0.9, 1 }, color = DARK, material = Enum.Material.SmoothPlastic, trans = { 0.4, 0.6, 1 }, offset = V(0, -0.1, 0) },
			{ kind = "Mesh", shape = "Core", dur = 0.13, spin = 74, scale = { 0.9, 1 }, color = { CORE, JADE }, trans = { 0, 0.15, 1 } },
			{ kind = "Trail", life = 0.1, brightness = 2, emission = 0.3, color = col(CORE, JADE, DEEP), trans = num(0.15, 1) },
			{ kind = "Ghost", steps = LAST, tier = 2, at = 0.1, color = { JADE, DEEP }, trans = { 0.72, 1 }, drift = 0.6, dur = 0.2 }, -- su silueta se queda abajo un momento
			-- Despega: polvo bajo los pies.
			{ kind = "Emit", steps = LAST, at = 0.08, frame = "root", offset = V(0, -2.7, -0.6), texture = "TX_Dust_4x4", count = 7, props = { Lifetime = range(0.25, 0.45), Speed = range(6, 14), Drag = 6, EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(80, 80), Rotation = range(-180, 180), Size = num(0.7, 2.2), Transparency = num(0.45, 0.65, 1), Color = col(DUST, DUST), LightInfluence = 1 } },
		},
		impact = Beats.join({
			spark(LIGHT, 1.6), spark(THIRD, 2), spark(LAST, 2.8),
			{ kind = "Beam", steps = LAST, at = AFTER, mode = "radial", count = 6, length = 5.2, inner = 0.8, width = 0.22, dur = 0.13, color = JADE },
			{ kind = "Light", at = AFTER, color = JADE, brightness = { 2.2, 0 }, range = { 7, 9 }, dur = 0.13 },
			{ kind = "Sound", steps = ALL_LIGHT, sound = "SFX_Hit", pitch = 1.8, pitchPerStep = 0.1, volume = 0.5 },
			{ kind = "Sound", steps = ALL_LIGHT, at = AFTER + 0.05, sound = "SFX_Daga_Filo", pitch = 2.6, pitchPerStep = 0.1, volume = 0.18 },
			{ kind = "Sound", steps = LAST, sound = "SFX_Hit_Heavy", pitch = 1.1, jitter = 0.03, volume = 0.85 },
			{ kind = "Sound", steps = LAST, sound = "SFX_Daga_Filo", pitch = 1.6, jitter = 0.03, volume = 0.35 },
		},
			crossed({ 1 }, 30, 5), crossed({ 2 }, -30, 5), crossed({ 3 }, -30, 6), crossed(LAST, 50, 10),
			{ slivers(LIGHT, AFTER, 6, 36, 0.35), slivers(THIRD, AFTER, 8, 42, 0.4), slivers(LAST, AFTER, 14, 56, 0.55) }),
		ground = {
			-- El remate va hacia arriba: en el suelo solo queda una marca fina y el aire que barre.
			{ kind = "Cuts", at = AFTER, count = 2, length = 9, width = 0.25, every = 0.03, dur = 0.6, color = { CORE, JADE, DARK } },
			{ kind = "Mesh", at = AFTER, shape = "Ring", frame = "ground", dur = 0.22, scale = { 1.5, 5 }, color = { JADE, DEEP }, trans = { 0.35, 1 } },
		},
		linger = {
			{ kind = "Emit", tier = 2, onWhiff = true, frame = "swing", offset = V(0, 0, -3.5), texture = "TX_Wisp", count = 1, props = { Lifetime = range(0.15, 0.28), Speed = range(2, 4), SpreadAngle = Vector2.new(60, 60), Rotation = range(-180, 180), Size = num(1, 2.2), Transparency = num(0.8, 1), Color = col(JADE, DEEP) } },
		},
		climax = Beats.join(
			line(nil, 0, 38, 7, 0.12), line(nil, 0.06, -42, 7, 0.12), line(nil, 0.12, 88, 9, 0.16),
			{
				slivers(nil, 0, 5, 34, 0.4), slivers(nil, 0.06, 5, 34, 0.4), slivers(nil, 0.12, 10, 46, 0.5),
				{ kind = "Sound", sound = "SFX_Daga_Filo", pitch = 2.3, volume = 0.25 },
				{ kind = "Sound", at = 0.06, sound = "SFX_Daga_Filo", pitch = 2.6, volume = 0.25 },
				{ kind = "Sound", at = 0.12, sound = "SFX_Hit", pitch = 1.5, volume = 0.6 },
			}
		),
	},
	climaxAt = 0.3,
	camera = {
		light = { shake = 0.26, decay = 0.11, roughness = 24, hitstopScale = 1, fov = 0, frames = {} },
		finisher = {
			shake = 0.48, decay = 0.2, roughness = 20, hitstopScale = 1, fov = -7,
			frames = {
				{ dur = 0.034, contrast = 1.6, saturation = -1, fill = hex("#000000"), outline = JADE },
			},
		},
		climax = { shake = 0.3, decay = 0.16, roughness = 24, hitstopScale = 0, fov = -2, frames = {} },
	},
}
