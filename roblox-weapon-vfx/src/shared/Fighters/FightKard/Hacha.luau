--!strict
-- HACHA · LEÑADOR CIEGO. Lanza el hacha, que atraviesa al rival y da la vuelta por detrás; él
-- llega antes que ella con una patada voladora, la recoge en carrera, gira como un molino y parte el suelo.

local Beats = require(script.Parent.Parent.Parent.Beats)
local C = require(script.Parent.Parent.Parent.Curves)
local Impact = require(script.Parent.Parent.Parent.Impact)
local Kit = require(script.Parent.Parent.Parent.UltKit)
local Marks = require(script.Parent.Marks)
local hex = C.hex
local V = Vector3.new
local F, B = Kit.F, Kit.B

local WHITE, FLAME, EMBER, STONE = hex("#fff6e6"), hex("#ff9a2e"), hex("#b83208"), hex("#8c7f76")
local THROW, PASS, KICK, BACK, CATCH, LIFT, FALL = 0.46, 0.6, 1.16, 1.34, 1.56, 2.72, 3.72

local me, foe = Kit.actor(), Kit.actor(true)
local beats: { any } = {}
local hits: { any } = { { at = PASS, damage = 5 }, { at = KICK, damage = 5 }, { at = BACK, damage = 4 } }

-- Se enrosca del todo y la suelta de costado.
Kit.act(me, 0, V(0, 0, 0), F.READY)
Kit.act(me, 0.14, V(0, 0, 0.3), Kit.mix(B.CLEAVE.load, B.CLEAVE.hit, 0.12), "Out")
Kit.act(me, THROW - 0.09, V(0, 0, 0.6), B.CLEAVE.load, "Linear")
Kit.act(me, THROW + 0.015, V(0, 0, -0.6), B.CLEAVE.hit, "In")
Kit.act(me, THROW + 0.1, V(0, 0, -0.9), B.CLEAVE.follow, "Out")
-- Sale detrás del hacha y salta con los dos pies por delante.
Kit.sprint(me, 0.76, 1, V(0, 0, -6), { coil = 0.68, back = 0.2 })
Kit.act(me, KICK - 0.07, V(0, 1.6, -7.5), B.KICK.load, "Linear")
Kit.act(me, KICK + 0.015, V(0, 2.2, -9), B.KICK.hit, "In")
Kit.act(me, KICK + 0.12, V(0, 2, -9.6), B.KICK.follow, "Out")
-- Cae y levanta la mano: el hacha vuelve y le arrastra el brazo.
Kit.act(me, 1.44, V(0, 0, -9), F.LANDING, "In")
Kit.act(me, CATCH - 0.02, V(0, 0, -9), Kit.with(F.READY, { RA = V(128, 0, 14), RE = V(12, 0, 0) }), "Out")
Kit.act(me, CATCH + 0.12, V(0, 0, -8.6), B.SWING.load, "Out")

Kit.act(foe, 0, V(0, 0, -6), F.GUARD)
Kit.act(foe, THROW, V(0, 0, -6.2), F.GUARD, "InOut")
Kit.reel(foe, PASS, F.REEL, V(0, 0, -8.2))
Kit.act(foe, 0.95, V(0.3, 0, -10.6), F.SNAP, "InOut")
Kit.reel(foe, KICK, F.FOLD, V(0, 1.2, -12), { moving = true })
Kit.act(foe, BACK - 0.02, V(0, 3.2, -18), F.THROWN, "Out", { spin = V(-20, 0, 0) })
Kit.reel(foe, BACK, F.SNAP, V(0, 3.2, -16.4), { spin = V(-10, 20, 0), moving = true })
Kit.act(foe, 1.72, V(0, 0.4, -12.6), F.LIMP, "In", { spin = V(0, 40, 0) })

-- Molino: tres vueltas y media avanzando, y en cada una el hacha lo alcanza.
local turns, from, to = 3, 1.74, 2.5
local LOW, HIGH = Kit.mix(F.WHIRL, F.WHIRL2, -0.3), Kit.mix(F.WHIRL, F.WHIRL2, 1.3) -- abajo encogido, arriba estirado
for i = 1, turns * 4 do
	local k = i / (turns * 4)
	Kit.act(me, from + (to - from) * k ^ 0.85, V(0, 0, -8.6 - 5.4 * k), if i % 2 == 0 then LOW else HIGH, "Linear", { turn = 90 })
end
for i = 1, turns do
	local at = from + (to - from) * ((i - 0.15) / turns) ^ 0.85
	Kit.reel(foe, at, ({ F.REEL, F.SNAP, F.REEL_L })[i], V((i % 2 - 0.5) * 1.2, 0.5 + i * 0.5, -11.7 - 1.9 * i), { spin = V(-20 * i, 40 + 130 * i, 10), moving = true })
	table.insert(hits, { at = at, damage = 4 })
	table.insert(beats, { at = at, camera = { shake = 0.5, roughness = 14, hitstop = 0.03 }, layers = Beats.join(
		Marks.wedge(V(5, 0, -10 - 1.9 * i), V(-5, 0.6, -11 - 1.9 * i), FLAME, EMBER, 2.8, -4.5), { Marks.sound("SFX_Swing_Heavy", 0.8 + 0.1 * i), Marks.sound("SFX_Hit_Heavy", 1.1) }
	) })
end
-- La última vuelta rasca el suelo y lo sube.
Kit.act(me, LIFT - 0.1, V(0, 0, -14.3), B.GOLF.load, "Linear", { turn = 0, face = V(0, 0, -30) })
Kit.act(me, LIFT + 0.015, V(0, 0, -15.4), B.GOLF.hit, "In")
Kit.act(me, LIFT + 0.1, V(0, 0, -15.6), B.GOLF.follow, "Out")
Kit.act(me, 2.98, V(0, 0, -15.6), F.COIL, "InOut")
Kit.act(me, 3.1, V(0, 6, -16), F.LAUNCH, "In")
Kit.act(me, 3.4, V(0, 17, -16.6), Kit.mix(B.CHOP.load, F.TUCK, 0.4), "Out", { spin = V(-360, 0, 0) })
Kit.act(me, FALL - 0.11, V(0, 18, -16.8), B.CHOP.load, "InOut")
Kit.act(me, FALL + 0.015, V(0, 0, -16.6), B.CHOP.hit, "In")
Kit.act(me, FALL + 0.1, V(0, 0, -16.6), B.CHOP.follow, "Out")
Kit.act(me, FALL + 0.5, V(0, 0, -16.4), B.CHOP.hit, "InOut")
Kit.act(me, FALL + 0.95, V(0, 0, -8), F.SHOULDER, "InOut")
Kit.rest(me, FALL + 1.5)

Kit.reel(foe, LIFT, F.FOLD, V(0, 2.4, -18.6), { spin = V(0, 360, 0), moving = true })
Kit.act(foe, 3.1, V(0, 12, -19.4), F.THROWN, "Out", { spin = V(170, 360, 0) })
Kit.act(foe, FALL - 0.06, V(0, 14.4, -19.6), F.LIMP, "Out", { spin = V(330, 360, 0) })
Kit.act(foe, FALL + 0.05, V(0, 0, -19.8), F.FLAT, "In", { spin = V(360, 360, 0) })
Kit.act(foe, FALL + 0.6, V(0, 0, -19.8), F.FLAT, "Linear")
Kit.act(foe, FALL + 1.15, V(0, 0, -7), F.KNEEL, "InOut")
Kit.rest(foe, FALL + 1.52)
table.insert(hits, { at = LIFT, damage = 6 })
table.insert(hits, { at = FALL + 0.03, damage = 26 })

for _, beat in {
	{ at = THROW, pos = "attacker", camera = { shake = 0.5, roughness = 13, fov = 6 }, layers = Beats.join(Marks.wedge(V(4, 0, -1), V(-4, 0.5, -2), FLAME, EMBER, 2.4, -3.5), { Marks.trail(FLAME, EMBER, 60, CATCH - THROW, 3.4), Marks.sound("SFX_Swing_Heavy", 0.6, 1) }) },
	{ at = PASS, camera = { shake = 0.6, roughness = 14, hitstop = 0.05 }, layers = Beats.join(Marks.wedge(V(3, 2, -5), V(-3, -1, -7.5), FLAME, EMBER, 2, -2), Kit.line(V(0, 0.4, -5), V(0, 0.4, -27), { WHITE, FLAME }, 1, 0.5), { Marks.sound("SFX_Hit_Heavy", 1) }) },
	{ at = KICK, camera = { shake = 0.8, roughness = 12, hitstop = 0.06, fov = 9 }, layers = Beats.join(Beats.burst(WHITE, FLAME, 15), Kit.rays(V(0, 2, -8), V(0, 3, -19), 7, 1.8, { WHITE, FLAME }, 0.6, 0.12), { Marks.sound("SFX_Hit_Heavy", 0.8) }) },
	{ at = CATCH, pos = "attacker", camera = { shake = 0.5, roughness = 14 }, layers = { Kit.ring(FLAME, 18, 0.3), Kit.glow("weapon", WHITE, FLAME, C.num(5, 2), 0.16), Marks.sound("SFX_Oro_Impact", 1.2) } },
	{ at = from, pos = "attacker", layers = { Kit.wake("attacker", "TX_Dust_4x4", { STONE, STONE }, 26, to - from, 4.5), Marks.trail(FLAME, EMBER, 44, to - from, 3),
		{ kind = "Orbit", frame = "attacker", offset = V(0, -2.6, 0), count = 12, floor = true, size = 0.8, radius = { 5, 7 }, rise = { 0, 3 }, spread = 3, turns = 1.6, dur = to - from, fling = 30 } } },
	{ at = LIFT, camera = { shake = 0.9, roughness = 11, hitstop = 0.07, fov = 8 }, layers = Beats.join(Marks.wedge(V(1, -2.6, -14), V(0, 9, -20), FLAME, EMBER, 4, 5, 1.57), { Marks.updraft(FLAME, 22), { kind = "Crater", count = 10, radius = 4, size = 2, hold = 1.6 }, { kind = "Debris", floor = true, count = 16, speed = 16, up = 76, size = 1.5, dur = 1.6, ring = 2 }, Marks.sound("SFX_Hit_Heavy", 0.7) }) },
	{ at = FALL + 0.015, pos = V(0, 0, -19), camera = { shake = 1, roughness = 8, fov = 18, hitstop = 0.12 }, layers = Beats.join(
		Marks.wedge(V(0, 20, -15), V(0, -2.6, -22), FLAME, EMBER, 8, 7, 1.57), Marks.ground(1.35, FLAME, EMBER), Beats.smoke(hex("#e3d3c4"), STONE), Beats.shock(WHITE, STONE),
		{ { kind = "Ridge", count = 15, length = 46, spread = 13, size = 4.6, hold = 1.5 }, Kit.slash(V(0, -2.7, -18), V(0, -2.7, -76), WHITE, FLAME, 4.5, 1.1, { sweep = 0.16, stay = 0.5 }), Marks.sound("SFX_Hit_Heavy", 0.4, 1), Marks.sound("SFX_Magma_Burst", 0.8) }
	) },
} :: { any } do
	table.insert(beats, beat)
end
table.sort(hits, function(a: any, b: any)
	return a.at < b.at
end)

return Impact.finish({
	id = "FK_Hacha", displayName = "Leñador Ciego", weapon = "Hacha", glow = FLAME, cooldown = 10, snap = 1.15,
	throws = { { at = THROW + 0.01, land = 1, to = V(0, 1, -30), back = 1.06, catch = CATCH, spin = 4.5 } },
	dur = FALL + 1.55, hits = hits, attacker = me.keys, victim = foe.keys,
	shots = {
		{ at = 0, from = V(5.5, 0.2, 4), to = V(7, 0.8, 3), look = V(0, 0, -1.5), lookTo = V(0, 0, -5), fov = 64, fovTo = 60 },
		{ at = 0.66, from = V(11, 1.5, 0), to = V(12, 1, -8), look = V(0, 0, -7), lookTo = V(0, 1, -12), fov = 66, fovTo = 68, ease = "Linear" },
		{ at = CATCH - 0.12, from = V(7, 2.5, -2), to = V(10.5, 5, -7), look = "both", fov = 70, fovTo = 64 },
		{ at = LIFT - 0.06, from = V(9, -1.8, -8), to = V(10, -1, -9), look = "both", fov = 72, fovTo = 82 },
		{ at = FALL - 0.1, from = V(14, 3, -7), to = V(17, 8, -2), look = V(0, 3, -19), lookTo = V(0, 0, -24), fov = 78, fovTo = 66, ease = "Out" },
		{ at = FALL + 0.85, from = V(8, 1, 3), to = V(7, 0.5, 4), look = V(0, 0, -3), fov = 62 },
	},
	screen = { { kind = "Fill", flash = true, at = FALL + 0.1, dur = 0.16, color = FLAME, trans = { 0.5, 1 } } },
	beats = beats,
}, {
	clear = true, palette = { light = WHITE, color = FLAME, dark = hex("#3a1206"), dust = STONE },
	charge = { { 0.05, THROW - 0.05 } }, kicks = { 0.76, 2.98 }, runs = { { 0.78, 1.1 } }, frames = { FALL + 0.015 },
})
