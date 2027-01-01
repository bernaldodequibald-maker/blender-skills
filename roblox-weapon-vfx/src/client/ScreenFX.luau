--!strict
-- Pantalla de las ultis: barras de cine, planos de color, líneas de velocidad, cartel,
-- mundo a oscuras y telón de fondo. El estado se calcula entero en cada cuadro a partir
-- del reloj, así que congelar o cancelar la ulti no deja nada encendido.
--   Fill  color, trans                         plano de color (destello)
--   Lines color, back, trans, spin             líneas radiales TX_SpeedLines
--   Card  text, color, back                    cartel con glifo a pantalla completa
--   Dim   amount                               apaga la luz del mapa, no la de los efectos
--   Void  color, dist, attacker, victim        telón de color; siluetas encima
--   Grade brightness, contrast, saturation, tint
--   Slit  color, angle, thick, reach, trans    un tajo que cruza la pantalla entera
-- flash = true: se omite entero con ReduceFlashes.

local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("CombatVFX")
local Assets = require(Shared:WaitForChild("Assets"))
local Types = require(Shared:WaitForChild("Types"))
local CameraFX = require(script.Parent.CameraFX)
local Context = require(script.Parent.Layers.Context)
local World = require(script.Parent.World)

local ScreenFX = {}

local gui: ScreenGui?
local slit: Frame
local fill: Frame, lines: ImageLabel, card: Frame, glyph: TextLabel, stroke: UIStroke
local bars: { Frame } = {}
local curtain: Part

local function frame(name: string, order: number): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BorderSizePixel = 0
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundTransparency = 1
	f.ZIndex = order
	f.Parent = gui
	return f
end

local function build()
	local screen = Instance.new("ScreenGui")
	screen.Name = "CombatVFX_Screen"
	screen.IgnoreGuiInset = true
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 50
	screen.Enabled = false
	gui = screen

	fill = frame("Fill", 1)
	slit = frame("Slit", 4)
	slit.AnchorPoint = Vector2.new(0.5, 0.5)
	slit.Position = UDim2.fromScale(0.5, 0.5)
	lines = Instance.new("ImageLabel")
	lines.Name = "Lines"
	lines.AnchorPoint = Vector2.new(0.5, 0.5)
	lines.Position = UDim2.fromScale(0.5, 0.5)
	lines.Size = UDim2.fromScale(1.5, 1.5)
	lines.SizeConstraint = Enum.SizeConstraint.RelativeXX -- cuadrada: puede girar sin dejar esquinas
	lines.BackgroundTransparency = 1
	lines.ZIndex = 2
	lines.Parent = screen
	card = frame("Card", 3)
	glyph = Instance.new("TextLabel")
	glyph.Name = "Glyph"
	glyph.AnchorPoint = Vector2.new(0.5, 0.5)
	glyph.Position = UDim2.fromScale(0.5, 0.5)
	glyph.Size = UDim2.fromScale(0.9, 0.7)
	glyph.BackgroundTransparency = 1
	glyph.TextScaled = true
	glyph.Font = Enum.Font.GothamBlack
	glyph.ZIndex = 4
	glyph.Parent = card
	stroke = Instance.new("UIStroke")
	stroke.Thickness = 6
	stroke.Parent = glyph
	for i = 1, 2 do
		local bar = frame("Bar" .. i, 5)
		bar.BackgroundColor3 = Color3.new(0, 0, 0)
		bar.BackgroundTransparency = 0
		bar.AnchorPoint = Vector2.new(0, i - 1)
		bar.Position = UDim2.fromScale(0, i - 1)
		table.insert(bars, bar)
	end
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	curtain = Instance.new("Part")
	curtain.Name = "CombatVFX_Curtain"
	curtain.Size = Vector3.new(2000, 1400, 0.2)
	curtain.Material = Enum.Material.Neon
	curtain.Transparency = 1
	World.setup(curtain)
end

local LIGHT = { "Brightness", "EnvironmentDiffuseScale", "EnvironmentSpecularScale" }
local AMBIENT = { "Ambient", "OutdoorAmbient" }
local saved: { [string]: any }? = nil

local function dim(amount: number)
	local before = saved
	if amount > 0.001 then
		if not before then
			before = {}
			for _, list in { LIGHT, AMBIENT } do
				for _, name in list do
					(before :: any)[name] = (Lighting :: any)[name]
				end
			end
			saved = before
		end
		local keep = 1 - amount
		for _, name in LIGHT do
			(Lighting :: any)[name] = (before :: any)[name] * keep
		end
		for _, name in AMBIENT do
			(Lighting :: any)[name] = Color3.new():Lerp((before :: any)[name], keep)
		end
	elseif before then
		for name, value in before do
			(Lighting :: any)[name] = value
		end
		saved = nil
	end
end

local function hide()
	CameraFX.hold(nil, nil, nil)
	dim(0)
	curtain.Transparency = 1
	curtain.CFrame = CFrame.new(0, 9000, 0)
	fill.BackgroundTransparency = 1
	slit.BackgroundTransparency = 1
	lines.ImageTransparency = 1
	card.BackgroundTransparency = 1
	glyph.TextTransparency = 1
	stroke.Transparency = 1
end

function ScreenFX.begin()
	if not gui then
		build()
	end
	(gui :: ScreenGui).Enabled = true
	hide()
end

function ScreenFX.finish()
	hide();
	(gui :: ScreenGui).Enabled = false
end

-- t: segundos de ulti; length: duración total. Llamar con la cámara ya colocada.
function ScreenFX.update(list: { Types.Layer }, t: number, length: number, attacker: Model, victim: Model)
	hide()
	local calm = Players.LocalPlayer:GetAttribute("ReduceFlashes") == true or GuiService.ReducedMotionEnabled
	local cinema = math.clamp(math.min(t / 0.25, (length - t) / 0.35), 0, 1) * 0.085
	for _, bar in bars do
		bar.Size = UDim2.fromScale(1, cinema)
	end
	for _, item in list do
		local from, dur: number = item.at or 0, item.dur or 0.3
		if t < from or t >= from + dur or (item.flash and calm) then
			continue
		end
		local a = (t - from) / dur
		local trans = Context.number(item.trans, a, 0)
		if item.kind == "Fill" then
			fill.BackgroundColor3 = item.color
			fill.BackgroundTransparency = if calm then math.max(trans, 0.7) else trans
		elseif item.kind == "Lines" then
			local texture = Assets.texture("TX_SpeedLines")
			if item.back and not calm then
				fill.BackgroundColor3 = item.back
				fill.BackgroundTransparency = trans
			end
			if texture and not calm then
				lines.Image = texture
				lines.ImageColor3 = item.color
				lines.ImageTransparency = trans
				-- Salta cada 2 cuadros en vez de girar suave: se lee como dibujo a mano.
				lines.Rotation = math.floor(t * 15) * (item.spin or 67) % 360
			end
		elseif item.kind == "Slit" then
			slit.BackgroundColor3 = item.color
			slit.BackgroundTransparency = trans
			slit.Rotation = item.angle or 0
			slit.Size = UDim2.fromScale(1.5 * Context.number(item.reach, a, 1), Context.number(item.thick, a, 0.01))
		elseif item.kind == "Card" then
			local pop = 1 + 0.35 * math.max(1 - a * 6, 0)
			glyph.Size = UDim2.fromScale(0.9 * pop, 0.7 * pop)
			glyph.Text = item.text
			glyph.TextColor3 = item.back
			glyph.TextTransparency = trans
			stroke.Color = item.color
			stroke.Transparency = trans
			card.BackgroundColor3 = item.back
			card.BackgroundTransparency = trans
		elseif item.kind == "Dim" then
			dim(Context.number(item.amount, a, 0.8))
		elseif item.kind == "Void" then
			-- Nunca blanco puro: por debajo del umbral, el Bloom no lava las siluetas negras.
			curtain.Color = Context.color(item.color, a):Lerp(Color3.new(0, 0, 0), 0.14)
			curtain.Transparency = trans
			curtain.CFrame = Workspace.CurrentCamera.CFrame * CFrame.new(0, 0, -(item.dist or 40))
			if item.attacker and trans < 0.5 then
				CameraFX.hold({ dur = 0, fill = item.attacker, outline = item.outline, second = item.victim }, attacker, victim)
			end
		elseif item.kind == "Grade" then
			local k = 1 - trans
			CameraFX.hold({
				dur = 0,
				brightness = (item.brightness or 0) * k,
				contrast = (item.contrast or 0) * k,
				saturation = (item.saturation or 0) * k,
				tint = Color3.new(1, 1, 1):Lerp(item.tint or Color3.new(1, 1, 1), k),
			}, attacker, victim)
		end
	end
end

return ScreenFX
