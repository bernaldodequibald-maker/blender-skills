--!strict
-- ORO REAL. Gramática: PRECISIÓN. Curvas perfectas, simetría exacta y ángulos iguales;
-- nada aleatorio ni sucio. Cada golpe añade un lado al sello (3, 4, 5) y el remate
-- estampa el mandala completo con pilares equidistantes. Sin escombro ni humo.

local Beats = require(script.Parent.Parent.Beats)
local C = require(script.Parent.Parent.Curves)
local num, col, hex, range = C.num, C.col, C.hex, C.range

local WHITE = hex("#fffdf2")
local GOLD = hex("#ffc93c")
local DEEP = hex("#d98a08")
local TOP = Enum.NormalId.Top
local EXPO = Enum.EasingStyle.Exponential

return {
	id = "OroReal",
	displayName = "Oro Real",
	phases = {
		anticipation = {
			{ kind = "Emit", frame = "swing", offset = Vector3.new(0, 0, -2), texture = "TX_Flare4", props = { Lifetime = range(0.12), Speed = range(0), Size = num(0, 3.2, 0), LightEmission = 1, Brightness = 7, Color = col(WHITE, GOLD), ZOffset = 2 } },
			{ kind = "Sound", sound = "SFX_Swing", pitch = 1.15, volume = 0.4 },
		},
		slash = Beats.join({
			-- Tres arcos concéntricos exactos, encendidos en cadencia.
			{ kind = "Mesh", shape = "Clean", dur = 0.22, spin = 100, ease = EXPO, scale = { 1, 1 }, color = { GOLD, DEEP }, trans = { 0.15, 0.3, 1 } },
			{ kind = "Mesh", shape = "Core", dur = 0.16, spin = 100, ease = EXPO, scale = { 1, 1 }, color = WHITE, trans = { 0, 0, 1 } },
			{ kind = "Beam", mode = "chord", at = 0.03, radius = 1.16, width = 0.16, dur = 0.24, widthCurve = { 1, 1, 0 }, color = GOLD, brightness = 4 },
			{ kind = "Beam", mode = "chord", at = 0.06, radius = 1.3, width = 0.08, dur = 0.24, widthCurve = { 1, 1, 0 }, color = WHITE, brightness = 4 },
			{ kind = "Trail", tier = 2, texture = "TX_Streak", life = 0.12, brightness = 6, emission = 0.6, color = col(WHITE, GOLD) },
		}, Beats.release(GOLD, hex("#3a2500"))),
		impact = Beats.join({
			-- La misma ráfaga, pero en abanico exacto: un corte cada 45 grados.
			{ kind = "Flurry", only = "finisher", at = 0.04, shape = "Clean", even = true, count = 8, every = 0.045, radius = { 8, 8 }, needles = 0.5, color = { WHITE, GOLD }, needleColor = WHITE, dur = 0.26, spin = 45 },
			{ kind = "Emit", texture = "TX_Flare4", props = { Lifetime = range(0.16), Speed = range(0), Size = num(10, 6, 0), LightEmission = 1, Brightness = 8, Color = col(WHITE, GOLD), ZOffset = 3 } },
			{ kind = "Mesh", shape = { "Polygon3", "Polygon4", "Polygon5", "Mandala" }, rot = Vector3.new(90, 0, 0), dur = 0.42, spin = 60, ease = EXPO, hold = 0.45, scale = { 0.6, 4.2 }, color = { WHITE, GOLD }, trans = { 0, 1 } },
			{ kind = "Beam", mode = "radial", even = true, at = 0.02, count = { 3, 4, 5, 8 }, inner = 1.5, length = 7, width = 0.35, taper = 0, dur = 0.2, turn = 90, color = col(WHITE, GOLD) },
			{ kind = "Light", color = GOLD, brightness = { 8, 0 }, range = { 8, 20 }, dur = 0.25 },
			{ kind = "Sound", sound = "SFX_Hit", pitch = 1.1, volume = 0.6 },
			{ kind = "Sound", sound = "SFX_Oro_Chime", jitter = 0.01, pitch = 1, pitchPerStep = 0.125 }, -- afinado: casi sin jitter
			{ kind = "Sound", sound = "SFX_Oro_Impact", only = "finisher", jitter = 0.01 },
		}, Beats.wind(hex("#fff0c4"), 6, "finisher"), Beats.strokes(WHITE, GOLD, 8, 0.5)),
		ground = {
			{ kind = "Cuts", even = true, count = 4, length = 32, width = 0.5, every = 0.03, dur = 1.1, color = { WHITE, GOLD, DEEP } },
			{ kind = "Mesh", shape = "Mandala", frame = "ground", dur = 1.6, spin = 90, ease = EXPO, hold = 0.6, scale = { 1, 9 }, color = { WHITE, GOLD, DEEP }, trans = { 0, 0.3, 1 } },
			{ kind = "Mesh", shape = "ThinRing", frame = "ground", at = 0.05, dur = 0.4, ease = EXPO, scale = { 3, 14 }, color = WHITE, trans = { 0, 1 } },
			{ kind = "Beam", mode = "column", even = true, at = 0.1, count = 6, ring = 8.6, length = 13, width = 0.9, taper = 0.15, dur = 0.55, grow = { 0.2, 1, 1 }, widthCurve = { 1, 0.6, 0 }, ease = EXPO, color = col(WHITE, GOLD), brightness = 3 },
			{ kind = "Beam", mode = "column", at = 0.04, even = true, count = 1, ring = 0, length = 22, width = 3.2, taper = 0.6, dur = 0.35, grow = { 0.6, 1 }, color = col(WHITE, GOLD), brightness = 3 },
		},
		linger = {
			{ kind = "Emit", texture = "TX_Square", count = 10, over = 0.2, frame = "impact", props = { Lifetime = range(0.5, 0.9), Speed = range(4, 9), Drag = 4, SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, -3, 0), Rotation = range(45), Size = num(0, 0.4, 0), LightEmission = 0.7, Brightness = 5, Color = col(WHITE, GOLD) } },
		},
		climax = Beats.join({
			-- Sentencia: baja un pilar de luz y los sellos se apilan hasta el cielo.
			{ kind = "Beam", mode = "column", even = true, count = 1, ring = 0, length = 70, width = 10, taper = 1, dur = 0.7, ease = EXPO, grow = { 1, 1 }, widthCurve = { 0.1, 1, 0.8, 0 }, color = col(WHITE, GOLD), brightness = 4 },
			{ kind = "Mesh", shape = "Mandala", frame = "ground", offset = Vector3.new(0, 0.05, 0), dur = 1.3, spin = -120, ease = EXPO, hold = 0.6, scale = { 2, 16 }, color = { WHITE, GOLD }, trans = { 0, 0.3, 1 } },
			{ kind = "Mesh", shape = "Mandala", frame = "ground", at = 0.06, offset = Vector3.new(0, 7, 0), dur = 1, spin = 120, ease = EXPO, hold = 0.55, scale = { 1, 8 }, color = { WHITE, GOLD }, trans = { 0, 0.2, 1 } },
			{ kind = "Mesh", shape = "Polygon5", frame = "ground", at = 0.12, offset = Vector3.new(0, 13, 0), dur = 0.9, spin = -120, ease = EXPO, hold = 0.5, scale = { 1, 6 }, color = { WHITE, GOLD }, trans = { 0, 0.2, 1 } },
			{ kind = "Mesh", tier = 2, shape = "ThinRing", frame = "ground", at = 0.18, offset = Vector3.new(0, 18, 0), dur = 0.8, ease = EXPO, hold = 0.5, scale = { 1, 9 }, color = GOLD, trans = { 0, 0.2, 1 } },
			{ kind = "Emit", texture = "TX_Flare4", props = { Lifetime = range(0.3), Speed = range(0), Size = num(26, 20, 0), LightEmission = 1, Brightness = 4, Color = col(WHITE, GOLD), ZOffset = 4 } },
			{ kind = "Emit", frame = "ground", ring = 7, over = 0.6, texture = "TX_Square", count = 32, props = { Lifetime = range(0.8, 1.5), Speed = range(12, 30), Drag = 1, EmissionDirection = TOP, SpreadAngle = Vector2.new(8, 8), Rotation = range(45), Size = num(0, 0.8, 0), LightEmission = 0.7, Brightness = 5, Color = col(WHITE, GOLD) } },
			{ kind = "Cuts", even = true, count = 8, length = 60, width = 0.7, every = 0, dur = 1.2, color = { WHITE, GOLD, DEEP } },
			{ kind = "Light", color = GOLD, brightness = { 14, 0 }, range = { 16, 40 }, dur = 0.7 },
			{ kind = "Sound", sound = "SFX_Oro_Impact", pitch = 0.75, volume = 1, jitter = 0.01 },
		}, Beats.burst(GOLD, DEEP, 19)),
	},
	climaxAt = 0.8,
	camera = {
		light = { shake = 0.22, roughness = 20, hitstopScale = 1.1, fov = -3, frames = {} },
		finisher = {
			shake = 0.6, roughness = 18, hitstopScale = 1.4, fov = -8,
			frames = {
				{ dur = 0.05, brightness = 0.6, contrast = 0.6, tint = hex("#ffe9a8"), fill = hex("#fff7d6"), outline = GOLD },
				{ dur = 0.034, contrast = 1.6, saturation = -0.4, tint = hex("#ffd45e"), fill = hex("#3a2300"), outline = WHITE },
			},
		},
		climax = {
			shake = 0.8, roughness = 16, hitstopScale = 1, fov = -10,
			frames = {
				{ dur = 0.067, brightness = 0.85, contrast = 0.5, tint = hex("#ffe9a8"), fill = hex("#fff7d6"), outline = GOLD },
				{ dur = 0.034, contrast = 1.6, saturation = -0.4, tint = hex("#ffd45e"), fill = hex("#3a2300"), outline = WHITE },
			},
		},
	},
}
