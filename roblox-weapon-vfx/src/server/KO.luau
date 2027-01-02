--!strict
-- KO: el que pierde cae flojo y, si vuelve a jugar con el mismo personaje, se levanta.
-- Este paquete no tiene rondas, así que se maneja desde tu sistema, en el SERVIDOR:
--
--   character:SetAttribute("KO", true)    -- pierde la ronda
--   character:SetAttribute("KO", false)   -- empieza la siguiente
--
-- Si el personaje muere de verdad (vida 0) cae flojo igual, pero Roblox trae uno nuevo y ese no se
-- levanta del suelo. Para verlo levantarse, no lo dejes morir: déjale 1 de vida y pon KO.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Ragdoll = require(script.Parent.Ragdoll)
local Status = require(script.Parent.Status)

local KO = {}

KO.RiseTime = 1.2 -- lo que dura MotionController.rise
local FLIGHT = 0.3 -- margen para que el empujón del remate lo lance antes de sacarlo del combate

local down: { [Model]: boolean } = {}

-- De pie donde quedó la cadera, sobre el suelo y mirando hacia donde la animación lo deja tumbado igual.
local function standing(character: Model, root: BasePart, humanoid: Humanoid): (CFrame, boolean)
	local front = root.CFrame.LookVector.Y < 0
	local head = root.CFrame.UpVector * (if front then 1 else -1)
	local flat = Vector3.new(head.X, 0, head.Z)
	if flat.Magnitude < 0.1 then
		local look = root.CFrame.LookVector
		flat = Vector3.new(look.X, 0, look.Z)
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	params.RespectCanCollide = true
	local at = root.Position
	local floor = Workspace:Raycast(at + Vector3.new(0, 1, 0), Vector3.new(0, -12, 0), params)
	if floor then
		local legs = if humanoid.RigType == Enum.HumanoidRigType.R6 then 2 else humanoid.HipHeight
		at = Vector3.new(at.X, floor.Position.Y + legs + root.Size.Y / 2, at.Z)
	end
	return CFrame.lookAt(at, at + flat.Unit), front
end

local function drop(character: Model)
	if not down[character] or not character.Parent then
		return
	end
	if character:GetAttribute("InUltimate") then -- la escena lo tiene anclado: cae cuando acabe
		task.delay(0.05, drop, character)
		return
	end
	if Ragdoll.Enable(character) then
		Status.block(character, false)
		task.delay(FLIGHT, function()
			if down[character] then
				character:SetAttribute("InUltimate", true) -- ni pega ni recibe
			end
		end)
	end
end

function KO.down(character: Model)
	if not down[character] then
		for old in down do
			if not old.Parent then
				down[old] = nil
			end
		end
		down[character] = true
		drop(character)
	end
end

function KO.rise(character: Model)
	if not down[character] then
		return
	end
	down[character] = nil
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildWhichIsA("Humanoid")
	if not Ragdoll.active(character) or not root or not root:IsA("BasePart") or not humanoid or humanoid.Health <= 0 then
		return
	end
	local stand, front = standing(character, root, humanoid)
	character:PivotTo(stand * root.CFrame:ToObjectSpace(character:GetPivot())) -- el pivote puede no ser la raíz
	for _, part in character:GetDescendants() do
		if part:IsA("BasePart") then
			part.AssemblyLinearVelocity, part.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
		end
	end
	Ragdoll.Disable(character)
	character:SetAttribute("InUltimate", nil)
	Status.stun(character, KO.RiseTime, true) -- quieto y a salvo mientras se levanta
	character:SetAttribute("Rising", if front then "Front" else "Back")
	task.delay(KO.RiseTime, function()
		character:SetAttribute("Rising", nil)
	end)
end

function KO.watch(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid or not humanoid:IsA("Humanoid") then
		return
	end
	Ragdoll.prepare(character)
	humanoid.Died:Connect(function()
		KO.down(character)
	end)
	character:GetAttributeChangedSignal("KO"):Connect(function()
		if character:GetAttribute("KO") == true then
			KO.down(character)
		else
			KO.rise(character)
		end
	end)
end

function KO.start()
	local function joined(player: Player)
		player.CharacterAdded:Connect(KO.watch)
		if player.Character then
			KO.watch(player.Character)
		end
	end
	Players.PlayerAdded:Connect(joined)
	for _, player in Players:GetPlayers() do
		task.spawn(joined, player)
	end
end

return KO
