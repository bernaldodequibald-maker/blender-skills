--!strict
-- La LANZA con la skin Acero: distancia. Todo va en línea recta hacia delante: la punta abre el aire en
-- anillos y sale por detrás de la víctima. Color violeta con sombra casi negra. Orden de cada golpe:
--   contacto   una chispa pequeña en la punta
--   +0,04 s    (ya pasado el hitstop) la aguja que lo atraviesa y astillas en cono, hacia delante
--   remate     tres anillos en fila y un surco en el suelo
-- Tope de tamaño: 6 studs en el golpe 1, 7 en el 2 y el 3, y 14 en el remate.

local Beats = require(script.Parent.Beats)
local C = require(script.Parent.Curves)
local num, col, hex, range = C.num, C.col, C.hex, C.range

local CORE, VIOLET, DEEP = hex("#f4efff"), hex("#8d63ff"), hex("#4522b5")
local DARK, DUST = hex("#0c0818"), hex("#96929f")
local AFTER = 0.04 -- lo que lleve esto sale al soltarse el hitstop
local V = Vector3.new

-- Sale por detrás de la víctima, en la dirección del golpe.
local function through(steps: { number }?, at: number, size: number, dur: number): { any }
	return {
		{ kind = "Mesh", steps = steps, at = at, shape = "Needle", frame = "impact", rot = V(0, 90, 0), offset = V(0, -0.2, -size * 0.3), travel = V(size * 0.12, 0, 0), dur = dur * 1.6, scale = { size * 0.42, size * 0.56 }, flat = 1.5, color = DARK, material = Enum.Material.SmoothPlastic, trans = { 0.1, 0.35, 1 } },
		{ kind = "Mesh", steps = steps, at = at, shape = "Needle", frame = "impact", rot = V(0, 90, 0), offset = V(0, 0, -size * 0.3), travel = V(size * 0.12, 0, 0), dur = dur, scale = { size * 0.3, size * 0.52 }, flat = { 9, 2 }, color = { CORE, VIOLET }, trans = { 0, 0, 1 } },
	}
end

-- Anillo de aire de cara al viaje de la punta. z: a qué distancia del que pega.
local function halo(steps: { number }, at: number, z: number, size: number): any
	return { kind = "Mesh", steps = steps, at = at, shape = "Ring", frame = "swing", rot = V(90, 0, 0), offset = V(0, 0, -z), dur = 0.16, scale = { size * 0.3, size }, color = { CORE, VIOLET, DEEP }, trans = { 0.15, 0.4, 1 } }
end

-- Estela de la estocada: una aguja sobre el asta, que empieza ancha y se cierra.
local function line(steps: { number }, size: number): { any }
	return {
		{ kind = "Mesh", steps = steps, shape = "Needle", frame = "swing", rot = V(0, 90, 0), offset = V(0.2, -0.2, -size * 0.45), dur = 0.2, scale = { size * 0.42, size * 0.5 }, flat = { 3, 2 }, color = DARK, material = Enum.Material.SmoothPlastic, trans = { 0.25, 0.5, 1 } },
		{ kind = "Mesh", steps = steps, shape = "Needle", frame = "swing", rot = V(0, 90, 0), offset = V(0.2, 0, -size * 0.45), travel = V(size * 0.08, 0, 0), dur = 0.16, scale = { size * 0.36, size * 0.5 }, flat = { 10, 2.5 }, color = { CORE, CORE, VIOLET, DEEP }, trans = { 0, 0.1, 1 } },
	}
end

local function spark(steps: { number }, size: number): any
	return { kind = "Emit", steps = steps, texture = "TX_Impact_Spiky", props = { Lifetime = range(0.07), Speed = range(0), Rotation = range(-180, 180), Size = num(size * 0.6, size), Transparency = num(0, 0.2), Color = col(CORE, VIOLET), Brightness = 2, LightEmission = 0.3, ZOffset = 1 } }
end

local function cone(steps: { number }?, count: number, speed: number, size: number): any
	return { kind = "Emit", steps = steps, at = AFTER, texture = "TX_Shard", count = count, props = { Lifetime = range(0.16, 0.32), Speed = range(speed * 0.5, speed), Drag = 4, EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(20, 20), Orientation = Enum.ParticleOrientation.VelocityParallel, Size = num(size, size * 0.15), Transparency = num(0, 0, 1), Color = col(CORE, VIOLET, DEEP), LightEmission = 0.5, Brightness = 2 } }
end

local THRUST, SWEEP, RISE, LAST = { 1, 3 }, { 2 }, { 3 }, { 4 }

return {
	glow = VIOLET,
	phases = {
		anticipation = {
			{ kind = "Sound", steps = THRUST, sound = "SFX_Lanza_Punta", at = 0.11, pitch = 1.45, pitchPerStep = 0.06, jitter = 0.04, volume = 0.55 },
			{ kind = "Sound", steps = SWEEP, sound = "SFX_Lanza_Asta", at = 0.09, pitch = 0.8, jitter = 0.04, volume = 0.55 },
			{ kind = "Sound", steps = LAST, sound = "SFX_Lanza_Punta", at = 0.13, pitch = 0.95, jitter = 0.03, volume = 0.8 },
			{ kind = "Emit", steps = LAST, at = 0.07, frame = "root", offset = V(0.7, -0.8, -4.2), texture = "TX_Flare4", props = { Lifetime = range(0.11), Speed = range(0), Rotation = range(0, 20), Size = num(0.4, 2.8, 0.2), Color = col(CORE, VIOLET), LightEmission = 1, Brightness = 3, ZOffset = 2 } },
			-- El pie de atrás empuja.
			{ kind = "Emit", steps = LAST, at = 0.14, frame = "root", offset = V(0.9, -2.7, 1.4), texture = "TX_Dust_4x4", count = 7, props = { Lifetime = range(0.25, 0.45), Speed = range(10, 20), Drag = 6, EmissionDirection = Enum.NormalId.Back, SpreadAngle = Vector2.new(28, 12), Rotation = range(-180, 180), Size = num(0.8, 2.6), Transparency = num(0.45, 0.65, 1), Color = col(DUST, DUST), LightInfluence = 1 } },
		},
		slash = Beats.join(line({ 1 }, 9), line(RISE, 9.5), line(LAST, 12), {
			{ kind = "Mesh", steps = SWEEP, shape = "Clean", dur = 0.2, spin = 72, scale = { 0.84, 0.98 }, flat = 0.8, color = DARK, material = Enum.Material.SmoothPlastic, trans = { 0.4, 0.6, 1 }, offset = V(0, -0.12, 0) },
			{ kind = "Mesh", steps = SWEEP, shape = "Core", dur = 0.14, spin = 64, scale = { 0.86, 0.96 }, color = { CORE, VIOLET, DEEP }, trans = { 0, 0.15, 1 } },
			{ kind = "Trail", life = 0.1, brightness = 2, emission = 0.3, color = col(CORE, VIOLET, DEEP), trans = num(0.2, 1) },
			halo({ 1 }, 0.035, 6.5, 2.1), halo(RISE, 0.035, 6.5, 2.4),
			halo(LAST, 0.03, 6, 2.6), halo(LAST, 0.06, 9, 2), halo(LAST, 0.09, 12, 1.4),
		}),
		impact = Beats.join({
			spark({ 1 }, 1.9), spark(SWEEP, 2.2), spark(RISE, 2.4), spark(LAST, 3.2),
			{ kind = "Beam", steps = SWEEP, at = AFTER, mode = "radial", count = 4, length = 3.4, inner = 0.6, width = 0.24, dur = 0.12, color = VIOLET },
			{ kind = "Light", at = AFTER, color = VIOLET, brightness = { 2.6, 0 }, range = { 8, 11 }, dur = 0.15 },
			{ kind = "Mesh", steps = SWEEP, at = AFTER, shape = "Needle", frame = "impact", rot = V(90, 6, 0), dur = 0.13, scale = { 2, 3.6 }, color = { CORE, VIOLET }, trans = { 0, 0, 1 } },
			{ kind = "Sound", steps = THRUST, sound = "SFX_Hit", pitch = 1.5, pitchPerStep = 0.04, volume = 0.65 },
			{ kind = "Sound", steps = SWEEP, sound = "SFX_Hit", pitch = 1.1, volume = 0.65 },
			{ kind = "Sound", steps = LAST, sound = "SFX_Hit_Heavy", pitch = 0.9, jitter = 0.03, volume = 0.95 },
			{ kind = "Sound", steps = LAST, at = AFTER, sound = "SFX_Lanza_Punta", pitch = 1.9, jitter = 0.03, volume = 0.4 },
		},
			through({ 1 }, AFTER, 6, 0.13), through(RISE, AFTER, 7, 0.14), through(LAST, AFTER, 14, 0.24),
			{ cone({ 1 }, 7, 44, 0.45), cone(SWEEP, 6, 30, 0.45), cone(RISE, 9, 48, 0.5), cone(LAST, 20, 80, 0.7) }),
		ground = {
			-- Un surco recto por debajo de la punta, y el polvo que arrastra detrás.
			{ kind = "Mesh", at = AFTER, shape = "Needle", frame = "ground", rot = V(0, 90, 0), offset = V(0, 0.02, -2), dur = 1.1, hold = 0.5, scale = { 4, 7 }, flat = 0.2, color = DARK, material = Enum.Material.SmoothPlastic, trans = { 0.15, 1 } },
			{ kind = "Mesh", at = AFTER, shape = "Needle", frame = "ground", rot = V(0, 90, 0), offset = V(0, 0.08, -2), dur = 0.45, scale = { 3, 6.4 }, flat = 0.2, color = { CORE, VIOLET, DEEP }, trans = { 0, 0.2, 1 } },
			{ kind = "Emit", at = AFTER, frame = "ground", offset = V(0, 0.4, -1), texture = "TX_Dust_4x4", count = 12, props = { Lifetime = range(0.35, 0.65), Speed = range(14, 40), Drag = 5, EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(12, 8), Rotation = range(-180, 180), Size = num(1, 3, 3.6), Transparency = num(0.4, 0.65, 1), Color = col(DUST, hex("#5a5666")), LightInfluence = 1 } },
			{ kind = "Debris", at = AFTER, floor = true, count = 8, speed = 16, up = 18, size = 0.45, dur = 1.3 },
		},
		linger = {
			{ kind = "Emit", tier = 2, onWhiff = true, frame = "swing", offset = V(0, 0, -6), texture = "TX_Wisp", count = 1, props = { Lifetime = range(0.18, 0.3), Speed = range(2, 4), SpreadAngle = Vector2.new(40, 40), Rotation = range(-180, 180), Size = num(1.2, 2.4), Transparency = num(0.8, 1), Color = col(VIOLET, DEEP) } },
		},
		climax = Beats.join(through(nil, 0, 11, 0.18), {
			-- El eco de la estocada lo alcanza en el aire.
			{ kind = "Mesh", shape = "Ring", frame = "impact", rot = V(90, 0, 0), dur = 0.2, scale = { 0.8, 3 }, color = { CORE, VIOLET, DEEP }, trans = { 0.1, 0.4, 1 } },
			cone(nil, 9, 50, 0.5),
			{ kind = "Sound", sound = "SFX_Lanza_Punta", pitch = 1.7, jitter = 0.03, volume = 0.4 },
		}),
	},
	climaxAt = 0.32,
	camera = {
		light = { shake = 0.36, decay = 0.13, roughness = 20, hitstopScale = 1, fov = 0, frames = {} },
		finisher = {
			shake = 0.62, decay = 0.24, roughness = 17, hitstopScale = 1, fov = -7,
			frames = {
				{ dur = 0.034, contrast = 1.6, saturation = -1, fill = hex("#000000"), outline = VIOLET },
			},
		},
		climax = { shake = 0.32, decay = 0.15, roughness = 20, hitstopScale = 0, fov = -2, frames = {} },
	},
}
