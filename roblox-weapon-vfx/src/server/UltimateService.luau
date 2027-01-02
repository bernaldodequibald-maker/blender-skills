--!strict
-- Autoridad de las ultis. El cliente solo pide "ulti"; aquí se comprueba la carga, se
-- elige a la víctima, se sujeta a los dos y se aplica el daño a su hora.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("CombatVFX")
local Types = require(Shared:WaitForChild("Types"))
local Ultimates = require(Shared:WaitForChild("Ultimates"))
local Broadcaster = require(script.Parent.VFXBroadcaster)
local CombatService = require(script.Parent.CombatService)
local KO = require(script.Parent.KO)
local Status = require(script.Parent.Status)

local UltimateService = {}

local HALF_WIDTH = 5 -- ancho del agarre a cada lado

function UltimateService.addCharge(player: Player?, amount: number)
	if player then
		local now = player:GetAttribute("UltCharge")
		player:SetAttribute("UltCharge", math.clamp((if type(now) == "number" then now else 0) + amount, 0, Ultimates.MaxCharge))
	end
end

type Body = { model: Model, root: BasePart, humanoid: Humanoid, anchored: boolean }

local function body(model: Model?): Body?
	local root = model and model:FindFirstChild("HumanoidRootPart")
	local humanoid = model and model:FindFirstChildWhichIsA("Humanoid")
	if not model or not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
		return nil
	end
	return { model = model, root = root, humanoid = humanoid, anchored = root.Anchored }
end

local function busy(model: Model): boolean
	return model:GetAttribute("InUltimate") == true or model:GetAttribute("Stunned") == true
end

local function solid(from: Vector3, offset: Vector3, ignore: { Instance }): RaycastResult?
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	params.RespectCanCollide = true
	return Workspace:Raycast(from, offset, params)
end

-- El objetivo más cercano delante, con línea de visión.
local function pick(player: Player, me: Body): Body?
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { me.model }
	local reach = Ultimates.Range
	local parts = Workspace:GetPartBoundsInBox(me.root.CFrame * CFrame.new(0, 0, -reach / 2), Vector3.new(HALF_WIDTH * 2, 8, reach), params)
	local best: Body?, bestDistance = nil, math.huge
	local seen: { [Model]: boolean } = {}
	for _, part in parts do
		local model = part:FindFirstAncestorWhichIsA("Model")
		if not model or seen[model] then
			continue
		end
		seen[model] = true
		local target = body(model)
		-- Aturdido sí vale: así se encadena combo y ulti.
		if not target or model:GetAttribute("InUltimate") or not CombatService.CanDamage(player, model) then
			continue
		end
		local offset = target.root.Position - me.root.Position
		if offset.Magnitude < bestDistance and not solid(me.root.Position, offset, { me.model, model }) then
			best, bestDistance = target, offset.Magnitude
		end
	end
	return best
end

-- Coloca a la víctima a la distancia de la coreografía si cabe; si no, se queda donde está.
local function placeVictim(stage: CFrame, me: Body, foe: Body)
	local ignore: { Instance } = { me.model, foe.model }
	local spot = stage * Vector3.new(0, 0, -Ultimates.Gap)
	local floor = solid(spot, Vector3.new(0, -8, 0), ignore)
	if solid(stage.Position, spot - stage.Position, ignore) or not floor then
		spot = foe.root.Position
	else
		local legs = if foe.humanoid.RigType == Enum.HumanoidRigType.R6 then 2 else foe.humanoid.HipHeight
		spot = Vector3.new(spot.X, floor.Position.Y + legs + foe.root.Size.Y / 2, spot.Z)
	end
	foe.root.CFrame = CFrame.lookAt(spot, Vector3.new(stage.Position.X, spot.Y, stage.Position.Z))
end

local function hold(b: Body)
	Status.block(b.model, false)
	b.model:SetAttribute("InUltimate", true)
	b.root.AssemblyLinearVelocity = Vector3.zero
	b.root.AssemblyAngularVelocity = Vector3.zero
	b.root.Anchored = true
end

local function letGo(b: Body)
	if b.model.Parent then
		b.model:SetAttribute("InUltimate", nil)
		b.root.Anchored = b.anchored
	end
end

local function standing(b: Body): boolean
	return b.model:IsDescendantOf(Workspace) and b.root.Parent ~= nil and b.humanoid.Health > 0
end

local function charged(player: Player): boolean
	local charge = player:GetAttribute("UltCharge")
	return type(charge) == "number" and charge >= Ultimates.MaxCharge
end

-- Devuelve true si la escena arrancó: atacante en el suelo, libre y con alguien delante.
local function begin(player: Player, ult: Types.Ultimate): boolean
	local me = body(player.Character)
	if not me or busy(me.model) then
		return false
	end
	if me.humanoid.FloorMaterial == Enum.Material.Air then
		return false
	end
	local foe = pick(player, me)
	if not foe then
		return false -- al aire no se gasta
	end

	local from, to = me.root.Position, foe.root.Position
	local flat = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
	local forward = if flat.Magnitude > 0.1 then flat.Unit else me.root.CFrame.LookVector
	local stage = CFrame.lookAt(from, from + forward)
	hold(me)
	hold(foe)
	me.root.CFrame = stage
	placeVictim(stage, me, foe)
	Broadcaster.ultimate(player, foe.model, ult.id, stage)

	task.spawn(function()
		local start = os.clock()
		local finish = Ultimates.length(ult)
		local nextHit = 1
		local completed = true
		while os.clock() - start < finish do
			if not standing(me) or (not standing(foe) and nextHit <= #ult.hits) or not foe.root.Parent then
				completed = false
				break
			end
			local hit = ult.hits[nextHit]
			if hit and os.clock() - start >= Ultimates.when(ult, hit.at) then
				nextHit += 1
				-- Nadie muere a media escena: solo el último golpe puede rematar.
				local amount = if nextHit > #ult.hits then hit.damage else math.min(hit.damage, foe.humanoid.Health - 1)
				if amount > 0 then
					KO.hurt(foe.model, foe.humanoid, amount)
				end
			end
			task.wait()
		end
		letGo(me)
		letGo(foe)
		if not completed then
			Broadcaster.stopUltimate(me.model)
		end
	end)
	return true
end

function UltimateService.try(player: Player, slot: any): boolean
	local _, skinId = Broadcaster.equipped(player)
	if not charged(player) or not begin(player, Ultimates.forSkin(skinId, slot)) then
		return false
	end
	player:SetAttribute("UltCharge", 0)
	return true
end

-- Habilidades del luchador (atributo Fighter, que solo escribe el servidor).
local readyAt: { [Player]: { [string]: number } } = {}
Players.PlayerRemoving:Connect(function(player: Player)
	readyAt[player] = nil
end)

function UltimateService.skill(player: Player, index: any): boolean
	local skill = Ultimates.skill(player:GetAttribute("Fighter"), index)
	if not skill then
		return false
	end
	local ready = readyAt[player] or {}
	readyAt[player] = ready
	if (skill.charged and not charged(player)) or os.clock() < (ready[skill.id] or 0) or not begin(player, skill) then
		return false
	end
	if skill.charged then
		player:SetAttribute("UltCharge", 0)
	end
	-- La recarga cuenta desde que termina la escena. El atributo es para tu interfaz.
	local wait = Ultimates.length(skill) + (skill.cooldown or 0)
	ready[skill.id] = os.clock() + wait
	player:SetAttribute(`Skill{index}ReadyAt`, Workspace:GetServerTimeNow() + wait)
	return true
end

function UltimateService.start()
	CombatService.OnDamage = function(attacker: Player, victim: Model, damage: number)
		UltimateService.addCharge(attacker, damage * Ultimates.ChargePerDamage)
		UltimateService.addCharge(Players:GetPlayerFromCharacter(victim), damage * Ultimates.ChargePerDamage / 2)
	end
	Broadcaster.UltimateRequest.OnServerEvent:Connect(function(player: Player, slot: any)
		UltimateService.try(player, slot)
	end)
	Broadcaster.SkillRequest.OnServerEvent:Connect(function(player: Player, index: any)
		UltimateService.skill(player, index)
	end)
end

return UltimateService
