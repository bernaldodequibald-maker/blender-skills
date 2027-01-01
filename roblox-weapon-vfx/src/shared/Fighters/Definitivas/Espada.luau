--!strict
-- ESPADA · CAMPANA MUDA. Baja la hoja a un lado y espera. Corre, tres tajos de lado a lado con todo el cuerpo,
-- el tercero sube y lo levanta; salta detrás, otro tajo en el aire y uno de arriba abajo que lo estrella.

local Kit = require(script.Parent.Parent.Parent.UltKit)
local Moves = require(script.Parent.Moves)
local Stage = require(script.Parent.Stage)
local V = Vector3.new
local F = Kit.F
local M, A = Moves.Ground, Moves.Air
local blow, calm = Stage.blow, Stage.calm

local me, foe = Kit.actor(), Kit.actor(true)

local CUT, TURN, RISE, AIR, FALL = 1.16, 1.62, 2.14, 3.02, 3.62

-- La hoja baja despacio hacia atrás; se hunde sobre la pierna y aguanta la mirada.
Kit.act(me, 0, V(0, 0, 0), F.STANCE)
Kit.act(me, 0.4, V(0, 0, 0.15), Kit.mix(F.STANCE, M.SLASH_ONE.load, 0.75), "InOut")
Stage.hold(me, 0.62, 0.8, V(0, 0, 0.35), M.SLASH_ONE.load, F.COIL)
blow(me, CUT, M.SLASH_ONE, V(0, 0, -0.3), V(0, 0, -1.4))
blow(me, TURN, M.BACK_ONE, V(0, 0, -1.9), V(0, 0, -2.7))
blow(me, RISE, M.RISE_ONE, V(0, 0, -3.1), V(0, 0, -4.1))
-- Se encoge y salta detrás de él.
Kit.act(me, 2.46, V(0, 0, -4.3), calm(F.SQUAT), "InOut")
Kit.act(me, 2.62, V(0, 4.2, -4.9), F.LAUNCH, "In")
Kit.act(me, 2.8, V(0, 7.6, -5.4), A.SLASH_ONE.load, "Out")
blow(me, AIR, A.SLASH_ONE, V(0, 7.9, -5.5), V(0, 8, -6), { ready = 2.86, slide = 0.1 })
blow(me, FALL, A.CHOP_ONE, V(0, 9.4, -6.3), V(0, 8.2, -7), { ready = 3.38, slide = 0.1, sink = -0.6 })
-- Cae, amortigua con una rodilla y se incorpora sacudiendo la hoja.
Kit.act(me, FALL + 0.5, V(0, 0, -7.4), calm(F.LANDING, 0.15), "In")
Kit.act(me, FALL + 0.9, V(0, 0, -7.4), calm(F.LANDING, 0.3), "InOut")
Kit.act(me, FALL + 1.3, V(0, 0, -7.4), F.FLICK, "InOut")
Kit.act(me, FALL + 1.75, V(0, 0, -7.4), F.STANCE, "InOut")

Kit.act(foe, 0, V(0, 0, -6), F.GUARD)
Kit.act(foe, 0.8, V(0, 0, -6.2), F.GUARD, "InOut")
Kit.reel(foe, CUT, calm(F.REEL), V(-0.2, 0, -7))
Kit.act(foe, TURN - 0.12, V(0, 0, -7.3), Kit.mix(F.REEL, F.GUARD, 0.55), "InOut")
Kit.reel(foe, TURN, calm(F.REEL_L), V(0.2, 0, -8.2))
Kit.act(foe, RISE - 0.12, V(0, 0, -8.6), Kit.mix(F.FOLD, F.GUARD, 0.5), "InOut")
Kit.reel(foe, RISE, F.SNAP, V(0, 1.1, -9), { spin = V(8, 0, 0) })
Kit.act(foe, 2.52, V(0, 6.6, -9.9), F.LIMP, "Out", { spin = V(20, 0, 0) })
Kit.act(foe, AIR - 0.06, V(0, 7.8, -10.4), F.LIMP, "InOut", { spin = V(26, 0, 0) })
Kit.reel(foe, AIR, F.REEL, V(-0.2, 8, -11), { spin = V(10, 0, 0) })
Kit.act(foe, FALL - 0.06, V(0, 7.6, -11.4), Kit.mix(F.LIMP, F.REEL, 0.35), "InOut", { spin = V(18, 0, 0) })
Kit.reel(foe, FALL, F.FOLD, V(0, 6.6, -11.8), { spin = V(10, 0, 0) })
Stage.crash(foe, FALL + 0.3, V(0, 0, -12.8), 1.5)

return Stage.finish({
	id = "UL_Espada", displayName = "Campana Muda", weapon = "Espada",
	dur = FALL + 1.85, attacker = me.keys, victim = foe.keys,
	hits = { { at = CUT, damage = 8 }, { at = TURN, damage = 8 }, { at = RISE, damage = 10 }, { at = AIR, damage = 8 }, { at = FALL, damage = 26 } },
	shots = {
		{ at = 0, from = V(4.5, -0.6, -4.5), to = V(4, -0.8, -3.6), look = V(0, 0, 0), lookTo = V(0, 0.2, 0.2), fov = 56, fovTo = 50 },
		{ at = 0.9, from = V(12, 1.4, -3), to = V(11.5, 1, -6), look = V(0, 0, -3.6), lookTo = V(0, 0, -6), fov = 60 },
		{ at = RISE + 0.08, from = V(12, 2, -5), to = V(13, 7, -7), look = V(0, 2, -7), lookTo = V(0, 7.4, -8.4), fov = 64 },
		{ at = FALL - 0.1, from = V(13, 8, -6), to = V(12, 2, -8), look = V(0, 6.6, -9), lookTo = V(0, 0, -9.6), fov = 68, fovTo = 60, ease = "Out" },
		{ at = FALL + 0.95, from = V(6, 0.4, -12), to = V(5.4, 0, -11.4), look = V(0, 0, -7.4), fov = 54 },
	},
}, { "#f2fbff", "#63c8ff", "#123a66", "#9aa3ad" }, { kicks = { 2.6 } })
