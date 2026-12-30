--!strict
-- ACERO (por defecto). Gramática: tajo blanco puro, aire desplazado y losas rotas.
-- Es el lenguaje base del video de referencia; las demás skins se alejan de aquí.

local C = require(script.Parent.Parent.Curves)
local num, col, hex, range = C.num, C.col, C.hex, C.range

local WHITE = hex("#ffffff")
local AIR = hex("#c9d3dc")

return {
	id = "Acero",
	displayName = "Acero",
	phases = {
		anticipation = {
			{ kind = "Sound", sound = "SFX_Swing", at = 0.03, pitch = 1, volume = 0.5 },
		},
		slash = {
			{ kind = "Mesh", shape = "Clean", dur = 0.24, spin = 60, scale = { 0.9, 1.05 }, color = AIR, trans = { 0.45, 1 } },
			{ kind = "Mesh", shape = "Core", dur = 0.17, spin = 60, scale = { 0.92, 1.05 }, color = WHITE, trans = { 0, 0.1, 1 } },
			{ kind = "Trail", tier = 2, life = 0.13, brightness = 3, color = C.col(WHITE, AIR), trans = num(0.35, 1) },
		},
		impact = {
			{ kind = "Emit", texture = "TX_Impact_Spiky", props = { Lifetime = range(0.1), Speed = range(0), Rotation = range(-180, 180), Size = num(3, 8, 9), Transparency = num(0, 0, 1), Brightness = 4, LightEmission = 0.4, ZOffset = 2 } },
			{ kind = "Beam", mode = "radial", at = 0.02, count = 5, length = 7, width = 0.5, dur = 0.14, color = WHITE },
			{ kind = "Emit", at = 0.03, texture = "TX_Dust_4x4", count = 5, props = { Lifetime = range(0.4, 0.7), Speed = range(6, 14), Drag = 6, SpreadAngle = Vector2.new(180, 180), Rotation = range(-180, 180), Size = num(2, 5), Transparency = num(0.4, 0.6, 1), Color = col(hex("#d8d8d8"), hex("#8d8d8d")), LightInfluence = 1 } },
			{ kind = "Sound", sound = "SFX_Hit", only = "light", volume = 0.7 },
			{ kind = "Sound", sound = "SFX_Hit_Heavy", only = "finisher", pitch = 0.8, volume = 0.9 },
		},
		ground = {
			{ kind = "Crater", count = 12, radius = 5, size = 2.2 },
			{ kind = "Debris", floor = true, count = 14, speed = 18, up = 32 },
			{ kind = "Mesh", shape = "Ring", frame = "ground", dur = 0.35, scale = { 2, 11 }, color = WHITE, trans = { 0.3, 1 } },
			{ kind = "Emit", tier = 2, ring = 3, texture = "TX_Dust_4x4", count = 16, frame = "ground", props = { Lifetime = range(0.6, 1), Speed = range(12, 20), Drag = 5, EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(12, 25), Rotation = range(-180, 180), Size = num(2, 6), Transparency = num(0.4, 0.6, 1), Color = col(hex("#c4c0ba"), hex("#8a8782")), LightInfluence = 1 } },
			{ kind = "Decal", texture = "TX_Decal_Cut", scale = { 8, 11 }, color = hex("#1a1a1a"), dur = 3.5 },
		},
		linger = {
			{ kind = "Emit", tier = 2, onWhiff = true, frame = "swing", offset = Vector3.new(0, 0, -5), texture = "TX_Wisp", count = 3, props = { Lifetime = range(0.3, 0.5), Speed = range(2, 5), SpreadAngle = Vector2.new(60, 60), Rotation = range(-180, 180), Size = num(2, 4), Transparency = num(0.75, 1), Color = col(AIR, AIR) } },
		},
	},
	camera = {
		light = { shake = 0.32, roughness = 16, hitstopScale = 1, fov = -3, frames = {} },
		finisher = {
			shake = 0.75, roughness = 11, hitstopScale = 1, fov = -7,
			frames = {
				{ dur = 0.034, contrast = 2.2, saturation = -1, fill = hex("#000000"), outline = WHITE },
				{ dur = 0.034, brightness = 0.7, saturation = -1, fill = WHITE, outline = hex("#000000") },
			},
		},
	},
}
