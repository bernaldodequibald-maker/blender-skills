--!strict
-- Las poses de los golpes, esculpidas una a una. Cada golpe son tres siluetas que no se parecen:
--   load   carga: el cuerpo se enrosca hacia el lado CONTRARIO al que va a pegar
--   hit    impacto: la cadera ya ha girado y el peso ha caído sobre el pie que entra
--   follow el cuerpo se pasa de largo; de aquí sale la carga del golpe siguiente
-- leap: carga en el aire. stuck: el arma se queda clavada en el suelo y hay que arrancarla.
-- land: el corte lo despega del suelo (follow va en el aire) y así cae.
-- El recorrido del arma no está aquí: lo calcula Moves para que coincida con el VFX.
--
-- left: pega el puño izquierdo (`free` es entonces la derecha). whirl: el arma va en la cadena, por encima.
-- wrap: el arma acaba a la espalda y el cuerpo se queda mirando.
--   hip, chest  giro (+ izquierda) de la cadera, y del pecho SOBRE la cadera. Grados
--   lean, bow   inclinación (- adelante) de la cadera, y del pecho sobre ella
--   tilt        caída hacia un lado (+ izquierda)
--   at          cadera en studs: x, altura, z (- adelante)
--   L, R        suela de cada pie: x, altura, z. toe: giro de cada punta {L, R}
--   free        mano libre, desde el centro del pecho y girando con él
--   hand, blade solo en load: dónde espera la mano del arma y hacia dónde apunta la hoja

export type Shape = {
	hip: number, chest: number, lean: number, bow: number, tilt: number,
	at: Vector3, L: Vector3, R: Vector3, toe: { number }, free: Vector3,
	hand: Vector3?, blade: Vector3?,
}
export type Strike = { load: Shape, hit: Shape, follow: Shape, leap: boolean?, stuck: boolean?, land: Shape?, left: boolean?, whirl: boolean?, wrap: boolean? }

local V = Vector3.new

local List: { [string]: { Strike } } = {
	Espada = {
		{ -- de arriba a la derecha a abajo a la izquierda, entrando con el pie izquierdo
			load = { hip = -40, chest = -40, lean = 6, bow = 6, tilt = -9, at = V(0.25, -0.5, 0.5), L = V(-0.45, 0.25, -0.5), R = V(0.75, 0, 0.9), toe = { 0, -55 }, free = V(-0.5, 0.05, -1.45), hand = V(1.35, 0.35, 0.55), blade = V(0.3, 0.8, 0.55) },
			hit = { hip = 16, chest = 14, lean = -14, bow = -14, tilt = 5, at = V(-0.15, -0.8, -0.75), L = V(-0.65, 0, -1.85), R = V(0.75, 0.3, 1.05), toe = { 4, -20 }, free = V(-1.35, -0.3, 0.1) },
			follow = { hip = 38, chest = 40, lean = -18, bow = -16, tilt = 10, at = V(-0.3, -0.9, -0.9), L = V(-0.65, 0, -1.85), R = V(0.75, 0.42, 0.95), toe = { 10, 0 }, free = V(-1.35, -0.1, 0.95) },
		},
		{ -- revés que sube: el derecho cruza por delante y el cuerpo se abre
			load = { hip = 48, chest = 44, lean = -20, bow = -18, tilt = 12, at = V(-0.35, -0.97, -0.45), L = V(-0.65, 0, -1.2), R = V(0.6, 0.35, 0.1), toe = { 28, 20 }, free = V(-0.9, -0.55, -0.7), hand = V(-1.05, -0.65, -0.35), blade = V(-0.65, -0.3, 0.65) },
			hit = { hip = -12, chest = -16, lean = -8, bow = -6, tilt = -4, at = V(0.2, -0.65, -0.85), L = V(-0.7, 0.28, 0.85), R = V(0.65, 0, -1.7), toe = { 30, 0 }, free = V(-1.2, -0.2, -0.5) },
			follow = { hip = -38, chest = -42, lean = 4, bow = 8, tilt = -12, at = V(0.35, -0.55, -0.8), L = V(-0.7, 0.42, 0.8), R = V(0.65, 0, -1.7), toe = { 10, -10 }, free = V(-1.5, -0.15, 0.55) },
		},
		{ -- desde el suelo hacia arriba: se agacha del todo y sale estirado
			load = { hip = -46, chest = -40, lean = -22, bow = -20, tilt = -14, at = V(0.35, -1.05, -0.1), L = V(-0.6, 0.3, -0.3), R = V(0.75, 0, -0.35), toe = { 0, -50 }, free = V(-0.75, 0.25, -1.2), hand = V(1.35, -0.95, 0.4), blade = V(0.45, -0.45, 0.75) },
			hit = { hip = 14, chest = 16, lean = -2, bow = 2, tilt = 6, at = V(-0.1, -0.35, -0.75), L = V(-0.65, 0, -1.6), R = V(0.7, 0.4, 0.75), toe = { 8, -10 }, free = V(-1.35, -0.6, 0.1) },
			follow = { hip = 40, chest = 38, lean = 10, bow = 14, tilt = 10, at = V(-0.2, 0, -0.75), L = V(-0.65, 0.05, -1.5), R = V(0.7, 0.6, 0.6), toe = { 18, 10 }, free = V(-1.3, -0.8, 0.8) },
		},
		{ -- remate: salta, se arquea con el arma atrás y cae partiendo en dos
			leap = true,
			load = { hip = -34, chest = -34, lean = 16, bow = 18, tilt = -8, at = V(0.1, 0.85, -0.2), L = V(-0.6, 1.35, -0.8), R = V(0.7, 0.75, 0.9), toe = { 0, -30 }, free = V(-0.55, 0.5, -1.3), hand = V(0.75, 1.35, 0.6), blade = V(0.1, 0.35, 0.95) },
			hit = { hip = 14, chest = 16, lean = -26, bow = -26, tilt = 6, at = V(-0.15, -0.97, -1), L = V(-0.8, 0, -2.15), R = V(0.85, 0.3, 0.95), toe = { 6, -25 }, free = V(-1.5, 0, 0.2) },
			follow = { hip = 36, chest = 36, lean = -32, bow = -30, tilt = 12, at = V(-0.3, -1.12, -1.15), L = V(-0.8, 0, -2.15), R = V(0.85, 0.35, 0.9), toe = { 14, -10 }, free = V(-1.35, 0.45, 1.1) },
		},
	},
	Hacha = { -- base muy ancha y cadera baja: el cuerpo entero empuja el mango, no los brazos
		{ -- del hombro al suelo: todo el peso atrás y luego encima
			load = { hip = -46, chest = -44, lean = 12, bow = 12, tilt = -14, at = V(0.4, -0.75, 0.75), L = V(-0.5, 0.6, -0.5), R = V(0.95, 0, 1.15), toe = { -5, -60 }, free = V(0.1, 0.1, -1), hand = V(1.2, 0.65, 0.45), blade = V(0.3, 0.65, 0.7) },
			hit = { hip = 14, chest = 14, lean = -24, bow = -22, tilt = 8, at = V(-0.15, -1.1, -0.9), L = V(-0.9, 0, -2.05), R = V(0.95, 0.3, 1.1), toe = { 8, -25 }, free = V(-0.6, -0.4, -1) },
			follow = { hip = 42, chest = 40, lean = -32, bow = -26, tilt = 16, at = V(-0.45, -1.2, -1.05), L = V(-0.9, 0, -2.05), R = V(0.95, 0.5, 0.95), toe = { 16, 5 }, free = V(-0.8, -0.6, -0.7) },
		},
		{ -- siega a ras de suelo: casi sentado, el pecho encima del muslo
			load = { hip = 52, chest = 46, lean = -24, bow = -20, tilt = 16, at = V(-0.5, -1.18, -0.3), L = V(-0.9, 0, -1.25), R = V(0.75, 0.45, 0.2), toe = { 34, 25 }, free = V(-0.8, -0.4, -0.8), hand = V(-0.95, -0.55, -0.35), blade = V(-0.75, -0.25, 0.6) },
			hit = { hip = -14, chest = -14, lean = -24, bow = -18, tilt = -6, at = V(0.3, -1.22, -0.8), L = V(-0.9, 0.25, 0.95), R = V(0.95, 0, -1.7), toe = { 35, -8 }, free = V(-0.6, -0.3, -1) },
			follow = { hip = -46, chest = -44, lean = -16, bow = -8, tilt = -18, at = V(0.55, -1.15, -0.7), L = V(-0.9, 0.5, 0.8), R = V(0.95, 0, -1.7), toe = { 5, -20 }, free = V(-0.5, -0.2, -1) },
		},
		{ -- la arrastra por detrás y la arranca del suelo hacia arriba, hasta quedarse de puntillas
			load = { hip = -50, chest = -44, lean = -24, bow = -18, tilt = -18, at = V(0.5, -1.2, 0.1), L = V(-0.75, 0.3, -0.5), R = V(0.95, 0, -0.5), toe = { 0, -50 }, free = V(0.2, -0.4, -1), hand = V(1.25, -0.9, 0.35), blade = V(0.4, -0.5, 0.75) },
			hit = { hip = 10, chest = 12, lean = 2, bow = 6, tilt = 6, at = V(-0.05, -0.35, -0.8), L = V(-0.8, 0, -1.6), R = V(0.8, 0.45, 0.75), toe = { 8, -15 }, free = V(-0.5, -0.1, -1.1) },
			follow = { hip = 34, chest = 32, lean = 18, bow = 20, tilt = 12, at = V(-0.15, 0.12, -0.65), L = V(-0.8, 0.12, -1.5), R = V(0.8, 0.75, 0.5), toe = { 16, 5 }, free = V(-0.4, 0.4, -1) },
		},
		{ -- remate: encogido en el aire con el hacha a la espalda; cae y la deja clavada
			leap = true, stuck = true,
			load = { hip = -18, chest = -18, lean = 26, bow = 26, tilt = -6, at = V(0, 1.35, 0), L = V(-0.75, 1.95, -0.5), R = V(0.85, 1.35, 1), toe = { 0, -20 }, free = V(0, 1.2, -0.3), hand = V(0.4, 1.5, 0.55), blade = V(0.05, -0.15, 1) },
			hit = { hip = 4, chest = 6, lean = -38, bow = -34, tilt = 2, at = V(0, -1.2, -0.9), L = V(-1.05, 0, -1.9), R = V(1.05, 0, 0.7), toe = { 12, -35 }, free = V(-0.4, -0.3, -1.1) },
			follow = { hip = 10, chest = 10, lean = -44, bow = -36, tilt = 4, at = V(-0.05, -1.35, -0.95), L = V(-1.05, 0, -1.9), R = V(1.05, 0.1, 0.7), toe = { 14, -30 }, free = V(-0.4, -0.5, -1) },
		},
	},
	Daga = { -- a ras de suelo y pegado al rival: pasos largos, torso siempre por debajo del suyo
		{ -- entra tumbado, por debajo de la guardia
			load = { hip = -38, chest = -42, lean = -14, bow = -8, tilt = -10, at = V(0.25, -0.95, 0.45), L = V(-0.45, 0.35, -0.3), R = V(0.75, 0, 0.9), toe = { 0, -50 }, free = V(-0.35, 0.05, -1.35), hand = V(1.3, 0.25, 0.35), blade = V(0.35, 0.6, 0.6) },
			hit = { hip = 20, chest = 20, lean = -28, bow = -20, tilt = 8, at = V(-0.15, -1.2, -1.05), L = V(-0.65, 0, -2.15), R = V(0.75, 0.35, 0.95), toe = { 5, -10 }, free = V(-1.3, -0.1, 0.3) },
			follow = { hip = 42, chest = 46, lean = -30, bow = -22, tilt = 14, at = V(-0.35, -1.25, -1.15), L = V(-0.65, 0, -2.15), R = V(0.75, 0.5, 0.85), toe = { 12, 10 }, free = V(-1.3, 0.2, 1) },
		},
		{ -- vuelve cruzando, cambiando de pie sin levantarse
			load = { hip = 46, chest = 46, lean = -12, bow = -4, tilt = 14, at = V(-0.4, -0.95, -0.4), L = V(-0.65, 0, -1.15), R = V(0.5, 0.45, -0.1), toe = { 25, 20 }, free = V(-1, -0.6, -0.4), hand = V(-0.95, 0.4, -0.35), blade = V(-0.6, 0.55, 0.5) },
			hit = { hip = -18, chest = -18, lean = -28, bow = -20, tilt = -10, at = V(0.25, -1.2, -1.05), L = V(-0.7, 0.3, 0.8), R = V(0.65, 0, -1.95), toe = { 25, 0 }, free = V(-1.1, 0.1, -0.6) },
			follow = { hip = -42, chest = -44, lean = -32, bow = -22, tilt = -18, at = V(0.45, -1.25, -1.05), L = V(-0.7, 0.5, 0.7), R = V(0.65, 0, -1.95), toe = { 5, -14 }, free = V(-1.35, 0.45, 0.2) },
		},
		{ -- desde la cadera derecha hacia arriba, abriéndose
			load = { hip = -46, chest = -42, lean = -28, bow = -22, tilt = -18, at = V(0.45, -1.2, -0.35), L = V(-0.55, 0.3, -0.5), R = V(0.7, 0, -0.7), toe = { 0, -45 }, free = V(-0.6, 0.3, -1.2), hand = V(1.2, -0.85, 0.35), blade = V(0.4, -0.4, 0.75) },
			hit = { hip = 20, chest = 18, lean = -6, bow = 0, tilt = 8, at = V(-0.1, -0.55, -1.05), L = V(-0.65, 0, -1.85), R = V(0.7, 0.4, 0.55), toe = { 8, 0 }, free = V(-1.25, -0.5, 0.1) },
			follow = { hip = 46, chest = 42, lean = 10, bow = 16, tilt = 14, at = V(-0.25, -0.2, -1), L = V(-0.65, 0.05, -1.8), R = V(0.7, 0.7, 0.4), toe = { 20, 15 }, free = V(-1.25, -0.7, 0.9) },
		},
		{ -- remate: se enrosca hasta el suelo, sube con el corte y cae agachado con la hoja atrás
			load = { hip = 58, chest = 50, lean = -32, bow = -26, tilt = 18, at = V(-0.45, -1.3, -0.1), L = V(-0.8, 0, -0.9), R = V(0.6, 0.2, 0.3), toe = { 40, 35 }, free = V(-1.1, 0.35, 0.2), hand = V(-1, -0.95, -0.2), blade = V(-0.55, -0.4, 0.7) },
			hit = { hip = -12, chest = -14, lean = -4, bow = 2, tilt = -6, at = V(0.15, -0.25, -1.05), L = V(-0.75, 0.5, 0.5), R = V(0.7, 0, -1.7), toe = { 25, 0 }, free = V(-1.3, -0.5, -0.1) },
			follow = { hip = -46, chest = -40, lean = 14, bow = 20, tilt = -12, at = V(0.15, 1.05, -1.05), L = V(-0.7, 1.75, -0.1), R = V(0.7, 0.85, -1.35), toe = { 0, -18 }, free = V(-1.5, -0.2, 0.7) },
			land = { hip = -24, chest = -26, lean = -28, bow = -24, tilt = -6, at = V(0.1, -1.3, -0.75), L = V(-0.7, 0, -0.1), R = V(0.7, 0, -1.35), toe = { 10, -12 }, free = V(-0.5, -1.15, -0.9) },
		},
	},
	Lanza = { -- a distancia: el cuerpo de perfil, el asta siempre recta hacia el rival
		{ -- estocada al pecho a dos manos: peso atrás y todo el cuerpo detrás de la punta
			load = { hip = -46, chest = -34, lean = 8, bow = 4, tilt = -8, at = V(0.25, -0.8, 0.8), L = V(-0.4, 0.4, -0.5), R = V(0.75, 0, 1.15), toe = { 0, -65 }, free = V(0.3, -0.2, -1.2), hand = V(1.15, -0.45, 0.7), blade = V(-0.1, 0.03, -1) },
			hit = { hip = 10, chest = 4, lean = -24, bow = -14, tilt = 5, at = V(-0.15, -1.05, -1.1), L = V(-0.65, 0, -2.25), R = V(0.8, 0.3, 1.2), toe = { 0, -35 }, free = V(-0.6, -0.3, -1) },
			follow = { hip = 18, chest = 10, lean = -28, bow = -16, tilt = 7, at = V(-0.2, -1.12, -1.28), L = V(-0.65, 0, -2.25), R = V(0.8, 0.45, 1.15), toe = { 2, -25 }, free = V(-0.6, -0.2, -1) },
		},
		{ -- barrido largo con el asta entera: abre sitio de izquierda a derecha
			load = { hip = 52, chest = 46, lean = -14, bow = -10, tilt = 14, at = V(-0.45, -1, -0.2), L = V(-0.8, 0, -1.25), R = V(0.7, 0.4, 0.3), toe = { 30, 20 }, free = V(-0.7, -0.4, -0.8), hand = V(-0.6, -0.4, -0.85), blade = V(-0.85, 0.05, 0.35) },
			hit = { hip = -14, chest = -14, lean = -14, bow = -10, tilt = -6, at = V(0.25, -0.95, -0.8), L = V(-0.85, 0.25, 0.95), R = V(0.85, 0, -1.7), toe = { 30, 0 }, free = V(-0.7, -0.2, -1) },
			follow = { hip = -46, chest = -44, lean = -8, bow = -2, tilt = -16, at = V(0.45, -0.95, -0.7), L = V(-0.85, 0.48, 0.8), R = V(0.85, 0, -1.7), toe = { 5, -18 }, free = V(-0.6, -0.1, -1) },
		},
		{ -- estocada que sube: agachado del todo y la punta busca la barbilla
			load = { hip = -50, chest = -38, lean = -20, bow = -12, tilt = -14, at = V(0.4, -1.25, 0.25), L = V(-0.5, 0.35, -0.3), R = V(0.85, 0, 0.4), toe = { 0, -60 }, free = V(0.3, 0, -1.2), hand = V(1.15, -0.65, 0.65), blade = V(-0.1, 0.16, -1) },
			hit = { hip = 12, chest = 6, lean = -12, bow = -6, tilt = 6, at = V(-0.15, -0.6, -1.15), L = V(-0.65, 0, -2), R = V(0.8, 0.4, 0.9), toe = { 0, -25 }, free = V(-0.6, -0.2, -1) },
			follow = { hip = 22, chest = 14, lean = -12, bow = -4, tilt = 9, at = V(-0.2, -0.45, -1.3), L = V(-0.65, 0, -2), R = V(0.8, 0.62, 0.8), toe = { 4, -12 }, free = V(-0.6, -0.1, -1) },
		},
		{ -- remate: se sienta sobre la pierna de atrás y sale entero; lo atraviesa, aguanta y la arranca
			stuck = true,
			load = { hip = -56, chest = -42, lean = 2, bow = 2, tilt = -14, at = V(0.45, -1.3, 0.85), L = V(-0.5, 0.3, -0.7), R = V(0.9, 0, 1.25), toe = { 0, -70 }, free = V(0.3, 0.05, -1.3), hand = V(1.2, -0.3, 0.85), blade = V(-0.08, 0.02, -1) },
			hit = { hip = 20, chest = 24, lean = -32, bow = -20, tilt = 5, at = V(-0.15, -1.2, -1.4), L = V(-0.75, 0, -2.55), R = V(0.9, 0.3, 1.2), toe = { 0, -35 }, free = V(-1.35, -0.1, 0.5) },
			follow = { hip = 26, chest = 32, lean = -36, bow = -22, tilt = 7, at = V(-0.2, -1.28, -1.5), L = V(-0.75, 0, -2.55), R = V(0.9, 0.42, 1.15), toe = { 2, -25 }, free = V(-1.4, 0.3, 1.1) },
		},
	},
	Guantes = { -- boxeo: la cadera tira el puño y la otra mano siempre vuelve a la barbilla
		{ -- directo de izquierda: cae sobre el pie de delante
			left = true,
			load = { hip = 20, chest = 26, lean = 2, bow = 4, tilt = 5, at = V(0.1, -0.6, 0.45), L = V(-0.45, 0.35, -0.3), R = V(0.7, 0, 0.8), toe = { 0, -45 }, free = V(0.45, 0.2, -0.9), hand = V(-1, 0, 0.15) },
			hit = { hip = -22, chest = -30, lean = -22, bow = -12, tilt = -4, at = V(-0.05, -0.85, -1.05), L = V(-0.5, 0, -1.9), R = V(0.7, 0.35, 0.95), toe = { -6, -30 }, free = V(0.55, 0.2, -0.85) },
			follow = { hip = -28, chest = -38, lean = -24, bow = -14, tilt = -6, at = V(-0.05, -0.92, -1.18), L = V(-0.5, 0, -1.9), R = V(0.7, 0.45, 0.9), toe = { -8, -30 }, free = V(0.6, 0.15, -0.8) },
		},
		{ -- gancho de derecha: gira entero sobre la punta del pie
			load = { hip = -50, chest = -44, lean = -6, bow = -6, tilt = -12, at = V(0.35, -0.85, -0.3), L = V(-0.55, 0, -1.7), R = V(0.75, 0, 0.6), toe = { -8, -60 }, free = V(-0.45, 0.2, -0.9), hand = V(1.5, 0.05, 0.4) },
			hit = { hip = 24, chest = 22, lean = -16, bow = -10, tilt = 8, at = V(-0.2, -0.8, -1), L = V(-0.55, 0, -1.7), R = V(0.75, 0.4, 0.4), toe = { 8, 15 }, free = V(-0.6, 0.1, -0.75) },
			follow = { hip = 50, chest = 48, lean = -16, bow = -8, tilt = 14, at = V(-0.35, -0.85, -1.05), L = V(-0.55, 0, -1.7), R = V(0.75, 0.55, 0.35), toe = { 16, 30 }, free = V(-0.75, 0.05, -0.55) },
		},
		{ -- gancho al mentón de izquierda: se hunde y sube con las piernas
			left = true,
			load = { hip = 48, chest = 42, lean = -26, bow = -18, tilt = 16, at = V(-0.35, -1.3, -0.5), L = V(-0.7, 0, -1.3), R = V(0.7, 0.3, 0.2), toe = { 30, 25 }, free = V(0.5, 0.25, -0.85), hand = V(-1.15, -1.05, 0.1) },
			hit = { hip = -12, chest = -14, lean = -4, bow = 2, tilt = -4, at = V(0, -0.3, -1.1), L = V(-0.6, 0, -1.6), R = V(0.7, 0.4, 0.4), toe = { 10, -10 }, free = V(0.65, 0.1, -0.75) },
			follow = { hip = -40, chest = -38, lean = 12, bow = 16, tilt = -10, at = V(0.1, 0.1, -1.1), L = V(-0.6, 0.12, -1.55), R = V(0.7, 0.6, 0.3), toe = { -6, -25 }, free = V(0.8, -0.1, -0.55) },
		},
		{ -- remate: puñetazo volador, con el cuerpo hecho un arco y todo el peso en la derecha
			leap = true,
			load = { hip = -46, chest = -44, lean = 8, bow = 16, tilt = -8, at = V(0.1, 1.05, 0.05), L = V(-0.55, 1.75, -0.75), R = V(0.8, 1.55, 1.35), toe = { 0, -30 }, free = V(-0.1, 0.3, -1.45), hand = V(1.3, 0.55, 0.95) },
			hit = { hip = 28, chest = 28, lean = -36, bow = -18, tilt = 6, at = V(-0.1, -1.05, -1.5), L = V(-0.65, 0, -2.45), R = V(0.8, 0.5, 1.15), toe = { 4, -20 }, free = V(-1.2, -0.35, 0.35) },
			follow = { hip = 38, chest = 38, lean = -40, bow = -20, tilt = 8, at = V(-0.15, -1.18, -1.65), L = V(-0.65, 0, -2.45), R = V(0.8, 0.7, 1.05), toe = { 8, -15 }, free = V(-1.25, -0.2, 0.8) },
		},
	},
	["Guadaña"] = { -- el cuerpo tira de un peso que va lejos: siempre contra él
		{ -- siega de derecha a izquierda
			load = { hip = -48, chest = -46, lean = 6, bow = 4, tilt = -12, at = V(0.35, -0.85, 0.6), L = V(-0.5, 0.4, -0.45), R = V(0.85, 0, 1), toe = { 0, -60 }, free = V(0.1, 0, -1), hand = V(1.3, 0.05, 0.45), blade = V(0.65, 0.2, 0.7) },
			hit = { hip = 16, chest = 14, lean = -18, bow = -14, tilt = 6, at = V(-0.15, -1.05, -0.8), L = V(-0.8, 0, -1.95), R = V(0.85, 0.3, 1.05), toe = { 8, -25 }, free = V(-0.6, -0.3, -1) },
			follow = { hip = 46, chest = 44, lean = -14, bow = -10, tilt = 16, at = V(-0.45, -1.1, -0.85), L = V(-0.8, 0, -1.95), R = V(0.85, 0.5, 0.9), toe = { 16, 8 }, free = V(-0.8, -0.3, -0.8) },
		},
		{ -- la vuelta, subiendo: se abre como una puerta
			load = { hip = 54, chest = 48, lean = -22, bow = -18, tilt = 16, at = V(-0.45, -1.15, -0.35), L = V(-0.8, 0, -1.25), R = V(0.7, 0.4, 0.2), toe = { 32, 25 }, free = V(-0.8, -0.4, -0.8), hand = V(-0.95, -0.55, -0.45), blade = V(-0.8, -0.1, 0.55) },
			hit = { hip = -14, chest = -14, lean = -10, bow = -6, tilt = -6, at = V(0.25, -0.75, -0.8), L = V(-0.85, 0.25, 0.9), R = V(0.9, 0, -1.7), toe = { 32, 0 }, free = V(-0.6, -0.2, -1) },
			follow = { hip = -48, chest = -46, lean = 6, bow = 10, tilt = -16, at = V(0.45, -0.6, -0.65), L = V(-0.85, 0.5, 0.75), R = V(0.9, 0, -1.7), toe = { 5, -18 }, free = V(-0.5, 0, -1) },
		},
		{ -- la lanza con la cadena; lo engancha y se sienta hacia atrás para traérselo
			load = { hip = -50, chest = -44, lean = 12, bow = 12, tilt = -10, at = V(0.3, -0.6, 0.7), L = V(-0.5, 0.5, -0.5), R = V(0.85, 0, 1), toe = { 0, -60 }, free = V(-0.5, -0.1, -1.1), hand = V(1.3, 0.6, 0.6), blade = V(0.25, 0.55, 0.8) },
			hit = { hip = 22, chest = 22, lean = -28, bow = -18, tilt = 6, at = V(-0.1, -1, -1.05), L = V(-0.75, 0, -2.1), R = V(0.85, 0.3, 1.1), toe = { 4, -25 }, free = V(-0.8, -0.35, -0.85) },
			follow = { hip = 42, chest = 44, lean = 18, bow = 12, tilt = 8, at = V(0, -1.2, 0.25), L = V(-0.75, 0, -2.1), R = V(0.85, 0, 1.1), toe = { 8, -40 }, free = V(-1.25, -0.25, 0.55) },
		},
		{ -- remate: la voltea por encima de la cabeza y la deja caer con todo; luego la arranca de la cadena
			stuck = true, whirl = true,
			load = { hip = -36, chest = -34, lean = 16, bow = 20, tilt = -8, at = V(0.2, -0.35, 0.55), L = V(-0.65, 0.55, -0.6), R = V(0.9, 0, 1), toe = { 0, -50 }, free = V(-0.35, 0.95, -0.6), hand = V(0.75, 1.3, 0.35), blade = V(0.3, 0.45, 0.85) },
			hit = { hip = 6, chest = 8, lean = -36, bow = -32, tilt = 2, at = V(0, -1.25, -0.75), L = V(-1, 0, -1.9), R = V(1, 0, 0.8), toe = { 12, -35 }, free = V(-0.35, -0.3, -1.15) },
			follow = { hip = 12, chest = 12, lean = -42, bow = -34, tilt = 4, at = V(-0.05, -1.38, -0.8), L = V(-1, 0, -1.9), R = V(1, 0.1, 0.8), toe = { 14, -30 }, free = V(-0.35, -0.45, -1.1) },
		},
	},
	Bate = { -- béisbol: peso en la pierna de atrás, cadera primero y el bate siempre tarde
		{ -- batazo de derecha
			load = { hip = -44, chest = -46, lean = 4, bow = 2, tilt = -10, at = V(0.3, -0.65, 0.65), L = V(-0.45, 0.5, -0.4), R = V(0.8, 0, 1), toe = { 0, -60 }, free = V(0.1, 0.1, -1), hand = V(1.2, 0.35, 0.5), blade = V(0.2, 0.9, 0.4) },
			hit = { hip = 20, chest = 14, lean = -12, bow = -8, tilt = 5, at = V(-0.1, -0.85, -0.75), L = V(-0.7, 0, -1.85), R = V(0.8, 0.35, 0.95), toe = { 6, -10 }, free = V(-0.6, -0.3, -1) },
			follow = { hip = 48, chest = 46, lean = -6, bow = -2, tilt = 12, at = V(-0.3, -0.8, -0.85), L = V(-0.7, 0, -1.85), R = V(0.8, 0.5, 0.85), toe = { 16, 15 }, free = V(-0.8, -0.2, -0.8) },
		},
		{ -- de vuelta, del revés
			load = { hip = 50, chest = 48, lean = -10, bow = -6, tilt = 14, at = V(-0.4, -0.85, -0.3), L = V(-0.7, 0, -1.2), R = V(0.65, 0.45, 0.1), toe = { 30, 25 }, free = V(-0.8, -0.2, -0.8), hand = V(-1, 0.15, -0.4), blade = V(-0.5, 0.75, 0.45) },
			hit = { hip = -16, chest = -14, lean = -14, bow = -8, tilt = -6, at = V(0.25, -0.9, -0.8), L = V(-0.75, 0.3, 0.9), R = V(0.8, 0, -1.7), toe = { 30, 0 }, free = V(-0.6, -0.2, -1) },
			follow = { hip = -46, chest = -46, lean = -6, bow = 0, tilt = -14, at = V(0.45, -0.85, -0.7), L = V(-0.75, 0.5, 0.75), R = V(0.8, 0, -1.7), toe = { 5, -16 }, free = V(-0.5, 0, -1) },
		},
		{ -- golpe de golf: desde el suelo hasta encima del hombro
			load = { hip = -50, chest = -42, lean = -20, bow = -16, tilt = -16, at = V(0.45, -1.15, -0.05), L = V(-0.65, 0.3, -0.5), R = V(0.85, 0, -0.45), toe = { 0, -50 }, free = V(0.2, -0.3, -1), hand = V(1.25, -0.75, 0.4), blade = V(0.5, -0.25, 0.75) },
			hit = { hip = 16, chest = 14, lean = -2, bow = 2, tilt = 6, at = V(-0.1, -0.4, -0.8), L = V(-0.7, 0, -1.65), R = V(0.75, 0.45, 0.65), toe = { 8, -5 }, free = V(-0.5, -0.1, -1.1) },
			follow = { hip = 44, chest = 40, lean = 14, bow = 16, tilt = 12, at = V(-0.2, 0.05, -0.7), L = V(-0.7, 0.1, -1.55), R = V(0.75, 0.7, 0.5), toe = { 20, 15 }, free = V(-0.4, 0.4, -1) },
		},
		{ -- remate: levanta la pierna, aguanta, y batea la bola fuera del estadio
			wrap = true,
			load = { hip = -52, chest = -40, lean = 6, bow = 4, tilt = -14, at = V(0.5, -0.4, 0.85), L = V(-0.05, 1.35, -0.25), R = V(0.9, 0, 1.15), toe = { -25, -75 }, free = V(0.15, 0.3, -0.95), hand = V(1.2, 0.55, 0.65), blade = V(0.1, 0.95, 0.15) },
			hit = { hip = 22, chest = 14, lean = -12, bow = -8, tilt = 6, at = V(-0.1, -1, -1.05), L = V(-0.75, 0, -2.2), R = V(0.85, 0.4, 0.9), toe = { 8, 0 }, free = V(-0.6, -0.3, -1) },
			follow = { hip = 62, chest = 54, lean = 10, bow = 8, tilt = 10, at = V(-0.25, -0.7, -1), L = V(-0.75, 0, -2.2), R = V(0.85, 0.7, 0.8), toe = { 24, 40 }, free = V(-0.9, 0.2, -0.5) },
		},
	},
}

local Strikes = { List = List }

-- Un arma o un golpe nuevos, sin poses propias, usan los de la espada.
function Strikes.get(weaponId: string, index: number): Strike
	local own = List[weaponId] or List.Espada
	return own[index] or own[(index - 1) % #own + 1]
end

return Strikes
