--!strict
-- Anima personajes desde datos, sin subir animaciones: escribe Motor6D.Transform después
-- del Animator. Vale para R6 y R15. Es solo visual: el HumanoidRootPart no se mueve, así
-- que "volar" en una ulti no cambia la posición real de nadie.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Types = require(ReplicatedStorage:WaitForChild("CombatVFX"):WaitForChild("Types"))

local Poser = {}

-- Canal -> nombre de la articulación en R6 y en R15.
local JOINTS: { [string]: { string } } = {
	RT = { "RootJoint", "Root" },
	HD = { "Neck", "Neck" },
	RA = { "Right Shoulder", "RightShoulder" },
	LA = { "Left Shoulder", "LeftShoulder" },
	RL = { "Right Hip", "RightHip" },
	LL = { "Left Hip", "LeftHip" },
	RE = { "RightElbow", "RightElbow" }, -- solo R15
	LE = { "LeftElbow", "LeftElbow" },
	RK = { "RightKnee", "RightKnee" },
	LK = { "LeftKnee", "LeftKnee" },
	WS = { "Waist", "Waist" },
	RW = { "RightWrist", "RightWrist" },
	LW = { "LeftWrist", "LeftWrist" },
	RF = { "RightAnkle", "RightAnkle" },
	LF = { "LeftAnkle", "LeftAnkle" },
}
-- En R6 no hay codo ni rodilla: el miembro entero gira la mitad y apunta donde iría la mano.
local BEND: { [string]: string } = { RA = "RE", LA = "LE", RL = "RK", LL = "LK" }
local DEG = math.pi / 180

export type Pose = { [string]: Vector3 }
type Joint = { object: any, turn: CFrame, pivot: Vector3 }
export type Rig = { [string]: Joint }

function Poser.rig(model: Model): Rig
	local rig: Rig = {}
	for _, item in model:GetDescendants() do
		local isMotor = item:IsA("Motor6D")
		if not isMotor and item.ClassName ~= "AnimationConstraint" then
			continue
		end
		for channel, names in JOINTS do
			if item.Name == names[1] or item.Name == names[2] then
				local object = item :: any
				local base: CFrame = if isMotor then object.C0 else object.Attachment0.CFrame
				rig[channel] = { object = object, turn = base - base.Position, pivot = base.Position }
			end
		end
	end
	return rig
end

-- Los canales que faltan en un keyframe heredan el valor del anterior.
function Poser.resolve(keys: { Types.PoseKey }): { Types.PoseKey }
	local out = {}
	local last: Pose = {}
	for i, key in keys do
		local pose = table.clone(last)
		for channel, value in key.pose do
			pose[channel] = value
		end
		out[i] = { t = key.t, pose = pose, ease = key.ease }
		last = pose
	end
	return out
end

local EASE: { [string]: { any } } = {
	Out = { Enum.EasingStyle.Quart, Enum.EasingDirection.Out },
	In = { Enum.EasingStyle.Quad, Enum.EasingDirection.In },
	InOut = { Enum.EasingStyle.Sine, Enum.EasingDirection.InOut },
	Linear = { Enum.EasingStyle.Linear, Enum.EasingDirection.Out },
	Back = { Enum.EasingStyle.Back, Enum.EasingDirection.Out }, -- se pasa y vuelve: golpes con peso
}

function Poser.ease(name: string?, alpha: number): number
	if name == "Hold" then
		return 0
	end
	local e = EASE[name or "InOut"]
	return TweenService:GetValue(math.clamp(alpha, 0, 1), e[1], e[2])
end

-- `keys` ya resueltos. El ease de un keyframe es el del tramo que LLEGA a él.
function Poser.sample(keys: { Types.PoseKey }, t: number): Pose
	local a = keys[1]
	for i = 2, #keys do
		local b = keys[i]
		if t < b.t then
			local k = Poser.ease(b.ease, (t - a.t) / (b.t - a.t))
			local pose: Pose = {}
			for channel, value in b.pose do
				pose[channel] = (a.pose[channel] or Vector3.zero):Lerp(value, k)
			end
			return pose
		end
		a = b
	end
	return a.pose
end

function Poser.apply(rig: Rig, pose: Pose)
	for channel, joint in rig do
		local r = pose[channel] or Vector3.zero
		local move = CFrame.Angles(r.X * DEG, r.Y * DEG, r.Z * DEG)
		local shift = pose.PS :: Vector3?
		local bend = BEND[channel]
		if bend and not rig[bend] then
			move *= CFrame.Angles((pose[bend] or Vector3.zero).X * DEG / 2, 0, 0)
		end
		if channel == "RT" and shift then
			-- YW gira el cuerpo entero antes de inclinarlo: sirve para correr en cualquier dirección.
			move = CFrame.new(shift) * CFrame.Angles(0, (pose.YW or Vector3.zero).Y * DEG, 0) * move
			-- El giro es sobre el centro del cuerpo. En R15 la articulación está en la cadera.
			move = CFrame.new(-joint.pivot) * move * CFrame.new(joint.pivot)
		end
		-- El Transform vive en los ejes de C0 (en R6 están girados): se cambia de base.
		joint.object.Transform = joint.turn:Inverse() * move * joint.turn
	end
end

function Poser.release(rig: Rig)
	for _, joint in rig do
		joint.object.Transform = CFrame.new()
	end
end

return Poser
