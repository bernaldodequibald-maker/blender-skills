--!strict
-- Las siluetas de las ultis. Cada golpe son tres que no se parecen: `load` (el cuerpo enroscado
-- hacia el lado contrario), `hit` (la cadera ya pasó y el peso cayó delante) y `follow` (se pasa
-- de largo). Los números están explicados en Sculpt.

local Sculpt = require(script.Parent.Sculpt)

type Pose = Sculpt.Pose
type Shape = Sculpt.Shape
export type Blow = { load: Pose, hit: Pose, follow: Pose }

local V = Vector3.new

local Blows: { [string]: { load: Shape, hit: Shape, follow: Shape } } = {
	-- ARMA ---------------------------------------------------------------------------------
	CLEAVE = { -- tajo horizontal de lado a lado, con el arma escondida detrás de la espalda
		load = { hip = -50, chest = -44, lean = -26, bow = -16, tilt = -14, at = V(0.45, -0.95, 0.75), L = V(-0.7, 0, -1.25), R = V(0.95, 0, 1.15), toe = { -10, -62 }, hr = V(0.7, -0.35, 1.55), hl = V(0.55, -0.1, -1.35), blade = V(-0.75, 0.25, 0.6), look = V(0, 8, 0) },
		hit = { hip = 22, chest = 20, lean = -22, bow = -16, tilt = 8, at = V(-0.2, -1.05, -1.05), L = V(-0.8, 0, -2.3), R = V(0.95, 0.3, 1.15), toe = { 6, -20 }, hr = V(0.5, -0.35, -1.95), hl = V(-1.7, 0.1, 0.55), blade = V(0.25, 0, -1) },
		follow = { hip = 54, chest = 50, lean = -24, bow = -14, tilt = 15, at = V(-0.45, -1.15, -1.2), L = V(-0.8, 0, -2.3), R = V(0.95, 0.42, 1), toe = { 14, 8 }, hr = V(-1.75, 0.15, -0.35), hl = V(-0.75, 0.2, 1.75), blade = V(-0.6, 0.35, 0.75) },
	},
	BACKHAND = { -- vuelve de izquierda a derecha y se abre entero
		load = { hip = 52, chest = 46, lean = -20, bow = -16, tilt = 13, at = V(-0.4, -1, -0.2), L = V(-0.75, 0, -1), R = V(0.75, 0.35, 0.5), toe = { 34, 24 }, hr = V(-1.5, -0.35, -0.2), hl = V(-1.25, -0.4, 0.85), blade = V(-0.5, 0.1, 0.85) },
		hit = { hip = -16, chest = -18, lean = -14, bow = -10, tilt = -6, at = V(0.25, -0.9, -0.9), L = V(-0.8, 0.3, 1), R = V(0.8, 0, -1.9), toe = { 30, 0 }, hr = V(1.1, -0.1, -1.6), hl = V(-1.55, -0.1, -0.5), blade = V(0.45, 0.05, -0.9) },
		follow = { hip = -48, chest = -46, lean = -4, bow = 8, tilt = -15, at = V(0.45, -0.85, -0.8), L = V(-0.8, 0.42, 0.9), R = V(0.8, 0, -1.9), toe = { 5, -16 }, hr = V(1.6, 0.45, 1.15), hl = V(-1.1, 0.35, -1.55), blade = V(0.4, 0.4, 0.85) },
	},
	RISE = { -- del suelo al cielo
		load = { hip = -48, chest = -44, lean = -30, bow = -26, tilt = -16, at = V(0.4, -1.2, 0.25), L = V(-0.75, 0, -0.9), R = V(0.9, 0, 0.75), toe = { -5, -55 }, hr = V(1.35, -1.1, 1.1), hl = V(0.1, -0.7, -1.4), blade = V(0.35, -0.3, 0.9), look = V(12, 0, 0) },
		hit = { hip = 20, chest = 18, lean = 2, bow = 6, tilt = 8, at = V(-0.1, -0.35, -0.9), L = V(-0.7, 0, -1.75), R = V(0.75, 0.45, 0.85), toe = { 8, -10 }, hr = V(0.3, 0.75, -1.65), hl = V(-1.6, -0.55, 0.45), blade = V(0, 0.55, -0.85), look = V(20, 0, 0) },
		follow = { hip = 46, chest = 44, lean = 14, bow = 20, tilt = 13, at = V(-0.2, 0.05, -0.85), L = V(-0.7, 0.1, -1.6), R = V(0.75, 0.75, 0.5), toe = { 20, 12 }, hr = V(-0.45, 1.75, 0.15), hl = V(-1.25, -0.75, 1.15), blade = V(-0.4, 0.75, 0.55), look = V(34, 0, 0) },
	},
	PLUNGE = { -- todo el arco por encima de la cabeza y contra el suelo
		load = { hip = -14, chest = -12, lean = 26, bow = 30, tilt = -6, at = V(0, 0, 0), L = V(-0.6, 1.1, -0.75), R = V(0.65, 0.95, 1.35), hr = V(0.35, 1.3, 1), hl = V(-0.35, 1.3, 0.95), blade = V(0, -0.5, 1), look = V(-18, 0, 0) },
		hit = { hip = 8, chest = 8, lean = -34, bow = -34, tilt = 3, at = V(0, -1.1, -0.95), L = V(-1.05, 0, -2.05), R = V(1.05, 0, 0.75), toe = { 12, -34 }, hr = V(0.2, -1.05, -1.35), hl = V(-0.25, -1.1, -1.25), blade = V(0, -0.45, -1), look = V(-8, 0, 0) },
		follow = { hip = 18, chest = 18, lean = -42, bow = -34, tilt = 8, at = V(-0.1, -1.25, -1), L = V(-1.05, 0, -2.05), R = V(1.05, 0.15, 0.75), toe = { 16, -28 }, hr = V(-0.35, -1.3, -0.95), hl = V(-1.5, -0.4, 0.9), blade = V(-0.2, -0.3, -1), look = V(6, 0, 0) },
	},
	IAI = { -- desenvainar: la mano espera en la cadera izquierda
		load = { hip = 40, chest = 34, lean = -26, bow = -18, tilt = 12, at = V(-0.3, -1.15, 0.2), L = V(-0.85, 0, 1.25), R = V(0.75, 0, -1.4), toe = { 58, 4 }, hr = V(-0.85, -0.95, -0.75), hl = V(-1.15, -0.95, 0.15), blade = V(-0.55, -0.15, 0.85), look = V(4, 0, 0) },
		hit = { hip = -14, chest = -14, lean = -30, bow = -10, tilt = -6, at = V(0.15, -1.15, -1.05), L = V(-0.8, 0.4, 1.4), R = V(0.7, 0, -2.3), toe = { 25, 0 }, hr = V(1.35, -0.25, -1.35), hl = V(-1.55, -0.2, 0.4), blade = V(0.75, 0, -0.7) },
		follow = { hip = -46, chest = -48, lean = -22, bow = -2, tilt = -14, at = V(0.35, -1.15, -1.1), L = V(-0.8, 0.45, 1.25), R = V(0.7, 0, -2.3), toe = { 5, -14 }, hr = V(1.6, 0.25, 1.2), hl = V(-1.1, 0.1, -1.4), blade = V(0.65, 0.2, 0.75), look = V(-4, 0, 0) },
	},

	-- PUÑO ---------------------------------------------------------------------------------
	PUNCH = { -- directo: el hombro derecho viaja de detrás de la espalda a delante de la cara
		load = { hip = -42, chest = -44, lean = -24, bow = -10, tilt = -12, at = V(0.4, -1.15, 0.75), L = V(-0.55, 0, -0.95), R = V(0.9, 0, 1.1), toe = { 0, -60 }, hr = V(0.75, -0.25, 1.45), hl = V(0.1, 0.1, -1.7) },
		hit = { hip = 34, chest = 38, lean = -20, bow = -14, tilt = 9, at = V(-0.2, -0.95, -1.15), L = V(-0.7, 0, -2.25), R = V(0.85, 0.3, 1.2), toe = { 4, -15 }, hr = V(0.05, 0.1, -2.6), hl = V(-1, -0.65, 1) },
		follow = { hip = 48, chest = 52, lean = -26, bow = -18, tilt = 14, at = V(-0.35, -1.1, -1.35), L = V(-0.7, 0, -2.25), R = V(0.85, 0.45, 1.1), toe = { 10, 5 }, hr = V(-0.6, -0.15, -2.4), hl = V(-0.6, -0.45, 1.6) },
	},
	PALM = { -- palma: carga más baja y ancha, brazo entero detrás
		load = { hip = -48, chest = -46, lean = -28, bow = -12, tilt = -16, at = V(0.5, -1.15, 0.75), L = V(-0.75, 0, -1.2), R = V(1, 0, 1.15), toe = { -8, -65 }, hr = V(0.95, -0.8, 1.4), hl = V(0.4, 0.15, -1.55), palm = 40 },
		hit = { hip = 34, chest = 38, lean = -22, bow = -12, tilt = 8, at = V(-0.2, -1.1, -1.2), L = V(-0.8, 0, -2.45), R = V(0.95, 0, 1.3), toe = { 4, -40 }, hr = V(0.05, 0.1, -2.6), hl = V(-1.55, -0.35, 0.95), palm = 72 },
		follow = { hip = 46, chest = 46, lean = -28, bow = -14, tilt = 12, at = V(-0.3, -1.2, -1.4), L = V(-0.8, 0, -2.45), R = V(0.95, 0.35, 1.2), toe = { 8, -20 }, hr = V(-0.25, 0.05, -2.6), hl = V(-1.2, -0.1, 1.55), palm = 78 },
	},
	UPPER = { -- gancho hacia arriba: de cuclillas a estirado
		load = { hip = -40, chest = -40, lean = -32, bow = -26, tilt = -15, at = V(0.35, -1.25, 0.05), L = V(-0.75, 0, -0.95), R = V(0.85, 0, 0.6), toe = { 0, -50 }, hr = V(0.9, -1.45, 0.55), hl = V(-0.3, -0.1, -1.4), look = V(16, 0, 0) },
		hit = { hip = 32, chest = 32, lean = 4, bow = 10, tilt = 9, at = V(-0.1, -0.2, -0.95), L = V(-0.7, 0, -1.6), R = V(0.7, 0.5, 0.65), toe = { 10, 0 }, hr = V(-0.1, 1.05, -1.6), hl = V(-1.1, -0.95, 0.7), look = V(30, 0, 0) },
		follow = { hip = 50, chest = 50, lean = 16, bow = 22, tilt = 12, at = V(-0.2, 0.15, -0.85), L = V(-0.7, 0.15, -1.45), R = V(0.7, 0.95, 0.2), toe = { 22, 20 }, hr = V(-0.35, 1.9, -0.35), hl = V(-0.95, -0.95, 1.25), look = V(48, 0, 0) },
	},
	SMASH = { -- los dos puños juntos, de detrás de la nuca al suelo
		load = { hip = 0, chest = 0, lean = 30, bow = 34, tilt = 0, at = V(0, 0, 0), L = V(-0.7, 1.15, 1), R = V(0.7, 1.15, 1), hr = V(0.3, 1.15, 1.15), hl = V(-0.3, 1.15, 1.15), look = V(-24, 0, 0) },
		hit = { hip = 0, chest = 0, lean = -44, bow = -38, tilt = 0, at = V(0, -1.15, -0.4), L = V(-1.2, 0, -1), R = V(1.2, 0, -1), toe = { 28, -28 }, hr = V(0.35, -1.55, -0.9), hl = V(-0.35, -1.55, -0.9), look = V(2, 0, 0) },
		follow = { hip = 0, chest = 0, lean = -52, bow = -38, tilt = 0, at = V(0, -1.3, -0.35), L = V(-1.2, 0, -1), R = V(1.2, 0, -1), toe = { 32, -32 }, hr = V(0.45, -1.4, -0.9), hl = V(-0.45, -1.4, -0.9), look = V(12, 0, 0) },
	},
	CRUSH = { -- caída con el puño: la rodilla y el brazo entran juntos
		load = { hip = -36, chest = -40, lean = 18, bow = 20, tilt = -12, at = V(0, 0, 0), L = V(-0.6, 1.35, -0.9), R = V(0.8, 0.8, 1.45), hr = V(0.95, 1, 1.2), hl = V(-0.35, -0.2, -1.65), look = V(-34, 0, 0) },
		hit = { hip = 26, chest = 30, lean = -36, bow = -30, tilt = 8, at = V(-0.1, -1.2, -0.7), L = V(-0.95, 0, -1.55), R = V(0.95, 0, 0.95), toe = { 10, -40 }, hr = V(0.1, -1.65, -1.2), hl = V(-1.35, 0.55, 1.15), look = V(-14, 0, 0) },
		follow = { hip = 34, chest = 38, lean = -42, bow = -34, tilt = 12, at = V(-0.15, -1.35, -0.75), L = V(-0.95, 0, -1.55), R = V(0.95, 0.1, 0.95), toe = { 14, -34 }, hr = V(0.05, -1.55, -1.1), hl = V(-0.95, 1.05, 1.35), look = V(4, 0, 0) },
	},
	BURST = { -- encogido sobre el pecho y abierto de golpe
		load = { hip = 10, chest = 8, lean = -30, bow = -44, tilt = 4, at = V(0, -1.2, 0.3), L = V(-0.75, 0, -0.75), R = V(0.75, 0, 0.55), toe = { 12, -30 }, hr = V(-0.45, -0.7, -0.85), hl = V(0.45, -0.75, -0.75), look = V(-50, 0, 0) },
		hit = { hip = 0, chest = 0, lean = 14, bow = 30, tilt = 0, at = V(0, -0.45, -0.2), L = V(-1.35, 0, -0.35), R = V(1.35, 0, 0.25), toe = { 30, -34 }, hr = V(2.35, 0.75, 0.55), hl = V(-2.35, 0.75, 0.55), look = V(38, 0, 0) },
		follow = { hip = -8, chest = -8, lean = 20, bow = 38, tilt = -4, at = V(0, -0.35, -0.3), L = V(-1.35, 0, -0.35), R = V(1.35, 0, 0.25), toe = { 34, -38 }, hr = V(2.05, 0.95, 1.35), hl = V(-2.05, 0.95, 1.35), look = V(50, 0, 0) },
	},

	-- A DOS MANOS ------------------------------------------------------------------------------
	SWING = { -- bate: la pierna de delante se levanta, pisa y todo gira sobre ella
		load = { hip = -46, chest = -36, lean = -8, bow = -6, tilt = -12, at = V(0.4, -0.75, 0.6), L = V(-0.5, 0.75, -0.55), R = V(0.85, 0, 0.9), toe = { -10, -70 }, hr = V(0.9, 0.3, 0.8), hl = V(0, 0, 0), blade = V(-0.3, 0.85, 0.4), grip = -0.75 },
		hit = { hip = 30, chest = 26, lean = -12, bow = -8, tilt = 11, at = V(-0.15, -0.85, -0.95), L = V(-0.75, 0, -2.05), R = V(0.85, 0.35, 0.9), toe = { 10, -10 }, hr = V(0.15, -0.4, -1.7), hl = V(0, 0, 0), blade = V(0.25, -0.05, -1), grip = -0.75 },
		follow = { hip = 64, chest = 52, lean = 2, bow = 12, tilt = 14, at = V(-0.35, -0.8, -0.95), L = V(-0.75, 0, -2.05), R = V(0.75, 0.65, 0.6), toe = { 24, 22 }, hr = V(-1.15, 0.55, -0.3), hl = V(0, 0, 0), blade = V(0.05, 0.4, 1), grip = -0.75 },
	},
	BACKSWING = { -- de izquierda a derecha con las dos manos
		load = { hip = 52, chest = 42, lean = -18, bow = -12, tilt = 13, at = V(-0.4, -1, 0.1), L = V(-0.85, 0, 0.55), R = V(0.75, 0.3, -0.7), toe = { 55, 10 }, hr = V(-1.15, -0.3, -0.35), hl = V(0, 0, 0), blade = V(-0.6, 0.15, 0.8), grip = -0.75 },
		hit = { hip = -18, chest = -18, lean = -16, bow = -10, tilt = -7, at = V(0.25, -0.95, -0.95), L = V(-0.8, 0.3, 1), R = V(0.8, 0, -2), toe = { 30, 0 }, hr = V(0.55, -0.35, -1.7), hl = V(0, 0, 0), blade = V(0, 0, -1), grip = -0.7 },
		follow = { hip = -52, chest = -46, lean = -4, bow = 8, tilt = -15, at = V(0.45, -0.9, -0.85), L = V(-0.8, 0.45, 0.9), R = V(0.8, 0, -2), toe = { 5, -18 }, hr = V(1.45, 0.3, 0.3), hl = V(0, 0, 0), blade = V(0.3, 0.35, 0.9), grip = -0.7 },
	},
	GOLF = { -- rasca el suelo y sale hacia el cielo
		load = { hip = -52, chest = -42, lean = -28, bow = -18, tilt = -15, at = V(0.4, -1.15, 0.35), L = V(-0.8, 0, -0.85), R = V(0.95, 0, 0.75), toe = { -5, -58 }, hr = V(1.15, -0.55, 0.8), hl = V(0, 0, 0), blade = V(0.3, 0.1, 0.95), grip = -0.7, look = V(8, 0, 0) },
		hit = { hip = 14, chest = 12, lean = -18, bow = -14, tilt = 6, at = V(0, -1, -0.6), L = V(-0.85, 0, -1.6), R = V(0.85, 0.1, 0.8), toe = { 8, -25 }, hr = V(0.2, -1.1, -1.35), hl = V(0, 0, 0), blade = V(0.05, -0.4, -0.95), grip = -0.7, look = V(10, 0, 0) },
		follow = { hip = 52, chest = 46, lean = 12, bow = 24, tilt = 14, at = V(-0.2, 0, -0.75), L = V(-0.75, 0.1, -1.5), R = V(0.8, 0.8, 0.4), toe = { 22, 14 }, hr = V(-0.8, 1.15, -0.45), hl = V(0, 0, 0), blade = V(-0.4, 0.85, 0.4), grip = -0.7, look = V(36, 0, 0) },
	},
	CHOP = { -- hachazo: del riñón al suelo por encima de la cabeza
		load = { hip = -8, chest = -8, lean = 28, bow = 32, tilt = -4, at = V(0, 0, 0), L = V(-0.65, 1.25, -0.7), R = V(0.7, 1, 1.4), hr = V(0.25, 1.35, 0.85), hl = V(0, 0, 0), blade = V(0, -0.55, 0.9), grip = -0.8, look = V(-20, 0, 0) },
		hit = { hip = 6, chest = 6, lean = -38, bow = -36, tilt = 2, at = V(0, -1.2, -0.9), L = V(-1.1, 0, -1.9), R = V(1.1, 0, 0.7), toe = { 16, -36 }, hr = V(0.15, -1.05, -1.4), hl = V(0, 0, 0), blade = V(0, -0.5, -1), grip = -0.8, look = V(-6, 0, 0) },
		follow = { hip = 10, chest = 10, lean = -48, bow = -36, tilt = 4, at = V(0, -1.35, -0.95), L = V(-1.1, 0, -1.9), R = V(1.1, 0.1, 0.7), toe = { 20, -30 }, hr = V(0.1, -1.25, -1.1), hl = V(0, 0, 0), blade = V(0, -0.35, -1), grip = -0.8, look = V(8, 0, 0) },
	},
	REAP = { -- siega: la hoja entra por fuera y barre a ras
		load = { hip = -56, chest = -40, lean = -24, bow = -12, tilt = -16, at = V(0.5, -1.2, 0.5), L = V(-0.95, 0, -1), R = V(1, 0, 0.9), toe = { -12, -66 }, hr = V(1.2, -0.15, 0.7), hl = V(0, 0, 0), blade = V(0.45, 0.15, 0.9), grip = -1.05 },
		hit = { hip = 24, chest = 22, lean = -26, bow = -14, tilt = 10, at = V(-0.15, -1.25, -0.9), L = V(-0.9, 0, -2.1), R = V(1, 0.2, 1), toe = { 8, -25 }, hr = V(0.2, -0.5, -1.55), hl = V(0, 0, 0), blade = V(0.5, -0.1, -0.9), grip = -1 },
		follow = { hip = 62, chest = 50, lean = -16, bow = -4, tilt = 18, at = V(-0.45, -1.15, -0.95), L = V(-0.9, 0, -2.1), R = V(0.95, 0.5, 0.8), toe = { 22, 16 }, hr = V(-1.2, -0.05, -0.55), hl = V(0, 0, 0), blade = V(-0.8, 0.25, 0.5), grip = -0.9 },
	},
	HAUL = { -- engancha lejos y tira de todo el cuerpo hacia atrás
		load = { hip = 30, chest = 24, lean = -34, bow = -8, tilt = 9, at = V(-0.15, -1.05, -1.1), L = V(-0.75, 0, -2.3), R = V(0.85, 0.35, 1), toe = { 6, -20 }, hr = V(0.15, 0.15, -2), hl = V(0, 0, 0), blade = V(-0.35, 0.15, -1), grip = -0.9 },
		hit = { hip = -30, chest = -26, lean = 20, bow = 2, tilt = -10, at = V(0.2, -1.15, 0.75), L = V(-0.7, 0, -1.35), R = V(0.95, 0, 1.05), toe = { -6, -55 }, hr = V(0.85, -0.35, -0.55), hl = V(0, 0, 0), blade = V(-0.3, 0.1, -1), grip = -0.7 },
		follow = { hip = -58, chest = -46, lean = 26, bow = 8, tilt = -14, at = V(0.35, -1.15, 1), L = V(-0.7, 0.2, -1.3), R = V(0.95, 0, 1.05), toe = { -14, -70 }, hr = V(1.3, -0.05, 0.3), hl = V(0, 0, 0), blade = V(0.35, 0.15, -0.9), grip = -0.7 },
	},
	THRUST = { -- lanzazo a fondo: acaba colgado de una sola mano
		load = { hip = -56, chest = -34, lean = -16, bow = -6, tilt = -13, at = V(0.4, -1.15, 0.9), L = V(-0.6, 0, -0.95), R = V(0.95, 0, 1.25), toe = { -5, -72 }, hr = V(0.9, -0.5, 0.95), hl = V(0, 0, 0), blade = V(-0.15, 0.05, -1), grip = 1.2 },
		hit = { hip = 32, chest = 36, lean = -26, bow = -10, tilt = 9, at = V(-0.2, -1.15, -1.3), L = V(-0.7, 0, -2.5), R = V(0.9, 0.3, 1.35), toe = { 4, -18 }, hr = V(0.05, 0, -2.5), hl = V(-1.55, -0.25, 0.9), blade = V(0, 0.02, -1) },
		follow = { hip = 46, chest = 46, lean = -32, bow = -12, tilt = 13, at = V(-0.3, -1.25, -1.45), L = V(-0.7, 0, -2.5), R = V(0.9, 0.45, 1.25), toe = { 8, 0 }, hr = V(-0.3, -0.1, -2.45), hl = V(-1.1, 0.05, 1.55), blade = V(0, 0, -1) },
	},
	HURL = { -- jabalina
		load = { hip = -60, chest = -38, lean = 18, bow = 18, tilt = -18, at = V(0.5, -0.8, 0.7), L = V(-0.5, 0.7, -1.3), R = V(0.9, 0, 0.9), toe = { -5, -75 }, hr = V(1.15, 0.95, 0.75), hl = V(-0.1, 0.75, -1.6), blade = V(-0.05, 0.2, -1), look = V(10, 0, 0) },
		hit = { hip = 34, chest = 38, lean = -20, bow = -22, tilt = 12, at = V(-0.15, -0.9, -1), L = V(-0.75, 0, -2.2), R = V(0.8, 0.45, 1.1), toe = { 8, -15 }, hr = V(0.3, 0.85, -1.9), hl = V(-1.5, -0.7, 0.7), blade = V(0, 0, -1) },
		follow = { hip = 62, chest = 50, lean = -44, bow = -24, tilt = 18, at = V(-0.3, -1, -1.2), L = V(-0.75, 0, -2.2), R = V(0.65, 1.6, 1), toe = { 18, 20 }, hr = V(-0.95, -0.95, -1.2), hl = V(-1.15, 0, 1.45), blade = V(-0.5, -0.5, -0.6) },
	},

	-- DAGA ---------------------------------------------------------------------------------------
	STAB = { -- puñalada que entra baja y desgarra hacia arriba
		load = { hip = -38, chest = -34, lean = -38, bow = -16, tilt = -12, at = V(0.3, -1.3, 0.4), L = V(-0.6, 0, -0.9), R = V(0.8, 0, 0.95), toe = { 0, -50 }, hr = V(0.95, -0.95, 0.65), hl = V(-0.2, 0.05, -1.4), blade = V(0, 0, -1) },
		hit = { hip = 32, chest = 36, lean = -32, bow = -6, tilt = 9, at = V(-0.1, -1.1, -1.1), L = V(-0.6, 0, -2), R = V(0.75, 0.35, 1.1), toe = { 6, -15 }, hr = V(0.1, -0.45, -2.35), hl = V(-1.15, -0.3, 1.1), blade = V(0, 0.3, -1) },
		follow = { hip = 44, chest = 44, lean = -20, bow = 4, tilt = 12, at = V(-0.2, -0.8, -1.15), L = V(-0.6, 0, -2), R = V(0.75, 0.5, 1), toe = { 12, 4 }, hr = V(-0.3, 0.55, -2), hl = V(-0.9, -0.5, 1.45), blade = V(-0.1, 0.85, -0.5) },
	},
	FANG = { -- colmillo: de arriba abajo con el puño cerrado
		load = { hip = -30, chest = -26, lean = 12, bow = 18, tilt = -10, at = V(0.2, -0.4, 0.35), L = V(-0.6, 0.8, -0.8), R = V(0.7, 0, 0.8), toe = { 0, -45 }, hr = V(0.85, 1.35, 0.3), hl = V(-0.45, 0.2, -1.45), blade = V(0.1, 0.3, 0.9), look = V(-8, 0, 0) },
		hit = { hip = 26, chest = 28, lean = -36, bow = -22, tilt = 8, at = V(-0.1, -1.1, -0.95), L = V(-0.7, 0, -1.85), R = V(0.75, 0.35, 0.9), toe = { 8, -15 }, hr = V(0.1, -0.15, -1.95), hl = V(-1.35, -0.2, 0.9), blade = V(0, -0.8, -0.6) },
		follow = { hip = 40, chest = 38, lean = -46, bow = -28, tilt = 13, at = V(-0.2, -1.25, -1), L = V(-0.7, 0, -1.85), R = V(0.75, 0.5, 0.8), toe = { 14, 0 }, hr = V(-0.7, -1, -1.1), hl = V(-1, 0.35, 1.4), blade = V(-0.5, -0.7, -0.4) },
	},
	RIP = { -- zarpazo de revés, agachado y pegado
		load = { hip = 46, chest = 40, lean = -38, bow = -18, tilt = 12, at = V(-0.35, -1.35, 0), L = V(-0.8, 0, 0.75), R = V(0.7, 0, -0.9), toe = { 45, 5 }, hr = V(-0.95, -0.5, -0.6), hl = V(-1.25, -0.5, 0.6), blade = V(-0.6, 0, 0.7) },
		hit = { hip = -12, chest = -14, lean = -30, bow = -10, tilt = -6, at = V(0.2, -1.2, -0.9), L = V(-0.8, 0.35, 1.1), R = V(0.75, 0, -2), toe = { 25, 0 }, hr = V(1, -0.05, -1.7), hl = V(-1.25, 0.2, -0.6), blade = V(0.6, 0.1, -0.7) },
		follow = { hip = -44, chest = -44, lean = -20, bow = 4, tilt = -14, at = V(0.35, -1.1, -0.95), L = V(-0.8, 0.45, 1), R = V(0.75, 0, -2), toe = { 5, -14 }, hr = V(1.5, 0.65, 0.45), hl = V(-0.4, -0.3, -1.55), blade = V(0.6, 0.6, 0.5) },
	},

	-- BOXEO --------------------------------------------------------------------------------------
	HOOK = { -- gancho: codo doblado, lo lleva la cadera
		load = { hip = -42, chest = -36, lean = -20, bow = -12, tilt = -16, at = V(0.4, -1.1, 0.25), L = V(-0.7, 0, -0.85), R = V(0.85, 0, 0.75), toe = { 0, -55 }, hr = V(1.5, -0.3, 0.35), hl = V(-0.2, 0.2, -0.95) },
		hit = { hip = 38, chest = 38, lean = -16, bow = -8, tilt = 11, at = V(-0.2, -0.95, -1), L = V(-0.75, 0, -1.95), R = V(0.8, 0.4, 0.85), toe = { 8, 5 }, hr = V(0.3, 0.2, -1.95), hl = V(-0.75, 0.05, -0.55) },
		follow = { hip = 64, chest = 60, lean = -18, bow = -10, tilt = 17, at = V(-0.35, -1, -1.05), L = V(-0.75, 0, -1.95), R = V(0.75, 0.55, 0.65), toe = { 20, 30 }, hr = V(-1.35, 0.25, -0.95), hl = V(-1, -0.1, 0.25) },
	},
	BODY = { -- al costado, metido debajo de la guardia
		load = { hip = -38, chest = -32, lean = -38, bow = -20, tilt = -22, at = V(0.5, -1.4, 0.15), L = V(-0.85, 0, -0.85), R = V(0.9, 0, 0.65), toe = { 0, -52 }, hr = V(1.15, -1.15, 0.45), hl = V(-0.2, 0.15, -0.95) },
		hit = { hip = 34, chest = 34, lean = -28, bow = -14, tilt = 7, at = V(-0.1, -1.2, -1.05), L = V(-0.8, 0, -1.95), R = V(0.85, 0.35, 0.85), toe = { 8, 0 }, hr = V(0.15, -0.7, -2), hl = V(-0.65, 0.1, -0.65) },
		follow = { hip = 54, chest = 50, lean = -18, bow = -4, tilt = 13, at = V(-0.25, -0.9, -1.1), L = V(-0.8, 0, -1.95), R = V(0.8, 0.5, 0.7), toe = { 16, 14 }, hr = V(-0.6, 0, -1.75), hl = V(-0.95, -0.2, 0.1) },
	},
	BACKFIST = { -- revés girando sobre sí mismo
		load = { hip = 54, chest = 48, lean = -22, bow = -14, tilt = 14, at = V(-0.4, -1.1, -0.1), L = V(-0.75, 0, -0.9), R = V(0.75, 0.35, 0.5), toe = { 34, 24 }, hr = V(-1.15, -0.2, -0.6), hl = V(-1.2, -0.4, 0.85) },
		hit = { hip = -20, chest = -22, lean = -12, bow = -4, tilt = -8, at = V(0.25, -0.9, -0.95), L = V(-0.8, 0.35, 1), R = V(0.8, 0, -1.95), toe = { 30, 0 }, hr = V(0.75, 0.15, -2.1), hl = V(-1.3, 0, -0.55) },
		follow = { hip = -54, chest = -52, lean = -4, bow = 8, tilt = -16, at = V(0.45, -0.85, -0.85), L = V(-0.8, 0.5, 0.9), R = V(0.8, 0, -1.95), toe = { 5, -18 }, hr = V(1.75, 0.4, 0.45), hl = V(-0.9, 0, -1.5) },
	},
	OVERHAND = { -- el cuerpo entero detrás del puño, en el aire
		load = { hip = -48, chest = -42, lean = -6, bow = 16, tilt = -14, at = V(0, 0, 0), L = V(-0.5, 1.6, -0.9), R = V(0.75, 0.7, 1.5), hr = V(1.15, 0.8, 0.95), hl = V(-0.1, 0.2, -1.7), look = V(-12, 0, 0) },
		hit = { hip = 36, chest = 42, lean = -52, bow = -12, tilt = 10, at = V(0, 0, 0), L = V(-0.5, 1.1, 1.3), R = V(0.6, 0.7, 1.6), hr = V(0, 0, -2.6), hl = V(-1.15, -0.5, 1.05), look = V(-6, 0, 0) },
		follow = { hip = 54, chest = 54, lean = -60, bow = -18, tilt = 15, at = V(0, 0, 0), L = V(-0.5, 1.3, 1.4), R = V(0.6, 1.1, 1.5), hr = V(-0.5, -0.75, -2.3), hl = V(-0.8, -0.1, 1.6), look = V(0, 0, 0) },
	},

	GRAB = { -- la zurda sale a por el cuello y luego lo levanta en vilo
		load = { hip = 42, chest = 38, lean = -34, bow = -10, tilt = 12, at = V(-0.4, -1.25, 0.6), L = V(-0.9, 0, 1.2), R = V(0.55, 0, -0.9), toe = { 58, 0 }, hr = V(-0.1, 0.05, -1.6), hl = V(-0.9, -0.2, 1.4) },
		hit = { hip = -30, chest = -34, lean = -24, bow = -10, tilt = -8, at = V(0.2, -0.95, -1.1), L = V(-0.85, 0.3, 1.2), R = V(0.7, 0, -2.2), toe = { 15, -4 }, hr = V(1.25, -0.6, 0.95), hl = V(-0.05, 0.3, -2.55), look = V(4, 0, 0) },
		follow = { hip = -18, chest = -26, lean = 10, bow = 14, tilt = -10, at = V(0.15, -0.25, -0.2), L = V(-0.8, 0, 0.75), R = V(0.8, 0, -0.95), toe = { 40, -6 }, hr = V(1.55, -0.85, 0.75), hl = V(-0.25, 1.35, -1.85), look = V(28, 4, 0) },
	},

	-- PIERNA -------------------------------------------------------------------------------
	KICK = { -- patada de frente: rodilla al pecho y se estira entera
		load = { hip = -22, chest = -20, lean = 10, bow = -26, tilt = -8, at = V(0, 0, 0), L = V(-0.55, 0.75, 1.1), R = V(0.5, 1.75, -0.45), hr = V(1.1, -0.5, 1), hl = V(-0.35, 0, -1.45) },
		hit = { hip = 26, chest = -34, lean = 34, bow = -16, tilt = 10, at = V(0, 0, 0), L = V(-0.6, 0.95, 1.05), R = V(0.05, 1.95, -2.1), hr = V(1.25, -0.35, 1.4), hl = V(-1.55, 0.35, -0.65) },
		follow = { hip = 38, chest = -48, lean = 40, bow = -22, tilt = 14, at = V(0, 0, 0), L = V(-0.6, 1.25, 0.85), R = V(-0.15, 2.05, -2.05), hr = V(1.35, 0.1, 1.35), hl = V(-1.35, 0.6, -0.95) },
	},
	SWEEP = { -- patada alta en vertical: la pierna sube como un péndulo
		load = { hip = -18, chest = -14, lean = -26, bow = -18, tilt = -8, at = V(0.1, -1, 0.1), L = V(-0.45, 0, -0.55), R = V(0.7, 0.4, 1.45), toe = { 0, -20 }, hr = V(0.6, -0.2, -1.45), hl = V(-1.2, -0.55, 1.1), look = V(8, 0, 0) },
		hit = { hip = 20, chest = -26, lean = 34, bow = -12, tilt = 10, at = V(0, 0, 0.25), L = V(-0.4, 0, 0.35), R = V(0.1, 3, -1.75), hr = V(1.4, -0.55, 1.05), hl = V(-1.55, 0.2, -0.85), look = V(18, 0, 0) },
		follow = { hip = 30, chest = -38, lean = 44, bow = -8, tilt = 14, at = V(0, 0.05, 0.35), L = V(-0.4, 0.15, 0.4), R = V(0, 3.55, -0.95), hr = V(1.5, -0.3, 1.2), hl = V(-1.55, 0.5, -0.65), look = V(34, 0, 0) },
	},
}

local Stances: { [string]: Shape } = {
	-- QUIETO, PERO VIVO -----------------------------------------------------------------------
	STANCE = { hip = -16, chest = -10, lean = -4, bow = -4, tilt = -4, at = V(0.05, -0.3, 0), L = V(-0.65, 0, -0.65), R = V(0.7, 0, 0.55), toe = { 0, -35 }, hr = V(1.15, -1.1, -0.65), hl = V(-0.85, -0.75, -1.05) },
	-- Arma al hombro y cadera caída: mira por encima del hombro.
	SHOULDER = { hip = -26, chest = -10, lean = 6, bow = 4, tilt = 9, at = V(-0.3, -0.12, 0), L = V(-0.6, 0, -0.35), R = V(0.75, 0, 0.35), toe = { 6, -40 }, hr = V(1.25, 0, -0.55), hl = V(-1.5, -1.05, 0.3), blade = V(-0.25, 0.45, 0.9), look = V(8, -6, 10) },
	-- El final: arma tendida a un lado y barbilla alta.
	VICTORY = { hip = 24, chest = 14, lean = 6, bow = 8, tilt = -7, at = V(0.25, -0.1, 0), L = V(-0.75, 0, 0.35), R = V(0.75, 0, -0.35), toe = { 38, -4 }, hr = V(1.75, -0.75, 0.1), hl = V(-1.35, -1.05, 0.35), blade = V(0.55, -0.55, -0.45), look = V(10, 0, -6) },
	-- Sacude el arma: brazo arriba y luego abajo.
	FLICK = { hip = -14, chest = -20, lean = 8, bow = 10, tilt = -8, at = V(0.2, -0.2, 0.1), L = V(-0.7, 0, -0.4), R = V(0.75, 0, 0.45), toe = { 0, -38 }, hr = V(1.4, 1.2, -0.2), hl = V(-1.35, -0.75, 0.55), blade = V(0.15, 0.8, 0.5), look = V(2, 0, 0) },
	TAUNT = { hip = 14, chest = 6, lean = 6, bow = 12, tilt = 6, at = V(-0.15, -0.15, 0), L = V(-0.85, 0, -0.15), R = V(0.85, 0, 0.3), toe = { 22, -28 }, hr = V(1.9, -0.65, -0.35), hl = V(-1.9, -0.65, -0.35), look = V(12, 0, 0) },

	-- CARGAR -----------------------------------------------------------------------------------
	-- Pisa abierto y el cuerpo se cierra sobre la energía.
	GATHER = { hip = -10, chest = -8, lean = -20, bow = -24, tilt = -4, at = V(0, -1.05, 0.2), L = V(-1.35, 0, -0.45), R = V(1.35, 0, 0.35), toe = { 34, -40 }, hr = V(0.5, -0.65, -1.25), hl = V(-0.5, -0.65, -1.25), look = V(4, 0, 0) },
	HOLD = { hip = 10, chest = 12, lean = -28, bow = -34, tilt = 6, at = V(0, -1.2, 0.35), L = V(-1.35, 0, -0.45), R = V(1.35, 0, 0.35), toe = { 34, -40 }, hr = V(0.3, -0.75, -0.95), hl = V(-0.3, -0.75, -0.95), look = V(8, 0, 0) },
	STOMP = { hip = -20, chest = -24, lean = -20, bow = -10, tilt = -10, at = V(0.1, -1.1, 0), L = V(-1.15, 0, -0.9), R = V(1.15, 0, 0.7), toe = { 20, -44 }, hr = V(1.65, -0.85, 1), hl = V(-0.6, -0.1, -1.6), blade = V(0.5, -0.2, 0.85), look = V(6, 0, 0) },
	-- De cuclillas, brazos atrás del todo: antes de saltar.
	SQUAT = { hip = 0, chest = 0, lean = -44, bow = -26, tilt = 0, at = V(0, -1.35, 0.35), L = V(-0.7, 0, -0.15), R = V(0.7, 0, 0.15), toe = { 12, -12 }, hr = V(1.25, -0.4, 1.35), hl = V(-1.25, -0.4, 1.35), look = V(24, 0, 0) },
	-- CARRERA: primero se encoge (COIL), luego empuja con la pierna de atrás estirada y la rodilla
	-- contraria al pecho (PUSH), y solo entonces corre: apoyo (STRIDE) y empuje (DRIVE), con el cuerpo
	-- siempre cayendo hacia delante. Frena echándose atrás (BRAKE).
	COIL = { hip = -26, chest = -24, lean = -44, bow = -18, tilt = -6, at = V(0.1, -1.35, 0.7), L = V(-0.55, 0, -0.6), R = V(0.6, 0.3, 1.75), toe = { 0, -8 }, hr = V(1.15, 0.15, 1.15), hl = V(-0.45, -1.75, -1.1), blade = V(0.45, 0.35, 0.85), look = V(4, 0, 0) },
	PUSH = { hip = 22, chest = -4, lean = -62, bow = 4, tilt = 5, at = V(-0.05, -0.85, -0.75), L = V(-0.45, 1.05, -1.25), R = V(0.5, 0.15, 1.5), hr = V(1.05, -0.75, 1.2), hl = V(-0.8, -0.3, 1.35), blade = V(0.3, 0.1, 1), look = V(4, 0, 0) },
	STRIDE = { hip = -20, chest = 42, lean = -44, bow = -8, tilt = -6, at = V(0.05, -0.95, -0.1), L = V(-0.4, 0, -1.15), R = V(0.45, 1.2, 1.35), hr = V(0.45, -0.45, -1.5), hl = V(-1.1, -0.65, 1.05), blade = V(0.5, 0.6, -0.6), look = V(4, 0, 0) },
	DRIVE = { hip = 20, chest = -38, lean = -46, bow = -2, tilt = 5, at = V(-0.05, -0.6, -0.35), L = V(-0.45, 0.2, 1.5), R = V(0.45, 1.15, -1.2), hr = V(1.1, -0.65, 1.1), hl = V(-0.45, -0.3, -1.55), blade = V(0.35, 0.15, 0.95), look = V(4, 0, 0) },
	BRAKE = { hip = -30, chest = -12, lean = 16, bow = -24, tilt = -10, at = V(0.15, -1.25, 0.75), L = V(-0.75, 0, -1.45), R = V(0.9, 0, 0.75), toe = { -14, -55 }, hr = V(1.5, 0.1, -0.85), hl = V(-1.3, 0.35, -1.2), blade = V(0.5, 0.5, -0.7), look = V(4, 0, 0) },
	-- Lo mismo empujando a alguien con la palma por delante.
	SHOVE = { hip = -8, chest = 46, lean = -52, bow = -6, tilt = 3, at = V(-0.1, -1.05, -0.1), L = V(-0.45, 0, -1.15), R = V(0.5, 1.1, 1.4), hr = V(0.15, 0.35, -2.5), hl = V(-1.2, -0.55, 1.05), palm = 70 },
	SHOVE_DRIVE = { hip = 18, chest = 20, lean = -56, bow = -2, tilt = 4, at = V(-0.05, -0.8, -0.3), L = V(-0.45, 0.2, 1.5), R = V(0.45, 1.05, -1.1), hr = V(0.15, 0.35, -2.5), hl = V(-1.15, -0.4, 1.1), palm = 70 },
	SHOVE2 = { hip = 20, chest = 18, lean = -52, bow = -6, tilt = -3, at = V(0.1, -1.05, -0.1), L = V(-0.5, 1.1, 1.4), R = V(0.45, 0, -1.15), hr = V(0.15, 0.35, -2.5), hl = V(-1.3, -0.3, 0.8), palm = 70 },
	SHOVE2_DRIVE = { hip = -12, chest = 48, lean = -56, bow = -2, tilt = -4, at = V(0.05, -0.8, -0.3), L = V(-0.45, 1.05, -1.1), R = V(0.45, 0.2, 1.5), hr = V(0.15, 0.35, -2.5), hl = V(-1.25, -0.45, 0.95), palm = 70 },
	-- Una brasa late en la mano derecha; la otra, abierta.
	EMBER = { hip = -22, chest = -14, lean = -2, bow = -8, tilt = -7, at = V(0.15, -0.25, 0), L = V(-0.7, 0, -0.6), R = V(0.75, 0, 0.5), toe = { 0, -40 }, hr = V(0.25, -0.35, -1.25), hl = V(-1.95, -0.6, 0.5), look = V(-22, 10, 0), palm = 30 },
	SHEATHE = { hip = 30, chest = 26, lean = -6, bow = -10, tilt = 8, at = V(-0.15, -0.55, 0), L = V(-0.9, 0, 0.6), R = V(0.8, 0, -0.7), toe = { 45, 0 }, hr = V(-0.35, -0.55, -1.05), hl = V(-1.15, -1.1, 0), blade = V(-0.5, -0.35, 0.8), look = V(-20, 0, 0) },
	RAISE = { hip = 16, chest = 14, lean = 10, bow = 20, tilt = 9, at = V(-0.25, -0.35, -0.1), L = V(-0.85, 0, -0.5), R = V(0.9, 0, 0.75), toe = { 14, -30 }, hr = V(0.6, 1.75, 0.05), hl = V(-1.6, -0.75, 0.75), blade = V(0.1, 1, 0.1), look = V(38, 0, 0) },

	-- AIRE ---------------------------------------------------------------------------------------
	-- Estirado de punta a punta, un puño por delante.
	LAUNCH = { hip = 14, chest = 18, lean = -8, bow = 14, tilt = 6, at = V(0, 0, 0), L = V(-0.4, 0.75, 0.9), R = V(0.4, 0.05, 0.75), hr = V(0.25, 1.95, -0.3), hl = V(-1, -1.35, 0.7), look = V(56, 0, 0) },
	TUCK = { hip = 0, chest = 0, lean = -30, bow = -52, tilt = 0, at = V(0, 0, 0), L = V(-0.4, 1.7, -0.95), R = V(0.4, 1.55, -0.75), hr = V(0.3, -1.15, -0.8), hl = V(-0.3, -1.15, -0.8), look = V(-80, 0, 0) },
	-- Colgado en lo alto, en arco, mirando abajo.
	HOVER = { hip = -12, chest = -14, lean = 6, bow = 22, tilt = -6, at = V(0, 0, 0), L = V(-0.45, 1.25, 0.6), R = V(0.45, 0.35, 0.55), hr = V(2.2, 0.35, 0.65), hl = V(-2.25, 0.35, 0.5), look = V(-26, 0, 0) },
	-- Flotando con los brazos arriba, removiendo el cielo: uno sube y el otro cruza.
	STIR = { hip = -30, chest = -34, lean = 6, bow = 14, tilt = -14, at = V(0, 0, 0), L = V(-0.6, 1.05, 0.8), R = V(0.4, 0.3, 0.3), hr = V(1.6, 1.25, 0.6), hl = V(0.55, 0.35, -1.5), look = V(30, 0, 0) },
	-- Apoyado en el aire como en una pared, encogido para salir.
	PERCH = { hip = -24, chest = -26, lean = -34, bow = -20, tilt = -12, at = V(0, 0, 0), L = V(-0.75, 1.25, -0.75), R = V(0.85, 0.85, 0.6), hr = V(1.45, 0.15, 1.35), hl = V(-0.35, -1.15, -1.1), blade = V(0.6, 0.45, 0.7) },
	-- Volando: cuerpo en línea con el viaje.
	DART = { hip = -14, chest = -18, lean = -66, bow = 8, tilt = -8, at = V(0, 0, 0), L = V(-0.4, 1.1, 1.05), R = V(0.4, 1.35, 1.75), hr = V(1.15, -0.05, 1.55), hl = V(-0.55, -0.5, -1.7) },
	DIVE = { hip = 0, chest = 0, lean = 50, bow = -20, tilt = 0, at = V(0, 0, 0), L = V(-0.45, 1.75, 0.35), R = V(0.2, 1.05, -1.6), hr = V(1.45, 0.75, 0.95), hl = V(-1.55, 0.7, 0.85), look = V(-20, 0, 0) },

	-- ARMAS PESADAS Y BOXEO ------------------------------------------------------------------------
	READY = { hip = -28, chest = -18, lean = -14, bow = -8, tilt = -6, at = V(0.1, -0.8, 0.15), L = V(-0.75, 0, -0.9), R = V(0.85, 0, 0.75), toe = { 0, -48 }, hr = V(0.5, -0.5, -0.8), hl = V(0, 0, 0), blade = V(-0.25, 0.6, -0.8), grip = -0.75 },
	-- Molino: el arma tira hacia fuera y el cuerpo se cuelga del otro lado. Dos pisadas.
	WHIRL = { hip = 8, chest = 34, lean = 8, bow = -18, tilt = 10, at = V(-0.1, -1.15, 0.2), L = V(-0.95, 0, -0.6), R = V(0.9, 0.25, 0.5), toe = { 25, -20 }, hr = V(0.3, -0.75, -1.6), hl = V(0, 0, 0), blade = V(0.3, -0.15, -1), grip = -0.7 },
	WHIRL2 = { hip = -14, chest = 14, lean = 20, bow = 2, tilt = -8, at = V(0.1, -0.7, 0.35), L = V(-0.6, 0.85, -0.9), R = V(0.6, 0, 0.15), toe = { 20, -10 }, hr = V(0.85, 0.7, -1.2), hl = V(0, 0, 0), blade = V(0.5, 0.55, -0.8), grip = -0.7 },
	-- Salto con garrocha: colgado del palo y las piernas por delante.
	VAULT = { hip = -24, chest = -20, lean = 36, bow = -18, tilt = -14, at = V(0, 0, 0), L = V(-0.5, 1.9, -1.3), R = V(0.5, 1.5, -0.9), hr = V(0.45, -0.1, -1.35), hl = V(0, 0, 0), blade = V(0, -1, -0.15), grip = -0.8, look = V(-10, 0, 0) },
	-- Barrida: una pierna por delante, la otra doblada debajo.
	SLIDE = { hip = -24, chest = 16, lean = 46, bow = -28, tilt = -8, at = V(0, -1.8, 0), L = V(-0.45, 0.1, -2.1), R = V(0.65, 0, -0.35), toe = { 0, -25 }, hr = V(1.5, -0.25, -0.6), hl = V(-1, -1, 0.95), blade = V(0.85, 0.15, -0.5), look = V(6, 0, 0) },
	WEAVE = { hip = -18, chest = -16, lean = -36, bow = -24, tilt = -28, at = V(0.7, -1.5, 0.05), L = V(-0.85, 0, -0.65), R = V(1, 0, 0.5), toe = { 0, -45 }, hr = V(0.45, -0.1, -0.9), hl = V(-0.4, -0.05, -1), look = V(10, 0, 0) },
	BOXER = { hip = -28, chest = -10, lean = -10, bow = -14, tilt = -4, at = V(0, -0.6, 0), L = V(-0.6, 0, -0.75), R = V(0.7, 0.2, 0.65), toe = { 0, -45 }, hr = V(0.4, -0.05, -0.85), hl = V(-0.35, 0, -1.2), look = V(4, 0, 0) },

	-- SUELO --------------------------------------------------------------------------------------
	-- Tres apoyos: una mano al suelo, la otra pierna estirada, el arma abierta detrás.
	LANDING = { hip = -26, chest = -30, lean = -34, bow = -22, tilt = -8, at = V(0.15, -1.4, 0), L = V(-1.75, 0, 0.35), R = V(0.7, 0, -0.55), toe = { 40, -10 }, hr = V(1.5, 0.35, 1.35), hl = V(-0.35, -1.7, -1.1), blade = V(0.6, 0.3, 0.75), look = V(4, 0, 0) },
	SKID = { hip = 34, chest = 20, lean = -26, bow = -18, tilt = 10, at = V(0.1, -1.3, 0.35), L = V(-0.75, 0, -1.6), R = V(1.05, 0, 0.95), toe = { 6, -50 }, hr = V(1.4, -0.95, 0.85), hl = V(-0.55, -1.75, -1), blade = V(0.5, -0.1, 0.9), look = V(6, 0, 0) },
	KNEEL = { hip = -12, chest = -10, lean = -14, bow = -14, tilt = -4, at = V(0.05, -1.2, 0.1), L = V(-0.65, 0, -0.85), R = V(0.65, 0.35, 1.15), toe = { 4, -8 }, hr = V(1.1, -1.35, -0.55), hl = V(-0.45, -1.2, -1), look = V(4, 0, 0) },
	-- Recuperando el aliento, cabeza baja.
	SPENT = { hip = -14, chest = -14, lean = -22, bow = -34, tilt = -6, at = V(0.05, -1.25, 0.15), L = V(-0.65, 0, -0.85), R = V(0.65, 0.35, 1.15), toe = { 4, -8 }, hr = V(0.75, -1.45, -0.95), hl = V(-0.35, -1.2, -1.1), look = V(-46, -8, 0) },

	-- VÍCTIMA (mira al atacante) -------------------------------------------------------------------
	GUARD = { hip = -20, chest = -14, lean = 8, bow = -14, tilt = -4, at = V(0, -0.45, 0.35), L = V(-0.65, 0, -0.55), R = V(0.75, 0, 0.95), toe = { 0, -40 }, hr = V(0.45, -0.1, -1.1), hl = V(-0.35, 0.05, -1.25), look = V(-6, 0, 0) },
	-- Encajar: el pecho se hunde, brazos y cabeza se quedan delante.
	FOLD = { hip = 10, chest = 12, lean = 18, bow = -66, tilt = 6, at = V(0, -0.35, 0.7), L = V(-0.6, 0.3, -0.75), R = V(0.6, 0.15, -0.55), hr = V(0.6, -0.45, -1.65), hl = V(-0.7, -0.6, -1.55), look = V(-62, 0, 0) },
	-- La cara sale hacia atrás y el cuerpo la sigue en arco.
	SNAP = { hip = -12, chest = -16, lean = 26, bow = 36, tilt = -8, at = V(0, -0.1, 0.45), L = V(-0.55, 0.15, -0.6), R = V(0.6, 0.6, -0.2), hr = V(1.75, 0.55, -0.55), hl = V(-1.6, 0.05, -1.05), look = V(84, -10, 0) },
	-- Girado por un golpe de lado.
	REEL = { hip = 40, chest = 44, lean = -4, bow = 6, tilt = 22, at = V(-0.45, -0.3, 0.3), L = V(-0.85, 0, 0.25), R = V(0.55, 0.45, -0.55), toe = { 40, 30 }, hr = V(-0.2, 0.45, -1.85), hl = V(-1.55, 0.35, 1.1), look = V(10, 78, 16) },
	-- En el aire, sin fuerza: los miembros llegan después que el cuerpo.
	LIMP = { hip = 6, chest = 10, lean = 26, bow = 26, tilt = 6, at = V(0, 0, 0), L = V(-0.65, 0.95, -0.95), R = V(0.6, 0.55, -0.35), hr = V(1.9, 0.25, -0.75), hl = V(-1.55, 0.85, -0.65), look = V(66, 12, 0) },
	THROWN = { hip = -14, chest = -10, lean = 34, bow = -48, tilt = -8, at = V(0, 0, 0), L = V(-0.55, 1.75, -1.65), R = V(0.6, 1.35, -1.75), hr = V(1, 0.05, -1.75), hl = V(-0.85, 0.4, -1.75), look = V(-24, 0, 0) },
}

-- Tendida: se escribe a mano, no hay pies que apoyar.
local FLAT: Pose = {
	RA = V(10, 0, 104), RE = V(38, 0, 0), RW = V(16, 0, 0), LA = V(24, 0, -58), LE = V(62, 0, 0), LW = V(16, 0, 0),
	RL = V(6, 0, 20), RK = V(-10, 0, 0), RF = V(-22, 0, 0), LL = V(44, 0, -22), LK = V(-88, 0, 0), LF = V(-14, 0, 0),
	HD = V(4, 32, 0), WS = V(-4, 8, 0), RT = V(88, 0, 0), PS = V(0, -2.45, 1), YW = Vector3.zero, AB = Vector3.zero,
}

local Forms = {}
Forms.Blows = {} :: { [string]: Blow }
Forms.Left = {} :: { [string]: Blow } -- los mismos con la zurda
Forms.Stances = { FLAT = FLAT } :: { [string]: Pose }

for name, blow in Blows do
	Forms.Blows[name] = { load = Sculpt.pose(blow.load), hit = Sculpt.pose(blow.hit), follow = Sculpt.pose(blow.follow) }
	Forms.Left[name] = { load = Sculpt.pose(Sculpt.mirror(blow.load)), hit = Sculpt.pose(Sculpt.mirror(blow.hit)), follow = Sculpt.pose(Sculpt.mirror(blow.follow)) }
end
for name, shape in Stances do
	Forms.Stances[name] = Sculpt.pose(shape)
	Forms.Stances[name .. "_L"] = Sculpt.pose(Sculpt.mirror(shape))
end

return Forms
