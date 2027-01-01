--!strict
-- Ayudas para reproducir las ultis UL_ en tu juego. No trae botón, ni daño, ni cooldown: eso es tuyo.
--
--   local UltiAnim = require(...UltiAnim)
--   UltiAnim.chains(personaje)                      -- solo la guadaña: monta las cadenas que mueve UL_Guadana
--   UltiAnim.place(atacante, victima)               -- cara a cara, a 6 studs, y quietos
--   UltiAnim.show(personaje, true)                  -- enseña las cadenas; con false las esconde
--   (reproduce UL_X en el atacante y UL_X_Victima en la víctima, a la vez)
--   UltiAnim.finish(atacante, "UL_X")               -- al terminar: deja a cada uno donde lo dejó la animación
--   UltiAnim.finish(victima, "UL_X_Victima")
--
-- place y finish mueven el HumanoidRootPart: llámalos desde el servidor.

local UltiAnim = {}

local LINKS = 22 -- por cadena; la pieza 23 es la punta
local FINAL: { [string]: CFrame } = {} --FINALES--

-- Las animaciones mueven el cuerpo, no el HumanoidRootPart, así que durante la escena debe estar anclado.
function UltiAnim.place(attacker: Model, victim: Model)
	local a, b = attacker:FindFirstChild("HumanoidRootPart") :: BasePart, victim:FindFirstChild("HumanoidRootPart") :: BasePart
	a.Anchored, b.Anchored = true, true
	local foot = b.Position.Y - a.Position.Y
	b.CFrame = a.CFrame * CFrame.new(0, foot, -6) * CFrame.Angles(0, math.pi, 0)
end

function UltiAnim.finish(character: Model, name: string)
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	for _, track in if animator then animator:GetPlayingAnimationTracks() else {} do
		if track.Name == name then
			track:Stop(0)
		end
	end
	root.CFrame *= FINAL[name] or CFrame.identity
	root.Anchored = false
end

-- Las piezas se llaman como en la animación y cuelgan del HumanoidRootPart con un Motor6D cada una.
function UltiAnim.chains(character: Model): Model
	local old = character:FindFirstChild("CadenasUlti")
	if old then
		return old :: Model
	end
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
	local model = Instance.new("Model")
	model.Name = "CadenasUlti"
	for _, side in { "L", "R" } do
		for i = 1, LINKS + 1 do
			local tip = i > LINKS
			local part = Instance.new("Part")
			part.Name = string.format("Cadena%s_%02d", side, i)
			part.Size = if tip then Vector3.new(0.34, 0.34, 1.3) else Vector3.new(0.17, 0.52, 0.98)
			part.Color = Color3.fromHex(if tip then "#e8b93c" elseif i % 2 == 0 then "#b9c3cf" else "#7f8996")
			part.Material = Enum.Material.Metal
			part.CanCollide, part.CanQuery, part.CanTouch, part.Massless = false, false, false, true
			part.Transparency = 1
			part.CFrame = root.CFrame
			local joint = Instance.new("Motor6D")
			joint.Name = part.Name
			joint.Part0, joint.Part1 = root, part
			joint.Parent = part
			part.Parent = model
		end
	end
	model.Parent = character
	return model
end

function UltiAnim.show(character: Model, visible: boolean)
	local model = character:FindFirstChild("CadenasUlti")
	for _, part in if model then model:GetChildren() else {} do
		if part:IsA("BasePart") then
			part.Transparency = if visible then 0 else 1
		end
	end
end

return UltiAnim
