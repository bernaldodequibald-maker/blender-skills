--!strict
-- GALAXIA FRACTURADA (Cristal, segunda). Referencia: video 2, 4:48-5:12. Corre por un cielo
-- de luz, salta, descarga una ráfaga entre estrellas y lanza a la víctima por un túnel.

local Beats = require(script.Parent.Parent.Beats)
local C = require(script.Parent.Parent.Curves)
local Impact = require(script.Parent.Parent.Impact)
local Kit = require(script.Parent.Parent.UltKit)
local num, col, hex, range = C.num, C.col, C.hex, C.range
local V = Vector3.new

local WHITE, ICE, BLUE, MAGENTA, VIOLET, BLACK = hex("#ffffff"), hex("#a9ecff"), hex("#3fb4ff"), hex("#ff6fd8"), hex("#6a3cff"), hex("#000000")
local GLASS = Enum.Material.Glass
local LINEAR = Enum.EasingStyle.Linear
local LIFT = 40
local UP, RUN, HOP, HIT, WEB, SHOT, OUT = 0.75, 1.1, 2.5, 3.05, 4.75, 5.35, 6.5

local me, foe = Kit.actor(), Kit.actor(true)
local beats = {}
local F, B, BL = Kit.F, Kit.B, Kit.BL
local FOE = V(0, 0, -6)
Kit.act(me, 0, V(0, 0, 0), Kit.IDLE)
Kit.act(me, 0.34, V(0, 0, 0), F.HOLD, "Out")
Kit.act(me, UP - 0.12, V(0, 0, 0), Kit.with(F.SQUAT, { HD = V(60, 0, 0) }), "InOut")
Kit.act(me, UP + 0.05, V(0, 3, 1), F.LAUNCH, "In")
Kit.act(me, RUN, V(0, LIFT, 30), Kit.mix(F.COIL, F.PUSH, 0.15), "Linear")
Kit.act(foe, 0, FOE, Kit.IDLE)
Kit.act(foe, 0.5, FOE, F.GUARD, "Out")
Kit.act(foe, UP, FOE, Kit.mix(F.GUARD, F.FOLD, 0.2), "Linear")
Kit.act(foe, RUN, V(0, LIFT, -34), F.LIMP, "In")
Kit.act(foe, 2.1, V(0, LIFT + 1.4, -34), Kit.mix(F.LIMP, F.THROWN, 0.35), "InOut", { spin = V(-14, 0, 8) })
Kit.act(foe, HIT, V(0, LIFT + 2, -34), F.LIMP, "InOut", { spin = V(-6, 0, 0) })
-- Carrera de 50 studs con zancada de verdad: la pose es el contacto de cada paso.
-- Aterriza agachado, sale empujando y cada paso es un apoyo y un empuje.
Kit.act(me, RUN + 0.1, V(0, LIFT - 0.2, 30.3), F.COIL, "Out")
Kit.sprint(me, RUN + 0.1, HOP - 0.13, V(0, LIFT, -12.9), { step = 0.062 })
Kit.act(me, HOP, V(0, LIFT - 0.4, -14.5), F.SQUAT, "Out")
Kit.act(me, HOP + 0.3, V(0, LIFT + 9, -24), F.TUCK, "Out", { spin = V(-230, 0, 0) })
Kit.act(me, HIT - 0.1, V(0, LIFT + 7, -28.5), B.PUNCH.load, "InOut", { spin = V(-360, 0, 0) })
Kit.act(me, HIT + 0.015, V(0, LIFT + 2, -31.2), B.PUNCH.hit, "In")

local hits = { { at = HIT, damage = 4 } }
-- Ráfaga: puños alternos y la víctima temblando.
for i = 1, 14 do
	local at = HIT + 0.1 * i
	local right = i % 2 == 0
	local z = -31.4 - 0.35 * i
	-- Cada puño sale del hombro que el otro acaba de echar atrás.
	local arms = if right then B.PUNCH else BL.PUNCH
	Kit.act(me, at, V(if right then 0.4 else -0.4, LIFT + 2 + 0.25 * (i % 3), z), Kit.mix(arms.hit, (if right then BL.PUNCH else B.PUNCH).hit, if i % 4 < 2 then 0.12 else 0.2), "InOut")
	Kit.act(foe, at + 0.02, V(if right then -0.7 else 0.7, LIFT + 2.2 + 0.5 * (i % 2), z - 2.8), if i % 5 == 0 then F.FOLD elseif right then F.REEL else F.REEL_L, "Out", { spin = V(6, 0, if right then 8 else -8) })
	if i % 2 == 0 then
		table.insert(hits, { at = at, damage = 1 })
	end
	local tone = ({ BLUE, MAGENTA, VIOLET })[i % 3 + 1]
	table.insert(beats, { at = at, pos = V(if right then 0.9 else -0.9, LIFT + 2.4 + 0.6 * (i % 3), z - 2), camera = { shake = 0.4, roughness = 17 }, layers = Beats.join(Beats.burst(WHITE, tone, 3 + i * 0.1), {
		{ kind = "Mesh", shape = ({ "Polygon4", "Polygon5", "Polygon6" })[i % 3 + 1], rot = V(90, 25 * i, 0), dur = 0.3, scale = { 0.6, 5 }, color = { WHITE, tone }, trans = { 0, 1 } },
		{ kind = "Shards", mode = "radial", count = 5, size = 1.5, burst = 34, dur = 0.5, color = tone, material = GLASS },
		{ kind = "Sound", sound = "SFX_Hit", pitch = 0.9 + 0.04 * i, volume = 0.9 },
		{ kind = "Sound", sound = "SFX_Cristal_Shatter", pitch = 1.2, volume = 0.35 },
	}) })
end
local Z = -36.3
Kit.act(me, WEB - 0.06, V(0, LIFT + 1.4, Z + 3), Kit.mix(B.PALM.load, B.PALM.hit, 0.14), "Out")
Kit.act(me, SHOT - 0.08, V(0, LIFT + 1, Z + 3.9), Kit.mix(B.PALM.hit, B.PALM.load, 1.08), "Linear")
Kit.act(me, SHOT + 0.01, V(0, LIFT + 2, Z + 0.4), B.PUNCH.hit, "In")
Kit.act(me, SHOT + 0.09, V(0, LIFT + 2, Z - 0.6), B.PUNCH.follow, "Out")
Kit.act(me, SHOT + 0.4, V(0, LIFT + 2, Z - 0.8), B.PUNCH.hit, "InOut")
Kit.act(me, OUT, V(0, LIFT + 2, Z - 0.8), Kit.mix(B.PUNCH.hit, B.PUNCH.follow, 0.35), "Linear")
Kit.act(foe, WEB, V(0, LIFT + 2.4, Z - 3), F.LIMP, "Out", { spin = V(0, 0, 0) })
Kit.reel(foe, SHOT, F.FOLD, V(0, LIFT + 2.4, Z - 5), { spin = V(0, 0, 0) })
Kit.act(foe, SHOT + 0.4, V(0, LIFT + 3, Z - 32), F.THROWN, "Linear", { spin = V(210, 60, 0) })
Kit.act(foe, OUT, V(0, LIFT + 4, Z - 85), F.LIMP, "Linear", { spin = V(860, 200, 0) })
table.insert(hits, { at = SHOT + 0.02, damage = 10 })
-- Corte: la víctima cae como un cometa donde empezó todo.
Kit.act(me, OUT + 0.02, V(0, 0, 0), B.PUNCH.hit, "Linear")
Kit.act(me, 7.05, V(0, 0, 0), Kit.mix(B.PUNCH.hit, F.STANCE, 0.3), "InOut")
Kit.act(me, 7.5, V(0, 0, 0), F.VICTORY, "InOut")
Kit.rest(me, 8.3)
Kit.act(foe, OUT + 0.02, V(8, 40, -26), F.LIMP, "Linear", { spin = V(950, 200, 0) })
Kit.act(foe, OUT + 0.3, V(0, 0, -9), F.FLAT, "In", { spin = V(1080, 360, 0) })
Kit.act(foe, 7.7, V(0, 0, -8), F.FLAT, "Linear")
Kit.act(foe, 8.02, V(0, 0, -7), F.KNEEL, "InOut")
Kit.rest(foe, 8.42)
table.insert(hits, { at = OUT + 0.33, damage = 26 })

-- Rayas curvas que pasan de largo durante la carrera.
local lanes = Kit.rays(V(0, LIFT + 1, -75), V(0, LIFT + 1, 45), 24, 11, { WHITE, MAGENTA, ICE, WHITE }, 0.7, 1.3)
for i, layer in lanes do
	layer.arc = if i % 2 == 0 then 6 else -6
end
-- Anillos del túnel, uno detrás de otro.
local tunnel = {}
for i = 0, 13 do
	table.insert(tunnel, { kind = "Mesh", at = 0.055 * i, shape = ({ "Polygon6", "TornRing", "Polygon5" })[i % 3 + 1], frame = "stage", offset = V(0, LIFT + 2, Z - 6 - 6.5 * i), rot = V(90, 20 * i, 0), dur = 0.75, spin = if i % 2 == 0 then 120 else -120, scale = { 2, 11, 14 }, color = ({ BLUE, MAGENTA, VIOLET })[i % 3 + 1], trans = { 0, 0.15, 1 } })
end
local function stars(count: number, over: number): any
	return { kind = "Emit", over = over, texture = "TX_Flare4", count = count, props = { Lifetime = range(0.5, 1.2), Speed = range(10, 34), Shape = Enum.ParticleEmitterShape.Sphere, SpreadAngle = Vector2.new(180, 180), Drag = 1, Rotation = range(0), Size = num(0, 1.8, 0), Color = col(WHITE, ICE, MAGENTA), Brightness = 6, LightEmission = 1 } }
end

for _, beat in {
	{ at = 0.15, pos = "attacker", layers = {
		Kit.gather("attacker", WHITE, BLUE, 40, 0.5),
		{ kind = "Mesh", shape = "Polygon6", frame = "ground", dur = 0.9, spin = 120, scale = { 1, 9, 10 }, color = { WHITE, BLUE }, trans = { 0, 0.1, 1 } },
		{ kind = "Orbit", shape = "Spike", even = true, count = 12, size = 3, radius = { 9, 8, 4 }, rise = { -2, 1, 4 }, turns = 0.6, color = { ICE, MAGENTA }, material = GLASS, trans = 0.1, dur = 0.65, fling = 60 },
		{ kind = "Sound", sound = "SFX_Cristal_Form", volume = 1 },
	} },
	{ at = UP, pos = "attacker", camera = { shake = 0.8, roughness = 12, fov = 12 }, layers = Beats.join(Beats.shock(WHITE, ICE), Kit.line(V(0, -3, 0), V(0, 70, 6), { WHITE, BLUE }, 4, 0.5)) },
	{ at = RUN - 0.05, pos = V(0, LIFT, 0), camera = { shake = 0.3, roughness = 14 }, layers = Beats.join(lanes, {
		Kit.wake("attacker", "TX_Glow", { WHITE, MAGENTA, VIOLET }, 44, 1.5, 3.4),
		Kit.wake("attacker", "TX_Shard", { WHITE, ICE, MAGENTA }, 50, 1.5, 1.1),
		{ kind = "Light", frame = "attacker", offset = V(0, 45, 20), color = hex("#ffd6f3"), brightness = { 5, 5 }, range = { 60, 60 }, dur = 1.5 },
		{ kind = "Sound", sound = "SFX_Swing_Heavy", pitch = 1, volume = 1 },
	}) },
	{ at = RUN + 0.4, pos = "attacker", layers = { Kit.ghost(MAGENTA, 0.4) } }, { at = RUN + 0.8, pos = "attacker", layers = { Kit.ghost(BLUE, 0.4) } }, { at = RUN + 1.2, pos = "attacker", layers = { Kit.ghost(MAGENTA, 0.4) } },
	{ at = HOP, pos = "attacker", camera = { shake = 0.5, roughness = 12 }, layers = Beats.join(Beats.burst(WHITE, BLUE, 12), {
		{ kind = "Mesh", shape = "Polygon6", frame = "impact", offset = V(0, -3, 0), dur = 0.5, scale = { 1, 11 }, color = { WHITE, BLUE }, trans = { 0, 1 } }, Kit.ghost(ICE, 0.5),
		{ kind = "Emit", frame = "impact", offset = V(0, 0, -20), over = 2.2, texture = "TX_Flare4", count = 1, props = { Lifetime = range(0.1), Speed = range(0), Size = num(0, 0) } },
	}) },
	{ at = HIT, pos = V(0, LIFT + 2, -33), camera = { shake = 0.9, roughness = 13, hitstop = 0.08, fov = 10 }, layers = Beats.join(Beats.burst(WHITE, MAGENTA, 12), {
		stars(46, 1.6),
		{ kind = "Orbit", frame = "impact", shape = "Spike", count = 24, size = 4.5, radius = { 16, 13, 13 }, rise = { -6, -6, -5 }, spread = 12, turns = 0.8, color = { ICE, BLUE, MAGENTA }, material = GLASS, trans = 0.1, dur = WEB - HIT, fling = 60 },
		{ kind = "Light", offset = V(6, 5, 12), color = WHITE, brightness = { 6, 6 }, range = { 40, 40 }, dur = SHOT - HIT },
		{ kind = "Sound", sound = "SFX_Hit_Heavy", volume = 1 },
	}) },
	-- El aire se agrieta como un cristal.
	{ at = WEB, pos = V(0, LIFT + 2.4, Z - 4), camera = { shake = 0.4, roughness = 8 }, layers = {
		{ kind = "Bolt", count = 16, nodes = 5, jag = 0.09, every = 9, length = 26, width = 0.55, dur = SHOT - WEB + 0.12, color = { WHITE, hex("#46ffe0") }, trans = 0 },
		{ kind = "Mesh", shape = "Polygon5", rot = V(90, 10, 0), dur = 0.65, ease = LINEAR, scale = { 1, 5, 6 }, color = hex("#46ffe0"), trans = 0 },
		{ kind = "Mesh", shape = "Polygon6", rot = V(90, 40, 0), dur = 0.65, ease = LINEAR, scale = { 1, 11, 13 }, color = hex("#46ffe0"), trans = 0 },
		Kit.gather("attacker", WHITE, hex("#46ffe0"), 50, 0.45),
		{ kind = "Sound", sound = "SFX_Cristal_Form", pitch = 0.7, volume = 1 },
	} },
	{ at = SHOT, pos = V(0, LIFT + 2.4, Z - 3), camera = { shake = 1, roughness = 11, hitstop = 0.1, fov = 20 }, layers = Beats.join(tunnel, Beats.burst(WHITE, BLUE, 30), Kit.line(V(-5, LIFT - 2, Z), V(-5, LIFT, Z - 110), ICE, 0.7, 1), Kit.line(V(5, LIFT + 6, Z), V(5, LIFT + 8, Z - 110), MAGENTA, 0.7, 1), Kit.line(V(4, LIFT - 3, Z), V(4, LIFT - 1, Z - 110), BLUE, 0.7, 1), {
		Kit.wake("victim", "TX_Shard", { WHITE, ICE, MAGENTA }, 50, 1, 1.4),
		{ kind = "Shards", mode = "radial", count = 26, size = 4, burst = 60, dur = 0.9, color = ICE, material = GLASS },
		{ kind = "Sound", sound = "SFX_Cristal_Shatter", pitch = 0.6, volume = 1 }, { kind = "Sound", sound = "SFX_Hit_Heavy", pitch = 0.5, volume = 1 },
	}) },
	{ at = OUT + 0.02, pos = "victim", layers = Beats.join(Kit.line(V(12, 60, -34), V(0, -3, -9), { WHITE, ICE, BLUE }, 5, 0.6), { Kit.wake("victim", "TX_Glow", { WHITE, ICE, BLUE }, 22, 0.28, 6) }) },
	{ at = OUT + 0.3, pos = V(0, -1, -9), camera = { shake = 1, roughness = 9, fov = 14, hitstop = 0.09 }, layers = Beats.join(Beats.burst(WHITE, ICE, 34), Beats.shock(WHITE, hex("#b8d6e6")), Beats.rubble(0.9), {
		{ kind = "Spikes", count = 18, radius = 6, size = 11, lean = 28, hold = 0.9, color = { WHITE, ICE, BLUE }, trans = 0.05 },
		{ kind = "Spikes", at = 0.05, count = 16, radius = 12, size = 7, lean = 44, hold = 0.85, color = { ICE, MAGENTA }, trans = 0.1 },
		{ kind = "Cracks", at = 0.03, angular = true, branches = 10, nodes = 6, length = 26, width = 0.8, dur = 1.7, color = { WHITE, ICE, BLUE }, trans = { 0, 0, 0.2, 1 } },
		{ kind = "Light", offset = V(5, 9, 17), color = ICE, brightness = { 9, 5, 0 }, range = { 40, 40 }, dur = 1.4 },
		{ kind = "Sound", sound = "SFX_Cristal_Shatter", pitch = 0.7, volume = 1 }, { kind = "Sound", sound = "SFX_Hit_Heavy", pitch = 0.5, volume = 1 },
	}) },
} :: { any } do
	table.insert(beats, beat)
end

return Impact.finish({
	id = "CristalII",
	displayName = "Galaxia Fracturada",
	dur = 8.5,
	hits = hits,
	attacker = me.keys,
	victim = foe.keys,
	shots = {
		{ at = 0, from = V(1.6, 1.3, -5), to = V(0.8, 1.5, -3.6), look = V(0, 1.5, 0), fov = 56, fovTo = 46 },
		{ at = UP - 0.05, from = V(8, 0, 9), to = V(10, 2, 10), rel = "attacker", look = "attacker", fov = 72, fovTo = 76 },
		{ at = RUN + 0.02, from = V(12, 0.6, -1), to = V(9, 0.2, 1), rel = "attacker", look = "attacker", lift = V(0, 0.4, -1.5), fov = 58, fovTo = 64, ease = "Linear" },
		{ at = 1.85, from = V(-3.5, -1.6, -8), to = V(-3, -1.4, -9), rel = "attacker", look = "attacker", fov = 66, fovTo = 72, roll = -8, ease = "Linear" },
		{ at = HOP - 0.05, from = V(9, -2, 9), to = V(8, -1, 11), rel = "attacker", look = "both", fov = 72, fovTo = 66 },
		{ at = HIT, from = V(8, 1, 4), to = V(7, 0, -6), rel = "attacker", look = "both", fov = 66, fovTo = 62, ease = "Linear" },
		{ at = 3.85, from = V(-3, 1.8, 4.4), to = V(-3.6, 2, 5.4), rel = "attacker", look = "victim", fov = 72, fovTo = 66, roll = 6 },
		{ at = WEB, from = V(1.5, 1.4, 13), to = V(1, 1.2, 10), rel = "attacker", look = "victim", fov = 66, fovTo = 60 },
		{ at = SHOT, from = V(1.6, 2, 7), to = V(0, 0.6, 9), rel = "victim", look = "victim", fov = 84, fovTo = 92, rollTo = 40, ease = "Linear" },
		{ at = OUT + 0.01, from = V(9, 2, 14), to = V(12, 5, 20), look = V(0, 2, -8), fov = 74, fovTo = 66, ease = "Out" },
	},
	screen = {
		{ kind = "Dim", at = 0.1, dur = UP, amount = { 0, 0.6 } },
		{ kind = "Fill", at = RUN - 0.12, dur = 0.26, color = WHITE, trans = { 1, 0, 1 } },
		{ kind = "Void", at = RUN, dur = HOP - RUN, color = { hex("#b01560"), hex("#7a2bd0") }, dist = 45 },
		{ kind = "Void", at = HOP, dur = WEB - HOP, color = { hex("#2a1a86"), hex("#5a1f8f"), hex("#231a78") }, dist = 45 },
		{ kind = "Void", at = WEB, dur = SHOT - WEB, color = hex("#02110f"), dist = 45 },
		{ kind = "Dim", at = WEB, dur = SHOT - WEB, amount = 0.5 },
		{ kind = "Card", at = WEB + 0.02, dur = 0.3, text = "晶界", color = hex("#46ffe0"), back = hex("#041a18") },
		{ kind = "Void", at = SHOT, dur = 0.1, color = WHITE, dist = 2, attacker = BLACK, victim = BLACK },
		{ kind = "Lines", at = SHOT, dur = 0.4, color = BLUE, trans = { 0, 1 } },
		{ kind = "Void", at = SHOT + 0.1, dur = OUT - SHOT - 0.1, color = { hex("#1a1260"), hex("#8a1f7a") }, dist = 45 },
		{ kind = "Fill", at = OUT - 0.12, dur = 0.3, color = WHITE, trans = { 1, 0, 1 } },
	},
	beats = beats,
}, {
	palette = { light = WHITE, color = ICE, dark = VIOLET, dust = ICE },
	charge = { { 0.3, UP } },
	kicks = { UP, RUN + 0.1, HOP },
	runs = { { RUN + 0.14, HOP - 0.1 } },
	frames = { HIT + 0.02 },
})
