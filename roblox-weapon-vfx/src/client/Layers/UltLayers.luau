--!strict
-- Orbit: rocas o cristales que se levantan, giran alrededor de un punto y salen lanzados.
-- Wings: abanicos de plumas que se abren a la espalda.
-- Ridge: el suelo se parte en V hacia delante y deja dos paredes de losas.

local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage:WaitForChild("CombatVFX"):WaitForChild("Types"))
local Assets = require(ReplicatedStorage:WaitForChild("CombatVFX"):WaitForChild("Assets"))
local Context = require(script.Parent.Context)
local Pool = require(script.Parent.Parent.Pool)
local Quality = require(script.Parent.Parent.Quality)
local RibbonLayers = require(script.Parent.RibbonLayers)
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

-- Alas de plumas pegadas a la espalda (o a `frame`, si se indica). Cada pluma es una hoja
-- de tinta sobre otra de color.
-- count (por ala), length, open (curva 0..1: plegadas -> abanico), sweep (curva, grados
-- hacia delante), color, edge, trans, dur
local function drawnWings(ctx: Context.Context, layer: Types.Layer, torso: BasePart, fixed: CFrame?)
	local count = math.max(math.ceil((layer.count or 8) * 1.4 * Quality.PoolScale[ctx.tier]), 4)
	type Plume = { rig: any, side: number, u: number, row: number, late: number }
	local plumes: { Plume } = {}
	local key = ""
	-- Dos filas: remeras largas y, encima, coberteras cortas.
	for row = 1, 2 do
		local n = if row == 1 then count else math.ceil(count * 0.7)
		for side = -1, 1, 2 do
			for i = 1, n do
				local rig, name = RibbonLayers.ribbon("TX_Feather", 130)
				key = name
				if rig then
					rig.beam.ZOffset = row * 0.15
					table.insert(plumes, { rig = rig, side = side, u = (i - 1) / (n - 1), row = row, late = (i * 0.618) % 1 })
				end
			end
		end
	end
	local length: number, dur: number = layer.length or 5, layer.dur or 0.6
	ctx.tl:clip(dur, function(alpha, t)
		local base = fixed or torso.CFrame * CFrame.new(0, 0.5, 0.6)
		local eye = Workspace.CurrentCamera.CFrame.Position
		local trans = Context.number(layer.trans or { 0, 0, 0, 1 }, alpha, 0)
		local color = Context.color(layer.edge or layer.color, alpha)
		for _, p in plumes do
			-- Las puntas llegan tarde: el ala se abre como un látigo, no de una pieza.
			local a = math.clamp(alpha - 0.09 * p.u, 0, 1)
			local open = Context.number(layer.open or { 0, 1, 1, 0.9 }, a, 1)
			local sweep = math.rad(Context.number(layer.sweep or { -30, 25, 10 }, a, 0))
			local angle = math.rad(-82 + (26 + 124 * p.u) * open) + math.sin(t * 22 + p.late * 6) * 0.025
			local out = CFrame.Angles(0, -sweep * p.side * (0.4 + p.u), 0) * Vector3.new(math.cos(angle) * p.side, math.sin(angle), 0.18 - 0.1 * p.row)
			local dir = base:VectorToWorldSpace(out).Unit
			local drop = base:VectorToWorldSpace(Vector3.new(math.sin(angle) * p.side, -math.cos(angle), 0)).Unit -- hacia abajo del ala
			local s = length * (0.55 + 0.45 * math.sin(math.pi * (0.16 + 0.6 * p.u))) * (0.35 + 0.65 * open) * (if p.row == 1 then 1.1 else 0.56) * (0.94 + 0.12 * p.late)
			local root = base.Position + base:VectorToWorldSpace(Vector3.new(p.side * (0.25 + p.u * length * 0.26 * open), p.u * length * 0.17 * open, 0))
			local near = (root + dir * s * 0.5 - eye).Magnitude
			local hide = math.max(trans, 1 - math.clamp((near - s * 0.55 - 2) / 4, 0, 1))
			-- Sale recta y se vence hacia abajo en la punta.
			local d0, d1 = (dir - drop * 0.12).Unit, (dir + drop * 0.5).Unit
			local face = d0:Cross(drop).Unit
			p.rig.a0.WorldCFrame = CFrame.fromMatrix(root, d0, face)
			p.rig.a1.WorldCFrame = CFrame.fromMatrix(root + dir * s + drop * s * 0.1, d1, face)
			local beam = p.rig.beam
			beam.CurveSize0, beam.CurveSize1 = s * 0.33, s * 0.33
			beam.Width0, beam.Width1 = s * 0.36, s * 0.3
			beam.Color = ColorSequence.new(color)
			beam.Brightness = 3
			beam.Transparency = NumberSequence.new(math.clamp(hide, 0, 1))
			beam.Enabled = hide < 0.99
		end
		return nil
	end, function()
		for _, p in plumes do
			p.rig.beam.Enabled = false
			Pool.give(key, p.rig)
		end
	end)
end

function UltLayers.Wings(ctx: Context.Context, layer: Types.Layer)
	local character = ctx.character
	local found = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	local torso = if found and found:IsA("BasePart") then found else ctx.root
	local fixed = if layer.frame then Context.frame(ctx, layer, "stage") else nil
	if Assets.texture("TX_Feather") then
		drawnWings(ctx, layer, torso, fixed)
		return
	end
	local count = math.max(math.ceil((layer.count or 7) * Quality.PoolScale[ctx.tier]), 3)
	type Quill = { ink: Shapes.Shape, rim: Shapes.Shape?, side: number, u: number }
	local quills: { Quill } = {}
	for side = -1, 1, 2 do
		for i = 1, count do
			local ink = Shapes.take("Feather", nil, 1, 120)
			if ink then
				ink.part.Material = Enum.Material.Neon
				local rim = Shapes.take("Feather", nil, 1, 120)
				if rim then
					rim.part.Material = Enum.Material.Neon
				end
				table.insert(quills, { ink = ink, rim = rim, side = side, u = (i - 1) / (count - 1) })
			end
		end
	end
	local length: number = layer.length or 5
	ctx.tl:clip(layer.dur or 0.6, function(alpha)
		local base = fixed or torso.CFrame * CFrame.new(0, 0.5, 0.6)
		local open = Context.number(layer.open or { 0, 1, 1, 0.9 }, alpha, 1)
		local eye = Workspace.CurrentCamera.CFrame.Position
		local sweep = math.rad(Context.number(layer.sweep or { -30, 25, 10 }, alpha, 0))
		local trans = Context.number(layer.trans or { 0, 0, 0, 1 }, alpha, 0)
		for _, q in quills do
			-- u = 0 pluma de abajo, 1 la de la punta del ala. Cerradas cuelgan juntas.
			local angle = math.rad(-80 + (30 + 118 * q.u) * open)
			local out = CFrame.Angles(0, -sweep * q.side * (0.4 + q.u), 0) * Vector3.new(math.cos(angle) * q.side, math.sin(angle), 0.18)
			local dir = base:VectorToWorldSpace(out).Unit
			local flat = base.LookVector:Cross(dir).Unit
			local s = length * (0.55 + 0.45 * math.sin(math.pi * (0.2 + 0.62 * q.u))) * (0.35 + 0.65 * open)
			-- Raíces repartidas sobre el brazo del ala, no todas en un punto.
			local root = base.Position + base:VectorToWorldSpace(Vector3.new(q.side * (0.3 + q.u * length * 0.24 * open), q.u * length * 0.16 * open, 0))
			local frame = CFrame.fromMatrix(root, flat * q.side, flat:Cross(dir) * q.side, -dir)
			-- Lo que queda pegado a la cámara se aparta: nunca tapa el golpe.
			local near = (root + dir * s * 0.5 - eye).Magnitude
			local hide = math.max(trans, 1 - math.clamp((near - s * 0.55 - 2) / 4, 0, 1))
			Shapes.place(q.ink, frame, Vector3.new(s * 1.2, s * 0.8, s))
			q.ink.part.Color = Context.color(layer.color, alpha)
			q.ink.part.Transparency = hide
			if q.rim then
				-- Más ancha y más fina: asoma como un filo de color por las dos caras.
				Shapes.place(q.rim, frame, Vector3.new(s * 1.55, s * 0.25, s * 1.05))
				q.rim.part.Color = Context.color(layer.edge or layer.color, alpha)
				q.rim.part.Transparency = hide
			end
		end
		return nil
	end, function()
		for _, q in quills do
			Shapes.give(q.ink)
			if q.rim then
				Shapes.give(q.rim)
			end
		end
	end)
end

return UltLayers
