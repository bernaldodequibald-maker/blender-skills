--!strict
-- La ESPADA con la skin Acero: cortes limpios. Un filo azul acero con sombra casi negra detrás; el blanco
-- solo es el corazón del corte. Orden de cada golpe:
--   contacto   una chispa pequeña, para no tapar a nadie mientras todo está congelado
--   +0,04 s    (ya pasado el hitstop) la línea del corte y sus astillas
--   después    restos: esquirlas y polvo que se van rápido
-- Tope de tamaño: 6 studs en los golpes 1 y 2, 8 en el 3 y 14 en el remate.

local Beats = require(script.Parent.Beats)
local C = require(script.Parent.Curves)
local num, col, hex, range = C.num, C.col, C.hex, C.range

local CORE, BLUE, DEEP = hex("#eaf6ff"), hex("#3d9bff"), hex("#1c4fc4")
local DARK, DUST = hex("#0b1220"), hex("#8d93a0")
local AFTER = 0.04 -- el hitstop entra un cuadro después del contacto: lo que lleve esto sale al soltarse
local V = Vector3.new

-- La línea del corte sobre la víctima: fina, con el mismo ángulo que el tajo (roll de Weapons).
local function cut(steps: { number }, roll: number, size: number, dur: number): { any }
	return {
		{ kind = "Mesh", steps = steps, at = AFTER, shape = "Needle", frame = "impact", rot = V(90, roll, 0), offset = V(0, 0, -0.3), dur = dur * 1.5, scale = { size * 0.5, size * 0.62 }, color = DARK, material = Enum.Material.SmoothPlastic, trans = { 0.1, 0.3, 1 }, flat = 3 },
		{ kind = "Mesh", steps = steps, at = AFTER, shape = "Needle", frame = "impact", rot = V(90, roll, 0), dur = dur, scale = { size * 0.3, size * 0.56 }, color = { CORE, BLUE }, trans = { 0, 0, 1 } },
	}
end

local function spark(steps: { number }, size: number): any
	return { kind = "Emit", steps = steps, texture = "TX_Impact_Spiky", props = { Lifetime = range(0.07), Speed = range(0), Rotation = range(-180, 180), Size = num(size * 0.6, size), Transparency = num(0, 0.2), Color = col(CORE, BLUE), Brightness = 2, LightEmission = 0.3, ZOffset = 1 } }
end

-- Astillas que salen en el sentido del golpe y restos oscuros que caen.
local function chips(steps: { number }, count: number, speed: number, size: number): { any }
	return {
		{ kind = "Emit", steps = steps, at = AFTER, texture = "TX_Shard", count = count, props = { Lifetime = range(0.16, 0.34), Speed = range(speed * 0.5, speed), Drag = 4, EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(48, 48), Acceleration = V(0, -40, 0), Orientation = Enum.ParticleOrientation.VelocityParallel, Size = num(size, size * 0.2), Transparency = num(0, 0, 1), Color = col(CORE, BLUE, DEEP), LightEmission = 0.5, Brightness = 2 } },
		{ kind = "Emit", steps = steps, tier = 2, at = AFTER, texture = "TX_Shard", count = math.ceil(count * 0.6), props = { Lifetime = range(0.3, 0.5), Speed = range(speed * 0.3, speed * 0.7), Drag = 3, EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(70, 70), Acceleration = V(0, -60, 0), Rotation = range(-180, 180), RotSpeed = range(-400, 400), Size = num(size * 0.7, 0), Transparency = num(0, 0.2, 1), Color = col(DARK, DARK) } },
		{ kind = "Emit", steps = steps, at = AFTER + 0.02, texture = "TX_Dust_4x4", count = math.ceil(count / 3), props = { Lifetime = range(0.25, 0.45), Speed = range(5, 12), Drag = 6, SpreadAngle = Vector2.new(70, 70), Rotation = range(-180, 180), Size = num(size, size * 2.6), Transparency = num(0.5, 0.7, 1), Color = col(DUST, DUST), LightInfluence = 1 } },
	}
end

local LIGHT, ALL_LIGHT, THIRD, LAST = { 1, 2 }, { 1, 2, 3 }, { 3 }, { 4 }

return {
	glow = BLUE,
	phases = {
		anticipation = {
			{ kind = "Sound", steps = ALL_LIGHT, sound = "SFX_Espada_Corte", at = 0.1, pitch = 1.2, pitchPerStep = 0.07, jitter = 0.04, volume = 0.5 },
			{ kind = "Sound", steps = LAST, sound = "SFX_Espada_Acero", at = 0.03, pitch = 1.5, jitter = 0.03, volume = 0.3 },
			{ kind = "Sound", steps = LAST, sound = "SFX_Espada_Remate", at = 0.13, pitch = 0.9, jitter = 0.03, volume = 0.7 },
			-- Destello en la hoja durante la pausa del remate.
			{ kind = "Emit", steps = LAST, at = 0.07, frame = "root", offset = V(0.6, 3.4, 1.4), texture = "TX_Flare4", props = { Lifetime = range(0.11), Speed = range(0), Rotation = range(0, 20), Size = num(0.4, 3, 0.2), Color = col(CORE, BLUE), LightEmission = 1, Brightness = 3, ZOffset = 2 } },
		},
		slash = Beats.join({
			-- Sombra detrás, filo azul y corazón claro: el corte se lee sobre cielo y sobre suelo.
			{ kind = "Mesh", shape = "Clean", dur = 0.24, spin = 70, scale = { 0.86, 1 }, color = DARK, material = Enum.Material.SmoothPlastic, trans = { 0.45, 0.6, 1 }, offset = V(0, -0.12, 0) },
			{ kind = "Mesh", shape = "Brush", dur = 0.17, spin = 62, scale = { 0.86, 0.97 }, color = { BLUE, DEEP }, trans = { 0.1, 0.25, 1 } },
			{ kind = "Mesh", shape = "Core", dur = 0.1, spin = 62, scale = { 0.88, 0.96 }, color = CORE, trans = { 0, 0.3, 1 }, offset = V(0, 0.08, 0) },
			{ kind = "Trail", life = 0.11, brightness = 2, emission = 0.3, color = col(CORE, BLUE, DEEP), trans = num(0.2, 1) },
			{ kind = "Mesh", steps = LAST, shape = "Ring", frame = "root", offset = V(0, -2.8, 0), dur = 0.2, scale = { 3, 7 }, flat = 0.4, color = DUST, trans = { 0.4, 1 } },
		}),
		impact = Beats.join({
			spark(LIGHT, 2.2), spark(THIRD, 2.8), spark(LAST, 3.4),
			{ kind = "Beam", steps = ALL_LIGHT, at = AFTER, mode = "radial", count = 4, length = 3.4, inner = 0.6, width = 0.22, dur = 0.12, color = BLUE },
			{ kind = "Beam", steps = LAST, at = AFTER, mode = "radial", count = 7, length = 8, inner = 1, width = 0.4, dur = 0.16, color = BLUE },
			-- Remate: la sombra del corte se queda un momento y se abre una media luna que empuja hacia delante.
			{ kind = "Mesh", steps = LAST, at = AFTER, shape = "Core", frame = "impact", rot = V(0, 0, 42), offset = V(0, 0, 3), travel = V(0, 0, -5), dur = 0.24, scale = { 0.44, 0.6 }, color = { CORE, BLUE, DEEP }, trans = { 0, 0.15, 1 } },
			{ kind = "Mesh", steps = LAST, at = AFTER + 0.02, shape = "Clean", frame = "impact", rot = V(0, 0, 42), offset = V(0, -0.15, 3.4), travel = V(0, 0, -4), dur = 0.34, scale = { 0.46, 0.62 }, color = DARK, material = Enum.Material.SmoothPlastic, trans = { 0.3, 0.5, 1 } },
			{ kind = "Light", at = AFTER, color = BLUE, brightness = { 3, 0 }, range = { 9, 12 }, dur = 0.16 },
			{ kind = "Sound", steps = LIGHT, sound = "SFX_Hit", pitch = 1.35, pitchPerStep = 0.06, volume = 0.6 },
			{ kind = "Sound", steps = THIRD, sound = "SFX_Hit", pitch = 1.15, volume = 0.75 },
			{ kind = "Sound", steps = ALL_LIGHT, sound = "SFX_Espada_Acero", pitch = 2.1, pitchPerStep = 0.1, volume = 0.22 },
			{ kind = "Sound", steps = LAST, sound = "SFX_Hit_Heavy", pitch = 0.75, jitter = 0.03, volume = 0.95 },
			{ kind = "Sound", steps = LAST, sound = "SFX_Espada_Acero", pitch = 1.15, jitter = 0.03, volume = 0.4 },
		},
			cut({ 1 }, 24, 6, 0.13), cut({ 2 }, 28, 6, 0.13), cut({ 3 }, -40, 8, 0.15), cut(LAST, 42, 14, 0.22),
			chips(LIGHT, 7, 34, 0.5), chips(THIRD, 10, 40, 0.6), chips(LAST, 20, 62, 0.85)),
		ground = {
			-- El tajo llega al suelo: una raja, una onda baja y losas pequeñas. Nada que tape la recuperación.
			{ kind = "Cuts", at = AFTER, count = 2, length = 14, width = 0.4, every = 0.03, dur = 0.8, color = { CORE, BLUE, DARK } },
			{ kind = "Mesh", at = AFTER, shape = "Ring", frame = "ground", dur = 0.26, scale = { 2, 7 }, color = { BLUE, DEEP }, trans = { 0.25, 1 } },
			{ kind = "Crater", at = AFTER, count = 9, radius = 3, size = 1, tilt = 30, hold = 1.6 },
			{ kind = "Debris", at = AFTER, floor = true, count = 12, speed = 20, up = 22, size = 0.5, dur = 1.6 },
			{ kind = "Emit", at = AFTER, frame = "ground", offset = V(0, 0.5, 0), ring = 2.5, texture = "TX_Dust_4x4", count = 16, props = { Lifetime = range(0.4, 0.75), Speed = range(14, 26), Drag = 5, EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(22, 6), Rotation = range(-180, 180), Size = num(1.4, 3.6, 4.4), Transparency = num(0.35, 0.6, 1), Color = col(DUST, hex("#565c6a")), LightInfluence = 1 } },
			{ kind = "Decal", at = AFTER, texture = "TX_Decal_Cut", scale = { 6, 8 }, color = DARK, dur = 2.5 },
		},
		linger = {
			{ kind = "Emit", tier = 2, onWhiff = true, frame = "swing", offset = V(0, 0, -4.5), texture = "TX_Wisp", count = 2, props = { Lifetime = range(0.2, 0.35), Speed = range(2, 4), SpreadAngle = Vector2.new(60, 60), Rotation = range(-180, 180), Size = num(1.5, 3), Transparency = num(0.78, 1), Color = col(BLUE, DEEP) } },
		},
		climax = {
			-- El corte que llega tarde: persigue a la víctima y la parte en el aire con una sola línea.
			{ kind = "Mesh", shape = "Needle", frame = "impact", rot = V(90, -48, 0), dur = 0.3, scale = { 4, 9 }, flat = 3, color = DARK, material = Enum.Material.SmoothPlastic, trans = { 0.1, 0.3, 1 } },
			{ kind = "Mesh", shape = "Needle", frame = "impact", rot = V(90, -48, 0), dur = 0.2, scale = { 3, 8 }, color = { CORE, BLUE }, trans = { 0, 0, 1 } },
			{ kind = "Emit", at = 0.02, texture = "TX_Shard", count = 12, props = { Lifetime = range(0.2, 0.4), Speed = range(16, 40), Drag = 4, SpreadAngle = Vector2.new(180, 180), Acceleration = V(0, -40, 0), Orientation = Enum.ParticleOrientation.VelocityParallel, Size = num(0.7, 0.1), Transparency = num(0, 0, 1), Color = col(CORE, BLUE, DEEP), LightEmission = 0.5, Brightness = 2 } },
			{ kind = "Sound", sound = "SFX_Espada_Acero", pitch = 1.7, jitter = 0.03, volume = 0.35 },
		},
	},
	climaxAt = 0.34,
	camera = {
		light = { shake = 0.42, decay = 0.15, roughness = 20, hitstopScale = 1, fov = 0, frames = {} },
		finisher = {
			shake = 0.6, decay = 0.24, roughness = 16, hitstopScale = 1, fov = -7,
			frames = {
				{ dur = 0.034, contrast = 1.6, saturation = -1, fill = hex("#000000"), outline = CORE },
			},
		},
		climax = { shake = 0.35, decay = 0.15, roughness = 20, hitstopScale = 0.2, fov = -2, frames = {} },
	},
}
