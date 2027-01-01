--!strict
-- LANZA · GARROCHA DEL DESTINO. Coge carrerilla, salta con la lanza de garrocha y le cae con los
-- dos pies; la hace girar con las dos puntas, la clava contra el suelo y se la lleva de un lanzamiento.

local Beats = require(script.Parent.Parent.Parent.Beats)
local C = require(script.Parent.Parent.Parent.Curves)
local Impact = require(script.Parent.Parent.Parent.Impact)
local Kit = require(script.Parent.Parent.Parent.UltKit)
local Marks = require(script.Parent.Marks)
local hex = C.hex
local V = Vector3.new

local F, B = Kit.F, Kit.B
local WHITE, CYAN, NAVY, STONE = hex("#ffffff"), hex("#3fd0ff"), hex("#0c4f96"), hex("#8a929c")
local PLANT, KICK, LOW, SIDE, UP, SLAM, HURL, NAIL = 0.92, 1.26, 1.66, 1.9, 2.2, 2.66, 3.3, 3.42

local me, foe = Kit.actor(), Kit.actor(true)
local beats: { any } = {}

-- Brinco atrás para coger distancia, carga y carrera.
Kit.act(me, 0, V(0, 0, 0), F.READY)
Kit.act(me, 0.1, V(0, 0, 0), F.SQUAT, "Out")
Kit.act(me, 0.24, V(0, 1.7, 3.6), F.PERCH, "Out")
Kit.act(me, 0.38, V(0, 0, 7), F.LANDING, "In")
Kit.sprint(me, 0.56, PLANT - 0.02, V(0, 0, 0.4), { coil = 0.47, back = 0.3 })
-- Clava la punta, el cuerpo sube por encima y salen las piernas.
Kit.act(me, PLANT + 0.06, V(0, 0.9, -0.6), F.VAULT, "Out")
Kit.act(me, PLANT + 0.2, V(0, 4.6, -2), Kit.with(F.VAULT, { RT = F.VAULT.RT + V(34, 0, 0) }), "InOut")
Kit.act(me, KICK - 0.07, V(0, 5, -3), B.KICK.load, "Linear")
Kit.act(me, KICK + 0.015, V(0, 3.2, -5.2), B.KICK.hit, "In")
Kit.act(me, KICK + 0.1, V(0, 2.8, -5.8), B.KICK.follow, "Out")
Kit.act(me, 1.44, V(0, 0, -6.6), F.LANDING, "In")

Kit.act(foe, 0, V(0, 0, -6), F.GUARD)
Kit.act(foe, 0.7, V(0, 0, -6), F.GUARD, "InOut")
Kit.act(foe, KICK - 0.1, V(0, 0, -6.3), Kit.with(F.GUARD, { HD = V(34, 0, 0) }), "Out")
Kit.reel(foe, KICK, F.SNAP, V(0, 0, -8.6))
Kit.act(foe, 1.5, V(0, 0, -10.6), F.REEL, "Out")

-- Con las dos puntas: regatón a los tobillos, asta al costado y moharra hacia arriba.
Kit.blow(me, LOW, B.BACKSWING, V(0, 0, -7), V(0, 0, -7.9), { ready = 1.53 })
Kit.blow(me, SIDE, B.SWING, V(0, 0, -7.9), V(0, 0, -8.5), { turn = 160, whip = 200 })
Kit.blow(me, UP, B.GOLF, V(0, 0, -8.5), V(0, 0, -9.2))
Kit.reel(foe, LOW, F.LIMP, V(0, 1.1, -11), { spin = V(34, 0, 36) })
Kit.reel(foe, SIDE, F.REEL, V(0.8, 1.9, -11.6), { spin = V(20, 130, 50), moving = true })
Kit.reel(foe, UP, F.FOLD, V(0, 3.4, -12), { spin = V(0, 340, 0), moving = true })
Kit.act(foe, SLAM - 0.08, V(0, 9.6, -12.4), F.LIMP, "Out", { spin = V(40, 360, 0) })
-- Sube detrás girando y la baja de un asta.
Kit.act(me, 2.34, V(0, 0, -9.2), F.COIL, "Out")
Kit.act(me, 2.43, V(0, 5, -9.3), F.LAUNCH, "In")
Kit.act(me, SLAM - 0.09, V(0, 12.4, -9.6), B.CHOP.load, "Out", { spin = V(-360, 0, 0) })
Kit.act(me, SLAM + 0.015, V(0, 11.4, -9.8), B.CHOP.hit, "In")
Kit.act(me, SLAM + 0.1, V(0, 10.8, -9.6), B.CHOP.follow, "Out")
Kit.act(me, 2.94, V(0, 0, -6), F.LANDING, "In")
Kit.reel(foe, SLAM, F.FOLD, V(0, 8, -12.6), { spin = V(20, 360, 0), moving = true })
Kit.act(foe, SLAM + 0.17, V(0, 0, -13), F.FLAT, "In", { spin = V(0, 360, 0) })
Kit.act(foe, 3.1, V(0, 4.4, -13.6), F.LIMP, "Out", { spin = V(10, 360, 0) }) -- rebota
Kit.act(foe, NAIL - 0.02, V(0, 4, -14), Kit.mix(F.LIMP, F.SNAP, 0.4), "InOut")
-- Jabalina: la alcanza a mitad del bote y se la lleva.
Kit.act(me, 3.06, V(0, 0, -5.6), Kit.mix(B.HURL.load, B.HURL.hit, 0.14), "Out")
Kit.act(me, HURL - 0.08, V(0, 0, -5.3), Kit.mix(B.HURL.load, B.HURL.hit, -0.12), "Linear")
Kit.act(me, HURL + 0.015, V(0, 0, -7), B.HURL.hit, "In")
Kit.act(me, HURL + 0.11, V(0, 0, -7.7), B.HURL.follow, "Out")
Kit.act(me, 3.75, V(0, 0, -7.7), Kit.mix(B.HURL.follow, F.SKID, 0.4), "InOut")
Kit.act(me, 4.06, V(0, 0, -7), F.TAUNT, "InOut")
Kit.act(me, 4.34, V(0, 0, -5), F.RAISE, "InOut") -- la lanza vuelve a la mano
Kit.act(me, 4.56, V(0, 0, -2), F.VICTORY, "InOut")
Kit.rest(me, 4.95)
Kit.reel(foe, NAIL, F.THROWN, V(0, 3, -17), { moving = true })
Kit.act(foe, 3.74, V(0, 0.7, -44), F.THROWN, "Linear")
Kit.act(foe, 3.84, V(0, 0, -46), F.FLAT, "Out")
Kit.act(foe, 4.05, V(0, 0, -46), F.FLAT, "Linear")
Kit.act(foe, 4.07, V(0, 0, -9), F.SPENT, "Linear") -- corte de cámara
Kit.act(foe, 4.5, V(0, 0, -8), F.KNEEL, "InOut")
Kit.rest(foe, 4.97)

local function poke(at: number, from: Vector3, to: Vector3, size: number)
	table.insert(beats, { at = at, camera = { shake = 0.55, roughness = 14, hitstop = 0.045 }, layers = Beats.join(Marks.ray(from, to, CYAN, NAVY, 1.5, 3, size), Beats.burst(WHITE, CYAN, 9), { Marks.sound("SFX_Hit_Heavy", 1.1), Marks.sound("SFX_Swing_Heavy", 1.2, 0.7) }) })
end
poke(LOW, V(-6, -2, -9), V(7, -2, -11.5), 6)
poke(SIDE, V(7, 1, -9), V(-8, 2, -12), 7)
poke(UP, V(0, -2.6, -10), V(0, 15, -12.6), 8)
for _, beat in {
	{ at = PLANT, pos = V(0, 0, -2.4), camera = { shake = 0.4, roughness = 14 }, layers = { { kind = "Crater", count = 7, radius = 1.8, size = 1.1, hold = 1.2 }, Kit.ring(CYAN, 16, 0.3), { kind = "Debris", floor = true, count = 8, speed = 14, up = 26, size = 0.6, dur = 1, ring = 1 }, Marks.sound("SFX_Hit", 0.7) } },
	{ at = PLANT + 0.08, pos = "attacker", layers = { Marks.trail(CYAN, NAVY, 20, 0.35, 2.4), Kit.ghost(CYAN, 0.3) } },
	{ at = KICK, camera = { shake = 0.8, roughness = 12, hitstop = 0.06, fov = 8 }, layers = Beats.join(Beats.burst(WHITE, CYAN, 14), Kit.rays(V(0, 4, -3), V(0, 1, -12), 6, 1.5, { WHITE, CYAN }, 0.6, 0.1), { Marks.sound("SFX_Hit_Heavy", 0.9) }) },
	{ at = 2.3, pos = "attacker", layers = Beats.join(Kit.line(V(0, -2, -9.2), V(0, 13, -9.5), { WHITE, CYAN }, 1.4, 0.4), { Kit.ghost(WHITE, 0.25) }) },
	{ at = SLAM, camera = { shake = 0.7, roughness = 12, hitstop = 0.06, fov = 7 }, layers = Beats.join(Marks.ray(V(0, 13, -12), V(0, -2.6, -13), CYAN, NAVY, 2.4, 4, 9), { Marks.sound("SFX_Hit_Heavy", 0.8) }) },
	{ at = SLAM + 0.16, pos = V(0, 0, -13), camera = { shake = 0.8, roughness = 11 }, layers = Beats.join(Marks.ground(0.8, CYAN, NAVY), { Kit.ring(WHITE, 36, 0.4) }) },
	{ at = 3.06, pos = "attacker", layers = { Kit.glow("blade", WHITE, CYAN, C.num(1, 6, 3), 0.26, { follow = true }), Marks.sound("SFX_Oro_Chime", 1.1) } },
	{ at = HURL, pos = "attacker", camera = { shake = 0.8, roughness = 12, fov = 10 }, layers = Beats.join(Marks.air(CYAN, NAVY, 8), { Kit.ring(CYAN, 26, 0.35), Marks.trail(CYAN, NAVY, 50, 0.5, 4), Marks.sound("SFX_Swing_Heavy", 0.6, 1) }) },
	{ at = NAIL, camera = { shake = 0.9, roughness = 12, hitstop = 0.08 }, layers = Beats.join(Marks.ray(V(0, 2.5, -8), V(0, 1, -52), CYAN, NAVY, 4.5, 7, 13), Kit.rays(V(0, 3, -12), V(0, 1, -50), 10, 2.5, { WHITE, CYAN, NAVY }, 0.9, 0.2), { { kind = "Ridge", count = 11, length = 32, spread = 9, size = 2.6, hold = 1, over = 0.3, offset = V(0, 0, 0) }, Marks.sound("SFX_Hit_Heavy", 0.8) }) },
	{ at = 3.76, pos = V(0, 0, -46), camera = { shake = 1, roughness = 8, fov = 14, hitstop = 0.1 }, layers = Beats.join(Marks.ground(1.4, CYAN, NAVY), Beats.smoke(hex("#dce6ee"), STONE), Beats.burst(WHITE, CYAN, 34), {
		{ kind = "Beam", mode = "column", even = true, count = 1, ring = 0, length = 80, width = 9, taper = 0.7, dur = 0.6, grow = { 1, 1 }, widthCurve = { 1, 0.5, 0 }, color = C.col(WHITE, CYAN), brightness = 3, veil = 0.05 },
		Marks.sound("SFX_Hit_Heavy", 0.45, 1), Marks.sound("SFX_Cristal_Shatter", 0.8) }) },
	{ at = 4.34, pos = "attacker", camera = { shake = 0.3, roughness = 14 }, layers = { Kit.glow("weapon", WHITE, CYAN, C.num(5, 2), 0.2), Kit.ring(CYAN, 16, 0.3), Marks.sound("SFX_Oro_Impact", 1.3) } },
} :: { any } do
	table.insert(beats, beat)
end

return Impact.finish({
	id = "FK_Lanza", displayName = "Garrocha del Destino", weapon = "Lanza", glow = CYAN, cooldown = 10, snap = 1.2,
	throws = { { at = HURL + 0.01, land = 3.76, to = V(0, 0.4, -48), back = 4.12, catch = 4.34 } },
	dur = 5, hits = {
		{ at = KICK, damage = 6 }, { at = LOW, damage = 4 }, { at = SIDE, damage = 4 }, { at = UP, damage = 5 }, { at = SLAM, damage = 6 }, { at = NAIL, damage = 6 }, { at = 3.78, damage = 18 },
	}, attacker = me.keys, victim = foe.keys,
	shots = {
		{ at = 0, from = V(8, 0, 6), to = V(9, -0.8, 3), look = V(0, 0, 3), lookTo = V(0, 0, 1.5), fov = 64, fovTo = 60 },
		{ at = PLANT - 0.05, from = V(9.5, 0, 1), to = V(10, 1.5, -2), look = V(0, 2, -3), lookTo = V(0, 1.5, -6), fov = 66, fovTo = 66 },
		{ at = 1.5, from = V(-9.5, 1, -4), to = V(-10, 0.5, -6), look = V(0, 0.5, -9), lookTo = V(0, 1.5, -10.5), fov = 62, fovTo = 66 },
		{ at = 2.26, from = V(-13, 0, -2), to = V(-14, 2, -3), look = "both", fov = 72, fovTo = 76 },
		{ at = 2.98, from = V(4.5, 0.6, 0.5), to = V(4, 0.9, 0), look = V(0, 1, -9), lookTo = V(0, 1, -12), fov = 66, fovTo = 58 },
		{ at = NAIL - 0.02, from = V(13, 5, 0), to = V(17, 9, -26), look = V(0, 2, -20), lookTo = V(0, 1, -46), fov = 76, fovTo = 70, ease = "Out" },
		{ at = 4.06, from = V(-5, 0, -11.5), to = V(-5.5, 0.4, -9), look = V(0, 0.6, -6.6), lookTo = V(0, 0.4, -3.5), fov = 60, fovTo = 58 },
	},
	screen = { { kind = "Fill", flash = true, at = 3.84, dur = 0.16, color = CYAN, trans = { 0.5, 1 } } },
	beats = beats,
}, {
	clear = true, palette = { light = WHITE, color = CYAN, dark = hex("#071c33"), dust = STONE },
	charge = { { 0.4, 0.56 }, { 3.02, HURL - 0.06 } }, kicks = { 0.1, 0.56, 2.3 }, runs = { { 0.58, PLANT } }, frames = { NAIL },
})
