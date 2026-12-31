--!strict
-- Animaciones de los golpes normales, calculadas: la mano sigue el mismo arco que dibuja
-- el VFX, así que un arma o un `roll` nuevos ya salen animados. Lo que cambia de un arma a
-- otra (cuánto gira, cuánto avanza, si usa las dos manos) está en STYLE.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("CombatVFX")
local Types = require(Shared:WaitForChild("Types"))
local Weapons = require(Shared:WaitForChild("Weapons"))
local ShapeMath = require(script.Parent.ShapeMath)

local Moves = {}
local V = Vector3.new
local DEG = math.pi / 180

type Pose = { [string]: Vector3 }
export type Clip = { keys: { Types.PoseKey }, dur: number }

-- twist: giro del tronco (grados). lunge: zancada. coil: codo al cargar. both: dos manos.
local STYLE: { [string]: { twist: number, lunge: number, coil: number, both: boolean } } = {
	Espada = { twist = 78, lunge = 1, coil = 80, both = false },
	Hacha = { twist = 92, lunge = 1.15, coil = 58, both = true },
	Daga = { twist = 66, lunge = 0.85, coil = 112, both = false },
	Lanza = { twist = 80, lunge = 1.25, coil = 100, both = true },
}

local GUARD: Pose = {
	RA = V(30, 0, 14), RE = V(62, 0, 0), RW = V(-10, 0, 0), LA = V(34, 0, -8), LE = V(78, 0, 0),
	RL = V(-16, 0, 9), RK = V(-26, 0, 0), RF = V(20, 0, 0), LL = V(28, 0, -7), LK = V(-36, 0, 0), LF = V(8, 0, 0),
	WS = V(-10, -14, 0), RT = V(-6, 0, 0), HD = V(12, 12, 0),
}

-- Ángulos de hombro para que el brazo (que cuelga hacia -Y) apunte a `d`.
local function aim(d: Vector3): Vector3
	local x = math.atan2(-d.Z, -d.Y) / DEG
	return V(if x < -110 then x + 360 else x, 0, math.asin(math.clamp(d.X, -1, 1)) / DEG)
end

-- Cuerpo entero con el arma en la dirección `d`. load: 1 cargando, 0 golpeando.
local function body(d: Vector3, style: typeof(STYLE.Espada), load: number, leftLead: boolean, deep: number): Pose
	local yaw = -d.X * style.twist
	local rt = V(d.Y * 16 - 16 * (1 - load) * deep, yaw * 0.35, -d.X * 6)
	local ws = V(d.Y * 22 - 12 * (1 - load) * deep, yaw * 0.65, -d.X * 10)
	local torso = CFrame.Angles(rt.X * DEG, rt.Y * DEG, rt.Z * DEG) * CFrame.Angles(ws.X * DEG, ws.Y * DEG, ws.Z * DEG)
	local own = torso:VectorToObjectSpace(d)
	local pose: Pose = {
		RT = rt, WS = ws,
		HD = V(math.clamp(-(rt.X + ws.X) * 0.8, -40, 45), math.clamp(-yaw * 0.85, -72, 72), 0),
		RA = aim(own), RE = V(style.coil * load + 5 * (1 - load), 0, 0), RW = V(-52 * load - 84 * (1 - load), 0, 0),
	}
	if style.both then -- la zurda busca el mango, junto a la diestra
		local grip = own * 1.5 + V(2.6, 0, -0.3)
		pose.LA, pose.LE = aim(grip.Unit), V(24 + 30 * load, 0, 0)
	elseif load > 0.5 then
		pose.LA, pose.LE = V(82, 0, -12), V(46, 0, 0)
	else
		pose.LA, pose.LE = V(-58, 0, -46), V(62, 0, 0)
	end
	-- Al cargar, el peso va al pie de atrás; al golpear, zancada larga.
	local l = style.lunge * deep
	local front, back
	if load > 0.5 then
		front, back = { V(52, 0, 7), V(-78, 0, 0), V(10, 0, 0) }, { V(-4, 0, 10), V(-52 * deep, 0, 0), V(26, 0, 0) }
	else
		front, back = { V(64 * l, 0, 6), V(-68 * l, 0, 0), V(12, 0, 0) }, { V(-50 * l, 0, 12), V(-12, 0, 0), V(-22, 0, 0) }
	end
	local function flip(v: Vector3): Vector3
		return V(v.X, 0, -v.Z)
	end
	local right, left = if leftLead then back else front, if leftLead then front else back
	pose.RL, pose.RK, pose.RF = right[1], right[2], right[3]
	pose.LL, pose.LK, pose.LF = flip(left[1]), left[2], left[3]
	pose.PS = V(0, 0, if load > 0.5 then 0.7 else -1.3 * l)
	return pose
end

local cache: { [string]: Clip } = {}

function Moves.swing(weaponId: string, index: number): Clip
	local weapon = Weapons.get(weaponId)
	local id = `{weapon.id}{index}`
	local known = cache[id]
	if known then
		return known
	end
	local step = weapon.steps[index]
	local style = STYLE[weapon.id] or STYLE.Espada
	local thrust = Weapons.Profiles[step.profile].kind == "line"
	local leftLead = index % 2 == 1
	local deep = if step.finisher then 1.3 else 1
	local frame = CFrame.fromOrientation((step.pitch or 0) * DEG, (step.yaw or 0) * DEG, 0) * CFrame.Angles(0, 0, step.roll * DEG)
	local function point(u: number): Vector3
		return frame:VectorToWorldSpace(ShapeMath.path(step.profile, u, 1)).Unit
	end
	local wind, hit, follow
	if thrust then
		local side = if leftLead then 1 else -1
		local ahead = V(0, 0.04, -1).Unit
		wind = body(V(0.72 * side, -0.05, -0.55).Unit, style, 1, leftLead, deep)
		wind.RA, wind.RE, wind.RW = V(-52, 0, 26), V(128, 0, 0), V(-20, 0, 0)
		hit = body(ahead, style, 0, leftLead, deep)
		hit.WS += V(0, 38, 0)
		hit.RA, hit.RW, hit.HD = V(112, 0, 30), V(-78, 0, 0), V(24, -34, 0)
		follow = table.clone(hit)
		follow.WS += V(-6, 10, 0)
	else
		wind = body(point(-0.12), style, 1, leftLead, deep)
		hit = body(point(0.55), style, 0, leftLead, deep)
		follow = body(point(1.12), style, 0, leftLead, deep * 1.08)
		follow.RE = V(24, 0, 0)
	end
	local windAt, hitAt, endAt = step.windup, step.windup + step.active * 0.5, step.windup + step.active
	local keys: { Types.PoseKey } = {}
	local function key(t: number, pose: Pose, ease: string?)
		table.insert(keys, { t = t, pose = pose, ease = ease })
	end
	key(0, GUARD)
	if step.finisher then
		-- Remate: el arma pesada cae de un salto; las demás giran una vuelta entera.
		local high = if step.slam then 3.4 elseif thrust then 0 else 1.5
		if step.slam then
			wind.RL, wind.RK, wind.LL, wind.LK = V(58, 0, 10), V(-112, 0, 0), V(18, 0, -10), V(-96, 0, 0)
			wind.WS, wind.RT = V(30, 0, 0), V(14, 0, 0)
		end
		wind.PS = V(0, high, 0.4)
		local turn = if step.slam or thrust then 0 else -360 * math.sign(point(0).X + 0.01)
		wind.YW, hit.YW, follow.YW = V(0, -turn * 0.7, 0), V(0, -turn, 0), V(0, -turn, 0)
		key(windAt * 0.9, wind, "Out")
	else
		key(windAt * 0.8, wind, "Out")
	end
	key(hitAt, hit, "In")
	key(endAt, follow, "Linear")
	key(endAt + step.recover * 0.55, follow, "Linear") -- se queda clavado en la pose
	local rest = table.clone(GUARD)
	rest.YW = follow.YW
	local dur = endAt + step.recover + 0.12
	key(dur, rest)
	local clip = { keys = keys, dur = dur }
	cache[id] = clip
	return clip
end

-- Reacción de la víctima. `away`: hacia dónde la empujan, en sus propios ejes. side: ±1.
function Moves.react(away: Vector3, side: number, heavy: boolean, stun: number?): Clip
	local a = V(away.X, 0, away.Z)
	a = if a.Magnitude > 0.05 then a.Unit else V(0, 0, 1)
	local k = if heavy then 1.35 else 1
	local function tilt(degrees: number): Vector3
		return V(a.Z * degrees, 0, -a.X * degrees)
	end
	local whip: Pose = {
		RT = tilt(16 * k), WS = tilt(20 * k) + V(0, 34 * side, 0), HD = tilt(34) + V(0, 38 * side, 0),
		RA = V(58, 0, 62), RE = V(30, 0, 0), RW = V(34, 0, 0), LA = V(44, 0, -70), LE = V(44, 0, 0), LW = V(34, 0, 0),
		RL = V(34, 0, 10), RK = V(-30, 0, 0), LL = V(-26, 0, -12), LK = V(-34, 0, 0), RF = V(0, 0, 0), LF = V(0, 0, 0), PS = a * 0.7 * k,
	}
	-- Y se dobla sobre el golpe.
	local fold: Pose = {
		RT = tilt(-14), WS = tilt(-40 * k) + V(0, 14 * side, 0), HD = tilt(-22),
		RA = V(56, 0, 6), RE = V(64, 0, 0), RW = V(-20, 0, 0), LA = V(48, 0, -8), LE = V(72, 0, 0), LW = V(-20, 0, 0),
		RL = V(52, 0, 10), RK = V(-58, 0, 0), LL = V(-20, 0, -14), LK = V(-44, 0, 0), RF = V(6, 0, 0), LF = V(-10, 0, 0), PS = a * 1.1 * k,
	}
	if not heavy then
		local dur = math.clamp(stun or 0.5, 0.35, 1) -- encogida mientras dura el aturdimiento
		return { dur = dur, keys = {
			{ t = 0, pose = GUARD }, { t = 0.05, pose = whip, ease = "Out" }, { t = 0.2, pose = fold }, { t = dur * 0.7, pose = fold, ease = "Linear" }, { t = dur, pose = GUARD },
		} }
	end
	-- Remate: sale despedida girando, cae sobre una rodilla y se rehace.
	local air = table.clone(whip)
	air.PS, air.YW = a * 2.4 + V(0, 2.2, 0), V(0, 300 * side, 0)
	air.RL, air.RK, air.LL, air.LK = V(40, 0, 16), V(-70, 0, 0), V(-34, 0, -16), V(-52, 0, 0)
	local knee = table.clone(fold)
	knee.PS, knee.YW = a * 3.2, V(0, 360 * side, 0)
	knee.RL, knee.RK, knee.LL, knee.LK, knee.LF = V(84, 0, 12), V(-88, 0, 0), V(-6, 0, -12), V(-86, 0, 0), V(-20, 0, 0)
	knee.LA, knee.LE = V(40, 0, -20), V(8, 0, 0)
	local rest = table.clone(GUARD)
	rest.YW = knee.YW
	return { dur = 1.25, keys = {
		{ t = 0, pose = GUARD }, { t = 0.05, pose = whip, ease = "Out" }, { t = 0.26, pose = air, ease = "Out" },
		{ t = 0.5, pose = knee, ease = "In" }, { t = 0.85, pose = knee, ease = "Linear" }, { t = 1.25, pose = rest },
	} }
end

-- Antebrazos cruzados delante de la cara, rodillas flexionadas y barbilla abajo.
local SHELL: Pose = {
	RT = V(-8, 0, 0), WS = V(-16, 0, 0), HD = V(6, 0, 0),
	RA = V(62, 0, -26), RE = V(98, 0, 0), RW = V(0, 0, 0), LA = V(70, 0, 26), LE = V(98, 0, 0), LW = V(0, 0, 0),
	RL = V(-14, 0, 12), RK = V(-40, 0, 0), RF = V(22, 0, 0), LL = V(38, 0, -10), LK = V(-52, 0, 0), LF = V(12, 0, 0), PS = V(0, 0, 0.3),
}
Moves.Guard = { dur = math.huge, keys = {
	{ t = 0, pose = GUARD }, { t = 0.07, pose = SHELL, ease = "Out" }, { t = 3600, pose = SHELL, ease = "Linear" },
} } :: Clip

-- El tronco se tumba hacia donde va (`d` en sus propios ejes) y los brazos quedan atrás.
function Moves.dash(d: Vector3): Clip
	local lean: Pose = {
		RT = V(d.Z * 22, 0, -d.X * 22), WS = V(d.Z * 20, -d.X * 24, -d.X * 12), HD = V(-d.Z * 26, d.X * 18, d.X * 14),
		RA = V(-52, 0, 26), RE = V(28, 0, 0), RW = V(-10, 0, 0), LA = V(-52, 0, -26), LE = V(28, 0, 0),
		RL = V(58, 0, 8), RK = V(-74, 0, 0), RF = V(8, 0, 0), LL = V(-46, 0, -8), LK = V(-26, 0, 0), LF = V(-24, 0, 0), PS = V(0, -0.3, 0),
	}
	return { dur = 0.4, keys = {
		{ t = 0, pose = GUARD }, { t = 0.11, pose = lean, ease = "InOut" }, { t = 0.24, pose = lean, ease = "Linear" }, { t = 0.4, pose = GUARD },
	} }
end

return Moves
