--!strict
-- El HACHA con la skin Acero: peso. Una cuña ancha color brasa con sombra de hierro detrás, y piedra
-- en vez de luz: lo que se rompe es el suelo. Orden de cada golpe:
--   carga      el hacha arrastra y saca chispas del suelo (golpe 3)
--   contacto   una chispa pequeña, para no tapar a nadie mientras todo está congelado
--   +0,04 s    (ya pasado el hitstop) la cuña, cascotes y polvo
-- Tope de tamaño: 7 studs en los golpes 1 y 2, 9 en el 3 y 16 en el remate.

local Beats = require(script.Parent.Beats)
local C = require(script.Parent.Curves)
local num, col, hex, range = C.num, C.col, C.hex, C.range

local CORE, EMBER, DEEP = hex("#fff0d2"), hex("#ff8a2b"), hex("#a8380c")
local DARK, DUST, STONE = hex("#140d0a"), hex("#a39a90"), hex("#5d564f")
local AFTER = 0.04 -- lo que lleve esto sale al soltarse el hitstop
local V = Vector3.new

-- La marca del hachazo: corta y gorda, con el ángulo del tajo (roll de Weapons).
local function wedge(steps: { number }, roll: number, size: number, dur: number): { any }
	return {
		{ kind = "Mesh", steps = steps, at = AFTER, shape = "Needle", frame = "impact", rot = V(90, roll, 0), offset = V(0, 0, -0.3), dur = dur * 1.6, scale = { size * 0.42, size * 0.5 }, flat = 7, color = DARK, material = Enum.Material.SmoothPlastic, trans = { 0.1, 0.35, 1 } },
		{ kind = "Mesh", steps = steps, at = AFTER, shape = "Needle", frame = "impact", rot = V(90, roll, 0), dur = dur, scale = { size * 0.3, size * 0.44 }, flat = 3.5, color = { CORE, EMBER }, trans = { 0, 0, 1 } },
	}
end

local function spark(steps: { number }, size: number): any
	return { kind = "Emit", steps = steps, texture = "TX_Impact_Spiky", props = { Lifetime = range(0.08), Speed = range(0), Rotation = range(-180, 180), Size = num(size * 0.6, size), Transparency = num(0, 0.2), Color = col(CORE, EMBER), Brightness = 2, LightEmission = 0.3, ZOffset = 1 } }
end

-- Cascotes oscuros que pesan, pocas chispas y polvo.
local function chunks(steps: { number }, count: number, speed: number, size: number): { any }
	return {
		{ kind = "Emit", steps = steps, at = AFTER, texture = "TX_Shard", count = count, props = { Lifetime = range(0.3, 0.55), Speed = range(speed * 0.4, speed), Drag = 2, EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(50, 50), Acceleration = V(0, -90, 0), Rotation = range(-180, 180), RotSpeed = range(-300, 300), Size = num(size, size * 0.6), Transparency = num(0, 0, 1), Color = col(STONE, DARK) } },
		{ kind = "Emit", steps = steps, at = AFTER, texture = "TX_Shard", count = math.ceil(count * 0.7), props = { Lifetime = range(0.14, 0.3), Speed = range(speed * 0.6, speed * 1.2), Drag = 4, EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(40, 40), Acceleration = V(0, -50, 0), Orientation = Enum.ParticleOrientation.VelocityParallel, Size = num(size * 0.7, 0.1), Transparency = num(0, 0, 1), Color = col(CORE, EMBER, DEEP), LightEmission = 0.5, Brightness = 2 } },
		{ kind = "Emit", steps = steps, at = AFTER + 0.02, texture = "TX_Dust_4x4", count = math.ceil(count / 2), props = { Lifetime = range(0.3, 0.5), Speed = range(6, 14), Drag = 6, SpreadAngle = Vector2.new(70, 70), Rotation = range(-180, 180), Size = num(size, size * 3), Transparency = num(0.45, 0.65, 1), Color = col(DUST, STONE), LightInfluence = 1 } },
	}
end

-- Polvo que levanta el arma al pasar a ras de suelo.
local function sweepDust(steps: { number }, at: number, offset: Vector3, count: number, direction: Enum.NormalId): any
	return { kind = "Emit", steps = steps, at = at, frame = "root", offset = offset, texture = "TX_Dust_4x4", count = count, props = { Lifetime = range(0.25, 0.5), Speed = range(8, 18), Drag = 6, EmissionDirection = direction, SpreadAngle = Vector2.new(30, 14), Rotation = range(-180, 180), Size = num(0.8, 2.6), Transparency = num(0.45, 0.65, 1), Color = col(DUST, DUST), LightInfluence = 1 } }
end

local LIGHT, ALL_LIGHT, SECOND, THIRD, LAST = { 1, 2 }, { 1, 2, 3 }, { 2 }, { 3 }, { 4 }

return {
	glow = EMBER,
	phases = {
		anticipation = {
			{ kind = "Sound", steps = ALL_LIGHT, sound = "SFX_Hacha_Corte", at = 0.1, pitch = 0.95, pitchPerStep = -0.05, jitter = 0.04, volume = 0.6 },
			{ kind = "Sound", steps = LAST, sound = "SFX_Hacha_Corte", at = 0.12, pitch = 0.68, jitter = 0.03, volume = 0.85 },
			-- La hoja arrastra antes de subir.
			{ kind = "Emit", steps = THIRD, at = 0.07, frame = "root", offset = V(2.2, -2.8, 2.4), texture = "TX_Shard", count = 7, props = { Lifetime = range(0.12, 0.28), Speed = range(8, 20), Drag = 3, EmissionDirection = Enum.NormalId.Back, SpreadAngle = Vector2.new(40, 30), Acceleration = V(0, -30, 0), Orientation = Enum.ParticleOrientation.VelocityParallel, Size = num(0.4, 0.1), Transparency = num(0, 0, 1), Color = col(CORE, EMBER, DEEP), LightEmission = 0.6, Brightness = 2 } },
			{ kind = "Emit", steps = LAST, at = 0.07, frame = "root", offset = V(0.4, 3.2, 3), texture = "TX_Flare4", props = { Lifetime = range(0.12), Speed = range(0), Rotation = range(0, 20), Size = num(0.4, 3.2, 0.2), Color = col(CORE, EMBER), LightEmission = 1, Brightness = 3, ZOffset = 2 } },
		},
		slash = {
			-- Hierro detrás, brasa ancha delante y un corazón claro muy corto.
			{ kind = "Mesh", shape = "Clean", dur = 0.28, spin = 52, scale = { 0.84, 1 }, color = DARK, material = Enum.Material.SmoothPlastic, trans = { 0.3, 0.5, 1 }, offset = V(0, -0.14, 0) },
			{ kind = "Mesh", shape = "Brush", dur = 0.19, spin = 48, scale = { 0.84, 0.97 }, color = { EMBER, DEEP }, trans = { 0.05, 0.2, 1 } },
			{ kind = "Mesh", shape = "Core", dur = 0.09, spin = 48, scale = { 0.88, 0.95 }, color = CORE, trans = { 0, 0.3, 1 }, offset = V(0, 0.1, 0) },
			{ kind = "Trail", life = 0.13, brightness = 2, emission = 0.25, color = col(CORE, EMBER, DEEP), trans = num(0.25, 1) },
			sweepDust(SECOND, 0.02, V(-2.5, -2.7, -3.5), 4, Enum.NormalId.Right),
			sweepDust(SECOND, 0.05, V(1.5, -2.7, -4.5), 4, Enum.NormalId.Right),
			sweepDust(THIRD, 0, V(1.2, -2.6, -2.5), 5, Enum.NormalId.Top),
		},
		impact = Beats.join({
			spark(LIGHT, 2.4), spark(THIRD, 3), spark(LAST, 3.4),
			{ kind = "Beam", steps = ALL_LIGHT, at = AFTER, mode = "radial", count = 4, length = 3.6, inner = 0.8, width = 0.34, dur = 0.13, color = EMBER },
			{ kind = "Beam", steps = LAST, at = AFTER, mode = "radial", count = 6, length = 8, inner = 1.4, width = 0.6, dur = 0.17, color = EMBER },
			{ kind = "Light", at = AFTER, color = EMBER, brightness = { 2.6, 0 }, range = { 9, 12 }, dur = 0.16 },
			{ kind = "Sound", steps = LIGHT, sound = "SFX_Hacha_Golpe", pitch = 0.95, pitchPerStep = -0.05, volume = 0.8 },
			{ kind = "Sound", steps = THIRD, sound = "SFX_Hacha_Golpe", pitch = 0.82, volume = 0.9 },
			{ kind = "Sound", steps = LAST, sound = "SFX_Hacha_Golpe", pitch = 0.6, jitter = 0.03, volume = 1 },
		},
			wedge({ 1 }, 48, 7, 0.15), wedge({ 2 }, 10, 7, 0.15), wedge({ 3 }, -70, 9, 0.17), wedge(LAST, 84, 15, 0.22),
			chunks(LIGHT, 7, 34, 0.55), chunks(THIRD, 10, 42, 0.65), chunks(LAST, 14, 52, 0.85)),
		ground = {
			-- La losa se parte hacia delante. Nada sube por encima de la cintura delante del que pega.
			{ kind = "Cuts", at = AFTER, count = 2, length = 15, width = 0.7, every = 0.03, dur = 1, color = { CORE, EMBER, DARK } },
			{ kind = "Mesh", at = AFTER, shape = "Ring", frame = "ground", dur = 0.3, scale = { 2.5, 8 }, color = { EMBER, DEEP }, trans = { 0.25, 1 } },
			{ kind = "Crater", at = AFTER, count = 12, radius = 3.8, size = 1.5, tilt = 38, hold = 2 },
			{ kind = "Debris", at = AFTER, floor = true, count = 16, speed = 22, up = 30, size = 0.75, dur = 1.8 },
			{ kind = "Emit", at = AFTER, frame = "ground", offset = V(0, 0.5, 0), ring = 3, texture = "TX_Dust_4x4", count = 20, props = { Lifetime = range(0.45, 0.85), Speed = range(16, 30), Drag = 5, EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(22, 8), Rotation = range(-180, 180), Size = num(1.6, 4, 5), Transparency = num(0.3, 0.6, 1), Color = col(DUST, STONE), LightInfluence = 1 } },
			{ kind = "Decal", at = AFTER, texture = "TX_Decal_Cut", scale = { 7, 9 }, color = DARK, dur = 2.8 },
			{ kind = "Sound", at = AFTER, sound = "SFX_Hacha_Tierra", pitch = 0.5, jitter = 0.03, volume = 0.9 },
		},
		linger = {
			{ kind = "Emit", tier = 2, onWhiff = true, frame = "swing", offset = V(0, 0, -4.5), texture = "TX_Wisp", count = 2, props = { Lifetime = range(0.2, 0.35), Speed = range(2, 4), SpreadAngle = Vector2.new(60, 60), Rotation = range(-180, 180), Size = num(1.5, 3), Transparency = num(0.8, 1), Color = col(DUST, STONE) } },
		},
		climax = {
			-- La grieta le alcanza: el suelo salta debajo de donde va la víctima.
			{ kind = "Crater", count = 7, radius = 2.4, size = 1, tilt = 34, hold = 1.4 },
			{ kind = "Debris", floor = true, count = 9, speed = 12, up = 30, size = 0.6, dur = 1.4 },
			{ kind = "Mesh", shape = "Ring", frame = "ground", dur = 0.24, scale = { 1.5, 5 }, color = { EMBER, DEEP }, trans = { 0.3, 1 } },
			{ kind = "Emit", frame = "ground", offset = V(0, 0.4, 0), ring = 1.5, texture = "TX_Dust_4x4", count = 9, props = { Lifetime = range(0.35, 0.6), Speed = range(8, 18), Drag = 5, EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(40, 10), Rotation = range(-180, 180), Size = num(1, 3), Transparency = num(0.4, 0.65, 1), Color = col(DUST, STONE), LightInfluence = 1 } },
			{ kind = "Sound", sound = "SFX_Hacha_Tierra", pitch = 0.85, jitter = 0.03, volume = 0.6 },
		},
	},
	climaxAt = 0.34,
	camera = {
		light = { shake = 0.55, decay = 0.17, roughness = 15, hitstopScale = 1, fov = 0, frames = {} },
		finisher = {
			shake = 0.85, decay = 0.3, roughness = 12, hitstopScale = 1, fov = -7,
			frames = {
				{ dur = 0.034, contrast = 1.6, saturation = -1, fill = hex("#000000"), outline = EMBER },
			},
		},
		climax = { shake = 0.45, decay = 0.2, roughness = 13, hitstopScale = 0, fov = 0, frames = {} },
	},
}
