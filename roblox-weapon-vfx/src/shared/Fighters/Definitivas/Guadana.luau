--!strict
-- GUADAÑA · ECLIPSE ENCADENADO. Dos fases. En la primera siega con la hoja. En la segunda suelta las cadenas:
-- las hace girar, lo azota a un lado y al otro, las descarga a la vez, lo ata, lo estrella por encima de su
-- cabeza y tira de él hasta la hoja.

local Kit = require(script.Parent.Parent.Parent.UltKit)
local Stage = require(script.Parent.Stage)
local V = Vector3.new
local F, B, BL = Kit.F, Kit.B, Kit.BL

local me, foe = Kit.actor(), Kit.actor(true)

-- Fase 1: la hoja
local REAP, TURN, LIFT = 0.66, 1.16, 1.76
-- Fase 2: las cadenas
local LASH, CROSS, DROP, BIND, OVER, FALL = 3.5, 4.08, 4.72, 5.44, 6.24, 7.34
local L: { any }, R: { any } = {}, {}
local key, wait = Stage.key, Stage.wait

Kit.act(me, 0, V(0, 0, 0), F.SHOULDER)
Kit.sprint(me, 0.28, 0.46, V(0, 0, -2.4), { coil = 0.18, back = 0.3 })
Kit.blow(me, REAP, B.REAP, V(0, 0, -1.6), V(0, 0, -2.4), { ready = 0.52 })
Kit.blow(me, TURN, B.BACKSWING, V(0, 0, -2.2), V(0, 0, -2.8), { ready = 0.92 })
Kit.blow(me, LIFT, B.GOLF, V(0, 0, -5.0), V(0, 0, -5.4), { ready = 1.44 })

-- CAMBIO DE FASE. La guadaña baja a un lado, la zurda sube y la cadena empieza a silbar sobre su cabeza.
local HIGH = Kit.with(F.RAISE_L, { HD = V(4, 0, 0) })
Kit.act(me, 2.14, V(0, 0, -5.2), Kit.over(F.STANCE, Kit.mix(B.GOLF.hit, F.RAISE_L, 0.5)), "InOut", { face = V(0, 0, -20) })
Kit.act(me, 2.4, V(0, 0, -5.2), HIGH, "InOut")
Kit.act(me, 2.66, V(0, 0, -5.2), Kit.mix(HIGH, F.TAUNT, 0.16), "InOut")
Kit.act(me, 2.92, V(0, 0, -5.2), HIGH, "InOut")
local hub = V(-0.4, 3.6, -5.2)
key(L, 0, V(-1.5, -2, 0), 0)
key(R, 0, V(1, -2, 0), 0)
key(L, 2.2, V(-3, -1.6, -3), 0)
key(R, 2.3, V(2.4, -2, -3), 0)
local loops = 14
for i = 0, loops do
	local a = math.rad(-90 - i * 72)
	local r = 2.6 + 2.6 * math.min(i / 6, 1)
	key(L, 2.34 + (i / loops) ^ 0.85 * 0.86, hub + V(math.sin(a) * r, 0.5, math.cos(a) * r), math.min(i / 2, 1))
end

-- Zurda: entra por la izquierda y lo cruza.
Kit.blow(me, LASH, BL.BACKFIST, V(0, 0, -4.8), V(0, 0, -5.6), { ready = 3.24 })
wait(L, LASH - 0.085, V(3.6, 2, 0.6))
key(L, LASH - 0.03, V(8.6, 2.2, -9))
key(L, LASH + 0.015, V(0.6, 0.6, -15))
key(L, LASH + 0.1, V(-8, 0.4, -11.4))
key(L, LASH + 0.26, V(-8.4, -1.6, -2.6))
-- Diestra: la culata suelta la otra, que vuelve por el lado contrario.
Kit.blow(me, CROSS, B.BACKHAND, V(0, 0, -5.8), V(0, 0, -6.7), { ready = 3.82 })
key(R, 3.62, V(1.4, -2, -4), 0)
key(R, 3.8, V(-3, 0.6, -2), 1)
wait(R, CROSS - 0.085, V(-4.6, 1.2, -0.6))
key(R, CROSS - 0.03, V(-8.8, 2, -10))
key(R, CROSS + 0.015, V(-0.4, 0.8, -15.6))
key(R, CROSS + 0.1, V(8.4, 0.4, -12))
key(R, CROSS + 0.28, V(7.6, -1.4, -3))
key(L, 4.2, V(-3.6, -2, -3.4))
-- Las dos a la vez, por encima de la cabeza.
Kit.act(me, 4.34, V(0, 0, -7.1), F.SQUAT, "InOut")
Kit.blow(me, DROP, B.SMASH, V(0, 2.6, -7), V(0, 0, -7.4), { ready = 4.52 })
for i, list in { L, R } do
	local x = if i == 1 then -1 else 1
	wait(list, DROP - 0.085, V(x * 2.4, 5, 1.6))
	key(list, DROP - 0.04, V(x * 1.6, 13, -8))
	key(list, DROP + 0.015, V(x * 0.5, -1.4, -17))
	key(list, DROP + 0.2, V(x * 1, -2.7, -16.4))
	key(list, DROP + 0.44, V(x * 2.4, -2.2, -8.6))
end
-- Las lanza de frente y se le enroscan al cuerpo.
Kit.blow(me, BIND, BL.PUNCH, V(0, 0, -7.5), V(0, 0, -8.4), { ready = 5.18 })
for i, list in { L, R } do
	local x = if i == 1 then -1 else 1
	wait(list, BIND - 0.085, V(x * 2.6, 0.4, -4.4))
	key(list, BIND + 0.015, V(x * 2, 0.6, -16.6))
	key(list, BIND + 0.04, V(x * 1, 0.4, -17.2), 1, 0.2)
	key(list, BIND + 0.2, V(0, 0.4, -17.2), 1, 1)
end
-- Se planta y tira: las cadenas se tensan...
Kit.act(me, 5.72, V(0, 0, -8.2), Kit.mix(B.HAUL.load, B.HAUL.hit, 0.35), "InOut")
Stage.hold(me, 5.9, 6.02, V(0, 0, -8), Kit.mix(B.HAUL.load, B.HAUL.hit, 0.6), B.HAUL.follow)
-- ...y lo saca del suelo, por encima de su cabeza, hasta estrellarlo al otro lado.
Kit.blow(me, OVER, Stage.OVER, V(0, 0, -8), V(0, 0, -7.6), { ready = 6.1, past = V(0, 0, -7.4), whip = 178 })
Kit.act(me, 6.56, V(0, 0, -7.6), Kit.mix(B.CHOP.follow, B.HAUL.load, 0.6), "InOut", { face = V(0, 0, 10) })
-- Tirón final: lo trae volando hasta la hoja.
Kit.act(me, 6.74, V(0, 0, -7.8), Kit.mix(B.HAUL.load, B.HAUL.hit, 0.2), "InOut")
Kit.act(me, 6.92, V(0, 0, -8.2), B.HAUL.hit, "In")
Kit.blow(me, FALL, B.REAP, V(0, 0, -8.8), V(0, 0, -6.5), { ready = 7.12, rest = FALL + 0.55 })
Kit.act(me, FALL + 1, V(0, 0, -5.9), HIGH, "InOut")
Kit.act(me, FALL + 1.5, V(0, 0, -5.9), F.SHOULDER, "InOut")
for i, list in { L, R } do
	local x = if i == 1 then -1 else 1
	key(list, FALL - 0.1, V(0, 0, 0), 1, 1)
	key(list, FALL + 0.015, V(x * 1, 0.4, -1), 1, 0.15)
	key(list, FALL + 0.06, V(x * 3, 1, -1.6), 1, 0)
	key(list, FALL + 0.4, V(x * 4, -2.4, -4), 1)
	key(list, FALL + 0.95, V(x * 1.6, -2.2, -6), 0)
end

Kit.act(foe, 0, V(0, 0, -6), F.GUARD)
Kit.reel(foe, REAP, F.REEL, V(-0.3, 0, -7.4))
Kit.act(foe, 0.98, V(0, 0, -7.8), Kit.mix(F.REEL, F.GUARD, 0.4), "InOut")
Kit.reel(foe, TURN, F.REEL_L, V(0.3, 0, -8.8))
Kit.act(foe, 1.62, V(0, 0, -9.2), F.FOLD, "InOut")
Kit.reel(foe, LIFT, F.SNAP, V(0, 2.6, -10.2), { spin = V(10, 0, 0) })
Kit.act(foe, 2.02, V(0, 5.4, -13), F.LIMP, "Out", { spin = V(46, 0, 0) })
Kit.act(foe, 2.36, V(0, 0, -15.6), F.FLAT, "In", { spin = V(0, 0, 0) })
-- Se levanta, oye el silbido y se cubre.
Kit.act(foe, 2.84, V(0, 0, -15.4), F.SPENT, "InOut")
Kit.act(foe, 3.3, V(0, 0, -15.2), F.GUARD, "InOut")
Kit.reel(foe, LASH, F.REEL_L, V(0.5, 0, -15.6))
Kit.act(foe, 3.88, V(0.2, 0, -15.8), Kit.mix(F.REEL_L, F.GUARD, 0.4), "InOut")
Kit.reel(foe, CROSS, F.REEL, V(-0.5, 0, -16.2))
Kit.act(foe, 4.5, V(0, 0, -16.8), Kit.mix(F.REEL, F.FOLD, 0.6), "InOut")
Kit.reel(foe, DROP, F.SPENT, V(0, 0, -17))
Kit.act(foe, 5.1, V(0, 0, -17.2), F.KNEEL, "InOut")
Kit.act(foe, BIND, V(0, 0, -17.2), Kit.mix(F.GUARD, F.FOLD, 0.3), "InOut")
Kit.act(foe, BIND + 0.12, V(0, 0, -17.2), Stage.BOUND, "Out")
Kit.act(foe, 5.86, V(0, 0, -16.9), Kit.with(Stage.BOUND, { WS = V(-20, 12, 0), HD = V(20, -10, 0) }), "InOut")
Kit.act(foe, OVER - 0.085, V(0, 0, -16.6), Kit.with(Stage.BOUND, { WS = V(-26, -10, 0), HD = V(24, 8, 0) }), "InOut")
-- Arco entero por encima de él.
for i = 1, 6 do
	local a = math.rad(180 * i / 6)
	Kit.act(foe, OVER - 0.085 + 0.1 * i / 6, V(0, math.sin(a) * 9.6, -7.9 - math.cos(a) * 8.4 * (1 - i / 60)), Stage.BOUND, "Linear", { spin = V(-90 * i / 6, 0, 0) })
end
foe.keys[#foe.keys].pose.PS = V(0, -2.3, -6 - 0.2)
Kit.act(foe, OVER + 0.16, V(0, 1.3, 1.4), Stage.BOUND, "Out", { spin = V(-90, 0, 0) })
Kit.act(foe, OVER + 0.34, V(0, 0.31, 1.8), Stage.BOUND, "In", { spin = V(-82, 0, 0) })
Kit.act(foe, 6.8, V(0, 0.31, 1.8), Stage.BOUND, "Linear", { spin = V(-76, 0, 0) })
Kit.act(foe, 7.06, V(0, 2.2, -0.6), Stage.BOUND, "In", { spin = V(-20, 0, 0) })
Kit.act(foe, FALL, V(0, 1, -1.6), Stage.BOUND, "InOut", { spin = V(-8, 0, 0) })
Kit.act(foe, FALL + 0.06, V(0, 1.4, 0), F.FOLD, "Out", { spin = V(0, 180, 0) })
Kit.act(foe, FALL + 0.36, V(0, 2.4, 9), F.THROWN, "Out", { spin = V(10, 180, 0) })
Kit.act(foe, FALL + 0.6, V(0, 0, 13), F.FLAT, "In", { spin = V(0, 180, 0) })
Kit.act(foe, FALL + 0.95, V(0, 0, 15), F.FLAT, "Out")

return Stage.finish({
	id = "UL_Guadana", displayName = "Eclipse Encadenado", weapon = "Guadaña",
	dur = FALL + 1.6, attacker = me.keys, victim = foe.keys, chains = { L = L, R = R },
	hits = {
		{ at = REAP, damage = 6 }, { at = TURN, damage = 6 }, { at = LIFT, damage = 10 },
		{ at = LASH, damage = 7 }, { at = CROSS, damage = 7 }, { at = DROP, damage = 12 }, { at = BIND, damage = 5 }, { at = OVER, damage = 14 }, { at = FALL, damage = 30 },
	},
	shots = {
		{ at = 0, from = V(9, 1, -1), to = V(9, 0.8, -4), look = V(0, 0, -3), lookTo = V(0, 0, -6), fov = 62 },
		{ at = LIFT + 0.1, from = V(5.4, -1.8, -11), to = V(4.6, -2.2, -10), look = V(0, 1, -4.6), lookTo = V(0, 2.2, -4.4), fov = 66, fovTo = 60 },
		{ at = LASH - 0.3, from = V(9, 3.6, -1), to = V(10, 3, -3), look = V(0, 0.4, -8.6), lookTo = V(0, 0.2, -10.4), fov = 72 },
		{ at = DROP - 0.16, from = V(14, 4, -5), to = V(13, 2, -8), look = V(0, 3, -10), lookTo = V(0, 0, -12.6), fov = 68, fovTo = 62 },
		{ at = BIND + 0.2, from = V(10, 0, -17), to = V(10, -0.6, -14), look = V(0, 0, -13), lookTo = V(0, 0, -11), fov = 62, fovTo = 58 },
		{ at = OVER - 0.13, from = V(15, 3.6, -7.6), to = V(13.5, 2.6, -5), look = V(0, 2.4, -7.6), lookTo = V(0, 0.4, -4), fov = 68, fovTo = 62, ease = "Out" },
		{ at = FALL - 0.16, from = V(11, 2, -9), to = V(10, 3, -12), look = V(0, 0.4, -4), lookTo = V(0, 0, 3), fov = 64, fovTo = 72, ease = "Out" },
		{ at = FALL + 0.8, from = V(5, -0.6, -1), to = V(4.6, -0.8, -1.4), look = V(0, 0.4, -6.2), fov = 56 },
	},
}, { "#f7efff", "#b06bff", "#1a0a38", "#8b8596" }, { kicks = { 0.29 } })
