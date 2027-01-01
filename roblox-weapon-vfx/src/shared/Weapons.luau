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
	FistThrust = { kind = "line", width = 0.3 },
	FistArc = { kind = "arc", sweep = 130, width = 0.3 },
	ScytheArc = { kind = "arc", sweep = 165, width = 0.3 },
	ScytheThrow = { kind = "line", width = 0.2 },
	BatArc = { kind = "arc", sweep = 150, width = 0.42 },
} :: { [string]: Types.Profile }

local V = Vector3.new
local F = 1 / 60 -- un cuadro a 60 fps

-- RITMO común de los cuatro golpes: todas las armas pegan a la vez y encadenan igual.
-- Para que un arma vaya a su aire, pon en su golpe windup, active, recover y hitstop.
-- hold: pausa al final de la carga (va dentro de windup). Es lo que deja leer el golpe.
local RHYTHM: { { [string]: number } } = {
	{ windup = 8 * F, hold = 2 * F, active = 5 * F, recover = 14 * F, cancel = 17 * F, stun = 38 * F, hitstop = 5 * F },
	{ windup = 8 * F, hold = 2 * F, active = 5 * F, recover = 16 * F, cancel = 18 * F, stun = 41 * F, hitstop = 5 * F },
	{ windup = 9 * F, hold = 3 * F, active = 5 * F, recover = 16 * F, cancel = 19 * F, stun = 43 * F, hitstop = 6 * F },
	{ windup = 10 * F, hold = 4 * F, active = 6 * F, recover = 32 * F, cancel = 34 * F, stun = 60 * F, hitstop = 10 * F },
}
local COMBO_RESET = 1.1 -- sin pegar este tiempo, se vuelve al golpe 1

Weapons.List = {
	Espada = {
		id = "Espada",
		carry = true, -- se ve en la mano mientras dura el combate (si tu juego no pone la suya)
		gait = true, -- carrera propia: arranque, zancada y frenada (ver client/Gait)
		steps = {
			{ profile = "SwordArc", radius = 8, roll = 24, damage = 5, hitboxSize = V(9, 6, 7), hitboxOffset = V(0, 0, -4) },
			{ profile = "SwordArc", radius = 8, roll = 208, damage = 5, hitboxSize = V(9, 6, 7), hitboxOffset = V(0, 0, -4) },
			{ profile = "SwordArc", radius = 8.5, roll = 320, damage = 6, hitboxSize = V(8, 7, 7.5), hitboxOffset = V(0, 0, -4.2) },
			{ profile = "SwordArc", radius = 11, roll = 42, damage = 11, hitboxSize = V(10, 8, 9), hitboxOffset = V(0, 0, -5), finisher = true },
		},
	},
	Hacha = {
		id = "Hacha",
		carry = true,
		gait = true,
		build = "heavy", -- corre con más peso: cadera baja, balanceo ancho y frenada larga
		steps = {
			{ profile = "AxeArc", radius = 8, roll = 48, damage = 8, hitboxSize = V(10, 7, 7), hitboxOffset = V(0, 0, -4) },
			{ profile = "AxeArc", radius = 8, roll = 190, height = -1.9, damage = 8, hitboxSize = V(10, 7, 7), hitboxOffset = V(0, 0, -4) },
			{ profile = "AxeArc", radius = 8.5, roll = 290, damage = 9, hitboxSize = V(8, 9, 7), hitboxOffset = V(0, 1, -4) },
			{ profile = "AxeArc", radius = 10.5, roll = 84, damage = 16, hitboxSize = V(9, 9, 10), hitboxOffset = V(0, 0, -5.5), slam = true, finisher = true },
		},
	},
	Daga = {
		id = "Daga",
		carry = true,
		gait = true,
		build = "light", -- corre tumbado hacia delante, con los brazos atrás
		steps = {
			{ profile = "DaggerArc", radius = 5.6, roll = 30, damage = 3, hitboxSize = V(6, 5, 5), hitboxOffset = V(0, 0, -3) },
			{ profile = "DaggerArc", radius = 5.6, roll = 150, damage = 3, hitboxSize = V(6, 5, 5), hitboxOffset = V(0, 0, -3) },
			{ profile = "DaggerArc", radius = 6, roll = 330, damage = 3, hitboxSize = V(6, 5, 5), hitboxOffset = V(0, 0, -3) },
			{ profile = "DaggerArc", radius = 7.5, roll = 230, damage = 8, hitboxSize = V(7, 6, 7), hitboxOffset = V(0, 0, -4), finisher = true },
		},
	},
	Lanza = {
		id = "Lanza",
		carry = true,
		gait = true,
		build = "long", -- corre con el asta a la cadera, apuntando adelante
		steps = {
			{ profile = "SpearThrust", radius = 11, roll = 0, height = -0.3, damage = 5, hitboxSize = V(4, 5, 11), hitboxOffset = V(0, 0, -6) },
			{ profile = "SpearArc", radius = 9, roll = 186, height = -1.7, damage = 5, hitboxSize = V(14, 6, 9), hitboxOffset = V(0, 0, -4.5) },
			{ profile = "SpearThrust", radius = 11, roll = 90, pitch = 12, height = -0.3, damage = 6, hitboxSize = V(4, 5, 11), hitboxOffset = V(0, 0, -6) },
			{ profile = "SpearThrust", radius = 15, roll = 45, height = -0.5, damage = 12, hitboxSize = V(5, 6, 15), hitboxOffset = V(0, 0, -8), finisher = true },
		},
	},
	Guantes = {
		id = "Guantes",
		carry = true,
		gait = true,
		build = "fists", -- corre con los puños arriba
		steps = { -- izquierda, derecha, izquierda, derecha
			{ profile = "FistThrust", radius = 5.5, roll = 0, height = 0.1, damage = 4, hitboxSize = V(5, 5, 6), hitboxOffset = V(0, 0, -3.2) },
			{ profile = "FistArc", radius = 5, roll = 8, height = 0.1, damage = 5, hitboxSize = V(7, 5, 5.5), hitboxOffset = V(0, 0, -3.2) },
			{ profile = "FistArc", radius = 5, roll = 272, height = -0.2, damage = 5, hitboxSize = V(5, 8, 5.5), hitboxOffset = V(0, 1, -3.2) },
			{ profile = "FistThrust", radius = 8, roll = 45, height = -0.2, damage = 11, hitboxSize = V(6, 7, 8), hitboxOffset = V(0, 0, -4.2), finisher = true },
		},
	},
	["Guadaña"] = {
		id = "Guadaña",
		carry = true,
		gait = true,
		build = "reap", -- corre con el asta al hombro y la cadena colgando
		steps = {
			{ profile = "ScytheArc", radius = 9, roll = 14, height = -0.6, damage = 5, hitboxSize = V(13, 6, 8), hitboxOffset = V(0, 0, -4.2) },
			{ profile = "ScytheArc", radius = 9, roll = 205, height = -0.6, damage = 5, hitboxSize = V(13, 7, 8), hitboxOffset = V(0, 0, -4.2) },
			-- La lanza con la cadena, lo engancha y lo arrastra hasta dejarlo a `pull` studs.
			{ profile = "ScytheThrow", radius = 14, roll = 0, height = 0, damage = 6, pull = 5, hitboxSize = V(5, 6, 14), hitboxOffset = V(0, 0, -7.5) },
			{ profile = "ScytheArc", radius = 11, roll = 88, damage = 13, hitboxSize = V(7, 9, 12), hitboxOffset = V(0, 0, -6.5), slam = true, finisher = true },
		},
	},
	Bate = {
		id = "Bate",
		carry = true,
		gait = true,
		steps = {
			{ profile = "BatArc", radius = 7.5, roll = 10, height = -0.3, damage = 6, hitboxSize = V(9, 6, 7), hitboxOffset = V(0, 0, -4) },
			{ profile = "BatArc", radius = 7.5, roll = 194, height = -0.3, damage = 6, hitboxSize = V(9, 6, 7), hitboxOffset = V(0, 0, -4) },
			{ profile = "BatArc", radius = 8, roll = 296, damage = 7, hitboxSize = V(8, 9, 7), hitboxOffset = V(0, 1, -4) },
			{ profile = "BatArc", radius = 10, roll = 346, height = -0.3, damage = 14, push = 56, hitboxSize = V(10, 8, 9), hitboxOffset = V(0, 0, -5), finisher = true },
		},
	},
} :: any

-- Un golpe sin windup toma el ritmo común. Con tiempos propios, lo que falte se deduce: el
-- aturdimiento cubre hasta el último cuadro activo del golpe siguiente, más 0,1 s de red.
for _, weapon in Weapons.List do
	weapon.comboReset = weapon.comboReset or COMBO_RESET
	for i, step in weapon.steps do
		if not step.windup then
			for key, value in RHYTHM[(i - 1) % #RHYTHM + 1] do
				step[key] = value
			end
		end
	end
	for i, step in weapon.steps do
		local following = weapon.steps[i % #weapon.steps + 1]
		local strike = step.windup + step.active
		step.cancel = step.cancel or strike + step.recover * (if step.finisher then 0.55 else 0.35)
		step.stun = step.stun or if step.finisher then 1 else step.active + step.recover + following.windup + following.active + 0.1
		step.hold = step.hold or step.windup * 0.25
		step.push = step.push or if step.finisher then 42 else 0
	end
end

Weapons.Default = "Espada"

function Weapons.get(id: any): Types.Weapon
	return (type(id) == "string" and (Weapons.List :: any)[id]) or Weapons.List[Weapons.Default]
end

return Weapons
