--!strict
-- LUCHADOR DE FIGHTKARD: una habilidad por arma, con el arma en la mano. Siete coreografías
-- distintas entre sí y de las ultis que el juego ya tiene. Teclas 1 a 7.

-- El daño escrito en cada escena marca el tamaño de sus golpes; en la partida cuenta algo menos de
-- la mitad, porque estas habilidades van con recarga y no gastan la barra.
local DAMAGE = 0.45

-- Cada golpe con su carga, su pausa, su hitstop y su salida (ver shared/Clip). En false, las escenas
-- se ven como antes: sin pausas y con muelles.
local PHASES = true

local Clip = require(script.Parent.Parent.Clip)

local fighter = {
	id = "FightKard",
	displayName = "Combate de la Suerte",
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

if PHASES then
	for i, skill in fighter.skills do
		fighter.skills[i] = Clip.time(skill)
	end
end
for _, skill in fighter.skills do
	for _, hit in skill.hits do
		hit.weight = hit.damage
		hit.damage = math.max(1, math.round(hit.damage * DAMAGE))
	end
end

return fighter
