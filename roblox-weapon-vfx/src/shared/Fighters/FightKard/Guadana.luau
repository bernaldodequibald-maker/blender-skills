--!strict
-- GUADAÑA · CARRUSEL DE LUNA. Lo engancha con la hoja, tira de él y lo hace girar colgado a su
-- alrededor; lo suelta al cielo, le lanza la guadaña, que lo muele girando, y salta a cogerla para segar la luna.

local Beats = require(script.Parent.Parent.Parent.Beats)
local C = require(script.Parent.Parent.Parent.Curves)
local Impact = require(script.Parent.Parent.Parent.Impact)
local Kit = require(script.Parent.Parent.Parent.UltKit)
local Marks = require(script.Parent.Marks)
local hex = C.hex
local V = Vector3.new

local F, B = Kit.F, Kit.B
local WHITE, MOON, NIGHT, STONE = hex("#f7efff"), hex("#b06bff"), hex("#431a86"), hex("#8b8596")
local HOOK, FREE, THROW, GRIND, CATCH, FALL = 0.62, 1.94, 2.2, 2.42, 3.32, 3.74
local HUB, SKY = V(0, 0, -3.4), V(0, 14, -15)

local me, foe = Kit.actor(), Kit.actor(true)
local beats: { any }, hits: { any } = {}, { { at = HOOK, damage = 5 } }

Kit.act(me, 0, V(0, 0, 0), F.SHOULDER)
Kit.sprint(me, 0.24, 0.42, V(0, 0, -2.6), { coil = 0.16, back = 0.4 })
-- Estira la hoja por encima de su hombro y se deja caer hacia atrás.
Kit.act(me, HOOK - 0.1, V(0, 0, -2.4), B.HAUL.load, "Out")
Kit.act(me, HOOK + 0.03, V(0, 0, -2.9), B.HAUL.hit, "In")
Kit.act(me, HOOK + 0.13, HUB, B.HAUL.follow, "Out")

Kit.act(foe, 0, V(0, 0, -6), F.GUARD)
Kit.act(foe, 0.45, V(0, 0, -6.1), F.GUARD, "InOut")
Kit.reel(foe, HOOK, F.FOLD, V(0, 0.5, -6.4))

-- Carrusel: dos vueltas y media. Él gira sobre el talón y el rival va colgado de la punta, cada vez más alto.
local start, turns = HOOK + 0.16, 2.5
local count = 20
for i = 1, count do
	local k = i / count
	local t = start + (FREE - start) * k ^ 0.72
	Kit.act(me, t, HUB, if i % 4 < 2 then F.WHIRL else F.WHIRL2, "Linear", { turn = 360 * turns / count })
	local a = math.rad(360 * turns * k)
	local r = 4 + 2.4 * k
	local spot = HUB + V(-math.sin(a) * r, 0.6 + 2.6 * k, -math.cos(a) * r)
	Kit.act(foe, t + 0.012, spot, if i % 6 < 3 then F.THROWN else F.LIMP, "Linear", { face = HUB, spin = V(-30 * k, 0, 24 * k) })
end
for i = 1, 5 do
	local at = start + (FREE - start) * (i / 5) ^ 0.72 - 0.05
	table.insert(beats, { at = at - 0.06, pos = HUB, camera = { shake = 0.25 + i * 0.05, roughness = 13 }, layers = Beats.join(
		Marks.moon(HUB + V(0, 0.2 + i * 0.45, 0), 5 + i * 0.5, MOON, NIGHT, 1 + i * 0.16, i * 180), { Kit.ring(MOON, 14 + i * 3, 0.3), Marks.sound("SFX_Swing_Heavy", 0.7 + i * 0.1) }
	) })
end
-- Media vuelta de más y lo suelta hacia arriba.
Kit.act(me, FREE + 0.08, HUB, B.GOLF.follow, "Out", { face = SKY })
Kit.act(foe, FREE + 0.07, HUB + V(0, 5, -6), F.SNAP, "Linear", { face = V(0, 0, 0), spin = V(20, 0, 0) })
Kit.act(foe, GRIND, SKY, F.LIMP, "Out", { spin = V(60, 0, 0) })
-- Y detrás va la guadaña.
Kit.act(me, THROW - 0.07, HUB, B.REAP.load, "InOut")
Kit.act(me, THROW + 0.015, HUB + V(0, 0, -0.6), B.REAP.hit, "In")
Kit.act(me, THROW + 0.1, HUB + V(0, 0, -0.8), B.REAP.follow, "Out")
Kit.act(me, 2.5, HUB + V(0, 0, -0.8), Kit.with(F.TAUNT, { HD = V(44, 0, 0) }), "InOut")
for i = 1, 8 do
	local at = GRIND + (i - 1) * 0.095
	Kit.act(foe, at + 0.05, SKY + V(math.sin(i * 2.4) * 0.8, math.cos(i * 1.9) * 0.5, math.sin(i * 1.3) * 0.5), ({ F.FOLD, F.SNAP, F.REEL, F.THROWN })[i % 4 + 1], "Linear", { spin = V(60, 75 * i, 14 * (i % 3)) })
	if i % 2 == 1 then
		table.insert(hits, { at = at, damage = 2 })
	end
	table.insert(beats, { at = at, pos = SKY, camera = { shake = 0.3, roughness = 18 }, layers = Beats.join(Marks.moon(SKY + V(0, math.sin(i * 1.7) * 1.4, 0), 4.5 + i * 0.35, if i % 3 == 0 then WHITE else MOON, NIGHT, 1, i * 140), { Marks.sound("SFX_Hit", 1 + i * 0.05, 0.7) }) })
end
-- Sube a por ella, la coge por encima de él y baja segando.
Kit.act(me, 2.82, HUB + V(0, 0, -0.8), Kit.with(F.SQUAT, { HD = V(58, 0, 0) }), "Out")
Kit.act(me, 2.98, V(0, 7, -7), F.LAUNCH, "In")
Kit.act(me, CATCH - 0.03, V(0, 19, -11.4), F.RAISE, "Out")
Kit.act(me, FALL - 0.19, V(0, 21, -11.6), B.CHOP.load, "InOut")
Kit.act(me, FALL - 0.09, V(0, 20.4, -11.7), B.CHOP.load, "Linear")
Kit.act(me, FALL + 0.05, V(0, 0, -11.8), B.CHOP.hit, "In")
Kit.act(me, FALL + 0.14, V(0, 0, -11.9), B.CHOP.follow, "Out")
Kit.act(me, FALL + 0.46, V(0, 0, -11.8), Kit.mix(B.CHOP.follow, B.REAP.load, 0.3), "InOut")
Kit.act(me, FALL + 0.85, V(0, 0, -5.4), F.SHOULDER, "InOut")
Kit.rest(me, FALL + 1.4)
Kit.act(foe, FALL - 0.06, SKY + V(0, 0.6, 0), F.LIMP, "InOut", { spin = V(40, 700, 0) })
Kit.act(foe, FALL + 0.07, V(0, 0, -15), F.FLAT, "In", { spin = V(0, 720, 0) })
Kit.act(foe, FALL + 0.55, V(0, 0, -15), F.FLAT, "Linear")
Kit.act(foe, FALL + 1.02, V(0, 0, -7), F.KNEEL, "InOut")
Kit.rest(foe, FALL + 1.42)
table.insert(hits, { at = FREE + 0.02, damage = 5 })
table.insert(hits, { at = FALL + 0.05, damage = 24 })

for _, beat in {
	{ at = HOOK, camera = { shake = 0.6, roughness = 14, hitstop = 0.07, fov = 7 }, layers = Beats.join(Marks.moon(V(0, 0.4, -6), 3.6, MOON, NIGHT, 1.8, 180), Beats.burst(WHITE, MOON, 10), { Marks.sound("SFX_Hit_Heavy", 1), Marks.sound("SFX_Sombra_Tear", 1.1) }) },
	{ at = start, pos = HUB, layers = { Kit.wake("victim", "TX_Wisp", { WHITE, MOON, NIGHT }, 54, FREE - start, 3.4), Marks.trail(MOON, NIGHT, 40, FREE - start, 2.6),
		{ kind = "Orbit", count = 16, floor = true, size = 0.9, radius = { 4, 8 }, rise = { 0, 5 }, spread = 4, turns = 2.2, dur = FREE - start, fling = 46 },
		{ kind = "Emit", frame = "ground", offset = V(0, 1, 0), ring = 4, over = FREE - start, texture = "TX_Dust_4x4", count = 46, props = { Lifetime = C.range(0.4, 0.9), Speed = C.range(10, 30), Drag = 3, EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(60, 12), Rotation = C.range(-180, 180), Size = C.num(2, 6, 8), Transparency = C.num(0.15, 0.45, 1), Color = C.col(STONE, STONE), LightInfluence = 0.6 } } } },
	{ at = FREE + 0.01, camera = { shake = 0.8, roughness = 12, fov = 9, hitstop = 0.05 }, layers = Beats.join(Kit.line(HUB + V(0, 2, -4), SKY, { WHITE, MOON }, 2, 0.5), Kit.rays(HUB + V(0, 2, -4), SKY, 6, 1.6, { WHITE, MOON }, 0.6, 0.15), { Marks.updraft(MOON, 16), Marks.sound("SFX_Hit_Heavy", 0.9) }) },
	{ at = THROW, pos = "attacker", camera = { shake = 0.4, roughness = 13 }, layers = { Marks.trail(MOON, NIGHT, 90, CATCH - THROW, 4), Marks.sound("SFX_Swing_Heavy", 0.6, 1) } },
	{ at = 2.94, pos = "attacker", camera = { shake = 0.6, roughness = 12, fov = 8 }, layers = Beats.join(Kit.line(V(0, -2, -4), V(0, 19, -11.4), { WHITE, MOON }, 1.8, 0.45), { Kit.ghost(MOON, 0.3) }) },
	-- Una luna llena detrás, justo antes de bajar.
	{ at = CATCH, pos = V(0, 21, -19), camera = { shake = 0.3, roughness = 8, fov = -6 }, layers = { Kit.glow("stage", WHITE, MOON, C.num(6, 30, 32, 26), 0.5, { offset = V(-6, 24, -30) }), Kit.glow("weapon", WHITE, MOON, C.num(2, 9, 3), 0.3, { follow = true }), Marks.sound("SFX_Oro_Chime", 0.8) } },
	{ at = FALL + 0.02, pos = V(0, 0, -15), camera = { shake = 1, roughness = 8, fov = 17, hitstop = 0.12 }, layers = Beats.join(
		Marks.moon(V(0, 0, -14), 15, MOON, NIGHT, 6, 0), Marks.moon(V(0, 2, -14), 22, MOON, NIGHT, 3.4, 0, 0.08),
		{ Kit.slash(V(0, 24, -10), V(0, -2.6, -18), WHITE, MOON, 7, 0.5, { arc = 8, lean = 1.57, sweep = 0.16 }) },
		Marks.ground(1.35, MOON, NIGHT), Beats.smoke(hex("#ddd2ea"), STONE), Beats.shock(WHITE, STONE), { Marks.sound("SFX_Hit_Heavy", 0.42, 1), Marks.sound("SFX_Sombra_Implode", 0.9) }
	) },
} :: { any } do
	table.insert(beats, beat)
end
table.sort(hits, function(a: any, b: any)
	return a.at < b.at
end)

return Impact.finish({
	id = "FK_Guadana", displayName = "Carrusel de Luna", weapon = "Guadaña", glow = MOON, cooldown = 10, snap = 1.2,
	throws = { { at = THROW + 0.01, land = GRIND, to = SKY, back = GRIND + 0.72, catch = CATCH, spin = 5.5, tilt = 16 } },
	dur = FALL + 1.45, hits = hits, attacker = me.keys, victim = foe.keys,
	shots = {
		{ at = 0, from = V(7, 0, 0), to = V(7.5, -0.6, -2), look = V(0, 0, -2), lookTo = V(0, 0, -4.4), fov = 62, fovTo = 58 },
		{ at = HOOK + 0.1, from = V(9, 8, 7), to = V(13, 4, 4), look = HUB, lookTo = HUB + V(0, 2, 0), fov = 66, fovTo = 74 },
		{ at = FREE - 0.03, from = V(7, -1.8, 4), to = V(8, -1.6, 2), look = V(0, 3, -7), lookTo = V(0, 9, -12), fov = 74, fovTo = 78 },
		{ at = GRIND + 0.1, from = V(11, 13, -4), to = V(-9, 15, -3), look = SKY, lookTo = SKY + V(0, 1, 0), fov = 66, fovTo = 72, ease = "Linear" },
		{ at = CATCH - 0.06, from = V(8, 15, 1), to = V(7, 14, 1), look = V(0, 18, -13), lookTo = V(0, 18, -13), fov = 70, fovTo = 66 },
		{ at = FALL - 0.05, from = V(15, 5, 0), to = V(18, 9, 4), look = V(0, 4, -14), lookTo = V(0, 0, -14), fov = 78, fovTo = 66, ease = "Out" },
		{ at = FALL + 0.8, from = V(7, 0.8, 2), to = V(6.5, 0.4, 3), look = V(0, 0, -3), fov = 62 },
	},
	screen = {
		{ kind = "Dim", at = CATCH - 0.1, dur = 0.55, amount = { 0, 0.6, 0.6, 0 } },
		{ kind = "Fill", flash = true, at = FALL + 0.11, dur = 0.16, color = MOON, trans = { 0.5, 1 } },
	},
	beats = beats,
}, {
	clear = true, palette = { light = WHITE, color = MOON, dark = hex("#1a0a38"), dust = STONE },
	charge = { { 2.6, 2.9 } }, kicks = { 0.24, 2.9 }, runs = { { 0.26, 0.48 } }, frames = { FALL + 0.02 },
})
