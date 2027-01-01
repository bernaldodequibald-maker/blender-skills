--!strict
-- DAGA · SOMBRA PARTIDA. Se cuela por debajo de su golpe, le corta la pierna al pasar y lo apuñala por la
-- espalda. Lo cruza tres veces sin dejarlo caer, salta sobre él y lo lleva al suelo con el filo por delante.

local Kit = require(script.Parent.Parent.Parent.UltKit)
local Stage = require(script.Parent.Stage)
local V = Vector3.new
local F, B = Kit.F, Kit.B

local me, foe = Kit.actor(), Kit.actor(true)

local SLIP, LEG, BACK, FALL = 0.42, 0.78, 1.42, 4.1

Kit.act(me, 0, V(0, 0, 0), F.STANCE)
Kit.act(me, 0.26, V(0, 0, -0.1), Kit.mix(F.STANCE, F.WEAVE, 0.3), "InOut")
-- El puño le pasa por encima del hombro.
Kit.act(me, SLIP, V(1.1, 0, -1.4), F.WEAVE, "Out")
Kit.blow(me, LEG, B.RIP, V(1.5, 0, -1.9), V(1.9, 0, -4.4), { ready = 0.58, past = V(1.5, 0, -7) })
Kit.act(me, 1.08, V(0.7, 0, -7.9), F.SKID, "Out", { face = V(0, 0, -3) })
Kit.blow(me, BACK, B.STAB, V(0.2, 0, -7.3), V(0, 0, -6.2), { ready = 1.18, face = V(0, 0, -3) })
-- Saca la daga y sale.
Kit.act(me, 1.66, V(0.3, 0, -7), F.COIL, "InOut", { face = V(0, 0, -3) })

Kit.act(foe, 0, V(0, 0, -6), F.GUARD)
Kit.act(foe, 0.24, V(0, 0, -5.8), B.PUNCH.load, "Out")
Kit.act(foe, SLIP + 0.02, V(-0.2, 0, -3.9), B.PUNCH.hit, "In")
Kit.act(foe, 0.56, V(-0.2, 0, -3.7), B.PUNCH.follow, "Out")
Kit.reel(foe, LEG, F.KNEEL, V(0, 0, -3.6))
Kit.act(foe, 1.16, V(0, 0, -3.5), F.SPENT, "InOut")
Kit.reel(foe, BACK, F.SNAP, V(0, 0.2, -2.9))
Kit.act(foe, 1.72, V(0, 0, -2.6), Kit.mix(F.SNAP, F.REEL, 0.5), "InOut")

-- Tres cruces: cada uno acaba en un derrape, se encoge y vuelve a salir por el otro lado.
local spots = { V(-1.6, 0, 3.4), V(4.6, 0, -6.4), V(-4, 0, -8.6) }
local blows = { B.CLEAVE, B.BACKHAND, B.CLEAVE }
local center = V(0, 0, -2.6)
local hits: { any } = { { at = LEG, damage = 7 }, { at = BACK, damage = 9 } }
for i, spot in spots do
	local at = 2 + (i - 1) * 0.44
	local from = me.spot
	local way = (spot - from).Unit
	local near = center - way * 3 + way:Cross(Vector3.yAxis) * 1.3
	Kit.blow(me, at, blows[i], from, near, { ready = at - 0.17, past = spot, face = spot + way * 9 })
	Kit.act(me, at + 0.2, spot + way * 0.7, if i % 2 == 0 then F.SKID else F.SKID_L, "Out", { face = center })
	table.insert(hits, { at = at, damage = 5 })
	Kit.reel(foe, at, ({ F.REEL, F.REEL_L, F.SNAP })[i], center + way * 0.5 + V(0, 0.2, 0), { moving = true })
	Kit.act(foe, at + 0.26, center, Kit.mix(F.FOLD, F.SPENT, 0.2 * i), "InOut")
end
-- Pausa. Está detrás, pegado al suelo; el rival se vuelve a buscarlo.
Stage.hold(me, 3.22, 3.42, V(-1.6, 0, -11), F.COIL, F.PUSH, { face = center })
Kit.act(me, 3.52, V(-1.2, 1.6, -10), F.PUSH, "In")
Kit.act(me, 3.76, V(-0.2, 9, -7.4), Kit.mix(F.TUCK, B.FANG.load, 0.35), "Out", { spin = V(-360, 0, 0), face = center })
Kit.blow(me, FALL, B.FANG, V(0, 10, -7), V(0, 1, -4.6), { ready = 3.88, past = V(0, 0.2, -3.6) })
-- Cae encima, clava la rodilla y se queda mirándolo.
Kit.act(me, FALL + 0.24, V(0, 0, -3.1), F.LANDING, "Out")
Kit.act(me, FALL + 0.7, V(0, 0, -3.1), Kit.mix(F.LANDING, F.KNEEL, 0.25), "InOut")
Kit.act(me, FALL + 0.84, V(0, 0, -3.2), F.SQUAT, "InOut")
Kit.act(me, FALL + 1.08, V(0, 4.4, -5.6), F.TUCK, "Out", { spin = V(0, 0, 0) })
Kit.act(me, FALL + 1.34, V(0, 0, -8), F.LANDING, "In")
Kit.act(me, FALL + 1.7, V(0, 0, -8), F.FLICK, "InOut")
Kit.act(me, FALL + 2, V(0, 0, -8), F.STANCE, "InOut")

Kit.act(foe, 3.5, center, F.GUARD, "InOut", { face = V(0, 0, -10) })
Kit.act(foe, FALL, center, Kit.with(F.GUARD, { HD = V(36, 0, 0) }), "InOut")
Kit.act(foe, FALL + 0.06, V(0, 0.9, -1.4), Kit.mix(F.SNAP, F.LIMP, 0.5), "Out", { spin = V(34, 0, 0) })
Kit.act(foe, FALL + 0.2, V(0, 0, -0.4), F.FLAT, "In", { spin = V(0, 0, 0) })
table.insert(hits, { at = FALL, damage = 24 })

return Stage.finish({
	id = "UL_Daga", displayName = "Sombra Partida", weapon = "Daga",
	dur = FALL + 2.1, attacker = me.keys, victim = foe.keys, hits = hits,
	shots = {
		{ at = 0, from = V(7.4, 0.8, -2), to = V(7, 0.4, -3.4), look = V(0, 0, -2.6), lookTo = V(0.6, -0.4, -3), fov = 60 },
		{ at = 0.92, from = V(8, 0.6, -5), to = V(7, 0.2, -4.6), look = V(0, 0, -5), fov = 58, fovTo = 54 },
		{ at = 1.74, from = V(9, 4, 5), to = V(10, 3.4, 2), look = V(0, -0.4, -3), fov = 64 },
		{ at = 3.2, from = V(5, 0.4, 4.6), to = V(4, -0.4, 4), look = V(-0.4, 0, -6), lookTo = V(0, 2, -6), fov = 60, fovTo = 54 },
		{ at = FALL - 0.16, from = V(10, 3.4, -4), to = V(8.4, 1, -4.6), look = V(0, 3, -4.6), lookTo = V(0, -0.8, -2.4), fov = 68, fovTo = 56, ease = "Out" },
		{ at = FALL + 0.86, from = V(10, 0.8, -3), to = V(9.4, 0.4, -4), look = V(0, 0.6, -5), lookTo = V(0, 0, -6), fov = 58 },
	},
}, { "#f4fff7", "#3de08a", "#0c3b25", "#8f9a92" }, { kicks = { 3.44 } })
