--!strict
-- La GUADAÑA con la skin Acero: luna de sangre. Medias lunas largas color carmesí, y la cadena (client/Arms)
-- que es de verdad: aquí solo se pintan el silbido, el enganche y el tirón. Orden de cada golpe:
--   contacto   una chispa pequeña
--   +0,04 s    (ya pasado el hitstop) la línea de la siega; en el golpe 3, rayas que vienen HACIA ti
--   remate     la hoja se clava: grieta recta, losa rota y, tarde, una luna sobre la víctima
-- Tope de tamaño: 7 studs en los golpes 1 y 2, 8 en el 3 y 15 en el remate.

local Beats = require(script.Parent.Beats)
local C = require(script.Parent.Curves)
local num, col, hex, range = C.num, C.col, C.hex, C.range

local CORE, BLOOD, DEEP = hex("#ffeaea"), hex("#ff2d4f"), hex("#8c0a2c")
local DARK, DUST, STONE = hex("#14060c"), hex("#9a9196"), hex("#565057")
local AFTER = 0.04 -- lo que lleve esto sale al soltarse el hitstop
local V = Vector3.new

local function reap(steps: { number }, roll: number, size: number, dur: number): { any }
	return {
		{ kind = "Mesh", steps = steps, at = AFTER, shape = "Needle", frame = "impact", rot = V(90, roll, 0), offset = V(0, 0, -0.3), dur = dur * 1.6, scale = { size * 0.44, size * 0.56 }, flat = 4, color = DARK, material = Enum.Material.SmoothPlastic, trans = { 0.1, 0.35, 1 } },
		{ kind = "Mesh", steps = steps, at = AFTER, shape = "Needle", frame = "impact", rot = V(90, roll, 0), dur = dur, scale = { size * 0.3, size * 0.52 }, flat = 2, color = { CORE, BLOOD }, trans = { 0, 0, 1 } },
	}
end

local function spark(steps: { number }, size: number): any
	return { kind = "Emit", steps = steps, texture = "TX_Impact_Spiky", props = { Lifetime = range(0.07), Speed = range(0), Rotation = range(-180, 180), Size = num(size * 0.6, size), Transparency = num(0, 0.2), Color = col(CORE, BLOOD), Brightness = 2, LightEmission = 0.3, ZOffset = 1 } }
end

local function shards(steps: { number }, count: number, speed: number, direction: Enum.NormalId): any
	return { kind = "Emit", steps = steps, at = AFTER, texture = "TX_Shard", count = count, props = { Lifetime = range(0.16, 0.36), Speed = range(speed * 0.5, speed), Drag = 4, EmissionDirection = direction, SpreadAngle = Vector2.new(30, 30), Acceleration = V(0, -30, 0), Orientation = Enum.ParticleOrientation.VelocityParallel, Size = num(0.6, 0.1), Transparency = num(0, 0, 1), Color = col(CORE, BLOOD, DEEP), LightEmission = 0.5, Brightness = 2 } }
end

local REAP, HOOK, LAST, ARCS = { 1, 2 }, { 3 }, { 4 }, { 1, 2, 4 }

return {
	glow = BLOOD,
	phases = {
		anticipation = {
			{ kind = "Sound", steps = REAP, sound = "SFX_Guadana_Siega", at = 0.1, pitch = 1.15, pitchPerStep = -0.08, jitter = 0.04, volume = 0.55 },
			{ kind = "Sound", steps = HOOK, sound = "SFX_Guadana_Cadena", at = 0.09, pitch = 1.6, jitter = 0.04, volume = 0.6 },
			-- La voltea: se oye girar la cadena antes de verla caer.
			{ kind = "Sound", steps = LAST, sound = "SFX_Guadana_Cadena", at = 0.02, pitch = 1.1, jitter = 0.03, volume = 0.6 },
			{ kind = "Sound", steps = LAST, sound = "SFX_Guadana_Siega", at = 0.13, pitch = 0.72, jitter = 0.03, volume = 0.85 },
			{ kind = "Mesh", steps = LAST, at = 0.02, shape = "ThinRing", frame = "root", offset = V(0.6, 2.8, 0.4), rot = V(-16, 0, 0), dur = 0.2, scale = { 2, 4.4 }, color = { BLOOD, DEEP }, trans = { 0.5, 0.35, 1 } },
		},
		slash = {
			{ kind = "Mesh", steps = ARCS, shape = "Clean", dur = 0.26, spin = 74, scale = { 0.84, 1 }, color = DARK, material = Enum.Material.SmoothPlastic, trans = { 0.3, 0.5, 1 }, offset = V(0, -0.14, 0) },
			{ kind = "Mesh", steps = ARCS, shape = "Core", dur = 0.17, spin = 68, scale = { 0.86, 0.97 }, color = { CORE, BLOOD, DEEP }, trans = { 0, 0.15, 1 } },
			{ kind = "Trail", life = 0.12, brightness = 2, emission = 0.3, color = col(CORE, BLOOD, DEEP), trans = num(0.25, 1) },
			-- Por donde pasa la hoja lanzada.
			{ kind = "Mesh", steps = HOOK, shape = "Needle", frame = "swing", rot = V(0, 90, 0), offset = V(0, 0.2, -7), travel = V(1.2, 0, 0), dur = 0.17, scale = { 3.4, 5 }, flat = { 7, 2 }, color = { CORE, BLOOD, DEEP }, trans = { 0.05, 0.2, 1 } },
			{ kind = "Mesh", steps = HOOK, at = 0.03, shape = "Ring", frame = "swing", rot = V(90, 0, 0), offset = V(0, 0.2, -6.5), dur = 0.16, scale = { 0.6, 2.2 }, color = { CORE, BLOOD, DEEP }, trans = { 0.15, 0.4, 1 } },
		},
		impact = Beats.join({
			spark(REAP, 2.2), spark(HOOK, 2.6), spark(LAST, 3.4),
			{ kind = "Light", at = AFTER, color = BLOOD, brightness = { 2.6, 0 }, range = { 8, 12 }, dur = 0.16 },
			shards({ 1 }, 7, 36, Enum.NormalId.Left), shards({ 2 }, 7, 36, Enum.NormalId.Right), shards(HOOK, 9, 40, Enum.NormalId.Back), shards(LAST, 18, 60, Enum.NormalId.Front),
			-- El tirón: rayas que salen de él hacia el que pega.
			{ kind = "Mesh", steps = HOOK, at = AFTER + 0.02, shape = "Needle", frame = "impact", rot = V(0, 90, 0), offset = V(0.5, 0.5, 0.6), travel = V(-2.6, 0, 0), dur = 0.2, scale = { 1, 2 }, color = { CORE, BLOOD }, trans = { 0.1, 0.3, 1 } },
			{ kind = "Mesh", steps = HOOK, at = AFTER + 0.04, shape = "Needle", frame = "impact", rot = V(0, 90, 0), offset = V(-0.6, -0.4, 0.6), travel = V(-2.6, 0, 0), dur = 0.2, scale = { 1, 1.7 }, color = { CORE, BLOOD }, trans = { 0.1, 0.3, 1 } },
			{ kind = "Mesh", steps = HOOK, at = AFTER, shape = "Ring", frame = "impact", rot = V(90, 0, 0), dur = 0.18, scale = { 2.6, 0.6 }, color = { BLOOD, CORE }, trans = { 0.3, 0.1, 1 } },
			{ kind = "Sound", steps = REAP, sound = "SFX_Hit", pitch = 1.15, pitchPerStep = -0.05, volume = 0.65 },
			{ kind = "Sound", steps = HOOK, sound = "SFX_Hit", pitch = 0.9, volume = 0.75 },
			{ kind = "Sound", steps = LAST, sound = "SFX_Hit_Heavy", pitch = 0.75, jitter = 0.03, volume = 1 },
		},
			reap({ 1 }, 14, 7, 0.15), reap({ 2 }, 25, 7, 0.15), reap(LAST, 88, 11, 0.2)),
		ground = {
			{ kind = "Cuts", at = AFTER, count = 1, length = 17, width = 0.6, every = 0.03, dur = 1, color = { CORE, BLOOD, DARK } },
			{ kind = "Crater", at = AFTER, count = 9, radius = 2.8, size = 1.1, tilt = 36, hold = 1.8 },
			{ kind = "Mesh", at = AFTER, shape = "Ring", frame = "ground", dur = 0.28, scale = { 2, 7 }, color = { BLOOD, DEEP }, trans = { 0.25, 1 } },
			{ kind = "Debris", at = AFTER, floor = true, count = 12, speed = 20, up = 26, size = 0.6, dur = 1.6 },
			{ kind = "Emit", at = AFTER, frame = "ground", offset = V(0, 0.5, 0), ring = 2.4, texture = "TX_Dust_4x4", count = 16, props = { Lifetime = range(0.4, 0.75), Speed = range(14, 28), Drag = 5, EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(22, 8), Rotation = range(-180, 180), Size = num(1.4, 3.6, 4.4), Transparency = num(0.35, 0.6, 1), Color = col(DUST, STONE), LightInfluence = 1 } },
		},
		linger = {
			{ kind = "Emit", tier = 2, onWhiff = true, frame = "swing", offset = V(0, 0, -5.5), texture = "TX_Wisp", count = 2, props = { Lifetime = range(0.2, 0.34), Speed = range(2, 4), SpreadAngle = Vector2.new(50, 50), Rotation = range(-180, 180), Size = num(1.4, 2.8), Transparency = num(0.8, 1), Color = col(BLOOD, DEEP) } },
		},
		climax = {
			-- La luna se cierra sobre él en el aire.
			{ kind = "Mesh", shape = "ThinRing", frame = "impact", rot = V(90, 0, 0), dur = 0.3, scale = { 4.2, 3 }, color = { DEEP, BLOOD }, trans = { 0.5, 0.2, 1 } },
			{ kind = "Mesh", at = 0.05, shape = "Needle", frame = "impact", rot = V(90, 40, 0), dur = 0.2, scale = { 2.4, 5 }, flat = 2, color = { CORE, BLOOD }, trans = { 0, 0, 1 } },
			{ kind = "Mesh", at = 0.1, shape = "Needle", frame = "impact", rot = V(90, -40, 0), dur = 0.2, scale = { 2.4, 5 }, flat = 2, color = { CORE, BLOOD }, trans = { 0, 0, 1 } },
			{ kind = "Sound", sound = "SFX_Guadana_Siega", pitch = 1.5, jitter = 0.03, volume = 0.5 },
		},
	},
	climaxAt = 0.34,
	camera = {
		light = { shake = 0.4, decay = 0.14, roughness = 18, hitstopScale = 1, fov = 0, frames = {} },
		finisher = {
			shake = 0.78, decay = 0.28, roughness = 13, hitstopScale = 1, fov = -7,
			frames = {
				{ dur = 0.034, contrast = 1.6, saturation = -1, fill = hex("#000000"), outline = BLOOD },
			},
		},
		climax = { shake = 0.32, decay = 0.15, roughness = 18, hitstopScale = 0, fov = -2, frames = {} },
	},
}
