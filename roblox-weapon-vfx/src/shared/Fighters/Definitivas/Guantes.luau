--!strict
-- GUANTES · CUENTA ATRÁS. Le rompe la guardia abajo, a un lado y al otro; gancho al cielo, los dos puños juntos
-- de vuelta al suelo, y cuando se levanta tambaleándose... carga un directo eterno.

local Kit = require(script.Parent.Parent.Parent.UltKit)
local Stage = require(script.Parent.Stage)
local V = Vector3.new
local F = Kit.F
local Box = require(script.Parent.Box)
local B, BL = Kit.B, Box.Left
local STRAIGHT = require(script.Parent.Moves).Ground.STRAIGHT
local blow, calm = Stage.blow, Stage.calm

local me, foe = Kit.actor(), Kit.actor(true)

local BODY, HOOK, LOW, UPPER, SMASH, FALL = 0.82, 1.24, 1.68, 2.18, 3.18, 5.3

-- Baila un instante en la guardia antes de entrar.
Kit.act(me, 0, V(0, 0, 0), F.BOXER)
Kit.act(me, 0.24, V(0.3, 0, -0.5), Kit.mix(F.BOXER, F.WEAVE, 0.3), "InOut")
Kit.act(me, 0.46, V(-0.2, 0, -1), Kit.mix(F.BOXER, F.WEAVE_L, 0.4), "InOut")
blow(me, BODY, BL.BODY, V(0, 0, -1.6), V(0, 0, -2.1), { ready = 0.62, slide = 0 })
blow(me, HOOK, Box.Right.HOOK, V(0, 0, -2.2), V(0, 0, -2.8), { ready = 1.02, slide = 0 })
blow(me, LOW, BL.HOOK, V(0, 0, -3.1), V(0, 0, -3.7), { ready = 1.46, slide = 0 })
blow(me, UPPER, B.UPPER, V(0, 0, -3.9), V(0, 0, -4.7), { ready = 1.94, slide = 0 })
Kit.act(me, 2.52, V(0, 0, -4.7), calm(F.SQUAT), "InOut")
Kit.act(me, 2.68, V(0, 4.8, -5.4), F.LAUNCH, "In")
blow(me, SMASH, Box.Right.SMASH, V(0, 9.2, -6), V(0, 8.6, -6.7), { ready = 2.94, slide = 0, sink = -0.5 })
Kit.act(me, SMASH + 0.52, V(0, 0, -6.2), calm(F.LANDING, 0.2), "In")
Kit.act(me, SMASH + 0.78, V(0, 0, -6.2), calm(F.LANDING, 0.35), "InOut")
-- Se incorpora, hace girar el hombro y echa el brazo atrás hasta donde da.
Kit.act(me, 4.32, V(0, 0, -6.2), F.BOXER, "InOut")
Stage.hold(me, 4.72, 4.98, V(0, 0, -6), Kit.mix(STRAIGHT.load, F.BOXER, 0.12), STRAIGHT.load)
blow(me, FALL, STRAIGHT, V(0, 0, -6.2), V(0, 0, -8), { ready = 5.06, rest = FALL + 0.6 })
Kit.act(me, FALL + 1.1, V(0, 0, -8.2), F.BOXER, "InOut")
Kit.act(me, FALL + 1.6, V(0, 0, -8.2), F.STANCE, "InOut")

Kit.act(foe, 0, V(0, 0, -6), F.GUARD)
Kit.reel(foe, BODY, calm(Kit.mix(F.FOLD, F.REEL_L, 0.3)), V(0.1, 0, -6.6))
Kit.act(foe, HOOK - 0.1, V(0, 0, -6.8), Kit.mix(F.FOLD, F.GUARD, 0.6), "InOut")
Kit.reel(foe, HOOK, calm(F.REEL), V(-0.2, 0, -7.4))
Kit.act(foe, LOW - 0.1, V(0, 0, -7.7), Kit.mix(F.REEL, F.GUARD, 0.55), "InOut")
Kit.reel(foe, LOW, calm(F.REEL_L), V(0.2, 0, -8.3))
Kit.act(foe, UPPER - 0.1, V(0, 0, -8.5), Kit.mix(F.FOLD, F.GUARD, 0.5), "InOut")
Kit.reel(foe, UPPER, F.SNAP, V(0, 1.3, -9), { spin = V(8, 0, 0) })
Kit.act(foe, 2.72, V(0, 7, -9.8), F.LIMP, "Out", { spin = V(20, 0, 0) })
Kit.act(foe, SMASH - 0.04, V(0, 7.6, -10.2), F.LIMP, "InOut", { spin = V(24, 0, 0) })
Kit.reel(foe, SMASH, F.FOLD, V(0, 6.6, -10.4), { spin = V(10, 0, 0) })
Stage.crash(foe, SMASH + 0.28, V(0, 0, -11.2), 1.2)
-- Se levanta como puede; las piernas no le responden.
Kit.act(foe, 4.24, V(0, 0, -11.8), F.SPENT, "InOut")
Kit.act(foe, 4.62, V(0.2, 0, -11.7), Kit.mix(F.STANCE, F.REEL, 0.35), "InOut")
Kit.act(foe, 4.94, V(-0.1, 0, -11.6), Kit.mix(F.STANCE, F.REEL_L, 0.3), "InOut")
Kit.act(foe, FALL - 0.1, V(0, 0, -11.6), calm(F.GUARD), "InOut")
Kit.reel(foe, FALL, F.FOLD, V(0, 0.6, -12.6))
Kit.act(foe, FALL + 0.34, V(0, 2.2, -20), F.THROWN, "Out", { spin = V(10, 0, 0) })
Stage.crash(foe, FALL + 0.62, V(0, 0, -24), 0.7)

return Stage.finish({
	id = "UL_Guantes", displayName = "Cuenta Atrás", weapon = "Guantes",
	dur = FALL + 1.7, attacker = me.keys, victim = foe.keys,
	hits = { { at = BODY, damage = 5 }, { at = HOOK, damage = 5 }, { at = LOW, damage = 7 }, { at = UPPER, damage = 12 }, { at = SMASH, damage = 14 }, { at = FALL, damage = 30 } },
	shots = {
		{ at = 0, from = V(8, 0.6, -2), to = V(7.4, 0.4, -4), look = V(0, 0, -3), lookTo = V(0, 0, -4.6), fov = 60 },
		{ at = HOOK + 0.12, from = V(-8.6, 0.4, -4), to = V(-8.4, -0.4, -5), look = V(0, 0, -5), lookTo = V(0, 0.4, -6.4), fov = 60 },
		{ at = UPPER + 0.08, from = V(11, 2, -6), to = V(11, 7, -6), look = V(0, 2, -7), lookTo = V(0, 7.4, -8), fov = 64 },
		{ at = SMASH - 0.06, from = V(13, 8, -6), to = V(11, 0.6, -7), look = V(0, 7, -8), lookTo = V(0, -0.6, -8.6), fov = 66, fovTo = 60, ease = "Out" },
		{ at = 4.1, from = V(-5.4, 0.2, -11), to = V(-4.6, 0, -10), look = V(0, 0, -7), lookTo = V(0.6, 0.2, -6.2), fov = 56, fovTo = 48 },
		{ at = FALL - 0.08, from = V(9, 0.6, -6), to = V(9, 2, -4), look = V(0, 0, -9), lookTo = V(0, 0, -15), fov = 60, fovTo = 72, ease = "Out" },
		{ at = FALL + 0.9, from = V(5.6, 0, -13), to = V(5.2, -0.2, -12.4), look = V(0, 0, -7.8), fov = 54 },
	},
}, { "#fff3ee", "#ff4b3e", "#6b0f0a", "#a08c86" }, { kicks = { 2.66, FALL - 0.02 } })
