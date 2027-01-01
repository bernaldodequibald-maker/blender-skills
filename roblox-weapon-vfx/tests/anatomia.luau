-- Ningún cuerpo se rompe en las ultis: hombros sin retorcer, codos y rodillas que doblan hacia su lado,
-- cuello y muñecas con tope, y ninguna pieza sale disparada. Uso: lune run tests/anatomia [R6|R15] [parte del id]
local process = require("@lune/process")
local Env = require("./env")
local V3, CFrame = Env.roblox.Vector3, Env.roblox.CFrame
Env.rig = process.args[1] or "R15"
local R6 = Env.rig == "R6"
local Ultimates = Env.require(Env.shared.Ultimates)
local Poser = Env.require(Env.client.Poser)
local model = Env.newPlayer("Yo", V3.new(0, 3, 0)).Character

-- grados (o % del brazo para "espalda"): a partir de aquí se ve roto
local MOST = { torsion = 135, codo = 12, rodilla = 12, muneca = 110, cuello = 75, cintura = 75, salto = 90, espalda = 97, lejos = 8 }
local function between(a, b) return math.deg(math.acos(math.clamp(a:Dot(b), -1, 1))) end

-- giro del húmero sobre su eje respecto al camino más corto desde colgar
local function twist(chest, arm, out)
	local turn = chest:ToObjectSpace(arm)
	local way, rest = -turn.UpVector, -V3.yAxis
	local axis = rest:Cross(way)
	local swing = if axis.Magnitude > 1e-3 then CFrame.fromAxisAngle(axis.Unit, math.acos(math.clamp(rest:Dot(way), -1, 1))) else CFrame.new()
	local look = swing:VectorToObjectSpace(turn.LookVector)
	return math.abs(math.deg(math.atan2(-look.X, -look.Z)) * out)
end

local ids, failed = {}, 0
for id in Ultimates.List do table.insert(ids, id) end
for id in Ultimates.Skills do if id:sub(1, 3) == "FK_" or id:sub(1, 3) == "UL_" then table.insert(ids, id) end end -- Ibis se escribe a mano, sin Sculpt
table.sort(ids)
for _, id in ids do
	if not id:find(process.args[2] or "") then continue end
	local spec = Ultimates.get(id)
	for _, who in { "attacker", "victim" } do
		local keys = Poser.resolve(spec[who], spec.snap)
		local motion, rig, feet = Poser.motion(spec.snap), Poser.rig(model), Poser.feet()
		local worst, before = {}, {}
		local function note(name, value, t)
			if value ~= value then value = math.huge end
			if value > (worst[name] and worst[name][1] or 0) then worst[name] = { value, t } end
		end
		for frame = 0, math.floor(spec.dur * 60) do
			local t = frame / 60
			Poser.apply(rig, Poser.live(motion, keys, t), nil, nil, motion.smear, nil, nil, feet, t)
			Env.solve(model)
			local chest = model[if R6 then "Torso" else "UpperTorso"].CFrame
			for _, part in model:GetChildren() do
				if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then note("lejos", (part.Position - chest.Position).Magnitude, t) end
			end
			note("cuello", between(chest.UpVector, model.Head.CFrame.UpVector), t)
			if not R6 then note("cintura", between(model.LowerTorso.CFrame.UpVector, chest.UpVector), t) end
			for _, side in { "Right", "Left" } do
				local out = if side == "Right" then 1 else -1
				local arm = model[if R6 then side .. " Arm" else side .. "UpperArm"].CFrame
				local way = chest:VectorToObjectSpace(-arm.UpVector)
				note("espalda", way.Z * 100, t)
				if before[side] then note("salto", between(before[side], way), t) end
				before[side] = way
				if not R6 then
					local fore, hand = model[side .. "LowerArm"].CFrame, model[side .. "Hand"].CFrame
					local thigh, shin = model[side .. "UpperLeg"].CFrame, model[side .. "LowerLeg"].CFrame
					if way.Y < 0.6 then note("torsion", twist(chest, arm, out), t) end
					local bent, knee = arm:VectorToObjectSpace(-fore.UpVector), thigh:VectorToObjectSpace(-shin.UpVector)
					if math.abs(bent.Y) < 0.995 then note("codo", math.deg(math.atan2(bent.Z, math.abs(bent.Y))), t) end
					if math.abs(knee.Y) < 0.995 then note("rodilla", math.deg(math.atan2(-knee.Z, math.abs(knee.Y))), t) end
					note("muneca", between(fore.UpVector, hand.UpVector), t)
				end
			end
		end
		local broken = {}
		for name, most in MOST do
			local w = worst[name]
			if w and w[1] > most then table.insert(broken, string.format("%s %.0f en %.2f s", name, w[1], w[2])) end
		end
		if #broken > 0 then failed += 1 end
		print(`  {if #broken == 0 then "ok   " else "FALLA"} {id} {who} {table.concat(broken, ", ")}`)
	end
end
print(if failed == 0 then `\n{Env.rig}: nadie se rompe. Todo en verde` else `\n{failed} fallos`)
process.exit(if failed == 0 then 0 else 1)
