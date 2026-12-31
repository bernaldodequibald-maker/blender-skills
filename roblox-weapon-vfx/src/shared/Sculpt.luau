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
--   look        la cabeza: arriba (+) y lado. Sin decir nada, mira al frente

export type Shape = {
	hip: number, chest: number, lean: number, bow: number, tilt: number,
	at: Vector3, L: Vector3, R: Vector3, toe: { number }?,
	hr: Vector3, hl: Vector3, blade: Vector3?, palm: number?, look: Vector3?,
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

local THIGH, SHIN, SOLE = V(0, -0.82, 0), V(0, -0.93, 0), 0.25
local UPPER, FORE = V(0.5, -0.72, 0), V(0, -0.88, 0)

function Sculpt.pose(s: Shape): Pose
	local p: Pose = { YW = Vector3.zero, PS = s.at, RT = V(s.lean, s.hip, s.tilt), LW = V(12, 0, 0), RW = Vector3.zero, AB = Vector3.zero }
	local hips = turn(s.lean, s.hip, s.tilt)
	local chest = turn(s.lean + s.bow, s.hip + s.chest, -s.tilt * 0.4)
	p.WS = angles(hips:Inverse() * chest)
	local look = s.look or Vector3.zero
	p.HD = angles(limit(chest:Inverse() * turn(look.X, look.Y, look.Z), 78))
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
		local from = hand - chest:VectorToWorldSpace(V(out, 0, 0))
		local low = chest:VectorToWorldSpace(V(0.55 * out, -0.8, 0.5)) -- codo abajo, atrás y algo abierto
		local arm, fore = reach(chest, V(UPPER.X * out, UPPER.Y, 0), FORE, from, low, 1)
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
