--!strict
-- LANZA · ESTANDARTE. Tres estocadas que lo van echando atrás, el asta le barre los pies, lo ensarta en el aire
-- y lo levanta como una bandera. Lo estrella contra el suelo y, al rebotar, lo atraviesa de una estocada.

local Kit = require(script.Parent.Parent.Parent.UltKit)
local Stage = require(script.Parent.Stage)
local V = Vector3.new
local F, B = Kit.F, Kit.B

local me, foe = Kit.actor(), Kit.actor(true)

local SWEEP, LIFT, SLAM, FALL = 1.92, 2.52, 3.72, 4.78

Kit.act(me, 0, V(0, 0, -0.1), Kit.over(F.READY, Kit.mix(Stage.LUNGE.hit, Stage.LUNGE.load, 0.1)))
local hits: { any } = {}
Kit.act(me, 0.24, V(0, 0, -0.1), Stage.JAB.load, "InOut")
-- Dos pinchazos secos y uno a fondo.
for i, at in { 0.5, 0.86, 1.28 } do
	local deep = i == 3
	local blow = if deep then Stage.LUNGE else Stage.JAB
	Kit.blow(me, at, blow, V(0, 0, -0.1), V(0, 0, if deep then -2.91 else -0.1), { still = not deep, past = V(0, 0, if deep then -3.24 else -0.1), ready = at - (if deep then 0.24 else 0.2) })
	table.insert(hits, { at = at, damage = if deep then 7 else 4 })
end
-- El asta a ras de suelo, girando con ella.
Kit.act(me, 1.52, V(0, 0, -3.21), Kit.mix(F.WHIRL, B.REAP.load, 0.57), "InOut")
Kit.blow(me, SWEEP, B.REAP, V(0, 0, -3.21), V(0, 0, -3.21), { still = true, ready = 1.68 })
-- Recoge la punta por debajo y lo clava hacia arriba.
Kit.blow(me, LIFT, { load = Kit.over(B.GOLF.load, Kit.mix(B.REAP.hit, B.GOLF.load, 0.18)), hit = B.GOLF.hit, follow = B.GOLF.follow }, V(0, 0, -3.20), V(0, 0, -3.20), { still = true, ready = 2.24 })
Stage.hold(me, 2.8, 3.3, V(0, 0, -3.20), F.RAISE, B.CHOP.load)
Kit.blow(me, SLAM, B.CHOP, V(0, 0.9, -3), V(0, 0, -6.10), { ready = 3.5, past = V(0, 0, -6.10) })
-- Una vuelta entera para coger carrera.
for i = 1, 4 do
	Kit.act(me, 3.86 + i * 0.09, V(0, 0, -6.10 + i * 0.10), if i % 2 == 0 then F.WHIRL2 else F.WHIRL, "Linear", { turn = 90 })
end
Kit.blow(me, FALL, Stage.LUNGE, V(0, 0, -5.31), V(0, 0, -8.8), { ready = 4.42, past = V(0, 0, -8.8) })
-- Se queda clavado en la estocada mirando cómo se va, y se levanta de un solo paso.
Kit.act(me, FALL + 1, V(0, 0, -8.8), Kit.mix(Stage.LUNGE.follow, Stage.LUNGE.hit, 0.08), "Linear")
Kit.act(me, FALL + 1.2, V(0, 0, -10.50), F.FLICK, "In")
Kit.act(me, FALL + 1.75, V(0, 0, -10.50), Kit.over(F.SHOULDER, F.FLICK), "InOut")

Kit.act(foe, 0, V(0, 0, -6), F.GUARD)
Kit.reel(foe, 0.5, F.FOLD, V(0, 0, -6.9))
Kit.act(foe, 0.72, V(0, 0, -7.1), Kit.mix(F.FOLD, F.GUARD, 0.4), "InOut")
Kit.reel(foe, 0.86, F.REEL, V(-0.2, 0, -8))
Kit.act(foe, 1.1, V(0, 0, -8.2), Kit.mix(F.REEL, F.GUARD, 0.4), "InOut")
Kit.reel(foe, 1.28, F.FOLD, V(0, 0, -9.6))
Kit.act(foe, 1.7, V(0, 0, -9.9), F.SPENT, "InOut")
-- Los pies se le van para arriba.
Kit.reel(foe, SWEEP, F.THROWN, V(0, 1.4, -10), { spin = V(30, 0, 20) })
Kit.act(foe, 2.3, V(0, 1.9, -10.2), F.LIMP, "Out", { spin = V(64, 0, 0) })
Kit.reel(foe, LIFT, F.FOLD, V(0, 3.6, -9.8), { spin = V(40, 0, 0) })
Kit.act(foe, 2.84, V(0.6, 6, -3.3), F.LIMP, "Out", { spin = V(66, 0, 0) })
Kit.act(foe, 3.3, V(0.6, 5.8, -3.3), Kit.mix(F.LIMP, F.THROWN, 0.25), "InOut", { spin = V(72, 0, 0) })
Kit.act(foe, SLAM - 0.085, V(0.4, 6.4, -2.4), F.LIMP, "InOut", { spin = V(70, 0, 0) })
Kit.act(foe, SLAM - 0.03, V(0.2, 6, -9), F.LIMP, "Linear", { spin = V(40, 0, 0) })
Kit.act(foe, SLAM + 0.02, V(0, 0, -11.2), F.FLAT, "Linear", { spin = V(0, 0, 0) })
Kit.act(foe, 4.16, V(0, 2.8, -12.6), F.LIMP, "Out", { spin = V(50, 0, 0) })
Kit.act(foe, FALL, V(0, 1.1, -14.4), F.LIMP, "InOut", { spin = V(24, 0, 0) })
Kit.act(foe, FALL + 0.06, V(0, 1.2, -16.6), F.FOLD, "Out", { spin = V(0, 0, 0) })
Kit.act(foe, FALL + 0.36, V(0, 1.6, -26), F.THROWN, "Out", { spin = V(14, 0, 0) })
Kit.act(foe, FALL + 0.56, V(0, 0, -29), F.FLAT, "In", { spin = V(0, 0, 0) })
Kit.act(foe, FALL + 0.9, V(0, 0, -31), F.FLAT, "Out")
for _, hit in { { at = SWEEP, damage = 6 }, { at = LIFT, damage = 10 }, { at = SLAM, damage = 14 }, { at = FALL, damage = 26 } } do
	table.insert(hits, hit)
end

return Stage.finish({
	id = "UL_Lanza", displayName = "Estandarte", weapon = "Lanza",
	dur = FALL + 1.85, attacker = me.keys, victim = foe.keys, hits = hits,
	shots = {
		{ at = 0, from = V(11, 1, -2), to = V(11, 0.8, -5), look = V(0, 0, -2.6), lookTo = V(0, 0, -5.6), fov = 60 },
		{ at = 1.5, from = V(-11, 0.4, -3), to = V(-10, -0.4, -4), look = V(0, 0, -6), lookTo = V(0, 0.6, -7), fov = 60 },
		{ at = LIFT + 0.06, from = V(7, -2, -9), to = V(6.4, -2.2, -8.6), look = V(0, 1.6, -5), lookTo = V(0, 2.8, -3.4), fov = 66, fovTo = 62 },
		{ at = SLAM - 0.16, from = V(13, 3, -4), to = V(12, 2, -6), look = V(0, 3, -7), lookTo = V(0, 0, -9), fov = 66, fovTo = 62 },
		{ at = FALL - 0.2, from = V(12, 0.6, -8), to = V(13, 1.6, -10), look = V(0, 0, -10), lookTo = V(0, 0, -17), fov = 62, fovTo = 72, ease = "Out" },
		{ at = FALL + 0.9, from = V(6, 0, -14), to = V(5.6, -0.2, -13.4), look = V(0, 0, -9.8), fov = 54 },
	},
}, { "#fffbe6", "#ffd23e", "#6b4a06", "#a39a86" }, { kicks = { FALL - 0.02 } })
