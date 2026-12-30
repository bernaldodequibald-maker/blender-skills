--!strict
-- Contenedor de efectos y consultas al suelo.

local Workspace = game:GetService("Workspace")

export type Ground = { position: Vector3, normal: Vector3, material: Enum.Material, color: Color3, transparency: number }

local World = {}

local folder = Instance.new("Folder")
folder.Name = "CombatVFX_Runtime"
folder.Parent = Workspace
World.Folder = folder

function World.setup(part: BasePart)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Parent = folder
end

-- Raycast hacia abajo que ignora personajes, NPC y piezas sin colisión.
function World.ground(origin: Vector3, depth: number?): Ground?
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.RespectCanCollide = true
	params.IgnoreWater = true
	local ignore: { Instance } = { folder }
	for _ = 1, 4 do
		params.FilterDescendantsInstances = ignore
		local hit = Workspace:Raycast(origin, Vector3.new(0, -(depth or 14), 0), params)
		if not hit then
			return nil
		end
		local model = hit.Instance:FindFirstAncestorWhichIsA("Model")
		if model and model:FindFirstChildWhichIsA("Humanoid") then
			table.insert(ignore, model)
			continue
		end
		if hit.Normal.Y < 0.5 then -- pared: no hay cráter
			return nil
		end
		local color = if hit.Instance:IsA("Terrain")
			then Workspace.Terrain:GetMaterialColor(hit.Material)
			else (hit.Instance :: BasePart).Color
		return { position = hit.Position, normal = hit.Normal, material = hit.Material, color = color, transparency = 0 }
	end
	return nil
end

-- CFrame apoyado en el suelo: +Y es la normal y -Z sigue `forward`.
function World.align(position: Vector3, normal: Vector3, forward: Vector3): CFrame
	local flat = forward - normal * forward:Dot(normal)
	if flat.Magnitude < 1e-3 then
		flat = normal:Cross(Vector3.xAxis)
	end
	local back = -flat.Unit
	return CFrame.fromMatrix(position, normal:Cross(back), normal, back)
end

return World
