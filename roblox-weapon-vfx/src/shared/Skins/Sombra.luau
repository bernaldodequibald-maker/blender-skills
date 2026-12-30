--!strict
-- SOMBRA. Gramática: ES UN HUECO, NO UNA LUZ. Primero succiona, luego desgarra. El arco
-- es negro y roto; la luz solo aparece en el borde. Cada tajo deja una silueta del
-- atacante y se repite con retraso. Sin escombro: el suelo se vacía, no se rompe.

local Beats = require(script.Parent.Parent.Beats)
local C = require(script.Parent.Parent.Curves)
local num, col, hex, range = C.num, C.col, C.hex, C.range

local WHITE = hex("#ffffff")
local BLACK = hex("#000000")
local INK = hex("#0a0510")
local VIOLET = hex("#8a3dff")
local PALE = hex("#d9c2ff")
local MATTE = Enum.Material.SmoothPlastic

return {
	id = "Sombra",
	displayName = "Sombra",
	phases = {
		anticipation = {
			-- Implosión: esfera oscura que se encoge sobre el atacante.
			{ kind = "Mesh", shape = "Ball", frame = "root", dur = 0.12, scale = { 5, 0.6 }, easeDir = Enum.EasingDirection.In, color = BLACK, material = MATTE, trans = { 0.92, 0.55 } },
			{ kind = "Emit", tier = 2, frame = "root", texture = "TX_Tear", count = 8, props = { Lifetime = range(0.12, 0.16), Speed = range(-34, -26), Shape = Enum.ParticleEmitterShape.Sphere, SpreadAngle = Vector2.new(180, 180), Orientation = Enum.ParticleOrientation.VelocityParallel, Rotation = range(-90), Size = num(1.8, 0.4), Transparency = num(1, 0.1, 0.3), Color = col(BLACK, INK) } },
			{ kind = "Sound", sound = "SFX_Sombra_Implode" },
		},
		slash = Beats.join({
			{ kind = "Ghost", color = { VIOLET, INK }, trans = { 0.45, 1 }, drift = 1.5, dur = 0.38 },
			-- Borde violeta por detrás y tinta por delante: solo se ve luz en el contorno.
			{ kind = "Mesh", shape = "Torn", dur = 0.2, spin = 55, scale = { 1, 1.09 }, offset = Vector3.new(0, -0.12, 0), color = { PALE, VIOLET }, trans = { 0.1, 0.35, 1 } },
			{ kind = "Mesh", shape = "Torn", dur = 0.26, spin = 55, scale = { 0.97, 1.04 }, color = BLACK, material = MATTE, trans = { 0, 0, 1 } },
			-- Eco: el mismo corte vuelve, cruzado, cuando la víctima ya cree que terminó.
			{ kind = "Mesh", at = 0.15, shape = "Torn", dur = 0.2, spin = -70, rot = Vector3.new(0, 0, 28), scale = { 0.9, 1.15 }, color = INK, material = MATTE, trans = { 0.15, 1 } },
			{ kind = "Mesh", at = 0.15, tier = 2, shape = "Core", dur = 0.1, spin = -70, rot = Vector3.new(0, 0, 28), scale = { 0.9, 1.15 }, color = VIOLET, trans = { 0.2, 1 } },
			{ kind = "Ghost", tier = 3, at = 0.09, color = INK, trans = { 0.6, 1 }, drift = 3, dur = 0.3, material = MATTE },
			{ kind = "Sound", sound = "SFX_Swing", pitch = 0.62, volume = 0.4 },
			{ kind = "Sound", sound = "SFX_Sombra_Tear", at = 0.02 },
		}, Beats.release(VIOLET, BLACK)),
		impact = Beats.join({
			{ kind = "Flurry", only = "finisher", at = 0.08, shape = "Torn", count = 9, every = 0.07, radius = { 5, 9 }, needles = 0.35, spread = 2.4, color = BLACK, material = MATTE, needleColor = { PALE, VIOLET }, ghost = VIOLET, dur = 0.2 },
			{ kind = "Mesh", shape = "Ball", dur = 0.13, scale = { 0.4, 2 }, color = BLACK, material = MATTE, trans = { 0, 0, 1 } },
			{ kind = "Mesh", shape = "TornRing", rot = Vector3.new(90, 0, 0), dur = 0.22, spin = 90, scale = { 1.5, 5.5 }, color = { PALE, VIOLET }, trans = { 0.1, 1 } },
			{ kind = "Mesh", shape = "TornRing", at = 0.02, rot = Vector3.new(90, 40, 0), dur = 0.28, spin = 90, scale = { 1.2, 5 }, color = BLACK, material = MATTE, trans = { 0, 0.2, 1 } },
			-- Tentáculos que se curvan y se recogen.
			{ kind = "Beam", mode = "radial", at = 0.02, count = 7, length = 6, width = 0.9, taper = 0.1, curl = 1.3, dur = 0.34, grow = { 0.3, 1, 0.5 }, widthCurve = { 1, 0.7, 0 }, emission = 0, brightness = 1, color = col(BLACK, INK), texture = "TX_Streak" },
			{ kind = "Emit", tier = 2, at = 0.02, texture = "TX_Tear", count = 9, props = { Lifetime = range(0.2, 0.4), Speed = range(14, 30), Drag = 7, SpreadAngle = Vector2.new(180, 180), Orientation = Enum.ParticleOrientation.VelocityParallel, Rotation = range(-90), Size = num(2.4, 1.6, 0), Transparency = num(0, 0.2, 1), Color = col(BLACK, INK) } },
			{ kind = "Sound", sound = "SFX_Hit", pitch = 0.55, volume = 0.8 },
		}, Beats.strokes(BLACK, VIOLET, 10, 0.6)),
		ground = Beats.join({
			-- Charco de vacío: se abre rápido, aguanta y se cierra sobre sí mismo.
			{ kind = "Mesh", shape = "TornRing", frame = "ground", dur = 1.1, ease = Enum.EasingStyle.Linear, scale = { 1, 9, 9.4, 9, 0.5 }, spin = 60, color = BLACK, material = MATTE, trans = { 0, 0, 0, 0.2 } },
			{ kind = "Mesh", shape = "TornRing", frame = "ground", offset = Vector3.new(0, -0.03, 0), dur = 1.1, ease = Enum.EasingStyle.Linear, scale = { 1, 9.7, 10, 9.6, 0.6 }, spin = -50, color = VIOLET, trans = { 0.1, 0.4, 0.4, 0.7 } },
			{ kind = "Beam", mode = "radial", frame = "ground", flat = true, inner = 1.5, count = 9, length = 9, width = 1.1, taper = 0.05, curl = 0.9, dur = 0.7, grow = { 0.2, 1, 0.8, 0.1 }, widthCurve = { 1, 0.9, 0.3 }, emission = 0, brightness = 1, faceCamera = false, color = col(BLACK, INK), texture = "TX_Streak" },
			{ kind = "Beam", tier = 2, mode = "column", at = 0.08, count = 6, ring = 5, length = 7, width = 0.8, taper = 0, curl = 0.35, dur = 0.5, grow = { 0.1, 1, 0.6 }, emission = 0, brightness = 1, color = col(BLACK, INK, VIOLET) },
		}, Beats.smoke(hex("#2a1a3d"), hex("#08050c"))),
		linger = {
			{ kind = "Emit", texture = "TX_Wisp", count = 6, over = 0.3, frame = "impact", props = { Lifetime = range(0.5, 0.9), Speed = range(1, 4), Acceleration = Vector3.new(0, 5, 0), SpreadAngle = Vector2.new(180, 180), Rotation = range(-180, 180), RotSpeed = range(-60, 60), Size = num(2.2, 1.5, 0), Transparency = num(0.3, 0.5, 1), Color = col(INK, VIOLET) } },
		},
		climax = Beats.join({
			-- Agujero negro: traga todo, se cierra y suelta un solo destello.
			{ kind = "Emit", texture = "TX_Glow", props = { Lifetime = range(0.72), Speed = range(0), Size = num(6, 46, 50, 2), Transparency = num(0, 0, 0.2), Color = col(PALE, VIOLET), LightEmission = 1, Brightness = 3, ZOffset = -4 } },
			{ kind = "Mesh", shape = "Ball", dur = 0.72, ease = Enum.EasingStyle.Linear, scale = { 0.4, 5.4, 6, 6, 0.1 }, color = BLACK, material = MATTE, trans = { 0, 0 } },
			{ kind = "Mesh", shape = "ThinRing", rot = Vector3.new(16, 0, 10), dur = 0.72, ease = Enum.EasingStyle.Linear, spin = 400, scale = { 1, 10, 11, 10, 0.2 }, color = { PALE, VIOLET }, trans = { 0, 0 } },
			{ kind = "Mesh", shape = "ThinRing", rot = Vector3.new(68, -28, 0), dur = 0.72, ease = Enum.EasingStyle.Linear, scale = { 0.5, 6.3, 7, 7, 0.1 }, color = { PALE, VIOLET }, trans = { 0, 0 } }, -- anillo de fotones
			{ kind = "Mesh", tier = 2, shape = "TornRing", rot = Vector3.new(16, 0, 10), dur = 0.72, ease = Enum.EasingStyle.Linear, spin = 300, flat = 0.3, scale = { 1, 11, 13, 11, 0.2 }, color = BLACK, material = MATTE, trans = { 0.1, 0.1 } },
			{ kind = "Emit", over = 0.45, texture = "TX_Tear", count = 34, props = { Lifetime = range(0.22, 0.32), Speed = range(-64, -48), Shape = Enum.ParticleEmitterShape.Sphere, SpreadAngle = Vector2.new(180, 180), Orientation = Enum.ParticleOrientation.VelocityParallel, Rotation = range(-90), Size = num(3.4, 0.6), Transparency = num(1, 0.1, 0.2), Color = col(BLACK, VIOLET) } },
			{ kind = "Mesh", at = 0.7, shape = "Needle", rot = Vector3.new(0, 0, 4), dur = 0.35, scale = { 10, 46 }, color = { PALE, VIOLET }, trans = { 0, 0, 1 } },
			{ kind = "Mesh", at = 0.7, shape = "Needle", rot = Vector3.new(0, 0, 90), dur = 0.3, scale = { 6, 20 }, color = { PALE, VIOLET }, trans = { 0, 0, 1 } },
			{ kind = "Emit", at = 0.7, texture = "TX_Burst_4x4", props = { Lifetime = range(0.36), Speed = range(0), Rotation = range(-180, 180), Size = num(14, 26, 30), Color = col(PALE, VIOLET), Brightness = 4, LightEmission = 0.5, ZOffset = 2 } },
			{ kind = "Emit", at = 0.7, frame = "ground", offset = Vector3.new(0, 0.4, 0), texture = "TX_ShockRing", props = { Lifetime = range(0.45), Speed = range(0.01), EmissionDirection = Enum.NormalId.Top, Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Rotation = range(-180, 180), Size = num(6, 50, 70), Transparency = num(0, 0.3, 1), Color = col(VIOLET, BLACK) } },
			{ kind = "Sound", sound = "SFX_Sombra_Implode", pitch = 0.6, volume = 1 },
			{ kind = "Sound", sound = "SFX_Hit_Heavy", at = 0.7, pitch = 0.5, volume = 1 },
		}),
	},
	climaxAt = 0.8,
	camera = {
		light = { shake = 0.22, roughness = 11, hitstopScale = 0.9, fov = 3, frames = {}, vignette = 0.3, vignetteColor = BLACK },
		finisher = {
			shake = 0.6, roughness = 9, hitstopScale = 1.35, fov = 8,
			-- Contraste muy negativo invierte la imagen: el negativo de la escena.
			frames = {
				{ dur = 0.05, contrast = -2, saturation = -1, fill = hex("#ffffff"), outline = BLACK },
				{ dur = 0.034, brightness = -0.35, contrast = 1.5, saturation = -1, fill = BLACK, outline = PALE },
			},
			vignette = 1, vignetteColor = BLACK,
		},
		climax = {
			shake = 0.8, roughness = 9, hitstopScale = 0, fov = 12,
			frames = { { dur = 0.05, contrast = -2, saturation = -1, fill = WHITE, outline = BLACK } },
			vignette = 1, vignetteColor = BLACK,
		},
	},
}
