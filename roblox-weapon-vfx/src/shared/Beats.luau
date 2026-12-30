--!strict
-- Golpes de efecto comunes a los remates, medidos sobre el video de referencia. Cada
-- skin elige cuáles usa y con qué color: son masa y ritmo, no identidad.

local C = require(script.Parent.Curves)
local num, col, range = C.num, C.col, C.range

local Beats = {}

local FRONT, TOP = Enum.NormalId.Front, Enum.NormalId.Top
local FLAT = Enum.ParticleOrientation.VelocityPerpendicular

-- Soltada: anillo claro roto en el piso + anillo de humo oscuro que barre la pantalla.
function Beats.release(light: Color3, dark: Color3): { any }
	return {
		{ kind = "Mesh", missing = "TX_ShockRing", only = "finisher", shape = "Ring", frame = "root", offset = Vector3.new(0, -2.8, 0), dur = 0.22, scale = { 4, 12 }, flat = 0.4, color = light, trans = { 0.1, 0.4, 1 } },
		{ kind = "Emit", only = "finisher", frame = "root", offset = Vector3.new(0, -2.7, 0), texture = "TX_ShockRing", count = 3, props = { Lifetime = range(0.16, 0.24), Speed = range(0.01), EmissionDirection = TOP, Orientation = FLAT, Rotation = range(-180, 180), Size = num(6, 17, 26), Transparency = num(0, 0.15, 1), Color = col(light, light), LightEmission = 0.4 } },
		{ kind = "Emit", only = "finisher", frame = "root", texture = "TX_ShockRing", props = { Lifetime = range(0.2), Speed = range(0), Rotation = range(-180, 180), Size = num(8, 22, 34), Transparency = num(0.05, 0.4, 1), Color = col(dark, dark) } },
		{ kind = "Emit", only = "finisher", tier = 2, frame = "root", offset = Vector3.new(0, -2.6, 0), texture = "TX_ShockRing", props = { Lifetime = range(0.3), Speed = range(0.01), EmissionDirection = TOP, Orientation = FLAT, Rotation = range(-180, 180), Size = num(8, 40, 56), Transparency = num(0.2, 0.5, 1), Color = col(light, light) } },
	}
end

-- Cáscaras de aire translúcidas, grandes, alrededor del golpe.
function Beats.wind(color: Color3, count: number, only: string?): { any }
	return {
		{ kind = "Emit", only = only, at = 0.04, over = 0.3, texture = "TX_WindArc", count = count, props = { Lifetime = range(0.2, 0.38), Speed = range(0, 3), SpreadAngle = Vector2.new(180, 180), Rotation = range(-180, 180), RotSpeed = range(160, 320), Size = num(9, 18, 22), Transparency = num(0.45, 0.65, 1), Color = col(color, color) } },
	}
end

-- La masa: humo ancho a ras de suelo y una columna que sube y tarda en irse.
function Beats.smoke(a: Color3, b: Color3): { any }
	return {
		{ kind = "Emit", frame = "ground", offset = Vector3.new(0, 1.5, 0), ring = 4, texture = "TX_Smoke_4x4", count = 30, props = { Lifetime = range(1.1, 2), Speed = range(22, 62), Drag = 3.4, EmissionDirection = FRONT, SpreadAngle = Vector2.new(20, 14), Rotation = range(-180, 180), RotSpeed = range(-25, 25), Size = num(7, 17, 24), Transparency = num(0.2, 0.4, 0.7, 1), Color = col(a, b), LightInfluence = 0.8, ZOffset = -1 } },
		{ kind = "Emit", frame = "ground", at = 0.08, over = 0.35, texture = "TX_Smoke_4x4", count = 12, props = { Lifetime = range(1.6, 2.8), Speed = range(8, 18), Drag = 1.8, EmissionDirection = TOP, SpreadAngle = Vector2.new(38, 38), Rotation = range(-180, 180), RotSpeed = range(-20, 20), Size = num(4, 10, 14), Transparency = num(0.12, 0.35, 0.65, 1), Color = col(b, a, b), LightInfluence = 0.8, ZOffset = -2 } },
		-- Segundo barrido, oscuro y a ras de piso, a mitad de la ráfaga.
		{ kind = "Emit", tier = 2, frame = "ground", at = 0.35, offset = Vector3.new(0, 0.3, 0), texture = "TX_ShockRing", props = { Lifetime = range(0.4), Speed = range(0.01), EmissionDirection = TOP, Orientation = FLAT, Rotation = range(-180, 180), Size = num(6, 24, 34), Transparency = num(0.15, 0.5, 1), Color = col(b, b) } },
	}
end

-- Losas enormes, cráter doble y cascotes que se quedan en el piso.
function Beats.rubble(scale: number): { any }
	return {
		{ kind = "Debris", floor = true, slab = true, ring = 5, count = 6, speed = 24, up = 34, size = 4.6 * scale, gravity = 55, dur = 1.2 },
		{ kind = "Crater", at = 0.02, count = 13, outer = 10, radius = 5.2 * scale, size = 1.9 * scale, tilt = 34, hold = 3 },
		{ kind = "Debris", floor = true, at = 0.03, count = 38, speed = 24, up = 30, size = 0.75, dur = 3.4 },
	}
end

-- Une varias listas de layers en una fase.
function Beats.join(...: { any }): { any }
	local all = {}
	for _, list in { ... } do
		for _, layer in list do
			table.insert(all, layer)
		end
	end
	return all
end

return Beats
