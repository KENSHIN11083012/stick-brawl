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

Arte y música: nada todavía.
