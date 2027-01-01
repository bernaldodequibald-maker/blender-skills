--!strict
-- Geometría pura (sin instancias). Todas las siluetas miden 1 stud de radio; quien las
-- usa las escala. Adelante es -Z, arriba es +Y.
--
-- Una "cinta" recorre el camino del arma con sección de rombo: así el tajo tiene
-- volumen y no desaparece cuando la cámara lo mira de canto.

local Weapons = require(game:GetService("ReplicatedStorage"):WaitForChild("CombatVFX"):WaitForChild("Weapons"))

export type Geometry = { verts: { Vector3 }, tris: { { number } } }
type Edge = (u: number) -> (number, number, number, number) -- interior, exterior, elevación, grosor
type Ribbon = { u0: number, u1: number, n: number, edge: Edge }

local ShapeMath = {}

local function around(angle: number): Vector3
	return Vector3.new(math.sin(angle), 0, -math.cos(angle))
end

-- Punto del camino del arma. u: 0 inicio, 1 final. v: 0 borde interior, 1 filo.
function ShapeMath.path(profileName: string, u: number, v: number): Vector3
	local profile = Weapons.Profiles[profileName]
	if profile.kind == "line" then
		return Vector3.new(profile.width * (v - 0.5), 0, -(0.12 + 0.88 * u))
	end
	local half = math.rad(profile.sweep or 150) / 2
	return around(half - 2 * half * u) * (1 - profile.width * (1 - v))
end

function ShapeMath.tangent(profileName: string, u: number): Vector3
	local a = ShapeMath.path(profileName, math.max(u - 0.01, 0), 1)
	local b = ShapeMath.path(profileName, math.min(u + 0.01, 1), 1)
	return (b - a).Unit
end

local function newGeometry(): Geometry
	return { verts = {}, tris = {} }
end

-- Añade un triángulo mirando hacia fuera de `inside`.
local function addTri(g: Geometry, a: number, b: number, c: number, inside: Vector3)
	local pa, pb, pc = g.verts[a], g.verts[b], g.verts[c]
	local normal = (pb - pa):Cross(pc - pa)
	if normal.Magnitude < 1e-9 then
		return
	end
	if normal:Dot((pa + pb + pc) / 3 - inside) < 0 then
		b, c = c, b
	end
	table.insert(g.tris, { a, b, c })
end

local function addRibbon(g: Geometry, r: Ribbon, point: (number, number) -> Vector3)
	local previous: number? = nil
	local previousCenter = Vector3.zero
	for i = 0, r.n do
		local u = r.u0 + (r.u1 - r.u0) * i / r.n
		local inner, outer, lift, thick = r.edge(u)
		local up = Vector3.new(0, lift, 0)
		local pi, po = point(u, inner) + up, point(u, outer) + up
		local center = (pi + po) / 2
		local base = #g.verts + 1
		table.insert(g.verts, pi)
		table.insert(g.verts, center + Vector3.new(0, thick, 0))
		table.insert(g.verts, po)
		table.insert(g.verts, center - Vector3.new(0, thick, 0))
		if previous then
			local inside = (center + previousCenter) / 2
			for k = 0, 3 do
				local a, b = previous + k, previous + (k + 1) % 4
				local c, d = base + (k + 1) % 4, base + k
				addTri(g, a, b, c, inside)
				addTri(g, a, c, d, inside)
			end
		end
		if i == 0 or i == r.n then -- tapa
			local other = r.u0 + (r.u1 - r.u0) * 0.5
			local oi, oo, ol = r.edge(other)
			local inside = (point(other, oi) + point(other, oo)) / 2 + Vector3.new(0, ol, 0)
			addTri(g, base, base + 1, base + 2, inside)
			addTri(g, base, base + 2, base + 3, inside)
		end
		previous, previousCenter = base, center
	end
end

local function swell(u: number): number
	return math.max(math.sin(math.pi * math.clamp(u, 0, 1)), 0)
end

-- ESTILOS DE FILO: aquí está la diferencia estructural entre skins.
local Styles = {} :: { [string]: (rng: Random) -> { Ribbon } }

-- Media luna limpia, simétrica.
function Styles.Clean(_: Random): { Ribbon }
	return { { u0 = 0, u1 = 1, n = 28, edge = function(u: number): (number, number, number, number)
		local s = swell(u)
		return 1 - s ^ 0.8, 1, 0, 0.035 * s
	end } }
end

-- Pincelada: cabeza gruesa y afilada, cola que se abre en hebras. Es el tajo del video.
function Styles.Brush(rng: Random): { Ribbon }
	local ribbons: { Ribbon } = {}
	for k = 0, 6 do
		local lane = k / 6
		local u0 = 0.02 + 0.34 * rng:NextNumber(0.1, 1) * (1 - lane * 0.7)
		local fat = rng:NextNumber(0.018, 0.05)
		table.insert(ribbons, { u0 = u0, u1 = 1, n = 22, edge = function(u: number): (number, number, number, number)
			local x = (u - u0) / (1 - u0)
			local s = swell(x ^ 1.7) -- la panza queda cerca de la cabeza
			local c = lane + (0.96 - lane) * u ^ 5
			return c - fat * s, c + fat * s, 0, 0.03 * s
		end })
	end
	return ribbons
end

-- Línea caliente pegada al filo; sobresale del cuerpo para no pelearse en Z con él.
function Styles.Core(_: Random): { Ribbon }
	return { { u0 = 0.03, u1 = 0.97, n = 28, edge = function(u: number): (number, number, number, number)
		local s = swell(u)
		return 1 - 0.38 * s, 1 + 0.03 * s, 0, 0.055 * s
	end } }
end

-- Cristal: pocos segmentos y vértices desplazados, todo aristas rectas.
function Styles.Faceted(rng: Random): { Ribbon }
	local n = 9
	local a: { [number]: number }, b: { [number]: number } = {}, {}
	for i = 0, n do
		a[i], b[i] = rng:NextNumber(0.55, 1.25), rng:NextNumber(-0.1, 0.4)
	end
	return { { u0 = 0, u1 = 1, n = n, edge = function(u: number): (number, number, number, number)
		local i, s = math.round(u * n), swell(u) ^ 0.6
		return 1 - s * a[i], 1 + s * b[i], 0, 0.07 * s
	end } }
end

-- Escarcha: láminas finas paralelas que arrancan y acaban escalonadas.
function Styles.Laminar(rng: Random): { Ribbon }
	local ribbons: { Ribbon } = {}
	for k = 0, 5 do
		local center, thin = k / 5, rng:NextNumber(0.035, 0.085)
		local u0 = 0.04 + (5 - k) * 0.035 + rng:NextNumber(0, 0.06)
		local u1 = 1 - k * 0.03 - rng:NextNumber(0, 0.1)
		local lift = (k % 2 - 0.5) * 0.05
		table.insert(ribbons, { u0 = u0, u1 = u1, n = 18, edge = function(u: number): (number, number, number, number)
			local s = swell((u - u0) / (u1 - u0))
			return center - thin * s, center + thin * s, lift, 0.01 * s
		end })
	end
	return ribbons
end

-- Sombra: jirones con el interior hueco; el tajo parece arrancado del aire.
function Styles.Torn(rng: Random): { Ribbon }
	local ribbons: { Ribbon } = {}
	local function scrap(u0: number, u1: number, v: number, width: number)
		local bend = rng:NextNumber(-0.22, 0.22)
		local wobble: { [number]: number } = {}
		for i = 0, 10 do
			wobble[i] = rng:NextNumber(0.35, 1.3)
		end
		table.insert(ribbons, { u0 = u0, u1 = u1, n = 10, edge = function(u: number): (number, number, number, number)
			local x = (u - u0) / (u1 - u0)
			local s = swell(x ^ 0.6) * wobble[math.clamp(math.round(x * 10), 0, 10)]
			local c = v + bend * (x - 0.5)
			return c - width * s, c + width * s, 0, 0.03 * math.min(s, 1)
		end })
	end
	local u = 0
	while u < 0.86 do -- borde exterior
		local length = rng:NextNumber(0.2, 0.36)
		scrap(u, math.min(u + length, 1), 0.95, 0.15)
		u += length * 0.82
	end
	u = 0.12
	while u < 0.74 do -- borde interior; entre ambos queda el hueco
		local length = rng:NextNumber(0.14, 0.26)
		scrap(u, math.min(u + length, 0.92), 0.12 + 0.3 * math.abs(u - 0.45), 0.09)
		u += length * 1.15
	end
	return ribbons
end

-- Magma: placas de costra separadas por grietas, a distinta altura.
function Styles.Crust(rng: Random): { Ribbon }
	local ribbons: { Ribbon }, plates = {}, 10
	for i = 0, plates - 1 do
		local u0, u1 = i / plates + 0.008, (i + 1) / plates - 0.008
		local inner, outer = rng:NextNumber(0.6, 1), rng:NextNumber(0, 0.22)
		local lift, skew = rng:NextNumber(-0.03, 0.03), rng:NextNumber(-0.12, 0.12)
		table.insert(ribbons, { u0 = u0, u1 = u1, n = 1, edge = function(u: number): (number, number, number, number)
			local s = swell(u) ^ 0.7
			local k = if u < (u0 + u1) / 2 then -skew else skew
			return 1 - s * (inner + k), 1 + s * (outer + k * 0.4), lift, 0.085 * s
		end })
	end
	return ribbons
end

-- FORMAS GENÉRICAS (suelo, impacto, sello)
local function closed(radius: (number) -> (number, number), n: number, thick: number): (Geometry, Random?) -> ()
	return function(g)
		addRibbon(g, { u0 = 0, u1 = 1, n = n, edge = function(u: number): (number, number, number, number)
			local inner, outer = radius(u)
			return inner, outer, 0, thick
		end }, function(u: number, r: number): Vector3
			return around(2 * math.pi * u) * r
		end)
	end
end

local function polygon(sides: number, size: number, band: number, turn: number): (Geometry, Random?) -> ()
	return function(g)
		addRibbon(g, { u0 = 0, u1 = 1, n = sides, edge = function(): (number, number, number, number)
			return size - band, size, 0, 0.012
		end }, function(u: number, r: number): Vector3
			return around(2 * math.pi * u + turn) * r
		end)
	end
end

-- Prisma de siete caras desiguales; con `tip`, el último tercio se cierra en punta.
local FACES = { 1, 0.86, 1.06, 0.9, 1.02, 0.82, 0.97 }
local function prism(g: Geometry, low: number, high: number, tip: Vector3?)
	local n, shoulder = #FACES, if tip then 0.72 else 1
	local inside = Vector3.new(0, 0.4, 0)
	for i = 0, n - 1 do
		local dir = around(i / n * 2 * math.pi) * FACES[i + 1]
		table.insert(g.verts, dir * low)
		table.insert(g.verts, dir * high + Vector3.new(0, shoulder + (if tip then 0.06 * (i % 3) else 0), 0))
	end
	table.insert(g.verts, tip or Vector3.new(0, 1, 0))
	table.insert(g.verts, Vector3.zero)
	for i = 0, n - 1 do
		local a, b = i * 2 + 1, ((i + 1) % n) * 2 + 1
		addTri(g, a, b, b + 1, inside)
		addTri(g, a, b + 1, a + 1, inside)
		addTri(g, a + 1, b + 1, 2 * n + 1, inside)
		addTri(g, a, b, 2 * n + 2, inside)
	end
end

local Generic: { [string]: (Geometry, Random?) -> () } = {
	Ring = function(g, _)
		closed(function(): (number, number) return 0.9, 1 end, 48, 0.012)(g)
	end,
	ThinRing = function(g, _)
		closed(function(): (number, number) return 0.965, 1 end, 48, 0.006)(g)
	end,
	TornRing = function(g, random)
		local rng = random or Random.new(1)
		local n = 60
		local inner: { [number]: number }, outer: { [number]: number } = {}, {}
		for i = 0, n do
			inner[i], outer[i] = rng:NextNumber(0.55, 0.78), rng:NextNumber(0.72, 1)
		end
		inner[n], outer[n] = inner[0], outer[0]
		closed(function(u: number): (number, number)
			local i = math.round(u * n)
			return inner[i], math.max(outer[i], inner[i] + 0.03)
		end, n, 0.012)(g)
	end,
	Polygon3 = polygon(3, 1, 0.12, 0),
	Polygon4 = polygon(4, 1, 0.1, 0),
	Polygon5 = polygon(5, 1, 0.08, 0),
	Polygon6 = polygon(6, 1, 0.07, 0),
	Mandala = function(g, _)
		closed(function(): (number, number) return 0.97, 1 end, 48, 0.006)(g)
		polygon(4, 0.96, 0.05, 0)(g)
		polygon(4, 0.96, 0.05, math.pi / 4)(g)
		closed(function(): (number, number) return 0.6, 0.63 end, 40, 0.006)(g)
		polygon(6, 0.58, 0.04, 0)(g)
		polygon(3, 0.34, 0.05, 0)(g)
		polygon(3, 0.34, 0.05, math.pi)(g)
	end,
	-- Corte recto: lente finísima de -X a +X, 2 de largo.
	Needle = function(g, _)
		addRibbon(g, { u0 = 0, u1 = 1, n = 12, edge = function(u: number): (number, number, number, number)
			local s = swell(u) ^ 1.4
			return -0.022 * s, 0.022 * s, 0, 0.022 * s
		end }, function(u: number, v: number): Vector3
			return Vector3.new(2 * u - 1, 0, v)
		end)
	end,
	-- Pluma: de la raíz (origen) a -Z, largo 1, con el borde de atrás mellado.
	Feather = function(g, _)
		addRibbon(g, { u0 = 0, u1 = 1, n = 26, edge = function(u: number): (number, number, number, number)
			local s = swell(u ^ 0.75) ^ 0.7
			local nick = if u > 0.35 and (u * 3.7) % 1 > 0.86 then 0.6 else 1
			return -0.05 * s, 0.115 * s * nick, 0, 0.014 * s
		end }, function(u: number, v: number): Vector3
			return Vector3.new(v + 0.1 * u * u, 0, -u)
		end)
	end,
	-- Mancha de tinta plana: brazos con gota y salpicaduras sueltas. Radio 1.
	Splat = function(g, random)
		local rng = random or Random.new(1)
		local n, arms = 110, 11
		local reach: { number }, wide: { number } = {}, {}
		for i = 1, arms do
			reach[i], wide[i] = rng:NextNumber(0.5, 1), rng:NextNumber(0.05, 0.13)
		end
		closed(function(u: number): (number, number)
			local r = 0.4 + 0.035 * math.sin(u * 2 * math.pi * 5) + 0.03 * math.sin(u * 2 * math.pi * 3 + 1)
			for i = 1, arms do
				local d = math.abs(((u - i / arms + 0.5) % 1 - 0.5) * 2 * math.pi)
				r = math.max(r, 0.36 + (reach[i] - 0.36) * math.exp(-(d / wide[i]) ^ 2))
			end
			return 0.001, r
		end, n, 0.02)(g)
		for _ = 1, 9 do
			local center = around(rng:NextNumber(0, 2 * math.pi)) * rng:NextNumber(0.66, 1.05)
			local size = rng:NextNumber(0.02, 0.06)
			addRibbon(g, { u0 = 0, u1 = 1, n = 8, edge = function(): (number, number, number, number)
				return 0.001, size, 0, 0.02
			end }, function(u: number, r: number): Vector3
				return center + around(2 * math.pi * u) * r
			end)
		end
	end,
	-- Espiral que se abre: del origen a +Y (alto 1, radio 1 arriba), dos vueltas y media.
	Helix = function(g, _)
		for strand = 0, 1 do
			addRibbon(g, { u0 = 0, u1 = 1, n = 60, edge = function(u: number): (number, number, number, number)
				local s = swell(u) ^ 0.8
				return -0.09 * s, 0.09 * s, 0, 0.02 * s
			end }, function(u: number, v: number): Vector3
				return around((u * 2.5 + strand / 2) * 2 * math.pi) * (0.2 + 0.7 * u + v * 0.7) + Vector3.new(0, u + v * 0.7, 0)
			end)
		end
	end,
	-- Disco lleno y medio disco (hacia +X), de cara a +Y.
	Disc = function(g, _)
		closed(function(): (number, number) return 0.002, 1 end, 48, 0.004)(g)
	end,
	HalfDisc = function(g, _)
		addRibbon(g, { u0 = 0, u1 = 1, n = 32, edge = function(): (number, number, number, number)
			return 0.002, 1, 0, 0.004
		end }, function(u: number, r: number): Vector3
			return around(math.pi * u) * r
		end)
	end,
	-- Monolito en dos piezas: fuste y remate con la punta torcida. Base en el origen, alto 1, radio 1.
	Column = function(g, _)
		prism(g, 1, 0.94, nil)
	end,
	Obelisk = function(g, _)
		prism(g, 0.94, 0.66, Vector3.new(0.16, 1, -0.1))
	end,
	-- Eslabón: anillo alargado en Y, alto 2 y ancho 1.
	Link = function(g, _)
		addRibbon(g, { u0 = 0, u1 = 1, n = 16, edge = function(): (number, number, number, number)
			return 0.6, 1, 0, 0.16
		end }, function(u: number, r: number): Vector3
			local a = u * 2 * math.pi
			return Vector3.new(math.sin(a) * (r - 0.5), math.cos(a) * (0.5 + r * 0.5), 0)
		end)
	end,
	-- Cristal de 5 caras con punta descentrada. Base en el origen, altura 1.
	Spike = function(g, random)
		local rng = random or Random.new(1)
		local tip = Vector3.new(rng:NextNumber(-0.05, 0.05), 1, rng:NextNumber(-0.05, 0.05))
		local inside = Vector3.new(0, 0.35, 0)
		for i = 0, 4 do
			local dir = around(i / 5 * 2 * math.pi) * rng:NextNumber(0.8, 1.15)
			table.insert(g.verts, dir * 0.13)
			table.insert(g.verts, dir * 0.18 + Vector3.new(0, rng:NextNumber(0.55, 0.72), 0))
		end
		table.insert(g.verts, tip)
		table.insert(g.verts, Vector3.zero)
		for i = 0, 4 do
			local a, b = i * 2 + 1, ((i + 1) % 5) * 2 + 1
			addTri(g, a, b, b + 1, inside)
			addTri(g, a, b + 1, a + 1, inside)
			addTri(g, a + 1, b + 1, 11, inside)
			addTri(g, a, b, 12, inside)
		end
	end,
}

function ShapeMath.isStyle(name: string): boolean
	return Styles[name] ~= nil
end

function ShapeMath.exists(name: string): boolean
	return Styles[name] ~= nil or Generic[name] ~= nil
end

-- `variant` da siluetas distintas del mismo estilo (el golpe 1 no calca al 2).
function ShapeMath.build(name: string, profileName: string?, variant: number): Geometry
	local g = newGeometry()
	local rng = Random.new(variant * 97 + #name)
	local style = Styles[name]
	if style then
		assert(profileName, "un estilo de filo necesita perfil")
		for _, ribbon in style(rng) do
			addRibbon(g, ribbon, function(u: number, v: number): Vector3
				return ShapeMath.path(profileName, u, v)
			end)
		end
	else
		Generic[name](g, rng)
	end
	return g
end

return ShapeMath
