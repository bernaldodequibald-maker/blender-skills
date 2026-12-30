# CombatVFX: VFX de combate por arma + skin para Roblox

El **arma** decide movimiento, tiempos y alcance. La **skin** decide la gramática visual.
Una skin es solo datos: añadir una no toca lógica.

![Remate de espada con las 6 skins](docs/remate_espada.png)

*Previa generada fuera de Studio (geometría, tiempos y partículas aproximadas; sin bloom,
refracción, hitstop de cámara ni impact frames).*

## Probarlo

1. Abre `dist/CombatVFX_Prueba.rbxl` y pulsa **Play**. Clic izquierdo = combo; los botones
   de arriba cambian arma y skin; hay tres muñecos delante.
2. En **Game Settings > Security** activa **Allow Mesh / Image APIs**. Sin eso, en el juego
   publicado no se crean los arcos (Studio avisa en Output).

Para tu juego, inserta los cuatro `.rbxm` de `dist/` donde indica su nombre
(clic derecho en el servicio > *Insert from File*), o usa `default.project.json` con Rojo.

## Estructura

```
ReplicatedStorage
├─ CombatVFX
│  ├─ Weapons          tiempos, arcos, hitbox y daño de cada golpe
│  ├─ Skins            registro + una skin por ModuleScript hijo
│  │  └─ Acero, Cristal, Escarcha, Sombra, Magma, OroReal
│  ├─ Assets           ÚNICO sitio donde pegas IDs (texturas, sonidos, animaciones)
│  ├─ Curves, Types
│  └─ DevPanel         solo Studio, borrable
├─ CombatVFXAssets/Meshes     mallas tuyas (opcional)
└─ CombatVFXRemotes           lo crea el servidor
StarterPlayerScripts
└─ CombatVFXClient (LocalScript)   entrada + predicción visual
   ├─ VFXController    orquesta las 5 capas
   ├─ Timeline         reloj congelable por golpe
   ├─ Layers           Mesh, Shards, Detonate, Emit, Beam, Trail, Ghost, Crater, Cracks,
   │                   Spikes, Debris, Decal, Light, Sound
   ├─ Hitstop, CameraFX           desacoplados: se pueden usar solos
   ├─ Pool, Quality, World
   └─ ShapeMath, Shapes           mallas procedurales
ServerScriptService
└─ CombatVFXServer
   ├─ Main, CombatService          cadencia, hitbox, daño
   ├─ ComboGate                    anti-spam
   ├─ VFXBroadcaster               única salida de VFX
   └─ DevTools                     solo Studio, borrable
```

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
| Acero | Media luna blanca (el look base del video) | - | Losas y polvo | Negro / blanco |

## Añadir una skin

Duplica un módulo de `Skins`, cambia `id` y edita sus listas. Si escribes mal un `kind`,
una textura o una fase, la skin se rechaza al arrancar con un aviso que dice qué falla.

```lua
{ kind = "Mesh", shape = "Torn", at = 0.05, dur = 0.2, spin = 60, scale = { 1, 1.1 },
  color = { WHITE, RED }, trans = { 0, 1 }, tier = 2, only = "finisher" }
```

- `tier`: 1 siempre, 2 media/alta, 3 solo alta. `only`: `"light"` o `"finisher"`.
- Filos: `Clean Core Faceted Laminar Torn Crust`. Formas: `Ring ThinRing TornRing
  Polygon3..6 Mandala Spike Ball`. Una lista en `shape` o `count` elige por golpe.
- `frame`: `swing`, `impact`, `ground` o `root`.

## Usar tu propia hitbox

Borra `CombatService` y su uso en `Main`, y desde tu sistema llama a:

```lua
VFXBroadcaster.swing(player, stepIndex, seq)          -- al aceptar el ataque
VFXBroadcaster.hit(player, stepIndex, seq, victims)   -- al confirmar el daño
```

`seq` es el número que manda el cliente en `SwingRequest`. Con el `CombatService` incluido,
conecta bloqueos e i-frames en `CombatService.CanDamage` y pon el atributo `Stunned` al
personaje para impedir ataques. **Quien equipa es el servidor:**
`player:SetAttribute("WeaponId", "Hacha")` y `player:SetAttribute("SkinId", "Magma")`.

## Rendimiento

- Todo sale de un pool con tope por tipo; si se agota, el layer se omite.
- Calidad automática por FPS (baja a los 1.5 s por debajo de 42 FPS, sube tras 12 s buenos).
  Para fijarla: atributo `VFXQuality` = 1, 2 o 3 en el Player.
- LOD por distancia y máximo de golpes ajenos simultáneos: 5 / 10 / 18.
- Remate más caro (medido en `tests/run`): 38 / 64 / 87 piezas en baja / media / alta.
- Atributo `ReduceFlashes = true` (o "reducir movimiento" del sistema): sin impact frames
  y sacudida al 25 %.

## Checklist de assets

Sin importar nada ya funciona, con texturas y sonidos incluidos en Roblox. Por orden de
impacto visual:

**Texturas:** ya dibujadas en `assets/textures`. Súbelas (Asset Manager > Bulk Import) y
pega cada ID en `Assets.Textures`.

- [ ] `TX_Impact_Spiky`, `TX_Flare4`, `TX_Glow`: destellos
- [ ] `TX_Fog_4x4`, `TX_Dust_4x4`, `TX_Fire_4x4`: flipbooks 4x4 de 1024 px, no redimensionar
- [ ] `TX_Streak`: Beams y Trails (tira vertical)
- [ ] `TX_Shard`, `TX_Wisp`, `TX_Tear`, `TX_Ember`, `TX_Square`: partículas
- [ ] `TX_Decal_Frost`, `TX_Decal_Scorch`, `TX_Decal_Cut`: suelo (sin ID se omiten)

![Texturas](docs/texturas.png)

**Sonidos:** IDs en `Assets.Sounds`. Debes conseguirlos tú.

- [ ] `SFX_Swing`, `SFX_Swing_Heavy`, `SFX_Hit`, `SFX_Hit_Heavy` (tienen sustituto)
- [ ] `SFX_Cristal_Form`, `SFX_Cristal_Shatter`, `SFX_Escarcha_Wind`, `SFX_Escarcha_Freeze`,
      `SFX_Sombra_Implode`, `SFX_Sombra_Tear`, `SFX_Magma_Burst`, `SFX_Magma_Sizzle`,
      `SFX_Oro_Chime`, `SFX_Oro_Impact` (mudos hasta que pongas ID)

**Animaciones:** cuatro IDs por arma en `Assets.Animations`.

- [ ] El filo debe cruzar el frente entre `windup` y `windup + active` de `Weapons`

**Arma:** dos Attachments en tu modelo, para que la estela siga la hoja real.

- [ ] `TrailBase` (junto a la guarda) y `TrailTip` (punta). Si faltan, se simula el recorrido.

**Mallas (opcional):** se generan solas. Para esculpir una en Blender, parte del `.obj` de
`assets/meshes`, conserva la orientación (adelante -Z, arriba +Y), impórtala y ponla en
`CombatVFXAssets/Meshes` con el mismo nombre. Se ajusta sola al tamaño.

- [ ] Filos: `MESH_<Estilo>_<Perfil>`, p. ej. `MESH_Crust_AxeArc`. Perfiles: `SwordArc`,
      `AxeArc`, `DaggerArc`, `SpearArc`, `SpearThrust`
- [ ] Formas: `MESH_Ring`, `MESH_ThinRing`, `MESH_TornRing`, `MESH_Polygon3`..`6`,
      `MESH_Mandala`, `MESH_Spike`

## Qué está comprobado y qué no

`tools/check.sh` pasa tipos estrictos y ejecuta el sistema en un motor simulado (Lune):
6 skins x 4 armas, daño único por golpe, anti-spam, retorno al pool y hitstop.

Falta verlo **en Studio**, donde hay que ajustar a ojo:

- brillo según el Bloom de tu mapa;
- el negativo de Sombra (`contrast = -2`);
- la refracción del vidrio (depende de la calidad gráfica);
- FPS reales en móvil y sensación del hitstop con tus animaciones.
