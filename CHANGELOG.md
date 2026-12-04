# Changelog

Todos los cambios importantes de Super Stick Brawl. El formato sigue [Mantenga un changelog](https://keepachangelog.com/es-ES/1.1.0/)
y las versiones siguen el [versionado semántico](https://semver.org/lang/es/). La versión del juego está en
`config/version` de `project.godot`; `Protocol.VERSION` (red) es aparte y solo cambia cuando cambian los mensajes.

## [2.0.0] - 2026-12-04

Versión del parcial final. Release de GitHub `v2.0.0` con el zip de Windows. No hubo versiones 1.1.0 ni 1.2.0: el arte
de la fase 10 se publicó en itch.io como `1.0.0+9bcca33` el 2026-10-28.

### Añadido

- Plataformas y paisaje de fondo propios, dibujados por código, en los siete temas con mapas (Bosque, Fábrica,
  Castillo, Láser, Lava, Halloween y Jefes); el tema Clásico se queda plano (fase 10, sub-fases 10a a 10g; ADR-018).
- Fuentes Anton y Barlow SemiBold incluidas en el juego, con su licencia SIL OFL 1.1 en el zip (10h).
- Logo dibujado por código en el menú y al final de la introducción, y hoja de siluetas de las 19 armas (10i).
- Iconos de Kenney Input Prompts (CC0) en la pantalla de controles (10j).
- Documento del parcial final (versión 2.0), ADR-018 a ADR-020, mediciones de rendimiento en `docs/rendimiento/` y
  reporte de las pruebas GUT en `docs/pruebas/`.

### Cambiado

- Los títulos ya no piden Impact al sistema.
- La pantalla de créditos nombra las fuentes Anton, Barlow y Open Sans y los iconos de Kenney.
- `config/version` y la versión del `.exe` pasan a 2.0.0. `Protocol.VERSION` sigue en 26: la 1.0.0 y la 2.0.0
  juegan juntas.

## [1.0.0] - 2026-10-26

### Añadido

- Las 18 acciones de los dos teclados en el Input Map (`kb1_*` y `kb2_*`), leídas por tecla física (sub-fase P3,
  ADR-012).
- Pausa en partida local y opción `Reiniciar ronda` en el menú de la partida (sub-fase P1, ADR-013).
- Botón `Creditos` y pantalla de créditos con los recursos de terceros y sus licencias; licencia de Godot en el zip
  (sub-fase P2).
- Golpes en todo el cuerpo (un `Hurtbox` por segmento) y a un rival tumbado (sub-fase P4).
- Aviso `SIN BALAS` sobre el jugador al disparar sin munición (sub-fase P5).
- Media luna del golpe y manchas de color al impactar (sub-fase P6b).
- Trampas mortales y trampas que castigan (sub-fase P7, ADR-014).
- Fases por tiempo de los guardianes del trono (40 s y 80 s), con avisos en rojo (sub-fase P8a, ADR-015).
- Un ataque nuevo por guardián desde la fase 2, mortal en la fase 3 (sub-fase P8b, ADR-016).
- Agacharse manteniendo abajo (sub-fase P9).
- Partidas encadenadas: al acabar una partida empieza la siguiente en otro nivel, sin volver a la sala, y cada
  jugador aparece cerca de donde quedó (sub-fase P10, ADR-017).
- Documentación del parcial (`docs/parcial/`), diagramas (`docs/diagramas/`) y registros de decisiones (`docs/adr/`).

### Cambiado

- La pantalla `CONTROLES` muestra las teclas que dice el Input Map.
- El cuerpo se mueve como el del juego de referencia: postura, golpe con todo el cuerpo y carrera inclinada con
  zancadas y polvo (sub-fases P6a, P6c y P6d).
- `Protocol.VERSION` 26: las builds 0.2.0 no se conectan con la 1.0.0.

## [0.2.0] - 2026-10-21

Release de GitHub `v0.2.0` (tag creado el 2026-10-23) con `super-stick-brawl-v0.2.0-win64.zip`.

### Añadido

- Introducción muda la primera vez que se abre el juego y mural de la corona en la sala local.
- Ceremonia de la corona en la pantalla de resultados.
- Final oculto tras 10 victorias de un jugador del mismo PC.
- El viaje de la corona, dibujado en el fondo de cada tema.
- Los guardianes del trono (el Portero, la Armadura Vacía, el Bufón y el Trono) y sus 4 mapas de jefes (160 a 163).

### Cambiado

- La introducción se rehízo como una pelea dirigida, con cámara, luz y sonido.
- `Protocol.VERSION` 23: un build 0.1.0 no puede unirse a una partida 0.2.0.

### Corregido

- Las teclas y los datos de prueba (K, R, F6, F7) ya no funcionan en el juego exportado.

## [0.1.0] - 2026-10-19

### Añadido

- Stickman ragdoll con músculos y equilibrio sobre Rapier 2D 0.36.0.
- Combate tipo Smash: % de daño, knockback creciente, 3 vidas, zonas de muerte, HUD y corona del ganador.
- Jab y golpe fuerte cargado, apuntados; escudo.
- Una habilidad por color: Embestida, Blink, Pisotón y Onda de choque.
- 19 armas que caen durante la partida, con un director de armas basado en Teoría de Decisiones (panel F2).
- 5 trampas, 8 mecánicas de mapa y 4 mecánicas físicas; mapas por temas.
- Sala de entrada jugable; partida local con dos teclados y mandos.
- Red local (crear, buscar y unirse por IP) y partida por internet con código de sala de Epic Online Services.
- Opciones, pantalla de controles, música y efectos de sonido generados por código.
- Publicación del build en itch.io con butler.

### Cambiado

- El juego pasa a llamarse Super Stick Brawl.

### Corregido

- La sala mostraba la IP de un adaptador virtual (WSL) en lugar de la de la red local.
- La búsqueda de partidas no encontraba al anfitrión entre cable y Wi-Fi.
- Errores en el log al cerrar el juego con la entrada a EOS a medias.

[Sin publicar]: https://github.com/KENSHIN11083012/stick-brawl/compare/v0.2.0...HEAD
[0.2.0]: https://github.com/KENSHIN11083012/stick-brawl/releases/tag/v0.2.0
[0.1.0]: https://github.com/KENSHIN11083012/stick-brawl/commits/a2f084f
