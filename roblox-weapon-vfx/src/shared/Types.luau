--!strict
-- Tipos compartidos. Un "Layer" es una tabla de datos: la lógica vive en client/Layers.

export type Layer = {
	kind: string, -- "Mesh" | "Flurry" | "Cuts" | "Shards" | "Detonate" | "Emit" | "Beam" | "Trail" | "Ghost" | "Crater" | "Cracks" | "Spikes" | "Debris" | "Decal" | "Light" | "Sound"
	at: number?, -- segundos desde el ancla de su fase
	dur: number?, -- vida del layer
	tier: number?, -- calidad mínima: 1 siempre, 2 media, 3 alta
	only: string?, -- "light" (golpes 1-3) | "finisher" (golpe 4)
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
}

export type CameraSpec = {
	shake: number, -- 0..1, trauma que se suma
	roughness: number,
	hitstopScale: number, -- multiplica step.hitstop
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
	active: number, -- duración del tajo y de la hitbox
	recover: number,
	damage: number,
	hitstop: number,
	hitboxSize: Vector3,
	hitboxOffset: Vector3, -- relativo al root; -Z es adelante
	slam: boolean?, -- golpea el suelo aunque falle
	finisher: boolean?,
}

export type Weapon = {
	id: string,
	comboReset: number,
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

return {}
