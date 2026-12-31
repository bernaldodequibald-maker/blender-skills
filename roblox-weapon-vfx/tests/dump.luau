-- lune run tests/dump <salida.json>  : instantáneas de cada skin para tools/preview.
-- lune run tests/dump <salida.json> tira : solo remates de Espada, un cuadro cada 80 ms.
-- lune run tests/dump obj            : exporta las siluetas a assets/meshes/*.obj
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local Env = require("./env")
local V3 = Env.roblox.Vector3

local me = Env.newPlayer("Yo", V3.new(0, 3, 0))
local foe = Env.newPlayer("Rival", V3.new(0, 3, -5))
Env.setLocal(me)
Env.camera.CFrame = Env.roblox.CFrame.lookAt(V3.new(8, 8, 14), V3.new(0, 3, -4))

if process.args[1] == "obj" then
	local ShapeMath = Env.require(Env.client.ShapeMath)
	local Weapons = Env.require(Env.shared.Weapons)
	local function export(name, profile)
		local g = ShapeMath.build(name, profile, 1)
		local file = if profile then `MESH_{name}_{profile}` else `MESH_{name}`
		local lines = { "o " .. file }
		for _, v in g.verts do table.insert(lines, string.format("v %.5f %.5f %.5f", v.X * 10, v.Y * 10, v.Z * 10)) end
		for _, t in g.tris do table.insert(lines, `f {t[1]} {t[2]} {t[3]}`) end
		fs.writeFile(`assets/meshes/{file}.obj`, table.concat(lines, "\n") .. "\n")
	end
	for _, style in { "Brush", "Clean", "Core", "Faceted", "Laminar", "Torn", "Crust" } do
		for profile in Weapons.Profiles do export(style, profile) end
	end
	for _, name in { "Ring", "ThinRing", "TornRing", "Needle", "Polygon3", "Polygon4", "Polygon5", "Polygon6", "Mandala", "Spike" } do export(name) end
	return
end

-- La previa enseña el resultado con las texturas propias ya subidas.
for _, def in Env.require(Env.shared.Assets).Textures do
	def.id = "1"
end
Env.require(Env.server.VFXBroadcaster)
Env.require(Env.client)
local Controller = Env.require(Env.client.VFXController)
local Weapons = Env.require(Env.shared.Weapons)
local folder = Env.workspace:FindFirstChild("CombatVFX_Runtime")

local function vec(v) return { v.X, v.Y, v.Z } end
local function rgb(c) return { c.R, c.G, c.B } end
local function snapshot(since)
	local shot = { parts = {}, beams = {}, emits = {} }
	for _, p in folder:GetChildren() do
		if p:IsA("BasePart") and p.CFrame.Position.Y < 5000 and p.Transparency < 1 then
			table.insert(shot.parts, {
				mesh = p:GetAttribute("MeshIndex") or 0, ball = p:IsA("Part") and p.Shape.Name == "Ball",
				base = p:GetAttribute("Base") and vec(p:GetAttribute("Base")), size = vec(p.Size),
				cf = { p.CFrame:GetComponents() }, color = rgb(p.Color), t = p.Transparency, mat = p.Material.Name,
			})
		elseif p:IsA("Beam") and p.Enabled then
			local a, b = p.Attachment0.WorldCFrame, p.Attachment1.WorldCFrame
			local kp = p.Color.Keypoints
			table.insert(shot.beams, { p0 = vec(a.Position), p1 = vec(b.Position),
				c0 = vec(a.Position + a.RightVector * p.CurveSize0), c1 = vec(b.Position - b.RightVector * p.CurveSize1),
				w0 = p.Width0, w1 = p.Width1, veil = p.Transparency.Keypoints[1].Value, fade = p.Transparency.Keypoints[1].Value > 0.5, color = rgb(kp[1].Value), color1 = rgb(kp[#kp].Value), add = p.LightEmission })
		end
	end
	for _, e in Env.log.emits do
		if e.at >= since then
			local m = e.emitter
			local function ns(s) local o = {} for _, k in s.Keypoints do table.insert(o, { k.Time, k.Value }) end return o end
			local c = {} for _, k in m.Color.Keypoints do table.insert(c, { k.Time, k.Value.R, k.Value.G, k.Value.B }) end
			table.insert(shot.emits, { age = Env.now - e.at, count = e.count, cf = { e.cframe:GetComponents() }, name = e.emitter.Parent.Name,
				life = { m.Lifetime.Min, m.Lifetime.Max }, speed = { m.Speed.Min, m.Speed.Max }, spread = { m.SpreadAngle.X, m.SpreadAngle.Y },
				drag = m.Drag, acc = vec(m.Acceleration), size = ns(m.Size), trans = ns(m.Transparency), color = c,
				add = m.LightEmission, bright = m.Brightness, dir = m.EmissionDirection.Name, orient = m.Orientation.Name })
		end
	end
	return shot
end

local out = { shots = {}, meshes = {} }
local seq = 5000
local strip = process.args[2] == "tira"
for _, skinId in { "Acero", "Cristal", "Escarcha", "Sombra", "Magma", "OroReal" } do
	for _, weaponId in if strip then { "Espada" } else { "Espada", "Hacha", "Daga", "Lanza" } do
		Controller.prepare(weaponId, skinId)
		for i, step in Weapons.List[weaponId].steps do
			seq += 1
			local since = Env.now
			local info = { character = me.Character, weaponId = weaponId, skinId = skinId, step = i, seq = seq, victims = { foe.Character }, positions = { V3.new(0, 3.3, -4.1) } }
			Controller.swing(info)
			local elapsed, hit = 0, false
			local impactAt = step.windup + 0.05
			local after = impactAt + step.hitstop
			-- anticipación, tajo, impact frame (en pleno hitstop), cuerpo y aftermath
			local marks = if step.finisher then { step.windup * 0.6, step.windup + 0.04, after + 0.1, after + 0.36, after + 1.1 }
				else { step.windup * 0.6, step.windup + 0.04, impactAt + 0.03, after + 0.05, after + 0.11 }
			if strip and step.finisher then
				marks = {}
				for k = 0, 9 do
					table.insert(marks, step.windup + 0.04 + k * 0.09)
				end
			end
			while elapsed < step.windup + step.active + step.recover or (step.finisher and elapsed < 3) do
				Env.frame(1 / 120)
				elapsed += 1 / 120
				if not hit and elapsed >= impactAt then hit = true Controller.hit(info) end
				if marks[1] and elapsed >= marks[1] then
					local s = snapshot(since)
					s.skin, s.weapon, s.step, s.t = skinId, weaponId, i, elapsed
					table.insert(out.shots, s)
					table.remove(marks, 1)
				end
			end
		end
		Env.run(6)
	end
end
for i, m in Env.meshes do
	local v, t = {}, {}
	for _, p in m.verts do table.insert(v, vec(p)) end
	for _, f in m.tris do table.insert(t, { f[1] - 1, f[2] - 1, f[3] - 1 }) end
	out.meshes[i] = { v = v, t = t }
end
fs.writeFile(process.args[1], serde.encode("json", out))
print(#out.shots, "instantáneas", #out.meshes, "mallas", #Env.log.warnings, "avisos", Env.log.warnings[1] or "")
