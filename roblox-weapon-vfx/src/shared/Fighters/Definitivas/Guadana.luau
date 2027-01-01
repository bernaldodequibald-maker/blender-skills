--!strict
-- GUADAÑA · ECLIPSE ENCADENADO. Dos fases. En la primera siega con la hoja. En la segunda suelta las cadenas:
-- las hace girar, lo azota a un lado y al otro, las descarga a la vez, lo ata, lo estrella por encima de su
-- cabeza y tira de él hasta la hoja.

local Kit = require(script.Parent.Parent.Parent.UltKit)
local Moves = require(script.Parent.Moves)
local Stage = require(script.Parent.Stage)
local V = Vector3.new
local F, B, BL = Kit.F, Kit.B, Kit.BL
local M = Moves.Ground
local blow, calm = Stage.blow, Stage.calm

local me, foe = Kit.actor(), Kit.actor(true)

-- Fase 1: la hoja
local REAP, TURN, LIFT = 0.96, 1.5, 2.08
-- Fase 2: las cadenas
local LASH, CROSS, DROP, BIND, OVER, FALL = 4, 4.62, 5.32, 6.04, 7.235, 8.5
local L: { any }, R: { any } = {}, {}
local key, wait = Stage.key, Stage.wait

Kit.act(me, 0, V(0, 0, 0), Moves.Rest.POLE_SHOULDER)
Kit.act(me, 0.4, V(0, 0, 0.2), Kit.mix(Moves.Rest.POLE_SHOULDER, M.SLASH_LONG.load, 0.8), "InOut")
blow(me, REAP, M.SLASH_LONG, V(0, 0, 0.3), V(0, 0, -0.6), { ready = 0.62 })
blow(me, TURN, M.BACK_LONG, V(0, 0, -1), V(0, 0, -1.8))
blow(me, LIFT, M.RISE_LONG, V(0, 0, -2.2), V(0, 0, -3.2))

-- CAMBIO DE FASE. La guadaña baja a un lado, la zurda sube y la cadena empieza a silbar sobre su cabeza.
-- La diestra aguanta el asta apartada del cuerpo en toda la fase.
local HIGH = Stage.aside(Kit.with(F.RAISE_L, { HD = V(4, 0, 0) }))
Kit.act(me, 2.56, V(0, 0, -3.4), Kit.mix(M.RISE_LONG.follow, HIGH, 0.6), "InOut", { face = V(0, 0, -20) })
Kit.act(me, 2.84, V(0, 0, -3.4), HIGH, "InOut")
Kit.act(me, 3.1, V(0, 0, -3.4), Kit.mix(HIGH, F.TAUNT, 0.12), "InOut")
Kit.act(me, 3.38, V(0, 0, -3.4), HIGH, "InOut")
local hub = V(-0.4, 3.6, -3.4)
key(L, 0, V(-1.5, -2, 0), 0)
key(R, 0, V(1, -2, 0), 0)
key(L, 2.56, V(-3, -1.6, -1.2), 0)
key(R, 2.6, V(2.4, -2, -1.2), 0)
local loops = 14
for i = 0, loops do
	local a = math.rad(-90 - i * 72)
	local r = 2.6 + 2.6 * math.min(i / 6, 1)
	key(L, 2.74 + (i / loops) ^ 0.85 * 0.92, hub + V(math.sin(a) * r, 0.5, math.cos(a) * r), math.min(i / 2, 1))
end

-- Zurda: entra por la izquierda y lo cruza.
blow(me, LASH, Stage.held(BL.BACKFIST), V(0, 0, -3.4), V(0, 0, -4.2))
wait(L, LASH - 0.13, V(3.6, 2, 2))
key(L, LASH - 0.04, V(8.6, 2.2, -7.4))
key(L, LASH + 0.015, V(0.6, 0.6, -13.4))
key(L, LASH + 0.1, V(-8, 0.4, -9.8))
key(L, LASH + 0.3, V(-8.4, -1.6, -1))
-- Diestra: la culata suelta la otra, que vuelve por el lado contrario.
blow(me, CROSS, M.BACK_LONG, V(0, 0, -4.4), V(0, 0, -5.2))
key(R, 4.14, V(1.4, -2, -2.4), 0)
key(R, 4.34, V(-3, 0.6, -0.6), 1)
wait(R, CROSS - 0.13, V(-4.6, 1.2, 0.8))
key(R, CROSS - 0.04, V(-8.8, 2, -8.4))
key(R, CROSS + 0.015, V(-0.4, 0.8, -14))
key(R, CROSS + 0.1, V(8.4, 0.4, -10.4))
key(R, CROSS + 0.3, V(7.6, -1.4, -1.6))
key(L, 4.76, V(-3.6, -2, -1.8))
-- Las dos a la vez, por encima de la cabeza.
blow(me, DROP, M.CHOP_LONG, V(0, 0, -5.4), V(0, 0, -6.2))
for i, list in { L, R } do
	local x = if i == 1 then -1 else 1
	wait(list, DROP - 0.13, V(x * 2.4, 5, 2.6))
	key(list, DROP - 0.05, V(x * 1.6, 13, -6.8))
	key(list, DROP + 0.015, V(x * 0.5, -1.4, -15.6))
	key(list, DROP + 0.2, V(x * 1, -2.7, -15))
	key(list, DROP + 0.44, V(x * 2.4, -2.2, -7.4))
end
Kit.act(me, DROP + 0.34, V(0, 0, -6.2), M.STAB_LONG.load, "InOut")
-- Las lanza de frente y se le enroscan al cuerpo.
blow(me, BIND, Stage.held(BL.PUNCH), V(0, 0, -6.2), V(0, 0, -7))
for i, list in { L, R } do
	local x = if i == 1 then -1 else 1
	wait(list, BIND - 0.13, V(x * 2.6, 0.4, -3))
	key(list, BIND + 0.015, V(x * 2, 0.6, -15.2))
	key(list, BIND + 0.04, V(x * 1, 0.4, -15.8), 1, 0.2)
	key(list, BIND + 0.2, V(0, 0.4, -15.8), 1, 1)
end
-- Se planta y tira: las cadenas se tensan...
local PULL = Stage.held({ load = B.HAUL.load, hit = B.HAUL.hit, follow = B.HAUL.follow })
Kit.act(me, 6.44, V(0, 0, -6.9), Kit.mix(PULL.load, PULL.hit, 0.35), "InOut")
Stage.hold(me, 6.64, 6.78, V(0, 0, -6.7), Kit.mix(PULL.load, PULL.hit, 0.7), PULL.follow)
-- ...gira sobre sí mismo y lo arrastra por encima de la cabeza, hasta estrellarlo al otro lado.
Kit.act(me, 6.93, V(0, 0, -6.7), M.CHOP_LONG.load, "InOut")
Kit.act(me, 7.25, V(0, 0, -6.5), M.CHOP_LONG.hit, "In", { turn = 180 })
Kit.act(me, 7.37, V(0, 0, -6.4), M.CHOP_LONG.follow, "Out")
-- Tirón final: lo trae volando hasta la hoja.
Kit.act(me, 7.66, V(0, 0, -6.4), M.STAB_LONG.load, "InOut", { face = V(0, 0, 10) })
Kit.act(me, 7.86, V(0, 0, -6.7), PULL.hit, "InOut")
Kit.act(me, 8.02, V(0, 0, -6.8), Kit.mix(Moves.Rest.POLE_SHOULDER, M.SLASH_LONG.load, 0.3), "InOut")
blow(me, FALL, M.SLASH_LONG, V(0, 0, -6.9), V(0, 0, -6), { ready = 8.2, rest = FALL + 0.55 })
Kit.act(me, FALL + 1.05, V(0, 0, -5.6), M.STAB_LONG.load, "InOut")
Kit.act(me, FALL + 1.55, V(0, 0, -5.6), Moves.Rest.POLE_SHOULDER, "InOut")
for i, list in { L, R } do
	local x = if i == 1 then -1 else 1
	key(list, FALL - 0.14, V(0, 0, 0), 1, 1)
	key(list, FALL + 0.015, V(x * 1, 0.4, -0.2), 1, 0.15)
	key(list, FALL + 0.06, V(x * 3, 1, -0.8), 1, 0)
	key(list, FALL + 0.4, V(x * 4, -2.4, -4), 1)
	key(list, FALL + 0.95, V(x * 1.6, -2.2, -5.8), 0)
end

Kit.act(foe, 0, V(0, 0, -6), F.GUARD)
Kit.act(foe, 0.7, V(0, 0, -6.4), F.GUARD, "InOut")
Kit.reel(foe, REAP, calm(F.REEL), V(-0.2, 0, -7.4))
Kit.act(foe, TURN - 0.1, V(0, 0, -7.8), Kit.mix(F.REEL, F.GUARD, 0.5), "InOut")
Kit.reel(foe, TURN, calm(F.REEL_L), V(0.2, 0, -8.8))
Kit.act(foe, LIFT - 0.1, V(0, 0, -9.3), Kit.mix(F.FOLD, F.GUARD, 0.5), "InOut")
Kit.reel(foe, LIFT, F.SNAP, V(0, 1.2, -9.8), { spin = V(8, 0, 0) })
Kit.act(foe, LIFT + 0.34, V(0, 4, -12), F.LIMP, "Out", { spin = V(24, 0, 0) })
Stage.crash(foe, LIFT + 0.64, V(0, 0, -13.4), 0.8)
-- Se levanta, oye el silbido y se cubre.
Kit.act(foe, 3.44, V(0, 0, -14.2), F.SPENT, "InOut")
Kit.act(foe, 3.86, V(0, 0, -14), F.GUARD, "InOut")
Kit.reel(foe, LASH, calm(F.REEL_L), V(0.4, 0, -14.4))
Kit.act(foe, 4.42, V(0.2, 0, -14.5), Kit.mix(F.REEL_L, F.GUARD, 0.5), "InOut")
Kit.reel(foe, CROSS, calm(F.REEL), V(-0.4, 0, -14.9))
Kit.act(foe, 5.08, V(0, 0, -15.3), Kit.mix(F.REEL, F.FOLD, 0.6), "InOut")
Kit.reel(foe, DROP, F.SPENT, V(0, 0, -15.6))
Kit.act(foe, BIND - 0.1, V(0, 0, -15.8), calm(F.FOLD), "InOut")
Kit.act(foe, BIND, V(0, 0, -15.8), calm(F.FOLD), "Linear")
Kit.act(foe, BIND + 0.14, V(0, 0, -15.8), Stage.BOUND, "Out")
Kit.act(foe, 6.6, V(0, 0, -15.6), Kit.with(Stage.BOUND, { WS = V(-20, 12, 0), HD = V(20, -10, 0) }), "InOut")
Kit.act(foe, 6.91, V(0, 0, -15.2), Kit.with(Stage.BOUND, { WS = V(-26, -10, 0), HD = V(24, 8, 0) }), "InOut")
-- Arco entero por encima de él: tres décimas, para que se le vea pasar.
local from, to = 6.91, 7.25
for i = 1, 8 do
	local k = i / 8
	local a = math.rad(180 * k)
	Kit.act(foe, from + (to - from) * k ^ 0.8, V(0, math.sin(a) * 7.6, -6.6 - math.cos(a) * 8.2), Stage.BOUND, "Linear", { spin = V(-90 * k, 0, 0) })
end
foe.keys[#foe.keys].pose.PS = V(0, -2.3, -6 - 1.6)
Kit.act(foe, 7.41, V(0, 1, 2.3), Stage.BOUND, "Out", { spin = V(-90, 0, 0) })
Kit.act(foe, 7.57, V(0, 0.31, 2.6), Stage.BOUND, "In", { spin = V(-84, 0, 0) })
Kit.act(foe, 7.76, V(0, 0.31, 2.6), Stage.BOUND, "Linear", { spin = V(-78, 0, 0) })
-- Viene arrastrado: primero se levanta, luego vuela.
Kit.act(foe, 8.1, V(0, 1.4, 1.6), Stage.BOUND, "InOut", { spin = V(-20, 0, 0) })
Kit.act(foe, FALL, V(0, 0.5, 0.2), Stage.BOUND, "InOut", { spin = V(-6, 0, 0) })
Kit.act(foe, FALL + 0.06, V(0, 0.9, 1.2), Stage.BOUND, "Out", { spin = V(-14, 0, 0) })
Kit.act(foe, FALL + 0.36, V(0, 2.4, 8.4), Kit.mix(Stage.BOUND, F.LIMP, 0.6), "Out", { spin = V(-60, 0, 0) })
Kit.act(foe, FALL + 0.64, V(0, 0.31, 12.4), Kit.mix(Stage.BOUND, F.LIMP, 0.3), "In", { spin = V(-84, 0, 0) })
Kit.act(foe, FALL + 1, V(0, 0.31, 14), Kit.mix(Stage.BOUND, F.LIMP, 0.3), "Out", { spin = V(-84, 0, 0) })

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
}, { "#f7efff", "#b06bff", "#1a0a38", "#8b8596" }, { kicks = {} })
