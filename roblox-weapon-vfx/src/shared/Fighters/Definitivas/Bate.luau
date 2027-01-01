--!strict
-- BATE · LUNA LLENA. Señala adonde lo va a mandar. Dos batazos, lo sube de un golpe por debajo, se coloca con
-- calma mientras baja... y lo saca del estadio.

local Kit = require(script.Parent.Parent.Parent.UltKit)
local Moves = require(script.Parent.Moves)
local Stage = require(script.Parent.Stage)
local V = Vector3.new
local F = Kit.F
local M = Moves.Ground
local blow, calm = Stage.blow, Stage.calm

local me, foe = Kit.actor(), Kit.actor(true)

local FIRST, SECOND, UP, FALL = 1.3, 1.84, 2.42, 4.16

Kit.act(me, 0, V(0, 0, 0), Moves.Rest.HEAVY_SHOULDER)
-- "Ahí."
Kit.act(me, 0.4, V(0, 0, 0), F.RAISE, "InOut")
Kit.act(me, 0.7, V(0, 0, 0), Kit.with(F.RAISE, { HD = V(8, 0, 0) }), "InOut")
blow(me, FIRST, M.SLASH_TWO, V(0, 0, 0.2), V(0, 0, -1.6), { ready = 1.02 })
blow(me, SECOND, M.BACK_TWO, V(0, 0, -2.2), V(0, 0, -3))
blow(me, UP, M.RISE_TWO, V(0, 0, -3.5), V(0, 0, -4.4))
-- Lo sigue con la mirada y se coloca: dos balanceos cortos.
Kit.act(me, 2.9, V(0, 0, -4.6), Kit.with(Kit.mix(M.RISE_TWO.follow, M.SLASH_TWO.load, 0.5), { HD = V(40, 0, 0) }), "InOut")
Kit.act(me, 3.22, V(0, 0, -4.4), Kit.mix(Moves.Rest.HEAVY, M.SLASH_TWO.load, 0.7), "InOut")
Kit.act(me, 3.46, V(0, 0, -4.4), Kit.mix(Moves.Rest.HEAVY, M.SLASH_TWO.load, 0.5), "InOut")
Stage.hold(me, 3.7, 3.84, V(0, 0, -4.2), Kit.mix(Moves.Rest.HEAVY, M.SLASH_TWO.load, 0.9), M.SLASH_TWO.load)
blow(me, FALL, M.SLASH_TWO, V(0, 0, -4.2), V(0, 0, -5.8), { ready = 3.9, rest = FALL + 0.6 })
-- Mira hasta que cae, y el bate al hombro.
Kit.act(me, FALL + 1.05, V(0, 0, -6), Kit.with(F.VICTORY, { HD = V(20, -20, 0) }), "InOut")
Kit.act(me, FALL + 1.6, V(0, 0, -6), Moves.Rest.HEAVY_SHOULDER, "InOut")

Kit.act(foe, 0, V(0, 0, -6), F.GUARD)
Kit.act(foe, 0.6, V(0, 0, -6.1), Kit.with(F.GUARD, { HD = V(22, 0, 0) }), "InOut") -- mira adonde señala
Kit.reel(foe, FIRST, calm(F.REEL), V(-0.2, 0, -7))
Kit.act(foe, SECOND - 0.12, V(0, 0, -7.4), Kit.mix(F.REEL, F.GUARD, 0.5), "InOut")
Kit.reel(foe, SECOND, calm(F.REEL_L), V(0.2, 0, -8.3))
Kit.act(foe, UP - 0.12, V(0, 0, -8.8), Kit.mix(F.FOLD, F.GUARD, 0.45), "InOut")
Kit.reel(foe, UP, F.SNAP, V(0, 1.4, -9.2), { spin = V(10, 0, 0) })
-- Sube dando una vuelta, se queda un instante colgado y baja.
Kit.act(foe, 2.74, V(0, 8.6, -9.9), F.LIMP, "Linear", { spin = V(110, 0, 0) })
Kit.act(foe, 3.24, V(0, 13, -10.4), F.LIMP, "Out", { spin = V(260, 0, 0) })
Kit.act(foe, FALL - 0.02, V(0, 0.5, -10.8), Kit.mix(F.LIMP, F.SNAP, 0.4), "In", { spin = V(366, 0, 0) })
Kit.reel(foe, FALL, F.FOLD, V(0, 1, -11.8), { spin = V(366, 0, 0), moving = true })
Kit.act(foe, FALL + 0.46, V(0, 7, -25), F.THROWN, "Out", { spin = V(380, 0, 0) })
Stage.crash(foe, FALL + 0.9, V(0, 0, -35), 0.9, 360)

return Stage.finish({
	id = "UL_Bate", displayName = "Luna Llena", weapon = "Bate",
	dur = FALL + 1.7, attacker = me.keys, victim = foe.keys,
	hits = { { at = FIRST, damage = 9 }, { at = SECOND, damage = 9 }, { at = UP, damage = 14 }, { at = FALL, damage = 30 } },
	shots = {
		{ at = 0, from = V(4.6, -1.4, -5), to = V(4, -1.8, -4.4), look = V(0, 0.6, 0), lookTo = V(0, 1.6, 0), fov = 60, fovTo = 56 },
		{ at = 0.9, from = V(11, 1, -3), to = V(10.6, 0.6, -5), look = V(0, 0, -3.6), lookTo = V(0, 0, -6), fov = 60 },
		{ at = UP + 0.05, from = V(8, -2.2, -1), to = V(8, -2, -0.6), look = V(0, 2, -7), lookTo = V(0, 6, -8), fov = 70 },
		{ at = FALL - 0.5, from = V(11, 1, -4), to = V(10, 2, 0), look = V(0, 1.6, -7), lookTo = V(0, 2, -15), fov = 64, fovTo = 72, ease = "Out" },
		{ at = FALL + 0.8, from = V(5.4, -0.4, -12), to = V(5, -0.6, -11.4), look = V(0, 0, -6), fov = 54 },
	},
}, { "#fffdf2", "#9fd4ff", "#1f3f66", "#a89c8c" }, { kicks = { 0.9 } })
