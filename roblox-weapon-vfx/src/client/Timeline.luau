--!strict
-- Reloj propio por golpe. Todos los layers leen de aquí, así que un hitstop congela
-- arcos, partículas y cues a la vez sin tocar el resto del juego.
-- (TweenService no sirve: no se puede congelar en grupo.)

local RunService = game:GetService("RunService")

type Clip = { from: number, dur: number, update: (alpha: number, t: number) -> boolean?, finish: (() -> ())? }
type Cue = { at: number, run: () -> () }

local Timeline = {}
Timeline.__index = Timeline

export type Timeline = typeof(setmetatable(
	{} :: {
		clock: number,
		frozen: number,
		cues: { Cue },
		clips: { Clip },
		emitters: { [ParticleEmitter]: number },
	},
	Timeline
))

local active: { [Timeline]: boolean } = {}

function Timeline.new(elapsed: number?): Timeline
	return setmetatable({
		clock = elapsed or 0,
		frozen = 0,
		cues = {},
		clips = {},
		emitters = {},
	}, Timeline)
end

function Timeline.at(self: Timeline, time: number, run: () -> ())
	table.insert(self.cues, { at = time, run = run })
	active[self] = true
end

-- update recibe alpha 0..1 y los segundos transcurridos; si devuelve true, termina antes.
function Timeline.clip(self: Timeline, dur: number, update: (alpha: number, t: number) -> boolean?, finish: (() -> ())?)
	local clip: Clip = { from = self.clock, dur = dur, update = update, finish = finish }
	table.insert(self.clips, clip)
	active[self] = true
	local ok, err = pcall(update, 0, 0)
	if not ok then
		warn("[CombatVFX] clip:", err)
	end
end

function Timeline.freeze(self: Timeline, seconds: number)
	if seconds <= 0 then
		return -- sin esto los emisores quedarían parados para siempre
	end
	if self.frozen <= 0 then
		for emitter in self.emitters do
			emitter.TimeScale = 0
		end
	end
	self.frozen = math.max(self.frozen, seconds)
end

function Timeline.trackEmitter(self: Timeline, emitter: ParticleEmitter, timeScale: number)
	self.emitters[emitter] = timeScale
	emitter.TimeScale = if self.frozen > 0 then 0 else timeScale
end

function Timeline.untrackEmitter(self: Timeline, emitter: ParticleEmitter)
	self.emitters[emitter] = nil
end

function Timeline.cancel(self: Timeline)
	table.clear(self.cues)
	local clips = self.clips
	self.clips = {}
	for _, clip in clips do
		if clip.finish then
			pcall(clip.finish)
		end
	end
	active[self] = nil
end

function Timeline.step(self: Timeline, dt: number)
	if self.frozen > 0 then
		self.frozen -= dt
		if self.frozen > 0 then
			return
		end
		dt = -self.frozen
		self.frozen = 0
		for emitter, scale in self.emitters do
			emitter.TimeScale = scale
		end
	end
	self.clock += dt

	-- Clips primero: un cue de este frame ya arranca su clip en alpha 0.
	for i = #self.clips, 1, -1 do
		local clip = self.clips[i]
		if not clip then
			continue
		end
		local t = self.clock - clip.from
		local ok, stop = pcall(clip.update, math.clamp(t / clip.dur, 0, 1), t)
		if not ok then
			warn("[CombatVFX] clip:", stop)
		end
		if t >= clip.dur or stop or not ok then
			table.remove(self.clips, i)
			if clip.finish then
				pcall(clip.finish)
			end
		end
	end

	local due = {} :: { Cue }
	for i = #self.cues, 1, -1 do
		if self.cues[i].at <= self.clock then
			table.insert(due, table.remove(self.cues, i) :: Cue)
		end
	end
	table.sort(due, function(a: Cue, b: Cue)
		return a.at < b.at
	end)
	for _, cue in due do
		local ok, err = pcall(cue.run)
		if not ok then
			warn("[CombatVFX] cue:", err)
		end
	end

	if #self.cues == 0 and #self.clips == 0 then
		active[self] = nil
	end
end

function Timeline.count(): number
	local n = 0
	for _ in active do
		n += 1
	end
	return n
end

function Timeline.stepAll(dt: number)
	for timeline in table.clone(active) do
		timeline:step(dt)
	end
end

RunService.PreRender:Connect(Timeline.stepAll)

return Timeline
