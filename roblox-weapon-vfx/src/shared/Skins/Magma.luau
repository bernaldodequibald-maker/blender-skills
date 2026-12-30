--!strict
-- MAGMA. Gramática: TIENE PESO. Núcleo líquido bajo placas de costra que se despegan y
-- caen; el calor siempre sube y la materia siempre baja. Rompe el suelo y lo deja
-- brillando mientras se enfría. Los golpes duran más y la cámara se mueve lento.

local C = require(script.Parent.Parent.Curves)
local num, col, hex, range = C.num, C.col, C.hex, C.range

local CORE = hex("#fff0b0")
local HOT = hex("#ffa21f")
local LAVA = hex("#ff4a0a")
local EMBER = hex("#a11802")
local CRUST = hex("#241a18")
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
		slash = {
			{ kind = "Mesh", shape = "Clean", dur = 0.34, spin = 45, scale = { 0.94, 1 }, color = { CORE, HOT, LAVA, EMBER }, trans = { 0, 0, 0.2, 1 } },
			-- La costra monta sobre el núcleo y luego se desploma.
			{ kind = "Mesh", shape = "Crust", dur = 0.5, spin = 45, hold = 0.3, scale = { 0.96, 1.05 }, move = Vector3.new(0, -5, 0), material = BASALT, color = { CRUST, CRUST }, trans = { 0, 0, 0.3, 1 } },
			{ kind = "Emit", along = 5, texture = "TX_Ember", count = 20, props = { Lifetime = range(0.5, 1), Speed = range(5, 14), Drag = 3, EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(35, 35), Acceleration = Vector3.new(0, 12, 0), Size = num(0.5, 0.35, 0), Color = col(CORE, HOT, EMBER), Brightness = 7 } },
			{ kind = "Debris", tier = 2, at = 0.08, frame = "swing", offset = Vector3.new(0, 0, -5), count = 7, speed = 9, up = 6, size = 0.4, dur = 0.9, material = Enum.Material.Neon, color = { HOT, LAVA } },
		},
		impact = {
			{ kind = "Emit", texture = "TX_Impact_Spiky", props = { Lifetime = range(0.1), Speed = range(0), Rotation = range(-180, 180), Size = num(5, 9), Transparency = num(0, 0, 1), Color = col(CORE, HOT), Brightness = 8, ZOffset = 2 } },
			{ kind = "Emit", at = 0.02, texture = "TX_Fire_4x4", count = 5, props = { Lifetime = range(0.35, 0.55), Speed = range(8, 16), Drag = 5, SpreadAngle = Vector2.new(70, 70), Acceleration = Vector3.new(0, 18, 0), Rotation = range(-30, 30), Size = num(3, 6, 5), Transparency = num(0, 0.1, 1), Color = col(CORE, HOT, LAVA, CRUST), Brightness = 4 } },
			-- Onda de calor: el vidrio refracta lo que hay detrás (según calidad gráfica).
			{ kind = "Mesh", tier = 3, shape = "Ring", rot = Vector3.new(90, 0, 0), dur = 0.4, scale = { 1, 8 }, material = Enum.Material.Glass, color = hex("#ffd9b0"), trans = { 0.82, 1 } },
			{ kind = "Debris", at = 0.02, frame = "impact", count = 8, speed = 14, up = 26, size = 0.5, dur = 1.1, material = Enum.Material.Neon, color = { HOT, EMBER } },
			{ kind = "Light", color = HOT, brightness = { 9, 0 }, range = { 10, 26 }, dur = 0.45 },
			{ kind = "Sound", sound = "SFX_Hit_Heavy", pitch = 0.7, volume = 0.9 },
			{ kind = "Sound", sound = "SFX_Magma_Burst", only = "finisher" },
		},
		ground = {
			{ kind = "Cracks", branches = 8, nodes = 5, length = 12, width = 0.75, dur = 3.2, color = { CORE, HOT, LAVA, EMBER, CRUST }, trans = { 0, 0, 0, 0.1, 1 } },
			{ kind = "Crater", at = 0.03, count = 15, radius = 5.5, size = 2.8, tilt = 42, hold = 2.8 },
			{ kind = "Debris", at = 0.03, floor = true, count = 14, speed = 17, up = 42, size = 1, dur = 1.8 },
			{ kind = "Emit", at = 0.02, frame = "ground", texture = "TX_Fire_4x4", count = 10, props = { Lifetime = range(0.45, 0.8), Speed = range(18, 40), Drag = 4, EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(24, 24), Rotation = range(-20, 20), Size = num(3, 8, 7), Transparency = num(0, 0.1, 1), Color = col(CORE, HOT, LAVA, CRUST), Brightness = 4 } },
			{ kind = "Emit", at = 0.1, tier = 2, frame = "ground", texture = "TX_Dust_4x4", count = 8, props = { Lifetime = range(1.2, 2), Speed = range(6, 14), Drag = 2, EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(40, 40), Rotation = range(-180, 180), RotSpeed = range(-20, 20), Size = num(4, 9, 11), Transparency = num(0.35, 0.55, 1), Color = col(LAVA, hex("#5b4038"), hex("#3a3432")), LightInfluence = 0.6, ZOffset = -1 } },
			{ kind = "Decal", texture = "TX_Decal_Scorch", scale = { 9, 14 }, color = hex("#0d0705"), dur = 5 },
			{ kind = "Sound", sound = "SFX_Magma_Sizzle", at = 0.3, dur = 3 },
		},
		linger = {
			-- Las brasas siguen subiendo cuando ya no queda nada del golpe.
			{ kind = "Emit", onWhiff = true, frame = "swing", offset = Vector3.new(0, 0, -5), texture = "TX_Ember", count = 9, over = 0.4, props = { Lifetime = range(0.7, 1.3), Speed = range(1, 4), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(70, 70), Acceleration = Vector3.new(0, 7, 0), Size = num(0.32, 0.22, 0), Color = col(HOT, LAVA, EMBER), Brightness = 5 } },
		},
	},
	camera = {
		light = { shake = 0.42, roughness = 9, hitstopScale = 1.2, fov = -4, frames = {} },
		finisher = {
			shake = 1, roughness = 7, hitstopScale = 1.3, fov = -9,
			frames = {
				{ dur = 0.034, contrast = 2, tint = hex("#ff8a3a"), fill = hex("#120403"), outline = CORE },
				{ dur = 0.05, brightness = 0.45, contrast = 0.4, tint = hex("#ffd28a"), fill = CORE, outline = LAVA },
			},
			vignette = 0.5, vignetteColor = hex("#5a1200"),
		},
	},
}
