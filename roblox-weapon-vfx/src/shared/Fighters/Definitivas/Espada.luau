--!strict
-- ESPADA · CAMPANA MUDA. Envaina despacio, cruza al rival de un solo tajo y se queda de espaldas. No pasa
-- nada... hasta que la guarda hace clic y los cortes llegan todos juntos. Lo sube, y baja con él al suelo.

local Kit = require(script.Parent.Parent.Parent.UltKit)
local Stage = require(script.Parent.Stage)
local V = Vector3.new
local F, B = Kit.F, Kit.B

local me, foe = Kit.actor(), Kit.actor(true)

local CUT, CLICK, RISE, AIR, FALL = 1.2, 2.5, 3.42, 4.18, 4.95

-- Envaina mirándolo a los ojos y se hunde sobre la empuñadura.
Kit.act(me, 0, V(0, 0, 0), F.SHOULDER)
Kit.act(me, 0.36, V(0, 0, 0.1), F.SHEATHE, "InOut")
Stage.hold(me, 0.72, 0.98, V(0, 0, 0.35), Kit.mix(F.SHEATHE, B.IAI.load, 0.55), B.IAI.load)
Kit.blow(me, CUT, B.IAI, V(0.5, 0, 0.5), V(1.5, 0, -5.4), { ready = 1.04, past = V(1.5, 0, -11.6) })
-- Derrapa de espaldas y endereza el cuerpo sin volverse.
Kit.act(me, CUT + 0.3, V(1.3, 0, -13.2), Kit.mix(B.IAI.follow, F.BRAKE, 0.3), "Out")
Kit.act(me, CUT + 0.72, V(1.2, 0, -13.4), F.STANCE, "InOut")
Kit.act(me, CLICK - 0.14, V(1.2, 0, -13.4), Kit.mix(F.SHEATHE, F.STANCE, 0.25), "InOut")
Stage.hold(me, CLICK, CLICK + 0.26, V(1.2, 0, -13.4), F.SHEATHE, F.SPENT)
-- Se vuelve, y vuelve a salir.
Kit.act(me, 2.94, V(1, 0, -13.2), F.COIL, "InOut", { face = V(0, 0, -6) })
Kit.sprint(me, 3.02, 3.24, V(0.5, 0, -11.2), { face = V(0, 0, -4) })
Kit.blow(me, RISE, B.RISE, V(0.4, 0, -10.9), V(0.3, 0, -9.6), { face = V(0, 0, -4) })
Kit.act(me, 3.6, V(0.3, 0, -9.3), F.SQUAT, "InOut")
Kit.act(me, 3.72, V(0.3, 5, -9), F.LAUNCH, "In")
Kit.act(me, 3.94, V(0.3, 11.6, -8.6), B.BACKHAND.load, "Out")
Kit.blow(me, AIR, B.BACKHAND, V(0.3, 12, -8.6), V(0.2, 12, -7.6), { ready = 3.99, past = V(0.2, 12.2, -7.4) })
-- Da la vuelta entera sobre él y cae con todo el peso.
Kit.act(me, 4.48, V(0.1, 16, -7), Kit.mix(F.TUCK, B.PLUNGE.load, 0.45), "Out", { spin = V(-360, 0, 0) })
Kit.blow(me, FALL, B.PLUNGE, V(0, 17, -6.6), V(0, 0, -4.4), { ready = 4.64, past = V(0, 0, -4.2), rest = FALL + 0.5 })
Kit.act(me, FALL + 1, V(0, 0, -4.3), F.FLICK, "InOut")
Kit.act(me, FALL + 1.45, V(0, 0, -4.3), F.SHEATHE, "InOut")
Kit.act(me, FALL + 1.8, V(0, 0, -4.3), F.STANCE, "InOut")

Kit.act(foe, 0, V(0, 0, -6), F.GUARD)
Kit.act(foe, CUT - 0.04, V(0, 0, -6.2), F.GUARD, "InOut")
-- No entiende qué ha pasado: baja la guardia y se mira.
Kit.act(foe, CUT + 0.5, V(0, 0, -6), Kit.mix(F.GUARD, F.STANCE, 0.5), "InOut")
Kit.act(foe, CLICK - 0.1, V(0, 0, -6), Kit.with(F.STANCE, { HD = V(-34, 8, 0) }), "InOut")
Kit.reel(foe, CLICK, F.REEL, V(-0.2, 0, -5.8))
Kit.reel(foe, CLICK + 0.15, F.REEL_L, V(0.2, 0, -5.5), { moving = true })
Kit.reel(foe, CLICK + 0.3, F.SNAP, V(0, 0.4, -5.1), { moving = true })
Kit.act(foe, 3.1, V(0, 0, -5), F.FOLD, "InOut", { face = V(0, 0, -12) })
Kit.reel(foe, RISE, F.SNAP, V(0, 3, -4.6))
Kit.act(foe, 3.86, V(0, 12, -3.6), F.LIMP, "Out", { spin = V(24, 0, 0) })
Kit.reel(foe, AIR, F.REEL_L, V(0, 12.6, -2.6), { spin = V(10, 0, 30) })
Kit.act(foe, FALL - 0.1, V(0, 14, -1.4), F.LIMP, "Out", { spin = V(40, -360, 0) })
Kit.act(foe, FALL + 0.03, V(0, 0, 1), F.FLAT, "In", { spin = V(0, -360, 0) })
Kit.act(foe, FALL + 0.16, V(0, 1.1, 1.4), F.LIMP, "Out", { spin = V(58, -360, 0) })
Kit.act(foe, FALL + 0.4, V(0, 0, 1.8), F.FLAT, "In", { spin = V(0, -360, 0) })

return Stage.finish({
	id = "UL_Espada", displayName = "Campana Muda", weapon = "Espada",
	dur = FALL + 1.9, attacker = me.keys, victim = foe.keys, swings = { { at = CUT, damage = 12 } },
	hits = { { at = CLICK, damage = 2 }, { at = CLICK + 0.15, damage = 2 }, { at = CLICK + 0.3, damage = 6 }, { at = RISE, damage = 10 }, { at = AIR, damage = 8 }, { at = FALL, damage = 26 } },
	shots = {
		{ at = 0, from = V(4.5, -0.6, -4.5), to = V(4, -0.8, -3.6), look = V(0, 0, 0), lookTo = V(0, 0.2, 0.2), fov = 56, fovTo = 50 },
		{ at = CUT - 0.16, from = V(13, 1.6, -5), to = V(13, 1.2, -8), look = V(0, 0, -5), lookTo = V(0, 0, -9), fov = 60, fovTo = 66 },
		{ at = CUT + 0.45, from = V(4.6, 0.4, -19), to = V(4, 0.2, -18.2), look = V(0.6, 0, -10), lookTo = V(0.8, 0.2, -11), fov = 52, fovTo = 46 },
		{ at = CLICK + 0.42, from = V(13, 2, -11), to = V(12, 1, -8), look = V(0, 0.5, -9), lookTo = V(0, 2, -7), fov = 62 },
		{ at = RISE + 0.06, from = V(12, 4, -12), to = V(12, 11, -12), look = V(0, 3, -7), lookTo = V(0, 12, -5.5), fov = 66 },
		{ at = FALL - 0.1, from = V(13, 5, 1), to = V(11, 2, 3), look = V(0, 5, -3), lookTo = V(0, 0, -2), fov = 74, fovTo = 60, ease = "Out" },
		{ at = FALL + 0.75, from = V(7, 0.6, -11), to = V(6.4, 0.2, -10), look = V(0, 0, -3), fov = 54 },
	},
}, { "#f2fbff", "#63c8ff", "#123a66", "#9aa3ad" }, { kicks = { 1.2, 3.03, 3.66 } })
