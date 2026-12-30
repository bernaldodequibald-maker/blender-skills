--!strict
-- ESCARCHA. Gramática: TODO SE ARRASTRA. Láminas paralelas de viento que duran más que
-- el golpe, y niebla que repta pegada al piso. Impacto suave, aftermath largo.
-- Nunca hay destello puntiagudo ni escombro que salte.

local Beats = require(script.Parent.Parent.Beats)
local C = require(script.Parent.Parent.Curves)
local num, col, hex, range = C.num, C.col, C.hex, C.range

local WHITE = hex("#ffffff")
local FROST = hex("#dff4ff")
local TEAL = hex("#8fd0de")
local DEEP = hex("#4d8fa8")
local QUAD, SINE = Enum.EasingStyle.Quad, Enum.EasingStyle.Sine

-- Tornado: pares de láminas opuestas apiladas, cada piso más ancho y más tarde.
local function cyclone(): { any }
	local layers = {}
	for i = 0, 5 do
		local size = 0.26 + 0.085 * i
		for side = 0, 1 do
			table.insert(layers, {
				kind = "Mesh", shape = "Laminar", frame = "ground", tier = if i % 2 == 0 then 1 else 2,
				offset = Vector3.new(0, 0.8 + 2.7 * i, 0), rot = Vector3.new(0, 180 * side + 40 * i, 6 - 12 * side),
				at = 0.035 * i, dur = 1.05, spin = 560, ease = SINE, hold = 0.5,
				scale = { size * 0.5, size, size * 1.15, size * 1.7 }, color = if side == 0 then { WHITE, FROST } else { FROST, TEAL },
				trans = { 0.15, 0.4, 1 },
			})
		end
	end
	return layers
end

return {
	id = "Escarcha",
	displayName = "Escarcha",
	phases = {
		anticipation = {
			{ kind = "Emit", frame = "root", offset = Vector3.new(0, -2.4, 0), texture = "TX_Fog_4x4", count = 4, props = { Lifetime = range(0.5, 0.8), Speed = range(1, 3), SpreadAngle = Vector2.new(90, 0), EmissionDirection = Enum.NormalId.Front, Rotation = range(-180, 180), Size = num(2, 5), Transparency = num(0.7, 0.8, 1), Color = col(FROST, TEAL) } },
			{ kind = "Sound", sound = "SFX_Swing", pitch = 0.8, volume = 0.35 },
			{ kind = "Sound", sound = "SFX_Escarcha_Wind", at = 0.02 },
		},
		slash = Beats.join({
			-- Dos bandas de láminas desfasadas; la segunda sigue girando cuando el arma paró.
			{ kind = "Mesh", shape = "Laminar", dur = 0.34, spin = 85, ease = QUAD, scale = { 0.95, 1.08 }, color = { WHITE, FROST }, trans = { 0.05, 0.4, 1 } },
			{ kind = "Mesh", tier = 2, shape = "Laminar", at = 0.05, dur = 0.55, spin = 110, ease = SINE, scale = { 1, 1.28 }, offset = Vector3.new(0, 0.25, 0), color = TEAL, trans = { 0.5, 0.75, 1 } },
			{ kind = "Beam", mode = "chord", texture = "TX_Streak", width = 1.6, radius = 0.95, scroll = -3.5, dur = 0.32, widthCurve = { 0.5, 1, 0 }, ease = SINE, color = col(FROST, WHITE, TEAL), brightness = 1.4 },
			{ kind = "Emit", along = 5, texture = "TX_Wisp", count = 10, props = { Lifetime = range(0.3, 0.5), Speed = range(14, 24), Drag = 3, EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(6, 6), Orientation = Enum.ParticleOrientation.VelocityParallel, Rotation = range(-90), Size = num(1.4, 2.8), Transparency = num(0.35, 0.6, 1), Color = col(WHITE, TEAL) } },
		}, Beats.release(WHITE, DEEP)),
		impact = Beats.join({
			{ kind = "Flurry", only = "finisher", at = 0.05, shape = "Laminar", count = 6, every = 0.1, radius = { 6, 10 }, needles = 0, spread = 1.5, spin = 130, color = { WHITE, FROST }, ghost = TEAL, dur = 0.34 },
			-- Tres ondas finas, lentas y concéntricas en vez de una estrella.
			{ kind = "Mesh", shape = "ThinRing", rot = Vector3.new(90, 0, 0), dur = 0.4, scale = { 0.5, 4 }, color = WHITE, trans = { 0.1, 1 } },
			{ kind = "Mesh", shape = "ThinRing", at = 0.06, rot = Vector3.new(90, 0, 0), dur = 0.45, scale = { 0.5, 5.2 }, color = FROST, trans = { 0.3, 1 } },
			{ kind = "Mesh", tier = 2, shape = "ThinRing", at = 0.12, rot = Vector3.new(90, 0, 0), dur = 0.5, scale = { 0.5, 6.4 }, color = TEAL, trans = { 0.5, 1 } },
			{ kind = "Emit", texture = "TX_Glow", props = { Lifetime = range(0.16), Speed = range(0), Size = num(2, 6), Transparency = num(0.3, 1), LightEmission = 1, Brightness = 2, Color = col(FROST, TEAL), ZOffset = 1 } },
			{ kind = "Emit", at = 0.02, texture = "TX_Fog_4x4", count = 6, props = { Lifetime = range(0.5, 0.9), Speed = range(8, 16), Drag = 6, SpreadAngle = Vector2.new(50, 50), EmissionDirection = Enum.NormalId.Front, Rotation = range(-180, 180), Size = num(1.5, 5), Transparency = num(0.35, 0.6, 1), Color = col(WHITE, TEAL) } },
			{ kind = "Sound", sound = "SFX_Hit", pitch = 0.9, volume = 0.45 },
			{ kind = "Sound", sound = "SFX_Escarcha_Freeze", only = "finisher" },
		}, Beats.wind(FROST, 10, "finisher"), Beats.strokes(WHITE, TEAL, 9, 0.7)),
		ground = Beats.join({
			{ kind = "Decal", texture = "TX_Decal_Frost", scale = { 4, 18 }, color = { WHITE, FROST }, trans = { 0.1, 0.1, 0.3, 1 }, dur = 5, ease = SINE },
			{ kind = "Cracks", branches = 8, nodes = 5, length = 9, width = 0.22, dur = 3.2, color = { WHITE, FROST }, trans = { 0.1, 0.3, 0.6, 1 } },
			{ kind = "Mesh", shape = "ThinRing", frame = "ground", dur = 0.7, ease = SINE, scale = { 2, 14 }, color = FROST, trans = { 0.2, 1 } },
			{ kind = "Emit", ring = 2, frame = "ground", offset = Vector3.new(0, 0.6, 0), texture = "TX_Fog_4x4", count = 24, props = { Lifetime = range(1.3, 2.1), Speed = range(12, 20), Drag = 2.6, EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(14, 2), Rotation = range(-180, 180), RotSpeed = range(-15, 15), Size = num(2, 6, 8), Transparency = num(0.35, 0.6, 1), Color = col(WHITE, TEAL), LightInfluence = 0.4 } },
			{ kind = "Spikes", tier = 2, at = 0.1, count = 9, radius = 7, size = 1.6, lean = 12, hold = 2, color = FROST, trans = 0.35 },
		}, Beats.smoke(hex("#eefaff"), hex("#9fcbd8"))),
		linger = {
			{ kind = "Emit", onWhiff = true, frame = "root", offset = Vector3.new(0, -2.3, -3), texture = "TX_Fog_4x4", count = 5, over = 0.25, props = { Lifetime = range(0.9, 1.4), Speed = range(3, 7), Drag = 2, EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(80, 2), Rotation = range(-180, 180), Size = num(2, 5), Transparency = num(0.65, 0.75, 1), Color = col(FROST, DEEP) } },
			{ kind = "Emit", tier = 3, frame = "impact", texture = "TX_Glow", count = 12, over = 0.6, props = { Lifetime = range(0.8, 1.4), Speed = range(1, 3), SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, -2.5, 0), Size = num(0, 0.25, 0), LightEmission = 1, Brightness = 2, Color = col(WHITE, FROST) } },
		},
		climax = Beats.join(cyclone(), {
			{ kind = "Emit", frame = "ground", offset = Vector3.new(0, 1, 0), over = 0.6, texture = "TX_Smoke_4x4", count = 22, props = { Lifetime = range(0.8, 1.5), Speed = range(12, 30), Drag = 1, EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(16, 16), Rotation = range(-180, 180), RotSpeed = range(120, 260), Size = num(4, 9, 14), Transparency = num(0.25, 0.4, 0.85), Color = col(WHITE, TEAL) } },
			{ kind = "Emit", tier = 2, over = 0.7, texture = "TX_WindArc", count = 12, props = { Lifetime = range(0.3, 0.5), Speed = range(2, 20), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(50, 50), Rotation = range(-180, 180), RotSpeed = range(300, 500), Size = num(12, 22, 28), Transparency = num(0.3, 0.5, 1), Color = col(WHITE, FROST) } },
			{ kind = "Emit", tier = 2, over = 0.8, texture = "TX_Glow", count = 40, props = { Lifetime = range(0.7, 1.4), Speed = range(10, 34), Drag = 2, SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, 9, 0), Size = num(0, 0.5, 0), LightEmission = 1, Brightness = 4, Color = col(WHITE, FROST) } },
			{ kind = "Sound", sound = "SFX_Escarcha_Wind", pitch = 0.7, volume = 1 },
		}, Beats.shock(WHITE, FROST)),
	},
	climaxAt = 0.78,
	camera = {
		light = { shake = 0.18, roughness = 7, hitstopScale = 0.8, fov = 1.5, frames = {} },
		finisher = {
			shake = 0.55, roughness = 6, hitstopScale = 1.1, fov = 5,
			frames = {
				{ dur = 0.05, brightness = 0.35, saturation = -0.85, tint = hex("#d9f3ff"), fill = FROST, outline = WHITE },
				{ dur = 0.1, brightness = 0.12, saturation = -0.5, tint = hex("#e6f7ff") },
			},
			vignette = 0.45, vignetteColor = hex("#cdeffc"),
		},
		climax = {
			shake = 0.7, roughness = 6, hitstopScale = 0, fov = 7,
			frames = { { dur = 0.08, brightness = 0.3, saturation = -0.7, tint = hex("#d9f3ff"), fill = FROST, outline = WHITE } },
			vignette = 0.6, vignetteColor = hex("#cdeffc"),
		},
	},
}
