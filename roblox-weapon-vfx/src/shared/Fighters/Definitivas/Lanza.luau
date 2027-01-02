--!strict
-- LANZA · ESTANDARTE. Tres estocadas que lo van echando atrás, el asta lo cruza de un barrido y la punta lo sube.
-- Da un molinete, coge carrera y, cuando baja, lo atraviesa.

local Kit = require(script.Parent.Parent.Parent.UltKit)
local Moves = require(script.Parent.Moves)
local Stage = require(script.Parent.Stage)
local V = Vector3.new
local F = Kit.F
local M = Moves.Ground
local blow, calm = Stage.blow, Stage.calm

local me, foe = Kit.actor(), Kit.actor(true)

local ONE, TWO, THREE, SWEEP, LIFT, FALL = 0.7, 1.1, 1.56, 2.14, 2.7, 4.1

Kit.act(me, 0, V(0, 0, 0), Moves.Rest.POLE_LOW)
Kit.act(me, 0.34, V(0, 0, 0.3), M.STAB_LONG.load, "InOut")
blow(me, ONE, M.STAB_LONG, V(0, 0, 0.3), V(0, 0, 0), { ready = 0.46, slide = 0 })
blow(me, TWO, M.STAB_LONG, V(0, 0, -0.5), V(0, 0, -0.9), { ready = 0.9, slide = 0 })
blow(me, THREE, M.STAB_LONG, V(0, 0, -1.3), V(0, 0, -2.3), { ready = 1.32 })
-- El asta cruza de lado a lado y vuelve por debajo.
blow(me, SWEEP, M.BACK_LONG, V(0, 0, -2.8), V(0, 0, -3.4), { ready = 1.88 })
blow(me, LIFT, M.RISE_LONG, V(0, 0, -3.9), V(0, 0, -5), { ready = 2.44 })
-- Lo ve arriba, recoge el asta y se hunde.
Kit.act(me, 3.16, V(0, 0, -4.5), Kit.mix(M.RISE_LONG.follow, M.STAB_LONG.load, 0.6), "InOut")
Stage.hold(me, 3.44, 3.62, V(0, 0, -4.1), M.STAB_LONG.load, F.COIL)
blow(me, FALL, { load = M.STAB_LONG.load, hit = M.STAB_LONG.hit, follow = M.STAB_LONG.follow }, V(0, 0, -4.6), V(0, 0, -7.2), { ready = 3.82, rest = FALL + 0.6 })
Kit.act(me, FALL + 1.1, V(0, 0, -7.5), Kit.mix(M.STAB_LONG.follow, Moves.Rest.POLE_LOW, 0.2), "InOut")
Kit.act(me, FALL + 1.6, V(0, 0, -7.3), Moves.Rest.POLE_LOW, "InOut")

Kit.act(foe, 0, V(0, 0, -6), F.GUARD)
Kit.act(foe, 0.5, V(0, 0, -6.8), F.GUARD, "InOut")
Kit.reel(foe, ONE, calm(F.FOLD), V(0, 0, -7.5))
Kit.act(foe, TWO - 0.1, V(0, 0, -7.8), Kit.mix(F.FOLD, F.GUARD, 0.5), "InOut")
Kit.reel(foe, TWO, calm(F.REEL), V(0, 0, -8.6))
Kit.act(foe, THREE - 0.1, V(0, 0, -9), Kit.mix(F.REEL, F.GUARD, 0.5), "InOut")
Kit.reel(foe, THREE, calm(F.FOLD), V(0, 0, -9.8))
Kit.act(foe, SWEEP - 0.1, V(0, 0, -10), Kit.mix(F.FOLD, F.GUARD, 0.4), "InOut")
Kit.reel(foe, SWEEP, calm(F.REEL_L), V(0.3, 0, -10.6))
Kit.act(foe, LIFT - 0.1, V(0, 0, -11), Kit.mix(F.REEL_L, F.FOLD, 0.6), "InOut")
Kit.reel(foe, LIFT, F.SNAP, V(0, 1.3, -11.4), { spin = V(8, 0, 0) })
Kit.act(foe, 3.2, V(0, 7.6, -12.6), F.LIMP, "Out", { spin = V(22, 0, 0) })
Kit.act(foe, 3.5, V(0, 7.4, -13), F.LIMP, "InOut", { spin = V(26, 0, 0) })
Kit.act(foe, FALL - 0.02, V(0, 0.7, -14), Kit.mix(F.LIMP, F.SNAP, 0.4), "In", { spin = V(6, 0, 0) })
Kit.reel(foe, FALL, F.FOLD, V(0, 0.9, -14.8), { spin = V(0, 0, 0), moving = true })
Kit.act(foe, FALL + 0.34, V(0, 2, -22), F.THROWN, "Out", { spin = V(10, 0, 0) })
Stage.crash(foe, FALL + 0.62, V(0, 0, -25), 0.7)

return Stage.finish({
	id = "UL_Lanza", displayName = "Estandarte", weapon = "Lanza",
	dur = FALL + 1.75, attacker = me.keys, victim = foe.keys,
	hits = { { at = ONE, damage = 4 }, { at = TWO, damage = 4 }, { at = THREE, damage = 7 }, { at = SWEEP, damage = 7 }, { at = LIFT, damage = 10 }, { at = FALL, damage = 28 } },
	shots = {
		{ at = 0, from = V(11, 1, -2), to = V(11, 0.8, -5), look = V(0, 0, -3), lookTo = V(0, 0, -5.6), fov = 60 },
		{ at = 1.78, from = V(-11, 0.6, -4), to = V(-11, 0, -6), look = V(0, 0, -6.6), lookTo = V(0, 0.6, -7.6), fov = 62 },
		{ at = LIFT + 0.08, from = V(9, -1.8, -3), to = V(8.4, -2, -3.4), look = V(0, 2, -8), lookTo = V(0, 3.4, -8.4), fov = 68 },
		{ at = FALL - 0.2, from = V(12, 0.6, -6), to = V(13, 1.6, -9), look = V(0, 0.6, -9), lookTo = V(0, 0, -15), fov = 62, fovTo = 72, ease = "Out" },
		{ at = FALL + 0.9, from = V(6, 0, -12), to = V(5.6, -0.2, -11.4), look = V(0, 0, -7.6), fov = 54 },
	},
}, { "#fffbe6", "#ffd23e", "#6b4a06", "#a39a86" }, { kicks = { FALL - 0.02 } })
