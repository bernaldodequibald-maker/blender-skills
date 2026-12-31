local process = require("@lune/process")
local Env = require("./env")
local Vector3 = Env.roblox.Vector3
local log = Env.log

local failed = 0
local function check(name, ok, detail)
	print((if ok then "  ok    " else "  FALLA ") .. name .. (if ok or not detail then "" else "  -> " .. tostring(detail)))
	if not ok then failed += 1 end
end

local me = Env.newPlayer("Yo", Vector3.new(0, 3, 0))
Env.setLocal(me)
local foe = Env.newPlayer("Rival", Vector3.new(0, 3, -5))
Env.camera.CFrame = Env.roblox.CFrame.lookAt(Vector3.new(8, 8, 14), Vector3.new(0, 3, -4))

print("Skins")
local Skins = Env.require(Env.shared.Skins)
local Weapons = Env.require(Env.shared.Weapons)
local ids = {}
for id in Skins.List do table.insert(ids, id) end
table.sort(ids)
check("cargan las 6 sin avisos", #ids == 6 and #log.warnings == 0, table.concat(log.warnings, "\n"))
check("una skin rota se rechaza", #Skins.validate({ id = "X", phases = {} }) > 0)

print("Servidor")
local Gate = Env.require(Env.server.ComboGate)
local steps, reset = Weapons.List.Espada.steps, Weapons.List.Espada.comboReset
local g = Gate.new()
check("seq inválidos", not Gate.validSeq(0 / 0) and not Gate.validSeq("1") and not Gate.validSeq(1.5) and not Gate.validSeq(-1) and not Gate.validSeq(math.huge))
check("acepta el primero", Gate.try(g, 1, 1, 10, steps, reset) == 1)
check("rechaza spam", Gate.try(g, 2, 2, 10.05, steps, reset) == nil)
check("rechaza seq repetido", Gate.try(g, 1, 1, 20, steps, reset) == nil)
check("encadena", Gate.try(g, 3, 2, 10.45, steps, reset) == 2)
check("reinicia tras pausa", Gate.try(g, 4, 1, 20, steps, reset) == 1)
check("no acepta saltarse golpes", Gate.try(g, 5, 4, 20.5, steps, reset) == nil and Gate.try(g, 6, "2", 20.5, steps, reset) == nil and Gate.try(g, 7, 0 / 0, 20.5, steps, reset) == nil)
local spam, accepted, t = Gate.new(), 0, 50
for i = 1, 6000 do
	t += 0.001
	if Gate.try(spam, i, spam.step % 4 + 1, t, steps, reset) then accepted += 1 end
end
local cycle = 0
for _, s in steps do cycle += s.windup + s.active + s.recover end
check("adelantarse no regala DPS", accepted <= 6 / cycle * 4 + 2, accepted)

Env.require(Env.server["Main"])
local remotes = Env.game:GetService("ReplicatedStorage"):FindFirstChild("CombatVFXRemotes")
local request = remotes.SwingRequest
request.OnServerEvent:Fire(me, 1, 1)
Env.run(0.5)
local function count(name)
	local n = 0
	for _, m in log.sent do if m[2] == name then n += 1 end end
	return n
end
check("un golpe daña una sola vez", #log.damage == 1 and log.damage[1] == 5, #log.damage)
check("avisa a atacante y víctima", count("HitFXReliable") == 2 and count("SwingFX") == 1)
request.OnServerEvent:Fire(me, "hack", 2)
request.OnServerEvent:Fire(me, 0 / 0, 2)
Env.run(0.3)
check("basura del cliente no daña", #log.damage == 1)

print("Cliente")
me:SetAttribute("WeaponId", "Espada")
Env.require(Env.client)
local Controller = Env.require(Env.client.VFXController)
local Timeline = Env.require(Env.client.Timeline)
local Pool = Env.require(Env.client.Pool)
local folder = Env.workspace:FindFirstChild("CombatVFX_Runtime")
Env.now += 5
local before = #log.sent
Env.actions.CombatVFX_Attack(nil, Env.roblox.Enum.UserInputState.Begin)
Env.actions.CombatVFX_Attack(nil, Env.roblox.Enum.UserInputState.End)
Env.run(1 / 60)
check("atacar envía solo la secuencia y el golpe", #log.sent == before + 1 and #log.sent[#log.sent] == 4)
Env.run(3)

local seq = 1000
local function combo(weaponId, skinId, attacker, victim)
	for i, step in Weapons.List[weaponId].steps do
		seq += 1
		Controller.swing({ character = attacker, weaponId = weaponId, skinId = skinId, step = i, seq = seq })
		Env.run(step.windup + 0.03)
		Controller.hit({ character = attacker, weaponId = weaponId, skinId = skinId, step = i, seq = seq,
			victims = { victim }, positions = { Vector3.new(0, 3.3, -4.1) } })
		Env.run(step.active + step.recover)
	end
end

for _, skinId in ids do
	for weaponId in Weapons.List do
		Controller.prepare(weaponId, skinId)
		local warned, emitted = #log.warnings, #log.emits
		combo(weaponId, skinId, me.Character, foe.Character)
		Env.run(8)
		local visible = 0
		for _, part in folder:GetChildren() do
			if part:IsA("BasePart") and part.CFrame.Position.Y < 5000 then visible += 1 end
			if (part:IsA("Beam") or part:IsA("Trail")) and part.Enabled then visible += 1 end
		end
		check(`{skinId} + {weaponId}`, #log.warnings == warned and #log.emits > emitted and visible == 0 and Timeline.count() == 0,
			`{visible} piezas sin recoger, {Timeline.count()} timelines; ` .. (log.warnings[warned + 1] or ""))
	end
end

print("Rendimiento")
local stats = Pool.stats()
check("todo vuelve al pool", stats.total == stats.free, `{stats.free}/{stats.total}`)
for _ = 1, 3 do combo("Hacha", "Magma", me.Character, foe.Character) end
Env.run(8)
local warm = Pool.stats().total
for _ = 1, 6 do combo("Hacha", "Magma", me.Character, foe.Character) end
Env.run(8)
check("repetir un combo no crea instancias sin límite", Pool.stats().total <= warm * 1.15, `{warm} -> {Pool.stats().total}`)
print(`        instancias en pool con 6 skins x 4 armas: {stats.total}`)

print("Presupuesto del remate más caro por calidad")
local limits = { { 75, 80 }, { 130, 130 }, { 190, 180 } }
for tier, limit in limits do
	me:SetAttribute("VFXQuality", tier)
	local worstParts, worstRays, name = 0, 0, ""
	for _, skinId in ids do
		seq += 1
		Env.rays = 0
		local info = { character = me.Character, weaponId = "Hacha", skinId = skinId, step = 4, seq = seq, victims = { foe.Character }, positions = { Vector3.new(0, 3.3, -4.1) } }
		Controller.swing(info)
		Env.run(0.33)
		Controller.hit(info)
		Env.run(2.4, nil, function() -- cubre también el clímax
			local n = 0
			for _, part in folder:GetChildren() do
				if part:IsA("BasePart") and part.CFrame.Position.Y < 5000 then n += 1 end
			end
			if n > worstParts then worstParts, name = n, skinId end
		end)
		worstRays = math.max(worstRays, Env.rays)
		Env.run(6)
	end
	check(`calidad {tier}: {worstParts} piezas ({name}), {worstRays} raycasts`, worstParts <= limit[1] and worstRays <= limit[2])
end
me:SetAttribute("VFXQuality", 3)

print("Hitstop")
local cold = Timeline.new(0)
local spark = Env.roblox.Instance.new("ParticleEmitter")
cold:trackEmitter(spark, 1)
cold:freeze(0)
check("un hitstop de 0 s no apaga los emisores", spark.TimeScale == 1)
local tl = Timeline.new(0)
local alphaSeen = 0
tl:clip(1, function(a) alphaSeen = a return nil end)
Env.run(0.2)
tl:freeze(0.3)
local frozenAt = alphaSeen
Env.run(0.25)
check("congela el VFX", alphaSeen == frozenAt)
Env.run(0.2)
check("y lo reanuda", alphaSeen > frozenAt and alphaSeen < 0.5, alphaSeen)

print("Movimiento")
do
	local Motion = Env.require(Env.client.MotionController)
	local Poser = Env.require(Env.client.Poser)
	local Moves = Env.require(Env.client.Moves)
	local Assets = Env.require(Env.shared.Assets)
	local Weapons = Env.require(Env.shared.Weapons)
	local mover = Env.newPlayer("Baila", Env.roblox.Vector3.new(0, 3, 0)).Character
	local target = Env.newPlayer("Saco", Env.roblox.Vector3.new(0, 3, -5)).Character
	local root = mover.HumanoidRootPart
	local waist = root:FindFirstChild("RootJoint")
	local function moved(joint) return joint.Transform.Position.Magnitude > 0.01 or (joint.Transform.LookVector - Env.roblox.Vector3.new(0, 0, -1)).Magnitude > 0.01 end
	Env.run(3)
	local still = Motion.count() == 0
	for id, weapon in Weapons.List do
		for index, step in weapon.steps do
			local clip = Moves.swing(id, index)
			local sane = true
			for i = 0, 60 do
				for _, value in clip.at(clip.dur * i / 60) do sane = sane and value.Magnitude < 200 end -- NaN también falla
			end
			check(`{id} {index}: cubre el golpe entero sin valores raros`, sane and clip.dur >= step.windup + step.active + step.recover)
		end
	end
	Motion.enabled = false
	Motion.swing(mover, "Espada", 1, 0)
	Motion.react(target, mover, "Hacha", 4, 1)
	check("apagado no toca el cuerpo", Motion.count() == 0)
	Motion.enabled = true
	Motion.swing(mover, "Espada", 1, 0)
	Env.run(0.12)
	check("el cuerpo se mueve con el golpe", still and moved(waist))
	Motion.freeze(mover, 0.2)
	local arm = mover:FindFirstChild("Right Shoulder", true)
	Env.run(1 / 60)
	local held = arm.Transform
	Env.run(0.1)
	check("el hitstop congela la pose", (arm.Transform.LookVector - held.LookVector).Magnitude < 1e-3)
	Motion.react(target, mover, "Hacha", 4, 1)
	Env.run(0.2)
	check("la víctima reacciona", moved(target.HumanoidRootPart:FindFirstChild("RootJoint")))
	Env.run(4)
	check("al acabar suelta las articulaciones", Motion.count() == 0 and not moved(waist) and not moved(target.HumanoidRootPart:FindFirstChild("RootJoint")))
	Motion.swing(mover, "Espada", 1, 0)
	Env.run(0.1)
	Motion.stop(mover, true)
	check("una ulti lo corta al instante", Motion.count() == 0 and not moved(waist))
	local list = Assets.Animations.Espada
	local old = list[1]
	list[1] = "123"
	Motion.swing(mover, "Espada", 1, 0)
	check("con tu animación subida se aparta", Motion.count() == 0)
	list[1] = old

	-- La pose viva no se dispara ni a pocos cuadros por segundo.
	local keys = Poser.resolve({
		{ t = 0, pose = { RE = Env.roblox.Vector3.zero, LE = Env.roblox.Vector3.zero, RL = Env.roblox.Vector3.zero, LL = Env.roblox.Vector3.zero, RK = Env.roblox.Vector3.zero, LK = Env.roblox.Vector3.zero, WS = Env.roblox.Vector3.zero, LA = Env.roblox.Vector3.zero, HD = Env.roblox.Vector3.zero, PS = Env.roblox.Vector3.zero, RA = Env.roblox.Vector3.new(30, 0, 14), RT = Env.roblox.Vector3.new(0, 0, 0) } }, { t = 0.12, pose = { RA = Env.roblox.Vector3.new(200, 0, 20), RT = Env.roblox.Vector3.new(20, -40, 0) }, ease = "Out" },
		{ t = 0.2, pose = { RA = Env.roblox.Vector3.new(20, 0, -40), RT = Env.roblox.Vector3.new(-30, 50, 0) }, ease = "In" }, { t = 0.9, pose = { RA = Env.roblox.Vector3.new(30, 0, 14), RT = Env.roblox.Vector3.new(0, 0, 0) } },
	})
	for _, fps in { 15, 30, 240 } do
		local motion, worst = Poser.motion(), 0
		for i = 0, math.floor(1.2 * fps) do
			local pose = Poser.live(motion, keys, i / fps)
			for channel, value in pose do
				if channel ~= "YW" then worst = math.max(worst, value.Magnitude) end
			end
		end
		check(`estable a {fps} fps`, worst == worst and worst < 420, worst)
	end
end

print(if failed == 0 then "\nTodo en verde" else `\n{failed} fallos`)
process.exit(if failed == 0 then 0 else 1)
