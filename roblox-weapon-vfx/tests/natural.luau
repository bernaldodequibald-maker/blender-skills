-- lune run tests/natural [R6|R15] : mide si el combo se mueve como una persona. Con un combo de
-- verdad (cliente y servidor), en todas las armas (o las que se le pidan): nada salta y los pies no patinan.
local process = require("@lune/process")
local Env = require("./env")
local V3 = Env.roblox.Vector3
local FRAME = 1 / 60
Env.rig = process.args[1] or "R15"
local R6 = Env.rig == "R6"
local NAMES = if R6 then { UpperTorso = "Torso", RightFoot = "Right Leg", LeftFoot = "Left Leg", RightHand = "Right Arm", LeftHand = "Left Arm" } else {}
local me = Env.newPlayer("Yo", V3.new(0, 3, 0))
local foe = Env.newPlayer("Rival", V3.new(0, 3, -5))
Env.setLocal(me)
Env.camera.CFrame = Env.roblox.CFrame.new(0, 6, 14)
Env.require(Env.server["Main"])
Env.require(Env.client)
local K = Env.roblox.Enum
local function key(down) Env.actions["CombatVFX_Attack"](nil, if down then K.UserInputState.Begin else K.UserInputState.End) end
local failed = 0
-- Un tajo de verdad gira el tronco 130-160° en 7 cuadros: hasta 39° por cuadro es un latigazo repartido;
-- más, un salto. Y también falla por abajo: si el tronco casi no gira, el muñeco parece de cartón.
local function check(name, ok, value)
	print(`  {if ok then "ok   " else "FALLA"} {name}  ({value})`)
	if not ok then failed += 1 end
end
local function flat(v) return V3.new(v.X, 0, v.Z) end
for _, id in if process.args[2] then { table.unpack(process.args, 2) } else { "Espada", "Hacha", "Daga", "Lanza", "Guantes", "Guadaña", "Bate" } do
	me:SetAttribute("WeaponId", id)
	Env.run(4)
	for name, model in { atacante = me.Character, ["víctima"] = foe.Character } do
		model:FindFirstChildOfClass("Humanoid").Health = 1000
	end
	local worst = {}
	local prev = {}
	local function sample()
		for name, model in { atacante = me.Character, ["víctima"] = foe.Character } do
			Env.solve(model)
			local w = worst[name] or { body = 0, foot = 0, turn = 0, limb = 0, wrist = 0, skid = 0 }
			worst[name] = w
			local base = model.HumanoidRootPart.CFrame
			local now = {}
			for _, part in { "UpperTorso", "RightFoot", "LeftFoot", "RightHand", "LeftHand", "Head" } do now[part] = base:ToObjectSpace(model[NAMES[part] or part].CFrame) end
			local old = prev[name]
			if old then
				w.body = math.max(w.body, (now.UpperTorso.Position - old.UpperTorso.Position).Magnitude)
				local dot = flat(now.UpperTorso.LookVector).Unit:Dot(flat(old.UpperTorso.LookVector).Unit)
				w.turn = math.max(w.turn, math.deg(math.acos(math.clamp(dot, -1, 1))))
				local a, b = old.RightHand, now.RightHand
				w.wrist = math.max(w.wrist, math.deg(math.acos(math.clamp((a.RightVector:Dot(b.RightVector) + a.UpVector:Dot(b.UpVector) + a.LookVector:Dot(b.LookVector) - 1) / 2, -1, 1))))
				w.limb = math.max(w.limb, (now.LeftHand.Position - old.LeftHand.Position).Magnitude)
				for _, foot in { "RightFoot", "LeftFoot" } do
					-- La suela, no el centro de la pieza: en R6 la pierna entera gira sobre el pie quieto.
					local down = V3.new(0, if R6 then -1 else -0.15, 0)
					local here, there = now[foot] * down, old[foot] * down
					local moved = flat(here - there).Magnitude
					w.foot = math.max(w.foot, moved)
					if math.max(here.Y, there.Y) < -2.88 then w.skid += moved end -- apoyado y resbalando
				end
			end
			prev[name] = now
		end
	end
	key(true)
	Env.run(2.0, FRAME, sample)
	key(false)
	Env.run(0.4, FRAME, sample)
	local w = worst.atacante
	local function n(x) return math.round(x * 100) / 100 end
	print(id)
	check("el tronco no se teletransporta", w.body < 0.7, `{n(w.body)} studs/cuadro`)
	check("ni gira de golpe", w.turn < 39, `{n(w.turn)}°/cuadro`)
	check("y se nota: no es de cartón", w.turn > 24, `{n(w.turn)}°/cuadro`)
	check("los pies dan pasos, no saltos", w.foot < 0.8, `{n(w.foot)} studs/cuadro`)
	check("y no patinan apoyados", w.skid < 1.6, `{n(w.skid)} studs en todo el combo`)
	check("la mano libre no salta", w.limb < (if id == "Guantes" then 2.4 else 1.65), `{n(w.limb)} studs/cuadro`)
	check("ni el arma da la vuelta", w.wrist < 75, `{n(w.wrist)}°/cuadro`)
	local v = worst["víctima"]
	check("la víctima tampoco se teletransporta", v.body < 0.45 and v.foot < 0.6 and v.turn < 24, `tronco {n(v.body)}, pies {n(v.foot)}, giro {n(v.turn)}°`)
end
print(if failed == 0 then "\nTodo en verde" else `\n{failed} fallos`)
process.exit(if failed == 0 then 0 else 1)
