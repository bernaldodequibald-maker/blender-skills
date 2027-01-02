-- Motor simulado: árbol real compilado por Rojo, propiedades validadas por la base de
-- reflexión de Roblox (vía Lune), reloj manual y un piso plano en Y = 0.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local Vector3, CFrame, Enum, Instance = roblox.Vector3, roblox.CFrame, roblox.Enum, roblox.Instance

local Env = {}

local function spawn(fn, ...)
	local thread = coroutine.create(fn)
	local ok, err = coroutine.resume(thread, ...)
	if not ok then error(debug.traceback(thread, tostring(err)), 0) end
	return thread
end

local function signal()
	local list = {}
	return {
		list = list,
		Connect = function(_, fn)
			table.insert(list, fn)
			return { Disconnect = function() local i = table.find(list, fn) if i then table.remove(list, i) end end }
		end,
		Fire = function(_, ...)
			for _, fn in table.clone(list) do
				spawn(fn, ...)
			end
		end,
	}
end
Env.signal = signal

-- Datos laterales por instancia. Las instancias de Lune son userdata nuevos en cada
-- acceso, así que se identifican con un atributo.
local nextId, side = 0, {}
local function data(inst)
	local id = inst:GetAttribute("__id")
	if not id then
		nextId += 1
		id = nextId
		inst:SetAttribute("__id", id)
		side[id] = {}
	end
	return side[id]
end
Env.data = data

local function method(class, name, fn)
	roblox.implementMethod(class, name, fn)
end
local function signalProperty(class, name)
	roblox.implementProperty(class, name, function(inst)
		local d = data(inst)
		d[name] = d[name] or signal()
		return d[name]
	end, function() end)
end
local function stored(class, name, default, onSet)
	roblox.implementProperty(class, name, function(inst)
		local v = data(inst)[name]
		return if v == nil then default else v
	end, function(inst, value)
		data(inst)[name] = value
		if onSet then onSet(inst, value) end
	end)
end

Env.log = { emits = {}, sounds = 0, warnings = {}, damage = {}, sent = {}, played = {} }
Env.now, Env.actions = 100, {}
local log = Env.log

for _, s in { { "RunService", "PreRender" }, { "RunService", "PreSimulation" }, { "Players", "PlayerAdded" }, { "Players", "PlayerRemoving" }, { "Player", "CharacterAdded" }, { "Humanoid", "Died" }, { "Workspace", "ChildAdded" }, { "RemoteEvent", "OnServerEvent" }, { "RemoteEvent", "OnClientEvent" }, { "UnreliableRemoteEvent", "OnClientEvent" }, { "GuiButton", "Activated" } } do
	signalProperty(s[1], s[2])
end
method("Instance", "GetAttributeChangedSignal", function() return signal() end)
method("Instance", "WaitForChild", function(self, name)
	return self:FindFirstChild(name) or error("WaitForChild: falta " .. name)
end)
-- Lune crea un userdata por acceso; el juego usa modelos como clave, así que aquí se
-- devuelve siempre la misma referencia, como en Roblox.
local function ancestor(inst, class)
	local p = inst.Parent
	while p and not p:IsA(class) do p = p.Parent end
	if not p then return nil end
	local d = data(p)
	d.canon = d.canon or p
	return d.canon
end
method("RunService", "BindToRenderStep", function(self, name, priority, fn)
	data(self).steps = data(self).steps or {}
	table.insert(data(self).steps, { priority = priority, fn = fn })
end)
method("RunService", "IsStudio", function() return false end)
method("ParticleEmitter", "Emit", function(self, count)
	assert(count >= 1 and count % 1 == 0, "Emit con cantidad inválida")
	table.insert(log.emits, { emitter = self, count = count, cframe = self.Parent.WorldCFrame, at = Env.now })
end)
method("ParticleEmitter", "Clear", function() end)
method("Trail", "Clear", function() end)
method("Beam", "SetTextureOffset", function() end)
method("Sound", "Play", function(self) table.insert(log.played, self.SoundId) end)
method("Sound", "Stop", function() end)
stored("Sound", "TimePosition", 0)
stored("Attachment", "WorldCFrame", CFrame.new())
stored("Attachment", "WorldPosition", Vector3.zero, function(inst, p) data(inst).WorldCFrame = CFrame.new(p.X, p.Y, p.Z) end)
stored("Player", "Character", nil)
stored("BasePart", "AssemblyLinearVelocity", Vector3.zero)
stored("BasePart", "AssemblyAngularVelocity", Vector3.zero)
stored("Humanoid", "FloorMaterial", Enum.Material.Concrete)
stored("Workspace", "CurrentCamera", nil)
roblox.implementProperty("Workspace", "Terrain", function(self) return self:FindFirstChildOfClass("Terrain") end, function() end)
method("Humanoid", "TakeDamage", function(self, amount)
	self.Health -= amount
	table.insert(log.damage, amount)
end)
roblox.implementProperty("Players", "LocalPlayer", function() return Env.player end, function() end)
method("Players", "GetPlayers", function() return Env.players end)
method("Players", "GetPlayerFromCharacter", function(_, m)
	for _, p in Env.players do if p.Character == m then return p end end
	return nil
end)
-- Env.wire = función que da el retraso (s) de cada mensaje: une cliente y servidor de verdad.
-- Sin ella los remotos solo se apuntan. Los fiables llegan en orden, como en Roblox.
local lastArrival = {}
local function deliver(self, way, event, ...)
	if not Env.wire then return end
	local delay = Env.wire()
	if self.ClassName == "RemoteEvent" then
		lastArrival[way] = math.max(lastArrival[way] or 0, Env.now + delay)
		delay = lastArrival[way] - Env.now
	end
	Env.task.delay(delay, function(...) event:Fire(...) end, ...)
end
Env.ping = 0
method("Player", "GetNetworkPing", function() return Env.ping end)
method("Debris", "AddItem", function(_, item, t) Env.task.delay(t, function() item:Destroy() end) end)
method("RemoteEvent", "FireServer", function(self, ...)
	table.insert(log.sent, { "server", self.Name, ... })
	deliver(self, "up", self.OnServerEvent, Env.player, ...)
end)
for _, class in { "RemoteEvent", "UnreliableRemoteEvent" } do
	method(class, "FireClient", function(self, player, ...)
		table.insert(log.sent, { "client", self.Name, player, ... })
		if player == Env.player then deliver(self, "down", self.OnClientEvent, ...) end
	end)
end
method("ContextActionService", "BindAction", function(_, name, fn) Env.actions[name] = fn end)
method("ContextActionService", "SetTitle", function() end)
method("ContentProvider", "PreloadAsync", function() end)
method("TweenService", "GetValue", function(_, a, style, dir)
	local s = style.Name
	local function ease(x)
		if s == "Linear" then return x end
		if s == "Sine" then return 1 - math.cos(x * math.pi / 2) end
		if s == "Exponential" then return if x == 0 then 0 else 2 ^ (10 * (x - 1)) end
		return x ^ (if s == "Quad" then 2 else 4)
	end
	return if dir.Name == "In" then ease(a) else 1 - ease(1 - a)
end)
method("Workspace", "GetServerTimeNow", function() return Env.now end)

Env.rays = 0
method("Workspace", "Raycast", function(_, origin, dir)
	Env.rays += 1
	if dir.Y >= 0 or origin.Y < 0 or origin.Y + dir.Y > 0 then return nil end
	return { Position = Vector3.new(origin.X, 0, origin.Z), Normal = Vector3.new(0, 1, 0), Material = Enum.Material.Concrete, Instance = Env.floor }
end)
method("Workspace", "GetPartBoundsInBox", function(_, cf, size, params)
	local found = {}
	for _, model in Env.models do
		if table.find(params.FilterDescendantsInstances, model) then continue end
		local root = model:FindFirstChild("HumanoidRootPart")
		local p = cf:PointToObjectSpace(root.Position)
		if math.abs(p.X) < size.X / 2 + 1 and math.abs(p.Y) < size.Y / 2 + 1 and math.abs(p.Z) < size.Z / 2 + 1 then
			table.insert(found, root)
		end
	end
	return found
end)

-- EditableMesh simulado: guarda la geometría para poder revisarla y dibujarla.
method("AssetService", "CreateEditableMesh", function()
	local m = { verts = {}, tris = {} }
	function m:AddVertex(v) table.insert(self.verts, v) return #self.verts end
	function m:AddTriangle(a, b, c) table.insert(self.tris, { a, b, c }) return #self.tris end
	function m:Destroy() end
	return m
end)
method("AssetService", "CreateDataModelContentAsync", function() error("no disponible en la simulación") end)
Env.meshes = {}
method("AssetService", "CreateMeshPartAsync", function(_, mesh)
	local lo, hi = Vector3.one * 1e9, Vector3.one * -1e9
	for _, v in mesh.verts do lo, hi = lo:Min(v), hi:Max(v) end
	local part = Instance.new("MeshPart")
	part.Size = hi - lo
	table.insert(Env.meshes, mesh)
	part:SetAttribute("MeshIndex", #Env.meshes)
	part:SetAttribute("Base", hi - lo)
	return part
end)

-- Tipos globales que Lune no trae.
local RandomShim = {}
RandomShim.__index = RandomShim
function RandomShim.new(seed)
	return setmetatable({ s = (seed or 12345 + nextId) % 2147483647 + 1 }, RandomShim)
end
function RandomShim:NextNumber(a, b)
	self.s = self.s * 48271 % 2147483647
	local x = self.s / 2147483647
	return if a then a + (b - a) * x else x
end
function RandomShim:NextUnitVector()
	return Vector3.new(self:NextNumber(-1, 1), self:NextNumber(-1, 1), self:NextNumber(-1, 1)).Unit
end
local paramsShim = { new = function() return {} end }

local function luneType(v)
	return typeof(v)
end

-- Nombre propio: así se pueden lanzar varias pruebas a la vez.
local place = `tests/.place-{math.random(1, 1e9)}.rbxl`
process.exec("rojo", { "build", "default.project.json", "-o", place })
local game = roblox.deserializePlace(fs.readFile(place))
fs.removeFile(place)
Env.game = game
local workspace = game:GetService("Workspace")
Env.workspace = workspace
Instance.new("Terrain").Parent = workspace
local camera = Instance.new("Camera")
camera.Parent = workspace
workspace.CurrentCamera = camera
Env.camera = camera
camera.FieldOfView = 70
game:GetService("UserInputService").TouchEnabled = false
game:GetService("UserInputService").KeyboardEnabled = true
game:GetService("GuiService").ReducedMotionEnabled = false
Env.floor = Instance.new("Part")
Env.floor.Parent = workspace
Env.models, Env.players = {}, {}

-- Articulaciones R6 reales, con sus ejes girados.
local TURN = CFrame.new(0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0)
local RIGHT, LEFT = CFrame.new(0, 0, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0), CFrame.new(0, 0, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0)
local at = CFrame.new
local JOINTS = {
	{ "RootJoint", "HumanoidRootPart", "Torso", TURN, TURN },
	{ "Neck", "Torso", "Head", at(0, 1, 0) * TURN, at(0, -0.5, 0) * TURN },
	{ "Right Shoulder", "Torso", "Right Arm", at(1, 0.5, 0) * RIGHT, at(-0.5, 0.5, 0) * RIGHT },
	{ "Left Shoulder", "Torso", "Left Arm", at(-1, 0.5, 0) * LEFT, at(0.5, 0.5, 0) * LEFT },
	{ "Right Hip", "Torso", "Right Leg", at(1, -1, 0) * RIGHT, at(0.5, 1, 0) * RIGHT },
	{ "Left Hip", "Torso", "Left Leg", at(-1, -1, 0) * LEFT, at(-0.5, 1, 0) * LEFT },
}

-- R15 de bloques, con las medidas del rig de Roblox. { articulación, padre, pieza, C0, C1, tamaño }
local V = Vector3.new
local R15 = {
	{ "Root", "HumanoidRootPart", "LowerTorso", at(0, -1, 0), at(0, -0.2, 0), V(2, 0.4, 1) },
	{ "Waist", "LowerTorso", "UpperTorso", at(0, 0.2, 0), at(0, -0.8, 0), V(2, 1.6, 1) },
	{ "Neck", "UpperTorso", "Head", at(0, 0.8, 0), at(0, -0.5, 0), V(1.2, 1.2, 1.2) },
}
for _, side in { "Right", "Left" } do
	local x = if side == "Right" then 1 else -1
	for _, j in {
		{ side .. "Shoulder", "UpperTorso", side .. "UpperArm", at(x, 0.563, 0), at(-0.5 * x, 0.394, 0), V(1, 1.169, 1) },
		{ side .. "Elbow", side .. "UpperArm", side .. "LowerArm", at(0, -0.334, 0), at(0, 0.259, 0), V(1, 1.052, 1) },
		{ side .. "Wrist", side .. "LowerArm", side .. "Hand", at(0, -0.501, 0), at(0, 0.125, 0), V(1, 0.3, 1) },
		{ side .. "Hip", "LowerTorso", side .. "UpperLeg", at(0.5 * x, -0.2, 0), at(0, 0.421, 0), V(1, 1.217, 1) },
		{ side .. "Knee", side .. "UpperLeg", side .. "LowerLeg", at(0, -0.401, 0), at(0, 0.379, 0), V(1, 1.193, 1) },
		{ side .. "Ankle", side .. "LowerLeg", side .. "Foot", at(0, -0.547, 0), at(0, 0.101, 0), V(1, 0.3, 1) },
	} do table.insert(R15, j) end
end
Env.rig = "R6" -- rig de los personajes que se creen a partir de aquí
Env.limbs = {}
for _, j in R15 do table.insert(Env.limbs, j[3]) end

-- Coloca las piezas según sus Motor6D, como hace el motor en cada paso.
function Env.solve(model)
	for _, j in if model:FindFirstChild("UpperTorso") then R15 else JOINTS do
		local from = model:FindFirstChild(j[2])
		local m = from:FindFirstChild(j[1])
		local part = model:FindFirstChild(j[3])
		part.CFrame = from.CFrame * m.C0 * m.Transform * m.C1:Inverse()
		part.Position = part.CFrame.Position -- Lune no la deriva del CFrame
	end
end

function Env.character(name, position)
	local model = Instance.new("Model")
	model.Name = name
	local function limb(n, size, offset)
		local p = Instance.new("Part")
		p.Name, p.Size, p.CFrame, p.Position = n, size, CFrame.new(position + offset), position + offset
		p.Transparency = if n == "HumanoidRootPart" then 1 else 0
		p.Parent = model
	end
	limb("HumanoidRootPart", Vector3.new(2, 2, 1), Vector3.zero)
	local joints = if Env.rig == "R15" then R15 else JOINTS
	if Env.rig == "R15" then for _, j in R15 do limb(j[3], j[6], Vector3.zero) end else
	limb("Torso", Vector3.new(2, 2, 1), Vector3.zero)
	limb("Head", Vector3.new(2, 1, 1), Vector3.new(0, 1.5, 0))
	for i, n in { "Left Arm", "Right Arm" } do limb(n, Vector3.new(1, 2, 1), Vector3.new(i * 3 - 4.5, 0, 0)) end
	for i, n in { "Left Leg", "Right Leg" } do limb(n, Vector3.new(1, 2, 1), Vector3.new(i - 1.5, -2, 0)) end
	end
	for _, j in joints do
		local m = Instance.new("Motor6D")
		m.Name, m.C0, m.C1, m.Transform = j[1], j[4], j[5], CFrame.new()
		m.Part0, m.Part1 = model:FindFirstChild(j[2]), model:FindFirstChild(j[3])
		m.Parent = m.Part0
	end
	model:FindFirstChild("HumanoidRootPart").AssemblyLinearVelocity = Vector3.zero -- sin esto Lune falla al leerla
	local humanoid = Instance.new("Humanoid")
	humanoid.Health = 100
	humanoid.WalkSpeed, humanoid.JumpPower, humanoid.JumpHeight = 16, 50, 7.2
	humanoid.MoveDirection = Vector3.zero
	humanoid.FloorMaterial, humanoid.Sit = Enum.Material.Concrete, false
	humanoid.RigType = Enum.HumanoidRigType[Env.rig]
	humanoid.HipHeight = if Env.rig == "R15" then 2 else 0
	humanoid.Parent = model
	model.Parent = workspace
	data(model).canon = model
	table.insert(Env.models, model)
	if Env.rig == "R15" then Env.solve(model) end
	return model
end

function Env.setLocal(player)
	Env.player = player
	game:GetService("Players").LocalPlayer = player
end

function Env.newPlayer(name, position)
	local player = Instance.new("Player")
	player.Name = name
	player.Character = Env.character(name, position)
	local gui = Instance.new("Folder")
	gui.Name = "PlayerGui"
	gui.Parent = player
	table.insert(Env.players, player)
	return player
end

local loaded = {}
local function requireModule(module)
	local path = module:GetFullName()
	if loaded[path] == nil then
		local globals = {
			game = game, workspace = workspace, script = module, require = requireModule,
			warn = function(...)
				local parts = {}
				for _, v in { ... } do table.insert(parts, tostring(v)) end
				table.insert(log.warnings, table.concat(parts, " "))
			end,
			os = { clock = function() return Env.now end },
			typeof = luneType, Random = RandomShim, RaycastParams = paramsShim, OverlapParams = paramsShim,
			task = Env.task, Content = { fromObject = function(m) return m end },
			ColorSequence = roblox.ColorSequence, TweenInfo = nil,
		}
		for _, name in { "Instance", "Vector3", "Vector2", "CFrame", "Color3", "Enum", "NumberRange", "NumberSequence", "NumberSequenceKeypoint", "ColorSequenceKeypoint", "UDim2", "UDim" } do
			globals[name] = roblox[name]
		end
		-- Lune no trae CFrame.lookAlong ni CFrame:FuzzyEq.
		-- lookAt se hace a mano: el de Lune no coincide con el de Roblox.
		local function along(origin, dir, up)
			local back = -dir.Unit
			local right = (up or Vector3.yAxis):Cross(back)
			right = if right.Magnitude < 1e-4 then Vector3.xAxis else right.Unit
			return CFrame.fromMatrix(origin, right, back:Cross(right), back)
		end
		globals.CFrame = setmetatable({ lookAlong = along, lookAt = function(from, to, up)
			return along(from, to - from, up)
		end }, { __index = CFrame })
		globals.__fuzzy = function(a, b, eps) return (a.Position - b.Position).Magnitude < eps end
		globals.__ancestor = ancestor
		globals.__character = function(player) -- misma idea: una sola referencia por personaje
			local model = player.Character
			return model and data(model).canon or model
		end
		local source = module.Source:gsub("([%w%.]+):FuzzyEq%(", "__fuzzy(%1, ")
		source = source:gsub("([%w%.]+):FindFirstAncestorWhichIsA%(", "__ancestor(%1, ")
		source = source:gsub("([%w%.]+)%.Character(%W)", "__character(%1)%2")
		local chunk = luau.load(source, { debugName = path, environment = globals })
		loaded[path] = { chunk() }
	end
	return loaded[path][1]
end
Env.require = requireModule

-- Planificador cooperativo sobre el reloj simulado.
local waiting = {}
Env.task = {
	spawn = spawn,
	delay = function(t, fn, ...) table.insert(waiting, { at = Env.now + t, thread = coroutine.create(fn), args = { ... } }) end,
	wait = function(t)
		table.insert(waiting, { at = Env.now + (t or 0), thread = coroutine.running(), args = {} })
		return coroutine.yield()
	end,
}
roblox.implementProperty("RunService", "Heartbeat", function(inst)
	local d = data(inst)
	if not d.hb then
		d.hb = signal()
		d.hb.Wait = function() return Env.task.wait(0) end
	end
	return d.hb
end, function() end)

function Env.frame(dt)
	Env.now += dt
	local due = {}
	for i = #waiting, 1, -1 do
		if waiting[i].at <= Env.now then table.insert(due, table.remove(waiting, i)) end
	end
	for _, w in due do
		local ok, err = coroutine.resume(w.thread, table.unpack(w.args))
		if not ok then error(err) end
	end
	local rs = game:GetService("RunService")
	local steps = data(rs).steps or {}
	table.sort(steps, function(a, b) return a.priority < b.priority end)
	for _, fn in rs.PreSimulation.list do fn(dt) end
	for _, model in Env.models do Env.solve(model) end
	for _, s in steps do s.fn(dt) end
	for _, fn in rs.PreRender.list do fn(dt) end
	for _, fn in rs.Heartbeat.list do fn(dt) end
end

function Env.run(seconds, dt, each)
	for _ = 1, math.round(seconds / (dt or 1 / 60)) do
		Env.frame(dt or 1 / 60)
		if each then each() end
	end
end

Env.client = game:GetService("StarterPlayer"):FindFirstChildOfClass("StarterPlayerScripts"):FindFirstChild("CombatVFXClient")
Env.server = game:GetService("ServerScriptService"):FindFirstChild("CombatVFXServer")
Env.shared = game:GetService("ReplicatedStorage"):FindFirstChild("CombatVFX")
Env.roblox = roblox

return Env
