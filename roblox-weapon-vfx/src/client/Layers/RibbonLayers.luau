--!strict
-- Beam:  mode "chord" (curva Bézier que calca el tajo), "radial" (rayos desde un punto)
--        o "column" (pilares sobre el suelo). Curva, ancho y TextureOffset animados.
-- Trail: estela entre dos attachments: los de tu arma (TrailBase / TrailTip) o, si no
--        existen, dos virtuales que recorren el filo.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("CombatVFX")
local Assets = require(Shared:WaitForChild("Assets"))
local Types = require(Shared:WaitForChild("Types"))
local Weapons = require(Shared:WaitForChild("Weapons"))
local Context = require(script.Parent.Context)
local Pool = require(script.Parent.Parent.Pool)
local ShapeMath = require(script.Parent.Parent.ShapeMath)
local World = require(script.Parent.Parent.World)

local RibbonLayers = {}

type BeamRig = { a0: Attachment, a1: Attachment, beam: Beam }
type TrailRig = { a0: Attachment, a1: Attachment, trail: Trail }

local function newAttachment(): Attachment
	local a = Instance.new("Attachment")
	a.Name = "VFX_Ribbon"
	a.Parent = Workspace.Terrain
	return a
end

local function textureOf(layer: Types.Layer): string
	local name: string? = layer.texture
	local id = if name then Assets.texture(name) else nil
	return id or ""
end

local function takeBeam(layer: Types.Layer): BeamRig?
	return Pool.take(layer, 40, function()
		local a0, a1, beam = newAttachment(), newAttachment(), Instance.new("Beam")
		beam.Enabled = false
		beam.Attachment0, beam.Attachment1 = a0, a1
		beam.Texture = textureOf(layer)
		beam.TextureMode = Enum.TextureMode.Stretch
		beam.TextureLength = layer.tiles or 1
		beam.TextureSpeed = 0 -- lo mueve el Timeline con SetTextureOffset
		beam.LightEmission = layer.emission or 1
		beam.LightInfluence = 0
		beam.Brightness = layer.brightness or 2
		beam.FaceCamera = layer.faceCamera ~= false
		beam.Segments = 24
		local color: any = layer.color or Color3.new(1, 1, 1)
		beam.Color = if typeof(color) == "ColorSequence" then color else ColorSequence.new(color :: Color3)
		if layer.mode == "chord" then -- puntas desvanecidas, como un trazo
			beam.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.25, 0),
				NumberSequenceKeypoint.new(0.75, 0),
				NumberSequenceKeypoint.new(1, 1),
			})
		elseif layer.veil then -- cortina de luz: translúcida abajo, nada arriba
			beam.Transparency = NumberSequence.new(layer.veil, 1)
		end
		beam.Parent = World.Folder
		return { a0 = a0, a1 = a1, beam = beam }
	end)
end

local function animateBeam(ctx: Context.Context, layer: Types.Layer, rig: BeamRig, width: number, extra: ((number) -> ())?)
	local beam = rig.beam
	local scroll: number = layer.scroll or 0
	local taper: number = layer.taper or 1 -- ancho del extremo final respecto al inicial
	ctx.tl:clip(layer.dur or 0.2, function(alpha, t)
		local e = Context.ease(layer, alpha)
		local w = width * Context.number(layer.widthCurve or { 1, 0 }, e, 1)
		beam.Width0, beam.Width1 = w, w * taper
		beam:SetTextureOffset((t * scroll) % 1)
		if extra then
			extra(e)
		end
		beam.Enabled = true
		return nil
	end, function()
		beam.Enabled = false
		Pool.give(layer, rig)
	end)
end

function RibbonLayers.Beam(ctx: Context.Context, layer: Types.Layer)
	local mode = layer.mode or "radial"
	local width: number = layer.width or 0.4

	if mode == "chord" then
		local rig = takeBeam(layer)
		if not rig then
			return
		end
		local swing = Context.frame(ctx, layer, "swing") :: CFrame
		local profile = ctx.step.profile
		local radius = ctx.step.radius * (layer.radius or 1)
		local p0, p1 = ShapeMath.path(profile, 0, 1) * radius, ShapeMath.path(profile, 1, 1) * radius
		local t0, t1 = ShapeMath.tangent(profile, 0), ShapeMath.tangent(profile, 1)
		-- El Beam sale por +X de cada attachment: X = tangente del corte.
		rig.a0.WorldCFrame = swing * CFrame.fromMatrix(p0, t0, Vector3.yAxis)
		rig.a1.WorldCFrame = swing * CFrame.fromMatrix(p1, t1, Vector3.yAxis)
		local spec = Weapons.Profiles[profile]
		local handle = if spec.kind == "arc" then 4 / 3 * math.tan(math.rad(spec.sweep or 150) / 4) * radius else 0
		animateBeam(ctx, layer, rig, width, function(e)
			local bulge = handle * (0.8 + 0.25 * e) -- la curva se abre al morir
			rig.beam.CurveSize0, rig.beam.CurveSize1 = bulge, bulge
		end)
		return
	end

	local base = Context.frame(ctx, layer, if mode == "column" then "ground" else "impact")
	if not base then
		return
	end
	local rng = Random.new()
	local count: number = Context.byStep(ctx, layer.count or 6)
	if ctx.tier == 1 then
		count = math.max(math.ceil(count / 2), 2)
	end
	local length: number = layer.length or 6
	local inner: number = layer.inner or 0
	for i = 1, count do
		local rig = takeBeam(layer)
		if not rig then
			return
		end
		-- even = reparto exacto (oro); si no, ángulos y largos irregulares.
		local jitter = if layer.even then 0 else rng:NextNumber(-0.4, 0.4)
		local angle = (i + jitter) / count * 2 * math.pi + math.rad(layer.turn or 0)
		local reach = length * (if layer.even then 1 else rng:NextNumber(0.5, 1.2))
		local from: Vector3, direction: Vector3
		if mode == "column" then
			from = base * (Vector3.new(math.sin(angle), 0, math.cos(angle)) * (layer.ring or 4))
			direction = base.UpVector
		elseif layer.flat then -- radios sobre el plano XZ del marco (suelo)
			direction = base:VectorToWorldSpace(Vector3.new(math.sin(angle), 0, math.cos(angle)))
			from = base.Position + direction * inner
		else -- radios en el plano perpendicular al golpe
			direction = base:VectorToWorldSpace(Vector3.new(math.cos(angle), math.sin(angle), -(layer.push or 0.2))).Unit
			from = base.Position + direction * inner
		end
		local side = direction:Cross(if math.abs(direction.Y) > 0.95 then Vector3.xAxis else Vector3.yAxis).Unit
		rig.a0.WorldCFrame = CFrame.fromMatrix(from, direction, side)
		local curl: number = (layer.curl or 0) * (if i % 2 == 0 then 1 else -1)
		animateBeam(ctx, layer, rig, width * (if layer.even then 1 else rng:NextNumber(0.6, 1.3)), function(e)
			local tip = from + direction * reach * Context.number(layer.grow or { 0.35, 1 }, e, 1)
			rig.a1.WorldCFrame = CFrame.fromMatrix(tip, direction, side) * CFrame.Angles(0, 0, curl)
			rig.beam.CurveSize0 = curl * reach * 0.3
			rig.beam.CurveSize1 = curl * reach * 0.5
		end)
	end
end

local blades: { [Model]: { base: Attachment, tip: Attachment } } = setmetatable({}, { __mode = "k" }) :: any

local function findBlade(character: Model): (Attachment?, Attachment?)
	local known = blades[character]
	if known and known.base:IsDescendantOf(character) and known.tip:IsDescendantOf(character) then
		return known.base, known.tip
	end
	local base = character:FindFirstChild("TrailBase", true)
	local tip = character:FindFirstChild("TrailTip", true)
	if base and tip and base:IsA("Attachment") and tip:IsA("Attachment") then
		blades[character] = { base = base, tip = tip }
		return base, tip
	end
	return nil, nil
end

-- color (ColorSequence), life, brightness, emission, texture, widthScale, virtual (fuerza el filo virtual)
function RibbonLayers.Trail(ctx: Context.Context, layer: Types.Layer)
	local rig: TrailRig? = Pool.take(layer, 12, function()
		local trail = Instance.new("Trail")
		trail.Enabled = false
		trail.Texture = textureOf(layer)
		trail.TextureMode = Enum.TextureMode.Stretch
		trail.Lifetime = layer.life or 0.15
		trail.MinLength = 0.05
		trail.FaceCamera = false
		trail.LightEmission = layer.emission or 0
		trail.LightInfluence = 0
		trail.Brightness = layer.brightness or 4
		trail.Color = layer.color or ColorSequence.new(Color3.new(1, 1, 1))
		trail.Transparency = layer.trans or NumberSequence.new(0, 1)
		trail.WidthScale = layer.widthScale or NumberSequence.new(1, 0)
		trail.Parent = World.Folder
		return { a0 = newAttachment(), a1 = newAttachment(), trail = trail }
	end)
	if not rig then
		return
	end
	local trail = rig.trail
	local base, tip = nil, nil
	if not layer.virtual then
		base, tip = findBlade(ctx.character)
	end
	local real = base ~= nil and tip ~= nil
	trail.Attachment0 = base or rig.a0
	trail.Attachment1 = tip or rig.a1
	local active = ctx.step.active
	local function place(u: number)
		local swing = Context.swingFrame(ctx)
		rig.a0.WorldPosition = swing * (ShapeMath.path(ctx.step.profile, u, 0.1) * ctx.step.radius)
		rig.a1.WorldPosition = swing * (ShapeMath.path(ctx.step.profile, u, 1) * ctx.step.radius)
	end
	if not real then
		place(0)
	end
	trail:Clear()
	trail.Enabled = true
	ctx.tl:clip(active + trail.Lifetime + 0.05, function(_, t)
		if not real then
			place(math.clamp(t / active, 0, 1))
		end
		if t >= active then
			trail.Enabled = false
		end
		return nil
	end, function()
		trail.Enabled = false
		trail:Clear()
		Pool.give(layer, rig)
	end)
end

return RibbonLayers
