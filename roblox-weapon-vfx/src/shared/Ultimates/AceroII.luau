--!strict
-- CORTES INFINITOS (Acero, segunda). Referencia: video 1, 1:56-2:11. Lanza a la víctima al
-- cielo, salta tras ella y la cruza desde todas partes: la cámara cenital solo ve las rectas.

local Beats = require(script.Parent.Parent.Beats)
local C = require(script.Parent.Parent.Curves)
local Kit = require(script.Parent.Parent.UltKit)
local col, hex = C.col, C.hex
local V = Vector3.new

local WHITE, AIR, STONE = hex("#ffffff"), hex("#c9d8e6"), hex("#8d8a90")
local SKY = V(0, 58, -8)
local UP, JUMP, START, LAST, LAND = 0.55, 1.75, 2.55, 5.35, 5.75

local me, foe = Kit.actor(), Kit.actor(true)
local beats: { any } = {}

Kit.go(me, 0, V(0, 0, 0), Kit.IDLE)
Kit.go(me, 0.38, V(0, 0, -1.5), Kit.with(Kit.READY, { RT = V(-40, 40, 0) }), "Out")
Kit.go(me, UP, V(0, 0.6, -3.6), Kit.UPPER, "In")
Kit.go(me, 1, V(0, 0, -3.6), Kit.with(Kit.UPPER, { HD = V(45, 0, 0) }), "Out")
Kit.go(me, 1.5, V(0, 0, -3.6), Kit.with(Kit.READY, { HD = V(60, 0, 0) }))
Kit.go(me, JUMP, V(0, 0, -3.6), Kit.with(Kit.READY, { HD = V(60, 0, 0), PS = V(0, -1.4, 0) }), "Linear")
Kit.go(me, 2.2, V(0, 70, 14), Kit.fly(V(0, 0, 0), V(0, 1, 0)), "Out")
Kit.go(me, START, V(24, 72, 10), Kit.with(Kit.READY, {}), "InOut", SKY)

Kit.go(foe, 0, V(0, 0, -6), Kit.IDLE)
Kit.go(foe, UP, V(0, 0, -6), Kit.with(Kit.IDLE, { RA = V(50, 0, 10), LA = V(50, 0, -10) }))
Kit.go(foe, UP + 0.1, V(0, 3, -6), Kit.HURT, "Linear")
Kit.go(foe, 1.5, V(0, 52, -8), Kit.with(Kit.FLOAT, { RT = V(400, 0, 40) }), "Out")
Kit.go(foe, START, SKY, Kit.with(Kit.FLOAT, { RT = V(480, 60, 60) }))

-- 22 cruces, cada uno más rápido que el anterior.
local rng = Random.new(7)
local hops: { any }, t = {}, START
for i = 1, 22 do
	t += (LAST - START) / 22 * (1.45 - 0.9 * i / 22)
	local out = V(rng:NextNumber(-1, 1), rng:NextNumber(-0.55, 0.55), rng:NextNumber(-1, 1)).Unit * rng:NextNumber(26, 40)
	-- Siempre al lado contrario: la recta pasa por el centro.
	if out:Dot(me.spot - SKY) > 0 and i == 1 then
		out = -out
	end
	table.insert(hops, { t, SKY + out })
end
for i = 2, #hops do
	local last, this = hops[i - 1][2] - SKY, hops[i][2] - SKY
	if this:Dot(last) > 0 then
		hops[i][2] = SKY - this
	end
end
local hits: { any } = { { at = UP, damage = 6 } }
for i, hop in hops do
	Kit.go(foe, hop[1], SKY + V(rng:NextNumber(-2, 2), rng:NextNumber(-1.5, 1.5), rng:NextNumber(-2, 2)), Kit.with(Kit.FLOAT, { RT = V(480 + 70 * i, 60 + 110 * i, 60) }), "Linear")
	if i % 2 == 0 then
		table.insert(hits, { at = hop[1], damage = 1 })
	end
end
for _, beat in Kit.rush(me, hops, function(from, to, i)
	return { pos = SKY, camera = { shake = 0.25 + i * 0.015, roughness = 16 }, layers = Beats.join(
		Kit.line(from + (from - to) * 0.5, to + (to - from) * 0.5, { WHITE, AIR }, 1.1 + i * 0.03, 1.1),
		{ Kit.ghost(WHITE, 0.25), { kind = "Sound", sound = if i % 3 == 0 then "SFX_Hit" else "SFX_Swing", pitch = 0.9 + i * 0.03, volume = 0.8 } },
		if i % 2 == 0 then Beats.burst(WHITE, AIR, 12) else {}
	) }
end) do
	table.insert(beats, beat)
end
table.insert(hits, { at = LAND + 0.03, damage = 31 })

-- Remate vertical: los dos caen como una columna.
Kit.go(me, LAST + 0.15, SKY + V(0, 14, 0), Kit.with(Kit.UPPER, { RT = V(-20, 0, 0) }), "Out", SKY + V(0, 0, -9))
Kit.go(me, LAND, V(0, 0.4, -4), Kit.with(Kit.PUNCH, { RT = V(-60, 0, 0) }), "In")
Kit.go(me, LAND + 0.15, V(0, 0, -3), Kit.CROUCH, "Out")
Kit.go(me, 7, V(0, 0, -3), Kit.CROUCH, "Linear")
Kit.home(me, 7.7)
Kit.go(foe, LAST + 0.3, SKY + V(0, 2, 0), Kit.with(Kit.FLOAT, { RT = V(2160, 2520, 0) }), "Out")
Kit.go(foe, LAND + 0.02, V(0, 0, -7), Kit.with(Kit.FLAT, { RT = V(2248, 2520, 0) }), "In")
Kit.go(foe, 7.1, V(0, 0, -7), Kit.with(Kit.FLAT, { RT = V(2248, 2520, 0) }), "Linear")
Kit.home(foe, 7.75, Kit.with(Kit.IDLE, { RT = V(2160, 2520, 0) }))

for _, beat in {
	{ at = UP, camera = { shake = 0.8, roughness = 13, hitstop = 0.08, fov = 8 }, layers = Beats.join(Beats.burst(WHITE, AIR, 16), Beats.shock(WHITE, STONE), Beats.rubble(0.9), {
		{ kind = "Debris", floor = true, count = 24, speed = 20, up = 90, size = 2.2, dur = 2, ring = 3 },
		{ kind = "Mesh", shape = "Core", frame = "attacker", offset = V(0, 2, -2), rot = V(0, 90, 90), dur = 0.35, spin = 160, scale = { 0.7, 1.2 }, color = { WHITE, AIR }, trans = { 0, 0, 1 } },
		{ kind = "Sound", sound = "SFX_Hit_Heavy", pitch = 0.8, volume = 1 },
	}) },
	{ at = UP + 0.05, layers = { Kit.wake("victim", "TX_Smoke_4x4", { WHITE, AIR, STONE }, 24, 0.8, 5) } },
	{ at = 1.1, pos = "attacker", camera = { shake = 0.3, roughness = 6 }, layers = {
		Kit.gather("attacker", WHITE, AIR, 34, 0.6), Kit.gust("attacker", AIR, 22, 0.6),
		{ kind = "Orbit", count = 14, floor = true, size = 0.7, radius = { 5, 4 }, rise = { -0.4, 4 }, spread = 3, turns = 0.2, dur = 0.65, fling = 40 },
	} },
	{ at = JUMP, pos = "attacker", camera = { shake = 1, roughness = 11, fov = 14 }, layers = Beats.join(Beats.shock(WHITE, STONE), Beats.smoke(hex("#d8d5da"), STONE), Kit.line(V(0, -3, -3.6), V(0, 100, 8), { WHITE, AIR }, 4, 0.7), {
		Kit.ring(WHITE, 60, 0.7), { kind = "Crater", count = 14, radius = 6, size = 2.4, hold = 2 },
		{ kind = "Sound", sound = "SFX_Hit_Heavy", pitch = 0.6, volume = 1 },
	}) },
	{ at = LAST + 0.32, pos = SKY, camera = { shake = 0.8, roughness = 14, hitstop = 0.06 }, layers = Beats.join(Beats.burst(WHITE, AIR, 34), Kit.line(SKY + V(0, 40, 0), V(0, -3, -7), { WHITE, AIR }, 6, 0.6)) },
	{ at = LAND + 0.02, pos = V(0, -1, -7), camera = { shake = 1, roughness = 8, fov = 16, hitstop = 0.1 }, layers = Beats.join(Beats.burst(WHITE, AIR, 36), Beats.shock(WHITE, STONE), Beats.rubble(1.3), Beats.smoke(hex("#cfccd1"), STONE), Beats.strokes(WHITE, AIR, 7, 0.4), {
		{ kind = "Beam", mode = "column", even = true, count = 1, ring = 0, length = 95, width = 11, taper = 0.8, dur = 0.6, grow = { 1, 1 }, widthCurve = { 1, 0.5, 0 }, color = col(WHITE, AIR), brightness = 3, veil = 0.05 },
		{ kind = "Cuts", even = true, count = 9, length = 70, width = 0.8, every = 0.01, dur = 1.4, color = { WHITE, AIR, STONE } },
		{ kind = "Debris", floor = true, count = 34, speed = 46, up = 60, size = 2, dur = 2.4, ring = 6 },
		{ kind = "Sound", sound = "SFX_Hit_Heavy", pitch = 0.4, volume = 1 },
	}) },
} :: { any } do
	table.insert(beats, beat)
end

return {
	id = "AceroII",
	displayName = "Cortes Infinitos",
	dur = 7.8,
	hits = hits,
	attacker = me.keys,
	victim = foe.keys,
	shots = {
		{ at = 0, from = V(9, 1, 3), to = V(8, -1.6, 0.5), look = V(0, 0.5, -4), lookTo = V(0, 5, -6), fov = 62, fovTo = 70 },
		{ at = 1, from = V(2.6, -1.2, 3.4), to = V(1.8, -1.9, 2.2), look = V(0, 1.5, -6), lookTo = V(0, 3.4, -7), fov = 70, fovTo = 60, roll = 4 },
		{ at = JUMP - 0.05, from = V(6, 0, 22), to = V(8, 40, 34), look = "attacker", fov = 74, fovTo = 78 },
		-- Cenital: gira mientras baja.
		{ at = 2.3, from = V(0, 150, -7), to = V(6, 128, 4), look = SKY, fov = 60, fovTo = 56, roll = 0, rollTo = 70, ease = "Linear" },
		{ at = 4.4, from = V(48, 70, 40), to = V(-46, 60, 38), look = SKY, fov = 70, fovTo = 62, ease = "Linear" },
		{ at = LAST, from = V(24, 62, 44), to = V(14, 8, 26), look = "victim", fov = 70, fovTo = 76, ease = "In" },
		{ at = LAND, from = V(13, 6, 18), to = V(15, 10, 24), look = V(0, 1, -6), fov = 78, fovTo = 68, ease = "Out" },
	},
	screen = {
		{ kind = "Dim", at = 1, dur = 0.7, amount = { 0, 0.5 } },
		{ kind = "Fill", at = JUMP, dur = 0.2, color = WHITE, trans = { 0.2, 1 } },
		{ kind = "Dim", at = 2.3, dur = LAST - 2.3, amount = { 0, 0.3 } },
		{ kind = "Void", at = LAST + 0.28, dur = 0.1, color = hex("#000000"), dist = 2, attacker = WHITE, victim = WHITE },
		{ kind = "Lines", at = LAND, dur = 0.14, color = hex("#000000") },
		{ kind = "Void", at = LAND, dur = 0.14, color = WHITE, dist = 2, attacker = hex("#000000"), victim = hex("#000000") },
	},
	beats = beats,
}
