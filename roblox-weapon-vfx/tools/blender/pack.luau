-- lune run tools/blender/pack <salida de to_roblox.py> <Animaciones.rbxm>
-- Una KeyframeSequence por animación, en una carpeta. Las marcas llegan como KeyframeMarker.
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local Instance, CFrame, Enum = roblox.Instance, roblox.CFrame, roblox.Enum

local data = serde.decode("json", fs.readFile(process.args[1]))
local folder = Instance.new("Folder")
folder.Name = "Animaciones_" .. data.rig
table.sort(data.clips, function(a, b) return a.name < b.name end)
for _, clip in data.clips do
	local sequence = Instance.new("KeyframeSequence")
	sequence.Name = clip.name
	sequence.Loop = false
	sequence.Priority = Enum.AnimationPriority.Action
	local left = table.clone(clip.marks)
	for i, key in clip.keys do
		local frame = Instance.new("Keyframe")
		frame.Name, frame.Time = "Keyframe", key.t
		local root = Instance.new("Pose")
		root.Name, root.Weight, root.Parent = "HumanoidRootPart", 0, frame
		local poses = { HumanoidRootPart = root }
		for n, joint in data.joints do
			local pose = Instance.new("Pose")
			pose.Name, pose.Weight = joint.part, 1
			pose.CFrame = CFrame.new(table.unpack(key.cf[n]))
			pose.Parent = poses[joint.parent]
			poses[joint.part] = pose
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
fs.writeFile(process.args[2], roblox.serializeModel({ folder }))
print(folder.Name, #data.clips, "animaciones")
