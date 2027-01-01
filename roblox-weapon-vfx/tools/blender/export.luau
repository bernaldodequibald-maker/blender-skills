-- lune run tools/blender/export <R6|R15> <salida.json>
-- Saca del juego todas las animaciones a 60 fps, como Motor6D.Transform, con sus tiempos.
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local Env = require("../../tests/env")
local V3, CF = Env.roblox.Vector3, Env.roblox.CFrame
local FPS = 60
Env.rig = process.args[1] or "R15"
local model = Env.newPlayer("Yo", V3.new(0, 3, 0)).Character
local Weapons = Env.require(Env.shared.Weapons)
local Ultimates = Env.require(Env.shared.Ultimates)
local Moves = Env.require(Env.client.Moves)
local Poser = Env.require(Env.client.Poser)

local function comps(cf)
	local o = { cf:GetComponents() }
	for i, n in o do o[i] = math.round(n * 1e5) / 1e5 end
	return o
end
local out = { rig = Env.rig, fps = FPS, joints = {}, clips = {} }
local motors = {}
for _, m in model:GetDescendants() do
	if m:IsA("Motor6D") then
		table.insert(motors, m)
		local s = m.Part1.Size
		table.insert(out.joints, { name = m.Name, parent = m.Part0.Name, part = m.Part1.Name, c0 = comps(m.C0), c1 = comps(m.C1), size = { s.X, s.Y, s.Z } })
	end
end
local function shot(frames, from)
	local row = {}
	for i, m in from or motors do row[i] = comps(m.Transform) end
	table.insert(frames, row)
end
local function mark(markers, name, t) table.insert(markers, { name = name, t = t }) end
local function clip(info) table.insert(out.clips, info) end

-- Una cadena de clips: cada uno sale de la postura en la que quedó el anterior.
-- parts: { { at, make(from) -> Clip } }. Las mezclas son las de MotionController.
local function chain(parts, dur)
	local rig, frames = Poser.rig(model), {}
	local n, clipNow, pose, from, began = 0, nil, nil, nil, 0
	for f = 0, math.ceil(dur * FPS) do
		local t = f / FPS
		while parts[n + 1] and parts[n + 1].at <= t + 1e-6 do
			n += 1
			local known = if clipNow and clipNow.planted then pose else nil
			local nextClip = parts[n].make(known)
			from = if clipNow and (not known or not nextClip.planted) then table.clone(rig.moves) else nil
			clipNow, began = nextClip, parts[n].at
		end
		pose = table.clone(clipNow.at(t - began))
		local alpha = math.clamp((t - began) / 0.1, 0, 1)
		Env.now += 1 / FPS -- el límite de giro de la muñeca usa este reloj
		local strike = clipNow.strike
		pose.SK = pose.SK or V3.new(0, if strike and t - began >= strike[1] and t - began <= strike[2] then 1 else 0, 0)
		Poser.apply(rig, pose, nil, nil, nil, from, alpha * alpha * (3 - 2 * alpha), nil, t)
		shot(frames)
	end
	return frames
end

local AWAY = V3.new(0, 0, 1)
local ALL = { "Espada", "Hacha", "Daga", "Lanza", "Guantes", "Guadaña", "Bate" }
for _, id in ALL do
	local steps = Weapons.List[id].steps
	local swings, reacts, markers, felt, hits, stops, at = {}, {}, {}, {}, {}, {}, 0
	for i, step in steps do
		local own = {}
		mark(own, "Golpe", step.windup) mark(own, "FinActivo", step.windup + step.active) mark(own, "Cancelable", step.cancel)
		local single = Moves.swing(id, i, nil)
		clip({ name = `{id}_{i}`, kind = "golpe", weapon = id, frames = chain({ { at = 0, make = function() return single end } }, single.dur),
			markers = own, active = { { step.windup, step.windup + step.active } }, hits = { step.windup }, cuts = {} })
		mark(markers, `Golpe{i}`, at + step.windup)
		table.insert(hits, at + step.windup)
		table.insert(stops, { at + step.windup, at + step.windup + step.active })
		table.insert(swings, { at = at, make = function(from) return Moves.swing(id, i, from) end })
		local when = at + step.windup + step.active * 0.4
		mark(felt, `Recibe{i}`, when)
		table.insert(reacts, { at = when, make = function(from) 
			local roll, line = math.rad(step.roll), Weapons.Profiles[step.profile].kind == "line"
			local side = if line then (if (i + 1) % 2 == 0 then 1 else -1) else -math.sign(math.cos(roll)) -- cara a cara: el corte le llega del revés
			return Moves.react(if step.pull then -AWAY else AWAY, side, step.finisher == true, step.stun, from, if line then 0 else -math.sin(roll), if i >= 3 then 2 else 1)
		 end })
		at += if i < #steps then step.cancel else 0
	end
	local ending = at + Moves.swing(id, 4, nil).dur
	local last = steps[4]
	local whole = ending + 0.75 -- hasta que la víctima se levanta
	clip({ name = `Combo_{id}`, kind = "combo", weapon = id, frames = chain(swings, whole), markers = markers, active = stops, hits = hits, cuts = {} })
	table.insert(reacts, 1, { at = 0, make = function() return Moves.react(AWAY, 1, false, 0, nil) end })
	local idle = Moves.swing(id, 1, nil)
	reacts[1].make = function() -- de pie hasta el primer golpe
		return { dur = 9, planted = true, at = function() return idle.at(0) end }
	end
	local struck = {}
	for _, m in felt do table.insert(struck, m.t) end
	clip({ name = `Combo_{id}_Victima`, kind = "combo", victim = true, frames = chain(reacts, whole), markers = felt, active = {}, hits = struck, cuts = {},
		push = { at = struck[4], stun = last.stun } })
end
do
	local function single(name, made, dur, marks, hits)
		clip({ name = name, kind = "extra", frames = chain({ { at = 0, make = function() return made end } }, dur), markers = marks, active = {}, hits = hits, cuts = {} })
	end
	local light = Weapons.List.Espada.steps[1].stun
	for name, side in { ReaccionDer = 1, ReaccionIzq = -1 } do
		local made = Moves.react(AWAY, side, false, light, nil)
		single(name, made, made.dur, { { name = "Recibe", t = 0 }, { name = "FinAturdido", t = light } }, { 0 })
	end
	local made = Moves.react(AWAY, 1, true, 1, nil)
	single("ReaccionRemate", made, made.dur, { { name = "Recibe", t = 0 }, { name = "FinAturdido", t = 1 } }, { 0 })
	single("Guardia", Moves.guard(nil), 1.6, {}, {})
	made = Moves.dash(V3.new(0, 0, -1))
	single("Dash", made, made.dur, {}, {})
	-- Carrera de las armas con `gait`, sobre el sitio: arranque, vuelta entera (en bucle) y frenada.
	local rigid = Env.rig == "R6"
	local stride = Moves.stride(16, rigid)
	local ahead = V3.new(0, 0, -1)
	for _, id in ALL do
		local build = Weapons.List[id].build
		local function run(t, age) return Moves.run((0.1 + t * 16 / stride) % 1, 16, ahead, age, true, rigid, build) end
		single(id .. "_Arranque", { dur = 0.4, planted = true, at = function(t) return run(t, t) end }, 0.4, {}, {})
		single(id .. "_Carrera", { dur = stride / 16, planted = true, at = function(t) return run(t, 9) end }, stride / 16, {}, {})
		made = Moves.brake(run(0, 9), ahead, "L", build)
		single(id .. "_Frenada", made, made.dur, {}, {})
	end
end

local scenes = {}
for _, list in { Ultimates.List, Ultimates.Skills } do
	for id, spec in list do table.insert(scenes, { id = id, spec = spec }) end
end
table.sort(scenes, function(a, b) return a.id < b.id end)
-- DEFINITIVAS: se reproducen fuera de este proyecto, sin reloj que se pare. Por eso aquí el hitstop va
-- dentro de la animación (cuadros parados, con la víctima temblando), atacante y víctima se simulan a la
-- vez y las cadenas de la guadaña salen como piezas sueltas colgadas del HumanoidRootPart.
local rival = Env.newPlayer("Rival", V3.new(0, 3, -6)).Character
rival.HumanoidRootPart.CFrame = CF.new(0, 3, -6, -1, 0, 0, 0, 1, 0, 0, 0, -1)
local theirs = {}
for i, m in motors do -- en el mismo orden que los del atacante
	for _, other in rival:GetDescendants() do
		if other:IsA("Motor6D") and other.Part1.Name == m.Part1.Name then theirs[i] = other end
	end
end
local function definitive(spec)
	local Chains = Env.require(Env.client.Chains)
	local stage = model.HumanoidRootPart.CFrame
	local actors = {}
	for i, body in { model, rival } do
		actors[i] = { model = body, root = body.HumanoidRootPart, keys = Poser.resolve(if i == 1 then spec.attacker else spec.victim, spec.snap),
			motion = Poser.motion(spec.snap), rig = Poser.rig(body), feet = Poser.feet(), frames = {}, motors = if i == 1 then motors else theirs }
		Env.solve(body)
	end
	local stops = {}
	for _, beat in spec.beats do
		local stop = beat.camera and beat.camera.hitstop or 0
		if stop > 0 then table.insert(stops, { at = beat.at, long = stop }) end
	end
	table.sort(stops, function(a, b) return a.at < b.at end)
	local ropes = if spec.chains then { set = Chains.take(spec.chains), names = {}, frames = {} } else nil
	if ropes then
		for _, side in { "L", "R" } do
			for i = 1, Chains.Links do table.insert(ropes.names, string.format("Cadena%s_%02d", side, i)) end
		end
	end
	local last = {}
	local function take(t, left, stop)
		for i, a in actors do
			local pose = Poser.live(a.motion, a.keys, t)
			last[i] = pose
			if left > 0 and i == 2 then -- el mismo temblor que UltimateController
				pose = table.clone(pose)
				local way = if math.floor((stop - left) * 60 / 2 + 1e-4) % 2 == 0 then 1 else -1
				local size = (0.1 + 0.9 * math.min(stop / 0.2, 1)) * 0.3 * math.clamp(left / stop, 0, 1) * way
				pose.PS += if pose.PS.Y > 0.3 then V3.new(0, size, 0) else V3.new(size, 0, 0)
			end
			local gaze = a.root.CFrame:PointToObjectSpace(actors[3 - i].root.CFrame * ((last[3 - i] or {}).PS or V3.zero))
			Poser.apply(a.rig, pose, nil, nil, a.motion.smear, nil, nil, a.feet, t, gaze)
			shot(a.frames, a.motors)
			Env.solve(a.model)
		end
		if ropes then
			local left6, right6 = model:FindFirstChild("Left Arm"), model:FindFirstChild("Right Arm")
			local palm = if left6 then left6.CFrame * V3.new(0, -0.9, 0) else model.LeftHand.Position
			-- El arma va rígida en la mano, como un Tool: la culata queda 2,4 studs por detrás.
			local heel = if right6 then right6.CFrame * V3.new(0, -0.9, 2.4) else model.RightHand.CFrame * V3.new(0, 0, 2.4)
			local torso = rival:FindFirstChild("UpperTorso") or rival.Torso
			Chains.update(ropes.set, t, stage, { L = palm, R = heel }, torso.CFrame, 0)
			local row = {}
			for _, side in { "L", "R" } do
				for _, part in ropes.set.ropes[side].parts do table.insert(row, comps(stage:Inverse() * part.CFrame)) end
			end
			table.insert(ropes.frames, row)
		end
	end
	local n = 1
	for f = 0, math.floor(spec.dur * FPS) do
		take(f / FPS, 0, 0)
		while stops[n] and stops[n].at + 0.017 <= f / FPS + 1e-6 do -- se para un cuadro después del contacto
			local frozen = math.round(stops[n].long * FPS)
			for k = 0, frozen - 1 do take(f / FPS, (frozen - k) / FPS, stops[n].long) end
			n += 1
		end
	end
	local final = #actors[1].frames - 1
	local function real(t) -- Ultimates.when, contando cuadros enteros
		local total = t
		for _, stop in stops do
			if stop.at + 0.017 < t then total += math.round(stop.long * FPS) / FPS end
		end
		return math.min(total, final / FPS)
	end
	for i, a in actors do
		local markers, hits = {}, {}
		for h, hit in spec.hits do
			mark(markers, `Golpe{h}`, real(hit.at))
			table.insert(hits, real(hit.at))
		end
		if i == 1 then
			for _, m in spec.marks or {} do mark(markers, m.name, real(m.at)) end
		end
		mark(markers, "Fin", final / FPS)
		local cuts = {}
		for _, key in a.keys do
			if key.cut then table.insert(cuts, real(key.t)) end
		end
		-- Dónde acaba el cuerpo respecto a su HumanoidRootPart: para dejarlo ahí al terminar.
		local ps, yaw = last[i].PS or V3.zero, math.rad((last[i].YW or V3.zero).Y)
		clip({ name = spec.id .. (if i == 2 then "_Victima" else ""), kind = "ulti", victim = i == 2, weapon = if i == 1 then spec.weapon else nil,
			frames = a.frames, markers = markers, active = {}, hits = hits, cuts = cuts, final = comps(CF.new(ps.X, 0, ps.Z) * CF.Angles(0, yaw, 0)),
			ropes = if i == 1 and ropes then { names = ropes.names, frames = ropes.frames } else nil })
	end
	if ropes then Chains.drop(ropes.set) end
end

for _, scene in scenes do
	local spec = scene.spec
	if scene.id:sub(1, 3) == "UL_" then
		definitive(spec)
		continue
	end
	for _, victim in { false, true } do
		local resolved = Poser.resolve(if victim then spec.victim else spec.attacker, spec.snap)
		local motion, rig, feet, frames = Poser.motion(spec.snap), Poser.rig(model), Poser.feet(), {}
		for f = 0, math.floor(spec.dur * FPS) do
			local t = f / FPS
			Poser.apply(rig, Poser.live(motion, resolved, t), nil, nil, motion.smear, nil, nil, feet, t)
			shot(frames)
		end
		local markers, hits, cuts = {}, {}, {}
		for i, hit in spec.hits do
			mark(markers, `Golpe{i}`, hit.at)
			table.insert(hits, hit.at)
		end
		if not victim then -- las fases de shared/Clip: WindupStart, Hold, Smear, Impact...
			for _, m in spec.marks or {} do mark(markers, m.name, math.min(m.at, math.floor(spec.dur * FPS) / FPS)) end
		end
		for _, key in resolved do
			if key.cut then table.insert(cuts, key.t) end
		end
		clip({ name = `{if Ultimates.Skills[spec.id] then "" else "Ulti_"}{spec.id}{if victim then "_Victima" else ""}`, kind = "ulti", victim = victim,
			weapon = if victim then nil elseif Ultimates.Skills[spec.id] then spec.weapon else "Espada", frames = frames, markers = markers, active = {}, hits = hits, cuts = cuts })
	end
end
fs.writeFile(process.args[2], serde.encode("json", out))
print(Env.rig, #out.clips, "animaciones")
