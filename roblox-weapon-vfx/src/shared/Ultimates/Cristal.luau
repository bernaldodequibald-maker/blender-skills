--!strict
-- REBOTE PRISMÁTICO (Cristal). Referencia: video 4, 5:59-6:06. Un aro de cristales, la
-- víctima sube y rebota entre ellos, un estallido en el cielo y la caída clavada.

local Beats = require(script.Parent.Parent.Beats)
local C = require(script.Parent.Parent.Curves)
local Kit = require(script.Parent.Parent.UltKit)
local num, col, hex, range = C.num, C.col, C.hex, C.range
local V = Vector3.new

local WHITE, ICE, BLUE, MAGENTA, BLACK = hex("#ffffff"), hex("#a9ecff"), hex("#3fb4ff"), hex("#ff6fd8"), hex("#000000")
local GLASS = Enum.Material.Glass
local KICK, FIRST, STEP, POP, DROP = 1.35, 2.45, 0.27, 4.65, 5.45

-- Puntos del rebote, en el espacio de la víctima (PS).
local PATH = { V(7, 21, 4), V(-7, 25, -3), V(4, 28, 7), V(-8, 20, 6), V(8, 24, -4), V(-4, 29, -5), V(6, 19, 5) }

local victim = {
	{ t = 0, pose = Kit.IDLE },
	{ t = KICK, pose = Kit.with(Kit.IDLE, { RA = V(40, 0, 14), LA = V(40, 0, -14), RT = V(4, 0, 0) }) },
	{ t = KICK + 0.12, pose = Kit.with(Kit.HURT, { RT = V(40, 0, 0), PS = V(0, 3, 0) }), ease = "Out" },
	{ t = FIRST - 0.15, pose = Kit.with(Kit.FLOAT, { RT = V(200, 90, 0), PS = V(0, 23, 0) }), ease = "Out" },
} :: { any }
local beats = {} :: { any }

for i, spot in PATH do
	local at = FIRST + (i - 1) * STEP
	local last = if i == 1 then V(0, 23, 0) else PATH[i - 1]
	table.insert(victim, { t = at, pose = Kit.with(Kit.FLOAT, { RT = V(200 + 130 * i, 90 + 170 * i, 40 * i), PS = spot }), ease = "In" })
	local tone = if i % 2 == 0 then MAGENTA else BLUE
	-- La víctima mira al atacante: su +Z es -Z en la escena.
	local here, before = V(-spot.X, spot.Y, -6 - spot.Z), V(-last.X, last.Y, -6 - last.Z)
	table.insert(beats, { at = at, pos = here, camera = { shake = 0.4, roughness = 15, hitstop = 0.03 }, layers = Beats.join(Beats.burst(WHITE, tone, 7 + i * 0.5), {
		{ kind = "Bolt", to = before - here, count = 2, nodes = 3, jag = 0.05, width = 0.5, dur = 0.3, every = 9, color = { WHITE, tone }, trans = { 0, 0.2, 1 } },
		{ kind = "Shards", mode = "radial", count = 8, size = 2, burst = 34, dur = 0.7, color = tone, material = GLASS },
		{ kind = "Mesh", shape = ({ "Polygon4", "Polygon6", "Polygon5" })[i % 3 + 1], rot = V(90, 40 * i, 0), dur = 0.35, scale = { 1, 6 }, color = { WHITE, tone }, trans = { 0, 1 } },
		Kit.glow("impact", ICE, tone, num(3, 8, 10), 0.3),
		{ kind = "Sound", sound = "SFX_Cristal_Shatter", pitch = 0.9 + 0.08 * i, volume = 0.8 },
		{ kind = "Sound", sound = "SFX_Hit", pitch = 1 + 0.06 * i, volume = 0.7 },
	}) })
end

for _, key in {
	{ t = POP, pose = Kit.with(Kit.FLOAT, { RT = V(1100, 1300, 330), PS = V(0, 25, 2) }), ease = "Out" },
	{ t = DROP - 0.28, pose = Kit.with(Kit.FLOAT, { RT = V(1130, 1420, 360), PS = V(0, 27, 2) }), ease = "Out" },
	{ t = DROP, pose = Kit.with(Kit.FLAT, { RT = V(1168, 1440, 360), PS = V(0, -2.4, 2) }), ease = "In" },
	{ t = 7.2, pose = Kit.with(Kit.FLAT, { RT = V(1168, 1440, 360), PS = V(0, -2.4, 2) }), ease = "Linear" },
	{ t = 7.75, pose = Kit.with(Kit.IDLE, { RT = V(1080, 1440, 360) }) },
} do
	table.insert(victim, key)
end

for _, beat in {
	{ at = 0.25, pos = V(0, 0, -3), camera = { shake = 0.3, roughness = 7 }, layers = {
		-- El aro de cristales sale del suelo, gira y se cierra.
		{ kind = "Orbit", shape = "Spike", even = true, count = 16, size = 4.4, color = { ICE, BLUE }, material = GLASS, trans = 0.15, radius = { 13, 13, 12.5, 8 }, rise = { -2, 1.6, 2.4, 5 }, turns = 0.35, dur = 1.2 },
		{ kind = "Mesh", shape = "Polygon6", frame = "ground", dur = 1.2, spin = 90, scale = { 2, 12, 13 }, color = { WHITE, BLUE }, trans = { 0, 0.2, 1 } },
		{ kind = "Cracks", angular = true, branches = 8, nodes = 5, length = 13, width = 0.35, dur = 1.6, color = { WHITE, ICE, BLUE }, trans = { 0, 0, 0.2, 1 } },
		Kit.lamp("attacker", BLUE, { 0, 4, 5 }, { 16, 26 }, 1.3),
		{ kind = "Sound", sound = "SFX_Cristal_Form", volume = 1 },
	} },
	{ at = KICK, camera = { shake = 0.8, roughness = 13, fov = 9, hitstop = 0.08, frames = { { dur = 0.05, contrast = 2, saturation = -1, fill = WHITE, outline = BLUE } } }, layers = Beats.join(Beats.burst(WHITE, ICE, 16), {
		{ kind = "Mesh", shape = "Core", frame = "attacker", offset = V(0, 2, -4), rot = V(0, 90, 90), dur = 0.35, spin = 170, scale = { 0.8, 1.3 }, color = { WHITE, ICE }, trans = { 0, 0, 1 } },
		{ kind = "Mesh", shape = "Faceted", frame = "attacker", offset = V(0, 2, -4), rot = V(0, 90, 90), dur = 0.4, spin = 150, scale = { 0.9, 1.6 }, color = { ICE, BLUE }, trans = { 0.1, 0.3, 1 } },
		{ kind = "Beam", mode = "column", even = true, count = 1, ring = 0, length = 44, width = 3.4, taper = 0.3, dur = 0.5, grow = { 0.5, 1 }, widthCurve = { 1, 0.4, 0 }, color = col(WHITE, BLUE), brightness = 3, veil = 0.05 },
		{ kind = "Spikes", count = 11, radius = 4, size = 5, lean = 30, hold = 0.9, color = { ICE, BLUE }, trans = 0.1 },
		{ kind = "Sound", sound = "SFX_Hit_Heavy", pitch = 1, volume = 1 },
	}, Beats.shock(WHITE, hex("#b8d6e6"))) },
	-- Estela de la subida.
	{ at = KICK + 0.05, layers = {
		{ kind = "Emit", frame = "victim", follow = true, over = 0.75, texture = "TX_Glow", count = 26, props = { Lifetime = range(0.4), Speed = range(0), Size = num(7, 2.5, 0), Color = col(WHITE, ICE, BLUE), LightEmission = 1, Brightness = 4 } },
		{ kind = "Emit", frame = "victim", follow = true, over = 0.75, texture = "TX_Shard", count = 40, props = { Lifetime = range(0.5, 0.9), Speed = range(4, 16), SpreadAngle = Vector2.new(180, 180), Acceleration = V(0, -24, 0), Rotation = range(-180, 180), RotSpeed = range(-300, 300), Size = num(1.3, 0.9, 0), Color = col(WHITE, ICE, MAGENTA), Brightness = 4, LightEmission = 0.6 } },
	} },
	{ at = FIRST - 0.35, pos = V(0, 22, -7), layers = {
		-- Jaula de cristal en el cielo.
		{ kind = "Orbit", frame = "impact", shape = "Spike", count = 30, size = 6, color = { ICE, BLUE, MAGENTA }, material = GLASS, trans = 0.1, radius = { 22, 12, 12, 11, 4 }, rise = { -6, -5, -5, -4, 0 }, spread = 11, turns = 0.7, dur = POP - FIRST + 0.3, fling = 90 },
		-- Cielo encendido: sin él los cristales se pierden contra la noche.
		{ kind = "Emit", offset = V(0, 0, -14), texture = "TX_Glow", count = 3, props = { Lifetime = range(POP - FIRST + 0.35), Speed = range(0), Size = num(30, 110, 120, 130), Transparency = num(0.6, 0.3, 0.25, 0.1), Color = col(BLUE, hex("#6a5cff"), MAGENTA), LightEmission = 1, Brightness = 2, ZOffset = -12 } },
		{ kind = "Light", offset = V(4, 4, 20), color = WHITE, brightness = { 3, 7, 7, 8 }, range = { 40, 46 }, dur = POP - FIRST + 0.35 },
		{ kind = "Light", color = ICE, brightness = { 2, 5, 5, 9 }, range = { 34, 46 }, dur = POP - FIRST + 0.35 },
		{ kind = "Mesh", shape = "Polygon6", rot = V(12, 0, 8), dur = POP - FIRST + 0.35, ease = Enum.EasingStyle.Linear, spin = 200, scale = { 1, 15, 15, 14, 4 }, color = { WHITE, BLUE, MAGENTA }, trans = { 0.1, 0.2, 0.1 } },
		{ kind = "Emit", over = 1.8, texture = "TX_Shard", count = 70, props = { Lifetime = range(0.5, 0.9), Speed = range(-34, -14), Shape = Enum.ParticleEmitterShape.Sphere, SpreadAngle = Vector2.new(180, 180), Rotation = range(-180, 180), RotSpeed = range(-200, 200), Size = num(0.4, 1.3, 0.5), Color = col(WHITE, ICE, MAGENTA), Brightness = 4, LightEmission = 0.6 } },
	} },
	-- Todo se junta y estalla en el cielo.
	{ at = POP - 0.02, pos = V(0, 25, -8), camera = { shake = 1, roughness = 12, fov = 14, hitstop = 0.1 }, layers = Beats.join(Beats.burst(WHITE, ICE, 46), {
		{ kind = "Shards", mode = "radial", count = 26, size = 5, burst = 60, dur = 1, color = ICE, material = GLASS },
		{ kind = "Mesh", shape = "Polygon6", rot = V(90, 0, 0), dur = 0.6, scale = { 2, 24 }, color = { WHITE, BLUE }, trans = { 0, 1 } },
		{ kind = "Mesh", shape = "Polygon6", at = 0.06, rot = V(90, 30, 0), dur = 0.6, scale = { 2, 19 }, color = { WHITE, MAGENTA }, trans = { 0, 1 } },
		{ kind = "Mesh", shape = "Needle", dur = 0.45, scale = { 16, 46 }, color = { WHITE, ICE }, trans = { 0, 0, 1 } },
		{ kind = "Mesh", shape = "Needle", rot = V(0, 0, 90), dur = 0.45, scale = { 12, 34 }, color = { WHITE, MAGENTA }, trans = { 0, 0, 1 } },
		Kit.glow("impact", WHITE, BLUE, num(10, 50, 58), 0.7),
		{ kind = "Emit", texture = "TX_Shard", count = 60, props = { Lifetime = range(0.7, 1.4), Speed = range(30, 90), Drag = 2.4, SpreadAngle = Vector2.new(180, 180), Acceleration = V(0, -30, 0), Rotation = range(-180, 180), RotSpeed = range(-300, 300), Size = num(1.6, 1.2, 0), Color = col(WHITE, ICE, MAGENTA), Brightness = 4, LightEmission = 0.5 } },
		{ kind = "Sound", sound = "SFX_Cristal_Shatter", pitch = 0.6, volume = 1 },
	}) },
	{ at = DROP, pos = V(0, -1, -8), camera = { shake = 1, roughness = 10, fov = 15, hitstop = 0.1, vignette = 0.5, vignetteColor = hex("#bfeaff") }, layers = Beats.join({
		{ kind = "Spikes", count = 20, radius = 7, size = 14, lean = 26, hold = 1.7, color = { WHITE, ICE, BLUE }, trans = 0.05 },
		{ kind = "Spikes", at = 0.05, count = 18, radius = 13, size = 8, lean = 42, hold = 1.6, color = { ICE, BLUE }, trans = 0.1 },
		{ kind = "Spikes", tier = 2, at = 0.1, count = 14, radius = 19, size = 4.5, lean = 52, hold = 1.5, color = { ICE, MAGENTA }, trans = 0.1 },
		{ kind = "Beam", mode = "column", even = true, count = 1, ring = 0, length = 80, width = 10, taper = 0.5, dur = 0.55, grow = { 1, 1 }, widthCurve = { 1, 0.5, 0 }, color = col(WHITE, BLUE), brightness = 3, veil = 0.05 },
		{ kind = "Cracks", at = 0.03, angular = true, branches = 10, nodes = 7, length = 32, width = 0.9, dur = 2.2, color = { WHITE, ICE, BLUE }, trans = { 0, 0, 0.2, 1 } },
		{ kind = "Mesh", shape = "Polygon6", frame = "ground", dur = 0.8, scale = { 3, 30 }, color = { WHITE, BLUE }, trans = { 0, 1 } },
		Kit.lamp("ground", BLUE, { 14, 0 }, { 50, 50 }, 1),
		{ kind = "Light", offset = V(5, 9, 17), color = ICE, brightness = { 8, 6, 5, 0 }, range = { 40, 40 }, dur = 2 },
		{ kind = "Sound", sound = "SFX_Cristal_Form", pitch = 0.6, volume = 1 },
		{ kind = "Sound", sound = "SFX_Hit_Heavy", pitch = 0.5, volume = 1 },
	}, Beats.burst(WHITE, ICE, 36), Beats.shock(WHITE, hex("#b8d6e6")), Beats.rubble(1.4)) },
	{ at = 6.95, pos = V(0, 1, -8), camera = { shake = 0.4, roughness = 10 }, layers = {
		{ kind = "Shards", mode = "radial", count = 24, size = 3, burst = 30, dur = 0.8, color = ICE, material = GLASS },
		{ kind = "Emit", texture = "TX_Shard", count = 40, props = { Lifetime = range(0.6, 1.1), Speed = range(14, 40), Drag = 2, SpreadAngle = Vector2.new(180, 180), Acceleration = V(0, -30, 0), Rotation = range(-180, 180), Size = num(1.2, 0.8, 0), Color = col(WHITE, ICE), Brightness = 3 } },
		{ kind = "Sound", sound = "SFX_Cristal_Shatter", volume = 1 },
	} },
} :: { any } do
	table.insert(beats, beat)
end

local hits = { { at = KICK, damage = 5 } }
for i = 1, #PATH do
	table.insert(hits, { at = FIRST + (i - 1) * STEP, damage = 2 })
end
table.insert(hits, { at = DROP + 0.05, damage = 28 })

return {
	id = "Cristal",
	displayName = "Rebote Prismático",
	dur = 7.8,
	hits = hits,
	attacker = {
		{ t = 0, pose = Kit.IDLE },
		-- Cruza los brazos, abajo, y los abre de golpe.
		{ t = 0.3, pose = Kit.with(Kit.SUMO, { RA = V(60, 0, -40), LA = V(60, 0, 40), RE = V(100, 0, 0), LE = V(100, 0, 0) }), ease = "Out" },
		{ t = 0.5, pose = Kit.with(Kit.ROAR, { RA = V(34, 0, 96), LA = V(34, 0, -96), RE = V(22, 0, 0), LE = V(22, 0, 0) }), ease = "Out" },
		{ t = 1.0, pose = Kit.with(Kit.ROAR, { RA = V(46, 0, 102), LA = V(46, 0, -102), RE = V(44, 0, 0), LE = V(44, 0, 0), WS = V(38, 0, 0) }), ease = "Linear" },
		{ t = KICK - 0.14, pose = Kit.with(Kit.WIND, { RT = V(-34, -46, 0), RA = V(-46, 0, 26), RE = V(98, 0, 0), PS = V(0, 0, -1) }), ease = "InOut" },
		-- Gancho que lo levanta del suelo.
		{ t = KICK + 0.04, pose = Kit.with(Kit.UPPER, { RT = V(18, 26, 0), WS = V(30, 30, 0), PS = V(0, 0.8, -3) }), ease = "In" },
		{ t = KICK + 0.3, pose = Kit.with(Kit.UPPER, { RT = V(20, 200, 0), WS = V(32, 20, 0), PS = V(0, 4.6, -2.8) }), ease = "Out" },
		{ t = KICK + 0.62, pose = Kit.with(Kit.LAND, { RT = V(-22, 360, 0), PS = V(0, 0, -1.4) }), ease = "In" },
		-- Dirige cada rebote con un tajo de cuerpo entero.
		{ t = FIRST - 0.24, pose = Kit.with(Kit.WIND, { RT = V(4, 330, 0), HD = V(44, 40, 0), PS = V(0, 0, -1) }), ease = "InOut" },
		{ t = FIRST + 0 * STEP, pose = Kit.with(Kit.THROUGH, { RT = V(6, 392, 8), WS = V(10, 50, 0), RA = V(132, 0, -48), HD = V(46, -40, 0), PS = V(0.7, 0, -1) }), ease = "Out" },
		{ t = FIRST + 1 * STEP, pose = Kit.with(Kit.CUT, { RT = V(6, 328, -8), WS = V(10, -50, 0), RA = V(132, 0, 74), HD = V(46, 40, 0), PS = V(-0.7, 0, -1) }), ease = "Out" },
		{ t = FIRST + 2 * STEP, pose = Kit.with(Kit.THROUGH, { RT = V(6, 392, 8), WS = V(10, 50, 0), RA = V(132, 0, -48), HD = V(46, -40, 0), PS = V(0.7, 0, -1) }), ease = "Out" },
		{ t = FIRST + 3 * STEP, pose = Kit.with(Kit.CUT, { RT = V(6, 328, -8), WS = V(10, -50, 0), RA = V(132, 0, 74), HD = V(46, 40, 0), PS = V(-0.7, 0, -1) }), ease = "Out" },
		{ t = FIRST + 4 * STEP, pose = Kit.with(Kit.THROUGH, { RT = V(6, 392, 8), WS = V(10, 50, 0), RA = V(132, 0, -48), HD = V(46, -40, 0), PS = V(0.7, 0, -1) }), ease = "Out" },
		{ t = FIRST + 5 * STEP, pose = Kit.with(Kit.CUT, { RT = V(6, 328, -8), WS = V(10, -50, 0), RA = V(132, 0, 74), HD = V(46, 40, 0), PS = V(-0.7, 0, -1) }), ease = "Out" },
		{ t = FIRST + 6 * STEP, pose = Kit.with(Kit.THROUGH, { RT = V(6, 392, 8), WS = V(10, 50, 0), RA = V(132, 0, -48), HD = V(46, -40, 0), PS = V(0.7, 0, -1) }), ease = "Out" },
		-- Salta tras él y baja con el golpe final.
		{ t = POP - 0.2, pose = Kit.with(Kit.SUMO, { RT = V(-20, 360, 0), RA = V(-40, 0, 40), LA = V(-40, 0, -40), HD = V(58, 0, 0), PS = V(0, 0, -1) }), ease = "InOut" },
		{ t = POP, pose = Kit.with(Kit.HEAVE, { RT = V(-10, 360, 0), HD = V(30, 0, 0), PS = V(0, 9, -1) }), ease = "Out" },
		{ t = DROP - 0.16, pose = Kit.with(Kit.HEAVE, { RT = V(6, 360, 0), WS = V(36, 0, 0), PS = V(0, 11, -0.6) }), ease = "Linear" },
		{ t = DROP, pose = Kit.with(Kit.LAND, { RA = V(52, 0, 0), RW = V(-70, 0, 0), LA = V(46, 0, 10), LE = V(20, 0, 0), RT = V(-36, 360, 0), WS = V(-44, 0, 0), PS = V(0, 0, -2.6) }), ease = "In" },
		{ t = 6.5, pose = Kit.with(Kit.LAND, { RA = V(50, 0, 0), RW = V(-70, 0, 0), LA = V(44, 0, 10), LE = V(22, 0, 0), RT = V(-32, 360, 0), WS = V(-40, 0, 0), PS = V(0, 0, -2.4) }), ease = "Linear" },
		{ t = 7.05, pose = Kit.with(Kit.STAND, { RT = V(0, 360, 0), RA = V(-30, 0, 56), RW = V(-40, 0, 0), HD = V(4, 16, 0), PS = V(0, 0, -1.6) }), ease = "InOut" },
		{ t = 7.7, pose = Kit.with(Kit.IDLE, { RT = V(0, 360, 0) }) },
	},
	victim = victim,
	shots = {
		{ at = 0, from = V(12, 6, 15), to = V(7, 6, 17), look = V(0, 0.5, -3), fov = 66, fovTo = 60 },
		{ at = KICK - 0.15, from = V(10, -1.4, 4), to = V(10.5, -1.6, 5.5), look = V(0, 2, -4), lookTo = "victim", fov = 68, fovTo = 60, roll = -6 },
		{ at = FIRST - 0.35, from = V(20, 24, 22), to = V(-14, 28, 25), look = V(0, 23, -7), fov = 68, fovTo = 62, ease = "Linear" },
		{ at = POP - 0.02, from = V(4, 14, 34), to = V(4, 12, 38), look = V(0, 23, -8), fov = 74, fovTo = 70, ease = "Out" },
		{ at = DROP - 0.24, from = V(8, 4, 18), to = V(12, 8, 26), look = "victim", lookTo = V(0, 3, -8), fov = 74, fovTo = 68, ease = "Out" },
		{ at = 7.2, from = V(-9, 4, 15), look = V(0, 1, -5), fov = 64 },
	},
	screen = {
		{ kind = "Dim", at = 0.2, dur = FIRST - 0.55, amount = { 0, 0.55, 0.55, 0.3 } },
		{ kind = "Dim", at = FIRST - 0.35, dur = POP - FIRST + 0.35, amount = { 0.2, 0.3 } },
		{ kind = "Void", at = POP - 0.1, dur = 0.09, color = BLACK, dist = 2, attacker = WHITE, victim = WHITE },
		{ kind = "Fill", at = POP, dur = 0.3, color = WHITE, trans = { 0.05, 1 } },
		{ kind = "Lines", at = DROP + 0.02, dur = 0.2, color = BLUE },
		{ kind = "Void", at = DROP + 0.02, dur = 0.2, color = WHITE, dist = 2, attacker = hex("#0b3b66"), victim = hex("#0b3b66") },
	},
	beats = beats,
}
