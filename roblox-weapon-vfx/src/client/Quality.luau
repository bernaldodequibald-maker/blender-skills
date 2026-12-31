--!strict
-- Calidad 1 (baja), 2 (media), 3 (alta). Automática por FPS, o fija con
-- Players.LocalPlayer:SetAttribute("VFXQuality", 1..3). 0 o nil = automática.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Quality = {}

Quality.MaxTimelines = { 5, 10, 18 } -- golpes ajenos simultáneos
Quality.CullDistance = { 90, 160, 240 }
Quality.PoolScale = { 0.4, 0.7, 1 }

local auto = if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then 2 else 3
local average = 1 / 60
local badFor, goodFor = 0, 0

RunService.Heartbeat:Connect(function(dt: number)
	average += (math.min(dt, 0.25) - average) * 0.05
	-- Baja rápido y sube despacio, para que no oscile.
	if average > 1 / 42 then
		badFor, goodFor = badFor + dt, 0
	elseif average < 1 / 55 then
		badFor, goodFor = 0, goodFor + dt
	else
		badFor, goodFor = 0, 0
	end
	if badFor > 1.5 and auto > 1 then
		auto, badFor = auto - 1, 0
	elseif goodFor > 12 and auto < 3 then
		auto, goodFor = auto + 1, 0
	end
end)

function Quality.level(): number
	local fixed = Players.LocalPlayer:GetAttribute("VFXQuality")
	if type(fixed) == "number" and fixed >= 1 and fixed <= 3 then
		return math.floor(fixed)
	end
	return auto
end

-- Tier efectivo de un golpe; 0 = no dibujar nada.
function Quality.tierFor(position: Vector3, involved: boolean): number
	local level = Quality.level()
	if involved then
		return level
	end
	local camera = workspace.CurrentCamera
	local distance = if camera then (camera.CFrame.Position - position).Magnitude else 0
	local cull = Quality.CullDistance[level]
	if distance > cull then
		return 0
	elseif distance > cull * 0.6 then
		return 1
	elseif distance > cull * 0.3 then
		return math.max(level - 1, 1)
	end
	return level
end

return Quality
