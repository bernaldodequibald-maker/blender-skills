-- lune run tests/poses <carpeta> [POSE,POSE...] : una pose por cuadro, de perfil y de frente,
-- para tools/preview/film.js. Sin lista, todas las de shared/UltKit.
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local Env = require("./env")
local V3, CF = Env.roblox.Vector3, Env.roblox.CFrame

Env.rig = "R15"
local me, foe = Env.newPlayer("Yo", V3.new(0, 3, 0)), Env.newPlayer("Rival", V3.new(0, 3, -6))
Env.setLocal(me)
local Poser = Env.require(Env.client.Poser)
local Kit = Env.require(Env.shared.UltKit)
me.Character.HumanoidRootPart.CFrame = CF.new(-3, 3, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0) -- mira a la derecha
foe.Character.HumanoidRootPart.CFrame = CF.new(3, 3, 0, -0.94, 0, -0.34, 0, 1, 0, 0.34, 0, -0.94) -- a cámara
local names = {}
if process.args[2] then
	names = process.args[2]:split(",")
else
	for name, value in Kit do if type(value) == "table" then table.insert(names, name) end end
	table.insert(names, "run") table.insert(names, "fly")
	table.sort(names)
end
local AIR = { FLOAT = true, SPREAD = true, CLING = true, fly = true, KICK = true, HURT = true }
local frames = {}
for _, name in names do
	local pose = if name == "run" then Kit.run(0) elseif name == "fly" then Kit.fly(V3.zero, V3.new(0, 1, -3)) else Kit[name]
	local rigs = {}
	for i, player in { me, foe } do
		pose.GR = V3.new(if (pose.PS or V3.zero).Y <= 0.3 and not AIR[name] then 1 else 0, 0, 0)
		Poser.apply(Poser.rig(player.Character), pose)
		Env.solve(player.Character)
		rigs[i] = {}
		for k, limb in Env.limbs do rigs[i][k] = { player.Character:FindFirstChild(limb).CFrame:GetComponents() } end
	end
	table.insert(frames, { parts = {}, beams = {}, emits = {}, fills = {}, lights = {}, rigs = rigs, sun = 1, fov = 40, cam = { 0, 3.4, 13, 1, 0, 0, 0, 1, 0, 0, 0, 1 } })
end
fs.writeFile(`{process.args[1]}/poses.json`, serde.encode("json", { skin = "Acero", weapon = "poses", frames = frames, emitters = {}, meshes = { { v = { 0, 0, 0 }, t = { 0, 0, 0 } } } }))
print(table.concat(names, " "))
