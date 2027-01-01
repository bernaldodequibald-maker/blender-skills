-- Combo de principio a fin, con cliente y servidor unidos por una red con retraso.
-- Uso: lune run tests/combo
local process = require("@lune/process")
local Env = require("./env")
local Vector3, CFrame, Enum = Env.roblox.Vector3, Env.roblox.CFrame, Env.roblox.Enum
local log = Env.log
local BEGIN, END = Enum.UserInputState.Begin, Enum.UserInputState.End
local FRAME = 1 / 60
math.randomseed(7)

local failed = 0
local function check(name, ok, detail)
	print((if ok then "  ok    " else "  FALLA ") .. name .. (if ok or detail == nil then "" else "  -> " .. tostring(detail)))
	if not ok then failed += 1 end
end

local me = Env.newPlayer("Yo", Vector3.new(0, 3, 0))
local foe = Env.newPlayer("Rival", Vector3.new(0, 3, -5))
Env.setLocal(me)
Env.camera.CFrame = CFrame.lookAt(Vector3.new(8, 8, 14), Vector3.new(0, 3, -4))
foe.Character.HumanoidRootPart.CFrame = CFrame.new(0, 3, -5, -1, 0, 0, 0, 1, 0, 0, 0, -1) -- mirando al atacante
local mine, his = me.Character, foe.Character
local human = his:FindFirstChildOfClass("Humanoid")
Env.require(Env.server["Main"])
Env.require(Env.client)
local Weapons = Env.require(Env.shared.Weapons)
local Controller = Env.require(Env.client.VFXController)
local Motion = Env.require(Env.client.MotionController)
local Gate = Env.require(Env.server.ComboGate)
local remotes = Env.game:GetService("ReplicatedStorage").CombatVFXRemotes

local function ping(seconds, jitter)
	Env.ping = seconds
	Env.wire = function() return seconds / 2 + math.random() * (jitter or 0) end
end
local function press(name, state) Env.actions[name](nil, state) end
local function tap() press("CombatVFX_Attack", BEGIN) press("CombatVFX_Attack", END) end
local function count(name, from)
	local n = 0
	for i = (from or 0) + 1, #log.sent do if log.sent[i][2] == name then n += 1 end end
	return n
end
local function rest() -- todo en reposo, combo reiniciado
	Env.run(4)
	human.Health, mine:FindFirstChildOfClass("Humanoid").Health = 1000, 1000
end

print("Tiempos")
for id, weapon in Weapons.List do
	local tight = nil
	for i = 1, 3 do
		local a, b = weapon.steps[i], weapon.steps[i + 1]
		-- Peor caso: el primero entra en su primer cuadro activo y el segundo en el último.
		local need = a.active + a.recover + b.windup + b.active
		if a.stun < need + 0.05 then tight = i end
	end
	check(`{id}: el aturdimiento cubre hasta el golpe siguiente`, tight == nil, tight)
	for i, s in weapon.steps do
		if s.cancel < s.windup + s.active or s.cancel >= s.windup + s.active + s.recover then check(`{id} {i}: cancelación fuera de la recuperación`, false) end
	end
end

do
	local base, odd = Weapons.List.Espada, nil
	for id, weapon in Weapons.List do
		for i, s in weapon.steps do
			for _, key in { "windup", "active", "recover", "cancel", "stun", "hitstop" } do
				if s[key] ~= base.steps[i][key] then odd = `{id} {i} {key}` end
			end
		end
		if weapon.comboReset ~= base.comboReset then odd = id end
	end
	check("todas las armas llevan el mismo ritmo", odd == nil, odd)
end

for _, net in { { 0.04, 0 }, { 0.12, 0.02 }, { 0.2, 0.03 } } do
	print(`Ping {net[1] * 1000} ms`)
	ping(net[1], net[2])
	rest()
	local from, damaged = #log.sent, #log.damage
	-- Impactos dibujados por el cliente: cuándo y de qué golpe.
	local drawn, swings, free, wasHit = {}, {}, 0, false
	local hit, swing = Controller.hit, Controller.swing
	Controller.swing = function(info) swings[info.seq] = Env.now return swing(info) end
	Controller.hit = function(info) table.insert(drawn, { at = Env.now - (swings[info.seq] or 0), step = info.step }) return hit(info) end
	press("CombatVFX_Attack", BEGIN)
	Env.run(2.05, FRAME, function()
		if #log.damage > damaged then wasHit = true end
		if wasHit and not his:GetAttribute("Stunned") then free += 1 end
	end)
	press("CombatVFX_Attack", END)
	Env.run(0.4)
	Controller.hit, Controller.swing = hit, swing
	check("los 4 golpes entran", #log.damage - damaged == 4, #log.damage - damaged)
	check("ningún golpe rechazado", count("SwingRejected", from) == 0, count("SwingRejected", from))
	check("la víctima no queda libre entre golpes", free == 0, `{free} cuadros`)
	local late = 0
	local seen = {}
	for _, d in drawn do
		if not seen[d.step] then
			seen[d.step] = true
			late = math.max(late, d.at - Weapons.List.Espada.steps[d.step].windup)
		end
	end
	check("el impacto se ve en los 2 primeros cuadros del tajo", late <= 2.5 * FRAME, `{math.round(late * 1000)} ms tarde`)
	check("el remate la derriba", his:GetAttribute("Downed") ~= nil and his:GetAttribute("Stunned") == true)
end

print("Las demás armas, con 80 ms de ping")
for _, id in { "Hacha", "Daga", "Lanza", "Guantes", "Guadaña", "Bate" } do
	rest()
	ping(0.08, 0.01)
	me:SetAttribute("WeaponId", id)
	local from, damaged = #log.sent, #log.damage
	press("CombatVFX_Attack", BEGIN)
	Env.run(2.05)
	press("CombatVFX_Attack", END)
	check(`{id}: los 4 golpes entran sin rechazos`, #log.damage - damaged == 4 and count("SwingRejected", from) == 0, #log.damage - damaged)
end
do -- la cadena: a 10 studs lo engancha y lo trae; pegado, no lo mueve
	local function tug(z)
		rest()
		ping(0.08, 0.01)
		me:SetAttribute("WeaponId", "Guadaña")
		local home = his.HumanoidRootPart.CFrame
		local best
		local function put(z) his.HumanoidRootPart.CFrame = Env.roblox.CFrame.new(0, 3, z) his.HumanoidRootPart.Position = Vector3.new(0, 3, z) end
		put(-5)
		press("CombatVFX_Attack", BEGIN)
		Env.run(1.35, FRAME, function()
			local a = his.HumanoidRootPart:FindFirstChild("CombatDrag")
			if a then best = a:FindFirstChildOfClass("LinearVelocity").VectorVelocity end
			if not best then put(z) end
		end)
		press("CombatVFX_Attack", END)
		his.HumanoidRootPart.CFrame = home
		his.HumanoidRootPart.Position = home.Position
		return best
	end
	local far, near = tug(-10), tug(-4)
	check("la cadena arrastra al rival hacia el que tira", far ~= nil and far.Z > 20 and math.abs(far.Y) < 0.01, far)
	check("y si ya está pegado no lo mueve", near == nil, near)
end
me:SetAttribute("WeaponId", "Espada")

print("Remate y recuperación")
rest()
ping(0.08)
press("CombatVFX_Attack", BEGIN)
local pushed = false
Env.run(2.1, FRAME, function()
	local a = his.HumanoidRootPart:FindFirstChild("CombatLaunch")
	if a then
		local v = a:FindFirstChildOfClass("LinearVelocity").VectorVelocity
		pushed = pushed or (v.Z < -40 and v.Y > 10)
	end
end)
press("CombatVFX_Attack", END)
check("el 4.º golpe la lanza hacia atrás y arriba", pushed)
check("aturdida no camina", human.WalkSpeed == 0)
Env.run(2.5)
check("se recupera y camina como antes", human.WalkSpeed == 16 and human.JumpPower == 50 and not his:GetAttribute("Stunned") and not his:GetAttribute("Downed"))
check("el empuje no se queda puesto", his.HumanoidRootPart:FindFirstChild("CombatLaunch") == nil)

print("Segundo estallido")
for _, gone in { false, true } do
	rest()
	Env.wire = nil
	local info = { character = Env.data(mine).canon, weaponId = "Espada", skinId = "Acero", step = 4, seq = 900000 + (if gone then 1 else 0), victims = { Env.data(his).canon }, positions = { Vector3.new(0, 3.3, -4.1) } }
	Controller.swing(info)
	Env.run(0.2)
	Controller.hit(info)
	Env.run(0.5)
	local root = his.HumanoidRootPart
	local home = root.CFrame
	root.CFrame = home + Vector3.new(0, 0, -20) -- ha salido volando
	Env.solve(his)
	if gone then his.Parent = nil end
	local before = #log.emits
	Env.run(0.7)
	local nearest, away = 0, 0
	for i = before + 1, #log.emits do
		local z = log.emits[i].cframe.Position.Z
		if z < -18 then nearest += 1 elseif z > -10 then away += 1 end
	end
	if gone then
		check("si ya no está, estalla donde recibió el golpe", nearest == 0 and away > 0, `{nearest}/{away}`)
		his.Parent = Env.workspace
	else
		check("sigue a la víctima", nearest > 0, `{nearest}/{away}`)
	end
	root.CFrame = home
end
ping(0.08)

print("Contra una pared")
rest()
local damagedWall = #log.damage
press("CombatVFX_Attack", BEGIN)
local loose = 0 -- cuadros en pie y sin aturdir antes de volver a recibir
Env.run(5, FRAME, function()
	if #log.damage - damagedWall == 4 and not his:GetAttribute("Stunned") then loose += 1 end
end)
press("CombatVFX_Attack", END)
check("no hay combo infinito: tras el remate queda libre un momento", loose >= 12, loose)

print("Entrada")
rest()
local from, damaged = #log.sent, #log.damage
tap()
Env.run(0.3) -- el golpe dura 0,45 + hitstop: esta pulsación llega adelantada
tap()
Env.run(0.8)
check("una pulsación adelantada sale sola", #log.damage - damaged == 2, #log.damage - damaged)
rest()
damaged = #log.damage
tap()
Env.run(0.1)
tap() -- demasiado pronto: fuera del buffer
Env.run(0.8)
check("pero no se guarda para siempre", #log.damage - damaged == 1, #log.damage - damaged)
rest()
local starts = {}
local swing = Controller.swing
Controller.swing = function(info) table.insert(starts, Env.now) return swing(info) end
press("CombatVFX_Attack", BEGIN)
Env.run(0.7)
press("CombatVFX_Attack", END)
Controller.swing = swing
local s1 = Weapons.List.Espada.steps[1]
local gap = starts[2] - starts[1]
check("el hitstop alarga el golpe", math.abs(gap - (s1.windup + s1.active + s1.recover + s1.hitstop)) <= 1.5 * FRAME, gap)

print("Dash")
rest()
local function dashAt(t)
	rest()
	local before = #log.sent
	tap()
	Env.run(t)
	press("CombatVFX_Dash", BEGIN)
	local moving = mine.HumanoidRootPart:FindFirstChild("CombatDash") ~= nil
	return moving, before
end
check("no corta el arranque ni el tajo", not dashAt(0.15))
local moving = dashAt(0.4) -- la cancelación abre en 0,28 s y el hitstop la retrasa 0,08
check("corta la recuperación", moving)
Env.run(0.4)
check("y se detiene solo", mine.HumanoidRootPart:FindFirstChild("CombatDash") == nil)
press("CombatVFX_Dash", BEGIN)
check("tiene recarga", mine.HumanoidRootPart:FindFirstChild("CombatDash") == nil)
-- Sin saltos: ninguna articulación gira más en un cuadro que en el propio golpe.
local function turned(a, b)
	local look, up = a:VectorToObjectSpace(b.LookVector), a:VectorToObjectSpace(b.UpVector)
	local right = a:VectorToObjectSpace(b.RightVector)
	return math.deg(math.acos(math.clamp((right.X + up.Y - look.Z - 1) / 2, -1, 1)))
end
local function jump(action)
	rest()
	local shoulder = mine:FindFirstChild("Right Shoulder", true)
	local last, worst = shoulder.Transform, 0
	tap()
	Env.run(0.36)
	last = shoulder.Transform
	action()
	Env.run(0.2, FRAME, function()
		worst = math.max(worst, turned(last, shoulder.Transform))
		last = shoulder.Transform
	end)
	return worst
end
local own = 0 -- lo más que gira en un cuadro durante un golpe normal
do
	rest()
	local shoulder = mine:FindFirstChild("Right Shoulder", true)
	local last = shoulder.Transform
	tap()
	Env.run(0.36, FRAME, function() own = math.max(own, turned(last, shoulder.Transform)) last = shoulder.Transform end)
end
print(`        máximo por cuadro en el golpe: {math.round(own)}°`)
local dashJump = jump(function() press("CombatVFX_Dash", BEGIN) end)
check("golpe a dash sin salto de pose", dashJump <= own, dashJump)
local blockJump = jump(function() press("CombatVFX_Block", BEGIN) end)
check("golpe a bloqueo sin salto de pose", blockJump <= own, blockJump)
press("CombatVFX_Block", END)

print("Bloqueo")
rest()
press("CombatVFX_Block", BEGIN)
Env.run(0.3)
check("bloqueas y caminas más lento", mine:GetAttribute("Blocking") == true and mine:FindFirstChildOfClass("Humanoid").WalkSpeed < 8)
damaged = #log.damage
tap()
Env.run(0.4)
check("bloqueando no se ataca", #log.damage == damaged)
press("CombatVFX_Block", END)
Env.run(0.3)
check("al soltar todo vuelve", not mine:GetAttribute("Blocking") and mine:FindFirstChildOfClass("Humanoid").WalkSpeed == 16)
Env.run(1)
check("y suelta las articulaciones", Motion.count() == 0, Motion.count())
rest()
remotes.BlockRequest.OnServerEvent:Fire(foe, true)
from, damaged = #log.sent, #log.damage
press("CombatVFX_Attack", BEGIN)
Env.run(1.3)
check("la guardia para los golpes 1 a 3", #log.damage == damaged and count("BlockFX", from) >= 3 and not his:GetAttribute("Stunned"), #log.damage - damaged)
Env.run(0.6)
press("CombatVFX_Attack", END)
check("y el remate la rompe", #log.damage == damaged + 1 and not his:GetAttribute("Blocking") and his:GetAttribute("Stunned") == true)
rest()
his.HumanoidRootPart.CFrame = CFrame.new(0, 3, -5)
remotes.BlockRequest.OnServerEvent:Fire(foe, true)
damaged = #log.damage
tap()
Env.run(0.5)
check("por la espalda no protege", #log.damage == damaged + 1)
his.HumanoidRootPart.CFrame = CFrame.new(0, 3, -5, -1, 0, 0, 0, 1, 0, 0, 0, -1)

print("Abuso")
rest()
damaged = #log.damage
Env.wire = nil
for i = 1, 200 do
	remotes.SwingRequest.OnServerEvent:Fire(me, 100000 + i, 4)
	remotes.DashRequest.OnServerEvent:Fire(me, if i % 2 == 0 then Vector3.new(0 / 0, 0, 0) else "x")
	remotes.BlockRequest.OnServerEvent:Fire(me, {})
end
Env.run(0.5)
check("no se puede pedir el remate directamente", #log.damage == damaged)
mine:SetAttribute("Stunned", true)
remotes.SwingRequest.OnServerEvent:Fire(me, 200000, 1)
remotes.BlockRequest.OnServerEvent:Fire(me, true)
Env.run(0.3)
check("aturdido no pega ni bloquea", #log.damage == damaged and not mine:GetAttribute("Blocking"))
mine:SetAttribute("Stunned", nil)

print("Red")
local steps, reset = Weapons.List.Espada.steps, Weapons.List.Espada.comboReset
local function rejected(jitter, pause)
	local g, step, ready, t, last, bad, total = Gate.new(), 0, 0, 100, 0, 0, 20000
	for i = 1, total do
		t = math.max(t, ready) + (if pause then 1.05 + math.random() * 0.1 else math.random() / 60)
		step = if t - ready > reset then 1 else step % 4 + 1
		ready = t + steps[step].windup + steps[step].active + steps[step].recover
		local noise = math.abs(math.sqrt(-2 * math.log(1 - math.random())) * math.cos(2 * math.pi * math.random()))
		last = math.max(last, t + 0.04 + noise * jitter)
		if not Gate.try(g, i, step, last, steps, reset) then bad += 1 step = g.step end
	end
	return bad / total * 100
end
for _, case in { { 0.03, 0.05 }, { 0.05, 1 } } do
	local bad = rejected(case[1])
	check(`jitter {case[1] * 1000} ms: {string.format("%.2f", bad)} % rechazados`, bad <= case[2])
end
local edge = rejected(0.03, true)
check(`al borde del reinicio: {string.format("%.2f", edge)} % rechazados`, edge <= 0.1)
check("sin avisos", #log.warnings == 0, log.warnings[1])

print(if failed == 0 then "\nTodo en verde" else `\n{failed} fallos`)
process.exit(if failed == 0 then 0 else 1)
