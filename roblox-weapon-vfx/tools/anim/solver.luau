-- Del guion (números por cuadro) a Motor6D.Transform, sin muelles ni suavizados añadidos: un STEP es un
-- corte y un hold no se mueve ni una milésima. Las articulaciones salen del rig (client/Joints); aquí no
-- se inventa ningún nombre.
--
-- Signos del guion -> Roblox (mira a -Z):
--   yaw   +  gira a su izquierda (+Y)          pitch +  se dobla hacia delante (-X de Roblox)
--   roll  +  se inclina a su izquierda (+Z)     root  = { lado (+ derecha), alto, avance (+ adelante = -Z) }
local Env = require("../../tests/env")
local V3, CF = Env.roblox.Vector3, Env.roblox.CFrame
local RAD = math.pi / 180

local Solver = {}

Solver.Ease = {
	LINEAR = function(x) return x end,
	STEP = function(x) return if x >= 1 then 1 else 0 end,
	IN_CUBIC = function(x) return x ^ 3 end,
	OUT_CUBIC = function(x) return 1 - (1 - x) ^ 3 end,
	IN_OUT_CUBIC = function(x) return if x < 0.5 then 4 * x ^ 3 else 1 - (2 - 2 * x) ^ 3 / 2 end,
	OUT_QUINT = function(x) return 1 - (1 - x) ^ 5 end,
}

-- Canales del guion y cuántos cuadros va cada uno por detrás (o por delante) del torso en las claves sueltas.
-- La cadera abre, el torso cae en su cuadro, y manos y cabeza llegan tarde.
Solver.Lag = { root = -2, hip = -2, torso = 0, lift = 1, RH = 3, LH = 3, RP = 3, LP = 3, head = 4 }
local LATE = { RH = true, LH = true, RP = true, LP = true, head = true }

-- rows: { { f, ease, lock, snap, hold, root, torso, head, RH, LH, RP, LP, lift } }; lo que falta se hereda.
--   lock  cadera y torso caen en su cuadro exacto; brazos y cabeza, de 2 a 4 después
--   snap  cuadro en el que arranca el golpe: el torso sale ahí, brazos y cabeza dos cuadros después
--   hold  cuadros que se queda clavado
function Solver.tracks(rows)
	local tracks, now = {}, {}
	for channel in Solver.Lag do tracks[channel] = {} end
	local function put(channel, f, value, ease)
		local list = tracks[channel]
		local last = list[#list]
		if last and f <= last.f then
			assert(f == last.f and (value - last.v).Magnitude < 1e-9, `{channel}: dos claves en el cuadro {f}`)
			return
		end
		table.insert(list, { f = f, v = value, ease = Solver.Ease[ease] or error(`ease {ease}`) })
	end
	for i, row in rows do
		for channel, lag in Solver.Lag do
			local value = row[channel] or (if channel == "hip" and row.torso then row.torso else nil)
			local before = now[channel]
			now[channel] = value or before or error(`el primer cuadro necesita {channel}`)
			if row.snap then
				local late = LATE[channel]
				if late then put(channel, row.snap + 2, before, "LINEAR") end
				put(channel, if late then row.f else row.f - 1, now[channel], "LINEAR")
				if not late then put(channel, row.f, now[channel], "LINEAR") end
			else
				local ease = (row.eases and row.eases[channel]) or row.ease or "IN_OUT_CUBIC"
				local late = lag -- en una clave fijada, brazos y cabeza siguen llegando después que el torso
				if i == 1 or i == #rows or row.hold then
					late = 0
				elseif row.lock then
					late = math.clamp(lag, 0, if rows[i + 1].snap then 2 else 4)
				end
				put(channel, row.f + late, now[channel], ease)
			end
			if row.hold then put(channel, row.f + row.hold, now[channel], "LINEAR") end
		end
	end
	return tracks
end

-- Las manos van en arco alrededor de su hombro: en línea recta lo atravesarían y el codo daría un latigazo.
local SHOULDER = { RH = V3.new(1, 0.55, 0), LH = V3.new(-1, 0.55, 0) }
local function arc(a, b, u, centre)
	local p, q = a - centre, b - centre
	local angle = math.acos(math.clamp(p.Unit:Dot(q.Unit), -1, 1))
	if angle < 0.01 or angle > 3 then return a:Lerp(b, u) end
	local way = (p.Unit * math.sin((1 - u) * angle) + q.Unit * math.sin(u * angle)) / math.sin(angle)
	return centre + way * (p.Magnitude + (q.Magnitude - p.Magnitude) * u)
end

local function at(list, f, centre)
	local a = list[1]
	for i = 2, #list do
		local b = list[i]
		if f < b.f then
			local u = b.ease((f - a.f) / (b.f - a.f))
			return if centre then arc(a.v, b.v, u, centre) else a.v:Lerp(b.v, u)
		end
		a = b
	end
	return a.v
end

-- Pies: cada paso { de, a, lado, avance, giro, alto, ease }. Entre pasos la suela no se mueve.
local function foot(track, f)
	local x, z, yaw = track[1][1], track[1][2], track[1][3]
	for i = 2, #track do
		local s = track[i]
		if f >= s[2] then
			x, z, yaw = s[3], s[4], s[5]
		elseif f > s[1] then
			local u = (f - s[1]) / (s[2] - s[1])
			local k = Solver.Ease[s[7] or "IN_OUT_CUBIC"](u)
			return V3.new(x + (s[3] - x) * k, math.sin(math.pi * u) * s[6], -(z + (s[4] - z) * k)), yaw + (s[5] - yaw) * k, s[6] > 0.05
		else
			break
		end
	end
	return V3.new(x, 0, -z), yaw, false
end

local function turn(v, k) -- yaw, pitch, roll del guion
	k = k or V3.one
	return CF.Angles(0, v.X * k.X * RAD, 0) * CF.Angles(-v.Y * k.Y * RAD, 0, 0) * CF.Angles(0, 0, v.Z * k.Z * RAD)
end

-- Giro que lleva la dirección `a` a `b` dejando `ha` hacia `hb`.
local function basis(y, side)
	local up = y.Unit
	local out = side - up * side:Dot(up)
	out = if out.Magnitude < 1e-4 then (V3.xAxis - up * up.X).Unit else out.Unit
	return CF.fromMatrix(V3.zero, up:Cross(out), up, out)
end
local function aim(a, ha, b, hb) return basis(b, hb) * basis(a, ha):Inverse() end

-- Dos huesos con bisagra en X. upper: del hombro al codo; lower: del codo a la punta, en reposo.
-- way = 1 codo, -1 rodilla. bow: hacia dónde asoma la articulación.
local function limb(upper, lower, target, bow, way)
	local long = lower.Magnitude
	local flat = upper.X
	local u = math.abs(upper.Y)
	local d = target.Magnitude
	local c = (d * d - flat * flat - u * u - long * long) / (2 * u * long)
	local bend = math.acos(math.clamp(c, -0.866, 1)) -- hasta 150 grados
	local hinge = CF.Angles(bend * way, 0, 0)
	local tip = upper + hinge:VectorToWorldSpace(lower)
	return aim(tip, V3.new(0, 0, way), target, bow), hinge, c <= 1.0005 and c >= -0.867
end

function Solver.new(rig, script)
	Env.rig = rig
	local model = Env.newPlayer("Generador", V3.new(0, 3, 0)).Character
	local Joints = Env.require(Env.client.Joints)
	local joints = Joints.find(model)
	local R6 = joints.WS == nil
	local tracks = Solver.tracks(script.rows)
	local origin = model.HumanoidRootPart.CFrame
	local motors = {}
	for _, m in model:GetDescendants() do if m:IsA("Motor6D") then table.insert(motors, m) end end

	local Limits = Env.require(Env.client.Limits)
	local costs, picks = { R = {}, L = {} }, nil
	local HEELS, OPENS = 15, 12

	local function excess(channel, move) -- grados que se pasa de su tope
		local _, angle = (Limits.ball(channel, move):Inverse() * move):ToAxisAngle()
		return math.min(angle, 2 * math.pi - angle) / RAD
	end
	-- Si el hombro no da para ese codo, el codo gira alrededor del brazo lo justo.
	local function relax(channel, target, bow, build)
		for n = 0, 18 do
			for way = 1, -1, -2 do
				local move = build(CF.fromAxisAngle(target.Unit, n * way * 5 * RAD) * bow)
				if excess(channel, move) < 0.5 then return CF.fromAxisAngle(target.Unit, n * way * 5 * RAD) * bow end
				if n == 0 then break end
			end
		end
		return bow
	end

	local function pose(f)
		local p = {}
		for channel, list in tracks do p[channel] = at(list, f, SHOULDER[channel]) end
		if script.extra then script.extra(f, p) end
		local moves = {}
		local root = V3.new(p.root.X, p.root.Y, -p.root.Z)
		local chest, hips -- respecto al suelo bajo el HumanoidRootPart
		if R6 then
			local low = CF.new(0, 1, 0)
			moves.RT = CF.new(root) * low:Inverse() * turn(p.torso) * low
			chest = CF.new(0, 3, 0) * moves.RT
			hips = chest
		else
			local pelvis = turn(p.hip, V3.new(0.45, 0.35, 0.4))
			moves.RT = CF.new(root) * pelvis
			moves.WS = pelvis:Inverse() * turn(p.torso)
			hips = CF.new(0, 3, 0) * joints.RT.c0 * moves.RT * joints.RT.c1:Inverse()
			chest = hips * joints.WS.c0 * moves.WS * joints.WS.c1:Inverse()
		end
		moves.HD = (chest - chest.Position):Inverse() * turn(p.head)
		local ok: string? = nil
		for side, x in { R = 1, L = -1 } do
			-- Brazo: la mano va a un punto del pecho.
			local arm = joints[side .. "A"]
			local raise = V3.new(0, p.lift.X, 0)
			local target = p[side .. "H"] - arm.c0.Position - raise
			local bow = p[side .. "P"]
			if R6 then
				local tip = V3.new(0.5 * x, -1.5, 0)
				moves[side .. "A"] = CF.new(raise) * Limits.ball(side .. "A", aim(tip, V3.zAxis, target, bow))
			else
				local elbow = joints[side .. "E"]
				local upper = elbow.c0.Position - arm.c1.Position
				local lower = joints[side .. "W"].c0.Position - elbow.c1.Position
				bow = relax(side .. "A", target, bow, function(b) return (limb(upper, lower, target, b, 1)) end)
				local a, b, fits = limb(upper, lower, target, bow, 1)
				moves[side .. "A"], moves[side .. "E"] = CF.new(raise) * a, b
				if not fits then ok = side .. " mano" end
			end
			-- Pierna: la suela va a un punto del suelo.
			local sole, yaw, air = foot(script.feet[side], f)
			local hip = joints[side .. "L"]
			local face = CF.Angles(0, yaw * RAD, 0)
			if R6 then -- sin rodilla: la pierna apunta al pie y se mete en el tronco lo que sobre, como se hace a mano en R6
				local top = hips * V3.new(0.5 * x, -1, 0)
				local way = sole - top
				sole += V3.new(0, 0.5 * math.min(V3.new(way.X, 0, way.Z).Magnitude / way.Magnitude, 1), 0)
				way = sole - top
				-- Del muslo en reposo al pie por el giro más corto, más lo que abra la punta: sin torsiones raras.
				local frame = hips - hips.Position
				local aimed = frame:VectorToObjectSpace(way).Unit
				local axis = (-V3.yAxis):Cross(aimed)
				local short = if axis.Magnitude < 1e-4 then CF.new() else CF.fromAxisAngle(axis.Unit, math.acos(math.clamp(-aimed.Y, -1, 1)))
				local open = math.clamp((yaw - p.torso.X + 180) % 360 - 180, -40, 40)
				local r = frame * short * CF.Angles(0, open * RAD, 0)
				if way.Magnitude > 2.15 then sole = top + way.Unit * 2.15 if not air then ok = side .. " pie" end end
				local pivot = sole - way.Unit * 2 + r:VectorToWorldSpace(V3.new(0.5 * x, 0, 0))
				local middle, low = pivot - r:VectorToWorldSpace(V3.new(0.5 * x, 1, 0)), 0
				low = middle.Y - (math.abs(r.RightVector.Y) + 2 * math.abs(r.UpVector.Y) + math.abs(r.LookVector.Y)) / 2
				pivot += V3.new(0, math.max(-low, 0), 0) -- ninguna esquina bajo el suelo
				local space = hips:Inverse()
				moves[side .. "L"] = CF.new(space * pivot - hip.c0.Position) * Limits.ball(side .. "L", (space - space.Position) * r)
			else
				local knee, ankle = joints[side .. "K"], joints[side .. "F"]
				local upper = knee.c0.Position - hip.c1.Position
				local lower = ankle.c0.Position - knee.c1.Position
				local socket = hips * hip.c0.Position
				local space = (hips - hips.Position):Inverse()
				local lift = ankle.c1.Position.Y + 0.15 -- del suelo al tobillo
				local thigh, calf, shoe = hip.part.Size / 2, knee.part.Size / 2, ankle.part.Size / 2
				local long = lower.Magnitude + upper.Magnitude
				-- heel: grados que levanta el talón. open: 0 la rodilla mira a donde el pie, 1 cae hacia fuera.
				local function leg(heel, open)
					local tilt = face * CF.Angles(-heel * RAD, 0, 0)
					local joint = sole + face:VectorToWorldSpace(V3.new(0, 0, -0.5)) + tilt:VectorToWorldSpace(V3.new(0, lift, 0.5))
					local way = joint - socket
					local far = math.max(way.Magnitude - long * 0.998, 0)
					if far > 0 then way = way.Unit * long * 0.998 end
					-- Con la pierna recogida asoma delante; con la pierna tendida, arriba.
					local flat = V3.new(way.X, 0, way.Z).Magnitude / way.Magnitude
					local bow = (face.LookVector + V3.yAxis * (1.6 * flat ^ 4) + face.RightVector * (0.18 * x)):Lerp(face.RightVector * x + V3.yAxis * 0.5, open)
					local a, b = limb(upper, lower, way, bow, -1)
					local shin = a * b
					return a, shin, tilt, far, way
				end
				local function under(at, turned, half) -- lo que se mete bajo el suelo
					return math.max(math.abs(turned.RightVector.Y) * half.X + math.abs(turned.UpVector.Y) * half.Y + math.abs(turned.LookVector.Y) * half.Z - at.Y, 0)
				end
				local function cost(heel, open)
					local a, shin, tilt, far, way = leg(heel, open)
					local k = socket + a:VectorToWorldSpace(upper)
					local sunk = under(socket - a:VectorToWorldSpace(hip.c1.Position), a, thigh) + under(k - shin:VectorToWorldSpace(knee.c1.Position), shin, calf)
					local flex = Limits.ball(side .. "F", shin:Inverse() * tilt)
					local foot_ = shin * flex
					local heelAt = k + shin:VectorToWorldSpace(lower)
					sunk += under(heelAt - foot_:VectorToWorldSpace(ankle.c1.Position), foot_, shoe)
					return far * 300 + sunk * 120 + excess(side .. "F", shin:Inverse() * tilt) * 1.5 + excess(side .. "L", space * a) * 8 + heel * 0.06 + open * 6
				end
				local pick = picks and picks[side][f]
				if not pick then
					costs[side][f] = {}
					for i = 0, HEELS do for j = 0, OPENS do table.insert(costs[side][f], cost(i * 5, j / OPENS)) end end
					pick = { 0, 0 }
				end
				local a, shin, tilt, far = leg(pick[1], pick[2])
				if far > 0.02 and not air then ok = side .. " pie" end
				moves[side .. "L"], moves[side .. "K"], moves[side .. "F"] = Limits.ball(side .. "L", space * a), a:Inverse() * shin, Limits.ball(side .. "F", shin:Inverse() * tilt)
			end
		end
		return moves, ok
	end

	-- Talón y rodilla: de todas las posturas posibles de cada cuadro, el camino más natural sin saltos.
	-- En un SNAP pueden cambiar; en un hold no cambian nada.
	local function plan(last)
		for f = 0, last do pose(f) end
		local chosen = {}
		for side, table_ in costs do
			local cells = (HEELS + 1) * (OPENS + 1)
			local home = 1 -- el bucle sale de una postura y vuelve a la misma
			for c = 2, cells do if table_[0][c] < table_[0][home] then home = c end end
			local sum, from = { table.create(cells, 1e9) }, {}
			sum[1][home] = 0
			for f = 1, last do
				local was, now, back = sum[f], table.create(cells), table.create(cells)
				local free, held = script.fast(f), script.held(f)
				for c = 1, cells do
					local i, j = (c - 1) // (OPENS + 1), (c - 1) % (OPENS + 1)
					local reach = if held then 0 elseif free then 6 else 2
					local best, who = math.huge, c
					for di = math.max(i - reach, 0), math.min(i + reach, HEELS) do
						for dj = math.max(j - reach, 0), math.min(j + reach, OPENS) do
							local o = di * (OPENS + 1) + dj + 1
							local v = was[o] + (if free then 0.2 else 1.5) * ((di - i) ^ 2 + (dj - j) ^ 2)
							if v < best then best, who = v, o end
						end
					end
					now[c], back[c] = best + table_[f][c], who
				end
				sum[f + 1], from[f] = now, back
			end
			local c, path = home, {}
			for f = last, 0, -1 do
				path[f] = { ((c - 1) // (OPENS + 1)) * 5, ((c - 1) % (OPENS + 1)) / OPENS }
				if f > 0 then c = from[f][c] end
			end
			local soft = {}
			for f = 0, last do -- redondea los escalones sin cruzar cortes ni holds
				if script.held(f) then soft[f] = soft[f - 1] continue end
				local a, b, weight = 0, 0, 0
				for way = -1, 1, 2 do
					for n = (if way == 1 then 0 else 1), 5 do
						local g = f + n * way
						g = if g < 0 then g + last elseif g > last then g - last else g
						local door = if way == 1 then g else g + 1
						if n > 0 and (script.fast(door) or script.held(door)) then break end
						local w = math.exp(-n * n / 8)
						a += path[g][1] * w b += path[g][2] * w weight += w
					end
				end
				soft[f] = { a / weight, b / weight }
			end
			soft[0] = soft[last]
			chosen[side] = soft
		end
		picks = chosen
	end
	if not R6 then plan(script.last) end

	local self = { model = model, motors = motors, tracks = tracks, R6 = R6 }
	function self.step(f)
		local moves, ok = pose(f)
		for channel, joint in joints do
			Joints.write(joint, moves[channel] or CF.new(), 1)
		end
		model.HumanoidRootPart.CFrame = origin
		Env.solve(model)
		return ok
	end
	return self
end

return Solver
