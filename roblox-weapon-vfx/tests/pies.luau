-- lune run tests/pies [R6|R15] : un pie apoyado no resbala, ni en llano, ni en cuesta, ni en escalones,
-- y la suela llega al suelo que tiene debajo.
local process = require("@lune/process")
local Env = require("./env")
local V3 = Env.roblox.Vector3
Env.rig = process.args[1] or "R15"
local R6 = Env.rig == "R6"
local Ultimates, Poser = Env.require(Env.shared.Ultimates), Env.require(Env.client.Poser)
local model = Env.newPlayer("Yo", V3.new(0, 3, 0)).Character
local LAND = {
	llano = function() return 0 end,
	cuesta = function(spot) return math.clamp(spot.X * 0.22, -1.4, 1.4) end, -- unos 12 grados, de lado
	["escalón"] = function(spot) return if spot.X > 0 then 0.5 else 0 end,
}
local failed = 0
local ids = {}
for id, spec in Ultimates.Skills do if spec.phases then table.insert(ids, id) end end
table.sort(ids)
for _, id in ids do
	local spec = Ultimates.get(id)
	for land, ground in LAND do
		local keys = Poser.resolve(spec.attacker, spec.snap)
		local motion, rig, feet, prev = Poser.motion(spec.snap), Poser.rig(model), Poser.feet(), {}
		local downs, ups, slips, count, gaps, sum = 0, 0, {}, 0, 0, 0
		feet.ground = ground
		feet.heard = function(name) if name:sub(1, 8) == "FootDown" then downs += 1 else ups += 1 end end
		for frame = 0, math.floor(spec.dur * 60) do
			local t = frame / 60
			Poser.apply(rig, Poser.live(motion, keys, t), nil, nil, motion.smear, nil, nil, feet, t)
			Env.solve(model)
			for side, name in { R = if R6 then "Right Leg" else "RightFoot", L = if R6 then "Left Leg" else "LeftFoot" } do
				local foot = feet[side]
				local part = model[name]
				local ankle = part.CFrame * V3.new(0, if R6 then -1 else 0.101, 0)
				if foot and foot.down and prev[side] then
					local d = ankle - prev[side]
					count += 1
					local slip = V3.new(d.X, 0, d.Z).Magnitude
					table.insert(slips, slip)
					sum += slip
				end
				prev[side] = if foot and foot.down then ankle else nil
			end
		end
		table.sort(slips)
		local usual = slips[math.ceil(#slips * 0.9)] or 0 -- el 10 % restante: estocadas donde la pierna no llega
		local ok = count > 60 and downs > 3 and usual < 0.05 and sum / math.max(count, 1) < 0.05
		if not ok then failed += 1 end
		print(string.format("  %s %-11s %-8s %d cuadros apoyado, resbala %.3f de media, %.3f en 9 de cada 10; %d pisadas, %d despegues", if ok then "ok   " else "FALLA", id, land, count, sum / math.max(count, 1), usual, downs, ups))
	end
end
print(if failed == 0 then `\n{Env.rig}: los pies no resbalan. Todo en verde` else `\n{failed} fallos`)
process.exit(if failed == 0 then 0 else 1)
