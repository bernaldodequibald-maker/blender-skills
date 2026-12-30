--!strict
-- SINGULARIDAD (Sombra). Referencia: video 3, 6:22-6:28. Carga una esfera rodeada de
-- arcos, dos disparos, cuadro rojo con siluetas y un domo que se traga la escena.

local Beats = require(script.Parent.Parent.Beats)
local C = require(script.Parent.Parent.Curves)
local Kit = require(script.Parent.Parent.UltKit)
local num, col, hex, range = C.num, C.col, C.hex, C.range
local V = Vector3.new

local WHITE, BLACK, INK = hex("#ffffff"), hex("#000000"), hex("#0a0510")
local PALE, VIOLET, CYAN, BLOOD = hex("#e3d2ff"), hex("#8a3dff"), hex("#7fd8ff"), hex("#ff2430")
local LINEAR = Enum.EasingStyle.Linear
local MATTE = Enum.Material.SmoothPlastic
local FLASH, RED, DOME, FALL = 1.95, 3.35, 3.7, 5.75

-- Cometa: un arco fino que da la vuelta alrededor del atacante.
local function comet(at: number, rot: Vector3, size: number, color: any): any
	return { kind = "Mesh", at = at, shape = "Laminar", frame = "attacker", follow = true, rot = rot, dur = 0.55, ease = LINEAR, spin = 560, scale = { size * 1.3, size, size * 0.7 }, color = color, trans = { 0.2, 0, 1 } }
end

local function shotBoom(size: number): { any }
	return Beats.join({
		{ kind = "Mesh", shape = "Ball", dur = 0.3, scale = { 0.6, size * 0.34 }, color = { WHITE, PALE, VIOLET }, trans = { 0, 0.1, 1 } },
		{ kind = "Mesh", shape = "TornRing", rot = V(80, 0, 0), dur = 0.35, spin = 120, scale = { 1, size * 0.55 }, color = { PALE, VIOLET }, trans = { 0, 1 } },
		{ kind = "Bolt", count = 5, length = size * 0.8, width = 0.3, dur = 0.35, color = { WHITE, VIOLET } },
		Kit.glow("impact", PALE, VIOLET, num(4, size * 2, size * 2.4), 0.45),
		{ kind = "Emit", texture = "TX_Smoke_4x4", count = 9, props = { Lifetime = range(0.6, 1.1), Speed = range(10, 26), Drag = 4, SpreadAngle = Vector2.new(180, 180), Rotation = range(-180, 180), Size = num(3, 8, 10), Transparency = num(0.15, 0.4, 1), Color = col(VIOLET, hex("#1d1030")), LightEmission = 0.2 } },
		Kit.lamp("impact", VIOLET, { 12, 0 }, { 24, 30 }, 0.4),
		{ kind = "Sound", sound = "SFX_Hit_Heavy", pitch = 0.8, volume = 0.9 },
	}, Beats.burst(PALE, VIOLET, size))
end

return {
	id = "Sombra",
	displayName = "Singularidad",
	dur = 7.8,
	hits = { { at = 2.6, damage = 7 }, { at = 3, damage = 7 }, { at = FALL, damage = 34 } },
	attacker = {
		{ t = 0, pose = Kit.IDLE },
		-- Aplasta la energía entre las palmas; tiembla al contenerla.
		{ t = 0.3, pose = Kit.with(Kit.SUMO, { RA = V(64, 0, 30), LA = V(64, 0, -30), RE = V(40, 0, 0), LE = V(40, 0, 0) }), ease = "Out" },
		{ t = 1.0, pose = Kit.with(Kit.SUMO, { RA = V(78, 0, 0), LA = V(78, 0, 0), RE = V(52, 0, 0), LE = V(52, 0, 0), WS = V(-30, -10, 0) }), ease = "InOut" },
		{ t = 1.5, pose = Kit.with(Kit.SUMO, { RA = V(82, 0, -12), LA = V(82, 0, 12), RE = V(66, 0, 0), LE = V(66, 0, 0), WS = V(-38, 10, 0), HD = V(34, -8, 0) }) },
		{ t = FLASH - 0.06, pose = Kit.with(Kit.SUMO, { RA = V(84, 0, -20), LA = V(84, 0, 20), RE = V(88, 0, 0), LE = V(88, 0, 0), WS = V(-50, 0, 0), HD = V(30, 0, 0), PS = V(0, 0, 0.6) }), ease = "Linear" },
		{ t = FLASH + 0.08, pose = Kit.with(Kit.ROAR, { RA = V(62, 0, 86), LA = V(62, 0, -86), RE = V(4, 0, 0), LE = V(4, 0, 0), WS = V(38, 0, 0), PS = V(0, 0, 0) }), ease = "Out" },
		-- Dos golpes al aire con el cuerpo entero detrás.
		{ t = 2.4, pose = Kit.with(Kit.COCK, { RT = V(-14, -30, 0), WS = V(-14, -58, 0), PS = V(0, 0, 0.8) }), ease = "InOut" },
		{ t = 2.58, pose = Kit.with(Kit.PUNCH, { RT = V(-24, 22, 0), WS = V(-20, 52, 0), PS = V(0, 0, -2) }), ease = "In" },
		{ t = 2.78, pose = Kit.with(Kit.PUNCH, { RT = V(-26, 30, 0), WS = V(-20, 60, 0), PS = V(0, 0, -2.3) }), ease = "Out" },
		{ t = 2.98, pose = Kit.with(Kit.HOOK, { RT = V(-24, -22, 0), WS = V(-20, -52, 0), PS = V(0, 0, -3) }), ease = "In" },
		{ t = 3.12, pose = Kit.with(Kit.HOOK, { RT = V(-26, -30, 0), WS = V(-20, -60, 0), PS = V(0, 0, -3.2) }), ease = "Out" },
		{ t = RED, pose = Kit.with(Kit.HEAVE, { LA = V(-30, 0, -50), LE = V(40, 0, 0), RT = V(-12, -20, 0), PS = V(0, 0.8, -2) }), ease = "InOut" },
		-- Abre la mano: el domo.
		{ t = DOME + 0.08, pose = Kit.with(Kit.PUNCH, { RA = V(98, 0, 10), RW = V(50, 0, 0), LA = V(-50, 0, -60), LE = V(30, 0, 0), RT = V(-18, 16, 0), PS = V(0, 0, -2.2) }), ease = "In" },
		{ t = 4.5, pose = Kit.with(Kit.PUNCH, { RA = V(104, 0, 10), RW = V(56, 0, 0), LA = V(-54, 0, -64), LE = V(34, 0, 0), RT = V(-14, 10, 0), PS = V(0, 0, -1.8) }), ease = "InOut" },
		-- Levanta el domo con las dos manos y lo revienta contra el suelo.
		{ t = FALL - 0.55, pose = Kit.with(Kit.PUNCH, { RA = V(112, 0, 14), RW = V(60, 0, 0), LA = V(60, 0, 20), LE = V(40, 0, 0), RT = V(-10, 6, 0), PS = V(0, 0, -1.6) }), ease = "InOut" },
		{ t = FALL - 0.14, pose = Kit.with(Kit.HEAVE, { RT = V(-6, 0, 0), PS = V(0, 1.8, -1.4) }), ease = "Out" },
		{ t = FALL, pose = Kit.with(Kit.LAND, { RA = V(70, 0, 6), RE = V(30, 0, 0), LA = V(70, 0, -6), LE = V(30, 0, 0), WS = V(-50, 0, 0), PS = V(0, 0, -2) }), ease = "In" },
		{ t = 6.75, pose = Kit.with(Kit.LAND, { RA = V(66, 0, 8), RE = V(36, 0, 0), LA = V(66, 0, -8), LE = V(36, 0, 0), WS = V(-44, 0, 0), PS = V(0, 0, -1.8) }), ease = "Linear" },
		{ t = 7.2, pose = Kit.with(Kit.STAND, { WS = V(14, 10, 0), HD = V(12, 20, 0), RA = V(-16, 0, 40), LA = V(-16, 0, -40), PS = V(0, 0, -0.8) }), ease = "InOut" },
		{ t = 7.7, pose = Kit.IDLE },
	},
	victim = {
		{ t = 0, pose = Kit.IDLE },
		{ t = FLASH, pose = Kit.with(Kit.IDLE, { RA = V(60, 0, 10), LA = V(60, 0, -10) }) },
		{ t = FLASH + 0.35, pose = Kit.with(Kit.HURT, { PS = V(0, 0.4, 7) }), ease = "Out" },
		{ t = 2.6, pose = Kit.with(Kit.HURT, { PS = V(0, 0, 8) }) },
		{ t = 2.9, pose = Kit.with(Kit.HURT, { RT = V(26, 40, 0), PS = V(0, 1.6, 10) }), ease = "Out" },
		{ t = RED, pose = Kit.with(Kit.FLOAT, { RT = V(40, -30, 0), PS = V(0, 3, 12) }), ease = "Out" },
		-- Suspendida en el centro del domo, girando.
		{ t = DOME + 0.4, pose = Kit.with(Kit.FLOAT, { RT = V(60, 60, 30), PS = V(0, 5, 8) }), ease = "Out" },
		{ t = FALL, pose = Kit.with(Kit.FLOAT, { RT = V(420, 500, 200), PS = V(0, 10, 20) }), ease = "In" },
		{ t = FALL + 0.7, pose = Kit.with(Kit.FLOAT, { RT = V(700, 720, 360), PS = V(0, 9, 26) }), ease = "Out" },
		{ t = FALL + 1.1, pose = Kit.with(Kit.FLAT, { RT = V(808, 720, 360), PS = V(0, -2.4, 24) }), ease = "In" },
		{ t = 7.35, pose = Kit.with(Kit.FLAT, { RT = V(808, 720, 360), PS = V(0, -2.4, 10) }), ease = "Linear" },
		{ t = 7.75, pose = Kit.with(Kit.IDLE, { RT = V(720, 720, 360) }) },
	},
	shots = {
		{ at = 0, from = V(8.5, 2.6, 7), to = V(6.5, 1.4, 5), look = V(0, 0.4, -2.4), fov = 64, fovTo = 58 },
		{ at = FLASH, from = V(-3, 4, 16), to = V(-3, 4, 19), look = V(0, 1.5, -6), fov = 74, fovTo = 66, ease = "Out" },
		{ at = 2.42, from = V(8, 1.8, 7), to = V(10, 1.8, 5), look = V(0, 1, -9), fov = 66, fovTo = 60 },
		{ at = RED, from = V(15, 0.6, -6), look = V(0, 2.4, -8), fov = 62, fovTo = 54, roll = -8 },
		{ at = DOME, from = V(7, 0.5, 14), to = V(10, 2, 21), look = V(-1, 6, -14), lookTo = V(0, 8, -18), fov = 76, fovTo = 72, ease = "Out" },
		{ at = FALL + 0.35, from = V(-8, 7, 18), to = V(-10, 9, 22), look = V(0, 2, -14), fov = 72, fovTo = 66, ease = "Out" },
		{ at = 7.3, from = V(5, 3, 11), look = V(0, 1, -4), fov = 66 },
	},
	screen = {
		{ kind = "Dim", at = 0.1, dur = FLASH - 0.1, amount = { 0, 0.5, 0.65, 0.75 } },
		{ kind = "Fill", at = FLASH, dur = 0.3, color = WHITE, trans = { 0, 0.1, 1 } },
		{ kind = "Dim", at = FLASH + 0.3, dur = RED - FLASH - 0.3, amount = 0.5 },
		{ kind = "Void", at = RED, dur = 0.34, color = BLOOD, dist = 2, attacker = BLACK, victim = BLACK },
		{ kind = "Lines", at = RED, dur = 0.34, color = BLACK },
		{ kind = "Dim", at = DOME, dur = FALL - DOME, amount = { 0.5, 0.75, 0.8 } },
		{ kind = "Void", at = FALL - 0.12, dur = 0.12, color = BLACK, dist = 2, attacker = WHITE, victim = WHITE },
		{ kind = "Fill", at = FALL, dur = 0.4, color = PALE, trans = { 0, 0.1, 1 } },
		{ kind = "Dim", at = FALL, dur = 1.2, amount = { 0.5, 0 } },
	},
	beats = {
		{ at = 0.15, pos = "attacker", camera = { shake = 0.3, roughness = 6 }, layers = Beats.join({
			-- La esfera crece entre las manos.
			{ kind = "Mesh", shape = "Ball", frame = "attacker", offset = V(0, 0.2, -2.6), dur = 1.8, ease = LINEAR, scale = { 0.1, 0.7, 1, 1.15, 1.7 }, color = WHITE, trans = 0 },
			{ kind = "Emit", frame = "attacker", offset = V(0, 0.2, -2.6), over = 1.6, texture = "TX_Glow", count = 14, props = { Lifetime = range(0.3), Speed = range(0), Size = num(3, 7, 9), Transparency = num(0.5, 0.3, 1), Color = col(PALE, VIOLET), LightEmission = 1, Brightness = 3 } },
			{ kind = "Bolt", frame = "attacker", offset = V(0, 0.2, -2.6), count = 4, inner = 0.8, length = 4.5, width = 0.16, dur = 1.7, color = { CYAN, PALE, WHITE }, trans = 0 },
			Kit.gather("attacker", CYAN, VIOLET, 50, 1.4),
			Kit.gust("attacker", hex("#b9a0e8"), 26, 1.4),
			comet(0.1, V(20, 0, 30), 0.42, { WHITE, VIOLET }), comet(0.4, V(-30, 120, 10), 0.46, { PALE, VIOLET }),
			comet(0.7, V(60, 40, 0), 0.44, { WHITE, CYAN }), comet(0.95, V(10, 200, -35), 0.5, { PALE, VIOLET }),
			comet(1.15, V(80, 80, 0), 0.48, { WHITE, VIOLET }), comet(1.3, V(-15, 0, 15), 0.55, { PALE, CYAN }),
			{ kind = "Mesh", shape = "ThinRing", frame = "ground", dur = 1.8, ease = LINEAR, spin = 200, scale = { 1, 5, 5.5, 4, 1 }, color = { VIOLET, PALE }, trans = { 0.2, 0 } },
			{ kind = "Sound", sound = "SFX_Sombra_Implode", pitch = 0.8, volume = 1 },
		}, {
			{ kind = "Light", frame = "attacker", offset = V(0, 1.5, -3), color = VIOLET, brightness = { 0, 3, 5, 8 }, range = { 14, 26 }, dur = 1.8 },
		}) },
		{ at = FLASH, pos = V(0, 1, -3), camera = { shake = 0.9, roughness = 11, fov = 10, hitstop = 0.05 }, layers = Beats.join({
			Kit.dome("impact", { WHITE, PALE, VIOLET }, { 1, 8, 10 }, 0.5, { 0, 0.15, 1 }),
			{ kind = "Emit", frame = "ground", offset = V(0, 2, 0), ring = 5, texture = "TX_Smoke_4x4", count = 28, props = { Lifetime = range(0.9, 1.6), Speed = range(26, 60), Drag = 3.5, EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(20, 16), Rotation = range(-180, 180), Size = num(5, 13, 16), Transparency = num(0.1, 0.3, 1), Color = col(VIOLET, hex("#1a0f2b")), LightEmission = 0.2 } },
			Kit.lamp("impact", VIOLET, { 20, 0 }, { 36, 40 }, 0.6),
			{ kind = "Sound", sound = "SFX_Hit_Heavy", pitch = 0.6, volume = 1 },
		}, Beats.shock(PALE, hex("#6d4aa8"))) },
		-- Dos disparos con las manos.
		{ at = 2.56, pos = V(0, 0.8, -3), layers = { { kind = "Bolt", to = V(0, 0.2, -11), count = 3, nodes = 7, jag = 0.09, width = 0.26, dur = 0.18, color = { WHITE, VIOLET } } } },
		{ at = 2.6, camera = { shake = 0.6, roughness = 13, hitstop = 0.05 }, layers = shotBoom(7) },
		{ at = 2.96, pos = V(0, 0.8, -3), layers = { { kind = "Bolt", to = V(0, 1, -13), count = 3, nodes = 7, jag = 0.09, width = 0.3, dur = 0.18, color = { WHITE, VIOLET } } } },
		{ at = 3, camera = { shake = 0.7, roughness = 13, hitstop = 0.05 }, layers = shotBoom(10) },
		{ at = RED, pos = "victim", camera = { shake = 0.8, roughness = 14 }, layers = Beats.join(Beats.burst(BLACK, BLACK, 26), {
			{ kind = "Mesh", shape = "Needle", dur = 0.34, rot = V(0, 90, 6), scale = { 16, 34 }, color = BLACK, material = MATTE, trans = 0 },
		}) },
		-- EL DOMO.
		{ at = DOME, pos = V(0, 10, -26), camera = { shake = 0.9, roughness = 9, fov = 12 }, layers = {
			{ kind = "Mesh", shape = "Ball", dur = FALL - DOME, ease = LINEAR, scale = { 0.8, 13, 14.4, 15, 15.4, 15.8, 0.2 }, color = { INK, hex("#1b0418"), hex("#2a0510") }, material = MATTE, trans = 0 },
			Kit.glow("impact", PALE, VIOLET, num(10, 64, 58, 62, 58, 10), FALL - DOME, { props = { Lifetime = range(FALL - DOME), Speed = range(0), Size = num(10, 92, 88, 94, 88, 10), Transparency = num(0.1, 0.1, 0.15, 0.2), Color = col(CYAN, VIOLET), LightEmission = 1, Brightness = 4, ZOffset = -10 } }),
			{ kind = "Mesh", shape = "ThinRing", rot = V(14, 0, 12), dur = FALL - DOME, ease = LINEAR, spin = 900, scale = { 1, 22, 25, 25, 24, 0.3 }, color = { WHITE, PALE, VIOLET }, trans = 0 },
			{ kind = "Mesh", shape = "TornRing", rot = V(14, 0, 12), dur = FALL - DOME, ease = LINEAR, spin = 700, flat = 0.3, scale = { 1, 25, 29, 29, 26, 0.3 }, color = { VIOLET, INK }, trans = { 0.1, 0.2 } },
			{ kind = "Mesh", shape = "ThinRing", rot = V(74, -24, 0), dur = FALL - DOME, ease = LINEAR, scale = { 1, 15.2, 16.8, 17.4, 17.8, 0.3 }, color = { WHITE, PALE }, trans = 0 },
			{ kind = "Bolt", count = 7, inner = 15, length = 22, width = 0.55, dur = FALL - DOME - 0.1, every = 0.1, color = { CYAN, PALE, WHITE }, trans = { 0, 0 } },
			{ kind = "Orbit", count = 40, floor = true, size = 1.8, radius = { 34, 27, 20, 8 }, rise = { 0, 5, 9, 12 }, spread = 7, turns = 0.8, dur = FALL - DOME },
			{ kind = "Emit", over = 1.5, texture = "TX_Tear", count = 70, props = { Lifetime = range(0.35, 0.5), Speed = range(-70, -50), Shape = Enum.ParticleEmitterShape.Sphere, SpreadAngle = Vector2.new(180, 180), Orientation = Enum.ParticleOrientation.VelocityParallel, Rotation = range(-90), Size = num(6, 1), Transparency = num(1, 0.1, 0.2), Color = col(PALE, VIOLET), LightEmission = 0.4 } },
			{ kind = "Light", offset = V(0, 4, 18), color = CYAN, brightness = { 4, 12, 14, 12 }, range = { 40, 60 }, dur = FALL - DOME },
			{ kind = "Mesh", shape = "TornRing", frame = "ground", dur = FALL - DOME, ease = LINEAR, spin = 200, scale = { 2, 26, 28, 26, 2 }, color = BLACK, material = MATTE, trans = 0 },
			{ kind = "Sound", sound = "SFX_Sombra_Implode", pitch = 0.45, volume = 1 },
			{ kind = "Sound", sound = "SFX_Sombra_Tear", at = 0.1, pitch = 0.5, volume = 1 },
		} },
		{ at = FALL, pos = V(0, 8, -26), camera = { shake = 1, roughness = 10, fov = 18, hitstop = 0.08, vignette = 0.8, vignetteColor = BLACK }, layers = Beats.join({
			{ kind = "Mesh", shape = "Needle", rot = V(0, 0, 3), dur = 0.6, scale = { 30, 90 }, color = { WHITE, PALE, VIOLET }, trans = { 0, 0, 1 } },
			{ kind = "Mesh", shape = "Needle", rot = V(0, 0, 90), dur = 0.6, scale = { 20, 70 }, color = { WHITE, PALE, VIOLET }, trans = { 0, 0, 1 } },
			Kit.dome("impact", { WHITE, PALE, VIOLET }, { 1, 13, 18 }, 0.55, { 0, 0.3, 1 }),
			{ kind = "Mesh", shape = "TornRing", rot = V(90, 0, 0), dur = 0.6, spin = 90, scale = { 4, 30 }, color = { PALE, VIOLET }, trans = { 0, 1 } },
			{ kind = "Bolt", count = 8, length = 30, width = 0.7, dur = 0.6, color = { WHITE, VIOLET } },
			{ kind = "Emit", texture = "TX_Smoke_4x4", count = 30, props = { Lifetime = range(1, 1.9), Speed = range(24, 66), Drag = 2.6, SpreadAngle = Vector2.new(180, 180), Rotation = range(-180, 180), Size = num(6, 17, 22), Transparency = num(0.1, 0.35, 1), Color = col(VIOLET, hex("#120a1e")), LightEmission = 0.15 } },
			{ kind = "Decal", texture = "TX_Decal_Scorch", scale = { 20, 34 }, color = INK, dur = 3.5 },
			Kit.lamp("impact", PALE, { 34, 0 }, { 60, 60 }, 0.8),
			{ kind = "Sound", sound = "SFX_Hit_Heavy", pitch = 0.35, volume = 1 },
		}, Beats.shock(PALE, hex("#4a3470")), Beats.burst(WHITE, VIOLET, 54), Beats.rubble(1.4), Beats.smoke(hex("#3a2855"), hex("#130c1c"))) },
	},
}
