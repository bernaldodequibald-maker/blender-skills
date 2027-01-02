--!strict
-- Cuerpo flojo: brazos, piernas y cabeza pasan a la física; Root y Waist siguen rígidas para que el
-- tronco no tiemble. Vale para R15 con AnimationConstraint (Avatar Joint Upgrade), R15 con Motor6D y R6.
--
--   Ragdoll.Enable(character)    lo afloja     (true si lo consiguió)
--   Ragdoll.Disable(character)   lo deja exactamente como estaba
--
-- Llámalo con el personaje VIVO (vida mínima 1). Si ya murió con BreakJointsOnDeath, Roblox ya rompió
-- las articulaciones y no hay nada que aflojar: Ragdoll.prepare(character) al nacer lo evita.

local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")

local Ragdoll = {}

local GROUP = "CombatRagdoll"
local FRICTION = 6 -- lo justo para que los miembros no bailen
local DEG = math.pi / 180

-- cone: cuánto se aparta el miembro de su centro. forward / out: hacia dónde está girado ese centro, para
-- que la pierna suba por delante y casi nada por detrás. Grados.
type Ball = { cone: number, twist: number, forward: number?, out: number? }
Ragdoll.Ball = {
	Neck = { cone = 40, twist = 50 },
	Shoulder = { cone = 85, twist = 60, forward = 35, out = 30 },
	Hip = { cone = 55, twist = 30, forward = 35, out = 8 },
	Wrist = { cone = 35, twist = 30 },
	Ankle = { cone = 25, twist = 12 },
} :: { [string]: Ball }
-- Codo y rodilla son bisagras: un cono también los dejaría doblar de lado. Mismos topes que client/Limits.
Ragdoll.Hinge = { Elbow = { 0, 150 }, Knee = { -150, 0 } } :: { [string]: { number } }

type Saved = { object: any, name: string, value: any }
type State = { saved: { Saved }, made: { Instance }, root: BasePart }
local states: { [Model]: State } = {}

-- "RightShoulder" y "Right Shoulder" -> "Shoulder", 1
local function read(name: string): (string, number)
	local flat = name:gsub(" ", "")
	local side = if flat:sub(1, 5) == "Right" then 1 elseif flat:sub(1, 4) == "Left" then -1 else 0
	return if side == 1 then flat:sub(6) elseif side == -1 then flat:sub(5) else flat, side
end

local function humanoidOf(character: Model): Humanoid?
	return character:FindFirstChildWhichIsA("Humanoid")
end

function Ragdoll.prepare(character: Model)
	local humanoid = humanoidOf(character)
	if humanoid then
		humanoid.BreakJointsOnDeath = false
	end
end

function Ragdoll.active(character: Model): boolean
	return states[character] ~= nil
end

local function join(joint: any, state: State)
	local isMotor = joint:IsA("Motor6D")
	local kind, side = read(joint.Name)
	local ball, hinge = Ragdoll.Ball[kind], Ragdoll.Hinge[kind]
	local part0: any = if isMotor then joint.Part0 else joint.Attachment0 and joint.Attachment0.Parent
	local part1: any = if isMotor then joint.Part1 else joint.Attachment1 and joint.Attachment1.Parent
	if not (ball or hinge) or not part0 or not part1 then
		return
	end
	local c0: CFrame = if isMotor then joint.C0 else joint.Attachment0.CFrame
	local c1: CFrame = if isMotor then joint.C1 else joint.Attachment1.CFrame
	local straight = c1 * (c0 - c0.Position):Inverse() -- en R6 los ejes de C0 vienen girados

	local function make(class: string, name: string, parent: Instance): any
		local item = Instance.new(class :: any)
		item.Name = name
		item.Parent = parent
		table.insert(state.made, item)
		return item
	end
	local function set(object: any, name: string, value: any)
		table.insert(state.saved, { object = object, name = name, value = object[name] })
		object[name] = value
	end

	local a0, a1 = make("Attachment", "RagdollA", part0), make("Attachment", "RagdollB", part1)
	local limit: any
	if hinge then
		a0.CFrame, a1.CFrame = CFrame.new(c0.Position), straight
		limit = make("HingeConstraint", "RagdollLimit", part1)
		limit.LimitsEnabled = true
		limit.LowerAngle, limit.UpperAngle = hinge[1], hinge[2]
		limit.ActuatorType = Enum.ActuatorType.Motor -- a velocidad 0 hace de rozamiento
		limit.AngularVelocity, limit.MotorMaxTorque = 0, FRICTION
	else
		local down = CFrame.Angles(0, 0, -90 * DEG) -- el cono se mide sobre el eje X: que apunte al miembro
		local centre = CFrame.Angles((ball.forward or 0) * DEG, 0, 0) * CFrame.Angles(0, 0, (ball.out or 0) * side * DEG)
		a0.CFrame, a1.CFrame = CFrame.new(c0.Position) * centre * down, straight * down
		limit = make("BallSocketConstraint", "RagdollLimit", part1)
		limit.LimitsEnabled, limit.TwistLimitsEnabled = true, true
		limit.UpperAngle = ball.cone
		limit.TwistLowerAngle, limit.TwistUpperAngle = -ball.twist, ball.twist
		limit.MaxFrictionTorque = FRICTION
	end
	limit.Attachment0, limit.Attachment1 = a0, a1

	-- El Humanoid apaga la colisión de brazos y piernas en cada paso: choca una pieza invisible soldada.
	local solid = make("Part", "RagdollCollider", part1)
	solid.Size = part1.Size * 0.8
	solid.CFrame = part1.CFrame
	solid.Transparency, solid.Massless = 1, true
	solid.CanCollide, solid.CanQuery, solid.CanTouch = true, false, false
	solid.CollisionGroup = GROUP
	local weld = make("WeldConstraint", "RagdollWeld", solid)
	weld.Part0, weld.Part1 = part1, solid

	if isMotor then
		set(joint, "Enabled", false)
	else
		set(joint, "MaxTorque", 0) -- así no tira de él ninguna animación que siga escribiendo Transform
		set(joint, "IsKinematic", false)
	end
end

function Ragdoll.Enable(character: Model): boolean
	local humanoid = humanoidOf(character)
	local root = character:FindFirstChild("HumanoidRootPart")
	if states[character] or not humanoid or not root or not root:IsA("BasePart") or not character:IsDescendantOf(workspace) then
		return false
	end
	if not PhysicsService:IsCollisionGroupRegistered(GROUP) then
		PhysicsService:RegisterCollisionGroup(GROUP)
		PhysicsService:CollisionGroupSetCollidable(GROUP, GROUP, false)
	end
	for old in states do -- los que ya no están se barren al entrar uno nuevo
		if not old.Parent then
			states[old] = nil
		end
	end
	local joints: { any }, bodies: { BasePart } = {}, {}
	for _, item in character:GetDescendants() do
		if item:IsA("Motor6D") or item:IsA("AnimationConstraint") then
			table.insert(joints, item)
		elseif item:IsA("BasePart") and item.Parent == character then
			table.insert(bodies, item)
		end
	end
	local state: State = { saved = {}, made = {}, root = root }
	states[character] = state
	for _, joint in joints do
		join(joint, state)
	end
	if #state.made == 0 then -- ya estaba roto
		states[character] = nil
		return false
	end
	-- Los choques de un miembro con su propio cuerpo son lo que hace temblar a un ragdoll.
	for _, item in table.clone(state.made) do
		if item:IsA("Part") then
			for _, body in bodies do
				local none = Instance.new("NoCollisionConstraint")
				none.Part0, none.Part1 = item, body
				none.Parent = item
			end
		end
	end
	for name, value in { BreakJointsOnDeath = false, AutoRotate = false, PlatformStand = true } :: { [string]: any } do
		table.insert(state.saved, { object = humanoid, name = name, value = (humanoid :: any)[name] })
		;(humanoid :: any)[name] = value
	end
	if root:CanSetNetworkOwnership() then
		root:SetNetworkOwner(nil) -- manda el servidor: todos ven la misma caída
	end
	character:SetAttribute("Ragdoll", true)
	return true
end

function Ragdoll.Disable(character: Model): boolean
	local state = states[character]
	if not state then
		return false
	end
	states[character] = nil
	for i = #state.saved, 1, -1 do
		local old = state.saved[i]
		old.object[old.name] = old.value
	end
	for _, item in state.made do
		item:Destroy()
	end
	character:SetAttribute("Ragdoll", nil)
	local root = state.root
	if root:IsDescendantOf(workspace) and root:CanSetNetworkOwnership() then
		local player = Players:GetPlayerFromCharacter(character)
		if player then
			root:SetNetworkOwner(player)
		else
			root:SetNetworkOwnershipAuto()
		end
	end
	return true
end

return Ragdoll
