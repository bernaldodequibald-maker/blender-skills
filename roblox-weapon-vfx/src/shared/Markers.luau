--!strict
-- Lo que dispara cada marcador de un golpe. Los de tiempo los coloca Clip en la escena; los de pies los
-- avisa Poser cuando la suela toca o deja el suelo de verdad.
--   WindupStart  polvo bajo el pie de apoyo y ropa        Hold      destello en el arma y FOV -2
--   Smear        silbido                                  Impact    chispa, sacudida y hitstop (en la escena)
--   ImpactEnd    escombros, polvo y aro, tras el hitstop  FootDown  polvo y pisada; grieta en el remate
--   TelegraphOn  aviso rojo en el suelo (client/Telegraph)  TelegraphOff  lo quita
-- HitboxOn, HitboxOff, CancelOpen y End no pintan nada: son para el juego.

local C = require(script.Parent.Curves)
local num, col, range = C.num, C.col, C.range
local V = Vector3.new
local FRONT = Enum.NormalId.Front

local Markers = {}

Markers.Order = { "WindupStart", "TelegraphOn", "Hold", "Smear", "HitboxOn", "TelegraphOff", "Impact", "ImpactEnd", "HitboxOff", "CancelOpen", "End" }

local function puff(frame: string, tone: Color3, count: number, size: number, speed: number): any
	return { kind = "Emit", frame = frame, offset = if frame == "ground" then V(0, 0.4, 0) else V(0, -2.6, 0.6), texture = "TX_Dust_4x4", count = count, props = { Lifetime = range(0.3, 0.6), Speed = range(speed * 0.4, speed), Drag = 5, EmissionDirection = FRONT, SpreadAngle = Vector2.new(180, 8), Rotation = range(-180, 180), Size = num(size * 0.4, size, size * 1.3), Transparency = num(0.2, 0.45, 1), Color = col(tone, tone), LightInfluence = 0.6 } }
end

local function sound(name: string, pitch: number, volume: number): any
	return { kind = "Sound", sound = name, pitch = pitch, volume = volume }
end

-- size: 1 ligero, 2 medio, 3 remate. Devuelve capas y cámara, o nada.
function Markers.build(name: string, size: number, p: any): ({ any }?, any)
	if name == "WindupStart" then
		return { puff("attacker", p.dust, 2 + size * 2, 1.4 + size * 0.5, 9), sound("SFX_Swing", 0.55, 0.25) }, nil
	elseif name == "Hold" and size > 1 then
		return {
			{ kind = "Emit", frame = "blade", follow = true, texture = "TX_Glow", props = { Lifetime = range(0.1), Speed = range(0), Size = num(0.4, 1.2 + size * 0.8, 0), Transparency = num(0, 0.1, 1), Color = col(p.light, p.color), LightEmission = 1, Brightness = 3 } },
			{ kind = "Emit", frame = "blade", follow = true, texture = "TX_Shard", count = 4, props = { Lifetime = range(0.1, 0.14), Speed = range(0.5), SpreadAngle = Vector2.new(180, 180), Rotation = range(-180, 180), Size = num(0.3, 1.1 + size * 0.7, 0), Squash = num(3), Color = col(p.light, p.light), LightEmission = 0.9, Brightness = 3 } },
		}, { fov = -2 }
	elseif name == "Smear" then
		return { sound("SFX_Swing", 1.35 - size * 0.2, 0.35 + size * 0.15) }, nil
	elseif name == "ImpactEnd" then
		local layers: { any } = { puff("ground", p.dust, 4 + size * 4, 2 + size * 1.5, 16 + size * 14) }
		if size > 1 then
			table.insert(layers, { kind = "Emit", frame = "ground", offset = V(0, 0.4, 0), texture = "TX_ShockRing", props = { Lifetime = range(0.3 + size * 0.06), Speed = range(0.01), EmissionDirection = Enum.NormalId.Top, Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Rotation = range(-180, 180), Size = num(2, size * 10, size * 13), Transparency = num(0.1, 0.4, 1), Color = col(p.light, p.color), LightEmission = 0.4 } })
		end
		return layers, nil
	elseif name:sub(1, 8) == "FootDown" then
		local layers: { any } = { puff("ground", p.dust, 3, 1.1, 7), sound("SFX_Hit", 1.9, 0.12) }
		if size >= 3 then
			table.insert(layers, { kind = "Cracks", branches = 4, nodes = 3, length = 4, width = 0.16, color = { p.light, p.color, p.dark }, dur = 0.8 })
		end
		return layers, nil
	end
	return nil, nil
end

return Markers
