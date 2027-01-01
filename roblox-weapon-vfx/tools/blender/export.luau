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
local function shot(frames)
	local row = {}
	for i, m in motors do row[i] = comps(m.Transform) end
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
for _, scene in scenes do
	local spec = scene.spec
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
