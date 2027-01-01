--!strict
-- ESPADA · TRÉBOL DE ACERO. Corre, la levanta de un tajo y dibuja un trébol de cuatro hojas
-- cruzándola una vez por hoja, cada una más rápida. Salta, da dos mortales y cae con la quinta.

local Beats = require(script.Parent.Parent.Parent.Beats)
local C = require(script.Parent.Parent.Parent.Curves)
local Impact = require(script.Parent.Parent.Parent.Impact)
local Kit = require(script.Parent.Parent.Parent.UltKit)
local Marks = require(script.Parent.Marks)
local hex = C.hex
local V = Vector3.new
local F, B = Kit.F, Kit.B

local WHITE, LEAF, DEEP, STONE = hex("#ffffff"), hex("#4dff9a"), hex("#0c8f56"), hex("#8f9a94")
local RISE, FALL = 0.62, 3.84
local C0 = V(0, 0, -7) -- centro del trébol

local me, foe = Kit.actor(), Kit.actor(true)
local beats: { any }, hits: { any } = {}, { { at = RISE, damage = 5 } }

-- Se agacha con la espada detrás, sale y corta de abajo arriba sin pararse.
Kit.act(me, 0, V(0, 0, 0), F.SHOULDER)
Kit.sprint(me, 0.24, 0.45, V(0, 0, -2.9), { coil = 0.15, back = 0.5 })
Kit.blow(me, RISE, B.RISE, V(0, 0, -3), V(0, 0, -3.7), { ready = 0.5 })

Kit.act(foe, 0, V(0, 0, -6), F.GUARD)
Kit.act(foe, 0.45, V(0, 0, -6.1), F.GUARD, "InOut")
Kit.reel(foe, RISE, F.SNAP, V(0, 0.8, -6.5))
Kit.act(foe, 0.95, C0 + V(0, 2.2, 0), F.LIMP, "Out", { spin = V(40, 0, 20) })

-- Las hojas: pasa por el centro, abre la curva por fuera y vuelve a entrar por la siguiente.
local function spot(angle: number, radius: number): Vector3
	local a = math.rad(angle)
	return C0 + V(math.sin(a) * radius, 0, -math.cos(a) * radius)
end
local SWINGS = { B.CLEAVE, B.BACKHAND, B.RISE, B.BACKHAND }
local REACT = { F.REEL, F.SNAP_L, F.FOLD, F.REEL_L }
local t = 0.98
Kit.act(me, 0.84, V(0, 0, -3.4), Kit.over(B.CLEAVE.load, F.COIL), "InOut", { face = spot(0, 12) })
for i = 1, 4 do
	local angle, len = 45 + (i - 1) * 90, 0.56 - i * 0.055
	local out, tip, back = spot(angle - 24, 12), spot(angle, 15.5), spot(angle + 24, 12)
	local swing = SWINGS[i]
	-- Cruce: el tajo sale justo en el centro, sin dejar de correr.
	Kit.act(me, t, C0 + (out - C0).Unit * 0.5, Kit.over(swing.hit, if i % 2 == 0 then F.DRIVE else F.PUSH), if i == 1 then "In" else "Linear", { face = out })
	Kit.act(me, t + len * 0.18, C0 + (out - C0) * 0.5, Kit.over(swing.follow, if i % 2 == 0 then F.PUSH_L else F.DRIVE_L), "Linear", { face = out })
	Kit.act(me, t + len * 0.36, out, F.STRIDE, "Linear", { face = tip })
	-- La curva se toma tumbado hacia dentro.
	Kit.act(me, t + len * 0.52, tip, Kit.with(F.DRIVE, { RT = F.DRIVE.RT + V(0, 0, -30) }), "Linear", { face = back })
	Kit.act(me, t + len * 0.68, back, F.STRIDE_L, "Linear", { face = C0 })
	if i < 4 then
		Kit.act(me, t + len * 0.86, C0 + (back - C0) * 0.45, Kit.over(SWINGS[i + 1].load, F.DRIVE_L), "Linear", { face = C0 })
	end
	Kit.reel(foe, t, REACT[i], C0 + V(math.sin(i * 2) * 0.9, 2 + i * 0.25, math.cos(i * 3) * 0.6), { spin = V(40 - i * 25, i * 95, 20), moving = true })
	table.insert(hits, { at = t + 0.01, damage = 4 })
	table.insert(beats, { at = t, pos = C0 + V(0, 1.8, 0), camera = { shake = 0.5, roughness = 15, hitstop = 0.035, fov = 5 }, layers = Beats.join(
		Marks.cut(C0 + V(0, 1.6, 0), (out - spot(angle + 180, 12)) + V(0, if i % 2 == 0 then 9 else -7, 0), 44, LEAF, DEEP, 1.9),
		-- La hoja queda dibujada en el aire: dos arcos que se cierran en la punta.
		{ Kit.slash(C0, tip, WHITE, LEAF, 1.1, 1.5, { at = 0.05, arc = -6.5, hairs = 2, sweep = 0.16, stay = 0.95 }), Kit.slash(tip, C0, LEAF, DEEP, 1.1, 1.35, { at = len * 0.45, arc = -6.5, hairs = 2, sweep = 0.16, stay = 0.95 }) },
		{ Kit.ghost(LEAF, 0.3), Marks.sound("SFX_Swing_Heavy", 0.9 + i * 0.12), Marks.sound("SFX_Hit", 0.9 + i * 0.1) }
	) })
	t += len
end
-- Frena clavando los pies, con el rival aún en el aire a su espalda.
Kit.act(me, t, spot(325, 5), F.BRAKE, "Out", { face = C0 })
Kit.act(me, t + 0.2, spot(325, 5.4), F.BRAKE, "InOut")
local jump = t + 0.42
Kit.act(me, jump - 0.05, spot(325, 5.5), F.COIL, "InOut", { face = C0 })
Kit.act(me, jump + 0.1, C0 + V(-1.8, 7, 4), F.LAUNCH, "In")
Kit.act(me, jump + 0.3, C0 + V(-0.5, 13, 2.5), F.TUCK, "Out", { spin = V(-250, 0, 0) })
Kit.act(me, FALL - 0.2, C0 + V(0, 15, 2.6), B.PLUNGE.load, "InOut", { spin = V(-720, 0, 0) })
Kit.act(me, FALL - 0.11, C0 + V(0, 14.6, 2.7), B.PLUNGE.load, "Linear")
Kit.act(me, FALL + 0.01, C0 + V(0, 0, 2.6), B.PLUNGE.hit, "In")
Kit.act(me, FALL + 0.1, C0 + V(0, 0, 2.5), B.PLUNGE.follow, "Out")
Kit.act(me, FALL + 0.42, C0 + V(0, 0, 2.7), Kit.mix(B.PLUNGE.follow, B.PLUNGE.hit, 0.5), "InOut")
Kit.act(me, FALL + 0.68, C0 + V(0, 0, 3.6), F.FLICK, "InOut")
Kit.act(me, FALL + 1, C0 + V(0, 0, 4.2), F.VICTORY, "InOut")
Kit.rest(me, FALL + 1.5)

Kit.act(foe, jump + 0.1, C0 + V(0, 2.6, 0), F.LIMP, "InOut", { spin = V(-60, 380, 0) })
Kit.act(foe, FALL - 0.02, C0 + V(0, 3, 0), Kit.mix(F.LIMP, F.SNAP, 0.5), "InOut", { spin = V(-30, 380, 0) })
Kit.act(foe, FALL + 0.06, C0 + V(0, 0, -0.6), F.FLAT, "In", { spin = V(0, 360, 0) })
Kit.act(foe, FALL + 0.85, C0 + V(0, 0, -0.6), F.FLAT, "Linear")
Kit.act(foe, FALL + 1.2, V(0, 0, -6.6), F.KNEEL, "InOut")
Kit.rest(foe, FALL + 1.52)
table.insert(hits, { at = FALL + 0.02, damage = 24 })

for _, beat in {
	{ at = RISE, camera = { shake = 0.7, roughness = 13, hitstop = 0.06, fov = 7 }, layers = Beats.join(Marks.cut(V(0, 1, -6), V(1, 3, 0.2), 30, LEAF, DEEP, 2.2), { Marks.updraft(LEAF, 16), Marks.sound("SFX_Hit_Heavy", 1) }) },
	{ at = jump, pos = "attacker", camera = { shake = 0.6, roughness = 12, fov = 9 }, layers = Beats.join(Kit.line(spot(325, 5.5) + V(0, -2, 0), C0 + V(-0.5, 14, 2.5), { WHITE, LEAF }, 1.8, 0.5), { Kit.ring(LEAF, 30, 0.5), Kit.ghost(WHITE, 0.35), Marks.sound("SFX_Swing_Heavy", 0.7) }) },
	{ at = FALL - 0.2, pos = "attacker", layers = { Kit.glow("weapon", WHITE, LEAF, C.num(1, 9, 2), 0.2, { follow = true }), Marks.sound("SFX_Oro_Chime", 1.3) } },
	{ at = FALL + 0.01, pos = C0, camera = { shake = 1, roughness = 9, fov = 16, hitstop = 0.11 }, layers = Beats.join(
		Marks.cut(C0 + V(0, 10, 0), V(0, 1, 0.15), 54, LEAF, DEEP, 5),
		Marks.ground(1.15, LEAF, DEEP), Beats.smoke(hex("#dfeae4"), STONE), Beats.strokes(WHITE, LEAF, 6, 0.3),
		{ { kind = "Cuts", count = 4, even = true, length = 74, width = 1.1, every = 0.012, dur = 1.5, color = { WHITE, LEAF, DEEP } } },
		{ Kit.slash(C0 + V(-34, -2.6, 0), C0 + V(34, -2.6, 0), WHITE, LEAF, 2.4, 0.8, { sweep = 0.12 }), Marks.sound("SFX_Hit_Heavy", 0.5, 1) }
	) },
} :: { any } do
	table.insert(beats, beat)
end
-- Las cuatro hojas revientan a la vez cuando cae la quinta.
for i = 1, 4 do
	table.insert(beats, { at = FALL + 0.05 + i * 0.03, pos = spot(45 + (i - 1) * 90, 10), layers = Beats.join(Beats.burst(WHITE, LEAF, 14), { Marks.updraft(LEAF, 12), { kind = "Crater", count = 7, radius = 2.8, size = 1.6, hold = 1.3 } }) })
end

return Impact.finish({
	id = "FK_Espada", displayName = "Trébol de Acero", weapon = "Espada", glow = LEAF, cooldown = 9, snap = 1.25,
	dur = FALL + 1.55, hits = hits, attacker = me.keys, victim = foe.keys,
	shots = {
		{ at = 0, from = V(6, 0.4, 2.5), to = V(6.5, -0.6, -0.5), look = V(0, -0.3, -2), lookTo = V(0, 0.4, -4.6), fov = 62, fovTo = 56 },
		{ at = 0.9, from = V(20, 15, 11), to = V(-13, 24, 15), look = C0, lookTo = C0, fov = 66, fovTo = 70, ease = "Linear" },
		{ at = jump - 0.2, from = V(9, -1, 6), to = V(10, 1, 7), look = "both", lookTo = "both", fov = 74, fovTo = 80 },
		{ at = FALL - 0.06, from = V(12, 2, 4), to = V(14, 5, 7), look = C0 + V(0, 3, 0), lookTo = C0, fov = 74, fovTo = 62, ease = "Out" },
	},
	screen = {
		{ kind = "Dim", at = 0.9, dur = 2.1, amount = { 0, 0.3, 0.3, 0 } },
		{ kind = "Fill", flash = true, at = FALL + 0.1, dur = 0.18, color = LEAF, trans = { 0.55, 1 } },
	},
	beats = beats,
}, {
	clear = true, palette = { light = WHITE, color = LEAF, dark = hex("#06301f"), dust = STONE },
	charge = { { t + 0.05, jump } }, kicks = { 0.24, 0.9, jump }, runs = { { 0.26, 0.5 }, { 1, t - 0.1 } }, frames = { FALL + 0.01 },
})
