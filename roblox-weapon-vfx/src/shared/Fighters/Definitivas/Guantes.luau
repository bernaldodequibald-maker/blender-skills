--!strict
-- GUANTES · CUENTA ATRÁS. Le rompe la guardia abajo, a un lado y al otro; gancho al cielo, los dos puños juntos
-- de vuelta al suelo, y cuando se levanta tambaleándose... carga un directo eterno.

local Kit = require(script.Parent.Parent.Parent.UltKit)
local Stage = require(script.Parent.Stage)
local V = Vector3.new
local F, B, BL = Kit.F, Kit.B, Kit.BL

local me, foe = Kit.actor(), Kit.actor(true)

local BODY, HOOK, LOW, UPPER, SMASH, FALL = 0.66, 1.06, 1.52, 2.08, 3.02, 4.86

-- Baila un instante en la guardia antes de entrar.
Kit.act(me, 0, V(0, 0, 0), F.BOXER)
Kit.act(me, 0.2, V(0.3, 0, -1), Kit.mix(F.BOXER, F.WEAVE, 0.35), "InOut")
Kit.act(me, 0.4, V(-0.3, 0, -2.1), Kit.mix(F.BOXER, F.WEAVE_L, 0.6), "InOut")
Kit.blow(me, BODY, BL.BODY, V(-0.2, 0, -2.5), V(0, 0, -3.2), { ready = 0.5 })
Kit.blow(me, HOOK, B.HOOK, V(0, 0, -3.2), V(0, 0, -3.8), { ready = 0.86 })
Kit.blow(me, LOW, BL.HOOK, V(0, 0, -3.9), V(0, 0, -4.7), { ready = 1.26 })
Kit.blow(me, UPPER, B.UPPER, V(0, 0, -4.9), V(0, 0, -5.8), { ready = 1.78 })
Kit.act(me, 2.3, V(0, 0, -5.8), F.SQUAT, "InOut")
Kit.act(me, 2.42, V(0, 5, -6.2), F.LAUNCH, "In")
Kit.act(me, 2.66, V(0, 13.6, -7), Kit.mix(F.TUCK, B.SMASH.load, 0.4), "Out", { spin = V(-360, 0, 0) })
Kit.blow(me, SMASH, B.SMASH, V(0, 14, -7.2), V(0, 12.6, -7.4), { ready = 2.8, past = V(0, 11.6, -7.3) })
Kit.act(me, 3.42, V(0, 0, -6.6), F.LANDING, "In")
Kit.act(me, 3.66, V(0, 0, -6.6), F.LANDING, "Linear")
-- Se incorpora, hace girar el hombro y echa el brazo atrás hasta donde da.
Kit.act(me, 3.94, V(0, 0, -6.4), F.BOXER, "InOut")
Kit.act(me, 4.16, V(0, 0, -6.2), Kit.mix(B.OVERHAND.load, F.BOXER, 0.4), "InOut")
Stage.hold(me, 4.4, 4.62, V(0, 0, -5.8), Kit.mix(B.PUNCH.load, F.BOXER, 0.12), B.PUNCH.load)
Kit.blow(me, FALL, B.PUNCH, V(0, 0, -5.6), V(0, 0, -8), { ready = 4.68, past = V(0, 0, -8.5), rest = FALL + 0.6 })
Kit.act(me, FALL + 1.05, V(0, 0, -8.4), F.BOXER, "InOut")
Kit.act(me, FALL + 1.4, V(0, 0, -8.4), F.TAUNT, "InOut")
Kit.act(me, FALL + 1.75, V(0, 0, -8.4), F.STANCE, "InOut")

Kit.act(foe, 0, V(0, 0, -6), F.GUARD)
Kit.reel(foe, BODY, Kit.mix(F.FOLD, F.REEL_L, 0.3), V(0.2, 0, -6.2))
Kit.act(foe, 0.9, V(0.1, 0, -6.3), Kit.mix(F.FOLD, F.GUARD, 0.3), "InOut")
Kit.reel(foe, HOOK, F.REEL, V(-0.3, 0, -6.7))
Kit.act(foe, 1.34, V(-0.1, 0, -6.8), Kit.mix(F.REEL, F.FOLD, 0.5), "InOut")
Kit.reel(foe, LOW, F.REEL_L, V(0.3, 0, -7.6))
Kit.act(foe, 1.92, V(0, 0, -7.9), F.FOLD, "InOut")
Kit.reel(foe, UPPER, F.SNAP, V(0, 2.4, -8.4))
Kit.act(foe, 2.6, V(0, 10.6, -9), F.LIMP, "Out", { spin = V(26, 0, 0) })
Kit.act(foe, SMASH, V(0, 11.4, -9.2), F.LIMP, "InOut", { spin = V(40, 0, 0) })
Kit.act(foe, SMASH + 0.05, V(0, 10.6, -9.3), F.FOLD, "Out", { spin = V(20, 0, 0) })
Kit.act(foe, SMASH + 0.17, V(0, 0, -9.8), F.FLAT, "In", { spin = V(0, 0, 0) })
Kit.act(foe, SMASH + 0.34, V(0, 1.7, -10), F.LIMP, "Out", { spin = V(58, 0, 0) })
Kit.act(foe, SMASH + 0.56, V(0, 0, -10.2), F.FLAT, "In", { spin = V(0, 0, 0) })
-- Se levanta como puede; las piernas no le responden.
Kit.act(foe, 4.06, V(0, 0, -10.4), F.SPENT, "InOut")
Kit.act(foe, 4.34, V(0.3, 0, -10.6), Kit.mix(F.STANCE, F.REEL, 0.45), "InOut")
Kit.act(foe, 4.6, V(-0.2, 0, -10.6), Kit.mix(F.STANCE, F.REEL_L, 0.45), "InOut")
Kit.act(foe, FALL, V(0, 0, -10.6), Kit.with(F.GUARD, { HD = V(10, 0, 0) }), "InOut")
Kit.act(foe, FALL + 0.05, V(0, 0.6, -11.6), F.FOLD, "Out")
Kit.act(foe, FALL + 0.36, V(0, 2.6, -24), F.THROWN, "Out", { spin = V(10, 0, 0) })
Kit.act(foe, FALL + 0.6, V(0, 0, -29), F.FLAT, "In", { spin = V(0, 0, 0) })
Kit.act(foe, FALL + 0.95, V(0, 0, -31.5), F.FLAT, "Out")

return Stage.finish({
	id = "UL_Guantes", displayName = "Cuenta Atrás", weapon = "Guantes",
	dur = FALL + 1.85, attacker = me.keys, victim = foe.keys,
	hits = { { at = BODY, damage = 5 }, { at = HOOK, damage = 5 }, { at = LOW, damage = 7 }, { at = UPPER, damage = 12 }, { at = SMASH, damage = 14 }, { at = FALL, damage = 30 } },
	shots = {
		{ at = 0, from = V(8, 0.6, -2), to = V(7.4, 0.4, -4), look = V(0, 0, -3), lookTo = V(0, 0, -5), fov = 58 },
		{ at = HOOK + 0.12, from = V(-7.6, 0.4, -4), to = V(-7.4, -0.6, -5), look = V(0, 0, -5.4), lookTo = V(0, 0.4, -6.6), fov = 58 },
		{ at = UPPER + 0.06, from = V(11, 2, -5), to = V(10, 12, -5), look = V(0, 2, -7), lookTo = V(0, 12.4, -8), fov = 66 },
		{ at = SMASH + 0.06, from = V(13, 5, -4), to = V(11, 0.6, -5), look = V(0, 6, -8), lookTo = V(0, -0.6, -8.6), fov = 70, fovTo = 60, ease = "Out" },
		{ at = 3.9, from = V(-5.4, 0.2, -11), to = V(-4.6, 0, -10), look = V(0, 0, -7), lookTo = V(0.6, 0.2, -6), fov = 56, fovTo = 48 },
		{ at = FALL - 0.06, from = V(9, 0.6, -5), to = V(8, 2, -2), look = V(0, 0, -9), lookTo = V(0, 0, -16), fov = 60, fovTo = 74, ease = "Out" },
		{ at = FALL + 0.85, from = V(5.6, 0, -14), to = V(5.2, -0.2, -13.4), look = V(0, 0, -8.4), fov = 54 },
	},
}, { "#fff3ee", "#ff4b3e", "#6b0f0a", "#a08c86" }, { kicks = { 2.34, FALL - 0.02 } })
