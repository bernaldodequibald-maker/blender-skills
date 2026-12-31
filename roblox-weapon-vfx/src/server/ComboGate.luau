--!strict
-- Decide si un ataque es legal. Sin instancias, para poder probarlo aislado.

export type Step = { windup: number, active: number, recover: number, cancel: number }
export type Gate = { step: number, readyAt: number, cancelAt: number, seq: number }

local ComboGate = {}

local TOLERANCE = 0.06 -- cuánto puede adelantarse un golpe
local SLACK = 0.1 -- cuánto retraso de un paquete NO se cobra a los siguientes
local GRACE = 0.25 -- margen al borde del reinicio: ahí decide el número que vio el jugador

function ComboGate.new(): Gate
	return { step = 0, readyAt = 0, cancelAt = 0, seq = 0 }
end

function ComboGate.validSeq(seq: any): boolean
	return type(seq) == "number" and seq == seq and seq % 1 == 0 and seq >= 1 and seq < 2 ^ 31
end

-- `wanted` es el golpe que el cliente ya está dibujando. Se acepta ese o ninguno: así los dos
-- lados nunca ejecutan golpes distintos. Devuelve el índice, o nil si no toca.
-- readyAt se acumula sobre sí mismo: adelantarse no regala DPS y retrasarse no penaliza.
function ComboGate.try(gate: Gate, seq: number, wanted: any, now: number, steps: { Step }, comboReset: number): number?
	if seq <= gate.seq or now < gate.readyAt - TOLERANCE then
		return nil
	end
	local gap = now - gate.readyAt
	local following = gate.step % #steps + 1
	local continues = wanted == following and gap <= comboReset + GRACE
	local restarts = wanted == 1 and gap >= comboReset - GRACE
	if not continues and not restarts then
		return nil
	end
	local step: number = wanted
	local data = steps[step]
	local start = math.max(gate.readyAt, now - SLACK)
	gate.seq = seq
	gate.step = step
	gate.readyAt = start + data.windup + data.active + data.recover
	gate.cancelAt = start + data.cancel
	return step
end

-- ¿Puede pasar ya a dash o bloqueo?
function ComboGate.open(gate: Gate, now: number): boolean
	return now >= math.min(gate.cancelAt, gate.readyAt) - TOLERANCE
end

-- Nada de atacar antes de `untilTime`. Cancelar nunca adelanta el golpe siguiente.
function ComboGate.hold(gate: Gate, untilTime: number)
	gate.readyAt = math.max(gate.readyAt, untilTime)
end

return ComboGate
