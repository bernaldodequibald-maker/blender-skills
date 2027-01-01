-- lune run tests/film <carpeta> <Skin> [Arma]  : combo completo a 30 fps para tools/preview/film.js
-- lune run tests/film <carpeta> <Skin> ULTI    : su ulti, con poses, cámara y pantalla
--   RIG=R6 delante para verla en R6. LEJOS=10 pone al rival a 10 studs; LADO=1 mira de lado, con efectos.
--   Con un cuarto argumento LIMPIO: su cámara, sin efectos. CUERPO: de cerca, de lado y sin efectos, para revisar poses.
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local Env = require("./env")
local V3, CF = Env.roblox.Vector3, Env.roblox.CFrame

local out, skinId, weaponId = process.args[1], process.args[2], process.args[3] or "Espada"
local isUlt = weaponId == "ULTI"
local bare = process.args[4] == "CUERPO" or process.args[5] == "CUERPO"
local clean = process.args[4] == "LIMPIO" -- con su cámara pero sin efectos: solo cuerpos, arma y cadena
local real = process.args[4] == "COMBO" -- partida de verdad: teclas, red de 80 ms, dash y bloqueo
Env.rig = process.env.RIG or "R15"
local me = Env.newPlayer("Yo", V3.new(0, 3, 0))
local foe = Env.newPlayer("Rival", V3.new(0, 3, if isUlt then -6 else -5))
Env.setLocal(me)
if isUlt then -- el servidor los deja cara a cara
	foe.Character.HumanoidRootPart.CFrame = CF.new(0, 3, -6, -1, 0, 0, 0, 1, 0, 0, 0, -1)
end
do -- a mano: el lookAt de Lune no coincide con el de Roblox
	local near = process.args[4] == "COMBO" -- a la distancia a la que se juega
	local eye = if process.env.LADO then V3.new(13, 5, -3.2) elseif bare then V3.new(8.5, 5, 3.5) elseif near then V3.new(7.5, 6.5, 9.5) else V3.new(9, 9.5, 19)
	local back = (eye - (if bare then V3.new(0, 3.2, -2.2) elseif process.env.LADO then V3.new(0, 3.2, -4.6) elseif near then V3.new(1, 3.2, -4.5) else V3.new(0, 4.5, -4))).Unit
	local right = V3.yAxis:Cross(back).Unit
	Env.camera.CFrame = CF.fromMatrix(eye, right, back:Cross(right), back)
end
for name, def in Env.require(Env.shared.Assets).Textures do
	def.id = name
end
if real then
	Env.ping, Env.wire = 0.08, function() return 0.04 end
	Env.require(Env.server["Main"])
	me:SetAttribute("WeaponId", weaponId)
	me:SetAttribute("SkinId", skinId)
else
	Env.require(Env.server.VFXBroadcaster)
end
Env.require(Env.client)
local Controller = Env.require(Env.client.VFXController)
local Weapons = Env.require(Env.shared.Weapons)
local ShapeMath = Env.require(Env.client.ShapeMath)
local Context = Env.require(Env.client.Layers.Context)
local folder = Env.workspace:FindFirstChild("CombatVFX_Runtime")
local Lighting = Env.game:GetService("Lighting")

local function r(n) return math.round(n * 1000) / 1000 end
local function vec(v) return { r(v.X), r(v.Y), r(v.Z) } end
local function rgb(c) return { r(c.R), r(c.G), r(c.B) } end
local function comps(cf) local o = { cf:GetComponents() } for i, n in o do o[i] = r(n) end return o end
local function numbers(s) local o = {} for _, k in s.Keypoints do table.insert(o, { r(k.Time), r(k.Value) }) end return o end
local function colors(s) local o = {} for _, k in s.Keypoints do table.insert(o, { r(k.Time), r(k.Value.R), r(k.Value.G), r(k.Value.B) }) end return o end

local emitters, index = {}, {} -- cada Emit se describe una vez; los cuadros solo llevan su edad
local seen = 0
local function advance(dt)
	for i = seen + 1, #Env.log.emits do
		local e = Env.log.emits[i]
		local m = e.emitter
		table.insert(emitters, {
			count = e.count, cf = comps(e.cframe), name = m.Parent.Name:sub(5), life = { m.Lifetime.Min, m.Lifetime.Max },
			speed = { m.Speed.Min, m.Speed.Max }, spread = { m.SpreadAngle.X, m.SpreadAngle.Y }, drag = m.Drag, acc = vec(m.Acceleration),
			size = numbers(m.Size), trans = numbers(m.Transparency), color = colors(m.Color), le = m.LightEmission, li = m.LightInfluence, bright = m.Brightness,
			dir = m.EmissionDirection.Name, orient = m.Orientation.Name, rot = { m.Rotation.Min, m.Rotation.Max }, spin = { m.RotSpeed.Min, m.RotSpeed.Max },
			sphere = m.Shape.Name == "Sphere", z = m.ZOffset,
		})
		index[#emitters] = { e = m, age = 0 }
	end
	seen = #Env.log.emits
	for _, it in index do
		it.age += dt * it.e.TimeScale
	end
end

local LIMBS = if Env.rig == "R6" then { "Torso", "Head", "Left Arm", "Right Arm", "Left Leg", "Right Leg" } else Env.limbs
local function gui()
	local screen = me.PlayerGui:FindFirstChild("CombatVFX_Screen")
	if not screen or not screen.Enabled then return nil end
	local fill, lines, card = screen.Fill, screen.Lines, screen.Card
	return {
		bar = screen.Bar1.Size.Y.Scale,
		fill = { rgb(fill.BackgroundColor3), r(fill.BackgroundTransparency) },
		lines = { rgb(lines.ImageColor3), r(lines.ImageTransparency), lines.Rotation },
		slit = { rgb(screen.Slit.BackgroundColor3), r(screen.Slit.BackgroundTransparency), screen.Slit.Rotation, screen.Slit.Size.X.Scale, screen.Slit.Size.Y.Scale },
		card = { rgb(card.BackgroundColor3), r(card.BackgroundTransparency), rgb(card.Glyph.TextColor3), rgb(card.Glyph.UIStroke.Color), card.Glyph.Text, card.Glyph.Size.Y.Scale },
	}
end

local frames = {}
local blade
local function snap()
	local ribbons = {}
	local shot = { parts = {}, beams = {}, emits = {}, blade = blade and vec(blade), cam = comps(Env.camera.CFrame), fov = Env.camera.FieldOfView, fills = {}, lights = {} }
	do
		shot.rigs = {}
		for i, player in { me, foe } do
			shot.rigs[i] = {}
			for k, name in LIMBS do shot.rigs[i][k] = comps(player.Character:FindFirstChild(name).CFrame) end
		end
		shot.gui = gui()
	end
	shot.sun = Lighting.Brightness / 3
	for _, a in Env.workspace.Terrain:GetChildren() do
		local light = a.Name == "VFX_Light" and a:FindFirstChildOfClass("PointLight")
		if light and light.Enabled and light.Brightness > 0.05 then
			table.insert(shot.lights, { vec(a.WorldPosition), rgb(light.Color), r(light.Brightness), r(light.Range) })
		end
	end
	for _, p in folder:GetChildren() do
		if p:IsA("BasePart") and p.CFrame.Position.Y < 5000 and p.Transparency < 1 then
			table.insert(shot.parts, { m = p:GetAttribute("MeshIndex") or 0, ball = p:IsA("Part") and p.Shape.Name == "Ball",
				base = p:GetAttribute("Base") and vec(p:GetAttribute("Base")), size = vec(p.Size), cf = comps(p.CFrame), color = rgb(p.Color), t = r(p.Transparency), mat = p.Material.Name })
		elseif p:IsA("Beam") and p.Enabled then
			local a, b = p.Attachment0.WorldCFrame, p.Attachment1.WorldCFrame
			local kp = p.Color.Keypoints
			table.insert(ribbons, { z = p.ZOffset, p0 = vec(a.Position), p1 = vec(b.Position), c0 = vec(a.Position + a.RightVector * p.CurveSize0), c1 = vec(b.Position - b.RightVector * p.CurveSize1),
				w0 = r(p.Width0), w1 = r(p.Width1), tex = p.Texture, t = numbers(p.Transparency), color = rgb(kp[1].Value), color1 = rgb(kp[#kp].Value), bright = p.Brightness, le = p.LightEmission })
		elseif p:IsA("Highlight") and p.Enabled then
			table.insert(shot.fills, { who = if p.Adornee == me.Character then 0 else 1, fill = rgb(p.FillColor), outline = rgb(p.OutlineColor) })
		end
	end
	table.sort(ribbons, function(a, b) return a.z < b.z end)
	shot.beams = ribbons
	for i, it in index do
		if it.age >= 0 and it.age < emitters[i].life[2] then
			table.insert(shot.emits, { i, r(it.age) })
		end
	end
	local grade = Lighting:FindFirstChild("CombatVFX_Grade")
	if grade and grade.Enabled then
		shot.grade = { b = grade.Brightness, c = grade.Contrast, s = grade.Saturation, tint = rgb(grade.TintColor) }
	end
	if bare or clean then
		local arms = {}
		for _, p in folder:GetChildren() do
			if p.Name == "VFX_Arm" and p.CFrame.Position.Y < 5000 then table.insert(arms, { m = 0, ball = p.Shape.Name == "Ball", size = vec(p.Size), cf = comps(p.CFrame), color = rgb(p.Color), t = 0, mat = p.Material.Name }) end
		end
		shot.parts, shot.beams, shot.emits, shot.lights, shot.fills, shot.gui, shot.grade = arms, {}, {}, {}, {}, nil, nil
		shot.sun = 1
		if bare and (isUlt or real) then -- sigue al atacante de lado
			local at = me.Character:FindFirstChild(LIMBS[if Env.rig == "R6" then 1 else 2]).Position
			local eye = V3.new(at.X + 8, math.max(at.Y + 1.5, 2), at.Z + 3)
			local back = (eye - at - V3.new(0, 0, -1.5)).Unit
			local right = V3.yAxis:Cross(back).Unit
			shot.cam, shot.fov = comps(CF.fromMatrix(eye, right, back:Cross(right), back)), 70
		end
	end
	table.insert(frames, shot)
end

local clock = 0
local STEP = 120 // (tonumber(process.env.FPS) or 30)
local function run(seconds, before)
	for _ = 1, math.round(seconds * 120) do
		if before then before() end
		Env.frame(1 / 120)
		advance(1 / 120)
		clock += 1
		if clock % STEP == 0 then snap() end
	end
end

Lighting.Brightness = 3
if real then
	-- El simulador no tiene física: aquí se mueve la raíz con los LinearVelocity del juego.
	local K = Env.roblox.Enum
	local fall = {}
	local eye, back = Env.camera.CFrame, V3.zero
	local function physics()
		if not bare then -- la cámara acompaña al jugador, como en el juego
			back = back:Lerp(me.Character.HumanoidRootPart.CFrame.Position - V3.new(0, 3, 0), if (back - me.Character.HumanoidRootPart.CFrame.Position).Magnitude > 8 then 1 else 0.08)
			Env.camera.CFrame = eye + back
		end
		for _, player in { me, foe } do
			local root = player.Character.HumanoidRootPart
			local launch, dash = root:FindFirstChild("CombatLaunch"), root:FindFirstChild("CombatDash")
			local v = fall[player] or V3.zero
			if launch then v = launch:FindFirstChildOfClass("LinearVelocity").VectorVelocity end
			local step = v
			local drag = root:FindFirstChild("CombatDrag")
			if drag then step = drag:FindFirstChildOfClass("LinearVelocity").VectorVelocity end
			if dash then local p = dash:FindFirstChildOfClass("LinearVelocity").PlaneVelocity step = V3.new(p.X, 0, p.Y) end
			local at = root.CFrame.Position + step / 120
			if at.Y <= 3 then at = V3.new(at.X, 3, at.Z) v = V3.new(v.X * 0.9, 0, v.Z * 0.9) end
			fall[player] = if launch then v else v - V3.new(0, 196 / 120, 0)
			root.CFrame = root.CFrame - root.CFrame.Position + at
			root.Position = at
			local human = player.Character:FindFirstChildOfClass("Humanoid")
			human.Health = 1000
		end
	end
	local function key(name, down) Env.actions["CombatVFX_" .. name](nil, if down then K.UserInputState.Begin else K.UserInputState.End) end
	local function turn(player, position, yaw)
		local c, s = math.cos(yaw), math.sin(yaw)
		player.Character.HumanoidRootPart.CFrame = CF.new(position.X, position.Y, position.Z, c, 0, s, 0, 1, 0, -s, 0, c)
		fall[player] = V3.zero
	end
	turn(foe, V3.new(0, 3, -(tonumber(process.env.LEJOS) or 5)), math.pi)
	Controller.prepare(weaponId, skinId)
	run(0.3, physics)
	key("Attack", true) run(2.1, physics) key("Attack", false) run(1.6, physics) -- 4 golpes y remate
	turn(me, V3.new(0, 3, 0), 0) turn(foe, V3.new(0, 3, -5), math.pi) run(0.6, physics)
	key("Attack", true) run(0.62, physics) key("Attack", false) run(0.27, physics) -- dos golpes y dash
	me.Character:FindFirstChildOfClass("Humanoid").MoveDirection = V3.new(1, 0, 0)
	run(0.1, physics) key("Dash", true) run(0.8, physics)
	turn(me, V3.new(0, 3, 0), 0) turn(foe, V3.new(0, 3, -5), math.pi) run(1.2, physics)
	do -- carrera: arranca, corre hacia el rival y frena delante
		turn(me, V3.new(-5, 3, 14), 0) turn(foe, V3.new(6, 3, -14), math.pi) run(0.5, physics)
		local root, speed = me.Character.HumanoidRootPart, 0
		local function go(want)
			return function()
				speed += math.clamp(want - speed, -200 / 120, 120 / 120)
				root.AssemblyLinearVelocity = V3.new(0, 0, -speed)
				physics()
				local at = root.CFrame.Position + V3.new(0, 0, -speed / 120)
				root.CFrame = root.CFrame - root.CFrame.Position + at
				root.Position = at
			end
		end
		run(1.5, go(16)) run(1.1, go(0))
		turn(me, V3.new(0, 3, 0), 0) turn(foe, V3.new(0, 3, -5), math.pi) run(0.3, physics)
	end
	Env.game:GetService("ReplicatedStorage").CombatVFXRemotes.BlockRequest.OnServerEvent:Fire(foe, true) -- el rival se cubre
	run(0.3, physics)
	key("Attack", true) run(2.1, physics) key("Attack", false) run(1.6, physics)
elseif isUlt then
	local Ultimate = Env.require(Env.client.UltimateController)
	Ultimate.prepare((skinId:gsub("II$", "")))
	run(0.2)
	Ultimate.play({ attacker = me.Character, victim = foe.Character, skinId = skinId, stage = me.Character.HumanoidRootPart.CFrame })
	local Ults = Env.require(Env.shared.Ultimates)
	run(Ults.length(Ults.get(skinId)) + 0.3)
else
Controller.prepare(weaponId, skinId)
run(0.2)
local steps = Weapons.List[weaponId].steps
for i, step in steps do
	local info = { character = me.Character, weaponId = weaponId, skinId = skinId, step = i, seq = 9000 + i, victims = { foe.Character }, positions = { V3.new(0, 3.3, -4.1) } }
	Controller.swing(info)
	local ctx = { root = me.Character.HumanoidRootPart, step = step }
	local t, hit = 0, false
	local length = if step.finisher then 3.6 else step.windup + step.active + math.min(step.recover, 0.22) + step.hitstop
	run(length, function()
		t += 1 / 120
		-- Durante el hitstop el arma también se queda clavada.
		local impactAt = step.windup + 0.05
		local swingT = if t > impactAt then math.max(impactAt, t - step.hitstop) else t
		local u = math.clamp((swingT - step.windup) / step.active, 0, 1)
		blade = Context.swingFrame(ctx) * (ShapeMath.path(step.profile, u, 0.55) * step.radius)
		if not hit and t >= impactAt then
			hit = true
			Controller.hit(info)
		end
	end)
end
end

local meshes = {}
for i, m in Env.meshes do
	local v, t = {}, {}
	for _, p in m.verts do for _, n in vec(p) do table.insert(v, n) end end
	for _, f in m.tris do for k = 1, 3 do table.insert(t, f[k] - 1) end end
	meshes[i] = { v = v, t = t }
end
fs.writeFile(`{out}/{skinId}{if isUlt then "_ULTI" else ""}.json`, serde.encode("json", { rig = Env.rig, skin = skinId, weapon = weaponId, armed = (function() for _, p in folder:GetChildren() do if p.Name == "VFX_Arm" then return true end end return false end)(), frames = frames, emitters = emitters, meshes = meshes }))
print(#frames, "cuadros", #emitters, "ráfagas", #Env.log.warnings, "avisos", Env.log.warnings[1] or "")
