--!strict
-- Orbit: rocas o cristales que se levantan, giran alrededor de un punto y salen lanzados.
-- Ridge: el suelo se parte en V hacia delante y deja dos paredes de losas.

local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage:WaitForChild("CombatVFX"):WaitForChild("Types"))
local Context = require(script.Parent.Context)
local Quality = require(script.Parent.Parent.Quality)
local Shapes = require(script.Parent.Parent.Shapes)
local World = require(script.Parent.Parent.World)

local UltLayers = {}

-- count, shape ("Block" | "Spike"), size, radius (curva), rise (curva de altura), spread
-- (reparto vertical), turns (vueltas en total), fling (velocidad final), floor (copia el
-- piso), color, material, trans, dur, even, funnel (más ancho arriba: tornado)
function UltLayers.Orbit(ctx: Context.Context, layer: Types.Layer)
	local base = Context.frame(ctx, layer, "ground")
	if not base then
		return
	end
	local rng = Random.new()
	local shapeName: string = layer.shape or "Block"
	local count = math.ceil((layer.count or 12) * Quality.PoolScale[ctx.tier])
	type Rock = { shape: Shapes.Shape, angle: number, height: number, reach: number, speed: number, size: Vector3, spin: Vector3, tone: Color3 }
	local rocks: { Rock } = {}
	for i = 1, count do
		local shape = Shapes.take(shapeName, nil, i, 90)
		if not shape then
			break
		end
		local s: number = (layer.size or 1.6) * (if layer.even then 1 else rng:NextNumber(0.45, 1.5))
		local tone = Context.color(layer.color, rng:NextNumber())
		if layer.floor and ctx.ground then
			shape.part.Material = ctx.ground.material
			tone = ctx.ground.color:Lerp(Color3.new(0, 0, 0), rng:NextNumber(0.05, 0.4))
		else
			shape.part.Material = layer.material or Enum.Material.Slate
		end
		shape.part.Color = tone
		table.insert(rocks, {
			shape = shape,
			angle = (i + (if layer.even then 0 else rng:NextNumber(-0.4, 0.4))) / count * 2 * math.pi,
			height = if layer.even then 0 else rng:NextNumber(0, 1),
			reach = if layer.even then 1 else rng:NextNumber(0.75, 1.25),
			speed = if layer.even then 1 else rng:NextNumber(0.8, 1.35),
			size = if shapeName == "Spike" then Vector3.new(s * 0.8, s, s * 0.8) else Vector3.new(s, s * rng:NextNumber(0.5, 1), s * rng:NextNumber(0.6, 1.1)) / 2,
			spin = rng:NextUnitVector() * (if layer.even then 1.2 else rng:NextNumber(1, 6)),
			tone = tone,
		})
	end
	local dur: number = layer.dur or 2
	local fling: number? = layer.fling
	local tail = if fling then 0.6 else 0.2
	ctx.tl:clip(dur + tail, function(_, t)
		local a = math.clamp(t / dur, 0, 1)
		local late = math.max(t - dur, 0)
		local radius = Context.number(layer.radius, a, 8)
		local rise = Context.number(layer.rise, a, 4)
		for _, r in rocks do
			local height = rise + r.height * (layer.spread or 0) * math.min(a * 5, 1)
			local wide = if layer.funnel then 1 + height * layer.funnel else 1
			local angle = r.angle + a * (layer.turns or 0) * r.speed * 2 * math.pi
			local out = radius * r.reach * wide + late * (fling or 0)
			local spot = base * Vector3.new(math.sin(angle) * out, height + late * (fling or 0) * 0.25 - late * late * 40, math.cos(angle) * out)
			local grow = math.clamp(t / 0.15, 0, 1) * (1 - math.clamp(late / tail, 0, 1) ^ 2)
			Shapes.place(r.shape, CFrame.new(spot) * CFrame.Angles(r.spin.X * t, r.spin.Y * t, r.spin.Z * t), r.size * math.max(grow, 0.02))
			r.shape.part.Transparency = layer.trans or 0
		end
		return nil
	end, function()
		for _, r in rocks do
			Shapes.give(r.shape)
		end
	end)
end

-- count (losas por lado), length, spread (grados), size, rows, every, hold
function UltLayers.Ridge(ctx: Context.Context, layer: Types.Layer)
	local base = Context.frame(ctx, layer, "ground")
	if not base then
		return
	end
	local rng = Random.new()
	type Slab = { shape: Shapes.Shape, frame: CFrame, size: Vector3, at: number }
	local slabs: { Slab } = {}
	local count = math.max(math.ceil((layer.count or 14) * Quality.PoolScale[ctx.tier]), 4)
	local length: number, size: number = layer.length or 60, layer.size or 4
	for side = -1, 1, 2 do
		local g = World.ground(base.Position + Vector3.new(0, 6, 0), 16)
		for i = 1, count do
			local far = i / count
			local angle = math.rad((layer.spread or 16) + rng:NextNumber(-5, 5)) * side
			local d = 5 + length * far
			local spot = base * Vector3.new(math.sin(angle) * d, 0, -math.cos(angle) * d)
			-- Un raycast por cada dos losas: la vecina comparte piso.
			if i % 2 == 1 then
				g = World.ground(spot + Vector3.new(0, 6, 0), 16)
			end
			local shape = if g then Shapes.take("Block", nil, i, 90) else nil
			if not g or not shape then
				continue
			end
			shape.part.Material = g.material
			shape.part.Color = g.color:Lerp(Color3.new(0, 0, 0), rng:NextNumber(0, 0.3))
			shape.part.Transparency = 0
			local s = size * (0.6 + 1.5 * far) * rng:NextNumber(0.7, 1.3)
			-- Cada losa se vuelca hacia fuera de la zanja, como en el golpe serio.
			local frame = World.align(Vector3.new(spot.X, g.position.Y, spot.Z), g.normal, base.LookVector)
				* CFrame.Angles(rng:NextNumber(-0.35, 0.35), rng:NextNumber(-0.7, 0.7), -side * rng:NextNumber(0.35, 0.95))
			table.insert(slabs, {
				shape = shape, frame = frame, at = far * (layer.over or 0.25),
				size = Vector3.new(s * 0.32, s, s * rng:NextNumber(0.7, 1.2)) / 2,
			})
		end
	end
	local hold: number = layer.hold or 3
	ctx.tl:clip(hold + 0.8, function(_, t)
		for _, s in slabs do
			local k = math.clamp((t - s.at) / 0.14, 0, 1)
			local up = 1 + 2.7 * (k - 1) ^ 3 + 1.7 * (k - 1) ^ 2
			local sink = math.clamp((t - hold - s.at) / 0.55, 0, 1)
			Shapes.place(s.shape, s.frame + Vector3.new(0, s.size.Y * (2 * up - 1.6) - sink * sink * s.size.Y * 3, 0), s.size)
		end
		return nil
	end, function()
		for _, s in slabs do
			Shapes.give(s.shape)
		end
	end)
end

-- Rayos quebrados: polilínea de Neon que se vuelve a sortear cada `every` segundos.
-- count, length, nodes, width, color, dur, every, jag, to (Vector3 en el marco: extremo fijo),
-- front (studs hacia la cámara: para que un núcleo oscuro no quede dentro del claro)
function UltLayers.Bolt(ctx: Context.Context, layer: Types.Layer)
	local base = Context.frame(ctx, layer, "impact")
	if not base then
		return
	end
	local rng = Random.new()
	local count = math.max(math.ceil((layer.count or 4) * Quality.PoolScale[ctx.tier]), 1)
	local nodes: number = layer.nodes or 6
	local parts: { Shapes.Shape } = {}
	for i = 1, count * nodes do
		local shape = Shapes.take("Block", nil, i, 90)
		if not shape then
			break
		end
		shape.part.Material = Enum.Material.Neon
		table.insert(parts, shape)
	end
	local nextAt = 0
	local width: number = layer.width or 0.35
	ctx.tl:clip(layer.dur or 0.5, function(alpha, t)
		local color = Context.color(layer.color, alpha)
		if t >= nextAt then
			nextAt = t + (layer.every or 0.066)
			local origin: CFrame = if layer.follow then Context.frame(ctx, layer, "impact") or base else base
			local toCamera = Workspace.CurrentCamera.CFrame.LookVector
			for b = 0, count - 1 do
				local dir = rng:NextUnitVector()
				if layer.up then
					dir = Vector3.new(dir.X, math.abs(dir.Y), dir.Z)
				end
				local goal: Vector3 = if layer.to then origin * (layer.to :: Vector3) else origin.Position + dir * (layer.length or 8) * rng:NextNumber(0.6, 1.2)
				local previous = origin.Position + (if layer.to then Vector3.zero else dir * (layer.inner or 0))
				local span = goal - previous
				for n = 1, nodes do
					local shape = parts[b * nodes + n]
					if not shape then
						break
					end
					local jag = if n == nodes and layer.to then 0 else (layer.jag or 0.16) * span.Magnitude
					local point = previous + (goal - previous) / (nodes - n + 1) + rng:NextUnitVector() * jag
					local delta = point - previous
					local side = delta:Cross(toCamera)
					side = if side.Magnitude < 1e-3 then Vector3.xAxis else side.Unit
					local axis = if delta.Magnitude < 1e-3 then Vector3.yAxis else delta.Unit
					local w = if nodes == 1 then width else width * (1.15 - n / nodes)
					Shapes.place(shape, CFrame.fromMatrix(previous + delta / 2 - toCamera * (layer.front or 0), side, axis), Vector3.new(w, delta.Magnitude + w, w * 0.4) / 2)
					previous = point
				end
			end
		end
		local trans = Context.number(layer.trans or { 0, 0, 1 }, alpha, 0)
		for _, shape in parts do
			shape.part.Color = color
			shape.part.Transparency = trans
		end
		return nil
	end, function()
		for _, shape in parts do
			Shapes.give(shape)
		end
	end)
end

return UltLayers
