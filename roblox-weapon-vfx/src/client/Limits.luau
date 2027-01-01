--!strict
-- Lo que dobla cada articulación. Cada giro se separa en dos: hacia dónde apunta el miembro (giro) y
-- cuánto rueda sobre sí mismo (torsión); cada parte tiene su tope. Se aplica UNA vez, al final.
-- En R6, sin codo ni rodilla, el brazo y la pierna enteros usan hombro y cadera.

local DEG = math.pi / 180

type Limit = { swing: number, back: number?, twist: number }
local Limits = {}

Limits.Ball = {
	RA = { swing = 170, twist = 90 }, LA = { swing = 170, twist = 90 },
	RW = { swing = 75, twist = 80 }, LW = { swing = 75, twist = 80 },
	WS = { swing = 35, twist = 45 }, HD = { swing = 60, twist = 70 },
	RL = { swing = 120, back = 40, twist = 45 }, LL = { swing = 120, back = 40, twist = 45 },
	RF = { swing = 45, twist = 20 }, LF = { swing = 45, twist = 20 },
} :: { [string]: Limit }
-- Bisagras: solo giran sobre X. { mínimo, máximo }
Limits.Hinge = { RE = { 0, 150 }, LE = { 0, 150 }, RK = { -150, 0 }, LK = { -150, 0 } } :: { [string]: { number } }
Limits.WristSpeed = 700 -- grados por segundo

-- Eje y ángulo por el lado corto: siempre de 0 a 180 grados.
function Limits.axis(cf: CFrame): (Vector3, number)
	local axis, angle = cf:ToAxisAngle()
	if angle > math.pi then
		return -axis, 2 * math.pi - angle
	end
	return axis, angle
end

-- Giro como cuaternión (w, x, y, z).
local function quaternion(cf: CFrame): (number, number, number, number)
	local axis, angle = Limits.axis(cf)
	local s = math.sin(angle / 2)
	return math.cos(angle / 2), axis.X * s, axis.Y * s, axis.Z * s
end

local function along(move: CFrame): CFrame -- el estirón, a lo largo del propio miembro
	local stretch: Vector3 = move:VectorToObjectSpace(move.Position)
	return CFrame.new(stretch)
end

local function wrap(angle: number): number
	return (angle + 180) % 360 - 180
end

-- Giro (CFrame) y torsión (grados) sobre el eje largo del miembro: move = giro * torsión.
function Limits.split(move: CFrame): (CFrame, number)
	local w, _, y = quaternion(move)
	local twist = wrap(2 * math.atan2(y, w) / DEG)
	return (move - move.Position) * CFrame.Angles(0, -twist * DEG, 0), twist
end

-- `memory` recuerda la última torsión: al pasar de 180° no salta al otro tope.
function Limits.ball(channel: string, move: CFrame, memory: { [string]: number }?): CFrame
	local limit = Limits.Ball[channel]
	if not limit then
		return move
	end
	local swing, twist = Limits.split(move)
	local axis, angle = Limits.axis(swing)
	angle /= DEG
	local most = limit.swing
	if limit.back and axis.X < 0 then -- adelante un tope, atrás otro y de lado lo de en medio
		most += (limit.back :: number - most) * math.min(-axis.X, 1)
	end
	if memory then
		local last = memory[channel]
		if last then
			twist += math.round((last - twist) / 360) * 360
		end
		-- No se acumulan vueltas: a más de media de su tope vuelve a contar desde aquí.
		if math.abs(twist) > 270 then
			twist = wrap(twist)
		end
		memory[channel] = twist
	end
	-- Con el brazo casi en vertical la torsión no está definida (da igual girar que rodar): se suelta.
	local loose = math.clamp((math.min(angle, most) - 145) / 25, 0, 1)
	local free = limit.twist + (360 - limit.twist) * loose
	if angle <= most and math.abs(twist) <= free then
		return move
	end
	local turn = CFrame.fromAxisAngle(axis, math.min(angle, most) * DEG) * CFrame.Angles(0, math.clamp(twist, -free, free) * DEG, 0)
	return turn * along(move)
end

function Limits.hinge(channel: string, move: CFrame): CFrame
	local range = Limits.Hinge[channel]
	if not range then
		return move
	end
	local w, x = quaternion(move)
	local bend = math.clamp(wrap(2 * math.atan2(x, w) / DEG), range[1], range[2])
	return CFrame.Angles(bend * DEG, 0, 0) * along(move)
end

local LEGS = { RL = true, LL = true, RF = true, LF = true }

function Limits.apply(moves: { [string]: CFrame }, memory: { [string]: number }?, free: boolean?)
	for channel in Limits.Ball do
		if moves[channel] and not (free and LEGS[channel]) then
			moves[channel] = Limits.ball(channel, moves[channel], memory)
		end
	end
	for channel in Limits.Hinge do
		if moves[channel] then
			moves[channel] = Limits.hinge(channel, moves[channel])
		end
	end
end

return Limits
