--!strict
-- CORTE RELÁMPAGO (Escarcha, segunda). Referencia: video 4, 3:16-3:23. Cruza a la víctima
-- siete veces a ras de suelo, el mundo se queda en tinta y todos los cortes estallan a la vez.

local Beats = require(script.Parent.Parent.Beats)
local C = require(script.Parent.Parent.Curves)
local Kit = require(script.Parent.Parent.UltKit)
local num, col, hex, range = C.num, C.col, C.hex, C.range
local V = Vector3.new

local WHITE, FROST, TEAL, DEEP, BLACK = hex("#ffffff"), hex("#dff4ff"), hex("#7fd4ea"), hex("#2f8fc0"), hex("#000000")
local FOE = V(0, 0, -6)
local GO, FREEZE, SNAP = 0.55, 2.75, 4

local me, foe = Kit.actor(), Kit.actor(true)
local beats = {}
local SHEATH = Kit.with(Kit.READY, { RA = V(30, 0, -50), LA = V(35, 0, 25), RT = V(-40, -35, 0) })
Kit.go(me, 0, V(0, 0, 0), Kit.IDLE)
Kit.go(me, 0.3, V(0, 0, 1.5), SHEATH, "Out")
Kit.go(me, GO, V(0, 0, 1.8), Kit.with(SHEATH, { PS = V(0, -1.1, 0) }), "Linear")
Kit.go(foe, 0, FOE, Kit.IDLE)
Kit.go(foe, GO, FOE, Kit.with(Kit.IDLE, { RA = V(50, 0, 10), LA = V(50, 0, -10) }))

local STOPS = { V(0, 0, -20), V(15, 0, -2), V(-14, 0, -11), V(11, 0, -17), V(-12, 0, 1), V(13, 5, -9), V(-14, 1, -4), V(0, 0, -19) }
local hops, hits = {}, {}
for i, stop in STOPS do
	local at = GO + 0.255 * i - 0.05
	table.insert(hops, { at, stop })
	local tilt = if i % 2 == 0 then 1 else -1
	Kit.go(foe, at - 0.03, FOE + V(1.2 * tilt, 0.5 + 0.22 * i, 0), Kit.with(Kit.HURT, { RT = V(12 * tilt, 30 * tilt, 16 * tilt) }), "Out")
	table.insert(hits, { at = at - 0.08, damage = 2 })
end
for _, beat in Kit.rush(me, hops, function(from, to, i)
	local tilt = if i % 2 == 0 then 24 else -24
	return { pos = "victim", camera = { shake = 0.5, roughness = 16, hitstop = 0.03 }, layers = Beats.join(
		Kit.line(from + (from - to) * 0.35, to + (to - from) * 0.35, { WHITE, TEAL }, 0.8, 0.55), Kit.line(from + V(0, 1.6, 0) + (from - to) * 0.2, to + V(0, 0.6, 0) + (to - from) * 0.2, { TEAL, DEEP }, 0.3, 0.4), Beats.burst(WHITE, TEAL, 8 + i), {
			Kit.ghost(TEAL, 0.35),
			{ kind = "Mesh", shape = "Clean", rot = V(tilt, 60 * i, tilt), dur = 0.3, spin = 190, scale = { 0.6, 1 }, color = { WHITE, FROST, TEAL }, trans = { 0, 0.1, 1 } },
			{ kind = "Mesh", shape = "Laminar", rot = V(-tilt, 60 * i + 90, tilt), dur = 0.4, spin = 240, scale = { 0.7, 1.15 }, color = { FROST, TEAL }, trans = { 0.1, 0.3, 1 } },
			{ kind = "Emit", frame = "attacker", offset = V(0, -2, 0), texture = "TX_Fog_4x4", count = 6, props = { Lifetime = range(0.4, 0.8), Speed = range(4, 12), Drag = 3, SpreadAngle = Vector2.new(180, 40), Rotation = range(-180, 180), Size = num(2, 6, 8), Transparency = num(0.2, 0.5, 1), Color = col(WHITE, TEAL) } },
			{ kind = "Sound", sound = "SFX_Swing", pitch = 1.1 + 0.05 * i, volume = 0.9 },
			{ kind = "Sound", sound = "SFX_Hit", pitch = 1 + 0.05 * i, volume = 0.8 },
		}) }
end) do
	table.insert(beats, beat)
end
-- Congelados: él, de espaldas, envaina despacio.
Kit.go(me, FREEZE, V(0, 0, -19), Kit.with(Kit.READY, { RA = V(60, 0, 60), LA = V(20, 0, -30), RT = V(-30, 30, 0) }), "Out", V(0, 0, -40))
Kit.go(me, SNAP - 0.12, V(0, 0, -19.6), Kit.with(SHEATH, { RT = V(-20, -10, 0) }), "InOut")
Kit.go(me, SNAP, V(0, 0, -19.6), Kit.with(SHEATH, { RT = V(-24, -16, 0), HD = V(-20, 0, 0) }), "In")
Kit.go(me, 5.9, V(0, 0, -19.6), Kit.with(SHEATH, { RT = V(-10, -6, 0), RL = V(20, 0, 6), RK = V(0, 0, 0), LK = V(0, 0, 0) }))
Kit.go(me, 5.92, V(0, 0, 0), Kit.IDLE, "Linear", FOE)
Kit.home(me, 6.4)
Kit.go(foe, FREEZE, FOE + V(0, 2.4, 0), Kit.with(Kit.FLOAT, { RT = V(24, 40, 14) }), "Out")
Kit.go(foe, SNAP, FOE + V(0, 2.7, 0), Kit.with(Kit.FLOAT, { RT = V(28, 46, 16) }), "Linear")
Kit.go(foe, SNAP + 0.8, FOE + V(0, 13, 4), Kit.with(Kit.FLOAT, { RT = V(380, 200, 0) }), "Out")
Kit.go(foe, SNAP + 1.45, FOE + V(0, 0, 3), Kit.with(Kit.FLAT, { RT = V(448, 360, 0) }), "In")
Kit.go(foe, 6.1, FOE + V(0, 0, 2), Kit.with(Kit.FLAT, { RT = V(448, 360, 0) }), "Linear")
Kit.home(foe, 6.7, Kit.with(Kit.IDLE, { RT = V(360, 360, 0) }))
table.insert(hits, { at = SNAP + 0.03, damage = 32 })

local slashes = {}
for i, stop in STOPS do
	local other = FOE * 2 - stop
	local lift = V(0, 1 + (i % 3) * 1.6, 0)
	for _, layer in Kit.line(stop + (stop - other) * 0.7 + lift, other + (other - stop) * 0.7 - lift * 0.3, { WHITE, TEAL, DEEP }, 0.9, 0.85) do
		layer.at = 0.012 * i
		table.insert(slashes, layer)
	end
end
for _, beat in {
	{ at = 0.1, pos = "attacker", layers = {
		Kit.gather("attacker", WHITE, TEAL, 40, 0.4), Kit.gust("attacker", FROST, 20, 0.4), Kit.aura("TX_Wisp", TEAL, DEEP, 16, 0.5, 3),
		{ kind = "Sound", sound = "SFX_Escarcha_Wind", pitch = 1.2, volume = 0.8 },
	} },
	{ at = GO, pos = "attacker", camera = { shake = 0.5, roughness = 12, fov = 12 }, layers = Beats.shock(WHITE, FROST) },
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

return {
	id = "EscarchaII",
	displayName = "Corte Relámpago",
	dur = 6.8,
	hits = hits,
	attacker = me.keys,
	victim = foe.keys,
	shots = {
		{ at = 0, from = V(5, -1.6, -2.4), to = V(3.8, -1.8, -1.8), look = "attacker", lift = V(0, -0.4, 0), fov = 62, fovTo = 50, roll = -5 },
		{ at = GO, from = V(19, 1.5, 2), to = V(17, 2, -10), look = V(0, 0.6, -7), fov = 70, fovTo = 64, ease = "Linear" },
		{ at = 1.55, from = V(-15, -1.6, 7), to = V(-16, -1, -2), look = V(0, 1, -7), fov = 74, fovTo = 68, roll = 7, ease = "Linear" },
		{ at = 2.2, from = V(7, 14, 10), to = V(3, 12, 13), look = V(0, 0.6, -8), fov = 70, fovTo = 64 },
		{ at = FREEZE, from = V(13, 0.2, -13), to = V(12, 0.1, -13), look = V(0, 0.8, -12.6), fov = 62, fovTo = 58, ease = "Linear" },
		{ at = SNAP, from = V(13, 0.6, -13), to = V(17, 3.4, -12), look = V(0, 1.6, -11), fov = 70, fovTo = 72, ease = "Out" },
		{ at = 5.91, from = V(5, 3, 11), look = V(0, 1, -4), fov = 66 },
	},
	screen = {
		{ kind = "Dim", at = 0.05, dur = GO, amount = { 0, 0.6, 0.6 } },
		{ kind = "Lines", at = GO, dur = 0.3, color = TEAL, trans = { 0.2, 1 } },
		{ kind = "Dim", at = GO + 0.05, dur = FREEZE - GO - 0.05, amount = { 0.25, 0.5 } },
		{ kind = "Void", at = FREEZE - 0.12, dur = 0.12, color = BLACK, dist = 2, attacker = WHITE, victim = WHITE },
		{ kind = "Void", at = FREEZE, dur = SNAP - FREEZE - 0.1, color = WHITE, dist = 2, attacker = BLACK, victim = BLACK },
		{ kind = "Lines", at = SNAP - 0.4, dur = 0.3, color = BLACK, trans = { 1, 0 } },
		{ kind = "Void", at = SNAP - 0.1, dur = 0.1, color = BLACK, dist = 2 },
		{ kind = "Fill", at = SNAP, dur = 0.25, color = FROST, trans = { 0.1, 1 } },
	},
	beats = beats,
}
