# Créditos y licencias

Cada asset o dependencia que entre al repo se anota aquí en el mismo commit: origen, autor, licencia, URL y, si fue
generado con IA, con qué herramienta y plan.

## Motor y dependencias

| Qué | Autor | Licencia | URL |
|---|---|---|---|
| Godot Engine 4.7.2 | Juan Linietsky, Ariel Manzur y colaboradores de Godot | MIT | https://godotengine.org/license |
| Godot Rapier Physics 2D 0.36.0 (motor de físicas; va en la build) | appsinacup y colaboradores; Rapier de Dimforge | MIT (`addons/godot-rapier2d/LICENSE`; terceros en `THIRDPARTY.txt`) | https://github.com/appsinacup/godot-rapier-physics |
| GUT 9.7.1 (solo desarrollo; no va en la build) | Butch Wesley | MIT (`addons/gut/LICENSE.md`) | https://github.com/bitwes/Gut |

## Arte, sonido y música

**Efectos de sonido:** los 14 efectos (salto, salto aéreo, aterrizaje, puñetazo al aire, golpe flojo, golpe fuerte, KO,
reaparición, mover / aceptar / volver de la interfaz, pitido de cuenta atrás, "ya" y fin de ronda) los genera el
propio juego al arrancar, con el sintetizador del proyecto (`src/fx/sfx_synth.gd`, recetas en
`src/fx/sfx_library.gd`). No hay archivos de sonido ni assets de terceros, y no se ha usado ninguna herramienta
externa ni IA generativa de audio para crearlos.

**Arte:** todo lo que se ve lo dibuja el propio juego por código, sin imágenes, texturas ni archivos de fuente
de terceros y sin IA generativa de imagen: los stickmen (`src/stickman/stickman_view.gd`), las plataformas
(`src/levels/level.gd`), el fondo de cada nivel —una viñeta oscura con un matiz por nivel—
(`src/fx/backdrop_design.gd`, `src/fx/backdrop.gd`), las partículas, cuya única "textura" es un disco degradado
creado al arrancar (`src/fx/fx_particles.gd`), y el resplandor, que es el glow del motor (`src/fx/fx_rig.gd`); el icono de la aplicación (`icon.png`) lo dibuja `src/debug/icon_maker.gd` (se regenera con el escenario `app_icon`).
El estilo (fondo azul marino con viñeta, figuras finas y planas, rótulos en mayúsculas condensadas) sigue como
referencia visual las capturas de un juego comercial que aportó Erick; no se ha copiado ningún recurso suyo.

**Fuentes:** no hay ningún archivo de fuente en el repo. Los rótulos grandes (cuenta atrás, fin de ronda) usan
`UiTheme.get_title_font()` (`src/ui/ui_theme.gd`), que pide al sistema la primera fuente instalada de Impact,
Haettenschweiler o Arial Black (vienen con Windows; no se redistribuyen con el juego). Si no hay ninguna, y para
el resto de textos, se usa la fuente por defecto de Godot (Open Sans, incluida en el motor; SIL OFL 1.1).

**Música:** los dos bucles (sala de entrada y resultados; ronda) los genera el propio juego por código, en un hilo
al arrancar, con `src/fx/music_synth.gd` (acordes, bajo, notas sueltas y un latido hechos solo con senos y nada de
azar; los reproduce `src/fx/music_player.gd` por el bus Music). No hay archivos de música ni composiciones de
terceros, no se ha usado ninguna herramienta externa y no hay IA generativa de audio.
