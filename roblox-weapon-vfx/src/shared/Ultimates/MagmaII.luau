--!strict
-- ÚLTIMO ALIENTO (Magma, segunda). Referencia: video 4, 8:22-8:38. Una brasa en el pecho,
-- arrolla a la víctima por el suelo, la remata en el aire y la estrella: atardecer en siluetas.

local Beats = require(script.Parent.Parent.Beats)
local C = require(script.Parent.Parent.Curves)
local Kit = require(script.Parent.Parent.UltKit)
local num, col, hex, range = C.num, C.col, C.hex, C.range
local V = Vector3.new

local WHITE, BLACK = hex("#ffffff"), hex("#000000")
local CORE, HOT, LAVA, EMBER = hex("#fff0b0"), hex("#ffa21f"), hex("#ff4a0a"), hex("#a11802")
local FIRE = { CORE, HOT, LAVA, EMBER }
local TOP = Enum.NormalId.Top
local GO, WALL, LEAP, INK, CRASH, DUSK = 1.25, 2.35, 2.7, 4.3, 4.85, 5.35

local function flames(frame: string, count: number, over: number, size: number, speed: number): any
	return { kind = "Emit", frame = frame, follow = true, over = over, texture = "TX_Fire_4x4", count = count, props = { Lifetime = range(0.35, 0.7), Speed = range(speed * 0.4, speed), Drag = 1, EmissionDirection = TOP, SpreadAngle = Vector2.new(40, 40), Rotation = range(-25, 25), Size = num(size * 0.7, size, size * 0.8), Transparency = num(0, 0.1, 1), Color = col(CORE, HOT, LAVA, EMBER), Brightness = 3, LightEmission = 0.4 } }
end
local function boom(size: number): { any }
	return Beats.join(Beats.burst(CORE, LAVA, size), {
		{ kind = "Emit", texture = "TX_Fire_4x4", count = 16, props = { Lifetime = range(0.35, 0.7), Speed = range(14, 40), Drag = 4, SpreadAngle = Vector2.new(180, 180), Rotation = range(-180, 180), Size = num(size * 0.2, size * 0.5, size * 0.4), Transparency = num(0, 0.1, 1), Color = col(CORE, HOT, LAVA, EMBER), Brightness = 3, LightEmission = 0.4 } },
		{ kind = "Emit", texture = "TX_Ember", count = 30, props = { Lifetime = range(0.5, 1.1), Speed = range(20, 60), Drag = 2.5, SpreadAngle = Vector2.new(180, 180), Size = num(0.8, 0.5, 0), Color = col(CORE, HOT, LAVA), Brightness = 6 } },
		Kit.lamp("impact", HOT, { 9, 0 }, { 30, 36 }, 0.4),
		{ kind = "Sound", sound = "SFX_Magma_Burst", pitch = 1.1, volume = 0.9 },
		{ kind = "Sound", sound = "SFX_Hit_Heavy", pitch = 0.9, volume = 1 },
	})
end

local me, foe = Kit.actor(), Kit.actor(true)
local beats = {}
-- Avanza un paso, brazo izquierdo abierto y la brasa latiendo en la mano derecha.
local HEART = Kit.with(Kit.STAND, { RA = V(48, 0, -30), RE = V(98, 0, 0), RW = V(16, 0, 0), LA = V(8, 0, -84), LE = V(12, 0, 0), LW = V(24, 0, 0), RL = V(20, 0, 8), RK = V(-16, 0, 0), LL = V(-18, 0, -8), WS = V(-10, 0, 0), HD = V(-30, 0, 0) })
Kit.go(me, 0, V(0, 0, 0), Kit.IDLE)
Kit.go(me, 0.3, V(0, 0, -0.4), HEART, "Out")
Kit.go(me, 0.55, V(0, 0, -0.4), Kit.with(HEART, { RA = V(52, 0, -30), WS = V(-16, 0, 0) }), "Linear")
Kit.go(me, 0.85, V(0, 0, -0.4), Kit.with(HEART, { RA = V(56, 0, -34), RE = V(108, 0, 0), WS = V(-22, 0, 0), HD = V(-34, 0, 0) }), "Linear")
-- La aprieta cruzando el brazo y echa el puño atrás, muy abierto de piernas.
Kit.go(me, 1, V(0, 0, 0), Kit.with(Kit.CROUCH, { RA = V(74, 0, -58), RE = V(84, 0, 0), LA = V(-30, 0, -40), RL = V(56, 0, 22), RK = V(-64, 0, 0), LL = V(-26, 0, -22), LK = V(-30, 0, 0), WS = V(-20, 34, 0), PS = V(0, -0.7, 0) }), "Out")
Kit.go(me, GO, V(0, 0, 0.9), Kit.with(Kit.COCK, { WS = V(-14, -56, 0), PS = V(0, -0.9, 0) }), "InOut")
Kit.go(me, GO + 0.12, V(0, 0, -4), Kit.PUNCH, "In")
-- Arrolla a la víctima 32 studs, a zancadas.
Kit.go(foe, 0, V(0, 0, -6), Kit.IDLE)
Kit.go(foe, GO + 0.1, V(0, 0, -6), Kit.with(Kit.IDLE, { RA = V(44, 0, 8), RE = V(92, 0, 0), LA = V(48, 0, -8), LE = V(96, 0, 0) }))
for i = 1, 8 do
	local z = -4 - 32 * (i / 8) ^ 1.15
	Kit.go(me, GO + 0.12 + 0.115 * i, V(0, 0.2, z), Kit.with(Kit.low(i), { RA = V(124, 0, 10), RE = V(4, 0, 0), RW = V(0, 0, 0) }), "Linear")
	Kit.go(foe, GO + 0.12 + 0.115 * i, V(0, 0.8 + 0.4 * (i % 2), z - 2.6), Kit.with(if i % 2 == 0 then Kit.GUT else Kit.HURT, { RT = V(34, 0, 10 * (i % 2)) }), "Linear")
end
Kit.go(me, WALL, V(0, 0, -38), Kit.with(Kit.COCK, { RA = V(-46, 0, 20), WS = V(-34, -40, 0), RL = V(70, 0, 10), RK = V(-96, 0, 0), PS = V(0, -1.2, 0) }), "Out")
Kit.go(me, WALL + 0.12, V(0, 1, -39), Kit.UPPER, "In")
Kit.go(foe, WALL + 0.08, V(0, 0.5, -41), Kit.HURT, "Linear")
Kit.go(foe, LEAP + 0.25, V(0, 26, -42), Kit.with(Kit.FLOAT, { RT = V(300, 0, 0) }), "Out")
Kit.go(me, LEAP, V(0, 0, -38), Kit.with(Kit.READY, { HD = V(60, 0, 0) }))

-- Zigzag en el aire: la víctima sale despedida a cada golpe y él ya está allí.
local AIR = { V(0, 28, -42), V(16, 34, -34), V(-15, 40, -46), V(12, 46, -50), V(0, 52, -38) }
local hits = { { at = GO + 0.13, damage = 6 }, { at = WALL + 0.12, damage = 5 } }
local hops = {}
for i, spot in AIR do
	local at = LEAP + 0.28 * i
	table.insert(hops, { at, spot + V(0, 0, 2.4), ({ Kit.HOOK, Kit.PUNCH, Kit.KICK, Kit.UPPER, Kit.PUNCH })[i] })
	Kit.go(foe, math.max(at, LEAP + 0.26 + 0.01 * i), spot, Kit.with(Kit.HURT, { RT = V(360 + 90 * i, 80 * i, 0) }), "Out")
	table.insert(hits, { at = at, damage = 2 })
	table.insert(beats, { at = at, pos = spot, camera = { shake = 0.6, roughness = 14, hitstop = 0.035 }, layers = boom(12 + i) })
end
for _, beat in Kit.rush(me, hops, function(from, to, _)
	return { pos = to, layers = Beats.join({ Kit.slash(from, to, CORE, LAVA, 2.2, 0.45, { arc = 5, hairs = 6 }) }, { Kit.ghost(HOT), { kind = "Sound", sound = "SFX_Swing_Heavy", pitch = 1.2, volume = 0.7 } }) }
end) do
	table.insert(beats, beat)
end
local TOPSPOT = V(0, 52, -38)
-- Brazos en cruz, se encoge y cae con el puño por delante.
Kit.go(me, INK - 0.08, TOPSPOT + V(0, 4, 2.4), Kit.SPREAD, "Out", TOPSPOT + V(0, 0, -5))
Kit.go(me, INK + 0.16, TOPSPOT + V(0, 5, 3), Kit.with(Kit.CLING, { RA = V(170, 0, 20), RE = V(96, 0, 0), RT = V(-10, 0, 0) }), "Out")
Kit.go(foe, INK, TOPSPOT + V(0, 0, -1), Kit.with(Kit.FLOAT, { RT = V(810, 400, 0) }), "Linear")
Kit.go(me, CRASH, V(0, 0.3, -34), Kit.with(Kit.PUNCH, { RT = V(-75, 0, 0) }), "In")
Kit.go(foe, CRASH, V(0, 0, -37), Kit.with(Kit.FLAT, { RT = V(808, 360, 0) }), "In")
-- Atardecer: él de rodillas, ella tendida.
Kit.go(me, DUSK, V(3, 0, -34), Kit.CROUCH, "Out", V(0, 0, -37))
Kit.go(me, 7.1, V(3, 0, -34), Kit.with(Kit.CROUCH, { HD = V(-26, 0, 0), WS = V(-34, 0, 0), RA = V(50, 0, 6), RE = V(30, 0, 0) }), "Linear")
Kit.go(me, 7.12, V(0, 0, 0), Kit.CROUCH, "Linear", V(0, 0, -6))
Kit.home(me, 7.9)
Kit.go(foe, 7.1, V(0, 0, -37), Kit.with(Kit.FLAT, { RT = V(808, 360, 0) }), "Linear")
Kit.go(foe, 7.12, V(0, 0, -6), Kit.with(Kit.FLAT, { RT = V(808, 360, 0) }), "Linear")
Kit.home(foe, 7.95, Kit.with(Kit.IDLE, { RT = V(720, 360, 0) }))
table.insert(hits, { at = CRASH + 0.03, damage = 28 })

for _, beat in {
	{ at = 0.2, pos = "attacker", layers = {
		{ kind = "Mesh", shape = "Ball", frame = "attacker", offset = V(0.55, 1.05, -2.15), dur = 0.75, scale = { 0.02, 0.26, 0.18, 0.3, 0.2, 0.32, 0.22, 0.34 }, material = Enum.Material.Neon, color = { LAVA, hex("#ff2a1a"), HOT }, trans = 0 },
		Kit.gather("attacker", CORE, LAVA, 40, 0.8),
		flames("attacker", 16, 0.9, 1.6, 9),
		{ kind = "Light", frame = "attacker", offset = V(0, 0.6, -4), color = LAVA, brightness = { 0, 2, 1, 3, 5 }, range = { 10, 16 }, dur = 1.05 },
		{ kind = "Sound", sound = "SFX_Magma_Sizzle", volume = 1 },
	} },
	{ at = GO + 0.12, camera = { shake = 0.9, roughness = 12, hitstop = 0.07, fov = 16 }, layers = Beats.join(boom(18), Beats.shock(CORE, hex("#6d4a3a"))) },
	{ at = GO + 0.15, pos = "attacker", camera = { shake = 0.6, roughness = 12 }, layers = {
		flames("attacker", 44, 1, 3.2, 12), Kit.wake("victim", "TX_Smoke_4x4", { hex("#8a4a2a"), hex("#33241f") }, 30, 1, 6),
		Kit.wake("attacker", "TX_Ember", FIRE, 60, 1, 0.8),
	} },
	-- Dos surcos ardiendo en el suelo.
	{ at = GO + 0.2, pos = V(0, 0, -6), layers = Beats.join(Kit.line(V(-2.2, -2.9, -4), V(-2.2, -2.9, -46), { CORE, HOT, LAVA, EMBER }, 0.5, 2.2), Kit.line(V(2.2, -2.9, -4), V(2.2, -2.9, -46), { CORE, HOT, LAVA, EMBER }, 0.5, 2.2), {
		{ kind = "Ridge", count = 14, length = 32, spread = 11, size = 1.7, over = 0.9, hold = 1.4 },
	}) },
	{ at = WALL + 0.12, pos = V(0, 1, -41), camera = { shake = 0.9, roughness = 12, hitstop = 0.07 }, layers = Beats.join(boom(20), Beats.shock(CORE, hex("#6d4a3a")), Beats.rubble(1.2), {
		{ kind = "Beam", mode = "column", even = true, count = 1, ring = 0, length = 60, width = 5, taper = 0.3, dur = 0.5, grow = { 0.4, 1 }, widthCurve = { 1, 0.5, 0 }, color = col(CORE, LAVA), brightness = 3, veil = 0.1 },
	}) },
	{ at = INK + 0.14, pos = TOPSPOT, camera = { shake = 0.8, roughness = 14 }, layers = Beats.join(boom(26), Kit.line(TOPSPOT + V(0, 12, 0), V(0, -3, -37), { CORE, HOT, LAVA }, 3, 0.45), {
		flames("attacker", 36, 0.42, 5, 10), Kit.ghost(HOT),
	}) },
	{ at = CRASH + 0.02, pos = V(0, -1, -37), camera = { shake = 1, roughness = 8, fov = 16, hitstop = 0.1 }, layers = Beats.join(boom(40), Beats.shock(CORE, hex("#5d443a")), Beats.rubble(1.2), {
		{ kind = "Beam", mode = "column", even = true, count = 1, ring = 0, length = 95, width = 10, taper = 1, dur = 0.6, grow = { 1, 1 }, widthCurve = { 1, 0.6, 0 }, color = col(WHITE, HOT), brightness = 3, veil = 0.05 },
		{ kind = "Mesh", shape = "ThinRing", frame = "ground", offset = V(0, 4, 0), dur = 0.5, scale = { 3, 20 }, color = { CORE, LAVA }, trans = { 0, 1 } },
		{ kind = "Mesh", shape = "ThinRing", frame = "ground", offset = V(0, 11, 0), at = 0.05, dur = 0.5, scale = { 3, 15 }, color = { hex("#c06bff"), LAVA }, trans = { 0, 1 } },
		{ kind = "Cracks", at = 0.03, branches = 10, nodes = 6, length = 24, width = 1, dur = 2.4, color = { CORE, HOT, LAVA, EMBER }, trans = { 0, 0, 0.1, 1 } },
		{ kind = "Emit", at = 0.1, frame = "ground", ring = 10, over = 0.2, texture = "TX_Fire_4x4", count = 30, props = { Lifetime = range(0.25, 0.4), Speed = range(8, 22), Drag = 1.4, EmissionDirection = TOP, SpreadAngle = Vector2.new(25, 25), Rotation = range(-14, 14), Size = num(4, 9, 8), Transparency = num(0, 0.05, 0.4, 1), Color = col(CORE, HOT, LAVA, EMBER), Brightness = 3, LightEmission = 0.3 } },
		{ kind = "Sound", sound = "SFX_Hit_Heavy", pitch = 0.4, volume = 1 },
	}) },
	{ at = DUSK, pos = V(0, 0, -37), layers = {
		{ kind = "Mesh", shape = "Ball", frame = "stage", offset = V(-4.5, 2.4, -43), dur = 1.75, material = Enum.Material.Neon, scale = { 3.6, 3.9, 4 }, color = { hex("#fff3c4"), CORE }, trans = { 0, 0, 0.1 } },
		{ kind = "Emit", frame = "ground", over = 1.4, texture = "TX_Ember", count = 40, props = { Lifetime = range(0.8, 1.6), Speed = range(3, 12), EmissionDirection = TOP, SpreadAngle = Vector2.new(70, 70), Acceleration = V(0, 5, 0), Size = num(0.6, 0.4, 0), Color = col(CORE, LAVA), Brightness = 6 } },
	} },
} :: { any } do
	table.insert(beats, beat)
end

return {
	id = "MagmaII",
	displayName = "Último Aliento",
	dur = 8,
	hits = hits,
	attacker = me.keys,
	victim = foe.keys,
	shots = {
		{ at = 0, from = V(-3.6, 1.7, -5.2), to = V(-2.7, 1.6, -4.6), look = V(0, 0.7, -0.6), fov = 64, fovTo = 54 },
		{ at = GO - 0.12, from = V(9, 0.4, -4), to = V(8, 0.2, -9), rel = "attacker", look = "both", fov = 72, fovTo = 82, ease = "Out" },
		{ at = 1.85, from = V(-9, -0.6, -8), to = V(-9, 0.6, 2), rel = "attacker", look = "both", fov = 74, fovTo = 70, ease = "Linear" },
		{ at = WALL - 0.05, from = V(12, 1, 9), to = V(14, 1, 13), rel = V(0, 0, -38), look = V(0, 1, -40), lookTo = "victim", fov = 70, fovTo = 74 },
		{ at = LEAP + 0.15, from = V(20, 6, 14), to = V(-14, 4, 18), rel = "victim", look = "victim", fov = 70, fovTo = 64, ease = "Linear" },
		{ at = INK - 0.05, from = V(5, 5, 9), to = V(6, 6, 12), rel = "attacker", look = "victim", fov = 72, fovTo = 82, ease = "Linear" },
		{ at = CRASH, from = V(10, 3, -18), to = V(13, 6, -12), look = V(0, 2, -37), fov = 78, fovTo = 70, ease = "Out" },
		{ at = DUSK, from = V(3, 0.4, -20), to = V(2, 0.3, -22), look = V(0, 0.9, -38), fov = 56, fovTo = 50, ease = "Linear" },
		{ at = 7.11, from = V(5, 3, 11), look = V(0, 1, -4), fov = 66 },
	},
	screen = {
		{ kind = "Grade", at = 0.1, dur = 0.95, contrast = 0.2, saturation = -0.45, tint = hex("#ffe9e4"), trans = { 0, 0, 0.3 } },
		{ kind = "Dim", at = 0.1, dur = GO - 0.1, amount = { 0, 0.6, 0.75 } },
		{ kind = "Lines", at = GO + 0.12, dur = 0.3, color = CORE, trans = { 0.1, 1 } },
		{ kind = "Dim", at = LEAP, dur = INK - LEAP, amount = 0.35 },
		{ kind = "Void", at = INK, dur = 0.16, color = WHITE, dist = 2, attacker = hex("#c40d0d"), victim = BLACK },
		{ kind = "Lines", at = INK, dur = 0.16, color = hex("#e01313") },
		{ kind = "Void", at = CRASH + 0.02, dur = 0.1, color = BLACK, dist = 2, attacker = HOT, victim = HOT },
		{ kind = "Fill", at = DUSK - 0.16, dur = 0.36, color = hex("#fff1cf"), trans = { 1, 0, 1 } },
		{ kind = "Void", at = DUSK, dur = 1.76, color = { hex("#ffa534"), hex("#ff7a1c") }, dist = 23, attacker = hex("#1c0b06"), victim = hex("#1c0b06") },
		{ kind = "Dim", at = DUSK, dur = 1.76, amount = 0.6 },
		{ kind = "Fill", at = 6.95, dur = 0.4, color = hex("#fff1cf"), trans = { 1, 0, 1 } },
	},
	beats = beats,
}
