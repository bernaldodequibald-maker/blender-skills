--!strict
-- El arma de una escena, hecha con piezas. Va en la mano derecha (los guantes, en las dos) solo
-- mientras dura. Si el mango lleva las dos manos pasa por ambas, el filo mira hacia donde va el tajo
-- y se puede lanzar (Ultimate.throws). Si el personaje ya lleva la suya (un Tool, o una con TrailTip)
-- se usa esa y aquí no se dibuja nada.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("CombatVFX")
local Types = require(Shared:WaitForChild("Types"))
local Pool = require(script.Parent.Pool)
local World = require(script.Parent.World)

local Arms = {}

-- Una pieza: tamaño y sitio desde la empuñadura. La punta sale hacia -Z y el filo hacia +Y.
type Bit = { size: Vector3, at: CFrame, color: Color3, material: Enum.Material?, ball: boolean?, glow: boolean? }
type Model = { bits: { Bit }, both: boolean?, pair: boolean?, twin: boolean?, slip: boolean?, tip: number, heel: number }

local V, hex = Vector3.new, Color3.fromHex
local METAL, WOOD, NEON = Enum.Material.Metal, Enum.Material.Wood, Enum.Material.Neon
local STEEL, IRON, DARK, GOLD, OAK = hex("#dfe7ee"), hex("#9aa4b0"), hex("#2b2d36"), hex("#e8b93c"), hex("#8a5a34")

local function at(x: number, y: number, z: number, rx: number?, ry: number?, rz: number?): CFrame
	return CFrame.new(x, y, z) * CFrame.Angles(math.rad(rx or 0), math.rad(ry or 0), math.rad(rz or 0))
end

local MODELS: { [string]: Model } = {
	Espada = { tip = 5.1, heel = 0.9, bits = {
		{ size = V(0.26, 0.3, 1.3), at = at(0, 0, 0.25), color = DARK },
		{ size = V(0.4, 0.4, 0.4), at = at(0, 0, 1, 45), color = GOLD, material = METAL },
		{ size = V(0.34, 1.5, 0.3), at = at(0, 0, -0.5), color = GOLD, material = METAL },
		{ size = V(0.14, 0.62, 3.9), at = at(0, 0, -2.6), color = STEEL, material = METAL },
		{ size = V(0.18, 0.14, 3.7), at = at(0, 0, -2.5), color = STEEL, glow = true },
		{ size = V(0.13, 0.44, 0.44), at = at(0, 0, -4.55, 45), color = STEEL, material = METAL },
	} },
	Hacha = { tip = 4.6, heel = 1.6, both = true, twin = true, bits = {
		{ size = V(0.3, 0.3, 5.6), at = at(0, 0, -1.3), color = OAK, material = WOOD },
		{ size = V(0.42, 0.42, 0.4), at = at(0, 0, 1.5), color = IRON, material = METAL },
		{ size = V(0.6, 0.8, 1.1), at = at(0, 0, -3.6), color = DARK, material = METAL },
		{ size = V(0.34, 1.3, 1.5), at = at(0, 0.95, -3.6), color = IRON, material = METAL },
		{ size = V(0.2, 0.5, 2.5), at = at(0, 1.75, -3.6), color = STEEL, glow = true },
		{ size = V(0.34, 1.3, 1.5), at = at(0, -0.95, -3.6), color = IRON, material = METAL },
		{ size = V(0.2, 0.5, 2.5), at = at(0, -1.75, -3.6), color = STEEL, glow = true },
	} },
	Daga = { tip = 2.5, heel = 0.6, twin = true, bits = {
		{ size = V(0.24, 0.28, 0.9), at = at(0, 0, 0.1), color = DARK },
		{ size = V(0.28, 0.8, 0.22), at = at(0, 0, -0.4), color = GOLD, material = METAL },
		{ size = V(0.12, 0.5, 1.5), at = at(0, 0, -1.2), color = STEEL, material = METAL },
		{ size = V(0.11, 0.35, 0.35), at = at(0, 0, -1.95, 45), color = STEEL, material = METAL },
		{ size = V(0.16, 0.12, 1.4), at = at(0, 0, -1.15), color = STEEL, glow = true },
	} },
	Lanza = { tip = 6.2, heel = 3, both = true, twin = true, slip = true, bits = {
		{ size = V(0.24, 0.24, 7.6), at = at(0, 0, -0.9), color = DARK, material = METAL },
		{ size = V(0.36, 0.36, 0.5), at = at(0, 0, 2.8), color = GOLD, material = METAL },
		{ size = V(0.4, 0.4, 0.4), at = at(0, 0, -4.5), color = GOLD, material = METAL },
		{ size = V(0.16, 0.9, 0.9), at = at(0, 0, -5.1, 45), color = STEEL, material = METAL },
		{ size = V(0.16, 0.5, 1), at = at(0, 0, -5.6), color = STEEL, glow = true },
		{ size = V(0.14, 0.34, 0.34), at = at(0, 0, -6.1, 45), color = STEEL, material = METAL },
	} },
	Guantes = { tip = 1, heel = 0, pair = true, bits = {
		{ size = V(1.5, 1.6, 1.6), at = at(0, -0.1, 0), color = hex("#e0362f"), ball = true },
		{ size = V(1.1, 0.5, 1.1), at = at(0, 0.75, 0), color = hex("#f6f1e6") },
		{ size = V(0.55, 0.9, 0.55), at = at(0, 0, -0.7), color = hex("#c92a26"), ball = true },
	} },
	["Guadaña"] = { tip = 5.6, heel = 2.4, both = true, bits = {
		{ size = V(0.26, 0.26, 7.2), at = at(0, 0, -1.2), color = DARK, material = METAL },
		{ size = V(0.5, 0.6, 0.5), at = at(0, 0, -4.7), color = GOLD, material = METAL },
		{ size = V(0.16, 1.4, 0.95), at = at(0, 0.8, -4.85, 8), color = IRON, material = METAL },
		{ size = V(0.15, 1.4, 0.75), at = at(0, 2, -4.6, 24), color = IRON, material = METAL },
		{ size = V(0.14, 1.3, 0.5), at = at(0, 3, -4, 42), color = STEEL, material = METAL },
		{ size = V(0.12, 1, 0.28), at = at(0, 3.65, -3.25, 58), color = STEEL, glow = true },
		{ size = V(0.18, 2.3, 0.14), at = at(0, 1.4, -4.3, 16), color = STEEL, glow = true },
	} },
	Bate = { tip = 4, heel = 0.9, both = true, bits = {
		{ size = V(0.5, 0.5, 0.2), at = at(0, 0, 0.85), color = OAK, material = WOOD },
		{ size = V(0.3, 0.3, 1.6), at = at(0, 0, 0), color = DARK },
		{ size = V(0.42, 0.42, 1), at = at(0, 0, -1.2), color = hex("#c98d52"), material = WOOD },
		{ size = V(0.66, 0.66, 1.9), at = at(0, 0, -2.6), color = hex("#d79a5c"), material = WOOD },
		{ size = V(0.7, 0.7, 0.2), at = at(0, 0, -2), color = STEEL, glow = true },
		{ size = V(0.56, 0.56, 0.3), at = at(0, 0, -3.65), color = hex("#d79a5c"), material = WOOD },
	} },
}

type Piece = { parts: { BasePart }, trail: Trail, a0: Attachment, a1: Attachment }
type Arm = { piece: Piece, side: string, frame: CFrame?, up: Vector3, tip: Vector3? }
export type Set = { name: string, model: Model, arms: { Arm }, owner: Instance, throws: { Types.Throw }, quiet: boolean, from: CFrame?, flying: Types.Throw?, at: number? }

local function build(model: Model): Piece
	local parts = {}
	for i, bit in model.bits do
		local part = Instance.new("Part")
		part.Shape = if bit.ball then Enum.PartType.Ball else Enum.PartType.Block
		part.Name = "VFX_Arm"
		World.setup(part)
		part.Size = if bit.ball then Vector3.one * bit.size.X else bit.size
		part.Material = if bit.glow then NEON else bit.material or Enum.Material.SmoothPlastic
		part.Color = bit.color
		part.CastShadow = true
		parts[i] = part
	end
	local trail = Instance.new("Trail")
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Name, a1.Name = "VFX_ArmHeel", "VFX_ArmTip"
	a0.Parent, a1.Parent = workspace.Terrain, workspace.Terrain
	trail.Enabled = false
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Lifetime, trail.MinLength = 0.13, 0.05
	trail.LightInfluence, trail.LightEmission, trail.Brightness = 0, 0.6, 3
	trail.Transparency = NumberSequence.new(0.15, 1)
	trail.WidthScale = NumberSequence.new(1, 0.3)
	trail.Parent = World.Folder
	return { parts = parts, trail = trail, a0 = a0, a1 = a1 }
end

local function armed(character: Instance): boolean
	return character:FindFirstChildWhichIsA("Tool") ~= nil or character:FindFirstChild("TrailTip", true) ~= nil
end

-- glow: color de los filos y de la estela. quiet: sin estela propia (la pone la skin).
function Arms.take(character: Instance, name: string?, glow: Color3?, throws: { Types.Throw }?, quiet: boolean?): Set?
	local model = if name then MODELS[name] else nil
	if not name or not model or armed(character) then
		return nil
	end
	local arms: { Arm } = {}
	for _, side in if model.pair then { "Right", "Left" } else { "Right" } do
		local piece: Piece? = Pool.take("Arm:" .. name, 8, function()
			return build(model)
		end)
		if piece then
			local color = glow or STEEL
			for i, bit in model.bits do
				if bit.glow then
					piece.parts[i].Color = color
				end
			end
			piece.trail.Color = ColorSequence.new(Color3.new(1, 1, 1), color)
			piece.trail:Clear()
			table.insert(arms, { piece = piece, side = side, up = Vector3.yAxis })
		end
	end
	return { name = name, model = model, arms = arms, owner = character, throws = throws or {}, quiet = quiet == true, from = nil, flying = nil, at = nil }
end

local function palm(character: Instance, side: string): CFrame?
	local hand = character:FindFirstChild(side .. "Hand")
	if hand and hand:IsA("BasePart") then
		return hand.CFrame
	end
	local arm = character:FindFirstChild(side .. " Arm")
	return if arm and arm:IsA("BasePart") then arm.CFrame * CFrame.new(0, -arm.Size.Y / 2 + 0.1, 0) else nil
end

-- La mano manda; si la otra está sobre el mango, el mango va de una a otra.
-- want: con `slip` el asta resbala en la mano y apunta ahí aunque la muñeca no llegue.
local function held(set: Set, way: Vector3?, power: number?): (CFrame?, Vector3)
	local right = palm(set.owner, "Right")
	if not right then
		return nil, Vector3.zAxis
	end
	local along = right.LookVector
	local left = if set.model.both then palm(set.owner, "Left") else nil
	if left then
		local line = left.Position - right.Position
		if line.Magnitude > 0.35 and line.Magnitude < 2.4 then
			line = line.Unit * (if line:Dot(along) < 0 then -1 else 1)
			along = along:Lerp(line, math.clamp((line:Dot(along) - 0.55) / 0.25, 0, 1)).Unit
		end
	end
	if set.model.slip and way then
		local mixed = along:Lerp(way, math.clamp(power or 0, 0, 1))
		along = if mixed.Magnitude > 0.05 then mixed.Unit else way
	end
	return right, along
end

local function aim(position: Vector3, along: Vector3, up: Vector3): CFrame
	local side = along:Cross(up)
	side = if side.Magnitude > 0.05 then side.Unit else along:Cross(if math.abs(along.Y) < 0.9 then Vector3.yAxis else Vector3.xAxis).Unit
	return CFrame.fromMatrix(position, side, side:Cross(along), -along)
end

local function put(set: Set, arm: Arm, frame: CFrame, dt: number)
	local tip = frame * V(0, 0, -set.model.tip)
	local speed = if arm.tip and dt > 1e-4 then (tip - arm.tip).Magnitude / dt else 0
	arm.frame, arm.tip = frame, tip
	for i, bit in set.model.bits do
		arm.piece.parts[i].CFrame = frame * bit.at
	end
	arm.piece.a0.WorldPosition = frame * V(0, 0, -set.model.tip * 0.45)
	arm.piece.a1.WorldPosition = tip
	arm.piece.trail.Enabled = not set.quiet and speed > 45 and speed < 900
end

-- t: reloj de la escena. stage: marco de la escena (los lanzamientos se escriben en él).
function Arms.update(set: Set, t: number, stage: CFrame, way: Vector3?, power: number?)
	local dt = if set.at then t - set.at else 0
	set.at = t
	local flying: Types.Throw? = nil
	for _, throw in set.throws do
		if t >= throw.at and t < throw.catch then
			flying = throw
		end
	end
	for _, arm in set.arms do
		if set.model.pair then
			local hand = palm(set.owner, arm.side)
			if hand then
				put(set, arm, hand, dt)
			end
			continue
		end
		local hand, along = held(set, way, power)
		if not hand then
			continue
		end
		if flying then
			if set.flying ~= flying then
				set.flying, set.from = flying, arm.frame or hand
			end
			local from, to = (set.from or hand).Position, stage * flying.to
			local spot: Vector3
			if t < flying.land then
				local k = (t - flying.at) / (flying.land - flying.at)
				spot = from:Lerp(to, k) + V(0, (flying.arc or 0) * 4 * k * (1 - k), 0)
			elseif t < (flying.back or flying.catch) then
				spot = to
			else
				local back = flying.back or flying.catch
				local k = (t - back) / (flying.catch - back)
				spot = to:Lerp(hand.Position, k * k)
			end
			local frame: CFrame
			if flying.spin then -- gira como un disco sobre su centro
				local turn = CFrame.Angles(math.rad(flying.tilt or 0), 0, 0) * CFrame.Angles(0, -(t - flying.at) * flying.spin * 2 * math.pi, 0)
				frame = (stage - stage.Position) * turn * CFrame.Angles(0, 0, math.pi / 2)
				frame = CFrame.new(spot) * frame * CFrame.new(0, 0, (set.model.tip - set.model.heel) / 2)
			else -- clavada en la dirección del viaje
				frame = aim(spot, (to - from).Unit, Vector3.yAxis) * CFrame.new(0, 0, set.model.tip * 0.6)
			end
			put(set, arm, frame, dt)
			continue
		end
		set.flying = nil
		-- El filo se gira hacia donde viaja la punta, sin dar vuelcos.
		local tip = hand.Position + along * set.model.tip
		local last = arm.tip
		if last and dt > 1e-4 then
			local move = (tip - last) / dt
			move -= along * move:Dot(along)
			local up = arm.up - along * arm.up:Dot(along)
			if move.Magnitude > (if set.quiet then 26 else 14) and up.Magnitude > 0.05 then
				up = up.Unit
				local want = move.Unit
				local angle = math.atan2(up:Cross(want):Dot(along), up:Dot(want))
				if set.model.twin and math.abs(angle) > math.pi / 2 then -- dos filos: corta con el que tenga más cerca
					angle -= math.pi * math.sign(angle)
				end
				arm.up = CFrame.fromAxisAngle(along, math.clamp(angle, -24 * dt, 24 * dt)):VectorToWorldSpace(up)
			end
		end
		put(set, arm, aim(hand.Position, along, arm.up), dt)
	end
end

-- Centro del arma: para los efectos que la siguen en el aire.
function Arms.frame(set: Set): CFrame?
	local arm = set.arms[1]
	return if arm and arm.frame then arm.frame * CFrame.new(0, 0, -set.model.tip * 0.6) else nil
end

-- Attachments de media hoja y punta.
function Arms.edge(set: Set): (Attachment?, Attachment?)
	local arm = set.arms[1]
	if not arm then
		return nil, nil
	end
	return arm.piece.a0, arm.piece.a1
end

function Arms.drop(set: Set)
	for _, arm in set.arms do
		arm.piece.trail.Enabled = false
		for _, part in arm.piece.parts do
			part.CFrame = Pool.PARK
		end
		Pool.give("Arm:" .. set.name, arm.piece)
	end
	set.arms = {}
end

return Arms
