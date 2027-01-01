--!strict
-- Tipos compartidos. Un "Layer" es una tabla de datos: la lógica vive en client/Layers.

export type Layer = {
	kind: string, -- "Mesh" | "Flurry" | "Cuts" | "Shards" | "Detonate" | "Emit" | "Beam" | "Trail" | "Ghost" | "Crater" | "Cracks" | "Spikes" | "Debris" | "Decal" | "Light" | "Sound"
	at: number?, -- segundos desde el ancla de su fase
	dur: number?, -- vida del layer
	tier: number?, -- calidad mínima: 1 siempre, 2 media, 3 alta
	only: string?, -- "light" (golpes 1-3) | "finisher" (golpe 4)
	steps: { number }?, -- solo en estos golpes del combo
	onWhiff: boolean?, -- solo en `linger`: suena también si el golpe falla
	frame: string?, -- "swing" | "impact" | "ground" | "root"
	[string]: any,
}

export type ScreenFrame = {
	dur: number,
	brightness: number?,
	contrast: number?,
	saturation: number?,
	tint: Color3?,
	fill: Color3?, -- silueta de atacante y víctima
	outline: Color3?,
	second: Color3?, -- relleno de la víctima, si es distinto
}

export type CameraSpec = {
	shake: number, -- 0..1, trauma que se suma
	roughness: number,
	hitstopScale: number, -- multiplica step.hitstop
	decay: number?, -- segundos que tarda en apagarse la sacudida
	fov: number, -- grados; negativo = golpe hacia dentro
	vignette: number?, -- 0..1
	vignetteColor: Color3?,
	frames: { ScreenFrame },
}

export type Skin = {
	id: string,
	displayName: string,
	phases: {
		anticipation: { Layer },
		slash: { Layer },
		impact: { Layer },
		ground: { Layer },
		linger: { Layer },
		climax: { Layer }?, -- solo remates: segundo golpe visual, `climaxAt` s tras el impacto
	},
	climaxAt: number?,
	camera: { light: CameraSpec, finisher: CameraSpec, climax: CameraSpec? },
	glow: Color3?, -- filo del arma que dibuja client/Carry
	weapons: { [string]: any }?, -- campos que cambian con un arma concreta: { Espada = { phases, camera, climaxAt, glow } }
}

export type Profile = {
	kind: string, -- "arc" | "line"
	sweep: number?, -- grados, solo arc
	width: number, -- fracción del radio
}

export type Step = {
	profile: string,
	radius: number, -- studs: alcance visual
	roll: number, -- inclinación del plano del tajo, en grados
	pitch: number?,
	yaw: number?,
	height: number?,
	windup: number, -- anticipación: el tajo empieza aquí
	hold: number, -- pausa al final de la carga, dentro de windup
	active: number, -- duración del tajo y de la hitbox
	recover: number,
	damage: number,
	hitstop: number,
	hitboxSize: Vector3,
	hitboxOffset: Vector3, -- relativo al root; -Z es adelante
	pull: number?, -- arrastra a la víctima hasta dejarla a estos studs
	slam: boolean?, -- golpea el suelo aunque falle
	finisher: boolean?,
	-- Los completa Weapons si no los pones:
	cancel: number, -- desde aquí se puede salir con dash o bloqueo
	stun: number, -- aturdimiento de la víctima, sin contar el hitstop
	push: number, -- studs/s con que sale despedida (0 = no se mueve)
}

export type Weapon = {
	id: string,
	comboReset: number,
	carry: boolean?, -- client/Carry la dibuja en la mano durante el combate
	gait: boolean?, -- usa la carrera de client/Gait
	build: string?, -- "heavy", "light", "long", "fists" o "reap": cómo lleva el cuerpo al correr y frenar
	steps: { Step },
}

export type SwingInfo = {
	character: Model,
	weaponId: string,
	skinId: string,
	step: number,
	seq: number,
	elapsed: number?,
}

export type HitInfo = {
	character: Model,
	weaponId: string,
	skinId: string,
	step: number,
	seq: number,
	victims: { Model },
	positions: { Vector3 },
}

-- ULTIMATES ------------------------------------------------------------------------------
-- Espacio "stage": origen en el atacante, -Z hacia la víctima, suelo en Y = -3 (R6).

export type PoseKey = {
	t: number,
	-- Grados por articulación: RA LA RL LL HD RT (raíz) y, solo R15, RE LE RK LK.
	-- X+ levanta un brazo o pierna hacia delante. PS desplaza el cuerpo, en studs.
	pose: { [string]: Vector3 },
	ease: string?, -- "InOut" (por defecto) | "Out" | "In" | "Linear" | "Hold"
	cut: boolean?, -- lo marca Poser.resolve: salto de plano
	steady: boolean?, -- en el primero: la escena pasó por shared/Clip (ver Poser, FASES)
	hold: boolean?, -- pausa de carga: lo pone Clip
	made: boolean?, -- pose esculpida: ya trae su propia carga (ver UltKit)
}

export type Shot = {
	at: number, -- dura hasta el plano siguiente
	from: Vector3,
	to: Vector3?,
	look: any, -- Vector3 | "attacker" | "victim" | "both"
	lookTo: any?,
	lift: Vector3?, -- desplaza el punto de mira
	rel: string?, -- "attacker" | "victim": la cámara lo acompaña
	via: Vector3?, -- punto por el que se curva el viaje de `from` a `to`
	orbit: number?, -- grados que gira alrededor del actor (rel) o de `pivot`
	pivot: Vector3?,
	sway: number?, -- studs de temblor de cámara en mano
	fov: number?,
	fovTo: number?,
	roll: number?,
	rollTo: number?,
	ease: string?,
}

export type UltBeat = {
	at: number,
	pos: any?, -- igual que Shot.look; por defecto la víctima
	radius: number?,
	roll: number?,
	layers: { Layer },
	mark: string?, -- marcador que lo dispara (ver shared/Markers)
	camera: {
		decay: number?, -- segundos que tarda en apagarse la sacudida
		shake: number?, roughness: number?, hitstop: number?, fov: number?,
		frames: { ScreenFrame }?, vignette: number?, vignetteColor: Color3?,
	}?,
}

-- El arma sale de la mano en `at`, llega a `to` en `land`, se queda (o sigue girando) hasta `back`
-- y vuelve a la mano en `catch`. Con spin gira como un disco; si no, va de punta y se clava.
export type Throw = {
	at: number, land: number, to: Vector3, catch: number, back: number?,
	spin: number?, -- vueltas por segundo
	tilt: number?, -- grados que se tumba el disco (90 = de canto)
	arc: number?, -- studs que sube a mitad de camino
}

-- Un golpe, en segundos del reloj de la escena (el hitstop va aparte, en cuadros).
export type Phase = {
	size: number, -- 1 ligero, 2 medio, 3 remate
	windup: number, hold: number, strike: number, impact: number, follow: number,
	stop: number, chained: boolean,
}
export type Mark = { at: number, name: string, size: number }

-- Un instante de la punta de una cadena, en la escena. out: 0 cuelga, 1 va a `spot`; wrap: 0 a 1,
-- cuánto lleva enroscada al cuerpo de la víctima. Ver client/Chains.
export type ChainKey = { t: number, spot: Vector3, out: number?, wrap: number? }

export type Ultimate = {
	id: string,
	displayName: string,
	dur: number,
	hits: { { at: number, damage: number, weight: number? } }, -- los aplica el servidor
	attacker: { PoseKey },
	victim: { PoseKey },
	shots: { Shot },
	screen: { Layer }, -- ver client/ScreenFX
	beats: { UltBeat },
	snap: number?, -- rapidez del cuerpo (1 = normal): muelles, anticipación y estirón
	palette: any?, -- colores de shared/Impact
	phases: { Phase }?, -- golpes con sus fases, puestos por shared/Clip
	swings: { { at: number, damage: number } }?, -- golpes cuyo daño llega más tarde: también llevan carga
	marks: { Mark }?,
	cooldown: number?, -- segundos; solo habilidades de luchador
	charged: boolean?, -- gasta la barra de ulti
	weapon: string?, -- arma que se ve en la mano durante la escena: ver client/Arms
	glow: Color3?, -- color de sus filos y de su estela
	throws: { Throw }?,
	chains: { [string]: { ChainKey } }?, -- L sale de la mano izquierda y R de la culata
}

export type UltInfo = {
	attacker: Model,
	victim: Model,
	skinId: string,
	stage: CFrame,
	elapsed: number?,
}

return {}
