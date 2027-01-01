-- lune run tests/tiempos [R6|R15] : las fases de cada golpe de las escenas que pasan por shared/Clip.
-- La pausa existe de verdad (el cuerpo casi no se mueve), el golpe es corto, el hitstop crece con el
-- tamaño, la salida es más larga que la carga y los marcadores van en orden.
local process = require("@lune/process")
local Env = require("./env")
local V3 = Env.roblox.Vector3
Env.rig = process.args[1] or "R15"
local R6 = Env.rig == "R6"
local Ultimates, Poser, Clip, Markers = Env.require(Env.shared.Ultimates), Env.require(Env.client.Poser), Env.require(Env.shared.Clip), Env.require(Env.shared.Markers)
local model = Env.newPlayer("Yo", V3.new(0, 3, 0)).Character
local PARTS = if R6 then { "Torso", "Right Arm", "Left Arm" } else { "UpperTorso", "RightHand", "LeftHand", "RightLowerArm" }
local failed = 0
local ids = {}
for id, spec in Ultimates.Skills do if spec.phases then table.insert(ids, id) end end
table.sort(ids)
for _, id in ids do
	local spec = Ultimates.get(id)
	local notes = {}
	local function check(ok, text) if not ok then table.insert(notes, text) end end
	-- Recorrido de la pieza que más se mueve en cada cuadro, sin contar lo que avanza el cuerpo.
	local keys = Poser.resolve(spec.attacker, spec.snap)
	local motion, rig, feet, pace, prev = Poser.motion(spec.snap), Poser.rig(model), Poser.feet(), {}, nil
	for frame = 0, math.floor(spec.dur * 60) do
		local t = frame / 60
		Poser.apply(rig, Poser.live(motion, keys, t), nil, nil, motion.smear, nil, nil, feet, t)
		Env.solve(model)
		local now = {}
		local base = model[PARTS[1]].CFrame.Position
		for i, name in PARTS do now[i] = model[name].CFrame.Position - base end
		local most = 0
		if prev then for i = 2, #PARTS do most = math.max(most, (now[i] - prev[i]).Magnitude) end end
		pace[frame], prev = most, now
	end
	local line = {}
	for i, p in spec.phases do
		local plan = if p.chained then Clip.Chained else Clip.Sizes[p.size]
		local function frames(a, b) return math.round((b - a) * 60) end
		local hold, windup, strike = frames(p.hold, p.strike), frames(p.windup, p.strike), frames(p.strike, p.impact)
		check(hold >= plan.hold, `golpe {i}: pausa de {hold}`)
		check(windup >= plan.windup, `golpe {i}: carga de {windup}`)
		check(strike <= 10, `golpe {i}: tarda {strike} cuadros en llegar`)
		if p.stop > 0 then check(p.stop == plan.stop, `golpe {i}: hitstop de {p.stop}`) end
		-- Cuadros seguidos en los que la mano va a menos de la cuarta parte de su velocidad en el golpe.
		local peak, still, run = 0, 0, 0
		for f = math.floor(p.strike * 60), math.ceil(p.impact * 60) + 2 do peak = math.max(peak, pace[f] or 0) end
		for f = math.floor(p.windup * 60), math.ceil(p.strike * 60) + 2 do
			run = if (pace[f] or 0) < peak / 4 then run + 1 else 0
			still = math.max(still, run)
		end
		check(still >= math.floor(plan.hold * 0.8), -- el primero y el último cuadro aún llevan algo de inercia
			 `golpe {i}: solo {still} cuadros quieto`)
		local nextOne = spec.phases[i + 1]
		local out = frames(p.impact, if nextOne then nextOne.windup else spec.dur)
		if p.size == 3 then check(out >= 32, `remate: salida de {out}`) end
		table.insert(line, `{windup}({hold})/{strike}/{p.stop}/{out}`)
	end
	check(#spec.phases >= 3, `solo {#spec.phases} golpes con fases`)
	-- Un solo hitstop por golpe, y el reloj de verdad los cuenta todos.
	local stops = {}
	for _, beat in spec.beats do if beat.camera and beat.camera.hitstop then table.insert(stops, beat.at) end end
	table.sort(stops)
	for i = 2, #stops do check(stops[i] - stops[i - 1] > 0.04, string.format("dos hitstop juntos en %.2f s", stops[i])) end
	-- Marcadores en orden dentro de cada golpe.
	local rank = {}
	for i, name in Markers.Order do rank[name] = i end
	for i, p in spec.phases do
		local last = 0
		for _, m in spec.marks do
			if m.at >= p.windup - 1e-4 and m.at <= p.follow + 1e-4 and m.at > (if spec.phases[i - 1] then spec.phases[i - 1].follow else -1) and m.name ~= "CancelOpen" and m.name ~= "End" then
				check(rank[m.name] >= last, `golpe {i}: {m.name} fuera de sitio`)
				last = rank[m.name]
			end
		end
	end
	if #notes > 0 then failed += 1 end
	print(`  {if #notes == 0 then "ok   " else "FALLA"} {id} {string.format("%.1f s", Ultimates.length(spec))} {table.concat(line, "  ")} {table.concat(notes, ", ")}`)
end
print("\ncarga(pausa)/golpe/hitstop/salida, en cuadros. " .. (if failed == 0 then "Todo en verde" else failed .. " fallos"))
process.exit(if failed == 0 then 0 else 1)
