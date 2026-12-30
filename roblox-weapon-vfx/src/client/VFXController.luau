--!strict
-- Orquesta las 5 capas de un golpe:
--   t = 0                 anticipation
--   t = step.windup       slash
--   confirmación servidor impact + cámara/hitstop   (o suelo, si es un slam que falla)
--   impacto + 0.07        linger
--   impacto + climaxAt    climax (solo remates que lo definan)
--
-- API: swing(info), hit(info), cancel(character), prepare(weaponId, skinId)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("CombatVFX")
local Skins = require(Shared:WaitForChild("Skins"))
local Types = require(Shared:WaitForChild("Types"))
local Weapons = require(Shared:WaitForChild("Weapons"))

local CameraFX = require(script.Parent.CameraFX)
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
	tl: Timeline.Timeline?,
	state: { suspended: { () -> () } },
}

local fighters: { [Model]: Fighter } = setmetatable({}, { __mode = "k" }) :: any

local function fighterOf(character: Model): Fighter
	local known = fighters[character]
	if known then
		return known
	end
	local fighter: Fighter = { seq = -1, landed = false, tl = nil, state = { suspended = {} } }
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
	MotionController.swing(info.character, info.weaponId, info.step, late)
	local tl = Timeline.new(late)
	fighter.tl = tl
	local ctx = newContext(info, tl, isMine(info.character))
	if not ctx then
		return
	end
	local step, phases = ctx.step, Skins.get(info.skinId).phases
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

local function playCamera(info: Types.HitInfo, ctx: Layers.Context, spec: Types.CameraSpec)
	local attacker, victim = info.character, info.victims[1]
	local stop = ctx.step.hitstop * spec.hitstopScale

	-- Hitstop: atacante, víctimas y el propio VFX, un frame después para que el
	-- destello ya esté en pantalla cuando todo se congela.
	ctx.tl:at(ctx.tl.clock + 0.017, function()
		ctx.tl:freeze(stop)
		Hitstop.apply(attacker, stop)
		MotionController.freeze(attacker, stop)
		for _, model in info.victims do
			Hitstop.apply(model, stop)
			MotionController.freeze(model, stop)
		end
	end)

	local mine = ctx.involved
	local position = (ctx.impact :: CFrame).Position
	local distance = (Workspace.CurrentCamera.CFrame.Position - position).Magnitude
	CameraFX.shake(spec.shake * (if mine then 1 else 0.5 * math.clamp(1 - distance / 70, 0, 1)), spec.roughness)
	if mine then
		CameraFX.punch(spec.fov)
		CameraFX.impactFrames(spec.frames, attacker, victim)
		if spec.vignette then
			CameraFX.vignette(spec.vignette, spec.vignetteColor)
		end
	end
end

function VFXController.hit(info: Types.HitInfo)
	if #info.positions == 0 then
		return
	end
	local fighter = fighterOf(info.character)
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

	local skin = Skins.get(info.skinId)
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
			playCamera(info, ctx, if ctx.step.finisher then skin.camera.finisher else skin.camera.light)
			local climax, spec = skin.phases.climax, skin.camera.climax
			if ctx.step.finisher and climax then
				tl:at(tl.clock + (skin.climaxAt or 0.8), function()
					if not ctx.root.Parent then
						return
					end
					Layers.play(ctx, climax, tl.clock)
					if spec then
						playCamera(info, ctx, spec)
					end
				end)
			end
		end
	end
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
	local phases = Skins.get(skinId).phases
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
