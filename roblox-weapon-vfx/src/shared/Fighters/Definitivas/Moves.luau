--!strict
-- Los golpes de las definitivas. Aquí el arma va rígida en la mano (es un Tool) y la muñeca gira despacio,
-- así que el arco lo hace el cuerpo: la cadera y el pecho barren más de 100 grados y el brazo acompaña.
-- `hr` y `blade` salen de una búsqueda numérica en R15 y R6 a la vez: en cada pose el arma apunta de verdad
-- adonde se ve, no cruza el propio cuerpo ni el suelo, y de una a otra la muñeca llega a tiempo.

local Forms = require(script.Parent.Parent.Parent.Forms)
local Sculpt = require(script.Parent.Parent.Parent.Sculpt)
local V = Vector3.new

type Stance = { L: Vector3, R: Vector3, toe: { number } }
local RL: Stance = { L = V(-0.65, 0, -1.1), R = V(0.9, 0, 0.95), toe = { -8, -58 } } -- cargado a la derecha
local RH: Stance = { L = V(-0.75, 0, -1.7), R = V(0.85, 0.2, 1), toe = { 6, -22 } }
local RF: Stance = { L = V(-0.75, 0, -1.7), R = V(0.85, 0.3, 0.95), toe = { 12, 0 } }
local LL: Stance = { L = V(-0.8, 0, 0.5), R = V(0.75, 0, -0.75), toe = { 50, 6 } } -- cargado a la izquierda
local LH: Stance = { L = V(-0.8, 0.2, 1), R = V(0.8, 0, -1.55), toe = { 25, 0 } }
local LF: Stance = { L = V(-0.8, 0.3, 0.95), R = V(0.8, 0, -1.55), toe = { 5, -14 } }

local function step(feet: Stance, body: any): any
	body.L, body.R, body.toe = feet.L, feet.R, feet.toe
	return body
end

local Shapes: { [string]: { load: any, mid: any?, hit: any, follow: any } } = {
	-- Espada y daga: la zurda libre, abierta para equilibrar
	SLASH_ONE = {
		load = step(RL, { hip = -46, chest = -38, lean = -14, bow = -8, tilt = -8, at = V(0.35, -0.75, 0.5), hr = V(1.38, -0.35, 1.12), blade = V(0.66, 0.27, 0.70), hl = V(-0.9, -0.2, -1.1) }),
		hit = step(RH, { hip = 24, chest = 20, lean = -14, bow = -10, tilt = 6, at = V(-0.1, -0.8, -0.7), hr = V(0.84, -1.17, -1.59), blade = V(-0.08, 0.01, -1.00), hl = V(-1.5, -0.4, 0.3) }),
		follow = step(RF, { hip = 50, chest = 42, lean = -12, bow = -6, tilt = 10, at = V(-0.25, -0.8, -0.75), hr = V(-1.48, -0.64, -1.41), blade = V(-0.90, 0.31, 0.31), hl = V(-1.5, -0.4, 0.3) }),
	},
	BACK_ONE = {
		load = step(LL, { hip = 46, chest = 38, lean = -14, bow = -10, tilt = 8, at = V(-0.3, -0.75, 0.1), hr = V(-1.05, -0.56, -1.42), blade = V(-0.83, 0.19, 0.53), hl = V(-1.5, -0.4, 0.4) }),
		hit = step(LH, { hip = -14, chest = -16, lean = -14, bow = -8, tilt = -5, at = V(0.15, -0.75, -0.7), hr = V(1.17, -0.47, -0.98), blade = V(-0.05, -0.51, -0.86), hl = V(-1.3, -0.2, -0.9) }),
		follow = step(LF, { hip = -46, chest = -38, lean = -6, bow = 2, tilt = -10, at = V(0.3, -0.7, -0.65), hr = V(1.12, -0.00, 0.60), blade = V(0.72, 0.39, 0.57), hl = V(-1.3, -0.2, -0.9) }),
	},
	RISE_ONE = {
		load = step(RL, { hip = -44, chest = -34, lean = -22, bow = -14, tilt = -10, at = V(0.3, -0.95, 0.35), hr = V(0.44, -1.23, 1.02), blade = V(0.52, -0.06, 0.85), hl = V(-0.9, -0.2, -1.1) }),
		hit = step(RH, { hip = 14, chest = 14, lean = -2, bow = 2, tilt = 5, at = V(-0.05, -0.5, -0.7), hr = V(0.49, -0.38, -1.34), blade = V(-0.16, 0.21, -0.96), hl = V(-1.5, -0.4, 0.3) }),
		follow = step(RF, { hip = 38, chest = 32, lean = 8, bow = 12, tilt = 9, at = V(-0.15, -0.25, -0.7), hr = V(-0.18, 1.08, -0.88), blade = V(-0.20, 0.98, 0.00), hl = V(-1.5, -0.4, 0.3) }),
	},
	CHOP_ONE = {
		load = step(RL, { hip = -12, chest = -10, lean = 10, bow = 16, tilt = -4, at = V(0.1, -0.4, 0.35), hr = V(0.60, 1.44, 0.33), blade = V(-0.00, 0.36, 0.93), hl = V(-0.9, -0.2, -1.1) }),
		hit = step(RH, { hip = 8, chest = 8, lean = -20, bow = -20, tilt = 3, at = V(0, -0.9, -0.75), hr = V(0.23, -0.98, -1.47), blade = V(-0.04, -0.12, -0.99), hl = V(-1.5, -0.4, 0.3) }),
		follow = step(RF, { hip = 12, chest = 10, lean = -24, bow = -24, tilt = 4, at = V(-0.05, -1, -0.8), hr = V(0.60, -1.04, -1.28), blade = V(-0.20, -0.43, -0.88), hl = V(-1.5, -0.4, 0.3) }),
	},
	STAB_ONE = {
		load = step(RL, { hip = -40, chest = -30, lean = -16, bow = -8, tilt = -8, at = V(0.35, -0.9, 0.6), hr = V(1.34, -0.28, 0.09), blade = V(0.13, -0.24, -0.96), hl = V(-0.9, -0.2, -1.1) }),
		mid = step(RL, { hip = -7, chest = -3, lean = -18, bow = -8, tilt = -1, at = V(0.1, -0.93, -0.15), hr = V(1.55, -0.85, -0.95), blade = V(0.02, 0, -1), hl = V(-1.3, -0.3, -0.5) }), -- el asta va recta todo el viaje
		hit = step(RH, { hip = 26, chest = 24, lean = -20, bow = -8, tilt = 6, at = V(-0.15, -0.95, -0.9), hr = V(1.15, 0.11, -2.15), blade = V(0.08, -0.06, -0.99), hl = V(-1.5, -0.4, 0.3) }),
		follow = step(RF, { hip = 36, chest = 30, lean = -22, bow = -8, tilt = 8, at = V(-0.2, -1, -1), hr = V(0.77, -0.24, -2.46), blade = V(0.09, -0.14, -0.99), hl = V(-1.5, -0.4, 0.3) }),
	},
	-- Guantes: el directo final, de pie y a la altura del pecho
	STRAIGHT = {
		load = step(RL, { hip = -46, chest = -38, lean = 2, bow = 4, tilt = -8, at = V(0.1, -0.5, 0.45), hr = V(1.2, -0.25, 1), hl = V(-0.5, 0, -1.3) }),
		hit = step(RH, { hip = 32, chest = 32, lean = -10, bow = -4, tilt = 4, at = V(-0.1, -0.5, -0.75), hr = V(0.55, -0.1, -2.35), hl = V(-0.9, -0.5, 0.2) }),
		follow = step(RF, { hip = 42, chest = 38, lean = -13, bow = -6, tilt = 6, at = V(-0.15, -0.55, -0.9), hr = V(0.35, -0.15, -2.45), hl = V(-0.95, -0.5, 0.3) }),
	},
	-- Hacha y bate
	SLASH_TWO = {
		load = step(RL, { hip = -46, chest = -38, lean = -14, bow = -8, tilt = -8, at = V(0.35, -0.75, 0.5), hr = V(1.25, 0.37, 0.63), blade = V(0.39, 0.63, 0.67), hl = V(0, 0, 0), grip = -0.75 }),
		hit = step(RH, { hip = 24, chest = 20, lean = -14, bow = -10, tilt = 6, at = V(-0.1, -0.8, -0.7), hr = V(0.97, -1.13, -1.58), blade = V(-0.09, 0.05, -0.99), hl = V(0, 0, 0), grip = -0.75 }),
		follow = step(RF, { hip = 50, chest = 42, lean = -12, bow = -6, tilt = 10, at = V(-0.25, -0.8, -0.75), hr = V(-1.53, -0.69, -1.25), blade = V(-0.90, 0.34, 0.26), hl = V(0, 0, 0), grip = -0.75 }),
	},
	BACK_TWO = {
		load = step(LL, { hip = 46, chest = 38, lean = -14, bow = -10, tilt = 8, at = V(-0.3, -0.75, 0.1), hr = V(-1.09, -0.57, -1.37), blade = V(-0.78, 0.25, 0.57), hl = V(0, 0, 0), grip = -0.75 }),
		hit = step(LH, { hip = -14, chest = -16, lean = -14, bow = -8, tilt = -5, at = V(0.15, -0.75, -0.7), hr = V(1.47, -0.46, -0.84), blade = V(0.06, -0.52, -0.85), hl = V(0, 0, 0), grip = -0.75 }),
		follow = step(LF, { hip = -46, chest = -38, lean = -6, bow = 2, tilt = -10, at = V(0.3, -0.7, -0.65), hr = V(1.31, 0.41, 0.34), blade = V(0.45, 0.56, 0.69), hl = V(0, 0, 0), grip = -0.75 }),
	},
	RISE_TWO = {
		load = step(RL, { hip = -44, chest = -34, lean = -22, bow = -14, tilt = -10, at = V(0.3, -0.95, 0.35), hr = V(-0.48, -0.73, 0.64), blade = V(0.25, -0.01, 0.97), hl = V(0, 0, 0), grip = -0.75 }),
		hit = step(RH, { hip = 14, chest = 14, lean = -2, bow = 2, tilt = 5, at = V(-0.05, -0.5, -0.7), hr = V(1.02, -0.80, -1.86), blade = V(-0.05, 0.28, -0.96), hl = V(0, 0, 0), grip = -0.75 }),
		follow = step(RF, { hip = 38, chest = 32, lean = 8, bow = 12, tilt = 9, at = V(-0.15, -0.25, -0.7), hr = V(0.05, 1.18, -1.41), blade = V(-0.22, 0.96, -0.16), hl = V(0, 0, 0), grip = -0.75 }),
	},
	CHOP_TWO = {
		load = step(RL, { hip = -12, chest = -10, lean = 10, bow = 16, tilt = -4, at = V(0.1, -0.4, 0.35), hr = V(0.70, 1.47, 0.29), blade = V(0.03, 0.38, 0.92), hl = V(0, 0, 0), grip = -0.75 }),
		hit = step(RH, { hip = 8, chest = 8, lean = -20, bow = -20, tilt = 3, at = V(0, -0.9, -0.75), hr = V(0.05, -0.88, -1.68), blade = V(-0.04, -0.12, -0.99), hl = V(0, 0, 0), grip = -0.75 }),
		follow = step(RF, { hip = 12, chest = 10, lean = -24, bow = -24, tilt = 4, at = V(-0.05, -1, -0.8), hr = V(-0.01, -1.17, -1.35), blade = V(-0.02, -0.27, -0.96), hl = V(0, 0, 0), grip = -0.75 }),
	},
	-- Lanza y guadaña: el asta pasa por fuera del cuerpo
	SLASH_LONG = {
		load = step(RL, { hip = -46, chest = -38, lean = -14, bow = -8, tilt = -8, at = V(0.35, -0.75, 0.5), hr = V(1.14, 0.33, 0.79), blade = V(0.22, 0.57, 0.79), hl = V(0, 0, 0), grip = 1.1 }),
		hit = step(RH, { hip = 24, chest = 20, lean = -14, bow = -10, tilt = 6, at = V(-0.1, -0.8, -0.7), hr = V(1.17, -1.08, -1.56), blade = V(-0.09, 0.06, -0.99), hl = V(0, 0, 0), grip = 1.1 }),
		follow = step(RF, { hip = 50, chest = 42, lean = -12, bow = -6, tilt = 10, at = V(-0.25, -0.8, -0.75), hr = V(-1.47, -0.69, -1.38), blade = V(-0.91, 0.32, 0.28), hl = V(0, 0, 0), grip = 1.1 }),
	},
	BACK_LONG = {
		load = step(LL, { hip = 46, chest = 38, lean = -14, bow = -10, tilt = 8, at = V(-0.3, -0.75, 0.1), hr = V(-1.05, -0.71, -1.34), blade = V(-0.80, 0.20, 0.57), hl = V(0, 0, 0), grip = 1.1 }),
		hit = step(LH, { hip = -14, chest = -16, lean = -14, bow = -8, tilt = -5, at = V(0.15, -0.75, -0.7), hr = V(1.43, -0.48, -0.88), blade = V(0.05, -0.43, -0.90), hl = V(0, 0, 0), grip = 1.1 }),
		follow = step(LF, { hip = -46, chest = -38, lean = -6, bow = 2, tilt = -10, at = V(0.3, -0.7, -0.65), hr = V(1.21, 0.17, 0.53), blade = V(0.28, 0.58, 0.77), hl = V(0, 0, 0), grip = 1.1 }),
	},
	RISE_LONG = {
		load = step(RL, { hip = -44, chest = -34, lean = -22, bow = -14, tilt = -10, at = V(0.3, -0.95, 0.35), hr = V(-0.29, -0.91, 0.87), blade = V(0.42, -0.12, 0.90), hl = V(0, 0, 0), grip = 1.1 }),
		hit = step(RH, { hip = 14, chest = 14, lean = -2, bow = 2, tilt = 5, at = V(-0.05, -0.5, -0.7), hr = V(1.23, -0.57, -1.49), blade = V(-0.08, 0.08, -0.99), hl = V(0, 0, 0), grip = 1.1 }),
		follow = step(RF, { hip = 38, chest = 32, lean = 8, bow = 12, tilt = 9, at = V(-0.15, -0.25, -0.7), hr = V(0.65, 1.14, -1.21), blade = V(-0.20, 0.96, -0.20), hl = V(0, 0, 0), grip = 1.1 }),
	},
	CHOP_LONG = {
		load = step(RL, { hip = -12, chest = -10, lean = 10, bow = 16, tilt = -4, at = V(0.1, -0.4, 0.35), hr = V(0.91, 1.53, 0.35), blade = V(0.00, 0.39, 0.92), hl = V(0, 0, 0), grip = 1.1 }),
		hit = step(RH, { hip = 8, chest = 8, lean = -20, bow = -20, tilt = 3, at = V(0, -0.9, -0.75), hr = V(1.26, -1.01, -1.31), blade = V(-0.03, -0.39, -0.92), hl = V(0, 0, 0), grip = 1.1 }),
		follow = step(RF, { hip = 12, chest = 10, lean = -24, bow = -24, tilt = 4, at = V(-0.05, -1, -0.8), hr = V(1.11, -1.25, -1.13), blade = V(-0.12, -0.43, -0.89), hl = V(0, 0, 0), grip = 1.1 }),
	},
	STAB_LONG = {
		load = step(RL, { hip = -40, chest = -30, lean = -16, bow = -8, tilt = -8, at = V(0.35, -0.9, 0.6), hr = V(1.27, -1.01, 0.40), blade = V(0.02, -0.01, -1.00), hl = V(0, 0, 0), grip = 1.1 }),
		mid = step(RL, { hip = -7, chest = -3, lean = -18, bow = -8, tilt = -1, at = V(0.1, -0.93, -0.15), hr = V(1.55, -0.85, -0.95), blade = V(0.02, 0, -1), hl = V(0, 0, 0), grip = 1.1 }), -- el asta va recta todo el viaje
		hit = step(RH, { hip = 26, chest = 24, lean = -20, bow = -8, tilt = 6, at = V(-0.15, -0.95, -0.9), hr = V(1.15, 0.16, -2.20), blade = V(0.03, -0.06, -1.00), hl = V(0, 0, 0), grip = 1.1 }),
		follow = step(RF, { hip = 36, chest = 30, lean = -22, bow = -8, tilt = 8, at = V(-0.2, -1, -1), hr = V(0.74, -0.05, -2.38), blade = V(-0.02, -0.03, -1.00), hl = V(0, 0, 0), grip = 1.1 }),
	},
}

local Moves: { [string]: Forms.Blow } = {}
local Air: { [string]: Forms.Blow } = {} -- los mismos, con las piernas recogidas
for name, shape in Shapes do
	local ground: any, air: any = {}, {}
	for phase, pose in shape :: any do
		ground[phase] = Sculpt.pose(pose)
		local up = table.clone(pose)
		up.at = Vector3.zero
		up.L = if phase == "load" then V(-0.5, 1.35, -0.75) else V(-0.55, 1.05, -0.9)
		up.R = if phase == "load" then V(0.55, 0.85, 1.05) else V(0.55, 0.75, 0.8)
		air[phase] = Sculpt.pose(up)
	end
	Moves[name], Air[name] = ground, air
end

-- Guardias y descansos de las armas largas, con el asta por fuera del cuerpo.
local Rest: { [string]: Sculpt.Pose } = {
	HEAVY = Sculpt.pose({ hip = -26, chest = -16, lean = -10, bow = -6, tilt = -5, at = V(0.08, -0.6, 0.1), L = V(-0.7, 0, -0.85), R = V(0.8, 0, 0.75), toe = { 0, -46 }, hl = V(0, 0, 0), hr = V(0.73, -0.7, -1.14), blade = V(-0.3, 0.72, -0.62), grip = -0.75 }),
	HEAVY_SHOULDER = Sculpt.pose({ hip = -20, chest = -10, lean = 2, bow = 4, tilt = 5, at = V(-0.15, -0.25, 0), L = V(-0.7, 0, -0.85), R = V(0.8, 0, 0.75), toe = { 0, -46 }, hl = V(0, 0, 0), hr = V(1.22, 0.12, -0.39), blade = V(0.17, 0.91, 0.38), grip = -0.75 }),
	POLE = Sculpt.pose({ hip = -26, chest = -16, lean = -10, bow = -6, tilt = -5, at = V(0.08, -0.6, 0.1), L = V(-0.7, 0, -0.85), R = V(0.8, 0, 0.75), toe = { 0, -46 }, hl = V(0, 0, 0), hr = V(1.5, -0.3, -0.8), blade = V(0.25, 0.9, -0.2), grip = 1.1 }),
	POLE_SHOULDER = Sculpt.pose({ hip = -20, chest = -10, lean = 2, bow = 4, tilt = 5, at = V(-0.15, -0.25, 0), L = V(-0.7, 0, -0.85), R = V(0.8, 0, 0.75), toe = { 0, -46 }, hl = V(0, 0, 0), hr = V(1.49, -0.02, -0.3), blade = V(0.3, 0.77, 0.56), grip = 1.1 }),
	POLE_LOW = Sculpt.pose({ hip = -26, chest = -16, lean = -10, bow = -6, tilt = -5, at = V(0.08, -0.6, 0.1), L = V(-0.7, 0, -0.85), R = V(0.8, 0, 0.75), toe = { 0, -46 }, hl = V(0, 0, 0), hr = V(1.46, -0.87, -0.51), blade = V(-0.04, 0.01, -1), grip = 1.1 }),
}

return { Ground = Moves, Air = Air, Rest = Rest }
