-- lune run tests/markers: prueba tools/combo_markers.luau sin Studio.
local fs, luau, process, roblox = require("@lune/fs"), require("@lune/luau"), require("@lune/process"), require("@lune/roblox")
local Instance, CFrame, Enum = roblox.Instance, roblox.CFrame, roblox.Enum
local Tool = luau.load(fs.readFile("tools/combo_markers.luau"), { environment = { Instance = Instance, Enum = Enum } })()
local failed = 0
local function check(name, ok) print((if ok then "  ok    " else "  FALLA ") .. name) if not ok then failed += 1 end end
-- keys: { { t, cadera°, brazo°, estilo? } }
local function sequence(keys)
	local seq = Instance.new("KeyframeSequence")
	seq.Loop, seq.Priority = false, Enum.AnimationPriority.Action
	for _, k in keys do
		local frame = Instance.new("Keyframe") frame.Time = k[1] frame.Parent = seq
		for i, name in { "Torso", "Right Arm" } do
			local pose = Instance.new("Pose")
			pose.Name, pose.Weight, pose.CFrame = name, 1, CFrame.Angles(0, math.rad(k[i + 1]), 0)
			pose.EasingStyle = Enum.PoseEasingStyle[k[4] or "Cubic"]
			pose.Parent = frame
		end
	end
	return seq
end
local times = Tool.times({ windup = 0.1, active = 0.12, recover = 0.16 })
local good = sequence({ { 0, 0, 0 }, { 0.05, -40, -10 }, { 0.08, 0, -60 }, { 0.12, 45, 60 }, { 0.2, 48, 63 }, { times.End, 0, 0 } })
Tool.mark(good, times)
Tool.mark(good, times) -- repetir no duplica
local seen, total = {}, 0
for _, k in good:GetChildren() do for _, m in k:GetChildren() do if m:IsA("KeyframeMarker") then seen[m.Name] = k.Time total += 1 end end end
check("10 marcadores, sin duplicar", total == 10)
check("pausa, latigazo y final del impacto en orden", seen.WindupStart < seen.Hold and seen.Hold < seen.Smear and seen.Smear < seen.HitboxOn and seen.ImpactEnd > seen.HitboxOff)
check("HitboxOn en el cuadro 6", math.abs(seen.HitboxOn - 0.1) < 1e-4)
local notes = Tool.audit(good, times)
check("una animación sana no da avisos", #notes == 0) for _, n in notes do print(n) end
local function has(seq, word) for _, n in Tool.audit(seq, times) do if n:find(word, 1, true) then return true end end return false end
check("brazo antes que cadera", has(sequence({ { 0, 0, 0 }, { 0.06, 2, 0 }, { 0.1, 5, 90 }, { 0.2, 80, 95 }, { times.End, 0, 0 } }), "arranca antes"))
check("sin hold", has(sequence({ { 0, 0, 0 }, { 0.08, -40, -60 }, { 0.12, 45, 60 }, { times.End, 0, 0 } }), "hold"))
check("Linear en el golpe", has(sequence({ { 0, 0, 0 }, { 0.08, -40, -60, "Linear" }, { 0.12, 45, 60 }, { times.End, 0, 0 } }), "Linear"))
check("giro ambiguo", has(sequence({ { 0, 0, 0 }, { 0.08, -40, -90 }, { 0.12, 45, 80 }, { times.End, 0, 0 } }), "150"))
check("duración distinta", has(sequence({ { 0, 0, 0 }, { 0.12, 45, 60 }, { 0.9, 0, 0 } }), "Duración"))
process.exit(failed)
