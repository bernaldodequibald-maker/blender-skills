--!strict
-- DECORADO de las ultis de cine: lo que convierte una plaza cualquiera en otro sitio.
-- Halo:    resplandor plano que mira a la cámara, del tamaño que haga falta (horizonte, corona, contraluz).
-- Moon:    luna que sale, se eclipsa y se parte en dos.
-- Pillars: monolitos que brotan del suelo, revientan si alguien los atraviesa y se deslizan si los cortan.
-- Web:     cadenas espectrales que salen disparadas de fuera de plano y sujetan un punto.
-- Los tiempos `till`, `cut` y los de cada monolito se escriben en segundos de ESCENA: Clip los reajusta.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Types = require(ReplicatedStorage:WaitForChild("CombatVFX"):WaitForChild("Types"))
local Context = require(script.Parent.Context)
local Pool = require(script.Parent.Parent.Pool)
local Quality = require(script.Parent.Parent.Quality)
local RibbonLayers = require(script.Parent.RibbonLayers)
local Shapes = require(script.Parent.Parent.Shapes)
local World = require(script.Parent.Parent.World)

local SetLayers = {}

local V = Vector3.new
local BLACK = Color3.new(0, 0, 0)

local function backOut(x: number): number
	local k = x - 1
	return 1 + 2.7 * k * k * k + 1.7 * k * k
end

-- width, height (curvas), color, trans, dur, follow, bright, emission, texture, tilt (grados),
-- world = true: de pie sobre el mundo (horizonte) en vez de sobre la pantalla
function SetLayers.Halo(ctx: Context.Context, layer: Types.Layer)
	local base = Context.frame(ctx, layer, "stage")
	if not base then
		return
	end
	local found, key = RibbonLayers.ribbon(layer.texture or "TX_Glow", 24)
	local rig = found
	if not rig then
		return
	end
	local beam = rig.beam
	beam.CurveSize0, beam.CurveSize1 = 0, 0
	beam.LightEmission = layer.emission or 1
	beam.ZOffset = layer.z or 0
	ctx.tl:clip(layer.dur or 1, function(alpha)
		local frame: CFrame = if layer.follow then Context.frame(ctx, layer, "stage") or base else base
		local wide = Context.number(layer.width, alpha, 20)
		local tall = Context.number(layer.height or layer.width, alpha, 20)
		local camera = Workspace.CurrentCamera.CFrame
		local up = if layer.world then Vector3.yAxis else camera.UpVector
		if layer.tilt then
			local a = math.rad(layer.tilt)
			up = up * math.cos(a) + camera.RightVector * math.sin(a)
		end
		local side = camera.RightVector
		rig.a0.WorldCFrame = CFrame.fromMatrix(frame.Position - up * tall / 2, up, side)
		rig.a1.WorldCFrame = CFrame.fromMatrix(frame.Position + up * tall / 2, up, side)
		beam.Width0, beam.Width1 = wide, wide
		beam.Color = ColorSequence.new(Context.color(layer.color, alpha))
		beam.Brightness = layer.bright or 1
		beam.Transparency = NumberSequence.new(math.clamp(Context.number(layer.trans or { 0, 1 }, alpha, 0), 0, 1))
		beam.Enabled = true
		return nil
	end, function()
		beam.Enabled = false
		beam.LightEmission = 0
		Pool.give(key, rig)
	end)
end

-- Manchas de la luna: { x, y, radio } en radios de luna.
local SEAS = { { -0.34, 0.3, 0.27 }, { 0.12, 0.47, 0.17 }, { 0.4, 0.06, 0.24 }, { -0.1, -0.16, 0.14 }, { 0.16, -0.5, 0.2 }, { -0.52, -0.3, 0.13 } }

-- radius, rise (studs por debajo de los que sale) y up (segundos que tarda), color, sea (manchas),
-- corona, cover (curva 0..1 a lo largo de `till`: 0 luna llena, 1 eclipse total), cut (instante en que se parte),
-- angle (grados del corte), part (studs que se separan las mitades), dur
function SetLayers.Moon(ctx: Context.Context, layer: Types.Layer)
	local base = Context.frame(ctx, layer, "stage")
	if not base then
		return
	end
	local function disc(name: string, tone: Color3): Shapes.Shape?
		local shape = Shapes.take(name, nil, 1, 40)
		if shape then
			shape.part.Material = Enum.Material.Neon
			shape.part.Transparency = 0
			shape.part.Color = tone
		end
		return shape
	end
	local color: Color3 = layer.color
	local halves, darks, seas = {} :: { any }, {} :: { any }, {} :: { any }
	for _, side in { 1, -1 } do
		table.insert(halves, { shape = disc("HalfDisc", color), side = side })
		table.insert(darks, { shape = disc("HalfDisc", layer.shadow or BLACK), side = side })
	end
	for _, sea in SEAS do
		table.insert(seas, { shape = disc("Disc", layer.sea or color:Lerp(BLACK, 0.16)), spot = sea })
	end
	local coronas = {} :: { any }
	for i = 1, 2 do
		local rig, key = RibbonLayers.ribbon("TX_Glow", 24)
		if rig then
			rig.beam.LightEmission = 1
			rig.beam.CurveSize0, rig.beam.CurveSize1 = 0, 0
			table.insert(coronas, { rig = rig, key = key, size = if i == 1 then 3.1 else 5.4, tone = if i == 1 then layer.corona or color else layer.haze or layer.corona or color, dim = if i == 1 then 0.34 else 0.62 })
		end
	end
	local radius: number, angle: number = layer.radius or 40, math.rad(layer.angle or 24)
	local cut: number? = layer.cut
	local function put(shape: Shapes.Shape?, frame: CFrame, size: number)
		if shape then
			Shapes.place(shape, frame, V(size, size, size))
		end
	end
	ctx.tl:clip(layer.dur or 4, function(alpha, t)
		local climb: number = layer.up or 0
		local up = if climb > 0 then 1 - (1 - math.clamp(t / climb, 0, 1)) ^ 3 else 1
		local center = base.Position - Vector3.yAxis * (layer.rise or 0) * (1 - up)
		local eye = Workspace.CurrentCamera.CFrame.Position
		local out = (eye - center).Unit
		local right = (if math.abs(out.Y) > 0.97 then Vector3.xAxis else Vector3.yAxis):Cross(out).Unit
		-- La cara del disco es su +Y.
		local face = CFrame.fromMatrix(center, right, out) * CFrame.Angles(0, angle, 0)
		local flat = CFrame.fromMatrix(center, right, out)
		local cover = Context.number(layer.cover, alpha, 0)
		local apart = if cut ~= nil then math.clamp((t - (cut :: number)) / (layer.slow or 1.1), 0, 1) else 0
		apart = if apart > 0 then 1 - (1 - apart) ^ 2.2 else 0
		local slide: number = (layer.part or radius * 0.24) * apart
		for _, h in halves do
			put(h.shape, face * CFrame.new(slide * 0.22 * h.side, 0, slide * 0.9 * h.side) * CFrame.Angles(0, if h.side == 1 then 0 else math.pi, 0), radius)
		end
		for _, d in darks do -- la sombra entra por la derecha y, al final, deja un anillo fino
			local late = flat.RightVector * radius * 2.3 * (1 - cover)
			put(d.shape, (face + late) * CFrame.new(slide * 0.22 * d.side, 1.2, slide * 0.9 * d.side) * CFrame.Angles(0, if d.side == 1 then 0 else math.pi, 0), if cover > 0.02 then radius * 0.965 else 0.05)
		end
		for _, s in seas do
			local hide = slide > 0 or cover > 0.9
			put(s.shape, flat * CFrame.new(s.spot[1] * radius, 0.5, -s.spot[2] * radius), if hide then 0.05 else s.spot[3] * radius)
		end
		local trans = Context.number(layer.trans, alpha, 0)
		for _, c in coronas do
			local size = radius * c.size * (1 + 0.16 * cover + 0.5 * apart)
			-- En el plano del disco: si no, medio resplandor queda por delante de la sombra.
			local behind, high = center - out * 4, flat.LookVector
			c.rig.a0.WorldCFrame = CFrame.fromMatrix(behind - high * size / 2, high, flat.RightVector)
			c.rig.a1.WorldCFrame = CFrame.fromMatrix(behind + high * size / 2, high, flat.RightVector)
			c.rig.beam.Width0, c.rig.beam.Width1 = size, size
			c.rig.beam.Color = ColorSequence.new(c.tone :: Color3)
			c.rig.beam.Brightness = 1 + 2 * cover
			c.rig.beam.Transparency = NumberSequence.new(math.clamp(math.max(trans, c.dim - 0.25 * cover), 0, 1))
			c.rig.beam.Enabled = true
		end
		for _, list in { halves, darks, seas } do
			for _, it in list do
				if it.shape then
					it.shape.part.Transparency = trans
				end
			end
		end
		return nil
	end, function()
		for _, list in { halves, darks, seas } do
			for _, it in list do
				if it.shape then
					Shapes.give(it.shape)
				end
			end
		end
		for _, c in coronas do
			c.rig.beam.Enabled = false
			c.rig.beam.LightEmission = 0
			Pool.give(c.key, c.rig)
		end
	end)
end

-- spots: { { x, z, alto, ancho, at?, lean?, hit?, cut? } } en el marco de la escena. at = brota;
-- hit = revienta por la mitad hacia -Z (o `way`); cut = lo cortan y la parte de arriba se desliza.
-- color, edge (filo encendido del corte), dur, y (altura del suelo; por defecto el real)
function SetLayers.Pillars(ctx: Context.Context, layer: Types.Layer)
	local base = Context.frame(ctx, layer, "stage")
	if not base then
		return
	end
	local rng = Random.new(11)
	type Stone = { low: Shapes.Shape, high: Shapes.Shape, rim: Shapes.Shape?, chips: { any }, frame: CFrame, tall: number, wide: number, at: number, hit: number?, cut: number?, way: Vector3, k: number }
	local stones: { Stone } = {}
	local color: Color3 = layer.color or Color3.fromHex("#2a2440")
	for i, s in layer.spots do
		if ctx.tier == 1 and s.extra then
			continue -- relleno: en calidad baja solo los que hacen algo
		end
		local low, high = Shapes.take("Column", nil, 1, 48), Shapes.take("Obelisk", nil, 1, 48)
		if not low or not high then
			if low then
				Shapes.give(low)
			end
			if high then
				Shapes.give(high)
			end
			continue
		end
		local spot = base * V(s.x, 0, s.z)
		local floor = if layer.y then nil else World.ground(spot + V(0, 6, 0), 20)
		local y = if floor then floor.position.Y else base.Position.Y - 3 + (layer.y or 0)
		local frame = CFrame.new(spot.X, y, spot.Z) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0) * CFrame.Angles(math.rad(s.lean or rng:NextNumber(-4, 4)), 0, math.rad(rng:NextNumber(-4, 4)))
		local tone = color:Lerp(BLACK, rng:NextNumber(0, 0.35))
		for _, shape in { low, high } do
			shape.part.Material = Enum.Material.Slate
			shape.part.Color = tone
			shape.part.Transparency = 0
			shape.part.CastShadow = true
		end
		local rim = if s.cut then Shapes.take("Column", nil, 1, 48) else nil
		if rim then
			rim.part.Material = Enum.Material.Neon
			rim.part.Color = layer.edge or color
		end
		local chips = {}
		if s.hit then
			for n = 1, math.ceil(9 * Quality.PoolScale[ctx.tier]) do
				local chip = Shapes.take("Block", nil, n, 90)
				if chip then
					chip.part.Material = Enum.Material.Slate
					chip.part.Color = tone:Lerp(Color3.new(1, 1, 1), rng:NextNumber(0, 0.14))
					chip.part.Transparency = 0
					local size = s.w * rng:NextNumber(0.16, 0.44)
					table.insert(chips, { shape = chip, size = V(size, size * rng:NextNumber(0.5, 1), size * rng:NextNumber(0.5, 1)) / 2, spin = rng:NextUnitVector() * rng:NextNumber(3, 11),
						from = V(rng:NextNumber(-0.5, 0.5) * s.w, s.h * rng:NextNumber(0.1, 0.6), rng:NextNumber(-0.5, 0.5) * s.w), go = V(rng:NextNumber(-16, 16), rng:NextNumber(4, 26), rng:NextNumber(-10, 10)) })
				end
			end
		end
		table.insert(stones, { low = low, high = high, rim = rim, chips = chips, frame = frame, tall = s.h, wide = s.w, at = s.at or 0, hit = s.hit, cut = s.cut,
			way = base:VectorToWorldSpace(s.way or V(0, 0, -1)).Unit, k = s.k or (0.42 + 0.1 * (i % 3)) })
	end
	local dur: number = layer.dur or 6
	ctx.tl:clip(dur, function(_, t)
		for _, s in stones do
			local up = backOut(math.clamp((t - s.at) / 0.32, 0, 1)) * (1 - math.clamp((t - dur + 0.5) / 0.5, 0, 1) ^ 2)
			up = math.min(up, 1.02)
			local root = s.frame * CFrame.new(0, -s.tall * 1.05 * (1 - up), 0)
			local k, girth = s.k, s.wide / 2
			if t < s.at then
				root = root + V(0, 9000, 0)
			end
			local broken = if s.hit then t - s.hit else -1
			local sliced = if s.cut then t - s.cut else -1
			local lower = s.tall * k
			if broken >= 0 then
				lower = s.tall * k * 0.45
			end
			Shapes.place(s.low, root, V(girth, lower, girth))
			local top = root * CFrame.new(0, s.tall * k, 0)
			if broken >= 0 then -- la mitad de arriba se vence hacia donde iba el cuerpo
				local axis = Vector3.yAxis:Cross(s.way).Unit
				local fall = math.min(broken * broken * 1.5 + broken * 0.35, 1.5)
				top = CFrame.new(top.Position + s.way * broken * 7 - V(0, math.min(broken * broken * 9, s.tall * k * 0.9), 0)) * CFrame.fromAxisAngle(axis, fall) * (top - top.Position)
			elseif sliced >= 0 then -- quieta un instante; luego resbala por el corte
				local late = math.max(sliced - 0.18, 0)
				local axis = Vector3.yAxis:Cross(s.way).Unit
				top = CFrame.new(top.Position + s.way * (late * late * 9 + late * 2) - V(0, late * late * 12, 0)) * CFrame.fromAxisAngle(axis, math.min(late * late * 0.9, 1.5)) * (top - top.Position)
			end
			Shapes.place(s.high, top, V(girth, s.tall * (1 - k), girth))
			local rim = s.rim
			if rim then
				local lit = sliced >= 0
				Shapes.place(rim, root * CFrame.new(0, s.tall * k - 0.12, 0), if lit then V(girth * 1.03, 0.3, girth * 1.03) else V(0.02, 0.02, 0.02))
				rim.part.Transparency = if lit then math.clamp((sliced - 0.5) / 1.4, 0, 1) else 1
			end
			for _, c in s.chips do
				if broken < 0 then
					c.shape.part.CFrame = Pool.PARK
				else
					local spot = root * c.from + s.way * 20 * broken + c.go * broken - V(0, 46 * broken * broken, 0)
					local shrink = 1 - math.clamp((broken - 1.1) / 0.5, 0, 1)
					Shapes.place(c.shape, CFrame.new(spot.X, math.max(spot.Y, s.frame.Position.Y + c.size.Y), spot.Z) * CFrame.Angles(c.spin.X * broken, c.spin.Y * broken, c.spin.Z * broken), c.size * math.max(shrink, 0.02))
				end
			end
		end
		return nil
	end, function()
		for _, s in stones do
			s.low.part.CastShadow, s.high.part.CastShadow = false, false
			Shapes.give(s.low)
			Shapes.give(s.high)
			if s.rim then
				Shapes.give(s.rim)
			end
			for _, c in s.chips do
				Shapes.give(c.shape)
			end
		end
	end)
end

-- from: { Vector3 } en el marco de la escena; to = marco que sujetan (se sigue); links por cadena, size,
-- over (segundos entre la primera y la última), snap (segundos que tarda cada una), color, edge, dur;
-- el último tramo de la vida (`burst` segundos) los eslabones saltan por los aires.
function SetLayers.Web(ctx: Context.Context, layer: Types.Layer)
	local base = Context.frame(ctx, layer, "stage")
	if not base then
		return
	end
	local rng = Random.new(5)
	type Line = { from: Vector3, links: { any }, late: number }
	local lines: { Line } = {}
	local count = math.max(math.ceil((layer.links or 14) * math.max(Quality.PoolScale[ctx.tier], 0.5)), 4)
	local many = if ctx.tier == 1 then math.ceil(#layer.from / 2) else #layer.from
	for i = 1, many do
		local links = {}
		for n = 1, count do
			local shape = Shapes.take("Link", nil, 1, 160)
			if shape then
				shape.part.Material = layer.material or Enum.Material.Neon
				shape.part.Transparency = 0
				table.insert(links, { shape = shape, out = rng:NextUnitVector() * rng:NextNumber(10, 34), spin = rng:NextUnitVector() * rng:NextNumber(4, 12) })
			end
		end
		table.insert(lines, { from = base * layer.from[i], links = links, late = (i - 1) / many * (layer.over or 0.3) })
	end
	local size: number, dur: number, burst: number, quick: number = layer.size or 1, layer.dur or 2, layer.burst or 0.5, layer.snap or 0.12
	local tone: Color3, edge: Color3 = layer.color, layer.edge or layer.color
	ctx.tl:clip(dur + burst, function(_, t)
		local goal = ctx.resolve and ctx.resolve(layer.to or "victim")
		local heart = if goal then goal.Position else base.Position
		for i, line in lines do
			local k = math.clamp((t - line.late) / quick, 0, 1)
			local late = math.max(t - dur, 0)
			local aim = heart + (line.from - heart).Unit * (layer.gap or 1.7) -- acaba en la piel, no en el centro
			local span = aim - line.from
			local way = span.Unit
			local side = (if math.abs(way.Y) > 0.95 then Vector3.xAxis else Vector3.yAxis):Cross(way).Unit
			-- Llega tensa y vibra un momento.
			local hum = math.sin((t - line.late) * 70 + i) * 0.5 * math.clamp(1 - (t - line.late - quick) / 0.3, 0, 1)
			for n, link in line.links do
				local u = (n - 0.5) / #line.links
				local spot = line.from + span * u * k + side * hum * math.sin(u * math.pi)
				local frame = CFrame.fromMatrix(spot, side, way) * CFrame.Angles(0, (n % 2) * math.pi / 2, 0)
				local long = span.Magnitude * k / #line.links
				if late > 0 then
					frame = (frame + link.out * late - V(0, 20 * late * late, 0)) * CFrame.Angles(link.spin.X * late, link.spin.Y * late, link.spin.Z * late)
				end
				local shrink = 1 - math.clamp(late / burst, 0, 1) ^ 2
				Shapes.place(link.shape, frame, V(size, math.max(long * 0.72, 0.05), size) * math.max(shrink, 0.02))
				link.shape.part.Color = if n % 2 == 0 then tone else edge
				link.shape.part.Transparency = if k <= 0 then 1 else 0
			end
		end
		return nil
	end, function()
		for _, line in lines do
			for _, link in line.links do
				Shapes.give(link.shape)
			end
		end
	end)
end

return SetLayers
