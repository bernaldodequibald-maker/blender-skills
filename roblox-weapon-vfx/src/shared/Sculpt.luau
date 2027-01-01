--!strict
-- Las poses de las ultis, esculpidas una a una con el mismo lenguaje que los golpes normales
-- (client/Strikes): se dice dónde pisa cada pie, dónde está cada mano y cuánto giran la cadera
-- y el pecho; los ángulos de las articulaciones se calculan aquí.
--
-- Todo mira hacia -Z. Grados; + es izquierda y - es adelante.
--   hip, chest  giro de la cadera, y del pecho SOBRE la cadera
--   lean, bow   inclinación de la cadera, y del pecho sobre ella
--   tilt        caída hacia un lado; el pecho la compensa a medias
--   at          cadera en studs: x, altura, z
--   L, R, toe   suela de cada pie (x, altura, z) y giro de cada punta { L, R }
--   hr, hl      mano derecha e izquierda, desde el centro de los hombros y sin girar con el pecho
--   blade       hacia dónde apunta el arma. palm: muñeca derecha abierta, en grados
--   grip        arma a dos manos: la izquierda va a estos studs de la derecha por el mango (- hacia el pomo)
--   look        la cabeza: arriba (+) y lado. Sin decir nada, mira al frente

export type Shape = {
	hip: number, chest: number, lean: number, bow: number, tilt: number,
	at: Vector3, L: Vector3, R: Vector3, toe: { number }?,
	hr: Vector3, hl: Vector3, blade: Vector3?, grip: number?, palm: number?, look: Vector3?,
}
export type Pose = { [string]: Vector3 }

local V = Vector3.new
local DEG = math.pi / 180
local Sculpt = {}

local function angles(cf: CFrame): Vector3
	local x, y, z = cf:ToEulerAnglesXYZ()
	return V(x, y, z) / DEG
end

local function turn(x: number, y: number, z: number): CFrame
	return CFrame.Angles(x * DEG, y * DEG, z * DEG)
end

local function basis(down: Vector3, back: Vector3): CFrame
	local y = -down.Unit
	local z = back - y * back:Dot(y)
	z = if z.Magnitude > 1e-3 then z.Unit else Vector3.zAxis
	return CFrame.fromMatrix(Vector3.zero, y:Cross(z), y, z)
end

local function limit(move: CFrame, most: number): CFrame
	local angle = math.acos(math.clamp((move.RightVector.X + move.UpVector.Y - move.LookVector.Z - 1) / 2, -1, 1)) / DEG
	return if angle > most then CFrame.new():Lerp(move, most / angle) else move
end

-- Dos huesos hasta un punto: `d` desde el hombro o la cadera; `a` y `b`, los huesos en reposo.
local function reach(parent: CFrame, a: Vector3, b: Vector3, d: Vector3, back: Vector3, bend: number): (CFrame, CFrame)
	local la, lb, side = math.abs(a.Y), math.abs(b.Y), a.X
	local long = math.sqrt(math.max(d.Magnitude ^ 2 - side * side, 0))
	long = math.clamp(long, math.abs(la - lb) + 0.3, (la + lb) * 0.995)
	local k = math.pi - math.acos(math.clamp((la * la + lb * lb - long * long) / (2 * la * lb), -1, 1))
	local flex = CFrame.Angles(k * bend, 0, 0)
	return parent:Inverse() * basis(d, back) * basis(a + flex:VectorToWorldSpace(b), Vector3.zAxis):Inverse(), flex
end

-- ANATOMÍA --------------------------------------------------------------------------------
-- Las usa también Poser en cada cuadro: entre dos poses buenas el brazo pasaba por dentro del
-- cuerpo o doblaba el codo hacia donde no se puede.

-- Dónde puede estar una mano. `hand`: desde el centro de los hombros, en los ejes del pecho (Z+ es
-- la espalda). Delante cruza lo que quiera; a la altura del tronco y por detrás, siempre por su lado.
function Sculpt.within(hand: Vector3, out: number): Vector3
	local x, y, z = hand.X * out, hand.Y, hand.Z
	local behind = math.clamp((z + 1.05) / 0.65, 0, 1)
	local level = 1 - math.clamp((y - 0.5) / 0.7, 0, 1) -- por encima de la cabeza ya no estorba nada
	local least = -1.35 + behind * (if level > 0 then 1.75 + 0.85 * level else 1.75)
	x = math.max(x, least)
	local far = V(x - 1, y, z)
	-- Colgando, el brazo se va bastante atrás; a la altura del hombro casi nada: lo que sobra sale de lado.
	local top = far.Magnitude * (0.72 - 0.47 * math.clamp((y + 0.9) / 0.9, 0, 1))
	if z > top then
		far = V(far.X + (z - top) * 0.8, y, top)
	end
	local long = 1.4 * math.clamp((far.Z - 0.1) / 0.45, 0, 1) -- detrás, el brazo va estirado
	if far.Magnitude < long then
		far = (far + V(0.05, -0.05, 0)).Unit * long
	end
	return V((far.X + 1) * out, far.Y, far.Z)
end

-- Hacia dónde mira el codo con el brazo apuntando a `d` (ejes del pecho): atrás si cuelga, abajo
-- si va al frente, adelante si está en alto, y siempre algo hacia fuera.
function Sculpt.elbow(d: Vector3, out: number): Vector3
	local way = d.Unit
	local pole = V(0.4 * out, 0, 1).Unit
	local axis = (-Vector3.yAxis):Cross(way)
	local swung = if axis.Magnitude > 1e-3 then CFrame.fromAxisAngle(axis.Unit, math.acos(math.clamp(-way.Y, -1, 1))):VectorToWorldSpace(pole) else pole
	local high = math.clamp((way.Y - 0.6) / 0.35, 0, 1)
	return swung:Lerp(V(0.7 * out, 0, -0.7), high * high * (3 - 2 * high))
end

-- Cuánto le cuesta al hombro un brazo así (en los ejes del pecho): 0 es cómodo, más de 1 duele.
-- Mira que no se vaya a la espalda, que no cruce por detrás y que no se retuerza sobre sí mismo.
function Sculpt.strain(arm: CFrame, out: number): number
	local way = -arm.UpVector
	local x, y, z = way.X * out, way.Y, way.Z
	local back = math.max(z - (if y > 0 then 0.72 - 0.5 * math.min(y * 1.5, 1) else 0.72), 0)
	local cross = math.max(-0.7 + 0.8 * math.clamp((z + 0.7) / 0.6, 0, 1) - x, 0)
	local axis = (-Vector3.yAxis):Cross(way)
	local swing = if axis.Magnitude > 1e-3 then CFrame.fromAxisAngle(axis.Unit, math.acos(math.clamp(-y, -1, 1))) else CFrame.new()
	local look = swing:VectorToObjectSpace(arm.LookVector)
	local twist = math.atan2(-look.X, -look.Z) / DEG * out -- + hacia la barriga, - hacia fuera
	local over = math.max(twist - 85, -70 - twist, 0)
	return back * back * 260 + cross * cross * 60 + ((twist - 15) / 120) ^ 2 + (over / 25) ^ 2
end

local THIGH, SHIN, SOLE = V(0, -0.82, 0), V(0, -0.93, 0), 0.25
local UPPER, FORE = V(0.5, -0.72, 0), V(0, -0.88, 0)

function Sculpt.pose(s: Shape): Pose
	local p: Pose = { YW = Vector3.zero, PS = s.at, RT = V(s.lean, s.hip, s.tilt), LW = V(12, 0, 0), RW = Vector3.zero, AB = Vector3.zero }
	local hips = turn(s.lean, s.hip, s.tilt)
	local chest = turn(s.lean + s.bow, s.hip + s.chest, -s.tilt * 0.4)
	p.WS = angles(hips:Inverse() * chest)
	local look = s.look or Vector3.zero
	p.HD = angles(limit(chest:Inverse() * turn(look.X, look.Y, look.Z), 64))
	for i, side in { "L", "R" } do
		local out = if side == "R" then 1 else -1
		-- Pierna
		local foot = if side == "R" then s.R else s.L
		local toe = if s.toe then s.toe[i] else 0
		local d = foot + V(0, SOLE - 2, 0) - (s.at + hips:VectorToWorldSpace(V(0.5 * out, 0, 0)))
		local ahead = turn(0, s.hip * 0.35 + toe * 0.6, 0):VectorToWorldSpace(Vector3.zAxis)
		if foot.Y > 0.6 then -- en el aire la rodilla sigue a la cadera
			ahead = hips:VectorToWorldSpace(Vector3.zAxis)
		end
		local thigh, shin = reach(hips, THIGH, SHIN, d, ahead, -1)
		local flat = turn(if foot.Y > 0.6 then -38 elseif foot.Y > 0.05 then -34 else 0, toe, 0)
		p[side .. "L"], p[side .. "K"] = angles(thigh), angles(shin)
		p[side .. "F"] = angles(limit((hips * thigh * shin):Inverse() * flat, 60))
		-- Brazo
		local hand = if side == "R" then s.hr else s.hl
		if side == "L" and s.grip and s.blade then
			hand = s.hr + s.blade.Unit * s.grip
		end
		local inside = Sculpt.within(chest:VectorToObjectSpace(hand), out) - V(out, 0, 0)
		local low = chest:VectorToWorldSpace(Sculpt.elbow(inside, out))
		local arm, fore = reach(chest, V(UPPER.X * out, UPPER.Y, 0), FORE, chest:VectorToWorldSpace(inside), low, 1)
		p[side .. "A"], p[side .. "E"] = angles(arm), angles(fore)
		if side == "R" then
			if s.blade then
				local blade = s.blade.Unit
				local along = (chest * arm * fore):VectorToObjectSpace(blade)
				local pivot = (-Vector3.zAxis):Cross(along)
				if pivot.Magnitude > 1e-3 then
					p.RW = angles(CFrame.fromAxisAngle(pivot.Unit, math.min(math.acos(math.clamp(-along.Z, -1, 1)), 110 * DEG)))
				end
				p.AB = chest:VectorToObjectSpace(blade) -- R6 no tiene muñeca: ver Poser
			elseif s.palm then
				p.RW = V(s.palm, 0, 0)
			end
		end
	end
	return p
end

-- La misma pose con la otra mano y el otro pie.
function Sculpt.mirror(s: Shape): Shape
	local function flip(v: Vector3): Vector3
		return V(-v.X, v.Y, v.Z)
	end
	local toe = s.toe or { 0, 0 }
	return {
		hip = -s.hip, chest = -s.chest, lean = s.lean, bow = s.bow, tilt = -s.tilt, at = flip(s.at), L = flip(s.R), R = flip(s.L), toe = { -toe[2], -toe[1] },
		hr = flip(s.hl), hl = flip(s.hr), look = if s.look then V(s.look.X, -s.look.Y, -s.look.Z) else nil,
	}
end

-- Los mismos grados admiten varias escrituras: se elige la más cercana a la pose anterior,
-- para que al interpolar el miembro vaya por el camino corto.
local LIMBS = { "RA", "LA", "RL", "LL", "WS", "HD", "RW", "RF", "LF" }
local function near(value: number, to: number): number
	return value + math.round((to - value) / 360) * 360
end
function Sculpt.follow(pose: Pose, before: Pose)
	for _, channel in LIMBS do
		local a, b = before[channel], pose[channel]
		if a and b then
			local one = V(near(b.X, a.X), near(b.Y, a.Y), near(b.Z, a.Z))
			local two = V(near(b.X + 180, a.X), near(180 - b.Y, a.Y), near(b.Z + 180, a.Z))
			pose[channel] = if (two - a).Magnitude < (one - a).Magnitude then two else one
		end
	end
end

return Sculpt
