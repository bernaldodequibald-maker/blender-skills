--!strict
-- Convierte ShapeMath en MeshParts con pool. Orden de búsqueda:
--   1) ReplicatedStorage.CombatVFXAssets.Meshes.MESH_<Estilo>_<Perfil> (tu mesh de Blender)
--   2) EditableMesh horneado una vez y clonado
-- get() nunca cede el hilo: si la malla aún no está lista, el layer se omite.

local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Pool = require(script.Parent.Pool)
local ShapeMath = require(script.Parent.ShapeMath)
local World = require(script.Parent.World)

export type Shape = { part: BasePart, key: string, size: Vector3, center: Vector3 }
type Template = { part: BasePart, size: Vector3, center: Vector3 }

local Shapes = {}

local VARIANTS = 2
local ready: { [string]: Template } = {}
local pending: { [string]: boolean } = {}
local keepAlive: { EditableMesh } = {}
local warned = false

local function bounds(g: ShapeMath.Geometry): (Vector3, Vector3)
	local lo, hi = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, v in g.verts do
		lo, hi = lo:Min(v), hi:Max(v)
	end
	return hi - lo, (lo + hi) / 2
end

-- Tu malla se ajusta a la caja de la silueta procedural que sustituye: da igual a qué
-- escala la exportes o dónde quede el pivote; solo importa la orientación.
local function imported(name: string, profile: string?, variant: number): Template?
	local assets = ReplicatedStorage:FindFirstChild("CombatVFXAssets")
	local meshes = assets and assets:FindFirstChild("Meshes")
	local part = meshes and meshes:FindFirstChild(if profile then `MESH_{name}_{profile}` else `MESH_{name}`)
	if part and part:IsA("MeshPart") then
		local size, center = bounds(ShapeMath.build(name, profile, variant))
		return { part = part, size = size, center = center }
	end
	return nil
end

local function bake(name: string, profile: string?, variant: number): Template
	local g = ShapeMath.build(name, profile, variant)
	local _, center = bounds(g)
	local mesh = AssetService:CreateEditableMesh()
	assert(mesh, "sin memoria para EditableMesh")
	local ids = {}
	for i, v in g.verts do
		ids[i] = mesh:AddVertex(v - center)
	end
	for _, t in g.tris do
		mesh:AddTriangle(ids[t[1]], ids[t[2]], ids[t[3]])
	end
	local options = { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise }
	-- Contenido estático: libera el EditableMesh. Si no está disponible, se queda vivo.
	local ok, result, content = pcall(function()
		return AssetService:CreateDataModelContentAsync(Content.fromObject(mesh))
	end)
	local part: MeshPart
	if ok and result == Enum.CreateContentResult.Success then
		part = AssetService:CreateMeshPartAsync(content, options)
		mesh:Destroy()
	else
		part = AssetService:CreateMeshPartAsync(Content.fromObject(mesh), options)
		table.insert(keepAlive, mesh)
	end
	return { part = part, size = part.Size, center = center }
end

local function keyFor(name: string, profile: string?, variant: number): (string, string?, number)
	local styled = ShapeMath.isStyle(name)
	local v = if styled or name == "Spike" or name == "TornRing" or name == "Splat" then (variant - 1) % VARIANTS + 1 else 1
	local p = if styled then profile else nil
	return `{name}|{p or ""}|{v}`, p, v
end

function Shapes.prepare(name: string, profile: string?, variant: number)
	local key, p, v = keyFor(name, profile, variant)
	if ready[key] or pending[key] or name == "Ball" or name == "Block" then
		return
	end
	local custom = imported(name, p, v)
	if custom then
		ready[key] = custom
		return
	end
	pending[key] = true -- si falla queda marcado y no se reintenta cada golpe
	task.spawn(function()
		local ok, result = pcall(bake, name, p, v)
		if ok then
			ready[key] = result
		elseif not warned then
			warned = true
			warn("[CombatVFX] No se pudo crear la malla " .. key .. ". Activa Game Settings > Security > "
				.. "Allow Mesh / Image APIs, o importa los OBJ de assets/meshes. Detalle: " .. tostring(result))
		end
	end)
end

function Shapes.take(name: string, profile: string?, variant: number, cap: number): Shape?
	if name == "Ball" or name == "Block" then
		local part = Pool.take(name, cap, function()
			local p = Instance.new("Part")
			p.Shape = if name == "Ball" then Enum.PartType.Ball else Enum.PartType.Block
			p.TopSurface = Enum.SurfaceType.Smooth
			p.BottomSurface = Enum.SurfaceType.Smooth
			World.setup(p)
			return p
		end)
		return if part then { part = part, key = name, size = Vector3.one * 2, center = Vector3.zero } else nil
	end
	local key = keyFor(name, profile, variant)
	local template = ready[key]
	if not template then
		Shapes.prepare(name, profile, variant)
		return nil
	end
	local part = Pool.take(key, cap, function()
		local p = template.part:Clone()
		World.setup(p)
		return p
	end)
	return if part then { part = part, key = key, size = template.size, center = template.center } else nil
end

function Shapes.place(shape: Shape, frame: CFrame, scale: Vector3)
	shape.part.Size = shape.size * scale
	shape.part.CFrame = frame * CFrame.new(shape.center * scale)
end

function Shapes.give(shape: Shape)
	shape.part.CFrame = Pool.PARK
	shape.part.Transparency = 1
	Pool.give(shape.key, shape.part)
end

return Shapes
