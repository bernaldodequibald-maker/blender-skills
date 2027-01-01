-- lune run tests/latigo [R6|R15] [parte del id] : ¿son de cartón los golpes de las ultis?
-- En cada golpe con peso, cuánto gira el pecho desde la carga hasta el impacto y cuánto se mueve
-- la pose entera (brazos y piernas respecto al cuerpo). Una figura rígida da casi cero.
local process = require("@lune/process")
local Env = require("./env")
local V3 = Env.roblox.Vector3
Env.rig = process.args[1] or "R15"
local R6 = Env.rig == "R6"
local CHEST = if R6 then "Torso" else "UpperTorso"
local TIPS = if R6 then { "Right Arm", "Left Arm", "Right Leg", "Left Leg" } else { "RightHand", "LeftHand", "RightFoot", "LeftFoot" }
local Ultimates = Env.require(Env.shared.Ultimates)
local Poser = Env.require(Env.client.Poser)
local model = Env.newPlayer("Yo", V3.new(0, 3, 0)).Character
local function angle(a, b)
	return math.deg(math.acos(math.clamp((a.RightVector:Dot(b.RightVector) + a.UpVector:Dot(b.UpVector) + a.LookVector:Dot(b.LookVector) - 1) / 2, -1, 1)))
end
local ids, failed, total, count, least = {}, 0, 0, 0, math.huge
for id in Ultimates.List do table.insert(ids, id) end
for id in Ultimates.Skills do if id:sub(1, 3) == "FK_" or id:sub(1, 3) == "UL_" then table.insert(ids, id) end end
table.sort(ids)
for _, id in ids do
	if not id:find(process.args[2] or "") then continue end
	local spec = Ultimates.get(id)
	local keys = Poser.resolve(spec.attacker, spec.snap)
	local motion, rig, feet, frames = Poser.motion(spec.snap), Poser.rig(model), Poser.feet(), {}
	for frame = 0, math.floor(spec.dur * 60) do
		local t = frame / 60
		Poser.apply(rig, Poser.live(motion, keys, t), nil, nil, motion.smear, nil, nil, feet, t)
		Env.solve(model)
		local chest = model[CHEST].CFrame
		local row = { chest = chest, tips = {} }
		for i, name in TIPS do row.tips[i] = chest:PointToObjectSpace(model[name].CFrame * V3.new(0, if R6 then -1 else 0, 0)) end
		frames[frame] = row
	end
	local line = {}
	for _, hit in spec.hits do
		if (hit.weight or hit.damage) < 3 or (id == "Escarcha" and hit.at > 3 and hit.at < 6) then continue end -- ráfagas y tornado
		if hit.against or hit.sweep then continue end -- lo da la piedra o ya se dio: contacto comprueba que toca
		if id == "CristalII" and hit.at > 6 or id == "EscarchaII" and hit.at > 3 then continue end -- la víctima cae sola; envaina
		local at = math.round(hit.at * 60)
		local turn, limbs = 0, 0
		for f = at - 14, at + 4 do
			local a, b = frames[f], frames[at + 4]
			if not a or not b then continue end
			turn = math.max(turn, angle(a.chest, b.chest))
			local sum = 0
			for i in TIPS do sum += (a.tips[i] - b.tips[i]).Magnitude end
			limbs = math.max(limbs, sum / #TIPS)
		end
		local ok = turn > 38 and limbs > 0.75
		if not ok then failed += 1 end
		total += turn count += 1 least = math.min(least, turn)
		table.insert(line, string.format("%s%.2fs %d° %.1f", if ok then "" else "FALLA ", hit.at, turn, limbs))
	end
	print(string.format("  %-12s %s", id, table.concat(line, " | ")))
end
print(string.format("\n%s: %d golpes, giro medio del pecho %d°, mínimo %d°. %s", Env.rig, count, total / count, least, if failed == 0 then "Todo en verde" else failed .. " fallos"))
process.exit(if failed == 0 then 0 else 1)
