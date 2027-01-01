--!strict
-- Lo que comparten las siete: la pausa viva, la cadena y el cierre de la escena.

local C = require(script.Parent.Parent.Parent.Curves)
local Forms = require(script.Parent.Parent.Parent.Forms)
local Impact = require(script.Parent.Parent.Parent.Impact)
local Kit = require(script.Parent.Parent.Parent.UltKit)
local Sculpt = require(script.Parent.Parent.Parent.Sculpt)

local Stage = {}

type Pose = { [string]: Vector3 }

-- Llega a una postura en `t` y la aguanta hasta `to`, apretando un poco más: quieto, pero vivo.
function Stage.hold(m: any, t: number, to: number, spot: Vector3, base: Pose, toward: Pose?, o: { [string]: any }?)
	Kit.act(m, t, spot, base, "Out", o)
	Kit.act(m, to, spot, Kit.mix(base, toward or Kit.IDLE, if toward then 0.16 else 0.07), "Linear")
end

-- La diestra aparta la guadaña: asta casi de pie y por fuera, para que trabaje la otra mano.
local SIDE: Pose = Sculpt.pose({
	hip = 0, chest = 0, lean = 0, bow = 0, tilt = 0, at = Vector3.zero, L = Vector3.new(-0.6, 0, 0), R = Vector3.new(0.6, 0, 0),
	hr = Vector3.new(2.1, -0.5, -0.35), hl = Vector3.new(-1.2, -1, 0), blade = Vector3.new(0.3, 0.9, -0.3),
})
function Stage.aside(pose: Pose): Pose
	return Kit.with(pose, { RA = SIDE.RA, RE = SIDE.RE, RW = SIDE.RW, AB = SIDE.AB })
end
function Stage.held(move: Forms.Blow): Forms.Blow
	return { load = Stage.aside(move.load), hit = Stage.aside(move.hit), follow = Stage.aside(move.follow) }
end

-- Atado: los brazos pegados al cuerpo.
Stage.BOUND = Kit.with(Forms.Stances.FOLD, { RA = Vector3.new(-6, 0, 1), RE = Vector3.new(24, 0, 0), LA = Vector3.new(-6, 0, -1), LE = Vector3.new(24, 0, 0), WS = Vector3.new(-8, 0, 0), HD = Vector3.new(14, 0, 0) }) :: Pose

local V = Vector3.new

-- Un golpe con el recorrido a la vista: la carga sale de ocho cuadros antes del contacto y el cuerpo entero
-- acompaña. `to` es donde está el atacante al tocar; a partir de ahí frena, no sigue de largo.
-- o: ready = llega a la carga; rest = se asienta; face, turn, spin; slide = cuánto se pasa de `to`.
function Stage.blow(m: any, at: number, move: Forms.Blow, from: Vector3, to: Vector3, o: { [string]: any }?)
	local extra: { [string]: any } = o or {}
	local way = V(to.X - from.X, 0, to.Z - from.Z)
	local dir = if way.Magnitude > 0.1 then way.Unit else Vector3.zero
	local ready, go = extra.ready or at - 0.36, at - 0.13
	local last = m.keys[#m.keys].t
	if ready > last + 0.03 then
		Kit.act(m, ready, from, Kit.mix(move.load, move.hit, 0.12), "InOut", { face = extra.face, turn = extra.turn, spin = extra.spin })
	end
	Kit.act(m, go, from - dir * 0.15, move.load, "Linear", { face = extra.face, spin = extra.spin })
	local mid = (move :: any).mid
	if mid then
		Kit.act(m, at - 0.05, from:Lerp(to, 0.4), mid, "In")
	end
	Kit.act(m, at + 0.015, to, move.hit, if mid then "Linear" else "In", { turn = extra.whip, spin = extra.snap })
	local past = to + dir * (extra.slide or 0.3) + V(0, extra.sink or 0, 0)
	Kit.act(m, at + 0.13, past, move.follow, "Out")
	if extra.rest then
		Kit.act(m, extra.rest, past, Kit.mix(move.follow, move.hit, 0.25), "InOut")
	end
end

-- Las mismas posturas, menos dobladas: piernas y espalda no llegan al tope.
function Stage.calm(pose: Pose, k: number?): Pose
	return Kit.mix(pose, Forms.Stances.STANCE, k or 0.3)
end

-- Contra el suelo: cae, rebota a `up` studs y se queda tendido. `spin`: vueltas que ya trae dadas.
function Stage.crash(m: any, at: number, spot: Vector3, up: number, spin: number?)
	local whole = spin or 0
	local way = if spot.Z > -5 then 1 else -1 -- sigue hacia donde iba
	Kit.act(m, at, spot, Forms.Stances.FLAT, "In", { spin = V(whole, 0, 0) })
	Kit.act(m, at + 0.16, spot + V(0, up, 0.7 * way), Kit.mix(Forms.Stances.LIMP, Forms.Stances.FLAT, 0.5), "Out", { spin = V(whole + 30, 0, 0) })
	Kit.act(m, at + 0.34, spot + V(0, 0, 1.3 * way), Forms.Stances.FLAT, "In", { spin = V(whole, 0, 0) })
	Kit.act(m, at + 0.7, spot + V(0, 0, 1.5 * way), Forms.Stances.FLAT, "Out")
end

-- Dos claves casi a la vez: la punta espera la pausa del golpe en el mismo sitio y sale con él.
function Stage.wait(list: { any }, t: number, spot: Vector3, out: number?, wrap: number?)
	table.insert(list, { t = t, spot = spot, out = out or 1, wrap = wrap })
	table.insert(list, { t = t + 2e-4, spot = spot, out = out or 1, wrap = wrap })
end

function Stage.key(list: { any }, t: number, spot: Vector3, out: number?, wrap: number?)
	table.insert(list, { t = t, spot = spot, out = out or 1, wrap = wrap })
end

-- colors = { luz, color, sombra, polvo }
function Stage.finish(ult: any, colors: { string }, extra: { [string]: any }?): any
	ult.glow = C.hex(colors[2])
	ult.cooldown = ult.cooldown or 60
	ult.snap = 1.2
	ult.screen = ult.screen or {}
	ult.beats = ult.beats or {}
	table.sort(ult.hits, function(a: any, b: any)
		return a.at < b.at
	end)
	local options: { [string]: any } = extra or {}
	options.clear = true
	options.palette = { light = C.hex(colors[1]), color = C.hex(colors[2]), dark = C.hex(colors[3]), dust = C.hex(colors[4]) }
	return Impact.finish(ult, options)
end

return Stage
