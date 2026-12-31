--!strict
-- La misma caja para los dos lados: el servidor la usa para dañar y el cliente para
-- dibujar el impacto sin esperar al ping. Aquí no se daña a nadie.

local Workspace = game:GetService("Workspace")

local Types = require(script.Parent.Types)

local Hitbox = {}

export type Target = { model: Model, humanoid: Humanoid, root: BasePart, blocked: boolean }

function Hitbox.root(model: Model?): BasePart?
	local root = model and model:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

-- Una pared entre ambos anula el golpe.
local function clear(from: Vector3, to: Vector3, attacker: Model, victim: Model): boolean
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { attacker, victim }
	params.RespectCanCollide = true
	local hit = Workspace:Raycast(from, to - from, params)
	if not hit then
		return true
	end
	local model = hit.Instance:FindFirstAncestorWhichIsA("Model")
	return model ~= nil and model:FindFirstChildWhichIsA("Humanoid") ~= nil
end

-- El bloqueo solo cubre el frente.
local function guarded(victim: Model, root: BasePart, from: Vector3): boolean
	return victim:GetAttribute("Blocking") == true and root.CFrame.LookVector:Dot(from - root.Position) > 0
end

-- Objetivos nuevos dentro de la caja. `done` evita repetir a nadie en el mismo golpe.
function Hitbox.sweep(character: Model, step: Types.Step, done: { [Model]: boolean }, allow: ((Model) -> boolean)?): { Target }
	local root = Hitbox.root(character)
	local found: { Target } = {}
	if not root then
		return found
	end
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	local parts = Workspace:GetPartBoundsInBox(root.CFrame * CFrame.new(step.hitboxOffset), step.hitboxSize, params)
	for _, part in parts do
		local victim = part:FindFirstAncestorWhichIsA("Model")
		if not victim or done[victim] or victim:GetAttribute("InUltimate") then
			continue
		end
		local humanoid = victim:FindFirstChildWhichIsA("Humanoid")
		local target = Hitbox.root(victim)
		if not humanoid or humanoid.Health <= 0 or not target then
			continue
		end
		if clear(root.Position, target.Position, character, victim) and (not allow or allow(victim)) then
			done[victim] = true
			table.insert(found, { model = victim, humanoid = humanoid, root = target, blocked = guarded(victim, target, root.Position) })
		end
	end
	return found
end

-- Punto de contacto: la cara de la víctima que mira al atacante.
function Hitbox.contact(origin: Vector3, victim: Vector3): Vector3
	local toward = origin - victim
	local face = if toward.Magnitude > 0.1 then victim + toward.Unit * 0.9 else victim
	return face + Vector3.new(0, 0.3, 0)
end

return Hitbox
