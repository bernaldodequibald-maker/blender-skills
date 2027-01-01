-- lune run tests/articulaciones : la misma escena da la misma pose con Motor6D y con AnimationConstraint,
-- las articulaciones que llevan todos los R15 del motor desde el 18 de febrero de 2027.
local process = require("@lune/process")
local Env = require("./env")
local Instance, V3 = Env.roblox.Instance, Env.roblox.Vector3
Env.rig = "R15"
local Ultimates, Poser, Joints = Env.require(Env.shared.Ultimates), Env.require(Env.client.Poser), Env.require(Env.client.Joints)
local old, new = Env.newPlayer("Motor", V3.new(0, 3, 0)).Character, Env.newPlayer("Nuevo", V3.new(0, 3, 0)).Character
for _, motor in new:GetDescendants() do
	if motor:IsA("Motor6D") then
		local joint = Instance.new("AnimationConstraint")
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.CFrame, a1.CFrame, a0.Parent, a1.Parent = motor.C0, motor.C1, motor.Part0, motor.Part1
		joint.Name, joint.Attachment0, joint.Attachment1 = motor.Name, a0, a1
		joint.Transform = Env.roblox.CFrame.new()
		joint.Parent = motor.Part1
		motor:Destroy()
	end
end
local failed = 0
local function check(name, ok) print((if ok then "  ok    " else "  FALLA ") .. name) if not ok then failed += 1 end end
local found = 0
for _ in Joints.find(new) do found += 1 end
check("encuentra las 15 articulaciones nuevas", found == 15)
for _, id in { "FK_Espada", "FK_Guantes" } do
	local spec = Ultimates.get(id)
	local function play(model)
		local keys = Poser.resolve(spec.attacker, spec.snap)
		local motion, rig, feet, out = Poser.motion(spec.snap), Poser.rig(model), Poser.feet(), {}
		for frame = 0, math.floor(spec.dur * 60) do
			local t = frame / 60
			Poser.apply(rig, Poser.live(motion, keys, t), nil, nil, motion.smear, nil, nil, feet, t)
			for channel, joint in rig.joints do out[channel .. frame] = joint.object.Transform end
		end
		return out
	end
	local a, b, worst = play(old), play(new), 0
	for key, cf in a do
		worst = math.max(worst, (cf.Position - b[key].Position).Magnitude, (cf.LookVector - b[key].LookVector).Magnitude, (cf.UpVector - b[key].UpVector).Magnitude)
	end
	check(string.format("%s idéntica en las dos (diferencia %.5f)", id, worst), worst < 1e-3)
end
print(if failed == 0 then "Todo en verde" else failed .. " fallos")
process.exit(if failed == 0 then 0 else 1)
