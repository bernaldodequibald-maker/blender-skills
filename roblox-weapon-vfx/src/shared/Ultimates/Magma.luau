--!strict
-- OCASO (Magma). Referencia: video 4, 4:00-4:14. Enciende el arma, tres giros de fuego
-- con la víctima en el aire, se recoge y suelta un sol que deja el piso al rojo.

local Beats = require(script.Parent.Parent.Beats)
local C = require(script.Parent.Parent.Curves)
local Kit = require(script.Parent.Parent.UltKit)
local num, col, hex, range = C.num, C.col, C.hex, C.range
local V = Vector3.new

local CORE, HOT, LAVA, EMBER = hex("#fff0b0"), hex("#ffa21f"), hex("#ff4a0a"), hex("#a11802")
local WHITE, SOOT = hex("#ffffff"), hex("#241a18")
local TOP, FRONT = Enum.NormalId.Top, Enum.NormalId.Front
local SUN = 4.15 -- estalla el sol

-- Fuego que sale del arma mientras dure `over`.
local function torch(count: number, over: number, size: number): any
	return { kind = "Emit", frame = "weapon", follow = true, over = over, texture = "TX_Fire_4x4", count = count, props = { Lifetime = range(0.3, 0.6), Speed = range(6, 16), EmissionDirection = TOP, SpreadAngle = Vector2.new(24, 24), Rotation = range(-20, 20), Size = num(size, size * 1.3, size * 0.5), Transparency = num(0, 0.1, 1), Color = col(CORE, HOT, LAVA, EMBER), Brightness = 3, LightEmission = 0.5 } }
end

-- Un giro completo: aro de fuego, estela y chispas.
local function spin(tilt: number, size: number): { any }
	return {
		{ kind = "Mesh", shape = "Clean", frame = "attacker", offset = V(0, 0.4, 0), rot = V(tilt, 0, tilt * 0.6), dur = 0.42, spin = 300, scale = { size * 0.55, size * 0.8 }, color = { CORE, HOT, LAVA, EMBER }, trans = { 0, 0, 0.3, 1 } },
		{ kind = "Mesh", shape = "Brush", frame = "attacker", offset = V(0, 0.8, 0), rot = V(tilt, 180, tilt * 0.6), dur = 0.5, spin = 330, scale = { size * 0.6, size * 0.9 }, color = { HOT, LAVA, EMBER }, trans = { 0.1, 0.2, 1 } },
		{ kind = "Emit", frame = "attacker", offset = V(0, -1, 0), texture = "TX_Fire_4x4", count = 12, props = { Lifetime = range(0.3, 0.55), Speed = range(26, 44), Drag = 4, EmissionDirection = FRONT, SpreadAngle = Vector2.new(180, 8), Rotation = range(-180, 180), Size = num(2, 5, 4), Transparency = num(0, 0.1, 1), Color = col(CORE, HOT, LAVA, EMBER), Brightness = 3, LightEmission = 0.4 } },
		{ kind = "Emit", texture = "TX_Ember", count = 22, props = { Lifetime = range(0.5, 1), Speed = range(14, 40), Drag = 3, SpreadAngle = Vector2.new(180, 180), Acceleration = V(0, 10, 0), Size = num(0.6, 0.4, 0), Color = col(CORE, HOT, LAVA), Brightness = 6 } },
		Kit.lamp("attacker", HOT, { 9, 0 }, { 22, 30 }, 0.5),
		{ kind = "Sound", sound = "SFX_Swing_Heavy", pitch = 0.75, volume = 0.9 },
	}
end

return {
	id = "Magma",
	displayName = "Ocaso",
	dur = 8,
	hits = { { at = 1.75, damage = 6 }, { at = 2.3, damage = 6 }, { at = 2.85, damage = 6 }, { at = SUN + 0.05, damage = 30 } },
	attacker = {
		{ t = 0, pose = Kit.IDLE },
		-- Alza el arma; el fuego sube por ella.
		{ t = 0.35, pose = Kit.with(Kit.IDLE, { RA = V(-30, 0, 20), HD = V(-10, 0, 0) }) },
		{ t = 0.7, pose = Kit.with(Kit.IDLE, { RA = V(100, 0, 0), LA = V(-20, 0, -25), RE = V(10, 0, 0), LE = V(62, 0, 0), RK = V(-26, 0, 0), HD = V(18, 0, 0), RT = V(6, 0, 0), RL = V(14, 0, 12), LL = V(-14, 0, -12) }), ease = "Out" },
		{ t = 1.4, pose = Kit.with(Kit.IDLE, { RA = V(106, 0, 4), LA = V(-24, 0, -30), HD = V(20, 0, 0), RT = V(8, 0, 0), RL = V(16, 0, 14), LL = V(-16, 0, -14) }), ease = "Linear" },
		{ t = 1.62, pose = Kit.with(Kit.CROUCH, { RA = V(80, 0, 80), LA = V(60, 0, -60), RT = V(-10, -50, 0) }) },
		{ t = 2.05, pose = Kit.with(Kit.CROUCH, { RA = V(88, 0, 80), LA = V(20, 0, -80), RT = V(-10, 340, 0), PS = V(0, -0.5, -1) }), ease = "InOut" },
		{ t = 2.2, pose = Kit.with(Kit.CROUCH, { RA = V(88, 0, 85), LA = V(20, 0, -80), RT = V(-10, 350, 0), PS = V(0, -0.3, -1) }), ease = "Linear" },
		{ t = 2.6, pose = Kit.with(Kit.FLOAT, { RA = V(70, 0, 80), LA = V(20, 0, -80), RT = V(-8, 720, 0), HD = V(0, 0, 0), PS = V(0, 1.4, -1.5) }), ease = "InOut" },
		{ t = 2.75, pose = Kit.with(Kit.FLOAT, { RA = V(70, 0, 85), LA = V(20, 0, -80), RT = V(-8, 735, 0), HD = V(0, 0, 0), PS = V(0, 1.6, -1.5) }), ease = "Linear" },
		{ t = 3.2, pose = Kit.with(Kit.IDLE, { RA = V(150, 0, 20), LA = V(20, 0, -70), RT = V(6, 1080, 0), PS = V(0, 0, -1.5) }), ease = "InOut" },
		-- Se recoge con el arma al cinto.
		{ t = 3.55, pose = Kit.with(Kit.CROUCH, { RA = V(35, 0, -40), LA = V(50, 0, 30), RE = V(72, 0, 0), LE = V(84, 0, 0), WS = V(-20, 20, 0), RT = V(-34, 1045, 0), HD = V(-10, 20, 0), PS = V(0, -1.2, -1.5) }), ease = "Out" },
		{ t = SUN - 0.06, pose = Kit.with(Kit.CROUCH, { RA = V(28, 0, -48), LA = V(46, 0, 34), RE = V(84, 0, 0), LE = V(92, 0, 0), WS = V(-26, 26, 0), RT = V(-40, 1035, 0), HD = V(-10, 25, 0), PS = V(0, -1.35, -1.5) }), ease = "Linear" },
		{ t = SUN + 0.08, pose = Kit.with(Kit.IDLE, { RA = V(120, 0, 60), LA = V(-30, 0, -70), RT = V(4, 1150, 0), RL = V(26, 0, 16), LL = V(-26, 0, -16), PS = V(0, -0.4, -1.5) }), ease = "Out" },
		{ t = 7, pose = Kit.with(Kit.IDLE, { RA = V(110, 0, 66), LA = V(-34, 0, -60), RT = V(2, 1156, 0), RL = V(28, 0, 16), LL = V(-28, 0, -16), PS = V(0, -0.4, -1.5) }), ease = "Linear" },
		{ t = 7.8, pose = Kit.with(Kit.IDLE, { RT = V(0, 1080, 0) }) },
	},
	victim = {
		{ t = 0, pose = Kit.IDLE },
		{ t = 1.7, pose = Kit.with(Kit.IDLE, { RA = V(40, 0, 20), LA = V(40, 0, -20) }) },
		{ t = 1.95, pose = Kit.with(Kit.HURT, { PS = V(0, 3.4, 0.6) }), ease = "Out" },
		{ t = 2.45, pose = Kit.with(Kit.FLOAT, { RT = V(70, 60, 0), PS = V(0, 5.2, 0.6) }), ease = "Out" },
		{ t = 2.95, pose = Kit.with(Kit.FLOAT, { RT = V(110, 200, 0), PS = V(0, 7.5, 0.2) }), ease = "Out" },
		{ t = SUN, pose = Kit.with(Kit.FLOAT, { RT = V(80, 330, 0), PS = V(0, 5.5, 0) }), ease = "InOut" },
		{ t = SUN + 1.4, pose = Kit.with(Kit.FLOAT, { RT = V(200, 560, 0), PS = V(0, 11, 16) }), ease = "Out" },
		{ t = SUN + 2.2, pose = Kit.with(Kit.FLAT, { RT = V(88, 360, 0), PS = V(0, -2.4, 14) }), ease = "In" },
		{ t = 7.3, pose = Kit.with(Kit.FLAT, { RT = V(88, 360, 0), PS = V(0, -2.4, 8) }), ease = "Linear" },
		{ t = 7.95, pose = Kit.with(Kit.IDLE, { RT = V(0, 360, 0) }) },
	},
	shots = {
		{ at = 0, from = V(-4.5, -0.6, -4.5), to = V(-5.5, -1.4, -5), look = V(0, 1, 0), lookTo = V(0, 3.4, 0), fov = 58, fovTo = 66 },
		{ at = 1.5, from = V(10, 5, 12), to = V(4, 4.5, 14), look = "both", fov = 66, fovTo = 62 },
		{ at = 2.7, from = V(-3, 5, 14), to = V(-9, 3.6, 10), look = "both", fov = 62, fovTo = 58 },
		{ at = 3.4, from = V(4.5, -1.2, -7.5), to = V(4.2, -1.2, -7), look = "attacker", lift = V(0, -0.4, 0), fov = 60, fovTo = 48, roll = -6, rollTo = -10 },
		{ at = SUN, from = V(0, 5, 22), to = V(0, 9, 34), look = V(0, 3, -4), lookTo = V(0, 7, -6), fov = 74, fovTo = 80, ease = "Out" },
		{ at = SUN + 1.75, from = V(9, 4, 15), to = V(6, 3, 12), look = V(0, 0.5, -2), fov = 66, fovTo = 60 },
	},
	screen = {
		{ kind = "Dim", at = 0.3, dur = SUN - 0.3, amount = { 0, 0.55, 0.6, 0.6, 0.6, 0.85 } },
		{ kind = "Fill", at = SUN - 0.02, dur = 0.3, color = WHITE, trans = { 0, 0.15, 1 } },
		{ kind = "Lines", at = SUN + 0.05, dur = 0.3, color = CORE, trans = { 0, 0.3, 1 } },
		{ kind = "Dim", at = SUN + 0.2, dur = 1.6, amount = { 0.4, 0.55, 0.3 } },
		{ kind = "Grade", at = SUN + 0.2, dur = 1.6, contrast = 0.25, saturation = 0.2, tint = hex("#ffb59a"), trans = { 0, 0, 1 } },
	},
	beats = {
		{ at = 0.4, pos = "attacker", layers = {
			torch(46, 1.15, 2.2),
			Kit.lamp("weapon", HOT, { 0, 6, 7 }, { 10, 20 }, 1.2),
			Kit.gather("weapon", CORE, LAVA, 30, 0.8),
		} },
		{ at = 0.72, pos = "attacker", camera = { shake = 0.45, roughness = 7 }, layers = {
			-- Columna sobre el arma y aro de brasas a los pies.
			{ kind = "Emit", frame = "weapon", offset = V(0, 0, -1), follow = true, over = 0.7, texture = "TX_Fire_4x4", count = 26, props = { Lifetime = range(0.35, 0.6), Speed = range(22, 46), Drag = 1, EmissionDirection = FRONT, SpreadAngle = Vector2.new(9, 9), Rotation = range(-10, 10), Size = num(3.6, 5.5, 3), Transparency = num(0, 0.1, 1), Color = col(CORE, HOT, LAVA, EMBER), Brightness = 3, LightEmission = 0.4 } },
			Kit.ring(LAVA, 24, 0.5), Kit.ring(hex("#e8dcd8"), 40, 0.6, 0.06),
			Kit.gust("attacker", hex("#d8ccc8"), 22, 0.4),
			{ kind = "Cracks", branches = 7, nodes = 4, length = 7, width = 0.4, dur = 1.6, color = { CORE, HOT, LAVA, EMBER } },
			{ kind = "Sound", sound = "SFX_Magma_Burst", pitch = 1.1, volume = 0.9 },
		} },
		{ at = 1.72, pos = "attacker", camera = { shake = 0.5, roughness = 11, hitstop = 0.04 }, layers = Beats.join(spin(8, 1), Beats.burst(CORE, HOT, 9), { torch(24, 1.5, 1.8) }) },
		{ at = 2.28, pos = "victim", camera = { shake = 0.55, roughness = 11, hitstop = 0.04 }, layers = Beats.join(spin(-14, 1.15), Beats.burst(CORE, HOT, 11)) },
		{ at = 2.84, pos = "victim", camera = { shake = 0.65, roughness = 11, hitstop = 0.05 }, layers = Beats.join(spin(20, 1.35), Beats.burst(CORE, HOT, 14)) },
		{ at = 3.5, pos = "attacker", camera = { shake = 0.3, roughness = 5 }, layers = {
			Kit.gather("attacker", CORE, LAVA, 70, 0.5),
			{ kind = "Mesh", shape = "ThinRing", frame = "attacker", rot = V(70, 0, 0), dur = 0.6, scale = { 9, 1 }, color = { CORE, HOT }, trans = { 0.6, 0 } },
			{ kind = "Mesh", shape = "ThinRing", frame = "attacker", rot = V(60, 90, 0), at = 0.08, dur = 0.5, scale = { 7, 0.6 }, color = { WHITE, HOT }, trans = { 0.6, 0 } },
			Kit.lamp("attacker", HOT, { 1, 6 }, { 12, 26 }, 0.65),
			{ kind = "Sound", sound = "SFX_Magma_Sizzle", pitch = 1.3, volume = 1 },
		} },
		-- EL SOL.
		{ at = SUN, pos = V(0, 0, -3), camera = { shake = 1, roughness = 8, fov = 16, hitstop = 0.08, vignette = 0.6, vignetteColor = hex("#5a1200") }, layers = Beats.join({
			{ kind = "Emit", frame = "ground", offset = V(-30, 10, -60), texture = "TX_Glow", count = 3, props = { Lifetime = range(2), Speed = range(0), Size = num(40, 170, 180, 120), Transparency = num(0, 0.15, 0.4, 1), Color = col(CORE, HOT, LAVA), LightEmission = 1, Brightness = 3, ZOffset = -6 } },
			-- El sol que se pone detrás de la explosión.
			{ kind = "Mesh", shape = "Ball", frame = "ground", offset = V(-38, 9, -78), dur = 2.2, ease = Enum.EasingStyle.Quint, scale = { 6, 33, 34, 34, 30 }, color = { CORE, hex("#ffd24a"), HOT, LAVA, EMBER }, trans = { 0, 0, 0, 0.1, 1 } },
			Kit.dome("ground", { WHITE, CORE, HOT, LAVA }, { 1, 9, 12, 13 }, 0.75, { 0, 0.1, 0.5, 1 }),
			{ kind = "Beam", mode = "column", even = true, count = 1, ring = 0, length = 95, width = 15, taper = 0.8, dur = 0.8, grow = { 0.6, 1 }, widthCurve = { 1, 0.7, 0 }, color = col(CORE, HOT), brightness = 3, veil = 0.1 },
			-- Horizonte de fuego.
			{ kind = "Mesh", shape = "Ring", frame = "ground", offset = V(0, 1.2, 0), dur = 1.5, scale = { 4, 34, 44 }, flat = 2.2, color = { CORE, HOT, LAVA }, trans = { 0, 0.15, 1 } },
			{ kind = "Emit", frame = "ground", offset = V(0, 3, 0), ring = 12, over = 0.7, texture = "TX_Fire_4x4", count = 88, props = { Lifetime = range(0.7, 1.3), Speed = range(16, 38), Drag = 1.6, EmissionDirection = TOP, SpreadAngle = Vector2.new(30, 30), Rotation = range(-14, 14), Size = num(7, 17, 15), Transparency = num(0, 0, 0.3, 1), Color = col(CORE, HOT, LAVA, EMBER), Brightness = 3, LightEmission = 0.3 } },
			{ kind = "Emit", frame = "ground", offset = V(0, 2, 0), over = 0.4, texture = "TX_Fire_4x4", count = 44, props = { Lifetime = range(0.6, 1), Speed = range(40, 90), Drag = 2.6, EmissionDirection = FRONT, SpreadAngle = Vector2.new(180, 26), Rotation = range(-180, 180), Size = num(5, 14, 12), Transparency = num(0, 0.05, 0.4, 1), Color = col(CORE, HOT, LAVA, EMBER), Brightness = 3, LightEmission = 0.3 } },
			{ kind = "Cuts", even = true, count = 9, length = 110, width = 2.4, every = 0.015, dur = 2, color = { CORE, HOT, hex("#ff2a08"), hex("#d01002"), EMBER } },
			{ kind = "Cracks", at = 0.03, branches = 12, nodes = 7, length = 34, width = 1.5, dur = 3.2, color = { CORE, HOT, LAVA, EMBER, SOOT }, trans = { 0, 0, 0, 0.1, 1 } },
			{ kind = "Emit", over = 0.9, texture = "TX_Ember", count = 110, props = { Lifetime = range(1, 2.4), Speed = range(30, 90), Drag = 2, EmissionDirection = TOP, SpreadAngle = Vector2.new(75, 75), Acceleration = V(0, -5, 0), Size = num(1, 0.7, 0), Color = col(CORE, HOT, LAVA), Brightness = 7, LightEmission = 0.5 } },
			{ kind = "Decal", texture = "TX_Decal_Scorch", scale = { 26, 44 }, color = SOOT, dur = 5 },
			{ kind = "Debris", frame = "ground", count = 26, speed = 48, up = 70, size = 1.7, dur = 2.8, material = Enum.Material.Neon, color = { CORE, LAVA } },
			Kit.lamp("ground", HOT, { 30, 12, 0 }, { 60, 60 }, 2.2),
			{ kind = "Sound", sound = "SFX_Magma_Burst", pitch = 0.6, volume = 1 },
			{ kind = "Sound", sound = "SFX_Hit_Heavy", pitch = 0.4, volume = 1 },
		}, Beats.shock(CORE, hex("#5d443a")), Beats.rubble(1.5), Beats.strokes(CORE, LAVA, 8, 0.5)) },
		{ at = SUN + 0.3, pos = V(0, 0, -3), camera = { shake = 0.6, roughness = 6 }, layers = {
			{ kind = "Emit", frame = "ground", offset = V(0, 10, 0), over = 0.8, texture = "TX_Smoke_4x4", count = 26, props = { Lifetime = range(1.6, 2.8), Speed = range(14, 36), Drag = 1.3, EmissionDirection = TOP, SpreadAngle = Vector2.new(50, 50), Rotation = range(-180, 180), RotSpeed = range(-20, 20), Size = num(10, 22, 28), Transparency = num(0.2, 0.35, 0.7, 1), Color = col(hex("#6b3018"), hex("#2a201e")), LightInfluence = 0.5, ZOffset = -3 } },
			{ kind = "Emit", at = 0.4, over = 2, frame = "ground", texture = "TX_Ember", count = 40, props = { Lifetime = range(1, 2), Speed = range(2, 9), EmissionDirection = TOP, SpreadAngle = Vector2.new(85, 85), Acceleration = V(0, 5, 0), Size = num(0.5, 0.35, 0), Color = col(HOT, LAVA, EMBER), Brightness = 6 } },
		} },
	},
}
