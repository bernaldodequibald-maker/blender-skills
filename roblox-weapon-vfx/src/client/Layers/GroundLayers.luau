--!strict
-- Capa de mundo. Cada pieza lanza su propio Raycast, así que se adapta a pendientes,
-- bordes y escalones, y copia material y color del piso real.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("CombatVFX")
local Assets = require(Shared:WaitForChild("Assets"))
local Types = require(Shared:WaitForChild("Types"))
local Context = require(script.Parent.Context)
local Pool = require(script.Parent.Parent.Pool)
local Quality = require(script.Parent.Parent.Quality)
local Shapes = require(script.Parent.Parent.Shapes)
local World = require(script.Parent.Parent.World)

local GroundLayers = {}

local BLOCK_CAP = 420

local function takeBlock(): BasePart?
	return Pool.take("GroundBlock", BLOCK_CAP, function()
		local part = Instance.new("Part")
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		World.setup(part)
		return part
	end)
end

local function giveBlock(part: BasePart)
	part.CFrame = Pool.PARK
	Pool.give("GroundBlock", part)
end

local function backOut(x: number): number
	local k = x - 1
	return 1 + 2.7 * k * k * k + 1.7 * k * k
end

-- Losas del propio suelo que saltan en anillo, se quedan y se hunden.
-- count, radius, size, tilt (grados), hold
function GroundLayers.Crater(ctx: Context.Context, layer: Types.Layer)
	local center = Context.frame(ctx, layer, "ground")
	if not center then
		return
	end
	local rng = Random.new()
	local count = math.ceil((layer.count or 11) * Quality.PoolScale[ctx.tier])
	local radius: number, size: number = layer.radius or 4.5, layer.size or 2
	type Rock = { part: BasePart, frame: CFrame, height: number, delay: number }
	local rocks: { Rock } = {}
	-- outer: segundo anillo de bloques sueltos y más grandes, como en los remates de TSBG.
	local outer = math.ceil((layer.outer or 0) * Quality.PoolScale[ctx.tier])
	local inner = size
	for i = 1, count + outer do
		local far = i > count
		local angle = (i + rng:NextNumber(-0.3, 0.3)) / (if far then outer else count) * 2 * math.pi
		local r = radius * (if far then rng:NextNumber(1.7, 2.2) else rng:NextNumber(0.82, 1.2))
		size = inner * (if far then rng:NextNumber(0.6, 1.5) else 1)
		local spot = center * Vector3.new(math.sin(angle) * r, 0, math.cos(angle) * r)
		local g = World.ground(spot + Vector3.new(0, 4, 0), 8)
		local part = if g then takeBlock() else nil
		if not g or not part then
			continue
		end
		local height = size * rng:NextNumber(0.35, 0.6)
		part.Size = Vector3.new(size * rng:NextNumber(0.8, 1.9), height, size * rng:NextNumber(0.6, 1.2))
		part.Material = g.material
		part.Color = g.color:Lerp(Color3.new(0, 0, 0), rng:NextNumber(0.02, 0.22))
		part.Transparency = 0
		local outward = spot - center.Position
		-- Borde interior hundido, exterior levantado: se lee como cráter.
		local tilt = math.rad(layer.tilt or 32) * rng:NextNumber(0.6, 1.3)
		local frame = World.align(g.position, g.normal, outward)
			* CFrame.Angles(tilt, rng:NextNumber(-0.35, 0.35), rng:NextNumber(-0.2, 0.2))
		table.insert(rocks, { part = part, frame = frame, height = height, delay = rng:NextNumber(0, 0.05) })
	end
	local hold: number = layer.hold or 2.2
	ctx.tl:clip(hold + 0.8, function(_, t)
		for _, rock in rocks do
			local up = backOut(math.clamp((t - rock.delay) / 0.16, 0, 1))
			local sink = math.clamp((t - hold - rock.delay * 6) / 0.5, 0, 1)
			local y = rock.height * (-1.1 + 1.25 * up) - sink * sink * (inner * 1.5 + 1)
			rock.part.CFrame = rock.frame + Vector3.new(0, y, 0)
		end
		return nil
	end, function()
		for _, rock in rocks do
			giveBlock(rock.part)
		end
	end)
end

-- Grietas ramificadas. angular = quiebros secos; si no, serpentean.
-- branches, nodes, length, width, color (curva: caliente -> frío), trans, hold, material
function GroundLayers.Cracks(ctx: Context.Context, layer: Types.Layer)
	local center = Context.frame(ctx, layer, "ground")
	if not center then
		return
	end
	local rng = Random.new()
	local branches = math.max(math.ceil((layer.branches or 6) * Quality.PoolScale[ctx.tier]), 3)
	local nodes: number = layer.nodes or 4
	local segment = (layer.length or 8) / nodes
	type Piece = { part: BasePart, frame: CFrame, length: number, width: number, at: number }
	local pieces: { Piece } = {}
	for b = 1, branches do
		local heading = (b + rng:NextNumber(-0.35, 0.35)) / branches * 2 * math.pi
		local previous = center.Position
		local curve = rng:NextNumber(-0.35, 0.35)
		for n = 1, nodes do
			heading += if layer.angular then rng:NextNumber(0.35, 0.75) * (if n % 2 == 0 then 1 else -1) else curve + rng:NextNumber(-0.15, 0.15)
			local length = segment * rng:NextNumber(0.75, 1.25)
			local step = center:VectorToWorldSpace(Vector3.new(math.sin(heading), 0, math.cos(heading))) * length
			local g = World.ground(previous + step + Vector3.new(0, 3, 0), 6)
			local part = if g then takeBlock() else nil
			if not g or not part then
				break
			end
			local target = g.position + g.normal * 0.05
			local delta = target - previous
			local mid = previous + delta / 2
			part.Material = layer.material or Enum.Material.Neon
			table.insert(pieces, {
				part = part,
				frame = World.align(mid, g.normal, delta),
				length = delta.Magnitude + 0.08,
				width = (layer.width or 0.45) * (1 - (n - 1) / nodes) * rng:NextNumber(0.75, 1.25),
				at = (n - 1) * 0.022,
			})
			previous = target
		end
	end
	ctx.tl:clip(layer.dur or 1.6, function(alpha, t)
		local color = Context.color(layer.color, alpha)
		local trans = Context.number(layer.trans or { 0, 0, 0, 1 }, alpha, 0)
		for _, p in pieces do
			local grow = math.clamp((t - p.at) / 0.04, 0, 1)
			p.part.Size = Vector3.new(math.max(p.width * grow, 0.05), 0.06, math.max(p.length * grow, 0.05))
			p.part.CFrame = p.frame
			p.part.Color = color
			p.part.Transparency = if grow > 0 then trans else 1
		end
		return nil
	end, function()
		for _, p in pieces do
			giveBlock(p.part)
		end
	end)
end

-- Cortes rectos y largos que cruzan el objetivo y se enfrían: nacen anchos y brillantes
-- y se afinan hasta desaparecer. Cada corte sigue el terreno por tramos.
-- count, length, width, color (curva), dur, every, even, grid (separación: cruza en #)
function GroundLayers.Cuts(ctx: Context.Context, layer: Types.Layer)
	local center = Context.frame(ctx, layer, "ground")
	if not center then
		return
	end
	local rng = Random.new()
	local count = math.max(math.ceil((layer.count or 4) * Quality.PoolScale[ctx.tier]), 2)
	local parts = 3
	type Cut = { part: BasePart, frame: CFrame, length: number, at: number }
	local cuts: { Cut } = {}
	for i = 1, count do
		local heading = (i + (if layer.even then 0 else rng:NextNumber(-0.35, 0.35))) / count * math.pi
		local dir = center:VectorToWorldSpace(Vector3.new(math.sin(heading), 0, math.cos(heading)))
		local side = dir:Cross(center.UpVector) * (if layer.even then 0 else rng:NextNumber(-2.5, 2.5))
		if layer.grid then
			heading = 0.35 + (i % 2) * math.pi / 2
			dir = center:VectorToWorldSpace(Vector3.new(math.sin(heading), 0, math.cos(heading)))
			side = dir:Cross(center.UpVector) * layer.grid * (if i <= 2 then -0.5 else 0.5)
		end
		local length = (layer.length or 26) * (if layer.even then 1 else rng:NextNumber(0.7, 1.15)) / parts
		for k = 1, parts do
			local spot = center.Position + side + dir * length * (k - (parts + 1) / 2)
			local g = World.ground(spot + Vector3.new(0, 4, 0), 8)
			local part = if g then takeBlock() else nil
			if g and part then
				part.Material = layer.material or Enum.Material.Neon
				table.insert(cuts, {
					part = part,
					frame = World.align(g.position + g.normal * 0.04, g.normal, dir),
					length = length + 0.05,
					at = (i - 1) * (layer.every or 0.05) + (k - 1) * 0.012,
				})
			end
		end
	end
	local width: number = layer.width or 0.6
	local dur: number = layer.dur or 1.3
	ctx.tl:clip(dur + count * (layer.every or 0.05), function(_, t)
		for _, cut in cuts do
			local a = math.clamp((t - cut.at) / dur, 0, 1)
			local w = width * (1 - a) ^ 1.3
			cut.part.Size = Vector3.new(math.max(w, 0.05), 0.08, cut.length)
			cut.part.CFrame = cut.frame
			cut.part.Color = Context.color(layer.color, a)
			cut.part.Transparency = if t < cut.at or a >= 1 then 1 else 0
		end
		return nil
	end, function()
		for _, cut in cuts do
			giveBlock(cut.part)
		end
	end)
end

-- Agujas que brotan del suelo. count, radius, size, lean (grados hacia fuera), hold, color
function GroundLayers.Spikes(ctx: Context.Context, layer: Types.Layer)
	local center = Context.frame(ctx, layer, "ground")
	if not center then
		return
	end
	local rng = Random.new()
	local count = math.ceil((layer.count or 8) * Quality.PoolScale[ctx.tier])
	type Spike = { shape: Shapes.Shape, frame: CFrame, size: Vector3, delay: number }
	local spikes: { Spike } = {}
	for i = 1, count do
		local angle = (i + rng:NextNumber(-0.25, 0.25)) / count * 2 * math.pi
		local r = (layer.radius or 3.5) * rng:NextNumber(0.55, 1.15)
		local spot = center * Vector3.new(math.sin(angle) * r, 0, math.cos(angle) * r)
		local g = World.ground(spot + Vector3.new(0, 4, 0), 8)
		local shape = if g then Shapes.take("Spike", nil, i, 90) else nil
		if not g or not shape then
			continue
		end
		shape.part.Material = layer.material or Enum.Material.Glass
		local lean = math.rad(layer.lean or 28) * rng:NextNumber(0.5, 1.4)
		local length = (layer.size or 4) * rng:NextNumber(0.5, 1.3)
		table.insert(spikes, {
			shape = shape,
			frame = World.align(g.position - g.normal * 0.2, g.normal, spot - center.Position) * CFrame.Angles(-lean, 0, 0),
			size = Vector3.new(length, length, length * 0.8),
			delay = rng:NextNumber(0, 0.06),
		})
	end
	local hold: number = layer.hold or 0.9
	ctx.tl:clip(hold + 0.35, function(_, t)
		for _, s in spikes do
			local up = backOut(math.clamp((t - s.delay) / 0.12, 0, 1))
			local gone = math.clamp((t - hold - s.delay * 3) / 0.2, 0, 1)
			local flash = math.clamp(1 - (t - s.delay) / 0.18, 0, 1)
			local thin = 1 - gone
			Shapes.place(s.shape, s.frame, s.size * Vector3.new(math.max(thin, 0.02), math.max(up * thin, 0.02), math.max(thin, 0.02)))
			s.shape.part.Color = Context.color(layer.color, math.clamp(t / hold, 0, 1)):Lerp(Color3.new(1, 1, 1), flash)
			s.shape.part.Transparency = (layer.trans or 0.2) * (1 - flash)
		end
		return nil
	end, function()
		for _, s in spikes do
			Shapes.give(s.shape)
		end
	end)
end

-- Trozos balísticos sin física del motor: una curva por pieza y un rebote.
-- count, speed, up, size, dur, floor (copia el piso), color, material, gravity,
-- ring (nacen a esa distancia), slab (placas planas y grandes que salen hacia la cámara)
function GroundLayers.Debris(ctx: Context.Context, layer: Types.Layer)
	local base = Context.frame(ctx, layer, "ground")
	if not base then
		return
	end
	local rng = Random.new()
	local ground = ctx.ground
	local count = math.ceil((layer.count or 10) * Quality.PoolScale[ctx.tier])
	local gravity: number = layer.gravity or 70
	type Chip = { part: BasePart, size: Vector3, from: Vector3, velocity: Vector3, spin: Vector3, land: number }
	local chips: { Chip } = {}
	for i = 1, count do
		local part = takeBlock()
		if not part then
			break
		end
		if layer.floor and ground then
			part.Material, part.Color = ground.material, ground.color:Lerp(Color3.new(0, 0, 0), rng:NextNumber(0, 0.3))
		else
			part.Material = layer.material or Enum.Material.Slate
			part.Color = Context.color(layer.color, rng:NextNumber())
		end
		part.Transparency = 0
		local size: number = (layer.size or 0.7) * (if layer.slab then rng:NextNumber(0.7, 1.2) else rng:NextNumber(0.4, 1.4))
		local angle = rng:NextNumber(0, 2 * math.pi)
		if layer.slab and i == 1 then -- una sola pasa junto a la cámara
			local v = Workspace.CurrentCamera.CFrame.Position - base.Position
			angle = math.atan2(v.X, v.Z) + rng:NextNumber(-0.9, 0.9)
		end
		local out = (layer.speed or 20) * rng:NextNumber(0.4, 1.1)
		local up = (layer.up or 30) * rng:NextNumber(0.6, 1.2)
		local drop = if ground then math.max(base.Position.Y - ground.position.Y, 0) else 20
		table.insert(chips, {
			part = part,
			size = if layer.slab
				then Vector3.new(size, math.max(size * 0.07, 0.25), size * rng:NextNumber(0.5, 0.8))
				else Vector3.new(size, size * 0.35, size * rng:NextNumber(0.7, 1.4)),
			from = Vector3.new(math.sin(angle), 0, math.cos(angle)) * (layer.ring or 0),
			velocity = Vector3.new(math.sin(angle) * out, up, math.cos(angle) * out),
			spin = rng:NextUnitVector() * (if layer.slab then rng:NextNumber(3, 7) else rng:NextNumber(5, 16)),
			land = (up + math.sqrt(up * up + 2 * gravity * drop)) / gravity,
		})
	end
	ctx.tl:clip(layer.dur or 1.4, function(alpha, t)
		local shrink = math.max(1 - math.clamp((alpha - 0.75) / 0.25, 0, 1), 0.02)
		for _, c in chips do
			local f = math.min(t, c.land)
			local after = math.clamp(t - c.land, 0, 0.3)
			local offset = c.from + c.velocity * f - Vector3.new(0, gravity * f * f / 2, 0)
			-- Rebote corto y arrastre final.
			offset += Vector3.new(c.velocity.X, 0, c.velocity.Z) * 0.25 * after
			offset += Vector3.new(0, math.sin(after / 0.3 * math.pi) * 0.6, 0)
			local turn = c.spin * (f + after * 0.5)
			c.part.Size = c.size * shrink
			c.part.CFrame = CFrame.new(base.Position + offset) * CFrame.Angles(turn.X, turn.Y, turn.Z)
		end
		return nil
	end, function()
		for _, c in chips do
			giveBlock(c.part)
		end
	end)
end

type DecalRig = { part: BasePart, decal: Decal }

-- Marca proyectada en el suelo. texture, scale (curva en studs), color, trans, dur
function GroundLayers.Decal(ctx: Context.Context, layer: Types.Layer)
	local texture = Assets.texture(layer.texture)
	local frame = Context.frame(ctx, layer, "ground")
	if not texture or not frame then
		return
	end
	local rig: DecalRig? = Pool.take(layer, 10, function()
		local part = Instance.new("Part")
		part.Transparency = 1
		World.setup(part)
		local decal = Instance.new("Decal")
		decal.Face = Enum.NormalId.Top
		decal.Texture = texture
		decal.Parent = part
		return { part = part :: BasePart, decal = decal }
	end)
	if not rig then
		return
	end
	local turned = frame * CFrame.Angles(0, math.random() * 2 * math.pi, 0)
	ctx.tl:clip(layer.dur or 3, function(alpha)
		local size = Context.number(layer.scale, Context.ease(layer, math.min(alpha * 4, 1)), 8)
		rig.part.Size = Vector3.new(size, 0.05, size)
		rig.part.CFrame = turned
		rig.decal.Color3 = Context.color(layer.color, alpha)
		rig.decal.Transparency = Context.number(layer.trans or { 0, 0, 1 }, alpha, 0)
		return nil
	end, function()
		rig.part.CFrame = Pool.PARK
		Pool.give(layer, rig)
	end)
end

return GroundLayers
