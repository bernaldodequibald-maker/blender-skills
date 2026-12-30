--!strict
-- CRISTAL. Gramática: NADA FLUYE. El tajo se solidifica en el aire, se queda quieto y
-- luego se rompe. Los golpes 1-3 dejan agujas suspendidas; el 4 las detona todas.
-- Todo son rectas y ángulos; ni humo ni curvas suaves.

local Beats = require(script.Parent.Parent.Beats)
local C = require(script.Parent.Parent.Curves)
local num, col, hex, range = C.num, C.col, C.hex, C.range

local WHITE = hex("#ffffff")
local ICE = hex("#a9ecff")
local BLUE = hex("#3fb4ff")
local MAGENTA = hex("#ff6fd8")

return {
	id = "Cristal",
	displayName = "Cristal",
	phases = {
		anticipation = {
			-- Líneas de fractura que convergen: la grieta existe antes que el golpe.
			{ kind = "Beam", mode = "radial", frame = "swing", offset = Vector3.new(0, 0, -2), count = 4, length = 4, width = 0.14, dur = 0.1, grow = { 1, 0.1 }, color = ICE },
			{ kind = "Sound", sound = "SFX_Swing", pitch = 1.45, volume = 0.35 },
			{ kind = "Sound", sound = "SFX_Cristal_Form", at = 0.04, pitchPerStep = 0.12 },
		},
		slash = Beats.join({
			-- Dispersión prismática: dos copias facetadas separadas en magenta y azul.
			{ kind = "Mesh", tier = 2, shape = "Faceted", dur = 0.14, scale = { 1.06, 1.06 }, rot = Vector3.new(0, 5, 0), color = MAGENTA, trans = { 0.5, 0.6, 1 } },
			{ kind = "Mesh", shape = "Faceted", dur = 0.16, scale = { 1, 1 }, rot = Vector3.new(0, -4, 0), color = BLUE, trans = { 0.3, 0.45, 1 } },
			-- Aparece entero, sin barrido: por eso spin = 0.
			{ kind = "Mesh", shape = "Core", dur = 0.12, scale = { 1, 1 }, color = WHITE, trans = { 0, 0, 1 } },
			{ kind = "Shards", mode = "arc", only = "light", count = 11, size = 2, hold = 1.7, suspend = true, burst = 20, color = ICE, trans = 0.35 },
			{ kind = "Shards", mode = "arc", only = "finisher", count = 18, size = 3.2, hold = 0.22, burst = 38, color = ICE, trans = 0.3 },
		}, Beats.release(ICE, hex("#123a57"))),
		impact = {
			-- Fracturas rectas que cruzan el aire en todas direcciones.
			{ kind = "Flurry", only = "finisher", at = 0.05, shape = "Faceted", count = 9, every = 0.055, radius = { 4, 8 }, needles = 0.65, spread = 2.2, spin = 0, color = { WHITE, ICE }, needleColor = { WHITE, BLUE }, dur = 0.16 },
			{ kind = "Detonate", only = "finisher", at = 0.03 },
			{ kind = "Emit", texture = "TX_Impact_Spiky", props = { Lifetime = range(0.09), Speed = range(0), Rotation = range(-180, 180), Size = num(7, 5), Transparency = num(0, 1), Color = col(WHITE, ICE), Brightness = 5, LightEmission = 0.2, ZOffset = 2 } },
			{ kind = "Beam", mode = "radial", at = 0.017, count = 7, length = 8, width = 0.55, taper = 0, dur = 0.16, grow = { 0.9, 1 }, color = col(WHITE, BLUE) },
			{ kind = "Shards", mode = "radial", at = 0.02, count = 8, size = 1.3, burst = 30, dur = 0.5, color = ICE, trans = 0.2 },
			{ kind = "Emit", at = 0.03, tier = 2, texture = "TX_Shard", count = 16, props = { Lifetime = range(0.25, 0.5), Speed = range(25, 55), Drag = 5, Acceleration = Vector3.new(0, -40, 0), SpreadAngle = Vector2.new(180, 180), Orientation = Enum.ParticleOrientation.VelocityParallel, Rotation = range(-90), Size = num(0.9, 0.7, 0), Color = col(WHITE, BLUE), Brightness = 3 } },
			{ kind = "Light", color = BLUE, brightness = { 7, 0 }, range = { 8, 18 }, dur = 0.2 },
			{ kind = "Sound", sound = "SFX_Hit", pitch = 1.5, volume = 0.5 },
			{ kind = "Sound", sound = "SFX_Cristal_Shatter", only = "finisher", at = 0.03 },
		},
		ground = Beats.join({
			{ kind = "Cracks", angular = true, branches = 7, nodes = 4, length = 10, width = 0.4, dur = 1.8, color = { WHITE, BLUE, hex("#1d5f94") }, trans = { 0, 0.1, 0.3, 1 } },
			{ kind = "Spikes", at = 0.03, count = 13, radius = 6, size = 6.5, lean = 32, hold = 1.1, color = { ICE, BLUE }, trans = 0.25 },
			{ kind = "Mesh", shape = "Polygon6", frame = "ground", dur = 0.22, scale = { 3, 10 }, color = WHITE, trans = { 0.1, 1 } },
		}, Beats.rubble(0.8)),
		linger = {
			-- Destellos puntuales que se encienden y apagan; el aire queda lleno de esquirlas.
			{ kind = "Emit", tier = 2, texture = "TX_Flare4", count = 7, over = 0.5, props = { Lifetime = range(0.12, 0.25), Speed = range(0.1), Shape = Enum.ParticleEmitterShape.Sphere, Size = num(0, 1.3, 0), LightEmission = 1, Brightness = 5, Color = col(WHITE, ICE) }, frame = "impact" },
		},
	},
	camera = {
		light = { shake = 0.25, roughness = 28, hitstopScale = 1.15, fov = -2, frames = {} },
		finisher = {
			shake = 0.7, roughness = 26, hitstopScale = 1.25, fov = -6,
			frames = {
				{ dur = 0.034, brightness = 0.55, contrast = 0.8, tint = hex("#c9f3ff"), fill = WHITE, outline = BLUE },
				{ dur = 0.034, contrast = 1.8, saturation = -0.6, tint = hex("#ffd6f4"), fill = hex("#0b2a45"), outline = ICE },
			},
		},
	},
}
