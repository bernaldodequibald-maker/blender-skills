--!strict
-- JUICIO ESTOICO (Oro Real). Referencia: video 2, 3:59-4:04. Salta fuera de cuadro, cae
-- como columnas de luz, el mapa se apaga bajo un foco, aros en tensión y estallido.

local Beats = require(script.Parent.Parent.Beats)
local C = require(script.Parent.Parent.Curves)
local Impact = require(script.Parent.Parent.Impact)
local Kit = require(script.Parent.Parent.UltKit)
local num, col, hex, range = C.num, C.col, C.hex, C.range
local V = Vector3.new

local WHITE, GOLD, DEEP, AMBER, BLACK = hex("#fffdf2"), hex("#ffc93c"), hex("#d98a08"), hex("#8a4a02"), hex("#000000")
local LINEAR = Enum.EasingStyle.Linear
local TOP = Enum.NormalId.Top
local JUMP, LAND, BOOM = 0.42, 1.75, 3.35

-- Aro perfecto alrededor del punto de tensión.
local function halo(at: number, rot: Vector3, size: number, dur: number): any
	return { kind = "Mesh", at = at, shape = "ThinRing", rot = rot, dur = dur, ease = LINEAR, spin = 240, scale = { size * 0.2, size, size * 1.04, size * 1.08 }, color = { WHITE, GOLD }, trans = { 0, 0, 0.1, 0.4 } }
end

local F, B = Kit.F, Kit.B
local FOE = V(0, 0, -6)
local me, foe = Kit.actor(), Kit.actor(true)
Kit.act(me, 0, V(0, 0, 0), Kit.IDLE)
Kit.act(me, 0.2, V(0, 0, 0), Kit.mix(F.SQUAT, F.STANCE, 0.12), "Out")
Kit.act(me, JUMP - 0.02, V(0, 0, 0), F.SQUAT, "Linear")
-- Despega estirado como una lanza y da una voltereta en lo más alto.
Kit.act(me, JUMP + 0.09, V(0, 5, 0), F.LAUNCH, "In")
Kit.act(me, JUMP + 0.45, V(0, 54, 0), Kit.mix(F.LAUNCH, F.HOVER, 0.25), "Linear", { turn = 360 })
Kit.act(me, 1.02, V(0, 74, -0.6), F.TUCK, "Out", { spin = V(-210, 0, 0) })
Kit.act(me, 1.3, V(0, 76, -2), B.CRUSH.load, "Linear", { spin = V(-360, 0, 0) })
Kit.act(me, 1.42, V(0, 74, -2.6), Kit.mix(B.CRUSH.hit, B.CRUSH.load, 1.08), "Linear")
-- Rodilla y puño al suelo a la vez.
Kit.act(me, LAND, V(0, 0, -2.6), B.CRUSH.hit, "In")
Kit.act(me, LAND + 0.1, V(0, 0, -2.6), B.CRUSH.follow, "Out")
Kit.act(me, 2.3, V(0, 0, -2.6), B.CRUSH.hit, "InOut")
-- Se yergue y carga la palma entera.
Kit.act(me, 2.66, V(0, 0, -2), F.TAUNT, "InOut")
Kit.blow(me, BOOM, B.PALM, V(0, 0, -1), V(0, 0, -2.4), { ready = 2.94, past = V(0, 0, -2.8) })
Kit.act(me, BOOM + 0.34, V(0, 0, -2.8), B.PALM.hit, "Linear")
-- El retroceso lo arrastra hacia atrás.
Kit.act(me, BOOM + 0.66, V(0, 0, 0.4), B.BURST.hit, "Out")
Kit.act(me, BOOM + 1.1, V(0, 0, 1.8), F.SKID, "InOut")
Kit.act(me, 5.5, V(0, 0, 1.8), Kit.mix(F.SKID, F.SPENT, 0.35), "Linear")
Kit.act(me, 6.15, V(0, 0, 1), F.VICTORY, "InOut")
Kit.act(me, 6.6, V(0, 0, 0.8), Kit.mix(F.VICTORY, F.SHOULDER, 0.15), "Linear")
Kit.rest(me, 7.1)

Kit.act(foe, 0, FOE, Kit.IDLE)
Kit.act(foe, 0.7, FOE, Kit.with(F.STANCE, { HD = V(42, 0, 0) })) -- mira hacia arriba
Kit.act(foe, 1.3, FOE, Kit.with(F.GUARD, { HD = V(58, 0, 0) }), "InOut")
Kit.act(foe, LAND - 0.02, FOE + V(0, 0, -0.4), Kit.with(F.GUARD, { HD = V(62, 0, 0), WS = V(14, -14, 0) }), "Linear")
Kit.reel(foe, LAND, F.SNAP, FOE + V(0, 1, -1.6), { moving = true })
-- Suspendida dentro de los aros.
Kit.act(foe, 2.35, FOE + V(0, 2.5, -1), F.LIMP, "Out")
Kit.act(foe, BOOM, FOE + V(0, 3, -1), Kit.mix(F.LIMP, F.FOLD, 0.25), "Linear", { spin = V(10, 0, 0) })
Kit.reel(foe, BOOM, F.FOLD, FOE + V(0, 3.4, -3.4), { spin = V(0, 0, 0), moving = true })
Kit.act(foe, BOOM + 0.4, FOE + V(0, 10, -17), F.THROWN, "Linear", { spin = V(120, 0, 0) })
Kit.act(foe, BOOM + 0.95, FOE + V(0, 14, -29), F.LIMP, "Out", { spin = V(320, 0, 0) })
Kit.act(foe, BOOM + 1.7, FOE + V(0, 0, -34), F.FLAT, "In", { spin = V(360, 0, 0) })
Kit.act(foe, 6.35, FOE + V(0, 0, -34), F.FLAT, "Hold")
Kit.act(foe, 6.37, FOE, F.FLAT, "Linear")
Kit.act(foe, 6.75, FOE, F.KNEEL, "InOut")
Kit.rest(foe, 7.15)

return Impact.finish({
	id = "OroReal",
	displayName = "Juicio Estoico",
	dur = 7.2,
	hits = { { at = LAND, damage = 10 }, { at = BOOM, damage = 38 } },
	attacker = me.keys,

	victim = foe.keys,

	shots = {
		{ at = 0, from = V(7, 0.6, 8), to = V(6, 0, 7), look = "attacker", fov = 62, fovTo = 54 },
		{ at = JUMP + 0.03, from = V(5, 34, 58), to = V(5, 40, 62), look = V(0, 26, -5), lookTo = V(0, 44, -5), fov = 70, fovTo = 74 },
		{ at = 1.3, from = V(-9, 42, 46), to = V(-7, 22, 34), look = V(0, 40, -4), lookTo = V(0, 2, -5), fov = 74, fovTo = 70, ease = "In" },
		{ at = LAND, from = V(1, 9, 20), to = V(0, 6.5, 16), look = V(0, 1, -5), fov = 74, fovTo = 56, ease = "InOut" },
		{ at = BOOM + 0.32, from = V(-6, 1, 14), to = V(-7, 3.4, 22), look = V(0, 5, -8), fov = 76, fovTo = 70, ease = "Out" },
		{ at = 6.35, from = V(5, 3, 11), look = V(0, 1, -4), fov = 66 },
	},
	screen = {
		{ kind = "Dim", at = LAND, dur = BOOM - LAND, amount = { 0.8, 0.97, 0.97, 0.97 } },
		{ kind = "Void", at = LAND, dur = BOOM - LAND, color = hex("#040302"), dist = 60 },
		{ kind = "Fill", at = LAND, dur = 0.2, color = WHITE, trans = { 0.05, 1 } },
		-- El blanco se va comiendo la pantalla antes del estallido.
		{ kind = "Fill", at = BOOM - 0.34, dur = 0.34, color = WHITE, trans = { 1, 0.6, 0 } },
		{ kind = "Fill", at = BOOM, dur = 0.22, color = WHITE, trans = 0 },
		{ kind = "Void", at = BOOM + 0.22, dur = 0.1, color = BLACK, dist = 2, attacker = GOLD, victim = GOLD },
		{ kind = "Void", at = BOOM + 0.32, dur = 0.55, color = { hex("#ffb21c"), hex("#ff9408") }, dist = 90, trans = { 0, 0, 1 } },
		{ kind = "Grade", at = BOOM + 0.32, dur = 1, contrast = 0.1, tint = hex("#ffe0a0"), trans = { 0, 1 } },
	},
	beats = {
		{ at = 0.05, pos = "attacker", layers = {
			Kit.gather("attacker", WHITE, GOLD, 30, 0.35),
			{ kind = "Mesh", shape = "Mandala", frame = "ground", dur = 0.6, spin = 60, scale = { 1, 5 }, color = { WHITE, GOLD }, trans = { 0.1, 0.2, 1 } },
			{ kind = "Sound", sound = "SFX_Oro_Chime", volume = 0.8 },
		} },
		{ at = JUMP, pos = "attacker", camera = { shake = 0.7, roughness = 12 }, layers = Beats.join({
			{ kind = "Beam", mode = "column", even = true, count = 1, ring = 0, length = 90, width = 2.6, taper = 1, dur = 0.5, grow = { 0.4, 1 }, widthCurve = { 1, 0.5, 0 }, color = col(WHITE, GOLD), brightness = 3 },
			{ kind = "Crater", count = 10, radius = 4, size = 1.8, hold = 1.4 },
			{ kind = "Emit", frame = "attacker", follow = true, over = 0.4, texture = "TX_Glow", count = 14, props = { Lifetime = range(0.35), Speed = range(0), Size = num(8, 3, 0), Color = col(WHITE, GOLD), LightEmission = 1, Brightness = 4 } },
			{ kind = "Sound", sound = "SFX_Swing_Heavy", pitch = 0.8, volume = 1 },
		}, Beats.shock(GOLD, hex("#c9bfae"))) },
		-- Columnas que caen antes que él, cada una con su gemela negra.
		{ at = 1.2, pos = "victim", layers = {
			{ kind = "Beam", mode = "column", count = 7, ring = 8, length = 110, width = 3.2, taper = 0.6, dur = 0.6, grow = { 1, 1 }, widthCurve = { 0, 1, 0.8, 0 }, color = col(WHITE, GOLD, DEEP), brightness = 3 },
			{ kind = "Beam", mode = "column", count = 6, ring = 9.5, length = 90, width = 3, taper = 0.6, dur = 0.65, grow = { 1, 1 }, widthCurve = { 0, 1, 0.8, 0 }, emission = 0, brightness = 1, color = col(BLACK, BLACK) },
			{ kind = "Beam", at = 0.16, mode = "column", count = 6, ring = 13, length = 100, width = 1.8, taper = 0.6, dur = 0.5, grow = { 1, 1 }, widthCurve = { 0, 1, 0 }, color = col(WHITE, GOLD), brightness = 3 },
			{ kind = "Emit", frame = "attacker", follow = true, over = 0.5, texture = "TX_Glow", count = 18, props = { Lifetime = range(0.3), Speed = range(0), Size = num(12, 5, 0), Color = col(WHITE, GOLD), LightEmission = 1, Brightness = 5 } },
		} },
		{ at = LAND, pos = V(0, 0, -5), camera = { shake = 1, roughness = 11, fov = 12, hitstop = 0.08 }, layers = Beats.join(Beats.burst(WHITE, GOLD, 26), Beats.shock(WHITE, hex("#d9a94a")), Beats.rubble(1), {
			{ kind = "Cuts", even = true, count = 6, length = 70, width = 1, every = 0.01, dur = 0.9, color = { WHITE, GOLD, DEEP } },
			{ kind = "Sound", sound = "SFX_Oro_Impact", volume = 1 }, { kind = "Sound", sound = "SFX_Hit_Heavy", pitch = 0.7, volume = 1 },
		}) },
		-- Tensión bajo el foco.
		{ at = LAND + 0.12, pos = V(0, 1.2, -5.5), camera = { shake = 0.35, roughness = 6 }, layers = {
			{ kind = "Light", offset = V(0, 9, 3), color = hex("#ffab3a"), brightness = { 12, 20, 24, 40 }, range = { 34, 44 }, dur = BOOM - LAND - 0.12 },
			halo(0, V(0, 0, 0), 9, 1.4), halo(0.1, V(90, 0, 0), 6.4, 1.3), halo(0.22, V(62, 0, 24), 7.4, 1.2), halo(0.34, V(62, 0, -24), 7.4, 1.1), halo(0.5, V(0, 0, 0), 13, 0.95),
			{ kind = "Mesh", shape = "Mandala", frame = "ground", dur = 1.4, ease = LINEAR, spin = 200, scale = { 2, 8, 8.4, 8.8 }, color = { GOLD, WHITE }, trans = { 0.2, 0.1 } },
			-- Núcleo que se hincha.
			{ kind = "Mesh", shape = "Ball", dur = 1.45, ease = Enum.EasingStyle.Quad, easeDir = Enum.EasingDirection.In, scale = { 0.4, 1.8, 7 }, color = { GOLD, WHITE }, trans = { 0.5, 0.25, 0 } },
			{ kind = "Emit", over = 1.2, texture = "TX_Glow", count = 9, props = { Lifetime = range(0.4), Speed = range(0), Size = num(9, 20, 24), Transparency = num(0.6, 0.5, 1), Color = col(WHITE, GOLD), LightEmission = 1, Brightness = 3 } },
			{ kind = "Beam", mode = "radial", at = 0.5, count = 9, even = true, inner = 2, length = 13, width = 0.9, taper = 0.05, dur = 0.8, grow = { 0.2, 1 }, widthCurve = { 0.3, 1, 0.6 }, emission = 0, brightness = 1, color = col(BLACK, AMBER) },
			Kit.gather("impact", WHITE, GOLD, 70, 1.1),
			{ kind = "Orbit", count = 18, even = true, floor = true, size = 1, radius = { 11, 10, 8, 4 }, rise = { -0.4, 1, 2.5, 4 }, turns = 0.6, dur = 1.4, fling = 80 },
			{ kind = "Sound", sound = "SFX_Oro_Chime", pitch = 0.6, volume = 1 },
		} },
		{ at = BOOM, pos = V(0, 1, -6), camera = { shake = 1, roughness = 8 }, layers = { { kind = "Sound", sound = "SFX_Oro_Impact", pitch = 0.6, volume = 1 }, { kind = "Sound", sound = "SFX_Hit_Heavy", pitch = 0.35, volume = 1 } } },
		{ at = BOOM + 0.3, pos = V(0, 0, -6), camera = { shake = 1, roughness = 8, fov = 16, vignette = 0.4, vignetteColor = DEEP }, layers = Beats.join({
			Kit.dome("ground", { WHITE, hex("#ffe59a"), GOLD }, { 5, 18, 24 }, 0.6, { 0.1, 0.55, 1 }),
			{ kind = "Mesh", shape = "ThinRing", frame = "ground", offset = V(0, 1, 0), dur = 0.9, scale = { 5, 44 }, color = { WHITE, GOLD }, trans = { 0, 1 } },
			{ kind = "Mesh", shape = "ThinRing", frame = "ground", offset = V(0, 9, 0), dur = 0.8, scale = { 4, 26 }, color = { WHITE, GOLD }, trans = { 0, 1 } },
			{ kind = "Beam", mode = "column", even = true, count = 1, ring = 0, length = 100, width = 9, taper = 1, dur = 0.9, grow = { 1, 1 }, widthCurve = { 1, 0.5, 0 }, color = col(WHITE, GOLD), brightness = 3, veil = 0.1 },
			{ kind = "Beam", mode = "column", even = true, tier = 2, at = 0.08, count = 8, ring = 15, length = 46, width = 1.2, taper = 0, dur = 0.9, grow = { 0.3, 1 }, widthCurve = { 1, 0.7, 0 }, color = col(WHITE, GOLD, DEEP), brightness = 3 },
			{ kind = "Mesh", shape = "Mandala", frame = "ground", dur = 2.6, spin = 40, scale = { 6, 22 }, color = { GOLD, DEEP, AMBER }, trans = { 0.05, 0.25, 1 } },
			{ kind = "Cuts", even = true, count = 8, length = 90, width = 1, every = 0.01, dur = 1.5, color = { WHITE, GOLD, DEEP } },
			{ kind = "Emit", over = 0.5, texture = "TX_Square", count = 70, props = { Lifetime = range(1, 2.2), Speed = range(20, 70), Drag = 2, EmissionDirection = TOP, SpreadAngle = Vector2.new(80, 80), Acceleration = V(0, -8, 0), Rotation = range(45), Size = num(0.7, 0.5, 0), Color = col(WHITE, GOLD), Brightness = 5, LightEmission = 0.6 } },
			{ kind = "Debris", floor = true, count = 40, speed = 48, up = 50, size = 1.6, dur = 2.6, ring = 7 },
			Kit.lamp("ground", GOLD, { 26, 0 }, { 55, 55 }, 1.2),
		}, Beats.shock(WHITE, hex("#b59a6a")), Beats.rubble(1.6), Beats.smoke(hex("#d9cbb0"), hex("#8a8078")), Beats.strokes(WHITE, GOLD, 6, 0.4)) },
	},
}, {
	palette = { light = WHITE, color = GOLD, dark = AMBER, dust = DEEP },
	charge = { { 0.1, JUMP }, { 2.5, BOOM - 0.2 } },
	kicks = { JUMP, BOOM - 0.1 },
	frames = { LAND },
})
