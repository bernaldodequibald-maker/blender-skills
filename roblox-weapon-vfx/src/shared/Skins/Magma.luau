--!strict
-- MAGMA. Gramática: TIENE PESO. Núcleo líquido bajo placas de costra que se despegan y
-- caen; el calor siempre sube y la materia siempre baja. Rompe el suelo y lo deja
-- brillando mientras se enfría. Los golpes duran más y la cámara se mueve lento.

local Beats = require(script.Parent.Parent.Beats)
local C = require(script.Parent.Parent.Curves)
local num, col, hex, range = C.num, C.col, C.hex, C.range

local CORE = hex("#fff0b0")
local HOT = hex("#ffa21f")
local LAVA = hex("#ff4a0a")
local EMBER = hex("#a11802")
local CRUST = hex("#241a18")
local TOP = Enum.NormalId.Top
local BASALT = Enum.Material.Basalt

return {
	id = "Magma",
	displayName = "Magma",
	phases = {
		anticipation = {
			{ kind = "Emit", frame = "swing", offset = Vector3.new(1.5, 0, -1), texture = "TX_Ember", count = 8, over = 0.1, follow = true, props = { Lifetime = range(0.3, 0.6), Speed = range(2, 6), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(50, 50), Acceleration = Vector3.new(0, 14, 0), Size = num(0.45, 0.3, 0), Color = col(CORE, HOT, EMBER), Brightness = 6 } },
			{ kind = "Light", frame = "swing", color = LAVA, brightness = { 0, 5 }, range = { 6, 11 }, dur = 0.12 },
			{ kind = "Sound", sound = "SFX_Swing_Heavy", pitch = 0.75, volume = 0.5 },
		},
		slash = Beats.join({
			{ kind = "Mesh", shape = "Clean", dur = 0.34, spin = 45, scale = { 0.94, 1 }, color = { CORE, HOT, LAVA, EMBER }, trans = { 0, 0, 0.2, 1 } },
			-- La costra monta sobre el núcleo y luego se desploma.
			{ kind = "Mesh", shape = "Crust", dur = 0.5, spin = 45, hold = 0.3, scale = { 0.96, 1.05 }, move = Vector3.new(0, -5, 0), material = BASALT, color = { CRUST, CRUST }, trans = { 0, 0, 0.3, 1 } },
			{ kind = "Emit", along = 5, texture = "TX_Ember", count = 20, props = { Lifetime = range(0.5, 1), Speed = range(5, 14), Drag = 3, EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(35, 35), Acceleration = Vector3.new(0, 12, 0), Size = num(0.5, 0.35, 0), Color = col(CORE, HOT, EMBER), Brightness = 7 } },
			{ kind = "Debris", tier = 2, at = 0.08, frame = "swing", offset = Vector3.new(0, 0, -5), count = 7, speed = 9, up = 6, size = 0.4, dur = 0.9, material = Enum.Material.Neon, color = { HOT, LAVA } },
		}, Beats.release(HOT, hex("#1c0a05"))),
		impact = Beats.join({
			{ kind = "Flurry", only = "finisher", at = 0.05, shape = "Brush", count = 11, every = 0.05, radius = { 4, 9 }, needles = 0.3, spread = 2, color = { CORE, HOT, LAVA }, ghost = LAVA, dur = 0.2 },
			{ kind = "Emit", texture = "TX_Impact_Spiky", props = { Lifetime = range(0.1), Speed = range(0), Rotation = range(-180, 180), Size = num(5, 9), Transparency = num(0, 0, 1), Color = col(CORE, HOT), Brightness = 8, ZOffset = 2 } },
			{ kind = "Emit", at = 0.02, texture = "TX_Fire_4x4", count = 5, props = { Lifetime = range(0.35, 0.55), Speed = range(8, 16), Drag = 5, SpreadAngle = Vector2.new(70, 70), Acceleration = Vector3.new(0, 18, 0), Rotation = range(-30, 30), Size = num(3, 6, 5), Transparency = num(0, 0.1, 1), Color = col(CORE, HOT, LAVA, CRUST), Brightness = 4 } },
			-- Onda de calor: el vidrio refracta lo que hay detrás (según calidad gráfica).
			{ kind = "Mesh", tier = 3, shape = "Ring", rot = Vector3.new(90, 0, 0), dur = 0.4, scale = { 1, 8 }, material = Enum.Material.Glass, color = hex("#ffd9b0"), trans = { 0.82, 1 } },
			{ kind = "Debris", at = 0.02, frame = "impact", count = 8, speed = 14, up = 26, size = 0.6, dur = 2.4, material = Enum.Material.Neon, color = { HOT, EMBER } },
			{ kind = "Light", color = HOT, brightness = { 9, 0 }, range = { 10, 26 }, dur = 0.45 },
			{ kind = "Sound", sound = "SFX_Hit_Heavy", pitch = 0.7, volume = 0.9 },
			{ kind = "Sound", sound = "SFX_Magma_Burst", only = "finisher" },
		}, Beats.strokes(CORE, LAVA, 9, 0.55), Beats.burst(CORE, HOT, 15, "finisher")),
		ground = Beats.join({
			-- Tajos al rojo que cruzan el piso: crema, naranja, rojo y se apagan (1:47 del video).
			{ kind = "Cuts", grid = 7, count = 4, length = 56, width = 1.1, every = 0.04, dur = 1.7, color = { CORE, HOT, hex("#ff2a08"), hex("#d01002"), EMBER } },
			-- Cortinas de luz que suben del piso y se deshacen.
			{ kind = "Beam", tier = 2, mode = "column", at = 0.02, count = 5, ring = 8, length = 16, width = 5.5, taper = 1, dur = 0.55, grow = { 0.7, 1 }, widthCurve = { 1, 0.7, 0 }, color = col(HOT, LAVA), brightness = 1.6, veil = 0.6 },
			-- Muro de fuego en anillo (7:12 del video).
			{ kind = "Emit", at = 0.05, over = 0.25, frame = "ground", offset = Vector3.new(0, 2, 0), ring = 7, texture = "TX_Fire_4x4", count = 40, props = { Lifetime = range(0.5, 0.95), Speed = range(6, 18), Drag = 2, EmissionDirection = TOP, SpreadAngle = Vector2.new(16, 16), Rotation = range(-12, 12), Size = num(4, 9, 8), Transparency = num(0, 0, 0.2, 1), Color = col(CORE, HOT, LAVA, EMBER), Brightness = 3, LightEmission = 0.3 } },
			{ kind = "Cracks", branches = 8, nodes = 5, length = 12, width = 0.75, dur = 3.2, color = { CORE, HOT, LAVA, EMBER, CRUST }, trans = { 0, 0, 0, 0.1, 1 } },
			{ kind = "Emit", at = 0.02, frame = "ground", texture = "TX_Fire_4x4", count = 10, props = { Lifetime = range(0.45, 0.8), Speed = range(18, 40), Drag = 4, EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(24, 24), Rotation = range(-20, 20), Size = num(3, 8, 7), Transparency = num(0, 0.1, 1), Color = col(CORE, HOT, LAVA, CRUST), Brightness = 4 } },
			{ kind = "Decal", texture = "TX_Decal_Scorch", scale = { 9, 14 }, color = hex("#0d0705"), dur = 5 },
			{ kind = "Sound", sound = "SFX_Magma_Sizzle", at = 0.3, dur = 3 },
		}, Beats.rubble(1.2), Beats.smoke(hex("#7a5a4c"), hex("#2e2827"))),
		linger = {
			-- Las brasas siguen subiendo cuando ya no queda nada del golpe.
			{ kind = "Emit", onWhiff = true, frame = "swing", offset = Vector3.new(0, 0, -5), texture = "TX_Ember", count = 9, over = 0.4, props = { Lifetime = range(0.7, 1.3), Speed = range(1, 4), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(70, 70), Acceleration = Vector3.new(0, 7, 0), Size = num(0.32, 0.22, 0), Color = col(HOT, LAVA, EMBER), Brightness = 5 } },
		},
		climax = Beats.join({
			-- Erupción: columna de fuego, bombas de lava y humo negro encima.
			{ kind = "Beam", mode = "column", even = true, count = 1, ring = 0, length = 46, width = 9, taper = 0.7, dur = 0.5, grow = { 0.5, 1 }, widthCurve = { 1, 0.6, 0 }, color = col(CORE, HOT), brightness = 3, veil = 0.15 },
			{ kind = "Emit", frame = "ground", offset = Vector3.new(0, 2, 0), over = 0.4, texture = "TX_Fire_4x4", count = 30, props = { Lifetime = range(0.5, 0.9), Speed = range(26, 70), Drag = 2, EmissionDirection = TOP, SpreadAngle = Vector2.new(9, 9), Rotation = range(-10, 10), Size = num(7, 14, 12), Transparency = num(0, 0, 0.4), Color = col(CORE, HOT, LAVA, EMBER), Brightness = 3, LightEmission = 0.4, ZOffset = 1 } },
			{ kind = "Emit", tier = 2, frame = "ground", at = 0.15, over = 0.6, offset = Vector3.new(0, 8, 0), texture = "TX_Smoke_4x4", count = 16, props = { Lifetime = range(1.2, 2.2), Speed = range(16, 34), Drag = 1.4, EmissionDirection = TOP, SpreadAngle = Vector2.new(24, 24), Rotation = range(-180, 180), RotSpeed = range(-30, 30), Size = num(7, 15, 20), Transparency = num(0.1, 0.25, 0.85), Color = col(hex("#5a2a16"), hex("#241c1b"), hex("#3a3230")), LightInfluence = 0.5, ZOffset = -2 } },
			{ kind = "Debris", frame = "ground", count = 20, speed = 34, up = 62, size = 1.1, dur = 2.6, material = Enum.Material.Neon, color = { CORE, LAVA } },
			{ kind = "Emit", over = 0.5, texture = "TX_Ember", count = 70, props = { Lifetime = range(0.8, 1.8), Speed = range(24, 70), Drag = 2, EmissionDirection = TOP, SpreadAngle = Vector2.new(60, 60), Acceleration = Vector3.new(0, -8, 0), Size = num(0.7, 0.5, 0), Color = col(CORE, HOT, LAVA), Brightness = 7, LightEmission = 0.5 } },
			{ kind = "Light", color = HOT, brightness = { 14, 0 }, range = { 18, 44 }, dur = 0.8 },
			{ kind = "Sound", sound = "SFX_Magma_Burst", pitch = 0.75, volume = 1 },
		}, Beats.burst(CORE, HOT, 24), Beats.shock(HOT, hex("#5d443a"))),
	},
	climaxAt = 0.82,
	camera = {
		light = { shake = 0.42, roughness = 9, hitstopScale = 1.2, fov = -4, frames = {} },
		finisher = {
			shake = 1, roughness = 7, hitstopScale = 1.3, fov = -9,
			frames = {
				{ dur = 0.034, contrast = 2, tint = hex("#ff8a3a"), fill = hex("#120403"), outline = CORE },
				{ dur = 0.05, brightness = 0.8, contrast = 0.4, tint = hex("#ffd28a"), fill = CORE, outline = LAVA },
			},
			vignette = 0.5, vignetteColor = hex("#5a1200"),
		},
		climax = {
			shake = 1, roughness = 8, hitstopScale = 0.7, fov = -10,
			frames = {
				{ dur = 0.067, brightness = 0.9, contrast = 0.4, tint = hex("#ffe2a0"), fill = CORE, outline = LAVA },
				{ dur = 0.034, contrast = 2, tint = hex("#ff8a3a"), fill = hex("#120403"), outline = CORE },
			},
			vignette = 0.6, vignetteColor = hex("#5a1200"),
		},
	},
}
