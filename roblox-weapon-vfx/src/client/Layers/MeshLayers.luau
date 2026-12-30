--!strict
-- Mesh:    una silueta que gira, crece y se apaga (arcos, anillos, sellos, esferas).
-- Shards:  piezas sueltas que nacen a lo largo del tajo, quedan suspendidas y revientan.
-- Detonate: revienta todo lo suspendido por los golpes anteriores del combo.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage:WaitForChild("CombatVFX"):WaitForChild("Types"))
local Context = require(script.Parent.Context)
local Quality = require(script.Parent.Parent.Quality)
local ShapeMath = require(script.Parent.Parent.ShapeMath)
local Shapes = require(script.Parent.Parent.Shapes)

local MeshLayers = {}

-- shape, scale, color, trans (curvas), spin (grados), flat (aplasta en Y), hold (0..1),
-- follow (acompaña al atacante), move (studs, acelera con t²), material, rot, offset
function MeshLayers.Mesh(ctx: Context.Context, layer: Types.Layer)
	local name = Context.byStep(ctx, layer.shape)
	local styled = ShapeMath.isStyle(name)
	local frame = Context.frame(ctx, layer, if styled then "swing" else "impact")
	if not frame then
		return
	end
	local shape = Shapes.take(name, ctx.step.profile, ctx.stepIndex, 24)
	if not shape then
		return
	end
	local part = shape.part
	part.Material = layer.material or Enum.Material.Neon
	local reach = if styled then ctx.step.radius else 1
	local isLine = styled and ctx.step.profile == "SpearThrust"
	local spin = math.rad(layer.spin or 0)
	local hold: number = layer.hold or 0
	local flat: any = layer.flat
	local move: Vector3? = layer.move
	local rootAtStart = ctx.root.CFrame

	ctx.tl:clip(layer.dur or 0.25, function(alpha)
		local e = Context.ease(layer, alpha)
		local fade = if hold > 0 then math.clamp((alpha - hold) / (1 - hold), 0, 1) else alpha
		local size = Context.number(layer.scale, e, 1) * reach
		local at = frame
		if layer.follow and ctx.root.Parent then
			at = frame + (ctx.root.Position - rootAtStart.Position)
		end
		if move then
			at += move * (fade * fade)
		end
		if isLine then
			at *= CFrame.new(0, 0, (1 - e) * reach * 0.35) -- la estocada avanza, no gira
		else
			at *= CFrame.Angles(0, -spin * (1 - e), 0)
		end
		Shapes.place(shape, at, Vector3.new(size, size * Context.number(flat, e, 1), size))
		part.Color = Context.color(layer.color, fade)
		part.Transparency = Context.number(layer.trans or { 0, 1 }, fade, 0)
		return nil
	end, function()
		Shapes.give(shape)
	end)
end

type Shard = { shape: Shapes.Shape, frame: CFrame, delay: number, size: Vector3, velocity: Vector3, spin: Vector3 }

-- mode "arc" (sobre el filo) | "radial" (desde el impacto); count, size, hold, suspend,
-- burst (velocidad), color, material, trans
function MeshLayers.Shards(ctx: Context.Context, layer: Types.Layer)
	local onArc = (layer.mode or "arc") == "arc"
	local base = Context.frame(ctx, layer, if onArc then "swing" else "impact")
	if not base then
		return
	end
	local rng = Random.new()
	local count = math.ceil((layer.count or 9) * Quality.PoolScale[ctx.tier])
	local size: number = layer.size or 1.6
	local burst: number = layer.burst or 22
	local shards: { Shard } = {}
	for i = 1, count do
		local shape = Shapes.take("Spike", nil, i, 90)
		if not shape then
			break
		end
		shape.part.Material = layer.material or Enum.Material.Glass
		local u = (i - 0.5) / count
		local position: Vector3, outward: Vector3
		if onArc then
			local p = ShapeMath.path(ctx.step.profile, u, rng:NextNumber(0.35, 1))
			local tangent = ShapeMath.tangent(ctx.step.profile, u)
			position = base * (p * ctx.step.radius)
			-- Las puntas siguen el corte y se abren hacia fuera: silueta de peine roto.
			outward = base:VectorToWorldSpace((tangent + p.Unit * rng:NextNumber(0.25, 1.1)).Unit)
		else
			local dir = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-0.3, 1), rng:NextNumber(-1.2, 0.2))
			outward = base:VectorToWorldSpace(dir.Unit)
			position = base.Position + outward * rng:NextNumber(0.4, 1.2)
		end
		local length = size * rng:NextNumber(0.6, 1.4) * (if onArc then 0.6 + 0.6 * math.sin(math.pi * u) else 1)
		local side = outward:Cross(Vector3.yAxis)
		if side.Magnitude < 1e-3 then
			side = Vector3.xAxis
		end
		table.insert(shards, {
			shape = shape,
			frame = CFrame.fromMatrix(position, side.Unit, outward),
			delay = if onArc then u * ctx.step.active else 0,
			size = Vector3.new(length * 0.85, length, length * 0.4),
			velocity = outward * burst * rng:NextNumber(0.6, 1.3) + Vector3.new(0, burst * 0.25, 0),
			spin = rng:NextUnitVector() * rng:NextNumber(4, 14),
		})
	end

	local tl = ctx.tl
	local breakAt = tl.clock + (layer.hold or 0)
	local fall: number = layer.dur or 0.45
	if layer.suspend then
		table.insert(ctx.state.suspended, function()
			breakAt = math.min(breakAt, tl.clock)
		end)
	end
	local rest: number = layer.trans or 0.25

	tl:clip(math.huge, function(_, t)
		local since = tl.clock - breakAt
		for _, s in shards do
			local grow = math.clamp((t - s.delay) / 0.05, 0, 1)
			local part = s.shape.part
			local frame = s.frame
			local shrink = 1
			if since > 0 then
				local k = math.clamp(since / fall, 0, 1)
				frame = frame * CFrame.Angles(s.spin.X * since, s.spin.Y * since, s.spin.Z * since)
					+ s.velocity * since * (1 - 0.35 * k)
					+ Vector3.new(0, -38, 0) * since * since
				shrink = 1 - k * k
			end
			if grow <= 0 then
				part.Transparency = 1
				continue
			end
			Shapes.place(s.shape, frame, s.size * math.max(grow * shrink, 0.02))
			-- Destello blanco al nacer y al romperse; entre medias, vidrio quieto.
			local flash = math.max(1 - (t - s.delay) / 0.12, if since > 0 then 1 - since / 0.08 else 0, 0)
			part.Color = Context.color(layer.color, 0):Lerp(Color3.new(1, 1, 1), math.min(flash, 1))
			part.Transparency = rest * (1 - math.min(flash, 1))
		end
		return since >= fall
	end, function()
		for _, s in shards do
			Shapes.give(s.shape)
		end
	end)
end

function MeshLayers.Detonate(ctx: Context.Context, _: Types.Layer)
	local list = ctx.state.suspended
	ctx.state.suspended = {}
	for _, detonate in list do
		detonate()
	end
end

return MeshLayers
