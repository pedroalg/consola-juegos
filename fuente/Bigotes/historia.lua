-- La historia: viñetas entre niveles y capítulos. Los bocadillos están en levels.lua (B.say).
local H = {}
H.vin = {
  robo = {{'llama', 'En lo alto del barrio arde la Llama del Gato Dorado. Mientras brille, a nadie le da miedo la noche.'}, {'robo', 'Pero hoy los cuervos han subido hasta allí… y se la han llevado.'},
    {'oscuro', 'Las farolas se apagan una detrás de otra. El barrio se queda a oscuras.'}, {'parte', 'Bigotes guarda una última brasa. Con ella puede encenderlas otra vez… y seguir el rastro de plumas.'}},
  nube = {{'nube', 'El rastro sube a los tejados. Y allí arriba alguien lleva un buen rato mirando a Bigotes.'}},
  mastin = {{'mastin', 'Los cuervos pasan volando sobre la calle de las vallas. Por abajo no pasa nadie: lo impide el Mastín.'}},
  ascua = {{'ascua', 'Entre las patas del Mastín quedaba una chispa de la Llama. «No está mal», dice Nube. «Pero falta el resto.»'}, {'chacal', 'Muy lejos, el Chacal sonríe. Con la Llama encerrada, la noche no se acabará nunca. Y la noche es suya.'}},
}
H.before = {[1]='robo', [2]='nube', [3]='mastin'}
H.after = {[3]='ascua'}
H.caps = {{1, 'El barrio a oscuras'}, {4, 'Bajo la ciudad'}, {9, 'La tormenta'}, {11, 'El desierto'}, {13, 'La noche eterna'}}
function H.cap(n) local k, t = 1, '' for i, c in ipairs(H.caps) do if n >= c[1] then k, t = i, c[2] end end return k, t end
H.names = {B='Bigotes', N='Nube', V='La vecina', D='El Mastín'}
return H
