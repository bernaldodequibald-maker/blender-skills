--!strict
-- Único sitio que toca las articulaciones del personaje. Da igual que sean Motor6D (rigs propios y
-- de antes) o AnimationConstraint (todos los R15 del motor desde el 18 de febrero de 2027): si Roblox
-- cambia algo, se arregla aquí y en ningún otro archivo.
--   * Solo se escribe Transform, siempre en PreSimulation. El motor no lo guarda: el estado es nuestro.
--   * C0 y C1 (o sus Attachment) solo se leen; Roblox los usa para adaptar la animación al avatar.

local Joints = {}

-- Canal -> nombre de la articulación en R6 y en R15.
Joints.Names = {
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
} :: { [string]: { string } }

export type Joint = { object: any, turn: CFrame, pivot: Vector3, c0: CFrame, c1: CFrame, part: BasePart?, last: CFrame?, rest: CFrame }

function Joints.find(model: Model): { [string]: Joint }
	local joints: { [string]: Joint } = {}
	for _, item in model:GetDescendants() do
		local isMotor = item:IsA("Motor6D")
		if not isMotor and item.ClassName ~= "AnimationConstraint" then
			continue
		end
		for channel, names in Joints.Names do
			if item.Name ~= names[1] and item.Name ~= names[2] then
				continue
			end
			local object = item :: any
			if not isMotor and not (object.Attachment0 and object.Attachment1) then
				continue -- a medio cargar
			end
			if joints[channel] and isMotor then
				continue -- durante el cambio pueden convivir las dos: manda la nueva
			end
			local c0: CFrame = if isMotor then object.C0 else object.Attachment0.CFrame
			local c1: CFrame = if isMotor then object.C1 else object.Attachment1.CFrame
			joints[channel] = {
				object = object, turn = c0 - c0.Position, pivot = c0.Position, c0 = c0, c1 = c1,
				part = if isMotor then object.Part1 else object.Attachment1.Parent, last = nil, rest = CFrame.new(),
			}
		end
	end
	return joints
end

-- `move` va en los ejes del cuerpo; el Transform vive en los de C0 (en R6 están girados).
-- weight mezcla con lo que haya puesto el Animator en este cuadro.
function Joints.write(joint: Joint, move: CFrame, weight: number)
	local mine = joint.turn:Inverse() * move * joint.turn
	if weight < 1 then
		local current: CFrame = joint.object.Transform
		if current ~= joint.last then
			joint.rest = current -- lo escribió el Animator en este cuadro
		end
		mine = joint.rest:Lerp(mine, weight)
	end
	joint.object.Transform = mine
	joint.last = joint.object.Transform
end

function Joints.release(joints: { [string]: Joint })
	for _, joint in joints do
		joint.object.Transform = CFrame.new()
	end
end

-- Como release, pero sin pasar por la pose de fábrica: devuelve lo último que puso el Animator.
function Joints.yield(joints: { [string]: Joint })
	for _, joint in joints do
		joint.object.Transform = if joint.object.Transform == joint.last then joint.rest else joint.object.Transform
	end
end

-- Roblox deja de evaluar a los personajes lejanos: la capa por código se salta esos cuadros.
function Joints.throttled(model: Model): boolean
	local animator = model:FindFirstChildWhichIsA("Animator", true)
	local ok, slow = pcall(function()
		return (animator :: any).EvaluationThrottled
	end)
	return ok and slow == true
end

return Joints
