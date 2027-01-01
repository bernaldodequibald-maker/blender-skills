--!strict
-- OCASO (Magma). Referencia: video 4, 4:00-4:14. Enciende el arma, tres giros de fuego
-- con la víctima en el aire, se recoge y suelta un sol que deja el piso al rojo.

local Beats = require(script.Parent.Parent.Beats)
local C = require(script.Parent.Parent.Curves)
local Impact = require(script.Parent.Parent.Impact)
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

local F, B = Kit.F, Kit.B
local FOE = V(0, 0, -6)
local me, foe = Kit.actor(), Kit.actor(true)
Kit.act(me, 0, V(0, 0, 0), Kit.IDLE)
-- Arrastra el arma desde el suelo y la alza; el fuego sube por ella.
Kit.act(me, 0.3, V(0, 0, 0), Kit.mix(B.RISE.load, F.STANCE, 0.12), "Out")
Kit.act(me, 0.5, V(0, 0, 0), B.RISE.load, "Linear")
Kit.act(me, 0.64, V(0, 0, 0), Kit.mix(B.RISE.hit, F.RAISE, 0.7), "In")
Kit.act(me, 0.74, V(0, 0, 0), Kit.mix(B.RISE.hit, F.RAISE, 1.12), "Out")
Kit.act(me, 1.32, V(0, 0, 0), F.RAISE, "Linear")
-- Tres molinetes que suben. Entre uno y otro se frena y el arma vuelve a cargarse.
Kit.act(me, 1.54, V(0, 0, 0.5), B.CLEAVE.load, "Out")
Kit.act(me, 1.64, V(0, 0, 0.4), B.CLEAVE.load, "Linear", { turn = -14 })
Kit.act(me, 1.77, V(0, 0, -1.2), B.CLEAVE.hit, "In", { turn = 24 })
Kit.act(me, 1.93, V(0, 0, -1.2), B.CLEAVE.follow, "Linear", { turn = 170 })
Kit.act(me, 2.16, V(0, 0.6, -1.2), B.CLEAVE.load, "Linear", { turn = 170 })
Kit.act(me, 2.32, V(0, 2, -1.5), B.CLEAVE.hit, "In", { turn = 30 })
Kit.act(me, 2.48, V(0, 2.6, -1.5), B.CLEAVE.follow, "Linear", { turn = 170 })
Kit.act(me, 2.71, V(0, 3.2, -1.5), B.RISE.load, "Linear", { turn = 150 })
Kit.act(me, 2.87, V(0, 3.6, -1.6), B.RISE.hit, "In", { turn = 20 })
Kit.act(me, 2.96, V(0, 3.4, -1.6), B.RISE.follow, "Out")
Kit.act(me, 3.14, V(0, 0, -1.5), F.LANDING, "In")
-- Se recoge hasta el suelo con el arma detrás y sale de abajo arriba.
Kit.act(me, 3.5, V(0, 0, -0.9), Kit.mix(B.RISE.load, B.RISE.hit, 0.1), "InOut")
Kit.act(me, SUN - 0.07, V(0, 0, -0.4), Kit.mix(B.RISE.hit, B.RISE.load, 1.08), "Linear", { turn = -16 })
Kit.act(me, SUN + 0.045, V(0, 0.2, -2.8), B.RISE.hit, "In", { turn = 16 })
Kit.act(me, SUN + 0.13, V(0, 1.6, -2.6), B.RISE.follow, "Out")
Kit.act(me, SUN + 0.48, V(0, 4, -1.6), F.HOVER, "Out", { turn = 360 })
-- Cae derrapando y clava la hoja para frenarse.
Kit.act(me, SUN + 0.9, V(0, 0, 0.4), F.LANDING, "In")
Kit.act(me, SUN + 1.25, V(0, 0, 0.9), F.SKID, "Out")
Kit.act(me, SUN + 1.9, V(0, 0, 0.9), Kit.mix(F.SKID, F.SPENT, 0.6), "InOut")
Kit.act(me, 6.8, V(0, 0, 0.9), Kit.mix(F.SKID, F.SPENT, 0.75), "Linear")
Kit.act(me, 7.25, V(0, 0, 0.4), F.VICTORY, "InOut")
Kit.rest(me, 7.8)

Kit.act(foe, 0, FOE, Kit.IDLE)
Kit.act(foe, 0.7, FOE, F.STANCE)
Kit.act(foe, 1.5, FOE, F.GUARD, "Out")
Kit.reel(foe, 1.76, F.REEL, FOE + V(0, 1.6, -0.4))
Kit.act(foe, 2.29, FOE + V(0, 4.6, -0.6), F.LIMP, "Out", { spin = V(20, 60, 0) })
Kit.reel(foe, 2.31, F.REEL, FOE + V(-0.6, 5, -0.8), { spin = V(30, 110, 20), moving = true })
Kit.act(foe, 2.84, FOE + V(0, 6.6, -0.4), F.THROWN, "Out", { spin = V(70, 240, 0) })
Kit.reel(foe, 2.86, F.SNAP, FOE + V(0, 7.2, -0.2), { spin = V(60, 270, 0), moving = true })
Kit.act(foe, SUN, FOE + V(0, 5.4, 0), F.LIMP, "InOut", { spin = V(30, 340, 0) })
Kit.reel(foe, SUN + 0.05, F.SNAP, FOE + V(0, 6.4, -1), { spin = V(50, 360, 0), moving = true })
Kit.act(foe, SUN + 0.7, FOE + V(0, 11, -9), F.THROWN, "Out", { spin = V(160, 470, 0) })
Kit.act(foe, SUN + 1.4, FOE + V(0, 11, -15), F.LIMP, "InOut", { spin = V(250, 640, 0) })
Kit.act(foe, SUN + 2.1, FOE + V(0, 0, -14), F.FLAT, "In", { spin = V(360, 720, 0) })
Kit.act(foe, 7.25, FOE + V(0, 0, -8), F.FLAT, "Linear")
Kit.act(foe, 7.62, FOE + V(0, 0, -2), F.KNEEL, "InOut")
Kit.rest(foe, 7.98)

return Impact.finish({
	id = "Magma",
	displayName = "Ocaso",
	dur = 8,
	hits = { { at = 1.75, damage = 6 }, { at = 2.3, damage = 6 }, { at = 2.85, damage = 6 }, { at = SUN + 0.05, damage = 30 } },
	attacker = me.keys,

	victim = foe.keys,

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
}, {
	palette = { light = CORE, color = HOT, dark = EMBER, dust = SOOT },
	charge = { { 3.3, SUN - 0.05 } },
	kicks = { 1.68, SUN - 0.02 },
})
