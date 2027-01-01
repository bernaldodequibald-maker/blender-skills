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
local Carry = require(script.Parent.Parent.Carry)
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

-- Tajo dibujado: un trazo que nace en `offset`, llega a `to` en un parpadeo, se afila en
-- las dos puntas y se consume desde la cola. Halo + núcleo + hebras sueltas de pincel.
-- to (en el marco), width (grueso máximo), arc (panza en studs), color (núcleo), tail
-- (halo), hairs (hebras), dur, sweep (parte de la vida que tarda en cruzar), stay (0-1:
-- cuánto de la cola aguanta), follow, matte (sin brillo: tinta sobre fondo claro)
-- Perfil del trazo: { posición, grueso }. La cabeza pesa más que la cola.
local BODY = { { 0, 0 }, { 0.3, 0.72 }, { 0.68, 1 }, { 1, 0 } }
local HAIR = { { 0, 0 }, { 0.6, 1 }, { 1, 0 } }
-- Pincelada dibujada (TX_Stroke): la textura ya trae la forma, las cerdas y el borde claro.
local WHOLE = { { 0, 1 }, { 1, 1 } }
type Stroke = { rigs: { BeamRig }, kind: string, form: { { number } }, width: number, side: number, from: number, to: number }

local function takeStroke(kind: string): BeamRig?
	return Pool.take("Slash:" .. kind, 150, function()
		local a0, a1, beam = newAttachment(), newAttachment(), Instance.new("Beam")
		beam.Enabled = false
		beam.Attachment0, beam.Attachment1 = a0, a1
		beam.Texture = Assets.texture(if kind == "drawn" then "TX_Stroke" else "TX_Streak") or ""
		beam.TextureMode = Enum.TextureMode.Stretch
		beam.TextureSpeed = 0
		beam.LightInfluence = 0
		beam.FaceCamera = true
		beam.Segments = if kind == "drawn" then 28 else 10
		beam.ZOffset = if kind == "halo" then 0 elseif kind == "drawn" then 0.5 else 0.4
		beam.Parent = World.Folder
		return { a0 = a0, a1 = a1, beam = beam }
	end)
end

function RibbonLayers.Slash(ctx: Context.Context, layer: Types.Layer)
	local base = Context.frame(ctx, layer, "stage")
	if not base then
		return
	end
	local rng = Random.new()
	local reach: Vector3 = layer.to or Vector3.new(0, 0, -10)
	local width: number = layer.width or 1
	local arc: number = layer.arc or 0
	local hairs = if ctx.tier == 1 then 0 else math.ceil((layer.hairs or 3) * (if ctx.tier == 2 then 0.6 else 1))
	local strokes: { Stroke } = {}
	local function add(form: { { number } }, kind: string, w: number, side: number, from: number, to: number)
		local pair = {}
		for _ = 2, #form do
			local rig = takeStroke(kind)
			if rig then
				table.insert(pair, rig)
			end
		end
		table.insert(strokes, { rigs = pair, kind = kind, form = form, width = w, side = side, from = from, to = to })
	end
	if layer.stroke and Assets.texture("TX_Stroke") then
		if not layer.matte then
			add(BODY, "halo", width * 1.7, 0, 0, 1)
		end
		add(WHOLE, "drawn", width * 1.15, 0, 0, 1)
		for i = 1, math.ceil(hairs / 3) do -- segundas cerdas, más finas y desplazadas
			add(WHOLE, "drawn", width * rng:NextNumber(0.25, 0.45), width * rng:NextNumber(0.6, 1.1) * (if i % 2 == 0 then 1 else -1), rng:NextNumber(0, 0.25), rng:NextNumber(0.7, 0.95))
		end
	else
		add(BODY, "halo", width * 2.2, 0, 0, 1)
		add(BODY, "core", width * 0.7, 0, 0.02, 0.98)
	end
	for _ = 1, hairs do
		local from = rng:NextNumber(0, 0.4)
		add(HAIR, if rng:NextNumber() < 0.5 then "core" else "halo", width * rng:NextNumber(0.12, 0.34), width * rng:NextNumber(-1.7, 1.7), from, from + rng:NextNumber(0.35, 0.6))
	end
	-- Hacia dónde se comba: perpendicular al trazo, girado con `lean` (radianes).
	local along = reach.Unit
	local up = if math.abs(along.Y) > 0.95 then Vector3.xAxis else Vector3.yAxis
	local across = along:Cross(up).Unit
	local lean: number = layer.lean or 0
	local belly = across * math.cos(lean) + across:Cross(along) * math.sin(lean)
	local sweep: number, stay: number = layer.sweep or 0.22, layer.stay or 0.35
	ctx.tl:clip(layer.dur or 0.4, function(alpha)
		local frame: CFrame = if layer.follow then Context.frame(ctx, layer, "stage") or base else base
		local head = 1 - (1 - math.clamp(alpha / sweep, 0, 1)) ^ 3
		local rest = math.clamp((alpha - sweep) / (1 - sweep), 0, 1)
		local tail = rest * rest * (1 - stay)
		local thin = (1 - rest) ^ 1.4
		local core, halo = Context.color(layer.color, alpha), Context.color(layer.tail or layer.color, alpha)
		for _, stroke in strokes do
			local u0, u1 = math.max(stroke.from, tail), math.min(stroke.to, head)
			local shown = u1 - u0 > 0.01
			local function point(u: number): Vector3
				return reach * u + belly * (4 * u * (1 - u) * arc + stroke.side)
			end
			local function heading(u: number): Vector3
				return (reach + belly * (4 * (1 - 2 * u) * arc)).Unit
			end
			for i, rig in stroke.rigs do
				local k0, k1 = stroke.form[i], stroke.form[i + 1]
				local a, b = u0 + (u1 - u0) * k0[1], u0 + (u1 - u0) * k1[1]
				local beam = rig.beam
				local drawn = stroke.kind == "drawn"
				beam.Enabled = shown
				if shown then
					local p, q = frame * point(a), frame * point(b)
					local d0, d1 = frame:VectorToWorldSpace(heading(a)), frame:VectorToWorldSpace(heading(b))
					local side = frame:VectorToWorldSpace(across)
					local n0, n1 = d0:Cross(side), d1:Cross(side)
					rig.a0.WorldCFrame = CFrame.fromMatrix(p, d0, if n0.Magnitude > 0.05 then n0.Unit else d0:Cross(Vector3.yAxis).Unit)
					rig.a1.WorldCFrame = CFrame.fromMatrix(q, d1, if n1.Magnitude > 0.05 then n1.Unit else d1:Cross(Vector3.yAxis).Unit)
					local handle = (q - p).Magnitude / 3
					beam.CurveSize0, beam.CurveSize1 = handle, handle
					local w = stroke.width * (if drawn then 0.55 + 0.45 * thin else thin)
					beam.Width0, beam.Width1 = w * k0[2], w * k1[2]
					local isCore = stroke.kind ~= "halo"
					beam.Color = ColorSequence.new(if isCore and not drawn then core else halo)
					beam.LightEmission = if drawn or (isCore and layer.ink) or layer.matte then 0 else 1
					beam.Brightness = if drawn then 3 elseif isCore then 2.2 else 1.8
					beam.Transparency = NumberSequence.new(if drawn then rest ^ 2.2 elseif isCore then 0 elseif layer.stroke then 0.72 + 0.25 * rest else 0.35 + 0.45 * rest)
				end
			end
		end
		return nil
	end, function()
		for _, stroke in strokes do
			for _, rig in stroke.rigs do
				rig.beam.Enabled = false
				Pool.give("Slash:" .. stroke.kind, rig)
			end
		end
	end)
end

-- Beam suelto con textura propia, para las capas que dibujan plumas y espirales.
function RibbonLayers.ribbon(texture: string, cap: number): (BeamRig?, string)
	local key = "Ribbon:" .. texture
	return Pool.take(key, cap, function()
		local a0, a1, beam = newAttachment(), newAttachment(), Instance.new("Beam")
		beam.Enabled = false
		beam.Attachment0, beam.Attachment1 = a0, a1
		beam.Texture = Assets.texture(texture) or ""
		beam.TextureMode = Enum.TextureMode.Stretch
		beam.TextureSpeed = 0
		beam.LightInfluence = 0
		beam.LightEmission = 0
		beam.FaceCamera = true
		beam.Segments = 12
		beam.Parent = World.Folder
		return { a0 = a0, a1 = a1, beam = beam }
	end), key
end

-- Espiral de pinceladas alrededor del eje +Y del marco: se abre, gira y se deshace.
-- strands, arcs (tramos por hebra), radius (final), tall, turns, spin (vueltas), width, color, dur, follow
function RibbonLayers.Coil(ctx: Context.Context, layer: Types.Layer)
	local base = Context.frame(ctx, layer, "impact")
	if not base then
		return
	end
	local strands: number, arcs: number = if ctx.tier == 1 then 2 else layer.strands or 3, layer.arcs or 5
	local texture = if Assets.texture("TX_Stroke") then "TX_Stroke" else "TX_Streak"
	local rigs: { { rig: BeamRig, u0: number, u1: number, phase: number, wide: number } } = {}
	local key = ""
	for s = 1, strands do
		for i = 1, arcs do
			local rig, name = RibbonLayers.ribbon(texture, 90)
			key = name
			if rig then
				local from = (i - 1 + (s - 1) / strands) / arcs
				table.insert(rigs, { rig = rig, u0 = from * 0.86, u1 = from * 0.86 + 0.3, phase = s / strands * 2 * math.pi, wide = if s % 2 == 0 then 0.6 else 1 })
			end
		end
	end
	local radius: number, tall: number, turns: number = layer.radius or 4, layer.tall or 10, layer.turns or 1.6
	local width: number = layer.width or 1.4
	ctx.tl:clip(layer.dur or 0.5, function(alpha)
		local frame: CFrame = if layer.follow then Context.frame(ctx, layer, "impact") or base else base
		local e = 1 - (1 - alpha) ^ 3
		local r0, high = radius * (0.35 + 0.65 * e), tall * (0.3 + 0.7 * e)
		local turn = e * (layer.spin or 1.2) * 2 * math.pi
		local function point(u: number, phase: number): Vector3
			local a = u * turns * 2 * math.pi + phase + turn
			local r = r0 * (0.25 + 0.75 * u)
			return Vector3.new(math.sin(a) * r, u * high, math.cos(a) * r)
		end
		for _, it in rigs do
			local span = it.u1 - it.u0
			local p, q = point(it.u0, it.phase), point(it.u1, it.phase)
			local t0 = (point(it.u0 + 0.004, it.phase) - p) / 0.004
			local t1 = (q - point(it.u1 - 0.004, it.phase)) / 0.004
			local d0, d1 = frame:VectorToWorldSpace(t0.Unit), frame:VectorToWorldSpace(t1.Unit)
			local up = frame.UpVector
			it.rig.a0.WorldCFrame = CFrame.fromMatrix(frame * p, d0, d0:Cross(up).Unit)
			it.rig.a1.WorldCFrame = CFrame.fromMatrix(frame * q, d1, d1:Cross(up).Unit)
			local beam = it.rig.beam
			beam.CurveSize0, beam.CurveSize1 = t0.Magnitude * span / 3, t1.Magnitude * span / 3
			beam.Width0 = width * it.wide * (0.5 + it.u0) * (1 - 0.4 * alpha)
			beam.Width1 = width * it.wide * (0.5 + it.u1) * (1 - 0.4 * alpha)
			beam.Color = ColorSequence.new(Context.color(layer.color, alpha))
			beam.Brightness = 3
			beam.Transparency = NumberSequence.new(math.clamp((alpha - 0.35) / 0.65, 0, 1) ^ 1.5)
			beam.Enabled = true
		end
		return nil
	end, function()
		for _, it in rigs do
			it.rig.beam.Enabled = false
			Pool.give(key, it.rig)
		end
	end)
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
	return Carry.edge(character)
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
