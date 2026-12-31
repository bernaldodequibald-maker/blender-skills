--!strict
-- Emit: ráfagas de partículas. `props` son propiedades reales de ParticleEmitter.
-- count, texture, along (nº de puntos sobre el filo, encendidos al paso del arma),
-- over (reparte la emisión en segundos), ring (radio: emite en círculo hacia fuera)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("CombatVFX")
local Assets = require(Shared:WaitForChild("Assets"))
local Types = require(Shared:WaitForChild("Types"))
local Context = require(script.Parent.Context)
local Pool = require(script.Parent.Parent.Pool)
local Quality = require(script.Parent.Parent.Quality)
local ShapeMath = require(script.Parent.Parent.ShapeMath)

local ParticleLayers = {}

type Rig = { attachment: Attachment, emitter: ParticleEmitter }

local function build(layer: Types.Layer): Rig?
	local texture, flipbook = Assets.texture(layer.texture)
	if not texture then
		return nil
	end
	local attachment = Instance.new("Attachment")
	attachment.Name = "VFX_" .. layer.texture
	local emitter = Instance.new("ParticleEmitter")
	emitter.Enabled = false
	emitter.Rate = 0
	emitter.LightInfluence = 0
	for name, value in layer.props or {} do
		(emitter :: any)[name] = value
	end
	emitter.Texture = texture
	if flipbook then
		emitter.FlipbookLayout = if Assets.Textures[layer.texture].grid == 2
			then Enum.ParticleFlipbookLayout.Grid2x2
			else Enum.ParticleFlipbookLayout.Grid4x4
		emitter.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
	end
	emitter.Parent = attachment
	attachment.Parent = Workspace.Terrain
	return { attachment = attachment, emitter = emitter }
end

local function fire(ctx: Context.Context, layer: Types.Layer, count: number, getFrame: () -> CFrame?)
	local frame = getFrame()
	if not frame or count < 1 or not Assets.texture(layer.texture) then
		return
	end
	local rig = Pool.take(layer, 24, function()
		return build(layer) :: Rig
	end)
	if not rig then
		return
	end
	local emitter = rig.emitter
	local scale = (layer.props and layer.props.TimeScale) or 1
	ctx.tl:trackEmitter(emitter, scale)
	rig.attachment.WorldCFrame = frame
	local over: number = layer.over or 0
	local sent = 0
	if over == 0 then
		emitter:Emit(count)
		sent = count
	end
	ctx.tl:clip(over + emitter.Lifetime.Max / scale + 0.05, function(_, t)
		if sent < count then
			local due = math.floor(count * math.clamp(t / over, 0, 1))
			if due > sent then
				if layer.follow then
					rig.attachment.WorldCFrame = getFrame() or rig.attachment.WorldCFrame
				end
				emitter:Emit(due - sent)
				sent = due
			end
		end
		return nil
	end, function()
		ctx.tl:untrackEmitter(emitter)
		emitter:Clear()
		Pool.give(layer, rig)
	end)
end

function ParticleLayers.Emit(ctx: Context.Context, layer: Types.Layer)
	local count: number = layer.count or 1
	if count > 2 then -- los sprites únicos (destellos) nunca se recortan
		count = math.max(math.floor(count * Quality.PoolScale[ctx.tier]), 1)
	end

	local along: number? = layer.along
	if along then
		-- El tajo se dibuja en el tiempo: cada punto se enciende cuando pasa el filo.
		local points = math.max(math.floor(along * Quality.PoolScale[ctx.tier]), 2)
		for i = 1, points do
			local u = i / (points + 1)
			ctx.tl:at(ctx.tl.clock + u * ctx.step.active, function()
				fire(ctx, layer, math.max(math.floor(count / points), 1), function()
					local swing = Context.swingFrame(ctx)
					local position = swing * (ShapeMath.path(ctx.step.profile, u, 0.9) * ctx.step.radius)
					local tangent = swing:VectorToWorldSpace(ShapeMath.tangent(ctx.step.profile, u))
					return CFrame.lookAlong(position, tangent, swing.UpVector)
				end)
			end)
		end
		return
	end

	local ring: number? = layer.ring
	if ring then
		local spokes = if ctx.tier >= 3 then 8 else 5
		for i = 1, spokes do
			fire(ctx, layer, math.max(math.floor(count / spokes), 1), function()
				local base = Context.frame(ctx, layer, "ground")
				return base and base * CFrame.Angles(0, i / spokes * 2 * math.pi, 0) * CFrame.new(0, 0, -ring)
			end)
		end
		return
	end

	fire(ctx, layer, count, function()
		return Context.frame(ctx, layer, "impact")
	end)
end

return ParticleLayers
