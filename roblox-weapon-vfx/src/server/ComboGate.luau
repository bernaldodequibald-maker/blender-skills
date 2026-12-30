--!strict
-- Decide si un ataque es legal. Sin instancias, para poder probarlo aislado.

export type Step = { windup: number, active: number, recover: number }
export type Gate = { step: number, readyAt: number, seq: number }

local ComboGate = {}

local TOLERANCE = 0.06 -- jitter de red permitido entre golpes

function ComboGate.new(): Gate
	return { step = 0, readyAt = 0, seq = 0 }
end

function ComboGate.validSeq(seq: any): boolean
	return type(seq) == "number" and seq == seq and seq % 1 == 0 and seq >= 1 and seq < 2 ^ 31
end

-- Devuelve el índice aceptado, o nil si llega demasiado pronto o repetido.
-- readyAt se acumula sobre sí mismo: adelantarse TOLERANCE en cada golpe no regala DPS.
function ComboGate.try(gate: Gate, seq: number, now: number, steps: { Step }, comboReset: number): number?
	if seq <= gate.seq or now < gate.readyAt - TOLERANCE then
		return nil
	end
	local step = if now - gate.readyAt > comboReset then 1 else gate.step % #steps + 1
	local data = steps[step]
	gate.seq = seq
	gate.step = step
	gate.readyAt = math.max(now, gate.readyAt) + data.windup + data.active + data.recover
	return step
end

return ComboGate
