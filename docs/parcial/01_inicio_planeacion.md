# 1. Inicio y planeación

Este capítulo fija qué se construye y cómo se organiza el trabajo: acta de constitución, interesados, metodología,
EDT, estimación, cronograma, riesgos y matriz RACI. Las fechas son días calendario de 2026. El día 1 del proyecto es el
7 de octubre, fecha del primer commit (`2097a68`, "chore: initialize godot 4.7.2 project"); el día 20 es el 26 de
octubre, fecha de la versión 1.0.0 (parcial anterior), y el día 59 es el 4 de diciembre, fecha de la versión 2.0.0
(parcial final).

Este es el capítulo 1 de la versión 2.0 del documento. Parte del de la versión 1.0, que se conserva en lo que no
cambió, y añade lo ocurrido después de v1.0.0. La sección 1.9, nueva, reúne en un solo lugar los requisitos de la guía
del parcial final que el build o el proceso no cumplen tal como la guía los pide: cómo está cada uno en la versión
2.0.0, por qué no se cambió y qué se propone. Su aceptación queda a criterio del docente.

## 1.1 Acta de constitución

### 1.1.1 Proyecto y juego

- Proyecto: Super Stick Brawl, documentación de ingeniería y build del videojuego. Parcial de Diseño Multimedia y Videojuegos, Fundación de Estudios Superiores Comfanorte (FESC).
- Juego: *Super Stick Brawl*. Juego de lucha de plataformas 2D para 2 a 4 jugadores. Los luchadores son stickmen con física de ragdoll, el daño se acumula en % y gana quien conserva vidas. Caen armas durante la partida y cada color de jugador tiene una habilidad.
- Nombre técnico del repositorio: `stick-brawl`. El nombre del juego se fijó en la sub-fase 11a (`9a85923`, 2026-10-18).
- Repositorio público: [https://github.com/KENSHIN11083012/stick-brawl](https://github.com/KENSHIN11083012/stick-brawl). Release de la versión entregada: [https://github.com/KENSHIN11083012/stick-brawl/releases/tag/v2.0.0](https://github.com/KENSHIN11083012/stick-brawl/releases/tag/v2.0.0). Release del parcial anterior: [https://github.com/KENSHIN11083012/stick-brawl/releases/tag/v1.0.0](https://github.com/KENSHIN11083012/stick-brawl/releases/tag/v1.0.0). Página de descarga: [https://kenshin1108.itch.io/super-stick-brawl](https://kenshin1108.itch.io/super-stick-brawl).
- Video demo (3:19, el mismo de la versión 1.0.0): [https://drive.google.com/drive/folders/1CuGu0njepjeZ6Ck2Ate70r9dbvsa9eUs?usp=sharing](https://drive.google.com/drive/folders/1CuGu0njepjeZ6Ck2Ate70r9dbvsa9eUs?usp=sharing). La carpeta contiene además el enlace al repositorio y un documento.
- Versión que se entrega: 2.0.0 (tag `v2.0.0`), exportada para Windows x86_64. Versiones anteriores: 0.1.0 (`a2f084f`, 2026-10-19), 0.2.0 (`76e0963`, 2026-10-21) y 1.0.0 (`87a14fb`, 2026-10-26; tag `v1.0.0`, parcial anterior). No hubo versiones 1.1.0 ni 1.2.0 (1.9).

### 1.1.2 Objetivo general

Entregar la versión 2.0.0 de Super Stick Brawl, hecha en Godot 4.7.2 con GDScript, con su build de Windows, su
repositorio público, su video demo y la versión 2.0 de este documento, de modo que todo lo documentado exista en el
build y todo lo que se ve en el build esté documentado y trazado hasta una prueba con resultado, y que cada requisito
de la guía del parcial final que no se cumple quede declarado con su causa (1.9).

### 1.1.3 Objetivos específicos

Cada objetivo dice con qué se comprueba. Los objetivos 1 a 7 son los de la versión 1.0.0 y se conservan porque su
resultado sigue en el build; los objetivos 8 a 12 son los del parcial final.

1. Añadir la pausa de la partida local y la opción `Reiniciar ronda` del menú de partida (RF-06, RF-07; sub-fase P1), el botón `Creditos` con su pantalla (RF-11; sub-fase P2) y las teclas del teclado en el Input Map (RF-47; sub-fase P3). Se comprueba con los escenarios `pause_local`, `match_menu` y `credits` y con las pruebas `test_pause_clock.gd`, `test_credits_screen.gd` y `test_input_map_actions.gd`, que corren en el gate de la versión 1.0.0.
2. Dejar el mapa 160 `La puerta del castillo`, con el guardián `BossDoorkeeper`, jugable de principio a fin y con los cinco elementos de la Tabla 3 de la guía. Se comprueba con el escenario `boss` (M1 y M2), que juega con los guardianes en ese mapa, con `boss_stages` y `boss_attacks`, y con el video demo, que muestra los cinco elementos.
3. Llegar al commit del tag `v1.0.0` con el gate completo en verde: import, lint, formato, 100 % de las pruebas GUT, escenarios M1 y pares de red M2 (RNF-10). Se comprueba con la línea `Gate:` de ese commit: `import OK | lint OK | fmt OK | gut 2042/2042 | M1 290/290 | M2 177/177 (intermitentes: weapon_pickup/client_throws 5/5, mech_boxes/puncher_host 5/5)`.
4. Medir el rendimiento: el coste de la física con la carga máxima (RNF-02) con `perf4`, la carga de un nivel (RNF-03) con `levels_all` y `match_flow`, y el tiempo por frame con 4 jugadores (RNF-01) con `fx_showcase`. Se comprueba con la @tab:rendimiento.
5. Acercar la sensación de juego a la del referente, *Stick Fight: The Game* (Landfall Games, 2017), con sesiones de juego de Erick Ocampo en cada sub-fase y con una sub-fase para cada hallazgo (P4 a P10). Se comprueba con el escenario y la prueba GUT de cada sub-fase (`limb_hits`, `empty_gun`, `body_feel`, `strike_fx`, `punch_body`, `run_body`, `boss_stages`, `boss_attacks`, `crouch_body`, `chained_matches`) y, en el golpe y la carrera (P6c, P6d), con el visto bueno de Erick tras jugarlos (6.5).
6. Publicar la versión 1.0.0: tag anotado `v1.0.0`, release de GitHub con el zip de Windows y sus notas, subida a itch.io y video demo. Se comprueba con el hito H-07.
7. Trazar los RF y RNF hasta la prueba que los cubre. Se comprueba con la matriz de trazabilidad (@tab:trazabilidad) y su resumen de cobertura (@tab:cobertura).
8. Terminar el arte definitivo por código (fase 10 del plan): plataformas y fondo propios en los 7 temas con mapas, fuentes Anton y Barlow SemiBold incluidas en el juego, logo dibujado por código e iconos de teclas y mando en la pantalla de controles (RF-58 a RF-61). Se comprueba con los escenarios `woods_art`, `brand_art`, `controls_icons` y `ui_style` y con las pruebas `test_woods_art.gd`, `test_brand_art.gd`, `test_input_prompts.gd` y `test_fx_look.gd`, que corren en las pruebas GUT de la versión 2.0.0 (6.2).
9. Hacer público el repositorio, con su historial y el tag `v1.0.0` intactos (hallazgo G1-01). Se comprueba abriendo el enlace sin iniciar sesión (registro de verificación, @tab:verificacion).
10. Medir el rendimiento en dos escenarios con tres mediciones cada uno y la sincronización vertical declarada (guía, 13.4). Se comprueba con la @tab:rendimiento-2x3 y las evidencias de `docs/rendimiento/`.
11. Publicar la versión 2.0.0: tag anotado `v2.0.0` y release de GitHub con el zip de Windows y sus notas. Se comprueba con el hito H-09.
12. Responder cada hallazgo de la revisión del parcial anterior (G1-01 a G1-10) con su acción y su evidencia, o con su causa y su plan si no se resolvió. Se comprueba con el capítulo 8 (@tab:retroalimentacion).

### 1.1.4 Justificación

La guía pide un videojuego en Godot y la documentación de ingeniería que lo respalda. Super Stick Brawl cumple ese
encargo y además es el proyecto de aula de la asignatura Teoría de Decisiones de Erick Ocampo: el panel F2 y el
director de armas aplican sus métodos dentro de la partida (RF-31, RF-48).

El tipo de juego obliga a resolver los problemas que la guía evalúa. La física decide la jugabilidad: cada stickman es
un ragdoll de 11 cuerpos rígidos y 10 articulaciones (RF-26). Hay movimientos especiales con su acción del Input Map
(RF-18, RF-19, RF-22 a RF-25, RF-47). La red usa al anfitrión como autoridad (RF-44 a RF-46). Las pruebas automáticas
comprueban que una mecánica da el mismo resultado en local y en red.

Las iteraciones I1 a I3 (2026-10-07 a 2026-10-21) dejaron el juego en la versión 0.2.0. Partir de esa base permitió
dedicar la cuarta iteración (2026-10-23 a 2026-10-26) a lo que faltaba para la guía (la pausa local y el reinicio de
ronda, P1; la pantalla de créditos, P2; las teclas en el Input Map, P3), a las mejoras que salieron de las sesiones de
juego de Erick (P4 a P10), al video demo, a este documento y a la versión 1.0.0.

Después de v1.0.0 hubo dos iteraciones más. I5 (2026-10-27 a 2026-10-28) cerró la fase 10 del plan, el arte
definitivo por código, que en la versión 1.0.0 figuraba fuera de alcance. I6 (2026-12-04) produjo lo que la guía del
parcial final pide sobre un juego ya terminado: la versión 2.0 de este documento, las mediciones de rendimiento, el
reporte de pruebas y la release v2.0.0. Entre las dos no hubo commits (1.3.7).

### 1.1.5 Alcance de la versión 2.0.0

El alcance es la base de los requisitos del capítulo 3. Cada funcionalidad lleva sus RF. La versión 2.0.0 conserva
todo el alcance de la versión 1.0.0 (1.1.5.1) y le agrega el arte definitivo de la fase 10 (1.1.5.2). No agrega
mecánicas ni pantallas nuevas.

#### 1.1.5.1 Lo que se conserva de la versión 1.0.0

- Sala de entrada jugable (`ArenaLobby`) como pantalla de inicio: cada dispositivo une a su jugador y el color y el nivel se eligen golpeando cajas (RF-01, RF-03).
- Menú de la sala `LobbyMenu` (Esc o Start), que hace de menú principal, con la entrada `Creditos` y su pantalla (P2). El menú clásico `MainMenu` solo sale con `--classic-menu` (RF-02, RF-11, RF-12).
- Partida: empieza al eliminar a un amigo en la sala, cuenta atrás, menú de partida `MatchMenu` y resultados. Desde P10 las partidas se encadenan: tras los resultados empieza la siguiente en el nivel siguiente, con los mismos jugadores, y `Salir al lobby` vuelve a la sala (RF-04, RF-05, RF-08, RF-57).
- Pausa en partida local y opción `Reiniciar ronda` (RF-06, RF-07; P1).
- Opciones y pantalla de controles, con las teclas que dice el Input Map (RF-09, RF-10).
- Combate tipo Smash: % de daño y knockback, 3 vidas, KO y reaparición, victoria, derrota y empate, y HUD. Los golpes alcanzan los 11 segmentos del cuerpo y a un rival tumbado (P4) (RF-13 a RF-16, RF-51).
- Stickman ragdoll activo sobre Rapier 2D: correr, saltar, doble salto, agacharse (P9), golpe fuerte cargado, escudo y apuntado. El cuerpo, el puñetazo y la carrera se mueven como en el referente (P6a, P6c, P6d) (RF-17 a RF-21, RF-26, RF-53, RF-56).
- Una habilidad por color: `Embestida`, `Blink`, `Pisoton` y `Onda de choque` (RF-22 a RF-25).
- 19 armas que caen durante la partida, aviso `SIN BALAS` sobre el jugador (P5) y director de armas con criterios de Teoría de Decisiones (RF-27 a RF-31, RF-52).
- 60 niveles jugables (5 escenas del tema `Clasico` y 55 mapas `LevelDef`), trampas (la lava, los láseres y las paredes que aplastan matan; P7), mecánicas de mapa, niveles de prueba y cuatro guardianes del trono con fases por tiempo y un ataque nuevo mortal en la fase 3 (P8a, P8b). Nivel completo de la Tabla 3: mapa 160 `La puerta del castillo` (RF-32 a RF-36, RF-55).
- Música y 59 efectos de sonido generados por código (RF-37, RF-38).
- Narrativa muda: introducción, ceremonia de la corona, mural de la sala, fondos por tema y final oculto (RF-39 a RF-42).
- Persistencia de ajustes y progreso en `user://settings.cfg` (RF-43).
- Red local (crear, buscar y unirse por IP), internet con Epic Online Services y manejo de desconexiones (RF-44 a RF-46).
- Dos teclados y mandos por PC, con las teclas del teclado en el Input Map (`kb1_*`, `kb2_*`) (RF-47; P3).
- Panel de análisis F2, ayuda en pantalla, datos de red, respuesta visual a los golpes (media luna del golpe y manchas de color, P6b) y cámara de grupo (RF-48 a RF-50, RF-54).
- Entregables de la versión 1.0.0: build de Windows x86_64 en zip, repositorio con las pruebas y los diagramas fuente, el documento en PDF (versión 1.0) y video demo de 3:19.

#### 1.1.5.2 Lo que se agrega en la versión 2.0.0

- Plataformas y fondo propios, dibujados por código, en los 7 temas con mapas: madera y bosque (Bosque), chapa y fábrica (Fábrica), piedra y castillo (Castillo), paneles y laboratorio (Láser), basalto y volcán (Lava), cripta y cementerio (Halloween) y salón del trono (Jefes). La colisión de los mapas no cambia (RF-58; sub-fases 10a a 10g).
- Fuentes Anton (títulos, botones y HUD) y Barlow SemiBold (ayudas y notas) incluidas en el juego, con licencia SIL OFL 1.1, en lugar de pedir Impact al sistema (RF-59; sub-fase 10h).
- Logo del juego dibujado por código en el menú y al final de la introducción, y hoja de siluetas de las 19 armas (RF-60; sub-fase 10i).
- Iconos de teclas, ratón y mando (Kenney Input Prompts, CC0) en la pantalla de controles (RF-61; sub-fase 10j).
- Entregables de la versión 2.0.0: build de Windows x86_64 en zip adjunto a la release `v2.0.0`, repositorio público, este documento en PDF (versión 2.0) con su capítulo 8, mediciones de rendimiento (`docs/rendimiento/`) y reporte de las pruebas GUT (`docs/pruebas/`). El video demo es el de la versión 1.0.0.

### 1.1.6 Fuera de alcance

Lo siguiente no se construye en la versión 2.0.0 y no figura como requisito. Los requisitos nuevos de la Tabla 4 de la
guía que el build no tiene están al final de la lista, y su justificación detallada está en la sección 1.9:

- Colisión sólida entre los cuerpos de jugadores distintos: el contacto es solo por golpes.
- Bots o jugadores controlados por el juego.
- Matchmaking público, espectadores, servidor dedicado, migración del anfitrión, unión a mitad de partida y reconexión.
- Pausa en partidas en red. Solo hay pausa en partida local (RN-17).
- Anti-trampas más allá de las validaciones del anfitrión.
- Agarres e influencia direccional (DI) de Smash.
- Equipos y modo por rondas: una partida es una sola ronda (`rounds_per_match = 1` en `src/game/round_flow.gd`).
- Remapeo de controles dentro del juego. La pantalla `CONTROLES` es de solo lectura; desde P3 las teclas se cambian en Project Settings > Input Map.
- Editor de niveles.
- Exportación web o móvil. Solo hay build de Windows.
- Mapas de los temas Desierto, Invierno y Oeste. Los temas existen en el código, pero no tienen mapas y no salen en el juego.
- Más armas o más mapas (descartado por Erick el 2026-10-14).
- Mapas por tema con las piezas físicas (cajas, barriles, hielo, cadenas y plataforma colgada). Esas piezas solo están en el nivel de prueba 201 (RF-35).
- Icono dentro del `.exe` y video de introducción hecho con IA. La introducción se hizo por código. El arte definitivo, que en la versión 1.0.0 estaba en esta lista, se hizo en la versión 2.0.0 (1.1.5.2), salvo para el tema `Clasico`, que se queda plano a propósito, y los temas sin mapas.
- Comparación del reposo y del salto con el referente (descartada por Erick el 2026-10-26).
- El informe del proyecto de aula de Teoría de Decisiones, que se entrega en esa asignatura.
- Campaña de tres niveles con desbloqueo y dificultad creciente: el juego conserva su rotación de 60 niveles elegidos en la sala (1.9, D-03; ADR-019).
- Guardado del progreso de una campaña y tabla de mejores puntuaciones: el archivo `user://settings.cfg` guarda los ajustes, la introducción vista y las victorias para el final oculto, pero no hay progreso de niveles ni récords que guardar (1.9, D-05 y D-06; ADR-019).
- Botón `Continuar` en el menú principal: no hay partida en curso que continuar (1.9, D-04).
- Introducción en cada partida nueva: la introducción completa sale solo la primera vez; en las siguientes la historia se ve en el mural de la sala (1.9, D-02; ADR-020).
- Buses de audio con el nombre `Musica`: el bus de música se llama `Music` (1.9, D-07).
- Releases intermedias v1.1.0 y v1.2.0 (1.9, D-12).
- Segunda ronda de playtesting, integración continua y versión web en itch.io, ítems bonificables del grupo de 3 (1.8).

La lista de fuera de alcance del plan inicial (`docs/PLAN.md`, sección 9) está desactualizada: el escudo, el apuntado
con ratón y más de 8 armas sí se construyeron y están en el alcance (RF-20, RF-21, RF-28 a RF-30).

### 1.1.7 Supuestos

- El docente aceptó las dos desviaciones técnicas de la guía, justificadas en ADR-010 (ragdoll de cuerpos rígidos sin `CharacterBody2D`) y ADR-011 (Godot 4.7.2 en lugar de 4.5). Con esa aceptación R-01 y R-02 quedan cerrados (1.6).
- El resto de desviaciones de la sección 1.9 se presentan con su causa y su propuesta, y su aceptación queda a criterio del docente.
- La versión 2.0 se preparó en el equipo secundario (Ryzen 3 PRO 4350G con gráficos integrados): las mediciones de rendimiento de la versión 2.0.0 son de ese equipo (6.4). El gate completo con `perf4` se corre en el PC de referencia (Ryzen 7 7800X3D), como en la versión 1.0.0.
- Las credenciales de EOS (`data/eos/credentials.cfg`, fuera del repositorio) están en el PC que exporta: `export_presets.cfg` las mete en el build con `include_filter`.
- Epic Online Services e itch.io siguen disponibles sin coste durante el parcial.

### 1.1.8 Restricciones

- Motor: Godot 4.7.2-stable (`4.7.2.stable.official.ed1daf0bf`) con GDScript. La guía pide 4.5 o 4.5.x. El proyecto se empezó en 4.7.2 el 2026-10-07 (`2097a68`); la desviación queda registrada en ADR-011 y el docente la aceptó.
- Fecha: la versión 1.0.0 se entregó el 2026-10-26; la versión 2.0.0 y la versión 2.0 de este documento se entregan el 2026-12-04. Se califica el último commit anterior a la hora límite.
- Equipo: 3 integrantes.
- Recursos con licencia: el motor y las bibliotecas que van en la build tienen licencia MIT o Apache 2.0, y la fuente Open Sans, incluida en el motor, licencia SIL OFL 1.1. El EOS SDK y `xaudio2_9redist.dll` se distribuyen con la licencia del SDK de Epic (@tab:licencias). El arte, los efectos de sonido y la música los genera el juego por código, sin archivos de terceros ni IA generativa (`CREDITS.md`).
- Plataforma y reglas técnicas fijas: solo Windows x86_64 con D3D12, física a 120 ticks por segundo y una sola escena principal (`Main`) (`CLAUDE.md`).
- Repositorio en GitHub, con `project.godot` en la raíz.

### 1.1.9 Criterios de éxito

Criterios de la versión 1.0.0 (parcial anterior), con su resultado en el capítulo 7 de la versión 1.0:

- El build v1.0.0 se ejecuta fuera del editor sin errores y contiene el mapa 160 con los cinco elementos de la Tabla 3, el menú principal, la pantalla de créditos y el flujo completo de pantallas: inicio, juego, pausa, victoria o derrota y regreso al inicio.
- Se cumplen los objetivos específicos 1 a 7 con su evidencia.
- Hay al menos 8 pull requests revisados por un integrante distinto del autor y dos releases con tag anotado. No se cumplió: 14 pull requests sin revisión (hallazgos G1-03 y G1-04).

Criterios de la versión 2.0.0 (parcial final):

- El build v2.0.0 se ejecuta fuera del editor sin errores y conserva todo lo de la versión 1.0.0, con el arte de la fase 10.
- Se cumplen los objetivos específicos 8 a 12 con su evidencia.
- Cada requisito de las Tablas 3, 4 y 5 de la guía que no se cumple está declarado en la sección 1.9 con su causa, y ninguna afirmación del documento sobre el proceso queda sin evidencia (registro de verificación, @tab:verificacion).
- En la sustentación todas las filas elegidas de la matriz de trazabilidad se recorren completas.

### 1.1.10 Integrantes y patrocinador

Tabla: Integrantes y patrocinador del proyecto {#tab:d1-integrantes}

| Persona | Papel | Rol en el proyecto |
|---|---|---|
| Erick Ocampo | Integrante 1 | Líder técnico y desarrollo; usuario de GitHub `KENSHIN11083012` |
| Daniel Arteaga | Integrante 2 | Calidad y pruebas |
| Andres Rodriguez | Integrante 3 | Diseño y documentación |
| Yeison Sanabria Ascanio | Docente | Cliente y patrocinador: fija el encargo y evalúa el documento, el build y la sustentación |

## 1.2 Interesados

La @tab:d1-interesados registra a quienes afectan el proyecto o se ven afectados por él. La influencia es alta (A),
media (M) o baja (B).

Tabla: Registro de interesados {#tab:d1-interesados}

| Interesado | Rol en el proyecto | Interés o expectativa | Influencia (A/M/B) | Estrategia de gestión |
|---|---|---|---|---|
| Yeison Sanabria Ascanio, docente | Cliente y patrocinador; evalúa documento, build y sustentación | Build v2.0.0 con los elementos de las Tablas 3 y 4, documento coherente con el build y el repositorio, y respuesta a los hallazgos del parcial anterior | A | Aceptó las desviaciones de ADR-010 y ADR-011; las demás desviaciones se le presentan en la sección 1.9 con su causa y su propuesta, a su criterio; el documento traza cada requisito hasta su prueba |
| Erick Ocampo, integrante 1 | Líder técnico y desarrollo; autor del código de I1 a I4 | Un build estable y un código que pueda defender en la sustentación | A | Decide lo técnico y lo que es cuestión de gusto; construye P1 a P10 y responde por los riesgos técnicos (@tab:riesgos) |
| Daniel Arteaga, integrante 2 | Calidad y pruebas | Cada caso funcional respaldado por una prueba con resultado y los defectos registrados | M | Responde por el capítulo 6 y por el registro de defectos (@tab:raci) |
| Andres Rodriguez, integrante 3 | Diseño y documentación | Un documento completo, en APA 7, que coincida con el build | M | Responde por los capítulos de diseño, requisitos y cierre; contrasta cada capítulo con el repositorio |
| Público objetivo | Jugadores de PC con Windows que juegan de 2 a 4 en el mismo PC, en red local o por internet (`docs/ITCH.md`) | Partidas cortas entre amigos, controles claros, juego gratis | B | Representado en las sesiones de juego de Erick; la descarga está en itch.io. Edad y clasificación en el GDD (capítulo 2) |
| Asignatura Teoría de Decisiones | El juego es su proyecto de aula (panel F2, director de armas) | Que los métodos de la asignatura se vean en la partida | M | El panel F2 y el director de armas se mantienen en el alcance (RF-31, RF-48); su informe va fuera de este documento |
| Epic Games (Epic Online Services) | Servicio de las partidas por internet: login anónimo y salas con código (ADR-008; Epic Games, s. f.) | Uso conforme a sus pautas y credenciales protegidas | M | Credenciales fuera del repositorio (RNF-15); riesgo de extracción aceptado (R-11) |
| itch.io | Plataforma de descarga del build, que se sube con butler (ADR-009; itch.io, s. f.) | Builds subidas desde un commit limpio y página conforme a sus términos | B | Publicar con `tools\publish_itch.ps1` desde el PC de referencia; política de privacidad publicada y nombre comprobado antes de la página (`docs/ITCH.md`) |
| Testers informales: compañeros del salón y familia de Erick Ocampo | Jugaron partidas de a 4, en local y por internet, sin protocolo ni registro (6.5) | Partidas entretenidas y fáciles de empezar | B | Sus comentarios se tomaron de palabra; no hay hojas de sesión ni SUS, por eso no se presentan como ronda de playtesting (1.9, D-10) |
| Persona ajena al grupo que valida el manual técnico | La guía pide que siga el manual técnico y obtenga el mismo build (14.2) | — | B | No hubo: el manual técnico no se validó con una persona externa (1.9, D-11; hallazgo G1-09) |

## 1.3 Metodología, roles e iteraciones

### 1.3.1 Marco elegido: Kanban

El proyecto se gestiona con Kanban: flujo visible, límite de trabajo en curso y políticas explícitas (Kanban
University, s. f.). El trabajo fluyó como sub-fases de un solo objetivo, cada una por los mismos pasos: plan aprobado,
trabajo en una copia o en una rama, gate, integración y commit. No hubo sprints de duración fija ni eventos de
planning, review y retrospectiva con fecha, por eso no se eligió Scrum (Schwaber y Sutherland, 2020).

Las iteraciones I1 a I4 son cortes de revisión, no sprints planificados. Se sacan de los días sin commits (2026-10-09
a 2026-10-11 y 2026-10-22), de los relevos escritos (`1ae7521`, 2026-10-08; `c96d4d8`, 2026-10-14), del cambio de
objetivo del 2026-10-17, cuando el trabajo pasó del contenido a la publicación, y del inicio del parcial el 2026-10-23.
Su duración no es fija: I1 duró 2 días calendario, I2 e I3 5 días cada una e I4 4 días (2026-10-23 a 2026-10-26).

### 1.3.2 Forma real de trabajo

Erick Ocampo dirigió agentes de IA de Claude Code (Anthropic, s. f.) durante todo el proyecto. Hasta el cierre de
las sub-fases del parcial anterior (`a383a78`, 2026-10-26), los 184 commits de `main` (170 commits y 14 de merge) tienen un solo autor (`KENSHIN11083012`), y los 170 que no son de merge
declaran la coautoría de un modelo de IA: 168 de Claude Opus 5.5 y 2 de Claude Fable 5.1. Erick fijaba el objetivo de
cada sub-fase, aprobaba el plan, decidía lo que es cuestión de gusto (sensación de control, estilo, nombre) y jugaba
cada sub-fase. Los agentes escribían el código, las pruebas y la documentación técnica, y cada cambio de código entraba
en `main` con el gate completo en verde. El arte, el sonido y la música los genera el juego por código, sin IA
generativa (`CREDITS.md`).

En I4 el proyecto se organiza como grupo de 3 con los roles de la @tab:d1-roles. Cada sub-fase del parcial se hizo en
su propia rama, encadenada a la anterior, con su pull request; los 14 pull requests se integraron en `main` el
2026-10-26 (5.3.2). Este documento se redactó con agentes de IA a partir del repositorio, y sus commits lo declaran
igual que los del código.

Después de v1.0.0 la forma de trabajo no cambió. Los 16 commits de `main` posteriores al tag `v1.0.0` (del 2026-10-26
al 2026-10-28) tienen el mismo autor (`KENSHIN11083012`) y declaran la coautoría de Claude Opus 5.5. No se abrió
ningún pull request después de v1.0.0: las sub-fases 10a a 10j se hicieron en `main`, con la regla de la rama única
de `CLAUDE.md`, cada una con su gate en verde. La versión 2.0 de este documento y la release v2.0.0 se hicieron el
2026-12-04 de la misma manera. Daniel Arteaga tiene tres commits del 2026-12-04, hechos directamente en `main` y sin pull request, con mensajes que no siguen Conventional Commits: `7956742` añade una línea con «^^» al final del `README.md`, `a329887` añade la frase «Suena muy lindo todo.» y dos líneas vacías al final de `CREDITS.md`, y `de9ed92` añade dos líneas vacías a `.gitattributes`. Andres Rodriguez no tiene commits, pull requests ni revisiones
(7.4.3 y 1.9, D-13).

### 1.3.3 Tablero, límites de trabajo en curso y políticas

La @tab:d1-tablero muestra las columnas del tablero, sacadas del flujo real.

Tabla: Columnas del tablero Kanban y límites de trabajo en curso {#tab:d1-tablero}

| Columna | Qué contiene | Límite WIP | Para pasar a la siguiente |
|---|---|---|---|
| Propuesto | Plan de la sub-fase: objetivo en una frase, árbol de archivos, gate con umbrales y preguntas abiertas con su valor por defecto | Sin límite | OK de Erick (definición de listo) |
| En curso (copia o rama) | En I1 a I3, trabajo de un agente en su copia `stick-brawl-wt\<nombre>` (`git worktree add --detach`), con commits `wip`. En I4, trabajo en la rama de la sub-fase (`feat/p<n>-<tema>`), que sale de la anterior | 3 agentes a la vez | El agente da su trabajo por acabado |
| Gate en la copia | Gate completo sobre el árbol de la copia o de la rama | 1 gate o par de red a la vez en el PC (candado `_heavy.lock`) | Gate en verde |
| Integración | En I1 a I3, llevar el trabajo a `main` (`git cherry-pick -n`) y pasar el gate completo. En I4, pull request con la línea `Gate:` en su descripción | 1 (candado `_quiet.lock`: nadie lanza Godot mientras tanto) | Gate completo en verde |
| Hecho | Commit con la línea `Gate:` y `docs/STATUS.md` al día | Sin límite | Sesión de juego de Erick, si la sub-fase cambia lo que se ve o se siente |
| Validar con Erick | Sesiones de juego y juicios de gusto | Sin límite | Visto bueno de Erick, defecto anotado en `docs/PRUEBAS.md` o sub-fase nueva con su pedido |

Nota. El tablero no se llevó en una herramienta aparte: su estado está en `docs/STATUS.md`, con una sección por
sub-fase, y en I4 también en los pull requests de GitHub.

Políticas explícitas, escritas en `CLAUDE.md`:

1. Una sub-fase es 1 objetivo, como mucho 6 archivos nuevos, 1 gate y 1 commit.
2. Antes de escribir código: plan en una frase, árbol de archivos y gate con umbrales; esperar el OK.
3. Al terminar: resumen del gate, `git show --stat`, diffs y `docs/STATUS.md` actualizado.
4. Una sola rama, `main`; commits con Conventional Commits (Conventional Commits, s. f.); tag `fase-N` al cerrar cada fase.
5. Si el gate falla 3 veces seguidas, parar y preguntar. Nunca bajar un umbral sin OK.
6. Antes de cada descarga, decir nombre, origen y tamaño; anotar versión y SHA-256 en `VERSIONS.md`.
7. Ningún commit sin `tools\gate.ps1` en verde, con su línea `Gate:` en el cuerpo. Cada sub-fase añade sus escenarios al gate y nunca se quitan.
8. Las decisiones cerradas de `docs/DECISIONS.md` no se reabren sin que Erick lo pida.

El 2026-10-23 Erick cambió la política 4 para el parcial: cada sub-fase va en su rama y entra por pull request, porque
la guía los pide (`docs/STATUS.md`, sección del parcial). `CLAUDE.md` conserva el texto de la rama única (DT-18).

Cumplimiento medido en git sobre `main` (`a383a78`, 2026-10-26): los 170 commits que no son de merge siguen
Conventional Commits, 2 de ellos con el tipo `wip` (los de la rama de P3, que entraron con su merge); 139 llevan la
línea `Gate:` (no la llevan 28 commits `docs`, que no tocan código, los 2 `wip` y 1 `build`); 25 commits de I1 a I3
añaden más de 6 archivos nuevos sin contar los `.uid`, y ninguno de I4; 50 commits comparten el gate de un lote (del
2026-10-12 al 2026-10-15). Los tags `fase-5` a `fase-9` se pusieron el 2026-10-26, después de cerrar esas fases; las
fases 10 y 11 del plan siguen abiertas (5.3.4). El 2026-10-07 Erick pidió trabajar sin OK por sub-fase durante esa
sesión.

### 1.3.4 Definición de listo y de terminado

- Listo (DoR): la sub-fase tiene plan en una frase, árbol de archivos, gate con umbrales y preguntas abiertas con su valor por defecto, y Erick dio el OK. Ejemplos con fecha: plan de 11b aprobado el 2026-10-18 y plan de 11c aprobado el 2026-10-19 (`docs/STATUS.md`).
- Terminado (DoD): `tools\gate.ps1` en verde (import, lint, formato, GUT, M1 y M2) con su línea `Gate:` en el commit, el mismo resultado de la mecánica en local y en red, y `docs/STATUS.md` al día. En los hitos y en las sub-fases que cambian lo que se ve o se siente, además, la sesión de juego de Erick.
- En I4, además: rama propia de la sub-fase y pull request con su descripción (qué cambia, pruebas, gate y orden de integración).

### 1.3.5 Cadencias de revisión

- Por sub-fase: resumen del gate y actualización de `docs/STATUS.md`.
- Por hito: prueba a mano de Erick en los hitos H1 a H3 del plan.
- Relevos escritos al cambiar de sesión: 2026-10-08 (`1ae7521`) y 2026-10-14 (`c96d4d8`), en `docs/HANDOFF.md`; al cierre de I4, su sección 0 (2026-10-26).
- Pruebas a mano por tandas desde el 2026-10-15 (`docs/PRUEBAS.md`).
- En I4, sesión de juego de Erick después de cada sub-fase que cambia la sensación de juego, comparando con *Stick Fight: The Game*; sus pedidos se convierten en sub-fases nuevas (los de P6a dieron P6b a P10).
- Revisión de la matriz de riesgos al inicio y al cierre de I4 (1.6).

### 1.3.6 Roles

Kanban no impone roles fijos. El equipo reparte el trabajo como muestra la @tab:d1-roles.

Tabla: Roles del equipo {#tab:d1-roles}

| Integrante | Rol | Responsable de | Iteraciones |
|---|---|---|---|
| Erick Ocampo | Líder técnico y desarrollo | Motor, stickman y física, red, combate, armas, habilidades, niveles, jefes, audio y arte por código, persistencia, sub-fases P1 a P10, gate, build y exportación, release, video demo. Dirigió a los agentes de IA | I1 a I4 |
| Daniel Arteaga | Calidad y pruebas | Plan de pruebas, correspondencia de cada caso funcional con su prueba automática, registro de defectos, rendimiento | I4 |
| Andres Rodriguez | Diseño y documentación | GDD, requisitos, diagramas UML y C4, manuales y notas de versión | I4 |

### 1.3.7 Registro de iteraciones

La @tab:iteraciones sigue la Tabla 10 de la guía del parcial final. En I1, I2 e I3 no hubo compromiso previo de
historias: las historias de usuario y sus puntos se escribieron después (1.5), así que lo comprometido es igual a lo
terminado. Lo mismo vale para I5: la serie 10a a 10h la aprobó Erick el 2026-10-27 como una lista de sub-fases, sin
puntos, y las historias HU-61 a HU-64 y sus puntos se escribieron al redactar la versión 2.0. La guía del parcial final
pide al menos cuatro iteraciones después de v1.0.0, planeadas y estimadas antes de empezar; hubo dos, I5 e I6, sin
estimación previa (1.9, D-14).

Tabla: Registro de iteraciones {#tab:iteraciones}

| Iteración | Fechas | Objetivo | HU comprometidas (puntos) | HU terminadas (puntos) | Release o tag |
|---|---|---|---|---|---|
| I1 | 2026-10-07 a 2026-10-08 (días 1-2; 2 días) | Base jugable: entorno, stickman ragdoll, red, lobby, combate tipo Smash y habilidades (fases 0 a 4 y 7) | 24 (111) | 24 (111) | Tags `fase-0` a `fase-4`; versión 0.0.1 |
| I2 | 2026-10-12 a 2026-10-16 (días 6-10; 5 días) | Contenido: armas, mapas, trampas, mecánicas, Teoría de Decisiones, música y sonido, primera build | 14 (92) | 14 (92) | Sin tag; primera build (`4ef070d`) |
| I3 | 2026-10-17 a 2026-10-21 (días 11-15; 5 días) | Publicación y narrativa: red local, nombre, internet con EOS, itch.io, lore y jefes | 8 (53) | 8 (53) | Versiones 0.1.0 (`a2f084f`) y 0.2.0 (`76e0963`; tag `v0.2.0`, puesto el 2026-10-23) |
| I4 | 2026-10-23 a 2026-10-26 (días 17-20; 4 días) | Parcial: P1 a P10 y su integración en `main`, video demo, documento y versión 1.0.0 | 4 (14): HU-06, HU-07, HU-11, HU-46 | 14 (66): las 4 comprometidas y HU-51 a HU-60, añadidas en la iteración | Tags `fase-5` a `fase-9` y `v1.0.0` (2026-10-26) |
| I5 | 2026-10-27 a 2026-10-28 (días 21-22; 2 días) | Arte definitivo por código (fase 10): temas de los mapas, fuentes, logo e iconos de mando | 4 (26): HU-61 a HU-64, sin puntos antes de empezar | 4 (26) | Tag `fase-10` (2026-10-28, ligero); build `1.0.0+9bcca33` en itch.io. Sin release de GitHub |
| I6 | 2026-12-04 (día 59; 1 día) | Parcial final: documento versión 2.0, mediciones de rendimiento, reporte de pruebas y versión 2.0.0 | 0 (0): no hay historias de juego | 0 (0) | Tag `v2.0.0` y release de GitHub (2026-12-04) |

Nota. Los puntos son la estimación retrospectiva del equipo (1.5.1). Total del backlog: 64 HU y 348 puntos. Las
historias HU-51 a HU-60 (52 puntos) son las de las sub-fases P4 a P10: entraron en el backlog durante I4, a partir de
los pedidos de Erick tras jugar cada sub-fase, y se terminaron en la misma iteración. Las historias HU-61 a HU-64 (26
puntos) son las de la fase 10. Entre I5 e I6 (2026-10-29 a 2026-12-03, días 23 a 58) no hubo commits.

Tabla: Entregables, commits y gate de cada iteración {#tab:d1-iter-detalle}

| Iteración | Entregables principales (commits) | Commits | Gate al cierre |
|---|---|---|---|
| I1 | Fase 0 (`2097a68` … `e0d2148`); fase 1 y hito H1 (`c7e9515`, `9a0b2af`); fase 2, red ENet (`65869ef` … `89f4652`); fase 3, entrada y lobby (`5ca950d` … `a713496`); fase 4, combate (`9472dec` … `2492a21`); habilidades (`7db44a8` … `deff375`); sala jugable (`20919de`); ratón y escudo (`968cfb1`) | 55 | `deff375`: gut 1048/1048 \| M1 126/126 \| M2 61/61 |
| I2 | Música (`25d1760`); cámara lenta (`f9057a5`); trampas (`63a3a3f`, `ecb2eaf`, `9aee1c1`, `35d5c5a`, `916f900`); Teoría de Decisiones (`c1790af` … `63b1358`); armas (`b532b2b`, `4390012`, `153131a`); director de armas (`92837cc`); mecánicas y catálogo de mapas (`291d785`, `050c4b6`, `cfada0c`, `ad8379b`); sonidos propios (`6b2968b`, `0103447`, `a40be12`); primera build (`4ef070d`); mecánicas físicas (`5b69fdd`, `057ca91`, `19b0aa4`, `9e07bd7`) | 67 | `9e07bd7`: gut 1911/1911 \| M1 252/252 \| M2 172/172 |
| I3 | Red local (`c09ad33`, `4ee6ef5`); nombre (`9a85923`); EOS (`fcc4f63` … `a4be7e9`); itch.io y versión 0.1.0 (`a2f084f`); lore L1-L4 (`b9f5cc8`, `e3d1605`, `352e5cf`, `eb3d160`); jefes L5-L7 (`14cd0b8`, `4043c66`, `900bc8a`); teclas de prueba fuera del exportado (`cc0e5b3`); intro rehecha (`7000834`); versión 0.2.0 (`76e0963`) | 26 | `76e0963`: gut 1961/1961 \| M1 262/262 \| M2 176/176 |
| I4 | P3 (`0115940`, `c3b181f`); P1 (`07e82af`); P2 (`a45d4a9`); P4 (`892d3e0`); P5 (`c25eac7`); P6a (`bf2c90b`); P6b (`9aa367b`); P7 (`887e005`); P8a (`203c407`); P6c (`cbe9634`); P6d (`14c5885`); P8b (`1cfdede`); P9 (`2067f0a`); P10 (`4dc40ea`); merges de los pull requests #1 a #14 (`47f9422` … `95ce5d9`); herramientas del video demo (`740df26`, `add8273`) | 36 (22 y 14 de merge) | `a383a78`: gut 2042/2042 \| M1 290/290 \| M2 177/177. Versión 1.0.0: `import OK \| lint OK \| fmt OK \| gut 2042/2042 \| M1 290/290 \| M2 177/177 (intermitentes: weapon_pickup/client_throws 5/5, mech_boxes/puncher_host 5/5)` |

| I5 | 10a Bosque (`60707fb`); 10b Fábrica (`49a3856`); 10c Castillo (`8f101d0`); 10d Láser (`922f531`); 10e Lava (`081363f`); 10f Halloween (`df8099d`); 10g Jefes (`13618e1`); 10h fuentes (`96747fa`); 10i logo y siluetas (`d581c42`); 10j iconos de mando (`91e964a`); registros y build en itch.io (`109d8de`, `6c4d179`, `cd57887`, `9bcca33`, `a3985e3`) | 15 | `91e964a`: gut 2067/2067 \| M1 299/299 \| M2 177/177 |
| I6 | Documento versión 2.0, evidencias de rendimiento y de pruebas (commit `docs(parcial)` del 2026-12-04); versión 2.0.0 (commit `chore(release)` del 2026-12-04) | 2 | Pruebas GUT sobre el código de v2.0.0: 2067/2067 (6.2). Gate completo: ver 6.2 |

Nota. Recuento de commits de `main` por fecha de autor con `git log --date=short`; la línea de gate es la del último
commit de código de la iteración. El commit `110effb` (2026-10-26) es posterior al tag `v1.0.0` y se cuenta en I4. `42b97ad` (política de privacidad) tiene fecha de autor del 2026-10-21, pero entró en `main`
el 2026-10-26 y se cuenta en I4.

Las evidencias de los eventos de revisión son las decisiones con fecha que quedaron en el repositorio
(@tab:d1-eventos). En todas ellas el único asistente fue Erick, con los agentes de IA.

Tabla: Eventos de revisión y decisiones con fecha {#tab:d1-eventos}

| Fecha | Iteración | Evento | Asistentes | Decisión | Evidencia |
|---|---|---|---|---|---|
| 2026-10-07 | I1 | Cierre de decisiones del plan | Erick Ocampo | Combate tipo Smash sobre ragdoll, online desde la fase 2, solo Windows, 2D, una rama; el estilo del juego original de referencia manda sobre el plan | `docs/DECISIONS.md` (C1 a C6); `docs/ESTILO.md` |
| 2026-10-07 | I1 | Hito H1 | Erick Ocampo | OK para pasar a la fase 2 | `9a0b2af`; tag `fase-1` |
| 2026-10-08 | I1 | Revisión del estilo y relevo de sesión | Erick Ocampo | HUD más pequeño, escudo de 1 s y sala de entrada en lugar de menú | `docs/ESTILO.md`; `1ae7521` |
| 2026-10-14 | I2 | Relevo de sesión | Erick Ocampo | No más armas ni mapas; reintento de pares de red en el gate (ADR-007) | `c96d4d8`; `9998b97` |
| 2026-10-15 | I2 | Aprobación de la exportación | Erick Ocampo | Descargar las plantillas y crear la build | `VERSIONS.md`; `4ef070d` |
| 2026-10-18 | I3 | Plan de 11a y 11b | Erick Ocampo | Nombre Super Stick Brawl; internet con EOS en lugar de Steam (ADR-008) | `9a85923`; `fcc4f63` |
| 2026-10-19 | I3 | Cierre de 11c y plan del lore | Erick Ocampo | Juego por internet probado entre dos redes; publicar en itch.io (ADR-009); lore sin texto en siete sub-fases L1-L7 | `a4be7e9`; `a2f084f`; `docs/LORE.md` |
| 2026-10-23 | I4 | Inicio del parcial | Erick Ocampo | Godot 4.7.2 (ADR-011); ragdoll sin `CharacterBody2D` (ADR-010); narrativa muda; P1, P2 y P3 antes de la entrega; grupo de 3 con sus roles; ramas y pull requests; gate y release en el PC de referencia | `docs/STATUS.md`, sección del parcial (`621930a`) |
| 2026-10-23 | I4 | P3 en el PC de referencia | Erick Ocampo | El fallo de `perf4` era del procesador del otro PC: no se toca el umbral y el gate completo se corre en el de referencia | `c3b181f` |
| 2026-10-24 | I4 | Sesión de juego tras P6a | Erick Ocampo | Pedidos para sub-fases nuevas: media luna del golpe y manchas (P6b), trampas que castigan (P7), jefes mejorados (P8), agacharse (P9) y partidas encadenadas (P10) | `bf2c90b`; `docs/STATUS.md`, sección P6a |
| 2026-10-24 | I4 | Trampas (P7) | Erick Ocampo | Modelo mixto: lava, láser, láser de barrido y paredes que aplastan matan; pinchos, sierra y bola de pinchos castigan más (ADR-014) | `887e005`; `docs/DECISIONS.md` |
| 2026-10-25 | I4 | Sesión de juego tras P6c | Erick Ocampo | Correr era "totalmente diferente al original": sub-fase P6d | `14c5885`; `docs/STATUS.md`, sección P6d |
| 2026-10-26 | I4 | Integración y cierre | Erick Ocampo | Integrar los 14 pull requests en `main`, en orden y con merge commit; descartar la comparación del reposo y el salto; tags `fase-5` a `fase-9` | `47f9422` … `95ce5d9`; `a383a78`; `docs/HANDOFF.md`, sección 0 |
| 2026-10-26 | I4 | Video demo | Erick Ocampo | Tráiler final de 3:19, cuarta versión | `docs/STATUS.md`, sección del video demo |
| 2026-10-27 | I5 | Revisión del tema de prueba (10a) | Erick Ocampo | Aprueba el aspecto del Bosque y la serie 10b a 10h, un tema por sub-fase | `docs/STATUS.md`, cabecera y sección 10b |
| 2026-10-28 | I5 | Partición del final de la fase 10 | Erick Ocampo | 10h fuentes Anton y Barlow, 10i logo y siluetas de armas, 10j iconos de Kenney | `docs/STATUS.md`, sección 10h |
| 2026-10-28 | I5 | Cierre de la fase 10 | Erick Ocampo | Tag `fase-10`; subir la build con el arte a itch.io (`1.0.0+9bcca33`) | `91e964a`; `a3985e3`; `docs/STATUS.md`, cierre de la fase 10 |
| 2026-12-04 | I6 | Inicio del parcial final | Erick Ocampo | El docente aceptó Godot 4.7.2 y el ragdoll sin `CharacterBody2D`; el juego no se cambia (tampoco la introducción) y lo que no se cumple se declara con su causa (1.9); solo la release `v2.0.0`; medir el rendimiento sin optimizar; repositorio público | `docs/STATUS.md`, sección del parcial final; este documento |

## 1.4 Estructura de desglose del trabajo (EDT)

La EDT descompone el alcance en 10 entregables y 41 paquetes de trabajo (@fig:edt); los paquetes 1.5.7 y 1.9.5 son de la versión 2.0.0. Hay tres niveles: proyecto (1),
entregables (1.x) y paquetes (1.x.y) (Project Management Institute, 2021). El diccionario (@tab:d1-edt-diccionario)
relaciona cada paquete con su entregable, su responsable y las historias del backlog.

![Estructura de desglose del trabajo de Super Stick Brawl v2.0.0](../diagramas/edt.png){#fig:edt}

Nota. Fuente PlantUML: `docs/diagramas/edt.puml`. Las ramas 1.1 a 1.5 van a la izquierda y 1.6 a 1.10 a la derecha.

Tabla: Diccionario de la EDT {#tab:d1-edt-diccionario}

| Código | Descripción | Entregable | Responsable | HU |
|---|---|---|---|---|
| 1 | Super Stick Brawl v2.0.0 | Build de Windows, repositorio, video demo y documento | Erick Ocampo | Todas |
| 1.1 | Gestión del proyecto | Capítulo 1 y registros de proceso | Andres Rodriguez | — |
| 1.1.1 | Acta, interesados y metodología | Acta de constitución, registro de interesados, Kanban y roles | Andres Rodriguez | — |
| 1.1.2 | Iteraciones, hitos y cronograma | @tab:iteraciones, @tab:d1-hitos y @fig:gantt | Andres Rodriguez | — |
| 1.1.3 | Riesgos y RACI | @tab:riesgos, @tab:d1-mapa-calor y @tab:raci | Andres Rodriguez | — |
| 1.2 | Diseño del juego (GDD) | Capítulo 2 | Andres Rodriguez | — |
| 1.2.1 | Concepto, historia y personajes | GDD 2.1 y 2.2, fichas de personaje | Andres Rodriguez | HU-38, HU-39, HU-40, HU-41 |
| 1.2.2 | Mecánicas, reglas y movimientos especiales | GDD 2.3 y 2.4, tabla de movimientos especiales (@tab:movimientos) | Andres Rodriguez | HU-12 a HU-25 |
| 1.2.3 | Niveles y progresión | GDD 2.5, mapa del nivel 160 (@fig:mapa-nivel) | Andres Rodriguez | HU-31 a HU-35 |
| 1.2.4 | Interfaz, wireframes y flujo de pantallas | GDD 2.6, flujo de pantallas (@fig:flujo-pantallas) y wireframes | Andres Rodriguez | HU-01 a HU-11 |
| 1.2.5 | Arte, audio y licencias | GDD 2.7, tabla de licencias (@tab:licencias) | Andres Rodriguez | HU-36, HU-37, HU-11 |
| 1.3 | Núcleo jugable | Stickman, combate, reglas, habilidades y armas en el build | Erick Ocampo | — |
| 1.3.1 | Stickman ragdoll y movimiento | `src/stickman/` (RF-17, RF-18, RF-26, RF-53, RF-56); agacharse (P9); cuerpo, puñetazo y carrera como el referente (P6a, P6c, P6d) | Erick Ocampo | HU-16, HU-17, HU-25, HU-53, HU-54, HU-59 |
| 1.3.2 | Combate: %, knockback, golpes, escudo y apuntado | `src/combat/`, `AttackController`, `ShieldController`, `Hurtbox` (RF-13, RF-19 a RF-21, RF-51); golpes en todo el cuerpo (P4) | Erick Ocampo | HU-12, HU-18, HU-19, HU-20, HU-51 |
| 1.3.3 | Reglas y fases de partida | `RoundFlow`, `MatchReferee`, `MatchRules`, `MatchState` (RF-04, RF-14, RF-15) | Erick Ocampo | HU-04, HU-13, HU-14 |
| 1.3.4 | Habilidades por color | `src/abilities/` (RF-22 a RF-25) | Erick Ocampo | HU-21 a HU-24 |
| 1.3.5 | Armas y director de armas | `src/weapons/` (RF-27 a RF-31, RF-52); aviso `SIN BALAS` (P5) | Erick Ocampo | HU-26 a HU-30, HU-52 |
| 1.4 | Mundo | Niveles, trampas, mecánicas y jefes en el build | Erick Ocampo | — |
| 1.4.1 | Niveles y catálogo de mapas | `src/levels/`, `data/maps/` (RF-32, RF-03) | Erick Ocampo | HU-03, HU-31 |
| 1.4.2 | Trampas y mecánicas de mapa | `src/levels/traps/`, `src/levels/mechanics/` (RF-33 a RF-35); trampas mortales (P7) | Erick Ocampo | HU-32, HU-33, HU-34, HU-56 |
| 1.4.3 | Guardianes del trono | `MechBoss` y los 4 guardianes (RF-36, RF-55); fases por tiempo y ataque nuevo (P8a, P8b) | Erick Ocampo | HU-35, HU-57, HU-58 |
| 1.5 | Interfaz y presentación | Pantallas, HUD, audio, efectos y narrativa en el build | Erick Ocampo | — |
| 1.5.1 | Sala de entrada y menús (incluye P1, P2 y P10) | `ArenaLobby`, `LobbyMenu`, `MatchMenu`, pausa, `Reiniciar ronda`, `CreditsScreen`, partidas encadenadas (RF-01, RF-02, RF-05 a RF-07, RF-11, RF-57) | Erick Ocampo | HU-01, HU-02, HU-05, HU-06, HU-07, HU-11, HU-60 |
| 1.5.2 | HUD y resultados | `Hud`, `ResultsOverlay` (RF-08, RF-16) | Erick Ocampo | HU-08, HU-15 |
| 1.5.3 | Opciones, controles e Input Map (incluye P3) | `Options`, `ControlsScreen`, `project.godot` sección `[input]` (RF-09, RF-10, RF-47) | Erick Ocampo | HU-09, HU-10, HU-45, HU-46 |
| 1.5.4 | Efectos visuales, cámara y ayudas | `FxRig`, `HitFeel`, `CameraRig`, `GameFeel`, `DebugOverlay`, `StrikeTrail` (RF-49, RF-50, RF-54; P6b) | Erick Ocampo | HU-48, HU-49, HU-55 |
| 1.5.5 | Audio: música y efectos | `MusicPlayer`, `SfxPlayer` y sintetizadores (RF-37, RF-38) | Erick Ocampo | HU-36, HU-37 |
| 1.5.6 | Narrativa muda | `IntroOverlay`, `CrownLoop`, `CrownCeremony`, `EndingOverlay`, `ThemeStory` (RF-39 a RF-42) | Erick Ocampo | HU-38 a HU-41 |
| 1.5.7 | Arte definitivo por código (fase 10) | Pieles de plataforma y fondos por tema, fuentes, `LogoView`, `WeaponSheet`, `InputPrompts` (RF-58 a RF-61) | Erick Ocampo | HU-61 a HU-64 |
| 1.6 | Red y persistencia | Sesiones en red y archivo de ajustes en el build | Erick Ocampo | — |
| 1.6.1 | Red local e IP | `NetManager`, `EnetTransport`, `LanDiscovery`, `JoinOverlay` (RF-44, RF-46) | Erick Ocampo | HU-42, HU-44 |
| 1.6.2 | Internet con EOS | `EosService`, `EosRoom`, `EosTransport`, `CodeOverlay` (RF-45) | Erick Ocampo | HU-43 |
| 1.6.3 | Persistencia de ajustes y progreso | `Settings` y `user://settings.cfg` (RF-43) | Erick Ocampo | HU-09 |
| 1.7 | Análisis y arranque | Panel F2 (Teoría de Decisiones) y arranque por argumentos | Erick Ocampo | — |
| 1.7.1 | Panel F2 y `DecisionTracker` | `src/decision/`, `AnalysisPanel` (RF-48) | Erick Ocampo | HU-47 |
| 1.7.2 | Arranque por argumentos | `CmdArgs`, `Main.start_from_args` (RF-12) | Erick Ocampo | HU-50 |
| 1.8 | Calidad y pruebas | Capítulo 6 y evidencias | Daniel Arteaga | — |
| 1.8.1 | Pruebas unitarias GUT | `tests/unit/` (152 archivos, 2042 pruebas), PU-01 a PU-108, reporte JUnit | Erick Ocampo | Todas |
| 1.8.2 | Escenarios M1/M2 y gate | `src/debug/scenarios/`, `tools/gate.ps1` (290 corridas M1 y 177 pares M2) | Erick Ocampo | Todas |
| 1.8.3 | Casos funcionales en el build | CP-01 a CP-69, cada uno respaldado por su prueba automática del gate de v1.0.0 | Daniel Arteaga | Todas |
| 1.8.4 | Rendimiento | `perf4`, `levels_all` y `match_flow` en el gate y medida de `fx_showcase` (RNF-01 a RNF-03) | Daniel Arteaga; gate con `perf4`: Erick Ocampo | — |
| 1.8.5 | Playtesting y defectos | Sesiones de juego de Erick por sub-fase (PT-01 a PT-09) y registro de defectos DF | Erick Ocampo (sesiones); Daniel Arteaga (defectos) | — |
| 1.9 | Despliegue y cierre | Capítulo 7, build y release | Andres Rodriguez | — |
| 1.9.1 | Exportación y prueba de humo | `tools/export.ps1`, `tools/smoke_build.ps1`, zip con la carpeta `licenses` | Erick Ocampo | — |
| 1.9.2 | Release y publicación | Tag `v1.0.0`, release de GitHub, itch.io (`tools/publish_itch.ps1`) y video demo | Erick Ocampo | — |
| 1.9.3 | Manuales y notas de versión | Manual de usuario, manual técnico, `CHANGELOG.md`, `README.md` | Andres Rodriguez | — |
| 1.9.4 | Retrospectiva y sustentación | Lecciones aprendidas, métricas y preparación de la sustentación | Los tres; coordina Erick Ocampo | — |
| 1.9.5 | Respuesta a la retroalimentación | Capítulo 8: respuesta a G1-01 a G1-10 y registro de verificación de afirmaciones | Erick Ocampo | — |
| 1.10 | Documentación técnica | Capítulos 3 a 5 | Andres Rodriguez | — |
| 1.10.1 | Requisitos y backlog | RF, RNF, RN, HU y CU | Andres Rodriguez | Todas |
| 1.10.2 | Análisis y diseño | C4, patrones, UML, escenas, señales, Input Map, capas, datos y ADR | Andres Rodriguez; ADR: Erick Ocampo | — |
| 1.10.3 | Construcción | Estándar de codificación, carpetas, control de versiones, configuración y deuda técnica | Erick Ocampo | — |

Nota. Responsable es quien hace el paquete (R en la @tab:raci). Los paquetes de construcción del juego (1.3 a 1.7,
1.8.1 y 1.8.2) se hicieron en I1 a I3 y se ampliaron en I4 con las sub-fases P1 a P10; los paquetes de documentación,
pruebas en el build y despliegue son trabajo de I4.

## 1.5 Estimación y cronograma

### 1.5.1 Escala y técnica de estimación

Las historias de usuario se estiman en puntos de historia (Cohn, 2004) con la serie de Fibonacci 1, 2, 3, 5, 8 y 13,
según su complejidad relativa. La estimación es retrospectiva y se declara así: el repositorio no tenía historias ni
puntos, y las historias se escribieron después a partir de los commits que terminaron cada funcionalidad. Cada
historia se puntuó comparándola con las historias de referencia de la @tab:d1-escala (Cohn, 2005). HU-06, HU-07, HU-11
y HU-46, de I4, se estimaron el 2026-10-23, antes de construirse; HU-51 a HU-60 se añadieron durante I4, una por cada
pedido de Erick que dio una sub-fase.

Tabla: Escala de puntos e historias de referencia {#tab:d1-escala}

| Puntos | HU con ese valor | Historia de referencia |
|---|---|---|
| 1 | 0 | — |
| 2 | 5 | HU-17, doble salto |
| 3 | 17 | HU-02, menú de la sala |
| 5 | 21 | HU-16, correr, saltar y bajar de plataformas |
| 8 | 13 | HU-12, % de daño y knockback |
| 13 | 4 | HU-25, ragdoll activo |
| Total | 60 | 322 puntos |

### 1.5.2 Velocidad

Velocidad observada (estimación retrospectiva): I1 terminó 111 puntos en 2 días, I2 92 puntos en 5 días, I3 53 puntos
en 5 días, I4 66 puntos en 4 días e I5 26 puntos en 2 días. La media de I1 a I5 es de 69,6 puntos por iteración, o
19,3 puntos por día calendario con commits (348 puntos en 18 días). I6 no terminó historias: su trabajo es de
documentación y release, y se sigue con los paquetes 1.9 y 1.10 de la EDT.

Las historias HU-61 a HU-64 se puntuaron con la misma escala al redactar la versión 2.0: HU-61 (arte de 7 temas) 13,
HU-62 (fuentes) 3, HU-63 (logo y siluetas) 5 y HU-64 (iconos de mando) 5. No se reestimó ninguna historia anterior.

En I4 se comprometieron 14 puntos (HU-06, HU-07, HU-11 y HU-46) y se terminaron 66: los otros 52 son las historias
HU-51 a HU-60, que se añadieron en la iteración. El video demo, el documento y la versión 1.0.0 no son historias del
backlog: se siguen con los paquetes 1.8 a 1.10 de la EDT. La velocidad por
iteración y el burndown están en el capítulo 7 (@tab:velocidad, @fig:burndown).

### 1.5.3 Cronograma

La @fig:gantt muestra cada iteración con sus sub-fases y sus hitos. Las columnas grises son días sin commits; la
franja gris más ancha (2026-10-29 a 2026-12-03) es el tiempo entre I5 e I6, sin commits.

![Cronograma real por iteración e hitos](../diagramas/gantt.png){#fig:gantt}

Nota. Fuente PlantUML: `docs/diagramas/gantt.puml`. Fechas de autor de los commits (`git log`).

### 1.5.4 Hitos

El plan del proyecto no fijaba fechas de calendario, solo el orden de las fases. Por eso la fecha prevista de H-01 a
H-04 es el fin de una fase, sin día (@tab:d1-hitos).

Tabla: Hitos del proyecto {#tab:d1-hitos}

| ID | Hito | Fecha prevista | Fecha real | Criterio de cumplimiento (evidencia) |
|---|---|---|---|---|
| H-01 | Stickman controlable (H1 del plan) | Fin de la fase 1 (el plan no fija día) | 2026-10-07 (día 1) | Erick dio el OK para pasar a la fase 2 (`docs/STATUS.md`); commit `9a0b2af`; tag `fase-1` |
| H-02 | Combate tipo Smash local y en red (fin de la fase 4) | Fin de la fase 4 (el plan no fija día) | 2026-10-08 (día 2) | `2492a21` (zonas de muerte, vidas, HUD y corona); tag `fase-4`. Las 10 partidas 1v1 del hito H3 del plan no tienen registro |
| H-03 | Primera build de Windows exportada y probada a mano en dos PCs | Fase 11 (el plan no fija día) | 2026-10-15 (día 9) | `4ef070d` ("EXPORT OK … SMOKE OK"); primera prueba a mano en dos PCs (`docs/PRUEBAS.md`) |
| H-04 | Juego por internet (EOS) verificado entre dos redes | Sub-fase 11c (el plan no fija día) | 2026-10-19 (día 13) | `a4be7e9`, cierre de 11c tras la prueba de Erick entre dos PCs en redes distintas (`docs/STATUS.md`) |
| H-05 | Versión 0.2.0 con lore y jefes | Sin fecha prevista (no estaba en el plan) | 2026-10-21 (día 15) | `76e0963`; gate gut 1961/1961 \| M1 262/262 \| M2 176/176 |
| H-06 | P1, P2 y P3 terminadas con gate verde | Inicio de I4 | 2026-10-24 (día 18) | P3 `0115940` y `c3b181f` (2026-10-23, gate en el PC de referencia), P1 `07e82af` y P2 `a45d4a9` (2026-10-24), cada uno con su gate en verde |
| H-07 | Entrega v1.0.0: sub-fases integradas, tag, release con el zip y documento | Cierre de I4 | 2026-10-26 (día 20) | Pull requests #1 a #14 integrados en `main` el 2026-10-26; tag `v1.0.0` y release de GitHub; página de itch.io; video demo |
| H-08 | Fase 10 cerrada: arte definitivo por código | Cierre de I5 (sin fecha fija) | 2026-10-28 (día 22) | `91e964a` con gate `gut 2067/2067 \| M1 299/299 \| M2 177/177`; tag `fase-10`; build `1.0.0+9bcca33` en itch.io |
| H-09 | Entrega v2.0.0: documento 2.0, tag y release con el zip | Fecha de entrega del parcial final | 2026-12-04 (día 59) | Tag `v2.0.0` y release de GitHub con el zip; `docs/ParcialFinal_Grupo1_SuperStickBrawl.pdf` |

Nota. La guía del parcial final pide al menos cinco hitos con fecha prevista y real. H-01 a H-07 son los de la
versión 1.0.0; H-08 y H-09 son los del parcial final.

## 1.6 Matriz de riesgos

La @tab:riesgos sigue la Tabla 12 de la guía del parcial final. Hay 18 riesgos técnicos, de equipo, de alcance y de
calendario: R-01 a R-15 vienen de la versión 1.0 y R-16 a R-18 son del parcial final. La probabilidad (P) y el impacto
(I) de R-01 a R-15 son estimaciones del equipo al inicio de I4 (2026-10-23), y los de R-16 a R-18, al inicio de I6
(2026-12-04), en una escala de 1 (muy bajo) a 5 (muy alto); la exposición es P × I. La columna Estado es la del
cierre de I6 (2026-12-04). Los riesgos con exposición de 12 o más necesitan un plan de mitigación activo: R-01, R-02,
R-04, R-05, R-06, R-07, R-08, R-10, R-16, R-17 y R-18.

Tabla: Matriz de riesgos {#tab:riesgos}

| ID | Riesgo (causa y efecto) | P | I | P × I | Respuesta y mitigación | Disparador | Responsable | Estado |
|---|---|---|---|---|---|---|---|---|
| R-01 | El proyecto usa Godot 4.7.2 y la guía pide 4.5 o 4.5.x → la evaluación puede no aceptar el build | 3 | 5 | 15 | ADR-011 justifica la desviación: Rapier 2D 0.36.0 exige Godot 4.7 | Resultado de la evaluación | Erick Ocampo | Cerrado: el docente aceptó Godot 4.7.2 para el parcial final |
| R-02 | No hay `CharacterBody2D` con `move_and_slide()`, que la Tabla 3 pide para la física → el elemento Física puede darse por faltante y el build calificarse con 0,0 | 3 | 5 | 15 | ADR-010 con sus evidencias (`RigidBody2D`, `PinJoint2D`, `Area2D`, PU-42, CP-28) | Resultado de la evaluación | Erick Ocampo | Cerrado: el docente aceptó el ragdoll sin `CharacterBody2D` para el parcial final |
| R-03 | P1 (pausa y `Reiniciar ronda`) y P2 (`Créditos`) no llegan a v1.0.0 → faltan elementos de la Tabla 3 y del flujo de pantallas | 2 | 5 | 10 | Hacerlos los primeros en I4, con sus pruebas (`pause_local`, `credits`) | P1 o P2 fuera de `main` en la víspera de la entrega | Erick Ocampo | Cerrado: con gate verde el 2026-10-24 e integrados el 2026-10-26 (#2, #3) |
| R-04 | Un solo autor en git (148 de 148 commits al inicio de I4), una sola rama y ningún pull request → no se cumplen los 8 pull requests revisados ni el registro de commits por integrante (guía, 12.3 y 14.4) | 5 | 4 | 20 | Ramas encadenadas con un pull request por sub-fase desde el 2026-10-23 | Ya ocurre | Erick Ocampo | Materializado: 14 pull requests sin revisión antes de v1.0.0 y ninguno después; un solo autor en git hasta v2.0.0 (7.4.3; hallazgos G1-03 y G1-04) |
| R-05 | Pares de red M2 intermitentes por los tiempos de las pruebas → gates que caen y se repiten (DF-26) | 4 | 3 | 12 | ADR-007 (cada par fallido se repite 5 veces, tope de 2 intermitentes); esperar condiciones observables y variantes `_late` | Más de 2 intermitentes en un gate | Erick Ocampo | Materializado (2026-10-14 a 2026-10-26), mitigado |
| R-06 | `perf4` mide con reloj de pared y falla con la máquina cargada o lenta → falsos rojos que bloquean commits (DF-27, DT-03) | 4 | 3 | 12 | Gate con la máquina en silencio (`_quiet.lock`); gate completo en el PC de referencia (Ryzen 7 7800X3D), donde `perf4` da 0,83 ms | Gate rojo en `perf4` | Erick Ocampo | Materializado el 2026-10-23 (1,745 y 1,756 ms por tick en el Ryzen 3 PRO 4350G), mitigado |
| R-07 | Documentos del repositorio desactualizados frente al build ("56 mapas", `Protocol.VERSION` 7, `docs/PLAN.md` sección 9, `docs/LORE.md`) → incoherencia entre documento y build y entrega inválida (guía, sección 16) | 4 | 5 | 20 | Registro único de identificadores con la fuente de cada dato; revisión cruzada de los capítulos contra el código (DT-18) | Un dato del documento sin fuente o distinto del código | Andres Rodriguez | Mitigado en el documento; los registros del repositorio siguen desactualizados (DT-18) |
| R-08 | Sin playtesting con testers externos → sin evidencia de RNF-04 ni hallazgos de jugadores ajenos al equipo | 3 | 4 | 12 | Sesiones de juego de Erick en cada sub-fase, comparando con *Stick Fight: The Game*; cada hallazgo da una sub-fase (6.5) | Fecha de entrega cerca sin sesiones con testers | Daniel Arteaga | Materializado otra vez en el parcial final: hubo partidas informales en el salón y en familia, sin protocolo, SUS ni registro (6.5; G1-05) |
| R-09 | El exportado difiere del proyecto: zip sin `D3D12Core.dll`, `src/debug` dentro del `.pck`, `.exe` sin icono (DT-04 a DT-06) → no arranca o se ve distinto en otro PC | 2 | 4 | 8 | `tools\smoke_build.ps1` en el PC que exporta; la prueba del build descargado de itch.io en otro PC queda para la fase 11 del plan (7.5.5) | Fallo al arrancar el zip en otro PC | Erick Ocampo | Abierto |
| R-10 | No hay tags `v0.x.0` ni `v1.0.0` ni release con el build → no se cumple la guía (12.3) | 3 | 4 | 12 | Tags anotados y release de GitHub con el zip y sus notas (H-07) | Entrega sin tag | Erick Ocampo | Cerrado: `v0.2.0` (2026-10-23) y `v1.0.0` (2026-10-26) |
| R-11 | Credenciales de cliente de EOS extraíbles del `.pck` y entorno Live sin sandbox de desarrollo (DT-07) → uso indebido de la organización de Epic | 2 | 3 | 6 | Aceptado en ADR-008; Erick descartó el sandbox de desarrollo aparte el 2026-10-21 (`docs/ITCH.md`) | Uso anómalo en el portal de Epic | Erick Ocampo | Abierto, aceptado |
| R-12 | Más de 3 agentes de IA a la vez agotan la cuota y un cambio de sesión pierde el contexto → trabajo cortado | 3 | 3 | 9 | Máximo 3 agentes a la vez; relevos escritos en `docs/HANDOFF.md` (`1ae7521`, `c96d4d8` y sección 0 del 2026-10-26) | Sesión cortada | Erick Ocampo | Materializado (2026-10-08, 2026-10-14), mitigado |
| R-13 | Mandos reales casi sin probar (solo el desvío del mando de Erick) → controles de mando que fallan en la sustentación | 3 | 3 | 9 | `PadCalibration`; los escenarios `pad_drift` y `ui_cycle` cubren el mando simulado | Un mando que no responde | Daniel Arteaga | Abierto |
| R-14 | Nombres de armas tomados del juego original y marcas sin revisar → reclamación de un titular de marca | 2 | 3 | 6 | Nombre del juego comprobado en la WIPO Global Brand Database el 2026-10-21, sin marcas coincidentes (`docs/ITCH.md`); los nombres de las armas siguen sin revisar | Aviso o reclamación de un titular | Andres Rodriguez | Abierto |
| R-15 | Defectos abiertos de `docs/PRUEBAS.md` (escopeta, granada, espada en el aire) → comportamiento erróneo visible en la sustentación | 3 | 2 | 6 | Declararlos en las limitaciones conocidas de la versión (7.3) | Defecto visto en una prueba en el build | Daniel Arteaga | Abierto: DF-02, DF-03 y DF-04 siguen en v1.0.0 |
| R-16 | Los requisitos nuevos de la Tabla 4 de la guía piden una campaña de tres niveles con progresión, guardado del progreso y tabla de puntuaciones, que el diseño del juego (lucha entre 2 y 4 jugadores con niveles al azar) no tiene → el criterio B1 y los de documentación pueden bajar | 4 | 4 | 16 | Declarar cada requisito con su causa y su propuesta en la sección 1.9 y en ADR-019, sin documentar nada que el build no tenga; aceptación a criterio del docente | Revisión del docente | Erick Ocampo | Abierto, aceptado por el equipo |
| R-17 | Dos de los tres integrantes no tienen commits, pull requests ni revisiones después de v1.0.0 → por la sección 17.6 de la guía, su componente de build y sustentación puede ser 0,0 | 5 | 5 | 25 | Declararlo en la tabla de contribuciones (7.4.3) y en la sección 1.9 (D-13) | Revisión del docente | Erick Ocampo | Materializado en parte: Daniel Arteaga hizo tres commits el 2026-12-04 (`7956742`, `a329887`, `de9ed92`), sin pull request ni revisiones; Andres Rodriguez sigue sin actividad |
| R-18 | El repositorio era privado y la revisión del parcial anterior no lo pudo abrir → entrega no calificable (G1-01) | 5 | 5 | 25 | Hacerlo público antes de la entrega y comprobar los enlaces sin sesión | Enlace que pide iniciar sesión | Erick Ocampo | Cerrado: el repositorio es público (comprobado con la API de GitHub el 2026-12-04) |

Nota. Responsable según los roles de la @tab:d1-roles.

La @tab:d1-mapa-calor sitúa cada riesgo según su probabilidad y su impacto al inicio de I4 (R-01 a R-15) o de I6 (R-16 a R-18). Colores: verde, exposición
de 1 a 4; amarillo, de 5 a 9; naranja, de 10 a 14; rojo, de 15 a 25. Cada celda muestra su exposición y los riesgos
que caen en ella.

Tabla: Mapa de calor de probabilidad frente a impacto {#tab:d1-mapa-calor}

| Probabilidad / Impacto | 1 (muy bajo) | 2 (bajo) | 3 (medio) | 4 (alto) | 5 (muy alto) |
|---|---|---|---|---|---|
| 5 (muy alta) | {bg:FFEB9C} 5 | {bg:FCC08A} 10 | {bg:FF9999} 15 | {bg:FF9999} 20<br>**R-04** | {bg:FF9999} 25<br>**R-17, R-18** |
| 4 (alta) | {bg:C6EFCE} 4 | {bg:FFEB9C} 8 | {bg:FCC08A} 12<br>**R-05, R-06** | {bg:FF9999} 16<br>**R-16** | {bg:FF9999} 20<br>**R-07** |
| 3 (media) | {bg:C6EFCE} 3 | {bg:FFEB9C} 6<br>**R-15** | {bg:FFEB9C} 9<br>**R-12, R-13** | {bg:FCC08A} 12<br>**R-08, R-10** | {bg:FF9999} 15<br>**R-01, R-02** |
| 2 (baja) | {bg:C6EFCE} 2 | {bg:C6EFCE} 4 | {bg:FFEB9C} 6<br>**R-11, R-14** | {bg:FFEB9C} 8<br>**R-09** | {bg:FCC08A} 10<br>**R-03** |
| 1 (muy baja) | {bg:C6EFCE} 1 | {bg:C6EFCE} 2 | {bg:C6EFCE} 3 | {bg:C6EFCE} 4 | {bg:FFEB9C} 5 |

Nota. Siete riesgos en rojo (R-01, R-02, R-04, R-07, R-16, R-17, R-18), cinco en naranja (R-03, R-05, R-06, R-08,
R-10) y seis en amarillo (R-09, R-11 a R-15). Ninguno en verde. Al cierre de I4, R-03 y R-10 estaban cerrados; al
cierre de I6 también lo están R-01, R-02 (aceptados por el docente) y R-18 (repositorio público).

En I1 a I3 la referencia fue la tabla de riesgos del plan (`docs/PLAN.md`, sección 8), sin calificación P × I. La
@tab:d1-seguimiento-riesgos resume lo que se materializó en cada iteración y cómo se respondió.

Tabla: Seguimiento de riesgos por iteración {#tab:d1-seguimiento-riesgos}

| Iteración | Riesgo materializado (fecha) | Respuesta | Estado |
|---|---|---|---|
| I1 | Ragdoll inestable con Godot Physics: articulaciones separadas de 13 a 39 px a 2600 px/s, con un límite de 6 (2026-10-07) | Cambio a Rapier 2D 0.36.0 (ADR-002, `4b064fa`) | Cerrado |
| I1 | ENet descartaba snapshots con sus ajustes por defecto (2026-10-07) | Tres ajustes fijos de ENet (ADR-005) | Cerrado |
| I1 | ENet tardaba de 5,4 a 5,9 s en detectar una caída (2026-10-07) | `SilenceWatch` da por caído a un PC tras 4 s sin datos (ADR-006) | Cerrado |
| I1 | Mando real con desvío en reposo: el jugador se movía solo (2026-10-08) | Calibración del reposo con `PadCalibration` (`0537b38`) | Cerrado; R-13 sigue abierto para otros mandos |
| I1 | Pérdida de contexto al cambiar de sesión y mudanza de PC (2026-10-08) (R-12) | Relevo `1ae7521`, commits `wip` con etiqueta y repositorio en GitHub | Mitigado |
| I2 | Cuota de los agentes agotada con más de 3 a la vez (registrado el 2026-10-14) (R-12) | Límite de 3 agentes a la vez; relevo `c96d4d8` | Mitigado |
| I2 e I3 | Pares de red M2 intermitentes (2026-10-14 a 2026-10-19) (R-05) | ADR-007 y 11 intermitentes corregidos esperando condiciones observables | Mitigado; deuda abierta (DF-26) |
| I2 | Build sin probar por falta de plantillas de exportación (2026-10-12 a 2026-10-15) | Descarga aprobada; `export.ps1` y `smoke_build.ps1` en verde (`4ef070d`) | Cerrado; DT-05 y DT-06 siguen abiertos (R-09) |
| I3 | Teclas de prueba activas en el juego exportado (2026-10-20) | Solo funcionan en builds de depuración (`cc0e5b3`) | Cerrado |
| I4 | `perf4` en rojo en el PC de la documentación (2026-10-23) (R-06) | Gate completo en el PC de referencia, donde pasa con 0,83 ms (`c3b181f`) | Mitigado |
| I4 | Un solo autor y ningún pull request (R-04) | Ramas encadenadas y 14 pull requests, integrados sin revisión registrada (`docs/HANDOFF.md`, sección 0) | Mitigado en parte |
| I4 | Sin testers externos (R-08) | Sesiones de juego de Erick por sub-fase; sus hallazgos dieron P6b a P10 | Aceptado |
| I4 | Par de red `boss_attacks/lethal_client` intermitente, 1 de cada 5 corridas (2026-10-26) (R-05) | El paso C acaba a la misma hora de la ronda en los dos procesos (`4dc40ea`); pasó 6 de 6 | Cerrado |
| I5 | Gate de la 10a rojo tres veces en M2 por carga del PC (`guns2/lag_late`), también sobre `main` sin la 10a (2026-10-27) (R-05) | Cerrar los programas de fondo antes del gate; pasó al cuarto intento (`60707fb`) | Mitigado |
| I5 | Un solo autor y ningún pull request en la fase 10 (R-04, R-17) | Ninguna: las sub-fases se hicieron en `main` con la regla de la rama única | Materializado |
| I6 | `perf4` vuelve a fallar en el equipo secundario: 1,86, 1,72 y 1,83 ms por tick (2026-12-04) (R-06) | Se reporta tal cual en 6.4; el umbral no se toca | Materializado, aceptado |
| I6 | Requisitos de la Tabla 4 no construidos (R-16) | Sección 1.9 y ADR-019 | Aceptado por el equipo; a criterio del docente |
| I6 | Repositorio privado (R-18) | Erick lo hizo público | Cerrado |

## 1.7 Matriz RACI

La @tab:raci asigna cada actividad o entregable: R realiza, A rinde cuentas, C es consultado e I es informado (Project
Management Institute, 2021). A/R indica que la misma persona rinde cuentas y realiza. Cada fila tiene exactamente una A y
al menos una R.

Tabla: Matriz RACI {#tab:raci}

| Actividad o entregable | Erick Ocampo | Daniel Arteaga | Andres Rodriguez | Docente |
|---|---|---|---|---|
| Capítulo 1. Inicio y planeación | A | C | R | C |
| Capítulo 2. Diseño del juego (GDD) | C | I | A/R | I |
| Capítulo 3. Requisitos | C | C | A/R | I |
| Capítulo 4. Análisis y diseño (C4, UML, escenas, señales, Input Map, capas, datos) | C | I | A/R | I |
| Registros de decisiones de arquitectura (ADR) | A/R | I | C | C |
| Capítulo 5. Construcción | A/R | I | C | I |
| Capítulo 6. Calidad y pruebas | C | A/R | C | I |
| Capítulo 7. Despliegue y cierre | C | C | A/R | I |
| Capítulo 8. Respuesta a la retroalimentación y registro de verificación | A/R | C | C | I |
| Referencias, anexos y formato APA | I | C | A/R | I |
| Jugador: stickman, movimiento, combate, habilidades y armas | A/R | C | I | I |
| Enemigos: guardianes del trono | A/R | C | I | I |
| Niveles: catálogo, trampas, mecánicas y nivel 160 | A/R | C | C | I |
| Interfaz: sala, menús, HUD, opciones y controles | A/R | C | C | I |
| Sub-fases del parcial P1 a P10 | A/R | C | C | I |
| Audio: música y efectos de sonido | A/R | C | I | I |
| Narrativa muda y efectos visuales | A/R | I | C | I |
| Arte definitivo por código (fase 10): temas, fuentes, logo e iconos | A/R | I | C | I |
| Persistencia de ajustes y progreso | A/R | C | I | I |
| Red: red local, IP e internet con EOS | A/R | C | I | I |
| Panel F2 y director de armas | A/R | I | I | I |
| Pruebas unitarias GUT y gate (M1, M2) | A/R | C | I | I |
| Plan de pruebas y casos funcionales | C | A/R | I | I |
| Rendimiento (`perf4`, `levels_all`, `match_flow` y `fx_showcase`) | R | A/R | I | I |
| Sesiones de juego (playtesting) | A/R | C | I | I |
| Registro de defectos | C | A/R | I | I |
| Ramas, pull requests e integración en `main` | A/R | I | I | I |
| Exportación y prueba de humo | A/R | C | I | I |
| Releases v1.0.0 y v2.0.0, tags y publicación en itch.io | A/R | C | C | I |
| Repositorio público y verificación de enlaces sin sesión | A/R | C | C | I |
| Video demo | A/R | I | C | I |
| Manuales y notas de versión | C | C | A/R | I |
| Sustentación | A/R | R | R | C |

Nota. En la sustentación cada integrante responde por su parte. El docente es consultado en los ADR de las
desviaciones de la guía (ADR-010, ADR-011) y al fijar la sustentación.

## 1.8 Ítems bonificables del grupo de 3

En el parcial final los cuatro ítems que el parcial anterior dejaba opcionales para el grupo de 3 (C4 de nivel 3, ADR,
informe de rendimiento y métricas de velocidad y burndown) pasan a ser obligatorios, y el documento los entrega en
4.1, 4.6, 6.4 y 7.4. La guía deja tres ítems bonificables para el grupo de 3 (sección 19.3, Tabla 43). El grupo no
entrega ninguno:

Tabla: Ítems bonificables del grupo de 3 y su estado {#tab:d1-bonificables}

| Ítem opcional | Condición de la guía | Estado en la versión 2.0.0 |
|---|---|---|
| Segunda ronda de playtesting | Cinco testers externos sobre el build con las correcciones de la primera ronda, con protocolo y SUS | No se entrega: no hubo una primera ronda formal (6.5; 1.9, D-10) |
| Integración continua con pruebas | Flujo de GitHub Actions que ejecuta las pruebas GUT en cada pull request | No se entrega: no hay `.github/workflows/`. Las pruebas corren en local con `tools\gate.ps1` y `tools\run_tests.ps1` (6.2) |
| Build web publicado en itch.io | Versión web exportada desde v2.0.0 y jugable en un navegador | No se entrega: el juego necesita la biblioteca nativa de Rapier 2D y D3D12, y solo hay build de Windows (1.1.6). La página de itch.io ofrece la descarga para Windows |

## 1.9 Desviaciones respecto de la guía del parcial final

Esta sección reúne los requisitos de la guía del parcial final que la versión 2.0.0 no cumple tal como la guía los
pide. Para cada uno dice cómo está en el build o en el repositorio, por qué no se cambió y qué se propone. La regla que
se sigue es la de la sección 5 de la guía: lo que el documento afirma existe en el build y en el repositorio, y lo que
no existe no se documenta como si existiera, sino que se declara como vacío.

El juego no se modificó para el parcial final. La versión 2.0.0 es el juego de la versión 1.0.0 con el arte
definitivo de la fase 10. Super Stick Brawl es un juego de lucha para 2 a 4 jugadores en el mismo PC o en red, en el
que cada partida es una ronda corta en un nivel elegido en la sala. Varios requisitos nuevos de la Tabla 4 de la guía
(campaña de tres niveles con desbloqueo, botón `Continuar`, progreso guardado y tabla de puntuaciones) suponen un
juego de un jugador que avanza por niveles. Añadirlos obligaba a construir un modo de juego distinto del que el
proyecto diseñó, probó y entregó en la versión 1.0.0, con su propia red, sus pruebas y su documentación, y el equipo
prefirió entregar el juego que tiene, documentado y probado, a un modo nuevo hecho con prisa y sin probar (ADR-019).

D-01 ya está aceptada por el docente. **La aceptación de las demás (D-02 a D-16) queda a criterio del docente.** La
columna «Efecto según la guía» dice qué prevé la guía para cada caso, para que la decisión se tome con esa
información.

Tabla: Desviaciones respecto de la guía del parcial final {#tab:desviaciones}

| ID | Requisito de la guía (sección) | Cómo está en la versión 2.0.0 | Por qué no se cambia | Propuesta y evidencia | Efecto según la guía |
|---|---|---|---|---|---|
| D-01 | Godot 4.5 o 4.5.x (2.1) y cuerpos `CharacterBody2D` con `move_and_slide()` (Tabla 3, Física) | Godot 4.7.2 con Rapier 2D 0.36.0; cada stickman es un ragdoll de 11 `RigidBody2D` y 10 `PinJoint2D`, con `Area2D` en las trampas y en las mecánicas de mapa | Rapier 0.36.0 exige Godot 4.7 (`compatibility_minimum = 4.7`) y el ragdoll activo es la mecánica central del juego (ADR-010, ADR-011) | **Aceptada por el docente** para el parcial final | Ninguno: aceptada |
| D-02 | La historia se ve cada vez que se inicia una partida nueva, no solo la primera vez que se abre el juego (Tabla 3, Historia implementada) | La introducción muda completa (16 s de escena) sale solo la primera vez que se abre el juego en un PC (`intro_seen` en `user://settings.cfg`). En las siguientes la historia está en el mural de la corona, que repite la misma historia en pequeño en la sala local, en la ceremonia de la corona de cada pantalla de resultados, en el viaje de la corona dibujado en el fondo de cada tema y en el final oculto (2.2) | La sala es la pantalla de inicio y el paso obligado antes de cada partida, así que el mural se ve cada vez que se empieza a jugar. Repetir la introducción completa antes de cada partida retrasaría partidas que duran pocos minutos y se encadenan (RF-57). El equipo decidió no cambiar el juego para el parcial final (ADR-020) | Se mantiene como está. Evidencia: `IntroOverlay`, `CrownLoop`, `CrownCeremony`, `ThemeStory`, `EndingOverlay`; escenarios del lore en el gate (6.2) | Si se considera que falta el elemento Historia, la guía prevé 0,0 en build y sustentación (17.4). Hallazgo G1-02 |
| D-03 | Tres niveles completos con progresión (desbloqueo, selección o continuación), dificultad creciente, un elemento nuevo por nivel y pantalla final que cierra la historia (Tabla 4, Juego completo) | 60 niveles jugables en 8 temas; el anfitrión elige en la sala un nivel fijo, un tema, el orden por número o el azar (2.5). Cada tema introduce sus trampas y mecánicas, y los 4 mapas de Jefes añaden un guardián con fases. El final oculto cierra la historia tras 10 victorias de un jugador del mismo PC | El juego es de lucha entre jugadores: cada partida es una ronda en un nivel y no hay progreso de un jugador que desbloquear. La selección de nivel existe (caja `NIVEL`), pero no hay desbloqueo ni curva de dificultad fija, porque por defecto el nivel sale al azar (ADR-019) | Se presentan los 60 niveles como el contenido del juego. Para la sustentación, el recorrido sugerido es el de los mapas de Jefes en orden (160 → 161 → 162 → 163), que sí suben de dificultad, y el final oculto con `--scenario=trailer_ending` | La guía exige tres niveles completos: el build tiene más, pero sin progresión por desbloqueo. Puede bajar el criterio B1 |
| D-04 | Menú principal con jugar, continuar o seleccionar nivel, opciones, créditos y salir (Tabla 4, Menús) | La sala jugable `ArenaLobby` es la pantalla de inicio, y su menú `LobbyMenu` (Esc o Start) tiene `Seguir`, `Opciones`, `Creditos` y `Salir del juego`; los menús se dibujan en la capa `UI` (`CanvasLayer`) de `Main`. La selección de nivel está en la caja `NIVEL` de la sala. No hay `Continuar` | No hay partida en curso que continuar: cada partida es una ronda independiente (D-03) | Se cumple con «seleccionar nivel» (la guía dice «continuar o seleccionar nivel»). Evidencia: RF-02, RF-03, RF-11; CU de la sala | Ninguno si se acepta la selección de nivel como alternativa |
| D-05 | Persistencia en `user://` del progreso, los ajustes de audio y la tabla de mejores puntuaciones; el juego inicia sin errores si el archivo no existe o está dañado (Tabla 4, Guardado) | `Settings` guarda en `user://settings.cfg` (`ConfigFile`, con versión de formato) los volúmenes de los tres buses, la pantalla, la sacudida, el brillo, el nombre del jugador, la introducción vista y las victorias para el final oculto. Si el archivo falta o está dañado, el juego arranca con los valores por defecto (RNF de fiabilidad, 3.3) | No hay progreso de niveles que guardar (D-03) ni tabla de puntuaciones (D-06). El archivo se llama `settings.cfg` y no `partida.cfg` porque guarda ajustes | Se cumple en lo que el juego tiene: ajustes de audio, progreso narrativo (introducción vista y victorias) y arranque sin archivo o con archivo dañado (PU de `Settings`) | Cumplimiento parcial: falta la tabla de puntuaciones |
| D-06 | Tabla local de mejores puntuaciones (Tabla 4, Menús y Guardado) | No hay tabla de puntuaciones. El resultado de cada partida (ganador, vidas y % de cada jugador) se ve en la pantalla de resultados y no se guarda, salvo el contador de victorias del final oculto | En un juego de lucha entre amigos no hay un puntaje individual que ordenar: se gana o se pierde la ronda. Un récord local mezclaría jugadores distintos del mismo PC (ADR-019) | Se propone como trabajo futuro (7.5) | Falta un ítem de la Tabla 4: puede bajar B1 |
| D-07 | Buses `Master`, `Musica` y `SFX` (Tabla 4, Audio por buses; 11.5.1) | Buses `Master`, `SFX` y `Music` (`default_bus_layout.tres`), los dos últimos enviados a `Master`; deslizadores de volumen en `OPCIONES` que actúan sobre los buses con `AudioServer.set_bus_volume_db()` y `linear_to_db()` (`Settings.apply_audio`, `Settings.volume_to_db`); música distinta en la sala (`LOBBY`) y en la partida (`PLAY`) | Todo el código del proyecto está en inglés (5.1) y el bus se llama `Music` desde que se añadió la música (I2). El nombre no cambia lo que hace | Se mantiene `Music`. La @tab:d3-buses lo documenta con el nombre real | Ninguno en el comportamiento; diferencia de nombre |
| D-08 | Optimización integrada por un pull request de tipo `perf` y tres mediciones después (13.4) | Dos escenarios con tres mediciones cada uno, en el equipo secundario y con la sincronización vertical declarada (6.4). No hubo optimización | Erick decidió medir sin optimizar. En el PC de referencia todos los umbrales se cumplen con margen; en el equipo secundario el coste está en el dibujo con gráficos integrados, no en el código del juego (6.4) | Medición «antes» completa y análisis del cuello de botella; no hay «después» | Falta la parte de optimización: puede bajar D6 |
| D-09 | Estructura mínima del repositorio con `scenes/`, `scripts/` y `test/`, y GUT 9.5.0 (3.1, 13.2) | El código está en `src/` por sistemas (escena y script juntos), las pruebas en `tests/unit/` y GUT es la 9.7.1, la serie para Godot 4.7 | La estructura se fijó al empezar el proyecto (`docs/PLAN.md`) y la siguen todas las herramientas (`tools\*.ps1`) y las pruebas; GUT 9.5.0 es la versión para Godot 4.5 | Se mantiene; la estructura real está en 5.2 | Ninguno en el funcionamiento |
| D-10 | Cinco testers externos por ronda, con protocolo, SUS, hallazgos y cambios enlazados a pull requests (Tabla 4, Playtesting; 13.5) | Hubo partidas informales: en el salón de clase y en familia, de a 4 jugadores, en local y en línea. No se registraron protocolo, hojas de sesión, tareas, tiempos ni SUS | Las sesiones se hicieron como partidas entre conocidos, no como pruebas planificadas, y no se guardó evidencia | Se declaran como sesiones informales sin evidencia y no se presentan como una ronda de playtesting (6.5). No se inventan testers ni puntajes | Falta un ítem obligatorio de D6. Hallazgo G1-05 |
| D-11 | Manual técnico seguido por una persona ajena al grupo (14.2) | El manual técnico existe (7.2), pero nadie ajeno al grupo lo siguió | No se hizo antes de la entrega | Se declara sin validar (7.2) | Falta un ítem de D8. Hallazgo G1-09 |
| D-12 | Releases intermedias v1.1.0 y v1.2.0, cada una con su build (Tabla 4, Build y release; 12.3) | Solo `v1.0.0` y `v2.0.0`. El arte de la fase 10 se publicó en itch.io como `1.0.0+9bcca33` (2026-10-28), sin tag ni release de GitHub | Entre v1.0.0 y v2.0.0 solo hubo una iteración con cambios en el juego (I5). Crear ahora tags v1.1.0 y v1.2.0 con fecha de hoy sobre commits viejos daría una historia que no ocurrió | Se declara. `fase-10` (tag ligero) marca el cierre de I5 | Faltan dos tags y dos releases: puede bajar D5 |
| D-13 | Cada integrante con commits, al menos tres pull requests propios y tres revisiones a otros; al menos 9 pull requests revisados en el grupo de 3, todos posteriores a v1.0.0 (5, 12.3, 14.4) | Erick Ocampo (`KENSHIN11083012`) es autor de todos los commits salvo tres de Daniel Arteaga (`7956742`, `a329887` y `de9ed92`, 2026-12-04), directamente en `main`, que añaden una línea con «^^» al `README.md`, una frase y líneas vacías a `CREDITS.md` y líneas vacías a `.gitattributes`. Ningún pull request después de v1.0.0 y ninguna revisión. Andres Rodriguez no tiene actividad en el repositorio | El desarrollo y la documentación los hizo Erick Ocampo con agentes de IA (1.3.2), y los otros dos integrantes no trabajaron en el repositorio | Se declara con los números reales en la @tab:contribuciones. No se crean pull requests ni revisiones a posteriori | La guía prevé 0,0 en build y sustentación para el integrante sin actividad (17.6) y baja D5. Hallazgos G1-03 y G1-04 |
| D-14 | Al menos cuatro iteraciones con fecha después de v1.0.0, cada una planeada y estimada antes de empezar, con actas en `docs/planeacion/` (2.3, 8.3, 8.5) | Dos iteraciones (I5 e I6), sin estimación previa ni actas; los puntos de HU-61 a HU-64 son retrospectivos | El trabajo de la fase 10 se aprobó como lista de sub-fases y se hizo en dos días; no se llevó un tablero ni actas | Se declara con los datos reales (1.3.7, 1.5.2) | Básico en D1. Hallazgo G1-07 |
| D-15 | `main` protegida con al menos una aprobación obligatoria, con captura de la regla (12.3) | `main` no tiene regla de protección (API de GitHub, 2026-12-04: «Branch not protected») | No se configuró. Con un solo integrante activo en el repositorio, una aprobación obligatoria de otro integrante habría bloqueado cada cambio | Se declara (5.3) | Baja D5 |
| D-16 | Tablero de tareas público y enlazado (2.3) | No hay tablero en una herramienta pública. El estado del flujo Kanban está en `docs/STATUS.md`, una sección por sub-fase | El flujo se llevó siempre en el repositorio (1.3.3) | Se enlaza `docs/STATUS.md` como registro del flujo | Puede bajar D1 |

Nota. Los requisitos de las Tablas 3 y 4 que sí se cumplen (música en la sala y en la partida, efectos por acción,
física con efecto en el juego, movimientos especiales, dinámica de juego completa, menú de pausa local con continuar,
reiniciar y volver a la sala, pantallas de victoria y derrota, menús sobre el nivel en capas `CanvasLayer`, cambio de
nivel con un gestor documentado, `LevelLoader`, y técnicas de game feel) están en sus capítulos y en la matriz de
trazabilidad.
