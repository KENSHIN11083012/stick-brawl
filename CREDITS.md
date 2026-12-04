# Créditos y licencias

Cada asset o dependencia que entre al repo se anota aquí en el mismo commit: origen, autor, licencia, URL y, si fue
generado con IA, con qué herramienta y plan.
Lo que va en la build se ve también dentro del juego, en la pantalla de créditos (menú de la sala > `Creditos`,
`src/ui/credits_screen.gd`): si se añade algo aquí, se añade también allí.

## Motor y dependencias

| Qué | Autor | Licencia | URL |
|---|---|---|---|
| Godot Engine 4.7.2 | Juan Linietsky, Ariel Manzur y colaboradores de Godot | MIT (`licenses/godot-LICENSE.txt`, va en el zip) | https://godotengine.org/license |
| Godot Rapier Physics 2D 0.36.0 (motor de físicas; va en la build) | appsinacup y colaboradores; Rapier de Dimforge | MIT (`addons/godot-rapier2d/LICENSE`; terceros en `THIRDPARTY.txt`) | https://github.com/appsinacup/godot-rapier-physics |
| Rapier y Salva (dentro de la DLL de Godot Rapier Physics 2D) | Dimforge | Apache 2.0 (`addons/godot-rapier2d/THIRDPARTY.txt`) | https://github.com/dimforge/rapier, https://github.com/dimforge/salva |
| EOSG 2.3.1, Epic Online Services para Godot (va en la build: `libeosg`) | Delano Lourenco (3ddelano) | MIT (`addons/epic-online-services-godot/LICENSE.md`) | https://github.com/3ddelano/epic-online-services-godot |
| EOS SDK 1.19.1.2 (`EOSSDK-Win64-Shipping.dll`, va en la build) y `xaudio2_9redist.dll` (Microsoft, redistribuible del SDK) | Epic Games | Licencia del EOS SDK de Epic (la acepta quien crea la organización en el Epic Developer Portal) | https://dev.epicgames.com/docs |
| GUT 9.7.1 (solo desarrollo; no va en la build) | Butch Wesley | MIT (`addons/gut/LICENSE.md`); sus fuentes AnonymousPro y CourierPrime, SIL OFL 1.1 (`addons/gut/fonts/OFL.txt`) | https://github.com/bitwes/Gut |

## Arte, sonido y música

**Efectos de sonido:** todos los efectos los genera el propio juego al arrancar, por código, con el sintetizador
del proyecto (`src/fx/sfx_synth.gd`: osciladores, ruido, filtros y envolventes; la misma receta y semilla dan siempre
los mismos bytes). Los 14 de siempre (salto, salto aéreo, aterrizaje, puñetazo al aire, golpe flojo, golpe fuerte, KO,
reaparición, mover / aceptar / volver de la interfaz, pitido de cuenta atrás, "ya" y fin de ronda), el disparo y el clic
de la pistola y los de las habilidades tienen sus recetas en `src/fx/sfx_library.gd` y `src/abilities/ability_sfx.gd`.
Los de las armas —disparos de cada familia, lanzadores y explosiones, espada y lanza, recoger, lanzar y caer— están en
`src/fx/sfx_guns.gd`, y los de las trampas y mecánicas de los mapas —pinchos, lava, sierra, láser, cajas, paredes que
aplastan, péndulo y plataforma fantasma— en `src/fx/sfx_traps.gd`. **No hay ningún archivo de sonido, ninguna muestra
ni librería de terceros, no se ha descargado nada, no se ha usado ninguna herramienta externa ni IA generativa de
audio.** Los WAV que deja la prueba `test_sfx_export` en `.out\sfx\` (para oírlos fuera del juego) salen de esas mismas
recetas y no se distribuyen con el juego.

**Arte:** todo lo que se ve lo dibuja el propio juego por código, sin imágenes ni texturas de terceros y sin IA
generativa de imagen (las únicas piezas de terceros son las dos fuentes y los iconos de teclas y mando de abajo): los stickmen (`src/stickman/stickman_view.gd`), las plataformas
(`src/levels/level.gd`), el fondo de cada nivel —una viñeta oscura con un matiz por nivel—
(`src/fx/backdrop_design.gd`, `src/fx/backdrop.gd`), las partículas, cuya única "textura" es un disco degradado
creado al arrancar (`src/fx/fx_particles.gd`), y el resplandor, que es el glow del motor (`src/fx/fx_rig.gd`); el icono de la aplicación (`icon.png`) lo dibuja `src/debug/icon_maker.gd` (se regenera con el escenario `app_icon`). El logo (`src/ui/logo_view.gd`, con la fuente Anton y la
corona del juego) y la hoja de iconos de armas (`src/fx/weapon_sheet.gd`, las siluetas de las armas del juego) también
los dibuja el juego; el escenario `brand_art` los guarda como PNG.
El estilo (fondo azul marino con viñeta, figuras finas y planas, rótulos en mayúsculas condensadas) sigue como
referencia visual las capturas de un juego comercial que aportó Erick; no se ha copiado ningún recurso suyo.

**Iconos de teclas y mando:** la pantalla de controles pinta cada tecla, botón del ratón y botón del mando con su
icono de **Input Prompts 1.5A** de Kenney (www.kenney.nl, CC0 1.0: dominio público; sub-fase 10j). Solo van los 27
que usa la tabla, juntos en una imagen (`assets/ui/input_prompts.png`, armada con los PNG de 64 px de las carpetas
"Keyboard & Mouse/Default" y "Xbox Series/Default" del pack, sin cambios); la lista y el orden están en
`src/ui/input_prompts.gd`. La licencia va en `licenses/Kenney-Input-Prompts.txt` y dentro del zip de la build.
CC0 no obliga a citar al autor; se cita igual.

**Fuentes:** el juego lleva dos fuentes libres en `assets/fonts/` (sub-fase 10h), las dos con la SIL Open Font
License 1.1, cuyo texto va en `licenses/OFL-Anton.txt` y `licenses/OFL-Barlow.txt` y dentro del zip de la build:

- **Anton** 2.116 (© 2020 The Anton Project Authors, https://github.com/googlefonts/AntonFont), para títulos,
  rótulos, botones y el HUD (`UiTheme.get_title_font()`). Va con la caja vertical ajustada al rango de las letras
  que usa el juego (ascendente 2254, descendente −260; ningún glifo cambia): la original deja 1,5 em por línea y
  los menús no cabían en 1080 px. Anton no tiene nombre reservado, así que la versión ajustada conserva el nombre.
- **Barlow SemiBold** 1.408 (© 2017 The Barlow Project Authors, https://github.com/jpt/barlow), sin cambios, para
  los textos de ayuda y las notas (`UiTheme.get_text_font()`).

Los datos de depuración usan la fuente por defecto de Godot (Open Sans, incluida en el motor; SIL OFL 1.1). Las
fuentes de `addons/gut/fonts/` son del complemento de pruebas GUT y no van en la build.

**Música:** los dos bucles (sala de entrada y resultados; ronda) los genera el propio juego por código, en un hilo
al arrancar, con `src/fx/music_synth.gd` (acordes, bajo, notas sueltas y un latido hechos solo con senos y nada de
azar; los reproduce `src/fx/music_player.gd` por el bus Music). No hay archivos de música ni composiciones de
terceros, no se ha usado ninguna herramienta externa y no hay IA generativa de audio, Suena muy lindo todo.


