--!strict
-- DAGA · MANO TRAMPOSA. Zigzaguea, se cuela por debajo de las piernas, le apuñala la espalda, sale
-- con una voltereta lanzándole la daga y vuelve a por ella: dieciséis puñaladas y un zigzag final.

local Beats = require(script.Parent.Parent.Parent.Beats)
local C = require(script.Parent.Parent.Parent.Curves)
local Impact = require(script.Parent.Parent.Parent.Impact)
local Kit = require(script.Parent.Parent.Parent.UltKit)
local Marks = require(script.Parent.Marks)
local hex = C.hex
local V = Vector3.new
local F, B = Kit.F, Kit.B

local WHITE, PINK, WINE, STONE = hex("#ffffff"), hex("#ff3f86"), hex("#6d0f3a"), hex("#8f8790")
local TRIP, FLIP, STICK, GRAB, END = 0.72, 1.72, 2.02, 2.4, 4.12

local me, foe = Kit.actor(), Kit.actor(true)
local beats: { any }, hits: { any } = {}, { { at = TRIP, damage = 4 } }

-- Dos fintas a los lados y se tira a los pies.
Kit.act(me, 0, V(0, 0, 0), F.COIL_L)
Kit.act(me, 0.13, V(0, 0, 0.5), F.COIL, "Out", { face = V(4, 0, -3) })
Kit.act(me, 0.2, V(1, 0, -0.1), F.PUSH, "In")
Kit.act(me, 0.32, V(4.4, 0, -2), Kit.with(F.SKID, { RT = F.SKID.RT + V(0, 0, 16) }), "Linear", { face = V(0, 0, -6) })
Kit.act(me, 0.39, V(3.4, 0, -2.3), F.PUSH_L, "In", { face = V(-3, 0, -3) })
Kit.act(me, 0.51, V(-2.6, 0, -2.8), Kit.with(F.SKID_L, { RT = F.SKID_L.RT + V(0, 0, -16) }), "Linear", { face = V(0, 0, -6) })
Kit.act(me, 0.6, V(-1.4, 0, -3.6), F.SLIDE, "In", { face = V(0, 0, -9) })
Kit.act(me, TRIP, V(0, 0, -6), F.SLIDE, "Linear", { face = V(0.6, 0, -12) })
Kit.act(me, 0.88, V(0.4, 0, -10), Kit.mix(F.SLIDE, F.SKID, 0.5), "Out", { turn = 90 })
-- Se levanta girando y le salta a la espalda.
Kit.act(me, 0.98, V(0.3, 0, -10.4), F.SQUAT, "Out", { face = V(0, 0, -6) })
Kit.act(me, 1.1, V(0, 2.6, -8.4), B.FANG.load, "In", { face = V(0, 0, 0) })

Kit.act(foe, 0, V(0, 0, -6), F.GUARD)
Kit.act(foe, 0.3, V(0, 0, -6.1), Kit.with(F.GUARD, { HD = V(0, -34, 0) }), "Out")
Kit.act(foe, 0.5, V(0, 0, -6), Kit.with(F.GUARD, { HD = V(0, 36, 0) }), "Out")
Kit.reel(foe, TRIP, F.REEL, V(0, 0.7, -5.8), { spin = V(-24, 0, 0) })
Kit.act(foe, 1, V(0, 0, -5.9), F.KNEEL, "In", { spin = V(0, 0, 0) })

-- Tres colmillos colgado de la espalda.
for i = 1, 3 do
	local at = 1.06 + i * 0.16
	Kit.act(me, at - 0.06, V(0.3 * (i % 2), 2.5, -8.2), if i % 2 == 1 then B.FANG.load else B.RIP.load, "Out")
	Kit.act(me, at + 0.01, V(0, 2.1, -7.9), if i % 2 == 1 then B.FANG.hit else B.RIP.hit, "In")
	Kit.reel(foe, at, if i % 2 == 1 then F.SNAP else F.REEL, V(0, 0, -5.9 + i * 0.3), { moving = true })
	table.insert(hits, { at = at, damage = 3 })
	table.insert(beats, { at = at, camera = { shake = 0.35, roughness = 16 }, layers = Beats.join(Marks.zigzag(V(0, 1, -6.6), 2.6, PINK, WINE, 0.8), Marks.cards("victim", WHITE, PINK, 6, 20), { Marks.sound("SFX_Hit", 1.1 + i * 0.12) }) })
end
-- Patada contra la espalda y mortal hacia atrás; suelta la daga boca abajo.
Kit.act(me, FLIP - 0.06, V(0, 2.3, -8), F.PERCH, "Out")
Kit.act(me, FLIP + 0.06, V(0, 5, -10), F.LAUNCH, "In")
Kit.act(me, FLIP + 0.18, V(0, 7.4, -13), Kit.mix(F.TUCK, B.FANG.load, 0.4), "Linear", { spin = V(190, 0, 0) })
Kit.act(me, STICK - 0.08, V(0, 6.2, -15.6), B.FANG.hit, "Linear", { spin = V(300, 0, 0) })
Kit.act(me, 2.14, V(0, 0, -18), F.LANDING, "In", { spin = V(360, 0, 0) })

Kit.reel(foe, FLIP, F.FOLD, V(0, 0, -3.6))
Kit.act(foe, STICK - 0.02, V(0, 0, -3), F.GUARD_L, "InOut", { turn = 180 })
Kit.reel(foe, STICK, F.SNAP, V(0, 0, -2.2))
Kit.act(foe, GRAB - 0.03, V(0, 0, -2), F.REEL_L, "InOut")
table.insert(hits, { at = FLIP, damage = 3 })
table.insert(hits, { at = STICK, damage = 4 })

-- Vuelve corriendo, la arranca y no para.
Kit.sprint(me, 2.2, GRAB - 0.04, V(0, 0, -5), { face = V(0, 0, 0) })
local STABS = { B.STAB, B.RIP, B.FANG, B.RIP }
local HURT = { F.FOLD, F.REEL_L, F.SNAP, F.REEL }
local z, at = -5, GRAB
for i = 1, 16 do
	local len = 0.105 - i * 0.0022
	local blow = STABS[(i - 1) % 4 + 1]
	z += 0.5
	local x = math.sin(i * 2.1) * 0.9
	Kit.act(me, at + len * 0.35, V(x, 0, z - 0.2), Kit.mix(blow.load, blow.hit, 0.25), "Linear", { face = V(0, 0, z + 9) })
	Kit.act(me, at + len * 0.8, V(x * 0.6, 0, z + 0.1), Kit.mix(blow.hit, blow.follow, 0.25), "Linear")
	Kit.act(foe, at + len * 0.95, V(math.sin(i * 1.7) * 0.25, 0, z + 2.9), Kit.mix(F.GUARD_L, HURT[(i - 1) % 4 + 1], 0.8), "Linear", { turn = if i % 2 == 0 then 12 else -12 })
	at += len
	if i % 2 == 0 then
		table.insert(hits, { at = at, damage = 1 })
	end
	table.insert(beats, { at = at - len * 0.2, camera = { shake = 0.22 + i * 0.012, roughness = 18 }, layers = Beats.join(
		Marks.zigzag(V(x * 0.5, 0.4 + math.sin(i * 1.3) * 0.9, z + 2), 1.7 + i * 0.1, if i % 3 == 0 then WHITE else PINK, WINE, 0.6),
		if i % 3 == 0 then Marks.cards("victim", WHITE, PINK, 6, 26) else {}, { Marks.sound(if i % 2 == 0 then "SFX_Hit" else "SFX_Swing", 1 + i * 0.035, 0.7) }
	) })
end
-- Lo rodea agachado, pasa de largo y se queda de espaldas.
Kit.act(me, at + 0.1, V(2.4, 0, z + 1), F.COIL, "Out", { face = V(0, 0, z + 12) })
Kit.act(me, END - 0.13, V(1.9, 0, z + 0.7), Kit.over(B.RIP.load, F.COIL), "Linear")
Kit.act(me, END, V(0.6, 0, z + 5.5), B.RIP.hit, "In")
Kit.act(me, END + 0.1, V(0, 0, z + 9), B.RIP.follow, "Out")
Kit.act(me, END + 0.38, V(0, 0, z + 9.4), Kit.mix(B.RIP.follow, F.SKID, 0.4), "InOut")
Kit.act(me, END + 0.8, V(0, 0, 4), F.FLICK, "InOut", { face = V(0, 0, -6) })
Kit.rest(me, END + 1.4)

Kit.act(foe, END - 0.03, V(0, 0, z + 3.2), F.SPENT, "InOut")
Kit.act(foe, END + 0.2, V(0, 0.3, z + 3.2), Kit.mix(F.SNAP, F.SPENT, 0.5), "InOut")
Kit.reel(foe, END + 0.24, F.SNAP, V(0, 2.8, z + 2.6), { turn = 90, spin = V(40, 0, 0) })
Kit.act(foe, END + 0.52, V(0, 2.8, -2), F.LIMP, "Out", { turn = 90, spin = V(64, 0, 0) })
Kit.act(foe, END + 0.72, V(0, 0, -4), F.FLAT, "In", { spin = V(0, 0, 0) })
Kit.act(foe, END + 0.95, V(0, 0, -4), F.FLAT, "Linear")
Kit.act(foe, END + 1.18, V(0, 0, -5.6), F.KNEEL, "InOut")
Kit.rest(foe, END + 1.45)
table.insert(hits, { at = END + 0.24, damage = 19 })

for _, beat in {
	{ at = TRIP, camera = { shake = 0.5, roughness = 14, hitstop = 0.05 }, layers = Beats.join({ Kit.slash(V(4, -2.2, -5), V(-4, -2, -6.4), WHITE, PINK, 1.3, 0.35, { arc = -2, sweep = 0.14 }), Marks.sound("SFX_Swing", 1.2) }, Marks.cards("victim", WHITE, PINK, 8, 24)) },
	{ at = 0.56, pos = "attacker", layers = { Kit.wake("attacker", "TX_Dust_4x4", { STONE, STONE }, 16, 0.3, 3.4) } },
	{ at = FLIP, camera = { shake = 0.6, roughness = 13, fov = 6, hitstop = 0.04 }, layers = Beats.join(Beats.burst(WHITE, PINK, 11), Marks.cards("victim", WHITE, PINK, 14, 34), { Marks.sound("SFX_Hit_Heavy", 1.1) }) },
	{ at = STICK - 0.13, pos = "attacker", layers = Beats.join(Kit.line(V(0, 6.4, -15), V(0, 0.4, -3), { WHITE, PINK }, 0.9, 0.3), { Marks.sound("SFX_Swing", 1.5) }) },
	{ at = STICK, camera = { shake = 0.6, roughness = 15, hitstop = 0.07 }, layers = Beats.join(Beats.burst(WHITE, PINK, 12), { Marks.sound("SFX_Hit_Heavy", 1.2) }) },
	{ at = END, pos = "attacker", camera = { shake = 0.3, roughness = 12, fov = -6 }, layers = { Kit.ghost(PINK, 0.4), Marks.sound("SFX_Swing_Heavy", 1.3) } },
	-- El zigzag aparece cuando ya ha pasado.
	{ at = END + 0.24, camera = { shake = 1, roughness = 10, fov = 14, hitstop = 0.1 }, layers = Beats.join(Marks.zigzag(V(0, 2, z + 2.6), 13, PINK, WINE, 3.6), Marks.cards("victim", WHITE, PINK, 44, 74), Marks.ground(0.85, PINK, WINE), Beats.strokes(WHITE, PINK, 6, 0.25), { Marks.sound("SFX_Hit_Heavy", 0.6, 1), Marks.sound("SFX_Cristal_Shatter", 1.1) }) },
} :: { any } do
	table.insert(beats, beat)
end
table.sort(hits, function(a: any, b: any)
	return a.at < b.at
end)

return Impact.finish({
	id = "FK_Daga", displayName = "Mano Tramposa", weapon = "Daga", glow = PINK, cooldown = 8, snap = 1.45,
	swings = { { at = END, damage = 19 } },
	throws = { { at = STICK - 0.13, land = STICK, to = V(0, 0.5, -3.3), catch = GRAB } },
	dur = END + 1.5, hits = hits, attacker = me.keys, victim = foe.keys,
	shots = {
		{ at = 0, from = V(6, 1.5, 6), to = V(5, -1.4, 2), look = V(0, -0.5, -3), lookTo = V(0, -1, -6), fov = 66, fovTo = 62 },
		{ at = 0.84, from = V(-6.5, 1.5, -12), to = V(-6, 2.2, -11), look = V(0, 0.6, -7), lookTo = V(0, 1.2, -7), fov = 62, fovTo = 58 },
		{ at = FLIP - 0.05, from = V(12, 2, -2), to = V(12, 1, -5), look = V(0, 2, -9), lookTo = V(0, 1, -9), fov = 70, fovTo = 72 },
		{ at = GRAB - 0.05, from = V(7.5, 1.5, -3), to = V(7, 1, 4), look = V(0, 0, -3), lookTo = V(0, 0, z + 2), fov = 62, fovTo = 58, ease = "Linear" },
		{ at = at + 0.06, from = V(-7, -1, z + 8), to = V(-8, 0, z + 12), look = V(0, 0, z + 3), lookTo = V(0, 1, z + 4), fov = 64, fovTo = 74 },
		{ at = END + 0.6, from = V(-8, 2, 3), to = V(-7, 1, 4), look = V(0, 0, -2), fov = 64 },
	},
	screen = {
		{ kind = "Dim", at = END - 0.05, dur = 0.3, amount = { 0.6, 0.6, 0 } },
		{ kind = "Fill", flash = true, at = END + 0.33, dur = 0.16, color = PINK, trans = { 0.5, 1 } },
	},
	beats = beats,
}, {
	clear = true, palette = { light = WHITE, color = PINK, dark = hex("#2b0718"), dust = STONE },
	charge = { { at, END - 0.12 } }, kicks = { 0.16, 2.2, END - 0.1 }, runs = { { 0.2, 0.6 }, { 2.22, GRAB } }, frames = { END + 0.24 },
})
