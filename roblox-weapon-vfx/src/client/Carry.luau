--!strict
-- La espada en la mano durante el combate normal (las armas con `carry` en shared/Weapons). Aparece con
-- el primer golpe y se guarda cuando el combate se enfría. Si el personaje ya lleva un Tool o una pieza
-- con TrailTip manda la de tu juego y aquí no se dibuja nada.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("CombatVFX")
local Skins = require(Shared:WaitForChild("Skins"))
local Weapons = require(Shared:WaitForChild("Weapons"))
local Arms = require(script.Parent.Arms)

local Carry = {
	aim = nil :: ((Model) -> (Vector3?, number, Vector3?, number))?, -- hacia dónde apunta la animación (MotionController.blade)
	cool = 5, -- segundos sin pegar hasta guardarla
}

type Held = { set: Arms.Set, weapon: string, skin: string, left: number, clock: number }
local held: { [Model]: Held } = {}

local function drop(model: Model)
	local it = held[model]
	if it then
		held[model] = nil
		Arms.drop(it.set)
	end
end

-- Saca el arma, o la mantiene fuera si ya lo estaba.
function Carry.draw(model: Model, weaponId: string, skinId: string)
	if not Weapons.get(weaponId).carry or model:GetAttribute("InUltimate") then
		drop(model)
		return
	end
	local it = held[model]
	if it and (it.weapon ~= weaponId or it.skin ~= skinId) then
		drop(model)
		it = nil
	end
	if it then
		it.left = Carry.cool
		return
	end
	local set = Arms.take(model, weaponId, Skins.get(skinId, weaponId).glow, nil, true)
	if set and #set.arms > 0 then
		held[model] = { set = set, weapon = weaponId, skin = skinId, left = Carry.cool, clock = 0 }
		Arms.update(set, 0, CFrame.new())
	end
end

function Carry.armed(model: Model): boolean
	return held[model] ~= nil
end

-- Guarda y punta del arma, para la estela.
function Carry.edge(model: Model): (Attachment?, Attachment?)
	local it = held[model]
	if it then
		return Arms.edge(it.set)
	end
	return nil, nil
end

function Carry.chain(model: Model): { BasePart }
	local it = held[model]
	return if it then Arms.chain(it.set) else {}
end

Carry.drop = drop

-- Las manos ya están en su sitio: el arma se coloca justo antes de dibujar.
RunService:BindToRenderStep("CombatVFX_Carry", Enum.RenderPriority.Last.Value - 1, function(dt: number)
	for model, it in table.clone(held) do
		it.left -= dt
		it.clock += dt
		if it.left <= 0 or not model.Parent or model:GetAttribute("InUltimate") then
			drop(model)
		else
			local way, power, spot, loose = nil, 0, nil, 0
			local aim = Carry.aim
			if aim then
				way, power, spot, loose = aim(model)
			end
			Arms.update(it.set, it.clock, CFrame.new(), way, power, spot, loose)
		end
	end
end)

return Carry
