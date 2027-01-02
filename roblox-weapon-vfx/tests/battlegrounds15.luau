-- lune run tests/battlegrounds15 [archivo.rbxm ...]
-- Valida el archivo ya generado (no el generador): lo abre, monta el rig y mide el cuerpo cuadro a cuadro.
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Env = require("./env")
local V3, CF = roblox.Vector3, roblox.CFrame
local DEG = 180 / math.pi
local Joints = Env.require(Env.client.Joints)
local Limits = Env.require(Env.client.Limits)

-- Lo pedido: { cuadro, { medida = valor } }. Grados con los signos de tools/anim/solver.luau.
local SPEC = {
	{ 0, { y = -0.2, yaw = -8 } }, { 72, { y = -0.2, yaw = -8 } }, { 90, { yaw = -28, roll = -10 } }, { 93, { yaw = 22 } }, { 126, { y = -1.1, pitch = 18 } },
	{ 129, { pitch = -14 } }, { 216, { yaw = -15 } }, { 246, { yaw = -42, roll = 16 } }, { 250, { yaw = 35 } }, { 260, { yaw = 41 } }, { 276, { yaw = 35 } },
	{ 284, { y = -1.5 } }, { 318, { roll = -28 } }, { 382, { yaw = 20 } }, { 390, { yaw = -24 } }, { 510, { y = -1.2, z = -1.8 } },
	{ 556, { y = -1.6, pitch = 38 } }, { 768, { pitch = 8 } }, { 900, { y = -0.2, yaw = -8 } },
}
local STILL = { { 93, 96 }, { 129, 133 }, { 250, 253 }, { 390, 402 }, { 556, 574 } } -- clavados: ni una milésima
local FAST = { { 90, 93 }, { 126, 129 }, { 246, 250 }, { 389, 390 }, { 552, 556 } } -- SNAP y STEP: los únicos cortes permitidos
local SKID = { { 86, 110 }, { 126, 129 }, { 243, 340 }, { 389, 390 }, { 484, 514 }, { 552, 556 } }
local LANDS = { 93, 129, 250, 556 }
local SNAPS = { 90, 126, 246, 552 }

local TOP = 32 -- grados por cuadro fuera de un SNAP; los SNAP pasan de 100

local function near(a, b) -- grados entre dos giros
	local _, angle = (a:Inverse() * b):ToAxisAngle()
	return math.min(angle, 2 * math.pi - angle) * DEG
end
local function corners(part)
	local out, h = {}, part.Size / 2
	for x = -1, 1, 2 do for y = -1, 1, 2 do for z = -1, 1, 2 do table.insert(out, part.CFrame * V3.new(h.X * x, h.Y * y, h.Z * z)) end end end
	return out
end

local function check(path)
	local bad, notes = {}, {}
	local function fail(text) table.insert(bad, text) end
	local sequence = roblox.deserializeModel(fs.readFile(path))[1]
	local keys = {}
	for _, k in sequence:GetChildren() do if k:IsA("Keyframe") then table.insert(keys, k) end end
	table.sort(keys, function(a, b) return a.Time < b.Time end)

	-- Tiempos
	if #keys ~= 901 then fail(`{#keys} cuadros en vez de 901`) end
	for i, k in keys do if math.abs(k.Time - (i - 1) / 60) > 1e-4 then fail(`el cuadro {i - 1} está en {k.Time} s`) break end end
	if not sequence.Loop then fail("Loop está apagado") end

	-- Nombres y jerarquía contra el rig de verdad
	local names = {}
	for _, item in keys[1]:GetDescendants() do if item:IsA("Pose") then names[item.Name] = true end end
	Env.rig = if names.UpperTorso then "R15" else "R6"
	local model = Env.newPlayer("Validador" .. Env.rig, V3.new(0, 3, 0)).Character
	local joints, motors, count = Joints.find(model), {}, 0
	for _, m in model:GetDescendants() do if m:IsA("Motor6D") then motors[m.Part1.Name] = m end end
	for name in names do
		count += 1
		if name ~= "HumanoidRootPart" and not motors[name] then fail(`la pieza {name} no existe en el rig`) end
	end
	for name in motors do if not names[name] then fail(`falta la pieza {name}`) end end

	local frames, marks = {}, {}
	for f = 0, #keys - 1 do
		local row, seen = {}, 0
		for _, item in keys[f + 1]:GetDescendants() do
			if item:IsA("KeyframeMarker") then
				table.insert(marks, { f = f, name = item.Name, value = item.Value })
			elseif item:IsA("Pose") and item.Name ~= "HumanoidRootPart" and motors[item.Name] then
				seen += 1
				row[item.Name] = item.CFrame
				if item.Parent.Name ~= motors[item.Name].Part0.Name then fail(`{f}: {item.Name} cuelga de {item.Parent.Name}`) end
				for _, n in { item.CFrame:GetComponents() } do
					if n ~= n or math.abs(n) == math.huge then fail(`{f}: valor NaN o infinito en {item.Name}`) break end
				end
				local r, u, b = item.CFrame.RightVector, item.CFrame.UpVector, -item.CFrame.LookVector
				if math.abs(r:Cross(u):Dot(b) - 1) > 1e-3 or math.abs(r:Dot(u)) > 1e-3 then fail(`{f}: {item.Name} no es un giro puro`) end
			end
		end
		if seen ~= count - 1 then fail(`{f}: {seen} piezas de {count - 1}`) end
		frames[f] = row
	end
	if #bad > 0 then return bad, notes end -- sin datos sanos no se puede medir el resto

	-- Bucle: posición y velocidad
	local pop, kick = 0, 0
	for name in motors do
		local a, b = frames[0][name], frames[900][name]
		pop = math.max(pop, near(a, b), (a.Position - b.Position).Magnitude * 57)
		kick = math.max(kick, math.abs(near(frames[899][name], b) - near(a, frames[1][name])))
	end
	if pop > 0.01 then fail(string.format("el cuadro 900 se aparta %.3f grados del 0", pop)) end
	if kick > 0.5 then fail(string.format("tirón de %.2f grados por cuadro al cerrar el bucle", kick)) end

	local wrong, order = {}, {} -- junta los cuadros seguidos del mismo fallo en una sola línea
	local function spot(kind, f, amount)
		local w = wrong[kind]
		if not w then w = {} wrong[kind] = w table.insert(order, kind) end
		local last = w[#w]
		if last and f - last[2] <= 1 then last[2] = f last[3] = math.max(last[3], amount) else table.insert(w, { f, f, amount }) end
	end
	local function within(list, f) for _, w in list do if f > w[1] and f <= w[2] then return true end end return false end
	local body, worst, sunk, over, slid = {}, { 0 }, { 0 }, { 0 }, { 0 }
	local before, soles = nil, {}
	local chest = if joints.WS then "UpperTorso" else "Torso"
	for f = 0, 900 do
		for name, m in motors do m.Transform = frames[f][name] end
		Env.solve(model)
		local cf = model:FindFirstChild(chest).CFrame
		local pitch, yaw, roll = cf:ToEulerAnglesYXZ()
		local low = if joints.WS then model.LowerTorso.CFrame * V3.new(0, -0.2, 0) else cf * V3.new(0, -1, 0)
		body[f] = { yaw = yaw * DEG, pitch = -pitch * DEG, roll = roll * DEG, x = low.X, y = low.Y - 2, z = -low.Z }
		for channel, joint in joints do -- topes humanos, los mismos del juego
			local move = joint.turn * (joint.object.Transform - joint.object.Transform.Position) * joint.turn:Inverse()
			if channel ~= "RT" and not (not joints.WS and channel == "HD") then
				local held = Limits.hinge(channel, Limits.ball(channel, move))
				local extra = near(move, held)
				if extra > 1 then spot(`{joint.object.Name} pasa su tope (grados)`, f, extra) end
				if extra > over[1] then over = { extra, f, joint.object.Name } end
			end
		end
		if before then
			for name in motors do
				local spin = near(before[name], frames[f][name])
				if spin > 175 then fail(string.format("%d: %s gira %.0f grados en un cuadro: Roblox podría ir por el otro lado", f, name, spin)) end
				if not within(FAST, f) and spin > TOP then spot(`{name} gira demasiado en un cuadro fuera de un SNAP (grados)`, f, spin) end
				if not within(FAST, f) and spin > worst[1] then worst = { spin, f, name } end
				if within(STILL, f) and (spin > 0.02 or (before[name].Position - frames[f][name].Position).Magnitude > 1e-4) then fail(`{f}: {name} se mueve durante el hold`) end
			end
		end
		before = frames[f]
		for _, part in model:GetChildren() do
			if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
				local under = 0
				for _, c in corners(part) do under = math.max(under, -c.Y) end
				if under > sunk[1] then sunk = { under, f, part.Name } end
				if under > (if part.Name:find("Foot") then 0.2 else 0.3) then spot(`{part.Name} atraviesa el suelo (studs)`, f, under) end
			end
		end
		for _, name in if joints.WS then { "RightFoot", "LeftFoot" } else { "Right Leg", "Left Leg" } do
			local at, low2 = V3.zero, math.huge
			for _, c in corners(model:FindFirstChild(name)) do if c.Y < low2 - 1e-3 then low2, at = c.Y, c end end
			soles[name] = soles[name] or {}
			soles[name][f] = low2
			-- Un pie apoyado no patina, salvo en los derrapes y arrastres del guion.
			local spotAt = model:FindFirstChild(name).CFrame * V3.new(0, -model:FindFirstChild(name).Size.Y / 2, 0)
			local was = soles[name].at
			if was and low2 < 0.03 and soles[name][f - 1] < 0.03 and not within(SKID, f) then
				local move = spotAt - was
				move = V3.new(move.X, 0, move.Z).Magnitude
				if move > (if joints.WS then 0.07 else 0.15) then -- en R6, sin rodilla, la pierna roza al pasar bajo la cadera
				 spot(`{name} patina (studs por cuadro)`, f, move) end
			end
			soles[name].at = spotAt
		end
	end
	for _, kind in order do
		local parts = {}
		for _, w in wrong[kind] do table.insert(parts, string.format("%d-%d: %.2f", w[1], w[2], w[3])) end
		fail(kind .. "  " .. table.concat(parts, "; "))
	end
	for f = 0, 900 do -- al menos un pie en el suelo, menos en la esquiva y en el salto del remate
		local low = math.huge
		for _, list in soles do low = math.min(low, list[f]) end
		if low > 0.12 and not (f > 284 and f < 318) and not (f > 552 and f < 556) then fail(string.format("%d: los dos pies en el aire (%.2f)", f, low)) break end
	end

	-- Lo pedido, cuadro a cuadro
	for _, row in SPEC do
		for what, want in row[2] do
			local got = body[row[1]][what]
			if math.abs(got - want) > (if #what == 1 then 0.05 else 1) then fail(string.format("%d: %s es %.2f y se pidió %.2f", row[1], what, got, want)) end
		end
	end
	local back = body[153].z - body[216].z
	if math.abs(back - 0.6) > 0.05 then fail(string.format("153-216: retrocede %.2f y se pidió 0.60", back)) end
	local lo, hi = math.huge, -math.huge
	for f = 530, 550 do lo, hi = math.min(lo, body[f].yaw), math.max(hi, body[f].yaw) end
	if (hi - lo) / 2 < 1.6 or (hi - lo) / 2 > 2.6 then fail(string.format("510-552: vibra ±%.1f y se pidió ±2", (hi - lo) / 2)) end

	-- Solapamiento: en cada golpe el torso sale de 2 a 4 cuadros antes que el brazo y la cabeza
	local lead = {}
	local arms = { "R", "L", "R", "R" }
	for i, from in SNAPS do
		local function starts(name) -- primer cuadro en el que de verdad arranca
			for f = from + 1, LANDS[i] do if near(frames[f - 1][name], frames[f][name]) > 8 then return f end end
			return nil
		end
		local trunk = starts(if joints.WS then "LowerTorso" else "Torso") or starts(chest) or from + 1
		local arm = starts(motors[joints[arms[i] .. "A"].part.Name].Part1.Name)
		local gap = if arm then arm - trunk else -1
		table.insert(lead, gap)
		if gap < 2 or gap > 4 then fail(`golpe {i}: el brazo sale {gap} cuadros después del torso (se pidieron de 2 a 4)`) end
	end

	-- Marcadores de cada golpe
	for i, land in LANDS do
		local found = {}
		for _, m in marks do if m.f >= SNAPS[i] and m.f <= land + 8 then found[m.name] = found[m.name] or m.f end end
		for _, name in { "HitboxOn", "HitboxOff", "SFX", "CameraShake" } do if not found[name] then fail(`golpe {i}: falta {name}`) end end
		if found.HitboxOn and found.HitboxOff and not (found.HitboxOn <= land and found.HitboxOff > land) then fail(`golpe {i}: el contacto no cae dentro del hitbox`) end
	end
	table.insert(notes, string.format("bucle %.4f, tirón %.3f; giro mayor fuera de SNAP %.1f (%s, %d); tope articular %.1f; suelo %.2f; adelanto del torso %s; %d marcadores",
		pop, kick, worst[1], tostring(worst[3]), worst[2] or 0, over[1], sunk[1], table.concat(lead, "/"), #marks))
	return bad, notes
end

local files = if #process.args > 0 then process.args else { "animaciones/Battlegrounds15_R15.rbxm", "animaciones/Battlegrounds15_R6.rbxm" }
local failed = false
for _, path in files do
	local bad, notes = check(path)
	print(`{if #bad == 0 then "OK   " else "FALLA"} {path}`)
	for _, n in notes do print("      " .. n) end
	for i, b in bad do if i <= 25 then print("      - " .. b) end end
	failed = failed or #bad > 0
end
if failed then process.exit(1) end
