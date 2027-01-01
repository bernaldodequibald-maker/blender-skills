--!strict
-- ACERO (por defecto). Gramática: tajo blanco puro, aire desplazado y losas rotas.
-- Es el lenguaje base del video de referencia; las demás skins se alejan de aquí.

local Beats = require(script.Parent.Parent.Beats)
local C = require(script.Parent.Parent.Curves)
local num, col, hex, range = C.num, C.col, C.hex, C.range

local WHITE = hex("#ffffff")
local AIR = hex("#c9d3dc")
local Espada = require(script.Parent.Parent.EspadaAcero)
local Hacha = require(script.Parent.Parent.HachaAcero)
local Daga = require(script.Parent.Parent.DagaAcero)
local Lanza = require(script.Parent.Parent.LanzaAcero)
local Guantes = require(script.Parent.Parent.GuantesAcero)
local Guadana = require(script.Parent.Parent.GuadanaAcero)
local Bate = require(script.Parent.Parent.BateAcero)

return {
	id = "Acero",
	displayName = "Acero",
	weapons = { Espada = Espada, Hacha = Hacha, Daga = Daga, Lanza = Lanza, Guantes = Guantes, ["Guadaña"] = Guadana, Bate = Bate },
	phases = {
		anticipation = {
			{ kind = "Sound", sound = "SFX_Swing", at = 0.03, pitch = 1, volume = 0.5 },
		},
		slash = Beats.join({
			{ kind = "Mesh", shape = "Clean", dur = 0.34, spin = 85, scale = { 0.95, 1.2 }, color = AIR, trans = { 0.7, 1 } },
			{ kind = "Mesh", shape = "Brush", dur = 0.18, spin = 60, scale = { 0.92, 1.05 }, color = WHITE, trans = { 0, 0.1, 1 } },
			{ kind = "Trail", tier = 2, life = 0.13, brightness = 3, color = C.col(WHITE, AIR), trans = num(0.35, 1) },
		}, Beats.release(WHITE, hex("#17171a"))),
		impact = Beats.join({
			{ kind = "Flurry", only = "light", at = 0.02, count = 2, every = 0.05, radius = { 3, 4.5 }, needles = 0.7, spread = 0.6, color = WHITE, dur = 0.12 },
			{ kind = "Flurry", only = "finisher", at = 0.18, count = 2, every = 0.26, radius = { 5, 7 }, needles = 1, spread = 1.5, color = hex("#ff2b2b"), dur = 0.2 },
			-- Un corte cada ~65 ms, como el remate de 1:34 del video.
			{ kind = "Flurry", only = "finisher", at = 0.04, count = 15, every = 0.05, radius = { 4, 11 }, needles = 0.5, spread = 4.5, color = WHITE, ghost = AIR, dur = 0.14 },
			{ kind = "Emit", texture = "TX_Impact_Spiky", props = { Lifetime = range(0.1), Speed = range(0), Rotation = range(-180, 180), Size = num(3, 8, 9), Transparency = num(0, 0, 1), Brightness = 4, LightEmission = 0.4, ZOffset = 2 } },
			{ kind = "Beam", mode = "radial", at = 0.02, count = 5, length = 7, width = 0.5, dur = 0.14, color = WHITE },
			{ kind = "Emit", at = 0.03, texture = "TX_Dust_4x4", count = 5, props = { Lifetime = range(0.4, 0.7), Speed = range(6, 14), Drag = 6, SpreadAngle = Vector2.new(180, 180), Rotation = range(-180, 180), Size = num(2, 5), Transparency = num(0.4, 0.6, 1), Color = col(hex("#d8d8d8"), hex("#8d8d8d")), LightInfluence = 1 } },
			{ kind = "Sound", sound = "SFX_Hit", only = "light", volume = 0.7 },
			{ kind = "Sound", sound = "SFX_Hit_Heavy", only = "finisher", pitch = 0.8, volume = 0.9 },
		}, Beats.wind(WHITE, 7, "finisher"), Beats.strokes(WHITE, AIR, 13, 0.62), Beats.burst(WHITE, WHITE, 13, "finisher")),
		ground = Beats.join({
			{ kind = "Cuts", at = 0.1, count = 5, length = 24, width = 0.55, every = 0.09, dur = 0.7, color = { WHITE, AIR, hex("#5c5c60") } },
			{ kind = "Mesh", shape = "Ring", frame = "ground", dur = 0.35, scale = { 2, 11 }, color = WHITE, trans = { 0.3, 1 } },
			{ kind = "Decal", texture = "TX_Decal_Cut", scale = { 8, 11 }, color = hex("#1a1a1a"), dur = 3.5 },
		}, Beats.rubble(1), Beats.smoke(hex("#a9a6a9"), hex("#434146"))),
		linger = {
			{ kind = "Emit", tier = 2, onWhiff = true, frame = "swing", offset = Vector3.new(0, 0, -5), texture = "TX_Wisp", count = 3, props = { Lifetime = range(0.3, 0.5), Speed = range(2, 5), SpreadAngle = Vector2.new(60, 60), Rotation = range(-180, 180), Size = num(2, 4), Transparency = num(0.75, 1), Color = col(AIR, AIR) } },
		},
		climax = Beats.join({
			-- Silencio, y un solo tajo gigante que parte el humo en dos.
			{ kind = "Mesh", shape = "Core", frame = "impact", rot = Vector3.new(12, 0, 16), dur = 0.3, spin = 150, hold = 0.2, scale = { 1.4, 1.75 }, color = WHITE, trans = { 0, 0.2, 1 } },
			{ kind = "Mesh", shape = "Laminar", frame = "impact", at = 0.03, rot = Vector3.new(12, 0, 16), dur = 0.5, spin = 170, scale = { 1.35, 1.9 }, color = AIR, trans = { 0.45, 0.75, 1 } },
			{ kind = "Mesh", shape = "Needle", frame = "impact", rot = Vector3.new(0, 0, 16), dur = 0.34, scale = { 16, 44 }, color = WHITE, trans = { 0, 0, 1 } },
			{ kind = "Mesh", shape = "Needle", frame = "impact", at = 0.05, rot = Vector3.new(0, 0, -38), dur = 0.24, scale = { 8, 17 }, color = hex("#ff2b2b"), trans = { 0, 0, 1 } },
			{ kind = "Cuts", count = 2, length = 78, width = 0.55, every = 0.02, dur = 1.1, color = { WHITE, WHITE, AIR, hex("#5c5c60") } },
			{ kind = "Debris", floor = true, count = 16, speed = 46, up = 26, size = 0.9, dur = 2.4 },
			{ kind = "Sound", sound = "SFX_Hit_Heavy", pitch = 0.6, volume = 1 },
		}, Beats.burst(WHITE, WHITE, 20), Beats.shock(WHITE, hex("#a9a6a9"))),
	},
	climaxAt = 0.86,
	camera = {
		light = { shake = 0.32, roughness = 16, hitstopScale = 1, fov = -3, frames = {} },
		finisher = {
			shake = 0.75, roughness = 11, hitstopScale = 1, fov = -7,
			frames = {
				{ dur = 0.034, contrast = 2.2, saturation = -1, fill = hex("#000000"), outline = WHITE },
				{ dur = 0.034, brightness = 0.7, saturation = -1, fill = WHITE, outline = hex("#000000") },
			},
		},
		climax = {
			shake = 1, roughness = 13, hitstopScale = 0.9, fov = -10,
			frames = {
				{ dur = 0.05, contrast = -2, saturation = -1, fill = WHITE, outline = hex("#000000") },
				{ dur = 0.034, brightness = 0.8, saturation = -1, fill = hex("#000000"), outline = WHITE },
			},
		},
	},
}
