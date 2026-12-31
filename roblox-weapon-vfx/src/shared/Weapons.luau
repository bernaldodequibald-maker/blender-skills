--!strict
-- El ARMA decide movimiento, tiempos y alcance. La SKIN decide la gramática visual.
-- roll: 0 = corte horizontal de derecha a izquierda, 180 = de izquierda a derecha,
--       90 = vertical de arriba abajo, 270 = vertical ascendente.

local Types = require(script.Parent.Types)

local Weapons = {}

-- Siluetas normalizadas a radio 1. Los nombres se usan en MESH_<Estilo>_<Perfil>.
Weapons.Profiles = {
	SwordArc = { kind = "arc", sweep = 150, width = 0.34 },
	AxeArc = { kind = "arc", sweep = 125, width = 0.5 },
	DaggerArc = { kind = "arc", sweep = 100, width = 0.26 },
	SpearArc = { kind = "arc", sweep = 170, width = 0.2 },
	SpearThrust = { kind = "line", width = 0.36 },
} :: { [string]: Types.Profile }

local V = Vector3.new
local F = 1 / 60 -- un cuadro a 60 fps

Weapons.List = {
	Espada = {
		id = "Espada",
		comboReset = 1.1,
		steps = {
			{ profile = "SwordArc", radius = 8, roll = 24, windup = 8 * F, active = 5 * F, recover = 14 * F, cancel = 17 * F, stun = 38 * F, damage = 5, hitstop = 3 * F, hitboxSize = V(9, 6, 7), hitboxOffset = V(0, 0, -4) },
			{ profile = "SwordArc", radius = 8, roll = 208, windup = 8 * F, active = 5 * F, recover = 16 * F, cancel = 18 * F, stun = 41 * F, damage = 5, hitstop = 3 * F, hitboxSize = V(9, 6, 7), hitboxOffset = V(0, 0, -4) },
			{ profile = "SwordArc", radius = 8.5, roll = 320, windup = 9 * F, active = 5 * F, recover = 16 * F, cancel = 19 * F, stun = 43 * F, damage = 6, hitstop = 4 * F, hitboxSize = V(8, 7, 7.5), hitboxOffset = V(0, 0, -4.2) },
			{ profile = "SwordArc", radius = 11, roll = 42, windup = 10 * F, active = 6 * F, recover = 32 * F, cancel = 34 * F, stun = 60 * F, damage = 11, hitstop = 8 * F, hitboxSize = V(10, 8, 9), hitboxOffset = V(0, 0, -5), finisher = true },
		},
	},
	Hacha = {
		id = "Hacha",
		comboReset = 1.4,
		steps = {
			{ profile = "AxeArc", radius = 8, roll = 35, windup = 0.17, active = 0.14, recover = 0.24, damage = 8, hitstop = 0.08, hitboxSize = V(10, 7, 7), hitboxOffset = V(0, 0, -4) },
			{ profile = "AxeArc", radius = 8, roll = 200, windup = 0.16, active = 0.14, recover = 0.24, damage = 8, hitstop = 0.08, hitboxSize = V(10, 7, 7), hitboxOffset = V(0, 0, -4) },
			{ profile = "AxeArc", radius = 8.5, roll = 245, windup = 0.17, active = 0.14, recover = 0.26, damage = 9, hitstop = 0.09, hitboxSize = V(8, 9, 7), hitboxOffset = V(0, 1, -4) },
			{ profile = "AxeArc", radius = 10.5, roll = 66, windup = 0.28, active = 0.12, recover = 0.6, damage = 16, hitstop = 0.16, hitboxSize = V(9, 9, 10), hitboxOffset = V(0, 0, -5.5), slam = true, finisher = true },
		},
	},
	Daga = {
		id = "Daga",
		comboReset = 0.9,
		steps = {
			{ profile = "DaggerArc", radius = 5.6, roll = 30, windup = 0.06, active = 0.08, recover = 0.09, damage = 3, hitstop = 0.03, hitboxSize = V(6, 5, 5), hitboxOffset = V(0, 0, -3) },
			{ profile = "DaggerArc", radius = 5.6, roll = 150, windup = 0.05, active = 0.08, recover = 0.09, damage = 3, hitstop = 0.03, hitboxSize = V(6, 5, 5), hitboxOffset = V(0, 0, -3) },
			{ profile = "DaggerArc", radius = 6, roll = 330, windup = 0.05, active = 0.08, recover = 0.1, damage = 3, hitstop = 0.035, hitboxSize = V(6, 5, 5), hitboxOffset = V(0, 0, -3) },
			{ profile = "DaggerArc", radius = 7.5, roll = 230, windup = 0.12, active = 0.09, recover = 0.32, damage = 8, hitstop = 0.09, hitboxSize = V(7, 6, 7), hitboxOffset = V(0, 0, -4), finisher = true },
		},
	},
	Lanza = {
		id = "Lanza",
		comboReset = 1.2,
		steps = {
			{ profile = "SpearThrust", radius = 11, roll = 0, windup = 0.12, active = 0.09, recover = 0.18, damage = 5, hitstop = 0.05, hitboxSize = V(4, 5, 11), hitboxOffset = V(0, 0, -6) },
			{ profile = "SpearArc", radius = 9, roll = 190, windup = 0.13, active = 0.14, recover = 0.2, damage = 5, hitstop = 0.05, hitboxSize = V(14, 6, 9), hitboxOffset = V(0, 0, -4.5) },
			{ profile = "SpearThrust", radius = 11, roll = 90, windup = 0.11, active = 0.09, recover = 0.2, damage = 6, hitstop = 0.06, hitboxSize = V(4, 5, 11), hitboxOffset = V(0, 0, -6) },
			{ profile = "SpearThrust", radius = 15, roll = 45, windup = 0.22, active = 0.1, recover = 0.5, damage = 12, hitstop = 0.12, hitboxSize = V(5, 6, 15), hitboxOffset = V(0, 0, -8), finisher = true },
		},
	},
} :: any

-- Lo que falte se deduce: el aturdimiento cubre hasta el último cuadro activo del golpe
-- siguiente, más 0,1 s de margen de red. Así cualquier arma encadena los cuatro golpes.
for _, weapon in Weapons.List do
	for i, step in weapon.steps do
		local following = weapon.steps[i % #weapon.steps + 1]
		local strike = step.windup + step.active
		step.cancel = step.cancel or strike + step.recover * (if step.finisher then 0.55 else 0.35)
		step.stun = step.stun or if step.finisher then 1 else step.active + step.recover + following.windup + following.active + 0.1
		step.push = step.push or if step.finisher then 42 else 0
	end
end

Weapons.Default = "Espada"

function Weapons.get(id: any): Types.Weapon
	return (type(id) == "string" and (Weapons.List :: any)[id]) or Weapons.List[Weapons.Default]
end

return Weapons
