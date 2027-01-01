--!strict
-- TORNADO TERRIBLE (Escarcha). Referencia: video 4, 6:06-6:24. Agarre, primer plano con
-- aura, mundo negro con rayos y un tornado enorme que arranca el suelo.

local Beats = require(script.Parent.Parent.Beats)
local C = require(script.Parent.Parent.Curves)
local Impact = require(script.Parent.Parent.Impact)
local Kit = require(script.Parent.Parent.UltKit)
local num, col, hex, range = C.num, C.col, C.hex, C.range
local V = Vector3.new

local WHITE, FROST, TEAL, DEEP, BLACK = hex("#ffffff"), hex("#dff4ff"), hex("#8fd0de"), hex("#4d8fa8"), hex("#000000")
local AURA = hex("#55e8e0")
local TOP = Enum.NormalId.Top
local LINEAR = Enum.EasingStyle.Linear
local GRAB, NIGHT, STORM, SLAM = 0.6, 1.95, 3.2, 6.9

-- Pared del tornado: láminas opuestas por piso, cada uno más ancho y con su propio giro.
local function funnel(): { any }
	local layers = {}
	for i = 0, 9 do
		local size = 0.5 + 0.17 * i + 0.014 * i * i
		for side = 0, 1 do
			table.insert(layers, {
				kind = "Mesh", shape = if i < 5 and (i + side) % 3 == 0 then "Clean" else "Laminar", frame = "ground", tier = if i % 2 == 0 then 1 else 2,
				offset = V(math.sin(i * 0.9) * 1.6, 1 + 3.9 * i, math.cos(i * 0.9) * 1.6), rot = V(5 - 10 * side, 180 * side + 50 * i, 5),
				at = 0.05 * i, dur = SLAM - STORM - 0.05 * i, spin = 2300 - 90 * i, ease = LINEAR,
				scale = { size * 0.3, size, size * 1.05, size * 1.1, size * 1.2, size * 1.25, size * 1.6 },
				color = if side == 0 then { WHITE, FROST } else { FROST, TEAL }, trans = { 0.3, 0.35, 0.35, 0.35, 0.4, 0.5, 1 },
			})
		end
	end
	return layers
end

local F, B = Kit.F, Kit.B
local FOE = V(0, 0, -6)
local me, foe = Kit.actor(), Kit.actor(true)
Kit.act(me, 0, V(0, 0, 0), Kit.IDLE)
-- Carga la zurda y se lanza a por el cuello; luego lo alza con un brazo.
Kit.blow(me, GRAB, B.GRAB, V(0, 0, 1), V(0, 0, -2.5), { ready = 0.28, past = V(0, 0, -2.6) })
Kit.act(me, 0.92, V(0, 0, -2.4), Kit.mix(B.GRAB.hit, B.GRAB.follow, 1.12), "Out")
Kit.act(me, 1.38, V(0, 0, -0.6), B.GRAB.follow, "Linear")
-- Se encoge abrazado y se abre de golpe.
Kit.act(me, 1.62, V(0, 0, 0), Kit.mix(B.BURST.load, B.BURST.hit, 0.12), "Out")
Kit.act(me, NIGHT - 0.02, V(0, 0, 0.2), B.BURST.load, "Linear")
Kit.act(me, NIGHT + 0.08, V(0, 1.4, 0), B.BURST.hit, "In")
Kit.act(me, NIGHT + 0.16, V(0, 1.7, 0), B.BURST.follow, "Out")
Kit.act(me, 2.62, V(0, 2.4, 0), F.HOVER, "InOut")
Kit.act(me, STORM - 0.2, V(0, 2.6, 0.6), F.TUCK, "InOut", { turn = -80 })
-- Sale girando hacia arriba y remueve la tormenta, un brazo cada vez.
Kit.act(me, STORM + 0.14, V(0, 5, 3), F.LAUNCH, "Out", { turn = 440 })
Kit.act(me, 3.88, V(1.4, 5.8, 3), F.STIR, "InOut", { turn = -14 })
Kit.act(me, 4.46, V(-1.4, 6.4, 3.4), F.STIR_L, "InOut", { turn = 28 })
Kit.act(me, 5.06, V(1.4, 7, 3.8), F.STIR, "InOut", { turn = -28 })
Kit.act(me, 5.66, V(-1, 7.6, 4), F.STIR_L, "InOut", { turn = 28 })
-- Junta los puños detrás de la nuca y baja con todo.
Kit.act(me, SLAM - 0.62, V(0, 9, 4), Kit.mix(B.SMASH.load, F.STIR, 0.2), "InOut", { turn = -14 })
Kit.act(me, SLAM - 0.24, V(0, 10.4, 4.4), B.SMASH.load, "Linear", { spin = V(8, 0, 0) })
Kit.act(me, SLAM + 0.01, V(0, 0, 1), B.SMASH.hit, "In", { spin = V(0, 0, 0) })
Kit.act(me, SLAM + 0.1, V(0, 0, 1), B.SMASH.follow, "Out")
Kit.act(me, SLAM + 0.4, V(0, 0, 1), B.SMASH.hit, "InOut")
Kit.act(me, SLAM + 0.95, V(0, 0, 1), Kit.mix(B.SMASH.hit, F.SPENT, 0.3), "Linear")
Kit.act(me, 8.3, V(0, 0, 0.6), F.TAUNT, "InOut")
Kit.rest(me, 8.8)

Kit.act(foe, 0, FOE, Kit.IDLE)
Kit.act(foe, 0.42, FOE, F.GUARD, "Out")
Kit.reel(foe, GRAB, F.SNAP, FOE)
Kit.act(foe, 0.95, FOE + V(0, 0.9, -0.2), F.LIMP, "Out", { spin = V(-22, 0, 0) })
Kit.act(foe, 1.4, FOE + V(0, 1.6, 0.4), Kit.mix(F.LIMP, F.FOLD, 0.35), "InOut")
Kit.act(foe, NIGHT + 0.05, FOE + V(0, 2.6, 0), Kit.mix(F.LIMP, F.FOLD, 0.2), "InOut")
Kit.act(foe, NIGHT + 0.16, FOE + V(0, 3.2, -1.2), F.SNAP, "Out")
Kit.act(foe, STORM, FOE + V(0, 5, -3), F.LIMP, "InOut", { spin = V(20, 40, 0) })
-- Atrapada en la pared del tornado: sube en espiral, cada vuelta en una postura.
Kit.act(foe, 3.8, V(-8, 9, -14), F.THROWN, "Linear", { spin = V(140, 220, 60) })
Kit.act(foe, 4.2, V(0, 13, -21), F.LIMP, "Linear", { spin = V(260, 400, 120) })
Kit.act(foe, 4.6, V(9, 16, -14), F.SNAP_L, "Linear", { spin = V(380, 580, 180) })
Kit.act(foe, 5, V(0, 20, -5), F.THROWN, "Linear", { spin = V(500, 760, 240) })
Kit.act(foe, 5.4, V(-10, 24, -14), F.LIMP_L, "Linear", { spin = V(620, 940, 300) })
Kit.act(foe, 5.8, V(0, 27, -23), F.THROWN, "Linear", { spin = V(740, 1080, 330) })
Kit.act(foe, 6.4, V(0, 31, -12), F.LIMP, "Out", { spin = V(760, 1080, 360) })
Kit.act(foe, SLAM, V(0, 0, -10), F.FLAT, "In", { spin = V(720, 1080, 360) })
Kit.act(foe, 8.35, V(0, 0, -10), F.FLAT, "Linear")
Kit.act(foe, 8.68, V(0, 0, -8), F.KNEEL, "InOut")
Kit.rest(foe, 8.98)

return Impact.finish({
	id = "Escarcha",
	displayName = "Tornado Terrible",
	dur = 9,
	hits = { { at = GRAB, damage = 5 }, { at = 4, damage = 5 }, { at = 4.9, damage = 5 }, { at = 5.8, damage = 5 }, { at = SLAM + 0.05, damage = 28 } },
	attacker = me.keys,

	victim = foe.keys,

	shots = {
		{ at = 0, from = V(8, 2, 5), to = V(7, 1.4, 2), look = V(0, 0.8, -3), fov = 64, fovTo = 56 },
		{ at = 1.25, from = V(-8.5, -1, -2.5), to = V(-7, -1.2, -3), look = "attacker", lift = V(0, -0.7, 0), fov = 56, fovTo = 44, roll = 6 },
		{ at = NIGHT, from = V(-9, -0.8, -8), to = V(-11, -1.4, -10), look = "attacker", lift = V(0, 0.6, 0), fov = 62, fovTo = 70, ease = "Out" },
		{ at = STORM - 0.55, from = V(1.2, 1, 6), to = V(1.6, -0.6, 7), look = "victim", rel = "attacker", fov = 60, fovTo = 52, roll = -10, rollTo = -14 },
		{ at = STORM, from = V(14, -1.4, 28), to = V(-10, 0, 37), look = V(0, 13, -9), lookTo = V(0, 19, -9), fov = 74, fovTo = 78, ease = "Linear" },
		{ at = 5.6, from = V(-22, 32, 26), to = V(-6, 34, 30), look = V(0, 16, -8), lookTo = "victim", fov = 72, fovTo = 60, ease = "Linear" },
		{ at = SLAM - 0.28, from = V(9, 1, 14), to = V(11, 4, 20), look = "victim", lookTo = V(0, 1, -8), fov = 72, fovTo = 66, ease = "Out" },
	},
	screen = {
		{ kind = "Dim", at = GRAB, dur = NIGHT - GRAB, amount = { 0, 0.4, 0.5 } },
		{ kind = "Void", at = NIGHT, dur = STORM - NIGHT - 0.1, color = hex("#020708"), dist = 34 },
		{ kind = "Dim", at = NIGHT, dur = STORM - NIGHT - 0.1, amount = 0.9 },
		{ kind = "Lines", at = NIGHT, dur = 0.45, color = AURA, trans = { 0, 0.35, 1 } },
		{ kind = "Fill", at = STORM - 0.1, dur = 0.45, color = WHITE, trans = { 0, 0.1, 1 } },
		{ kind = "Dim", at = STORM, dur = SLAM - STORM, amount = { 0.1, 0.35, 0.35, 0.35 } },
		{ kind = "Grade", at = STORM, dur = SLAM - STORM, contrast = 0.1, saturation = -0.35, tint = hex("#dff3fa"), trans = 0 },
		{ kind = "Void", at = SLAM, dur = 0.12, color = WHITE, dist = 2, attacker = BLACK, victim = BLACK },
		{ kind = "Fill", at = SLAM + 0.12, dur = 0.3, color = FROST, trans = { 0.1, 1 } },
	},
	beats = {
		{ at = 0.1, pos = "attacker", layers = {
			Kit.aura("TX_Wisp", AURA, DEEP, 44, STORM - 0.3, 3), Kit.gust("attacker", FROST, 14, 0.5),
			{ kind = "Light", frame = "attacker", offset = V(0, 4, 6), color = AURA, brightness = { 0, 1.5, 2, 3 }, range = { 18, 24 }, dur = NIGHT },
			{ kind = "Sound", sound = "SFX_Escarcha_Wind", pitch = 0.9, volume = 0.8 },
		} },
		{ at = GRAB, camera = { shake = 0.5, roughness = 11, hitstop = 0.05 }, layers = Beats.join(Beats.burst(WHITE, AURA, 13), {
			{ kind = "Spikes", count = 12, radius = 3.4, size = 3.6, lean = 34, hold = 0.9, color = FROST, trans = 0.25 },
			{ kind = "Mesh", shape = "ThinRing", rot = V(80, 0, 0), dur = 0.4, scale = { 1, 6 }, color = WHITE, trans = { 0, 1 } },
			Kit.ring(FROST, 22, 0.4), { kind = "Sound", sound = "SFX_Escarcha_Freeze", volume = 1 },
		}, Beats.wind(FROST, 6)) },
		{ at = 1.3, pos = "attacker", layers = {
			{ kind = "Orbit", frame = "attacker", offset = V(0, -3, 0), count = 16, floor = true, size = 0.9, radius = { 6, 5, 4 }, rise = { -0.3, 1.5, 3 }, spread = 4, turns = 0.5, dur = NIGHT - 1.25, fling = 40 },
			Kit.gather("attacker", WHITE, AURA, 40, 0.5),
		} },
		-- Mundo negro.
		{ at = NIGHT, pos = "attacker", camera = { shake = 0.7, roughness = 10, fov = 8 }, layers = {
			{ kind = "Beam", mode = "radial", count = 14, inner = 2, length = 34, width = 1.6, taper = 3, dur = 0.7, grow = { 0.4, 1 }, widthCurve = { 1, 0.6, 0 }, color = col(WHITE, AURA), brightness = 2, veil = 0.1 },
			{ kind = "Flurry", shape = "Brush", count = 12, every = 0.05, radius = { 5, 9 }, needles = 0.3, spread = 2, color = { WHITE, AURA, DEEP }, dur = 0.26 },
			{ kind = "Bolt", count = 5, inner = 2, length = 10, width = 0.22, dur = 0.9, color = { WHITE, AURA }, trans = { 0, 0, 1 } },
			Kit.glow("attacker", WHITE, AURA, num(6, 26, 30), 0.9, { props = { Lifetime = range(0.9), Speed = range(0), Size = num(6, 24, 28), Transparency = num(0.2, 0.5, 1), Color = col(WHITE, AURA), LightEmission = 1, Brightness = 3, ZOffset = -4 } }),
			{ kind = "Light", frame = "attacker", offset = V(0, 5, 7), color = AURA, brightness = { 9, 5, 8 }, range = { 26, 34 }, dur = STORM - NIGHT },
			{ kind = "Sound", sound = "SFX_Escarcha_Freeze", pitch = 0.6, volume = 1 },
		} },
		-- EL TORNADO.
		{ at = STORM, pos = V(0, 0, -9), camera = { shake = 1, roughness = 7, fov = 10 }, layers = Beats.join(funnel(), {
			{ kind = "Emit", frame = "ground", offset = V(0, 1, 0), over = 3.2, texture = "TX_Smoke_4x4", count = 130, props = { Lifetime = range(1.3, 2.2), Speed = range(18, 36), Drag = 0.4, EmissionDirection = TOP, SpreadAngle = Vector2.new(15, 15), Rotation = range(-180, 180), RotSpeed = range(160, 320), Size = num(8, 18, 32), Transparency = num(0.15, 0.3, 0.55, 1), Color = col(WHITE, TEAL, DEEP), LightInfluence = 0.3 } },
			{ kind = "Emit", frame = "ground", offset = V(0, 1.5, 0), ring = 7, over = 3, texture = "TX_Dust_4x4", count = 64, props = { Lifetime = range(0.8, 1.5), Speed = range(10, 34), Drag = 2, EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(60, 14), Rotation = range(-180, 180), RotSpeed = range(60, 140), Size = num(5, 13, 17), Transparency = num(0.2, 0.45, 1), Color = col(FROST, hex("#9db4bd")), LightInfluence = 0.5 } },
			{ kind = "Emit", tier = 2, frame = "ground", offset = V(0, 16, 0), over = 3, texture = "TX_WindArc", count = 30, props = { Lifetime = range(0.4, 0.7), Speed = range(0, 14), EmissionDirection = TOP, SpreadAngle = Vector2.new(60, 60), Rotation = range(-180, 180), RotSpeed = range(300, 520), Size = num(18, 36, 46), Transparency = num(0.5, 0.55, 1), Color = col(WHITE, FROST) } },
			{ kind = "Orbit", count = 46, floor = true, size = 3, radius = { 4, 7, 7.5, 8, 9 }, rise = { -1, 1, 4, 7, 10 }, spread = 22, funnel = 0.045, turns = 3.4, dur = SLAM - STORM - 0.4, fling = 60 },
			{ kind = "Orbit", tier = 2, shape = "Spike", count = 22, size = 4, material = Enum.Material.Glass, color = { WHITE, TEAL }, trans = 0.2, radius = { 5, 9, 10, 11 }, rise = { 0, 4, 8, 12 }, spread = 24, funnel = 0.04, turns = 4.2, dur = SLAM - STORM - 0.4, fling = 60 },
			{ kind = "Crater", count = 16, outer = 14, radius = 9, size = 3, tilt = 36, hold = 5 },
			{ kind = "Decal", texture = "TX_Decal_Frost", scale = { 14, 52 }, color = WHITE, trans = { 0.1, 0.1, 0.3, 1 }, dur = 6 },
			{ kind = "Sound", sound = "SFX_Escarcha_Wind", pitch = 0.5, volume = 1, dur = 3.6 },
			{ kind = "Sound", sound = "SFX_Hit_Heavy", pitch = 0.5, volume = 1 },
		}, Beats.shock(WHITE, FROST), Beats.strokes(WHITE, TEAL, 10, 1.4)) },
		{ at = 4.4, pos = V(0, 0, -9), camera = { shake = 0.6, roughness = 5 }, layers = Beats.join(Beats.strokes(WHITE, TEAL, 9, 1.4), Beats.wind(FROST, 8)) },
		{ at = 5.6, pos = V(0, 12, -9), camera = { shake = 0.5, roughness = 5 }, layers = Beats.strokes(WHITE, TEAL, 8, 1) },
		{ at = SLAM, pos = V(0, -1, -9), camera = { shake = 1, roughness = 9, fov = 12, hitstop = 0.1, vignette = 0.6, vignetteColor = hex("#cdeffc") }, layers = Beats.join({
			{ kind = "Spikes", count = 16, radius = 6, size = 9, lean = 30, hold = 1.5, color = { WHITE, TEAL }, trans = 0.15 },
			{ kind = "Spikes", count = 14, radius = 11, size = 5.5, lean = 44, hold = 1.4, color = { FROST, TEAL }, trans = 0.2 },
			{ kind = "Beam", mode = "column", even = true, count = 1, ring = 0, length = 60, width = 8, taper = 0.6, dur = 0.5, grow = { 1, 1 }, widthCurve = { 1, 0.5, 0 }, color = col(WHITE, AURA), brightness = 2, veil = 0.1 },
			{ kind = "Cracks", branches = 12, nodes = 6, length = 26, width = 0.6, dur = 1.8, color = { WHITE, FROST }, trans = { 0, 0.2, 1 } },
			Kit.lamp("ground", AURA, { 18, 0 }, { 40, 40 }, 0.8),
			{ kind = "Sound", sound = "SFX_Escarcha_Freeze", pitch = 0.7, volume = 1 },
			{ kind = "Sound", sound = "SFX_Hit_Heavy", pitch = 0.5, volume = 1 },
		}, Beats.shock(WHITE, FROST), Beats.burst(WHITE, AURA, 32), Beats.rubble(1.2), Beats.smoke(hex("#eefaff"), hex("#9fcbd8"))) },
	},
}, {
	palette = { light = WHITE, color = AURA, dark = DEEP, dust = FROST },
	charge = { { 0.12, 0.45 }, { 1.45, NIGHT } },
	kicks = { GRAB - 0.1 },
	frames = { GRAB + 0.02 },
})
