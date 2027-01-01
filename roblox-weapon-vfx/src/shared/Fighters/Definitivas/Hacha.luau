--!strict
-- HACHA · PATÍBULO. Un pisotón lo levanta del suelo, dos hachazos lo mandan lejos, lo engancha del
-- cuello y lo pone de rodillas. Levanta el hacha, espera... y la deja caer.

local Kit = require(script.Parent.Parent.Parent.UltKit)
local Stage = require(script.Parent.Stage)
local V = Vector3.new
local F, B = Kit.F, Kit.B

local me, foe = Kit.actor(), Kit.actor(true)

local STOMP, FIRST, SECOND, HOOK, FALL = 0.52, 1.02, 2.06, 2.66, 4.2

Kit.act(me, 0, V(0, 0, 0), F.READY)
-- Rodilla arriba, cuerpo atrás, y el pie revienta el suelo.
Kit.act(me, 0.3, V(0, 0, 0.2), Kit.mix(B.SWING.load, B.SWING.hit, 0.1), "Out")
Kit.act(me, STOMP - 0.09, V(0, 0, 0.25), B.SWING.load, "Linear")
Kit.act(me, STOMP + 0.015, V(0, 0, -0.5), F.STOMP, "In")
Kit.act(me, STOMP + 0.12, V(0, 0, -0.6), Kit.mix(F.STOMP, F.COIL, 0.3), "Out")
Kit.blow(me, FIRST, B.SWING, V(0, 0, -0.7), V(0, 0, -2.6), { ready = 0.8 })
-- Arrastra el hacha corriendo y la cruza de vuelta.
Kit.act(me, 1.34, V(0, 0, -2.6), F.COIL, "InOut")
Kit.sprint(me, 1.42, 1.8, V(0, 0, -9.2), {})
Kit.blow(me, SECOND, B.BACKSWING, V(0, 0, -9.6), V(0, 0, -11), { ready = 1.9 })
-- Engancha la nuca con la barba del hacha y tira hacia abajo.
Kit.blow(me, HOOK, B.HAUL, V(0, 0, -11.4), V(0, 0, -11), { ready = 2.4, past = V(0, 0, -10.6) })
-- El verdugo: se cuadra, sube el hacha poco a poco y aguanta.
Kit.act(me, 3.02, V(0, 0, -10.6), F.READY, "InOut")
Kit.act(me, 3.42, V(0, 0, -10.6), Kit.mix(F.READY, F.RAISE, 0.75), "InOut")
Stage.hold(me, 3.62, 3.84, V(0, 0, -10.6), F.RAISE, B.CHOP.load)
Kit.blow(me, FALL, B.CHOP, V(0, 1.6, -10.5), V(0, 0, -11.2), { ready = 3.98, past = V(0, 0, -11.2), rest = FALL + 0.55 })
-- Está clavada: tira una vez, tira otra, y al hombro.
Kit.act(me, FALL + 0.8, V(0, 0, -11.1), Kit.mix(B.CHOP.hit, B.HAUL.hit, 0.3), "Out")
Kit.act(me, FALL + 0.95, V(0, 0, -11.1), B.CHOP.hit, "InOut")
Kit.act(me, FALL + 1.2, V(0, 0, -10.8), B.HAUL.hit, "Out")
Kit.act(me, FALL + 1.65, V(0, 0, -10.6), F.SHOULDER, "InOut")

Kit.act(foe, 0, V(0, 0, -6), F.GUARD)
Kit.act(foe, STOMP, V(0, 0, -6.1), F.GUARD, "InOut")
Kit.reel(foe, STOMP, F.SNAP, V(0, 1.6, -6.3))
Kit.act(foe, 0.86, V(0, 2.8, -6.6), F.LIMP, "Out", { spin = V(16, 0, 8) })
Kit.reel(foe, FIRST, F.FOLD, V(0, 2.2, -9), { spin = V(0, 0, 0) })
Kit.act(foe, 1.4, V(0, 0, -14), F.BRAKE, "In")
Kit.act(foe, 1.72, V(0, 0, -15), F.FOLD, "Out")
Kit.reel(foe, SECOND, F.REEL_L, V(0.3, 0.2, -15.8))
Kit.act(foe, 2.4, V(0.2, 0, -16.2), Kit.mix(F.REEL_L, F.FOLD, 0.5), "InOut")
Kit.reel(foe, HOOK, F.FOLD, V(0, 0, -15.2))
Kit.act(foe, HOOK + 0.24, V(0, 0, -15.2), F.SPENT, "InOut")
Kit.act(foe, 3.5, V(0, 0, -15.2), Kit.with(F.SPENT, { HD = V(-12, 6, 0) }), "InOut")
-- Levanta la cabeza justo a tiempo de verla.
Kit.act(foe, 3.86, V(0, 0, -15.2), Kit.with(F.SPENT, { HD = V(34, 0, 0) }), "InOut")
Kit.act(foe, FALL, V(0, 0, -15.2), Kit.with(F.SPENT, { HD = V(38, 0, 0) }), "Linear")
Kit.act(foe, FALL + 0.05, V(0, 0, -15.6), F.FLAT, "Out")
Kit.act(foe, FALL + 0.2, V(0, 1.5, -16.2), F.LIMP, "Out", { spin = V(56, 0, 0) })
Kit.act(foe, FALL + 0.48, V(0, 0, -17), F.FLAT, "In", { spin = V(0, 0, 0) })

return Stage.finish({
	id = "UL_Hacha", displayName = "Patíbulo", weapon = "Hacha",
	dur = FALL + 1.75, attacker = me.keys, victim = foe.keys,
	hits = { { at = STOMP, damage = 6 }, { at = FIRST, damage = 9 }, { at = SECOND, damage = 9 }, { at = HOOK, damage = 6 }, { at = FALL, damage = 28 } },
	shots = {
		{ at = 0, from = V(7, -1, 1.5), to = V(6.6, -1.4, 0.8), look = V(0, 0, -2), lookTo = V(0, -0.4, -2.6), fov = 62, fovTo = 58 },
		{ at = STOMP + 0.1, from = V(12, 2, 0), to = V(13, 2, -6), look = V(0, 0.6, -5), lookTo = V(0, 0.4, -9), fov = 62 },
		{ at = 1.6, from = V(-12, 1.6, -9), to = V(-11, 1.2, -12), look = V(0, 0, -11), lookTo = V(0, 0, -13.5), fov = 62 },
		{ at = HOOK + 0.2, from = V(9, -1.4, -14), to = V(8, -2, -13.6), look = V(0, 0.8, -13), lookTo = V(0, 2, -12.6), fov = 62, fovTo = 56 },
		{ at = FALL - 0.1, from = V(12, 4, -8), to = V(11, 2.4, -7), look = V(0, 1, -13), lookTo = V(0, -0.6, -13.6), fov = 70, fovTo = 58, ease = "Out" },
	},
}, { "#fff6e6", "#ff9a2e", "#7a2606", "#8c7f76" }, { kicks = { 1.43 } })
