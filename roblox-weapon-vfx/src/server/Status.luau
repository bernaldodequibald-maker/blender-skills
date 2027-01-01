--!strict
-- Estados del combate: aturdido, bloqueando y derribado. Se publican como atributos del
-- personaje (Stunned, Blocking, Downed) y aquí se ajusta la velocidad de caminar.

local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")

local Status = {}

local BLOCK_SPEED = 0.35 -- fracción de la velocidad mientras bloqueas
local GETUP = 0.25 -- margen al levantarse: evita encadenar combos contra una pared

type Base = { WalkSpeed: number, JumpPower: number, JumpHeight: number }
type State = { untilTime: number, base: Base? }

-- Nada de claves débiles: el recolector soltaría personajes que siguen vivos y se perdería
-- su velocidad original. Los que ya no están se barren al entrar uno nuevo.
local states: { [Model]: State } = {}

local function stateOf(model: Model): State
	local known = states[model]
	if known then
		return known
	end
	for old in states do
		if not old.Parent then
			states[old] = nil
		end
	end
	local state: State = { untilTime = 0, base = nil }
	states[model] = state
	return state
end

-- La velocidad original se guarda al entrar en el primer estado y se devuelve al salir del último.
local function refresh(model: Model)
	local humanoid = model:FindFirstChildWhichIsA("Humanoid")
	if not humanoid then
		return
	end
	local state = stateOf(model)
	local factor = if model:GetAttribute("Stunned") then 0 elseif model:GetAttribute("Blocking") then BLOCK_SPEED else 1
	if factor == 1 then
		local base = state.base
		if base then
			humanoid.WalkSpeed, humanoid.JumpPower, humanoid.JumpHeight = base.WalkSpeed, base.JumpPower, base.JumpHeight
			state.base = nil
		end
		return
	end
	local base = state.base or { WalkSpeed = humanoid.WalkSpeed, JumpPower = humanoid.JumpPower, JumpHeight = humanoid.JumpHeight }
	state.base = base
	humanoid.WalkSpeed, humanoid.JumpPower, humanoid.JumpHeight = base.WalkSpeed * factor, 0, 0
end

function Status.block(model: Model, on: boolean)
	model:SetAttribute("Blocking", if on then true else nil)
	refresh(model)
end

-- Golpes seguidos alargan el aturdimiento, no lo acumulan. down: además lo derriba.
function Status.stun(model: Model, seconds: number, down: boolean?)
	local state = stateOf(model)
	state.untilTime = math.max(state.untilTime, os.clock() + seconds)
	model:SetAttribute("Blocking", nil)
	model:SetAttribute("Stunned", true)
	if down then
		model:SetAttribute("Downed", Workspace:GetServerTimeNow()) -- desde cuándo
		task.delay(seconds + GETUP, function()
			model:SetAttribute("Downed", nil)
		end)
	end
	refresh(model)
	task.delay(seconds, function()
		if os.clock() >= state.untilTime - 1e-3 then
			model:SetAttribute("Stunned", nil)
			refresh(model)
		end
	end)
end

-- Empuja con un LinearVelocity: se replica al dueño de la física, cosa que un impulso del
-- servidor sobre el personaje de un jugador no garantiza.
function Status.launch(model: Model, direction: Vector3, speed: number, delay: number)
	local flat = Vector3.new(direction.X, 0, direction.Z)
	local away = if flat.Magnitude > 0.05 then flat.Unit else Vector3.new(0, 0, -1)
	task.delay(delay, function()
		local root = model:FindFirstChild("HumanoidRootPart")
		if not root or not root:IsA("BasePart") or model:GetAttribute("InUltimate") then
			return
		end
		local attachment = Instance.new("Attachment")
		attachment.Name = "CombatLaunch"
		attachment.Parent = root
		local push = Instance.new("LinearVelocity")
		push.Attachment0 = attachment
		push.RelativeTo = Enum.ActuatorRelativeTo.World
		push.ForceLimitsEnabled = false
		push.VectorVelocity = away * speed + Vector3.new(0, speed * 0.45, 0)
		push.Parent = attachment
		Debris:AddItem(attachment, 0.18)
	end)
end

-- La cadena: lo trae hacia `origin` hasta dejarlo a `keep` studs. Si ya está más cerca, no lo mueve.
local DRAG = 0.15
function Status.drag(model: Model, origin: Vector3, keep: number, delay: number)
	task.delay(delay, function()
		local root = model:FindFirstChild("HumanoidRootPart")
		if not root or not root:IsA("BasePart") or model:GetAttribute("InUltimate") then
			return
		end
		local flat = Vector3.new(origin.X - root.Position.X, 0, origin.Z - root.Position.Z)
		local far = flat.Magnitude - keep
		if far < 0.3 then
			return
		end
		local attachment = Instance.new("Attachment")
		attachment.Name = "CombatDrag"
		attachment.Parent = root
		local tug = Instance.new("LinearVelocity")
		tug.Attachment0 = attachment
		tug.RelativeTo = Enum.ActuatorRelativeTo.World
		tug.ForceLimitsEnabled = false
		tug.VectorVelocity = flat.Unit * math.min(far / DRAG, 70)
		tug.Parent = attachment
		Debris:AddItem(attachment, DRAG)
	end)
end

return Status
