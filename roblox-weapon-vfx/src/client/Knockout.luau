--!strict
-- Lado cliente del KO. Mientras el cuerpo va suelto nadie le escribe la pose; cuando el servidor lo
-- recompone, lo levanta. Los atributos Ragdoll y Rising los pone server/KO.

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local MotionController = require(script.Parent.MotionController)

local Knockout = {}

local loose: { [Model]: boolean } = {}

local function watch(item: Instance)
	if not item:IsA("Model") then
		return
	end
	local model: Model = item
	local function limp()
		loose[model] = if model:GetAttribute("Ragdoll") then true else nil
		local humanoid = model:FindFirstChildWhichIsA("Humanoid")
		local animator = humanoid and humanoid:FindFirstChildWhichIsA("Animator")
		if loose[model] and animator then
			for _, track in animator:GetPlayingAnimationTracks() do
				track:Stop(0)
			end
		end
	end
	model:GetAttributeChangedSignal("Ragdoll"):Connect(limp)
	model:GetAttributeChangedSignal("Rising"):Connect(function()
		local way = model:GetAttribute("Rising")
		if way then
			loose[model] = nil
			MotionController.rise(model, way == "Front")
		end
	end)
	limp()
end

function Knockout.start()
	Workspace.ChildAdded:Connect(watch)
	for _, item in Workspace:GetChildren() do
		watch(item)
	end
	-- Va antes que PreSimulation: la reacción al último golpe puede llegar después del KO.
	RunService.PreRender:Connect(function()
		for model in loose do
			if model.Parent then
				MotionController.stop(model, true)
			else
				loose[model] = nil
			end
		end
	end)
end

return Knockout
