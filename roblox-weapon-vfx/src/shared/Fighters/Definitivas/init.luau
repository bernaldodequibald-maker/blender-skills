--!strict
-- DEFINITIVAS: una ulti por arma pensada como ANIMACIÓN. Pocos golpes y muy legibles: carga larga, pausa,
-- latigazo, hitstop y salida. Los efectos son los justos (chispa y polvo) para que se lea el cuerpo.
-- Se exportan con las pausas del hitstop ya dentro: ver tools/blender/export.luau.

local Clip = require(script.Parent.Parent.Clip)

local fighter = {
	id = "Definitivas",
	displayName = "Ultis de arma",
	skills = {
		require(script.Espada),
		require(script.Hacha),
		require(script.Daga),
		require(script.Lanza),
		require(script.Guantes),
		require(script.Guadana),
		require(script.Bate),
	} :: { any },
}

for i, skill in fighter.skills do
	fighter.skills[i] = Clip.time(skill)
end
for _, skill in fighter.skills do
	for _, hit in skill.hits do -- el daño escrito marca el tamaño del golpe
		hit.weight = hit.damage
		hit.damage = math.max(1, math.round(hit.damage * 0.45))
	end
end

return fighter
