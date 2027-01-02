-- lune run tools/anim/battlegrounds15 [R15|R6] [salida.rbxm]
-- Con BAKE=archivo.json deja además los cuadros para tools/anim/blender.py.
-- Generador de Battlegrounds15: 15 s a 60 fps (cuadros 0 a 900), en bucle. Cuatro golpes, esquiva, finta,
-- carga, remate y caminata. Para retocarla se cambian estos números y se vuelve a lanzar.
-- Signos y canales: ver solver.luau. Manos en studs respecto al centro del pecho (x derecha, y arriba, -z delante).
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local Solver = require("./solver")
local V = roblox.Vector3.new
local Instance, Enum = roblox.Instance, roblox.Enum

local FPS, LAST = 60, 900

-- Guardia asimétrica: izquierda delante, derecha pegada a la cara.
local GUARD = { root = V(0, -0.2, 0), torso = V(-8, 5, -2), head = V(2, 3, 0), lift = V(0.03, 0, 0),
	RH = V(0.5, 0.62, -0.84), LH = V(-0.62, 0.42, -1.22), RP = V(0.7, -0.8, 0.3), LP = V(-0.6, -0.85, 0.2) }
local function key(f, o)
	o.f = f
	return o
end
local function guard(f, o)
	for channel, value in GUARD do if o[channel] == nil then o[channel] = value end end
	return key(f, o)
end

local rows = {
	-- 0-72 · guardia viva: un vaivén cada 24 cuadros
	guard(0, { lock = true }),
	key(24, { root = V(0.03, -0.25, 0.02), torso = V(-7, 7, -1), head = V(1, 2, 1), lift = V(0, 0, 0), RH = V(0.5, 0.57, -0.86), LH = V(-0.6, 0.36, -1.24) }),
	key(48, { root = V(-0.03, -0.17, -0.02), torso = V(-9, 3, -3), head = V(3, 4, -1), lift = V(0.05, 0, 0), RH = V(0.52, 0.66, -0.82), LH = V(-0.64, 0.46, -1.2) }),
	guard(72, { lock = true }),
	-- 72-105 · golpe 1, directo de derecha que sale de la cadera
	key(90, { lock = true, root = V(0.08, -0.42, -0.15), torso = V(-28, 4, -10), head = V(4, 5, -2), RH = V(1.3, -0.25, 0.25), LH = V(-0.35, 0.55, -1.25), RP = V(0.5, -0.5, 1) }),
	key(93, { snap = 90, hold = 3, root = V(-0.05, -0.36, 0.5), torso = V(22, 9, 3), head = V(0, 6, 4), RH = V(0.92, 0.62, -1.566), LH = V(-0.75, 0.35, -0.72), RP = V(0.8, -0.8, 0) }),
	key(105, { lock = true, ease = "OUT_CUBIC", eases = { RH = "IN_OUT_CUBIC" }, root = V(-0.05, -0.45, 0.42), torso = V(13, 11, 4), head = V(2, 8, 2), RH = V(0.8, 0.42, -1.05), LH = V(-0.85, 0.2, -0.75) }),
	-- 105-153 · golpe 2, gancho ascendente de izquierda
	key(126, { lock = true, root = V(-0.18, -1.1, 0.45), torso = V(24, 18, 9), head = V(6, 2, 4), RH = V(0.45, 0.55, -0.85), LH = V(-1.35, -0.5, -0.3), LP = V(-0.5, -0.3, 1) }),
	key(129, { snap = 126, hold = 4, root = V(0.05, -0.12, 0.62), torso = V(-17, -14, -6), head = V(-4, -22, -4), RH = V(0.72, 0.3, -0.72), LH = V(-0.95, 1.78, -0.98), LP = V(-0.9, -0.4, -0.3) }),
	key(143, { ease = "OUT_CUBIC", root = V(0.08, -0.08, 0.58), torso = V(-22, -12, -8), head = V(-8, -34, -6), RH = V(0.8, 0.15, -0.7), LH = V(-1, 1.86, -0.8) }),
	key(153, { lock = true, root = V(0.05, -0.3, 0.5), torso = V(-18, -3, -5), head = V(-5, -20, -3), LH = V(-0.9, 1.2, -1.15) }),
	-- 153-216 · micro-pausa: 0,6 hacia atrás, sin plantarse del todo
	key(178, { root = V(0.04, -0.42, 0.15), torso = V(-12, 8, 1), head = V(3, 2, 2), RH = V(0.62, 0.35, -0.95), LH = V(-0.75, 0.25, -1.1), LP = V(-0.6, -0.85, 0.2) }),
	key(200, { root = V(0.02, -0.28, -0.1), torso = V(-15, 5, -4), head = V(0, 4, -2), RH = V(0.6, 0.42, -0.9), LH = V(-0.7, 0.32, -1.18) }),
	key(216, { lock = true, root = V(0.04, -0.34, -0.1), torso = V(-15, 6, -3), head = V(1, 3, -1), RH = V(0.66, 0.36, -0.88), LH = V(-0.66, 0.36, -1.2) }),
	-- 216-276 · golpe 3, barrido cruzado de derecha
	key(246, { lock = true, root = V(0.12, -0.6, -0.25), torso = V(-42, 8, 16), head = V(-4, 4, 6), RH = V(1.85, 0.25, 0.62), LH = V(-0.35, 0.5, -1.15), RP = V(0.4, -0.9, 0.5) }),
	key(250, { snap = 246, hold = 3, root = V(-0.1, -0.52, 0.42), torso = V(35, 10, -6), head = V(8, 6, -2), RH = V(0.32, 0.46, -1.405), LH = V(-1.6, -0.15, 0.45), RP = V(1, -0.2, 0.2), LP = V(-0.8, -0.6, 0.6) }),
	key(260, { ease = "OUT_QUINT", lock = true, root = V(-0.14, -0.56, 0.5), torso = V(41, 11, -8), head = V(14, 7, -3), RH = V(-0.1, 0.25, -1) }),
	key(276, { lock = true, root = V(-0.1, -0.5, 0.48), torso = V(35, 9, -4), head = V(10, 5, -1), RH = V(0, 0.3, -1.1), LH = V(-1.3, -0.1, -0.7) }),
	-- 276-354 · esquiva a su derecha
	key(284, { lock = true, ease = "OUT_CUBIC", root = V(-0.05, -1.5, 0.45), torso = V(6, 20, 6), hip = V(4, 8, 0), head = V(-6, 4, 2), RH = V(0.45, 0.5, -0.95), LH = V(-0.55, 0.35, -1.05), RP = V(0.7, -0.8, 0.3), LP = V(-0.6, -0.85, 0.2) }),
	key(290, { lock = true, ease = "IN_CUBIC", root = V(0.35, -1.15, 0.48), torso = V(0, 16, -16), head = V(-8, 4, -8), RH = V(0.7, 0.4, -0.9), LH = V(-0.8, 0.1, -0.9) }),
	key(302, { ease = "LINEAR", root = V(1.55, -0.5, 0.55), torso = V(-4, 10, -28), head = V(-8, 4, -14), RH = V(0.95, 0.35, -0.95), LH = V(-1.3, 0.15, -0.6) }),
	key(318, { lock = true, ease = "OUT_CUBIC", root = V(2.45, -0.8, 0.6), torso = V(-6, 12, -28), head = V(-4, 5, -10), RH = V(0.8, 0.45, -1), LH = V(-1.15, 0.3, -0.85) }),
	key(334, { lock = true, ease = "OUT_CUBIC", root = V(2.78, -0.92, 0.6), torso = V(2, 14, 9), head = V(0, 4, 5), RH = V(0.55, 0.4, -1), LH = V(-0.8, 0.3, -1.05) }),
	key(354, { lock = true, root = V(2.85, -0.38, 0.6), torso = V(4, 6, -1), head = V(0, 3, 0), RH = V(0.52, 0.5, -0.95), LH = V(-0.65, 0.4, -1.15) }),
	-- 354-444 · finta: amaga con la derecha y corta a la otra guardia
	key(372, { root = V(2.9, -0.5, 0.72), torso = V(15, 10, 3), head = V(2, 4, 2), RH = V(0.85, 0.4, -1.1), LH = V(-0.75, 0.45, -0.85) }),
	key(382, { root = V(2.92, -0.46, 0.82), torso = V(20, 11, 4), head = V(3, 5, 2), RH = V(0.95, 0.52, -1.32), LH = V(-0.78, 0.45, -0.8) }),
	key(390, { lock = true, ease = "STEP", hold = 12, root = V(2.7, -0.62, 0.5), torso = V(-24, 7, -6), head = V(-2, 5, -3), RH = V(0.55, 0.5, -0.8), LH = V(-0.45, 0.4, -1.3) }),
	key(418, { ease = "OUT_CUBIC", root = V(2.68, -0.3, 0.46), torso = V(-17, 4, -3), head = V(2, 3, 0), RH = V(0.5, 0.64, -0.82), LH = V(-0.62, 0.46, -1.2) }),
	key(444, { lock = true, root = V(2.66, -0.36, 0.45), torso = V(-19, 6, -2), head = V(1, 4, -1), RH = V(0.52, 0.56, -0.84), LH = V(-0.58, 0.4, -1.24) }),
	-- 444-552 · carga: se aleja, se hunde y sube los hombros
	key(478, { ease = "LINEAR", root = V(1.9, -0.6, -0.65), torso = V(-24, 12, -3), head = V(0, 2, 0), lift = V(0.08, 0, 0), RH = V(1.25, 0.6, -0.85), LH = V(-0.55, 0.55, -1.25) }),
	key(510, { lock = true, ease = "OUT_CUBIC", root = V(1, -1.2, -1.8), torso = V(-34, -4, -8), head = V(0, 6, -2), lift = V(0.2, 0, 0), RH = V(1.1, 1.72, 0.42), LH = V(-0.35, 0.72, -1.28), RP = V(0.8, 0.2, -0.6) }),
	key(552, { lock = true, root = V(1, -1.24, -1.86), torso = V(-36, -6, -9), head = V(0, 7, -2), lift = V(0.24, 0, 0), RH = V(1.1, 1.78, 0.46), LH = V(-0.35, 0.74, -1.28) }),
	-- 552-606 · golpe 4, remate descendente
	key(556, { snap = 552, hold = 18, root = V(0.9, -1.6, 0.2), torso = V(14, 38, 5), hip = V(0, 12, 0), head = V(4, 30, 3), lift = V(0, 0, 0), RH = V(0.72, -0.35, -1.05), LH = V(-1.65, 0.35, 0.65), RP = V(1, -0.1, 0.4), LP = V(-0.4, 0.4, 0.9) }),
	key(584, { ease = "OUT_CUBIC", root = V(0.92, -1.36, 0.08), torso = V(9, 27, 3), head = V(3, 36, 2), RH = V(0.85, -0.2, -0.95), LH = V(-1.45, -0.3, 0.1) }),
	key(606, { lock = true, root = V(0.94, -1.46, 0.14), torso = V(8, 33, 3), head = V(2, 44, 2), RH = V(0.85, -0.5, -0.8), LH = V(-1.25, -0.35, -0.45), LP = V(-0.6, -0.3, 0.8) }),
	-- 606-720 · recuperación: primero cadera y pecho; la cabeza, la última
	key(634, { eases = { head = "LINEAR" }, root = V(0.99, -0.94, 0.12), torso = V(2, 20, 1), head = V(0, 43, 2), RH = V(1.05, -0.7, -0.55), LH = V(-1.15, -0.6, -0.55) }),
	key(660, { root = V(0.95, -0.42, -0.15), torso = V(-3, 7, -1), head = V(-1, 30, 0), RH = V(1.05, -0.35, -0.75), LH = V(-1, -0.2, -0.9), RP = V(0.7, -0.8, 0.3), LP = V(-0.6, -0.85, 0.2) }),
	key(684, { root = V(0.95, -0.55, -1.15), torso = V(-10, 11, -5), head = V(-1, 7, -2), RH = V(0.75, 0.2, -0.95), LH = V(-0.75, 0.15, -1.1) }),
	key(704, { root = V(0.9, -0.24, -2.2), torso = V(-6, 5, 2), head = V(1, 3, 1), RH = V(0.6, 0.5, -0.92), LH = V(-0.66, 0.36, -1.18) }),
	key(720, { lock = true, root = V(0.9, -0.36, -2.3), torso = V(-10, 8, -1), head = V(0, 4, 0), RH = V(0.62, 0.42, -0.94), LH = V(-0.66, 0.32, -1.2) }),
	-- 720-816 · avance: el torso contra las piernas y con retraso
	key(736, { ease = "LINEAR", root = V(0.78, -0.5, -1.85), torso = V(-3, 9, -3), head = V(0, 3, 0), RH = V(0.75, 0.25, -0.9), LH = V(-0.62, 0.42, -1.2) }),
	key(752, { ease = "LINEAR", root = V(0.58, -0.34, -1.3), torso = V(12, 8, 2), head = V(0, 3, 1), RH = V(0.72, 0.42, -1.12), LH = V(-0.8, 0.25, -0.95) }),
	key(768, { ease = "LINEAR", root = V(0.34, -0.5, -0.75), torso = V(2, 9, 3), head = V(0, 3, 0), RH = V(0.62, 0.45, -1), LH = V(-0.78, 0.3, -1) }),
	key(786, { ease = "LINEAR", root = V(0.1, -0.38, -0.2), torso = V(-15, 8, -2), head = V(1, 3, -1), RH = V(0.7, 0.35, -0.8), LH = V(-0.6, 0.45, -1.28) }),
	key(816, { lock = true, ease = "OUT_CUBIC", root = V(0, -0.3, 0.06), torso = V(-5, 8, 0), head = V(1, 4, 0), RH = V(0.55, 0.5, -0.9), LH = V(-0.66, 0.36, -1.18) }),
	-- 816-900 · vuelve a la guardia; el último cuadro es el primero
	key(846, { root = V(0.03, -0.17, -0.03), torso = V(-10, 3, -3), head = V(3, 4, -1), lift = V(0.05, 0, 0), RH = V(0.52, 0.66, -0.82), LH = V(-0.64, 0.46, -1.2) }),
	key(872, { root = V(0.02, -0.24, 0.02), torso = V(-7, 6, -1), head = V(1, 2, 1), lift = V(0.01, 0, 0), RH = V(0.5, 0.58, -0.86), LH = V(-0.6, 0.38, -1.24) }),
	guard(900, { lock = true }),
}

-- Primero la posición inicial { lado, avance, giro }; luego pasos { de, a, lado, avance, giro, alto, ease }.
local feet = {
	L = {
		{ -0.6, 0.5, 8 },
		{ 86, 93, -0.6, 1, 6, 0.16, "LINEAR" },
		{ 126, 129, -0.6, 1, -14, 0.02, "LINEAR" },
		{ 176, 196, -0.58, 0.45, 8, 0.22 },
		{ 243, 249, -0.72, 0.95, 24, 0.18, "LINEAR" },
		{ 271, 284, -1.5, 1.45, 24, 0.06 }, -- abre la base para hundirse
		{ 286, 309, 1.65, 1.1, 4, 0.2 },
		{ 318, 340, 2.15, 1.1, 8, 0.02, "OUT_CUBIC" },
		{ 389, 390, 2.05, 1.05, 8, 0, "STEP" },
		{ 450, 468, 1.3, -0.3, 0, 0.3 },
		{ 484, 502, 0.4, -0.95, -6, 0.05 },
		{ 552, 555, -0.45, 1.42, 24, 0.45, "LINEAR" },
		{ 613, 630, -0.1, 0.85, 14, 0.4 },
		{ 654, 682, 0.35, -1.8, 8, 0.28 },
		{ 750, 782, -0.6, 0.5, 8, 0.42 },
	},
	R = {
		{ 0.62, -0.5, -32 },
		{ 90, 93, 0.62, -0.5, -12, 0.02, "LINEAR" },
		{ 96, 110, 0.62, 0, -20, 0.05, "OUT_CUBIC" },
		{ 156, 176, 0.68, -0.72, -36, 0.2 },
		{ 246, 249, 0.68, -0.72, -8, 0.02, "LINEAR" },
		{ 253, 270, 0.72, -0.1, 0, 0.03, "OUT_QUINT" },
		{ 271, 284, 1.7, 1.3, -26, 0.06 },
		{ 288, 304, 3.1, 0.2, -24, 0.2 },
		{ 318, 340, 3.6, 0.2, -24, 0.02, "OUT_CUBIC" },
		{ 360, 378, 3.35, 1.1, -6, 0.2 },
		{ 389, 390, 3.35, -0.1, -36, 0, "STEP" },
		{ 469, 487, 2.1, -1.75, -38, 0.3 },
		{ 498, 514, 2.45, -2.2, -58, 0.06 },
		{ 552, 555, 2.2, 1.47, -24, 0.3, "LINEAR" },
		{ 626, 656, 1.5, -1.5, -36, 0.46 },
		{ 690, 706, 1.5, -2.85, -36, 0.16 }, -- acomodo corto, con rebote
		{ 722, 750, 1.05, -0.95, -14, 0.42 },
		{ 784, 812, 0.62, -0.5, -32, 0.26 },
	},
}

-- Vibración contenida de la carga: ±2 grados, un lado cada dos cuadros, apretando poco a poco.
local function extra(f, p)
	if f > 510 and f < 552 then
		local grow = math.min((f - 510) / 20, 1)
		local shake = (if (f // 2) % 2 == 0 then 1 else -1) * 2 * grow
		p.torso += V(shake, shake * 0.3, 0)
	elseif f > 246 and f < 250 then -- el barrido va por fuera, no a través del cuerpo
		if f == 249 then p.RH = V(1.95, 0.4, -0.95) end
	elseif f == 553 or f == 554 then -- se levanta lo justo para que las piernas pasen y cae de golpe
		p.root = V(p.root.X, if f == 553 then -0.6 else -0.75, p.root.Z)
	elseif f == 555 then -- el remate pasa por encima de la cabeza
		p.RH = V(1, 1.15, -1.3)
	end
end

local marks = {}
local function mark(f, name, value) table.insert(marks, { f = f, name = name, value = value }) end
-- golpe, silbido, empieza el daño, contacto, acaba el daño, sacudida
for _, hit in {
	{ "Golpe1_Directo", 90, 92, 93, 97, 0.35 }, { "Golpe2_Gancho", 126, 128, 129, 134, 0.55 },
	{ "Golpe3_Barrido", 246, 248, 250, 254, 0.6 }, { "Golpe4_Remate", 552, 555, 556, 562, 1 },
} do
	local name, from, on, land, off, shake = table.unpack(hit)
	mark(from, "SFX", name .. ":Silbido")
	mark(on, "HitboxOn", name)
	mark(land, "SFX", name .. ":Impacto")
	mark(land, "CameraShake", tostring(shake))
	mark(off, "HitboxOff", name)
end
mark(284, "SFX", "Esquiva:Impulso")
mark(318, "SFX", "Esquiva:Derrape")
mark(390, "SFX", "Finta:Corte")
for _, f in { 750, 782, 812 } do mark(f, "SFX", "Paso") end

local HOLDS = { { 93, 96 }, { 129, 133 }, { 250, 253 }, { 390, 402 }, { 556, 574 } }
local SNAPS = { { 90, 93 }, { 126, 129 }, { 246, 250 }, { 389, 390 }, { 552, 556 } }
local function inside(list, f)
	for _, w in list do if f > w[1] and f <= w[2] then return true end end
	return false
end
local function fast(f) return inside(SNAPS, f) end
local function held(f) return inside(HOLDS, f) end
-- Antes de un cuadro clavado o de un STEP no se mezcla nada, ni aunque el juego vaya a 240 Hz.
local function constant(f) return held(f + 1) or f == 389 end

local rig = process.args[1] or "R15"
local target = process.args[2] or `animaciones/Battlegrounds15_{rig}.rbxm`
local solver = Solver.new(rig, { rows = rows, feet = feet, extra = extra, fast = fast, held = held, last = LAST })
local sequence = Instance.new("KeyframeSequence")
sequence.Name, sequence.Loop, sequence.Priority = "Battlegrounds15", true, Enum.AnimationPriority.Action
local short, bake = {}, {}
for f = 0, LAST do
	local miss = solver.step(f)
	if miss then table.insert(short, `{f} {miss}`) end
	local frame = Instance.new("Keyframe")
	frame.Name, frame.Time = if f == 0 then "Inicio" elseif f == LAST then "Fin" else "Keyframe", f / FPS
	local root = Instance.new("Pose")
	root.Name, root.Weight, root.Parent = "HumanoidRootPart", 0, frame
	local poses, row = { HumanoidRootPart = root }, {}
	for _, m in solver.motors do
		local pose = Instance.new("Pose")
		pose.Name, pose.Weight, pose.CFrame = m.Part1.Name, 1, m.Transform
		if constant(f) then pose.EasingStyle = Enum.PoseEasingStyle.Constant end
		poses[pose.Name] = pose
		table.insert(row, { m.Transform:GetComponents() })
	end
	for _, m in solver.motors do poses[m.Part1.Name].Parent = poses[m.Part0.Name] end
	for _, m in marks do
		if m.f == f then
			local marker = Instance.new("KeyframeMarker")
			marker.Name, marker.Value, marker.Parent = m.name, m.value, frame
		end
	end
	frame.Parent = sequence
	bake[f + 1] = row
end
fs.writeFile(target, roblox.serializeModel({ sequence }))
if process.env.BAKE then -- para tools/anim/blender.py
	local still = {}
	for f = 0, LAST - 1 do if constant(f) then table.insert(still, f) end end
	local joints = {}
	for _, m in solver.motors do
		local s = m.Part1.Size
		table.insert(joints, { name = m.Name, parent = m.Part0.Name, part = m.Part1.Name, c0 = { m.C0:GetComponents() }, c1 = { m.C1:GetComponents() }, size = { s.X, s.Y, s.Z } })
	end
	local notes = {}
	for _, m in marks do table.insert(notes, { name = m.name .. " " .. m.value, t = m.f / FPS }) end
	fs.writeFile(process.env.BAKE, serde.encode("json", { rig = rig, fps = FPS, joints = joints, clips = { { name = "Battlegrounds15", kind = "extra", frames = bake, markers = notes, active = {}, hits = {}, cuts = {}, constant = still } } }))
end
print(`{target}: {LAST + 1} cuadros, {#solver.motors} articulaciones, {#marks} marcadores`)
if #short > 0 then print(`  aviso: una mano o un pie no llega a su sitio en {#short} cuadros: {table.concat(short, ", ")}`) end
