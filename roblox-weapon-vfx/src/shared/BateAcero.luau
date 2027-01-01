--!strict
-- El BATE con la skin Acero: golpe de madera. Un barrido ancho color cian, anillo redondo en el contacto y
-- astillas. El remate es un home run: la víctima se va y, al perderse, brilla una estrella.
--   contacto   una chispa pequeña
--   +0,04 s    (ya pasado el hitstop) el anillo, astillas de madera y polvo
-- Tope de tamaño: 6 studs en los golpes 1 y 2, 8 en el 3 y 15 en el remate.

local Beats = require(script.Parent.Beats)
local C = require(script.Parent.Curves)
local num, col, hex, range = C.num, C.col, C.hex, C.range

local CORE, CYAN, DEEP = hex("#eaffff"), hex("#27d3f5"), hex("#0b6f9c")
local DARK, WOOD, OAK, DUST = hex("#06161f"), hex("#e0a866"), hex("#8a5a34"), hex("#a39d94")
local AFTER = 0.04 -- lo que lleve esto sale al soltarse el hitstop
local V = Vector3.new

local function spark(steps: { number }, size: number): any
	return { kind = "Emit", steps = steps, texture = "TX_Impact_Spiky", props = { Lifetime = range(0.08), Speed = range(0), Rotation = range(-180, 180), Size = num(size * 0.6, size), Transparency = num(0, 0.15), Color = col(CORE, CYAN), Brightness = 2, LightEmission = 0.3, ZOffset = 1 } }
end

-- Anillo redondo de cara a donde sale despedido. go: adelanto.
local function ring(steps: { number }, at: number, size: number, go: number, tilt: number?): { any }
	local rot = V(90 + (tilt or 0), 0, 0)
	return {
		{ kind = "Mesh", steps = steps, at = at, shape = "Ring", frame = "impact", rot = rot, offset = V(0, 0, -go - 0.15), dur = 0.25, scale = { size * 0.2, size * 0.45 }, color = DARK, material = Enum.Material.SmoothPlastic, trans = { 0.25, 0.5, 1 } },
		{ kind = "Mesh", steps = steps, at = at, shape = "Ring", frame = "impact", rot = rot, offset = V(0, 0, -go), dur = 0.18, scale = { size * 0.14, size * 0.5 }, color = { CORE, CYAN, DEEP }, trans = { 0, 0.15, 1 } },
	}
end

local function splinters(steps: { number }, count: number, speed: number, direction: Enum.NormalId): any
	return { kind = "Emit", steps = steps, at = AFTER, texture = "TX_Shard", count = count, props = { Lifetime = range(0.3, 0.55), Speed = range(speed * 0.4, speed), Drag = 2.5, EmissionDirection = direction, SpreadAngle = Vector2.new(45, 45), Acceleration = V(0, -80, 0), Rotation = range(-180, 180), RotSpeed = range(-400, 400), Size = num(0.5, 0.3), Transparency = num(0, 0, 1), Color = col(WOOD, OAK) } }
end

local BACK, UP, LAST, FLAT, LIGHT = { 2 }, { 3 }, { 4 }, { 1, 2 }, { 1, 2, 3 }

return {
	glow = CYAN,
	phases = {
		anticipation = {
			{ kind = "Sound", steps = LIGHT, sound = "SFX_Bate_Aire", at = 0.1, pitch = 1.3, pitchPerStep = -0.06, jitter = 0.04, volume = 0.5 },
			{ kind = "Sound", steps = LAST, sound = "SFX_Bate_Aire", at = 0.13, pitch = 0.8, jitter = 0.03, volume = 0.85 },
			{ kind = "Emit", steps = LAST, at = 0.07, frame = "root", offset = V(1.5, 4.2, 1), texture = "TX_Flare4", props = { Lifetime = range(0.12), Speed = range(0), Rotation = range(0, 20), Size = num(0.4, 3, 0.2), Color = col(CORE, CYAN), LightEmission = 1, Brightness = 3, ZOffset = 2 } },
			-- El pie que gira en la tierra.
			{ kind = "Emit", steps = LAST, at = 0.14, frame = "root", offset = V(0.9, -2.7, 1.1), texture = "TX_Dust_4x4", count = 7, props = { Lifetime = range(0.25, 0.45), Speed = range(8, 18), Drag = 6, EmissionDirection = Enum.NormalId.Back, SpreadAngle = Vector2.new(50, 12), Rotation = range(-180, 180), Size = num(0.8, 2.6), Transparency = num(0.45, 0.65, 1), Color = col(DUST, DUST), LightInfluence = 1 } },
		},
		slash = {
			{ kind = "Mesh", shape = "Clean", dur = 0.24, spin = 62, scale = { 0.82, 0.98 }, color = DARK, material = Enum.Material.SmoothPlastic, trans = { 0.4, 0.6, 1 }, offset = V(0, -0.14, 0) },
			{ kind = "Mesh", shape = "Brush", dur = 0.17, spin = 58, scale = { 0.84, 0.96 }, color = { CORE, CYAN, DEEP }, trans = { 0.05, 0.2, 1 } },
			{ kind = "Trail", life = 0.12, brightness = 2, emission = 0.25, color = col(CORE, CYAN, DEEP), trans = num(0.3, 1) },
		},
		impact = Beats.join({
			spark(FLAT, 2.4), spark(UP, 2.8), spark(LAST, 3.4),
			{ kind = "Beam", steps = LIGHT, at = AFTER, mode = "radial", count = 4, length = 3, inner = 0.8, width = 0.3, dur = 0.12, color = CYAN },
			{ kind = "Beam", steps = LAST, at = AFTER, mode = "radial", count = 9, length = 8, inner = 1.6, width = 0.5, dur = 0.17, color = CYAN },
			{ kind = "Light", at = AFTER, color = CYAN, brightness = { 2.6, 0 }, range = { 8, 12 }, dur = 0.16 },
			splinters({ 1 }, 6, 30, Enum.NormalId.Left), splinters(BACK, 6, 30, Enum.NormalId.Right), splinters(UP, 8, 36, Enum.NormalId.Top), splinters(LAST, 16, 56, Enum.NormalId.Front),
			{ kind = "Sound", steps = LIGHT, sound = "SFX_Bate_Crac", pitch = 1.6, pitchPerStep = -0.08, jitter = 0.04, volume = 0.8 },
			{ kind = "Sound", steps = LAST, sound = "SFX_Bate_Crac", pitch = 1.05, jitter = 0.02, volume = 1 },
			{ kind = "Sound", steps = LAST, sound = "SFX_Hit_Heavy", pitch = 0.7, volume = 0.7 },
		},
			ring(FLAT, AFTER, 5, 0.3), ring(UP, AFTER, 6.4, 0.2, -50), ring(LAST, AFTER, 9, 0.4, -22), ring(LAST, AFTER + 0.04, 14, 2.2, -22)),
		ground = {
			{ kind = "Mesh", at = AFTER, shape = "Ring", frame = "ground", dur = 0.28, scale = { 2, 6.5 }, color = { CYAN, DEEP }, trans = { 0.3, 1 } },
			-- El aire del batazo barre el polvo hacia delante.
			{ kind = "Emit", at = AFTER, frame = "ground", offset = V(0, 0.4, -1), texture = "TX_Dust_4x4", count = 16, props = { Lifetime = range(0.35, 0.7), Speed = range(18, 44), Drag = 5, EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(30, 10), Rotation = range(-180, 180), Size = num(1, 3.2, 4), Transparency = num(0.4, 0.65, 1), Color = col(DUST, hex("#5b564f")), LightInfluence = 1 } },
			{ kind = "Debris", at = AFTER, floor = true, count = 8, speed = 24, up = 18, size = 0.45, dur = 1.3 },
		},
		linger = {
			{ kind = "Emit", tier = 2, onWhiff = true, frame = "swing", offset = V(0, 0, -4.5), texture = "TX_Wisp", count = 1, props = { Lifetime = range(0.18, 0.3), Speed = range(2, 4), SpreadAngle = Vector2.new(50, 50), Rotation = range(-180, 180), Size = num(1.4, 2.6), Transparency = num(0.8, 1), Color = col(CYAN, DEEP) } },
		},
		climax = {
			-- Allá va: una estrella donde se pierde.
			{ kind = "Emit", texture = "TX_Flare4", props = { Lifetime = range(0.42), Speed = range(0), Rotation = range(-10, 10), RotSpeed = range(120), Size = num(0.2, 6.5, 1.2, 0), Color = col(CORE, CYAN), LightEmission = 1, Brightness = 4, ZOffset = 2 } },
			{ kind = "Mesh", at = 0.06, shape = "ThinRing", frame = "impact", rot = V(90, 0, 0), dur = 0.24, scale = { 0.6, 3.2 }, color = { CORE, CYAN }, trans = { 0.1, 0.4, 1 } },
			{ kind = "Sound", sound = "SFX_Bate_Estrella", pitch = 2.2, jitter = 0.02, volume = 0.55 },
		},
	},
	climaxAt = 0.42,
	camera = {
		light = { shake = 0.42, decay = 0.14, roughness = 18, hitstopScale = 1, fov = 0, frames = {} },
		finisher = {
			shake = 0.82, decay = 0.28, roughness = 14, hitstopScale = 1, fov = -7,
			frames = {
				{ dur = 0.034, contrast = 1.6, saturation = -1, fill = hex("#000000"), outline = CYAN },
			},
		},
		climax = { shake = 0.12, decay = 0.1, roughness = 20, hitstopScale = 0, fov = 0, frames = {} },
	},
}
