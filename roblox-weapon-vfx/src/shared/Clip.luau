--!strict
-- El tiempo de un golpe, en cuadros a 60 por segundo:
--     anticipación -> PAUSA -> golpe -> hitstop -> recuperación
-- Recibe una escena ya coreografiada, busca sus golpes y abre hueco para cada fase. Poses, víctima,
-- planos, efectos y daño se mueven juntos, así que nada se descuadra; lo que se alarga es la carga y
-- la salida, nunca el viaje. Es una opción: la escena que no pasa por aquí se reproduce como siempre.

local Markers = require(script.Parent.Markers)
local Types = require(script.Parent.Types)

local Clip = {}
local FPS = 60

type Timing = { windup: number, hold: number, strike: number, stop: number, rest: number }
-- windup lleva la pausa dentro; rest es lo que se AÑADE a la salida que ya trae la escena.
Clip.Sizes = {
	{ windup = 9, hold = 4, strike = 5, stop = 5, rest = 3 }, -- ligero
	{ windup = 14, hold = 5, strike = 5, stop = 8, rest = 6 }, -- medio
	{ windup = 18, hold = 10, strike = 5, stop = 12, rest = 14 }, -- remate
} :: { Timing }
-- Encadenado: el golpe anterior acaba de caer y su salida ya es la carga de este.
Clip.Chained = { windup = 5, hold = 2, strike = 5, stop = 4, rest = 0 } :: Timing
local CHAIN = 0.32 -- segundos
local SHAKE = { 0.45, 0.6, 0.84 } -- la fuerza es el cuadrado: 0,2 / 0,35 / 0,7

function Clip.size(damage: number): number
	return if damage >= 18 then 3 elseif damage >= 6 then 2 else 1
end

-- La carga aprieta un poco más durante la pausa: quieto, pero vivo.
local function tighten(load: { [string]: Vector3 }, hit: { [string]: Vector3 }): { [string]: Vector3 }
	local pose = table.clone(load)
	for _, channel in { "WS", "RA", "LA", "RT" } do
		local a, b = load[channel], hit[channel]
		if a and b then
			local d = (a - b) * 0.05
			pose[channel] = a + (if d.Magnitude > 3 then d.Unit * 3 else d)
		end
	end
	return pose
end

local function copy(list: { any }): { any }
	local out = {}
	for i, item in list do
		out[i] = table.clone(item)
	end
	return out
end

-- La chispa del contacto, encogida: señala el punto sin tapar a nadie.
local function spark(props: { [string]: any }, scale: number): { [string]: any }
	local small = table.clone(props)
	local points = {}
	for i, k in (props.Size :: NumberSequence).Keypoints do
		points[i] = NumberSequenceKeypoint.new(k.Time, k.Value * scale, k.Envelope * scale)
	end
	small.Size = NumberSequence.new(points)
	return small
end

type Strike = { load: number, hit: number, at: number, size: number, chained: boolean, lands: boolean }

-- Un golpe es un keyframe que llega acelerando ("In") con su carga justo antes, a la vez que un daño
-- o que un lanzamiento. Un corte a la carrera no lo es: no se para, solo lleva hitstop.
local function strikes(ult: any): { Strike }
	local found: { Strike } = {}
	local keys = ult.attacker
	local function find(at: number, damage: number, lands: boolean)
		for i = 3, #keys do
			local key, load = keys[i], keys[i - 1]
			if key.ease == "In" and key.t > at - 0.02 and key.t < at + 0.06 and key.t - load.t < 0.24 then
				local last = found[#found]
				if not last or last.hit ~= i then
					table.insert(found, { load = i - 1, hit = i, at = at, size = Clip.size(damage), chained = false, lands = lands })
				end
				return
			end
		end
	end
	local moments = {}
	for _, hit in ult.hits do
		table.insert(moments, { hit.at, hit.damage, true })
	end
	for _, throw in ult.throws or {} do
		table.insert(moments, { throw.at, 6, false })
	end
	for _, swing in ult.swings or {} do -- tajos cuyo daño llega después
		table.insert(moments, { swing.at, swing.damage, false })
	end
	table.sort(moments, function(a: any, b: any)
		return a[1] < b[1]
	end)
	for _, m in moments do
		find(m[1] :: number, m[2] :: number, m[3] :: boolean)
	end
	for i = 2, #found do
		found[i].chained = found[i].size == 1 and found[i].at - found[i - 1].at < CHAIN
	end
	return found
end

-- Pasa los tiempos de un decorado (`till`, `cut` y los de cada monolito) de escena a segundos desde que nace.
function Clip.set(layer: any, from: number, map: (number) -> number): any
	local copied = table.clone(layer)
	local began = map(from)
	local function since(t: number?): number?
		return if t then map(t) - began else nil
	end
	copied.dur = since(layer.till) or layer.dur
	copied.cut = since(layer.cut)
	if layer.spots then
		copied.spots = {}
		for i, spot in layer.spots do
			local moved = table.clone(spot)
			moved.at, moved.hit, moved.cut = since(spot.at), since(spot.hit), since(spot.cut)
			copied.spots[i] = moved
		end
	end
	return copied
end

function Clip.time(source: any): any
	local ult = table.clone(source)
	for _, field in { "attacker", "victim", "hits", "shots", "screen", "beats", "throws" } do
		if ult[field] then
			ult[field] = copy(ult[field])
		end
	end
	if ult.chains then
		ult.chains = { L = copy(ult.chains.L), R = copy(ult.chains.R) }
	end
	local me = ult.attacker
	local found = strikes(ult)

	-- Dónde se abre hueco: { instante, segundos }. Todo lo que va en ese instante o después se retrasa.
	local gaps: { { number } } = {}
	local function open(t: number, frames: number)
		if frames > 0 then
			table.insert(gaps, { t, frames / FPS })
		end
	end
	local function timing(s: Strike): Timing
		return if s.chained then Clip.Chained else Clip.Sizes[s.size]
	end
	for _, s in found do
		local plan = timing(s)
		local before, load, hit = me[s.load - 1], me[s.load], me[s.hit]
		open(load.t, plan.windup - plan.hold - (load.t - before.t) * FPS)
		open(load.t + 1e-4, plan.hold)
		open(hit.t, plan.strike - (hit.t - load.t) * FPS) -- un golpe de tres cuadros con viaje largo parpadea
		local follow = me[s.hit + 1]
		if s.lands and follow and follow.t - hit.t < 0.15 then -- lo lanzado ya va de camino: no espera
			open(follow.t + 1e-4, plan.rest)
		end
	end
	local function map(t: number): number
		local late = 0
		for _, gap in gaps do
			if t >= gap[1] - 1e-5 then
				late += gap[2]
			end
		end
		return t + late
	end
	-- Un plano o un efecto en mitad de un hueco no salta: se estira con él.
	local phases: { Types.Phase } = {}
	local extra = {}
	for _, s in found do
		local plan = timing(s)
		local load, hit, follow = me[s.load], me[s.hit], me[s.hit + 1]
		local held = table.clone(load)
		held.t, held.pose, held.ease, held.hold = map(load.t) + plan.hold / FPS, tighten(load.pose, hit.pose), "Out", true
		table.insert(extra, held)
		table.insert(phases, {
			size = s.size, chained = s.chained, windup = map(me[s.load - 1].t), hold = map(load.t), strike = held.t,
			impact = map(hit.t), follow = if follow then map(follow.t) else map(hit.t), stop = if s.lands then plan.stop else 0,
		})
	end
	-- Nunca se adelanta nada a la carga que se está aguantando.
	local ends = map(ult.dur)
	for _, list in { ult.beats, ult.screen } do
		for _, item in list do
			if item.layers then
				for i, layer in item.layers do
					if layer.over then -- una estela o una carga dura hasta el mismo sitio que antes
						local long = table.clone(layer)
						long.over = map(item.at + layer.over) - map(item.at)
						item.layers[i] = long
					end
					if layer.till or layer.cut or layer.spots then -- decorado: sus tiempos son de escena
						item.layers[i] = Clip.set(item.layers[i], item.at + (layer.at or 0), map)
					end
				end
			elseif item.dur then
				item.dur = math.min(map(item.at + item.dur), ends) - map(item.at)
			end
		end
	end
	for _, throw in ult.throws or {} do
		for _, field in { "at", "land", "back", "catch" } do
			if throw[field] then
				throw[field] = map(throw[field])
			end
		end
	end
	for _, list in { ult.beats, ult.screen, ult.hits, ult.shots } do
		for _, item in list do
			item.at = map(item.at)
		end
	end
	for _, list in { me, ult.victim, if ult.chains then ult.chains.L else {}, if ult.chains then ult.chains.R else {} } do
		for _, key in list do
			key.t = map(key.t)
		end
	end
	for _, key in extra do
		table.insert(me, key)
	end
	table.sort(me, function(a: any, b: any)
		return a.t < b.t
	end)
	me[1].steady, ult.victim[1].steady = true, true
	ult.dur = ends

	-- Hitstop y sacudida por tamaño; uno solo por golpe.
	local last = -1
	for _, hit in ult.hits do
		local size = Clip.size(hit.damage)
		local stop = if hit.damage < 3 then 2 elseif hit.at - last < CHAIN and size == 1 then Clip.Chained.stop else Clip.Sizes[size].stop
		local own: any = nil
		for _, beat in ult.beats do
			if math.abs(beat.at - hit.at) > 0.035 then
				continue
			end
			if beat.camera then
				beat.camera = table.clone(beat.camera)
				beat.camera.hitstop = nil
				beat.camera.decay = 0.15 + size * 0.03
				beat.camera.shake = math.min(beat.camera.shake or 0, SHAKE[size] * 0.6) -- se suman dos: el golpe y su dibujo
				if not own or beat.at > own.at then
					own = beat
				end
			end
			-- Durante el hitstop el reloj está parado: lo que salga ahora se queda clavado. Solo sale la
			-- chispa, y el estallido, el tajo y los escombros esperan a que el golpe suelte al rival.
			for i, layer in beat.layers do
				if layer.kind == "Sound" or layer.kind == "Ghost" then
					continue
				end
				local copied = table.clone(layer)
				if layer.texture == "TX_Impact_Spiky" and (layer.at or 0) == 0 then
					copied.props = spark(layer.props, if size == 3 then 0.3 else 0.5)
				elseif stop > 2 then
					copied.at = math.max(layer.at or 0, 0) + 0.04
				end
				beat.layers[i] = copied
			end
		end
		if own then
			own.camera.hitstop = stop / FPS
			own.mark = "Impact"
		end
		-- Los cuadros de impacto duran uno o dos: se apagan antes de que el hitstop los deje clavados.
		if own then
			for _, item in ult.screen do
				local d = item.at - own.at
				if item.flash and d > -0.09 and d < 0.03 and (item.kind == "Void" or item.kind == "Lines") then
					item.at = own.at + (if d < -0.03 then -0.05 else -0.0165)
					item.dur = 0.033
				end
			end
		end
		last = hit.at
	end

	-- Marcadores, y los efectos que cuelgan de ellos.
	local marks: { Types.Mark } = {}
	local function mark(at: number, name: string, size: number)
		table.insert(marks, { at = at, name = name, size = size })
		local layers, camera = Markers.build(name, size, ult.palette)
		if layers then
			table.insert(ult.beats, { at = at, mark = name, pos = if name == "ImpactEnd" then "victim" else "attacker", layers = layers, camera = camera })
		end
	end
	for i, p in phases do
		if i > 1 and not p.chained then -- la carga empieza cuando se ha soltado el golpe anterior
			p.windup = math.max(p.windup, math.min(phases[i - 1].follow + 1 / FPS, p.hold))
		end
		if not p.chained then
			mark(p.windup, "WindupStart", p.size)
			mark(p.strike - 2 / FPS, "Hold", p.size)
		end
		-- Aviso en el suelo: en la primera carga y en la de cada golpe grande.
		if i == 1 or (p.size == 3 and p.stop > 0 and not p.chained) then
			mark(p.windup + 1 / FPS, "TelegraphOn", p.size)
			mark(p.impact - 0.5 / FPS, "TelegraphOff", p.size)
		end
		mark(p.impact - 3 / FPS, "Smear", p.size)
		if p.stop > 0 then
			mark(p.impact - 1 / FPS, "HitboxOn", p.size)
			mark(p.impact, "Impact", p.size)
			mark(p.impact + 2.4 / FPS, "ImpactEnd", p.size)
			mark(p.follow, "HitboxOff", p.size)
		end
	end
	local final = phases[#phases]
	mark(if final then math.min(final.follow + 0.25, ends - 0.05) else ends - 0.05, "CancelOpen", 1)
	mark(ends, "End", 1)
	table.sort(marks, function(a: Types.Mark, b: Types.Mark)
		return a.at < b.at
	end)
	ult.marks, ult.phases = marks, phases
	return ult
end

return Clip
