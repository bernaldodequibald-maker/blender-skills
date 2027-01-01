--!strict
-- HACHA · PATÍBULO. Arrastra el hacha, lo abre de un hachazo a cada lado, lo levanta con la hoja por debajo y,
-- cuando cae de rodillas, sube el hacha, espera... y la deja caer.

local Kit = require(script.Parent.Parent.Parent.UltKit)
local Moves = require(script.Parent.Moves)
local Stage = require(script.Parent.Stage)
local V = Vector3.new
local F = Kit.F
local M = Moves.Ground
local blow, calm = Stage.blow, Stage.calm

local me, foe = Kit.actor(), Kit.actor(true)

local FIRST, SECOND, LIFT, FALL = 1.1, 1.72, 2.3, 4.5

Kit.act(me, 0, V(0, 0, 0), Moves.Rest.HEAVY)
Kit.act(me, 0.42, V(0, 0, 0.3), Kit.mix(Moves.Rest.HEAVY, M.SLASH_TWO.load, 0.85), "InOut")
Stage.hold(me, 0.6, 0.72, V(0, 0, 0.4), M.SLASH_TWO.load, F.COIL)
blow(me, FIRST, M.SLASH_TWO, V(0, 0, -0.3), V(0, 0, -1.7))
-- La inercia del hacha lo lleva: un paso más y vuelve por el otro lado.
blow(me, SECOND, M.BACK_TWO, V(0, 0, -2.3), V(0, 0, -3.3))
blow(me, LIFT, M.RISE_TWO, V(0, 0, -3.9), V(0, 0, -5))
-- El verdugo: se acerca un paso, se cuadra y sube el hacha poco a poco.
Kit.act(me, 2.86, V(0, 0, -5.3), Kit.mix(M.RISE_TWO.follow, Moves.Rest.HEAVY, 0.8), "InOut")
Kit.act(me, 3.3, V(0, 0, -6.5), Moves.Rest.HEAVY, "InOut")
Kit.act(me, 3.74, V(0, 0, -7), Kit.mix(Moves.Rest.HEAVY, M.CHOP_TWO.load, 0.8), "InOut")
blow(me, FALL, M.CHOP_TWO, V(0, 0, -7), V(0, 0, -7.9), { ready = 4, rest = FALL + 0.55, slide = 0.1 })
-- Está clavada: tira una vez, tira otra, y al hombro.
Kit.act(me, FALL + 0.78, V(0, 0, -7.9), Kit.mix(M.CHOP_TWO.follow, Moves.Rest.HEAVY, 0.25), "Out")
Kit.act(me, FALL + 0.94, V(0, 0, -7.9), Kit.mix(M.CHOP_TWO.follow, Moves.Rest.HEAVY, 0.08), "InOut")
Kit.act(me, FALL + 1.25, V(0, 0, -7.8), Moves.Rest.HEAVY, "Out")
Kit.act(me, FALL + 1.7, V(0, 0, -7.7), Moves.Rest.HEAVY_SHOULDER, "InOut")

Kit.act(foe, 0, V(0, 0, -6), F.GUARD)
Kit.act(foe, 0.72, V(0, 0, -6.2), F.GUARD, "InOut")
Kit.reel(foe, FIRST, calm(F.REEL), V(-0.2, 0, -7.4))
Kit.act(foe, SECOND - 0.12, V(0, 0, -7.8), Kit.mix(F.REEL, F.GUARD, 0.5), "InOut")
Kit.reel(foe, SECOND, calm(F.REEL_L), V(0.2, 0, -8.8))
Kit.act(foe, LIFT - 0.1, V(0, 0, -9.4), Kit.mix(F.FOLD, F.GUARD, 0.45), "InOut")
Kit.reel(foe, LIFT, F.SNAP, V(0, 1.2, -10), { spin = V(8, 0, 0) })
Kit.act(foe, 2.6, V(0, 3.4, -11.9), F.LIMP, "Out", { spin = V(16, 0, 0) })
-- Cae de pie, las piernas no aguantan y se va de rodillas.
Kit.act(foe, 2.92, V(0, 0, -12.9), calm(F.FOLD), "In", { spin = V(0, 0, 0) })
Kit.act(foe, 3.24, V(0, 0, -13.2), F.SPENT, "InOut")
Kit.act(foe, 3.9, V(0, 0, -13.2), Kit.with(F.SPENT, { HD = V(-10, 4, 0) }), "InOut")
-- Levanta la cabeza justo a tiempo de verla.
Kit.act(foe, FALL - 0.14, V(0, 0, -13.2), Kit.with(F.SPENT, { HD = V(30, 0, 0) }), "InOut")
Kit.act(foe, FALL + 0.01, V(0, 0, -13.2), Kit.with(F.SPENT, { HD = V(32, 0, 0) }), "Linear")
Stage.crash(foe, FALL + 0.13, V(0, 0, -14.9), 1.1)

return Stage.finish({
	id = "UL_Hacha", displayName = "Patíbulo", weapon = "Hacha",
	dur = FALL + 1.8, attacker = me.keys, victim = foe.keys,
	hits = { { at = FIRST, damage = 9 }, { at = SECOND, damage = 9 }, { at = LIFT, damage = 12 }, { at = FALL, damage = 30 } },
	shots = {
		{ at = 0, from = V(7, -1, 1.5), to = V(6.6, -1.4, 0.8), look = V(0, 0, -2), lookTo = V(0, -0.4, -2.6), fov = 62, fovTo = 58 },
		{ at = 0.84, from = V(12, 2, -1), to = V(13, 2, -6), look = V(0, 0.6, -4), lookTo = V(0, 0.4, -7), fov = 62 },
		{ at = 3, from = V(9, -1.4, -9), to = V(8, -2, -8.6), look = V(0, 0.8, -8.8), lookTo = V(0, 1.6, -8.6), fov = 62, fovTo = 56 },
		{ at = FALL - 0.1, from = V(12, 4, -5), to = V(11, 2.4, -4), look = V(0, 1, -9), lookTo = V(0, -0.6, -9.8), fov = 70, fovTo = 58, ease = "Out" },
	},
}, { "#fff6e6", "#ff9a2e", "#7a2606", "#8c7f76" }, { kicks = { 0.9 } })
