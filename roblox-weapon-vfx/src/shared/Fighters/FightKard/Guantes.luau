--!strict
-- GUANTES · RACHA GANADORA. El rival pega primero: le esquiva dos golpes por debajo, le contesta al
-- cuerpo y ya no lo suelta. Dieciocho golpes andando hacia él, un revés girando y un puñetazo volador.

local Beats = require(script.Parent.Parent.Parent.Beats)
local C = require(script.Parent.Parent.Parent.Curves)
local Impact = require(script.Parent.Parent.Parent.Impact)
local Kit = require(script.Parent.Parent.Parent.UltKit)
local Marks = require(script.Parent.Marks)
local hex = C.hex
local V = Vector3.new

local F, B, BL = Kit.F, Kit.B, Kit.BL
local WHITE, GOLD, RED, STONE = hex("#fffbe8"), hex("#ffd23c"), hex("#d8271c"), hex("#a09684")
local DODGE, DODGE2, BODY, SPIN, LIFT, FLY = 0.34, 0.62, 0.84, 2.8, 3.12, 3.86

local me, foe = Kit.actor(), Kit.actor(true)
local beats: { any }, hits: { any } = {}, {}

-- Se mete en su sitio y balancea; los dos golpes del rival le rozan la cabeza.
Kit.act(me, 0, V(0, 0, 0), F.BOXER)
Kit.act(me, 0.16, V(0, 0, -1.4), F.BOXER_L, "InOut")
Kit.act(me, DODGE - 0.04, V(0.2, 0, -2.5), F.WEAVE, "Out")
Kit.act(me, DODGE + 0.1, V(0.5, 0, -2.7), F.WEAVE, "Linear")
Kit.act(me, DODGE2 - 0.04, V(-0.3, 0, -3), F.WEAVE_L, "InOut")
Kit.act(me, DODGE2 + 0.08, V(-0.5, 0, -3.1), F.WEAVE_L, "Linear")

Kit.act(foe, 0, V(0, 0, -6), F.GUARD)
Kit.blow(foe, DODGE, B.PUNCH, V(0, 0, -6), V(0, 0, -5), { ready = 0.14 })
Kit.blow(foe, DODGE2, BL.PUNCH, V(0, 0, -5.1), V(0, 0, -4.9))

-- Respuesta: costado, costado, gancho y gancho.
local z = -3.1
local OPEN: { { any } } = { { BODY, BL.BODY, F.FOLD }, { BODY + 0.19, B.BODY, F.FOLD }, { BODY + 0.37, BL.HOOK, F.REEL_L }, { BODY + 0.54, B.HOOK, F.REEL } }
for i, it in OPEN do
	local at: number = it[1]
	local blow: any = it[2]
	Kit.act(me, at - 0.075, V(if i % 2 == 0 then 0.3 else -0.3, 0, z + 0.2), blow.load, "Out")
	Kit.act(me, at + 0.01, V(0, 0, z - 0.3), blow.hit, "In")
	if i == 4 then
		Kit.act(me, at + 0.07, V(0, 0, z - 0.4), blow.follow, "Out")
	end
	Kit.reel(foe, at, it[3], V(if i % 2 == 0 then -0.25 else 0.25, 0, z - 2.9), { moving = i > 1 })
	table.insert(hits, { at = at, damage = 4 })
	table.insert(beats, { at = at, camera = { shake = 0.5, roughness = 15, hitstop = 0.04 }, layers = Beats.join(Marks.air(GOLD, RED, 6 + i * 0.6), { Marks.sound("SFX_Hit_Heavy", 1.05 + i * 0.06), Kit.ghost(GOLD, 0.2) }) })
	z -= 0.55
end
-- La racha: catorce seguidos, cambiando de golpe y de altura y sin dejar de andar.
local SERIES = { BL.PUNCH, B.PUNCH, BL.HOOK, B.BODY, BL.PUNCH, B.HOOK, BL.BODY, B.PUNCH }
local PAIN = { F.SNAP, F.SNAP_L, F.REEL_L, F.FOLD, F.SNAP, F.REEL, F.FOLD, F.SNAP_L }
local at = BODY + 0.66
for i = 1, 14 do
	local blow, len = SERIES[(i - 1) % 8 + 1], 0.076 - i * 0.0012
	z -= 0.42
	local legs = if i % 2 == 0 then F.STRIDE else F.STRIDE_L
	local hit = Kit.mix(blow.hit, Kit.over(blow.hit, legs), 0.3)
	Kit.act(me, at + len * 0.75, V(if i % 2 == 0 then 0.25 else -0.25, 0, z), hit, "Linear")
	Kit.act(foe, at + len, V(if i % 2 == 0 then -0.2 else 0.2, 0.15, z - 2.7), Kit.mix(F.GUARD, PAIN[(i - 1) % 8 + 1], 0.85), "Linear")
	if i % 2 == 0 then
		table.insert(hits, { at = at + len * 0.75, damage = 1 })
	end
	table.insert(beats, { at = at + len * 0.75, camera = { shake = 0.25 + i * 0.015, roughness = 18 }, layers = Beats.join(
		Marks.air(if i % 3 == 0 then RED else GOLD, RED, 4.5 + i * 0.25), if i % 2 == 1 then Marks.dry(GOLD, RED, 4 + i * 0.2) else {}, { Marks.sound("SFX_Hit", 1 + i * 0.03, 0.75) }
	) })
	at += len
end
-- Se encoge, gira sobre el talón y lo cruza de un revés.
Kit.act(me, at + 0.09, V(0, 0, z + 0.3), F.WEAVE_L, "Out")
Kit.act(foe, at + 0.14, V(0, 0, z - 3), F.SPENT, "InOut")
Kit.act(me, SPIN - 0.11, V(0, 0, z), B.BACKFIST.load, "InOut", { turn = -130 })
Kit.act(me, SPIN + 0.01, V(0, 0, z - 0.5), B.BACKFIST.hit, "Linear", { turn = -230 })
Kit.act(me, SPIN + 0.09, V(0, 0, z - 0.7), B.BACKFIST.follow, "Out")
Kit.reel(foe, SPIN, F.REEL, V(0.5, 0, z - 3.8), { turn = 150, moving = true })
Kit.act(foe, LIFT - 0.03, V(0, 0, z - 4), F.REEL, "Out", { turn = 210 })
-- Gancho desde el suelo con la zurda: lo despega.
Kit.act(me, LIFT - 0.09, V(0, 0, z - 1), BL.BODY.load, "Out")
Kit.act(me, LIFT + 0.01, V(0, 0, z - 1.5), Kit.mix(BL.BODY.hit, BL.UPPER.hit, 0.5), "In")
Kit.act(me, LIFT + 0.09, V(0, 0, z - 1.6), BL.UPPER.follow, "Out")
Kit.reel(foe, LIFT, F.FOLD, V(0, 1.6, z - 4.8), { moving = true })
Kit.act(foe, 3.44, V(0, 8, z - 11), F.THROWN, "Out", { spin = V(60, 0, 0) })
Kit.act(foe, FLY - 0.02, V(0, 9, z - 15), F.LIMP, "Out", { spin = V(20, 0, 0) })
-- Corre, salta y lo alcanza arriba.
Kit.sprint(me, 3.4, 3.56, V(0, 0, z - 6), { coil = 3.32, back = 0.2 })
Kit.act(me, 3.64, V(0, 4, z - 8), F.LAUNCH, "In")
Kit.act(me, FLY - 0.08, V(0, 11.4, z - 11.6), B.OVERHAND.load, "Out")
Kit.act(me, FLY + 0.015, V(0, 9.6, z - 13), B.OVERHAND.hit, "In")
Kit.act(me, FLY + 0.1, V(0, 8.6, z - 13.6), B.OVERHAND.follow, "Out")
Kit.act(me, 4.2, V(0, 0, z - 13), F.LANDING, "In")
Kit.act(me, 4.48, V(0, 0, z - 12.6), F.LANDING, "InOut")
Kit.act(me, 4.76, V(0, 0, -6), F.BOXER, "InOut")
Kit.act(me, 4.98, V(0, 0, -1), Kit.with(F.TAUNT, { RA = V(150, 0, 26), LA = V(150, 0, -26) }), "InOut")
Kit.rest(me, 5.39)
Kit.reel(foe, FLY, F.SNAP, V(0, 7.4, z - 16.6), { moving = true })
Kit.act(foe, FLY + 0.17, V(0, 0, z - 21), F.FLAT, "In", { spin = V(0, 0, 0) })
Kit.act(foe, 4.42, V(0, 0, z - 23), F.FLAT, "Out")
Kit.act(foe, 4.64, V(0, 0, z - 23), F.FLAT, "Linear")
Kit.act(foe, 4.66, V(0, 0, -8.6), F.SPENT, "Linear") -- corte de cámara
Kit.act(foe, 5.04, V(0, 0, -7.4), F.KNEEL, "InOut")
Kit.rest(foe, 5.41)
table.insert(hits, { at = SPIN, damage = 5 })
table.insert(hits, { at = LIFT, damage = 5 })
table.insert(hits, { at = FLY, damage = 18 })

local DOWN = V(0, 0, z - 21)
for _, beat in {
	{ at = DODGE, pos = "attacker", camera = { shake = 0.2, roughness = 12, fov = -5 }, layers = { Kit.ghost(WHITE, 0.3), Kit.slash(V(0.2, 1.4, -5), V(0, 1.7, 0.5), WHITE, STONE, 0.7, 0.25, { hairs = 1 }), Marks.sound("SFX_Swing", 1) } },
	{ at = DODGE2, pos = "attacker", camera = { shake = 0.2, roughness = 12, fov = -5 }, layers = { Kit.ghost(WHITE, 0.3), Kit.slash(V(-0.2, 1.4, -5), V(0, 1.7, 0.5), WHITE, STONE, 0.7, 0.25, { hairs = 1 }), Marks.sound("SFX_Swing", 1.15) } },
	{ at = BODY + 0.66, pos = "attacker", layers = { Kit.wake("attacker", "TX_Dust_4x4", { STONE, STONE }, 20, 1.1, 3.6) } },
	{ at = SPIN, camera = { shake = 0.8, roughness = 13, hitstop = 0.07, fov = 7 }, layers = Beats.join(Marks.dry(GOLD, RED, 15), { Kit.slash(V(-4, 1, z - 1), V(5, 1.4, z - 2.4), WHITE, GOLD, 2, 0.35, { arc = -3, sweep = 0.14 }), Marks.sound("SFX_Hit_Heavy", 0.9) }) },
	{ at = LIFT, camera = { shake = 0.8, roughness = 12, hitstop = 0.07, fov = 8 }, layers = Beats.join(Marks.dry(GOLD, RED, 13), { Marks.updraft(GOLD, 22), Kit.ring(GOLD, 32, 0.4), { kind = "Crater", count = 9, radius = 3.4, size = 1.7, hold = 1.5 }, Marks.sound("SFX_Hit_Heavy", 0.8) }) },
	{ at = 3.6, pos = "attacker", layers = Beats.join(Kit.line(V(0, -2, z - 6), V(0, 11, z - 11.5), { WHITE, GOLD }, 1.6, 0.4), { Kit.ghost(GOLD, 0.3) }) },
	{ at = FLY, camera = { shake = 1, roughness = 10, fov = 14, hitstop = 0.12 }, layers = Beats.join(Marks.air(GOLD, RED, 26), Marks.dry(GOLD, RED, 22), Kit.rays(V(0, 11, z - 11), DOWN, 10, 2.4, { WHITE, GOLD, RED }, 1, 0.14), { Marks.sound("SFX_Hit_Heavy", 0.6, 1) }) },
	{ at = FLY + 0.16, pos = DOWN, camera = { shake = 1, roughness = 8, fov = 10 }, layers = Beats.join(Marks.ground(1.3, GOLD, RED), Beats.smoke(hex("#efe4c8"), STONE), Beats.shock(WHITE, STONE), Beats.burst(WHITE, GOLD, 30), { { kind = "Ridge", count = 10, length = 26, spread = 15, size = 3.4, hold = 1 }, Marks.sound("SFX_Hit_Heavy", 0.42, 1), Marks.sound("SFX_Oro_Impact", 0.9) }) },
	{ at = 4.98, pos = "attacker", layers = { { kind = "Emit", offset = V(0, 6, 0), texture = "TX_Flare4", count = 20, over = 0.3, props = { Lifetime = C.range(0.4, 0.8), Speed = C.range(2, 12), SpreadAngle = Vector2.new(180, 180), Acceleration = V(0, -16, 0), Size = C.num(0.3, 1.3, 0), Color = C.col(WHITE, GOLD), LightEmission = 0.8, Brightness = 3 } }, Marks.sound("SFX_Oro_Chime", 1) } },
} :: { any } do
	table.insert(beats, beat)
end
table.sort(hits, function(a: any, b: any)
	return a.at < b.at
end)

return Impact.finish({
	id = "FK_Guantes", displayName = "Racha Ganadora", weapon = "Guantes", glow = GOLD, cooldown = 9, snap = 1.4,
	dur = 5.44, hits = hits, attacker = me.keys, victim = foe.keys,
	shots = {
		{ at = 0, from = V(8.4, 1, 1), to = V(7.6, 0.8, -1), look = V(0, 0.2, -3), lookTo = V(0, 0.1, -4), fov = 62, fovTo = 54 },
		{ at = BODY - 0.08, from = V(-9, 0.2, -2.4), to = V(-8.8, 0.6, -4.4), look = V(0, 0, -4.6), lookTo = V(0, 0.2, -6.5), fov = 58, fovTo = 62 },
		{ at = BODY + 0.64, from = V(9, 0.6, -3.4), to = V(8.6, 1, z + 1.6), look = V(0, 0, -7), lookTo = V(0, 0.2, z - 1.6), fov = 60, fovTo = 62, ease = "Linear" },
		{ at = SPIN - 0.18, from = V(7.5, -0.8, z), to = V(8.5, -1.6, z - 1), look = V(0, 0.2, z - 2), lookTo = V(0, 1.6, z - 4), fov = 62, fovTo = 72 },
		{ at = 3.28, from = V(14, 1, z - 1), to = V(16, 5, z - 6), look = "both", fov = 70, fovTo = 72 },
		{ at = FLY - 0.03, from = V(12, 9, z - 8), to = V(15, 7, z - 10), look = V(0, 8, z - 15), lookTo = V(0, 1, z - 20), fov = 72, fovTo = 72, ease = "Out" },
		{ at = 4.65, from = V(6, 0.4, -8), to = V(5.4, 0.2, -6.4), look = V(0, 0.2, -3.6), lookTo = V(0, 0.6, -1.4), fov = 62, fovTo = 58 },
	},
	screen = { { kind = "Fill", flash = true, at = FLY + 0.08, dur = 0.16, color = GOLD, trans = { 0.5, 1 } } },
	beats = beats,
}, {
	clear = true, palette = { light = WHITE, color = GOLD, dark = hex("#3b0d08"), dust = STONE },
	charge = { { at, SPIN - 0.1 } }, kicks = { 3.4, 3.58 }, runs = { { 3.42, 3.64 } }, frames = { FLY },
})
