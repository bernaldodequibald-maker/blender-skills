--!strict
-- KO: el que pierde cae flojo y, si vuelve a jugar con el mismo personaje, se levanta.
-- Este paquete no tiene rondas, así que se maneja desde tu sistema, en el SERVIDOR:
--
--   character:SetAttribute("KO", true)    -- pierde la ronda
--   character:SetAttribute("KO", false)   -- empieza la siguiente
--
-- El golpe de este combate que lo mataría lo deja con 1 de vida y pone KO él solo: escucha ese atributo
-- para saber quién perdió. Otras muertes (caídas al vacío, tu propio daño) siguen siendo muertes.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Ragdoll = require(script.Parent.Ragdoll)
local Status = require(script.Parent.Status)

local KO = {}

KO.RiseTime = 1.2 -- lo que dura MotionController.rise
-- Si nadie lo levanta en estos segundos, se levanta solo. Con rondas, ponlo a nil y mandas tú.
KO.AutoRise = 5 :: number?
-- Muerte de la skin: si pones una función aquí, se llama cuando el cuerpo lleva LimpTime segundos flojo.
-- Ella lo deshace y lo esconde, y tú lo vuelves a mostrar en la ronda siguiente, antes de quitarle el KO:
-- ese personaje aparece de pie, sin levantarse del suelo.
KO.Fade = nil :: ((character: Model) -> ())?
KO.LimpTime = 1.2
local FLIGHT = 0.3 -- margen para que el empujón del remate lo lance antes de sacarlo del combate

local down: { [Model]: { faded: boolean? } } = {} -- una marca distinta por KO, para que un temporizador viejo no toque el siguiente
local watched: { [Model]: boolean } = {}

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
		local mine = down[character]
		task.delay(FLIGHT, function()
			if down[character] == mine then
				character:SetAttribute("InUltimate", true) -- ni pega ni recibe
			end
		end)
		task.delay(KO.LimpTime, function()
			local fade = KO.Fade
			if fade and mine and down[character] == mine then
				mine.faded = true
				fade(character)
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
		local mine: { faded: boolean? } = {}
		down[character] = mine
		drop(character)
		local wait = KO.AutoRise
		if wait then
			task.delay(wait, function()
				if KO.AutoRise and down[character] == mine then
					KO.rise(character)
				end
			end)
		end
	end
end

function KO.rise(character: Model)
	if not down[character] then
		return
	end
	if character:GetAttribute("InUltimate") and not Ragdoll.active(character) then
		task.delay(0.05, KO.rise, character) -- aún no ha caído: la escena no ha terminado
		return
	end
	local faded = (down[character] :: any).faded
	down[character] = nil
	character:SetAttribute("KO", nil)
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
	humanoid.Health = humanoid.MaxHealth
	character:SetAttribute("InUltimate", nil)
	if faded then
		return -- nadie lo vio en el suelo: ya está de pie
	end
	Status.stun(character, KO.RiseTime, true) -- quieto y a salvo mientras se levanta
	character:SetAttribute("Rising", if front then "Front" else "Back")
	task.delay(KO.RiseTime, function()
		character:SetAttribute("Rising", nil)
	end)
end

-- Daño de los golpes. El que lo mataría lo deja con 1 de vida y en KO.
function KO.hurt(character: Model, humanoid: Humanoid, damage: number)
	if not watched[character] or humanoid.Health - damage >= 1 then
		humanoid:TakeDamage(damage)
		return
	end
	if humanoid.Health <= 0 then
		return
	end
	humanoid.Health = 1
	character:SetAttribute("KO", true)
	KO.down(character)
end

function KO.watch(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid or not humanoid:IsA("Humanoid") then
		return
	end
	for old in watched do
		if not old.Parent then
			watched[old] = nil
		end
	end
	watched[character] = true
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
