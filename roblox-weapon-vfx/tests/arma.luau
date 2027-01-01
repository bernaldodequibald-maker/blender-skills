-- lune run tests/arma [R6|R15] [Espada|Hacha|Daga|Lanza|Guantes|Guadaña|Bate] : un arma entera en el juego normal. Tiempos del combo, topes de cada articulación,
-- carrera (arranque, zancada clavada al suelo, frenada), arma en la mano, estela y tamaño de los efectos.
local process = require("@lune/process")
local Env = require("./env")
local V3, CF = Env.roblox.Vector3, Env.roblox.CFrame
local K = Env.roblox.Enum
local FRAME = 1 / 60
Env.rig = process.args[1] or "R15"
local R6 = Env.rig == "R6"
local ID = process.args[2] or "Espada"
local WANT = ({ Espada = { caps = { 6, 6, 8, 14 }, tip = 5.1, lean = { 7, 13 } }, Hacha = { caps = { 7, 7, 9, 16 }, tip = 4.6, lean = { 9, 16 } }, Daga = { caps = { 5, 5, 6, 10 }, tip = 2.5, lean = { 10, 18 } }, Lanza = { caps = { 6, 7, 7, 14 }, tip = 6.2, lean = { 7, 13 } }, Guantes = { caps = { 5, 6, 7, 12 }, tip = 1, lean = { 7, 13 } }, ["Guadaña"] = { caps = { 7, 7, 8, 15 }, tip = 5.6, lean = { 7, 13 } }, Bate = { caps = { 6, 6, 8, 15 }, tip = 4, lean = { 7, 13 } } })[ID]
local me = Env.newPlayer("Yo", V3.new(0, 3, 0))
local foe = Env.newPlayer("Rival", V3.new(0, 3, -5))
Env.setLocal(me)
Env.camera.CFrame = CF.new(0, 6, 14)
Env.ping, Env.wire = 0.08, function() return 0.04 end
Env.require(Env.server["Main"])
me:SetAttribute("WeaponId", ID)
Env.require(Env.client)
local Weapons, Limits = Env.require(Env.shared.Weapons), Env.require(Env.client.Limits)
local Motion, Gait, Carry, Moves = Env.require(Env.client.MotionController), Env.require(Env.client.Gait), Env.require(Env.client.Carry), Env.require(Env.client.Moves)
local Joints, CameraFX = Env.require(Env.client.Joints), Env.require(Env.client.CameraFX)
local mine, root = Env.data(me.Character).canon, me.Character.HumanoidRootPart
local failed = 0
local function check(name, ok, value)
	print(`  {if ok then "ok   " else "FALLA"} {name}{if value ~= nil then `  ({value})` else ""}`)
	if not ok then failed += 1 end
end
local function n(x) return math.round(x * 1000) / 1000 end
local function key(name, down) Env.actions["CombatVFX_" .. name](nil, if down then K.UserInputState.Begin else K.UserInputState.End) end

print("Combo")
do -- el tronco se para en la pausa y la punta viaja en el golpe
	local steps = Weapons.List[ID].steps
	for i, want in { { 2, 5 }, { 2, 5 }, { 3, 6 }, { 4, 10 } } do
		check(`golpe {i}: pausa de {want[1]} cuadros y hitstop de {want[2]}`, math.abs(steps[i].hold - want[1] / 60) < 1e-6 and math.abs(steps[i].hitstop - want[2] / 60) < 1e-6)
		local clip = Moves.swing(ID, i)
		local at = {}
		for _, m in clip.marks do at[m.name] = at[m.name] or m.at end
		local function speed(t) return math.abs(clip.at(t + 0.004).WS.Y - clip.at(t - 0.004).WS.Y) / 0.008 end
		local still, fast = speed((at.Hold + steps[i].windup - 2.6 / 60) / 2 + FRAME), 0 -- el pecho va un cuadro detrás de la cadera
		for k = 0, 10 do fast = math.max(fast, speed(steps[i].windup - 2.6 / 60 + k * 0.01)) end
		check("la pausa se nota frente al tajo", still < fast * 0.25, `{math.round(still)} frente a {math.round(fast)} °/s`)
		check("marcadores en orden", at.WindupStart < at.Hold and at.Hold < at.Smear and at.Smear < at.Impact and at.Impact < at.ImpactEnd)
	end
end

-- Topes: brazos, tronco y cabeza dentro de lo que dobla una persona; las bisagras no se doblan al revés.
local rigs = { Joints.find(mine), Joints.find(foe.Character) }
local over, which = 0, ""
local function joints()
	for r, list in rigs do
		for channel, joint in list do
			local move = joint.turn * joint.object.Transform * joint.turn:Inverse()
			local ball = Limits.Ball[channel]
			if ball and not channel:find("^[RL][LF]$") then
				local swing = Limits.split(move)
				local _, angle = Limits.axis(swing)
				if math.deg(angle) - ball.swing > over then over, which = math.deg(angle) - ball.swing, channel .. r end
			elseif Limits.Hinge[channel] then
				local _, angle = Limits.axis(move)
				local axis = Limits.axis(move)
				local bend = math.deg(angle) * math.sign(axis.X)
				local out = math.max(Limits.Hinge[channel][1] - bend, bend - Limits.Hinge[channel][2])
				if math.deg(angle) > 1 and out > over then over, which = out, channel .. r end
			end
		end
	end
end
foe.Character:FindFirstChildOfClass("Humanoid").Health = 1000
local drawn = false
Env.run(4)
local sent = #Env.log.damage
key("Attack", true)
local fovs = {}
local clipNow -- el golpe en marcha y su reloj
do
	local swing = Moves.swing
	Moves.swing = function(id, index, from)
		local clip = swing(id, index, from)
		local own = { index = index, t = 0 }
		local at = clip.at
		clip.at = function(t) own.t = t return at(t) end
		clipNow = own
		return clip
	end
end
local nailed, longest, before = 0, 0, nil -- cuadros seguidos con la punta quieta junto al suelo
local air, touched = 0, false -- cuadros con los dos pies en el aire tras el remate, y si luego pisa
local function hop(landed)
	if landed < 4 then return end
	local least = math.huge
	for _, name in if R6 then { "Left Leg", "Right Leg" } else { "LeftFoot", "RightFoot" } do
		local part = mine[name]
		for _, x in { -0.5, 0.5 } do for _, z in { -0.5, 0.5 } do least = math.min(least, (part.CFrame * V3.new(x * part.Size.X, -part.Size.Y / 2, z * part.Size.Z)).Y) end end
	end
	if least > 0.3 then air += 1 elseif air > 0 and least < 0.1 then touched = true end
end
local off, seen = 0, 0 -- grados que se aparta la punta del rival mientras entra
local function point()
	local swing = clipNow
	local step = swing and Weapons.List[ID].steps[swing.index]
	local base, tip = Carry.edge(mine)
	if not step or not tip or Weapons.Profiles[step.profile].kind ~= "line" then return end
	local t = swing.t
	if t >= step.windup and t <= step.windup + step.active then
		local want = V3.new(0, math.sin(math.rad(step.pitch or 0)), -1).Unit
		off, seen = math.max(off, math.deg(math.acos(math.clamp((tip.WorldPosition - base.WorldPosition).Unit:Dot(want), -1, 1)))), seen + 1
	end
end
local reached = {} -- guantes: lo más lejos que llega cada puño, y con qué mano
local gap, flung, loose = 0, {}, 0 -- cadena: hueco mayor entre eslabones, cuánto vuela la hoja, distancia de las puntas a su sitio
local wrapped = 0 -- bate: cuadros a la espalda tras el remate
local function special()
	local swing = clipNow
	local step = swing and Weapons.List[ID].steps[swing.index]
	if not step then return end
	local active = swing.t >= step.windup and swing.t <= step.windup + step.active + 0.02
	if ID == "Guantes" and active then
		for side, name in { L = if R6 then "Left Arm" else "LeftHand", R = if R6 then "Right Arm" else "RightHand" } do
			local part = mine[name]
			local z = -root.CFrame:PointToObjectSpace(part.CFrame * V3.new(0, if R6 then -0.9 else 0, 0)).Z
			local best = reached[swing.index]
			if not best or z > best.z then reached[swing.index] = { z = z, side = side } end
		end
	elseif ID == "Guadaña" then
		local links = Carry.chain(mine)
		for i = 2, #links do gap = math.max(gap, (links[i].CFrame.Position - links[i - 1].CFrame.Position).Magnitude) end
		if #links > 0 then
			local palm = mine[if R6 then "Left Arm" else "LeftHand"].CFrame * V3.new(0, if R6 then -0.9 else 0, 0)
			loose = math.max(loose, (links[#links].CFrame.Position - palm).Magnitude)
		end
		local base, tip = Carry.edge(mine)
		if tip and active then flung[swing.index] = math.max(flung[swing.index] or 0, -root.CFrame:PointToObjectSpace(tip.WorldPosition).Z) end
	elseif ID == "Bate" and swing.index == 4 and swing.t > step.windup + step.active then
		local _, tip = Carry.edge(mine)
		if tip and root.CFrame:PointToObjectSpace(tip.WorldPosition).Z > 0.5 then wrapped += 1 end
	end
end
local function nail(landed)
	special()
	hop(landed)
	point()
	local _, point = Carry.edge(mine)
	if point and landed >= 4 then
		local here = point.WorldPosition
		nailed = if before and here.Y < 2.1 and here.Y > -0.6 and (here - before).Magnitude < 0.12 then nailed + 1 else 0
		longest, before = math.max(longest, nailed), here
	end
end
Env.run(2.3, FRAME, function()
	joints()
	drawn = drawn or Carry.armed(mine)
	local landed = #Env.log.damage - sent
	nail(landed)
	fovs[landed] = math.max(fovs[landed] or 0, 70 - Env.camera.FieldOfView)
end)
key("Attack", false)
Env.run(1.5, FRAME, function()
	joints()
	nail(#Env.log.damage - sent)
end)
check("ninguna articulación pasa de su tope", over < 5, `{n(over)}° {which}`) -- el freno del brazo puede ir unos grados por fuera entre dos poses buenas
check("el arma se ve en la mano", drawn)
local base, tip = Carry.edge(mine)
local hand = mine:FindFirstChild(if R6 then "Right Arm" else "RightHand")
check("y la estela sale de su punta", base ~= nil and math.abs((tip.WorldPosition - hand.CFrame.Position).Magnitude - WANT.tip) < 1.2, base and n((tip.WorldPosition - hand.CFrame.Position).Magnitude))
if ID == "Daga" then check("el remate lo despega del suelo y cae de pie", air >= 6 and air < 24 and touched, `{air} cuadros en el aire`) end
if ID == "Guantes" then
	local hands, far = "", math.huge
	for i = 1, 4 do hands ..= reached[i].side far = math.min(far, reached[i].z) end
	check("pega con las dos manos, alternando", hands == "LRLR", hands)
	check("y los cuatro puños llegan", far > 2, `{n(far)} studs`)
elseif ID == "Guadaña" then
	check("la cadena va entera, sin huecos", gap > 0.2 and gap < 0.62, `{n(gap)} studs entre eslabones`)
	check("y no se suelta de la mano", loose < 0.8, n(loose))
	check("lanzada llega lejos", flung[3] > 10 and flung[4] > 9, `{n(flung[3])} y {n(flung[4])} studs`)
elseif ID == "Bate" then
	check("tras el home run se queda con el bate a la espalda", wrapped >= 15, `{wrapped} cuadros`)
end
if ID == "Lanza" then check("la punta va derecha al rival en cada estocada", seen >= 9 and off < 12, `{n(off)}° en {seen} cuadros`) end
if ID == "Hacha" then check("tras el remate se queda clavada, con media hoja fuera", longest >= 10, `{longest} cuadros`) end
check("los golpes ligeros no mueven el zoom", (fovs[1] or 0) < 0.1 and (fovs[2] or 0) < 0.1, `{n(fovs[1] or 0)} / {n(fovs[2] or 0)}`)
check("el remate sí", (fovs[4] or 0) > 3, n(fovs[4] or 0))
Env.run(6)
check("y se guarda al enfriarse el combate", not Carry.armed(mine) and #Carry.chain(mine) == 0)
check("todo suelto", Motion.count() == 0 and Gait.count() == 0)

print("Carrera")
local speed = 0
local feet = if R6 then { "Left Leg", "Right Leg" } else { "LeftFoot", "RightFoot" }
local size = mine[feet[1]].Size
local function soles() -- punto de apoyo de cada pie y su altura
	local out = {}
	for i, name in feet do
		local cf = mine[name].CFrame
		local low, spot = math.huge, nil
		for _, x in { -0.5, 0.5 } do for _, z in { -0.5, 0.5 } do
			local p = cf * V3.new(x * size.X, -size.Y / 2, z * size.Z)
			low = math.min(low, p.Y)
		end end
		spot = cf
		out[i] = { low = low, spot = spot }
	end
	return out
end
local function touch(a, b) -- cuánto se ha movido la esquina que toca el suelo
	local best, low = V3.zero, math.huge
	for _, x in { -0.5, 0.5 } do for _, z in { -0.5, 0.5 } do
		local corner = V3.new(x * size.X, -size.Y / 2, z * size.Z)
		if (a * corner).Y < low then best, low = a * corner - b * corner, (a * corner).Y end
	end end
	return best
end
local function torso() return root.CFrame:ToObjectSpace(mine[if R6 then "Torso" else "UpperTorso"].CFrame) end
local heard = {}
local inner = Gait.heard
Gait.heard = function(model, name, spot) heard[name] = (heard[name] or 0) + 1 inner(model, name, spot) end
local function run(seconds, want, way, each)
	Env.run(seconds, FRAME, function()
		speed += math.clamp(want - speed, -200 / 60, 130 / 60)
		root.AssemblyLinearVelocity = way * speed
		if each then each() end
		local at = root.CFrame.Position + way * speed / 60
		root.CFrame = root.CFrame.Rotation + at
		root.Position = at
	end)
end
local F = V3.new(0, 0, -1)
local low, leanStart, leanRun, k = 0, 0, 0, 0
local function lean() return -math.deg(math.asin(math.clamp(torso().UpVector.Z, -1, 1))) end -- + adelante
run(0.3, 16, F, function()
	low = math.min(low, torso().Position.Y)
	leanStart = math.max(leanStart, lean())
end)
local rest = if R6 then 0 else 0.2
check("arranca agachándose", low < rest - (if R6 then 0.25 else 0.45), n(low))
check("y se vence hacia delante para coger fuerza", leanStart > 10, `{n(leanStart)}°`)
local prev, slid, planted, total, jump, last = nil, 0, { 0, 0 }, 0, 0, nil
run(1.6, 16, F, function()
	leanRun += lean() k += 1
	local now = soles()
	if prev then
		for i = 1, 2 do
			if now[i].low < 0.02 and prev[i].low < 0.02 then
				local d = touch(now[i].spot, prev[i].spot)
				slid = math.max(slid, V3.new(d.X, 0, d.Z).Magnitude)
				planted[i] += 1
			end
		end
	end
	total += 1
	prev = now
	local t = torso()
	if last then jump = math.max(jump, math.deg(math.acos(math.clamp(t.LookVector:Dot(last.LookVector), -1, 1)))) end
	last = t
end)
leanRun /= k
check("corre inclinado, sin tumbarse", leanRun > WANT.lean[1] and leanRun < WANT.lean[2], `{n(leanRun)}°`)
check("los dos pies pisan", planted[1] > 8 and planted[2] > 8, `{planted[1]} y {planted[2]} cuadros de {total}`)
check("y el que pisa no patina", slid < (if R6 then 0.12 else 0.05), `{n(slid)} studs/cuadro`)
check("el tronco va suave", jump < 9, `{n(jump)}°/cuadro`)
local back = 0
run(0.7, 0, F, function() back = math.min(back, lean()) end)
check("frena echando el tronco atrás", back < -6 and (heard.Brake or 0) == 1, `{n(back)}°`)
check("avisa de cada pisada", (heard.FootDown_R or 0) >= 3 and (heard.FootDown_L or 0) >= 3 and heard.RunStart == 1)
Env.run(1)
check("parado suelta el cuerpo", Gait.count() == 0 and Motion.count() == 0)
local clean = true
for _, joint in rigs[1] do clean = clean and joint.object.Transform.Position.Magnitude < 0.01 and joint.object.Transform.LookVector.Z < -0.999 end
check("y vuelve a tu animación de reposo", clean)
for name, way in { ["de lado"] = V3.new(1, 0, 0), ["de espaldas"] = V3.new(0, 0, 1), ["en diagonal"] = V3.new(-1, 0, -1).Unit } do
	over, which, prev, slid = 0, "", nil, 0
	run(0.9, 16, way, function()
		joints()
		local now = soles()
		if prev then for i = 1, 2 do if now[i].low < 0.02 and prev[i].low < 0.02 then local d = touch(now[i].spot, prev[i].spot) slid = math.max(slid, V3.new(d.X, 0, d.Z).Magnitude) end end end
		prev = now
	end)
	check(`{name}: sin romperse`, over < 3, `{n(over)}° {which}`)
	run(0.8, 0, way)
end
Weapons.List[ID].gait = false
run(0.5, 16, F)
check("sin `gait` manda la carrera del juego", Gait.count() == 0)
run(0.5, 0, F)
Weapons.List[ID].gait = true

print("Efectos")
do -- tope de tamaño por fuerza, y nada grande hasta que pasa el hitstop
	local skin = Env.require(Env.shared.Skins).get("Acero", ID)
	local ShapeMath, steps = Env.require(Env.client.ShapeMath), Weapons.List[ID].steps
	local caps, bad = WANT.caps, nil
	for _, layer in skin.phases.impact do
		if layer.kind ~= "Emit" and layer.kind ~= "Mesh" and layer.kind ~= "Beam" then continue end
		for i = 1, 4 do
			if layer.steps and not table.find(layer.steps, i) then continue end
			local wide = 0
			if layer.kind == "Mesh" then for _, s in layer.scale do wide = math.max(wide, s * (if layer.shape == "Needle" then 2 elseif ShapeMath.isStyle(layer.shape) then (if Weapons.Profiles[steps[i].profile].sweep then steps[i].radius * 2 * math.sin(math.rad(Weapons.Profiles[steps[i].profile].sweep / 2)) else steps[i].radius) else 2)) end
			elseif layer.kind == "Beam" then wide = (layer.inner + layer.length) * 1.5 else for _, p in layer.props.Size.Keypoints do wide = math.max(wide, p.Value) end end
			if wide > caps[i] * 1.25 then bad = `golpe {i}: {layer.kind} de {wide}` end
			if (layer.at or 0) < 0.04 and wide > 3.5 then bad = `golpe {i}: {layer.kind} de {wide} durante el hitstop` end
		end
	end
	check("ninguno pasa de su tope ni tapa el hitstop", bad == nil, bad)
end
check("sin avisos", #Env.log.warnings == 0, Env.log.warnings[1])
print(if failed == 0 then "\nTodo en verde" else `\n{failed} fallos`)
process.exit(if failed == 0 then 0 else 1)
