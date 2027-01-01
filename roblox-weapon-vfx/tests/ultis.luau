-- Ultis: reglas del servidor y limpieza del cliente. Uso: lune run tests/ultis [R6|R15] [1|2]
-- Con 1 o 2 el cliente prueba solo esa mitad: así check.sh las reparte.
local process = require("@lune/process")
local Env = require("./env")
local Vector3, CFrame, Enum = Env.roblox.Vector3, Env.roblox.CFrame, Env.roblox.Enum
local log = Env.log

local failed = 0
local function check(name, ok, detail)
	print((if ok then "  ok    " else "  FALLA ") .. name .. (if ok or not detail then "" else "  -> " .. tostring(detail)))
	if not ok then failed += 1 end
end

Env.rig = process.args[1] or "R6"
local me = Env.newPlayer("Yo", Vector3.new(0, 3, 0))
local foe = Env.newPlayer("Rival", Vector3.new(0, 3, -6))
Env.setLocal(me)
foe.Character.HumanoidRootPart.CFrame = CFrame.new(0, 3, -6, -1, 0, 0, 0, 1, 0, 0, 0, -1)
Env.camera.CFrame = CFrame.lookAt(Vector3.new(8, 8, 14), Vector3.new(0, 3, -4))
Env.camera.CameraType = Enum.CameraType.Custom
Env.camera.FieldOfView = 70
for _, def in Env.require(Env.shared.Assets).Textures do
	def.id = "1"
end

local function count(name)
	local n = 0
	for _, s in log.sent do if s[2] == name then n += 1 end end
	return n
end
local mine, his = me.Character:FindFirstChildOfClass("Humanoid"), foe.Character:FindFirstChildOfClass("Humanoid")
local function heal() mine.Health, his.Health = 100, 100 end

print("Ultis: datos")
local Ultimates = Env.require(Env.shared.Ultimates)
local ids = {}
for id in Ultimates.List do table.insert(ids, id) end
table.sort(ids)
check("cargan las 12 sin avisos", #ids == 12 and #log.warnings == 0, table.concat(log.warnings, "\n"))
for _, id in Env.require(Env.shared.Skins).List do
	check(`{id.id} tiene dos ultis`, Ultimates.forSkin(id.id, 1).id == id.id and Ultimates.forSkin(id.id, 2).id == id.id .. "II")
end

check("un slot inventado da la primera", Ultimates.forSkin("Magma", "2").id == "Magma" and Ultimates.forSkin("Magma", {}).id == "Magma" and Ultimates.forSkin(nil, 2).id == "Acero")

print("Ultis: servidor")
Env.require(Env.server["Main"])
local request = Env.game:GetService("ReplicatedStorage"):FindFirstChild("CombatVFXRemotes").UltimateRequest
local function ask(slot)
	local before = count("UltimateFX")
	request.OnServerEvent:Fire(me, slot)
	return count("UltimateFX") > before
end
me:SetAttribute("SkinId", "Acero")
check("sin carga no hay ulti", not ask())
me:SetAttribute("UltCharge", 100)
mine.FloorMaterial = Enum.Material.Air
check("en el aire no hay ulti", not ask())
mine.FloorMaterial = Enum.Material.Concrete
foe.Character:SetAttribute("InUltimate", true)
check("no roba a quien ya está en una", not ask())
foe.Character:SetAttribute("InUltimate", nil)
check("fallar no gasta la carga", me:GetAttribute("UltCharge") == 100)

for _, id in ids do
	local ult = Ultimates.List[id]
	heal()
	local slot = if id:sub(-2) == "II" then 2 else 1
	me:SetAttribute("SkinId", (id:gsub("II$", "")))
	me:SetAttribute("UltCharge", 100)
	local before = #log.damage
	local ok = ask(slot)
	local locked = me.Character:GetAttribute("InUltimate") and foe.Character:GetAttribute("InUltimate") and foe.Character.HumanoidRootPart.Anchored
	local twice = ask()
	Env.run(Ultimates.length(ult) + 0.3)
	local total = 0
	for i = before + 1, #log.damage do total += log.damage[i] end
	local wanted = 0
	for _, hit in ult.hits do wanted += hit.damage end
	check(`{id}: {wanted} de daño en {#ult.hits} golpes`, ok and locked and not twice and #log.damage - before == #ult.hits and total == wanted, `{total} en {#log.damage - before}`)
	check(`{id}: suelta a los dos`, me.Character:GetAttribute("InUltimate") == nil and foe.Character:GetAttribute("InUltimate") == nil
		and not me.Character.HumanoidRootPart.Anchored and not foe.Character.HumanoidRootPart.Anchored and me:GetAttribute("UltCharge") == 0)
end

-- Habilidades del luchador: mismas garantías, más recarga y barra.
local skills = Env.game:GetService("ReplicatedStorage"):FindFirstChild("CombatVFXRemotes").SkillRequest
local function use(index)
	local before = count("UltimateFX")
	skills.OnServerEvent:Fire(me, index)
	return count("UltimateFX") > before
end
check("sin luchador no hay habilidades", not use(1))
me:SetAttribute("Fighter", "FightKard")
check("FightKard trae siete", #Ultimates.Fighters.FightKard.skills == 7 and not use(8))
me:SetAttribute("Fighter", "Ibis")
check("un número inventado no hace nada", not use(9) and not use("1") and not use(nil) and not use(1.5) and not use({}))
check("la quinta pide la barra llena", not use(5))
local moves = {}
for _, fighter in { "Ibis", "FightKard", "Definitivas" } do
	for index, skill in Ultimates.Fighters[fighter].skills do table.insert(moves, { fighter, index, skill }) end
end
for _, move in moves do
	local index, skill = move[2], move[3]
	heal()
	me:SetAttribute("Fighter", move[1])
	me:SetAttribute("UltCharge", 100)
	local before, wanted, total = #log.damage, 0, 0
	local ok, twice = use(index), use(index)
	Env.run(Ultimates.length(skill) + 0.3)
	for i = before + 1, #log.damage do total += log.damage[i] end
	for _, hit in skill.hits do wanted += hit.damage end
	local spent = me:GetAttribute("UltCharge") == (if skill.charged then 0 else 100)
	check(`{skill.id}: {wanted} de daño en {#skill.hits} golpes`, ok and not twice and spent and total == wanted, total)
	check(`{skill.id}: suelta a los dos`, me.Character:GetAttribute("InUltimate") == nil and not foe.Character.HumanoidRootPart.Anchored)
	if skill.cooldown then
		local early = use(index)
		Env.run(skill.cooldown)
		heal()
		check(`{skill.id}: respeta {skill.cooldown} s de recarga`, not early and use(index))
		Env.run(Ultimates.length(skill) + 0.3)
	end
end
me:SetAttribute("Fighter", nil)

local gold = Ultimates.List.Cristal
his.Health = 3
me:SetAttribute("SkinId", "Cristal")
me:SetAttribute("UltCharge", 100)
ask()
Env.run(Ultimates.when(gold, gold.hits[#gold.hits].at) - 0.1)
check("nadie muere antes del último golpe", his.Health == 1, his.Health)
Env.run(0.3)
check("el último sí remata", his.Health <= 0)
Env.run(4)
heal()
me:SetAttribute("UltCharge", 100)
ask()
Env.run(1)
mine.Health = 0
Env.run(0.1)
check("si cae el atacante, se corta y suelta a la víctima", count("UltimateStop") == 2 and not foe.Character.HumanoidRootPart.Anchored)
heal()

print("Ultis: cliente")
for id in Ultimates.Skills do table.insert(ids, id) end
table.sort(ids)
local half = tonumber(process.args[2])
if half then
	local mine = {}
	for i, id in ids do if i % 2 == half - 1 then table.insert(mine, id) end end
	ids = mine
end
Env.require(Env.client)
local Ultimate = Env.require(Env.client.UltimateController)
local Timeline = Env.require(Env.client.Timeline)
local Pool = Env.require(Env.client.Pool)
local folder = Env.workspace:FindFirstChild("CombatVFX_Runtime")
local Lighting = Env.game:GetService("Lighting")
local stage = me.Character.HumanoidRootPart.CFrame
local rest = {}
for _, c in { me.Character, foe.Character } do
	for _, m in c:GetDescendants() do if m.ClassName == "Motor6D" then table.insert(rest, m) end end
end

local function left()
	local out = {}
	for _, part in folder:GetChildren() do
		if part:IsA("BasePart") and part.CFrame.Position.Y < 5000 and part.Transparency < 1 then table.insert(out, part.Name) end
	end
	if Timeline.count() > 0 then table.insert(out, `{Timeline.count()} timelines`) end
	for _, m in rest do
		if (m.Transform.Position).Magnitude > 1e-3 or m.Transform.LookVector.Z > -0.999 then table.insert(out, "pose " .. m.Name) end
	end
	if Env.camera.CameraType ~= Enum.CameraType.Custom or math.abs(Env.camera.FieldOfView - 70) > 0.01 then table.insert(out, "cámara") end
	if math.abs(Lighting.Brightness - 3) > 1e-3 then table.insert(out, "luz " .. Lighting.Brightness) end
	local stats = Pool.stats()
	if stats.total ~= stats.free then table.insert(out, `pool {stats.free}/{stats.total}`) end
	return table.concat(out, ", ")
end
Lighting.Brightness = 3
local hero, rival = me.Character, foe.Character -- Lune da una referencia nueva en cada lectura
local function play(id) Ultimate.play({ attacker = hero, victim = rival, skinId = id, stage = stage }) end

if Env.rig == "R15" then -- codos y rodillas tienen que doblar de verdad en todas las ultis
	for _, id in ids do
		local bend = {}
		play(id)
		Env.run(Ultimates.length(Ultimates.get(id)), nil, function()
			for _, joint in { "RightElbow", "LeftElbow", "RightKnee", "LeftKnee" } do
				local m = hero:FindFirstChild(joint, true)
				local _, _, _, _, _, _, _, up, _, _, front = m.Transform:GetComponents()
				bend[joint] = math.max(bend[joint] or 0, math.deg(math.abs(math.atan2(front, up))))
			end
		end)
		Env.run(3)
		local least = math.huge
		for _, angle in bend do least = math.min(least, angle) end
		check(`{id}: codos y rodillas doblan al menos {math.round(least)}°`, least > 40)
	end
	Env.rays = 0
end

Env.rays = 0 -- los del servidor no cuentan aquí
local limits = { { 130, 70 }, { 230, 90 }, { 320, 110 } }
for tier, limit in limits do
	me:SetAttribute("VFXQuality", tier)
	local parts, rays, name, heavy = 0, 0, "", ""
	for _, id in ids do
		local warned = #log.warnings
		Ultimate.prepare((id:gsub("II$", "")), if id:sub(1, 3) == "FK_" then "FightKard" elseif id:sub(1, 3) == "UL_" then "Definitivas" else "Ibis")
		play(id)
		Env.run(Ultimates.length(Ultimates.get(id)) + 0.5, nil, function()
			if Env.rays > rays then rays, heavy = Env.rays, id end
			Env.rays = 0
			local n = 0
			for _, part in folder:GetChildren() do
				if part:IsA("BasePart") and part.CFrame.Position.Y < 5000 then n += 1 end
			end
			if n > parts then parts, name = n, id end
		end)
		Env.run(5)
		local rubbish = left()
		check(`calidad {tier}: {id} no deja nada`, rubbish == "" and #log.warnings == warned, rubbish .. (log.warnings[warned + 1] or ""))
	end
	check(`calidad {tier}: máximo {parts} piezas ({name}), {rays} raycasts en un cuadro ({heavy})`, parts <= limit[1] and rays <= limit[2])
end
play("Sombra")
Env.run(4.5)
Ultimate.cancel(hero)
Env.run(5)
check("cancelar a mitad lo devuelve todo", left() == "", left())

me:SetAttribute("ReduceFlashes", true)
play("Acero")
Env.run(1)
check("con ReduceFlashes la cámara sigue siendo del jugador", Env.camera.CameraType == Enum.CameraType.Custom)
Env.run(10)
me:SetAttribute("ReduceFlashes", nil)

print(if failed == 0 then "\nTodo correcto" else `\n{failed} fallos`)
process.exit(if failed == 0 then 0 else 1)
