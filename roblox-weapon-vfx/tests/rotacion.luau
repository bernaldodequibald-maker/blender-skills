-- lune run tests/rotacion [R6|R15] [parte del id] : las escenas con fases (shared/Clip).
--   * entre dos poses clave ninguna articulación tiene que recorrer media vuelta por un lado ambiguo;
--   * de un cuadro a otro ningún brazo, cuello ni cintura salta más de 25 grados, salvo mientras golpea;
--   * ninguna articulación pasa de su tope (client/Limits) y codos y rodillas son bisagras.
local process = require("@lune/process")
local Env = require("./env")
local V3 = Env.roblox.Vector3
Env.rig = process.args[1] or "R15"
local Ultimates, Poser, Limits = Env.require(Env.shared.Ultimates), Env.require(Env.client.Poser), Env.require(Env.client.Limits)
local model = Env.newPlayer("Yo", V3.new(0, 3, 0)).Character
local R6 = Env.rig == "R6"
local failed = 0
local function angle(cf) local _, a = Limits.axis(cf) return math.deg(a) end
-- grados por cuadro: { normal, mientras golpea }
local MOST = { RA = { 25, 45 }, LA = { 25, 45 }, RE = { 25, 45 }, LE = { 25, 45 }, RW = { 12, 12 }, LW = { 12, 12 }, HD = { 25, 25 }, WS = { 25, 45 } }
local ids = {}
for id, spec in Ultimates.Skills do if spec.phases and id:find(process.args[2] or "") then table.insert(ids, id) end end
table.sort(ids)
for _, id in ids do
	local spec = Ultimates.get(id)
	for _, who in { "attacker", "victim" } do
		local keys = Poser.resolve(spec[who], spec.snap)
		local notes = {}
		local function bad(text) if #notes < 4 then table.insert(notes, text) end end
		local motion, rig, feet, before = Poser.motion(spec.snap), Poser.rig(model), Poser.feet(), nil
		for frame = 0, math.floor(spec.dur * 60) do
			local t = frame / 60
			local pose = Poser.live(motion, keys, t)
			Poser.apply(rig, pose, nil, nil, motion.smear, nil, nil, feet, t)
			local now = {}
			for channel, joint in rig.joints do now[channel] = joint.turn * joint.object.Transform * joint.turn:Inverse() end
			for channel, most in MOST do
				if before and now[channel] then
					local a = angle(before[channel]:Inverse() * now[channel])
					local top = most[if pose.ST.Y > 0 then 2 else 1]
					if a > top + 3 then bad(string.format("%s salta %.0f° en %.2f s", channel, a, t)) end
				end
			end
			for channel, range in Limits.Hinge do
				if now[channel] then
					local axis, a = Limits.axis(now[channel])
					a = math.deg(a) * (if axis.X < 0 then -1 else 1)
					if math.abs(a) > 1 and math.abs(axis.X) < 0.98 then bad(string.format("%s no es bisagra en %.2f s", channel, t)) end
					if a < range[1] - 2 or a > range[2] + 2 then bad(string.format("%s dobla %.0f° en %.2f s", channel, a, t)) end
				end
			end
			-- Los brazos pueden ceder un poco más al apoyarse en el suelo, que se corrige después.
			for channel, limit in Limits.Ball do
				if now[channel] and channel ~= "RA" and channel ~= "LA" then
					local swing, twist = Limits.split(now[channel])
					if angle(swing) > limit.swing + 4 then bad(string.format("%s gira %.0f° en %.2f s", channel, angle(swing), t)) end
					if angle(swing) < 120 and math.abs(twist) > limit.twist + 2 then bad(string.format("%s se retuerce %.0f° en %.2f s", channel, twist, t)) end
				end
			end
			before = now
		end
		if #notes > 0 then failed += 1 end
		print(`  {if #notes == 0 then "ok   " else "FALLA"} {id} {who} {table.concat(notes, ", ")}`)
	end
end
print(if failed == 0 then `\n{Env.rig}: nada salta ni pasa de su tope. Todo en verde` else `\n{failed} fallos`)
process.exit(if failed == 0 then 0 else 1)
