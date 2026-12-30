--!strict
-- Registro de ultis: dos por skin. La primera lleva el id de la skin; la segunda, el id más "II".

local Assets = require(script.Parent.Assets)
local Types = require(script.Parent.Types)

local Ultimates = {}

Ultimates.List = {} :: { [string]: Types.Ultimate }
Ultimates.Range = 14 -- studs: alcance del agarre
Ultimates.Gap = 6 -- separación entre atacante y víctima durante la escena
Ultimates.MaxCharge = 100
Ultimates.ChargePerDamage = 1.6 -- por punto de daño hecho; la mitad si lo recibes

function Ultimates.validate(ult: any): { string }
	local problems = {}
	local function bad(message: string)
		table.insert(problems, message)
	end
	if type(ult) ~= "table" or type(ult.id) ~= "string" then
		return { "la ulti no devuelve una tabla con id" }
	end
	for _, field in { "hits", "attacker", "victim", "shots", "screen", "beats" } do
		if type(ult[field]) ~= "table" then
			bad(`falta {field}`)
			return problems
		end
	end
	for _, who in { "attacker", "victim" } do
		local last = -1
		for i, key in ult[who] do
			if key.t <= last then
				bad(`{who}[{i}]: los tiempos deben crecer`)
			end
			last = key.t
		end
	end
	for i, hit in ult.hits do
		if hit.at >= ult.dur then
			bad(`hits[{i}] cae fuera de la ulti`)
		end
	end
	for i, beat in ult.beats do
		for j, layer in beat.layers do
			if layer.texture and not Assets.Textures[layer.texture] then
				bad(`beats[{i}][{j}]: textura sin registrar {layer.texture}`)
			end
			if layer.kind == "Sound" and not Assets.Sounds[layer.sound] then
				bad(`beats[{i}][{j}]: sonido sin registrar {layer.sound}`)
			end
		end
	end
	return problems
end

for _, module in script:GetChildren() do
	if module:IsA("ModuleScript") then
		local ok, ult = pcall(require, module)
		local problems = if ok then Ultimates.validate(ult) else { tostring(ult) }
		if #problems == 0 then
			Ultimates.List[ult.id] = ult
		else
			warn(`[CombatVFX] ulti {module.Name} ignorada:\n - ` .. table.concat(problems, "\n - "))
		end
	end
end

-- Pasa del reloj de la escena al real: cada hitstop anterior lo retrasa.
function Ultimates.when(ult: Types.Ultimate, t: number): number
	local total = t
	for _, beat in ult.beats do
		if beat.at < t then
			total += (beat.camera and beat.camera.hitstop) or 0
		end
	end
	return total
end

function Ultimates.length(ult: Types.Ultimate): number
	return Ultimates.when(ult, ult.dur)
end

function Ultimates.get(id: any): Types.Ultimate
	return (type(id) == "string" and Ultimates.List[id]) or Ultimates.List.Acero
end

-- slot llega del cliente: cualquier cosa que no sea 2 es la primera.
function Ultimates.forSkin(skinId: any, slot: any): Types.Ultimate
	local second = if slot == 2 and type(skinId) == "string" then Ultimates.List[skinId .. "II"] else nil
	return second or Ultimates.get(skinId)
end

return Ultimates
