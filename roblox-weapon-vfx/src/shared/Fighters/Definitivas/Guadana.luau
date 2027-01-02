--!strict
-- GUADAÑA · ECLIPSE: ÚLTIMA SIEGA. Ulti de cine en ocho escenas, cada una en un sitio distinto:
--   1 LLAMADA   golpea el suelo con la culata: se hace de noche, sale la luna y brotan los monolitos
--   2 CAZA      el rival huye y las dos cadenas lo alcanzan por la espalda
--   3 MOLINO    lo voltea alrededor, atravesando monolitos, y lo suelta contra el mayor
--   4 CARRERA   corre hacia él segando lo que encuentra y lo arranca hacia el cielo
--   5 CIELO     sobre las nubes: ocho pasadas, una por cada lado
--   6 SENTENCIA cadenas espectrales lo cuelgan delante de la luna, que se eclipsa. Silencio.
--   7 SIEGA     un solo tajo. Nada. Y entonces se parte la luna
--   8 CAÍDA     cometa, cráter, todos los monolitos cortados a la vez y vuelve el día

local Beats = require(script.Parent.Parent.Parent.Beats)
local C = require(script.Parent.Parent.Parent.Curves)
local Kit = require(script.Parent.Parent.Parent.UltKit)
local Moves = require(script.Parent.Moves)
local Sculpt = require(script.Parent.Parent.Parent.Sculpt)
local Stage = require(script.Parent.Stage)
local num, col, hex, range = C.num, C.col, C.hex, C.range
local V = Vector3.new
local F, B, BL = Kit.F, Kit.B, Kit.BL
local M, A, Rest = Moves.Ground, Moves.Air, Moves.Rest
local blow, calm, key, wait = Stage.blow, Stage.calm, Stage.key, Stage.wait

local WHITE, PALE, PINK, VIOLET, BLOOD, BLACK = hex("#fff6fd"), hex("#ffd3ea"), hex("#ff4f9a"), hex("#9a4dff"), hex("#ff2b5e"), hex("#05010c")
local MOON, SEA = hex("#d3a3c8"), hex("#a873a2")
local TOP, FRONT = Enum.NormalId.Top, Enum.NormalId.Front
local ALL = Vector2.new(180, 180)

local me, foe = Kit.actor(), Kit.actor(true)
local beats: { any }, hits: { any } = {}, {}
local L: { any }, R: { any } = {}, {}

-- RELOJ ------------------------------------------------------------------------------------------
local STOMP, CARD = 1.5, 2.72
local FLEE, CAST, YANK = 3, 4, 4.5
local SPIN, LOOSE = 4.8, 6.5
local WALL, RUN, REAP, RIP, SKY = 7.02, 7.5, 8.2, 9.05, 9.6
local WEB, TOTAL, SIEGE, SNAPS = 12.15, 13.7, 14.2, 15.15
local DROP, HIT, LAND, DAWN = 15.95, 16.5, 17.45, 18.5
local DUR = 20
local HIGH = 240 -- a qué altura está el escenario del cielo
local CORE = V(0, HIGH, -50)
local GIANT = V(4, 0, -56)
local CRATER = V(0, 0, -14)

-- 1 · LLAMADA ------------------------------------------------------------------------------------
local function pole(hand: Vector3, lean: number, low: number): any
	return Sculpt.pose({ hip = -22, chest = -12, lean = lean, bow = lean * 0.6, tilt = -4, at = V(0.05, low, 0.05), L = V(-0.85, 0, -0.7), R = V(1.05, 0, 0.75), toe = { 4, -44 }, hl = V(-1.5, -0.9, 0.1), hr = hand, blade = V(0.12, 0.98, -0.1) })
end
-- Al hombro con una sola mano: la otra cuelga y deja ver la cara.
local EASY = Sculpt.pose({ hip = -20, chest = -10, lean = 2, bow = 4, tilt = 5, at = V(-0.15, -0.25, 0), L = V(-0.7, 0, -0.85), R = V(0.8, 0, 0.75), toe = { 0, -46 }, hl = V(-1.15, -1.5, -0.1), hr = V(1.49, -0.02, -0.3), blade = V(0.3, 0.77, 0.56) })
local LIFTED, PLANTED = pole(V(1.35, 0.85, -0.75), 10, -0.15), pole(V(1.45, -0.55, -0.85), -14, -0.75)
Kit.act(me, 0, V(0, 0, 0), EASY)
Kit.act(me, 0.75, V(0, 0, 0), Kit.mix(EASY, PLANTED, 0.1), "InOut")
Kit.act(me, 1.18, V(0, 0, 0), LIFTED, "InOut")
Kit.act(me, STOMP - 0.1, V(0, 0, 0), Kit.mix(LIFTED, PLANTED, -0.06), "Linear")
Kit.act(me, STOMP, V(0, 0, 0), PLANTED, "In")
Kit.act(me, STOMP + 0.2, V(0, 0, 0), Kit.mix(PLANTED, LIFTED, 0.08), "Out")
Kit.act(me, CARD, V(0, 0, 0), Kit.mix(PLANTED, LIFTED, 0.22), "InOut")

Kit.act(foe, 0, V(0, 0, -6), F.GUARD)
Kit.act(foe, 0.8, V(0, 0, -6.5), F.GUARD, "InOut")
Kit.act(foe, STOMP, V(0, 0, -6.5), F.GUARD, "Linear")
Kit.act(foe, STOMP + 0.28, V(0, 0, -7.6), calm(F.SNAP, 0.5), "Out")
Kit.act(foe, 2.2, V(0, 0, -8.6), F.GUARD, "InOut")
Kit.act(foe, CARD, V(0, 0, -9), calm(F.SNAP, 0.65), "InOut")

-- 2 · CAZA ---------------------------------------------------------------------------------------
local WHIP = Stage.aside(Kit.with(F.RAISE_L, { HD = V(4, 0, 0) }))
Kit.act(me, CARD + 0.24, V(0, 0, 0), Kit.mix(PLANTED, LIFTED, 0.26), "Linear")
Kit.act(me, FLEE + 0.14, V(0, 0, 0), WHIP, "InOut")
Kit.act(me, 3.3, V(0, 0, 0), Stage.aside(Kit.mix(WHIP, F.TAUNT, 0.14)), "InOut")
Kit.act(me, 3.6, V(0, 0, 0), WHIP, "InOut")
local hub = V(-0.4, 3.7, 0)
key(L, 0, V(-1.5, -2, 0), 0)
key(R, 0, V(1, -2, 0), 0)
key(L, 2.8, V(-2.6, -1.6, 1), 0)
key(R, 2.84, V(2.4, -2, 1), 0)
for i = 0, 13 do
	local a = math.rad(-90 - i * 76)
	local r = 2.6 + 3.4 * math.min(i / 7, 1)
	key(L, 2.95 + (i / 13) ^ 0.82 * 0.78, hub + V(math.sin(a) * r, 0.5, math.cos(a) * r), math.min(i / 2, 1))
end
blow(me, CAST, Stage.held(BL.PUNCH), V(0, 0, 0), V(0, 0, -0.9))
-- El rival se da la vuelta y echa a correr entre los monolitos.
Kit.act(foe, FLEE + 0.14, V(0, 0, -9.3), F.COIL, "InOut", { face = V(0, 0, -60) })
Kit.sprint(foe, FLEE + 0.22, CAST, V(0, 0, -27), { step = 0.085 })
for i, list in { L, R } do
	local x = if i == 1 then -1 else 1
	wait(list, CAST - 0.13, V(x * 2.4, 1.4, 1.2))
	key(list, CAST - 0.05, V(x * 2.2, 2.6, -10))
	key(list, CAST + 0.015, V(x * 1.9, 0.6, -26.6))
	key(list, CAST + 0.05, V(x * 1, 0.4, -27.6), 1, 0.25)
	key(list, CAST + 0.2, V(0, 0.4, -28), 1, 1)
end
Kit.act(foe, CAST + 0.06, V(0, 0, -27.8), Kit.mix(Stage.BOUND, F.FOLD, 0.2), "Out")
Kit.act(foe, CAST + 0.3, V(0, 0, -28.3), Kit.with(Stage.BOUND, { WS = V(-16, 14, 0), HD = V(-10, -14, 0) }), "InOut")
table.insert(hits, { at = CAST, damage = 5 })
-- Tirón: los pies le salen por delante.
local PULL = Stage.held({ load = B.HAUL.load, hit = B.HAUL.hit, follow = B.HAUL.follow })
Kit.act(me, YANK - 0.16, V(0, 0, -0.9), PULL.load, "InOut")
Kit.act(me, YANK - 0.02, V(0, 0, -0.9), Kit.mix(PULL.load, PULL.hit, -0.05), "Linear")
Kit.act(me, YANK + 0.07, V(0, 0, -0.9), PULL.hit, "In")
Kit.act(foe, YANK, V(0, 0, -28.2), Stage.BOUND, "Linear")

-- 3 · MOLINO -------------------------------------------------------------------------------------
-- Dos vueltas menos cuarto, cada vez más deprisa; `turn` 0 = delante (-Z), crece hacia su izquierda.
local TURN = 630
local function when(angle: number): number
	return SPIN + (LOOSE - SPIN) * (angle / TURN) ^ (1 / 1.3)
end
local function orbit(angle: number): Vector3
	local a = math.rad(angle)
	return V(-math.sin(a) * 13, 1 + 5.5 * math.min(angle / 270, 1), -math.cos(a) * 13)
end
Kit.act(foe, SPIN - 0.04, V(0, 2.6, -14), Stage.BOUND, "InOut", { face = V(0, 0, 0), spin = V(-30, 0, 0) })
local SWINGS = { Kit.over(PULL.hit, F.WHIRL), Kit.over(PULL.hit, F.WHIRL2) }
for i = 1, TURN / 45 do
	local a = i * 45
	local t = when(a)
	Kit.act(me, t, V(0, 0.5, 0), Kit.mix(SWINGS[i % 2 + 1], PULL.hit, 0.25), "Linear", { turn = 45 })
	Kit.act(foe, t, orbit(a), Kit.with(Stage.BOUND, { WS = V(-6, 0, 10 * math.sin(i)) }), "Linear", { face = V(0, 0, 0), spin = V(-68, 0, 0) })
end
local P1, P2 = when(180), when(450)
table.insert(hits, { at = P1, damage = 7, against = { x = 0, z = 13.5, w = 4.4 } })
table.insert(hits, { at = P2, damage = 9, against = { x = -13.5, z = 0, w = 4.6 } })
for i, list in { L, R } do
	local x = if i == 1 then -1 else 1
	key(list, LOOSE - 0.02, V(13, 6.5, 0), 1, 1)
	key(list, LOOSE + 0.1, V(11, 6, -9 + x), 1, 0)
	key(list, LOOSE + 0.34, V(x * 3 + 2, 1, -13), 1, 0)
	key(list, LOOSE + 0.75, V(x * 2, -2, -4), 0)
end
-- Lo suelta y se queda mirando cómo vuela.
Kit.act(me, LOOSE + 0.12, V(0, 0, 0), Stage.held(BL.BACKFIST).hit, "Out", { turn = 60 })
Kit.act(me, LOOSE + 0.3, V(0, 0, 0), Stage.held(BL.BACKFIST).follow, "Out", { face = V(4, 0, -56) })
Kit.act(me, WALL, V(0, 0, 0), Kit.mix(Stage.held(BL.BACKFIST).follow, Stage.held(BL.BACKFIST).hit, 0.3), "InOut")
Kit.act(foe, LOOSE + 0.14, V(12, 7.6, -14), F.THROWN, "Linear", { spin = V(40, 0, 20) })
Kit.act(foe, WALL - 0.02, V(4, 9, -49.9), F.THROWN, "Linear", { face = V(4, 0, 0), spin = V(0, 0, 0) })
Kit.reel(foe, WALL, F.SNAP, V(4, 9, -49.6), { spin = V(0, 0, 0) })
local PINNED = Kit.mix(Kit.SPREAD, F.LIMP, 0.35)
Kit.act(foe, WALL + 0.24, V(4, 8.8, -49.6), PINNED, "Out")
table.insert(hits, { at = WALL, damage = 12, against = { x = GIANT.X, z = GIANT.Z, w = 13 } })

-- En el aire se encadenan muy deprisa: la muñeca va más suelta para no pasar de su tope entre una y otra.
local function loose(move: any): any
	local out = {}
	for phase, pose in move do
		out[phase] = Kit.with(pose, { RW = pose.RW * 0.78 })
	end
	return out
end
local RISE, BACK, CHOP = loose(A.RISE_LONG), loose(A.BACK_LONG), loose(A.CHOP_LONG)
local CUTS = { RISE, BACK, RISE, CHOP, BACK, RISE, BACK, RISE }
-- 4 · CARRERA ------------------------------------------------------------------------------------
local function run(legs: any): any
	return Kit.over(Kit.with(M.RISE_LONG.load, { RA = M.RISE_LONG.load.RA + V(-16, 14, 0) }), legs)
end
local forms = { run(F.STRIDE), run(F.DRIVE), run(F.STRIDE_L), run(F.DRIVE_L) }
Kit.act(me, RUN - 0.16, V(0, 0, 0.4), run(Kit.mix(F.COIL, F.PUSH, 0.12)), "InOut", { face = V(3, 0, -56) })
Kit.sprint(me, RUN, REAP - 0.12, V(1.4, 0, -19), { forms = forms, step = 0.075 })
-- Siega un monolito sin dejar de correr.
Kit.act(me, REAP, V(1.7, 0, -23), Kit.over(M.SLASH_LONG.hit, F.DRIVE), "Linear")
Kit.act(me, REAP + 0.1, V(2, 0, -26.5), Kit.over(M.SLASH_LONG.follow, F.STRIDE_L), "Linear")
Kit.sprint(me, REAP + 0.1, RIP - 0.38, V(3.2, 0, -41), { forms = forms, step = 0.075 })
Kit.act(me, RIP - 0.25, V(3.4, 0, -42.4), M.RISE_LONG.load, "Out")
Kit.act(me, RIP - 0.13, V(3.4, 0.6, -42.8), A.RISE_LONG.load, "Linear")
Kit.act(me, RIP + 0.015, V(4, 7.4, -45.6), A.RISE_LONG.hit, "In")
Kit.act(me, RIP + 0.14, V(4, 11.4, -45.8), A.RISE_LONG.follow, "Out")
Kit.act(me, SKY - 0.05, V(4, 13, -45.8), Kit.with(Kit.mix(A.RISE_LONG.follow, A.RISE_LONG.hit, 0.2), { WS = CUTS[1].load.WS }), "Out")
Kit.act(foe, RIP - 0.1, V(4, 8.4, -49.6), Kit.mix(PINNED, F.LIMP, 0.4), "InOut")
Kit.reel(foe, RIP, F.SNAP, V(4, 10.6, -49.8), { spin = V(10, 0, 0) })
Kit.act(foe, SKY - 0.05, V(4, 62, -50), F.LIMP, "Linear", { spin = V(200, 0, 30) })
table.insert(hits, { at = RIP, damage = 14 })

-- 5 · CIELO --------------------------------------------------------------------------------------
-- Cada pasada entra casi por donde salió la anterior, girada un poco: nunca se ve dos veces el mismo tajo.
local function rim(angle: number, r: number): Vector3
	local a = math.rad(angle)
	return CORE + V(math.cos(a) * r, math.sin(a) * r * 0.8, 2.3)
end
Kit.act(me, SKY - 0.03, rim(205, 15), CUTS[1].load, "Linear", { face = CORE })
Kit.act(foe, SKY - 0.03, CORE + V(0, -16, 0), F.LIMP, "Linear", { face = CORE + V(0, 0, 30), spin = V(-20, 0, 0) })
Kit.act(foe, SKY + 0.3, CORE, F.LIMP, "Out", { spin = V(0, 0, 0) })
Kit.act(me, SKY + 0.28, rim(200, 13.5), CUTS[1].load, "Linear")
local ANGLES = { 28, 232, 62, 265, 105, 292, 125, 306 }
local hops = {}
for i, angle in ANGLES do
	table.insert(hops, { SKY + 0.3 + 0.25 * i, rim(angle, 12.5) + V(0, 0, if i == 2 then 1.15 elseif i == 4 then 0.9 elseif i == 8 then 0.8 else 0), CUTS[i] })
end
local passes = Kit.cross(me, hops, function(from: Vector3, to: Vector3, i: number): any
	local way = (to - from).Unit
	local a, b = from - way * 3, to + way * 5
	return { pos = CORE, camera = { shake = 0.5, roughness = 16 }, layers = Beats.join({
		Kit.slash(a, b, WHITE, if i % 2 == 0 then PINK else VIOLET, 2.1 + i * 0.12, 0.42, { arc = if i % 2 == 0 then 5 else -5, lean = i * 0.7, hairs = 3, stay = 0.5 }),
		Kit.slash(a, b, PALE, VIOLET, 0.6, 0.6, { arc = if i % 2 == 0 then -7 else 7, lean = i, hairs = 1 }),
		Kit.ghost(if i % 2 == 0 then PINK else VIOLET, 0.34),
		{ kind = "Halo", frame = "impact", width = { 5, 15 }, color = { PINK, VIOLET }, trans = { 0.35, 1 }, dur = 0.18 },
		{ kind = "Shards", mode = "radial", count = 6, size = 1.3, burst = 46, dur = 0.5, color = PALE },
		{ kind = "Sound", sound = "SFX_Swing_Heavy", pitch = 1 + 0.06 * i, volume = 0.8 },
	}) }
end)
for i, beat in passes do
	table.insert(beats, beat)
	local at = SKY + 0.3 + 0.25 * i - 0.115
	beat.at = at - 0.03
	table.insert(hits, { at = at, damage = 3 })
	local push = rim(ANGLES[i], 1) - CORE
	Kit.act(foe, at + 0.05, CORE + V(push.X, push.Y, 0), if i % 4 == 0 then F.FOLD elseif i % 2 == 0 then F.REEL else F.REEL_L, "Out", { spin = V(if i % 3 == 0 then -14 else 10, 0, if i % 2 == 0 then 16 else -16) })
end

-- 6 · SENTENCIA ----------------------------------------------------------------------------------
local HUNG, PERCH = CORE + V(-5, 1, -3), CORE + V(8, 8, -5)
local CROSS = Kit.with(Kit.SPREAD, { HD = V(-26, 0, 0), RA = V(4, 0, 112), LA = V(4, 0, -112), RE = V(8, 0, 0), LE = V(8, 0, 0) })
Kit.act(foe, WEB, HUNG, F.LIMP, "InOut", { spin = V(0, 0, 0) })
Kit.act(foe, WEB + 0.22, HUNG, CROSS, "Out")
Kit.act(foe, TOTAL - 0.3, HUNG + V(0, 0.25, 0), Kit.with(CROSS, { HD = V(-12, 12, 0) }), "InOut")
Kit.act(foe, TOTAL + 0.1, HUNG, Kit.with(CROSS, { HD = V(16, 0, 0), WS = V(12, 0, 0) }), "Out")
Kit.act(foe, SIEGE, HUNG, Kit.with(CROSS, { HD = V(18, 0, 0), WS = V(14, 0, 0) }), "Linear")
Kit.act(me, WEB, rim(20, 13), A.RISE_LONG.follow, "InOut", { face = HUNG })
Kit.act(me, WEB + 0.55, PERCH, A.RISE_LONG.follow, "InOut", { face = HUNG })
Kit.act(me, TOTAL - 0.55, PERCH + V(0, 0.7, 0), Kit.mix(A.RISE_LONG.follow, A.SLASH_LONG.load, 0.5), "InOut")
Kit.act(me, TOTAL + 0.05, PERCH + V(0.6, 0.9, 0), A.SLASH_LONG.load, "InOut")
Kit.act(me, SIEGE - 0.06, PERCH + V(0.9, 0.9, 0), Kit.mix(A.SLASH_LONG.load, A.SLASH_LONG.hit, -0.05), "Linear")

-- 7 · SIEGA --------------------------------------------------------------------------------------
-- Aparece al otro lado, de espaldas, con la hoja ya pasada.
local BEYOND = HUNG + V(-7, -2.5, 13)
Kit.act(me, SIEGE - 0.04, BEYOND + V(1.8, 0.7, -2.4), Kit.with(Kit.mix(A.SLASH_LONG.hit, A.SLASH_LONG.follow, 0.6), { WS = A.SLASH_LONG.load.WS:Lerp(A.SLASH_LONG.follow.WS, 0.5) }), "Linear", { face = BEYOND + V(-7, 0, 10) })
Kit.act(me, SIEGE + 0.16, BEYOND, A.SLASH_LONG.follow, "Out")
Kit.act(me, SIEGE + 0.5, BEYOND - V(0, 0.15, 0), A.SLASH_LONG.follow, "Linear")
Kit.act(me, SNAPS - 0.08, BEYOND - V(0, 0.3, 0), Kit.mix(A.SLASH_LONG.follow, Kit.with(Rest.POLE, { HD = V(-22, 0, 0) }), 0.9), "InOut")
Kit.act(me, SNAPS + 0.35, BEYOND - V(0, 0.4, 0), Kit.with(Rest.POLE, { HD = V(-14, 0, 0) }), "Out")
Kit.act(me, DROP - 0.04, BEYOND - V(0, 0.6, 0), Rest.POLE, "Linear")
Kit.act(foe, SNAPS - 0.02, HUNG, Kit.with(CROSS, { HD = V(20, 0, 0), WS = V(15, 0, 0) }), "Linear")
Kit.reel(foe, SNAPS, F.SNAP, HUNG + V(0, 0.5, -0.6), { spin = V(6, 0, 0) })
Kit.act(foe, SNAPS + 0.34, HUNG + V(0, -1, -1), F.LIMP, "Out", { spin = V(30, 0, 0) })
Kit.act(foe, DROP - 0.04, HUNG + V(0, -26, -2), F.LIMP, "In", { spin = V(80, 0, 0) })
table.insert(hits, { at = SNAPS, damage = 17, sweep = { PERCH, BEYOND } })

-- 8 · CAÍDA --------------------------------------------------------------------------------------
Kit.act(foe, DROP - 0.02, CRATER + V(20, 66, -18), F.LIMP, "Linear", { face = V(0, 0, 0), spin = V(120, 0, 0) })
Kit.act(foe, HIT, CRATER, F.FLAT, "Linear", { spin = V(360, 0, 0) })
Kit.act(foe, HIT + 0.2, CRATER + V(0, 2.4, 0), Kit.mix(F.LIMP, F.FLAT, 0.5), "Out", { spin = V(380, 0, 0) })
Kit.act(foe, HIT + 0.42, CRATER + V(0, 0, 0.5), F.FLAT, "In", { spin = V(360, 0, 0) })
Kit.act(foe, DUR, CRATER + V(0, 0, 0.5), F.FLAT, "Linear")
table.insert(hits, { at = HIT, damage = 30, against = { floor = true } })
-- Baja del cielo de espaldas al cráter y se levanta con la guadaña al hombro.
local CRUCH = Kit.over(Rest.POLE, F.LANDING)
Kit.act(me, DROP - 0.02, V(0, 160, 3), Rest.POLE, "Linear", { face = V(0, 0, 40) })
Kit.act(me, LAND - 0.32, V(0, 160, 3), Rest.POLE, "Linear")
Kit.act(me, LAND - 0.3, V(0, 36, 3), A.RISE_LONG.follow, "Linear")
Kit.act(me, LAND, V(0, 0, 3), CRUCH, "In")
Kit.act(me, LAND + 0.3, V(0, 0, 3), Kit.mix(CRUCH, EASY, 0.2), "Out")
Kit.act(me, LAND + 0.62, V(0, 0, 3), Kit.with(Kit.mix(CRUCH, EASY, 0.2), { RA = EASY.RA, RE = EASY.RE, RW = EASY.RW, AB = EASY.AB, LA = EASY.LA, LE = EASY.LE, HD = EASY.HD }), "InOut") -- primero sube la guadaña; luego se levanta
Kit.act(me, LAND + 1.1, V(0, 0, 3), EASY, "InOut")
Kit.act(me, DUR, V(0, 0, 3), Kit.with(EASY, { HD = EASY.HD + V(6, 12, 0) }), "InOut")
key(L, 9, V(-2, -2, -40), 0)
key(R, 9.01, V(2, -2, -40), 0)

-- DECORADO ---------------------------------------------------------------------------------------
local STONE = hex("#4a3a6e")
local ARENA: { any } = {
	{ x = 0, z = 13.5, h = 19, w = 4.4, hit = P1, way = V(-1, 0, 0) },
	{ x = -13.5, z = 0, h = 21, w = 4.6, hit = P2, way = V(0, 0, 1) },
	{ x = GIANT.X, z = GIANT.Z, h = 40, w = 13, hit = RIP + 0.05, way = V(0, 0, -1), k = 0.5 },
	{ x = 7.2, z = -25, h = 17, w = 4, cut = REAP + 0.03, way = V(1, 0, -0.3), k = 0.3 },
	{ x = -5.2, z = -11, h = 15, w = 1.1 }, { x = -5.6, z = -20, h = 20, w = 1.3 }, { x = -4.6, z = -33, h = 17, w = 1.2 },
	{ x = 19, z = -19, h = 24, w = 5 }, { x = 33, z = -6, h = 27, w = 6 }, { x = -22, z = -20, h = 30, w = 7 }, { x = -35, z = 3, h = 25, w = 5.5 },
	{ x = 16, z = -42, h = 27, w = 6 }, { x = -13, z = -47, h = 31, w = 7 },
	{ x = 34, z = -34, h = 36, w = 8, extra = true }, { x = -36, z = -44, h = 38, w = 9, extra = true }, { x = 30, z = -70, h = 44, w = 10, extra = true }, { x = -24, z = -76, h = 46, w = 11, extra = true },
	{ x = 9, z = 42, h = 26, w = 6, extra = true }, { x = -11, z = 46, h = 29, w = 7, extra = true }, { x = 34, z = 30, h = 34, w = 8, extra = true }, { x = -38, z = 32, h = 36, w = 9, extra = true },
}
local first: { any }, second: { any } = {}, {}
for i, s in ARENA do
	local one = table.clone(s) :: any
	local far = math.sqrt(s.x * s.x + s.z * s.z)
	one.at = STOMP + 0.1 + far * 0.011
	table.insert(first, one)
	local two: any = { x = s.x, z = s.z, h = s.h, w = s.w, extra = s.extra or i % 3 ~= 0, k = 0.34 }
	local out = V(s.x - CRATER.X, 0, s.z - CRATER.Z)
	two.way, two.at = out, DROP - 1
	two.cut = HIT + 0.05 + out.Magnitude * 0.006
	if out.Magnitude > 9 and i ~= 1 and s.z < 12 and not (s.x < 0 and s.x > -15 and s.z > -15) then
		table.insert(second, two)
	end
end

-- Horizonte encendido y cielo: dos bandas anchas detrás de todo.
local function horizon(z: number, y: number, till: number, tone: Color3, back: Color3): { any }
	return {
		{ kind = "Halo", frame = "stage", world = true, offset = V(0, y, z), width = 640, height = { 230, 260 }, color = back, trans = { 0.25, 0.25 }, till = till },
		{ kind = "Halo", frame = "stage", world = true, offset = V(0, y, z), width = 560, height = { 74, 90 }, color = tone, trans = { 0.3, 0.3 }, till = till },
	}
end
-- Mar de nubes: bancos grandes que se mueven despacio.
local function clouds(center: Vector3, count: number, reach: number, size: number, life: number, a: Color3, b: Color3): { any }
	local rng = Random.new(21)
	local list = {}
	for i = 1, count do
		local angle, r = i * 2.4, reach * math.sqrt(i / count)
		table.insert(list, { kind = "Emit", tier = if i % 3 == 0 then 2 else 1, frame = "stage", offset = center + V(math.cos(angle) * r, rng:NextNumber(-5, 3), math.sin(angle) * r), texture = "TX_Fog_4x4", count = 2, props = {
			Lifetime = range(life * 0.9, life), Speed = range(2, 6), SpreadAngle = ALL, Rotation = range(-180, 180), RotSpeed = range(-6, 6), Size = num(size * 0.85, size, size * 1.15), Transparency = num(0.35, 0.45, 1), Color = col(a, b), LightEmission = 0.05 } })
	end
	return list
end
-- Motas que suben por todo el escenario.
local function motes(center: Vector3, count: number, over: number, speed: number): any
	return { kind = "Emit", frame = "stage", offset = center, over = over, texture = "TX_Ember", count = count, props = { Lifetime = range(1.2, 2.4), Speed = range(speed * 0.4, speed), Drag = 1.2, Acceleration = V(0, 5, 0), SpreadAngle = ALL, Size = num(0, 0.5, 0), Transparency = num(0, 0.1, 1), Color = col(PALE, PINK, VIOLET), LightEmission = 1, Brightness = 2 } }
end
local function lamp(frame: string, tone: Color3, power: number, reach: number, till: number, offset: Vector3): any
	return { kind = "Light", frame = frame, follow = true, offset = offset, color = tone, brightness = { power, power }, range = { reach, reach }, till = till }
end
local function boom(pitch: number): any
	return { kind = "Sound", sound = "SFX_Hit_Heavy", pitch = pitch, volume = 1 }
end
-- El filo avisa: destello en cruz.
local function glint(frame: string, offset: Vector3, size: number, at: number?): { any }
	return {
		{ kind = "Emit", at = at, frame = frame, follow = true, offset = offset, texture = "TX_Flare4", props = { Lifetime = range(0.32), Speed = range(0), RotSpeed = range(160), Size = num(0, size, 0), Transparency = num(0, 0, 0.3), Color = col(WHITE, PINK), LightEmission = 1, Brightness = 4, ZOffset = 2 } },
		{ kind = "Halo", at = at, frame = frame, follow = true, offset = offset, width = { 0, size * 1.6, 0 }, color = { WHITE, PINK }, trans = { 0.2, 0.3, 1 }, dur = 0.34 },
	}
end
local function dust(at: Vector3, count: number, size: number, speed: number, tone: Color3): any
	return { kind = "Emit", frame = "stage", offset = at, texture = "TX_Dust_4x4", count = count, props = { Lifetime = range(0.7, 1.5), Speed = range(speed * 0.4, speed), Drag = 3, SpreadAngle = ALL, Rotation = range(-180, 180), Size = num(size * 0.4, size, size * 1.3), Transparency = num(0.1, 0.35, 1), Color = col(tone, STONE) } }
end
-- Golpe contra piedra: polvo, aro y cascotes.
local function crash(at: Vector3, size: number): { any }
	return {
		dust(at, 16, size, size * 7, PALE),
		{ kind = "Emit", frame = "stage", offset = at, texture = "TX_ShockRing", props = { Lifetime = range(0.3), Speed = range(0), Rotation = range(-180, 180), Size = num(size, size * 5, size * 7), Transparency = num(0, 0.35, 1), Color = col(WHITE, PINK), LightEmission = 0.6 } },
		{ kind = "Debris", frame = "stage", offset = at, count = 16, speed = 46, up = 24, size = 1.2, dur = 1.4, color = STONE },
		{ kind = "Halo", frame = "stage", offset = at, width = { size * 2, size * 5 }, color = { PINK, VIOLET }, trans = { 0.3, 1 }, dur = 0.2 },
		boom(0.7),
	}
end

local WEBS = {}
for i = 0, 7 do
	local a = math.rad(22.5 + i * 45)
	table.insert(WEBS, HUNG + V(math.cos(a) * 44, math.sin(a) * 30, if i % 2 == 0 then -16 else 12))
end

for _, beat in {
	-- 1
	{ at = 0.5, pos = "attacker", layers = glint("attacker", V(0.25, 1.75, -0.8), 2.4) },
	{ at = 1.05, pos = "attacker", layers = glint("blade", V(0, 0, -1), 6) },
	{ at = STOMP, pos = V(1.5, -3, -0.9), camera = { shake = 0.9, roughness = 12, fov = 10, hitstop = 0.1 }, layers = Beats.join({ Kit.ring(PALE, 60, 0.6), Kit.ring(PINK, 84, 0.9, 0.08), dust(V(1.5, -2.5, -1), 10, 3.4, 30, VIOLET) }, {
		{ kind = "Pillars", spots = first, color = STONE, edge = PINK, till = SKY },
		{ kind = "Moon", frame = "stage", offset = V(96, 66, 205), radius = 66, rise = 110, up = 1.25, color = MOON, sea = SEA, corona = PINK, haze = VIOLET, till = FLEE + 0.02 },
		{ kind = "Cracks", branches = 9, nodes = 6, length = 20, width = 0.5, color = { WHITE, PINK, VIOLET }, trans = { 0, 0, 0.3, 1 }, dur = 1.6 },
		{ kind = "Mesh", shape = "TornRing", frame = "ground", dur = 0.7, spin = 60, scale = { 2, 40 }, color = { PINK, VIOLET }, trans = { 0.1, 1 } },
		lamp("attacker", PINK, 7, 32, SKY, V(-4, 5, 6)), lamp("victim", PALE, 5.5, 30, SKY, V(4, 5, 5)),
		boom(0.45), { kind = "Sound", sound = "SFX_Swing_Heavy", pitch = 0.5, volume = 1 },
	}) },
	{ at = STOMP + 0.02, pos = V(0, 0, 0), layers = Beats.join(horizon(230, -3, FLEE + 0.02, PINK, VIOLET), horizon(-250, -3, SKY, PINK, VIOLET), { motes(V(0, 2, -8), 80, 5, 24) }) },
	{ at = CARD - 0.35, pos = "attacker", layers = Beats.join(glint("attacker", V(0.25, 1.75, -0.8), 4, 0.1), { Kit.aura("TX_Wisp", PINK, VIOLET, 26, 0.9, 4) }) },
	-- 2
	{ at = FLEE, pos = "attacker", layers = {
		{ kind = "Moon", frame = "stage", offset = V(-30, 70, -240), radius = 54, color = MOON, sea = SEA, corona = PINK, haze = VIOLET, till = SKY },
		{ kind = "Mesh", shape = "ThinRing", frame = "stage", offset = V(-0.4, 4.2, 0), dur = 0.8, scale = { 2, 6.5, 6.5 }, color = { PINK, VIOLET }, trans = { 0.3, 0.5, 1 } },
	} },
	{ at = CAST - 0.06, pos = "attacker", camera = { fov = 12 }, layers = { Kit.slash(V(-1, 0.8, -2), V(-0.6, 0.5, -27), WHITE, PINK, 0.9, 0.3, { hairs = 2 }), Kit.slash(V(1.2, 0, -2), V(0.8, 0.3, -27), WHITE, VIOLET, 0.9, 0.3, { hairs = 2 }) } },
	{ at = YANK, pos = "victim", camera = { shake = 0.5, roughness = 14, fov = 8 }, layers = { dust(V(0, -2, -27), 16, 5, 34, PALE), Kit.wake("victim", "TX_Dust_4x4", { PALE, STONE }, 24, 0.35, 3.4), { kind = "Sound", sound = "SFX_Swing_Heavy", pitch = 0.6, volume = 1 } } },
	-- 3
	{ at = SPIN, pos = "attacker", layers = {
		Kit.wake("victim", "TX_Wisp", { PALE, PINK, VIOLET }, 70, LOOSE - SPIN, 3.2),
		{ kind = "Emit", frame = "ground", over = LOOSE - SPIN, offset = V(0, 0.5, 0), ring = 5, texture = "TX_Dust_4x4", count = 48, props = { Lifetime = range(0.5, 0.9), Speed = range(18, 40), Drag = 3, EmissionDirection = FRONT, SpreadAngle = Vector2.new(50, 8), Rotation = range(-180, 180), Size = num(2, 5, 7), Transparency = num(0.25, 0.5, 1), Color = col(PALE, STONE) } },
	} },
	{ at = when(225), pos = V(0, 5, 0), layers = {
		{ kind = "Mesh", shape = "ThinRing", frame = "stage", offset = V(0, 5.4, 0), dur = 1.1, scale = { 11, 13.4, 15 }, color = { PALE, PINK, VIOLET }, trans = { 0.5, 0.3, 1 } },
		{ kind = "Mesh", shape = "TornRing", frame = "ground", at = 0.1, dur = 1, spin = 200, scale = { 6, 17 }, color = { PINK, VIOLET }, trans = { 0.4, 1 } },
	} },
	{ at = P1, pos = "victim", camera = { shake = 0.9, roughness = 14, hitstop = 0.06 }, layers = crash(V(0, 2.5, 13), 6) },
	{ at = P2, pos = "victim", camera = { shake = 1, roughness = 14, hitstop = 0.06 }, layers = crash(V(-13, 5, 0), 7) },
	{ at = LOOSE, pos = "attacker", camera = { shake = 0.5, roughness = 13, fov = 14 }, layers = { Kit.wake("victim", "TX_Shard", { WHITE, PINK }, 40, WALL - LOOSE, 1.3), Kit.slash(V(13, 6, 2), V(4, 9, -48), WHITE, PINK, 2.4, 0.5, { arc = 5, hairs = 4, sweep = 0.8 }), { kind = "Sound", sound = "SFX_Swing_Heavy", pitch = 0.7, volume = 1 } } },
	{ at = WALL, pos = V(4, 9, -50), camera = { shake = 1, roughness = 11, hitstop = 0.12, fov = 12 }, layers = Beats.join(crash(V(4, 9, -49.4), 10), {
		{ kind = "Bolt", tier = 2, frame = "stage", offset = V(4, 9, -49.3), count = 9, nodes = 5, jag = 0.12, every = 9, length = 9, width = 0.3, dur = 1.6, color = { WHITE, PINK, VIOLET }, trans = { 0, 0, 0.2, 1 } },
	}) },
	-- 4
	{ at = RUN + 0.04, pos = "attacker", camera = { fov = 10 }, layers = {
		{ kind = "Emit", frame = "blade", follow = true, over = RIP - RUN - 0.2, texture = "TX_Ember", count = 110, props = { Lifetime = range(0.25, 0.6), Speed = range(14, 44), Drag = 1.5, Acceleration = V(0, -40, 0), EmissionDirection = TOP, SpreadAngle = Vector2.new(50, 50), Size = num(0.55, 0), Color = col(WHITE, PINK, BLOOD), LightEmission = 1, Brightness = 3 } },
		Kit.wake("attacker", "TX_Wisp", { PINK, VIOLET }, 46, RIP - RUN - 0.2, 2.6),
	} },
	{ at = REAP, pos = V(6, 3, -25), camera = { shake = 0.7, roughness = 15, hitstop = 0.05 }, layers = {
		Kit.slash(V(-4, 2.4, -25), V(15, 2.2, -25.6), WHITE, PINK, 2.4, 0.5, { arc = 6, lean = 1.5, hairs = 4 }), dust(V(7, 2.4, -25), 12, 5, 26, PALE), boom(1),
	} },
	{ at = RIP, pos = "victim", camera = { shake = 1, roughness = 12, hitstop = 0.1, fov = 14 }, layers = Beats.join(crash(V(4, 9, -50), 11), {
		Kit.slash(V(2, -3, -44), V(4.6, 46, -50), WHITE, PINK, 4.4, 0.6, { arc = -7, hairs = 5, stay = 0.5 }),
		{ kind = "Mesh", shape = "TornRing", frame = "stage", offset = V(4, 13, -50), dur = 0.45, scale = { 2, 17 }, color = { WHITE, PINK }, trans = { 0.1, 1 } },
		Kit.wake("victim", "TX_Glow", { WHITE, PINK }, 22, 0.5, 4),
	}) },
	-- 5
	{ at = SKY - 0.02, pos = CORE, layers = Beats.join(horizon(-300, HIGH - 30, DROP, PINK, VIOLET), clouds(CORE + V(0, -26, -46), 30, 110, 70, 6.8, hex("#d59be0"), hex("#6d3bb0")), {
		{ kind = "Moon", frame = "stage", offset = V(6, HIGH + 8, -260), radius = 84, color = MOON, sea = SEA, corona = PINK, haze = VIOLET, cover = { 0, 0, 0, 0, 0, 0, 0, 0.3, 0.75, 1, 1, 1, 1, 1 }, cut = SNAPS, angle = 62, part = 46, slow = 1.3, till = DROP },
		motes(CORE + V(0, -8, 0), 110, 5.5, 34),
		lamp("attacker", PALE, 5.5, 28, SIEGE, V(-3, 4, 7)), lamp("victim", PINK, 3.4, 26, SIEGE, V(3, 3, 8)),
	}) },
	{ at = SKY, pos = "victim", camera = { fov = 10 }, layers = { Kit.slash(CORE + V(-2, -40, 0), CORE + V(0, 2, 0), WHITE, PINK, 3, 0.6, { arc = 2, hairs = 4 }), dust(CORE + V(0, -14, 0), 10, 14, 60, PALE) } },
	-- 6
	{ at = WEB - 0.05, pos = "victim", camera = { shake = 0.5, roughness = 12 }, layers = {
		{ kind = "Web", frame = "stage", from = WEBS, to = "victim", links = 22, size = 1.3, over = 0.5, snap = 0.12, color = PINK, edge = PALE, till = SNAPS, burst = 0.6 },
		{ kind = "Sound", sound = "SFX_Cristal_Form", pitch = 0.5, volume = 1 },
	} },
	{ at = WEB + 0.3, pos = "attacker", layers = { Kit.gather("blade", WHITE, PINK, 90, TOTAL - WEB - 0.1), { kind = "Sound", sound = "SFX_Swing_Heavy", pitch = 0.4, volume = 1 } } },
	{ at = TOTAL, pos = "attacker", layers = Beats.join(glint("blade", V(0, 0, -1), 13, 0.06), { { kind = "Halo", frame = "stage", offset = V(6, HIGH + 8, -266), width = { 200, 420 }, color = { WHITE, PINK }, trans = { 0.1, 1 }, dur = 0.6 } }) },
	-- 7
	{ at = SIEGE, pos = HUNG, layers = { { kind = "Sound", sound = "SFX_Swing_Heavy", pitch = 1.5, volume = 1 }, lamp("attacker", PALE, 7, 24, DROP, V(-5, 4, 5)) } },
	{ at = SNAPS, pos = "victim", camera = { shake = 1, roughness = 10, fov = 18 }, layers = Beats.join({
		Kit.slash(HUNG + V(34, 18, 0), HUNG + V(-34, -18, 0), WHITE, PINK, 7, 0.9, { arc = 9, lean = 0.6, hairs = 7, sweep = 0.16, stay = 0.7 }),
		Kit.slash(HUNG + V(44, 20, -2), HUNG + V(-44, -25, -2), PALE, BLOOD, 2.4, 1.1, { at = 0.05, arc = 14, lean = 0.6, hairs = 4, sweep = 0.2, stay = 0.6 }),
		{ kind = "Shards", mode = "radial", count = 26, size = 3, burst = 70, dur = 0.9, color = PALE },
		{ kind = "Halo", frame = "impact", width = { 20, 120 }, color = { WHITE, BLOOD }, trans = { 0, 1 }, dur = 0.5 },
		{ kind = "Sound", sound = "SFX_Cristal_Shatter", pitch = 0.5, volume = 1 }, boom(0.4),
	}, Kit.swarm(HUNG, 12, 11, 0.3, WHITE, PINK, 1.1, 8)) },
	-- 8
	{ at = DROP, pos = "victim", layers = Beats.join(horizon(-250, -3, DAWN, BLOOD, VIOLET), {
		{ kind = "Pillars", spots = second, color = STONE, edge = PINK, till = DAWN + 0.3 },
		{ kind = "Moon", frame = "stage", offset = V(10, 86, -250), radius = 54, color = MOON, corona = BLOOD, haze = VIOLET, cover = 1, cut = DROP - 1, angle = 62, part = 30, slow = 0.5, till = DAWN + 0.3, trans = { 0, 0, 0, 0, 0, 1 } },
		Kit.slash(CRATER + V(26, 84, -24), CRATER, { WHITE, PINK }, BLOOD, 5, 0.9, { hairs = 5, sweep = 0.6, stay = 0.4 }),
		Kit.wake("victim", "TX_Glow", { WHITE, PINK, BLOOD }, 46, HIT - DROP, 7), Kit.wake("victim", "TX_Fire_4x4", { PALE, PINK, BLOOD }, 40, HIT - DROP, 6),
		lamp("victim", PINK, 6, 46, HIT, V(0, 2, 4)),
	}) },
	{ at = HIT, pos = CRATER + V(0, -2.5, 0), camera = { shake = 1, roughness = 9, hitstop = 0.14, fov = 20, vignette = 0.5 }, layers = Beats.join(Beats.shock(WHITE, PINK), Beats.rubble(1.5), Beats.smoke(hex("#c9a6dd"), STONE), {
		{ kind = "Cracks", at = 0.02, angular = true, branches = 7, nodes = 5, length = 42, width = 1.1, dur = 2.4, color = { WHITE, PINK, BLOOD }, trans = { 0, 0, 0.2, 1 } },
		{ kind = "Mesh", at = 0.02, shape = "TornRing", frame = "stage", offset = CRATER + V(0, 2, 0), dur = 0.9, spin = 70, scale = { 3, 84 }, color = { WHITE, PINK, VIOLET }, trans = { 0, 0.3, 1 } },
		{ kind = "Mesh", at = 0.06, shape = "ThinRing", frame = "stage", offset = CRATER + V(0, 5, 0), dur = 0.7, scale = { 3, 110 }, color = { WHITE, PALE }, trans = { 0, 1 } },
		{ kind = "Halo", frame = "stage", offset = CRATER, world = true, width = { 26, 9, 2 }, height = { 150, 220, 240 }, color = { WHITE, PINK, BLOOD }, trans = { 0, 0.15, 1 }, dur = 0.8 },
		{ kind = "Halo", frame = "stage", offset = CRATER, width = { 40, 170 }, color = { WHITE, PINK }, trans = { 0, 1 }, dur = 0.45 },
		{ kind = "Light", frame = "stage", offset = CRATER + V(0, 6, 6), color = PINK, brightness = { 9, 5, 0 }, range = { 60, 60 }, dur = 1.6 },
		{ kind = "Orbit", tier = 2, frame = "ground", shape = "Block", count = 16, size = 2.6, radius = { 6, 15, 20 }, rise = { 0, 9, 14 }, spread = 12, turns = 0.2, floor = true, dur = 1.1 },
		boom(0.35), { kind = "Sound", sound = "SFX_Cristal_Shatter", pitch = 0.4, volume = 1 },
	}) },
	{ at = HIT + 0.05, pos = CRATER, layers = { motes(CRATER + V(0, 3, 0), 90, 2.2, 40), lamp("attacker", PINK, 3.6, 24, DAWN, V(-4, 4, 5)) } },
	{ at = LAND, pos = "attacker", camera = { shake = 0.6, roughness = 13, hitstop = 0.05 }, layers = Beats.join(Beats.burst(PALE, PINK, 9), {
		dust(V(0, -2.6, 3), 20, 6, 46, PALE), Kit.ring(PALE, 34, 0.5), { kind = "Cracks", tier = 2, branches = 5, nodes = 3, length = 11, width = 0.3, color = { PALE, PINK, VIOLET }, trans = { 0, 0, 1 }, dur = 1.2 }, boom(0.9),
	}) },
	{ at = LAND + 1.45, pos = "attacker", layers = glint("blade", V(0, 0, -1), 5) },
} :: { any } do
	table.insert(beats, beat)
end

return Stage.finish({
	id = "UL_Guadana", displayName = "Eclipse: Última Siega", weapon = "Guadaña",
	dur = DUR, attacker = me.keys, victim = foe.keys, chains = { L = L, R = R },
	hits = hits, beats = beats, swings = { { at = STOMP, damage = 7 } },
	shots = {
		-- 1
		{ at = 0, from = V(-1.9, 1.2, -5.4), to = V(-1, 1.5, -3.9), look = V(0.1, 1.5, 0), fov = 52, fovTo = 42, sway = 0.03 },
		{ at = 0.78, from = V(4.6, -1.6, -4.4), to = V(5, -2.2, -5), look = V(0.6, 2.4, 0), lookTo = V(0.8, -0.2, 0), fov = 62, roll = -7, rollTo = 3 },
		{ at = STOMP + 0.02, from = V(-3.6, -2.3, -6.4), to = V(-2.9, -2, -14), look = V(0.6, 1, 0), lookTo = V(2, 5.4, 0), fov = 72, fovTo = 66, ease = "InOut" },
		{ at = CARD + 0.02, from = V(-1.6, 0.6, -5), to = V(-1.1, 0.8, -4.2), look = V(0, 1.2, 0), fov = 52, fovTo = 44, roll = 6 },
		-- 2
		{ at = FLEE, from = V(3, 1, -20), to = V(2.6, -1, -29), look = "victim", lookTo = "both", fov = 64, fovTo = 58, sway = 0.08 },
		{ at = 3.55, from = V(3.4, 2.6, 7), via = V(1, 3, -6), to = V(3.6, 1, -20), look = V(0, 2, -10), lookTo = V(0, 0.4, -28), fov = 62, fovTo = 82, ease = "In" },
		{ at = CAST + 0.1, from = V(5.6, 0.6, -22.5), to = V(4.8, 0.2, -23.5), look = V(0, 0.2, -28), fov = 62, fovTo = 52, roll = -5 },
		-- 3
		{ at = YANK - 0.1, from = V(7, 4, 9), to = V(13, 9, 12), look = V(0, 1, -12), lookTo = V(-3, 2, -2), fov = 68, fovTo = 76, ease = "Out" },
		{ at = when(120), from = V(15, -1.6, 15), to = V(17, 0, 17), look = V(-1, 2.5, 5), lookTo = V(-3, 4, 2), orbit = -24, fov = 72, fovTo = 68, ease = "Linear" },
		{ at = when(330), from = V(-21, 2, 14), to = V(-21, 5, 17), look = V(-4, 4, 0), lookTo = V(0, 5, 0), fov = 70, fovTo = 76, roll = -6, orbit = 26, ease = "Linear" },
		{ at = LOOSE - 0.02, from = V(4, 2.4, 10), to = V(3, 1, 5), look = V(8, 5, -14), lookTo = V(4, 8, -50), fov = 78, fovTo = 64, ease = "Out" },
		{ at = WALL - 0.03, from = V(-7, 6, -36), to = V(-5.4, 7, -38.5), look = V(4, 9.4, -50), fov = 70, fovTo = 56, roll = 8, rollTo = 2, ease = "Out" },
		-- 4
		{ at = RUN - 0.16, from = V(3.4, -0.4, -9), to = V(2.4, -0.7, -6.4), rel = "attacker", look = "attacker", lift = V(0, 0.6, 0), fov = 66, fovTo = 78, ease = "Linear" },
		{ at = RUN + 0.3, from = V(-15, 0, -3), to = V(-13.5, -0.4, -5), rel = "attacker", look = "attacker", lift = V(0, 1, -2.5), fov = 50, fovTo = 56, roll = 3, ease = "Linear" },
		{ at = REAP + 0.2, from = V(0.4, 3, 8.5), to = V(0, 2.2, 7), rel = "attacker", look = V(4, 6, -50), fov = 74, fovTo = 84, ease = "Linear" },
		{ at = RIP - 0.2, from = V(13, -1.6, -33), to = V(15, -2.2, -31), look = V(4, 5, -47), lookTo = V(4, 24, -49), fov = 72, fovTo = 82, roll = -6, ease = "InOut" },
		-- 5
		{ at = SKY - 0.01, from = CORE + V(3, -9, 17), to = CORE + V(0, -3, 27), look = CORE + V(0, -3, 0), lookTo = CORE + V(1, 1, 0), fov = 78, fovTo = 66, ease = "Out" },
		{ at = SKY + 0.66, from = CORE + V(-8, 3, 19), to = CORE + V(8, -3, 19.5), look = CORE, fov = 66, roll = -8, rollTo = 8, ease = "Linear" },
		{ at = SKY + 1.16, from = CORE + V(3.5, -12, 13), to = CORE + V(-3.5, -10, 15), look = CORE + V(0, 1, 0), fov = 76, roll = 10, rollTo = -6, ease = "Linear" },
		{ at = SKY + 1.66, from = CORE + V(12, 4, 14), to = CORE + V(-3, 2, 24), look = CORE, fov = 66, fovTo = 60, rollTo = -4, ease = "Linear" },
		-- 6
		{ at = WEB - 0.06, from = CORE + V(-5, -3, 12), to = CORE + V(1, -1, 27), look = HUNG, lookTo = CORE + V(1, 5, -4), fov = 70, fovTo = 58, ease = "Out" },
		{ at = WEB + 0.85, from = HUNG + V(-2.6, -1.3, 6), to = HUNG + V(-1.8, -0.8, 4.8), look = HUNG + V(0, 1, 0), lookTo = HUNG + V(0.4, 1.4, 0), fov = 56, fovTo = 48, roll = -8, sway = 0.05 },
		{ at = TOTAL - 0.28, from = CORE + V(1, -3, 28), to = CORE + V(1, -2, 23), look = CORE + V(1.5, 6, -4), fov = 56, fovTo = 50, ease = "Linear" },
		{ at = TOTAL + 0.08, from = PERCH + V(-4.6, 3.6, -2.6), to = PERCH + V(-3.7, 3.5, -2), look = PERCH + V(0.6, 2.3, 0), fov = 52, fovTo = 44, roll = 8 },
		-- 7
		{ at = SIEGE - 0.13, from = CORE + V(0, 0, 31), to = CORE + V(0, 0, 32), look = CORE + V(0, 4, 0), fov = 52, ease = "Linear" },
		{ at = SIEGE + 0.09, from = BEYOND + V(-3.4, -0.6, 8.6), to = BEYOND + V(-4, -0.9, 9.8), look = BEYOND + V(4.6, 2.4, -10), fov = 58, fovTo = 54, ease = "Linear" },
		{ at = SNAPS - 0.01, from = CORE + V(-2, -7, 30), to = CORE + V(2, -3, 40), look = HUNG + V(3, 3, 0), lookTo = HUNG + V(4, 2, 0), fov = 74, fovTo = 60, ease = "Out" },
		-- 8
		{ at = DROP - 0.03, from = V(-20, -1.6, 20), to = V(-16, -1.9, 16), look = V(8, 34, -24), lookTo = V(0, 1, -14), fov = 76, fovTo = 70, roll = -4, ease = "In" },
		{ at = HIT + 0.1, from = V(-13, 1, 15), to = V(-24, 15, 46), look = V(0, 1, -14), lookTo = V(0, 9, -18), fov = 80, fovTo = 66, ease = "Out" },
		{ at = LAND - 0.14, from = V(3.4, -2.2, 13), to = V(2.6, -1.8, 11), look = V(0, 2, 3), lookTo = V(0, 0.8, 3), fov = 66, fovTo = 58, ease = "Out" },
		{ at = LAND + 0.9, from = V(3.6, 0.2, 9.6), to = V(-3.4, 0.9, 13), look = V(0, 0.8, 2), lookTo = V(0, 1.2, 0), fov = 54, fovTo = 60, sway = 0.04 },
	},
	screen = {
		{ kind = "Dim", at = 0.7, dur = STOMP - 0.7, amount = { 0, 0.35 } },
		{ kind = "Dim", at = STOMP, dur = SKY - STOMP, amount = { 0.5, 0.42, 0.42 } },
		{ kind = "Void", at = STOMP, dur = SKY - STOMP, color = { hex("#3a1560"), hex("#2c1250"), hex("#3a1560") }, dist = 520 },
		{ kind = "Grade", at = STOMP, dur = SKY - STOMP, brightness = 0.02, contrast = 0.1, saturation = 0.12, tint = hex("#f3e2ff") },
		{ kind = "Card", flash = true, at = CARD - 0.3, dur = 0.3, text = "蝕", color = PINK, back = BLACK },
		{ kind = "Lines", at = CAST - 0.1, dur = 0.26, color = PALE, trans = { 0.35, 1 } },
		{ kind = "Lines", at = LOOSE, dur = 0.4, color = PALE, trans = { 0.3, 1 } },
		{ kind = "Lines", at = RUN + 0.02, dur = 0.34, color = PALE, trans = { 0.4, 0.8 } },
		{ kind = "Fill", at = SKY - 0.14, dur = 0.34, color = WHITE, trans = { 1, 0, 1 } },
		{ kind = "Dim", at = SKY, dur = TOTAL - SKY, amount = { 0.3, 0.3, 0.3, 0.62 } },
		{ kind = "Void", at = SKY, dur = SIEGE - SKY, color = { hex("#54207f"), hex("#54207f"), hex("#4a1a70"), hex("#2a0d45"), hex("#150523") }, dist = 520 },
		{ kind = "Grade", at = SKY, dur = SIEGE - SKY, brightness = 0.02, contrast = 0.12, saturation = 0.1, tint = hex("#ffe6f6") },
		{ kind = "Dim", at = TOTAL, dur = DROP - TOTAL, amount = 0.66 },
		{ kind = "Void", at = SIEGE, dur = SNAPS - SIEGE, color = BLACK, dist = 520 },
		{ kind = "Void", at = SNAPS, dur = DROP - SNAPS, color = { hex("#6b1040"), hex("#3a0f4a") }, dist = 520 },
		-- El tajo: negro, línea, claro y otra vez negro. Después, nada.
		{ kind = "Void", flash = true, at = SIEGE - 0.06, dur = 0.06, color = BLACK, dist = 2, attacker = PALE, victim = PALE },
		{ kind = "Slit", at = SIEGE, dur = 0.34, color = WHITE, angle = -27, thick = { 0.05, 0.012, 0.004, 0 }, reach = { 0.4, 1, 1, 1 } },
		{ kind = "Void", flash = true, at = SIEGE, dur = 0.07, color = PALE, dist = 2, attacker = BLACK, victim = BLACK },
		{ kind = "Grade", at = SIEGE + 0.07, dur = SNAPS - SIEGE - 0.07, contrast = 0.2, saturation = -0.75 },
		{ kind = "Void", flash = true, at = SNAPS - 0.03, dur = 0.06, color = BLOOD, dist = 2, attacker = BLACK, victim = BLACK },
		{ kind = "Lines", at = SNAPS + 0.03, dur = 0.3, color = WHITE, trans = { 0.1, 1 } },
		{ kind = "Fill", at = DROP - 0.1, dur = 0.2, color = BLACK, trans = { 1, 0, 1 } },
		{ kind = "Dim", at = DROP, dur = DAWN - DROP, amount = 0.45 },
		{ kind = "Dim", at = DAWN, dur = 0.9, amount = { 0.45, 0 } },
		{ kind = "Void", at = DROP, dur = DAWN - DROP, color = { hex("#4a1236"), hex("#35124e") }, dist = 520 },
		{ kind = "Void", at = DAWN, dur = 0.9, color = { hex("#35124e"), hex("#d98bb5") }, trans = { 0, 1 }, dist = 520 },
		{ kind = "Grade", at = DROP, dur = DAWN - DROP, brightness = 0.02, contrast = 0.1, saturation = 0.12, tint = hex("#ffe4f4") },
	},
}, { "#fff0fa", "#ff5aa4", "#1a0730", "#b9a3cc" }, {})
