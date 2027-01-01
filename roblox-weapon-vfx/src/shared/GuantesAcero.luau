--!strict
-- Los GUANTES con la skin Acero: golpe seco de cómic. Nada de filos: anillos que se aplastan contra el
-- rival, una estrella corta en el contacto y aire empujado. Color oro con sombra roja oscura.
--   contacto   la estrella, pequeña
--   +0,04 s    (ya pasado el hitstop) el anillo de cara al puño, rayas cortas y sudor que salta
--   remate     tres anillos en fila y el aire que lo atraviesa
-- Tope de tamaño: 5 studs en el golpe 1, 6 en el 2, 7 en el 3 y 12 en el remate.

local Beats = require(script.Parent.Beats)
local C = require(script.Parent.Curves)
local num, col, hex, range = C.num, C.col, C.hex, C.range

local CORE, GOLD, DEEP = hex("#fff8da"), hex("#ffc62b"), hex("#d8480f")
local DARK, DUST = hex("#2a0808"), hex("#a8a099")
local AFTER = 0.04 -- lo que lleve esto sale al soltarse el hitstop
local V = Vector3.new

local function star(steps: { number }, size: number): any
	return { kind = "Emit", steps = steps, texture = "TX_Impact_Spiky", props = { Lifetime = range(0.08), Speed = range(0), Rotation = range(-180, 180), Size = num(size * 0.5, size), Transparency = num(0, 0.1), Color = col(CORE, GOLD), Brightness = 2, LightEmission = 0.3, ZOffset = 1 } }
end

-- Anillo de cara al golpe. go: cuánto viaja hacia delante. tilt: inclinación si el puño no va recto.
local function ring(steps: { number }?, at: number, size: number, go: number, tilt: number?, spin: number?): { any }
	local rot = V(90 + (tilt or 0), 0, spin or 0)
	return {
		{ kind = "Mesh", steps = steps, at = at, shape = "Ring", frame = "impact", rot = rot, offset = V(0, 0, -go - 0.15), dur = 0.24, scale = { size * 0.2, size * 0.46 }, color = DARK, material = Enum.Material.SmoothPlastic, trans = { 0.25, 0.5, 1 } },
		{ kind = "Mesh", steps = steps, at = at, shape = "Ring", frame = "impact", rot = rot, offset = V(0, 0, -go), dur = 0.17, scale = { size * 0.14, size * 0.5 }, color = { CORE, GOLD, DEEP }, trans = { 0, 0.15, 1 } },
	}
end

local function sweat(steps: { number }, count: number, speed: number, direction: Enum.NormalId): any
	return { kind = "Emit", steps = steps, at = AFTER, texture = "TX_Shard", count = count, props = { Lifetime = range(0.16, 0.34), Speed = range(speed * 0.4, speed), Drag = 4, EmissionDirection = direction, SpreadAngle = Vector2.new(34, 34), Acceleration = V(0, -40, 0), Orientation = Enum.ParticleOrientation.VelocityParallel, Size = num(0.5, 0.1), Transparency = num(0, 0, 1), Color = col(CORE, GOLD, DEEP), LightEmission = 0.4, Brightness = 2 } }
end

-- Aire que empuja el puño recto.
local function streak(steps: { number }, size: number): any
	return { kind = "Mesh", steps = steps, shape = "Needle", frame = "swing", rot = V(0, 90, 0), offset = V(0, 0, -size * 0.4), travel = V(size * 0.12, 0, 0), dur = 0.13, scale = { size * 0.3, size * 0.42 }, flat = { 12, 3 }, color = { CORE, GOLD, DEEP }, trans = { 0.15, 0.3, 1 } }
end

local JAB, HOOK, UPPER, LAST, CURVED, LIGHT = { 1 }, { 2 }, { 3 }, { 4 }, { 2, 3 }, { 1, 2, 3 }

return {
	glow = GOLD,
	phases = {
		anticipation = {
			{ kind = "Sound", steps = LIGHT, sound = "SFX_Guante_Aire", at = 0.1, pitch = 1.25, pitchPerStep = -0.12, jitter = 0.05, volume = 0.45 },
			{ kind = "Sound", steps = LAST, sound = "SFX_Guante_Aire", at = 0.12, pitch = 0.7, jitter = 0.03, volume = 0.8 },
			-- Salta: polvo en el sitio que deja y el puño que brilla atrás.
			{ kind = "Emit", steps = LAST, at = 0.03, frame = "root", offset = V(0.3, -2.7, 0.6), texture = "TX_Dust_4x4", count = 7, props = { Lifetime = range(0.25, 0.45), Speed = range(10, 18), Drag = 6, EmissionDirection = Enum.NormalId.Back, SpreadAngle = Vector2.new(50, 12), Rotation = range(-180, 180), Size = num(0.8, 2.6), Transparency = num(0.45, 0.65, 1), Color = col(DUST, DUST), LightInfluence = 1 } },
			{ kind = "Emit", steps = LAST, at = 0.08, frame = "root", offset = V(1.5, 1.9, 1.4), texture = "TX_Flare4", props = { Lifetime = range(0.11), Speed = range(0), Rotation = range(0, 20), Size = num(0.4, 3, 0.2), Color = col(CORE, GOLD), LightEmission = 1, Brightness = 3, ZOffset = 2 } },
		},
		slash = {
			streak(JAB, 5), streak(LAST, 8),
			{ kind = "Mesh", steps = CURVED, shape = "Clean", dur = 0.18, spin = 60, scale = { 0.8, 0.95 }, color = DARK, material = Enum.Material.SmoothPlastic, trans = { 0.45, 0.65, 1 }, offset = V(0, -0.12, 0) },
			{ kind = "Mesh", steps = CURVED, shape = "Brush", dur = 0.14, spin = 56, scale = { 0.8, 0.92 }, color = { CORE, GOLD, DEEP }, trans = { 0.05, 0.2, 1 } },
		},
		impact = Beats.join({
			star(JAB, 1.9), star(CURVED, 2.6), star(LAST, 3.4),
			{ kind = "Beam", steps = LIGHT, at = AFTER, mode = "radial", count = 5, length = 2.6, inner = 0.7, width = 0.3, dur = 0.12, color = GOLD },
			{ kind = "Beam", steps = LAST, at = AFTER, mode = "radial", count = 8, length = 6, inner = 1.2, width = 0.5, dur = 0.16, color = GOLD },
			{ kind = "Light", at = AFTER, color = GOLD, brightness = { 2.6, 0 }, range = { 8, 11 }, dur = 0.15 },
			sweat(JAB, 5, 30, Enum.NormalId.Front), sweat(HOOK, 8, 36, Enum.NormalId.Left), sweat(UPPER, 9, 40, Enum.NormalId.Top), sweat(LAST, 18, 70, Enum.NormalId.Front),
			{ kind = "Sound", steps = LIGHT, sound = "SFX_Guante_Golpe", pitch = 1.35, pitchPerStep = -0.1, jitter = 0.04, volume = 0.8 },
			{ kind = "Sound", steps = LAST, sound = "SFX_Guante_Golpe", pitch = 0.72, jitter = 0.03, volume = 1 },
		},
			ring(JAB, AFTER, 4.4, 0.4), ring(HOOK, AFTER, 5.4, 0.2, 0, 50), ring(UPPER, AFTER, 6, 0.2, -60),
			ring(LAST, AFTER, 6.5, 0.4), ring(LAST, AFTER + 0.035, 9.5, 2.4), ring(LAST, AFTER + 0.07, 12, 4.6)),
		ground = {
			{ kind = "Mesh", at = AFTER, shape = "Ring", frame = "ground", dur = 0.26, scale = { 1.5, 5.5 }, color = { GOLD, DEEP }, trans = { 0.3, 1 } },
			{ kind = "Emit", at = AFTER, frame = "ground", offset = V(0, 0.4, 0), ring = 1.5, texture = "TX_Dust_4x4", count = 14, props = { Lifetime = range(0.35, 0.65), Speed = range(14, 30), Drag = 5, EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(24, 8), Rotation = range(-180, 180), Size = num(1, 3, 3.8), Transparency = num(0.4, 0.65, 1), Color = col(DUST, hex("#5f5750")), LightInfluence = 1 } },
			{ kind = "Debris", at = AFTER, floor = true, count = 8, speed = 18, up = 20, size = 0.45, dur = 1.3 },
		},
		linger = {
			{ kind = "Emit", tier = 2, onWhiff = true, frame = "swing", offset = V(0, 0, -3), texture = "TX_Wisp", count = 1, props = { Lifetime = range(0.16, 0.28), Speed = range(2, 4), SpreadAngle = Vector2.new(40, 40), Rotation = range(-180, 180), Size = num(1, 2.2), Transparency = num(0.8, 1), Color = col(DUST, DUST) } },
		},
		climax = Beats.join(ring(nil, 0, 8, 0), {
			-- El golpe le llega otra vez, ya en el aire: un eco y estrellitas.
			{ kind = "Emit", texture = "TX_Flare4", count = 5, props = { Lifetime = range(0.3, 0.5), Speed = range(8, 16), Drag = 4, SpreadAngle = Vector2.new(180, 180), Rotation = range(-40, 40), Size = num(0.3, 1.1, 0), Color = col(CORE, GOLD), LightEmission = 1, Brightness = 3, ZOffset = 1 } },
			{ kind = "Sound", sound = "SFX_Guante_Golpe", pitch = 1.1, jitter = 0.03, volume = 0.5 },
		}),
	},
	climaxAt = 0.3,
	camera = {
		light = { shake = 0.34, decay = 0.12, roughness = 22, hitstopScale = 1, fov = 0, frames = {} },
		finisher = {
			shake = 0.75, decay = 0.26, roughness = 16, hitstopScale = 1, fov = -7,
			frames = {
				{ dur = 0.034, contrast = 1.6, saturation = -1, fill = hex("#000000"), outline = GOLD },
			},
		},
		climax = { shake = 0.3, decay = 0.14, roughness = 20, hitstopScale = 0, fov = -2, frames = {} },
	},
}
