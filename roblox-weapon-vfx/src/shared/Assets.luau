--!strict
-- ÚNICO lugar donde pegas IDs. Con id = "" se usa `fallback` (contenido incluido en
-- Roblox) y todo sigue funcionando, con menos personalidad.
-- flipbook = true: la hoja es 4x4 de 1024x1024; el fallback se trata como imagen suelta.

export type Texture = { id: string, fallback: string?, flipbook: boolean?, grid: number? }
export type SoundDef = { id: string, fallback: string? }

local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local FIRE = "rbxasset://textures/particles/fire_main.dds"
local SLASH = "rbxasset://sounds/swordslash.wav"
local LUNGE = "rbxasset://sounds/swordlunge.wav"
local UNSHEATH = "rbxasset://sounds/unsheath.wav"
local THUD = "rbxasset://sounds/collide.wav"

local Assets = {}

Assets.Textures = {
	TX_Impact_Spiky = { id = "", fallback = SPARK },
	TX_Flare4 = { id = "", fallback = SPARK },
	TX_Glow = { id = "", fallback = SPARK },
	TX_Shard = { id = "", fallback = SPARK },
	TX_Wisp = { id = "", fallback = SMOKE },
	TX_Tear = { id = "", fallback = SMOKE },
	TX_Ember = { id = "", fallback = SPARK },
	TX_Square = { id = "", fallback = SPARK },
	TX_Streak = { id = "" }, -- tira vertical para Beam/Trail; sin id = banda lisa
	TX_Smoke_4x4 = { id = "", fallback = SMOKE, flipbook = true },
	TX_Slash_4x4 = { id = "", flipbook = true }, -- sin id la ráfaga usa solo mallas
	TX_Burst_4x4 = { id = "", flipbook = true },
	TX_Ink_4x4 = { id = "", fallback = SMOKE, flipbook = true }, -- mancha de tinta (Ibis)
	TX_InkCloud_4x4 = { id = "", fallback = SMOKE, flipbook = true }, -- tinta que se arremolina
	TX_Crane_2x2 = { id = "", flipbook = true, grid = 2 }, -- grulla de los remates; sin id no sale
	TX_Stroke = { id = "" }, -- pincelada entera para Slash; sin id, banda lisa con halo
	TX_Feather = { id = "" }, -- pluma de las alas; sin id, plumas de malla
	TX_Splat = { id = "" }, -- charco; sin id, mancha de malla
	TX_Enso = { id = "" }, -- círculo de pincel; sin id, anillo de malla
	TX_ShockRing = { id = "" }, -- sin id la soltada usa una malla (ver Beats.release)
	TX_WindArc = { id = "" },
	TX_Fog_4x4 = { id = "", fallback = SMOKE, flipbook = true },
	TX_Dust_4x4 = { id = "", fallback = SMOKE, flipbook = true },
	TX_Fire_4x4 = { id = "", fallback = FIRE, flipbook = true },
	TX_SpeedLines = { id = "" }, -- pantalla de las ultis
	TX_Decal_Frost = { id = "" }, -- sin id se omite el decal
	TX_Decal_Scorch = { id = "" },
	TX_Decal_Cut = { id = "" },
} :: { [string]: Texture }

Assets.Sounds = {
	SFX_Swing = { id = "", fallback = SLASH },
	SFX_Swing_Heavy = { id = "", fallback = LUNGE },
	SFX_Espada_Corte = { id = "", fallback = SLASH }, -- silbido fino de la hoja
	SFX_Espada_Remate = { id = "", fallback = LUNGE },
	SFX_Espada_Acero = { id = "", fallback = UNSHEATH }, -- el metal que canta al morder
	SFX_Hacha_Corte = { id = "", fallback = LUNGE }, -- aire pesado
	SFX_Hacha_Golpe = { id = "", fallback = THUD }, -- hierro contra cuerpo
	SFX_Hacha_Tierra = { id = "", fallback = THUD }, -- la losa que se parte
	SFX_Daga_Corte = { id = "", fallback = SLASH }, -- silbido corto
	SFX_Daga_Filo = { id = "", fallback = UNSHEATH }, -- roce fino del filo
	SFX_Lanza_Punta = { id = "", fallback = LUNGE }, -- estocada: aire que se abre
	SFX_Lanza_Asta = { id = "", fallback = SLASH }, -- barrido del asta
	SFX_Guante_Aire = { id = "", fallback = SLASH }, -- el puño que corta el aire
	SFX_Guante_Golpe = { id = "", fallback = THUD }, -- cuero contra cuerpo
	SFX_Guadana_Siega = { id = "", fallback = LUNGE }, -- hoja larga y grave
	SFX_Guadana_Cadena = { id = "", fallback = UNSHEATH }, -- eslabones que corren
	SFX_Bate_Aire = { id = "", fallback = LUNGE },
	SFX_Bate_Crac = { id = "", fallback = THUD }, -- madera seca
	SFX_Bate_Estrella = { id = "", fallback = UNSHEATH }, -- el destello al perderse en el cielo
	SFX_Hit = { id = "", fallback = THUD },
	SFX_Hit_Heavy = { id = "", fallback = THUD },
	SFX_Cristal_Form = { id = "" },
	SFX_Cristal_Shatter = { id = "" },
	SFX_Escarcha_Wind = { id = "" },
	SFX_Escarcha_Freeze = { id = "" },
	SFX_Sombra_Implode = { id = "" },
	SFX_Sombra_Tear = { id = "" },
	SFX_Magma_Burst = { id = "" },
	SFX_Magma_Sizzle = { id = "" },
	SFX_Oro_Chime = { id = "" },
	SFX_Oro_Impact = { id = "" },
} :: { [string]: SoundDef }

-- Un id por golpe del combo. "" = sin animación (el VFX funciona igual).
Assets.Animations = {
	Espada = { "", "", "", "" },
	Hacha = { "", "", "", "" },
	Daga = { "", "", "", "" },
	Lanza = { "", "", "", "" },
	Guantes = { "", "", "", "" },
	["Guadaña"] = { "", "", "", "" },
	Bate = { "", "", "", "" },
} :: { [string]: { string } }

local function normalize(id: string): string
	return if tonumber(id) then "rbxassetid://" .. id else id
end

-- Devuelve (contenido, esFlipbook) o nil si no hay nada que mostrar.
function Assets.texture(name: string): (string?, boolean)
	local def = Assets.Textures[name]
	if not def then
		return nil, false
	end
	if def.id ~= "" then
		return normalize(def.id), def.flipbook == true
	end
	return def.fallback, false
end

function Assets.sound(name: string): string?
	local def = Assets.Sounds[name]
	if not def then
		return nil
	end
	return if def.id ~= "" then normalize(def.id) else def.fallback
end

function Assets.animation(weaponId: string, step: number): string?
	local list = Assets.Animations[weaponId]
	local id = list and list[step]
	return if id and id ~= "" then normalize(id) else nil
end

return Assets
