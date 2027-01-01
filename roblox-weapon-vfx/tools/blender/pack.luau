-- lune run tools/blender/pack <salida de to_roblox.py> <Animaciones.rbxm> [prefijo]
-- Con prefijo (UL_) solo salen esas.
-- Una KeyframeSequence por animación, en una carpeta. Las marcas llegan como KeyframeMarker.
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local Instance, CFrame, Enum = roblox.Instance, roblox.CFrame, roblox.Enum

local data = serde.decode("json", fs.readFile(process.args[1]))
local folder = Instance.new("Folder")
local only = process.args[3]
folder.Name = (if only then "Ultis_" else "Animaciones_") .. data.rig
if only then
	local kept = {}
	for _, clip in data.clips do
		if clip.name:sub(1, #only) == only then table.insert(kept, clip) end
	end
	data.clips = kept
end
table.sort(data.clips, function(a, b) return a.name < b.name end)
for _, clip in data.clips do
	local sequence = Instance.new("KeyframeSequence")
	sequence.Name = clip.name
	sequence.Loop = false
	sequence.Priority = Enum.AnimationPriority.Action
	if clip.final then -- dónde acaba el cuerpo respecto al HumanoidRootPart con el que empezó
		sequence:SetAttribute("Final", CFrame.new(table.unpack(clip.final)))
	end
	local left = table.clone(clip.marks)
	for i, key in clip.keys do
		local frame = Instance.new("Keyframe")
		frame.Name, frame.Time = "Keyframe", key.t
		local root = Instance.new("Pose")
		root.Name, root.Weight, root.Parent = "HumanoidRootPart", 0, frame
		local poses = { HumanoidRootPart = root }
		for n, joint in if #key.cf > 0 then data.joints else {} do
			local pose = Instance.new("Pose")
			pose.Name, pose.Weight = joint.part, 1
			pose.CFrame = CFrame.new(table.unpack(key.cf[n]))
			pose.Parent = poses[joint.parent]
			poses[joint.part] = pose
		end
		for n, name in if key.ropes then clip.ropes else {} do
			local pose = Instance.new("Pose")
			pose.Name, pose.Weight = name, 1
			pose.CFrame = CFrame.new(table.unpack(key.ropes[n]))
			pose.Parent = root
		end
		for m = #left, 1, -1 do
			if left[m].frame / data.fps <= key.t + 1e-4 then
				local marker = Instance.new("KeyframeMarker")
				marker.Name, marker.Value, marker.Parent = left[m].name, "", frame
				table.remove(left, m)
			end
		end
		frame.Parent = sequence
	end
	assert(#left == 0, clip.name .. ": hay marcas fuera de la animación")
	sequence.Parent = folder
end
if only == "UL_" then -- con las ultis va su módulo de ayuda, con los finales ya escritos
	local lines = {}
	for _, clip in data.clips do
		local v = CFrame.new(table.unpack(clip.final))
		local _, yaw = v:ToEulerAnglesYXZ()
		table.insert(lines, string.format('\t["%s"] = CFrame.new(%.2f, 0, %.2f) * CFrame.Angles(0, %.3f, 0),', clip.name, v.X, v.Z, yaw))
	end
	local source = fs.readFile("tools/blender/UltiAnim.luau")
	local a, b = source:find("{} --FINALES--", 1, true)
	local helper = Instance.new("ModuleScript")
	helper.Name = "UltiAnim"
	helper.Source = source:sub(1, a - 1) .. "{\n" .. table.concat(lines, "\n") .. "\n}" .. source:sub(b + 1)
	helper.Parent = folder
end
fs.writeFile(process.args[2], roblox.serializeModel({ folder }))
print(folder.Name, #data.clips, "animaciones")
