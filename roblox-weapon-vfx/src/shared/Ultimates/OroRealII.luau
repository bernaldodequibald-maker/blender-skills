--!strict
-- PATADA RELÁMPAGO (Oro Real, segunda). Referencia: video 1, 5:11-5:17. Zigzag a la
-- velocidad del rayo, patada al cielo, un segundo de silencio y caída en diagonal.

local Beats = require(script.Parent.Parent.Beats)
local C = require(script.Parent.Parent.Curves)
local Impact = require(script.Parent.Parent.Impact)
local Kit = require(script.Parent.Parent.UltKit)
local num, col, hex, range = C.num, C.col, C.hex, C.range
local V = Vector3.new

local WHITE, GOLD, DEEP, AMBER, BLACK = hex("#fffdf2"), hex("#ffd23c"), hex("#ff9a0a"), hex("#8a3a02"), hex("#000000")
local TOP = Enum.NormalId.Top
local GO, KICK, HUSH, DROP, CRASH, AGAIN, LAST = 0.6, 1.95, 2.45, 3.15, 3.42, 3.95, 5.1
local FOE = V(0, 0, -6)
local HIGH = V(-22, 46, 20)

local function spark(size: number): { any }
	return Beats.join(Beats.burst(WHITE, GOLD, size), {
		{ kind = "Bolt", count = 3, nodes = 4, length = size * 0.8, width = 0.3, dur = 0.3, color = { WHITE, GOLD } },
		{ kind = "Emit", texture = "TX_Ember", count = 16, props = { Lifetime = range(0.3, 0.8), Speed = range(20, 55), Drag = 3, SpreadAngle = Vector2.new(180, 180), Size = num(0.7, 0.4, 0), Color = col(WHITE, GOLD, DEEP), Brightness = 7 } },
		Kit.lamp("impact", GOLD, { 8, 0 }, { 24, 30 }, 0.35),
		{ kind = "Sound", sound = "SFX_Hit", pitch = 1.1, volume = 0.9 },
	})
end
local function dash(from: Vector3, to: Vector3, i: number): any
	return { pos = "victim", camera = { shake = 0.5, roughness = 16, hitstop = 0.025 }, layers = Beats.join(spark(6 + i * 0.4), { Kit.slash(from, to, WHITE, DEEP, 1.25, 0.45, { arc = if i % 2 == 0 then 4 else -4, hairs = 5 }) }, {
		Kit.ghost(GOLD, 0.35),
		{ kind = "Emit", frame = "attacker", offset = V(0, -2.4, 0), texture = "TX_Fire_4x4", count = 7, props = { Lifetime = range(0.3, 0.6), Speed = range(4, 14), EmissionDirection = TOP, SpreadAngle = Vector2.new(60, 60), Rotation = range(-20, 20), Size = num(2, 4, 2), Transparency = num(0, 0.1, 1), Color = col(WHITE, GOLD, DEEP), Brightness = 3, LightEmission = 0.6 } },
		{ kind = "Sound", sound = "SFX_Swing", pitch = 1.2 + 0.05 * i, volume = 0.8 },
	}) }
end

local me, foe = Kit.actor(), Kit.actor(true)
local beats = {} :: { any }
local F, B = Kit.F, Kit.B

Kit.act(me, 0, V(0, 0, 0), Kit.IDLE)
Kit.act(me, 0.28, V(0, 0, 0.8), Kit.mix(F.COIL, F.PUSH, 0.14), "Out")
Kit.act(me, GO, V(0, 0, 1.3), F.COIL, "Linear")
Kit.act(foe, 0, FOE, Kit.IDLE)
Kit.act(foe, 0.45, FOE, F.GUARD, "Out")

local hits = {}
-- Primer zigzag a ras de suelo.
local hops = {}
for i, stop in { V(10, 0, -14), V(-13, 0, -8), V(9, 0, 2), V(-7, 0, -17), V(13, 0, -7), V(-3, 0, -1) } do
	local at = GO + 0.19 * i
	table.insert(hops, { at, stop, ({ B.CLEAVE, B.BACKHAND, B.KICK })[i % 3 + 1] })
	local s = if i % 2 == 0 then 1 else -1
	Kit.act(foe, at - 0.02, FOE + V(1.1 * s, 0.3, 0), if i % 3 == 0 then F.FOLD elseif s > 0 then F.REEL else F.REEL_L, "Out", { spin = V(0, 22 * s, 8 * s) })
	table.insert(hits, { at = at - 0.06, damage = 1 })
end
for _, beat in Kit.cross(me, hops, dash) do
	table.insert(beats, beat)
end
Kit.act(me, KICK - 0.08, V(0, 0, -3.4), B.SWEEP.load, "Out", { face = FOE })
Kit.act(me, KICK + 0.015, V(0, 0, -4), B.SWEEP.hit, "In")
Kit.act(me, KICK + 0.09, V(0, 0.6, -4), B.SWEEP.follow, "Out")
Kit.reel(foe, KICK, F.SNAP, FOE + V(0, 1.4, 0), { spin = V(0, 0, 0), moving = true })
Kit.act(foe, HUSH, V(0, 24, -8), F.THROWN, "Out", { spin = V(280, 0, 0) })
Kit.act(foe, DROP + 0.12, V(0, 25, -8), F.LIMP, "Linear", { spin = V(360, 0, 0) })
Kit.act(foe, CRASH, V(0, 0, -12), F.FLAT, "In")
table.insert(hits, { at = KICK, damage = 5 })

-- Silencio: suspendido en el cielo, luego cae en diagonal con el talón por delante.
Kit.act(me, HUSH, HIGH, F.TUCK, "Out", { face = V(0, 20, -8), spin = V(-360, 0, 0) })
Kit.act(me, HUSH + 0.22, HIGH + V(0, 1, 0), F.HOVER, "Out")
Kit.act(me, DROP - 0.02, HIGH + V(-1, 1.5, 1), B.KICK.load, "InOut", { spin = V(-352, 0, 0) })
Kit.act(me, DROP + 0.09, HIGH:Lerp(V(0, 1.5, -10), 0.22), F.DIVE, "In", { spin = V(-360, 0, 0) })
Kit.act(me, CRASH, V(0, 1.5, -10), Kit.mix(F.DIVE, B.KICK.hit, 0.35), "Linear")
Kit.act(me, CRASH + 0.32, V(3, 0, -2), F.LANDING, "Out")
Kit.act(me, AGAIN, V(3, 0, -2), F.SQUAT, "InOut")
table.insert(hits, { at = CRASH + 0.02, damage = 14 })

-- Rebota y no la deja caer: segundo zigzag, ahora en el aire.
Kit.act(foe, AGAIN, V(0, 9, -16), F.LIMP, "Out", { spin = V(640, 0, 0) })
local air = {}
for i, stop in { V(12, 10, -22), V(-12, 14, -14), V(8, 7, -10), V(-9, 11, -26), V(0, 9, -8) } do
	local at = AGAIN + 0.17 * i
	table.insert(air, { at, stop, ({ B.BACKHAND, B.CLEAVE, B.KICK })[i % 3 + 1] })
	Kit.act(foe, at - 0.02, V(0, 10 + 0.3 * i, -17), ({ F.SNAP, F.REEL, F.FOLD, F.REEL_L })[i % 4 + 1], "Out", { spin = V(700 + 70 * i, 90 * i, 0) })
	table.insert(hits, { at = at - 0.06, damage = 1 })
end
for _, beat in Kit.cross(me, air, dash) do
	table.insert(beats, beat)
end
Kit.act(me, LAST - 0.08, V(0, 10, -12), B.KICK.load, "Out", { face = V(0, 10, -30) })
Kit.act(me, LAST + 0.015, V(0, 10.5, -14.4), B.KICK.hit, "In")
Kit.act(me, LAST + 0.09, V(0, 10.6, -15), B.KICK.follow, "Out")
Kit.act(me, 5.6, V(0, 9.4, -13), F.HOVER, "InOut", { spin = V(-360, 0, 0) })
Kit.act(me, 5.96, V(0, 0, -10), F.LANDING, "In")
Kit.act(me, 6.2, V(0, 0, -10), Kit.mix(F.LANDING, F.KNEEL, 0.4), "Out")
Kit.act(me, 6.66, V(0, 0, -10), F.VICTORY, "InOut")
Kit.act(me, 6.69, V(0, 0, 0), F.VICTORY, "Linear")
Kit.rest(me, 7.3)
Kit.act(foe, LAST, V(0, 11, -17), F.LIMP, "Linear", { spin = V(1080, 360, 0) })
Kit.reel(foe, LAST, F.FOLD, V(0, 11, -20), { moving = true })
Kit.act(foe, LAST + 0.5, V(0, 6, -75), F.THROWN, "Linear", { spin = V(1400, 360, 0) })
Kit.act(foe, LAST + 0.6, V(0, 0, -82), F.FLAT, "Linear", { spin = V(1440, 360, 0) })
Kit.act(foe, 6.68, V(0, 0, -86), F.FLAT, "Out")
Kit.act(foe, 6.7, FOE, F.FLAT, "Linear")
Kit.act(foe, 7.04, FOE, F.KNEEL, "InOut")
Kit.rest(foe, 7.42)
table.insert(hits, { at = LAST + 0.02, damage = 18 })

local rays = {}
for i = 1, 7 do
	local a = i / 7 * math.pi * 2
	local ray = Kit.zap(V(0, 0, -11), V(math.sin(a) * 30, 5 + (i * 5) % 17, -11 + math.cos(a) * 30), { WHITE, GOLD, DEEP }, 0.7, 0.5)
	ray.tier = if i % 2 == 0 then 2 else nil
	table.insert(rays, ray)
end
for _, beat in {
	{ at = 0.05, pos = "attacker", camera = { shake = 0.3, roughness = 7 }, layers = {
		Kit.gather("attacker", WHITE, GOLD, 50, 0.45), Kit.aura("TX_Fire_4x4", GOLD, DEEP, 40, 0.55, 4),
		{ kind = "Bolt", frame = "attacker", count = 5, inner = 1, length = 4, width = 0.09, dur = 0.55, color = { WHITE, GOLD }, trans = 0 },
		{ kind = "Beam", frame = "attacker", mode = "column", even = true, count = 1, ring = 0, length = 60, width = 4, taper = 1.2, dur = 0.6, grow = { 0.3, 1 }, widthCurve = { 0.3, 1, 0 }, color = col(WHITE, GOLD), brightness = 3, veil = 0.2 },
		Kit.lamp("attacker", GOLD, { 1, 5 }, { 14, 24 }, 0.55), { kind = "Sound", sound = "SFX_Oro_Chime", pitch = 1.2, volume = 0.9 },
	} },
	{ at = GO, pos = "attacker", camera = { shake = 0.6, roughness = 13, fov = 12 }, layers = Beats.shock(GOLD, hex("#c9bfae")) },
	{ at = KICK, camera = { shake = 0.9, roughness = 12, hitstop = 0.08 }, layers = Beats.join(spark(20), Beats.shock(WHITE, GOLD), Kit.line(V(0, -3, -6), V(0, 60, -9), { WHITE, GOLD, DEEP }, 3, 0.6), { Kit.wake("victim", "TX_Fire_4x4", { WHITE, GOLD, DEEP }, 24, 0.5, 4), Kit.ghost(GOLD, 0.5), { kind = "Sound", sound = "SFX_Hit_Heavy", volume = 1 } }) },
	{ at = HUSH + 0.15, pos = "attacker", layers = {
		Kit.aura("TX_Ember", GOLD, DEEP, 24, 0.5, 0.8), Kit.glow("attacker", WHITE, GOLD, num(2, 5, 16), 0.55),
		{ kind = "Mesh", shape = "ThinRing", frame = "attacker", rot = V(70, 0, 20), dur = 0.55, scale = { 9, 1 }, color = { GOLD, WHITE }, trans = { 0.7, 0 } },
		{ kind = "Light", frame = "attacker", offset = V(3, 2, 6), color = GOLD, brightness = { 2, 5 }, range = { 16, 20 }, dur = 0.55 },
		{ kind = "Sound", sound = "SFX_Oro_Chime", pitch = 0.7, volume = 1 },
	} },
	{ at = DROP + 0.04, pos = "attacker", camera = { shake = 0.6, roughness = 15, fov = 10 }, layers = Beats.join(Beats.burst(WHITE, GOLD, 20), Kit.line(HIGH + V(-6, 12, 8), V(1, -3, -12), { WHITE, GOLD, DEEP }, 6, 0.55), {
		Kit.zap(HIGH, V(0, -2, -12), { WHITE, GOLD }, 1.1, 0.5), Kit.wake("attacker", "TX_Fire_4x4", { WHITE, GOLD, DEEP }, 34, 0.26, 6), Kit.ghost(GOLD, 0.5), { kind = "Sound", sound = "SFX_Swing_Heavy", pitch = 1, volume = 1 },
	}) },
	{ at = CRASH, pos = V(0, -1, -12), camera = { shake = 1, roughness = 9, fov = 16, hitstop = 0.1 }, layers = Beats.join(spark(34), Beats.shock(WHITE, hex("#c98a3a")), Beats.rubble(1.3), Beats.smoke(hex("#e0a860"), hex("#6d5238")), rays, {
		{ kind = "Emit", frame = "ground", offset = V(0, 2, 0), over = 0.35, texture = "TX_Fire_4x4", count = 44, props = { Lifetime = range(0.6, 1.1), Speed = range(26, 62), Drag = 2.4, EmissionDirection = TOP, SpreadAngle = Vector2.new(78, 78), Rotation = range(-30, 30), Size = num(3, 7, 5), Transparency = num(0, 0.05, 0.4, 1), Color = col(WHITE, GOLD, DEEP, AMBER), Brightness = 3, LightEmission = 0.4 } },
		{ kind = "Cracks", at = 0.03, branches = 8, nodes = 5, length = 28, width = 1, dur = 2, color = { WHITE, GOLD, DEEP }, trans = { 0, 0, 0.1, 1 } },
		{ kind = "Debris", tier = 2, floor = true, count = 16, speed = 44, up = 60, size = 1.8, dur = 2, ring = 6 },
		{ kind = "Sound", sound = "SFX_Oro_Impact", volume = 1 }, { kind = "Sound", sound = "SFX_Hit_Heavy", pitch = 0.5, volume = 1 },
	}) },
	-- Patada final: el cañón dorado barre el mapa.
	{ at = LAST, pos = V(0, 10.5, -17), camera = { shake = 1, roughness = 10, fov = 18, hitstop = 0.1 }, layers = Beats.join(spark(36), Kit.line(V(0, 10.5, -15), V(0, 4, -115), { WHITE, GOLD, DEEP }, 8, 0.9), {
		Kit.zap(V(2, 11, -16), V(3, 4, -100), { WHITE, GOLD }, 1.2, 0.8), Kit.zap(V(-2, 11, -16), V(-3, 4, -100), { WHITE, GOLD }, 1.2, 0.8),
		{ kind = "Mesh", shape = "ThinRing", rot = V(90, 0, 0), dur = 0.6, scale = { 2, 18 }, color = { WHITE, GOLD }, trans = { 0, 1 } },
		{ kind = "Mesh", shape = "ThinRing", at = 0.08, offset = V(0, -1, -18), rot = V(90, 0, 0), dur = 0.6, scale = { 2, 14 }, color = { WHITE, GOLD }, trans = { 0, 1 } },
		{ kind = "Mesh", shape = "ThinRing", at = 0.16, offset = V(0, -2, -38), rot = V(90, 0, 0), dur = 0.6, scale = { 2, 11 }, color = { WHITE, DEEP }, trans = { 0, 1 } },
		Kit.wake("victim", "TX_Fire_4x4", { WHITE, GOLD, DEEP }, 44, 0.55, 8),
		{ kind = "Sound", sound = "SFX_Oro_Impact", pitch = 0.7, volume = 1 }, { kind = "Sound", sound = "SFX_Hit_Heavy", pitch = 0.4, volume = 1 },
	}) },
	{ at = LAST + 0.55, pos = V(0, 0, -82), camera = { shake = 0.6, roughness = 7 }, layers = Beats.join(spark(40), Beats.shock(WHITE, GOLD), Beats.smoke(hex("#e0a860"), hex("#6d5238")), Beats.rubble(2), {
		{ kind = "Beam", mode = "column", even = true, count = 1, ring = 0, length = 90, width = 10, taper = 0.9, dur = 0.8, grow = { 1, 1 }, widthCurve = { 1, 0.5, 0 }, color = col(WHITE, GOLD), brightness = 3, veil = 0.1 },
		{ kind = "Emit", frame = "ground", over = 0.4, texture = "TX_Fire_4x4", count = 30, props = { Lifetime = range(0.8, 1.4), Speed = range(18, 44), Drag = 1.6, EmissionDirection = TOP, SpreadAngle = Vector2.new(45, 45), Rotation = range(-20, 20), Size = num(8, 18, 16), Transparency = num(0, 0.05, 0.4, 1), Color = col(WHITE, GOLD, DEEP, AMBER), Brightness = 3, LightEmission = 0.4 } },
	}) },
} :: { any } do
	table.insert(beats, beat)
end

return Impact.finish({
	id = "OroRealII",
	displayName = "Patada Relámpago",
	dur = 7.5,
	hits = hits,
	attacker = me.keys,
	victim = foe.keys,
	shots = {
		{ at = 0, from = V(4, -1.8, -4.2), to = V(3, -1.9, -3.2), look = "attacker", fov = 64, fovTo = 54, roll = -6 },
		{ at = GO, from = V(15, 3, 9), to = V(-2, 4, 15), look = V(0, 0, -6), fov = 72, fovTo = 66, ease = "Linear" },
		{ at = KICK - 0.08, from = V(8, -2, 1), to = V(9, -2, 4), look = V(0, 1, -6), lookTo = "victim", fov = 72, fovTo = 78 },
		{ at = HUSH, from = V(5.5, -2, -6.5), to = V(4.4, -1.6, -5.4), rel = "attacker", look = "attacker", fov = 56, fovTo = 50, ease = "Linear" },
		{ at = DROP, from = V(24, 8, 18), to = V(20, 5, 14), look = "attacker", lookTo = V(0, 2, -12), fov = 78, fovTo = 74 },
		{ at = AGAIN - 0.1, from = V(-22, 10, 6), to = V(12, 11, 11), look = V(0, 8, -15), fov = 74, fovTo = 66, ease = "Linear" },
		{ at = LAST - 0.03, from = V(5, 12, -5), to = V(9, 13, 4), look = V(0, 10, -22), lookTo = V(0, 7, -60), fov = 80, fovTo = 72, ease = "Out" },
		{ at = 6.69, from = V(5, 3, 11), look = V(0, 1, -4), fov = 66 },
	},
	screen = {
		{ kind = "Dim", at = 0.02, dur = GO, amount = { 0, 0.55 } },
		{ kind = "Dim", at = GO, dur = KICK - GO, amount = 0.4 },
		{ kind = "Lines", at = GO, dur = 0.25, color = GOLD, trans = { 0.1, 1 } },
		{ kind = "Void", at = KICK + 0.02, dur = 0.09, color = BLACK, dist = 2, attacker = GOLD, victim = GOLD },
		{ kind = "Dim", at = HUSH, dur = DROP - HUSH, amount = 0.35 },
		{ kind = "Fill", at = CRASH, dur = 0.25, color = hex("#fff2c8"), trans = { 0, 1 } },
		{ kind = "Dim", at = AGAIN, dur = LAST - AGAIN, amount = 0.45 },
		{ kind = "Void", at = LAST + 0.01, dur = 0.11, color = GOLD, dist = 2, attacker = BLACK, victim = BLACK },
		{ kind = "Lines", at = LAST + 0.01, dur = 0.35, color = WHITE, trans = { 0, 1 } },
	},
	beats = beats,
}, {
	palette = { light = WHITE, color = GOLD, dark = AMBER, dust = DEEP },
	charge = { { 0.1, GO } },
	kicks = { GO, AGAIN },
	runs = { { GO + 0.05, KICK - 0.1 } },
	frames = { KICK + 0.02 },
})
