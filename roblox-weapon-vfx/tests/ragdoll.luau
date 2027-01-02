-- lune run tests/ragdoll : monta y desmonta el ragdoll en R15 (AnimationConstraint y Motor6D) y en R6.
-- Solo comprueba la construcción y los topes. Lune no tiene física: cómo cae hay que verlo en Studio.
local process = require("@lune/process")
local Env = require("./env")
local roblox = Env.roblox
local V3, CF, Instance = roblox.Vector3, roblox.CFrame, roblox.Instance
local DEG = 180 / math.pi
local failed = 0
local function check(name, ok) print((if ok then "  ok    " else "  FALLA ") .. name) if not ok then failed += 1 end end

local groups, owner = {}, "nadie"
roblox.implementMethod("PhysicsService", "IsCollisionGroupRegistered", function(_, n) return groups[n] == true end)
roblox.implementMethod("PhysicsService", "RegisterCollisionGroup", function(_, n) groups[n] = true end)
roblox.implementMethod("PhysicsService", "CollisionGroupSetCollidable", function() end)
roblox.implementMethod("BasePart", "CanSetNetworkOwnership", function() return true end)
roblox.implementMethod("BasePart", "SetNetworkOwner", function(_, p) owner = if p then p.Name else "servidor" end)
roblox.implementMethod("BasePart", "SetNetworkOwnershipAuto", function() owner = "auto" end)

local Ragdoll = Env.require(Env.server.Ragdoll)
local Limits = Env.require(Env.client.Limits)
for kind, channels in { Elbow = { "RE", "LE" }, Knee = { "RK", "LK" } } do
	for _, c in channels do check(`{kind}: mismos topes que client/Limits ({c})`, Ragdoll.Hinge[kind][1] == Limits.Hinge[c][1] and Ragdoll.Hinge[kind][2] == Limits.Hinge[c][2]) end
end

local function build(name, kind)
	Env.rig = if kind == "R6" then "R6" else "R15"
	local model = Env.newPlayer(name, V3.new(0, 3, 0)).Character
	local human = model:FindFirstChildOfClass("Humanoid")
	human.BreakJointsOnDeath, human.AutoRotate, human.PlatformStand = true, true, false
	for _, m in model:GetDescendants() do
		if not m:IsA("Motor6D") then continue end
		if kind ~= "AJU" then m.Enabled = true continue end
		local j, a0, a1 = Instance.new("AnimationConstraint"), Instance.new("Attachment"), Instance.new("Attachment")
		a0.CFrame, a1.CFrame, a0.Parent, a1.Parent = m.C0, m.C1, m.Part0, m.Part1
		j.Name, j.Attachment0, j.Attachment1, j.IsKinematic, j.MaxTorque, j.Parent = m.Name, a0, a1, true, 10000, m.Part1
		m:Destroy()
	end
	return model, human
end
-- Lo que mediría el motor: ángulo de la bisagra y separación del cono con una pose dada
local function angle(limit, move) -- move: giro del miembro en los ejes del cuerpo, como en client/Joints
	local a, b = limit.Attachment0.CFrame, move * limit.Attachment1.CFrame
	if limit:IsA("HingeConstraint") then
		return math.atan2(a.UpVector:Cross(b.UpVector):Dot(a.RightVector), a.UpVector:Dot(b.UpVector)) * DEG
	end
	return math.acos(math.clamp(a.RightVector:Dot(b.RightVector), -1, 1)) * DEG
end
for _, kind in { "AJU", "Motor6D", "R6" } do
	local model, human = build("R_" .. kind, kind)
	local before = #model:GetDescendants()
	check(`{kind}: se afloja`, Ragdoll.Enable(model) and Ragdoll.active(model) and model:GetAttribute("Ragdoll") == true)
	check(`{kind}: aflojar dos veces no hace nada`, not Ragdoll.Enable(model))
	local limits, rigid, loose = {}, {}, 0
	for _, item in model:GetDescendants() do
		if item.Name == "RagdollLimit" then limits[item.Parent.Name] = item end
		if item:IsA("Motor6D") then if item.Enabled then table.insert(rigid, item.Name) else loose += 1 end end
		if item:IsA("AnimationConstraint") then if item.IsKinematic then table.insert(rigid, item.Name) else loose += 1 end end
	end
	table.sort(rigid)
	check(`{kind}: {loose} flojas, rígidas {table.concat(rigid, " y ")}`, if kind == "R6" then loose == 5 and rigid[1] == "RootJoint" and #rigid == 1 else loose == 13 and table.concat(rigid, " ") == "Root Waist")
	local rest = true
	for name, l in limits do
		local part0, part1 = l.Attachment0.Parent, model:FindFirstChild(name)
		if ((part0.CFrame * l.Attachment0.CFrame.Position) - (part1.CFrame * l.Attachment1.CFrame.Position)).Magnitude > 0.01 then rest = false end
	end
	check(`{kind}: al soltarse ninguna articulación salta de sitio`, rest)
	local function fits(name, x, z)
		local l = limits[name]
		local deg = angle(l, CF.Angles(x / DEG, 0, (z or 0) / DEG))
		return if l:IsA("HingeConstraint") then deg >= l.LowerAngle - 0.1 and deg <= l.UpperAngle + 0.1 else deg <= l.UpperAngle
	end
	if kind ~= "R6" then
		check(`{kind}: codo dobla 120 hacia delante y nada hacia atrás`, fits("RightLowerArm", 120) and not fits("RightLowerArm", -10))
		check(`{kind}: rodilla dobla 120 hacia atrás y nada hacia delante`, fits("LeftLowerLeg", -120) and not fits("LeftLowerLeg", 10))
	end
	local hipR, hipL = if kind == "R6" then "Right Leg" else "RightUpperLeg", if kind == "R6" then "Left Leg" else "LeftUpperLeg"
	local armR, armL = if kind == "R6" then "Right Arm" else "RightUpperArm", if kind == "R6" then "Left Arm" else "LeftUpperArm"
	check(`{kind}: cadera en reposo dentro, 80 delante sí, 45 atrás no`, fits(hipR, 0) and fits(hipR, 80) and fits(hipL, 80) and not fits(hipR, -45) and not fits(hipL, -45))
	check(`{kind}: brazo en reposo y abierto a su lado sí, cruzado por dentro del cuerpo no`, fits(armR, 0) and fits(armR, 0, 90) and fits(armL, 0, -90) and not fits(armR, 0, -80) and not fits(armL, 0, 80))
	check(`{kind}: durante el KO manda el servidor`, owner == "servidor" and human.PlatformStand and not human.BreakJointsOnDeath)
	check(`{kind}: se recupera`, Ragdoll.Disable(model) and not Ragdoll.Disable(model))
	local clean = #model:GetDescendants() == before and human.BreakJointsOnDeath and human.AutoRotate and not human.PlatformStand and model:GetAttribute("Ragdoll") == nil
	for _, item in model:GetDescendants() do
		if item:IsA("Motor6D") and not item.Enabled or item:IsA("AnimationConstraint") and (not item.IsKinematic or item.MaxTorque ~= 10000) then clean = false end
	end
	check(`{kind}: queda igual que antes y vuelve a su jugador`, clean and owner == model.Name)
end

-- KO entero: cae, se levanta de pie sobre el suelo y mirando a donde toca.
roblox.implementMethod("PVInstance", "PivotTo", function(model, to)
	local from = model.HumanoidRootPart.CFrame
	for _, part in model:GetDescendants() do if part:IsA("BasePart") then part.CFrame = to * from:Inverse() * part.CFrame part.Position = part.CFrame.Position end end
end)
roblox.implementMethod("PVInstance", "GetPivot", function(model) return model.HumanoidRootPart.CFrame end)
Env.models = {} -- los de arriba no tienen ya nada que animar
local KO, Motion, Timeline, Telegraph = Env.require(Env.server.KO), Env.require(Env.client.MotionController), Env.require(Env.client.Timeline), Env.require(Env.client.Telegraph)
for _, kind in { "Motor6D", "R6" } do for _, front in { true, false } do
	local model = build(`KO_{kind}_{front}`, kind)
	local root, name = model.HumanoidRootPart, `{kind} {if front then "boca abajo" else "boca arriba"}`
	local stood = root.Position.Y
	KO.down(model)
	Env.run(0.5)
	check(`{name}: en KO está flojo y fuera del combate`, Ragdoll.active(model) and model:GetAttribute("InUltimate") == true)
	root.CFrame = CF.new(4, 0.6, 2) * CF.Angles(if front then -math.pi / 2 else math.pi / 2, 0, 0) -- tumbado, cabeza hacia -Z o hacia +Z
	root.Position = root.CFrame.Position
	local head = root.CFrame.UpVector
	KO.rise(model)
	check(`{name}: se levanta donde cayó, a su altura`, not Ragdoll.active(model) and (root.Position - V3.new(4, stood, 2)).Magnitude < 0.15 and model:GetAttribute("InUltimate") == nil and model:GetAttribute("Rising") == (if front then "Front" else "Back"))
	Motion.rise(model, front)
	Env.run(1 / 60)
	local torso, skull = model:FindFirstChild("UpperTorso") or model.Torso, model.Head
	local now = (skull.Position - torso.Position).Unit
	check(`{name}: empieza tumbado con la cabeza donde la tenía`, now:Dot(head) > 0.7)
	local worst, jump, last = math.huge, 0, skull.Position
	Env.run(1.6, nil, function()
		jump = math.max(jump, (skull.Position - last).Magnitude) last = skull.Position
		for _, part in model:GetChildren() do if part:IsA("BasePart") then worst = math.min(worst, part.Position.Y) end end
	end)
	check(string.format("%s: acaba de pie, sin saltos (%.2f studs por cuadro) ni meterse en el suelo (%.2f)", name, jump, worst), (skull.Position - torso.Position).Unit.Y > 0.95 and jump < 0.65 and worst > 0 and model:GetAttribute("Rising") == nil and Motion.count() == 0)
end end
local held = build("KO_Ulti", "Motor6D")
held:SetAttribute("InUltimate", true)
KO.down(held)
Env.run(0.5)
local waits = not Ragdoll.active(held)
held:SetAttribute("InUltimate", nil)
Env.run(0.2)
check("si pierde dentro de una ulti, cae cuando acaba la escena", waits and Ragdoll.active(held))

-- El golpe que gana: 1 de vida, KO y, sin rondas que lo levanten, se levanta solo con la vida llena.
Env.models = {}
local function fresh(name)
	local model, human = build(name, "Motor6D")
	model.HumanoidRootPart.CFrame = CF.new(0, 3, 0)
	human.Health, human.MaxHealth = 20, 100
	return model, human
end
local loser, life = fresh("KO_Golpe")
KO.hurt(loser, life, 50)
check("un personaje que KO no vigila muere como siempre", life.Health < 1 and not Ragdoll.active(loser))
loser, life = fresh("KO_Golpe2")
KO.watch(loser)
KO.hurt(loser, life, 5)
check("un golpe normal solo quita vida", life.Health == 15 and not Ragdoll.active(loser))
KO.hurt(loser, life, 15)
check("el golpe que gana lo deja con 1 de vida y flojo", life.Health == 1 and loser:GetAttribute("KO") == true and Ragdoll.active(loser))
Env.run(2)
KO.rise(loser)
check("al levantarlo recupera la vida", life.Health == 100 and not Ragdoll.active(loser) and loser:GetAttribute("KO") == nil)
Env.run(1.5)
KO.hurt(loser, life, 500)
Env.run(2.5)
check("el temporizador del KO anterior no lo levanta", Ragdoll.active(loser))
Env.run(3)
check("nadie lo levanta: se levanta solo a los 5 s", not Ragdoll.active(loser) and life.Health == 100)
KO.AutoRise = nil
KO.hurt(loser, life, 500)
Env.run(8)
check("con AutoRise a nil se queda hasta que tú digas", Ragdoll.active(loser))
life.Health = 0
KO.hurt(loser, life, 5)
check("a un muerto no lo resucita", life.Health == 0)

-- Con muerte de skin: flojo, se deshace a su hora y en la ronda siguiente aparece de pie.
loser, life = fresh("KO_Skin")
KO.watch(loser)
local fades = 0
KO.Fade = function(model) if model == loser then fades += 1 end end
KO.hurt(loser, life, 50)
Env.run(1)
local early = fades
Env.run(0.5)
check("la skin lo deshace tras verse el ragdoll, una sola vez", early == 0 and fades == 1 and Ragdoll.active(loser))
KO.rise(loser)
check("en la ronda siguiente ya está de pie, sin animación de levantarse", not Ragdoll.active(loser) and loser:GetAttribute("Rising") == nil and loser:GetAttribute("InUltimate") == nil and life.Health == 100)
KO.hurt(loser, life, 500)
Env.run(0.5)
KO.rise(loser)
Env.run(2)
check("si la ronda empieza antes, no se deshace", fades == 1 and not Ragdoll.active(loser))
KO.Fade = nil

-- Aviso rojo: todas las ultis avisan antes de su primer golpe y no dejan nada en el mapa.
local Ultimates = Env.require(Env.shared.Ultimates)
local folder, ids = Env.workspace:FindFirstChild("CombatVFX_Runtime"), {}
for _, fighter in Ultimates.Fighters do for _, skill in fighter.skills do ids[skill.id] = skill end end
for _, skin in Env.require(Env.shared.Skins).List or {} do for slot = 1, 2 do local u = Ultimates.forSkin(skin.id, slot) ids[u.id] = u end end
local function discs() local n = 0 for _, p in folder:GetChildren() do if p.Name == "Telegraph" then n += 1 end end return n end
local total, bad = 0, {}
for id, spec in ids do
	total += 1
	local tl, seen, open = Timeline.new(0), 0, Telegraph.windows(spec)
	Telegraph.play(tl, spec, function() return V3.new(0, 3, 0) end)
	for _ = 1, math.ceil(spec.dur * 60) + 10 do tl:step(1 / 60) seen = math.max(seen, discs()) end
	if #open == 0 or open[1].on > spec.hits[1].at or seen ~= 1 or discs() ~= 0 then table.insert(bad, `{id} ({#open} avisos, {seen} vistos, {discs()} sin quitar)`) end
end
check(`aviso en {total} ultis: {if #bad == 0 then "sale y se quita" else table.concat(bad, ", ")}`, total > 0 and #bad == 0)
local _, spec = next(ids)
local tl = Timeline.new(0)
Telegraph.play(tl, spec, function() return V3.new(0, 3, 0) end)
while discs() == 0 and tl.clock < spec.dur do tl:step(1 / 60) end
tl:cancel()
check("al cancelar la ulti el aviso se va", discs() == 0)
check("sin avisos en la consola", #Env.log.warnings == 0) for _, w in Env.log.warnings do print(w) end
print(if failed == 0 then "Todo en verde" else failed .. " fallos")
process.exit(if failed == 0 then 0 else 1)
