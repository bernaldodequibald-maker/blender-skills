--!strict
-- DAGA · SOMBRA PARTIDA. Entra pegado al suelo: puñalada, tajo, revés. Le da la vuelta corriendo, lo apuñala por
-- la espalda, lo sube con el filo y lo remata cayendo con él.

local Kit = require(script.Parent.Parent.Parent.UltKit)
local Moves = require(script.Parent.Moves)
local Stage = require(script.Parent.Stage)
local V = Vector3.new
local F = Kit.F
local M, A = Moves.Ground, Moves.Air
local blow, calm = Stage.blow, Stage.calm

local me, foe = Kit.actor(), Kit.actor(true)

local STAB, CUT, BACK, SPINE, LIFT, FALL = 0.92, 1.32, 1.7, 2.72, 3.2, 4.06

Kit.act(me, 0, V(0, 0, 0), F.STANCE)
Kit.act(me, 0.34, V(0, 0, 0.3), calm(F.COIL, 0.2), "InOut")
Kit.sprint(me, 0.44, 0.62, V(0, 0, -1.4))
blow(me, STAB, M.STAB_ONE, V(0, 0, -1.6), V(0, 0, -2.2), { ready = 0.72 })
blow(me, CUT, M.SLASH_ONE, V(0, 0, -2.5), V(0, 0, -3.2), { ready = 1.1 })
blow(me, BACK, M.BACK_ONE, V(0, 0, -3.8), V(0, 0, -4.7), { ready = 1.5 })
-- Lo rodea: cuatro zancadas en semicírculo, siempre de cara a él.
local center = V(0, 0, -8.2)
for i, step in { { 1.98, 30 }, { 2.1, 75 }, { 2.22, 120 }, { 2.34, 160 }, { 2.46, 180 } } do
	local a = math.rad(step[2])
	local r = 4.2
	local spot = center + V(math.sin(a) * r, 0, math.cos(a) * r)
	Kit.act(me, step[1], spot, ({ F.PUSH, F.STRIDE, F.DRIVE, F.STRIDE_L, calm(F.SKID) })[i], if i == 1 then "In" elseif i == 5 then "Out" else "Linear", { face = if i == 5 then center else center + V(math.sin(a + 0.9) * r, 0, math.cos(a + 0.9) * r) })
end
blow(me, SPINE, M.STAB_ONE, V(0, 0, -12.4), V(0, 0, -12.1), { ready = 2.56, face = center, slide = 0 })
blow(me, LIFT, M.RISE_ONE, V(0, 0, -12), V(0, 0, -11.2), { ready = 2.98, face = center, slide = 0 })
Kit.act(me, 3.5, V(0, 0, -11.2), calm(F.SQUAT, 0.5), "InOut")
Kit.act(me, 3.64, V(0, 4.6, -10.2), F.LAUNCH, "In")
blow(me, FALL, A.CHOP_ONE, V(0, 7.9, -8.4), V(0, 6.3, -7.3), { ready = 3.82, slide = 0.1, sink = -0.5 })
Kit.act(me, FALL + 0.46, V(0, 0, -7.6), calm(F.LANDING, 0.15), "In")
Kit.act(me, FALL + 0.86, V(0, 0, -7.6), calm(F.LANDING, 0.3), "InOut")
Kit.act(me, FALL + 1.3, V(0, 0, -7.6), F.FLICK, "InOut")
Kit.act(me, FALL + 1.7, V(0, 0, -7.6), F.STANCE, "InOut")

Kit.act(foe, 0, V(0, 0, -6), F.GUARD)
Kit.act(foe, 0.6, V(0, 0, -6.1), F.GUARD, "InOut")
Kit.reel(foe, STAB, calm(F.FOLD), V(0, 0, -6.7))
Kit.act(foe, CUT - 0.1, V(0, 0, -6.9), Kit.mix(F.FOLD, F.GUARD, 0.5), "InOut")
Kit.reel(foe, CUT, calm(F.REEL), V(-0.2, 0, -7.4))
Kit.act(foe, BACK - 0.08, V(0, 0, -7.7), Kit.mix(F.REEL, F.GUARD, 0.5), "InOut")
Kit.reel(foe, BACK, calm(F.REEL_L), V(0.2, 0, -8.2))
-- Lo busca y no lo encuentra: la cabeza lo sigue, el cuerpo no llega.
Kit.act(foe, 2.2, V(0, 0, -8.2), Kit.with(calm(F.FOLD), { HD = V(0, -46, 0) }), "InOut")
Kit.act(foe, 2.56, V(0, 0, -8.2), Kit.with(calm(F.GUARD), { HD = V(0, 40, 0) }), "InOut")
Kit.reel(foe, SPINE, calm(F.SNAP), V(0, 0, -7.6))
Kit.act(foe, LIFT - 0.1, V(0, 0, -7), calm(F.SNAP, 0.5), "InOut")
Kit.reel(foe, LIFT, F.SNAP, V(0, 1.1, -6.7), { spin = V(-6, 0, 0) })
Kit.act(foe, 3.56, V(0, 5.4, -5.4), F.LIMP, "Out", { spin = V(-10, 0, 0) })
Kit.act(foe, FALL - 0.04, V(0, 5.8, -4.6), F.LIMP, "InOut", { spin = V(-14, 0, 0) })
Kit.reel(foe, FALL, F.FOLD, V(0, 5, -4.2), { spin = V(-20, 0, 0) })
Stage.crash(foe, FALL + 0.28, V(0, 0, -3.2), 1.2)

return Stage.finish({
	id = "UL_Daga", displayName = "Sombra Partida", weapon = "Daga",
	dur = FALL + 1.8, attacker = me.keys, victim = foe.keys,
	hits = { { at = STAB, damage = 6 }, { at = CUT, damage = 5 }, { at = BACK, damage = 5 }, { at = SPINE, damage = 9 }, { at = LIFT, damage = 9 }, { at = FALL, damage = 24 } },
	shots = {
		{ at = 0, from = V(7.4, 0.8, -2), to = V(7, 0.4, -3.4), look = V(0, 0, -2.6), lookTo = V(0, -0.2, -4), fov = 60 },
		{ at = 1.86, from = V(-10, 3, -6), to = V(-9, 2, -9), look = V(0, 0, -7.6), lookTo = V(0, 0, -9.6), fov = 62 },
		{ at = LIFT + 0.08, from = V(11, 1, -9), to = V(11, 4, -8), look = V(0, 1.4, -8.6), lookTo = V(0, 5.4, -7), fov = 62 },
		{ at = FALL - 0.1, from = V(11, 6, -8), to = V(10, 1.4, -8), look = V(0, 5, -6.4), lookTo = V(0, -0.4, -5.6), fov = 66, fovTo = 58, ease = "Out" },
		{ at = FALL + 0.95, from = V(5.6, 0.4, -3.4), to = V(5, 0, -4), look = V(0, 0, -7.4), fov = 54 },
	},
}, { "#f4fff7", "#3de08a", "#0c3b25", "#8f9a92" }, { kicks = { 0.45, 3.56 } })
