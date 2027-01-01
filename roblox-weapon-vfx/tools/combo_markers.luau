--!nocheck
-- MARCADORES Y AUDITORÍA DE UN GOLPE (barra de comandos de Studio).
-- 1. Selecciona el KeyframeSequence del golpe (dentro de AnimSaves).
-- 2. Cambia ARMA y GOLPE aquí abajo, pega el archivo entero y pulsa Enter.
-- 3. Lee la salida, corrige y publica de nuevo: los marcadores solo valen al publicar.
-- Los tiempos salen de CombatVFX.Weapons, la misma tabla que usa el servidor. Las poses no se tocan;
-- los marcadores con estos mismos nombres se borran y se vuelven a poner.
local ARMA, GOLPE = "Espada", 1

local Tool = {}
local FPS = 60
local NAMES = { "WindupStart", "Hold", "SFX", "WindupEnd", "Smear", "HitboxOn", "HitboxOff", "ImpactEnd", "CancelOpen", "End" }

local function snap(t) return math.floor(t * FPS + 0.5) / FPS end

function Tool.times(step)
	local on = step.windup
	local off = on + step.active
	return {
		WindupStart = 0,
		Hold = snap(math.max(on - 2.6 / FPS - (step.hold or on * 0.25), on * 0.48)), -- empieza la pausa de la carga
		Smear = snap(math.max(on - 1 / FPS, 0)), -- el cuadro más rápido: aquí va el estirón del brazo
		ImpactEnd = snap(off + 1 / FPS),
		SFX = snap(math.max(on - 0.033, 0)), -- el silbido va 2 cuadros antes del filo
		WindupEnd = snap(on * 0.8),
		HitboxOn = snap(on), -- mismo instante que el tajo visual
		HitboxOff = snap(off),
		CancelOpen = snap(step.cancel or off + step.recover * 0.3),
		End = snap(off + step.recover),
	}
end

local function keyframes(seq)
	local list = {}
	for _, k in seq:GetChildren() do
		if k:IsA("Keyframe") then table.insert(list, k) end
	end
	table.sort(list, function(a, b) return a.Time < b.Time end)
	return list
end

-- Pone cada marcador en el keyframe que ya haya en ese cuadro, o crea uno sin poses.
function Tool.mark(seq, times)
	for _, k in keyframes(seq) do
		for _, m in k:GetChildren() do
			if m:IsA("KeyframeMarker") and table.find(NAMES, m.Name) then m:Destroy() end
		end
	end
	for _, name in NAMES do
		local at, home = times[name], nil
		for _, k in keyframes(seq) do
			if math.abs(k.Time - at) < 0.5 / FPS then home = k break end
		end
		if not home then
			home = Instance.new("Keyframe")
			home.Name, home.Time = name, at
			home.Parent = seq
		elseif home.Name == "Keyframe" then
			home.Name = name
		end
		local marker = Instance.new("KeyframeMarker")
		marker.Name = name
		marker.Parent = home
	end
end

-- { [parte] = { { t, cf, estilo } } }, solo con las poses que cuentan.
local function channels(seq)
	local out = {}
	for _, k in keyframes(seq) do
		for _, p in k:GetDescendants() do
			if p:IsA("Pose") and p.Weight > 0 then
				out[p.Name] = out[p.Name] or {}
				table.insert(out[p.Name], { t = k.Time, cf = p.CFrame, style = p.EasingStyle.Name })
			end
		end
	end
	return out
end

local function degrees(a, b)
	local _, angle = (a:Inverse() * b):ToAxisAngle()
	return math.deg(math.abs(angle))
end

-- Mayor velocidad angular de la parte entre from y to: (cuándo empieza ese tramo, grados/s)
local function fastest(list, from, to)
	local best, at = 0, nil
	for i = 2, #(list or {}) do
		local a, b = list[i - 1], list[i]
		if b.t > from and a.t < to and b.t > a.t then
			local speed = degrees(a.cf, b.cf) / (b.t - a.t)
			if speed > best then best, at = speed, a.t end
		end
	end
	return at, best
end

function Tool.audit(seq, times)
	local notes, list, parts = {}, keyframes(seq), channels(seq)
	local function note(text) table.insert(notes, text) end
	if #list == 0 then return { "La secuencia no tiene keyframes." } end
	local last = 0
	for _, poses in parts do last = math.max(last, poses[#poses].t) end
	if math.abs(last - times.End) > 1.5 / FPS then
		note(`Duración: las poses acaban en {string.format("%.3f", last)} s y el golpe dura {string.format("%.3f", times.End)} s. Ajusta las claves o el servidor y el cuerpo irán por separado.`)
	end
	if seq.Loop then note("Loop está activado: un golpe no se repite.") end
	if seq.Priority.Name == "Core" or seq.Priority.Name == "Idle" or seq.Priority.Name == "Movement" then
		note(`Prioridad {seq.Priority.Name}: caminar la taparía. Usa Action.`)
	end
	-- Cadera/torso antes que el brazo.
	local hip = parts.LowerTorso or parts.Torso
	local arm, armAt = nil, nil
	for _, name in { "RightUpperArm", "Right Arm", "LeftUpperArm", "Left Arm" } do
		local at, speed = fastest(parts[name], times.WindupEnd - 0.05, times.HitboxOff)
		if at and (not arm or speed > arm) then arm, armAt = speed, at end
	end
	local hipAt, hipSpeed = fastest(hip, times.WindupEnd - 0.1, times.HitboxOff)
	if not hipAt or hipSpeed < 30 then
		note("La cadera/torso casi no gira en el golpe: el brazo pega solo.")
	elseif armAt and armAt < hipAt - 1e-3 then
		note(`El brazo arranca antes ({string.format("%.3f", armAt)} s) que la cadera ({string.format("%.3f", hipAt)} s). Adelanta la cadera 1 o 2 cuadros.`)
	end
	-- Hold: tras HitboxOn, algún tramo de 3 cuadros o más con el brazo casi quieto.
	local held, checked = false, false
	for _, name in { "RightUpperArm", "Right Arm", "LeftUpperArm", "Left Arm" } do
		local poses = parts[name] or {}
		for i = 2, #poses do
			local a, b = poses[i - 1], poses[i]
			if a.t >= times.HitboxOn - 1e-3 then
				checked = true
				if b.t - a.t >= 2.5 / FPS and degrees(a.cf, b.cf) < 8 then held = true end
			end
		end
	end
	if checked and not held then note("No hay hold tras el impacto: repite la pose de golpe 3 cuadros o más antes de recuperar.") end
	-- Easing del tramo que lleva al impacto y giros ambiguos.
	local linear, wide = {}, {}
	for name, poses in parts do
		for i = 2, #poses do
			local a, b = poses[i - 1], poses[i]
			local turn = degrees(a.cf, b.cf)
			if a.style == "Linear" and turn > 25 and a.t < times.HitboxOff and b.t > times.WindupEnd then linear[name] = true end
			if turn > 150 then wide[name] = true end
		end
	end
	local function names(set)
		local flat = {}
		for name in set do table.insert(flat, name) end
		table.sort(flat)
		return table.concat(flat, ", ")
	end
	if next(linear) then note(`Easing Linear en el golpe: {names(linear)}. Usa Cubic (In hacia el impacto).`) end
	if next(wide) then note(`Más de 150° entre dos claves: {names(wide)}. Pon una clave intermedia o girará por el lado contrario.`) end
	return notes
end

if game then
	local seq = game:GetService("Selection"):Get()[1]
	assert(seq and seq:IsA("KeyframeSequence"), "Selecciona un KeyframeSequence")
	local Weapons = require(game:GetService("ReplicatedStorage").CombatVFX.Weapons)
	local step = assert(Weapons.List[ARMA] and Weapons.List[ARMA].steps[GOLPE], "Arma o golpe desconocido")
	local times = Tool.times(step)
	local history = game:GetService("ChangeHistoryService")
	local record = history:TryBeginRecording("Marcadores de combo")
	Tool.mark(seq, times)
	if record then history:FinishRecording(record, Enum.FinishRecordingOperation.Commit) end
	for _, name in NAMES do print(string.format("%-11s %.3f s  (cuadro %d)", name, times[name], math.floor(times[name] * FPS + 0.5))) end
	local notes = Tool.audit(seq, times)
	for _, text in notes do warn(text) end
	if #notes == 0 then print("Sin avisos.") end
end

return Tool
