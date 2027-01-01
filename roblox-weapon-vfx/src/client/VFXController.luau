--!strict
-- Orquesta las 5 capas de un golpe:
--   t = 0                 anticipation
--   t = step.windup       slash
--   confirmación servidor impact + cámara/hitstop   (o suelo, si es un slam que falla)
--   impacto + 0.07        linger
--   impacto + climaxAt    climax (solo remates que lo definan)
--
-- API: swing(info), hit(info), blocked(...), dash(...), cancel(character), prepare(weaponId, skinId)
-- El impacto propio llega dos veces (predicho y confirmado): `shown` evita dibujarlo doble.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("CombatVFX")
local C = require(Shared:WaitForChild("Curves"))
local Hitbox = require(Shared:WaitForChild("Hitbox"))
local Skins = require(Shared:WaitForChild("Skins"))
local Types = require(Shared:WaitForChild("Types"))
local Weapons = require(Shared:WaitForChild("Weapons"))

local CameraFX = require(script.Parent.CameraFX)
local Carry = require(script.Parent.Carry)
local Gait = require(script.Parent.Gait)
local Hitstop = require(script.Parent.Hitstop)
local Layers = require(script.Parent.Layers)
local MotionController = require(script.Parent.MotionController)
local Quality = require(script.Parent.Quality)
local ShapeMath = require(script.Parent.ShapeMath)
local Shapes = require(script.Parent.Shapes)
local Timeline = require(script.Parent.Timeline)
local World = require(script.Parent.World)

local VFXController = {}

local LINGER_DELAY = 0.07
local MAX_LATE = 0.2 -- un golpe ajeno atrasado se adelanta como mucho esto
local MAX_VICTIMS = { 1, 2, 4 }

type Fighter = {
	seq: number,
	landed: boolean,
	shown: { [number]: { [Model]: boolean } },
	tl: Timeline.Timeline?,
	state: { suspended: { () -> () } },
}

local fighters: { [Model]: Fighter } = {}

local function fighterOf(character: Model): Fighter
	local known = fighters[character]
	if known then
		return known
	end
	for old in fighters do -- claves fuertes: con débiles se olvidaría a quien sigue peleando
		if not old.Parent then
			fighters[old] = nil
		end
	end
	local fighter: Fighter = { seq = -1, landed = false, shown = {}, tl = nil, state = { suspended = {} } }
	fighters[character] = fighter
	return fighter
end

local function isMine(model: Model?): boolean
	return model ~= nil and model == Players.LocalPlayer.Character
end

local function newContext(info: { character: Model, weaponId: string, step: number }, tl: Timeline.Timeline, involved: boolean): Layers.Context?
	local root = info.character:FindFirstChild("HumanoidRootPart")
	local step = Weapons.get(info.weaponId).steps[info.step]
	if not root or not root:IsA("BasePart") or not step then
		return nil
	end
	local tier = Quality.tierFor(root.Position, involved)
	if tier == 0 or (not involved and Timeline.count() >= Quality.MaxTimelines[Quality.level()]) then
		return nil
	end
	return {
		tl = tl,
		character = info.character,
		root = root,
		step = step,
		stepIndex = info.step,
		tier = tier,
		involved = involved,
		state = fighterOf(info.character).state,
		impact = nil,
		ground = nil,
	}
end

function VFXController.swing(info: Types.SwingInfo)
	local fighter = fighterOf(info.character)
	fighter.seq = info.seq
	fighter.landed = false
	if info.step == 1 then
		fighter.state.suspended = {} -- lo viejo caduca solo
	end
	local late = math.clamp(info.elapsed or 0, 0, MAX_LATE)
	Carry.draw(info.character, Weapons.get(info.weaponId).id, info.skinId)
	MotionController.swing(info.character, info.weaponId, info.step, late)
	local tl = Timeline.new(late)
	fighter.tl = tl
	local ctx = newContext(info, tl, isMine(info.character))
	if not ctx then
		return
	end
	if ctx.involved and ctx.step.finisher then -- el remate se toma aire: la cámara se acerca un poco en la pausa
		tl:at(ctx.step.windup - ctx.step.hold, function()
			CameraFX.punch(-2)
		end)
	end
	local step, phases = ctx.step, Skins.get(info.skinId, Weapons.get(info.weaponId).id).phases
	Layers.play(ctx, phases.anticipation, 0)
	Layers.play(ctx, phases.slash, step.windup)

	local slashEnd = step.windup + step.active
	if step.slam then -- golpea el suelo delante, haya víctima o no
		tl:at(slashEnd * 0.96, function()
			local front = ctx.root.CFrame * Vector3.new(0, 0, -step.radius * 0.8)
			ctx.ground = World.ground(front + Vector3.new(0, 2, 0))
			if ctx.ground then
				Layers.play(ctx, phases.ground, tl.clock)
				local distance = (Workspace.CurrentCamera.CFrame.Position - front).Magnitude
				CameraFX.shake(0.45 * math.clamp(1 - distance / 90, 0, 1), 10)
			end
		end)
	end
	-- Aftermath mínimo si nadie confirmó el golpe.
	tl:at(slashEnd, function()
		if not fighter.landed then
			Layers.play(ctx, phases.linger, tl.clock, true)
		end
	end)
end

local function playCamera(info: Types.HitInfo, ctx: Layers.Context, spec: Types.CameraSpec, late: boolean?)
	local attacker, victim = info.character, info.victims[1]
	local stop = ctx.step.hitstop * spec.hitstopScale

	-- Hitstop: atacante, víctimas y el propio VFX, un frame después para que el
	-- destello ya esté en pantalla cuando todo se congela.
	ctx.tl:at(ctx.tl.clock + 0.017, function()
		ctx.tl:freeze(stop)
		if not late then -- confirmación de un golpe viejo: no congela el que ya empezó
			Hitstop.apply(attacker, stop)
			MotionController.freeze(attacker, stop)
		end
		for _, model in info.victims do
			Hitstop.apply(model, stop)
			MotionController.freeze(model, stop)
		end
	end)

	local mine = ctx.involved
	local position = (ctx.impact :: CFrame).Position
	local distance = (Workspace.CurrentCamera.CFrame.Position - position).Magnitude
	CameraFX.shake(spec.shake * (if mine then 1 else 0.5 * math.clamp(1 - distance / 70, 0, 1)), spec.roughness, spec.decay or (if late == nil then 0.45 elseif ctx.step.finisher then 0.3 else 0.15))
	if mine then
		CameraFX.punch(spec.fov)
		CameraFX.impactFrames(spec.frames, attacker, victim)
		if spec.vignette then
			CameraFX.vignette(spec.vignette, spec.vignetteColor)
		end
	end
end

-- El mismo contexto, llevado a donde está ahora la víctima: tras el remate ha salido volando.
-- Se copia para no mover las capas del primer impacto que aún estén en marcha.
local function follow(ctx: Layers.Context, victim: Model): Layers.Context
	local body = victim:FindFirstChild("UpperTorso") or victim:FindFirstChild("Torso") or victim:FindFirstChild("HumanoidRootPart")
	local old = ctx.impact
	if not old or not body or not body:IsA("BasePart") or not victim.Parent then
		return ctx
	end
	local moved = table.clone(ctx)
	moved.impact = old.Rotation + body.Position
	moved.ground = World.ground(body.Position + Vector3.new(0, 1, 0), 40)
	return moved
end

function VFXController.hit(info: Types.HitInfo)
	if #info.positions == 0 then
		return
	end
	local fighter = fighterOf(info.character)
	local shown = fighter.shown[info.seq]
	if not shown then
		shown = {}
		fighter.shown[info.seq] = shown
		for old in fighter.shown do
			if old < info.seq - 4 then
				fighter.shown[old] = nil
			end
		end
	end
	local victims, positions = {}, {}
	for i, victim in info.victims do
		if not shown[victim] then
			shown[victim] = true
			table.insert(victims, victim)
			table.insert(positions, info.positions[i])
		end
	end
	if #victims == 0 then
		return
	end
	info = table.clone(info)
	info.victims, info.positions = victims, positions
	local involved = isMine(info.character)
	for _, victim in info.victims do
		involved = involved or isMine(victim)
	end
	-- El impacto comparte reloj con su tajo; si el swing se perdió por red, va solo.
	local first = not (fighter.seq == info.seq and fighter.landed)
	local current = fighter.tl
	local tl = if fighter.seq == info.seq and current then current else Timeline.new(0)
	fighter.landed = fighter.landed or fighter.seq == info.seq

	if first then
		for i, victim in info.victims do
			MotionController.react(victim, info.character, info.weaponId, info.step, i)
		end
	end

	local skin = Skins.get(info.skinId, Weapons.get(info.weaponId).id)
	local targets = math.min(#info.positions, MAX_VICTIMS[Quality.level()])
	for i = 1, targets do
		local ctx = newContext(info, tl, involved)
		if not ctx then
			return
		end
		local position = info.positions[i]
		local direction = position - ctx.root.Position
		if direction.Magnitude < 0.1 then
			direction = ctx.root.CFrame.LookVector
		end
		ctx.impact = CFrame.lookAlong(position, direction.Unit)
		ctx.ground = World.ground(position + Vector3.new(0, 1, 0))
		Layers.play(ctx, skin.phases.impact, tl.clock)
		-- Suelo, cámara y restos: una vez por golpe, no por víctima.
		if i == 1 and first then
			if ctx.step.finisher and not ctx.step.slam then
				Layers.play(ctx, skin.phases.ground, tl.clock)
			end
			Layers.play(ctx, skin.phases.linger, tl.clock + LINGER_DELAY)
			playCamera(info, ctx, if ctx.step.finisher then skin.camera.finisher else skin.camera.light, info.seq < fighter.seq)
			local climax, spec = skin.phases.climax, skin.camera.climax
			if ctx.step.finisher and climax then
				tl:at(tl.clock + (skin.climaxAt or 0.8), function()
					if not ctx.root.Parent then
						return
					end
					local there = follow(ctx, info.victims[1])
					Layers.play(there, climax, tl.clock)
					if spec then
						playCamera(info, there, spec)
					end
				end)
			end
		end
	end
end

local WHITE, STEEL, DUST = Color3.new(1, 1, 1), Color3.fromRGB(150, 190, 220), Color3.fromRGB(200, 198, 194)
local GUARD_SPARK: { Types.Layer } = {
	{ kind = "Emit", texture = "TX_Flare4", props = { Lifetime = NumberRange.new(0.12), Speed = NumberRange.new(0), Size = C.num(2, 6, 1), Color = C.col(WHITE, STEEL), LightEmission = 1, Brightness = 3, ZOffset = 2 } },
	{ kind = "Beam", mode = "radial", count = 7, length = 5, width = 0.3, dur = 0.14, color = STEEL },
	{ kind = "Sound", sound = "SFX_Hit", pitch = 1.6, volume = 0.6 },
}
local DASH_DUST: { Types.Layer } = {
	{ kind = "Emit", frame = "ground", offset = Vector3.new(0, 0.6, 0), texture = "TX_Dust_4x4", count = 7, props = { Lifetime = NumberRange.new(0.3, 0.55), Speed = NumberRange.new(5, 12), Drag = 5, SpreadAngle = Vector2.new(40, 40), Rotation = NumberRange.new(-180, 180), Size = C.num(1.5, 4), Transparency = C.num(0.45, 0.65, 1), Color = C.col(DUST, DUST), LightInfluence = 1 } },
	{ kind = "Sound", sound = "SFX_Swing", pitch = 0.7, volume = 0.5 },
}

-- Golpe parado con la guardia: chispa, sonido y un temblor corto. Sin sangre ni reacción.
function VFXController.blocked(attacker: Model, victim: Model, step: number, seq: number)
	local ctx = newContext({ character = victim, weaponId = "", step = step }, Timeline.new(0), isMine(attacker) or isMine(victim))
	local from = attacker:FindFirstChild("HumanoidRootPart")
	if not ctx or not from or not from:IsA("BasePart") then
		return
	end
	ctx.impact = CFrame.lookAlong(Hitbox.contact(from.Position, ctx.root.Position), ctx.root.CFrame.LookVector)
	Layers.play(ctx, GUARD_SPARK, 0)
	MotionController.freeze(victim, 0.08)
	if ctx.involved then
		CameraFX.shake(0.2, 18)
	end
end

function VFXController.dash(character: Model, direction: Vector3)
	MotionController.dash(character, direction)
	local ctx = newContext({ character = character, weaponId = "", step = 1 }, Timeline.new(0), isMine(character))
	if ctx then
		ctx.ground = World.ground(ctx.root.Position)
		Layers.play(ctx, DASH_DUST, 0)
	end
end

-- Lo que avisa el cuerpo: polvo donde pisa y donde frena. Solo cerca y con calidad media o alta.
local function puff(count: number, size: number, speed: number): Types.Layer
	return { kind = "Emit", frame = "ground", offset = Vector3.new(0, 0.25, 0), texture = "TX_Dust_4x4", count = count, props = { Lifetime = NumberRange.new(0.25, 0.45), Speed = NumberRange.new(speed * 0.5, speed), Drag = 6, EmissionDirection = Enum.NormalId.Back, SpreadAngle = Vector2.new(35, 20), Rotation = NumberRange.new(-180, 180), Size = C.num(size * 0.4, size), Transparency = C.num(0.5, 0.7, 1), Color = C.col(DUST, DUST), LightInfluence = 1 } }
end
local STEP_DUST, PUSH_DUST, SKID_DUST = { puff(1, 1.2, 3) }, { puff(4, 2.2, 9) }, { puff(6, 2.6, 10) }

local PULL_DUST: { Types.Layer } = {
	puff(5, 2.2, 8),
	{ kind = "Debris", floor = true, count = 5, speed = 9, up = 16, size = 0.4, dur = 0.9 },
	{ kind = "Sound", sound = "SFX_Hacha_Tierra", pitch = 1.7, jitter = 0.05, volume = 0.3 },
}

local DRAW: { Types.Layer } = { puff(3, 1.8, 7), { kind = "Sound", sound = "SFX_Lanza_Punta", pitch = 1.5, jitter = 0.04, volume = 0.35 } }

local TUG: { Types.Layer } = { puff(4, 2, 9), { kind = "Sound", sound = "SFX_Guadana_Cadena", pitch = 1.25, jitter = 0.05, volume = 0.55 } }

local function kick(model: Model, layers: { Types.Layer }, spot: Vector3)
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") or Quality.tierFor(root.Position, isMine(model)) < 2 then
		return
	end
	local ctx = newContext({ character = model, weaponId = "", step = 1 }, Timeline.new(0), isMine(model))
	if ctx then
		ctx.ground = World.ground(root.CFrame * spot)
		Layers.play(ctx, layers, 0)
	end
end

MotionController.heard = function(model: Model, name: string)
	if name == "FootDown_L" or name == "FootDown_R" then
		kick(model, STEP_DUST, Vector3.new(if name == "FootDown_R" then 0.6 else -0.6, 0, -1.2))
	elseif name == "Pull" then -- arranca el hacha del suelo
		kick(model, PULL_DUST, Vector3.new(0, 0, -5))
	elseif name == "Tug" then -- el tirón de la cadena
		kick(model, TUG, Vector3.new(-0.6, 0, -1.8))
	elseif name == "Draw" then -- desclava la lanza
		kick(model, DRAW, Vector3.new(0, 0, -1))
	elseif name == "Land" then
		kick(model, SKID_DUST, Vector3.zero)
	end
end
Gait.armed = Carry.armed
Carry.aim = MotionController.blade
Gait.heard = function(model: Model, name: string, spot: Vector3)
	kick(model, if name == "RunStart" then PUSH_DUST elseif name == "Brake" then SKID_DUST else STEP_DUST, spot)
end

function VFXController.cancel(character: Model)
	MotionController.stop(character)
	local fighter = fighters[character]
	if fighter and fighter.tl then
		fighter.tl:cancel()
		fighter.tl = nil
	end
end

-- Hornea las mallas de un equipamiento. Llámalo al equipar, no al golpear.
function VFXController.prepare(weaponId: string, skinId: string)
	local phases = Skins.get(skinId, Weapons.get(weaponId).id).phases
	Shapes.prepare("Spike", nil, 1)
	Shapes.prepare("Spike", nil, 2)
	for i = 1, 2 do
		Shapes.prepare("Needle", nil, 1)
		Shapes.prepare("Clean", "SwordArc", i)
	end
	for _, layers in phases :: any do
		for _, layer: Types.Layer in layers do
			if layer.kind == "Flurry" then
				for i = 1, 2 do
					Shapes.prepare(layer.shape or "Brush", "SwordArc", i)
				end
			end
			if layer.kind ~= "Mesh" then
				continue
			end
			local names = if type(layer.shape) == "table" then layer.shape else { layer.shape }
			for _, name in names do
				if ShapeMath.exists(name) then
					for i, step in Weapons.get(weaponId).steps do
						Shapes.prepare(name, step.profile, i)
					end
				end
			end
		end
	end
end

return VFXController
