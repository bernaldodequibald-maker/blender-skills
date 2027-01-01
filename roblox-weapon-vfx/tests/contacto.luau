-- lune run tests/contacto [R6|R15] [parte del id] [DETALLE]
-- Atacante y víctima a la vez, con el arma rígida en la mano (como sale en el .rbxm). En cada golpe el arma
-- tiene que tocar a la víctima; los cuerpos no se meten uno en otro; y el arma no atraviesa a su dueño (se
-- perdona un roce de hasta 0,2 studs y doce cuadros sueltos: son cajas, y el asta pasa rozando la pierna).
local process = require("@lune/process")
local Env = require("./env")
local V, CF = Env.roblox.Vector3.new, Env.roblox.CFrame
Env.rig = process.args[1] or "R15"
local R6 = Env.rig == "R6"
local only, detail = process.args[2] or "", process.args[3] == "DETALLE"
local Ultimates, Poser = Env.require(Env.shared.Ultimates), Env.require(Env.client.Poser)
local Chains = Env.require(Env.client.Chains)
local me, foe = Env.newPlayer("Yo", V(0, 3, 0)).Character, Env.newPlayer("Rival", V(0, 3, -6)).Character
foe.HumanoidRootPart.CFrame = CF.new(0, 3, -6, -1, 0, 0, 0, 1, 0, 0, 0, -1)

-- Puntos del arma en los ejes de la mano { punto, radio }. Lo que corta o pega, aparte del mango.
local function line(a, b, r, n)
	local list = {}
	for i = 0, n do table.insert(list, { a:Lerp(b, i / n), r }) end
	return list
end
local function join(...)
	local out = {}
	for _, l in { ... } do for _, p in l do table.insert(out, p) end end
	return out
end
local ARMS = {
	Espada = { edge = line(V(0, 0, -0.7), V(0, 0, -4.3), 0.1, 12), shaft = {} },
	Daga = { edge = line(V(0, 0, -0.6), V(0, 0, -1.9), 0.1, 6), shaft = {} },
	Hacha = { edge = join(line(V(0, -0.8, -1.8), V(0, -0.8, -3.4), 0.1, 5), line(V(0, -1.4, -1.8), V(0, -1.4, -3.4), 0.1, 5), line(V(0, 0, -2.2), V(0, 0, -3.3), 0.15, 4)), shaft = line(V(0, 0, 1.4), V(0, 0, -2), 0.1, 8) },
	Lanza = { edge = line(V(0, 0, -3.6), V(0, 0, -5.6), 0.1, 7), shaft = line(V(0, 0, 2.4), V(0, 0, -3.4), 0.1, 14) },
	["Guadaña"] = { edge = join(line(V(0, -0.1, -4.8), V(0, -1.5, -4.8), 0.1, 4), line(V(0, -1.5, -4.8), V(0, -2.6, -4.4), 0.1, 3), line(V(0, -2.6, -4.4), V(0, -3.9, -3.1), 0.1, 4)), shaft = line(V(0, 0, 2.4), V(0, 0, -4.7), 0.1, 16) },
	Bate = { edge = line(V(0, 0, -0.9), V(0, 0, -3.8), 0.33, 8), shaft = {} },
	Guantes = { edge = { { V(0, 0, 0), 0.7 } }, shaft = {} },
}
local CORE = if R6 then { Torso = true, Head = true } else { UpperTorso = true, LowerTorso = true, Head = true }
local function parts(model)
	local list = {}
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
			table.insert(list, { part = p, half = (if p.Name == "Head" then V(1.2, 1.2, 1.2) else p.Size) / 2, core = CORE[p.Name], leg = p.Name:find("Leg") ~= nil })
		end
	end
	return list
end
local mine, theirs = parts(me), parts(foe)

-- De un punto a una caja: negativo si está dentro.
local function away(cf, half, p)
	local q = cf:PointToObjectSpace(p)
	local x, y, z = math.abs(q.X) - half.X, math.abs(q.Y) - half.Y, math.abs(q.Z) - half.Z
	local out = V(math.max(x, 0), math.max(y, 0), math.max(z, 0)).Magnitude
	return if out > 0 then out else math.max(x, y, z)
end
-- Cuánto se meten dos cajas (ejes separadores).
local function depth(a, ha, b, hb)
	local d = b.Position - a.Position
	if d.Magnitude > ha.Magnitude + hb.Magnitude then return 0 end
	local ax, bx = { a.RightVector, a.UpVector, a.LookVector }, { b.RightVector, b.UpVector, b.LookVector }
	local hA, hB = { ha.X, ha.Y, ha.Z }, { hb.X, hb.Y, hb.Z }
	local least = math.huge
	local function axis(n)
		if n.Magnitude < 1e-3 then return true end
		n = n.Unit
		local r = 0
		for i = 1, 3 do r += math.abs(ax[i]:Dot(n)) * hA[i] + math.abs(bx[i]:Dot(n)) * hB[i] end
		local over = r - math.abs(d:Dot(n))
		least = math.min(least, over)
		return over > 0
	end
	for i = 1, 3 do if not axis(ax[i]) or not axis(bx[i]) then return 0 end end
	for i = 1, 3 do for j = 1, 3 do if not axis(ax[i]:Cross(bx[j])) then return 0 end end end
	return least
end

local bad = 0
local ids = {}
for id in Ultimates.Skills do if id:sub(1, 3) == "UL_" and id:find(only, 1, true) then table.insert(ids, id) end end
table.sort(ids)
for _, id in ids do
	local spec = Ultimates.Skills[id]
	local arm = ARMS[spec.weapon]
	local actors = {}
	for i, body in { me, foe } do
		actors[i] = { model = body, root = body.HumanoidRootPart, keys = Poser.resolve(if i == 1 then spec.attacker else spec.victim, spec.snap),
			motion = Poser.motion(spec.snap), rig = Poser.rig(body), feet = Poser.feet() }
	end
	local set = if spec.chains then Chains.take(spec.chains) else nil
	local hits = {}
	for i, hit in spec.hits do hits[i] = { f = math.round(hit.at * 60), best = math.huge, when = 0, heavy = (hit.weight or hit.damage) >= 6, by = hit.by, against = hit.against, sweep = hit.sweep } end
	local near = function(f, before, after)
		for _, h in hits do if f >= h.f - before and f <= h.f + after then return true end end
		return false
	end
	local overlap, worst, worstAt, through, own, ownAt, ownDeep, fastest, fastAt = 0, 0, 0, 0, 0, 0, 0, 0, 0
	local lastSpot, list = nil, {}
	for f = 0, math.floor(spec.dur * 60) do
		local t = f / 60
		for i, a in actors do
			Poser.apply(a.rig, Poser.live(a.motion, a.keys, t), nil, nil, a.motion.smear, nil, nil, a.feet, t)
			Env.solve(a.model)
		end
		local right = if R6 then me["Right Arm"].CFrame * CF.new(0, -0.9, 0) else me.RightHand.CFrame
		local left = if R6 then me["Left Arm"].CFrame * CF.new(0, -0.9, 0) else me.LeftHand.CFrame
		local edge, shaft = {}, {}
		for _, p in arm.edge do table.insert(edge, { right * p[1], p[2] }) end
		if spec.weapon == "Guantes" then table.insert(edge, { left.Position, 0.7 }) end
		for _, p in arm.shaft do table.insert(shaft, { right * p[1], p[2] }) end
		local chain = {}
		if set then
			Chains.update(set, t, me.HumanoidRootPart.CFrame, { L = left.Position, R = right * V(0, 0, 2.4) }, (foe:FindFirstChild("UpperTorso") or foe.Torso).CFrame, 0)
			for _, rope in set.ropes do for _, p in rope.parts do table.insert(chain, { p.CFrame.Position, 0.25 }) end end
		end
		local function touch(points, body)
			local least = math.huge
			for _, p in points do for _, q in body do least = math.min(least, away(q.part.CFrame, q.half, p[1]) - p[2]) end end
			return least
		end
		for _, h in hits do
			if f >= h.f - 1 and f <= h.f + 2 then
				local gap = math.min(touch(edge, theirs), touch(shaft, theirs), touch(chain, theirs))
				if h.by == "pie" or h.by == "onda" then gap = 0 end
				local body = (foe:FindFirstChild("UpperTorso") or foe.Torso).Position
				if h.against then -- lo golpea el escenario: el rival tiene que estar pegado a esa piedra, o al suelo
					gap = if h.against.floor then body.Y - 2 else V(body.X - h.against.x, 0, body.Z - h.against.z).Magnitude - h.against.w / 2 - 1.8
				elseif h.sweep then -- tajo retardado: la hoja ya pasó; su camino tiene que cruzar al rival a alcance de guadaña
					local a, b = h.sweep[1] + V(0, 3, 0), h.sweep[2] + V(0, 3, 0)
					local k = math.clamp((body - a):Dot(b - a) / (b - a):Dot(b - a), 0, 1)
					gap = (body - a:Lerp(b, k)).Magnitude - 7
				end
				if gap < h.best then h.best, h.when = gap, f - h.f end
			end
		end
		if not near(f, 4, 10) then
			if touch(edge, theirs) < -0.15 and spec.weapon ~= "Guantes" then through += 1 table.insert(list, { f, "arma" }) end
		end
		do -- el arma y su dueño
			local least = math.huge
			for _, q in mine do
				if q.core or q.leg then
					if spec.weapon == "Guantes" then -- el guante hundido en la cara: 0,7 de radio, se deja que apoye
						if q.part.Name == "Head" then for _, p in edge do least = math.min(least, away(q.part.CFrame, q.half, p[1]) - 0.25) end end
					else
						for _, p in join(edge, shaft) do least = math.min(least, away(q.part.CFrame, q.half, p[1])) end
					end
				end
			end
			if least < -0.2 then own += 1 if least < ownDeep then ownDeep, ownAt = least, f end table.insert(list, { f, "propio" }) end
		end
		local deep = 0
		for _, a in mine do for _, b in theirs do
			if (a.core and (b.core or b.leg)) or (a.leg and b.core) then deep = math.max(deep, depth(a.part.CFrame, a.half, b.part.CFrame, b.half)) end
		end end
		if deep > 0.3 then overlap += 1 table.insert(list, { f, "cuerpos" }) end
		if deep > worst then worst, worstAt = deep, f end
		local spot = (foe:FindFirstChild("LowerTorso") or foe.Torso).Position
		if lastSpot and (spot - lastSpot).Magnitude > fastest then fastest, fastAt = (spot - lastSpot).Magnitude, f end
		lastSpot = spot
	end
	if set then Chains.drop(set) end
	local miss, text = 0, {}
	for i, h in hits do
		if h.best > 0.25 then miss += 1 end
		table.insert(text, string.format("%d:%s%.1f", i, if h.best > 0.25 then "¡" else "", h.best))
	end
	local ok = miss == 0 and worst < 0.6 and overlap <= 12 and own <= 12 and through <= 12
	if not ok then bad += 1 end
	print(string.format("  %s %-11s fallan %d de %d [%s]  cuerpos %d cuadros, máx %.1f en %.2f s  arma dentro %d  propio %d (%.1f en %.2f s)  víctima %.1f st/cuadro en %.2f s",
		if ok then "ok   " else "FALLA", id, miss, #hits, table.concat(text, " "), overlap, worst, worstAt / 60, through, own, -ownDeep, ownAt / 60, fastest, fastAt / 60))
	if detail then
		for _, kind in { "cuerpos", "arma", "propio" } do
			local spans, from, last = {}, nil, nil
			for _, e in list do if e[2] == kind then
				if last and e[1] - last > 2 then table.insert(spans, string.format("%.2f-%.2f", from / 60, last / 60)) from = nil end
				from = from or e[1] last = e[1]
			end end
			if from then table.insert(spans, string.format("%.2f-%.2f", from / 60, last / 60)) end
			print("        " .. kind .. ": " .. table.concat(spans, ", "))
		end
		local o = {} for i, h in hits do table.insert(o, string.format("%.2f", h.f / 60)) end
		print("        golpes: " .. table.concat(o, ", "))
	end
end
print(Env.rig .. ": " .. (if bad == 0 then "todo toca y nada se atraviesa. Todo en verde" else bad .. " con fallos"))
process.exit(if bad == 0 then 0 else 1)
