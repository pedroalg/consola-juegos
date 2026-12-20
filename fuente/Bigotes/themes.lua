-- Ambientes de los niveles: colores y estilo de cada pieza.
-- far/mid: capas del fondo. ground: suelo. pit: hoyos. block/plat: bloques y plataformas.
-- under = nivel bajo tierra (sin cielo). refl = reflejo del suelo mojado. motes = lucecitas flotando.
local T = {}
T.barrio = {sky={'#0b1040', '#5a4fb0'}, hglow='#ff9ad0', moon=true, stars=true, clouds='#8f97ea',
  far={'#39479a', '#5a62b4', '#8a8fe0'}, mid={'#1f2462', '#2f3480', '#5a5cc0'}, farK='city', midK='roofs',
  ground='street', pit='barrier', block='brick', plat='plank', lamp='lamp', bld='brick', smoke=true,
  refl=.42, motes='#fff0a0'}
T.tejados = {sky={'#060b30', '#3b4ca8'}, hglow='#8fb0ff', moon=true, stars=true, clouds='#7f90e0',
  far={'#2c3c86', '#4656a6', '#7088d0'}, mid={'#161c50', '#232a6c', '#4a5cb0'}, farK='city', midK='roofs',
  ground='street', pit='gap', block='brick', plat='plank', lamp='lamp', bld='brick', smoke=true,
  refl=.3, motes='#fff0a0'}
T.vallas = {sky={'#24124a', '#e07a8a'}, hglow='#ffb070', moon=true, stars=true, clouds='#d090b0',
  far={'#4a3478', '#6a4a98', '#b080b8'}, mid={'#2a1c50', '#3a2868', '#8a5a98'}, farK='city', midK='roofs',
  ground='street', pit='barrier', block='brick', plat='plank', lamp='lamp', bld='brick', smoke=true,
  refl=.36, motes='#fff0a0'}
T.obras = {sky={'#181238', '#c8704e'}, hglow='#ffa050', moon=false, stars=true, clouds='#c08070',
  far={'#3a3068', '#584a8a', '#a07090'}, mid={'#1e1840', '#2c2458', '#7a5070'}, farK='city', midK='roofs', cranes=true,
  ground='dirt', pit='barrier', block='concrete', plat='girder', lamp='lamp', bld='brick', smoke=false,
  refl=.12, motes='#ffd890', dog='guard'}
T.bodega = {under=true, sky={'#1a0e0a', '#3a2016'}, farK='vault', vk='cellar', midK='pillars', vault={'#5a3024', '#2c160f', '#8a4a32'},
  ground='plank', pit='gap', block='brick', blockCol='#7a4434', plat='plank', lamp='torch', refl=.12, motes='#ffd8a0'}
T.catacumbas = {under=true, sky={'#0c0e18', '#1c2030'}, farK='vault', vk='crypt', midK='pillars', vault={'#3a4054', '#1a1d2a', '#6a7088'},
  ground='stone', pit='gap', block='stone', plat='ledge', lamp='torch', refl=.1, motes='#9fc4ff'}
T.alcantarillas = {under=true, sky={'#0a140e', '#18281e'}, farK='vault', vk='sewer', midK='pipes', vault={'#36483a', '#18221a', '#5a7a5a'},
  ground='sewer', pit='water', block='brick', blockCol='#4e6050', plat='pipe', lamp='bulb', refl=.5, motes='#b8ffb0'}
T.tuberias = {under=true, sky={'#081418', '#142a30'}, farK='vault', vk='factory', midK='pipes', vault={'#24404a', '#0e1c22', '#4a7a88'},
  ground='metal', pit='gap', block='metal', plat='pipe', lamp='bulb', refl=.25, motes='#ffc070', dog='guard', steam=true}
T.rascacielos = {sky={'#120a1e', '#8a3a58'}, hglow='#ff7040', moon=false, stars=true, clouds='#7a4a70',
  far={'#2a1c3a', '#3c2a4e', '#7a4a6a'}, mid={'#160f22', '#221834', '#5a3454'}, farK='ruins', midK='ruins',
  ground='rubble', pit='gap', block='concrete', plat='girder', lamp='lamp', bld='ruin', refl=.1, motes='#ffb070', dog='guard'}
T.faro = {sky={'#050c26', '#24508a'}, hglow='#80c0ff', moon=true, stars=true, clouds='#6a90c8',
  far={'#1a2c5a', '#2a4478', '#4a78b0'}, mid={'#0e1838', '#18284e', '#2a4a7a'}, farK='sea', midK='rocks',
  ground='pier', pit='water', block='rock', plat='plank', lamp='lamp', bld='brick', refl=.55, motes='#d8f4ff', rat='crab'}
T.desierto = {sky={'#1c1040', '#f0905a'}, hglow='#ffb060', moon=false, stars=true, clouds='#e0a090',
  far={'#7a4a6a', '#a8687a', '#e0a088'}, mid={'#4a2a40', '#6a3c4a', '#c08070'}, farK='dunes', midK='derricks',
  ground='sand', pit='oil', block='sand', plat='girder', lamp='lantern', refl=.06, motes='#ffd8a0', rat='scarab', dog='jackal'}
T.tumba = {under=true, sky={'#1a1208', '#33240f'}, farK='vault', vk='tomb', midK='pillars', vault={'#6a5030', '#2e2010', '#b08850'},
  ground='tomb', pit='gap', block='sand', plat='ledge', lamp='torch', refl=.15, motes='#ffe0a0', rat='scarab', dog='jackal'}
T.medina = {sky={'#0a0c38', '#3c3c92'}, hglow='#ff9a60', moon=true, stars=true, clouds='#7a78c8',
  far={'#33357e', '#4a4a9a', '#8a80c8'}, mid={'#1c1c52', '#2a2a6a', '#5a54a8'}, farK='medina', midK='medina',
  ground='pavers', pit='gap', block='sand', plat='awning', lamp='lantern', bld='arab', refl=.22, motes='#fff0a0'}
T.azoteas = {sky={'#100c40', '#6a3c90'}, hglow='#ffa070', moon=true, stars=true, clouds='#9070b8',
  far={'#3c3080', '#5a449a', '#a078c0'}, mid={'#20184e', '#30246a', '#6a4aa0'}, farK='medina', midK='medina',
  ground='pavers', pit='gap', block='sand', plat='awning', lamp='lantern', bld='arab', refl=.18, motes='#fff0a0'}
T.regreso = {sky={'#1a1a5a', '#f0a080'}, hglow='#ffc080', moon=false, stars=true, clouds='#c8a0c0',
  far={'#4a4a90', '#6a64aa', '#c0a0c0'}, mid={'#262862', '#343880', '#8a78b0'}, farK='city', midK='roofs',
  ground='street', pit='barrier', block='brick', plat='plank', lamp='lamp', bld='brick', smoke=true,
  refl=.42, motes='#fff0a0'}
return T
