--!strict
-- CAÍDA DEL DIOS (Sombra, segunda). Referencia: video 3, 5:13-5:27. La patea hasta el
-- cielo, rebota entre rocas flotantes dejando filos negros y rojos, y baja como un meteoro.

local Beats = require(script.Parent.Parent.Beats)
local C = require(script.Parent.Parent.Curves)
local Impact = require(script.Parent.Parent.Impact)
local Kit = require(script.Parent.Parent.UltKit)
local num, col, hex, range = C.num, C.col, C.hex, C.range
local V = Vector3.new

local WHITE, BLACK, INK = hex("#ffffff"), hex("#000000"), hex("#0a0510")
local RED, BLOOD = hex("#ff2430"), hex("#8c0713")
local MATTE = Enum.Material.SmoothPlastic
local SKY = V(0, 48, -14)
local RIP, LEAP, START, STARE, DIVE, FALL = 0.75, 1.35, 1.9, 4.45, 5.05, 5.6

local function gore(size: number): { any }
	return Beats.join(Beats.burst(BLACK, BLOOD, size * 1.25), Beats.burst(RED, BLOOD, size), {
		{ kind = "Mesh", shape = "TornRing", rot = V(80, 0, 0), dur = 0.3, spin = 140, scale = { 1, size * 0.5 }, color = { BLACK, RED }, material = MATTE, trans = { 0, 1 } },
		{ kind = "Emit", texture = "TX_Tear", count = 10, props = { Lifetime = range(0.25, 0.5), Speed = range(20, 50), Drag = 4, SpreadAngle = Vector2.new(180, 180), Rotation = range(-180, 180), Size = num(3, 5, 1), Transparency = num(0, 0.2, 1), Color = col(RED, INK) } },
		Kit.lamp("impact", RED, { 8, 0 }, { 26, 32 }, 0.35),
		{ kind = "Sound", sound = "SFX_Hit_Heavy", pitch = 0.8, volume = 1 },
		{ kind = "Sound", sound = "SFX_Sombra_Tear", pitch = 1.2, volume = 0.7 },
	})
end

local me, foe = Kit.actor(), Kit.actor(true)
local beats = {}
local F, B = Kit.F, Kit.B
local FOE = V(0, 0, -6)
Kit.act(me, 0, V(0, 0, 0), Kit.IDLE)
-- Se escurre a un lado y aparece detrás.
Kit.sprint(me, 0.24, 0.42, V(8, 0, -6), { coil = 0.17, face = V(14, 0, -11) })
Kit.act(me, 0.47, V(7.4, 0, -9.4), F.PUSH_L, "Linear", { face = V(-4, 0, -14) })
Kit.act(me, 0.54, V(3, 0, -12.6), F.STRIDE, "Linear", { face = V(-8, 0, -13) })
Kit.act(me, RIP - 0.08, V(0.4, 0, -10.4), B.SWEEP.load, "Out", { face = FOE })
Kit.act(me, RIP + 0.015, V(0, 0, -8.2), B.SWEEP.hit, "In")
Kit.act(me, RIP + 0.09, V(0, 0, -8.2), B.SWEEP.follow, "Out")
Kit.act(me, 1.08, V(0, 0, -8.6), Kit.mix(B.SWEEP.follow, B.SWEEP.hit, 0.35), "InOut")
Kit.act(me, LEAP - 0.02, V(0, 0, -9), Kit.with(F.SQUAT, { HD = V(64, 0, 0) }), "InOut")
Kit.act(me, LEAP + 0.09, V(0, 5, -9), F.LAUNCH, "In")
Kit.act(foe, 0, FOE, Kit.IDLE)
Kit.act(foe, 0.24, FOE, F.STANCE, "Out")
Kit.act(foe, 0.5, FOE, Kit.with(F.GUARD, { HD = V(0, 66, 0) }), "Out")
Kit.reel(foe, RIP, F.SNAP, FOE + V(0, 1.6, 0.4), { spin = V(-24, 0, 0) })
Kit.act(foe, 1.2, SKY:Lerp(FOE, 0.45), F.FOLD, "Out", { spin = V(-200, 0, 30) })
Kit.act(foe, START, SKY, F.LIMP, "Out", { spin = V(-420, 0, 60) })

-- Rebotes de roca en roca, siempre atravesándola.
local STOPS = { V(-20, 6, 8), V(18, -5, -12), V(-15, 12, -14), V(20, 9, 10), V(-4, -12, 18), V(8, 16, -18), V(-22, -3, -4), V(21, 2, 3), V(-10, 14, 14), V(6, -10, -20), V(0, 12, 12) }
local hops, hits = {}, { { at = RIP, damage = 5 } }
local t = START
for i, stop in STOPS do
	t += (STARE - START) / #STOPS * (1.3 - 0.6 * i / #STOPS)
	table.insert(hops, { t, SKY + stop, if i % 2 == 0 then B.BACKHAND else B.CLEAVE })
	Kit.act(foe, t - 0.02, SKY + stop * -0.18, ({ F.SNAP, F.REEL, F.FOLD, F.THROWN, F.REEL_L })[i % 5 + 1], "Out", { spin = V(-420 - 100 * i, 130 * i, 60) })
	table.insert(hits, { at = t - 0.08, damage = 1 })
end
for _, beat in Kit.cross(me, hops, function(from, to, i)
	return { pos = "victim", camera = { shake = 0.55, roughness = 15, hitstop = 0.025 }, layers = Beats.join(gore(9 + i * 0.5), {
		-- Tajo de tinta con el filo rojo, y el sol de púas donde se impulsó.
		Kit.slash(from, to, BLACK, RED, 2.6, 0.5, { arc = if i % 2 == 0 then 7 else -7, lean = i, hairs = 6, ink = true }),
		Kit.slash(from:Lerp(to, 0.2), from:Lerp(to, 0.85) + V(0, 2, 0), WHITE, RED, 0.6, 0.35, { arc = 4, hairs = 2 }),
		{ kind = "Mesh", shape = "Ball", frame = "stage", offset = from, dur = 0.22, scale = { 2.4, 1.6 }, material = MATTE, color = BLACK, trans = { 0, 0 } },
		{ kind = "Emit", frame = "stage", offset = from, texture = "TX_Impact_Spiky", count = 2, props = { Lifetime = range(0.16, 0.24), Speed = range(0), Rotation = range(-180, 180), Size = num(9, 14, 10), Transparency = num(0, 0, 1), Color = col(WHITE, RED), Brightness = 4, LightEmission = 1 } },

		Kit.ghost(INK, 0.4),
		{ kind = "Emit", frame = "attacker", texture = "TX_Dust_4x4", count = 5, props = { Lifetime = range(0.4, 0.7), Speed = range(6, 14), Drag = 3, SpreadAngle = Vector2.new(180, 180), Rotation = range(-180, 180), Size = num(3, 7, 8), Transparency = num(0.2, 0.5, 1), Color = col(hex("#7d747c"), hex("#2b262c")) } },
	}) }
end) do
	table.insert(beats, beat)
end
Kit.act(me, STARE + 0.15, SKY + V(0, 13, 5), Kit.with(F.RAISE, { HD = V(-22, 0, 0) }), "Out", { face = SKY + V(0, 0, -9) })
Kit.act(me, DIVE - 0.14, SKY + V(0, 14, 5), Kit.mix(B.KICK.load, F.RAISE, 0.12), "InOut")
Kit.act(me, DIVE, SKY + V(0, 14.4, 5), B.KICK.load, "Linear")
Kit.act(me, DIVE + 0.12, SKY + V(0, 9, 4.2), F.DIVE, "In")
Kit.act(me, FALL, V(0, 1.2, -9), Kit.mix(F.DIVE, B.KICK.hit, 0.25), "In")
Kit.act(me, FALL + 0.16, V(0, 0, -7.6), F.LANDING, "Out")
Kit.act(me, 6.3, V(0, 0, -7), F.KNEEL, "InOut")
Kit.act(me, 7.3, V(0, 0, -7), Kit.with(F.KNEEL, { HD = V(30, 0, 0) }), "Linear")
Kit.act(me, 7.62, V(0, 0, -3.6), F.STANCE, "InOut")
Kit.rest(me, 8)
Kit.act(foe, DIVE, SKY, F.LIMP, "Out", { spin = V(-1700, 1440, 0) })
Kit.act(foe, FALL, V(0, 0, -11), F.FLAT, "In", { spin = V(-1800, 1440, 0) })
Kit.act(foe, 7.3, V(0, 0, -11), F.FLAT, "Linear")
Kit.act(foe, 7.68, V(0, 0, -8), F.KNEEL, "InOut")
Kit.rest(foe, 8.1)
table.insert(hits, { at = FALL + 0.03, damage = 32 })

for _, beat in {
	{ at = 0.25, pos = "attacker", layers = Beats.join(Kit.line(V(0, 0, 0), V(9, 0, -6), RED, 1.4, 0.35, BLACK), Kit.line(V(9, 0, -6), V(1, 0, -13), RED, 1.4, 0.4, BLACK), { Kit.ghost(INK, 0.5), { kind = "Sound", sound = "SFX_Swing_Heavy", pitch = 1.2, volume = 0.9 } }) },
	{ at = 0.42, pos = "attacker", layers = { Kit.ghost(BLOOD, 0.4) } },
	{ at = RIP, camera = { shake = 0.9, roughness = 13, hitstop = 0.09, fov = 10 }, layers = Beats.join(gore(18), Beats.shock(RED, hex("#5a4a50")), Beats.rubble(1), {
		{ kind = "Spikes", count = 12, radius = 4.5, size = 7, lean = 30, hold = 0.8, color = { BLACK, BLOOD }, material = MATTE, trans = 0 },
	}) },
	{ at = RIP + 0.05, layers = { Kit.wake("victim", "TX_Tear", { RED, INK }, 34, 1, 5) } },
	{ at = LEAP, pos = "attacker", camera = { shake = 0.8, roughness = 11 }, layers = Beats.join(Beats.shock(RED, hex("#5a4a50")), Beats.smoke(hex("#6b5a62"), hex("#231c22")), { { kind = "Crater", count = 12, radius = 5, size = 2.2, hold = 2 }, Kit.ghost(INK) }) },
	-- Las rocas del cielo.
	{ at = LEAP + 0.1, pos = SKY, layers = {
		{ kind = "Orbit", frame = "impact", count = 14, floor = true, size = 5, radius = { 30, 24, 22, 22, 22 }, rise = { -42, -26, -22, -22, -21 }, spread = 12, turns = 0.18, dur = DIVE - LEAP, fling = 40 },
		{ kind = "Orbit", tier = 2, frame = "impact", count = 26, floor = true, size = 1.8, radius = { 24, 20, 20 }, rise = { -40, -12, -10 }, spread = 24, turns = 0.6, dur = DIVE - LEAP, fling = 70 },
		{ kind = "Light", offset = V(0, 6, 14), color = hex("#ffd9d9"), brightness = { 0, 5, 5, 5 }, range = { 50, 50 }, dur = DIVE - LEAP },
	} },
	{ at = STARE, pos = "attacker", layers = {
		Kit.gather("attacker", RED, BLOOD, 60, 0.55),
		{ kind = "Bolt", frame = "attacker", count = 6, inner = 1.5, length = 9, width = 0.35, dur = 0.65, color = { RED, WHITE }, trans = { 0, 0 } },
		{ kind = "Sound", sound = "SFX_Sombra_Implode", pitch = 1, volume = 1 },
	} },
	{ at = DIVE, pos = "attacker", camera = { shake = 0.7, roughness = 14, fov = 14 }, layers = Beats.join(Beats.burst(RED, BLOOD, 24), Kit.line(SKY + V(0, 20, 8), V(0, -3, -10), { RED, BLOOD }, 2.2, 0.75, BLACK), {
		Kit.wake("attacker", "TX_Fire_4x4", { hex("#ffd0c0"), RED, BLOOD }, 60, 0.55, 6), Kit.ghost(INK, 0.5),
		{ kind = "Sound", sound = "SFX_Swing_Heavy", pitch = 0.6, volume = 1 },
	}) },
	{ at = FALL, pos = V(0, -1, -11), camera = { shake = 1, roughness = 8, fov = 18, hitstop = 0.1 }, layers = Beats.join(gore(30), Beats.shock(WHITE, hex("#4a3a42")), Beats.rubble(1.3), Beats.smoke(hex("#4d3f48"), hex("#130c12")), {
		Kit.dome("ground", { WHITE, WHITE, RED }, { 2, 16, 21 }, 0.65, { 0, 0.35, 1 }),
		-- Corona de astillas blancas alrededor del cráter.
		{ kind = "Spikes", count = 26, radius = 12, size = 8, lean = 36, hold = 0.35, material = Enum.Material.Neon, color = WHITE, trans = 0 },
		{ kind = "Spikes", at = 0.05, count = 16, radius = 6, size = 9, lean = 22, hold = 1, color = { BLACK, BLOOD }, material = MATTE, trans = 0 },
		{ kind = "Mesh", shape = "ThinRing", frame = "ground", offset = V(0, 6, 0), dur = 0.7, scale = { 6, 34 }, color = { WHITE, RED }, trans = { 0, 1 } },
		{ kind = "Cracks", at = 0.03, branches = 11, nodes = 6, length = 30, width = 1.1, dur = 2.6, color = { WHITE, RED, BLOOD }, trans = { 0, 0, 0.1, 1 } },
		{ kind = "Decal", texture = "TX_Decal_Scorch", scale = { 24, 40 }, color = INK, dur = 3 },
		{ kind = "Sound", sound = "SFX_Hit_Heavy", pitch = 0.35, volume = 1 },
	}) },
	{ at = FALL + 0.6, pos = V(0, 0, -9), layers = { Kit.aura("TX_Wisp", RED, INK, 34, 1.3, 4), Kit.lamp("attacker", RED, { 4, 3, 0 }, { 24, 24 }, 1.7) } },
} :: { any } do
	table.insert(beats, beat)
end

return Impact.finish({
	id = "SombraII",
	displayName = "Caída del Dios",
	dur = 8.2,
	hits = hits,
	attacker = me.keys,
	victim = foe.keys,
	shots = {
		{ at = 0, from = V(-9, 1.4, 4), to = V(-10, 0.6, 1), look = V(1, 0.4, -6), fov = 66, fovTo = 60 },
		{ at = RIP - 0.05, from = V(-7, -2, -12), to = V(-9, -1.6, -16), look = V(0, 1, -7), lookTo = "victim", fov = 70, fovTo = 78, roll = 6 },
		{ at = LEAP - 0.05, from = V(5, -1, 10), to = V(8, 2, 16), rel = "attacker", look = "attacker", fov = 76, fovTo = 80 },
		{ at = START + 0.1, from = V(30, 4, 26), to = V(-6, 10, 36), rel = SKY, look = "both", fov = 66, fovTo = 60, ease = "Linear" },
		{ at = 3.2, from = V(6, 3, 12), to = V(-6, 4, 13), rel = "attacker", look = "both", fov = 78, fovTo = 72, ease = "Linear" },
		{ at = STARE, from = V(1.6, -1, -7), to = V(0.8, -0.8, -5), rel = "attacker", look = "attacker", lift = V(0, 0.8, 0), fov = 54, fovTo = 44, roll = -8 },
		{ at = DIVE, from = V(7, 4, 12), to = V(10, 9, 16), rel = "attacker", look = "attacker", lift = V(0, -3, 0), fov = 78, fovTo = 86, ease = "Linear" },
		{ at = FALL, from = V(3, 1, 22), to = V(5, 4, 30), look = V(0, 4, -11), fov = 80, fovTo = 72, ease = "Out" },
		{ at = 7.2, from = V(5, 3, 11), look = V(0, 1, -4), fov = 66 },
	},
	screen = {
		{ kind = "Dim", at = 0.15, dur = 1.2, amount = { 0, 0.4 } },
		{ kind = "Void", at = RIP + 0.02, dur = 0.1, color = RED, dist = 2, attacker = BLACK, victim = BLACK },
		{ kind = "Lines", at = RIP + 0.02, dur = 0.1, color = BLACK },
		{ kind = "Dim", at = LEAP, dur = STARE - LEAP, amount = 0.4 },
		{ kind = "Void", at = STARE, dur = DIVE - STARE, color = { hex("#2a0206"), hex("#6e0710") }, dist = 60 },
		{ kind = "Dim", at = STARE, dur = DIVE - STARE, amount = 0.6 },
		{ kind = "Lines", at = DIVE + 0.1, dur = FALL - DIVE - 0.1, color = RED, trans = { 0.6, 0.2 } },
		{ kind = "Void", at = FALL, dur = 0.1, color = BLACK, dist = 2, attacker = WHITE, victim = RED },
		{ kind = "Dim", at = FALL + 0.1, dur = 1.8, amount = { 0.6, 0.4, 0.25, 0 } },
	},
	beats = beats,
}, {
	palette = { light = WHITE, color = RED, dark = INK, dust = INK },
	charge = { { 1, LEAP } },
	kicks = { 0.24, LEAP },
	runs = { { 0.28, 0.58 } },
	frames = { RIP + 0.02 },
})
