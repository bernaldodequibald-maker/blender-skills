--!strict
-- Las dos cadenas de la guadaña cuando atacan solas (Ultimate.chains). L sale de la mano izquierda y R
-- de la culata. Con `out` = 0 cuelgan unidas por la punta, como una sola; con 1 la punta va por donde dice
-- la escena y el resto la sigue con peso; `wrap` las enrosca al cuerpo de la víctima.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("CombatVFX")
local Types = require(Shared:WaitForChild("Types"))
local Pool = require(script.Parent.Pool)
local World = require(script.Parent.World)

local Chains = {}

local V = Vector3.new
local KNOTS, LINKS, GAP, REST, LOOPS = 16, 22, 0.72, 2.7, 1.25
Chains.Links = LINKS + 1 -- por cadena; la última pieza es la punta

type Rope = { now: { Vector3 }, old: { Vector3 }, long: number, parts: { BasePart } }
export type Set = { keys: { [string]: { Types.ChainKey } }, ropes: { [string]: Rope }, at: number? }

local function build(): { BasePart }
	local parts = {}
	for i = 1, LINKS + 1 do
		local part: any = Instance.new("Part")
		part.Name = "VFX_Arm"
		World.setup(part)
		part.Size = if i > LINKS then V(0.34, 0.34, 1.3) else V(0.17, 0.52, 0.98)
		part.Material = Enum.Material.Metal
		part.Color = Color3.fromHex(if i > LINKS then "#e8b93c" elseif i % 2 == 0 then "#b9c3cf" else "#7f8996")
		part.CastShadow = true
		part.CFrame = Pool.PARK
		parts[i] = part
	end
	return parts
end

function Chains.take(keys: { [string]: { Types.ChainKey } }?): Set?
	if not keys then
		return nil
	end
	local ropes: { [string]: Rope } = {}
	for side in keys do
		local parts: { BasePart }? = Pool.take("Chain", 4, build)
		if parts then
			ropes[side] = { now = {}, old = {}, long = REST, parts = parts }
		end
	end
	return { keys = keys, ropes = ropes, at = nil }
end

-- Dónde va la punta: curva que pasa por todos los sitios escritos.
local function sample(keys: { Types.ChainKey }, t: number): (Vector3, number, number)
	local i = 1
	while i < #keys and keys[i + 1].t <= t do
		i += 1
	end
	local a, b = keys[i], keys[math.min(i + 1, #keys)]
	if a == b or t <= a.t then
		return a.spot, a.out or 0, a.wrap or 0
	end
	local z, c = keys[math.max(i - 1, 1)], keys[math.min(i + 2, #keys)]
	local h = b.t - a.t
	local k = (t - a.t) / h
	local m0 = if z == a then b.spot - a.spot else (b.spot - z.spot) / (b.t - z.t) * h
	local m1 = if c == b then b.spot - a.spot else (c.spot - a.spot) / (c.t - a.t) * h
	local k2, k3 = k * k, k * k * k
	local spot = a.spot * (2 * k3 - 3 * k2 + 1) + m0 * (k3 - 2 * k2 + k) + b.spot * (3 * k2 - 2 * k3) + m1 * (k3 - k2)
	local s = k2 * (3 - 2 * k)
	return spot, (a.out or 0) + ((b.out or 0) - (a.out or 0)) * s, (a.wrap or 0) + ((b.wrap or 0) - (a.wrap or 0)) * s
end

-- Una vuelta alrededor del pecho y los brazos. k: 0 entra, 1 acaba.
local function coil(torso: CFrame, side: string, start: number, k: number): Vector3
	local way = if side == "L" then 1 else -1
	local a = start + way * k * LOOPS * 2 * math.pi
	return torso * V(math.sin(a) * 2.25, (if side == "L" then 0.45 else -0.25) - k * 0.55, math.cos(a) * 1.02)
end

local function step(rope: Rope, a: Vector3, b: Vector3?, dt: number, floor: number)
	local now, old = rope.now, rope.old
	if #now == 0 or (now[1] - a).Magnitude > 14 then
		for i = 1, KNOTS do
			now[i] = a - V(0, REST * (i - 1) / (KNOTS - 1), 0)
			old[i] = now[i]
		end
	end
	local want = if b then math.max((b - a).Magnitude * 1.05, REST) else REST
	rope.long = math.max(if b then (b - a).Magnitude * 1.01 else REST, rope.long + (want - rope.long) * math.min(dt * 10, 1))
	local part = rope.long / (KNOTS - 1)
	local count = math.clamp(math.ceil(dt * 120), 0, 4)
	local h = math.min(dt, 1 / 20) / math.max(count, 1)
	for n = 1, count do
		for i = 2, KNOTS do
			local p = now[i]
			local go = (p - old[i]) * 0.96
			old[i], now[i] = p, p + (if go.Magnitude > 2.5 then go.Unit * 2.5 else go) - V(0, 120 * h * h, 0)
		end
		now[1] = now[1]:Lerp(a, n / count)
		if b then
			now[KNOTS] = now[KNOTS]:Lerp(b, 1 / (count - n + 1))
		end
		for _ = 1, 12 do
			for i = 1, KNOTS - 1 do
				local d = now[i + 1] - now[i]
				local size = d.Magnitude
				if size > part then
					local fix = d * ((size - part) / size)
					if i == 1 then
						now[2] -= fix
					elseif i == KNOTS - 1 and b then
						now[i] += fix
					else
						now[i] += fix / 2
						now[i + 1] -= fix / 2
					end
				end
			end
		end
		for i = 2, KNOTS do
			now[i] = V(now[i].X, math.max(now[i].Y, floor), now[i].Z)
		end
	end
	now[1] = a
	if b then
		now[KNOTS] = b
	end
end

local function aim(position: Vector3, along: Vector3): CFrame
	local side = along:Cross(if math.abs(along.Y) < 0.92 then Vector3.yAxis else Vector3.xAxis).Unit
	return CFrame.fromMatrix(position, side, side:Cross(along), -along)
end

-- Eslabones desde la punta hacia el ancla; los que sobran se guardan dentro del puño.
local function draw(rope: Rope, line: { Vector3 })
	local total = 0
	for i = 1, #line - 1 do
		total += (line[i + 1] - line[i]).Magnitude
	end
	local count = math.clamp(math.ceil(total / GAP), 1, LINKS)
	local gap, i, done = total / count, #line, 0
	local function seek(want: number): (Vector3, Vector3)
		while i > 2 and done + (line[i] - line[i - 1]).Magnitude < want do
			done += (line[i] - line[i - 1]).Magnitude
			i -= 1
		end
		local d = line[i] - line[i - 1]
		local way = if d.Magnitude > 1e-3 then d.Unit else -Vector3.yAxis
		return line[i] - way * (want - done), way
	end
	for n = 1, LINKS do
		if n <= count then
			local spot, way = seek((n - 0.5) * gap)
			rope.parts[n].CFrame = aim(spot, way) * CFrame.Angles(0, 0, (n % 2) * math.pi / 2)
		else
			rope.parts[n].CFrame = aim(line[1], -Vector3.yAxis) * CFrame.Angles(0, 0, (n % 2) * math.pi / 2)
		end
	end
	local last = #line
	local d = line[last] - line[last - 1]
	rope.parts[LINKS + 1].CFrame = aim(line[last], if d.Magnitude > 1e-3 then d.Unit else -Vector3.yAxis)
end

-- anchors: mano izquierda (L) y culata (R). torso: el de la víctima. floor: altura del suelo.
function Chains.update(set: Set, t: number, stage: CFrame, anchors: { [string]: Vector3 }, torso: CFrame, floor: number)
	local dt = if set.at then math.max(t - set.at, 0) else 1 / 60
	set.at = t
	local free, lines = true, {}
	for side, rope in set.ropes do
		local a = anchors[side]
		local spot, out, wrap = sample(set.keys[side], t)
		local goal: Vector3? = nil
		local start = 0
		if out > 0.001 then
			free = false
			local last = rope.now[KNOTS] or a
			goal = last:Lerp(stage * spot, out)
		end
		if wrap > 0.001 then -- entra por el lado del pecho que mira al que tira
			local near = torso:PointToObjectSpace(a)
			start = math.atan2(near.X / 2.25, near.Z / 1.02)
			goal = (goal :: Vector3):Lerp(coil(torso, side, start, 0), math.min(wrap * 4, 1))
		end
		step(rope, a, goal, dt, floor + 0.12)
		lines[side] = { wrap = wrap, start = start }
	end
	local l, r = set.ropes.L, set.ropes.R
	if free and l and r then -- unidas por la punta
		local middle = (l.now[KNOTS] + r.now[KNOTS]) / 2
		l.now[KNOTS], r.now[KNOTS] = middle, middle
	end
	for side, rope in set.ropes do
		local line = table.clone(rope.now)
		local info = lines[side]
		if info.wrap > 0.001 then
			for i = 1, 24 do
				table.insert(line, line[KNOTS]:Lerp(coil(torso, side, info.start, i / 24 * info.wrap), math.min(info.wrap * 4, 1)))
			end
		end
		draw(rope, line)
	end
end

function Chains.drop(set: Set)
	for _, rope in set.ropes do
		for _, part in rope.parts do
			part.CFrame = Pool.PARK
		end
		Pool.give("Chain", rope.parts)
	end
	set.ropes = {}
end

return Chains
