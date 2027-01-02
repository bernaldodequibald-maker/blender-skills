--!strict
-- Aviso de las ultis: TelegraphOn pone un disco rojo bajo la víctima y TelegraphOff lo quita. Corre en
-- el reloj de la escena: si se cancela, se va con ella. Si la ulti pega antes de su
-- primer TelegraphOn, o no tiene ninguno, avisa también desde el principio hasta ese golpe.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage:WaitForChild("CombatVFX"):WaitForChild("Types"))
local Timeline = require(script.Parent.Timeline)
local World = require(script.Parent.World)

local Telegraph = {}

Telegraph.Color = Color3.fromRGB(255, 40, 40)
Telegraph.Radius = 5
local THICK, LIFT = 0.1, 0.08 -- separado del suelo para que no parpadee

type Window = { on: number, off: number }

function Telegraph.windows(spec: Types.Ultimate): { Window }
	local found: { Window } = {}
	for _, mark in spec.marks or {} do
		local last = found[#found]
		if mark.name == "TelegraphOn" then
			table.insert(found, { on = mark.at, off = math.huge })
		elseif mark.name == "TelegraphOff" and last then
			last.off = mark.at
		end
	end
	local first = spec.hits[1]
	if first and first.at > 0.15 and (not found[1] or found[1].on > first.at) then
		table.insert(found, 1, { on = 0.05, off = first.at })
	end
	return found
end

function Telegraph.play(tl: Timeline.Timeline, spec: Types.Ultimate, where: () -> Vector3)
	for _, window in Telegraph.windows(spec) do
		tl:at(window.on, function()
			local floor = World.ground(where() + Vector3.new(0, 1, 0), 40)
			local long = math.min(window.off, spec.dur) - tl.clock
			if not floor or long <= 0 then
				return
			end
			local disc = Instance.new("Part")
			disc.Name = "Telegraph"
			disc.Shape = Enum.PartType.Cylinder
			disc.Material = Enum.Material.Neon
			disc.Color = Telegraph.Color
			disc.Transparency = 1
			World.setup(disc)
			local face = World.align(floor.position + floor.normal * LIFT, floor.normal, Vector3.zAxis) * CFrame.Angles(0, 0, math.pi / 2)
			tl:clip(long, function(alpha: number, t: number): boolean?
				local grown = 1 - (1 - math.min(t / 0.15, 1)) ^ 3
				local wide = Telegraph.Radius * 2 * grown
				disc.Size = Vector3.new(THICK, math.max(wide, 0.1), math.max(wide, 0.1))
				disc.CFrame = face
				disc.Transparency = 0.7 - 0.3 * alpha -- más fuerte cuanto más cerca está el golpe
				return nil
			end, function()
				disc:Destroy()
			end)
		end)
	end
end

return Telegraph
