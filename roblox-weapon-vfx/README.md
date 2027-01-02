# CombatVFX: VFX de combate por arma + skin para Roblox

El **arma** decide movimiento, tiempos y alcance. La **skin** decide la gramática visual.
Una skin es solo datos: añadir una no toca lógica.

![Remate de espada con las 6 skins](docs/remates.png)

*Previa generada fuera de Studio, con las texturas propias ya puestas. Brillo, partículas y
bloom son aproximados.*

## Probarlo

1. Abre `dist/CombatVFX_Prueba.rbxl` y pulsa **Play**. Clic izquierdo = combo (mantén para encadenar), Q = dash, F = bloqueo; los botones
   de arriba cambian arma y skin; hay tres muñecos delante.
2. En **Game Settings > Security** activa **Allow Mesh / Image APIs**. Sin eso, en el juego
   publicado no se crean los arcos (Studio avisa en Output).

Para tu juego, inserta los cuatro `.rbxm` de `dist/` donde indica su nombre
(clic derecho en el servicio > *Insert from File*), o usa `default.project.json` con Rojo.

## Ultis

![Las 6 ultis](docs/ultis.png)

| Skin | Ulti | Qué pasa |
|---|---|---|
| Acero | Corte Serio | primer plano, carga lenta, un tajo, cuadro de tinta y el suelo abierto en V |
| Magma | Ocaso | enciende el arma, tres giros de fuego con la víctima en el aire y estalla un sol |
| Sombra | Singularidad | esfera entre las manos, dos disparos, cuadro rojo y un domo que se la traga |
| Escarcha | Tornado Terrible | agarre, mundo negro con rayos y un tornado que arranca el suelo |
| Cristal | Rebote Prismático | aro de cristales, siete rebotes en el cielo y caída clavada |
| OroReal | Juicio Estoico | salta fuera de cuadro, cae con columnas de luz, aros en tensión y estallido |

### Segunda ulti: mucho movimiento

![Las 6 ultis de movimiento](docs/ultis2.png)

| Skin | Ulti | Qué pasa |
|---|---|---|
| Acero | Cortes Infinitos | la lanza al cielo, salta detrás y la cruza 22 veces vista desde arriba; caída en columna |
| Magma | Último Aliento | brasa en el pecho, la arrolla 32 studs en carrera, zigzag aéreo y atardecer en siluetas |
| Sombra | Caída del Dios | aparece a su espalda, patada al cielo, 11 rebotes entre rocas y baja como un meteoro |
| Escarcha | Corte Relámpago | ocho cruces a ras de suelo, el mundo se queda en tinta y los cortes estallan a la vez |
| Cristal | Galaxia Fracturada | carrera por el cielo, salto, 14 golpes entre estrellas, el aire se agrieta y túnel |
| OroReal | Patada Relámpago | zigzag de rayos, patada al cielo, silencio, caída en diagonal, combo aéreo y remate |

**G** lanza la primera y **H** la segunda (arriba y abajo en la cruceta, botones ULTI y ULTI 2
en táctil) con la carga llena; comparten carga. El panel de Studio tiene un botón para cada una que
la llena y la lanza. Pegar y recibir golpes sube el atributo `UltCharge`
(0-100) del Player: úsalo para tu barra. No hace falta ninguna animación subida: las poses
son código y sirven para R6 y R15. En R15 se mueven 15 articulaciones (cintura, codos, muñecas,
rodillas y tobillos incluidos); en R6 no existen codo ni rodilla y el miembro entero gira en su
lugar. Para verlas como están pensadas pon tu juego en R15 (Game Settings > Avatar).

- El cliente solo pide la ulti. El servidor comprueba carga, suelo, alcance y línea de
  visión, sujeta a los dos y aplica el daño a su hora. Al aire no gasta carga.
- Durante la ulti ambos llevan el atributo `InUltimate`: son inmunes al combo. Haz que tus
  otros sistemas de daño y movimiento lo respeten.
- El vuelo es solo visual: los `HumanoidRootPart` no se mueven, así nadie queda atascado en el mapa.
  La imagen sí puede cruzar una pared cercana: las de movimiento recorren hasta 100 studs.

Cada ulti es un ModuleScript de datos en `CombatVFX/Ultimates` (`Magma` es la primera, `MagmaII` la segunda):

| Campo | Qué es |
|---|---|
| `attacker`, `victim` | poses `{ t, pose, ease }`. Grados por articulación (`RA` 90 = brazo al frente, 180 = arriba), `RT` giro del cuerpo, `YW` hacia dónde mira, `PS` desplazamiento en studs |
| `shots` | planos de cámara: `at`, `from`/`to`, `look`/`lookTo`, `fov`, `roll` |
| `screen` | `Void` (telón y siluetas), `Lines`, `Fill`, `Dim`, `Grade`, `Card` |
| `beats` | capas de VFX, las mismas de las skins, más `Orbit`, `Ridge`, `Bolt` y `Slash` (tajo curvo afilado; ver `Kit.slash`) |
| `hits` | daño y momento. Solo el último puede matar |

`UltKit` trae efectos comunes y el ritmo: `Kit.blow` da un golpe completo (carga, latigazo, exceso, asiento), `Kit.act` lleva a un actor
a una pose y un punto, `Kit.reel` hace encajar a la víctima y `Kit.cross` encadena cruces. Las poses están en `Forms`. `Ultimates.Range` y `ChargePerDamage` regulan
el alcance y la carga.

## Ibis, luchador a mano vacía

Personaje original con cuatro habilidades y una ulti. Cada una es una escena completa (cuerpo, cámara,
pantalla y efectos) en `src/shared/Fighters/Ibis.luau`.

| Tecla | Habilidad | Qué hace | Daño | Recarga |
|---|---|---|---|---|
| 1 | Paso de Junco | tres esquivas a ras de suelo, barrido y doble palma | 18 | 8 s |
| 2 | Mil Plumas | doce patadas sobre un pie, giro y hachazo de talón | 22 | 12 s |
| 3 | Espejo de Tinta | desvía el puño, lo lanza por encima y cae con la rodilla | 20 | 14 s |
| 4 | Caída de Garza | lo sube al cielo, lo remata arriba y baja en barrena | 23 | 16 s |
| 5 | Cielo de Tinta | catorce cruces en el aire, silencio y una sola palma | 42 | barra llena |

Las escenas se escriben con tiempos cómodos y `finish(...)` las comprime: cambia sus pares
`{ escrito, final }` para acelerar o frenar un tramo. `snap` tensa los muelles del cuerpo.
Texturas propias (en `assets/textures`; pega cada ID en `src/shared/Assets.luau`): `TX_Stroke` (pincelada), `TX_Feather` (plumas),
`TX_Ink_4x4` (salpicadura), `TX_InkCloud_4x4` (tinta que se arremolina), `TX_Splat` (charco), `TX_Enso` (anillo) y `TX_Crane_2x2`
(grulla, flipbook 2x2). Llevan el dibujo en gris: el color de la capa tiñe el borde y el cuerpo queda negro. Sin ID, cada una usa
su versión de malla o humo, menos la grulla y los anillos de golpe, que no salen.
Alas, espirales y charcos son mallas y no necesitan subir nada.

Actívalo **desde el servidor**: `player:SetAttribute("Fighter", "Ibis")`. El servidor valida objetivo,
recarga y barra; `Skill1ReadyAt`..`Skill5ReadyAt` (hora del servidor) sirven para tu interfaz.
Las cinco necesitan un rival delante, a menos de 14 studs. La 3 es una escena: no espera a que te ataquen.
Para otro luchador, copia el archivo en `Fighters` con otro `id`.

## Ultis de arma, para llevarte la animación

Siete ultis nuevas, una por arma, en `src/shared/Fighters/Definitivas`. Están pensadas como **animación**: se exportan con las pausas del
hitstop y el temblor de la víctima ya dentro, así que se ven igual en otro juego sin nada de este proyecto.

| Animación | Nombre | Dura | Qué pasa |
|---|---|---|---|
| `UL_Espada` | Campana Muda | 7,5 s | tres tajos de lado a lado, el tercero lo levanta; salta detrás, otro tajo en el aire y uno de arriba abajo que lo estrella |
| `UL_Hacha` | Patíbulo | 7,9 s | tajo, revés, lo levanta, cae de rodillas, pausa con el hacha en alto y ejecución |
| `UL_Daga` | Sombra Partida | 7,5 s | puñalada, tajo, revés, lo rodea corriendo, apuñala por la espalda, lo levanta y cae con la daga desde arriba |
| `UL_Lanza` | Estandarte | 7,0 s | tres estocadas, barrido, lo levanta con el asta y estocada final cuando cae |
| `UL_Guantes` | Cuenta Atrás | 9,1 s | cuerpo, gancho, gancho, uppercut, mazazo en el aire y un directo cargadísimo |
| `UL_Guadana` | Eclipse: Última Siega | 22,6 s | **de cine, ocho escenas**: llamada, caza, molino, carrera, cielo, sentencia, siega y caída (abajo) |
| `UL_Bate` | Luna Llena | 7,4 s | tres golpes, el tercero lo manda arriba, espera y batazo cuando baja |

`Ultis_R15.rbxm` y `Ultis_R6.rbxm` traen 14 `KeyframeSequence` (cada una con su `_Victima`) y el módulo `UltiAnim`:

1. Inserta el `.rbxm`, abre cada una en el Animation Editor con un personaje del mismo rig y publícala para tener tu ID. Pon al `AnimationTrack` el nombre de la animación.
2. `UltiAnim.place(atacante, victima)` los deja cara a cara a 6 studs y anclados. Reproduce las dos animaciones a la vez.
3. Las marcas `Golpe1`, `Golpe2`... (`track:GetMarkerReachedSignal`) dicen cuándo toca daño, sonido o sacudida. `Fin` es el último cuadro.
4. El cuerpo se mueve y el `HumanoidRootPart` no: al acabar, `UltiAnim.finish(personaje, "UL_X")` lo lleva a donde quedó. La víctima termina en el suelo.

**`UL_Guadana`, de cine.** Ocho escenas en sitios distintos, con más de treinta planos:

1. *Llamada*: golpea el suelo con el asta, se hace de noche, sale la luna y brotan los monolitos.
2. *Caza*: el rival huye y las dos cadenas lo alcanzan.
3. *Molino*: lo voltea 630° a través de dos monolitos y lo suelta contra el mayor.
4. *Carrera*: va hacia él segando piedra y lo arranca hacia el cielo.
5. *Cielo*: ocho pasadas sobre las nubes.
6. *Sentencia*: cadenas espectrales lo cuelgan y la luna se eclipsa.
7. *Siega*: un solo tajo, silencio, y se parte la luna.
8. *Caída*: cometa, cráter, todos los monolitos cortados, y vuelve el día.

El decorado sale de `client/Layers/SetLayers` (`Moon`, `Pillars`, `Web`, `Halo`) y se recoge solo. En calidad baja hay menos piedras y cadenas.
Planos nuevos en `shots`: `via` (curva), `orbit` (gira alrededor de alguien) y `sway` (cámara en mano).
Un golpe que da el escenario lleva `against` (piedra o suelo), y uno retardado, `sweep` (camino de la hoja): `tests/contacto` comprueba las dos cosas.

**Cadenas.** `UL_Guadana` mueve 46 piezas (`CadenaL_01`... y `CadenaR_01`...) colgadas del `HumanoidRootPart`. `UltiAnim.chains(personaje)` las monta y
`UltiAnim.show(personaje, true)` las enseña; sin ellas la animación funciona, pero ataca con cadenas que no se ven. Hazlo también antes de abrirla en el editor.
Las armas de referencia salen hacia -Z de la mano; la culata de la guadaña queda 2,4 studs por detrás y de ahí nace la segunda cadena.

Para probarlas en este proyecto: `player:SetAttribute("Fighter", "Definitivas")`, teclas 1 a 7.

## FightKard, Combate de la Suerte

Luchador con siete armas, una escena por arma en `src/shared/Fighters/FightKard`. El arma aparece sola en la mano si el personaje
no lleva ya un `Tool` (`src/client/Arms.luau`), y puede salir volando y volver (`throws` en la escena).

| Tecla | Arma | Escena | Qué hace | Daño | Recarga |
|---|---|---|---|---|---|
| 1 | Espada | Trébol de Acero | lo levanta, lo cruza cuatro veces dibujando un trébol y cae tras dos mortales partiendo el suelo | 21 | 9 s |
| 2 | Hacha | Leñador Ciego | lanza el hacha, llega antes que ella con una patada voladora, la recoge, gira como un molino y lo tala desde el cielo | 27 | 10 s |
| 3 | Daga | Mano Tramposa | se cuela entre sus piernas, le apuñala la espalda, le lanza la daga en una voltereta y remata con dieciséis puñaladas | 25 | 8 s |
| 4 | Lanza | Garrocha del Destino | salta de garrocha, le da con las dos puntas y se lo lleva de un lanzamiento | 23 | 10 s |
| 5 | Guantes | Racha Ganadora | esquiva dos golpes, encadena una racha andando y baja con un puñetazo volador | 27 | 9 s |
| 6 | Guadaña | Carrusel de Luna | lo engancha, lo hace girar colgado, le lanza la guadaña y siega desde arriba | 19 | 10 s |
| 7 | Bate | Cabrillas | pelotea con él tres veces y lo manda rebotando por el suelo | 22 | 9 s |

Actívalo desde el servidor: `player:SetAttribute("Fighter", "FightKard")`. `Marks` guarda el trazo de cada arma (corte recto, cuña, zigzag,
rayo, aire, media luna y golpe seco). `clear = true` en `Impact.finish` pasa los destellos por detrás del rival para que no lo tapen.

### Cómo se mueven

Las siete pasan por `src/shared/Clip.luau`, que busca los golpes de la escena y abre hueco para sus fases. Cuadros a 60 por segundo:

| Golpe | Carga (pausa) | Golpe | Hitstop | Salida |
| --- | --- | --- | --- | --- |
| Ligero | 9 (4) | 5 | 5 | lo que traiga la escena y 3 más |
| Medio | 14 (5) | 5 | 8 | y 6 más |
| Remate | 18 (10) | 5 a 8 | 12 | 32 como mínimo |
| Encadenado | 5 (2) | 5 | 4 | es la carga del siguiente |

- **Giros**: cada articulación va de una pose a otra con `CFrame:Lerp`, sin muelles. Si el camino corto pasa por la espalda, el brazo rodea por delante.
- **Topes** (`client/Limits`): cada giro se separa en giro y torsión y se recorta una vez, al final. Codos y rodillas son bisagras.
- **Pies** (`client/Poser`, `walk`): el pie apoyado se queda clavado, busca el suelo de verdad con un rayo y suelta cuando la pierna no alcanza.
- **Inclinación**: hasta 12° hacia donde acelera y 8° atrás al frenar.
- **Hitstop**: la víctima tiembla de lado en el suelo y de arriba abajo en el aire. Solo sale una chispa; el estallido, el tajo y los escombros esperan a que termine.
- **Marcadores** (`shared/Markers`): `WindupStart`, `Hold`, `Smear`, `Impact`, `ImpactEnd`, `FootDown_L/R`... disparan polvo, destello, silbido, cámara y pisadas.
- **Articulaciones** (`client/Joints`): único archivo que escribe `Transform`. Sirve con `Motor6D` y con `AnimationConstraint` (R15 desde el 18 de febrero de 2027).

Para volver a lo de antes, pon `PHASES = false` en `FightKard/init.luau`. Ibis, los golpes normales y las 12 ultis siguen con el sistema anterior.
Pruebas: `lune run tests/tiempos`, `pies`, `rotacion` (todas con `R6` o `R15`) y `articulaciones`.

## Estructura

```
ReplicatedStorage
├─ CombatVFX
│  ├─ Weapons          tiempos, arcos, hitbox y daño de cada golpe
│  ├─ Skins            registro + una skin por ModuleScript hijo
│  │  └─ Acero, Cristal, Escarcha, Sombra, Magma, OroReal
│  ├─ Ultimates        dos ultis por skin; UltKit = ritmo y capas comunes; Forms y Sculpt = poses; Impact = golpes y arranques
│  ├─ Fighters         luchadores con habilidades propias (Ibis, FightKard, Definitivas)
│  ├─ Assets           ÚNICO sitio donde pegas IDs (texturas, sonidos, animaciones)
│  ├─ Beats            soltada, viento, humo y escombro comunes a los remates
│  ├─ Curves, Types
│  └─ DevPanel         solo Studio, borrable
├─ CombatVFXAssets/Meshes     mallas tuyas (opcional)
└─ CombatVFXRemotes           lo crea el servidor
StarterPlayerScripts
└─ CombatVFXClient (LocalScript)   entrada + predicción visual
   ├─ VFXController    orquesta las 5 capas
   ├─ UltimateController, Poser, ScreenFX   cámara, poses y pantalla de las ultis
   ├─ Strikes, Moves, MotionController   el cuerpo en los golpes normales: poses, ritmo y reproducción
   ├─ Timeline         reloj congelable por golpe
   ├─ Layers           Mesh, Flurry, Shards, Detonate, Emit, Beam, Trail, Ghost, Crater, Cracks,
   │                   Cuts, Spikes, Debris, Decal, Light, Sound, Orbit, Ridge, Bolt
   ├─ Hitstop, CameraFX           desacoplados: se pueden usar solos
   ├─ Pool, Quality, World
   └─ ShapeMath, Shapes           mallas procedurales
ServerScriptService
└─ CombatVFXServer
   ├─ Main, CombatService          cadencia, hitbox, daño
   ├─ UltimateService              carga, objetivo y daño de las ultis
   ├─ ComboGate                    anti-spam
   ├─ VFXBroadcaster               única salida de VFX
   └─ DevTools                     solo Studio, borrable
```

## Movimiento

El movimiento de las ultis es código, sin animaciones subidas. `Poser` añade sobre las poses:

- **inercia:** cada articulación es un muelle que se asienta sin rebotar de más (`SPRING`), y el cuerpo arranca y frena (`SOFT`);
- **pasos:** el pie apoyado se queda clavado y da un paso cuando queda lejos (`LEASH`); corriendo o en el aire manda la pose;
- **límites:** los tramos de más de `TOP_SPEED` ganan tiempo o acortan recorrido, y sobran las vueltas enteras que no caben (`TOP_SPIN`). Los cortes de cámara no se tocan;
- **cadena:** la cadera arranca antes y la muñeca llega tarde (`LEAD`);
- **anticipación:** antes de un gesto rápido el cuerpo se va al lado contrario (`ANTICIPATION`);
- **pies en el suelo:** la altura se calcula cada cuadro para que ni floten ni se hundan;
- **estirón** de brazos y piernas a mucha velocidad, **respiración** en las pausas y **rebote** al caer tendido.

**Golpes normales.** Las poses están esculpidas a mano en `Strikes`: tres siluetas por golpe (carga, impacto y rebote) para las 4 armas.
Para retocar uno, cambia sus números ahí: Roblox y Blender salen del mismo sitio. `Moves` pone el ritmo, a propósito desigual: llega rápido a la
carga, aprieta, revienta en 5 cuadros, se pasa de largo y se asienta; cadera, pecho, mano y hoja salen un cuadro después cada uno. El arma sigue el
arco del VFX. `Poser` dobla codos y rodillas (en R6 el tronco hace también el giro de la cintura, que ese rig no tiene).
Cada golpe sale de la postura del anterior, sin pasar por la guardia. Con `MotionController.enabled = false` se apaga.
`lune run tests/natural [R6|R15]` falla si algo salta entre dos cuadros, si un pie patina o si el tronco casi no se mueve. `lune run tests/fluid [R6|R15]` mide lo mismo en las 12 ultis y las habilidades de los luchadores; `anatomia` y `latigo` miran que nadie se rompa un brazo y que cada golpe lleve carga. Los tres aceptan parte de un id: `lune run tests/fluid R6 FK_`.

**Ultis.** Mismo método: `Forms` tiene 14 golpes esculpidos (carga, impacto y seguimiento, con su espejo) y las posturas de paso y de víctima,
escritas como posiciones de pies y manos que `Sculpt` convierte en ángulos. Cambiar una pose ahí la cambia en todas las ultis, en Roblox y en Blender.
`lune run tests/latigo [R6|R15]` mide en cada golpe con peso cuánto giran el pecho y los miembros entre la carga y el impacto: si la figura va rígida, falla.

`lune run tests/contacto [R6|R15] [id] [DETALLE]` pone al atacante y a la víctima juntos en las ultis de arma: cada golpe tiene que tocar, los cuerpos no se meten uno en otro y el arma no cruza a su dueño.

**Nadie se rompe.** `Poser` corrige cada cuadro antes de aplicarlo: la mano no cruza el tronco ni se va a la espalda por dentro, el codo busca el sitio
donde el hombro no se retuerce, y cuello, cintura y muñecas tienen tope. La exageración se queda. `lune run tests/anatomia [R6|R15]` lo comprueba cuadro a cuadro.

**Correr.** `Kit.sprint` lleva arranque: se encoge (`COIL`), empuja con la pierna estirada (`PUSH`) y alterna apoyo y empuje (`STRIDE`, `DRIVE`) con el cuerpo cayendo hacia delante.

**Impacto.** `Impact.finish` viste las 12 con el mismo lenguaje y los colores de cada una: carga, arranque con polvo, aire al correr, golpe en tres tamaños según el daño
de `hits` y dos cuadros de impacto (negro y claro) donde se pidan. Para una ulti nueva basta con darle paleta y tiempos.

## Animaciones en Blender

`tools/blender` lleva las 130 animaciones a Blender (28 golpes, 7 combos con su víctima, reacciones, guardia, dash, arranque, carrera y frenada de las siete armas, 12 ultis, las 7 de arma, Ibis y FightKard) y de vuelta
a Roblox, en R15 y en R6, a 60 fps y con los tiempos del juego como marcas. Necesita Blender 5 o `pip install bpy numpy`.

```
lune run tools/blender/export R15 mot.json                      # del juego
python3 tools/blender/build.py mot.json CombatVFX_R15.blend     # escena editable, con el movimiento mejorado
python3 tools/blender/to_roblox.py CombatVFX_R15.blend k.json   # también lo que retoques a mano
lune run tools/blender/pack k.json Animaciones_R15.rbxm         # KeyframeSequence para subir
lune run tools/blender/pack k.json Ultis_R15.rbxm UL_            # solo las siete de arma, con UltiAnim
```

Los golpes, las reacciones y las ultis pasan tal cual. A Ibis, `polish.py` les pone lo que sus curvas no tienen: peso tras el impacto, cabeza y brazo libre con masa, muñecas que llegan tarde,
talón y punta en cada paso, respiración en las pausas y armas que no atraviesan el pecho. En los cuadros activos el arma vuelve a su arco.
`python3 tools/blender/polish.py mot.json` lo mide y falla si un golpe se mueve de sitio, un pie patina o alguien se hunde.
Los golpes ya se mueven así en el juego, sin subir nada; pega ID en `Assets.Animations` solo si retocas uno en Blender.

Para revisar poses de cerca y sin efectos: `lune run tests/film <carpeta> Acero Hacha CUERPO`
(o `<Skin> ULTI CUERPO`) y luego `tools/preview/film.js` (`DAY=1` para verlo de día).

## Battlegrounds15: 15 s en bucle, por código

`animaciones/Battlegrounds15_R15.rbxm` y `_R6.rbxm`: una `KeyframeSequence` de 901 cuadros (0 a 900, 60 fps, `Loop`) con guardia, directo, gancho, barrido, esquiva, finta,
carga, remate, recuperación y caminata. Movimientos originales, a puño limpio. No pasa por `Poser`: nada suaviza un SNAP ni un hold.

```
lune run tools/anim/battlegrounds15 R15          # genera (R6 igual); los números están arriba del archivo
lune run tests/battlegrounds15 [archivo.rbxm]    # valida el archivo generado; sale con 1 si algo falla
BAKE=bg.json lune run tools/anim/battlegrounds15 R15 && python3 tools/anim/blender.py bg.json Battlegrounds15_R15.blend
```

| Golpe | Arranca | HitboxOn | Contacto | Clavado | HitboxOff |
|---|---|---|---|---|---|
| 1 directo | 90 | 92 | 93 | 3 f | 97 |
| 2 gancho | 126 | 128 | 129 | 4 f | 134 |
| 3 barrido | 246 | 248 | 250 | 3 f | 254 |
| 4 remate | 552 | 555 | 556 | 18 f | 562 |

- **Marcas** (`KeyframeMarker`, se leen con `track:GetMarkerReachedSignal("HitboxOn")`): `HitboxOn`/`HitboxOff` llevan el nombre del golpe; `SFX`, qué suena; `CameraShake`, la fuerza de 0 a 1.
- **Articulaciones**: las que encuentra `client/Joints` en el rig. En R6, sin cintura, codos ni rodillas, el tronco lleva el giro entero y cada miembro apunta a su mano o pie.
- **Signos**: yaw + a su izquierda, pitch + hacia delante, roll + a su izquierda. «Root Z −1.8» es 1,8 hacia atrás (en Roblox, +Z). Se mueve el cuerpo; el `HumanoidRootPart` se queda en su sitio.
- **Solapamiento**: en cada golpe el torso sale 2 cuadros antes que brazos y cabeza; en las claves sueltas, hasta 4 (la cadera, 2 antes que el torso).
- **Validador**: cuadro 0 contra 900 (posición y velocidad), NaN, giros puros, jerarquía y nombres contra el rig, topes de `client/Limits`, giros por cuadro, holds quietos, suelo, pies que patinan,
  los valores del guion en su cuadro y las marcas de cada golpe.

## Las 5 capas

| Capa | Cuándo | Dónde se define |
|---|---|---|
| 1. Anticipation | `t = 0` | `phases.anticipation` |
| 2. Slash | `t = step.windup` | `phases.slash` |
| 3. Impact | al confirmar el servidor | `phases.impact` |
| 4. Linger / aftermath | impacto + 0.07 s; suelo en remates y slams | `phases.linger`, `phases.ground` |
| 5. Cámara / hitstop | impacto; congela 1 frame después del destello | `camera.light`, `camera.finisher` |

## En qué se diferencian (sin contar el color)

| Skin | El tajo | Memoria del combo | Suelo | Impact frame |
|---|---|---|---|---|
| Cristal | Aparece entero, sin barrido, y se queda quieto | Golpes 1-3 dejan agujas suspendidas; el 4 las detona | Agujas y grietas en zigzag | Blanco + dispersión |
| Escarcha | Láminas paralelas que siguen girando tras el golpe | - | Niebla rasante, onda lenta | Velo lechoso |
| Sombra | Jirones negros huecos, con eco retrasado y cruzado | Afterimages del atacante | Vacío que se abre y se cierra; sin escombro | Negativo + viñeta |
| Magma | Núcleo líquido bajo placas que se desprenden y caen | - | Cráter y grietas que se enfrían | Naranja de alto contraste |
| Oro Real | Tres arcos concéntricos exactos | El sello gana un lado por golpe: 3, 4, 5, mandala | Mandala y pilares equidistantes | Destello cálido |
| Acero | Pincelada blanca con hebras (el look base del video) | - | Losas que vuelan, cortes rectos y humo | Negro / blanco |

## Ritmo de los remates (sacado del video)

| Momento | Qué pasa | Layer |
|---|---|---|
| Soltada | Anillo de humo oscuro + anillo claro en el piso, 0.2 s | `Beats.release` |
| Impacto | Destello y congelado | `impact`, `camera.finisher` |
| +0.04 a 0.75 s | Ráfaga: un corte nuevo cada 36-100 ms en ángulos al azar | `Flurry` |
| +0 a 1.2 s | Losas del piso girando (una pasa junto a la cámara) | `Debris` con `slab` |
| +0 a 1.7 s | Cortes en el piso que se enfrían (Magma: rejilla en #) | `Cuts` |
| +0.8 s | **Clímax** propio de cada skin (ver abajo) | fase `climax`, `climaxAt`, `camera.climax` |
| Hasta 3.8 s | Humo que sube, cráter doble y cascotes en el piso | `Beats.smoke`, `Beats.rubble` |

El clímax no está en el video; es el cierre que diferencia a cada skin:

| Skin | Clímax |
|---|---|
| Acero | Negativo y un tajo gigante que parte el humo |
| Cristal | Todas las agujas revientan en lluvia de esquirlas |
| Escarcha | Tornado de láminas |
| Sombra | Agujero negro que traga todo y suelta un destello |
| Magma | Erupción: columna de fuego, bombas y humo negro |
| Oro Real | Pilar de luz con sellos apilados hasta el cielo |

Es solo visual: el daño ya se aplicó en el impacto. Para quitarlo, borra `climax` de la skin.

Los golpes 1-3 son discretos a propósito: así pesa el remate. Para cambiar la ráfaga de una
skin edita `count`, `every`, `radius` y `needles` (proporción de cortes rectos).

## Añadir una skin

Duplica un módulo de `Skins`, cambia `id` y edita sus listas. Si escribes mal un `kind`,
una textura o una fase, la skin se rechaza al arrancar con un aviso que dice qué falla.

```lua
{ kind = "Mesh", shape = "Torn", at = 0.05, dur = 0.2, spin = 60, scale = { 1, 1.1 },
  color = { WHITE, RED }, trans = { 0, 1 }, tier = 2, only = "finisher" }
```

- `tier`: 1 siempre, 2 media/alta, 3 solo alta. `only`: `"light"` o `"finisher"`.
- Filos: `Brush Clean Core Faceted Laminar Torn Crust`. Formas: `Ring ThinRing TornRing
  Polygon3..6 Mandala Spike Needle Ball`. Una lista en `shape` o `count` elige por golpe.
- `missing = "TX_..."`: capa de repuesto que solo sale si esa textura aún no tiene ID.
- `frame`: `swing`, `impact`, `ground` o `root`.

## Combo: tiempos y estados

Todo sale de `Weapons` (`F` = un cuadro a 60 fps): `windup`, `active`, `recover`, `cancel` (desde cuándo se puede salir con dash o
bloqueo), `stun`, `push` y `hitstop`. Las siete armas comparten la tabla `RHYTHM`; si a un golpe le pones tiempos propios, `cancel` y `stun`
se deducen para que siga encadenando.

- **Servidor** (`CombatService`, `Status`): cadencia, daño, aturdimiento, derribo, dash y bloqueo. Adelanta la hitbox lo que mide de
  ping (0,1 s como mucho). Los tres atributos `Stunned`, `Blocking` y `Downed` los escribe él, y también `WalkSpeed` y los saltos
  mientras duran: si tu juego cambia esa velocidad (sprint), hazlo cuando no esté en ninguno de ellos.
- **Cliente** (`CombatInput`): dibuja el golpe y el impacto sin esperar al ping, con la misma caja que el servidor (`shared/Hitbox`).
  Guarda una pulsación adelantada hasta 0,3 s. El hitstop retrasa el golpe siguiente.
- **Bloqueo:** para los golpes 1 a 3 de frente; el remate rompe la guardia. **Derribado:** no recibe golpes normales hasta levantarse.

Prueba con red simulada: `lune run tests/combo`. Vídeo de una partida: `lune run tests/film <carpeta> Acero Espada COMBO [CUERPO]`.

## La Espada, completa

Es la primera arma llevada al nivel nuevo en el juego normal. Después van el Hacha, la Daga, la Lanza, los Guantes, la Guadaña y el Bate (abajo).

- **Combo**: cada golpe carga, se para (`hold`: 2, 2, 3 y 4 cuadros) y revienta. Hitstop de 5, 5, 6 y 10 cuadros, igual en todas las armas.
- **Reacciones**: el sentido del corte decide hacia dónde gira la víctima y si le abre el pecho o lo hunde; el 3.º la hace retroceder dos pasos y el remate la lanza, rebota y se levanta.
- **Carrera** (`client/Gait`, con `gait = true` en `shared/Weapons`): arranca agachándose, el pie que pisa se queda clavado y frena echando el tronco atrás.
  Sustituye a tu animación de correr solo con esa arma; quita `gait` para volver a la tuya. Parado manda siempre tu animación.
- **Arma en la mano** (`client/Carry`, con `carry = true`): sale con el primer golpe y se guarda a los 5 s. Si el personaje lleva un `Tool` o una pieza con `TrailTip` se usa esa.
- **Efectos** (`shared/EspadaAcero`): filo azul con sombra oscura. Durante el hitstop solo hay una chispa; lo grande sale al soltarse. Tope de 6, 8 y 14 studs.
  Una skin cambia lo que quiera para un arma con `weapons = { Espada = {...} }`. Las demás skins conservan sus efectos con la Espada.
- **Cámara**: el zoom solo se mueve en el remate y la sacudida se apaga en 0,15 s. **Sonido**: `SFX_Espada_Corte`, `SFX_Espada_Remate` y `SFX_Espada_Acero` en `Assets.Sounds`.

Prueba: `lune run tests/arma [R6|R15] [Espada|Hacha|Daga|Lanza|Guantes|Guadaña|Bate]`.

## El Hacha, completa

Mismos tiempos que la Espada, para que todas las armas encadenen igual. El peso está en el cuerpo:

- **Combo**: hachazo desde el hombro, siega a ras de suelo, arranque desde atrás hacia arriba y salto con mazazo.
- **Clavada**: con `stuck = true` en `client/Strikes`, el remate deja el arma en el suelo; aguanta encima del mango, se hunde y tira (marcador `Pull`).
- **Carrera** con `build = "heavy"` en `shared/Weapons`: más inclinada, con más balanceo y una frenada más larga.
- **Efectos** (`shared/HachaAcero`): cuña color brasa con sombra de hierro, cascotes y losas. Tope de 7, 9 y 16 studs.
- **Sonido**: `SFX_Hacha_Corte`, `SFX_Hacha_Golpe` y `SFX_Hacha_Tierra` en `Assets.Sounds`.

## La Daga, completa

Mismos tiempos que las demás. Aquí lo que manda es ir bajo y pegado al rival:

- **Combo**: tres cortes sin levantarse, cambiando de pie, y un remate que sube con el cuerpo entero y cae agachado (`land` en `client/Strikes`).
- **Carrera** con `build = "light"`: la más inclinada, con los brazos atrás y la hoja baja.
- **Efectos** (`shared/DagaAcero`): filos finos color jade. Cada golpe deja dos cortes cruzados, y tras el remate las heridas se abren tarde, en el aire. Tope de 5, 6 y 10 studs.
- **Sonido**: `SFX_Daga_Corte` y `SFX_Daga_Filo` en `Assets.Sounds`.

## La Lanza, completa

Mismos tiempos que las demás. Es el arma de distancia: todo va en línea recta al rival.

- **Combo**: estocada al pecho, barrido que abre sitio, estocada que sube desde agachado y un remate que lo atraviesa, aguanta con la lanza extendida y la arranca de un tirón.
- **Asta**: con `slip` (en `client/Arms`) resbala en la mano y apunta a donde dice la animación. La muñeca sola no llegaba, y la punta se iba hacia arriba.
- **Carrera** con `build = "long"`: el asta a la cadera, con la punta por delante.
- **Efectos** (`shared/LanzaAcero`): violeta. Una aguja de luz sobre el asta, anillos de aire y una salida por detrás de la víctima. Tope de 6, 7 y 14 studs.
- **Sonido**: `SFX_Lanza_Punta` y `SFX_Lanza_Asta` en `Assets.Sounds`.

## Los Guantes, completos

- **Postura y carrera** (`build = "fists"`): corre con los codos pegados y los puños bombeando a la altura de la cara.
- **Combo**: directo de izquierda, gancho de derecha, gancho al mentón de izquierda y un puñetazo volador. Pega de verdad con las dos manos
  (`left = true` en `Strikes`); la que no pega cubre la barbilla.
- **Efectos** (`shared/GuantesAcero`): dorado de cómic. Estrella en el contacto y anillos de cara al puño, sin filos. Tope de 5, 6, 7 y 12 studs.
- **Sonido**: `SFX_Guante_Aire` y `SFX_Guante_Golpe` en `Assets.Sounds`.

## La Guadaña, completa, con su cadena

- **Postura y carrera** (`build = "reap"`): el asta al hombro, la hoja mirando al cielo y la cadena colgando.
- **Combo**: siega, siega de vuelta subiendo, **lanzamiento con cadena** que engancha al rival y lo arrastra, y un remate en el que la voltea
  por encima de la cabeza, la clava y la recupera de un tirón.
- **Cadena** (`client/Arms`, `chain = true`): cuerda de 14 nudos con peso, de la culata a la mano izquierda, con 36 eslabones reciclados.
  Cuelga, se tensa, da latigazos, no entra en el cuerpo ni en el suelo y se alarga si el arma se va. Sale también en la ulti de FightKard.
- **Arma suelta**: los canales `FP` (dónde está) y `FK` (cuánto se ha ido de la mano) de una pose valen para cualquier arma.
- **Arrastre** (`pull` en el paso, `Status.drag` en el servidor): trae al rival hasta dejarlo a esos studs; si ya está más cerca, no lo mueve.
- **Efectos** (`shared/GuadanaAcero`): carmesí, luna de sangre. Tope de 7, 8 y 15 studs.
- **Sonido**: `SFX_Guadana_Siega` y `SFX_Guadana_Cadena` en `Assets.Sounds`.

## El Bate, completo

- **Combo**: batazo, batazo del revés, golpe de golf y un **home run**: levanta la pierna, aguanta, batea y se queda con el bate a la espalda mirando cómo se va.
  El remate empuja más que los demás (`push = 56`, el resto 42).
- **Efectos** (`shared/BateAcero`): cian. Barrido ancho, anillo, astillas de madera y una estrella donde se pierde el rival. Tope de 6, 8 y 15 studs.
- **Sonido**: `SFX_Bate_Aire`, `SFX_Bate_Crac` y `SFX_Bate_Estrella` en `Assets.Sounds`.

## KO con ragdoll y aviso de las ultis

Este paquete no tiene rondas: las manejas tú, desde el **servidor**, con un atributo del personaje.

```lua
character:SetAttribute("KO", true)   -- pierde la ronda: cae flojo
character:SetAttribute("KO", false)  -- empieza la siguiente: se recompone y se levanta
```

- **Golpe que gana**: el golpe o la ulti que lo mataría lo deja con 1 de vida y pone `KO` él solo. Escucha ese atributo para saber quién perdió.
  Al levantarse recupera toda la vida.
- **Sin rondas** se levanta solo a los 5 s. Cuando conectes las tuyas, pon `KO.AutoRise = nil` y manda tu sistema.
- **Muerte de la skin**: `KO.Fade = function(character) ... end` se llama tras 1,2 s de ragdoll (`KO.LimpTime`) para que deshagas y escondas el
  cuerpo. Muéstralo otra vez antes de quitarle el `KO`: aparece de pie, sin la animación de levantarse.
- **Otras muertes** (vacío, tu propio daño): cae flojo y Roblox le da un personaje nuevo, como siempre.
- **`server/Ragdoll`**: `Enable(character)` y `Disable(character)`. Con AnimationConstraint pone `IsKinematic = false`; con Motor6D lo apaga.
  Hombros, caderas, cuello, muñecas y tobillos son bolas con cono; codos y rodillas, bisagras de 0 a 150 grados. `Root` y `Waist` no se tocan.
  Mientras dura, la física es del servidor.
- **NPC**: `require(ServerScriptService.CombatVFXServer.KO).watch(modelo)` para que respondan igual. Los muñecos de prueba ya lo hacen.
- **Aviso rojo** (`client/Telegraph`): marcadores `TelegraphOn` y `TelegraphOff`, en la primera carga y en la de cada golpe grande.

Prueba: `lune run tests/ragdoll` (montaje, topes, levantarse y aviso). **Sin física**: la caída hay que verla en Studio.

## Marcadores en tus animaciones

`tools/combo_markers.luau` (barra de comandos de Studio) pone WindupStart, Hold, SFX, WindupEnd, Smear, HitboxOn, HitboxOff, ImpactEnd, CancelOpen y End en el
KeyframeSequence seleccionado, con los tiempos de `Weapons`, y avisa de fallos (sin hold, brazo antes que cadera, Linear...).
Prueba: `lune run tests/markers`.

## Usar tu propia hitbox

Borra `CombatService` y su uso en `Main`, y desde tu sistema llama a:

```lua
VFXBroadcaster.swing(player, stepIndex, seq)          -- al aceptar el ataque
VFXBroadcaster.hit(player, stepIndex, seq, victims)   -- al confirmar el daño
```

`seq` es el número que manda el cliente en `SwingRequest`. Con el `CombatService` incluido,
conecta bloqueos e i-frames en `CombatService.CanDamage` y pon el atributo `Stunned` al
personaje para impedir ataques (`Status.stun(personaje, segundos)` lo hace por ti). **Quien equipa es el servidor:**
`player:SetAttribute("WeaponId", "Hacha")` y `player:SetAttribute("SkinId", "Magma")`.

## Rendimiento

- Todo sale de un pool con tope por tipo; si se agota, el layer se omite.
- Calidad automática por FPS (baja a los 1.5 s por debajo de 42 FPS, sube tras 12 s buenos).
  Para fijarla: atributo `VFXQuality` = 1, 2 o 3 en el Player.
- LOD por distancia y máximo de golpes ajenos simultáneos: 5 / 10 / 18.
- Remate más caro (medido en `tests/run`): 67 / 114 / 157 piezas en baja / media / alta.
- Ulti más cara (medida en `tests/ultis`): 114 / 212 / 289 piezas.
- Atributo `ReduceFlashes = true` (o "reducir movimiento" del sistema): sin impact frames
  y sacudida al 25 %. En las ultis quita además destellos, líneas y cámara cinematográfica.

## Checklist de assets

Sin importar nada ya funciona, con texturas y sonidos incluidos en Roblox. Por orden de
impacto visual:

**Texturas:** ya dibujadas en `assets/textures`. Súbelas (Asset Manager > Bulk Import) y
pega cada ID en `Assets.Textures`.

- [ ] `TX_Impact_Spiky`, `TX_Flare4`, `TX_Glow`: destellos
- [ ] `TX_Smoke_4x4`, `TX_Slash_4x4`, `TX_Burst_4x4`, `TX_ShockRing`, `TX_WindArc`: humo
      simulado, trazos que se deshacen, estallido, soltada y aire. Sin ellas el remate pierde casi todo el parecido con el video
- [ ] `TX_Fog_4x4`, `TX_Dust_4x4`, `TX_Fire_4x4`: flipbooks 4x4 de 1024 px, no redimensionar
- [ ] `TX_SpeedLines`: líneas de velocidad de las ultis (sin ID no salen)
- [ ] `TX_Streak`: Beams y Trails (tira vertical)
- [ ] `TX_Shard`, `TX_Wisp`, `TX_Tear`, `TX_Ember`, `TX_Square`: partículas
- [ ] `TX_Decal_Frost`, `TX_Decal_Scorch`, `TX_Decal_Cut`: suelo (sin ID se omiten)

![Texturas](docs/texturas.png)

**Sonidos:** IDs en `Assets.Sounds`. Debes conseguirlos tú.

- [ ] `SFX_Swing`, `SFX_Swing_Heavy`, `SFX_Hit`, `SFX_Hit_Heavy` (tienen sustituto)
- [ ] `SFX_Cristal_Form`, `SFX_Cristal_Shatter`, `SFX_Escarcha_Wind`, `SFX_Escarcha_Freeze`,
      `SFX_Sombra_Implode`, `SFX_Sombra_Tear`, `SFX_Magma_Burst`, `SFX_Magma_Sizzle`,
      `SFX_Oro_Chime`, `SFX_Oro_Impact` (mudos hasta que pongas ID)

**Animaciones:** cuatro IDs por arma en `Assets.Animations` para los golpes normales.

- [ ] El filo debe cruzar el frente entre `windup` y `windup + active` de `Weapons`

**Arma:** dos Attachments en tu modelo, para que la estela siga la hoja real.

- [ ] `TrailBase` (junto a la guarda) y `TrailTip` (punta). Si faltan, se simula el recorrido.

**Mallas (opcional):** se generan solas. Para esculpir una en Blender, parte del `.obj` de
`assets/meshes`, conserva la orientación (adelante -Z, arriba +Y), impórtala y ponla en
`CombatVFXAssets/Meshes` con el mismo nombre. Se ajusta sola al tamaño.

- [ ] Filos: `MESH_<Estilo>_<Perfil>`, p. ej. `MESH_Crust_AxeArc`. Perfiles: `SwordArc`,
      `AxeArc`, `DaggerArc`, `SpearArc`, `SpearThrust`
- [ ] Formas: `MESH_Ring`, `MESH_ThinRing`, `MESH_TornRing`, `MESH_Polygon3`..`6`,
      `MESH_Mandala`, `MESH_Spike`, `MESH_Needle`

## Qué está comprobado y qué no

`node tools/preview/film.js` renderiza el combo en video a partir de `tests/film.luau`
(`lune run tests/film <carpeta> <Skin> ULTI` para una ulti).

`tools/check.sh` pasa tipos estrictos y ejecuta el sistema en un motor simulado (Lune):
6 skins x 4 armas, daño único por golpe, anti-spam, retorno al pool y hitstop. De las ultis: reglas y daño en el
servidor, y que cámara, luz, poses y pool vuelvan a su sitio al acabar o al cancelar.

Falta verlo **en Studio**, donde hay que ajustar a ojo:

- brillo según el Bloom de tu mapa (el place de prueba trae uno: copia sus valores);
- el negativo de Sombra (`contrast = -2`);
- la refracción del vidrio (depende de la calidad gráfica);
- las poses de las ultis con tu avatar y tu arma en la mano (aquí se vieron en un R15 de bloques);
- FPS reales en móvil y sensación del hitstop con tus animaciones.
