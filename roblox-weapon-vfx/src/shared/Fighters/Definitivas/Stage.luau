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

-- Atado: los brazos pegados al cuerpo.
Stage.BOUND = Kit.with(Forms.Stances.FOLD, { RA = Vector3.new(-6, 0, 1), RE = Vector3.new(24, 0, 0), LA = Vector3.new(-6, 0, -1), LE = Vector3.new(24, 0, 0), WS = Vector3.new(-8, 0, 0), HD = Vector3.new(14, 0, 0) }) :: Pose

-- Por encima de la cabeza: del tirón abajo, de cara, a la descarga del otro lado.
Stage.OVER = { load = Kit.mix(Forms.Blows.HAUL.hit, Forms.Blows.HAUL.load, 0.2), hit = Forms.Blows.CHOP.hit, follow = Forms.Blows.CHOP.follow } :: Forms.Blow

-- Estocada y pinchazo a dos manos. La muñeca gira mucho más despacio que el brazo, así que de la carga
-- al golpe el antebrazo apenas cambia de orientación: la punta mira al frente todo el camino.
local V = Vector3.new
local function thrust(load: { [string]: any }, hit: { [string]: any }): Forms.Blow
	local base = { hip = 30, lean = -28, bow = -12, tilt = 9, at = V(-0.2, -1.2, -1.3), L = V(-0.7, 0, -2.5), R = V(0.9, 0.3, 1.35), toe = { 4, -18 }, hl = V(0, 0, 0), blade = V(0, 0.06, -1), grip = 1.1 }
	local function shape(own: { [string]: any }): any
		local all: { [string]: any } = table.clone(base :: any)
		for key, value in own do
			all[key] = value
		end
		return all
	end
	return {
		load = Sculpt.pose(shape(load)),
		hit = Sculpt.pose(shape(hit)),
		follow = Sculpt.pose(shape({ hip = 40, chest = hit.chest, lean = -33, tilt = 12, at = V(-0.3, -1.25, -1.45), hr = hit.hr + V(-0.1, -0.05, -0.15) })),
	}
end
Stage.LUNGE = thrust(
	{ hip = -26, chest = -14, lean = -16, bow = -6, tilt = -13, at = V(0.4, -1.15, 0.9), L = V(-0.6, 0, -1.1), R = V(0.95, 0, 1.25), toe = { -5, -72 }, hr = V(0.69, -0.19, -0.19), grip = 1.2 },
	{ chest = 4.5, hr = V(-0.53, 0.09, -1.06) }
)
-- Ya abierto: los pies no se mueven, trabajan la cintura y los brazos.
Stage.JAB = thrust(
	{ hip = 2, chest = -34, lean = -14, bow = -6, tilt = -4, at = V(-0.2, -1.15, -1.2), hr = V(0.17, -1.18, -0.26), grip = 1.2 },
	{ chest = 21, hr = V(-0.83, 0.3, -1.27) }
)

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
