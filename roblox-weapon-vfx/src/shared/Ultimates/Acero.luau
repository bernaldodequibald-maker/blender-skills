--!strict
-- CORTE SERIO (Acero). Referencia: video 1, 1:46-1:54. Primer plano quieto, carga lenta,
-- un solo tajo: pantalla de tinta y el mapa partido en V hasta el fondo.

local Beats = require(script.Parent.Parent.Beats)
local C = require(script.Parent.Parent.Curves)
local Impact = require(script.Parent.Parent.Impact)
local Kit = require(script.Parent.Parent.UltKit)
local num, col, hex, range = C.num, C.col, C.hex, C.range
local V = Vector3.new

local WHITE, BLACK = hex("#ffffff"), hex("#000000")
local AIR, STONE = hex("#c9d3dc"), hex("#8d8a90")
local CUT = 2.55 -- instante del tajo

local F, B = Kit.F, Kit.B
local FOE = V(0, 0, -6)
local me, foe = Kit.actor(), Kit.actor(true)
Kit.act(me, 0, V(0, 0, 0), Kit.IDLE)
-- Se echa la espada al hombro, cadera caída, y lo mira de lado.
Kit.act(me, 0.26, V(0, 0, 0), F.SHOULDER, "Out")
Kit.act(me, 0.72, V(0, 0, 0), Kit.mix(F.SHOULDER, F.VICTORY, 0.16), "Linear")
-- Se hunde, salta y pisa: el suelo responde.
Kit.act(me, 0.86, V(0, 0, 0), F.SQUAT, "Out")
Kit.act(me, 1.03, V(0, 2, 0), B.CRUSH.load, "Out")
Kit.act(me, 1.16, V(0, 0, 0), F.STOMP, "In")
Kit.act(me, 1.5, V(0, 0, 0), Kit.mix(F.STOMP, F.HOLD, 0.25), "Linear")
-- Se enrosca hasta esconder el arma detrás y suelta el cuerpo entero.
Kit.blow(me, CUT + 0.06, B.CLEAVE, V(0, 0, 1), V(0, 0, -2.2), { ready = 1.84, past = V(0, 0, -2.9) })
-- La inercia del arma le hace dar otra vuelta y derrapar.
Kit.act(me, CUT + 0.34, V(0, 0, -2.6), B.BACKHAND.load, "Linear", { turn = 130 })
Kit.act(me, CUT + 0.62, V(0, 0, -1.2), B.CLEAVE.hit, "Linear", { turn = 170 })
Kit.act(me, CUT + 0.86, V(0, 0, 0.5), F.SKID, "Out", { turn = 60 })
Kit.act(me, CUT + 1.6, V(0, 0, 0.8), Kit.mix(F.SKID, F.KNEEL, 0.3), "Linear")
-- Se yergue y sacude la hoja.
Kit.act(me, CUT + 2.08, V(0, 0, 0.8), F.FLICK, "InOut")
Kit.act(me, CUT + 2.22, V(0, 0, 0.8), Kit.mix(F.FLICK, F.VICTORY, 1.18), "In")
Kit.act(me, CUT + 2.5, V(0, 0, 0.7), F.VICTORY, "InOut")
Kit.act(me, 5.4, V(0, 0, 0.6), Kit.mix(F.VICTORY, F.SHOULDER, 0.12), "Linear")
Kit.rest(me, 6.1)

Kit.act(foe, 0, FOE, Kit.IDLE)
Kit.act(foe, 0.95, FOE, F.STANCE)
Kit.act(foe, 1.25, FOE, F.GUARD, "Out") -- el pisotón
Kit.act(foe, CUT, FOE + V(0, 0, -0.4), Kit.mix(F.GUARD, F.FOLD, 0.2), "Linear")
Kit.reel(foe, CUT + 0.07, F.FOLD, V(0, 1, -8.5))
Kit.act(foe, CUT + 0.42, V(0, 5, -32), F.THROWN, "Linear", { spin = V(30, 0, 0) })
Kit.act(foe, CUT + 1.2, V(0, 15, -80), F.LIMP, "Out", { spin = V(390, 0, 60) })
Kit.act(foe, CUT + 2.1, V(0, 0, -92), F.FLAT, "In", { spin = V(360, 0, 0) })
Kit.act(foe, 5.95, V(0, 0, -92), F.FLAT, "Hold")
Kit.act(foe, 5.96, FOE, F.FLAT, "Linear") -- vuelve a su sitio en el corte de cámara
Kit.act(foe, 6.18, FOE, F.KNEEL, "InOut")
Kit.rest(foe, 6.4)

return Impact.finish({
	id = "Acero",
	displayName = "Corte Serio",
	dur = 6.4,
	hits = { { at = CUT + 0.12, damage = 45 } },
	attacker = me.keys,

	victim = foe.keys,

	shots = {
		{ at = 0, from = V(2.2, 1.5, -4.2), to = V(1.5, 1.4, -3.6), look = V(0, 1.4, 0), fov = 52, fovTo = 44 },
		{ at = 0.95, from = V(6.5, -1.9, -7), to = V(5, -2, -8.4), look = "attacker", lift = V(0, 0.4, 0), fov = 60, fovTo = 50, roll = -7, rollTo = -11 },
		{ at = 1.75, from = V(8.5, -1.6, 4.5), to = V(6.6, -1.8, 3), look = V(0, 0, -0.8), fov = 54, fovTo = 42, roll = 6 },
		{ at = CUT - 0.12, from = V(11, 0.6, -2.6), look = V(0, 0.2, -3.4), fov = 58, fovTo = 66, roll = -5 },
		{ at = CUT + 0.4, from = V(3.5, 0.6, 6.5), to = V(4, 6, 13), look = V(0, 2, -14), lookTo = V(0, 1, -16), fov = 76, fovTo = 70, ease = "Out" },
		{ at = 5.95, from = V(5, 3, 11), look = V(0, 1, -4), fov = 66 },
	},
	screen = {
		{ kind = "Dim", at = 0.95, dur = CUT - 0.95, amount = { 0, 0.55, 0.7, 0.75 } },
		{ kind = "Dim", at = CUT - 0.1, dur = 0.2, amount = 1 },
		{ kind = "Void", at = CUT - 0.1, dur = 0.2, color = BLACK, dist = 45, attacker = WHITE, victim = WHITE },
		{ kind = "Lines", at = CUT + 0.1, dur = 0.3, color = BLACK },
		{ kind = "Void", at = CUT + 0.1, dur = 0.3, color = WHITE, dist = 2, attacker = BLACK, victim = BLACK },
		{ kind = "Fill", at = CUT + 0.4, dur = 0.35, color = WHITE, trans = { 0, 1 } },
	},
	beats = {
		{ at = 0.3, pos = "attacker", layers = {
			Kit.gust("attacker", AIR, 10, 0.5),
			{ kind = "Sound", sound = "SFX_Swing", pitch = 0.5, volume = 0.4 },
		} },
		{ at = 1, pos = "attacker", camera = { shake = 0.3, roughness = 5 }, layers = {
			Kit.gather("weapon", WHITE, AIR, 46, 1.3),
			Kit.gust("attacker", AIR, 9, 0.5), -- poco: que no tape la carga
			{ kind = "Orbit", count = 16, floor = true, size = 0.55, radius = { 6, 4.6, 3.6 }, rise = { -0.4, 2, 5 }, spread = 3, turns = 0.35, dur = 1.5, fling = 26 },
			{ kind = "Emit", tier = 2, over = 1.2, texture = "TX_WindArc", frame = "attacker", count = 12, props = { Lifetime = range(0.3, 0.5), Speed = range(0, 2), SpreadAngle = Vector2.new(180, 180), Rotation = range(-180, 180), RotSpeed = range(-300, 300), Size = num(12, 7, 4), Transparency = num(1, 0.4, 1), Color = col(WHITE, AIR) } },
			{ kind = "Sound", sound = "SFX_Escarcha_Wind", pitch = 0.8, volume = 0.8 },
		} },
		-- El filo cruza la pantalla: una línea y nada más.
		{ at = CUT - 0.06, pos = "attacker", camera = { shake = 0.9, roughness = 16, hitstop = 0.1 }, layers = {
			{ kind = "Mesh", shape = "Needle", frame = "attacker", offset = V(0, 0.2, -3), rot = V(0, 90, 4), dur = 0.2, scale = { 12, 22 }, color = WHITE, trans = { 0, 0, 1 } },
			{ kind = "Mesh", shape = "Core", frame = "attacker", offset = V(0, 0.4, 0), rot = V(6, 0, 4), dur = 0.24, spin = 150, scale = { 0.7, 1.1 }, color = WHITE, trans = { 0, 0, 1 } },
			{ kind = "Sound", sound = "SFX_Swing_Heavy", pitch = 0.8, volume = 1 },
		} },
		{ at = CUT + 0.36, pos = V(0, 0, -4), camera = { shake = 1, roughness = 9, fov = 14 }, layers = Beats.join({
			{ kind = "Ridge", count = 34, length = 95, spread = 20, size = 8.5, over = 0.3, hold = 2.6 },
			{ kind = "Ridge", tier = 2, count = 20, length = 85, spread = 30, size = 6.5, over = 0.34, hold = 2.5 },
			{ kind = "Debris", floor = true, count = 44, speed = 44, up = 52, size = 1.5, dur = 2.6, ring = 5 },
			-- Medias lunas de aire que corren por la zanja.
			{ kind = "Mesh", shape = "Clean", frame = "stage", offset = V(0, 2, -6), rot = V(0, 0, 88), travel = V(0, 0, -90), dur = 0.6, ease = Enum.EasingStyle.Quad, spin = 40, scale = { 0.9, 2.2 }, color = { WHITE, AIR }, trans = { 0.05, 0.4, 1 } },
			{ kind = "Mesh", shape = "Laminar", frame = "stage", at = 0.06, offset = V(0, 0, -6), rot = V(0, 0, 4), travel = V(0, 0, -80), dur = 0.7, ease = Enum.EasingStyle.Quad, spin = 60, scale = { 1.2, 2.8 }, color = { WHITE, AIR }, trans = { 0.2, 0.5, 1 } },
			{ kind = "Sound", sound = "SFX_Hit_Heavy", pitch = 0.45, volume = 1 },
		}, Beats.shock(WHITE, STONE), Beats.strokes(WHITE, AIR, 7, 0.4)) },
		{ at = CUT + 0.42, pos = V(0, 0, -30), camera = { shake = 0.5, roughness = 6 }, layers = Beats.join(Beats.smoke(hex("#b9b6bb"), STONE), Beats.burst(WHITE, AIR, 46)) },
		{ at = CUT + 0.55, pos = V(0, 0, -62), layers = Beats.join(Beats.smoke(hex("#c4c1c6"), STONE), {
			{ kind = "Emit", frame = "ground", over = 0.8, texture = "TX_Smoke_4x4", ring = 14, count = 44, props = { Lifetime = range(2, 3.4), Speed = range(24, 66), Drag = 1.3, EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(34, 34), Rotation = range(-180, 180), RotSpeed = range(-20, 20), Size = num(12, 26, 34), Transparency = num(0.15, 0.35, 0.6, 1), Color = col(hex("#cfccd1"), STONE), LightInfluence = 0.7 } },
			{ kind = "Debris", floor = true, count = 26, speed = 40, up = 80, size = 3, dur = 3, ring = 8 },
		}) },
	},
}, {
	palette = { light = WHITE, color = AIR, dark = BLACK, dust = STONE },
	charge = { { 1.05, 2.3 } },
	kicks = { 1, CUT - 0.1 },
})
