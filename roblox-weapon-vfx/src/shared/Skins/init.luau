--!strict
-- Registro de skins. Para añadir una: crea un ModuleScript hijo que devuelva un
-- Types.Skin. No hay que tocar ningún otro archivo.

local Assets = require(script.Parent.Assets)
local Types = require(script.Parent.Types)

local Skins = {}

Skins.Default = "Acero"
Skins.List = {} :: { [string]: Types.Skin }

local KINDS = {
	Mesh = true, Flurry = true, Cuts = true, Shards = true, Detonate = true, Emit = true, Beam = true, Trail = true, Slash = true, Ghost = true,
	Crater = true, Cracks = true, Spikes = true, Debris = true, Decal = true, Light = true, Sound = true,
}
local PHASES = { "anticipation", "slash", "impact", "ground", "linger", "climax" }

-- Falla pronto y con un mensaje útil en vez de romperse a mitad de un combo.
function Skins.validate(skin: any): { string }
	local problems = {}
	local function bad(message: string)
		table.insert(problems, message)
	end
	if type(skin) ~= "table" or type(skin.id) ~= "string" then
		return { "la skin no devuelve una tabla con id" }
	end
	for _, phase in PHASES do
		local layers = skin.phases and skin.phases[phase]
		if phase == "climax" and layers == nil then
			continue -- opcional
		end
		if type(layers) ~= "table" then
			bad(`falta la fase {phase}`)
			continue
		end
		for i, layer in layers do
			local where = `{phase}[{i}]`
			if not KINDS[layer.kind] then
				bad(`{where}: kind desconocido {layer.kind}`)
			end
			if layer.texture and not Assets.Textures[layer.texture] then
				bad(`{where}: textura sin registrar {layer.texture}`)
			end
			if layer.kind == "Sound" and not Assets.Sounds[layer.sound] then
				bad(`{where}: sonido sin registrar {layer.sound}`)
			end
			if layer.kind == "Mesh" and not layer.shape then
				bad(`{where}: Mesh sin shape`)
			end
		end
	end
	for _, name in { "light", "finisher" } do
		if type(skin.camera) ~= "table" or type(skin.camera[name]) ~= "table" then
			bad(`falta camera.{name}`)
		end
	end
	for weaponId, change in skin.weapons or {} do
		local whole = table.clone(skin)
		whole.weapons = nil
		for key, value in change do
			whole[key] = value
		end
		for _, problem in Skins.validate(whole) do
			bad(`{weaponId}: {problem}`)
		end
	end
	return problems
end

for _, module in script:GetChildren() do
	if module:IsA("ModuleScript") then
		local ok, skin = pcall(require, module)
		local problems = if ok then Skins.validate(skin) else { tostring(skin) }
		if #problems == 0 then
			Skins.List[skin.id] = skin
		else
			warn(`[CombatVFX] skin {module.Name} ignorada:\n - ` .. table.concat(problems, "\n - "))
		end
	end
end

local mixed: { [string]: Types.Skin } = {}

-- Con arma, la skin trae ya lo que cambie para ella (skin.weapons).
function Skins.get(id: any, weaponId: string?): Types.Skin
	local skin = (type(id) == "string" and Skins.List[id]) or Skins.List[Skins.Default]
	local change = weaponId and skin.weapons and skin.weapons[weaponId]
	if not change then
		return skin
	end
	local key = `{skin.id}/{weaponId}`
	local known = mixed[key]
	if not known then
		known = table.clone(skin)
		for name, value in change do
			(known :: any)[name] = value
		end
		mixed[key] = known
	end
	return known
end

return Skins
