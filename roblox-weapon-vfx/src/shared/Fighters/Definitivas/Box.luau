--!strict
-- El boxeo de «Cuenta Atrás»: los golpes de Forms con la guardia algo más abierta. El brazo de R6 es de una
-- pieza y, con la mano pegada a la barbilla, el guante entero se le metía en la cara.

local Forms = require(script.Parent.Parent.Parent.Forms)
local Sculpt = require(script.Parent.Parent.Parent.Sculpt)
local V = Vector3.new

local Shapes: { [string]: { load: any, hit: any, follow: any } } = {
	HOOK = {
		load = { hip = -42, chest = -36, lean = -20, bow = -12, tilt = -16, at = V(0.4, -1.1, 0.25), L = V(-0.7, 0, -0.85), R = V(0.85, 0, 0.75), toe = { 0, -55 }, hr = V(1.5, -0.3, 0.35), hl = V(-0.75, -0.4, -1.25) },
		hit = { hip = 38, chest = 38, lean = -16, bow = -8, tilt = 11, at = V(-0.2, -0.95, -1), L = V(-0.75, 0, -1.95), R = V(0.8, 0.4, 0.85), toe = { 8, 5 }, hr = V(0.3, 0.1, -1.95), hl = V(-1, -0.35, -0.75) },
		follow = { hip = 64, chest = 60, lean = -18, bow = -10, tilt = 17, at = V(-0.35, -1, -1.05), L = V(-0.75, 0, -1.95), R = V(0.75, 0.55, 0.65), toe = { 20, 30 }, hr = V(-1.35, -0.5, -1.2), hl = V(-1.05, -0.5, 0.35) },
	},
	BODY = {
		load = { hip = -38, chest = -32, lean = -38, bow = -20, tilt = -22, at = V(0.5, -1.4, 0.15), L = V(-0.85, 0, -0.85), R = V(0.9, 0, 0.65), toe = { 0, -52 }, hr = V(1.15, -1.15, 0.45), hl = V(-0.7, -0.35, -1.25) },
		hit = { hip = 34, chest = 34, lean = -28, bow = -14, tilt = 7, at = V(-0.1, -1.2, -1.05), L = V(-0.8, 0, -1.95), R = V(0.85, 0.35, 0.85), toe = { 8, 0 }, hr = V(0.15, -0.7, -2), hl = V(-1, -0.35, -0.75) },
		follow = { hip = 54, chest = 50, lean = -18, bow = -4, tilt = 13, at = V(-0.25, -0.9, -1.1), L = V(-0.8, 0, -1.95), R = V(0.8, 0.5, 0.7), toe = { 16, 14 }, hr = V(-0.7, -0.55, -1.7), hl = V(-1.05, -0.5, 0.2) },
	},
	SMASH = { -- los dos puños juntos por encima de la cabeza, no dentro de ella
		load = { hip = 0, chest = 0, lean = 30, bow = 34, tilt = 0, at = V(0, 0, 0), L = V(-0.7, 1.15, 1), R = V(0.7, 1.15, 1), hr = V(0.55, 1.75, 0.55), hl = V(-0.55, 1.75, 0.55), look = V(-24, 0, 0) },
		hit = { hip = 0, chest = 0, lean = -44, bow = -38, tilt = 0, at = V(0, -1.15, -0.4), L = V(-1.2, 0, -1), R = V(1.2, 0, -1), toe = { 28, -28 }, hr = V(0.4, -1.55, -0.9), hl = V(-0.4, -1.55, -0.9), look = V(2, 0, 0) },
		follow = { hip = 0, chest = 0, lean = -52, bow = -38, tilt = 0, at = V(0, -1.3, -0.35), L = V(-1.2, 0, -1), R = V(1.2, 0, -1), toe = { 32, -32 }, hr = V(0.5, -1.5, -0.9), hl = V(-0.5, -1.5, -0.9), look = V(12, 0, 0) },
	},
}

local Right: { [string]: Forms.Blow }, Left: { [string]: Forms.Blow } = {}, {}
for name, shape in Shapes do
	Right[name] = { load = Sculpt.pose(shape.load), hit = Sculpt.pose(shape.hit), follow = Sculpt.pose(shape.follow) }
	Left[name] = { load = Sculpt.pose(Sculpt.mirror(shape.load)), hit = Sculpt.pose(Sculpt.mirror(shape.hit)), follow = Sculpt.pose(Sculpt.mirror(shape.follow)) }
end

return { Right = Right, Left = Left }
