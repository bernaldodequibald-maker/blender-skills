-- lune run tests/fluid [R6|R15] [parte del id] : las 12 ultis y las habilidades de los luchadores, cuadro a cuadro.
-- Nada se teletransporta (salvo en un corte de cámara), nada gira de golpe y los pies no patinan.
local process = require("@lune/process")
local Env = require("./env")
local V3 = Env.roblox.Vector3
Env.rig = process.args[1] or "R15"
local R6 = Env.rig == "R6"
local TORSO, FEET = if R6 then "Torso" else "UpperTorso", if R6 then { "Right Leg", "Left Leg" } else { "RightFoot", "LeftFoot" }
local SOLE = V3.new(0, if R6 then -1 else 0, 0)
local Ultimates = Env.require(Env.shared.Ultimates)
local Poser = Env.require(Env.client.Poser)
local model = Env.newPlayer("Yo", V3.new(0, 3, 0)).Character
local failed = 0
local scenes = {}
for _, list in { Ultimates.List, Ultimates.Skills } do
	for id, spec in list do if id:find(process.args[2] or "") then table.insert(scenes, { id = id, spec = spec }) end end
end
table.sort(scenes, function(a, b) return a.id < b.id end)
local function low(cf) -- altura de la suela
	local size = model[FEET[1]].Size
	return cf.Position.Y - (math.abs(cf.RightVector.Y) * size.X + math.abs(cf.UpVector.Y) * size.Y + math.abs(cf.LookVector.Y) * size.Z) / 2
end
for _, scene in scenes do
	for who, keys in { atacante = scene.spec.attacker, ["víctima"] = scene.spec.victim } do
		local resolved = Poser.resolve(keys, scene.spec.snap)
		local motion, rig, feet = Poser.motion(scene.spec.snap), Poser.rig(model), Poser.feet()
		local fastest, turn, turnAt, skid, prev = 0, 0, 0, 0, nil
		for frame = 0, math.floor(scene.spec.dur * 60) do
			local t = frame / 60
			Poser.apply(rig, Poser.live(motion, resolved, t), nil, nil, motion.smear, nil, nil, feet, t)
			Env.solve(model)
			local now = { torso = model[TORSO].CFrame, model[FEET[1]].CFrame, model[FEET[2]].CFrame }
			local cut = false
			for _, key in resolved do cut = cut or (key.cut and key.t > t - 1 / 60 - 1e-6 and key.t <= t + 1e-6) end
			if prev and not cut then
				local a, b = prev.torso, now.torso
				fastest = math.max(fastest, (b.Position - a.Position).Magnitude)
				local was = turn
				turn = math.max(turn, math.deg(math.acos(math.clamp((a.RightVector:Dot(b.RightVector) + a.UpVector:Dot(b.UpVector) + a.LookVector:Dot(b.LookVector) - 1) / 2, -1, 1))))
				if turn > was then turnAt = t end
				-- Cargar a toda velocidad o ir arrastrado por el suelo son derrapes a propósito.
				local slide = V3.new(b.Position.X - a.Position.X, 0, b.Position.Z - a.Position.Z).Magnitude * 60
				for i = 1, 2 do
					local moved = now[i] * SOLE - prev[i] * SOLE
					if slide < 22 and b.UpVector.Y > 0.6 and math.max(low(now[i]), low(prev[i])) < 0.08 then skid += V3.new(moved.X, 0, moved.Z).Magnitude end
				end
			end
			prev = now
		end
		local ok = fastest < 6 and turn < 72 and skid < (if R6 then 8 else 4) -- la pierna de R6 no dobla: en una estocada larga pivota sobre la punta
		if not ok then failed += 1 end
		print(string.format("  %s %-12s %-8s %.1f studs/cuadro, giro %d° (en %.2f s), patina %.1f studs", if ok then "ok   " else "FALLA", scene.id, who, fastest, turn, turnAt, skid))
	end
end
print(if failed == 0 then "\nTodo en verde" else `\n{failed} fallos`)
process.exit(if failed == 0 then 0 else 1)
