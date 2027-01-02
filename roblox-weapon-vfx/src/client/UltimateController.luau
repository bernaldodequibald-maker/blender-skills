--!strict
-- Reproduce una ulti: poses, cámara, pantalla y golpes de efecto comparten un Timeline,
-- así que un hitstop congela la escena entera. Solo atacante y víctima ven la cámara;
-- los demás ven los efectos en el mapa.
-- API: play(info), cancel(character), prepare(skinId)

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("CombatVFX")
local Types = require(Shared:WaitForChild("Types"))
local Ultimates = require(Shared:WaitForChild("Ultimates"))
local Markers = require(Shared:WaitForChild("Markers"))

local Arms = require(script.Parent.Arms)
local Chains = require(script.Parent.Chains)
local CameraFX = require(script.Parent.CameraFX)
local Joints = require(script.Parent.Joints)
local Layers = require(script.Parent.Layers)
local MotionController = require(script.Parent.MotionController)
local Poser = require(script.Parent.Poser)
local Quality = require(script.Parent.Quality)
local ScreenFX = require(script.Parent.ScreenFX)
local ShapeMath = require(script.Parent.ShapeMath)
local Shapes = require(script.Parent.Shapes)
local Telegraph = require(script.Parent.Telegraph)
local Timeline = require(script.Parent.Timeline)
local World = require(script.Parent.World)

local UltimateController = {}

type Actor = { model: Model, root: BasePart, rig: Poser.Rig, keys: { Types.PoseKey }, pose: Poser.Pose, motion: Poser.Motion, feet: Poser.Feet }
type Scene = {
	spec: Types.Ultimate,
	tl: Timeline.Timeline,
	stage: CFrame,
	attacker: Actor,
	victim: Actor,
	mine: boolean,
	arms: Arms.Set?,
	chains: Chains.Set?,
	step: number, -- última pisada que levantó polvo
	stop: number, -- cuánto dura el hitstop que corre ahora
}

local rng = Random.new()
local scenes: { [Model]: Scene } = {}
local camera: { scene: Scene, kind: Enum.CameraType, fov: number }? = nil

local function actor(model: Model, keys: { Types.PoseKey }, snap: number?): Actor?
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return nil
	end
	local resolved = Poser.resolve(keys, snap)
	return { model = model, root = root, rig = Poser.rig(model), keys = resolved, pose = resolved[1].pose, motion = Poser.motion(snap), feet = Poser.feet() }
end

-- Dónde se VE el torso (el root real está quieto y anclado).
local function seen(a: Actor): Vector3
	return a.root.CFrame * (a.pose.PS or Vector3.zero)
end

local function limb(model: Model, names: { string }): BasePart?
	for _, name in names do
		local part = model:FindFirstChild(name)
		if part and part:IsA("BasePart") then
			return part
		end
	end
	return nil
end

-- Marcos extra para los layers: attacker, victim (sin giro), torso, weapon (la mano), blade (el
-- arma, también en vuelo), stage.
local function resolver(scene: Scene): (string) -> CFrame?
	local turn = scene.stage - scene.stage.Position
	return function(name: string): CFrame?
		if name == "stage" then
			return scene.stage
		elseif name == "attacker" then
			return turn + seen(scene.attacker)
		elseif name == "victim" then
			return turn + seen(scene.victim)
		elseif name == "torso" then
			local torso = limb(scene.attacker.model, { "Torso", "UpperTorso" })
			return if torso then torso.CFrame else nil
		elseif name == "blade" and scene.arms and #scene.arms.arms > 0 then
			return Arms.frame(scene.arms)
		elseif name == "weapon" or name == "blade" then
			local hand = limb(scene.attacker.model, { "RightHand", "Right Arm" })
			return if hand then hand.CFrame * CFrame.new(0, -hand.Size.Y / 2, -3) else nil
		end
		return nil
	end
end

local function point(scene: Scene, value: any): Vector3
	if value == "attacker" then
		return seen(scene.attacker)
	elseif value == "victim" then
		return seen(scene.victim)
	elseif value == "both" then
		return (seen(scene.attacker) + seen(scene.victim)) / 2
	end
	return scene.stage * (value or Vector3.zero)
end

local function playBeat(scene: Scene, beat: Types.UltBeat, tier: number)
	local tl = scene.tl
	local at = point(scene, beat.pos or "victim")
	local turn = scene.stage - scene.stage.Position
	local ctx: Layers.Context = {
		tl = tl,
		character = scene.attacker.model,
		root = scene.attacker.root,
		step = {
			profile = "SwordArc", radius = beat.radius or 10, roll = beat.roll or 0, windup = 0, hold = 0, active = 0.16, recover = 0,
			damage = 0, hitstop = 0, hitboxSize = Vector3.zero, hitboxOffset = Vector3.zero, finisher = true,
			cancel = 0, stun = 0, push = 0,
		},
		stepIndex = 1,
		tier = tier,
		involved = scene.mine,
		state = { suspended = {} },
		impact = turn + at,
		ground = World.ground(at + Vector3.new(0, 2, 0), 60),
		resolve = resolver(scene),
	}
	Layers.play(ctx, beat.layers, tl.clock)
	local spec = beat.camera
	if not spec then
		return
	end
	if (spec.hitstop or 0) > 0 then
		tl:at(tl.clock + 0.017, function()
			tl:freeze(spec.hitstop or 0)
			scene.stop = math.max(tl.frozen, 1e-3)
		end)
	end
	local distance = (Workspace.CurrentCamera.CFrame.Position - at).Magnitude
	CameraFX.shake((spec.shake or 0) * (if scene.mine then 1 else 0.6 * math.clamp(1 - distance / 120, 0, 1)), spec.roughness or 9, spec.decay)
	if scene.mine then
		CameraFX.punch(spec.fov or 0)
		CameraFX.impactFrames(spec.frames or {}, scene.attacker.model, scene.victim.model)
		if spec.vignette then
			CameraFX.vignette(spec.vignette, spec.vignetteColor)
		end
	end
end

-- CÁMARA -------------------------------------------------------------------------------

local function calm(): boolean
	return Players.LocalPlayer:GetAttribute("ReduceFlashes") == true or GuiService.ReducedMotionEnabled
end

local function shotCFrame(scene: Scene, t: number): (CFrame, number)
	local shots = scene.spec.shots
	local index = 1
	for i, shot in shots do
		if t >= shot.at then
			index = i
		end
	end
	local shot = shots[index]
	local finish = if shots[index + 1] then shots[index + 1].at else scene.spec.dur
	local k = Poser.ease(shot.ease or "InOut", (t - shot.at) / math.max(finish - shot.at, 0.01))
	local origin = if shot.rel then point(scene, shot.rel) - scene.stage.Position else Vector3.zero
	local from = shot.from:Lerp(shot.to or shot.from, k)
	if shot.via then -- travelling en curva
		from = shot.from:Lerp(shot.via, k):Lerp(shot.via:Lerp(shot.to or shot.from, k), k)
	end
	if shot.orbit then -- grúa: gira alrededor del actor o de `pivot`
		local pivot = shot.pivot or Vector3.zero
		from = pivot + CFrame.Angles(0, math.rad(shot.orbit * k), 0) * (from - pivot)
	end
	if shot.sway then -- cámara en mano
		from += Vector3.new(math.sin(t * 2.3) + math.sin(t * 5.1) * 0.4, math.sin(t * 2.9 + 1) + math.sin(t * 6.3) * 0.3, 0) * shot.sway
	end
	local eye = scene.stage * from + origin
	local look = point(scene, shot.look):Lerp(point(scene, shot.lookTo or shot.look), k) + (shot.lift or Vector3.zero)
	-- Si hay una pared en medio, la cámara se acerca en vez de atravesarla.
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { scene.attacker.model, scene.victim.model, World.Folder }
	params.RespectCanCollide = true
	local hit = Workspace:Raycast(look, eye - look, params)
	if hit then
		eye = hit.Position + hit.Normal * 0.5
	end
	local roll = (shot.roll or 0) + ((shot.rollTo or shot.roll or 0) - (shot.roll or 0)) * k
	local fov = (shot.fov or 60) + ((shot.fovTo or shot.fov or 60) - (shot.fov or 60)) * k
	return CFrame.lookAt(eye, look) * CFrame.Angles(0, 0, math.rad(roll)), fov
end

RunService:BindToRenderStep("CombatVFX_Ultimate", Enum.RenderPriority.Camera.Value, function()
	local held = camera
	if held then
		local scene = held.scene
		local cf, fov = shotCFrame(scene, scene.tl.clock)
		Workspace.CurrentCamera.CFrame = cf
		Workspace.CurrentCamera.FieldOfView = fov
	end
end)

-- Las manos ya están en su sitio: el arma se coloca justo antes de dibujar.
RunService:BindToRenderStep("CombatVFX_UltimateArms", Enum.RenderPriority.Last.Value, function()
	for _, scene in scenes do
		if scene.arms then
			Arms.update(scene.arms, scene.tl.clock, scene.stage)
			local hand = limb(scene.attacker.model, { "LeftHand", "Left Arm" })
			local torso = limb(scene.victim.model, { "UpperTorso", "Torso" })
			local heel = Arms.heel(scene.arms)
			if scene.chains and hand and torso and heel then
				local palm = if hand.Name == "LeftHand" then hand.Position else hand.CFrame * Vector3.new(0, -hand.Size.Y / 2 + 0.1, 0)
				Chains.update(scene.chains, scene.tl.clock, scene.stage, { L = palm, R = heel }, torso.CFrame, scene.stage.Position.Y + scene.attacker.rig.floor)
			end
		end
	end
end)

-- Va después de la sacudida para que el telón acompañe a la cámara final.
RunService:BindToRenderStep("CombatVFX_UltimateScreen", Enum.RenderPriority.Camera.Value + 2, function()
	for _, scene in scenes do
		if scene.mine then
			ScreenFX.update(scene.spec.screen, scene.tl.clock, scene.spec.dur, scene.attacker.model, scene.victim.model)
		end
	end
end)

-- Temblor de la víctima en el hitstop: de lado si está en el suelo, de arriba abajo en el aire; un
-- vaivén por cuadro que se apaga antes de que vuelva a moverse.
local function tremble(scene: Scene, pose: Poser.Pose): Vector3
	local left = math.clamp(scene.tl.frozen / scene.stop, 0, 1)
	local way = if math.floor((scene.stop - scene.tl.frozen) * 60 / 2) % 2 == 0 then 1 else -1
	local size = (0.1 + 0.9 * math.min(scene.stop / 0.2, 1)) * 0.3 * left * way
	return if pose.PS.Y > 0.3 then Vector3.new(0, size, 0) else Vector3.new(size, 0, 0)
end

-- Suelo de verdad bajo un pie: cuánto sube o baja respecto al plano de la escena.
local function terrain(a: Actor): (Vector3) -> number
	return function(spot: Vector3): number
		local at = a.root.CFrame * Vector3.new(spot.X, a.rig.floor, spot.Z)
		local found = World.ground(at + Vector3.new(0, 1.6, 0), 3.2)
		return if found then math.clamp(found.position.Y - at.Y, -1.4, 1.4) else 0
	end
end

-- PreSimulation corre después del Animator: lo que se escribe aquí es lo que se ve.
RunService.PreSimulation:Connect(function()
	for _, scene in scenes do
		for i, a in { scene.attacker, scene.victim } do
			if Joints.throttled(a.model) then
				continue -- tan lejos que el motor ya no lo anima
			end
			a.pose = Poser.live(a.motion, a.keys, scene.tl.clock)
			local shown = a.pose
			if scene.tl.frozen > 0 then -- hitstop: todo quieto, pero la víctima vibra
				local shake = if i == 2 then 0.16 else 0.03
				shown = table.clone(shown)
				if scene.spec.phases then
					if i == 2 then
						shown.PS += tremble(scene, shown)
					end
				else
					shown.PS += rng:NextUnitVector() * shake
				end
			end
			local gaze: Vector3? = nil
			if scene.spec.phases then
				local other = if i == 1 then scene.victim else scene.attacker
				gaze = a.root.CFrame:PointToObjectSpace(seen(other))
			end
			Poser.apply(a.rig, shown, nil, nil, a.motion.smear, nil, nil, a.feet, scene.tl.clock, gaze)
		end
	end
end)

local function finish(scene: Scene)
	if scenes[scene.attacker.model] ~= scene then
		return
	end
	scenes[scene.attacker.model] = nil
	if scene.arms then
		Arms.drop(scene.arms)
	end
	if scene.chains then
		Chains.drop(scene.chains)
	end
	Poser.release(scene.attacker.rig)
	Poser.release(scene.victim.rig)
	local held = camera
	if held and held.scene == scene then
		camera = nil
		Workspace.CurrentCamera.CameraType = held.kind
		Workspace.CurrentCamera.FieldOfView = held.fov
	end
	if scene.mine then
		ScreenFX.finish()
	end
end

function UltimateController.play(info: Types.UltInfo)
	local spec = Ultimates.get(info.skinId)
	UltimateController.cancel(info.attacker)
	MotionController.stop(info.attacker, true)
	MotionController.stop(info.victim, true)
	local attacker, victim = actor(info.attacker, spec.attacker, spec.snap), actor(info.victim, spec.victim, spec.snap)
	if not attacker or not victim then
		return
	end
	local me = Players.LocalPlayer.Character
	local mine = me ~= nil and (me == info.attacker or me == info.victim)
	local tier = Quality.tierFor(info.stage.Position, mine)
	if tier == 0 then
		return
	end
	local tl = Timeline.new(math.clamp(info.elapsed or 0, 0, 0.5))
	local scene: Scene = { spec = spec, tl = tl, stage = info.stage, attacker = attacker, victim = victim, mine = mine, arms = Arms.take(info.attacker, spec.weapon, spec.glow, spec.throws), stop = 1, step = -1 }
	if spec.chains and scene.arms then
		scene.arms.loose = true -- su cadena de siempre la sustituyen las dos sueltas
		scene.chains = Chains.take(spec.chains)
	end
	scenes[info.attacker] = scene
	if spec.phases then
		attacker.feet.ground, victim.feet.ground = terrain(attacker), terrain(victim)
		local final = spec.phases[#spec.phases]
		attacker.feet.heard = function(name: string, spot: Vector3)
			if tl.clock < 0.05 or tl.clock - scene.step < 0.12 then
				return -- dos pies a la vez levantan un solo polvo
			end
			local heavy = final ~= nil and math.abs(tl.clock - final.impact) < 0.12
			local layers = Markers.build(name, if heavy then 3 else 1, spec.palette)
			if layers then
				scene.step = tl.clock
				playBeat(scene, { at = tl.clock, mark = name, pos = info.stage:PointToObjectSpace(attacker.root.CFrame * spot), layers = layers }, tier)
			end
		end
	end
	if mine then
		ScreenFX.begin()
		if not calm() then -- con "reducir movimiento" la cámara se queda con el jugador
			local current = Workspace.CurrentCamera
			camera = { scene = scene, kind = current.CameraType, fov = current.FieldOfView }
			current.CameraType = Enum.CameraType.Scriptable
		end
	end
	tl:clip(spec.dur - tl.clock, function()
		-- Alguien salió del juego o murió: se devuelve todo al instante.
		return not attacker.root:IsDescendantOf(Workspace) or not victim.root:IsDescendantOf(Workspace)
	end, function()
		finish(scene)
	end)
	Telegraph.play(tl, spec, function(): Vector3
		return seen(victim)
	end)
	for _, beat in spec.beats do
		tl:at(beat.at, function()
			if scenes[info.attacker] == scene then
				playBeat(scene, beat, tier)
			end
		end)
	end
end

function UltimateController.cancel(attacker: Model)
	local scene = scenes[attacker]
	if scene then
		scene.tl:cancel()
	end
end

function UltimateController.prepare(skinId: string, fighterId: string?)
	Shapes.prepare("Spike", nil, 1)
	Shapes.prepare("Spike", nil, 2)
	Shapes.prepare("Needle", nil, 1)
	local scenes = { Ultimates.forSkin(skinId, 1), Ultimates.forSkin(skinId, 2) }
	local fighter = if fighterId then Ultimates.Fighters[fighterId] else nil
	for _, skill in if fighter then fighter.skills else {} do
		table.insert(scenes, skill)
	end
	for _, spec in scenes do
		for _, beat in spec.beats do
			for _, layer in beat.layers do
				local name = layer.shape
				if layer.kind == "Flurry" then
					Shapes.prepare(name or "Brush", "SwordArc", 1)
					Shapes.prepare(name or "Brush", "SwordArc", 2)
				elseif layer.kind == "Moon" then
					Shapes.prepare("Disc", nil, 1)
					Shapes.prepare("HalfDisc", nil, 1)
				elseif layer.kind == "Pillars" then
					Shapes.prepare("Column", nil, 1)
					Shapes.prepare("Obelisk", nil, 1)
				elseif layer.kind == "Web" then
					Shapes.prepare("Link", nil, 1)
				elseif layer.kind == "Wings" then
					Shapes.prepare("Feather", nil, 1)
				elseif layer.kind == "Mesh" and ShapeMath.exists(name) then
					Shapes.prepare(name, "SwordArc", 1)
				end
			end
		end
	end
end

return UltimateController
