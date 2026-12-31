--!strict
-- IBIS, "la grulla de tinta". Luchador original a mano vacía: pasos evasivos, piernas largas
-- y contraataques. Tinta negra, jade y ámbar. Cuatro habilidades (1-4) y una ulti (5).
-- Cada una es una escena como las de Ultimates: poses, cámara, pantalla y efectos.

local Beats = require(script.Parent.Parent.Beats)
local C = require(script.Parent.Parent.Curves)
local Kit = require(script.Parent.Parent.UltKit)
local num, col, hex, range = C.num, C.col, C.hex, C.range
local V = Vector3.new

local PAPER, JADE, DEEP, AMBER, INK = hex("#f6f1df"), hex("#3fe0a0"), hex("#0c6b52"), hex("#ffb347"), hex("#07100e")
local DUST, SHADE = hex("#b9b3a0"), hex("#39443f")
local FOE = V(0, 0, -6)

-- POSES PROPIAS --------------------------------------------------------------------------
-- Guardia de grulla: una pierna recogida, alas abiertas y muñecas caídas.
local CRANE = Kit.pose({ RA = V(66, 0, 76), RE = V(34, 0, 0), RW = V(-74, 0, 0), LA = V(48, 0, -84), LE = V(44, 0, 0), LW = V(-74, 0, 0), RL = V(98, 0, 6), RK = V(-122, 0, 0), RF = V(-34, 0, 0), LL = V(8, 0, -4), LK = V(-16, 0, 0), LF = V(8, 0, 0), WS = V(6, 12, 0), HD = V(4, -12, 0) })
-- Paso bajo: el torso casi roza el suelo por un lado.
local WEAVE = Kit.pose({ RA = V(52, 0, 58), RE = V(70, 0, 0), RW = V(-40, 0, 0), LA = V(-46, 0, -52), LE = V(30, 0, 0), RL = V(92, 0, 40), RK = V(-104, 0, 0), RF = V(12, 0, 0), LL = V(-8, 0, -58), LK = V(-14, 0, 0), WS = V(-34, 24, -18), HD = V(40, -20, 10), RT = V(-22, 0, -16) })
-- Las dos palmas delante, cuerpo en zancada.
local PALMS = Kit.pose({ RA = V(98, 0, 12), RE = V(6, 0, 0), RW = V(70, 0, 0), LA = V(86, 0, -12), LE = V(8, 0, 0), LW = V(70, 0, 0), RL = V(74, 0, 12), RK = V(-82, 0, 0), RF = V(8, 0, 0), LL = V(-48, 0, -14), LK = V(-8, 0, 0), LF = V(-30, 0, 0), WS = V(-14, 0, 0), HD = V(26, 0, 0), RT = V(-16, 0, 0) })
-- Patada lateral completa: el cuerpo se tumba al lado contrario.
local SIDE = Kit.pose({ RL = V(28, 0, 104), RK = V(-2, 0, 0), RF = V(20, 0, 0), LL = V(4, 0, -6), LK = V(-20, 0, 0), RA = V(20, 0, 62), RE = V(30, 0, 0), LA = V(46, 0, -40), LE = V(96, 0, 0), WS = V(4, 0, 30), HD = V(0, -52, 10), RT = V(0, 58, 34) })
-- Talón arriba del todo, a punto de caer.
local AXE = Kit.pose({ RL = V(168, 0, 4), RK = V(-6, 0, 0), RF = V(16, 0, 0), LL = V(-10, 0, -4), LK = V(-12, 0, 0), RA = V(-30, 0, 58), RE = V(20, 0, 0), LA = V(-20, 0, -66), LE = V(24, 0, 0), WS = V(16, 0, 0), HD = V(-6, 0, 0), RT = V(12, 0, 0) })
-- Desvío: antebrazo arriba, la otra palma en la cadera.
local PARRY = Kit.pose({ RA = V(118, 0, -20), RE = V(74, 0, 0), RW = V(30, 0, 0), LA = V(-18, 0, -24), LE = V(98, 0, 0), RL = V(62, 0, 24), RK = V(-74, 0, 0), RF = V(8, 0, 0), LL = V(-20, 0, -28), LK = V(-36, 0, 0), WS = V(6, 48, 0), HD = V(6, -44, 0), RT = V(4, 18, 0) })
-- Lanza a alguien por encima del hombro: doblado hasta abajo.
local THROW = Kit.pose({ RA = V(64, 0, -10), RE = V(30, 0, 0), LA = V(70, 0, 12), LE = V(30, 0, 0), RL = V(74, 0, 18), RK = V(-92, 0, 0), RF = V(14, 0, 0), LL = V(50, 0, -26), LK = V(-86, 0, 0), WS = V(-70, -20, 0), HD = V(10, 0, 0), RT = V(-26, 0, 0) })

-- EFECTOS PROPIOS ------------------------------------------------------------------------
-- Pincelada: núcleo de tinta con borde de jade.
local function brush(from: Vector3, to: Vector3, width: number, arc: number, at: number?): any
	return {
		Kit.slash(from, to, INK, JADE, width * 1.25, 0.42, { ink = true, arc = arc, hairs = 6, at = at }),
		Kit.slash(from, to, PAPER, PAPER, width * 0.28, 0.26, { arc = arc * 1.25, hairs = 2, at = at }),
	}
end
-- Plumas: esquirlas claras que flotan y caen.
local function feathers(count: number, speed: number, frame: string?): any
	return { kind = "Emit", frame = frame, texture = "TX_Shard", count = count, props = { Lifetime = range(0.6, 1.3), Speed = range(speed * 0.4, speed), Drag = 3.5, Acceleration = V(0, -7, 0), SpreadAngle = Vector2.new(180, 180), Rotation = range(-180, 180), RotSpeed = range(-220, 220), Size = num(0.5, 1, 0.3), Transparency = num(0, 0.1, 1), Color = col(PAPER, JADE), LightEmission = 0.5, Brightness = 2 } }
end
-- Salpicadura de tinta: manchas oscuras que se abren.
local function splash(count: number, size: number): any
	return { kind = "Emit", texture = "TX_Smoke_4x4", count = count, props = { Lifetime = range(0.35, 0.7), Speed = range(10, 34), Drag = 5, SpreadAngle = Vector2.new(180, 180), Rotation = range(-180, 180), Size = num(size * 0.3, size, size * 1.2), Transparency = num(0.05, 0.35, 1), Color = col(INK, DEEP), LightEmission = 0, Brightness = 1 } }
end
-- Sprite suelto con la tinta ya dibujada: masa negra y borde húmedo del color `hue`.
local function drawn(texture: string, hue: any, size: NumberSequence, dur: number, extra: { [string]: any }?, more: { [string]: any }?): any
	local props: any = { Lifetime = range(dur), Speed = range(0), Rotation = range(-180, 180), Size = size, Transparency = num(0, 0, 0, 1), Color = if typeof(hue) == "Color3" then col(hue, hue) else hue, LightEmission = 0, Brightness = 3, ZOffset = 1 }
	for key, value in more or {} do
		props[key] = value
	end
	local layer: any = { kind = "Emit", texture = texture, props = props }
	for key, value in extra or {} do
		layer[key] = value
	end
	return layer
end
local TOP, FRONT, FLAT = Enum.NormalId.Top, Enum.NormalId.Front, Enum.ParticleOrientation.VelocityPerpendicular
-- Tinta que se queda flotando, se enrosca y se aclara.
local function drift(count: number, size: number, dur: number, extra: { [string]: any }?): any
	return drawn("TX_InkCloud_4x4", col(JADE, DEEP), num(size * 0.5, size, size * 1.35), dur, Beats.with({ count = count }, extra), { Lifetime = range(dur * 0.65, dur), Speed = range(size * 0.4, size * 1.3), Drag = 3, SpreadAngle = Vector2.new(180, 180), RotSpeed = range(-35, 35), Transparency = num(0, 0.1, 0.5, 1), Acceleration = V(0, 1.5, 0), ZOffset = -0.5, Brightness = 2 })
end
-- Anillo de pincel de cara al golpe.
local function halo(size: number, hue: Color3, dur: number, extra: { [string]: any }?): any
	return drawn("TX_Enso", col(PAPER, hue), num(size * 0.2, size * 0.8, size), dur, extra, { Speed = range(0.01), EmissionDirection = FRONT, Orientation = FLAT, RotSpeed = range(120, 200), Transparency = num(0, 0.1, 0.45, 1), ZOffset = 0 })
end
local function blot(size: number, rim: Color3, at: number?): { any }
	return { drawn("TX_Ink_4x4", col(PAPER, rim, rim), num(size * 0.85, size * 1.2, size * 1.28), 0.46, { at = at }, { Transparency = num(0, 0, 0.1) }) }
end
-- Gotas estiradas que salen disparadas y caen.
local function spray(count: number, speed: number, a: Color3, b: Color3, size: number): any
	return { kind = "Emit", texture = "TX_Shard", count = count, props = { Lifetime = range(0.25, 0.7), Speed = range(speed * 0.35, speed), Drag = 3, Acceleration = V(0, -46, 0), SpreadAngle = Vector2.new(180, 180), Orientation = Enum.ParticleOrientation.VelocityParallel, Size = num(size, size * 0.8, 0.1), Transparency = num(0, 0, 0.4), Color = col(a, b), LightEmission = if a == INK then 0 else 0.4, Brightness = 1.8, ZOffset = 1.2 } }
end
-- Golpe: destello corto, mancha de tinta, púas de color y gotas. El cuerpo se sigue viendo.
local function strike(size: number, pitch: number?, tint: Color3?): { any }
	local hue = tint or JADE
	return Beats.join(blot(size, hue), {
		{ kind = "Emit", texture = "TX_Glow", props = { Lifetime = range(0.3), Speed = range(0), Size = num(size * 1.2, size * 2.2, size * 2.4), Transparency = num(0.55, 0.78, 1), Color = col(hue, DEEP), LightEmission = 1, ZOffset = -2 } },
		drift(math.clamp(math.floor(size * 0.22), 1, 5), size * 0.6, 0.85),
		{ kind = "Emit", texture = "TX_Burst_4x4", props = { Lifetime = range(0.13), Speed = range(0), Rotation = range(-180, 180), Size = num(size * 0.28, size * 0.42, size * 0.46), Transparency = num(0, 0.2, 0.7), Color = col(PAPER, hue), Brightness = 1.2, LightEmission = 0.2, ZOffset = 2 } },
		{ kind = "Emit", texture = "TX_Flare4", props = { Lifetime = range(0.1), Speed = range(0), Rotation = range(-20, 20), Size = num(size * 0.35, size * 0.9, size * 0.05), Color = col(PAPER, PAPER), LightEmission = 1, Brightness = 3, ZOffset = 3 } },
		spray(math.ceil(size * 1.1), 20 + size * 1.6, INK, DEEP, 0.5 + size * 0.045), spray(math.ceil(size * 0.6), 26 + size * 1.8, PAPER, hue, 0.4 + size * 0.03),
		feathers(math.ceil(size * 0.4), 34),
		Kit.lamp("impact", hue, { math.min(size * 0.14, 3.5), 0 }, { 8 + size * 0.5, 12 + size * 0.5 }, 0.2),
		{ kind = "Sound", sound = "SFX_Hit", pitch = pitch or 1, volume = 0.9 },
	})
end
-- Charco: la mancha se queda en el piso y su borde se apaga al secarse.
local function puddle(size: number, stay: number, turn: number): { any }
	return {
		drawn("TX_Splat", col(PAPER, JADE, DEEP, INK), NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.6), NumberSequenceKeypoint.new(0.06, size * 2), NumberSequenceKeypoint.new(1, size * 2.15) }), stay, { frame = "ground", offset = V(0, 0.12, 0), rot = V(0, turn, 0) }, { Speed = range(0.01), EmissionDirection = TOP, Orientation = FLAT, Transparency = num(0, 0, 0.05, 1), ZOffset = 0 }),
		{ kind = "Mesh", missing = "TX_Splat", shape = "Splat", frame = "ground", offset = V(0, 0.1, 0), rot = V(0, turn, 0), dur = stay, hold = 0.75, scale = { size * 0.2, size }, flat = 0.1, color = INK, trans = { 0, 1 } },
	}
end
-- Alas de tinta que se abren de golpe a la espalda.
local function wings(length: number, dur: number, extra: { [string]: any }?): any
	local layer: any = { kind = "Wings", length = length, count = 8, dur = dur, open = { 0.05, 1, 1.06, 1, 0.85 }, sweep = { -45, 30, 12, 0 }, color = INK, edge = { PAPER, JADE, JADE }, trans = { 0, 0, 0, 1 } }
	for key, value in extra or {} do
		layer[key] = value
	end
	return layer
end
-- La grulla que aparece sobre los remates, con un soplo de tinta detrás.
local function crane(size: number, dur: number, up: number, at: number?): { any }
	return {
		{ kind = "Emit", at = at, offset = V(0, up, 0), texture = "TX_Glow", props = { Lifetime = range(dur * 0.8), Speed = range(0), Size = num(size * 0.5, size * 1.1, size * 1.2), Transparency = num(0.72, 0.8, 1), Color = col(JADE, DEEP), LightEmission = 1, ZOffset = -3 } },
		drift(5, size * 0.36, dur * 1.5, { at = at, offset = V(0, up, 0) }),
		drawn("TX_Crane_2x2", col(PAPER, JADE, JADE), num(size * 0.8, size * 1.02, size * 1.12), dur * 1.25, { at = at, offset = V(0, up, 0) }, { Rotation = range(0), Transparency = num(0, 0, 0, 0.5), ZOffset = -2 }),
	}
end
-- Espiral de pinceladas alrededor de un eje. rot (-90,0,0) la tumba hacia delante.
local function twist(frame: string, size: number, tall: number, dur: number, extra: { [string]: any }?): any
	return Beats.with({ kind = "Coil", frame = frame, dur = dur * 1.15, radius = size * 1.05, tall = size * tall, width = size * 0.24, strands = 3, arcs = 5, turns = 1.7, spin = 1.3, color = { PAPER, JADE, JADE, DEEP } }, extra)
end
-- Aro de tinta en el suelo: un trazo de pincel cerrado, con el final seco.
local function enso(size: number, dur: number): any
	return {
		drawn("TX_Enso", col(PAPER, JADE, DEEP), num(size * 0.5, size * 1.75, size * 2), dur * 1.5, { frame = "ground", offset = V(0, 0.25, 0) }, { Speed = range(0.01), EmissionDirection = TOP, Orientation = FLAT, RotSpeed = range(40, 90), Transparency = num(0, 0, 0.3, 1), ZOffset = 0 }),
		{ kind = "Mesh", missing = "TX_Enso", shape = "TornRing", frame = "ground", offset = V(0, 0.3, 0), dur = dur, spin = 120, scale = { size * 0.2, size }, color = { INK, DEEP }, trans = { 0, 0.1, 1 } },
	}
end
local function step(m: Kit.Move, t: number, spot: Vector3, base: { [string]: Vector3 }, ease: string?, face: Vector3?)
	Kit.go(m, t, spot, base, ease, face)
end
-- Suelo del golpe grande.
local function quake(size: number): { any }
	local rubble = Beats.rubble(size)
	table.remove(rubble, 1) -- sin las losas gigantes: cruzaban por delante de la cámara
	return Beats.join(Beats.shock(PAPER, DUST), rubble, Beats.smoke(DUST, SHADE), puddle(15 * size, 2.6, 40), {
		enso(24 * size, 0.7),
		{ kind = "Cracks", at = 0.03, branches = 11, nodes = 6, length = 22 * size, width = 0.42, dur = 1.8, color = { PAPER, JADE, DEEP }, trans = { 0, 0, 0.1, 1 } },
		{ kind = "Sound", sound = "SFX_Hit_Heavy", pitch = 0.6, volume = 1 },
	})
end

-- 1. PASO DE JUNCO -------------------------------------------------------------------------
-- Tres esquivas a ras de suelo, barrido que levanta y doble palma que lo manda lejos.
local function reed(): any
	local me, foe = Kit.actor(), Kit.actor(true)
	local SWEEP, PALM = 1.12, 1.62
	step(me, 0, V(0, 0, 0), Kit.IDLE)
	step(me, 0.22, V(0, 0, 0.6), Kit.READY, "Out")
	step(me, 0.42, V(-6, 0, -1), WEAVE, "In", FOE)
	step(me, 0.62, V(5.5, 0, -2.4), Kit.with(WEAVE, { RT = V(-22, 0, 18), WS = V(-34, -24, 18) }), "InOut", FOE)
	step(me, 0.82, V(-4.6, 0, -6.8), WEAVE, "InOut", FOE)
	step(me, 0.98, V(-3, 0, -6.4), Kit.with(Kit.SUMO, { WS = V(-40, 60, 0) }), "Out", FOE)
	step(me, SWEEP, V(-2.2, 0, -5.4), Kit.with(Kit.CROUCH, { LL = V(18, 0, -88), LK = V(0, 0, 0), RT = V(-14, -300, 0), RA = V(70, 0, 30) }), "In")
	step(me, 1.4, V(0, 0, -2.6), Kit.with(Kit.COCK, { RT = V(-14, -360, 0), LA = V(-42, 0, -34), LE = V(104, 0, 0), WS = V(-26, 0, 0), HD = V(24, 0, 0) }), "Out", FOE)
	step(me, PALM, V(0, 0, -4), Kit.with(PALMS, { RT = V(-16, -360, 0) }), "In", FOE)
	step(me, 2.1, V(0, 0, -4.4), Kit.with(PALMS, { RT = V(-20, -360, 0), WS = V(-20, 0, 0) }), "Out")
	step(me, 2.55, V(0, 0, -3), Kit.with(CRANE, { RT = V(0, -360, 0) }))
	Kit.home(me, 3.1, Kit.with(Kit.IDLE, { RT = V(0, -360, 0) }))

	step(foe, 0, FOE, Kit.IDLE)
	step(foe, 0.4, FOE, Kit.with(Kit.IDLE, { HD = V(4, 40, 0), RA = V(40, 0, 10), LA = V(44, 0, -8) }))
	step(foe, 0.62, FOE, Kit.with(Kit.IDLE, { HD = V(4, -44, 0), WS = V(0, -20, 0), RA = V(60, 0, 10), LA = V(50, 0, -8) }))
	step(foe, SWEEP, FOE, Kit.with(Kit.IDLE, { HD = V(0, 40, 0), WS = V(8, 24, 0) }))
	step(foe, SWEEP + 0.2, FOE + V(0, 3.2, 0), Kit.with(Kit.FLOAT, { RT = V(20, 0, 84) }), "Out")
	step(foe, PALM, FOE + V(0, 1.4, 0), Kit.with(Kit.FLOAT, { RT = V(6, 0, 20) }), "In")
	step(foe, PALM + 0.08, V(0, 1.6, -8), Kit.GUT, "Out")
	step(foe, 2.15, V(0, 2.6, -26), Kit.with(Kit.FLOAT, { RT = V(200, 0, 0) }), "Linear")
	step(foe, 2.35, V(0, 0, -31), Kit.with(Kit.FLAT, { RT = V(448, 0, 0) }), "In")
	step(foe, 2.75, V(0, 0, -33), Kit.with(Kit.FLAT, { RT = V(448, 0, 0) }), "Out")
	step(foe, 2.77, FOE, Kit.with(Kit.FLAT, { RT = V(448, 0, 0) }), "Linear")
	Kit.home(foe, 3.2, Kit.with(Kit.IDLE, { RT = V(360, 0, 0) }))

	local beats = {} :: { any }
	for i, path in { { 0.32, V(0, -1.5, 0), V(-6, -1.5, -1) }, { 0.52, V(-6, -1.5, -1), V(5.5, -1.5, -2.4) }, { 0.72, V(5.5, -1.5, -2.4), V(-4.6, -1.5, -6.8) } } do
		table.insert(beats, { at = path[1] :: number, pos = "attacker", camera = { shake = 0.25, roughness = 14 }, layers = {
			Kit.ghost(if i % 2 == 0 then JADE else INK, 0.4), brush(path[2] :: Vector3, path[3] :: Vector3, 1, if i % 2 == 0 then 2 else -2),
			Kit.gust("attacker", DUST, 8, 0.12), { kind = "Sound", sound = "SFX_Swing", pitch = 1.1 + i * 0.08, volume = 0.7 },
		} })
	end
	table.insert(beats, { at = 0.06, pos = "attacker", layers = { wings(4.5, 0.3), Kit.gust("attacker", DUST, 10, 0.1), { kind = "Sound", sound = "SFX_Escarcha_Wind", pitch = 1.6, volume = 0.6 } } })
	table.insert(beats, { at = SWEEP, pos = V(0, -2, -6), camera = { shake = 0.5, roughness = 14, hitstop = 0.05 }, layers = Beats.join(strike(10, 1.2), puddle(8, 1.6, 20), { enso(14, 0.45), brush(V(-6, -2.4, -4), V(5, -2.4, -7), 1.3, -5) }) })
	table.insert(beats, { at = PALM, pos = V(0, 0.6, -6.4), camera = { shake = 0.9, roughness = 11, hitstop = 0.1, fov = 14 }, layers = Beats.join(strike(17, 0.8), Beats.shock(PAPER, DUST), { twist("impact", 7, 2.6, 0.55, { rot = V(-90, 0, 0) }) }, crane(26, 0.6, 5, 0.1), { wings(6.5, 0.55) }, Kit.line(V(0, 0.6, -6), V(0, 1, -36), { PAPER, JADE }, 4, 0.5, INK), {
		halo(26, JADE, 0.5),
		halo(18, JADE, 0.5, { at = 0.07, offset = V(0, 0, -7) }),
		Kit.wake("victim", "TX_Smoke_4x4", { INK, DEEP }, 24, 0.5, 3), { kind = "Sound", sound = "SFX_Hit_Heavy", pitch = 0.9, volume = 1 },
	}) })
	table.insert(beats, { at = 2.35, pos = V(0, 0, -31), camera = { shake = 0.5, roughness = 8 }, layers = Beats.join(Beats.shock(PAPER, DUST), { { kind = "Debris", floor = true, count = 16, speed = 22, up = 26, size = 0.9, dur = 1.4 } }) })
	return {
		id = "Ibis1", displayName = "Paso de Junco", cooldown = 8, dur = 3.25, attacker = me.keys, victim = foe.keys, beats = beats,
		hits = { { at = SWEEP, damage = 5 }, { at = PALM, damage = 13 } },
		shots = {
			{ at = 0, from = V(7, -1.8, 5), to = V(5, -1.7, 4), look = V(0, -0.6, -3), fov = 68, fovTo = 62, roll = -5 },
			{ at = 0.84, from = V(4, -2, -11), to = V(5.5, -1.8, -9.5), look = V(-1, -0.6, -5.4), fov = 66, roll = 6 },
			{ at = 1.36, from = V(6.5, 0, 0.5), to = V(5.5, 0.4, 1), look = V(0, 0.2, -5), fov = 58, fovTo = 52 },
			{ at = PALM, from = V(5, 1, 3), to = V(3.4, 1.6, 6), look = V(0, 0.4, -10), lookTo = V(0, 0, -24), fov = 82, fovTo = 66, ease = "Out" },
			{ at = 2.76, from = V(5, 3, 10), look = V(0, 0.6, -4), fov = 66 },
		},
		screen = {
			{ kind = "Lines", at = 0.3, dur = 0.5, color = PAPER, trans = { 0.5, 1 } },
			{ kind = "Void", at = PALM + 0.01, dur = 0.09, color = PAPER, dist = 2, attacker = INK, victim = INK },
			{ kind = "Lines", at = PALM + 0.05, dur = 0.3, color = JADE, trans = { 0.1, 1 } },
		},
	}
end

-- 2. MIL PLUMAS ----------------------------------------------------------------------------
-- Ráfaga de patadas sobre un solo pie, giro completo y hachazo de talón.
local function plumes(): any
	local me, foe = Kit.actor(), Kit.actor(true)
	local START, GAP, COUNT = 0.5, 0.2, 12
	local SPIN = START + (COUNT - 1) * GAP + 0.34
	local AX = SPIN + 0.67
	local kicks = { Kit.KICK, SIDE, Kit.with(Kit.KICK, { RL = V(122, 0, 4), RT = V(26, 0, 0) }), Kit.with(SIDE, { RL = V(28, 0, 74), RT = V(0, 58, 20) }), Kit.with(Kit.KICK, { RL = V(46, 0, 6), RT = V(14, 0, 0) }) }
	step(me, 0, V(0, 0, 0), Kit.IDLE)
	step(me, 0.22, V(0, 0, -1.4), CRANE, "Out", FOE)
	step(me, START - 0.12, V(0, 0, -1.7), Kit.with(CRANE, { RT = V(-8, 0, 0) }), "Linear")
	step(foe, 0, FOE, Kit.IDLE)
	step(foe, START - 0.04, FOE, Kit.with(Kit.IDLE, { RA = V(70, 0, 0), RE = V(90, 0, 0), LA = V(70, 0, 0), LE = V(90, 0, 0) }))
	local hits, beats = {} :: { any }, {} :: { any }
	for i = 1, COUNT do
		local at = START + (i - 1) * GAP
		local s = if i % 2 == 0 then 1 else -1
		local spot, kick = V(0, 0, -1.7 - i * 0.11), kicks[(i - 1) % #kicks + 1]
		-- Llega estirada un poco antes, se queda clavada y recoge: así se lee cada patada.
		step(me, at - 0.035, spot, kick, "In", V(0, 0, -20))
		step(me, at + 0.06, spot, kick, "Linear", V(0, 0, -20))
		if i < COUNT then
			step(me, at + 0.11, spot, Kit.with(CRANE, { RT = V(4, 10 * s, 0) }), "InOut", V(0, 0, -20))
		end
		step(foe, at + 0.03, V(0.25 * s, 0.05, -6 - i * 0.11), Kit.with(if i % 3 == 0 then Kit.GUT else Kit.HURT, { RT = V(10, 26 * s, 12 * s) }), "Out")
		table.insert(hits, { at = at, damage = 1 })
		local y = ({ 0.6, 0.2, 1.8, -0.6, -1.2 })[(i - 1) % 5 + 1]
		table.insert(beats, { at = at, pos = V(0.4 * s, y, -5.6 - i * 0.11), camera = { shake = 0.3 + i * 0.03, roughness = 16, hitstop = 0.018 }, layers = Beats.join(strike(4 + i * 0.3, 1 + i * 0.05), {
			brush(V(-1.4 * s, y - 1, -2.4 - i * 0.11), V(1.6 * s, y + 0.6, -7.6 - i * 0.11), 0.8, 1.6 * s),
			{ kind = "Sound", sound = "SFX_Swing", pitch = 1.2 + i * 0.04, volume = 0.6 },
		}) })
	end
	-- Giro en el aire y patada que lo eleva.
	step(me, SPIN - 0.12, V(0, 0, -3.6), Kit.with(Kit.SUMO, { WS = V(-20, -60, 0) }), "Out")
	step(me, SPIN, V(0, 1.4, -4.4), Kit.with(SIDE, { RT = V(0, 418, 34) }), "In")
	step(me, SPIN + 0.25, V(0, 6, -5), Kit.with(Kit.TUCK, { RT = V(-180, 360, 0) }), "Out")
	step(me, SPIN + 0.53, V(0, 9, -5.6), Kit.with(AXE, { RT = V(-352, 360, 0) }), "Out")
	step(me, AX, V(0, 1, -5.6), Kit.with(Kit.KICK, { RL = V(30, 0, 2), RT = V(-380, 360, 0), LL = V(80, 0, -10) }), "In")
	step(me, AX + 0.14, V(0, 0, -5), Kit.with(Kit.LAND, { RT = V(-386, 360, 0) }), "Out")
	step(me, SPIN + 1.25, V(0, 0, -4.8), Kit.with(Kit.LAND, { RT = V(-384, 360, 0) }), "Linear")
	step(me, SPIN + 1.55, V(0, 0, -3), Kit.with(CRANE, { RT = V(-360, 360, 0) }))
	Kit.home(me, SPIN + 2.05, Kit.with(Kit.IDLE, { RT = V(-360, 360, 0) }))
	step(foe, SPIN, V(0, 0.2, -7.6), Kit.with(Kit.GUT, { RT = V(-20, 0, 0) }), "In")
	step(foe, SPIN + 0.45, V(0, 7.6, -8), Kit.with(Kit.FLOAT, { RT = V(84, 200, 0) }), "Out")
	step(foe, AX - 0.03, V(0, 7, -8), Kit.with(Kit.FLOAT, { RT = V(80, 230, 0) }), "Linear")
	step(foe, AX + 0.07, V(0, 0, -8.4), Kit.with(Kit.FLAT, { RT = V(88, 230, 0) }), "In")
	step(foe, AX + 0.24, V(0, 2, -9), Kit.with(Kit.FLOAT, { RT = V(80, 280, 0) }), "Out")
	step(foe, AX + 0.44, V(0, 0, -9.4), Kit.with(Kit.FLAT, { RT = V(88, 300, 0) }), "In")
	step(foe, SPIN + 1.55, V(0, 0, -9.4), Kit.with(Kit.FLAT, { RT = V(88, 300, 0) }), "Linear")
	Kit.home(foe, SPIN + 2.1, Kit.with(Kit.IDLE, { RT = V(0, 360, 0) }))
	table.insert(hits, { at = SPIN, damage = 3 })
	table.insert(hits, { at = AX + 0.05, damage = 7 })
	table.insert(beats, { at = 0.1, pos = "attacker", layers = { wings(5, 0.42), feathers(20, 14), Kit.gust("attacker", DUST, 14, 0.3), enso(9, 0.6), { kind = "Sound", sound = "SFX_Escarcha_Wind", pitch = 1.4, volume = 0.6 } } })
	table.insert(beats, { at = SPIN, pos = V(0, 0.6, -7), camera = { shake = 0.7, roughness = 13, hitstop = 0.07 }, layers = Beats.join(strike(13, 0.9), { twist("victim", 4, 1.6, 0.4) }, { wings(5.5, 0.4), brush(V(-5, -1, -3), V(5, 2, -8), 2, -4), Kit.wake("victim", "TX_Smoke_4x4", { INK, DEEP }, 14, 0.35, 2.4) }) })
	table.insert(beats, { at = SPIN + 0.55, pos = "attacker", layers = { wings(9, 0.34, { open = { 0.1, 1, 0.5 } }), Kit.glow("attacker", PAPER, JADE, num(2, 7, 1), 0.14), Kit.ghost(JADE, 0.3), { kind = "Sound", sound = "SFX_Swing_Heavy", pitch = 1, volume = 1 } } })
	table.insert(beats, { at = AX + 0.05, pos = V(0, 0, -8.4), camera = { shake = 1, roughness = 9, hitstop = 0.1, fov = 15 }, layers = Beats.join(strike(18, 0.7), quake(0.9), crane(30, 0.65, 8, 0.12), { brush(V(0, 13, -4.4), V(0, -2.4, -8.8), 3, 3), feathers(40, 46) }) })
	return {
		id = "Ibis2", displayName = "Mil Plumas", cooldown = 12, dur = SPIN + 2.2, attacker = me.keys, victim = foe.keys, beats = beats, hits = hits,
		shots = {
			{ at = 0, from = V(5.6, -1.4, -9.4), to = V(4.8, -1, -8.2), look = "attacker", fov = 60, fovTo = 52, roll = 4 },
			{ at = START - 0.06, from = V(8, 0.6, -1), to = V(7, 1.2, -9.5), look = V(0, 0.2, -4.9), fov = 62, fovTo = 58, ease = "Linear" },
			{ at = 1.62, from = V(-7, -1.4, -9), to = V(-7.6, -0.6, -1.4), look = V(0, 0.2, -5.4), fov = 60, fovTo = 64, roll = -6, ease = "Linear" },
			{ at = SPIN, from = V(9, -1.6, 0), to = V(10, -1, 1.6), look = V(0, 2, -6.4), lookTo = V(0, 6.6, -6.8), fov = 70, fovTo = 66, ease = "Out" },
			{ at = AX - 0.03, from = V(9.5, 1.4, 2), to = V(8.6, 2.2, 3.4), look = V(0, 1, -7), fov = 76, fovTo = 62, ease = "Out" },
			{ at = SPIN + 1.55, from = V(5, 3, 10), look = V(0, 0.6, -4), fov = 66 },
		},
		screen = {
			{ kind = "Dim", at = START, dur = SPIN - START, amount = 0.4 },
			{ kind = "Lines", at = START, dur = SPIN - START, color = PAPER, trans = { 0.65, 0.4 } },
			{ kind = "Void", at = AX + 0.06, dur = 0.1, color = INK, dist = 2, attacker = JADE, victim = PAPER },
			{ kind = "Lines", at = AX + 0.16, dur = 0.25, color = JADE, trans = { 0.1, 1 } },
		},
	}
end

-- 3. ESPEJO DE TINTA -----------------------------------------------------------------------
-- Contraataque: espera, desvía el puño del rival, lo carga al hombro y cae con la rodilla.
local function mirror(): any
	local me, foe = Kit.actor(), Kit.actor(true)
	local BLOCK, GRAB, SLAM, KNEE = 0.86, 1.2, 1.62, 2.4
	step(me, 0, V(0, 0, 0), Kit.IDLE)
	step(me, 0.25, V(0, 0, 0), CRANE, "Out")
	step(me, BLOCK - 0.1, V(0, 0, 0), Kit.with(CRANE, { WS = V(10, 20, 0) }), "Linear")
	step(me, BLOCK, V(0.7, 0, -0.2), PARRY, "In")
	step(me, 1.04, V(0.9, 0, -0.3), Kit.with(PARRY, { WS = V(10, 56, 0) }), "Out")
	step(me, GRAB, V(0.2, 0, -1.6), Kit.with(Kit.SUMO, { RA = V(96, 0, -10), LA = V(96, 0, 10), RT = V(-8, 150, 0) }), "InOut")
	step(me, SLAM, V(0, 0, -1), Kit.with(THROW, { RT = V(-26, 180, 0) }), "In")
	step(me, 1.84, V(0, 0, -1), Kit.with(THROW, { RT = V(-20, 180, 0) }), "Out")
	step(me, 2.14, V(0, 8, 2.4), Kit.with(Kit.TUCK, { RT = V(-200, 180, 0) }), "Out")
	step(me, KNEE, V(0, 0.4, 4.4), Kit.with(Kit.CROUCH, { RL = V(100, 0, 4), RK = V(-126, 0, 0), RT = V(-366, 180, 0), RA = V(-60, 0, 60), LA = V(-60, 0, -60) }), "In")
	step(me, 2.95, V(0, 0.2, 4.4), Kit.with(Kit.CROUCH, { RT = V(-368, 180, 0) }), "Out")
	step(me, 3.3, V(0, 0, 0.5), Kit.with(Kit.STAND, { RT = V(-360, 180, 0) }))
	Kit.home(me, 3.85, Kit.with(Kit.IDLE, { RT = V(-360, 360, 0) }))

	step(foe, 0, FOE, Kit.IDLE)
	step(foe, 0.38, FOE, Kit.COCK, "Out")
	step(foe, 0.6, V(0, 0, -5.6), Kit.with(Kit.COCK, { WS = V(-10, -58, 0) }), "Linear")
	step(foe, BLOCK, V(0, 0, -2.7), Kit.PUNCH, "In")
	step(foe, 1.04, V(-0.3, 0, -2.5), Kit.with(Kit.PUNCH, { RA = V(140, 0, 60), WS = V(-24, 60, 0), HD = V(20, 0, 0) }), "Out")
	step(foe, GRAB, V(0, 0.4, -2.2), Kit.with(Kit.PUNCH, { RT = V(-44, 0, 0), RL = V(-20, 0, 10) }))
	step(foe, 1.44, V(0, 5.4, -0.4), Kit.with(Kit.FLOAT, { RT = V(-180, 0, 0) }), "Linear")
	step(foe, SLAM, V(0, 0, 3.8), Kit.with(Kit.FLAT, { RT = V(-272, 0, 0) }), "In")
	step(foe, 1.86, V(0, 1.6, 4.2), Kit.with(Kit.FLOAT, { RT = V(-276, 0, 0) }), "Out")
	step(foe, 2.1, V(0, 0, 4.4), Kit.with(Kit.FLAT, { RT = V(-272, 0, 0) }), "In")
	step(foe, KNEE, V(0, 0, 4.4), Kit.with(Kit.FLAT, { RT = V(-272, 0, 0) }), "Linear")
	step(foe, KNEE + 0.08, V(0, 0, 4.4), Kit.with(Kit.FLAT, { RT = V(-272, 0, 0), RL = V(66, 0, 14), LL = V(60, 0, -14), RA = V(70, 0, 40), LA = V(70, 0, -40), HD = V(-40, 0, 0) }), "Out")
	step(foe, 3.28, V(0, 0, 4.4), Kit.with(Kit.FLAT, { RT = V(-272, 0, 0) }))
	step(foe, 3.3, FOE, Kit.with(Kit.FLAT, { RT = V(-272, 0, 0) }), "Linear")
	Kit.home(foe, 3.8, Kit.with(Kit.IDLE, { RT = V(-360, 0, 0) }))
	return {
		id = "Ibis3", displayName = "Espejo de Tinta", cooldown = 14, dur = 3.95, attacker = me.keys, victim = foe.keys,
		hits = { { at = SLAM, damage = 9 }, { at = KNEE, damage = 11 } },
		beats = {
			{ at = 0.12, pos = "attacker", layers = { enso(12, 1.1), Kit.gather("attacker", JADE, DEEP, 30, 0.6), feathers(10, 8), { kind = "Sound", sound = "SFX_Oro_Chime", pitch = 1.3, volume = 0.6 } } },
			{ at = BLOCK, pos = V(0.2, 1, -1.6), camera = { shake = 0.6, roughness = 16, hitstop = 0.16 }, layers = Beats.join(strike(9, 1.4, AMBER), {
				wings(5, 0.4, { edge = { PAPER, AMBER, JADE } }),
				halo(16, AMBER, 0.4),
				Kit.lamp("impact", AMBER, { 9, 0 }, { 18, 22 }, 0.3), Kit.ghost(AMBER, 0.4), { kind = "Sound", sound = "SFX_Oro_Impact", pitch = 1.5, volume = 0.8 },
			}) },
			{ at = 1.3, pos = "victim", layers = { { twist("victim", 4, 1.4, 0.35) }, brush(V(0, 0, -4), V(0, -2, 5), 2.2, 6), Kit.wake("victim", "TX_Smoke_4x4", { INK, DEEP }, 14, 0.3, 2.4), { kind = "Sound", sound = "SFX_Swing_Heavy", pitch = 1.1, volume = 0.9 } } },
			{ at = SLAM, pos = V(0, 0, 4), camera = { shake = 0.8, roughness = 11, hitstop = 0.08 }, layers = Beats.join(strike(13, 0.9), puddle(9, 1.8, 70), Beats.shock(PAPER, DUST), { { kind = "Debris", floor = true, count = 20, speed = 15, up = 24, size = 0.8, dur = 1.6 } }) },
			{ at = KNEE, pos = V(0, 0, 4.4), camera = { shake = 1, roughness = 9, hitstop = 0.1, fov = 14 }, layers = Beats.join(strike(18, 0.7), quake(0.85), crane(28, 0.65, 8, 0.12), { wings(8, 0.5), brush(V(0, 11, 2), V(0, -2, 4.6), 2.6, 2), feathers(30, 40) }) },
		} :: { any },
		shots = {
			{ at = 0, from = V(7.6, -1.2, 5), to = V(6.4, -0.8, 4), look = V(0, 0.3, -2), fov = 62, fovTo = 54 },
			{ at = BLOCK - 0.12, from = V(-9, 0.4, 0.6), to = V(-7.6, 0.6, 0), look = V(0.2, 0.4, -1.6), fov = 56, fovTo = 48, roll = -8 },
			{ at = GRAB - 0.06, from = V(10, 0.6, -0.4), to = V(9.4, 0.4, 2), look = V(0, 1.4, 0.4), fov = 64, fovTo = 60, ease = "Linear" },
			{ at = 1.9, from = V(-10, -0.6, 11), to = V(-9.4, 0.8, 11.6), look = V(0, 3.4, 3), lookTo = V(0, 0, 4), fov = 72, fovTo = 60, roll = 5, ease = "In" },
			{ at = 3.29, from = V(5, 3, 10), look = V(0, 0.6, -4), fov = 66 },
		},
		screen = {
			{ kind = "Dim", at = 0.12, dur = BLOCK - 0.12, amount = { 0, 0.5 } },
			{ kind = "Void", at = BLOCK + 0.01, dur = 0.08, color = AMBER, dist = 2, attacker = INK, victim = PAPER },
			{ kind = "Void", at = KNEE + 0.01, dur = 0.09, color = PAPER, dist = 2, attacker = INK, victim = INK },
			{ kind = "Lines", at = KNEE + 0.1, dur = 0.25, color = JADE, trans = { 0.1, 1 } },
		},
	}
end

-- 4. CAÍDA DE GARZA ------------------------------------------------------------------------
-- Patada ascendente, lo sigue al cielo, lo castiga arriba y baja en barrena con los dos pies.
local function heron(): any
	local me, foe = Kit.actor(), Kit.actor(true)
	local RISE, CHASE, HOOK, DIVE, LAND = 0.5, 1.02, 1.42, 1.95, 2.3
	local SKY = V(0, 22, -8)
	step(me, 0, V(0, 0, 0), Kit.IDLE)
	step(me, 0.3, V(0, 0, -2), Kit.with(Kit.READY, { PS = V(0, -1.3, 0) }), "Out", FOE)
	step(me, RISE, V(0, 1.6, -4), Kit.with(AXE, { RL = V(150, 0, 4), RT = V(30, 0, 0) }), "In")
	step(me, 0.72, V(0, 3.4, -3.4), Kit.with(Kit.TUCK, { RT = V(230, 0, 0) }), "Out")
	step(me, 0.86, V(0, 0, -3), Kit.with(Kit.READY, { RT = V(330, 0, 0), PS = V(0, -1.2, 0) }), "In")
	step(me, CHASE, V(1, 12, -5), Kit.with(Kit.fly(V(0, 0, -3), V(1, 20, -6)), { RT = V(352, 0, 0) }), "In")
	step(me, 1.18, V(3, 21, -7.6), Kit.with(Kit.WIND, { RT = V(350, -40, 0) }), "Out", SKY)
	step(me, HOOK, V(2, 22, -7.8), Kit.with(SIDE, { RT = V(360, 400, 40) }), "In", SKY)
	step(me, 1.7, V(0, 30, -8), Kit.with(Kit.SPREAD, { RT = V(360, 720, 0) }), "Out", V(0, 0, -40))
	step(me, DIVE, V(0, 31, -8), Kit.with(Kit.TUCK, { RT = V(330, 720, 0) }), "Linear")
	step(me, LAND, V(0, 0.8, -8), Kit.with(Kit.STAND, { RT = V(356, 1800, 0), RL = V(20, 0, 2), LL = V(20, 0, -2), RA = V(172, 0, 8), LA = V(172, 0, -8), RE = V(4, 0, 0), LE = V(4, 0, 0) }), "In")
	step(me, 2.44, V(0, 0.6, -8), Kit.with(Kit.LAND, { RT = V(336, 1800, 0) }), "Out")
	step(me, 2.95, V(0, 0.4, -8), Kit.with(Kit.LAND, { RT = V(338, 1800, 0) }), "Linear")
	step(me, 3.2, V(0, 4.6, -4), Kit.with(Kit.TUCK, { RT = V(540, 1800, 0) }), "Out")
	step(me, 3.44, V(0, 0, -1), Kit.with(CRANE, { RT = V(720, 1800, 0) }), "In")
	Kit.home(me, 4, Kit.with(Kit.IDLE, { RT = V(720, 1800, 0) }))

	step(foe, 0, FOE, Kit.IDLE)
	step(foe, RISE, FOE, Kit.with(Kit.IDLE, { HD = V(-20, 0, 0) }))
	step(foe, RISE + 0.07, FOE + V(0, 2, 0), Kit.with(Kit.HURT, { HD = V(60, 0, 0) }), "Out")
	step(foe, 1.2, SKY, Kit.with(Kit.FLOAT, { RT = V(330, 0, 0) }), "Out")
	step(foe, HOOK, SKY, Kit.with(Kit.FLOAT, { RT = V(370, 0, 0) }), "Linear")
	step(foe, HOOK + 0.06, SKY + V(-0.8, 0, 0), Kit.with(Kit.GUT, { RT = V(360, 0, 40) }), "Out")
	step(foe, DIVE + 0.1, V(0, 21, -8), Kit.with(Kit.FLOAT, { RT = V(448, 0, 0) }), "Linear")
	step(foe, LAND, V(0, 0, -8), Kit.with(Kit.FLAT, { RT = V(448, 0, 0), PS = V(0, -2.6, 0) }), "In")
	step(foe, LAND + 0.08, V(0, 0, -8), Kit.with(Kit.FLAT, { RT = V(448, 0, 0), RL = V(70, 0, 14), LL = V(64, 0, -14), RA = V(80, 0, 40), LA = V(80, 0, -40) }), "Out")
	step(foe, 3.4, V(0, 0, -8), Kit.with(Kit.FLAT, { RT = V(448, 0, 0) }))
	Kit.home(foe, 4, Kit.with(Kit.IDLE, { RT = V(360, 0, 0) }))
	return {
		id = "Ibis4", displayName = "Caída de Garza", cooldown = 16, dur = 4.1, attacker = me.keys, victim = foe.keys,
		hits = { { at = RISE, damage = 4 }, { at = HOOK, damage = 5 }, { at = LAND, damage = 14 } },
		beats = {
			{ at = RISE, pos = V(0, 1, -6), camera = { shake = 0.7, roughness = 13, hitstop = 0.08 }, layers = Beats.join(strike(13), puddle(8, 1.5, 10), { twist("impact", 5, 3, 0.5) }, Beats.shock(PAPER, DUST), Kit.line(V(0, -2, -5.6), V(0, 24, -8), { PAPER, JADE }, 2.4, 0.5, INK), { Kit.wake("victim", "TX_Smoke_4x4", { INK, DEEP }, 20, 0.5, 2.6) }) },
			{ at = 0.88, pos = V(0, 0, -3), camera = { shake = 0.5, roughness = 14, fov = 8 }, layers = Beats.join(Beats.shock(PAPER, DUST), Kit.line(V(0, -3, -3), V(2, 24, -7), { PAPER, JADE }, 1.4, 0.45, INK), { wings(6, 0.4, { open = { 1, 0.3, 0.15 } }), Kit.ghost(JADE, 0.4), { kind = "Sound", sound = "SFX_Swing_Heavy", pitch = 1.3, volume = 0.9 } }) },
			{ at = HOOK, pos = SKY, camera = { shake = 0.7, roughness = 13, hitstop = 0.09 }, layers = Beats.join(strike(14, 0.9), { wings(5, 0.3), brush(V(7, 24, -6), V(-6, 20, -9), 2.2, 4), feathers(30, 40) }) },
			{ at = DIVE - 0.22, pos = "attacker", layers = { wings(7.5, 0.3, { count = 10 }), Kit.gather("attacker", PAPER, JADE, 30, 0.2), Kit.glow("attacker", PAPER, JADE, num(2, 8, 2), 0.24), { kind = "Sound", sound = "SFX_Oro_Chime", pitch = 0.9, volume = 0.8 } } },
			{ at = DIVE + 0.06, pos = "attacker", camera = { shake = 0.5, roughness = 15 }, layers = Beats.join(Kit.line(V(0, 36, -8), V(0, -2, -8), { PAPER, JADE }, 5, 0.6, INK), Kit.rays(V(0, 34, -8), V(0, 0, -8), 10, 3, { INK, JADE, PAPER }, 0.6, 0.2), { twist("attacker", 4.5, 2.6, 0.3, { follow = true }) }, { Kit.ghost(JADE, 0.4), { kind = "Sound", sound = "SFX_Swing_Heavy", pitch = 0.8, volume = 1 } }) },
			{ at = LAND, pos = V(0, 0, -8), camera = { shake = 1, roughness = 8, hitstop = 0.12, fov = 18 }, layers = Beats.join(strike(24, 0.6), quake(1.25), crane(38, 0.7, 11, 0.14), { feathers(50, 60), Kit.dome("impact", { PAPER, JADE, DEEP }, { 2, 13, 15 }, 0.35, { 0.1, 0.5, 1 }) }) },
		} :: { any },
		shots = {
			{ at = 0, from = V(6, -2, 1), to = V(6.4, -2.2, -1), look = V(0, 0, -4), lookTo = V(0, 3, -6), fov = 68, fovTo = 76, roll = 5, ease = "In" },
			{ at = 0.7, from = V(9, -1.6, 4), to = V(9, 6, 3), look = V(0, 2, -5), lookTo = V(1, 18, -7), fov = 74, fovTo = 66 },
			{ at = 1.14, from = V(-7, 23, 1), to = V(-6, 22.4, -1), look = V(0.6, 22, -8), fov = 62, fovTo = 56, roll = -7 },
			{ at = 1.6, from = V(8, 34, 1), to = V(6.6, 36, 0), look = "attacker", fov = 60, fovTo = 54 },
			{ at = DIVE + 0.04, from = V(13, 5, 5), to = V(12, 1.4, 4), look = "attacker", lookTo = V(0, 1, -8), fov = 78, fovTo = 74, ease = "In" },
			{ at = LAND + 0.1, from = V(12, 1.6, 4), to = V(11, 3.4, 7), look = V(0, 0.4, -7), fov = 72, fovTo = 62, ease = "Out" },
			{ at = 3.46, from = V(5, 3, 10), look = V(0, 0.6, -4), fov = 66 },
		},
		screen = {
			{ kind = "Lines", at = 0.88, dur = 0.3, color = PAPER, trans = { 0.3, 1 } },
			{ kind = "Dim", at = 1.14, dur = DIVE - 1.14, amount = { 0, 0.55 } },
			{ kind = "Lines", at = DIVE + 0.04, dur = LAND - DIVE, color = JADE, trans = { 0.6, 0.1 } },
			{ kind = "Void", at = LAND + 0.01, dur = 0.12, color = JADE, dist = 2, attacker = INK, victim = INK },
			{ kind = "Fill", at = LAND + 0.13, dur = 0.2, color = PAPER, trans = { 0.2, 1 } },
		},
	}
end

-- 5. CIELO DE TINTA (ulti) -----------------------------------------------------------------
-- El mundo se vuelve papel. Lo eleva, lo cruza catorce veces dibujando en el aire, se queda
-- inmóvil sobre un pie mientras el rival cuelga, y lo cierra todo de una sola palma.
local function sky(): any
	local me, foe = Kit.actor(), Kit.actor(true)
	local OPEN, LIFT, DRAW, STILL, SEAL, CRASH = 1.1, 1.5, 1.9, 4.1, 5.2, 5.85
	local HEART = V(0, 16, -14)
	local hits, beats = {} :: { any }, {} :: { any }
	step(me, 0, V(0, 0, 0), Kit.IDLE)
	step(me, 0.35, V(0, 0, 0), Kit.with(Kit.SUMO, { RA = V(70, 0, -30), LA = V(70, 0, 30) }), "Out")
	step(me, 0.7, V(0, 0, 0), Kit.with(Kit.SUMO, { RA = V(80, 0, -34), LA = V(80, 0, 34), WS = V(-34, 0, 0) }), "Linear")
	step(me, 0.86, V(0, 0, 0), Kit.with(CRANE, { WS = V(24, 0, 0), HD = V(20, 0, 0) }), "Out")
	step(me, OPEN + 0.1, V(0, 0, 0), CRANE, "Linear")
	step(me, LIFT - 0.12, V(0, 0, -2.6), Kit.with(Kit.low(1), { PS = V(0, -1, 0) }), "In", FOE)
	step(me, LIFT, V(0, 0.8, -4.4), Kit.with(Kit.UPPER, { RT = V(20, 20, 0) }), "In")
	step(me, DRAW - 0.12, V(0, 7, -5), Kit.with(Kit.TUCK, { RT = V(-300, 0, 0) }), "Out")
	step(foe, 0, FOE, Kit.IDLE)
	step(foe, 0.8, FOE, Kit.IDLE)
	step(foe, LIFT, FOE, Kit.with(Kit.IDLE, { RA = V(70, 0, 0), RE = V(60, 0, 0), LA = V(70, 0, 0), LE = V(60, 0, 0), WS = V(10, 0, 0) }))
	step(foe, DRAW, HEART, Kit.with(Kit.FLOAT, { RT = V(300, 0, 0) }), "Out")
	table.insert(hits, { at = LIFT, damage = 4 })

	-- Catorce cruces sobre una esfera: cada parada queda en el lado contrario de la anterior.
	local hops = {}
	local moves = { Kit.KICK, SIDE, PALMS, Kit.CLING, Kit.HOOK, AXE }
	for i = 1, 14 do
		local a = i * 2.51
		local rise = math.sin(i * 1.9) * 0.6
		local r = 12 - i * 0.25
		local at = DRAW + i * (0.185 - i * 0.0023)
		table.insert(hops, { at, HEART + V(math.cos(a) * r, rise * r, math.sin(a) * r), moves[(i - 1) % #moves + 1] })
		local s = if i % 2 == 0 then 1 else -1
		step(foe, at - 0.05, HEART + V(0.9 * s, rise, 0), Kit.with(if i % 3 == 0 then Kit.GUT else Kit.HURT, { RT = V(300 + i * 34, i * 70, 16 * s) }), "Out")
		table.insert(hits, { at = at - 0.09, damage = 1 })
	end
	for _, beat in Kit.rush(me, hops, function(from: Vector3, to: Vector3, i: number): any
		return { pos = "victim", camera = { shake = 0.4 + i * 0.03, roughness = 16, hitstop = 0.02 }, layers = Beats.join(strike(7 + i * 0.35, 0.9 + i * 0.05, if i % 3 == 0 then AMBER else JADE), {
			Kit.slash(from, to, INK, if i % 3 == 0 then AMBER else JADE, 1.5, 1.1, { ink = true, matte = true, arc = if i % 2 == 0 then 3 else -3, hairs = 5 }),
			Kit.ghost(if i % 2 == 0 then INK else JADE, 0.4), { kind = "Sound", sound = "SFX_Swing", pitch = 1 + i * 0.05, volume = 0.7 },
		}) }
	end) do
		table.insert(beats, beat)
	end
	-- Silencio: él baja y posa un pie; el rival sigue colgado.
	step(me, STILL + 0.3, V(0, 0, 0), Kit.with(CRANE, { WS = V(-20, 0, 0) }), "InOut", V(0, 0, -40))
	step(me, SEAL - 0.32, V(0, 0, 0), CRANE, "Out")
	step(me, SEAL - 0.14, V(0, 0, 0.8), Kit.with(Kit.COCK, { RT = V(-14, -24, 0), PS = V(0, -1.2, 0) }), "Out")
	step(me, SEAL, V(0, 0, -3), Kit.with(PALMS, { LA = V(-50, 0, -40), LE = V(70, 0, 0), WS = V(-14, 44, 0), HD = V(24, -40, 0) }), "In")
	step(me, 6.6, V(0, 0, -3.2), Kit.with(PALMS, { LA = V(-54, 0, -44), LE = V(60, 0, 0), WS = V(-18, 48, 0), HD = V(26, -44, 0) }), "Linear")
	step(me, 7.1, V(0, 0, -2), Kit.with(CRANE, { WS = V(0, 0, 0) }))
	Kit.home(me, 7.8)
	step(foe, STILL + 0.2, HEART, Kit.with(Kit.SPREAD, { RT = V(724, 1080, 0), HD = V(30, 0, 0) }), "Out")
	step(foe, SEAL - 0.3, V(0, 14, -14), Kit.with(Kit.SPREAD, { RT = V(730, 1080, 0), HD = V(34, 0, 0) }), "Linear")
	step(foe, SEAL, V(0, 1, -7), Kit.with(Kit.FLOAT, { RT = V(724, 1080, 0) }), "In")
	step(foe, SEAL + 0.08, V(0, 1, -9), Kit.with(Kit.GUT, { RT = V(700, 1080, 0) }), "Out")
	step(foe, CRASH, V(0, 2, -78), Kit.with(Kit.FLOAT, { RT = V(1100, 1080, 0) }), "Linear")
	step(foe, CRASH + 0.12, V(0, 0, -86), Kit.with(Kit.FLAT, { RT = V(1168, 1080, 0) }), "Linear")
	step(foe, 7, V(0, 0, -90), Kit.with(Kit.FLAT, { RT = V(1168, 1080, 0) }), "Out")
	step(foe, 7.02, FOE, Kit.with(Kit.FLAT, { RT = V(1168, 1080, 0) }), "Linear")
	Kit.home(foe, 7.8, Kit.with(Kit.IDLE, { RT = V(1080, 1080, 0) }))
	table.insert(hits, { at = SEAL + 0.02, damage = 24 })

	for _, beat in {
		{ at = 0.1, pos = "attacker", camera = { shake = 0.3, roughness = 7 }, layers = {
			Kit.gather("attacker", JADE, DEEP, 60, 0.7), Kit.aura("TX_Wisp", JADE, DEEP, 40, 0.9, 3), Kit.lamp("attacker", JADE, { 1, 5 }, { 12, 24 }, 0.9), { kind = "Sound", sound = "SFX_Escarcha_Wind", pitch = 0.7, volume = 0.9 },
		} },
		{ at = 0.8, pos = "attacker", camera = { shake = 0.8, roughness = 10, fov = 14 }, layers = Beats.join(Beats.shock(PAPER, DUST), puddle(17, 1.5, 0), crane(30, 0.6, 8), { wings(11, 0.5, { count = 11 }), enso(34, 1), splash(26, 7), feathers(60, 50), Kit.dome("attacker", { PAPER, JADE }, { 1, 20, 24 }, 0.4, { 0.2, 0.6, 1 }), { kind = "Sound", sound = "SFX_Oro_Impact", pitch = 0.8, volume = 1 } }) },
		{ at = LIFT, camera = { shake = 0.8, roughness = 12, hitstop = 0.08 }, layers = Beats.join(strike(14, 0.8), { twist("impact", 6, 3, 0.5) }, Beats.shock(PAPER, DUST), Kit.line(V(0, -3, -6), V(0, 24, -15), { PAPER, JADE }, 3, 0.6, INK)) },
		-- Lo dibujado queda flotando alrededor del rival.
		{ at = STILL + 0.1, pos = HEART, layers = Beats.join(Kit.swarm(HEART, 9, 9, 0.5, INK, JADE, 0.9, 11), {
			drawn("TX_Enso", col(JADE, JADE, PAPER), num(26, 17, 3), 1, nil, { RotSpeed = range(420), Transparency = num(0.6, 0.1, 0), ZOffset = 0 }), feathers(40, 16), { kind = "Sound", sound = "SFX_Oro_Chime", pitch = 0.6, volume = 1 },
		}) },
		{ at = SEAL, pos = V(0, 1, -7), camera = { shake = 1, roughness = 9, hitstop = 0.16, fov = 20 }, layers = Beats.join(strike(24, 0.6), quake(0.8), { twist("impact", 13, 3.4, 0.8, { rot = V(-90, 0, 0) }) }, crane(46, 0.8, 12, 0.18), { wings(10, 0.8, { count = 11 }) }, Kit.line(V(0, 1, -6), V(0, 2, -100), { PAPER, JADE }, 9, 0.9, INK), Kit.rays(V(0, 1, -8), V(0, 2, -90), 14, 6, { INK, JADE, AMBER }, 1, 0.3), {
			halo(40, JADE, 0.6),
			halo(30, JADE, 0.6, { at = 0.08, offset = V(0, 0, -20) }),
			halo(22, AMBER, 0.6, { at = 0.16, offset = V(0, 0, -44) }),
			Kit.wake("victim", "TX_Smoke_4x4", { INK, DEEP }, 40, 0.6, 7), feathers(60, 80),
		}) },
		{ at = CRASH + 0.12, pos = V(0, 0, -86), camera = { shake = 0.7, roughness = 7 }, layers = Beats.join(strike(30, 0.5), crane(60, 0.8, 22, 0.05), Beats.shock(PAPER, DUST), Beats.smoke(DUST, INK), Beats.rubble(1.8)) },
	} :: { any } do
		table.insert(beats, beat)
	end
	return {
		id = "Ibis5", displayName = "Cielo de Tinta", charged = true, dur = 8, attacker = me.keys, victim = foe.keys, beats = beats, hits = hits,
		shots = {
			{ at = 0, from = V(6, -2, -8), to = V(5, -1.2, -6.8), look = "attacker", fov = 62, fovTo = 50, roll = -6 },
			{ at = 0.76, from = V(-7, -1.6, -9), to = V(-9, -0.8, -11), look = V(0, 0.8, -1.6), fov = 72, fovTo = 64 },
			{ at = LIFT - 0.16, from = V(8, -2.2, 0), to = V(9, -2, 3), look = V(0, 1, -5), lookTo = V(0, 11, -9), fov = 72, fovTo = 78, ease = "In" },
			{ at = DRAW, from = V(26, 15, 4), to = V(-20, 20, 8), look = HEART, fov = 66, fovTo = 72, ease = "Linear" },
			{ at = DRAW + 1.15, from = V(-24, 8, -20), to = V(8, 6, 14), look = HEART, fov = 72, fovTo = 66, ease = "Linear" },
			{ at = STILL + 0.16, from = V(4.6, -1.8, 5.6), to = V(3.8, -1.6, 4.8), look = V(0, 3, -5), fov = 74, fovTo = 66, ease = "Linear" },
			{ at = SEAL - 0.2, from = V(8.5, 0, -1), to = V(7.4, 0.6, 0), look = V(0, 0.6, -5), fov = 66, fovTo = 60 },
			{ at = SEAL + 0.1, from = V(4.4, 1.6, 4.6), to = V(3, 3, 8), look = V(0, 1, -14), lookTo = V(0, 1, -60), fov = 88, fovTo = 66, ease = "Out" },
			{ at = 7.01, from = V(5, 3, 10), look = V(0, 0.6, -4), fov = 66 },
		},
		screen = {
			{ kind = "Dim", at = 0.05, dur = 0.75, amount = { 0, 0.65 } },
			{ kind = "Card", at = 0.82, dur = 0.24, text = "IBIS", color = JADE, back = INK },
			{ kind = "Void", at = LIFT + 0.02, dur = 0.08, color = PAPER, dist = 2, attacker = INK, victim = INK },
			-- El cielo de papel mientras dibuja.
			{ kind = "Void", at = DRAW, dur = STILL - DRAW + 0.16, color = { hex("#e9e2cb"), hex("#d3e6d6") }, dist = 60 },
			{ kind = "Dim", at = STILL + 0.16, dur = SEAL - STILL - 0.16, amount = 0.55 },
			{ kind = "Void", at = SEAL + 0.01, dur = 0.14, color = INK, dist = 2, attacker = JADE, victim = PAPER },
			{ kind = "Fill", at = SEAL + 0.15, dur = 0.25, color = PAPER, trans = { 0, 1 } },
			{ kind = "Lines", at = SEAL + 0.2, dur = 0.4, color = JADE, trans = { 0.1, 1 } },
		},
	}
end

-- RITMO ------------------------------------------------------------------------------------
-- Las escenas se escriben con tiempos cómodos y aquí se comprimen: `marks` = { escrito, final }.
-- Lo rápido (pasos, patadas) se aprieta; la pausa justo antes del remate casi no se toca.
local LIMIT: { [string]: number } = { WS = 1.3, HD = 1.2, RA = 1.12, LA = 1.12, RL = 1.12, LL = 1.12 }
local function loud(keys: { any })
	for i = 2, #keys - 1 do
		local pose = keys[i].pose
		for channel, k in LIMIT do
			pose[channel] *= k
		end
		-- Solo la inclinación: las vueltas completas y los cuerpos tumbados quedan igual.
		local r = pose.RT
		local function lean(x: number): number
			local rest = (x + 180) % 360 - 180
			return if math.abs(rest) < 45 then x + rest * 0.35 else x
		end
		pose.RT = V(lean(r.X), r.Y, lean(r.Z))
	end
end
local function finish(skill: any, marks: { { number } }): any
	local function map(t: number): number
		for i = 2, #marks do
			local a, b = marks[i - 1], marks[i]
			if t <= b[1] or i == #marks then
				return a[2] + (t - a[1]) * (b[2] - a[2]) / (b[1] - a[1])
			end
		end
		return t
	end
	loud(skill.attacker)
	loud(skill.victim)
	for _, list in { skill.attacker, skill.victim } do
		for _, key in list do
			key.t = map(key.t)
		end
	end
	-- Los cuadros de silueta llevan trazos radiales: el fondo plano solo se veía vacío.
	for _, item in table.clone(skill.screen) do
		if item.kind == "Void" and item.dist == 2 then
			table.insert(skill.screen, { kind = "Lines", at = item.at, dur = item.dur, color = if item.color == INK then JADE else INK, trans = { 0, 0.15 } })
		end
	end
	for _, item in skill.screen do
		item.dur = math.max(map(item.at + item.dur) - map(item.at), math.min(item.dur, 0.1))
	end
	for _, list in { skill.beats, skill.hits, skill.shots, skill.screen } do
		for _, item in list do
			item.at = map(item.at)
		end
	end
	for _, beat in skill.beats do -- brush y compañía devuelven varias capas
		local flat = {}
		for _, layer in beat.layers do
			if layer.kind then
				if layer.kind == "Slash" and layer.ink then
					layer.stroke = true -- pincelada dibujada
				end
				table.insert(flat, layer)
			else
				for _, part in layer do
					if part.kind == "Slash" and part.ink then
						part.stroke = true
					end
					table.insert(flat, part)
				end
			end
		end
		beat.layers = flat
	end
	skill.dur = map(skill.dur)
	skill.snap = 1.6
	return skill
end

return {
	id = "Ibis",
	displayName = "Ibis, la grulla de tinta",
	skills = {
		finish(reed(), { { 0, 0 }, { 0.22, 0.11 }, { 0.98, 0.58 }, { 1.12, 0.68 }, { 1.4, 0.9 }, { 1.62, 1.04 }, { 2.35, 1.56 }, { 3.25, 2.4 } }),
		finish(plumes(), { { 0, 0 }, { 0.5, 0.28 }, { 1.7, 1.18 }, { 2.7, 1.77 }, { 3.04, 2 }, { 3.57, 2.36 }, { 3.71, 2.48 }, { 4.29, 2.95 }, { 5.24, 3.65 } }),
		finish(mirror(), { { 0, 0 }, { 0.25, 0.13 }, { 0.86, 0.56 }, { 1.2, 0.8 }, { 1.62, 1.08 }, { 2.14, 1.44 }, { 2.4, 1.62 }, { 2.95, 2.05 }, { 3.95, 2.8 } }),
		finish(heron(), { { 0, 0 }, { 0.3, 0.17 }, { 0.5, 0.3 }, { 1.02, 0.66 }, { 1.42, 0.97 }, { 1.7, 1.17 }, { 1.95, 1.4 }, { 2.3, 1.62 }, { 2.95, 2.14 }, { 4.1, 3 } }),
		finish(sky(), { { 0, 0 }, { 0.7, 0.45 }, { 0.86, 0.56 }, { 1.1, 0.82 }, { 1.5, 1.08 }, { 1.9, 1.36 }, { 4.1, 3.05 }, { 4.88, 3.75 }, { 5.2, 4 }, { 5.85, 4.5 }, { 7, 5.35 }, { 8, 6.1 } }),
	},
}
