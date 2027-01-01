--!strict
-- Sacudida, golpe de FOV, viñeta e impact frames. Todo en tiempo real (no se congela
-- con el hitstop) y sin tocar el Timeline.
--
-- La sacudida se deshace antes de que corra la cámara y se vuelve a aplicar después;
-- si se dejara puesta, la cámara iría derivando hacia el suelo o el cielo.

local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Types = require(game:GetService("ReplicatedStorage"):WaitForChild("CombatVFX"):WaitForChild("Types"))

local World = require(script.Parent.World)

local CameraFX = {}

local MAX_ANGLE = math.rad(3.2)

local trauma, roughness = 0, 14
local fade = 2.4 -- trauma por segundo
local fovKick = 0
local cleanFrame: CFrame?, shakenFrame: CFrame? = nil, nil
local cleanFov: number?, kickedFov: number? = nil, nil
local clock = 0

local function reduced(): boolean
	return Players.LocalPlayer:GetAttribute("ReduceFlashes") == true or GuiService.ReducedMotionEnabled
end

-- Trauma 0..1 acumulable; la fuerza es trauma², así los golpes ligeros apenas mueven.
-- decay: segundos en apagarse del todo; sin él, la caída larga de siempre.
function CameraFX.shake(amount: number, rough: number?, decay: number?)
	local left = trauma
	trauma = math.clamp(trauma + amount * (if reduced() then 0.25 else 1), 0, 1)
	roughness = rough or roughness
	if amount >= left * 0.5 then -- manda la sacudida más fuerte
		fade = if decay then math.max(trauma, 0.1) / decay else 2.4
	end
end

function CameraFX.punch(degrees: number)
	if not reduced() then
		fovKick = degrees
	end
end

-- Solo se deshace si nadie más tocó la cámara entretanto (cinemáticas, zoom, etc.).
RunService:BindToRenderStep("CombatVFX_Undo", Enum.RenderPriority.Camera.Value - 1, function()
	local camera = Workspace.CurrentCamera
	if camera and cleanFrame and shakenFrame and camera.CFrame:FuzzyEq(shakenFrame, 1e-4) then
		camera.CFrame = cleanFrame
	end
	if camera and cleanFov and kickedFov and math.abs(camera.FieldOfView - kickedFov) < 1e-3 then
		camera.FieldOfView = cleanFov
	end
	cleanFrame, shakenFrame, cleanFov, kickedFov = nil, nil, nil, nil
end)

RunService:BindToRenderStep("CombatVFX_Apply", Enum.RenderPriority.Camera.Value + 1, function(dt: number)
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	clock += dt * roughness
	trauma = math.max(trauma - dt * fade, 0)
	fovKick *= math.exp(-dt * 13)
	if trauma > 0 then
		local power = trauma * trauma * MAX_ANGLE
		cleanFrame = camera.CFrame
		camera.CFrame *= CFrame.Angles(
			math.noise(clock, 0.3, 1.7) * 2 * power,
			math.noise(clock, 7.1, 4.3) * 2 * power,
			math.noise(clock, 13.9, 8.2) * 2.6 * power
		)
		shakenFrame = camera.CFrame
	end
	if math.abs(fovKick) > 0.05 then
		cleanFov = camera.FieldOfView
		camera.FieldOfView += fovKick
		kickedFov = camera.FieldOfView
	end
end)

-- IMPACT FRAMES ------------------------------------------------------------------------

local grade = Instance.new("ColorCorrectionEffect")
grade.Name = "CombatVFX_Grade"
grade.Enabled = false
grade.Parent = Lighting

local function newSilhouette(): Highlight
	local h = Instance.new("Highlight")
	h.Name = "CombatVFX_Silhouette"
	h.FillTransparency = 0
	h.OutlineTransparency = 0
	h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	h.Enabled = false
	h.Parent = World.Folder
	return h
end
local silhouettes = { newSilhouette(), newSilhouette() }

local playing: { frames: { Types.ScreenFrame }, index: number, left: number }? = nil

local base: Types.ScreenFrame? = nil -- lo que queda puesto entre impact frames (ultis)

local function show(wanted: Types.ScreenFrame?)
	local frame = wanted or base
	grade.Enabled = frame ~= nil
	if frame then
		grade.Brightness = frame.brightness or 0
		grade.Contrast = frame.contrast or 0
		grade.Saturation = frame.saturation or 0
		grade.TintColor = frame.tint or Color3.new(1, 1, 1)
	end
	for i, h in silhouettes do
		local fill = frame and frame.fill
		h.Enabled = fill ~= nil and h.Adornee ~= nil
		if frame and fill then
			h.FillColor = if i == 2 then frame.second or fill else fill
			h.OutlineColor = frame.outline or fill
		end
	end
end

-- Deja un ajuste de imagen fijo hasta nuevo aviso; nil lo quita.
function CameraFX.hold(frame: Types.ScreenFrame?, attacker: Model?, victim: Model?)
	if frame == nil and base == nil then
		return
	end
	base = frame
	if not playing then
		if frame and frame.fill then
			silhouettes[1].Adornee, silhouettes[2].Adornee = attacker, victim
		end
		show(nil)
	end
end

local lastFrames = 0

-- Como mucho una secuencia cada 0.35 s: evita el estroboscopio en ráfagas de daga.
function CameraFX.impactFrames(frames: { Types.ScreenFrame }, attacker: Model, victim: Model?)
	local now = os.clock()
	if #frames == 0 or reduced() or now - lastFrames < 0.35 then
		return
	end
	lastFrames = now
	silhouettes[1].Adornee = attacker
	silhouettes[2].Adornee = victim
	playing = { frames = frames, index = 1, left = frames[1].dur }
	show(frames[1])
end

-- VIÑETA -------------------------------------------------------------------------------

local VIGNETTE_FADE = 3
local vignette = 0
local panels: { Frame } = {}

local function buildVignette()
	local gui = Instance.new("ScreenGui")
	gui.Name = "CombatVFX_Vignette"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = -5
	-- Cuatro bordes con degradado: no necesita textura.
	for _, side in { { 0, 0, 0.45, 1, 0 }, { 0.55, 0, 0.45, 1, 180 }, { 0, 0, 1, 0.4, 90 }, { 0, 0.6, 1, 0.4, 270 } } do
		local panel = Instance.new("Frame")
		panel.BorderSizePixel = 0
		panel.Position = UDim2.fromScale(side[1], side[2])
		panel.Size = UDim2.fromScale(side[3], side[4])
		panel.BackgroundTransparency = 1
		local gradient = Instance.new("UIGradient")
		gradient.Rotation = side[5]
		gradient.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.1),
			NumberSequenceKeypoint.new(0.5, 0.75),
			NumberSequenceKeypoint.new(1, 1),
		})
		gradient.Parent = panel
		panel.Parent = gui
		table.insert(panels, panel)
	end
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end
task.spawn(buildVignette)

function CameraFX.vignette(strength: number, color: Color3?)
	vignette = math.max(vignette, strength)
	for _, panel in panels do
		panel.BackgroundColor3 = color or Color3.new(0, 0, 0)
	end
end

RunService.PreRender:Connect(function(dt: number)
	local seq = playing
	if seq then
		seq.left -= dt
		if seq.left <= 0 then
			seq.index += 1
			local nextFrame = seq.frames[seq.index]
			if nextFrame then
				seq.left = nextFrame.dur
			else
				playing = nil
			end
			show(nextFrame)
		end
	end
	if vignette > 0 then
		vignette = math.max(vignette - dt * VIGNETTE_FADE, 0)
		for _, panel in panels do
			panel.BackgroundTransparency = 1 - math.min(vignette, 1)
		end
	end
end)

return CameraFX
