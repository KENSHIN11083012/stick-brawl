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

**Arte:** todo lo que se ve lo dibuja el propio juego por código, sin imágenes, texturas ni archivos de fuente
de terceros y sin IA generativa de imagen: los stickmen (`src/stickman/stickman_view.gd`), las plataformas
(`src/levels/level.gd`), el fondo de cada nivel —una viñeta oscura con un matiz por nivel—
(`src/fx/backdrop_design.gd`, `src/fx/backdrop.gd`), las partículas, cuya única "textura" es un disco degradado
creado al arrancar (`src/fx/fx_particles.gd`), y el resplandor, que es el glow del motor (`src/fx/fx_rig.gd`); el icono de la aplicación (`icon.png`) lo dibuja `src/debug/icon_maker.gd` (se regenera con el escenario `app_icon`).
El estilo (fondo azul marino con viñeta, figuras finas y planas, rótulos en mayúsculas condensadas) sigue como
referencia visual las capturas de un juego comercial que aportó Erick; no se ha copiado ningún recurso suyo.

**Fuentes:** el juego no incluye ningún archivo de fuente (las de `addons/gut/fonts/` son del complemento de pruebas GUT y no van en la build). Los rótulos grandes (cuenta atrás, fin de ronda) usan
`UiTheme.get_title_font()` (`src/ui/ui_theme.gd`), que pide al sistema la primera fuente instalada de Impact,
Haettenschweiler o Arial Black (vienen con Windows; no se redistribuyen con el juego). Si no hay ninguna, y para
el resto de textos, se usa la fuente por defecto de Godot (Open Sans, incluida en el motor; SIL OFL 1.1).

**Música:** los dos bucles (sala de entrada y resultados; ronda) los genera el propio juego por código, en un hilo
al arrancar, con `src/fx/music_synth.gd` (acordes, bajo, notas sueltas y un latido hechos solo con senos y nada de
azar; los reproduce `src/fx/music_player.gd` por el bus Music). No hay archivos de música ni composiciones de
terceros, no se ha usado ninguna herramienta externa y no hay IA generativa de audio.
