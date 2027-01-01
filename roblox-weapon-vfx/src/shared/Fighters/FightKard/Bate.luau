--!strict
-- BATE · CABRILLAS. Le quita los pies, le da de abajo arriba, de revés y otra vez arriba como quien
-- pelotea solo, y a la caída lo manda a ras de suelo: rebota tres veces como una piedra en el agua.

local Beats = require(script.Parent.Parent.Parent.Beats)
local C = require(script.Parent.Parent.Parent.Curves)
local Impact = require(script.Parent.Parent.Parent.Impact)
local Kit = require(script.Parent.Parent.Parent.UltKit)
local Marks = require(script.Parent.Marks)
local hex = C.hex
local V = Vector3.new

local F, B = Kit.F, Kit.B
local WHITE, SKYB, RED, STONE = hex("#ffffff"), hex("#57b6ff"), hex("#ff4636"), hex("#a39a8c")
local FEET, ONE, TWO, THREE, HOMER = 0.58, 0.86, 1.34, 1.9, 2.86
local SKIPS = { { 3.06, -24 }, { 3.28, -39 }, { 3.5, -52 } }

local me, foe = Kit.actor(), Kit.actor(true)
local beats: { any } = {}

Kit.act(me, 0, V(0, 0, 0), F.SHOULDER)
Kit.sprint(me, 0.26, 0.42, V(0, 0, -2.5), { coil = 0.17, back = 0.4 })
Kit.blow(me, FEET, B.REAP, V(0, 0, -2.5), V(0, 0, -3)) -- a los tobillos
Kit.act(me, ONE - 0.085, V(0, 0, -2.9), B.BACKSWING.load, "InOut")
Kit.act(me, ONE + 0.015, V(0, 0, -3.3), Kit.mix(B.BACKSWING.hit, B.GOLF.hit, 0.3), "In")
Kit.act(me, ONE + 0.1, V(0, 0, -3.4), Kit.with(B.BACKSWING.follow, { HD = V(40, 0, 0) }), "Out")
-- Pelotea: con giro entero, y luego por debajo.
Kit.act(me, 1.08, V(0, 0, -3.6), Kit.with(F.READY, { HD = V(44, 0, 0) }), "InOut")
Kit.act(me, TWO - 0.14, V(0, 0, -3.8), B.SWING.load, "InOut", { turn = 150 })
Kit.act(me, TWO + 0.015, V(0, 0, -4.1), B.SWING.hit, "In", { turn = 210 })
Kit.act(me, TWO + 0.1, V(0, 0, -4.2), B.SWING.follow, "Out")
Kit.act(me, 1.56, V(0, 0, -4.3), Kit.with(F.BRAKE, { HD = V(42, 0, 0) }), "InOut")
Kit.act(me, THREE - 0.17, V(0, 0, -4.4), Kit.mix(B.GOLF.load, B.GOLF.hit, 0.14), "InOut")
Kit.act(me, THREE - 0.085, V(0, 0, -4.4), B.GOLF.load, "Linear")
Kit.act(me, THREE + 0.015, V(0, 0, -5), B.GOLF.hit, "In")
Kit.act(me, THREE + 0.1, V(0, 0, -5.1), B.GOLF.follow, "Out")
-- Se coloca, levanta la pierna y espera a que baje.
Kit.act(me, 2.22, V(0, 0, -5), Kit.with(F.READY, { HD = V(46, 0, 0) }), "InOut")
Kit.act(me, 2.46, V(0, 0, -4.8), Kit.mix(B.SWING.load, B.SWING.hit, 0.1), "Out")
Kit.act(me, HOMER - 0.1, V(0, 0, -4.4), B.SWING.load, "Linear")
Kit.act(me, HOMER + 0.015, V(0, 0, -5.6), B.SWING.hit, "In")
Kit.act(me, HOMER + 0.1, V(0, 0, -5.8), B.SWING.follow, "Out")
Kit.act(me, HOMER + 0.26, V(0, 0, -5.8), Kit.mix(F.WHIRL, F.WHIRL2, 1.2), "Out", { turn = 200 }) -- el golpe le da la vuelta
Kit.act(me, HOMER + 0.44, V(0, 0, -5.6), F.BRAKE, "Out", { turn = 160 })
-- Suelta el bate por encima del hombro y lo recoge sin mirar.
Kit.act(me, 3.5, V(0, 0, -5.4), Kit.with(B.UPPER.follow, { HD = V(6, 0, 0) }), "Out")
Kit.act(me, 3.74, V(0, 0, -5), F.TAUNT, "InOut")
Kit.act(me, 4.2, V(0, 0, -3.4), Kit.with(F.TAUNT, { RA = V(96, 0, 20), RE = V(20, 0, 0) }), "InOut")
Kit.act(me, 4.42, V(0, 0, -2.4), F.SHOULDER, "Out")
Kit.rest(me, 4.95)

Kit.act(foe, 0, V(0, 0, -6), F.GUARD)
Kit.act(foe, 0.45, V(0, 0, -6), F.GUARD, "InOut")
Kit.reel(foe, FEET, F.LIMP, V(0, 0.9, -6.4), { spin = V(10, 0, 62) })
Kit.act(foe, ONE - 0.03, V(0, 1.2, -6.6), F.THROWN, "Linear", { spin = V(-10, 0, 96) })
Kit.reel(foe, ONE, F.FOLD, V(0, 2.6, -7), { spin = V(-40, 0, 90), moving = true })
Kit.act(foe, 1.1, V(0, 7.4, -7.6), F.THROWN, "Out", { spin = V(-190, 40, 60) })
Kit.act(foe, TWO - 0.02, V(0, 1.8, -7.4), F.LIMP, "In", { spin = V(-330, 60, 20) })
Kit.reel(foe, TWO, F.SNAP, V(0, 3, -7.8), { spin = V(-320, 90, 0), moving = true })
Kit.act(foe, 1.64, V(0, 9.4, -8.2), F.THROWN, "Out", { spin = V(-180, 230, 0) })
Kit.act(foe, THREE - 0.02, V(0, 1.4, -8), F.LIMP, "In", { spin = V(-30, 340, 0) })
Kit.reel(foe, THREE, F.FOLD, V(0, 3.4, -8.3), { spin = V(20, 360, 0), moving = true })
Kit.act(foe, 2.36, V(0, 15, -8.6), F.THROWN, "Out", { spin = V(200, 360, 0) })
Kit.act(foe, HOMER - 0.02, V(0, 0.9, -8.9), F.LIMP, "In", { spin = V(372, 360, 0) })
Kit.reel(foe, HOMER, F.FOLD, V(0, 0.9, -11), { spin = V(360, 360, 0), moving = true })
-- Cabrillas: toca, rebota más bajo, toca, rebota y se clava.
local low = HOMER + 0.05
for i, skip in SKIPS do
	local at, z = skip[1], skip[2]
	local before = if i == 1 then -11 else SKIPS[i - 1][2]
	if i > 1 then
		Kit.act(foe, (low + at) / 2, V(0, 3.4 - i * 0.7, (before + z) / 2), F.THROWN, "Out", { spin = V(360 + i * 360 - 540, 360, 0) })
	end
	Kit.act(foe, at, V(0, 0, z), if i < 3 then F.LIMP else F.FLAT, if i == 1 then "Linear" else "In", { spin = V(360 * i, 360, 0) })
	low = at
	table.insert(beats, { at = at, pos = V(0, 0, z), camera = { shake = 0.6 + i * 0.13, roughness = 12 }, layers = Beats.join(
		if i == 3 then Marks.ground(1.35, SKYB, RED) else { { kind = "Crater", count = 8, radius = 3 + i, size = 1.7 + i * 0.3, tilt = 38, hold = 1.3 }, { kind = "Debris", floor = true, count = 9, speed = 34, up = 44, size = 1, dur = 1.1, ring = 2 } }, { Kit.ring(WHITE, 24 + i * 12, 0.4), Kit.slash(V(0, -2.7, before), V(0, -2.7, z), WHITE, SKYB, 1.5, 0.7, { sweep = 0.14, stay = 0.5 }), Marks.sound("SFX_Hit_Heavy", 1.1 - i * 0.18, 1) }
	) })
end
Kit.act(foe, 3.66, V(0, 0, -57), F.FLAT, "Out")
Kit.act(foe, 3.9, V(0, 0, -57), F.FLAT, "Linear")
Kit.act(foe, 3.92, V(0, 0, -9), F.SPENT, "Linear", { spin = V(1080, 360, 0) }) -- corte de cámara
Kit.act(foe, 4.45, V(0, 0, -7.6), F.KNEEL, "InOut")
Kit.rest(foe, 4.97)

local function bonk(at: number, size: number, from: Vector3, to: Vector3, pitch: number)
	table.insert(beats, { at = at, camera = { shake = 0.6, roughness = 14, hitstop = 0.055, fov = 6 }, layers = Beats.join(Marks.dry(SKYB, RED, size), { Kit.slash(from, to, WHITE, SKYB, 1.6, 0.3, { arc = -2.5, sweep = 0.14 }), Marks.sound("SFX_Hit_Heavy", pitch), Marks.sound("SFX_Oro_Impact", pitch + 0.5, 0.6) }) })
end
bonk(FEET, 8, V(4, -2.2, -4), V(-4, -2, -5.5), 1.2)
bonk(ONE, 10, V(-4, -1, -5), V(4, 2, -6.5), 1.1)
bonk(TWO, 12, V(5, 0.5, -5.5), V(-5, 2, -7), 1)
bonk(THREE, 14, V(1, -2.6, -6), V(0, 6, -9), 0.9)
for _, beat in {
	{ at = ONE + 0.03, layers = Beats.join(Kit.line(V(0, 1, -7), V(0, 8, -7.6), { WHITE, SKYB }, 1, 0.35), { Marks.updraft(SKYB, 8) }) },
	{ at = TWO + 0.03, layers = Beats.join(Kit.line(V(0, 1, -7.6), V(0, 10, -8.2), { WHITE, SKYB }, 1.2, 0.35), { Marks.updraft(SKYB, 10) }) },
	{ at = THREE + 0.03, layers = Beats.join(Kit.line(V(0, 1, -8), V(0, 17, -8.6), { WHITE, SKYB }, 1.8, 0.45), { Marks.updraft(SKYB, 18), { kind = "Crater", count = 9, radius = 3.2, size = 1.6, hold = 1.3 } }) },
	{ at = 2.5, pos = "attacker", camera = { shake = 0.2, roughness = 16, fov = -7 }, layers = { Kit.glow("blade", WHITE, SKYB, C.num(1, 5, 7), 0.34, { follow = true }), Marks.sound("SFX_Oro_Chime", 0.9) } },
	{ at = HOMER, camera = { shake = 1, roughness = 9, fov = 18, hitstop = 0.16 }, layers = Beats.join(Marks.dry(SKYB, RED, 34), Marks.air(SKYB, RED, 20), Kit.line(V(0, 0.5, -8), V(0, -0.5, -58), { WHITE, SKYB }, 4, 0.6), Kit.rays(V(0, 1, -8), V(0, 0, -54), 12, 2.6, { WHITE, SKYB, RED }, 0.9, 0.16), {
		{ kind = "Crater", count = 12, radius = 5, size = 2.3, hold = 1.5 }, Kit.slash(V(8, 1, -5), V(-8, 1.5, -7), WHITE, RED, 4, 0.45, { arc = -6, sweep = 0.14 }), Marks.sound("SFX_Hit_Heavy", 0.5, 1), Marks.sound("SFX_Oro_Impact", 0.7, 1) }) },
	{ at = 3.52, pos = V(0, 0, -56), camera = { shake = 1, roughness = 8, fov = 10 }, layers = Beats.join(Beats.smoke(hex("#ece4d6"), STONE), Beats.shock(WHITE, STONE), Beats.burst(WHITE, SKYB, 30), { Marks.sound("SFX_Hit_Heavy", 0.4, 1) }) },
	{ at = 4.38, pos = "attacker", layers = { Kit.glow("weapon", WHITE, SKYB, C.num(4, 1), 0.16), Marks.sound("SFX_Hit", 1.6, 0.6) } },
} :: { any } do
	table.insert(beats, beat)
end

return Impact.finish({
	id = "FK_Bate", displayName = "Cabrillas", weapon = "Bate", glow = SKYB, cooldown = 9, snap = 1.2,
	throws = { { at = 3.5, land = 3.94, to = V(1.2, 7.5, -4.4), catch = 4.38, spin = 2.3, tilt = 90 } },
	dur = 5, hits = {
		{ at = FEET, damage = 4 }, { at = ONE, damage = 5 }, { at = TWO, damage = 5 }, { at = THREE, damage = 6 }, { at = HOMER, damage = 20 },
		{ at = SKIPS[1][1], damage = 3 }, { at = SKIPS[2][1], damage = 3 }, { at = SKIPS[3][1], damage = 4 },
	}, attacker = me.keys, victim = foe.keys,
	shots = {
		{ at = 0, from = V(6.5, 0, 1), to = V(7, -1.4, -2), look = V(0, 0, -2), lookTo = V(0, -0.6, -4.8), fov = 62, fovTo = 58 },
		{ at = ONE - 0.06, from = V(9.5, -1.6, -1), to = V(10.5, -1, -3), look = V(0, 1.6, -5.5), lookTo = V(0, 3, -6), fov = 68, fovTo = 74 },
		{ at = 1.56, from = V(-10, -1.4, -1.5), to = V(-11, -1.6, -3), look = V(0, 2.4, -6.2), lookTo = V(0, 4.6, -7), fov = 72, fovTo = 78 },
		{ at = 2.4, from = V(5.4, -0.4, -9), to = V(4.6, -0.2, -8.6), look = V(0, 0.4, -5), lookTo = V(0, 0.4, -5.2), fov = 64, fovTo = 54 },
		{ at = HOMER - 0.03, from = V(9, 1.4, 2), to = V(11, 2.6, -1), look = V(0, 0.2, -7), lookTo = V(0, 0.2, -14), fov = 72, fovTo = 78, ease = "Out" },
		{ at = HOMER + 0.12, from = V(15, 5, -10), to = V(19, 9, -40), look = V(0, 0, -20), lookTo = V(0, 0, -54), fov = 74, fovTo = 70, ease = "Linear" },
		{ at = 3.72, from = V(5.5, -0.6, -9.5), to = V(6, 0, -7.5), look = V(0, 1.6, -4.6), lookTo = V(0, 0.6, -3), fov = 66, fovTo = 60 },
	},
	screen = { { kind = "Fill", flash = true, at = HOMER + 0.08, dur = 0.16, color = SKYB, trans = { 0.45, 1 } } },
	beats = beats,
}, {
	clear = true, palette = { light = WHITE, color = SKYB, dark = hex("#3a0a08"), dust = STONE },
	charge = { { 2.4, HOMER - 0.1 } }, kicks = { 0.26, HOMER - 0.02 }, runs = { { 0.28, 0.48 } }, frames = { HOMER },
})
