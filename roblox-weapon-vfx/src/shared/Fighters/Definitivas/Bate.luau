--!strict
-- BATE · LUNA LLENA. Señala al cielo adonde lo va a mandar. Dos batazos, lo sube hasta que se pierde de vista,
-- vuelve a la caja, se coloca con calma... y cuando baja, lo saca del estadio.

local Kit = require(script.Parent.Parent.Parent.UltKit)
local Stage = require(script.Parent.Stage)
local V = Vector3.new
local F, B = Kit.F, Kit.B

local me, foe = Kit.actor(), Kit.actor(true)

local FIRST, SECOND, UP, FALL = 1.24, 1.72, 2.36, 4.66

Kit.act(me, 0, V(0, 0, 0), F.SHOULDER)
-- "Ahí."
Kit.act(me, 0.34, V(0, 0, 0), F.RAISE, "InOut")
Kit.act(me, 0.7, V(0, 0, 0), Kit.with(F.RAISE, { HD = V(8, 0, 0) }), "InOut")
Kit.act(me, 0.88, V(0, 0, -0.6), F.READY, "InOut")
Kit.blow(me, FIRST, B.SWING, V(0, 0, -0.7), V(0, 0, -2.8), { ready = 1.02 })
Kit.blow(me, SECOND, B.BACKSWING, V(0, 0, -3), V(0, 0, -3), { still = true, ready = 1.48 })
Kit.blow(me, UP, B.GOLF, V(0, 0, -3), V(0, 0, -5), { ready = 2.04, past = V(0, 0, -5.1) })
-- Lo ve subir, da un golpecito en el suelo y se coloca.
Kit.act(me, 2.84, V(0, 0, -5), Kit.with(F.SHOULDER, { HD = V(50, 0, 0) }), "InOut")
Kit.act(me, 3.16, V(0, 0, -4.9), Kit.with(F.SHOULDER, { HD = V(56, 4, 0) }), "Linear")
Kit.act(me, 3.36, V(0, 0, -4.7), Kit.mix(F.READY, B.CHOP.hit, 0.55), "InOut")
Kit.act(me, 3.46, V(0, 0, -4.7), Kit.mix(F.READY, B.CHOP.hit, 0.35), "InOut")
Kit.act(me, 3.56, V(0, 0, -4.7), Kit.mix(F.READY, B.CHOP.hit, 0.55), "InOut")
Kit.act(me, 3.84, V(0, 0, -4.6), Kit.mix(F.READY, B.SWING.load, 0.55), "InOut")
Kit.act(me, 4.06, V(0, 0, -4.6), Kit.mix(F.READY, B.SWING.load, 0.35), "InOut")
Kit.blow(me, FALL, B.SWING, V(0, 0, -4.5), V(0, 0, -6.5), { ready = 4.38, past = V(0, 0, -6.7) })
Kit.act(me, FALL + 0.55, V(0, 0, -6.3), Kit.mix(B.SWING.follow, B.SWING.hit, 0.12), "InOut")
-- Mira hasta que cae, y el bate al hombro.
Kit.act(me, FALL + 1.05, V(0, 0, -6.2), Kit.with(F.VICTORY, { HD = V(26, -20, 0) }), "InOut")
Kit.act(me, FALL + 1.6, V(0, 0, -6.2), F.SHOULDER, "InOut")

Kit.act(foe, 0, V(0, 0, -6), F.GUARD)
Kit.act(foe, 0.6, V(0, 0, -6.1), Kit.with(F.GUARD, { HD = V(22, 0, 0) }), "InOut") -- mira adonde señala
Kit.reel(foe, FIRST, F.FOLD, V(0, 0, -7.2))
Kit.act(foe, 1.56, V(0, 0, -7.4), Kit.mix(F.FOLD, F.REEL, 0.3), "InOut")
Kit.reel(foe, SECOND, F.REEL_L, V(0.3, 0, -8.4))
Kit.act(foe, 2.2, V(0, 0, -8.6), F.SPENT, "InOut")
Kit.reel(foe, UP, F.SNAP, V(0, 3, -9), { spin = V(10, 0, 0) })
Kit.act(foe, 2.9, V(0, 46, -9.8), F.LIMP, "Out", { spin = V(360, 0, 0) })
Kit.act(foe, 3.5, V(0, 48, -9.8), F.LIMP, "InOut", { spin = V(430, 0, 0) })
Kit.act(foe, FALL - 0.1, V(0, 6.4, -9.9), F.LIMP, "In", { spin = V(700, 0, 0) })
Kit.act(foe, FALL, V(0, 1.1, -9.9), F.THROWN, "Linear", { spin = V(720, 0, 0) })
Kit.act(foe, FALL + 0.06, V(0, 1.4, -11.6), F.FOLD, "Out", { spin = V(720, 0, 0) })
Kit.act(foe, FALL + 0.5, V(0, 11, -33), F.THROWN, "Out", { spin = V(450, 0, 0) })
Kit.act(foe, FALL + 0.94, V(0, 0, -47), F.FLAT, "In", { spin = V(360, 0, 0) })
Kit.act(foe, FALL + 1.25, V(0, 0, -50), F.FLAT, "Out")

return Stage.finish({
	id = "UL_Bate", displayName = "Luna Llena", weapon = "Bate",
	dur = FALL + 1.7, attacker = me.keys, victim = foe.keys,
	hits = { { at = FIRST, damage = 9 }, { at = SECOND, damage = 9 }, { at = UP, damage = 14 }, { at = FALL, damage = 30 } },
	shots = {
		{ at = 0, from = V(4.6, -1.4, -5), to = V(4, -1.8, -4.4), look = V(0, 0.6, 0), lookTo = V(0, 1.6, 0), fov = 60, fovTo = 56 },
		{ at = 0.84, from = V(10, 1, -2), to = V(9.6, 0.6, -4), look = V(0, 0, -3.4), lookTo = V(0, 0, -5.6), fov = 60 },
		{ at = UP + 0.05, from = V(5, -2.2, 1), to = V(5, -2, 1.6), look = V(0, 2, -7), lookTo = V(0, 12, -9), fov = 68 },
		{ at = 2.84, from = V(4.4, 0.2, -9.6), to = V(3.8, 0, -9), look = V(0, 0.4, -4.8), lookTo = V(0, 0.2, -4.6), fov = 56, fovTo = 50 },
		{ at = FALL - 0.2, from = V(10, 1, -3), to = V(9, 2, 1), look = V(0, 1.4, -7), lookTo = V(0, 3, -15), fov = 62, fovTo = 72, ease = "Out" },
		{ at = FALL + 0.72, from = V(5.4, -0.4, -12), to = V(5, -0.6, -11.4), look = V(0, 0, -6.4), fov = 54 },
	},
}, { "#fffdf2", "#9fd4ff", "#1f3f66", "#a89c8c" }, { kicks = { 0.9 } })
