--!strict
-- CORTE RELÁMPAGO (Escarcha, segunda). Referencia: video 4, 3:16-3:23. Cruza a la víctima
-- por debajo, una esfera de tajos la envuelve, vuelve girando y el tiempo se para antes del corte final.

local Beats = require(script.Parent.Parent.Beats)
local C = require(script.Parent.Parent.Curves)
local Impact = require(script.Parent.Parent.Impact)
local Kit = require(script.Parent.Parent.UltKit)
local num, col, hex, range = C.num, C.col, C.hex, C.range
local V = Vector3.new

local WHITE, FROST, TEAL, DEEP, BLACK = hex("#ffffff"), hex("#dff4ff"), hex("#7fd4ea"), hex("#2f8fc0"), hex("#000000")
local FOE = V(0, 0, -6)
local GO, SWIRL, LEAP, FREEZE, SNAP = 0.55, 0.85, 1.85, 2.75, 4
local ORANGE, PINK, GOLD, BLUE = hex("#ff9a3c"), hex("#ff5fd0"), hex("#ffe86b"), hex("#3f7bff")

local me, foe = Kit.actor(), Kit.actor(true)
local beats: { any } = {}
local F, B = Kit.F, Kit.B

Kit.act(me, 0, V(0, 0, 0), Kit.IDLE)
Kit.act(me, 0.26, V(0, 0, 1.6), Kit.over(B.IAI.load, Kit.mix(F.COIL_L, F.PUSH_L, 0.15)), "Out")
Kit.act(me, GO, V(0, 0, 2.1), Kit.over(B.IAI.load, F.COIL_L), "Linear")
Kit.act(foe, 0, FOE, Kit.IDLE)
Kit.act(foe, 0.4, FOE, F.GUARD, "Out")
-- Pasa por debajo, casi tumbado: el tajo sale al cruzarla y el cuerpo sigue de largo.
Kit.act(me, GO + 0.08, V(1.6, 0, -2.6), Kit.over(B.IAI.load, F.PUSH_L), "In")
Kit.act(me, GO + 0.17, V(2, 0, -8), B.IAI.hit, "Linear")
Kit.act(me, GO + 0.26, V(0.8, 0, -13), Kit.mix(B.IAI.hit, B.IAI.follow, 0.7), "Linear")
Kit.act(me, SWIRL + 0.06, V(0, 0, -16), B.IAI.follow, "Out", { face = V(0, 0, -40) })
-- De espaldas, bajo, mientras los tajos la envuelven.
Kit.act(me, 1.2, V(0, 0, -16.6), Kit.mix(B.IAI.follow, B.IAI.hit, 0.22), "InOut")
Kit.act(me, 1.62, V(0, 0, -16.8), B.IAI.follow, "InOut")
Kit.reel(foe, GO + 0.13, F.FOLD, FOE + V(0, 0, 0))
local hits: { any } = { { at = GO + 0.15, damage = 3 } }
for i = 1, 8 do
	local s = if i % 2 == 0 then 1 else -1
	local shape = ({ Kit.mix(F.REEL, F.SNAP, 0.35), F.SNAP, Kit.mix(F.REEL_L, F.SNAP, 0.35), F.FOLD })[i % 4 + 1]
	Kit.act(foe, SWIRL + 0.115 * i + 0.02, FOE + V(0.5 * s, 0.25 * i, 0), shape, "Out", { spin = V(0, 0, 8 * s) })
	table.insert(hits, { at = SWIRL + 0.115 * i, damage = 1 })
end
-- Vuelve girando por el aire y la parte en diagonal.
Kit.act(me, LEAP - 0.06, V(0, 0, -16.5), F.SQUAT, "InOut", { face = FOE })
Kit.act(me, LEAP + 0.16, V(1, 5.5, -12.4), B.PLUNGE.load, "Out", { face = FOE, turn = 360 })
Kit.act(me, LEAP + 0.3, V(0.8, 1.4, -9), B.PLUNGE.hit, "In")
Kit.act(me, LEAP + 0.36, V(0.6, 1, -8.6), B.CLEAVE.load, "Out")
Kit.reel(foe, LEAP + 0.27, F.SNAP, FOE + V(0, 2.2, 0), { spin = V(10, 0, 0), moving = true })
Kit.act(foe, LEAP + 0.36, FOE + V(0, 1.6, 0.6), Kit.mix(F.SNAP, F.FOLD, 0.4), "Out", { spin = V(0, 0, 0) })
table.insert(hits, { at = LEAP + 0.29, damage = 4 })
-- Cuatro cruces más, cada uno con su tajo.
local STOPS = { V(9, 0, 3), V(-12, 1, -14), V(11, 3, -13), V(-1, 0, -1) }
local hops = {}
for i, stop in STOPS do
	local at = LEAP + 0.32 + 0.12 * i
	local s = if i % 2 == 0 then 1 else -1
	table.insert(hops, { at, stop, if s > 0 then B.BACKHAND else B.CLEAVE })
	Kit.act(foe, at, FOE + V(1.1 * s, 1.4 + 0.25 * i, 0), Kit.mix(if s > 0 then F.REEL else F.REEL_L, F.SNAP, 0.4), "Out", { spin = V(6 * s, 8 * s, 10 * s) })
	table.insert(hits, { at = at - 0.05, damage = 1 })
end
for _, beat in Kit.cross(me, hops, function(from, to, i)
	local s = if i % 2 == 0 then 1 else -1
	return { pos = "victim", camera = { shake = 0.5, roughness = 16, hitstop = 0.02 }, layers = Beats.join(Beats.burst(WHITE, TEAL, 8 + i), {
		Kit.slash(from + (from - to) * 0.3, to + (to - from) * 0.3, WHITE, ({ TEAL, BLUE })[i % 2 + 1], 1.5, 0.5, { arc = 5 * s, hairs = 4 }),
		Kit.ghost(TEAL, 0.35),
		{ kind = "Sound", sound = "SFX_Swing", pitch = 1.1 + 0.05 * i, volume = 0.9 }, { kind = "Sound", sound = "SFX_Hit", pitch = 1 + 0.05 * i, volume = 0.8 },
	}) }
end) do
	table.insert(beats, beat)
end
-- Congelados: de pie, piernas abiertas, envaina despacio.
Kit.act(me, FREEZE, V(0, 0, 1.5), B.IAI.follow, "Out", { face = V(0, 0, 30) })
Kit.act(me, FREEZE + 0.34, V(0, 0, 1.8), Kit.mix(B.IAI.follow, F.VICTORY, 0.4), "InOut")
Kit.act(me, SNAP - 0.4, V(0, 0, 2), Kit.mix(F.SHEATHE, F.VICTORY, 0.14), "InOut")
Kit.act(me, SNAP - 0.06, V(0, 0, 2), Kit.mix(F.VICTORY, F.SHEATHE, 0.95), "Linear")
Kit.act(me, SNAP + 0.02, V(0, 0, 2), Kit.mix(F.VICTORY, F.SHEATHE, 1.14), "In") -- clic
Kit.act(me, SNAP + 0.4, V(0, 0, 2), F.SHEATHE, "InOut")
Kit.act(me, 5.3, V(0, 0, 2), Kit.with(F.TAUNT, { HD = V(4, 34, 0) }), "InOut")
Kit.act(me, 5.85, V(0, 0, 2), F.TAUNT, "InOut")
Kit.rest(me, 6.5)
Kit.act(foe, FREEZE, FOE + V(0, 2.4, 0), F.LIMP, "Out", { spin = V(0, 30, 10) })
Kit.act(foe, SNAP, FOE + V(0, 2.7, 0), Kit.mix(F.LIMP, F.SNAP, 0.15), "Linear", { spin = V(4, 36, 12) })
Kit.reel(foe, SNAP + 0.02, F.SNAP, FOE + V(0, 3.6, 0), { spin = V(20, 40, 0), moving = true })
Kit.act(foe, SNAP + 0.45, FOE + V(0, 11, -2.6), F.THROWN, "Out", { spin = V(190, 120, 0) })
Kit.act(foe, SNAP + 0.85, FOE + V(0, 13, -4), F.LIMP, "Out", { spin = V(330, 220, 0) })
Kit.act(foe, SNAP + 1.45, FOE + V(0, 0, -3), F.FLAT, "In", { spin = V(360, 360, 0) })
Kit.act(foe, 6.05, FOE + V(0, 0, -2), F.FLAT, "Linear")
Kit.act(foe, 6.36, FOE + V(0, 0, -1), F.KNEEL, "InOut")
Kit.rest(foe, 6.74)
table.insert(hits, { at = SNAP + 0.03, damage = 32 })

-- Los cortes que "se ven tarde": medias lunas y rectas a la vez, desde todos los lados.
local slashes = Kit.swarm(FOE + V(0, 1.5, 0), 12, 13, 0.1, { WHITE, FROST }, { TEAL, DEEP }, 2.2, 11)
-- Vetas de luz que atraviesan a los dos mientras el tiempo está parado.
local streaks = {}
for i = 1, 14 do
	local y, x = -2.2 + (i * 5 % 14) * 0.55, -3 + (i * 7 % 9) * 0.7
	local tone = ({ ORANGE, BLUE, GOLD, PINK, TEAL })[i % 5 + 1]
	table.insert(streaks, Kit.slash(V(x, y, 26), V(x, y + 0.4, -36), if i % 3 == 0 then BLACK else WHITE, tone, 0.25 + (i % 4) * 0.22, 0.55, { at = 0.07 * i, hairs = 1, sweep = 0.5, stay = 0, arc = 0.6, ink = i % 3 == 0 }))
end
for _, beat in {
	{ at = 0.1, pos = "attacker", layers = {
		Kit.gather("attacker", WHITE, TEAL, 40, 0.4), Kit.gust("attacker", FROST, 20, 0.4), Kit.aura("TX_Wisp", TEAL, DEEP, 16, 0.5, 3),
		{ kind = "Sound", sound = "SFX_Escarcha_Wind", pitch = 1.2, volume = 0.8 },
	} },
	{ at = GO, pos = "attacker", camera = { shake = 0.5, roughness = 12, fov = 12 }, layers = Beats.shock(WHITE, FROST) },
	{ at = GO + 0.08, pos = FOE, camera = { shake = 0.6, roughness = 14, hitstop = 0.05 }, layers = Beats.join(Beats.burst(WHITE, TEAL, 14), {
		Kit.slash(V(2, -1, 4), V(1.4, 0.4, -19), WHITE, TEAL, 1.7, 0.6, { arc = 2.5, hairs = 5 }), Kit.ghost(TEAL, 0.4),
		{ kind = "Emit", frame = "attacker", offset = V(0, -2, 0), texture = "TX_Fog_4x4", count = 8, props = { Lifetime = range(0.4, 0.8), Speed = range(4, 12), Drag = 3, SpreadAngle = Vector2.new(180, 40), Rotation = range(-180, 180), Size = num(2, 6, 8), Transparency = num(0.2, 0.5, 1), Color = col(WHITE, TEAL) } },
		{ kind = "Sound", sound = "SFX_Swing_Heavy", pitch = 1.2, volume = 1 },
	}) },
	-- Esfera de tajos alrededor de la víctima.
	{ at = SWIRL, pos = FOE + V(0, 1, 0), camera = { shake = 0.7, roughness = 18 }, layers = Beats.join(Kit.swarm(FOE + V(0, 1, 0), 24, 6.5, 0.95, { WHITE, FROST }, { TEAL, DEEP }, 1.5, 4), {
		{ kind = "Flurry", shape = "Brush", count = 9, every = 0.1, radius = { 5, 8 }, needles = 0, color = { WHITE, FROST }, dur = 0.2, material = Enum.Material.Neon },
		Kit.gust("impact", FROST, 30, 0.9),
		{ kind = "Sound", sound = "SFX_Escarcha_Wind", pitch = 1.4, volume = 1 },
	}) },
	{ at = LEAP + 0.24, pos = FOE + V(0, 1, 0), camera = { shake = 0.9, roughness = 13, hitstop = 0.07, fov = 8 }, layers = Beats.join(Beats.burst(WHITE, TEAL, 18), {
		Kit.slash(FOE + V(-7, 10, -6), FOE + V(6, -3, 5), WHITE, TEAL, 3, 0.55, { arc = 6, lean = 0.6, hairs = 7 }),
		{ kind = "Sound", sound = "SFX_Hit_Heavy", pitch = 1, volume = 1 },
	}) },
	{ at = FREEZE + 0.12, pos = FOE, layers = streaks },
	{ at = 1.3, pos = FOE, layers = {
		{ kind = "Orbit", shape = "Spike", count = 14, size = 2.4, radius = { 4, 7, 6 }, rise = { -1, 1, 2 }, spread = 4, turns = 0.8, color = { WHITE, TEAL }, material = Enum.Material.Glass, trans = 0.15, dur = FREEZE - 1.3, fling = 50 },
	} },
	{ at = FREEZE + 0.1, pos = FOE, layers = { { kind = "Sound", sound = "SFX_Escarcha_Freeze", pitch = 1.3, volume = 0.8 } } },
	{ at = SNAP, pos = FOE + V(0, 1, 0), camera = { shake = 1, roughness = 12, fov = 14, hitstop = 0.1 }, layers = Beats.join(slashes, Beats.burst(WHITE, TEAL, 34), Beats.shock(WHITE, FROST), Beats.strokes(WHITE, TEAL, 8, 0.4), Beats.smoke(hex("#eefaff"), hex("#9fcbd8")), {
		{ kind = "Spikes", count = 18, radius = 5, size = 8.5, lean = 34, hold = 1.3, color = { WHITE, TEAL }, trans = 0.1 },
		{ kind = "Spikes", at = 0.05, count = 16, radius = 10, size = 7, lean = 46, hold = 1.2, color = { FROST, DEEP }, trans = 0.1 },
		{ kind = "Mesh", shape = "Needle", rot = V(0, 0, 90), dur = 0.4, scale = { 14, 40 }, color = { WHITE, TEAL }, trans = { 0, 0, 1 } },
		Kit.lamp("impact", TEAL, { 12, 0 }, { 40, 40 }, 0.8),
		{ kind = "Sound", sound = "SFX_Escarcha_Freeze", pitch = 0.7, volume = 1 }, { kind = "Sound", sound = "SFX_Hit_Heavy", pitch = 0.6, volume = 1 },
	}) },
} :: { any } do
	table.insert(beats, beat)
end

return Impact.finish({
	id = "EscarchaII",
	displayName = "Corte Relámpago",
	dur = 6.8,
	hits = hits,
	attacker = me.keys,
	victim = foe.keys,
	shots = {
		{ at = 0, from = V(5, -1.6, -2.4), to = V(3.8, -1.8, -1.4), look = "attacker", lift = V(0, -0.4, 0), fov = 62, fovTo = 52, roll = -5 },
		{ at = GO, from = V(13, -0.6, -2), to = V(14, 0, -10), look = V(0, 0, -7), fov = 70, fovTo = 66, ease = "Out" },
		{ at = 1.2, from = V(-4, -1.8, -22), to = V(-3, -1.9, -23.5), look = V(0, 0.8, -8), fov = 70, fovTo = 62, roll = 6, ease = "Linear" },
		{ at = LEAP - 0.05, from = V(-11, -1, -3), to = V(-10, 0, 0), look = V(0, 2, -8), fov = 74, fovTo = 66 },
		{ at = LEAP + 0.42, from = V(16, 7, 5), to = V(14, 5, 9), look = V(0, 0.6, -6), fov = 72, fovTo = 66 },
		{ at = FREEZE, from = V(12, 0.2, -2.4), to = V(11, 0.1, -2.2), look = V(0, 0.8, -2.4), fov = 62, fovTo = 58, ease = "Linear" },
		{ at = SNAP, from = V(10, -1, 8), to = V(13, 0.4, 10), look = V(0, 1.8, -4), fov = 72, fovTo = 74, ease = "Out" },
		{ at = 5.7, from = V(5, 3, 11), look = V(0, 1, -4), fov = 66 },
	},
	screen = {
		{ kind = "Dim", at = 0.05, dur = GO, amount = { 0, 0.6, 0.6 } },
		{ kind = "Lines", at = GO, dur = 0.3, color = TEAL, trans = { 0.2, 1 } },
		{ kind = "Dim", at = GO + 0.05, dur = FREEZE - GO - 0.05, amount = { 0.25, 0.5 } },
		{ kind = "Void", at = FREEZE - 0.12, dur = 0.12, color = BLACK, dist = 2, attacker = WHITE, victim = WHITE },
		{ kind = "Dim", at = FREEZE, dur = 0.75, amount = 0.75 },
		{ kind = "Void", at = FREEZE + 0.75, dur = SNAP - FREEZE - 0.85, color = WHITE, dist = 2, attacker = BLACK, victim = BLACK },
		{ kind = "Lines", at = SNAP - 0.4, dur = 0.3, color = BLACK, trans = { 1, 0 } },
		{ kind = "Void", at = SNAP - 0.1, dur = 0.1, color = BLACK, dist = 2 },
		{ kind = "Fill", at = SNAP, dur = 0.25, color = FROST, trans = { 0.1, 1 } },
	},
	beats = beats,
}, {
	palette = { light = WHITE, color = TEAL, dark = DEEP, dust = FROST },
	charge = { { 0.1, GO } },
	kicks = { GO + 0.02, LEAP },
	runs = { { GO + 0.06, SWIRL } },
})
