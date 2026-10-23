# Registro único de identificadores (`_ids.md`)

Registro de todos los ID del documento del parcial de Super Stick Brawl. No va en el PDF (`docs/parcial/LEEME.md`).
Los capítulos se escriben a partir de este archivo: un ID que no esté aquí no se usa, y un ID de aquí significa lo
mismo en todos los capítulos.

- Base: commit `76e0963` (2026-10-21, `chore(release): version 0.2.0`) más los cambios sin commit de la sub-fase P3
  (`project.godot` sección `[input]`, `src/input/keyboard_input_provider.gd`, `src/ui/controls_screen.gd`,
  `tests/unit/test_input_map_actions.gd`). Registro hecho el 2026-10-23 leyendo el código, git (solo lectura) y los
  inventarios `docs/parcial/_hechos/01_juego.md` … `05_proceso.md` (abreviados `01`…`05`, con su sección `§`).
- Cada dato lleva su fuente (`ruta:línea`, commit o inventario). `[DESCONOCIDO: …]` = no se puede saber del repo.
  `[PENDIENTE: …]` = depende de personas o de trabajo sin hacer (P1, P2, v1.0.0).
- Los nombres de nodos, escenas, scripts, funciones, señales, acciones y propiedades se copian tal cual del código. Los
  textos que ve el jugador van sin tilde, como en el código (`Pisoton`, `El salon del trono`).
- Las cifras estimadas (puntos de historia, MoSCoW, probabilidad e impacto de riesgos, severidad de defectos) son
  propuestas de este registro y se marcan como tales: [PENDIENTE: el equipo las confirma].

## 0. Convenciones y decisiones de coherencia

### 0.1 Tipos de ID

| Prefijo | Qué identifica | Rango en este registro | Capítulo donde se define |
|---|---|---|---|
| I | Iteración | I1-I4 | 1.3 |
| H | Hito | H-01-H-08 | 1.5 |
| 1.x.y | Paquete de la EDT | 1 a 1.10.3 | 1.4 |
| R | Riesgo | R-01-R-15 | 1.6 |
| RF | Requisito funcional | RF-01-RF-50 | 3.2 |
| RNF | Requisito no funcional (ISO/IEC 25010:2023) | RNF-01-RNF-16 | 3.3 |
| RN | Regla de negocio | RN-01-RN-20 | 3.4 |
| HU | Historia de usuario | HU-01-HU-50 | 3.5 |
| CU | Caso de uso | CU-01-CU-11 | 3.6 |
| ADR | Registro de decisión de arquitectura | ADR-001-ADR-013 | 4.6 |
| DIAG | Diagrama | DIAG-01-DIAG-33 | 4 y anexos |
| DT | Deuda técnica | DT-01-DT-20 | 5.5 |
| PU | Prueba unitaria automatizada (GUT) | PU-01-PU-92 | 6.2 |
| CP | Caso de prueba funcional | CP-01-CP-62 | 6.3 |
| DF | Defecto | DF-01-DF-29 | 6.6 |
| LA | Lección aprendida | LA-01-LA-12 | 7.5 |
| PT | Hallazgo de playtesting | [PENDIENTE: se asigna tras las sesiones con testers] | 6.5 |
| E | Evidencia (captura o video de un CP) | [PENDIENTE: se asigna al ejecutar cada CP en v1.0.0] | 6.3 |

Números de dos dígitos (RF-01) salvo ADR (tres, como en `docs/DECISIONS.md`). Capítulos del documento = secciones
de la guía: cap. 1 = guía 8, cap. 2 (GDD) = guía 9 (2.1 Concepto, 2.2 Historia y personajes, 2.3 Mecánicas, core loop y
reglas, 2.4 Movimientos especiales, 2.5 Niveles y progresión, 2.6 Interfaz y experiencia de usuario, 2.7 Arte, audio y
licencias), cap. 3 = guía 10, cap. 4 = guía 11, cap. 5 = guía 12, cap. 6 = guía 13, cap. 7 = guía 14
(`.out/agent/guia_parcial.txt:368-1078`; `docs/parcial/LEEME.md`).

Estados válidos: RF `Implementado` / `Pendiente P1` / `Pendiente P2`; DF `abierto`, `en progreso`, `resuelto`,
`verificado`, `cerrado` (guía 13.6, `guia_parcial.txt:996-997`); riesgos `abierto`, `materializado`, `mitigado`,
`cerrado`.

### 0.2 Decisiones de redacción que valen para todos los capítulos

| # | Decisión | Fuente |
|---|---|---|
| 1 | Motor: Godot 4.7.2-stable (`4.7.2.stable.official.ed1daf0bf`), no 4.5. Lo acepta el usuario (2026-10-23) y se registra en ADR-011 | `VERSIONS.md:7-8`; `project.godot:19`; encargo del 2026-10-23 |
| 2 | Física: los stickmen son ragdoll (`Segment extends RigidBody2D` + `PinJoint2D`); no hay ni habrá `CharacterBody2D`. ADR-010 | `src/stickman/segment.gd:2`; `03` §2.5 |
| 3 | El "menú principal" del build es la sala de entrada (`ArenaLobby`) con su menú `LobbyMenu` (Esc o Start). `MainMenu` solo sale con `--classic-menu` | `src/game/main.gd:47-52`, `:70-72`; `01` §1.2 |
| 4 | Niveles jugables: 60 = 5 escenas del tema `Clasico` + 55 mapas `LevelDef`. "56 mapas" (`docs/HANDOFF.md:68`, `docs/ITCH.md:42`) está desactualizado | `02` §1.2 |
| 5 | Nivel completo de la Tabla 3: mapa 160 `La puerta del castillo` (guardián `boss_doorkeeper`) [PENDIENTE: confirmar el equipo; alternativa 163 `El salon del trono`] | `02` §1.7 |
| 6 | Ronda = partida: `rounds_per_match = 1` | `src/game/round_flow.gd:18`, `:52` |
| 7 | La corona la lleva el ganador de la partida anterior, no el líder de la partida en curso | `src/autoload/match_state.gd:24-26`; `src/fx/crown.gd:2-5` |
| 8 | `Protocol.VERSION = 23` (manda el código; `docs/PROTOCOL.md` dice 7 y 20) | `src/net/protocol.gd:10`; `03` §13 |
| 9 | Pruebas: GUT 9.7.1 en `tests/unit/` (no `test/`), 140 archivos, 1968 funciones `test_`; reporte en `.out/gut.xml` | `04` §0, §1.1 |
| 10 | Último gate completo en verde: `Gate: import OK \| lint OK \| fmt OK \| gut 1961/1961 \| M1 262/262 \| M2 176/176` (commits `7000834` y `76e0963`, 2026-10-21). El gate del árbol con P3 (2026-10-23 13:16) falló en `perf4` | `04` §3.3 |
| 11 | Pausa: hoy no existe (`MatchMenu`: "La partida sigue: aqui no hay pausa"). P1 la añade solo en partida local, con `Reiniciar ronda`; en red no hay pausa | `src/ui/match_menu.gd:36`; `docs/PLAN.md:329` |
| 12 | Créditos: no hay pantalla hoy (P2). [PENDIENTE: decidir si el botón va en `LobbyMenu` o en `MainMenu`] | `01` §1.2, §10.1 |
| 13 | Narrativa muda (intro, mural, ceremonia, final oculto, fondos por tema): válida para el usuario; referente *Untitled Goose Game* | `docs/LORE.md:3-5`; encargo del 2026-10-23 |
| 14 | Tiempo: 1 tick = 1/120 s (`physics_ticks_per_second=120`) | `project.godot:157` |
| 15 | Teclado tras P3: acciones `kb1_*` y `kb2_*` del Input Map leídas por tecla física; el mando no tiene acciones en el Input Map (constantes de `GamepadInputProvider`) | `project.godot:45-138`; `src/input/gamepad_input_provider.gd:15-22` |

## 1. Iteraciones

Metodología: **Kanban**. El trabajo fluyó como sub-fases de un solo objetivo, con límite de trabajo en curso de 3
agentes, políticas explícitas (gate en verde y línea `Gate:` en cada commit, como mucho 6 archivos nuevos por sub-fase)
y sin sprints de duración fija (`CLAUDE.md:14-18`, `:31-32`; `docs/HANDOFF.md:19-21`). Las iteraciones I1-I4 son
cortes de revisión sacados de los días sin commits (2026-10-09 a 11 y 2026-10-22) y de los relevos escritos (`1ae7521`,
`c96d4d8`), no sprints planificados (`05` §3).

Columnas del tablero, sacadas del flujo real (`05` §7.4): Propuesto → En curso (copia) → Gate en la copia → Integración
→ Hecho → Validar con Erick. Herramienta de tablero y canal de comunicación: [PENDIENTE: no hay tablero en el repo].

| ID | Fechas reales (días calendario) | Objetivo | Entregables principales (commits) | HU terminadas (puntos, estimación retrospectiva) | Commits | Gate al cierre | Tag / versión |
|---|---|---|---|---|---|---|---|
| I1 | 2026-10-07 a 2026-10-08 (2 días) | Base jugable: entorno, stickman ragdoll, red, lobby, combate tipo Smash y habilidades (Fases 0-4 y 7) | Fase 0 (`2097a68` … `e0d2148`); Fase 1 y hito H1 (`c7e9515`, `9a0b2af`); Fase 2, red ENet (`65869ef` … `89f4652`); Fase 3, entrada y lobby (`5ca950d` … `a713496`); Fase 4, combate (`9472dec` … `2492a21`); habilidades (`7db44a8` … `deff375`); sala jugable (`20919de`); ratón y escudo (`968cfb1`) | 24 HU, 111 puntos | 55 | `deff375`: gut 1048/1048 \| M1 126/126 \| M2 61/61 | tags `fase-0` … `fase-4`; `config/version` 0.0.1 |
| I2 | 2026-10-12 a 2026-10-16 (5 días) | Contenido: armas, mapas, trampas, mecánicas, Teoría de Decisiones, música y sonido, primera build | Música `25d1760`; cámara lenta `f9057a5`; trampas (`63a3a3f`, `ecb2eaf`, `9aee1c1`, `35d5c5a`, `916f900`); Teoría de Decisiones (`c1790af` … `63b1358`); armas (`b532b2b`, `4390012`, `153131a`); director (`92837cc`); mecánicas y catálogo (`291d785`, `050c4b6`, `cfada0c`, `ad8379b`); sonidos propios (`6b2968b`, `0103447`, `a40be12`); primera build (`4ef070d`); mecánicas físicas (`5b69fdd`, `057ca91`, `19b0aa4`, `9e07bd7`) | 14 HU, 92 puntos | 67 | `9e07bd7`: gut 1911/1911 \| M1 252/252 \| M2 172/172 | sin tag; build `4ef070d` |
| I3 | 2026-10-17 a 2026-10-21 (5 días) | Publicación y narrativa: red local, nombre, internet con EOS, itch.io, lore y jefes | Red local (`c09ad33`, `4ee6ef5`); nombre (`9a85923`); EOS (`fcc4f63` … `a4be7e9`); itch.io y 0.1.0 (`a2f084f`); lore L1-L4 (`b9f5cc8`, `e3d1605`, `352e5cf`, `eb3d160`); jefes L5-L7 (`14cd0b8`, `4043c66`, `900bc8a`); teclas de prueba fuera del exportado (`cc0e5b3`); intro rehecha (`7000834`); 0.2.0 (`76e0963`) | 8 HU, 53 puntos | 26 | `76e0963`: gut 1961/1961 \| M1 262/262 \| M2 176/176 | `config/version` 0.1.0 (`a2f084f`) y 0.2.0 (`76e0963`); sin tag git |
| I4 | 2026-10-23 a [PENDIENTE: fecha de entrega] | Parcial: P1 pausa local y `Reiniciar ronda`, P2 `Créditos`, P3 Input Map, documentación, v1.0.0, playtesting | P3 en el árbol sin commit; [PENDIENTE: P1, P2, documento, tag `v1.0.0` y release] | Comprometidas 4 HU, 14 puntos (HU-06, HU-07, HU-11, HU-46); terminadas 0 | 0 | [PENDIENTE: gate verde; el del 2026-10-23 13:16 falló en `perf4`] | [PENDIENTE: `v1.0.0`] |

Fuentes: `05` §1.2, §2, §3, §3.1; fechas y commits de `git log`. Total: 50 HU, 270 puntos (§7). En I1-I3 no hubo
compromiso previo de historias: comprometidas = terminadas (estimación retrospectiva).

## 2. Hitos

El plan no fija fechas de calendario (`05` §2.1): la fecha prevista de H-01 a H-05 es el fin de fase del plan, sin día.

| ID | Hito | Fecha prevista | Fecha real | Criterio de cumplimiento (evidencia) |
|---|---|---|---|---|
| H-01 | Stickman controlable (H1 del plan) | Fin de la Fase 1 [DESCONOCIDO: el plan no fija día] | 2026-10-07 | Erick dio el OK para pasar a la Fase 2 (`docs/STATUS.md:12`); commit `9a0b2af` 15:32; tag `fase-1` |
| H-02 | Combate tipo Smash local y en red (fin de la Fase 4) | Fin de la Fase 4 [DESCONOCIDO] | 2026-10-08 | `2492a21` (zonas de muerte, vidas, HUD, corona); tag `fase-4`. H3 del plan (10 partidas 1v1) sin registro formal (`05` §2.11) |
| H-03 | Primera build de Windows exportada y probada a mano en dos PCs | Fase 11 [DESCONOCIDO] | 2026-10-15 | `4ef070d` ("EXPORT OK … SMOKE OK"); `docs/PRUEBAS.md:13` |
| H-04 | Juego por internet (EOS) verificado entre dos redes | Sub-fase 11c [DESCONOCIDO] | 2026-10-19 | `a4be7e9` (cierre de 11c tras la prueba de Erick); `docs/STATUS.md:4421-4424` |
| H-05 | Versión 0.2.0 con lore y jefes | — | 2026-10-21 | `76e0963`; gate gut 1961/1961 \| M1 262/262 \| M2 176/176 |
| H-06 | P1, P2 y P3 terminadas con gate verde | [PENDIENTE: fecha] | [PENDIENTE] | Commits de P1, P2 y P3 con línea `Gate:` |
| H-07 | Entrega v1.0.0: tag anotado, release con el zip y documento | [PENDIENTE: fecha de entrega del docente] | [PENDIENTE] | Tag `v1.0.0`, release de GitHub, PDF del documento |
| H-08 | Sustentación | [PENDIENTE: fecha que fije el docente] | [PENDIENTE] | Acta del docente con el commit y el tag evaluados |

## 3. EDT (estructura de desglose del trabajo)

Tres niveles: 1 = proyecto, 1.x = entregable, 1.x.y = paquete de trabajo. Responsables: [PENDIENTE: integrante] en
todos los paquetes (ver §15). La columna HU relaciona cada paquete con el backlog (§7).

| Código | Paquete | Entregable que produce | Responsable | HU |
|---|---|---|---|---|
| 1 | Super Stick Brawl v1.0.0 | Build de Windows, repositorio y documento | [PENDIENTE: integrante] | Todas |
| 1.1 | Gestión del proyecto | Capítulo 1 y registros de proceso | [PENDIENTE: integrante] | — |
| 1.1.1 | Acta, interesados y metodología | Acta de constitución, registro de interesados, Kanban y roles | [PENDIENTE: integrante] | — |
| 1.1.2 | Iteraciones, hitos y cronograma | Tablas de §1 y §2, Gantt (DIAG-22) | [PENDIENTE: integrante] | — |
| 1.1.3 | Riesgos y RACI | Matriz de riesgos (§11), mapa de calor (DIAG-32), RACI | [PENDIENTE: integrante] | — |
| 1.2 | Diseño del juego (GDD) | Capítulo 2 | [PENDIENTE: integrante] | — |
| 1.2.1 | Concepto, historia y personajes | GDD 2.1-2.2, fichas de personaje | [PENDIENTE: integrante] | HU-38, HU-39, HU-40, HU-41 |
| 1.2.2 | Mecánicas, reglas y movimientos especiales | GDD 2.3-2.4, Tabla 12 | [PENDIENTE: integrante] | HU-12 a HU-25 |
| 1.2.3 | Niveles y progresión | GDD 2.5, mapa del nivel 160 (DIAG-24) | [PENDIENTE: integrante] | HU-31 a HU-35 |
| 1.2.4 | Interfaz, wireframes y flujo de pantallas | GDD 2.6, DIAG-17 y DIAG-25 a DIAG-31 | [PENDIENTE: integrante] | HU-01 a HU-11 |
| 1.2.5 | Arte, audio y licencias | GDD 2.7, Tabla 13 | [PENDIENTE: integrante] | HU-36, HU-37, HU-11 |
| 1.3 | Núcleo jugable | Stickman, combate, reglas, habilidades y armas en el build | [PENDIENTE: integrante] | — |
| 1.3.1 | Stickman ragdoll y movimiento | `src/stickman/` (RF-17, RF-18, RF-26) | [PENDIENTE: integrante] | HU-16, HU-17, HU-25 |
| 1.3.2 | Combate: %, knockback, golpes, escudo y apuntado | `src/combat/`, `AttackController`, `ShieldController` (RF-13, RF-19 a RF-21) | [PENDIENTE: integrante] | HU-12, HU-18, HU-19, HU-20 |
| 1.3.3 | Reglas y fases de partida | `RoundFlow`, `MatchReferee`, `MatchRules`, `MatchState` (RF-04, RF-14, RF-15) | [PENDIENTE: integrante] | HU-04, HU-13, HU-14 |
| 1.3.4 | Habilidades por color | `src/abilities/` (RF-22 a RF-25) | [PENDIENTE: integrante] | HU-21 a HU-24 |
| 1.3.5 | Armas y director de armas | `src/weapons/` (RF-27 a RF-31) | [PENDIENTE: integrante] | HU-26 a HU-30 |
| 1.4 | Mundo | Niveles, trampas, mecánicas y jefes en el build | [PENDIENTE: integrante] | — |
| 1.4.1 | Niveles y catálogo de mapas | `src/levels/`, `data/maps/` (RF-32, RF-03) | [PENDIENTE: integrante] | HU-03, HU-31 |
| 1.4.2 | Trampas y mecánicas de mapa | `src/levels/traps/`, `src/levels/mechanics/` (RF-33 a RF-35) | [PENDIENTE: integrante] | HU-32, HU-33, HU-34 |
| 1.4.3 | Guardianes del trono | `MechBoss` y los 4 guardianes (RF-36) | [PENDIENTE: integrante] | HU-35 |
| 1.5 | Interfaz y presentación | Pantallas, HUD, audio, efectos y narrativa en el build | [PENDIENTE: integrante] | — |
| 1.5.1 | Sala de entrada y menús (incluye P1 y P2) | `ArenaLobby`, `LobbyMenu`, `MatchMenu`, pausa, `Reiniciar ronda`, `Créditos` (RF-01, RF-02, RF-05 a RF-07, RF-11) | [PENDIENTE: integrante] | HU-01, HU-02, HU-05, HU-06, HU-07, HU-11 |
| 1.5.2 | HUD y resultados | `Hud`, `ResultsOverlay` (RF-08, RF-16) | [PENDIENTE: integrante] | HU-08, HU-15 |
| 1.5.3 | Opciones, controles e Input Map (incluye P3) | `Options`, `ControlsScreen`, `project.godot` `[input]` (RF-09, RF-10, RF-47) | [PENDIENTE: integrante] | HU-09, HU-10, HU-45, HU-46 |
| 1.5.4 | Efectos visuales, cámara y ayudas | `FxRig`, `HitFeel`, `CameraRig`, `GameFeel`, `DebugOverlay` (RF-49, RF-50) | [PENDIENTE: integrante] | HU-48, HU-49 |
| 1.5.5 | Audio: música y efectos | `MusicPlayer`, `SfxPlayer` y sintetizadores (RF-37, RF-38) | [PENDIENTE: integrante] | HU-36, HU-37 |
| 1.5.6 | Narrativa muda | `IntroOverlay`, `CrownLoop`, `CrownCeremony`, `EndingOverlay`, `ThemeStory` (RF-39 a RF-42) | [PENDIENTE: integrante] | HU-38 a HU-41 |
| 1.6 | Red y persistencia | Sesiones en red y archivo de ajustes en el build | [PENDIENTE: integrante] | — |
| 1.6.1 | Red local e IP | `NetManager`, `EnetTransport`, `LanDiscovery`, `JoinOverlay` (RF-44, RF-46) | [PENDIENTE: integrante] | HU-42, HU-44 |
| 1.6.2 | Internet con EOS | `EosService`, `EosRoom`, `EosTransport`, `CodeOverlay` (RF-45) | [PENDIENTE: integrante] | HU-43 |
| 1.6.3 | Persistencia de ajustes y progreso | `Settings` y `user://settings.cfg` (RF-43) | [PENDIENTE: integrante] | HU-09 |
| 1.7 | Análisis y arranque | Panel F2 (Teoría de Decisiones) y arranque por argumentos | [PENDIENTE: integrante] | — |
| 1.7.1 | Panel F2 y `DecisionTracker` | `src/decision/`, `AnalysisPanel` (RF-48) | [PENDIENTE: integrante] | HU-47 |
| 1.7.2 | Arranque por argumentos | `CmdArgs`, `Main.start_from_args` (RF-12) | [PENDIENTE: integrante] | HU-50 |
| 1.8 | Calidad y pruebas | Capítulo 6 y evidencias | [PENDIENTE: integrante] | — |
| 1.8.1 | Pruebas unitarias GUT | `tests/unit/`, PU-01 a PU-92, reporte JUnit | [PENDIENTE: integrante] | Todas |
| 1.8.2 | Escenarios M1/M2 y gate | `src/debug/scenarios/`, `tools/gate.ps1` | [PENDIENTE: integrante] | Todas |
| 1.8.3 | Casos funcionales en el build | CP-01 a CP-62 ejecutados en v1.0.0 | [PENDIENTE: integrante] | Todas |
| 1.8.4 | Rendimiento | Mediciones con el panel Debugger (RNF-01 a RNF-03) | [PENDIENTE: integrante] | — |
| 1.8.5 | Playtesting y defectos | Sesiones con 5 testers, SUS, PT-xx, DF-xx | [PENDIENTE: integrante] | — |
| 1.9 | Despliegue y cierre | Capítulo 7, build y release | [PENDIENTE: integrante] | — |
| 1.9.1 | Exportación y prueba de humo | `tools/export.ps1`, `tools/smoke_build.ps1`, zip | [PENDIENTE: integrante] | — |
| 1.9.2 | Release y publicación | Tag `v1.0.0`, release de GitHub, itch.io (`tools/publish_itch.ps1`) | [PENDIENTE: integrante] | — |
| 1.9.3 | Manuales y notas de versión | Manual de usuario, manual técnico, `CHANGELOG.md`, `README.md` | [PENDIENTE: integrante] | — |
| 1.9.4 | Retrospectiva y sustentación | Lecciones (§13.2), métricas, preparación de la sustentación | [PENDIENTE: integrante] | — |
| 1.10 | Documentación técnica | Capítulos 3 a 5 | [PENDIENTE: integrante] | — |
| 1.10.1 | Requisitos y backlog | RF, RNF, RN, HU, CU (§4 a §8) | [PENDIENTE: integrante] | Todas |
| 1.10.2 | Análisis y diseño | C4, patrones, UML, escenas, señales, Input Map, capas, datos, ADR | [PENDIENTE: integrante] | — |
| 1.10.3 | Construcción | Estándar de codificación, carpetas, control de versiones, configuración, deuda técnica | [PENDIENTE: integrante] | — |

## 4. Requisitos funcionales (RF)

Prioridad MoSCoW: propuesta de este registro; los cinco elementos de la Tabla 3 de la guía, el menú principal, los
créditos y el flujo de pantallas (guía §4) van como Must. Origen: apartado del GDD (2.x), HU o restricción (guía, otra
asignatura, pruebas).

| ID | Nombre | Descripción | Prioridad | Criterio de aceptación verificable | Origen | Estado |
|---|---|---|---|---|---|---|
| RF-01 | Sala de entrada y unión de jugadores | El sistema debe abrir el juego en la sala de entrada jugable (`ArenaLobby`, salas `LOCAL` y `ONLINE` unidas por una puerta), dejar que cada dispositivo una a su jugador moviéndose o pulsando un botón de juego y sacarlo al mantener Tab (KB1), Retroceso (KB2) o Back (mando) 0,7 s. | Must | Al arrancar sin argumentos se ve la sala `LOCAL`; pulsar W con KB1 crea un jugador; mantener Tab 0,7 s (`ARENA_LEAVE_HOLD_TICKS = 84`) lo quita; un quinto dispositivo se rechaza. Fuente: `src/game/main.gd:218-229`; `src/input/device_join.gd:84-116`; `src/lobby/arena_lobby.gd:111-162` | GDD 2.6; HU-01; guía §4 (flujo de pantallas) | Implementado |
| RF-02 | Menú de la sala (menú principal del build) | El sistema debe abrir con Esc, o con Start de un mando que ya maneja a un jugador, el menú `LobbyMenu` (título `MENU`) con `Seguir`, `Opciones`, `Salir de la sala`, `Cerrar la partida` o `Salir de la partida` (solo en red) y `Salir del juego`, y pedir confirmación (`No, seguir aqui` / `Si, salir`) antes de salir. | Must | En la sala, Esc abre el menú con el foco en `Seguir`; `Salir del juego` + `Si, salir` cierra el juego (`ArenaLobby._on_quit`). Fuente: `src/lobby/lobby_menu.gd:35-48`, `:184`, `:264-271`; `arena_lobby.gd:1388-1389` | GDD 2.6; HU-02; guía §4 (menú principal) | Implementado (botón `Créditos`: RF-11) |
| RF-03 | Elección de color y de nivel | El sistema debe dar al jugador que golpea la caja `COLOR` el siguiente color libre, y dejar que solo el anfitrión cambie el nivel con la caja `NIVEL` (golpe normal: opción siguiente; golpe fuerte: lista siguiente entre `Todos`, `En orden` y cada tema con mapas); `LevelPicker` elige al azar sin repetir el anterior, en orden, uno fijo o sin los temas `Fuera`. Encima de la caja `NIVEL` se ve el dibujo esquemático del nivel elegido (`LevelPreview`; un símbolo, como un interrogante, si es al azar), con la lista elegida arriba y la pista `GOLPE FUERTE: OTRA LISTA` abajo. | Should | Golpear `COLOR` cambia el color o muestra `NO HAY OTRO LIBRE`; un cliente que golpea `NIVEL` ve `SOLO EL ANFITRION`; con `Aleatorio` nunca se repite el nivel anterior; al pasar a un nivel fijo, el dibujo de encima de la caja cambia a ese nivel. Fuente: `arena_lobby.gd:19-25`, `:159`, `:307-318`, `:990-1018`; `src/ui/level_preview.gd:1-6`; `src/game/level_picker.gd:7-15`, `:52-63` | GDD 2.5; HU-03 | Implementado |
| RF-04 | Inicio de la partida y cuenta atrás | El sistema debe empezar la partida cuando, con 2 o más jugadores en la sala, el % de uno llega a 50 (`ELIMINATION_PERCENT`): lo elimina (`ELIMINADO` / `EMPIEZA LA PARTIDA`), a los 500 ms pasa a `LOADING` (tope 10 s), muestra `3`, `2`, `1`, `¡YA!` en `COUNTDOWN` (3000 ms) con la entrada bloqueada y empieza `PLAYING`. En la sala, encima de la cabeza de cada jugador con más de 0 % se ve su % (`ArenaLobby._refresh_marks`). | Must | Con 2 jugadores, al llegar uno a 50 % se carga el nivel y la ronda empieza 3 s después; con 1 jugador no empieza; en la sala, un jugador golpeado muestra su % sobre la cabeza. Fuente: `arena_lobby.gd:96-98`, `:103-104`, `:578-594`, `:716-721`, `:923-932`; `round_flow.gd:38-40`, `:200-238`; `src/ui/countdown_overlay.gd:12-17` | GDD 2.3; HU-04 | Implementado |
| RF-05 | Menú de la partida | El sistema debe abrir con Esc o Start en `COUNTDOWN`, `PLAYING` o `ROUND_END` el menú `MatchMenu` con `Seguir`, `Opciones` y `Salir al lobby` (anfitrión o partida local) o `Salir de la partida` (cliente), con confirmación (`No, seguir jugando` / `Si, salir`), sobre el juego oscurecido y desenfocado (`MenuBlur`), que sigue corriendo debajo; mientras está abierto, los jugadores de ese PC no reciben entrada. | Must | En `PLAYING`, Esc abre el menú; `Salir al lobby` + `Si, salir` lleva a todos a `MATCH_END` (1 s) y a la sala. Hoy su nota dice "La partida sigue: aqui no hay pausa". Fuente: `src/ui/match_menu.gd:33-47`, `:147-166`; `src/ui/menu_blur.gd:1-5`; `main.gd:418-423`, `:658-668` | GDD 2.6; HU-05 | Implementado (pausa: RF-06) |
| RF-06 | Pausa en partida local | El sistema debe detener la partida local mientras el menú de partida está abierto y reanudarla al cerrarlo; en partidas en red no hay pausa. | Must | [PENDIENTE: P1, comportamiento exacto al construirla] Partida local en `PLAYING`: con el menú abierto nada se mueve y el reloj de la ronda no avanza; con `Seguir` sigue desde el mismo estado; en red el menú no pausa. Base técnica: `sc_pause` comprueba que `get_tree().paused` no rompe el ragdoll (`src/debug/scenarios/sc_pause.gd:44`) | Guía Tabla 3 (pausa); HU-06; restricción `docs/PLAN.md:329` | Pendiente P1 |
| RF-07 | Reiniciar ronda | El sistema debe ofrecer en el menú de una partida local la opción `Reiniciar ronda`, que vuelve a empezar la ronda. | Must | [PENDIENTE: P1] Al elegir `Reiniciar ronda` la ronda empieza de nuevo [PENDIENTE: nivel, vidas, % y reloj con que vuelve a empezar] | Guía Tabla 3 (reinicio); HU-07 | Pendiente P1 |
| RF-08 | Resultados y regreso a la sala | El sistema debe mostrar en `MATCH_END` la pantalla `ResultsOverlay` con `GANADOR` y el nombre del ganador (más la ceremonia de RF-40), `EMPATE` si no hay ganador o `FIN DE LA PARTIDA` si se cerró a mano, y volver a la sala a los 3000 ms (1000 ms tras `Salir al lobby`). | Must | Tras ganar uno se ve `GANADOR` con su nombre y a los 3 s todos vuelven a la sala; con tiempo agotado, mismas vidas y mismo %, sale `EMPATE`. Fuente: `src/ui/results_overlay.gd:16-18`, `:108`, `:136`; `round_flow.gd:54-55`, `:99-101`; `main.gd:64` | GDD 2.3 y 2.6; HU-08 | Implementado |
| RF-09 | Opciones | El sistema debe ofrecer la pantalla `OPCIONES` (`Options`) con `Volumen general`, `Volumen de efectos`, `Volumen de musica`, `Pantalla completa`, `Sincronizacion vertical`, `Sacudida de pantalla`, `Ayuda en pantalla`, `Brillo (glow)`, `Zona muerta del mando`, `Calibrar mando`, `Controles` y `Volver`, más el campo `Nombre` y el selector `Director de armas (anfitrion)`; cada cambio se aplica al momento y se guarda al salir. | Must | Bajar `Volumen de musica` de 70 a 65 cambia el bus `Music` en el acto; tras `Volver` y reiniciar el juego sigue en 65. Fuente: `src/ui/options.gd:24-51`, `:70-77`, `:296-323`; `src/core/settings.gd:63-73` | GDD 2.6; HU-09, HU-30 | Implementado |
| RF-10 | Pantalla de controles | El sistema debe mostrar desde Opciones la tabla de solo lectura `CONTROLES` (`ControlsScreen`) con columnas `Teclado 1 + raton`, `Teclado 2` y `Mando` y filas `Mover`, `Apuntar`, `Saltar`, `Atacar`, `Bloquear`, `Lanzar`, `Habilidad` y `Menu`, con las teclas del Input Map. | Should | Cada celda nombra la tecla que lee el proveedor de entrada; la tabla se cierra con `Volver`, Esc o B. Fuente: `src/ui/controls_screen.gd:13`, `:25-52`, `:236-261` (P3, sin commit) | GDD 2.6; HU-10, HU-46 | Implementado (P3 sin commit) |
| RF-11 | Pantalla de créditos | El sistema debe tener en el menú principal un botón `Créditos` que abra una pantalla con los recursos de terceros, sus autores y licencias (Godot Engine, Godot Rapier Physics 2D con rapier y salva, EOSG, EOS SDK, Open Sans) y la declaración de los recursos propios. | Must | [PENDIENTE: P2] Desde el menú se abre la pantalla de créditos, lista cada recurso de la Tabla 13 con su licencia y vuelve al menú. [PENDIENTE: ubicación del botón: `LobbyMenu` es el menú que ve el jugador; `MainMenu` solo con `--classic-menu`] | Guía §4 y 9.7 (atribución); HU-11 | Pendiente P2 |
| RF-12 | Arranque por argumentos y menú clásico | El sistema debe aceptar `--host [--port=N] [--bind=IP]`, `--join=IP [--port=N]`, `--quick[=N]`, `--level=N`, `--no-intro` y `--classic-menu`, y además `--stocks=N` y `--time-limit=S` (vidas y límite de la ronda), `--director=<modo>` (modo del director de armas), `--level-seed=N` (semilla de la rotación), `--dev` (añade el nivel de prueba 0 al selector), `--settings-file=<ruta>`, `--net-sim=<lag>,<jitter>,<pérdida>` (simulador de mala red) y `--sfx-demo` (reproduce los efectos con su nombre en pantalla); `--classic-menu` abre `MainMenu` (`Jugar en este PC`, `Crear partida`, `Unirse por IP`, `Opciones`, `Salir`) y el lobby de paneles `Lobby` (empezar con F5 o Y; habilidades sí o no con H o LB). | Could | `play.cmd --quick=2 --level=160` entra directo en una partida en el mapa 160; `play.cmd --classic-menu` muestra `MainMenu`. Fuente: `main.gd:10-18`, `:70-72`, `:194-205`; `device_join.gd:19-24`; `match_referee.gd:71-72`; `weapon_director_node.gd:35`; `lobby_options.gd:28`, `:50`; `settings.gd:34`; `net_manager.gd:485-493`; `sfx_player.gd:68`; `play.cmd:4-6`; `docs/STATUS.md` (L7) | Restricción (pruebas, `host.cmd`/`join.cmd`); HU-50 | Implementado |
| RF-13 | Porcentaje de daño y knockback | El sistema debe sumar el daño de cada golpe confirmado al % de la víctima (en décimas, desde 0 en cada vida, tope 999,9 %) y lanzarla con la fórmula de `Knockback.compute`, que crece con el %, o solo sacudirla (flinch) si el knockback es menor de 30. | Must | Cinco jabs de 5 % dejan a la víctima en 25,0 %; un jab a 0 % no la lanza; el mismo golpe a más % la lanza más lejos. Fuente: `src/combat/knockback.gd:5-16`, `:45-55`; `match_state.gd:10-14`; `combat_authority.gd:654-670` | GDD 2.3; HU-12 | Implementado |
| RF-14 | Vidas, KO y reaparición | El sistema debe dar 3 vidas a cada jugador, quitarle una cuando su cadera sale de la zona de muerte (`Level.blast_rect`) y hacerlo reaparecer a los 1500 ms en el punto de aparición más alejado de los demás, con 0 % y 2000 ms de invencibilidad (parpadeo `InvincibleBlink`); sin vidas queda `ELIMINADO` hasta la ronda siguiente. | Must | Un jugador que cae por abajo pierde una vida (suena `ko`), reaparece 1,5 s después parpadeando y los golpes no le suman % durante 2 s. Fuente: `src/core/match_rules.gd:14-26`, `:101-119`; `src/game/match_referee.gd:201-222`, `:435-461` | GDD 2.3; HU-13 | Implementado |
| RF-15 | Victoria, derrota y empate | El sistema debe terminar la ronda cuando queda un solo jugador con vidas (gana ese, tras `END_PAUSE_MS` = 700 ms con cámara lenta) o al agotarse el límite de 300 s (gana quien tenga más vidas y, a igualdad, menos %; si empatan en las dos cosas, nadie), y anunciar `ROUND_END` con el texto `FIN DE RONDA` (2,4 s, `CountdownOverlay`). | Must | Con 2 jugadores, el que conserva vidas sale como `GANADOR`; con el reloj a 0:00, mismas vidas y mismo %, sale `EMPATE`; al cerrarse la ronda se lee `FIN DE RONDA`. Fuente: `match_rules.gd:8-12`, `:45-89`; `match_referee.gd:348-389`; `countdown_overlay.gd:13-15` | GDD 2.3; HU-08, HU-14; guía Tabla 3 (victoria y derrota) | Implementado |
| RF-16 | HUD de la partida | El sistema debe mostrar en `COUNTDOWN`, `PLAYING` y `ROUND_END` un panel por jugador abajo (color, nombre, un punto por vida, % con un decimal que va de blanco a rojo oscuro y salta al cambiar, `ELIMINADO` sin vidas, línea de enfriamiento de la habilidad, munición del arma) y el reloj `m:ss` arriba, en rojo y parpadeando los últimos 10 s; en el mundo, un arco sobre la cabeza de los jugadores de este PC que se cierra mientras la habilidad se recupera (`AbilityCooldownView`). | Must | Al recibir un golpe el % del panel cambia en el acto; a 10 s del final el reloj parpadea en rojo; tras usar la habilidad se ve el arco sobre la cabeza. Fuente: `src/ui/hud.gd:1-15`, `:36-61`, `:91-108`, `:383-386`; `src/abilities/ability_hud_view.gd:1-10`; `src/abilities/ability_cooldown_view.gd:1-6`; `src/weapons/ammo_hud.gd:1-7` | GDD 2.6; HU-15; guía Tabla 3 (HUD) | Implementado |
| RF-17 | Correr, saltar y bajar de plataformas | El sistema debe mover al stickman a hasta 420 px/s, saltar desde el suelo a 652 px/s con margen de coyote (12 ticks) y pulsación guardada (18 ticks), y bajar de una plataforma atravesable con abajo + saltar (`Jump.Action.DROP`, 42 ticks). | Must | Saltar justo después de dejar un borde sigue siendo salto desde el suelo; abajo + saltar sobre una plataforma atravesable la atraviesa. Fuente: `data/stickman_config.tres:50-59`; `src/stickman/jump.gd:11-16`, `:30-62` | GDD 2.3; HU-16 | Implementado |
| RF-18 | Doble salto | El sistema debe permitir un salto en el aire por vuelo (`air_jumps = 1`, `air_jump_speed` 560 px/s, `Jump.Action.AIR_JUMP`) con la misma acción de saltar (`kb1_jump`, `kb2_jump` o A), que se recarga al tocar el suelo. | Must | En el aire, la primera pulsación de saltar sube (suena `air_jump`); la segunda no hace nada hasta aterrizar. Fuente: `data/stickman_config.tres:51-52`; `jump.gd:8`; `src/fx/sfx_player.gd:504-505` | GDD 2.4 (movimiento especial); HU-17; guía Tabla 3 | Implementado |
| RF-19 | Jab y golpe fuerte cargado | El sistema debe lanzar el ataque al soltar `attack`: el `Jab` (5 %, enfriamiento 36 ticks) si se mantuvo menos de 36 ticks (0,30 s) y el `Golpe fuerte` (13 %, enfriamiento 72 ticks) si se mantuvo 36 ticks o más, con pose de carga desde 12 ticks y el brazo brillando (`ChargeGlow`). | Must | Un toque de clic izquierdo suma 5 %; mantener 0,3 s y soltar suma 13 % y lanza más lejos. Fuente: `data/attacks/jab.tres`, `strong_punch.tres`; `src/stickman/attack_controller.gd:6-58`, `:104-131`, `:358-361` | GDD 2.4 (ataque cargado); HU-18; guía Tabla 3 | Implementado |
| RF-20 | Escudo | El sistema debe levantar el escudo hacia donde se apunta al pulsar `block` (2 ticks), mantenerlo hasta 120 ticks con 120 ticks de enfriamiento y, ante un golpe de frente (cubre 100° a cada lado), anularlo sin cambiar el % (`PARRIED`), dejar al atacante 60 ticks sin atacar y devolver los disparos (`REFLECTED`). | Should | Un jab de frente contra el escudo levantado no suma %; el mismo jab por la espalda sí. Fuente: `data/shield.tres`; `src/stickman/shield_controller.gd:7-21`, `:42-62`; `combat_authority.gd:33-37`; `weapon_authority.gd:51-54` | GDD 2.3; HU-19 | Implementado |
| RF-21 | Apuntado | El sistema debe dirigir golpes, escudo, habilidades y armas: KB1 con el ratón (del torso al cursor, en coordenadas del mundo), KB2 y KB1 sin ratón hacia la última dirección de movimiento, y el mando con el stick derecho. | Should | Con KB1 y el cursor encima del jugador, el golpe sale hacia arriba. Fuente: `src/input/input_router.gd:15-20`, `:40`; `keyboard_input_provider.gd:9-10`, `:120-122`; `gamepad_input_provider.gd:6`, `:45-49` | GDD 2.3; HU-20 | Implementado |
| RF-22 | Embestida (rojo) | El sistema debe dar al jugador rojo la habilidad `Embestida` (`AbilityDash`) con la acción de habilidad (Q, N o Y): arranque horizontal hacia el lado apuntado durante 24 ticks a 1250 px/s en el suelo (875 en el aire) que golpea a quien pilla delante (10 %), con 600 ticks (5 s) de enfriamiento, solo en `PLAYING`. | Must | Rojo pulsa Q: avanza de golpe y quien está delante suma 10 %; otra pulsación antes de 5 s no hace nada. Fuente: `data/abilities/dash.tres`, `dash_attack.tres`; `src/abilities/ability_dash.gd:3-19`; `ability_controller.gd:284-316`; `ability_authority.gd:144-145` | GDD 2.4 (dash); HU-21; guía Tabla 3 | Implementado |
| RF-23 | Blink (amarillo) | El sistema debe dar al jugador amarillo `Blink` (`AbilityBlink`): teletransporte instantáneo de hasta 200 px hacia donde se apunta, sin atravesar sólidos ni salir de la zona de muerte, con 720 ticks (6 s) de enfriamiento; no golpea. | Should | Amarillo apunta a una pared cercana: aparece justo antes de ella, nunca dentro. Fuente: `data/abilities/blink.tres`; `ability_blink.gd:3-19`, `:44-68` | GDD 2.4; HU-22 | Implementado |
| RF-24 | Pisotón (verde) | El sistema debe dar al jugador verde `Pisoton` (`AbilityStomp`): solo en el aire con más de 76 px de suelo bajo la cadera, picado a 1500 px/s y onda de radio 150 al aterrizar (8 %), con 840 ticks (7 s) de enfriamiento. | Should | En el suelo la habilidad no hace nada; en el aire cae en picado y la onda da a quien está cerca. Fuente: `data/abilities/stomp.tres`, `stomp_attack.tres`; `ability_stomp.gd:3-23`, `:49-56` | GDD 2.4; HU-23 | Implementado |
| RF-25 | Onda de choque (azul) | El sistema debe dar al jugador azul `Onda de choque` (`AbilityShockwave`): empujón instantáneo en un cono de 170 px y 35° hacia donde se apunta (5 %, `base_knockback` 114), con 960 ticks (8 s) de enfriamiento. | Should | Un rival dentro del cono suma 5,0 % y sale despedido; uno detrás de Azul no recibe nada. Fuente: `data/abilities/shockwave.tres`, `shockwave_attack.tres`; `ability_shockwave.gd:3-15` | GDD 2.4; HU-24 | Implementado |
| RF-26 | Ragdoll activo y física | El sistema debe simular cada stickman como un ragdoll activo de 11 `Segment` (`RigidBody2D`) unidos por 10 `PinJoint2D`, con músculos, sobre `Rapier2D` a 120 ticks/s; las armas sueltas son cuerpos rígidos (`LooseWeapon`) y las capas de colisión tienen nombre (`world_solid` … `hazard`). | Must | El stickman construido tiene 11 cuerpos y 10 juntas; lanzado a 2600 px/s contra una pared ninguna articulación se separa más de 6 px. No hay `CharacterBody2D` (ADR-010). Fuente: `src/stickman/stickman.gd:3`; `segment.gd:2`; `stickman_builder.gd:50-60`; `project.godot:140-159`; ADR-002, ADR-003 | GDD 2.3; HU-25; guía Tabla 3 (Física) | Implementado [PENDIENTE: aprobación del docente de ADR-010] |
| RF-27 | Caída, recogida y lanzamiento de armas | El sistema debe dejar caer armas solo en `PLAYING` (la primera a los 8 s y luego cada 8-12 s, como mucho 3 sueltas), dársela a quien la toca sin llevar arma (gana la primera petición válida), soltarla al perder la vida y lanzarla con `throw` hacia donde se apunta (daña al primero que toca: 9 %, la `Espada` 14 %); un arma suelta que sale de la zona de muerte desaparece (`GoneReason.OUT_OF_BOUNDS`). | Must | A los 8 s de ronda cae un arma; el primero que la toca la lleva (suena `weapon_pick`); con F sale volando y a quien golpea le suma 9 %. Fuente: `src/weapons/weapon_spawner.gd:1-22`; `weapon_authority.gd:16-37`, `:140`; `weapon_data.gd`; `weapon_messages.gd:41-43` | GDD 2.3 (recursos); HU-26; guía Tabla 3 (recolección) | Implementado |
| RF-28 | Armas de fuego | El sistema debe ofrecer 14 armas `HITSCAN` (`Pistola`, `Uzi`, `Escopeta`, `Sniper`, `Revolver`, `Desert Eagle`, `AK-47`, `M1`, `Escopeta militar`, `M16`, `Pistola dorada`, `Minigun`, `Laser`, `Bouncer`) con la munición, daño, cadencia y retroceso de `data/weapons/*.tres`; sin balas suenan en seco y solo se pueden lanzar. | Should | La `Pistola` dispara 15 balas de 6 % separadas al menos 0,25 s; con el cargador vacío suena `pistol_click`. Fuente: `src/core/content_db.gd:92-110`; `weapon_data.gd:18-25`; `data/weapons/pistol.tres` | GDD 2.3; HU-27 | Implementado |
| RF-29 | Armas cuerpo a cuerpo | El sistema debe ofrecer `Espada` (ataque `Espadazo`, 12 %, alcance 90 px) y `Lanza` (ataque `Lanzazo`, 8 %, alcance 140 px): atacar con ellas en la mano da su ataque propio en vez del puñetazo. | Should | Con la `Lanza` en la mano, un rival a 125 px recibe el golpe; con la `Espada`, no. Fuente: `data/weapons/sword.tres`, `spear.tres`; `data/attacks/sword_slash.tres`, `spear_thrust.tres`; `combat_authority.gd:75-76`; `tools/gate.ps1:237` | GDD 2.3; HU-28 | Implementado |
| RF-30 | Lanzadores | El sistema debe ofrecer `Lanzacohetes` (cohete a 1300 px/s que explota al contacto, radio 170), `Lanzagranadas` (granada que rebota y explota a los 180 ticks, radio 180) y `Propulsor` (se pega y empuja, radio 70); la explosión daña y empuja según la distancia, también al que dispara. | Should | Una granada explota a los 180 ± 2 ticks y daña más cerca del centro. Fuente: `data/weapons/rocket_launcher.tres`, `grenade_launcher.tres`, `thruster.tres`; `tools/gate.ps1:290-298` | GDD 2.3; HU-29 | Implementado |
| RF-31 | Director de armas | El sistema debe decidir en el anfitrión qué arma cae y en qué zona con `WeaponDirector.decide` (matriz de pagos arma × zona con 4 estados de la partida), según el modo elegido en Opciones (`Azar`, `Bayes` por defecto, `Wald`, `Maximax`, `Hurwicz`, `Savage`, `Laplace`, `Posibilidad`), y mostrar la última decisión en la página 5 del panel F2. | Should | Con cada modo, el director elige lo mismo que el ejemplo resuelto a mano; el modo se guarda en `settings.cfg` (`weapon_director`, defecto 1). Fuente: `src/weapons/weapon_director.gd:1-41`, `:166`; `weapon_director_node.gd:1-22`, `:125`; `settings.gd:96-101` | Restricción (proyecto de Teoría de Decisiones, `docs/HANDOFF.md:11-12`); HU-30 | Implementado |
| RF-32 | Niveles y rotación | El sistema debe ofrecer 60 niveles jugables: 5 escenas del tema `Clasico` (`level_01.tscn` … `level_05.tscn`) y 55 mapas `LevelDef` de los temas `Bosque`, `Fabrica`, `Castillo`, `Laser`, `Lava`, `Halloween` y `Jefes`, cada uno con zona de muerte y 4 puntos de aparición, cargados por `LevelLoader` dentro de `World/LevelSlot` sin cambiar de escena. Nivel completo de la Tabla 3: 160 `La puerta del castillo` [PENDIENTE: confirmar]. | Must | Los 55 mapas del catálogo cargan sin problemas y pasan `Level.validate()` y `LevelAudit`; cada nivel carga en 50 ms o menos. Fuente: `src/levels/level_loader.gd:3-49`, `:99-106`, `:137-198`; `level_catalog.gd:85-90`; `02` §1.2-1.4 | GDD 2.5; HU-31; guía §4 (nivel completo) | Implementado |
| RF-33 | Trampas | El sistema debe ofrecer `Pinchos` (15 %), `Lava` (12 % y lanzamiento recto hacia arriba), `Sierra` (14 %, vaivén de 4000 ms), `Laser` (10 % cada 0,25 s; ciclo apagado 2200, aviso 800 y encendido 1000 ms) y cajas rompibles (sólidas, sin daño, aguante 20); ninguna trampa mata por sí sola. | Must | En el nivel 4 (`El puente`), tocar los pinchos suma exactamente 15,0 % y lanza; la misma trampa no vuelve a dañar al mismo jugador antes de 0,5 s. Fuente: `data/traps/*.tres`; `src/levels/traps/trap.gd:3-31`; `trap_laser.gd:18-24`; `trap_crate.gd:16-21` | GDD 2.5; HU-32; guía Tabla 3 (obstáculos) | Implementado |
| RF-34 | Mecánicas de mapa | El sistema debe ofrecer plataformas móviles, ascensores y giratorias (`MechPlatform`), cintas (`MechConveyor`), plataformas fantasma (`MechGhost`: `solid`, `warning`, `gone`), paredes que aplastan (`MechCrusher`, 30 %), pilares que se hunden (`MechPillar`), láser de barrido (`MechSweepLaser`, 10 %) y péndulo con bola de pinchos (`MechPendulum`, 20 %). | Should | En `Paso en falso` la plataforma fantasma parpadea antes de desaparecer y quien está encima cae; las paredes nunca matan en el acto. Fuente: `02` §2.3, §2.5; `src/levels/mechanics/mech_*.gd` | GDD 2.5; HU-33 | Implementado |
| RF-35 | Mecánicas físicas y niveles de prueba | El sistema debe ofrecer cajas físicas (`MechBoxes`), barriles explosivos (`MechBarrel`), hielo rompible (`MechIce`), cadenas (`MechChain`) y plataforma colgada (`MechHang`) en el nivel de prueba 201 (`Mecanicas 2 (prueba)`), al que solo se llega con `--level=201`; y los otros dos niveles de prueba: 0 (`Nivel de prueba`, el de `--quick` sin `--level`; en el selector solo con `--dev`) y 200 (`Mecanicas (prueba)`, con las mecánicas de RF-34; solo con `--level=200`). Ninguno entra en la rotación. | Could | `play.cmd --quick --level=201`: un barril encendido explota a su hora y enciende al cercano; `--level=200` carga `Mecanicas (prueba)`. Fuente: `level_loader.gd:33-49`; `level_test.tscn:14`; `level_mech.tscn:29`; `level_mech2.tscn:32`; `lobby_options.gd:50`; `main.gd:18`; `mech_barrel.gd:3-13`; `docs/HANDOFF.md:65-67`; `02` §1.5 | GDD 2.5; HU-34 | Implementado (solo nivel 201) |
| RF-36 | Guardianes del trono (jefes) | El sistema debe ofrecer cuatro guardianes con patrón propio repetido cada 4000 ms (`BossDoorkeeper` "el Portero" en el mapa 160, `BossArmour` "la Armadura Vacia" en 161, `BossJester` "el Bufon" en 162, `BossThrone` "el Trono" en 163) que avisan y atacan a todos (16, 14, 12 y 15 %); los golpes de 8 o más de daño, las balas y las explosiones (×2) les quitan aguante (60) y a 0 quedan mareados 3000 ms sin atacar; no tienen vida ni son sólidos. | Must | En 160, el Portero levanta los brazos 800 ms antes del golpe y sus ondas dan a quien no salta; cinco golpes fuertes (60 → 47 → 34 → 21 → 8 → 0) lo marean y mareado no daña. Fuente: `src/levels/mechanics/mech_boss.gd:3-13`, `:37-55`; `mech_guardian.gd:13-17`; `boss_doorkeeper.gd:3-21`; `prop_authority.gd:257-308` | GDD 2.2 y 2.5; HU-35; guía Tabla 3 (enemigos con comportamiento propio) | Implementado |
| RF-37 | Música | El sistema debe reproducir por `Main/MusicPlayer` (un `AudioStreamPlayer` `Voice` en el bus `Music`) la pista `lobby` en `LOBBY` (sala y menús) y en `MATCH_END`, la pista `play` en `PLAYING` y silencio en `LOADING`, `COUNTDOWN` y `ROUND_END`, con fundidos de 0,8 s de salida y 1,5 s de entrada. | Must | En la sala suena `lobby`; al empezar la ronda cambia a `play` con un fundido. Fuente: `src/fx/music_player.gd:3-4`, `:26-27`, `:76-82`; `music_synth.gd:6-12` | GDD 2.7; HU-36; guía Tabla 3 (música) | Implementado |
| RF-38 | Efectos de sonido por acción | El sistema debe reproducir por `Main/SfxPlayer` (12 `AudioStreamPlayer` `Voice0` … `Voice11` en el bus `SFX`) un efecto por acción: salto (`jump`, `air_jump`), aterrizaje (`land`), golpe (`punch_whoosh`, `sword_swing`, `spear_thrust`, `hit_light`, `hit_heavy`), recolección (`weapon_pick`), daño de trampas y guardianes (`trap_*`), KO (`ko`), reaparición (`respawn`), fin de ronda (`round_end`), cuenta atrás (`countdown_beep`, `go`), disparos, explosiones, habilidades (`ability_*`) e interfaz (`ui_move`, `ui_accept`, `ui_back`): 59 efectos. | Must | Saltar suena `jump`, recoger un arma suena `weapon_pick` y perder una vida suena `ko`. Fuente: `sfx_player.gd:35-45`, `:497-505`; `sfx_library.gd:7-22`; `sfx_guns.gd:24-50`; `sfx_traps.gd:22-33`; `src/abilities/ability_sfx.gd:8-11` | GDD 2.7; HU-37; guía Tabla 3 (efectos) | Implementado [PENDIENTE: escucha y visto bueno de una persona] |
| RF-39 | Introducción muda | El sistema debe mostrar la primera vez que se abre el juego (`progress/intro_seen = 0`) la introducción `IntroOverlay` (16 s de escena, sin más texto que el título `SUPER STICK BRAWL`, con sonido), que plantea el conflicto (cae la corona y empieza la pelea); se salta con cualquier tecla o botón y no vuelve a salir (`intro_seen = 1`). | Must | Primer arranque: sale la intro; una tecla la cierra; al abrir otra vez el juego no sale. Fuente: `src/ui/intro_overlay.gd:1-21`, `:687-721`; `arena_lobby.gd:91`, `:429-454` | GDD 2.2; HU-38; guía Tabla 3 (historia: inicio) | Implementado |
| RF-40 | Ceremonia y corona del ganador | El sistema debe cerrar cada partida con ganador con la ceremonia `CrownCeremony` (2,4 s dentro de `ResultsOverlay`: el ganador se pone la corona y lo celebra, los demás quedan tirados) y llevar la corona (`Crown`) sobre la cabeza del ganador de la partida anterior, en la sala y en la partida siguiente. | Must | Tras ganar, el ganador se pone la corona en la ceremonia y la lleva en la sala; con `EMPATE` no hay ceremonia ni corona. Fuente: `src/fx/crown_ceremony.gd:1-13`, `:37-52`; `results_overlay.gd:110-118`, `:179-191`; `match_state.gd:24-26`; `match_referee.gd:496-501` | GDD 2.2; HU-39; guía Tabla 3 (historia: cierre) | Implementado |
| RF-41 | Narrativa ambiental | El sistema debe mostrar en la pared de la sala local el mural en bucle `CrownLoop` (9 s, mudo) y, detrás de cada mapa de un tema, el dibujo tenue `ThemeStory` del viaje de la corona (Bosque, Fábrica, Láser, Lava, Halloween, Castillo, Jefes). | Should | En la sala local se ve el mural; en un mapa de `Lava` se ve al fondo la corona derretida. Fuente: `src/lobby/crown_loop.gd:1-14`; `src/fx/theme_story.gd:3-29`; `arena_lobby.gd:319-326` | GDD 2.2; HU-40 | Implementado |
| RF-42 | Final oculto | El sistema debe mostrar el final `EndingOverlay` (15 s, mudo) al volver a la sala tras la décima victoria de un jugador de este PC (`LoreProgress.WINS_FOR_ENDING = 10`), guardarlo como visto (`ending_seen`) y dejar en la sala local una corona sin rótulo que lo repite al golpearla. | Could | Con `wins = 9` en `settings.cfg`, ganar una partida y volver a la sala muestra el final; después, golpear la corona sin rótulo lo repite. Fuente: `src/lobby/lore_progress.gd:1-59`; `src/ui/ending_overlay.gd:1-18`; `arena_lobby.gd:469-503` | GDD 2.2; HU-41 | Implementado |
| RF-43 | Persistencia de ajustes y progreso | El sistema debe guardar los ajustes, el reposo de los mandos, el nombre y el progreso del lore en `user://settings.cfg` (`ConfigFile`, `[meta] version = 1`, secciones `audio`, `video`, `game`, `input`, `pad_rest`, `player`, `progress`), leerlo al arrancar (`Settings.boot`) y usar los valores por defecto si falta o está roto. | Must | Cambiar un volumen, salir de Opciones y reiniciar conserva el valor; un archivo con basura binaria arranca con los valores por defecto. Fuente: `src/core/settings.gd:27-110`, `:144-199`, `:358-446`; `project.godot:17-18` | GDD 2.6; HU-09; guía 11.5 | Implementado |
| RF-44 | Red local e IP | El sistema debe permitir crear una partida en la red local (caja `CREAR PARTIDA`: este PC hostea y se anuncia), buscarla (caja `BUSCAR PARTIDA`, 4 s) y unirse por dirección y puerto (caja `UNIRSE POR IP`, `JoinOverlay` con `Direccion` y `Puerto`, por defecto 24565), con el anfitrión como autoridad y hasta 4 jugadores en total. | Should | Dos PCs en la misma red: uno entra en `CREAR PARTIDA`, el otro en `BUSCAR PARTIDA`, se une y juegan la misma partida. Fuente: `arena_lobby.gd:32-42`, `:1038`, `:1259`, `:1288`; `src/net/lan_discovery.gd:1-40`; `protocol.gd:11`, `:23` | GDD 2.1; HU-42 | Implementado |
| RF-45 | Internet con EOS | El sistema debe permitir jugar por internet con Epic Online Services: la caja `INTERNET` abre `CodeOverlay` (`Crear partida` muestra un código; `Unirse` con un código de 6 letras y números) sin enviar la IP; si la extensión EOS no está cargada, la caja dice `SIN EOS` / `EN ESTA BUILD`. | Should | Un PC crea la sala y muestra el código; otro PC en otra red escribe el código y se une. Fuente: `arena_lobby.gd:138-146`, `:1054-1063`; `src/lobby/code_overlay.gd:1-30`; `src/net/transports/eos_room.gd:20-37`; ADR-008 | GDD 2.1; HU-43 | Implementado [PENDIENTE: `data/eos/credentials.cfg` en la build de v1.0.0] |
| RF-46 | Fin de sesión y desconexiones | El sistema debe marcar "sin señal" a un jugador remoto callado 2000 ms, darlo por caído a los 4000 ms y, si la sesión termina sin pedirlo (el anfitrión cierra, otra versión, partida ya empezada, carga lenta, expulsado), devolver al jugador a su sala local con el motivo (`HAS VUELTO A TU SALA`); si un cliente se va a mitad de partida, sus jugadores desaparecen y la partida sigue. | Should | Al cerrar el anfitrión, el cliente vuelve a su sala con `EL ANFITRION CERRO LA PARTIDA`; un cliente con otra versión del protocolo no entra. Fuente: `src/net/silence_watch.gd:17-20`; `src/fx/connection_marks.gd:1-4`; `arena_lobby.gd:156`, `:164-171`, `:672-685`; `net_manager.gd:63-72` | GDD 2.3; HU-44 | Implementado |
| RF-47 | Dispositivos de entrada e Input Map | El sistema debe aceptar hasta 2 teclados por PC, leídos por tecla física de las acciones del Input Map `kb1_move_left`, `kb1_move_right`, `kb1_move_up`, `kb1_move_down`, `kb1_jump`, `kb1_attack`, `kb1_block`, `kb1_ability`, `kb1_throw` y las mismas con `kb2_` (KB1: A, D, W, S, W o Espacio, clic izquierdo, clic derecho, Q, F; KB2: flechas, flecha arriba o Ctrl, C, V, N, B), y mandos (stick izquierdo o cruceta, stick derecho, A saltar, X atacar, B bloquear, Y habilidad, RB lanzar) con zona muerta ajustable y calibración del reposo; si un mando se desconecta, su jugador se da de baja. | Must | Las 18 acciones existen en Project Settings > Input Map con esas teclas; KB1 y KB2 mueven a dos jugadores a la vez sin mezclarse; un mando con desvío no mueve al jugador tras calibrar; al desconectar un mando solo sale su jugador. Fuente: `project.godot:45-138` (P3); `src/input/keyboard_input_provider.gd:1-53`, `:82-107`; `gamepad_input_provider.gd:5-21`; `src/input/pad_calibration.gd`; `device_join.gd:26-28` | GDD 2.3 (controles); HU-45, HU-46; guía Tabla 3 (acción en el Input Map) | Implementado (P3 sin commit) |
| RF-48 | Panel de análisis F2 | El sistema debe abrir con F2, en cualquier pantalla, el panel `AnalysisPanel` de 5 páginas (cadenas de Markov de las acciones, probabilidad de victoria, juego de suma cero atacar/cubrirse/esperar, criterios de decisión de cada finalista, última decisión del director de armas), pasar de página con cada pulsación y cerrarlo tras la última, sin parar la partida; y mostrar en `ResultsOverlay`, bajo el nombre del ganador, una línea con la probabilidad de victoria estimada antes del último KO (`DecisionTracker.get_results_line`, `SHOW_ODDS = true`). | Should | Cinco pulsaciones de F2 recorren las 5 páginas y la sexta cierra; la partida sigue; en resultados con ganador y algún KO sale la línea de probabilidad. Fuente: `src/ui/analysis_panel.gd:1-14`, `:43`, `:140-141`; `src/input/debug_input.gd:24-25`; `src/ui/results_overlay.gd:10-12`, `:32`; `docs/DECISIONES.md:17-28` | Restricción (Teoría de Decisiones); HU-47 | Implementado |
| RF-49 | Ayuda en pantalla y datos de red | El sistema debe mostrar en partida, si `Ayuda en pantalla` = `Si`, el texto de controles `PLAYER_HELP` y los avisos cortos (`DebugOverlay`), y con F3 los datos de red (`NetDebugOverlay`: modo, ping, subida, estado de cada títere); las teclas de prueba K, R, F6 y F7 solo funcionan en builds de depuración. | Could | Con la ayuda activada se ve el texto de controles arriba a la izquierda; F3 muestra `local (sin red)` en una partida local; en el exportado K no hace nada. Fuente: `src/ui/debug_overlay.gd:7-24`, `:71-76`; `src/ui/net_debug_overlay.gd:1-19`; `debug_input.gd:21-35`; commit `cc0e5b3` | GDD 2.6; HU-48 | Implementado |
| RF-50 | Respuesta visual y cámara | El sistema debe encuadrar a todos los jugadores con la cámara de grupo (`CameraRig`), dar respuesta a cada golpe (chispas, pausa de golpe visual, destello y sacudida regulada por `Sacudida de pantalla`), aplicar cámara lenta solo al KO que decide la partida (escala mínima 0,3, `GameFeel`) y hacer parpadear al invencible (`InvincibleBlink`). | Should | Con 4 jugadores en las esquinas del nivel, los 4 quedan a la vista con margen; solo el último KO de la partida activa la cámara lenta. Fuente: `src/game/camera_rig.gd`; `src/fx/hit_feel.gd:9-38`; `src/autoload/game_feel.gd:1-7`; `data/slow_motion.tres` | GDD 2.6 y 2.7; HU-49 | Implementado |

Won't (no son requisitos de la v1.0.0; van a «Fuera de alcance» del acta): colisión sólida entre jugadores, bots,
matchmaking público, unión a mitad de partida, reconexión, espectadores, servidor dedicado, editor de niveles, equipos,
migración de anfitrión, pausa en red, anti-trampas más allá de las validaciones del anfitrión, agarres, modo por rondas,
remapeo de controles dentro del juego, exportación web o móvil y mapas de los temas Desierto, Invierno y Oeste
(`05` §5.1-5.2; `02` §1.2).

### 4.1 Elementos obligatorios de la guía y su requisito

| Elemento (guía) | RF Must que lo cubren |
|---|---|
| Música y efectos (Tabla 3) | RF-37, RF-38 |
| Física (Tabla 3) | RF-26 (con ADR-010), RF-27 |
| Movimientos especiales con su acción del Input Map (Tabla 3) | RF-18, RF-19, RF-22 (y RF-23 a RF-25), RF-47 |
| Dinámica: objetivo, obstáculos y enemigos, puntaje o recursos, HUD, victoria y derrota, pausa y reinicio (Tabla 3) | RF-04, RF-13 a RF-16, RF-27, RF-33, RF-36, RF-06, RF-07 |
| Historia implementada (Tabla 3) | RF-39 (inicio), RF-40 (cierre); además RF-41 y RF-42 |
| Menú principal, pantalla de créditos y flujo completo de pantallas (guía §4) | RF-01, RF-02, RF-05, RF-06, RF-08, RF-11 |
| Persistencia (guía 11.5) | RF-43 |

### 4.2 Movimientos especiales (para la Tabla 12)

| Movimiento | Acción del Input Map | Condición de activación | Parámetros (valor y unidad) | Script y función | Estado del jugador | RF |
|---|---|---|---|---|---|---|
| Doble salto | `kb1_jump`, `kb2_jump` (mando: A) | En el aire, fuera del margen de coyote y con `air_jumps` restantes | `air_jump_speed` 560 px/s; `air_jumps` 1 (`data/stickman_config.tres:51-52`) | `src/stickman/jump.gd` `Jump.update` (:30) | `Jump.Action.AIR_JUMP` | RF-18 |
| Golpe fuerte cargado | `kb1_attack`, `kb2_attack` (mando: X) | Mantener 36 ticks o más y soltar; `AttackController.can_start()` | `damage` 13 %, `base_knockback` 30, `knockback_growth` 100, `charge_ticks` 36, `cooldown_ticks` 72 (`data/attacks/strong_punch.tres`) | `attack_controller.gd` `AttackController.update` (:104), `_pick` (:358) | `AttackController.Phase`: `IDLE` (cargando) → `STARTUP` → `ACTIVE` → `RECOVERY` | RF-19 |
| Embestida (dash, rojo) | `kb1_ability`, `kb2_ability` (mando: Y) | Color rojo, fase `PLAYING`, sin aturdir, sin enfriamiento, `prepare` verdadero | `duration_ticks` 24, `ground_speed` 1250 px/s, `air_speed` 875 px/s, `cooldown_ticks` 600 (`data/abilities/dash.tres`) | `ability_dash.gd` (`AbilityDash`); `AbilityController._try_use` (:288) | `AbilityController.active` (LISTA → ACTIVA → EN COOLDOWN) | RF-22 |
| Blink (amarillo) | `kb1_ability`, `kb2_ability` (mando: Y) | Color amarillo; hueco libre de al menos `min_distance` 40 px | `distance` 200 px, `cooldown_ticks` 720 | `AbilityBlink.prepare` (:44), `start` (:62) → `Stickman.teleport` (:1398) | Igual (dura un tick) | RF-23 |
| Pisotón (verde) | `kb1_ability`, `kb2_ability` (mando: Y) | Color verde; en el aire con más de 76 px bajo la cadera | `dive_speed` 1500 px/s, `radius` 150 px, `cooldown_ticks` 840 | `ability_stomp.gd` (`AbilityStomp`) | Igual, con `Ability.Stage` `START` e `IMPACT` | RF-24 |
| Onda de choque (azul) | `kb1_ability`, `kb2_ability` (mando: Y) | Color azul | `cone_range` 170 px, `half_angle_degrees` 35°, `cooldown_ticks` 960 | `ability_shockwave.gd` (`AbilityShockwave`) | Igual | RF-25 |
| Bajar de plataforma | `kb1_move_down` + `kb1_jump` (o `kb2_`; mando: abajo + A) | Sobre plataforma atravesable y abajo empujado más de 0,5 | `drop_ticks` 42 (`data/stickman_config.tres:55`) | `Jump.update` (:30) | `Jump.Action.DROP` | RF-17 |

Fuentes: `01` §3, §4.1, §5; `03` §4.4-4.5.

### 4.3 Referencia de implementación por RF (apoyo para la matriz de trazabilidad)

| RF | Escena / nodo | Script y función principal | PU | CP |
|---|---|---|---|---|
| RF-01 | `main.tscn` → `Main/ArenaLobby`, `Main/DeviceJoin`; `Main/World/LevelSlot/Arena` (`ArenaRoom`, `LobbyDoor`) | `main.gd` `open_menu` (:218); `device_join.gd` `_input_arena`; `arena_lobby.gd` `_sync_room`; `arena_room.gd`; `lobby_door.gd` | PU-01, PU-02, PU-03 | CP-01 |
| RF-02 | `Main/UI/LobbyMenu` | `lobby_menu.gd` `open` (:184), `_refresh_entries` (:264); `arena_lobby.gd` `_on_quit` (:1388) | — | CP-02 |
| RF-03 | `Main/ArenaLobby`, `Main/LobbyOptions`; `LevelPreview` sobre la caja `NIVEL` | `arena_lobby.gd` `_on_level_crate` (:990); `level_picker.gd` `pick` (:52); `PlayerRegistry.request_set_color`; `level_preview.gd` | PU-04, PU-05 | CP-03 |
| RF-04 | `Main/RoundFlow`, `Main/FxRig/Overlay` (`CountdownOverlay`) | `arena_lobby.gd` `host_eliminate` (:578), `_host_start_match` (:716); `round_flow.gd` `host_start_match` (:129), `_step_loading` (:200); `arena_lobby.gd` `_refresh_marks` (:923) | PU-06, PU-07, PU-92 | CP-04, CP-05 |
| RF-05 | `Main/UI/MatchMenu` | `match_menu.gd` `open` (:170), `close` (:181); `main.gd` `_on_match_menu_leave` (:658) | PU-08 | CP-06 |
| RF-06 | [PENDIENTE: P1] | [PENDIENTE: P1] | [PENDIENTE: P1] | CP-07, CP-39 |
| RF-07 | [PENDIENTE: P1] | [PENDIENTE: P1] | [PENDIENTE: P1] | CP-08, CP-39 |
| RF-08 | `Main/UI/ResultsOverlay` | `results_overlay.gd` `_on_changed` (:219); `round_flow.gd` `_enter_lobby` (:253) | PU-09, PU-10 | CP-09 |
| RF-09 | `OptionsScreen` (`Options`) dentro de cada menú | `options.gd` `_step` (:296), `_save_if_dirty` (:320); `Settings.set_value` | PU-11 | CP-10, CP-02 |
| RF-10 | `ControlsScreen` dentro de `Options` | `controls_screen.gd`; `KeyboardInputProvider.get_action_keys` (:82) | PU-12 | CP-11, CP-02 |
| RF-11 | [PENDIENTE: P2] | [PENDIENTE: P2] | [PENDIENTE: P2] | CP-12, CP-39 |
| RF-12 | `Main/UI/MainMenu`, `Main/UI/Lobby` | `main.gd` `start_from_args` (:194); `CmdArgs` | PU-13 | CP-13 |
| RF-13 | `Main/CombatAuthority` | `knockback.gd` `compute` (:45), `resolve` (:98); `combat_authority.gd` `_host_commit` (:713) | PU-14, PU-15, PU-16 | CP-14, CP-15 |
| RF-14 | `Main/MatchReferee`, `Main/SpawnManager` | `match_referee.gd` `_report_own_kos` (:201), `_host_ko` (:291), `_host_respawn_due` (:435); `match_rules.gd` `pick_farthest_spawn` (:101) | PU-17 a PU-23 | CP-16 |
| RF-15 | `Main/MatchReferee`, `Main/RoundFlow` | `match_rules.gd` `pick_time_winner` (:61); `match_referee.gd` `host_step` (:348); `CountdownOverlay` (`TEXT_ROUND_END`) | PU-24 a PU-27, PU-92 | CP-16, CP-09 |
| RF-16 | `Main/UI/Hud`; `Main/AbilityAuthority/AbilityCooldownView` | `hud.gd` `rebuild` (:330), `_on_percent_changed` (:408), `_on_stocks_changed` (:404); `ability_cooldown_view.gd` | PU-28 | CP-17, CP-24 |
| RF-17 | `Main/World/Players/P<id>_L<vida>` (`Stickman`) | `jump.gd` `update` (:30); `Locomotion` | PU-29, PU-30 | CP-18, CP-19, CP-20 |
| RF-18 | Igual | `jump.gd` `update` (:30); señal `Stickman.jumped(air)` | PU-31 | CP-19 |
| RF-19 | Igual | `attack_controller.gd` `update` (:104), `_pick` (:358) | PU-32, PU-33 | CP-21 |
| RF-20 | Igual (`ShieldView`) | `shield_controller.gd` `update` (:42); `Stickman.is_shield_blocking` (:531); `CombatAuthority._decide` (:833) | PU-34, PU-35 | CP-22 |
| RF-21 | `Main/InputRouter` | `input_router.gd`; `KeyboardInputProvider.poll` (:114); `GamepadInputProvider.poll` (:36) | PU-36 | CP-23 |
| RF-22 | `Main/AbilityAuthority` | `ability_dash.gd`; `ability_controller.gd` `_try_use` (:288); `AbilityAuthority.can_use_now` (:144) | PU-37, PU-38 | CP-24 |
| RF-23 | Igual | `ability_blink.gd` `prepare` (:44), `start` (:62); `Stickman.teleport` (:1398) | PU-39, PU-38 | CP-25 |
| RF-24 | Igual | `ability_stomp.gd` | PU-40, PU-38 | CP-26 |
| RF-25 | Igual | `ability_shockwave.gd` | PU-41, PU-38 | CP-27 |
| RF-26 | `P<id>_L<vida>` (11 `Segment`, 10 `PinJoint2D`) | `stickman.gd` `create` (:185); `StickmanBuilder.build_segments`, `build_joints` | PU-42 | CP-28 |
| RF-27 | `Main/WeaponAuthority`, `Main/World/Entities` | `weapon_authority.gd` `host_spawn_weapon` (:561), `request_pickup` (:664), `request_throw` (:645); `WeaponSpawner` | PU-43, PU-44, PU-45 | CP-29 |
| RF-28 | `Main/WeaponAuthority/ShotFx` | `weapon_authority.gd`; `Hitscan`; `data/weapons/*.tres` | PU-46 | CP-30 |
| RF-29 | `Main/WeaponAuthority` | `weapon_authority.gd` `host_can_use_attack` (:505); `WeaponData.melee_attack_id` | PU-47 | CP-31 |
| RF-30 | `Main/WeaponAuthority/ProjectileAuthority` | `ProjectileAuthority`; `Explosion` | PU-48 | CP-32 |
| RF-31 | `Main/WeaponAuthority/WeaponDirectorNode` | `weapon_director_node.gd` `host_attempt` (:125); `weapon_director.gd` `decide` (:166) | PU-49, PU-50 | CP-33 |
| RF-32 | `Main/World/LevelSlot/Level`; `src/levels/level_0N.tscn` | `level_loader.gd` `load_level` (:138), `make_level` (:99); `LevelBuilder.build`; `Level.validate` (:242) | PU-51, PU-05 | CP-34, CP-39 |
| RF-33 | `…/Level/Trap<n>`, `Main/TrapAuthority` | `trap.gd`; `trap_lava.gd`; `trap_saw.gd`; `trap_laser.gd`; `trap_crate.gd`; `CrateAuthority` | PU-52, PU-53, PU-54 | CP-35 |
| RF-34 | Igual | `mech_platform.gd`, `mech_conveyor.gd`, `mech_ghost.gd`, `mech_crusher.gd`, `mech_pillar.gd`, `mech_sweep_laser.gd`, `mech_pendulum.gd` | PU-55, PU-56, PU-57 | CP-36 |
| RF-35 | `src/levels/level_mech2.tscn`, `level_mech.tscn`, `level_test.tscn` | `mech_boxes.gd`, `mech_barrel.gd`, `mech_ice.gd`, `mech_chain.gd`, `mech_hang.gd`; `BoxAuthority`, `PropAuthority`; `LevelLoader.TEST_LEVELS` | PU-58 | CP-37, CP-36, CP-34 |
| RF-36 | `…/Level/Trap<n>` (guardián), `Main/TrapAuthority/PropAuthority` | `mech_boss.gd` `is_active_at` (:101), `is_stunned_at` (:46); `prop_authority.gd` `host_damage` (:257), `host_wake_bosses` (:293) | PU-59, PU-60, PU-61 | CP-38, CP-39 |
| RF-37 | `Main/MusicPlayer/Voice` | `music_player.gd` `track_for_phase` (:76); `MusicSynth` | PU-62 | CP-40, CP-39 |
| RF-38 | `Main/SfxPlayer/Voice0` … `Voice11` | `sfx_player.gd` `play` (:181); `HitFeel`; `SfxLibrary`, `SfxGuns`, `SfxTraps`, `AbilitySfx` | PU-63, PU-64 | CP-41, CP-39 |
| RF-39 | `Main/UI/IntroOverlay` | `arena_lobby.gd` `should_show_intro` (:429), `show_intro` (:440), `_on_intro_closed` (:450); `intro_overlay.gd` `skip` (:704) | PU-65, PU-66 | CP-42, CP-39 |
| RF-40 | `Main/UI/ResultsOverlay` (`CeremonySlot/Ceremony`); nodo `Crown` | `results_overlay.gd` `_start_ceremony` (:179); `match_referee.gd` `host_update_crown` (:496) | PU-67, PU-68 | CP-43, CP-09, CP-39 |
| RF-41 | `CrownLoop` (sala local); `Main/FxRig/Backdrop/ThemeStory` | `crown_loop.gd`; `theme_story.gd` | PU-69 | CP-44, CP-42 |
| RF-42 | `Main/UI/EndingOverlay`; `Main/ArenaLobby/LoreProgress` | `arena_lobby.gd` `show_ending` (:469), `_on_ending_crate` (:501); `LoreProgress` (señal `ending_due`) | PU-70, PU-66 | CP-45 |
| RF-43 | `user://settings.cfg` | `settings.gd` `boot` (:144), `save` (:176), `reread` (:162) | PU-71, PU-72, PU-11, PU-50, PU-66 | CP-46, CP-10 |
| RF-44 | `Main/ArenaLobby/LanDiscovery`, `Main/UI/JoinOverlay` | `arena_lobby.gd` `_host_from_box` (:1288), `_search_from_box` (:1259), `_on_join_ip_crate` (:1038); `NetManager.host` (:149), `join` (:166); `RagdollRelay` y `StickmanPuppet` (títeres de los jugadores de otro PC) | PU-73, PU-74 | CP-47, CP-48, CP-60 |
| RF-45 | `Main/ArenaLobby/EosRoom`, `Main/UI/CodeOverlay` | `arena_lobby.gd` `_on_internet_crate` (:1054); `EosRoom`, `EosService`, `EosTransport`; `NetManager.use_transport` (:183) | PU-75, PU-76 | CP-49 |
| RF-46 | `Main/ConnectionMarks` | `net_manager.gd` `leave` (:191); `SilenceWatch`; `arena_lobby.gd` `_on_session_ended` (:672) | PU-77, PU-78, PU-79 | CP-50 |
| RF-47 | `Main/InputRouter`, `Main/DeviceJoin`; `project.godot` `[input]` | `input_router.gd` `bind_device` (:109); `KeyboardInputProvider.get_action_keys` (:82), `poll` (:114); `GamepadInputProvider`; `PadCalibration`; `DeviceJoin` (mando desconectado) | PU-80 a PU-83, PU-91 | CP-51, CP-52 |
| RF-48 | `Main/UI/AnalysisPanel`, `Main/DecisionTracker`, `Main/UI/ResultsOverlay` | `analysis_panel.gd`; `debug_input.gd` (`KEY_ANALYSIS`); `decision_tracker.gd` `get_results_line` (:208) | PU-84, PU-90 | CP-53 |
| RF-49 | `Main/UI/DebugOverlay`, `Main/UI/NetDebugOverlay` | `debug_overlay.gd` (`PLAYER_HELP`); `net_debug_overlay.gd`; `DebugInput.test_tools_enabled` | — | CP-54 |
| RF-50 | `Main/CameraRig`, `Main/FxRig`, `Main/HitFeel`; autoload `GameFeel` | `camera_rig.gd`; `hit_feel.gd`; `game_feel.gd` | PU-85, PU-86, PU-87 | CP-55 |

## 5. Requisitos no funcionales (RNF, ISO/IEC 25010:2023)

Equipo de referencia para todas las mediciones: [PENDIENTE: procesador, memoria, gráfica y versión de Windows; el repo
solo nombra un Ryzen 7 7800X3D, una RTX 5070 Ti y una RTX 4050 de portátil en sitios distintos (`04` §7.3)].

| ID | Característica | Descripción | Métrica | Umbral | Método y entorno | Prioridad | Origen |
|---|---|---|---|---|---|---|---|
| RNF-01 | Eficiencia de desempeño (comportamiento temporal) | El juego debe mantener una tasa de cuadros fluida en el nivel completo con 4 jugadores | FPS del monitor `FPS` (Debugger > Monitors) | Promedio ≥ 60 y mínimo ≥ 30 | CP-57: nivel 160 con 4 jugadores, 3 repeticiones de 60 s, en el build v1.0.0 y en el equipo de referencia [PENDIENTE: medición]. Antecedente (no es FPS del Debugger): `sc_fx_showcase` semilla 30, solo con ventana y fuera del gate, exige frame p95 < 8,3 ms (`sc_fx_showcase.gd:81-82`) y midió p95 1,914 ms (media 1,223) en una RTX 5070 Ti con otros Godot abiertos (`docs/TUNING.md:1301-1305`) | Must | Guía 10.3 y nota de la Tabla 4 |
| RNF-02 | Eficiencia de desempeño (utilización de recursos) | La física de 4 stickmen y 12 cuerpos sueltos cabe de sobra en el tick de 8,33 ms (120 Hz) | Media y p99 de ms por tick de física | Media ≤ 1,5 ms; p99 ≤ 4,0 ms; articulaciones ≤ 6 px | CP-56: escenario `perf4` (M1, headless con `--fixed-fps 120`, 3600 ticks, corre solo), proyecto en Godot 4.7.2 en el equipo de referencia sin otra carga (`tools/run_scene.ps1:35`; `tools/gate.ps1:653`) | Must | `src/debug/scenarios/sc_perf4.gd:9-16`; `project.godot:157` |
| RNF-03 | Eficiencia de desempeño (comportamiento temporal) | Cambiar de nivel es casi instantáneo | ms de carga de un nivel | ≤ 50 ms en local; ≤ 500 ms sincronizada en red | CP-34 (`levels_all`, `maps_smoke`, M1 headless) y CP-05 (`match_flow`, M1 y M2 con dos procesos en 127.0.0.1), proyecto en Godot 4.7.2 en el equipo de referencia (`tools/run_scene.ps1:35`; `tools/gate.ps1:352`) | Should | `sc_levels_all.gd:42`; `sc_maps_smoke.gd:63`; `sc_match_flow.gd:45` |
| RNF-04 | Capacidad de interacción (capacidad de aprendizaje y operabilidad) | Un jugador nuevo completa una partida local sin ayuda: unirse, jugar y volver a la sala | Tasa de éxito por tarea; puntuación SUS | ≥ 80 % de testers sin ayuda del observador; SUS medio ≥ 68 | CP-59: playtesting con ≥ 5 testers externos sobre el build v1.0.0 en el equipo de referencia, con protocolo y cuestionario SUS [PENDIENTE] | Must | Guía 10.3 y 13.5 |
| RNF-05 | Capacidad de interacción (accesibilidad y legibilidad) | Los colores de jugador y los textos se distinguen del fondo | Razón de contraste de luminancia (WCAG) | ≥ 3:1 (`MIN_CONTRAST = 3.0`) | PU-88 y `test_ui_theme.gd::test_text_contrasts_with_what_is_behind` (GUT headless con `tools\run_tests.ps1`; cálculo sobre los colores del código, no depende del monitor) | Should | `src/fx/backdrop_design.gd:15-26` |
| RNF-06 | Capacidad de interacción (accesibilidad y protección frente a errores) | Todos los menús se manejan solo con mando y los ajustes de sonido, sacudida y zona muerta se pueden cambiar; salir pide confirmación | Pantallas que se recorren sin teclado; ajustes disponibles | 100 % de las pantallas; 3 volúmenes de 0 a 100 en pasos de 5 | CP-02: escenario `ui_cycle` (M1 headless, solo con mando simulado); revisión de `Options` en el build v1.0.0 [PENDIENTE] | Should | `sc_ui_cycle.gd:1-12`; `src/ui/options.gd:32-51` |
| RNF-07 | Flexibilidad (adaptabilidad e instalabilidad) | El build se ejecuta en Windows 10 y 11 x86_64 descomprimiendo el zip, sin instalar nada | Arranques que llegan a la sala | 100 % en al menos 2 PCs (Windows 10 y Windows 11) | CP-58: `tools\smoke_build.ps1` sobre el zip exportado y arranque con ventana en un PC con Windows 10 y otro con Windows 11, sin Godot instalado [PENDIENTE] | Must | `export_presets.cfg` (`Windows Desktop`, `x86_64`, `d3d12`); C3 (`docs/DECISIONS.md:5-14`) |
| RNF-08 | Mantenibilidad (capacidad de análisis) | Todos los scripts usan tipado estático; `untyped_declaration` y `unsafe_*` son errores | Errores del analizador | 0 | PU-89 (`test_scripts_compile.gd`) y CP-61 (paso `import` del gate), con el Godot 4.7.2 de `.tools` por línea de comandos en el PC de desarrollo (`VERSIONS.md:7-8`) | Must | `project.godot:29-34`; `CLAUDE.md:46-47` |
| RNF-09 | Mantenibilidad (modularidad) | El código cumple las reglas de arquitectura R1-R9 y el formato del formateador | Violaciones de lint; archivos sin formatear | 0 y 0 | CP-61: `tools\check_rules.ps1` y `tools\fmt.ps1` (GDScript-formatter 0.27.0) dentro del gate, en el PC de desarrollo | Must | `tools/check_rules.ps1:9-28`; `VERSIONS.md:10` |
| RNF-10 | Mantenibilidad (capacidad de prueba) | Cada commit pasa todas las pruebas automáticas | % de pruebas GUT aprobadas; corridas M1 y pares M2 en verde | 100 % (hoy 1968/1968); M1 262/262; M2 176/176 con ≤ 2 intermitentes (ADR-007) | CP-61: `tools\gate.ps1` completo (GUT y M1 headless; M2 en tiempo real con procesos en 127.0.0.1, uno a uno y con la máquina en silencio) en el PC de desarrollo | Must | `CLAUDE.md:31-32`; `tools/gate.ps1:3-29`, `:43`, `:53` |
| RNF-11 | Fiabilidad (tolerancia a fallos) | Un PC que deja de responder se detecta a tiempo | ms hasta marcar y hasta dar por caído | Marca "sin señal" a 2000 ms; caída a 4000 ms; KO por silencio a 3000 ms | PU-77 (GUT headless); CP-50: escenario `net_drop` (M2 `client_killed`, `host_killed`, procesos en 127.0.0.1) | Should | `src/net/silence_watch.gd:17-20`; ADR-006 |
| RNF-12 | Eficiencia de desempeño (comportamiento temporal en red) | El títere de un jugador remoto sigue al jugador real | Error de posición (media, p95) y retraso | Media ≤ 2 px, p95 ≤ 6 px, retraso ≤ 150 ms; con 50 ± 10 ms y 3 % de pérdida ≤ 4 px y ≤ 15 px | CP-60: escenario `net_sync` (M2, dos o tres procesos en 127.0.0.1; mala red simulada con `--net-sim=50,10,3`) | Should | `tools/run_net_pair.ps1:21-31` |
| RNF-13 | Compatibilidad (interoperabilidad) | Solo juegan juntas builds con el mismo protocolo | Sesiones aceptadas con `Protocol.VERSION` distinto | 0 (se rechazan con `version_mismatch`) | CP-50: escenario `net_smoke` caso `version_mismatch` (M2, procesos en 127.0.0.1); CP-48: `arena_search` caso `version`; PU-79 (GUT headless) | Should | `src/autoload/net_manager.gd:586-598`; `protocol.gd:10` |
| RNF-14 | Seguridad (integridad) | El anfitrión valida cada golpe, KO, habilidad y arma antes de aplicarlo | Peticiones inválidas aceptadas | 0 (descartadas con su motivo `Discard` o `Denial`) | PU-33, PU-38 (GUT headless); CP-15: escenario `hit_pipeline` (M2 `forge_late`, procesos en 127.0.0.1) | Should | `src/combat/combat_authority.gd:46-78`; `ability_authority.gd:30-46` |
| RNF-15 | Seguridad (confidencialidad) | Las credenciales de EOS no están en el repositorio | Archivos de credenciales versionados | 0 (`/data/eos/credentials.cfg` en `.gitignore`) | CP-62: `git ls-files` y revisión del `.gitignore` sobre el clon del repositorio. Nota: van dentro del `.pck` y se pueden extraer (DT-07, ADR-008) | Must | `.gitignore:18-19`; `src/net/transports/eos_service.gd:12-14` |
| RNF-16 | Fiabilidad (capacidad de recuperación) | Un archivo de ajustes ausente, vacío, enorme o roto no impide arrancar | Arranques con error | 0; se usan los valores por defecto | PU-72 y el resto de `test_settings.gd` (GUT headless con `tools\run_tests.ps1`) | Should | `src/core/settings.gd:358-446` |

### 5.1 Prueba de cada RNF (para la matriz de trazabilidad)

| RNF | PU | CP |
|---|---|---|
| RNF-01 | — | CP-57 |
| RNF-02 | — | CP-56 |
| RNF-03 | — | CP-34, CP-05 |
| RNF-04 | — | CP-59 |
| RNF-05 | PU-88 | — |
| RNF-06 | — | CP-02 |
| RNF-07 | — | CP-58 |
| RNF-08 | PU-89 | CP-61 |
| RNF-09 | — | CP-61 |
| RNF-10 | — | CP-61 |
| RNF-11 | PU-77 | CP-50 |
| RNF-12 | — | CP-60 |
| RNF-13 | PU-79 | CP-50, CP-48 |
| RNF-14 | PU-33, PU-38 | CP-15 |
| RNF-15 | — | CP-62 |
| RNF-16 | PU-72 | — |

## 6. Reglas de negocio (RN)

| ID | Regla | Ejemplo verificable | Requisitos |
|---|---|---|---|
| RN-01 | Cada jugador empieza la ronda con 3 vidas (`DEFAULT_STOCKS`); cada KO quita exactamente una y nunca baja de 0; sin vidas queda eliminado hasta la ronda siguiente (`match_rules.gd:8`, `:14`) | Tras 3 KO el panel del jugador dice `ELIMINADO` y no reaparece | RF-14, RF-15, RF-16 |
| RN-02 | El % empieza en 0 en cada vida, suma el daño de cada golpe confirmado (en décimas) y no pasa de 999,9 % (`match_state.gd:10-14`; `protocol.gd:40-42`) | 5 jabs de 5 % = 25,0 %; tras reaparecer, 0 % | RF-13, RF-14 |
| RN-03 | Knockback KB = ((p/10 + p·d/20) · 200/(w+100) · 1,4 + 18) · kbg/100 + bkb, con p = % tras el golpe, d = daño, w = 100; velocidad = min(KB · 3,9 · √(g/980), 2600) px/s; aturdimiento = KB · 0,4/60 s acotado entre 0,1 y 1,2; con KB < 30 solo hay flinch (`knockback.gd:5-16`) | Jab a 0 %: KB 28,2, flinch; golpe fuerte a 0 %: KB 61,7, 240 px/s y 0,41 s de aturdimiento (calculado con la fórmula, `01` §4.3) | RF-13, RF-19 |
| RN-04 | Un jugador pierde una vida cuando el centro de su cadera sale de la zona de muerte (`Level.blast_rect`, por defecto `Rect2(-1260, -1000, 2520, 1680)`); el anfitrión también da KO si lo ve fuera 1000 ms sin aviso o sin datos 3000 ms (`level.gd:66-67`; `match_rules.gd:19-22`) | Lanzar a un rival por el borde: pierde la vida en cuanto su cadera cruza el borde de la zona | RF-14, RF-46 |
| RN-05 | Se reaparece a los 1500 ms en el punto de aparición más alejado de los demás, con 0 % y 2000 ms de invencibilidad en los que el anfitrión descarta los golpes (`match_rules.gd:16-18`, `:101-119`) | Golpear a un jugador recién aparecido antes de 2 s no le suma % | RF-14 |
| RN-06 | La ronda acaba cuando queda un solo jugador con vidas, si empezó con dos o más; tras 700 ms gana ese (`match_rules.gd:9`, `:25-26`, `:45-58`) | Con 3 jugadores, cuando el segundo pierde su última vida, el que queda es `GANADOR` | RF-15, RF-08 |
| RN-07 | Con límite de 300 s, a las 0:00 gana quien tenga más vidas; a igualdad, quien tenga menos %; si empatan en las dos, `EMPATE` (`match_rules.gd:15`, `:61-89`) | 2 jugadores con 2 vidas, 40 % y 60 % al acabar el tiempo: gana el de 40 % | RF-15, RF-08 |
| RN-08 | El KO se acredita al último atacante que confirmó un golpe a esa vida en los 5000 ms anteriores; nunca a sí mismo (`match_rules.gd:23-24`, `:122-130`) | Golpe recibido a los 0 s y caída sola a los 6 s: el KO no tiene atacante | RF-14, RF-48 |
| RN-09 | Para empezar hacen falta al menos 2 jugadores; caben 4 por sesión y 2 de teclado por PC; nadie entra a mitad de partida (`round_flow.gd:40`, `:296-303`; `protocol.gd:23`; `input_router.gd:11-13`) | Un quinto dispositivo es rechazado; un cliente que intenta entrar durante `PLAYING` vuelve a su sala con el motivo | RF-01, RF-04, RF-44, RF-46 |
| RN-10 | Los colores son únicos en la sesión (0 amarillo, 1 rojo, 2 verde, 3 azul) y el color decide la habilidad (`player_registry.gd:7-9`, `:27-33`; `ability_db.gd:20-21`) | Con los 4 colores ocupados, golpear `COLOR` muestra `NO HAY OTRO LIBRE`; el jugador rojo tiene `Embestida` | RF-03, RF-22, RF-23, RF-24, RF-25 |
| RN-11 | Las habilidades solo se usan en `PLAYING` y con el enfriamiento cumplido (Blink 720, Embestida 600, Pisoton 840 y Onda de choque 960 ticks); el anfitrión deniega un uso adelantado (`ability_authority.gd:144-145`, `:338-370`) | Embestida a los 0 s y otra vez a los 3 s: la segunda no ocurre | RF-22, RF-23, RF-24, RF-25 |
| RN-12 | Las armas solo caen en `PLAYING`: la primera a los 8000 ms y luego cada 8000-12000 ms, con 3 sueltas como máximo; se recoge al tocarla sin llevar otra (gana la primera petición válida); al perder la vida se suelta; sin munición solo se puede lanzar (`weapon_spawner.gd:1-22`; `weapon_authority.gd:16-48`, `:140`) | Dos jugadores tocan la misma arma a la vez: solo el primero la lleva | RF-27, RF-28, RF-29, RF-30 |
| RN-13 | El director de armas solo decide en el anfitrión, por defecto con el criterio de Bayes (`weapon_director = 1`), y no cambia los tiempos de caída (`settings.gd:96-101`; `docs/DECISIONES.md:220-230`) | En el anfitrión, cambiar el modo en Opciones cambia la decisión de la página 5 del panel F2; el selector de un cliente no cuenta | RF-31, RF-09 |
| RN-14 | El escudo tarda 2 ticks en proteger, dura como mucho 120 ticks, deja 120 de enfriamiento y cubre 100° a cada lado de donde apunta; un golpe bloqueado no cambia el % y deja al atacante 60 ticks sin atacar; un disparo bloqueado se devuelve (`data/shield.tres`; `shield_data.gd:17-29`) | Jab de frente al escudo: 0 % y el atacante no puede atacar durante 0,5 s | RF-20 |
| RN-15 | Los guardianes tienen aguante 60; solo se lo quitan los golpes de 8 o más de daño (el jab no), las balas y las explosiones (×2); a 0 quedan mareados 3000 ms sin atacar y vuelven a 60; no tienen vida ni se les mata (`mech_guardian.gd:13-17`; `mech_boss.gd:3-13`) | Con el golpe fuerte (13): 60 → 47 → 34 → 21 → 8 → 0 en cinco golpes; diez jabs no le quitan nada | RF-36 |
| RN-16 | Una trampa nunca mata por sí sola: suma % y lanza como un golpe sin atacante; no daña al mismo jugador antes de su `cooldown_ticks`; su aturdimiento se topa en 36 ticks (`trap.gd:3-4`, `:20-31`) | Lava: 12 % por toque y lanzamiento recto hacia arriba; tres rebotes suman 36,0 % sin perder la vida | RF-33, RF-34 |
| RN-17 | Solo hay pausa en partida local; en red nunca hay pausa ni migración de anfitrión (`docs/PLAN.md:329`; D11 en `docs/DECISIONS.md:30`) | [PENDIENTE: P1] En red, Esc abre el menú y la partida sigue | RF-05, RF-06, RF-07 |
| RN-18 | El final oculto se desbloquea con 10 victorias de jugadores de este PC (en red, solo si ganó uno de aquí); una partida cerrada a mano o un empate no cuentan (`lore_progress.gd:3-9`, `:13`, `:46-59`) | Con `wins = 9`, una victoria local más lo muestra al volver a la sala | RF-42 |
| RN-19 | La corona la lleva el ganador de la partida anterior; si nadie ganó, nadie la lleva; si su dueño se va, se queda sin dueño (`match_state.gd:24-26`; `match_referee.gd:496-501`) | Tras un `EMPATE` nadie lleva la corona en la sala | RF-40 |
| RN-20 | En la sala los golpes también suben el %; con 2 o más jugadores, el primero que llega a 50 % queda eliminado y a los 500 ms empieza la partida con todos a 0 % (`arena_lobby.gd:12-18`, `:96-98`, `:273`) | Pegar a un amigo hasta 50 %: sale `EMPIEZA LA PARTIDA` y en la ronda todos empiezan en 0 % | RF-04 |

## 7. Historias de usuario (HU)

Estimación **retrospectiva**: el repo no tiene historias ni puntos (`05` §3.2); las historias se escribieron después a
partir de los commits y los puntos (serie de Fibonacci 1, 2, 3, 5, 8, 13, por complejidad relativa) son una propuesta
de este registro [PENDIENTE: el equipo las confirma, p. ej. con planning poker]. La iteración es la del commit que
terminó la funcionalidad. Los criterios Dado / Cuando / Entonces de cada HU se escriben a partir del criterio de
aceptación de sus RF.

| ID | Historia | Puntos | Prioridad | Iteración (terminada) | Evidencia (commit, fecha) | RF |
|---|---|---|---|---|---|---|
| HU-01 | Como jugador, quiero unirme a la sala moviéndome o pulsando un botón de mi dispositivo, para empezar a jugar sin pasar por menús. | 8 | Must | I1 | `20919de`, 2026-10-08 | RF-01 |
| HU-02 | Como jugador, quiero abrir el menú de la sala con Esc o Start, para ir a Opciones, salir de la sala o cerrar el juego. | 3 | Must | I1 | `20919de`, 2026-10-08 | RF-02 |
| HU-03 | Como anfitrión, quiero elegir color y nivel golpeando las cajas de la sala, para variar la partida. | 5 | Should | I2 | `20919de` (cajas), `050c4b6` (catálogo y rotación), 2026-10-14 | RF-03 |
| HU-04 | Como jugador, quiero empezar la partida eliminando a un amigo en la sala, para entrar en juego sin pantallas intermedias. | 5 | Must | I1 | `edb2c1c` (fases), 2026-10-07; `20919de`, 2026-10-08 | RF-04 |
| HU-05 | Como jugador, quiero un menú dentro de la partida, para cambiar opciones o volver al lobby. | 3 | Must | I1 | `ca03e4c`, 2026-10-07 | RF-05 |
| HU-06 | Como jugador local, quiero pausar la partida, para atender algo sin perder la ronda. | 5 | Must | I4 (pendiente) | [PENDIENTE: P1] | RF-06 |
| HU-07 | Como jugador local, quiero reiniciar la ronda desde el menú, para empezar de nuevo sin volver a la sala. | 3 | Must | I4 (pendiente) | [PENDIENTE: P1] | RF-07 |
| HU-08 | Como jugador, quiero ver al ganador o el empate al final, para saber cómo acabó la partida. | 3 | Must | I1 | `2492a21`, 2026-10-08 | RF-08, RF-15 |
| HU-09 | Como jugador, quiero ajustar volumen, pantalla y ayudas y que se guarden, para jugar a mi gusto cada vez. | 5 | Must | I1 | `157ad58`, 2026-10-07; nombre `2492a21` y calibración `0537b38`, 2026-10-08 | RF-09, RF-43 |
| HU-10 | Como jugador nuevo, quiero consultar los controles, para saber qué hace cada tecla. | 2 | Should | I1 | `968cfb1`, 2026-10-08 (P3 la cambia en I4) | RF-10 |
| HU-11 | Como jugador, quiero ver los créditos con sus licencias, para saber de quién es lo que usa el juego. | 3 | Must | I4 (pendiente) | [PENDIENTE: P2] | RF-11 |
| HU-12 | Como jugador, quiero que mi % suba con cada golpe y que con más % salga más lejos, para que la partida tenga tensión. | 8 | Must | I1 | `9472dec`, `b33791e`, 2026-10-07 | RF-13 |
| HU-13 | Como jugador, quiero tener 3 vidas y reaparecer protegido tras caer, para seguir jugando después de un KO. | 5 | Must | I1 | `2492a21`, 2026-10-08 | RF-14 |
| HU-14 | Como jugador, quiero ganar al quedar el último en pie o por tiempo, para tener un objetivo claro. | 3 | Must | I1 | `2492a21`, 2026-10-08 | RF-15 |
| HU-15 | Como jugador, quiero ver el % y las vidas de todos en el HUD, para decidir cómo jugar. | 5 | Must | I1 | `2492a21`; línea de habilidad `deff375`, 2026-10-08 | RF-16 |
| HU-16 | Como jugador, quiero correr, saltar con margen y bajar de las plataformas, para moverme con precisión. | 5 | Must | I1 | `42e9f7e`, `fd77c27`, 2026-10-07; `762bd95`, 2026-10-08 | RF-17 |
| HU-17 | Como jugador, quiero un doble salto, para volver al escenario después de salir lanzado. | 2 | Must | I1 | `fd77c27`, 2026-10-07 | RF-18 |
| HU-18 | Como jugador, quiero cargar un golpe fuerte manteniendo el botón, para arriesgar más a cambio de lanzar más lejos. | 5 | Must | I1 | `6424e8c`, 2026-10-07 | RF-19 |
| HU-19 | Como jugador, quiero bloquear con un escudo, para defenderme y devolver disparos. | 5 | Should | I1 | `968cfb1`, 2026-10-08 | RF-20 |
| HU-20 | Como jugador de teclado 1, quiero apuntar con el ratón, para dirigir golpes, escudo y disparos. | 3 | Should | I1 | `968cfb1`, 2026-10-08 | RF-21 |
| HU-21 | Como jugador rojo, quiero embestir hacia delante, para alcanzar al rival y empujarlo. | 5 | Must | I1 | `7db44a8`, 2026-10-08 | RF-22 |
| HU-22 | Como jugador amarillo, quiero teletransportarme, para esquivar y recolocarme. | 5 | Should | I1 | `bbd11d5`, 2026-10-08 | RF-23 |
| HU-23 | Como jugador verde, quiero un pisotón desde el aire, para golpear a quien está debajo. | 5 | Should | I1 | `1113c47`, 2026-10-08 | RF-24 |
| HU-24 | Como jugador azul, quiero una onda de choque, para alejar a los rivales. | 3 | Should | I1 | `034c83c`, 2026-10-08 | RF-25 |
| HU-25 | Como jugador, quiero que mi stickman se mueva y caiga como un muñeco físico, para que cada golpe se vea distinto. | 13 | Must | I1 | `ec953b5`, `1834c5c`, `4b064fa`, `1ff3203`, 2026-10-07; `40118ca`, 2026-10-08 | RF-26 |
| HU-26 | Como jugador, quiero que caigan armas que pueda recoger y lanzar, para cambiar el ritmo de la pelea. | 8 | Must | I2 | `b532b2b`, 2026-10-13 | RF-27 |
| HU-27 | Como jugador, quiero armas de fuego distintas, para elegir cómo atacar de lejos. | 8 | Should | I2 | `b532b2b`, 2026-10-13; `153131a`, 2026-10-14 | RF-28 |
| HU-28 | Como jugador, quiero espada y lanza, para pelear cuerpo a cuerpo con más alcance. | 3 | Should | I2 | `b532b2b`, 2026-10-13; `8a6f5a0`, 2026-10-14 | RF-29 |
| HU-29 | Como jugador, quiero lanzacohetes, granadas y propulsor, para golpear por área. | 5 | Should | I2 | `4390012`, 2026-10-14 | RF-30 |
| HU-30 | Como anfitrión, quiero elegir con qué criterio decide el juego qué arma cae, para ver la teoría de decisiones en la partida. | 8 | Should | I2 | `92837cc`, 2026-10-14 | RF-31, RF-09 |
| HU-31 | Como jugador, quiero muchos mapas por temas y una rotación, para no jugar siempre en el mismo. | 8 | Must | I2 | `050c4b6`, `cfada0c`, `ad8379b`, 2026-10-14 | RF-32 |
| HU-32 | Como jugador, quiero trampas en los niveles, para tener obstáculos que evitar. | 5 | Must | I2 | `63a3a3f`, `ecb2eaf`, `9aee1c1`, `35d5c5a`, `916f900`, 2026-10-13 | RF-33 |
| HU-33 | Como jugador, quiero plataformas que se mueven y otras mecánicas, para que cada mapa se juegue distinto. | 8 | Should | I2 | `291d785`, 2026-10-14 | RF-34 |
| HU-34 | Como desarrollador, quiero cajas, barriles, hielo y cadenas en un nivel de prueba, para probar la física antes de ponerlas en los mapas. | 5 | Could | I2 | `5b69fdd`, `057ca91`, `19b0aa4`, 2026-10-15; `9e07bd7`, 2026-10-16 | RF-35 |
| HU-35 | Como jugador, quiero enfrentarme a guardianes con un patrón que se aprende, para tener un enemigo además de los rivales. | 13 | Must | I3 | `14cd0b8`, `4043c66`, `900bc8a`, 2026-10-20 | RF-36 |
| HU-36 | Como jugador, quiero música en la sala y en la ronda, para que el juego tenga ambiente. | 3 | Must | I2 | `25d1760`, 2026-10-12 | RF-37 |
| HU-37 | Como jugador, quiero un sonido para cada acción, para saber qué pasó sin mirar. | 8 | Must | I2 | `157ad58`, 2026-10-07; `6b2968b`, `0103447`, `a40be12`, 2026-10-14 | RF-38 |
| HU-38 | Como jugador nuevo, quiero una introducción que muestre por qué se pelea, para entender la historia sin texto. | 8 | Must | I3 | `b9f5cc8`, 2026-10-19; rehecha en `7000834`, 2026-10-21 | RF-39 |
| HU-39 | Como ganador, quiero una ceremonia con la corona, para cerrar la partida. | 3 | Must | I3 | `e3d1605`, 2026-10-19 | RF-40 |
| HU-40 | Como jugador, quiero ver el viaje de la corona en la sala y en los fondos, para seguir la historia mientras juego. | 3 | Should | I3 | `b9f5cc8`, `eb3d160`, 2026-10-19 | RF-41 |
| HU-41 | Como jugador veterano, quiero un final oculto tras muchas victorias, para tener una recompensa. | 3 | Could | I3 | `352e5cf`, 2026-10-19 | RF-42 |
| HU-42 | Como jugador, quiero crear o buscar una partida en mi red local o unirme por IP, para jugar con amigos en otros PCs. | 8 | Should | I3 | `20919de`, 2026-10-08; correcciones `c09ad33`, 2026-10-17, y `4ee6ef5`, 2026-10-18 | RF-44 |
| HU-43 | Como jugador, quiero jugar por internet con un código de sala, para jugar con amigos fuera de mi red. | 13 | Should | I3 | `fcc4f63`, `050a679`, 2026-10-18; `30a1ed5`, `a4be7e9`, 2026-10-19 | RF-45 |
| HU-44 | Como jugador en red, quiero volver a mi sala con un aviso si se corta la partida, para saber qué pasó. | 3 | Should | I1 | `89f4652`, 2026-10-07; motivos en la sala `20919de`, 2026-10-08 | RF-46 |
| HU-45 | Como jugador, quiero jugar con dos teclados y mandos en el mismo PC, para jugar hasta cuatro en local. | 5 | Must | I1 | `5ca950d`, `cfb408f`, 2026-10-07; `0537b38`, 2026-10-08 | RF-47 |
| HU-46 | Como mantenedor del juego, quiero que las teclas estén en el Input Map, para verlas y cambiarlas desde Project Settings. | 3 | Must | I4 (en curso) | P3 sin commit (`project.godot:45-138`) | RF-47, RF-10 |
| HU-47 | Como estudiante de Teoría de Decisiones, quiero ver en el panel F2 el análisis de la partida, para relacionar el juego con la teoría. | 13 | Should | I2 | `c1790af` … `63b1358`, 2026-10-13 | RF-48 |
| HU-48 | Como jugador, quiero ver la ayuda de controles y los datos de red en pantalla, para orientarme y entender la conexión. | 2 | Could | I3 | `c7e9515`, `6ae891c`, 2026-10-07; teclas de prueba fuera del exportado `cc0e5b3`, 2026-10-20 | RF-49 |
| HU-49 | Como jugador, quiero que la cámara siga a todos y que los golpes se sientan, para entender la pelea. | 5 | Should | I2 | `3b53864`, 2026-10-07; `d88b2ea`, 2026-10-08; `f9057a5`, 2026-10-12 | RF-50 |
| HU-50 | Como jugador o probador, quiero arrancar con argumentos (`--quick`, `--host`, `--join`, `--level`), para ir directo a una partida. | 2 | Could | I1 | `89f4652`, 2026-10-07 | RF-12 |

Velocidad por iteración (puntos terminados, estimación retrospectiva): I1 = 111 (24 HU), I2 = 92 (14 HU), I3 = 53
(8 HU), I4 = 0 de 14 comprometidos hasta el 2026-10-23. Total del backlog: 270 puntos.

## 8. Casos de uso (CU)

Actores: Jugador (local), Jugador remoto, Anfitrión (el PC que hace de host; en local, el propio PC), Epic Online
Services, Sistema de archivos (`user://`).

| ID | Nombre | Actor principal | Actores secundarios | RF | RN | Relación UML | Escenas y scripts que lo implementan | Estado |
|---|---|---|---|---|---|---|---|---|
| CU-01 | Jugar una partida local completa (flujo de pantallas) | Jugador | Otros jugadores locales; Anfitrión | RF-01, RF-04, RF-08, RF-13 a RF-16 | RN-01, RN-06, RN-07, RN-20 | Lo extienden CU-02, CU-03, CU-07, CU-08 y CU-09 | `main.tscn`; `ArenaLobby`, `RoundFlow`, `MatchReferee`, `Hud`, `ResultsOverlay` | Implementado |
| CU-02 | Ejecutar un movimiento especial: Embestida | Jugador (rojo) | Anfitrión (valida el uso) | RF-22, RF-47 | RN-10, RN-11 | «extend» CU-01 | `AbilityController._try_use`, `AbilityDash`, `AbilityAuthority` (`_find_denial`), `CombatAuthority` | Implementado |
| CU-03 | Cargar y soltar un golpe fuerte | Jugador | Jugador víctima; Anfitrión | RF-19, RF-13 | RN-02, RN-03 | «extend» CU-01 | `AttackController.update`, `Hitbox`, `CombatAuthority`, `Knockback.compute`, `MatchState`, `Hud` | Implementado |
| CU-04 | Cambiar y guardar una opción (persistencia) | Jugador | Sistema de archivos (`user://settings.cfg`) | RF-09, RF-43 | — | «include» desde CU-01 y CU-11 a través de los menús | `MatchMenu` o `LobbyMenu`, `Options._step`, `Settings.set_value`, `Settings.save` | Implementado |
| CU-05 | Crear una partida en red local y unirse | Jugador anfitrión | Jugador remoto | RF-44, RF-46 | RN-09 | «include» CU-01 (la partida que se juega) | `ArenaLobby._host_from_box`, `_search_from_box`, `_on_join_ip_crate`; `JoinOverlay`; `LanDiscovery`; `NetManager.host` / `join` | Implementado |
| CU-06 | Jugar por internet con código de sala | Jugador | Epic Online Services; Jugador remoto | RF-45 | RN-09 | «include» CU-01 | `ArenaLobby._on_internet_crate`, `CodeOverlay`, `EosRoom`, `EosService`, `EosTransport`, `NetManager.use_transport` | Implementado |
| CU-07 | Recoger, usar y lanzar un arma | Jugador | Anfitrión (`WeaponDirectorNode`) | RF-27 a RF-31 | RN-12, RN-13 | «extend» CU-01 | `WeaponAuthority.request_pickup`, `request_throw`, `host_spawn_weapon`; `WeaponDirectorNode.host_attempt` | Implementado |
| CU-08 | Enfrentar al guardián en el nivel 160 | Jugador | Guardián (`BossDoorkeeper`); Anfitrión | RF-36, RF-32 | RN-15 | «extend» CU-01 | `data/maps/boss/la_puerta_del_castillo.tres`; `MechBoss`, `BossDoorkeeper`, `PropAuthority.host_damage`, `host_wake_bosses` | Implementado |
| CU-09 | Pausar y reiniciar la ronda (partida local) | Jugador | — | RF-06, RF-07, RF-05 | RN-17 | «extend» CU-01 | [PENDIENTE: P1] | Pendiente P1 |
| CU-10 | Consultar los créditos | Jugador | — | RF-11 | — | «include» desde el menú principal (RF-02) | [PENDIENTE: P2] | Pendiente P2 |
| CU-11 | Consultar el panel de análisis F2 | Jugador | — | RF-48, RF-31 | RN-13 | Independiente (vale en cualquier pantalla) | `AnalysisPanel`, `DecisionTracker`, `DebugInput` (`KEY_ANALYSIS`) | Implementado |

Para la guía (10.6): el movimiento especial es CU-02 (y CU-03), la persistencia CU-04, el flujo de pantallas CU-01 y la
red CU-05 y CU-06.

## 9. Pruebas unitarias (PU)

Todas existen: se comprobó cada `func` con `grep -n "^func <nombre>(" tests/unit/<archivo>` el 2026-10-23 (la línea es
la de la `func`); la revisión del mismo día volvió a comprobar las 92 (archivo, función y línea) y que todas salvo PU-80 y
PU-81 están ya en los commits `7000834` y `76e0963` (`git show <commit>:tests/unit/<archivo>`). GUT 9.7.1, archivos en `tests/unit/`, se lanzan con `tools\run_tests.ps1` (`04` §1.1). Estado:
"Pasa (gate `7000834`)" = pasó en el último gate completo en verde (`gut 1961/1961`, 2026-10-21); las de P3 están sin
commit y pasaron en `.out/gut.xml` (2026-10-23 13:16, `tests="1968" failures="0"`) dentro de un gate que falló en
`perf4`. [PENDIENTE: ejecutar sobre el tag `v1.0.0`, guardar el XML y una captura en `docs/`].

| ID | Archivo::función (línea) | Qué verifica | RF / RN / RNF | Estado |
|---|---|---|---|---|
| PU-01 | `test_arena_lobby.gd::test_any_game_key_joins_its_half_of_the_keyboard` (:108) | En la sala, cualquier tecla de juego une al jugador de su mitad del teclado | RF-01 | Pasa (gate `7000834`) |
| PU-02 | `test_arena_lobby.gd::test_leaving_needs_the_button_held` (:178) | Salir de la sala exige mantener el botón | RF-01 | Pasa (gate `7000834`) |
| PU-03 | `test_player_registry.gd::test_fifth_player_is_rejected` (:38) | El quinto jugador se rechaza | RF-01, RN-09 | Pasa (gate `7000834`) |
| PU-04 | `test_player_registry.gd::test_colors_are_unique_starting_at_the_preferred_one` (:53) | Los colores son únicos, empezando por el preferido | RF-03, RN-10 | Pasa (gate `7000834`) |
| PU-05 | `test_level_select.gd::test_random_never_repeats_the_previous_level` (:52) | El modo aleatorio nunca repite el nivel anterior | RF-03, RF-32 | Pasa (gate `7000834`) |
| PU-06 | `test_round_flow.gd::test_start_needs_two_players` (:73) | La partida necesita 2 jugadores para empezar | RF-04, RN-09 | Pasa (gate `7000834`) |
| PU-07 | `test_match_state.gd::test_countdown_becomes_playing_when_the_clock_reaches_the_start` (:83) | `COUNTDOWN` pasa a `PLAYING` cuando el reloj llega a la hora de inicio | RF-04 | Pasa (gate `7000834`) |
| PU-08 | `test_match_menu.gd::test_entries_for_the_host_and_for_a_client` (:94) | `MatchMenu` muestra `Salir al lobby` al anfitrión y `Salir de la partida` al cliente | RF-05 | Pasa (gate `7000834`) |
| PU-09 | `test_round_flow.gd::test_last_round_ends_the_match` (:183) | La última ronda lleva a `MATCH_END` | RF-08 | Pasa (gate `7000834`) |
| PU-10 | `test_hud.gd::test_results_say_draw_when_the_rules_gave_no_winner` (:323) | Sin ganador, los resultados dicen `EMPATE` | RF-08, RN-07 | Pasa (gate `7000834`) |
| PU-11 | `test_options.gd::test_changes_apply_at_once_and_are_saved_on_leaving` (:111) | Los cambios de Opciones se aplican al momento y se guardan al salir | RF-09, RF-43 | Pasa (gate `7000834`) |
| PU-12 | `test_controls_screen.gd::test_button_cells_name_exactly_the_keys_the_providers_read` (:102) | Cada celda de `CONTROLES` nombra la tecla que lee el proveedor | RF-10 | Pasa (gate `7000834`) |
| PU-13 | `test_cmd_args.gd::test_parses_key_value_and_flags` (:4) | `CmdArgs` lee `clave=valor` y banderas | RF-12 | Pasa (gate `7000834`) |
| PU-14 | `test_knockback.gd::test_formula_matches_the_plan_table` (:16) | La fórmula de knockback da la tabla del plan (tolerancia 0,05) | RF-13, RN-03 | Pasa (gate `7000834`) |
| PU-15 | `test_knockback.gd::test_low_knockback_is_only_a_flinch` (:166) | Un knockback bajo solo sacude, no lanza | RF-13, RN-03 | Pasa (gate `7000834`) |
| PU-16 | `test_combat_authority.gd::test_five_jabs_add_up_to_exactly_25` (:104) | Cinco jabs suman exactamente 25,0 % | RF-13, RN-02 | Pasa (gate `7000834`) |
| PU-17 | `test_match_rules.gd::test_defaults_are_the_ones_of_the_plan` (:7) | 3 vidas, 300 s, reaparición 1500 ms, invencible 2000 ms, respaldos 1000 y 3000 ms | RF-14, RN-01, RN-05, RN-07 | Pasa (gate `7000834`) |
| PU-18 | `test_match_rules.gd::test_a_ko_takes_exactly_one_stock_and_never_goes_below_zero` (:16) | Un KO quita una vida y nunca baja de 0 | RF-14, RN-01 | Pasa (gate `7000834`) |
| PU-19 | `test_match_rules.gd::test_ko_credit_goes_to_a_recent_attacker_only` (:155) | El KO se acredita al último atacante reciente, nunca a sí mismo | RF-14, RN-08 | Pasa (gate `7000834`) |
| PU-20 | `test_match_referee.gd::test_valid_report_takes_one_stock_and_despawns` (:102) | Un aviso de KO válido quita una vida y hace desaparecer al jugador | RF-14, RN-04 | Pasa (gate `7000834`) |
| PU-21 | `test_match_referee.gd::test_respawn_after_the_delay_far_from_the_others_and_invincible` (:163) | Reaparece a los 1,5 s, lejos de los demás e invencible | RF-14, RN-05 | Pasa (gate `7000834`) |
| PU-22 | `test_combat_authority.gd::test_invincible_victim_is_not_hit` (:279) | Un jugador invencible no recibe golpes | RF-14, RN-05 | Pasa (gate `7000834`) |
| PU-23 | `test_match_referee.gd::test_player_without_stocks_does_not_respawn` (:193) | Sin vidas no reaparece | RF-14, RN-01 | Pasa (gate `7000834`) |
| PU-24 | `test_match_rules.gd::test_last_standing_wins_only_if_the_round_started_with_several` (:44) | El último en pie gana solo si la ronda empezó con varios | RF-15, RN-06 | Pasa (gate `7000834`) |
| PU-25 | `test_match_referee.gd::test_last_one_standing_wins_after_a_short_pause` (:283) | El último en pie gana tras una pausa corta | RF-15, RN-06 | Pasa (gate `7000834`) |
| PU-26 | `test_match_rules.gd::test_time_out_same_stocks_lower_percent_wins` (:63) | Tiempo agotado con las mismas vidas: gana el de menos % | RF-15, RN-07 | Pasa (gate `7000834`) |
| PU-27 | `test_match_rules.gd::test_time_out_same_stocks_and_percent_is_a_draw` (:71) | Mismas vidas y mismo %: empate | RF-15, RN-07 | Pasa (gate `7000834`) |
| PU-28 | `test_hud.gd::test_panel_follows_percent_stocks_and_name_at_once` (:200) | El panel del HUD sigue al momento el %, las vidas y el nombre | RF-16 | Pasa (gate `7000834`) |
| PU-29 | `test_jump.gd::test_coyote_allows_a_ground_jump_shortly_after_leaving_a_ledge` (:26) | Margen de coyote tras dejar un borde | RF-17 | Pasa (gate `7000834`) |
| PU-30 | `test_jump.gd::test_down_plus_jump_drops_through_a_oneway_platform` (:72) | Abajo + saltar atraviesa una plataforma atravesable | RF-17 | Pasa (gate `7000834`) |
| PU-31 | `test_jump.gd::test_air_jumps_are_limited_per_flight_and_refill_on_landing` (:42) | Saltos aéreos limitados por vuelo y recargados al aterrizar | RF-18 | Pasa (gate `7000834`) |
| PU-32 | `test_attack_controller.gd::test_hold_length_picks_the_attack` (:71) | Un toque da el jab; mantener `charge_ticks` da el golpe fuerte | RF-19 | Pasa (gate `7000834`) |
| PU-33 | `test_combat_authority.gd::test_attack_faster_than_the_cooldown_is_discarded` (:269) | El anfitrión descarta ataques más rápidos que el enfriamiento | RF-19, RNF-14 | Pasa (gate `7000834`) |
| PU-34 | `test_shield_controller.gd::test_shield_numbers_are_the_documented_defaults` (:19) | Escudo: 2, 120, 120 y 60 ticks y 100° | RF-20, RN-14 | Pasa (gate `7000834`) |
| PU-35 | `test_shield.gd::test_a_frontal_hit_on_a_raised_shield_is_parried` (:298) | Un golpe de frente al escudo levantado queda bloqueado | RF-20, RN-14 | Pasa (gate `7000834`) |
| PU-36 | `test_mouse_aim.gd::test_kb1_aims_from_its_player_to_the_cursor` (:169) | KB1 apunta del jugador al cursor | RF-21 | Pasa (gate `7000834`) |
| PU-37 | `test_ability_ledger.gd::test_dash_has_the_plan_numbers` (:249) | Números de la Embestida (distancia, duración, enfriamiento, golpe de 10 %) | RF-22 | Pasa (gate `7000834`) |
| PU-38 | `test_ability_authority.gd::test_second_use_before_the_cooldown_is_denied_and_answered` (:163) | El anfitrión deniega una habilidad antes de su enfriamiento y lo contesta | RF-22 a RF-25, RN-11, RNF-14 | Pasa (gate `7000834`) |
| PU-39 | `test_ability_blink.gd::test_stops_at_the_last_free_position_before_a_wall` (:56) | El Blink para en el último sitio libre antes de una pared | RF-23 | Pasa (gate `7000834`) |
| PU-40 | `test_ability_stomp.gd::test_grounded_or_low_stickman_cannot_start_the_dive` (:263) | En el suelo o demasiado bajo no hay pisotón | RF-24 | Pasa (gate `7000834`) |
| PU-41 | `test_ability_shockwave.gd::test_shockwave_has_its_numbers` (:108) | Números de la Onda de choque | RF-25 | Pasa (gate `7000834`) |
| PU-42 | `test_stickman_config.gd::test_built_stickman_has_eleven_bodies_and_ten_joints` (:68) | El stickman construido tiene 11 cuerpos y 10 articulaciones | RF-26 | Pasa (gate `7000834`) |
| PU-43 | `test_weapon_spawner.gd::test_first_weapon_at_8_s_and_then_every_8_to_12_s` (:9) | Primera arma a los 8 s y luego cada 8-12 s | RF-27, RN-12 | Pasa (gate `7000834`) |
| PU-44 | `test_weapon_holding.gd::test_two_requests_for_the_same_weapon_give_it_to_the_first` (:235) | Dos piden la misma arma: se la queda el primero | RF-27, RN-12 | Pasa (gate `7000834`) |
| PU-45 | `test_weapon_holding.gd::test_throw_puts_the_weapon_back_in_the_world_flying_where_it_is_aimed` (:284) | El arma lanzada vuelve al mundo volando hacia donde se apunta | RF-27 | Pasa (gate `7000834`) |
| PU-46 | `test_weapon_data.gd::test_pistol_has_the_plan_numbers` (:33) | Pistola: 15 balas, 6 %, 0,25 s, semiautomática | RF-28 | Pasa (gate `7000834`) |
| PU-47 | `test_melee_weapons.gd::test_sword_and_spear_have_the_plan_numbers` (:84) | Espada 12 % (lanzada 14 %) y Lanza 8 % con más alcance | RF-29 | Pasa (gate `7000834`) |
| PU-48 | `test_launchers.gd::test_a_grenade_explodes_when_its_fuse_ends` (:132) | La granada explota al acabar la mecha | RF-30 | Pasa (gate `7000834`) |
| PU-49 | `test_weapon_director.gd::test_each_mode_picks_what_was_worked_out_by_hand` (:281) | Cada modo del director elige lo mismo que el ejemplo resuelto a mano | RF-31, RN-13 | Pasa (gate `7000834`) |
| PU-50 | `test_settings.gd::test_weapon_director_mode_is_saved_clamped_and_defaults_to_bayes` (:310) | El modo del director se guarda, se acota y por defecto es Bayes | RF-31, RF-43, RN-13 | Pasa (gate `7000834`) |
| PU-51 | `test_level_catalog.gd::test_every_map_is_well_written_valid_and_passes_the_audit` (:83) | Todos los mapas del catálogo son válidos y pasan la auditoría | RF-32 | Pasa (gate `7000834`) |
| PU-52 | `test_trap_spikes.gd::test_valid_touch_opens_a_hit_without_attacker_for_exactly_fifteen_percent` (:240) | Los pinchos dan un golpe sin atacante de exactamente 15 % | RF-33, RN-16 | Pasa (gate `7000834`) |
| PU-53 | `test_trap_lava.gd::test_lava_burns_exactly_twelve_percent_and_launches_straight_up` (:140) | La lava da 12 % y lanza recto hacia arriba | RF-33, RN-16 | Pasa (gate `7000834`) |
| PU-54 | `test_trap_crates.gd::test_four_jabs_break_a_crate_and_everyone_gets_the_absolute_state` (:230) | Cuatro jabs rompen una caja y todos reciben el estado absoluto | RF-33 | Pasa (gate `7000834`) |
| PU-55 | `test_mech_crusher.gd::test_it_warns_before_closing_and_hurts_only_when_narrow` (:95) | Las paredes avisan antes de cerrar y solo dañan cuando el hueco es estrecho | RF-34 | Pasa (gate `7000834`) |
| PU-56 | `test_mech_ghost.gd::test_it_warns_by_blinking_before_it_goes` (:70) | La plataforma fantasma parpadea antes de irse | RF-34 | Pasa (gate `7000834`) |
| PU-57 | `test_mech_platform.gd::test_a_rider_is_carried_from_where_the_platform_was` (:173) | Quien va encima de una plataforma móvil viaja con ella | RF-34 | Pasa (gate `7000834`) |
| PU-58 | `test_mech_barrels.gd::test_a_lit_barrel_explodes_at_its_hour_and_lights_the_near_one` (:157) | Un barril encendido explota a su hora y enciende al cercano | RF-35 | Pasa (gate `7000834`) |
| PU-59 | `test_bosses.gd::test_the_doorkeeper_warns_then_slams_and_waves_run_along_the_floor` (:37) | El Portero avisa, golpea y sus ondas corren por el suelo | RF-36 | Pasa (gate `7000834`) |
| PU-60 | `test_bosses.gd::test_without_toughness_it_is_stunned_until_it_wakes_up` (:78) | Sin aguante, el guardián queda mareado hasta la hora de despertar | RF-36, RN-15 | Pasa (gate `7000834`) |
| PU-61 | `test_bosses.gd::test_what_takes_toughness_away` (:94) | Qué le quita aguante a un guardián (y qué no) | RF-36, RN-15 | Pasa (gate `7000834`) |
| PU-62 | `test_music_player.gd::test_phase_picks_the_track` (:33) | Cada fase de la partida elige su pista | RF-37 | Pasa (gate `7000834`) |
| PU-63 | `test_sfx_player.gd::test_stickman_signals_become_sounds` (:191) | Las señales del stickman (salto, etc.) se convierten en sonidos | RF-38 | Pasa (gate `7000834`) |
| PU-64 | `test_sfx_events.gd::test_every_trap_hit_has_its_sound_except_the_crusher` (:90) | Cada golpe de trampa tiene su sonido (salvo las paredes) | RF-38 | Pasa (gate `7000834`) |
| PU-65 | `test_mute_scenes.gd::test_skipping_the_intro_closes_it` (:322) | Saltar la intro la cierra | RF-39 | Pasa (gate `7000834`) |
| PU-66 | `test_mute_scenes.gd::test_lore_progress_is_stored` (:333) | `Settings` guarda el progreso del lore | RF-39, RF-42, RF-43 | Pasa (gate `7000834`) |
| PU-67 | `test_crown_ceremony.gd::test_the_winner_raises_the_crown_and_puts_it_on` (:23) | En la ceremonia el ganador levanta la corona y se la pone | RF-40 | Pasa (gate `7000834`) |
| PU-68 | `test_match_referee.gd::test_match_winner_gets_the_crown_and_wears_it` (:390) | El ganador de la partida recibe la corona y la lleva | RF-40, RN-19 | Pasa (gate `7000834`) |
| PU-69 | `test_theme_story.gd::test_the_backdrop_shows_the_theme_of_the_level` (:24) | El fondo muestra el dibujo del tema del nivel | RF-41 | Pasa (gate `7000834`) |
| PU-70 | `test_lore_ending.gd::test_the_tenth_win_unlocks_the_ending_when_back_in_the_lobby` (:51) | La décima victoria desbloquea el final al volver a la sala | RF-42, RN-18 | Pasa (gate `7000834`) |
| PU-71 | `test_settings.gd::test_save_and_load_round_trip_for_every_setting` (:65) | Todos los ajustes se guardan y se leen igual | RF-43 | Pasa (gate `7000834`) |
| PU-72 | `test_settings.gd::test_binary_garbage_gives_defaults` (:103) | Un archivo con basura binaria da los valores por defecto | RF-43, RNF-16 | Pasa (gate `7000834`) |
| PU-73 | `test_lan_discovery.gd::test_searcher_finds_an_announced_lobby` (:226) | El buscador encuentra una partida anunciada en la red local | RF-44 | Pasa (gate `7000834`) |
| PU-74 | `test_arena_rooms.gd::test_join_overlay_validates_address_and_port` (:181) | `JoinOverlay` valida la dirección y el puerto | RF-44 | Pasa (gate `7000834`) |
| PU-75 | `test_eos_room.gd::test_codes_use_only_the_unambiguous_alphabet` (:13) | Los códigos de sala usan solo letras y números que no se confunden | RF-45 | Pasa (gate `7000834`) |
| PU-76 | `test_eos_room.gd::test_net_manager_goes_back_to_enet_when_eos_cannot_start` (:69) | Si EOS no arranca, `NetManager` vuelve a ENet | RF-45 | Pasa (gate `7000834`) |
| PU-77 | `test_silence_watch.gd::test_a_silent_peer_times_out_at_the_limit` (:35) | Un peer callado se da por caído al llegar al límite | RF-46, RNF-11 | Pasa (gate `7000834`) |
| PU-78 | `test_connection_marks.gd::test_only_players_at_or_over_the_limit_are_marked` (:57) | Solo se marcan "sin señal" los jugadores que pasan el límite | RF-46 | Pasa (gate `7000834`) |
| PU-79 | `test_lan_discovery.gd::test_only_open_lobbies_of_this_version_are_joinable` (:161) | Solo se ofrecen partidas abiertas de la misma versión | RF-46, RNF-13 | Pasa (gate `7000834`) |
| PU-80 | `test_input_map_actions.gd::test_every_keyboard_action_is_declared_in_project_settings` (:32) | Las 18 acciones `kb1_*` y `kb2_*` existen en el Input Map | RF-47 | Pasa (`.out/gut.xml` 2026-10-23 13:16); sin commit (P3) |
| PU-81 | `test_input_map_actions.gd::test_the_two_layouts_never_share_a_key` (:103) | KB1 y KB2 no comparten ninguna tecla | RF-47 | Pasa (`.out/gut.xml` 2026-10-23 13:16); sin commit (P3) |
| PU-82 | `test_input_devices.gd::test_both_keyboards_move_at_the_same_time_without_mixing` (:159) | Los dos teclados mueven a la vez sin mezclarse | RF-47 | Pasa (gate `7000834`) |
| PU-83 | `test_pad_calibration.gd::test_compensated_output_is_zero_at_rest` (:84) | Tras compensar el desvío, el stick en reposo da 0 | RF-47 | Pasa (gate `7000834`) |
| PU-84 | `test_analysis_panel.gd::test_the_key_goes_through_the_pages_and_then_closes` (:261) | F2 recorre las páginas y después cierra el panel | RF-48 | Pasa (gate `7000834`) |
| PU-85 | `test_slow_motion.gd::test_only_the_ko_that_decides_the_match_counts` (:96) | Solo el KO que decide la partida activa la cámara lenta | RF-50 | Pasa (gate `7000834`) |
| PU-86 | `test_camera_framing.gd::test_four_players_at_the_corners_fit_with_margin` (:59) | Cuatro jugadores en las esquinas caben en cámara con margen | RF-50 | Pasa (gate `7000834`) |
| PU-87 | `test_hit_feel.gd::test_a_heavy_hit_holds_both_views_flashes_and_shakes` (:180) | Un golpe fuerte congela a los dos, destella y sacude | RF-50 | Pasa (gate `7000834`) |
| PU-88 | `test_fx_backdrop.gd::test_every_player_color_stands_out_on_every_backdrop_color` (:136) | Cada color de jugador contrasta con cada fondo | RNF-05 | Pasa (gate `7000834`) |
| PU-89 | `test_scripts_compile.gd::test_all_source_scripts_compile` (:8) | Todos los `.gd` de `src/` compilan con los avisos como error | RNF-08 | Pasa (gate `7000834`) |
| PU-90 | `test_decision_tracker.gd::test_results_line_shows_the_odds_before_the_last_ko` (:173) | La línea de resultados da la probabilidad de victoria antes del último KO (vacía si no hubo KO) | RF-48 | Pasa (gate `7000834`) |
| PU-91 | `test_device_join.gd::test_pad_disconnect_frees_only_its_slot` (:249) | Al desconectar un mando solo se da de baja su jugador | RF-47 | Pasa (gate `7000834`) |
| PU-92 | `test_fx_look.gd::test_overlay_ignores_mouse_and_focus_and_shows_banners` (:49) | El texto de `CountdownOverlay` muestra `¡YA!` al empezar y `FIN DE RONDA` en `ROUND_END`, sin tomar ratón ni foco | RF-04, RF-15 | Pasa (gate `7000834`) |

Pruebas de reserva (existen y valen si hay que cambiar alguna): `test_hitstun.gd::test_knockback_is_capped` (:41),
`test_match_menu.gd::test_suspended_router_gives_no_input` (:227), `test_guns2.gd::test_m16_fires_three_bullets_per_press`
(:128), `test_trap_laser.gd::test_beam_burns_exactly_ten_percent_per_tick_and_pushes_away` (:217),
`test_level_rotation.gd::test_order_walks_every_map_by_id_and_wraps` (:138),
`test_ui_theme.gd::test_text_contrasts_with_what_is_behind` (:126). P1 y P2 no tienen pruebas todavía (DT-19).

## 10. Casos de prueba funcionales (CP)

Los automáticos son escenarios de `src/debug/scenarios/sc_<nombre>.gd` que corren en el gate (`tools/gate.ps1`): M1 = un
proceso headless con `tools\run_scene.ps1`; M2 = dos o tres procesos en 127.0.0.1 con `tools\run_net_pair.ps1`. Corren
dentro de `Main` desde el proyecto, no sobre el `.exe` (`04` §9): la guía pide además ejecutar cada caso en el build con
versión, fecha y quién lo ejecuta, y su evidencia E-xx [PENDIENTE: ejecutar en v1.0.0]. Semillas y casos en `04` §2.2-2.3.

| ID | Nombre | RF / RNF / HU | Tipo y técnica | Cómo se ejecuta | Estado |
|---|---|---|---|---|---|
| CP-01 | Unirse a la sala y salir | RF-01 / HU-01 | Funcional, regresión | Automático: `sc_arena_lobby` (M1, semillas 1-3 y 101-105) | Pasa, gate commit 7000834 2026-10-21 |
| CP-02 | Menú de la sala, opciones y controles solo con mando | RF-02, RF-09, RF-10, RNF-06 / HU-02 | Funcional | Automático: `sc_ui_cycle` (M1, semillas 1 y 101-103) | Pasa, gate commit 7000834 2026-10-21 |
| CP-03 | Elegir el nivel y jugar en él | RF-03 / HU-03 | Funcional, partición de equivalencia (aleatorio, en orden, fijo) | Automático: `sc_level_select` (M1, semillas 1 y 2); `sc_maps_smoke` caso `rotation` (M2) | Pasa, gate commit 7000834 2026-10-21 |
| CP-04 | Empezar la partida eliminando a un amigo | RF-04 / HU-04 | Funcional | Automático: `sc_arena_lobby` (M1; paso "eliminar a un amigo para empezar") | Pasa, gate commit 7000834 2026-10-21 |
| CP-05 | Fases de partida y carga sincronizada | RF-04, RNF-03 / HU-04 | Funcional en red, valores límite (tope de carga) | Automático: `sc_match_flow` (M1; M2 `basic`, `late_join`, `load_timeout`) | Pasa, gate commit 7000834 2026-10-21 |
| CP-06 | Menú de la partida de principio a fin | RF-05 / HU-05 | Funcional | Automático: `sc_match_menu` (M1, semillas 1-3; M2 `basic`) | Pasa, gate commit 7000834 2026-10-21 |
| CP-07 | Pausar la partida local | RF-06 / HU-06 | Aceptación | Manual en el build: partida local, Esc en `PLAYING`, comprobar que nada se mueve y que `Seguir` reanuda; en red, comprobar que no pausa | [PENDIENTE: ejecutar en v1.0.0] (P1) |
| CP-08 | Reiniciar la ronda | RF-07 / HU-07 | Aceptación | Manual en el build: menú de partida local > `Reiniciar ronda` | [PENDIENTE: ejecutar en v1.0.0] (P1) |
| CP-09 | Resultados, corona y vuelta a la sala | RF-08, RF-15, RF-40 / HU-08 | Funcional, regresión | Automático: `sc_hud_crown` (M1, semillas 1-3) y `sc_ui_cycle` (3 ciclos sala > partida > resultados > sala) | Pasa, gate commit 7000834 2026-10-21 |
| CP-10 | Cambiar todos los ajustes y guardarlos | RF-09, RF-43 / HU-09 | Funcional | Automático: `sc_options` (M1, semillas 1-3: cambiar y guardar, otro proceso los lee, la pantalla cabe) | Pasa, gate commit 7000834 2026-10-21 |
| CP-11 | Pantalla de controles | RF-10 / HU-10 | Funcional | Automático: `sc_controls_shot` (M1, semillas 1 y 2) | Pasa, gate commit 7000834 2026-10-21 |
| CP-12 | Abrir la pantalla de créditos | RF-11 / HU-11 | Aceptación | Manual en el build: menú principal > `Créditos` | [PENDIENTE: ejecutar en v1.0.0] (P2) |
| CP-13 | Arranque por argumentos y menú clásico | RF-12 / HU-50 | Funcional | Automático: `sc_boot_local` (M1, semillas 1 y 2) y `sc_lobby_flow` (M1; M2 `m3`) | Pasa, gate commit 7000834 2026-10-21 |
| CP-14 | Tabla de knockback por % | RF-13 / HU-12 | Funcional, valores límite (flinch) | Automático: `sc_knockback_sweep` (M1, semillas 1-3) | Pasa, gate commit 7000834 2026-10-21 |
| CP-15 | Golpe validado por el anfitrión | RF-13, RNF-14 / HU-12 | Funcional en red | Automático: `sc_hit_pipeline` (M1, semillas 1-4; M2 `client_attacks`, `host_attacks`, `m3`, `lag`, `forge_late`…) | Pasa, gate commit 7000834 2026-10-21 |
| CP-16 | Zonas de muerte, vidas, reaparición y fin de partida | RF-14, RF-15 / HU-13, HU-14 | Funcional, regresión | Automático: `sc_ko_stocks` (M1, semillas 1 y 2; M2 `client_victim`, `host_victim`, `m3`, `lag`) | Pasa, gate commit 7000834 2026-10-21 |
| CP-17 | HUD con 2, 3 y 4 jugadores | RF-16 / HU-15 | Funcional | Automático: `sc_hud_crown` (M1, semillas 1-3; M2 `host_wins`, `client_wins`, `m3`) | Pasa, gate commit 7000834 2026-10-21 |
| CP-18 | Correr y frenar | RF-17 / HU-16 | Funcional | Automático: `sc_run` (M1, semillas 1-3) | Pasa, gate commit 7000834 2026-10-21 |
| CP-19 | Salto, coyote, buffer y salto aéreo | RF-17, RF-18 / HU-16, HU-17 | Funcional | Automático: `sc_jump` (M1, semilla 1) | Pasa, gate commit 7000834 2026-10-21 |
| CP-20 | Plataformas atravesables | RF-17 / HU-16 | Funcional | Automático: `sc_oneway` y `sc_oneway_stack` (M1, semillas 1-3) | Pasa, gate commit 7000834 2026-10-21 |
| CP-21 | Jab y golpe fuerte | RF-19 / HU-18 | Funcional | Automático: `sc_punch` (M1, semillas 1-3) | Pasa, gate commit 7000834 2026-10-21 |
| CP-22 | Escudo de frente y por la espalda | RF-20 / HU-19 | Funcional, partición (frente / espalda) | Automático: `sc_shield` (M1, semillas 1 y 2; M2 `host_attacks`, `client_attacks`, `lag`) | Pasa, gate commit 7000834 2026-10-21 |
| CP-23 | Apuntado con ratón en 8 direcciones | RF-21 / HU-20 | Funcional | Automático: `sc_aim_punch` (M1, semillas 1-3) | Pasa, gate commit 7000834 2026-10-21 |
| CP-24 | Embestida y arco de enfriamiento | RF-22, RF-16 / HU-21 | Funcional | Automático: `sc_ability_dash` (M1, semillas 1-4, con `_check_cooldown_view`; M2 `user_host`, `user_client`, `lag`, `off`) | Pasa, gate commit 7000834 2026-10-21 |
| CP-25 | Blink | RF-23 / HU-22 | Funcional | Automático: `sc_ability_blink` (M1, semillas 1-3; M2 `user_host`, `user_client`) | Pasa, gate commit 7000834 2026-10-21 |
| CP-26 | Pisotón | RF-24 / HU-23 | Funcional | Automático: `sc_ability_stomp` (M1, semillas 1-3; M2) | Pasa, gate commit 7000834 2026-10-21 |
| CP-27 | Onda de choque | RF-25 / HU-24 | Funcional | Automático: `sc_ability_shockwave` (M1, semillas 1-3; M2) | Pasa, gate commit 7000834 2026-10-21 |
| CP-28 | Ragdoll estable bajo impactos | RF-26 / HU-25 | Funcional, estrés | Automático: `sc_engine_probe`, `sc_ragdoll_drop` y `sc_impulse_stress` (M1) | Pasa, gate commit 7000834 2026-10-21 |
| CP-29 | Armas que caen, se recogen y se lanzan | RF-27 / HU-26 | Funcional | Automático: `sc_weapon_drops` y `sc_weapon_pickup` (M1; M2) | Pasa, gate commit 7000834 2026-10-21 |
| CP-30 | Armas de fuego | RF-28 / HU-27 | Funcional | Automático: `sc_pistol`, `sc_guns` y `sc_guns2` (M1, semillas 1-3; M2) | Pasa, gate commit 7000834 2026-10-21 |
| CP-31 | Espada y lanza | RF-29 / HU-28 | Funcional, valores límite (alcance a 125 px) | Automático: `sc_melee_weapons` (M1, semillas 1-3; M2) | Pasa, gate commit 7000834 2026-10-21 |
| CP-32 | Lanzacohetes, lanzagranadas y propulsor | RF-30 / HU-29 | Funcional | Automático: `sc_rocket`, `sc_grenade` y `sc_thruster` (M1, semillas 1-3; M2) | Pasa, gate commit 7000834 2026-10-21 |
| CP-33 | Director de armas en sus 8 modos | RF-31 / HU-30 | Funcional, partición por modo | Automático: `sc_director` (M1, semillas 1-8, 12-18, 101-103; M2 `basic`, `lag`) | Pasa, gate commit 7000834 2026-10-21 |
| CP-34 | Todos los niveles y el catálogo de mapas | RF-32, RF-35, RNF-03 / HU-31 | Funcional, regresión | Automático: `sc_levels_all` (M1, semillas 1-3; recorre todos los `LevelLoader.LEVELS`, también el 0) y `sc_maps_smoke` (M1, una semilla por tema: 101, 103, 104, 106, 108, 109, 110) | Pasa, gate commit 7000834 2026-10-21 |
| CP-35 | Trampas de los niveles 1 a 5 | RF-33 / HU-32 | Funcional | Automático: `sc_trap_spikes`, `sc_trap_lava`, `sc_trap_saw`, `sc_trap_laser` y `sc_trap_crates` (M1, semillas 1 y 2; M2) | Pasa, gate commit 7000834 2026-10-21 |
| CP-36 | Mecánicas de mapa | RF-34, RF-35 / HU-33 | Funcional | Automático: `sc_mech_platform`, `sc_mech_spin`, `sc_mech_belt`, `sc_mech_ghost`, `sc_mech_crusher`, `sc_mech_pillar`, `sc_mech_sweep` y `sc_mech_pendulum` (M1 en el nivel 200, `LevelLoader.LEVEL_MECH`; M2) | Pasa, gate commit 7000834 2026-10-21 |
| CP-37 | Mecánicas físicas del nivel 201 | RF-35 / HU-34 | Funcional | Automático: `sc_mech_boxes`, `sc_mech_barrels`, `sc_mech_ice` y `sc_mech_chains` (M1, semillas 1 y 2; M2) | Pasa, gate commit 7000834 2026-10-21 |
| CP-38 | Guardián Portero en el nivel 160 | RF-36 / HU-35 | Funcional | Automático: `sc_boss` (M1, semillas 1 y 2; M2 `striker_host`, `striker_client`, `lag`, `striker_host_late`) | Pasa, gate commit 7000834 2026-10-21 |
| CP-39 | Nivel completo 160 de principio a fin en el build | RF-32, RF-36, RF-37 a RF-40, RF-06, RF-07, RF-11 / HU-35 | Aceptación (Tabla 3) | Manual en el exportado: primer arranque con intro, sala, menú, créditos, partida en 160 con música y sonidos, pausa y reinicio, victoria y derrota, ceremonia y vuelta a la sala | [PENDIENTE: ejecutar en v1.0.0] |
| CP-40 | Música de la sala y de la ronda | RF-37 / HU-36 | Aceptación | Manual en el build: escuchar `lobby` en la sala y `play` al empezar la ronda (los escenarios corren sin música salvo `--music`, `music_player.gd:20-23`) | [PENDIENTE: ejecutar en v1.0.0] |
| CP-41 | Sonidos de las acciones | RF-38 / HU-37 | Funcional y aceptación | Automático: `sc_sfx` (M1, qué se pide y cuándo). Manual: escucharlos en el build [PENDIENTE] | Pasa, gate commit 7000834 2026-10-21 (parte automática) |
| CP-42 | Introducción muda y mural | RF-39, RF-41 / HU-38 | Funcional | Automático: `sc_lore_intro` (M1, semilla 1: sin entrada mientras dura, se salta con una tecla, queda vista) | Pasa, gate commit 7000834 2026-10-21 |
| CP-43 | Ceremonia de la corona | RF-40 / HU-39 | Funcional | Automático: `sc_lore_ceremony` (M1, semillas 1 y 2) | Pasa, gate commit 7000834 2026-10-21 |
| CP-44 | Fondo del tema de cada mapa | RF-41 / HU-40 | Funcional | Automático: `sc_maps_smoke` (M1: "fondo del tema" en cada tema) | Pasa, gate commit 7000834 2026-10-21 |
| CP-45 | Final oculto tras 10 victorias | RF-42 / HU-41 | Funcional | Automático: `sc_lore_ending` (M1, semilla 1) | Pasa, gate commit 7000834 2026-10-21 |
| CP-46 | Ajustes que sobreviven al reinicio | RF-43 / HU-09 | Funcional | Automático: `sc_options` semilla 2 (otro proceso encuentra lo guardado) y `sc_ui_cycle` (paso 2, persistencia) | Pasa, gate commit 7000834 2026-10-21 |
| CP-47 | Crear partida y unirse en red | RF-44 / HU-42 | Funcional en red | Automático: `sc_arena_online` (M2 `basic`, `m3`, `crates`, `no_host`, `in_progress`, `version`) y `sc_arena_rooms` (M1) | Pasa, gate commit 7000834 2026-10-21 |
| CP-48 | Buscar partida en la red local | RF-44, RNF-13 / HU-42 | Funcional en red | Automático: `sc_arena_search` (M1, semillas 1 y 101; M2 `found`, `full`, `match`, `version`) | Pasa, gate commit 7000834 2026-10-21 |
| CP-49 | Partida por internet con código | RF-45 / HU-43 | Aceptación | Manual: `sc_eos_room` (fuera del gate: necesita internet y `data/eos/credentials.cfg`) y dos PCs en redes distintas con el build. Antecedente: prueba de Erick del 2026-10-19 (`a4be7e9`) | [PENDIENTE: ejecutar en v1.0.0] |
| CP-50 | Caídas, cierre del anfitrión y versión distinta | RF-46, RNF-11, RNF-13 / HU-44 | Funcional en red | Automático: `sc_net_smoke` (M2 `basic`, `version_mismatch`, `host_leaves`) y `sc_net_drop` (M2 `client_killed`, `host_killed`) | Pasa, gate commit 7000834 2026-10-21 |
| CP-51 | Cuatro jugadores locales y mandos | RF-47 / HU-45 | Funcional | Automático: `sc_input_router`, `sc_device_join` y `sc_pad_drift` (M1) | Pasa, gate commit 7000834 2026-10-21 |
| CP-52 | Teclado leído del Input Map | RF-47 / HU-46 | Funcional | GUT `tests/unit/test_input_map_actions.gd` (7 pruebas) y revisión de Project Settings > Input Map en el editor | Pasa en `.out/gut.xml` 2026-10-23 13:16, sin commit; [PENDIENTE: gate verde con P3 y ejecutar en v1.0.0] |
| CP-53 | Panel de análisis F2 | RF-48 / HU-47 | Funcional | Automático: `sc_decision` (M1, semillas 1 y 101-105; M2 `basic`, `lag`) | Pasa, gate commit 7000834 2026-10-21 |
| CP-54 | Ayuda en pantalla, F3 y teclas de prueba en el exportado | RF-49 / HU-48 | Funcional | Automático: `sc_boot_local` (semilla 2 como el juego exportado) y `sc_ui_style` (M1) | Pasa, gate commit 7000834 2026-10-21 |
| CP-55 | Cámara de grupo, golpes y cámara lenta final | RF-50 / HU-49 | Funcional | Automático: `sc_camera_group`, `sc_hit_feel` y `sc_final_slowmo` (M1; M2) | Pasa, gate commit 7000834 2026-10-21 |
| CP-56 | Coste de la física con 4 stickmen | RNF-02 | Rendimiento | Automático: `sc_perf4` (M1, semilla 1, corre solo) | Pasa, gate commit 7000834 2026-10-21; falló el 2026-10-23 13:16 con media 1,745 ms (DF-27) |
| CP-57 | FPS en el nivel completo | RNF-01 | Rendimiento | Manual: monitor FPS del panel Debugger, nivel 160 con 4 jugadores, 3 repeticiones | [PENDIENTE: ejecutar en v1.0.0] |
| CP-58 | Prueba de humo del exportado | RNF-07 | Instalación | `tools\smoke_build.ps1` (no va en el gate; último verde el 2026-10-18, `docs/STATUS.md:4361-4362`) y arranque en otro PC | [PENDIENTE: ejecutar en v1.0.0] |
| CP-59 | Usabilidad con testers externos | RNF-04 | Usabilidad | Manual: 5 testers, tareas y cuestionario SUS | [PENDIENTE: ejecutar en v1.0.0] |
| CP-60 | Títere frente a jugador real con mala red | RF-44, RNF-12 | Rendimiento en red | Automático: `sc_net_sync` (M2 `basic`, `three`, `lag`, `three_lag`, `basic_late`) | Pasa, gate commit 7000834 2026-10-21 |
| CP-61 | Gate completo: import, lint, formato, GUT, M1 y M2 | RNF-08, RNF-09, RNF-10 | Mantenibilidad, regresión | Automático: `tools\gate.ps1` sin `-Only` ni `-SkipM2`; su última línea va en el commit (`tools/gate.ps1:21-22`, `:40`) | Pasa, gate commit 7000834 2026-10-21 (`Gate: import OK \| lint OK \| fmt OK \| gut 1961/1961 \| M1 262/262 \| M2 176/176`, igual en `76e0963`); el del árbol con P3 (2026-10-23 13:16) falló en `perf4` (DF-27). [PENDIENTE: gate verde sobre v1.0.0] |
| CP-62 | Credenciales de EOS fuera del repositorio | RNF-15 | Seguridad, inspección | Manual: `git ls-files data/eos` debe listar solo `data/eos/credentials.example.cfg`; `.gitignore` debe contener `/data/eos/credentials.cfg` | Pasa en el árbol de trabajo el 2026-10-23 (`git ls-files data/eos` → `data/eos/credentials.example.cfg`; `.gitignore:19`). [PENDIENTE: repetir sobre el tag v1.0.0] |

## 11. Riesgos (R)

P e I de 1 a 5 y P × I: propuesta de este registro a partir de los hechos citados (el repo no los califica, `05` §4.2)
[PENDIENTE: el equipo los confirma y pone responsable]. Con exposición de 12 o más hace falta un plan de mitigación
activo (guía 8.6). Mapa de calor: DIAG-32.

| ID | Riesgo (causa → efecto) | P | I | P × I | Respuesta y mitigación | Disparador | Responsable | Estado |
|---|---|---|---|---|---|---|---|---|
| R-01 | El proyecto usa Godot 4.7.2 y la guía pide 4.5 o 4.5.x (`guia_parcial.txt:44-45`; `VERSIONS.md:7`) → el docente puede no aceptar el build | 3 | 5 | 15 | ADR-011 y aprobación escrita del docente antes de la entrega | Respuesta del docente | [PENDIENTE: integrante] | Abierto |
| R-02 | No hay `CharacterBody2D` con `move_and_slide()`, que la Tabla 3 pide para la física (`guia_parcial.txt:159-161`) → el elemento Física puede darse por faltante (build 0,0) | 3 | 5 | 15 | ADR-010 con las evidencias (`RigidBody2D`, `PinJoint2D`, `Area2D`, PU-42, CP-28) y aprobación del docente | Respuesta del docente | [PENDIENTE: integrante] | Abierto |
| R-03 | P1 (pausa y `Reiniciar ronda`) y P2 (`Créditos`) no llegan a v1.0.0 → faltan elementos de la Tabla 3 y de la guía §4 | 2 | 5 | 10 | Hacerlos los primeros en I4, con sus pruebas y CP-07, CP-08 y CP-12 | Faltan [PENDIENTE: N] días para la entrega y no están en `main` | [PENDIENTE: integrante] | Abierto |
| R-04 | Un solo autor en git (148 de 148 commits), una sola rama y 0 PR (`05` §1.1) → no se cumplen los 8 PR revisados ni el registro por integrante (guía 12.3, 14.4) | 5 | 4 | 20 | [PENDIENTE: decisión del equipo sobre ramas y PR para I4] | Ya ocurre | [PENDIENTE: integrante] | Materializado |
| R-05 | Pares de red M2 intermitentes por tiempos de las pruebas → gates que caen y se repiten (DF-26) | 4 | 3 | 12 | ADR-007 (reintento ×5, tope 2 intermitentes); esperar condiciones observables y variantes `_late` | Más de 2 intermitentes en un gate | [PENDIENTE: integrante] | Materializado (2026-10-14 a 2026-10-19), mitigado |
| R-06 | `perf4` mide con reloj de pared y falla con la máquina cargada → falsos rojos que bloquean commits (DF-27, DT-03) | 4 | 3 | 12 | Gate con la máquina en silencio (`_quiet.lock`); [PENDIENTE: medida que no dependa de la carga] | Gate rojo en `perf4` | [PENDIENTE: integrante] | Materializado (2026-10-23) |
| R-07 | Documentos del repo desactualizados frente al build ("56 mapas", `Protocol.VERSION` 7 y 20, `docs/PLAN.md` §9, `docs/LORE.md`) → incoherencia documento-build y entrega inválida (guía §16) | 4 | 5 | 20 | Este registro único con fuente por línea; revisión cruzada de capítulos contra el código (DT-18) | Cualquier dato del documento sin fuente o distinto del código | [PENDIENTE: integrante] | Abierto |
| R-08 | Sin playtesting con testers externos (`docs/PRUEBAS.md` solo tiene pruebas de Erick) → sin evidencia de RNF-04 ni hallazgos PT | 3 | 4 | 12 | Sesiones con 5 testers en I4 con protocolo y SUS (CP-59) | Fecha de entrega cerca sin sesiones | [PENDIENTE: integrante] | Abierto |
| R-09 | El exportado difiere del proyecto: zip sin `D3D12Core.dll`, `src/debug` dentro del `.pck`, `.exe` sin icono (DT-04 a DT-06) → no arranca o se ve distinto en otro PC | 2 | 4 | 8 | `tools\smoke_build.ps1` y arranque en otro PC antes de v1.0.0 (CP-58) | Fallo al arrancar el zip en otro PC | [PENDIENTE: integrante] | Abierto |
| R-10 | No hay tags `v0.x.0` ni `v1.0.0` ni release con el build (`05` §1.4) → no se cumple la guía 12.3 | 3 | 4 | 12 | Crear tags anotados y la release de GitHub con el zip y sus notas (H-07) | Entrega sin tag | [PENDIENTE: integrante] | Abierto |
| R-11 | Credenciales de cliente de EOS extraíbles del `.pck` y sandbox Live (DT-07) → uso indebido de la organización de Epic | 2 | 3 | 6 | Aceptado en ADR-008; separar un sandbox de desarrollo antes de publicar (`docs/ITCH.md:21-24`) | Uso anómalo en el portal de Epic | [PENDIENTE: integrante] | Abierto |
| R-12 | Más de 3 agentes a la vez agotan la cuota y un cambio de chat pierde el contexto → trabajo cortado | 3 | 3 | 9 | Máximo 3 agentes; relevos en `docs/HANDOFF.md` (`1ae7521`, `c96d4d8`) | Sesión cortada | [PENDIENTE: integrante] | Materializado (2026-10-08, 2026-10-14), mitigado |
| R-13 | Mandos reales casi sin probar (salvo el desvío del de Erick) → controles de mando que fallan en la sustentación | 3 | 3 | 9 | `PadCalibration`; probar con mandos reales antes de v1.0.0 | Mando que no responde | [PENDIENTE: integrante] | Abierto |
| R-14 | Nombres de armas del juego original y marcas sin revisar (`docs/HANDOFF.md:85-86`; `docs/STATUS.md:4350-4352`) → reclamación si se publica | 2 | 3 | 6 | Nombres propios y revisión USPTO/EUIPO antes de hacer pública la página | Publicación de la página de itch.io | [PENDIENTE: integrante] | Abierto |
| R-15 | Defectos abiertos de `docs/PRUEBAS.md` (escopeta, granada, espada en el aire) → comportamiento erróneo visible en la sustentación | 3 | 2 | 6 | Decidir o corregir en I4 (DF-02, DF-03, DF-04) | Defecto visto en una prueba en el build | [PENDIENTE: integrante] | Abierto |

## 12. Registros de decisiones de arquitectura (ADR)

ADR-001 a ADR-009 están en `docs/DECISIONS.md` (sin campo «Estado»; ninguna está sustituida: se registran como
aceptadas y vigentes, `05` §6.3). Cada una se copia a `docs/adr/` con el formato de Nygard (título, estado, contexto,
decisión, consecuencias, alternativas).

| ID | Título | Fecha | Estado | Archivo | Fuente |
|---|---|---|---|---|---|
| ADR-001 | Cómo se detectan los errores de Godot por línea de comandos | 2026-10-07 (sub-fase 0d) | Aceptada | `docs/adr/ADR-001-deteccion-errores-godot.md` | `docs/DECISIONS.md:44` |
| ADR-002 | Motor de físicas 2D: Rapier 2D 0.36.0 | 2026-10-07 (1e) | Aceptada | `docs/adr/ADR-002-motor-fisicas-rapier.md` | `docs/DECISIONS.md:119` |
| ADR-003 | Umbral de separación de articulaciones del ragdoll | 2026-10-07 (1c) | Aceptada | `docs/adr/ADR-003-umbral-articulaciones-ragdoll.md` | `docs/DECISIONS.md:68` |
| ADR-004 | Músculos y límites con PD implícito | 2026-10-07 (1d) | Aceptada | `docs/adr/ADR-004-musculos-pd-implicito.md` | `docs/DECISIONS.md:89` |
| ADR-005 | Ajustes obligatorios de ENet y de la red de Godot | 2026-10-07 (2e1) | Aceptada | `docs/adr/ADR-005-ajustes-enet.md` | `docs/DECISIONS.md:183` |
| ADR-006 | Las caídas bruscas las detecta el juego, no solo ENet | 2026-10-07 (2f) | Aceptada | `docs/adr/ADR-006-deteccion-caidas.md` | `docs/DECISIONS.md:204` |
| ADR-007 | Reintento de pares de red intermitentes en el gate | 2026-10-14 (decisión de Erick) | Aceptada | `docs/adr/ADR-007-reintento-pares-red.md` | `docs/DECISIONS.md:226`; commit `9998b97` |
| ADR-008 | Epic Online Services con la parte nativa de EOSG | 2026-10-18 (11b) | Aceptada | `docs/adr/ADR-008-eos-eosg.md` | `docs/DECISIONS.md:267` |
| ADR-009 | Publicar en itch.io con butler | 2026-10-19 (11d) | Aceptada | `docs/adr/ADR-009-itch-butler.md` | `docs/DECISIONS.md:291` |
| ADR-010 | Ragdoll activo con RigidBody2D y articulaciones en lugar de CharacterBody2D | Origen 2026-10-07 (C1 y ADR-003/004); ratificada por el usuario el 2026-10-23 | Aceptada, [PENDIENTE: fecha de aprobación del docente] | `docs/adr/ADR-010-ragdoll-sin-characterbody2d.md` | `docs/DECISIONS.md:5-14` (C1); `src/stickman/segment.gd:2`; encargo del 2026-10-23 |
| ADR-011 | Godot 4.7.2 en lugar de 4.5 | Origen 2026-10-07 (`2097a68`, "initialize godot 4.7.2 project"); ratificada el 2026-10-23 | Aceptada, [PENDIENTE: fecha de aprobación del docente] | `docs/adr/ADR-011-godot-4-7-2.md` | `VERSIONS.md:7-8`; `project.godot:19`; encargo del 2026-10-23 |
| ADR-012 | Teclado leído del Input Map por tecla física (P3) | 2026-10-23 | Aceptada [PENDIENTE: commit de P3] | `docs/adr/ADR-012-input-map-tecla-fisica.md` | `project.godot:45-138`; `src/input/keyboard_input_provider.gd:1-14`, `:82-107` |
| ADR-013 | (Reservado) Pausa solo en partida local con el árbol en pausa | [PENDIENTE: al construir P1] | Propuesta [PENDIENTE: P1] | `docs/adr/ADR-013-pausa-local.md` | Contradice `docs/PLAN.md:251-252` ("`paused` prohibidos durante la partida"); a favor, `sc_pause.gd:44` (DT-18) |

## 13. Deuda técnica (DT), lecciones aprendidas (LA) y defectos (DF)

### 13.1 Deuda técnica

| ID | Descripción | Ubicación | Causa | Impacto | Plan y prioridad | Fuente |
|---|---|---|---|---|---|---|
| DT-01 | Quien va sobre una caja física que cae se separa hasta ~45 px en un cliente (22 en el anfitrión) | `BoxAuthority`, `LooseWeapon.Track` | El cliente arranca la caja con ~26 px/s y no modela el `LINEAR_DAMP` 0,2 del anfitrión | Solo en el nivel de prueba 201; aceptado por Erick el 2026-10-15 | Mandar la velocidad en el paquete o modelar el freno en `Track`. Baja | `docs/HANDOFF.md` 4.3; `docs/STATUS.md:4228-4242` |
| DT-02 | Pares M2 intermitentes por la granularidad del reloj de Windows (15,6 ms) | Escenarios M2 | Pruebas que leen tiempos muy justos | Gates repetidos (R-05) | Pruebas tolerantes al reloj sin bajar umbrales sin OK de Erick. Media | `docs/STATUS.md:4491-4494` |
| DT-03 | `perf4` mide con reloj de pared y depende de la carga de la máquina | `src/debug/scenarios/sc_perf4.gd` | Medida de tiempo real | Falsos fallos (DF-27, R-06) | [PENDIENTE: medida que no dependa de la carga]. Media | `docs/STATUS.md:1542-1545` |
| DT-04 | `src/debug/` (escenarios y `DebugHarness`) va entero en la build | `export_presets.cfg` (`exclude_filter`) | `smoke_build.ps1` usa `net_smoke` dentro de la build | Cientos de KB y `--scenario=` disponible en el exportado | Excluir `src/debug/scenarios/*` y usar `smoke_build.ps1 -Normal`. Baja | `docs/STATUS.md:2562-2567` |
| DT-05 | El `.exe` dice "Godot Engine" en sus propiedades y no lleva icono | `export_presets.cfg` (`application/modify_resources=false`, `application/icon=""`) | Hace falta `rcedit` (descarga sin aprobar) | Aspecto poco profesional en Windows | Aprobar `rcedit` y rellenar el preset. Baja | `docs/STATUS.md:2569-2570`; `docs/HANDOFF.md:33-35` |
| DT-06 | El zip no lleva `D3D12Core.dll`; el arranque con ventana en otro PC no está comprobado | Build (`project.godot:163` pide `d3d12`) | Sin probar las DLL del Agility SDK | Puede caer a Vulkan o no arrancar (R-09) | Comprobar en otro PC antes de v1.0.0. Alta | `docs/HANDOFF.md:32-34`; `docs/STATUS.md:2604-2606` |
| DT-07 | Credenciales de cliente de EOS dentro del `.pck`, extraíbles, y sandbox Live | `data/eos/credentials.cfg` (`include_filter`) | ADR-008 | Abuso posible de la organización de Epic (R-11) | Sandbox de desarrollo antes de publicar. Media | `docs/ITCH.md:21-24`; `docs/STATUS.md:4397` |
| DT-08 | Teclas escritas a mano fuera del Input Map: unirse en la sala (`ARENA_KB1_KEYS`, `ARENA_KB2_KEYS`), salir (Tab, Retroceso), Esc de los menús y el texto `PLAYER_HELP` | `device_join.gd:85-98`, `:113-114`; `match_menu.gd:33`; `lobby_menu.gd:363-366`; `debug_overlay.gd:12-20` | P3 solo pasó al Input Map las acciones de juego | Si alguien cambia una tecla en Project Settings, esas no la siguen | Leerlas del Input Map o derivarlas de las acciones. Media | `01` §10.5 |
| DT-09 | El mando no tiene acciones en el Input Map | `GamepadInputProvider.BUTTONS` (`gamepad_input_provider.gd:15-22`) | Botones como constantes | La columna Mando de la Tabla 21 sale de constantes, no de Project Settings | Añadir acciones de mando o declararlo en la Tabla 21. Baja | `01` §10.6 |
| DT-10 | Capas `projectile` (8) y `hazard` (12) con nombre pero sin ningún nodo | `project.godot:140-153`; `src/core/layers.gd:17`, `:21` | Los proyectiles van por rayos y las trampas por geometría | Capas vacías en la Tabla 22 | Quitarlas o marcarlas como reservadas. Baja | `03` §7 |
| DT-11 | La opción "sin habilidades" no se puede cambiar desde la sala | `device_join.gd:170-172`, `:389-415`; cajas en `arena_lobby.gd:285-298` | Solo existe H / LB en el lobby de paneles (`--classic-menu`) | Función que el jugador normal no ve | Añadir una caja en la sala o quitarla del documento. Baja | `01` §10.4 |
| DT-12 | `MatchMenu` dice al cliente "Dejas la partida y vuelves al menu principal", pero vuelve a su sala | `src/ui/match_menu.gd:43` | Texto anterior a la sala jugable | Texto que no coincide con lo que pasa | Cambiar el texto. Baja | `01` §10.3 |
| DT-13 | 34 avisos `WARNING: Nodes with non-equal opposite anchors ...` en la corrida de GUT | `tests/unit/test_hud.gd` (o el `Hud` que monta) | [DESCONOCIDO: origen exacto] | No hace fallar (solo cuenta `ERROR:`) | [PENDIENTE: decidir si se corrige]. Baja | `.out/logs/tests.log` (2026-10-23) |
| DT-14 | 6 nodos huérfanos al arrancar (no crecen) | Arranque | "no se ha buscado cuales son" | Ninguno medido | Buscarlos con `Performance`. Baja | `docs/STATUS.md:2497-2499` |
| DT-15 | Con mala red, el sonido y las chispas de un golpe de trampa salen una ida y vuelta tarde | `HitFeel` | El lanzamiento ya se predice; los efectos no | Efecto retrasado | Adelantarlos en `HitFeel`. Baja | `docs/HANDOFF.md` 4.3 |
| DT-16 | La espada y la lanza de otros jugadores no suenan al atacar, solo al conectar | Títere | El ataque del títere no viaja por la red | Falta un sonido en red | Mandar el inicio del ataque. Baja | `docs/HANDOFF.md` 4.3 |
| DT-17 | Un arma quieta bajo un ascensor que baja se queda dentro de la plataforma hasta que sube | Armas sueltas | — | Visual | Abierto. Baja | `docs/HANDOFF.md` 4.3 |
| DT-18 | Documentos desactualizados: `docs/PROTOCOL.md` (versión 7 y 20 frente a 23), "56 mapas", `docs/MAPAS.md:219` (jefes "no existen aun"), `docs/LORE.md:23`, `:61`, `:68`, `docs/PLAN.md` §9 y `:251-252`, cabecera de `docs/STATUS.md`, `VERSIONS.md:21-22`, `docs/DECISIONS.md:42` | `docs/` | El código avanzó sin actualizar los planes | Riesgo de incoherencia documento-build (R-07) | Corregir o marcar como históricos; ADR-013 para la pausa. Alta | `02` §1.2, §3.4; `03` §13; `05` §7.6 |
| DT-19 | P1 y P2 sin pruebas todavía | `tests/unit/`, `src/debug/scenarios/` | Aún no están construidas | Sin PU ni CP automáticos de pausa, `Reiniciar ronda` ni créditos | Añadirlos al construir P1 y P2. Alta | `04` §6 (DT-19) |
| DT-20 | `CREDITS.md` no menciona la licencia Apache 2.0 de rapier y salva y dice que no hay ningún archivo de fuente en el repo (GUT trae TTF con `OFL.txt`); no hay `README.md` ni `CHANGELOG.md` | `CREDITS.md:11`, `:38`; raíz del repo | Créditos escritos antes de revisar `THIRDPARTY.txt` | Atribución incompleta (guía 9.7) | Corregir `CREDITS.md` y crear `README.md` y `CHANGELOG.md` en I4. Alta | `02` §7.1, §7.4; `05` §4.3 |

### 13.2 Lecciones aprendidas

| ID | Área | Situación (qué ocurrió) | Impacto en el proyecto | Recomendación | Fuente |
|---|---|---|---|---|---|
| LA-01 | Física | Godot Physics separaba las articulaciones 13-39 px en un choque oblicuo a 2600 px/s (límite 6); una prueba A/B con umbrales numéricos llevó a Rapier 2D el primer día | El ragdoll aguanta; ~20 % más de coste por tick | Medir con umbrales antes de elegir el motor de física | ADR-002 (`docs/DECISIONS.md:119-176`); `4b064fa` |
| LA-02 | Pruebas | El código de salida de Godot no sirve como veredicto: un error de parseo o un `push_error` salen con 0 | Sin un criterio propio habría falsos verdes | Exigir log sin `ERROR:`, centinela y `gut.xml` | ADR-001 (`docs/DECISIONS.md:44-67`) |
| LA-03 | Red | Con los ajustes por defecto de ENet el anfitrión recibía 121 de 152 snapshots y el títere se congelaba | Corrección de la red el primer día | Probar con dos procesos desde la primera sub-fase de red (M2) | ADR-005; DF-15 |
| LA-04 | Pruebas de red | Los pares M2 fallaban por carreras del guion, no del juego (con N = 130 y p = 1 %, solo el 27 % de gates limpios) | Gates repetidos (R-05) | Esperar condiciones observables, variantes `_late` y reintento acotado | ADR-007 (`docs/DECISIONS.md:226-265`); `04` §5.2 (pruebas de red frágiles) |
| LA-05 | Rendimiento | `perf4` dio 1,14 ms con 6 procesos de Godot y 1,68-1,87 ms con 12-16; hoy falló con 1,745 ms | Gates rojos que no son del juego | Medir en máquina en silencio o con métricas que no dependan de la carga | `docs/STATUS.md:1542-1545`; DF-27 |
| LA-06 | Build | Las teclas de prueba K, R, F6 y F7 funcionaban en el juego exportado, también en red | Se podía volar en una partida online | Separar las herramientas de depuración con `OS.is_debug_build()` y probar el exportado pronto | `cc0e5b3`; DF-06 |
| LA-07 | Proceso | Los documentos de plan no se actualizaron con el código (`docs/PLAN.md` §9, `docs/PROTOCOL.md`, "56 mapas") | Incoherencias que la guía penaliza (R-07) | Actualizar la documentación en el mismo commit que el código | DT-18 |
| LA-08 | Herramientas | `git worktree remove` siguió el enlace `.tools` y borró el formateador de `main` | Restauración y procedimiento nuevo | Procedimiento fijo de borrado de copias | `docs/STATUS.md:1552-1554`; `docs/HANDOFF.md:159-165` |
| LA-09 | Entrada | El mando real de Erick tenía un desvío de −0,88 en X en reposo: se unía y corría solo | Calibración del reposo (`PadCalibration`) | Probar pronto con hardware real; los eventos sintéticos no bastan | `0537b38`; `docs/ESTILO.md:79-83` |
| LA-10 | Red local | En un PC con WSL la sala mostraba la IP del adaptador virtual y los broadcast no cruzaban de cable a Wi-Fi | Unirse fallaba (DF-08, DF-09) | Saltar adaptadores virtuales y preguntar directamente a la red /24 | `c09ad33`, `4ee6ef5` |
| LA-11 | Motor | Una constante `Array[PackedStringArray]` con literales cuelga Godot 4.7.2 al recorrerla | Cuelgue del motor (DF-22) | Evitar construcciones poco usadas del motor y aislar el caso en una prueba | `docs/STATUS.md:1674-1675` |
| LA-12 | Narrativa | La intro de L1 "se partía por la mitad" y se rehízo en tres rondas con el visto bueno de Erick | Un día más de trabajo (`7000834`) | Validar pronto con quien decide el gusto | `docs/STATUS.md:4501-4516` |

### 13.3 Defectos

Severidad estimada (la guía 13.6: crítica = cierre o bloqueo; alta = impide una funcionalidad; media = funciona con error
visible; baja = cosmética) [PENDIENTE: el equipo confirma severidad y prioridad]. "Resuelto" = corregido en el commit
indicado; pasa a "verificado" o "cerrado" solo tras comprobarlo en el build v1.0.0.

| ID | Título | Esperado / obtenido | Severidad | Estado | Versión / fecha | Commit de corrección | Fuente |
|---|---|---|---|---|---|---|---|
| DF-01 | Texto de ayuda siempre arriba | Que no estorbe / sale siempre arriba en partida | Baja | Cerrado: no es defecto (`Ayuda en pantalla` = `Si` por defecto; Erick lo quitó desde Opciones y no quiere cambiar el defecto) | Build del 2026-10-15 | — | `docs/PRUEBAS.md:8` |
| DF-02 | La escopeta empuja al que dispara pero no a quien le da | Que empuje al rival / cada perdigón es un golpe de 3 % con empuje calculado sobre 3 % | Media | Abierto | Build del 2026-10-15 | — | `docs/PRUEBAS.md:9`; `data/weapons/shotgun.tres:12-20` |
| DF-03 | La granada atraviesa al rival en vez de explotar | Explotar al tocarlo / solo choca con el mundo y explota al acabar la mecha (hecho a propósito en 6d) | Media | Abierto (pendiente de que Erick decida) | Build del 2026-10-15 | — | `docs/PRUEBAS.md:10` |
| DF-04 | Con la espada, saltando, no consigue atacar | Atacar en el aire / no ataca | Alta | Abierto (probable error; falta reproducirlo con un escenario) | Build del 2026-10-15 | — | `docs/PRUEBAS.md:11` |
| DF-05 | La intro "se partía por la mitad" | Caídas creíbles / el muñeco se doblaba en dos y Verde tiraba a Rojo sin tocarlo | Media | Resuelto | 0.2.0, 2026-10-21 | `7000834` | `docs/STATUS.md:4501-4515` |
| DF-06 | Teclas de prueba activas en el juego exportado | Sin herramientas de prueba / K lanzaba al propio stickman, también online | Alta | Resuelto | 2026-10-20 | `cc0e5b3` | Cuerpo de `cc0e5b3` |
| DF-07 | Errores al cerrar con el login de EOS a medias | Cierre limpio / líneas `ERROR` (`s_connectInterface is null`) | Baja | Resuelto | 2026-10-18 | `050a679` | Cuerpo de `050a679` |
| DF-08 | La sala mostraba una IP inalcanzable | La IP de la red local / la `172.20.64.1` del adaptador de WSL | Alta | Resuelto | 2026-10-17 | `c09ad33` | Cuerpo de `c09ad33` |
| DF-09 | Buscar partida no encontraba al anfitrión entre cable y Wi-Fi | Encontrarlo / los broadcast no llegaban | Alta | Resuelto | 2026-10-18 | `4ee6ef5` | Cuerpo de `4ee6ef5` |
| DF-10 | La víctima de la lava se hundía de más con mala red | Rebotar igual que sin lag / y = 231 en vez de 156 | Media | Resuelto | 2026-10-15 | `2e94b87` | `docs/STATUS.md:4091-4100` |
| DF-11 | Balas de más con mala red | Munición exacta / disparos fantasma (`guns2/lag` fallaba 5 de 5) | Media | Resuelto | 2026-10-14 | `07aa126` | Cuerpo de `07aa126` |
| DF-12 | Armas junto a trampas y armas que nunca reposan | Caer en sitio seguro / caían junto a trampas; una pistola sobre el ascensor del mapa 37 nunca reposaba | Media | Resuelto | 2026-10-14 | `03b9a93` | `docs/STATUS.md:4021-4025` |
| DF-13 | La ayuda se colaba en los resultados | Banda limpia / el texto de ayuda se veía detrás | Baja | Resuelto | 2026-10-12 | `b4440ea` | `docs/STATUS.md:2491` |
| DF-14 | Plataformas atravesables apiladas | Bajar o subir entre varias / no se podía | Alta | Resuelto | 2026-10-08 | `762bd95` | Cuerpo de `762bd95` |
| DF-15 | ENet perdía snapshots al conectar | Recibir todos / 121 de 152 y el títere 104 frames congelado | Alta | Resuelto | 2026-10-07 | `11f8059` (ADR-005) | `docs/DECISIONS.md:183-202` |
| DF-16 | Títere sin datos con latencia en dos tramos | Interpolación continua / casi siempre sin datos (100 ms de retraso fijo) | Media | Resuelto | 2026-10-07 | `ac0a5d0` | `docs/STATUS.md:1407` |
| DF-17 | Pulsaciones cortas perdidas | Contar toda pulsación / una de menos de un tick se perdía | Media | Resuelto | 2026-10-07 | `5ca950d` (`ButtonLatch`) | Cuerpo de `5ca950d` |
| DF-18 | El golpeado "saltaba" al levantarse | Levantarse suave / lo ponía de pie de golpe | Media | Resuelto | 2026-10-08 | `40118ca` | `docs/STATUS.md:1382-1385` |
| DF-19 | El títere del Blink se veía a medio camino | Desaparecer y aparecer / 1 de cada 4 se veía a 78,8 px de los extremos | Media | Resuelto | 2026-10-08 | `1113c47` | `docs/STATUS.md:2236-2242` |
| DF-20 | La embestida hacía de pértiga | Avance horizontal / salía 82-128 px hacia arriba | Media | Resuelto | 2026-10-08 | `7db44a8` | `docs/STATUS.md:2210-2212` |
| DF-21 | El stickman resbalaba parado | Quieto / 10 px cada 5 s (ahora 0,8 px) | Baja | Resuelto | 2026-10-13 | `611123b` | `docs/STATUS.md:3525-3526` |
| DF-22 | Godot 4.7.2 se cuelga con `Array[PackedStringArray]` | Recorrer la tabla / cuelgue (código -1073741819) | Crítica (del motor; evitada) | Resuelto con un rodeo (tabla plana `PackedStringArray`) | 2026-10-08 [DESCONOCIDO: commit exacto] | [DESCONOCIDO: commit exacto del lote de controles] | `docs/STATUS.md:1674-1675` |
| DF-23 | El anfitrión descartaba un disparo bueno tras un teletransporte (`pistol/m3`) | Aceptarlo / descartado con `ORIGIN` | Alta | Resuelto | 2026-10-13 | `b532b2b` | `docs/STATUS.md:3199-3214` |
| DF-24 | Armas flotando sobre cajas rompibles | Caer al suelo / quedaban a 64 px del suelo al romperse la caja | Media | Resuelto | 2026-10-13 | `b532b2b` | `docs/STATUS.md:3215-3217` |
| DF-25 | Jugador despegado de una caja que cae (cliente) | Seguir encima / 60-72 px (límite 60) | Media | Resuelto en parte (27-36 px); queda DT-01 | 2026-10-15 | `057ca91` | `docs/STATUS.md:4228-4236` |
| DF-26 | Pares de red intermitentes en M2 | Gate estable / fallos de tiempos distintos en cada gate; desde el 2026-10-19, 9 al día | Media (del banco de pruebas) | Abierto (mitigado con ADR-007) | Desde 2026-10-14 | `9998b97` (mitigación) | `docs/STATUS.md:4491-4494` |
| DF-27 | `perf4` falla con la máquina cargada | Media ≤ 1,5 ms / 1,745 ms el 2026-10-23 13:16 (p99 3,688) | Media (del banco de pruebas) | Abierto | Árbol con P3, 2026-10-23 | — | `.out/failures/resumen.txt`; `04` §3.3 |
| DF-28 | Gate verde sin el escenario nuevo | Escenario `lore_ending` en el gate / la edición de `gate.ps1` no se aplicó | Baja (de proceso) | Resuelto | 2026-10-19 | `352e5cf` | `docs/STATUS.md:4455-4457` |
| DF-29 | Opciones: el ratón no pulsaba `Volver` | Volver / la fila tomaba el clic como cambio de valor | Media | Resuelto | 2026-10-08 [DESCONOCIDO: commit exacto; probable `968cfb1`] | [DESCONOCIDO] | `docs/STATUS.md:1556`, `:1672-1673` |

## 14. Diagramas (DIAG)

Fuente PlantUML en `docs/diagramas/<nombre>.puml`; `tools/build_docs.ps1` genera `<nombre>.png` al lado
(`tools/build_docs.ps1:13-32`; PlantUML 1.2025.4). Los nombres de clases, nodos, señales y funciones de cada diagrama
son los del código. Hoy `docs/diagramas/` está vacía.

| ID | Tipo | Archivo | Qué muestra | Datos de | Capítulo |
|---|---|---|---|---|---|
| DIAG-01 | Casos de uso (UML) | `docs/diagramas/casos_uso.puml` | Actores (Jugador, Jugador remoto, Anfitrión, Epic Online Services, Sistema de archivos) y CU-01 a CU-11 con «include» y «extend» | §8 | 3.6 |
| DIAG-02 | C4 nivel 1 (contexto) | `docs/diagramas/c4_contexto.puml` | Super Stick Brawl, jugador local y remoto, otro PC (ENet UDP 24565; balizas UDP 24566 y 24567), Epic Online Services, itch.io | `03` §12.1 | 4.1 |
| DIAG-03 | C4 nivel 2 (contenedores) | `docs/diagramas/c4_contenedores.puml` | `super-stick-brawl.exe`, `super-stick-brawl.pck`, DLL de Rapier, de EOSG y del EOS SDK, `xaudio2_9redist.dll`, `user://` (`settings.cfg`, `eosg-cache`), zip de distribución | `03` §12.2 | 4.1 |
| DIAG-04 | C4 nivel 3 (componentes) | `docs/diagramas/c4_componentes.puml` | 5 autoloads (`NetManager`, `PlayerRegistry`, `MatchState`, `GameFeel`, `DebugHarness`), servicios estáticos (`Settings`, `ContentDB`, `AbilityDB`, `LevelCatalog`, `CmdArgs`, `MatchRules`, `Protocol`) y nodos de `Main` (entrada, mundo, reglas, autoridades, red, presentación, sala, análisis) con sus dependencias | `03` §1, §5, §12.3 | 4.1 |
| DIAG-05 | Clases (núcleo) | `docs/diagramas/clases_nucleo.puml` | Las 28 clases núcleo con atributos y métodos tipados, «signal» y asociaciones (`Main`, `RoundFlow`, `MatchState`, `NetManager`, `Stickman`, `Segment`, `InputRouter`, `CombatAuthority`, `Ability`…) | `03` §3.2 | 4.3 |
| DIAG-06 | Clases (jerarquías) | `docs/diagramas/clases_jerarquias.puml` | `Trap` → `MechProp` → `MechBoss` → `BossDoorkeeper`, `BossArmour`, `BossJester`, `BossThrone`; `Ability` y sus 4 subclases; `InputProvider` y sus 3 subclases; `Transport` → `EnetTransport`, `EosTransport`; recursos `AttackData`, `WeaponData`, `LevelDef`, `MechGuardian` | `03` §3.1-3.2 | 4.3 |
| DIAG-07 | Secuencia | `docs/diagramas/sec_golpe_fuerte.puml` | Golpe fuerte que conecta: `InputRouter` → `AttackController` → `Hitbox` → `Stickman.hit_proposed` → `CombatAuthority` → `NetManager` → `Knockback` → `HIT_COMMIT` → `MatchState.percent_changed` → `Hud` | `03` §11.a | 4.3 |
| DIAG-08 | Secuencia | `docs/diagramas/sec_ko_reaparicion.puml` | KO, pérdida de vida, reaparición invencible y fin de partida: `MatchReferee._report_own_kos` → `_host_ko` → `MatchState.player_ko` → `SpawnManager` → `RoundFlow.host_end_round` → `ResultsOverlay` | `03` §11.b | 4.3 |
| DIAG-09 | Secuencia | `docs/diagramas/sec_habilidad_blink.puml` | Movimiento especial: `AbilityController._try_use` → `AbilityBlink.prepare` / `start` → `Stickman.teleport` → `AbilityAuthority` → anfitrión (`ABILITY` o `ABILITY_DENIED`) | `03` §11.c | 4.3 |
| DIAG-10 | Secuencia | `docs/diagramas/sec_guardar_opcion.puml` | Guardado de una opción: `MatchMenu` → `Options._step` → `Settings.set_value` → `Options._save_if_dirty` → `Settings.save` → `user://settings.cfg` | `03` §11.d | 4.3 |
| DIAG-11 | Estados (jugador) | `docs/diagramas/est_stickman.puml` | Máquina compuesta del stickman: control y aturdimiento (CONTROL, LANZADO-FLOJO, FLINCH, RECUPERANDO), `Jump.Action`, `AttackController.Phase` con la carga del golpe fuerte, `ShieldController.State`, habilidad (LISTA, ACTIVA, EN COOLDOWN) y vida (EN JUEGO, KO, INVENCIBLE, ELIMINADO). No hay un `enum` único: los nombres en mayúsculas sin código son descriptivos | `01` §3.1; `03` §4.4-4.5 | 4.3 |
| DIAG-12 | Estados (enemigo) | `docs/diagramas/est_guardian.puml` | Guardián (`MechBoss`): REPOSO → AVISO → ATAQUE → REPOSO cada `period_ms` y MAREADO (aguante 0, `stun_ms` 3000). Estados descriptivos: el código los saca de funciones puras de la hora | `02` §3.3; `03` §4.6 | 4.3 |
| DIAG-13 | Estados (ciclo del juego) | `docs/diagramas/est_ciclo_partida.puml` | `MatchState.Phase` (`LOBBY`, `LOADING`, `COUNTDOWN`, `PLAYING`, `ROUND_END`, `MATCH_END`) con las guardas de `RoundFlow` y `MatchReferee`; [PENDIENTE: estado de pausa de P1] | `03` §4.1 | 4.3 |
| DIAG-14 | Estados (menú de partida) | `docs/diagramas/est_menu_partida.puml` | `MatchMenu.View` (`LIST`, `CONFIRM`, `OPTIONS`) y cerrado; [PENDIENTE: `Reiniciar ronda` de P1] | `03` §4.7 | 4.3 |
| DIAG-15 | Estados (sesión de red) | `docs/diagramas/est_sesion_red.puml` | `NetManager.Mode` (`OFFLINE`, `HOSTING`, `CONNECTING`, `CLIENT`) con sus motivos de fin | `03` §4.2 | 4.3 |
| DIAG-16 | Actividades (core loop) | `docs/diagramas/act_core_loop.puml` | Unirse → color y nivel → eliminar a un amigo → cuenta atrás → pelear (golpes, armas, habilidades, trampas, guardián) → KO y reaparición → ¿queda uno o se acabó el tiempo? → resultados → sala; carriles Jugador y Anfitrión | `01` §1.4, §2 | 4.3 |
| DIAG-17 | Flujo de pantallas | `docs/diagramas/flujo_pantallas.puml` | Arranque → `IntroOverlay` (primera vez) → sala (`ArenaLobby`) ↔ `LobbyMenu` ↔ `Options` ↔ `ControlsScreen`; `JoinOverlay`, `CodeOverlay`; sala → `CountdownOverlay` y `Hud` ↔ `MatchMenu` → `ResultsOverlay` → sala; `EndingOverlay`; [PENDIENTE: pausa P1 y créditos P2] | `01` §1.2-1.4 | 2.6 |
| DIAG-18 | Escenas | `docs/diagramas/escenas.puml` | `main.tscn` como única escena; `LevelLoader` instancia `level_*.tscn` o `LevelBuilder.build(def)` bajo `World/LevelSlot` al recibir `MatchState.phase_changed`, sin `change_scene_to_*` | `03` §2.1, §2.6 | 4.4 |
| DIAG-19 | Árbol de nodos | `docs/diagramas/arbol_main.puml` | Árbol de `Main`: los nodos de `main.tscn` y los que se crean por código (`Main/UI/*`, autoridades, `ArenaLobby`) | `03` §2.2-2.3 | 4.4 |
| DIAG-20 | Árbol de nodos | `docs/diagramas/arbol_stickman.puml` | `P<id>_L<vida>`: 11 `Segment`, 10 `PinJoint2D`, `Hitbox`, 3 `Hurtbox`, `View`, `ShieldView` | `03` §2.5 | 4.4 |
| DIAG-21 | EDT | `docs/diagramas/edt.puml` (`@startwbs`) | Los paquetes de §3 | §3 | 1.4 |
| DIAG-22 | Gantt | `docs/diagramas/gantt.puml` (`@startgantt`) | I1 a I4 con fechas reales y los hitos H-01 a H-08 | §1, §2 | 1.5 |
| DIAG-23 | Core loop (GDD) | `docs/diagramas/core_loop_gdd.puml` | Bucle corto del jugador: pelear → subir el % del rival → lanzarlo fuera → ganar o perder vidas → coger armas y usar la habilidad | `01` §2 | 2.3 |
| DIAG-24 | Mapa del nivel completo | `docs/diagramas/mapa_nivel_160.puml` | Mapa 160 `La puerta del castillo`: sólido, 3 atravesables, 4 puntos de aparición, zona del Portero `Rect2(-480, -400, 960, 400)`, ondas y zona de muerte | `02` §1.4, §3 | 2.5 |
| DIAG-25 | Wireframe | `docs/diagramas/wf_sala.puml` (`@startsalt`) | Sala `LOCAL` y `ONLINE` con las cajas y sus rótulos | `01` §1.6 | 2.6 |
| DIAG-26 | Wireframe | `docs/diagramas/wf_menu_principal.puml` | `LobbyMenu` [PENDIENTE: botón `Créditos` de P2] | `01` §1.5 | 2.6 |
| DIAG-27 | Wireframe | `docs/diagramas/wf_hud.puml` | `Hud`: paneles abajo y reloj arriba | `01` §8 | 2.6 |
| DIAG-28 | Wireframe | `docs/diagramas/wf_menu_partida.puml` | `MatchMenu` [PENDIENTE: pausa y `Reiniciar ronda` de P1] | `01` §1.5 | 2.6 |
| DIAG-29 | Wireframe | `docs/diagramas/wf_opciones.puml` | `Options`: las 12 filas, `Nombre` y `Director de armas (anfitrion)` | `01` §1.5 | 2.6 |
| DIAG-30 | Wireframe | `docs/diagramas/wf_resultados.puml` | `ResultsOverlay`: `GANADOR` con la ceremonia, `EMPATE`, `FIN DE LA PARTIDA` (victoria y derrota) | `01` §1.2 | 2.6 |
| DIAG-31 | Wireframe | `docs/diagramas/wf_creditos.puml` | Pantalla de créditos [PENDIENTE: P2] | — | 2.6 |
| DIAG-32 | Mapa de calor de riesgos | `docs/diagramas/mapa_calor_riesgos.puml` (`@startsalt`) | P frente a I de R-01 a R-15 | §11 | 1.6 |
| DIAG-33 | Burndown | `docs/diagramas/burndown.puml` | Puntos restantes por iteración (270 → 159 → 67 → 14 → 0) [PENDIENTE: comprobar que PlantUML 1.2025.4 dibuja la gráfica; si no, tabla] | §7 | 7.4 |

## 15. Integrantes

Grupo de **3 integrantes**, confirmado por el usuario el 2026-10-23. Con 3, la Tabla 4 de la guía hace opcionales el
nivel 3 de C4, los ADR, el informe de rendimiento y las métricas de velocidad y burndown (`guia_parcial.txt:216-282`).
**Se entregan los cuatro** para la bonificación de la sección 18.3 (+0,1 cada uno) y se dice así en el capítulo 1. Roles
decididos por el usuario el 2026-10-23. En git hay un solo autor (Erick): las contribuciones de Daniel y Andres empiezan
en I4 (revisión de PR, casos funcionales, playtesting, documentación, release) [PENDIENTE: registrar sus PR y commits].

| Integrante | Nombre | Usuario de GitHub | Rol | Responsable de (para RACI, EDT y riesgos) | Commits en `main` |
|---|---|---|---|---|---|
| Integrante 1 | Erick Ocampo | `KENSHIN11083012` | Líder técnico y desarrollo | Motor, stickman y física, red, combate, armas, habilidades, niveles, jefes, audio y arte por código, persistencia, build y exportación, gate | 148 (coautoría de agentes Claude Code) |
| Integrante 2 | Daniel Arteaga | [PENDIENTE] | Calidad y pruebas | Plan de pruebas, ejecución de casos funcionales en el build, playtesting con 5 testers y SUS, registro de defectos, rendimiento (FPS), revisor de PR | 0 |
| Integrante 3 | Andres Rodriguez | [PENDIENTE] | Diseño y documentación | GDD, requisitos, diagramas UML y C4, manuales, notas de versión, release v1.0.0 y video demo, revisor de PR | 0 |

Patrocinador y cliente: el docente, Yeison Sanabria Ascanio (`portada.md`; `guia_parcial.txt:8`). Institución: Fundación
de Estudios Superiores Comfanorte (FESC). Asignatura: Diseño Multimedia y Videojuegos. Fecha del documento: 23 de octubre
de 2026. Descarga pública del juego: https://kenshin1108.itch.io/super-stick-brawl. Decisión del usuario (2026-10-23):
el gate completo, la release v0.3.0/v1.0.0 y la subida a itch.io se hacen en el PC de referencia (Ryzen 7 7800X3D); en
el PC de la documentación (Ryzen 3 PRO 4350G) `perf4` da 1,745 y 1,756 ms por tick (umbral 1,5 ms; presupuesto 8,33 ms).

## 16. Glosario de términos y siglas

### 16.1 Términos

| Término | Definición en este proyecto | Fuente |
|---|---|---|
| Ragdoll activo | Personaje hecho de cuerpos rígidos unidos por articulaciones que se mantiene de pie con músculos simulados | `src/stickman/stickman.gd:3`; ADR-004 |
| `RigidBody2D` | Cuerpo rígido de Godot que mueve el motor de física; cada `Segment` del stickman lo es | `src/stickman/segment.gd:2` |
| `PinJoint2D` | Articulación de Godot que une dos cuerpos por un punto; el stickman tiene 10 | `src/stickman/stickman_builder.gd:50-60` |
| Rapier 2D | Motor de física 2D (GDExtension Godot Rapier Physics 2D 0.36.0) usado en lugar de Godot Physics | `project.godot:159`; ADR-002 |
| Tick | Paso fijo de física: 1/120 s | `project.godot:157` |
| % de daño | Porcentaje acumulado de la víctima; cuanto más alto, más lejos sale lanzada | `src/autoload/match_state.gd:10-14` |
| Knockback (KB) | Fuerza de lanzamiento de un golpe, calculada con `Knockback.compute` | `src/combat/knockback.gd:45-55` |
| Flinch | Sacudida sin lanzamiento cuando el knockback es menor de 30 | `knockback.gd:14-16` |
| Aturdimiento (hitstun) | Tiempo sin control tras un golpe, entre 0,1 y 1,2 s | `knockback.gd:12`, `:33-39` |
| Coyote | Margen de 12 ticks para saltar desde el suelo después de dejar un borde | `data/stickman_config.tres:53` |
| Buffer de salto | Una pulsación de salto sigue valiendo 18 ticks si se aterriza después | `data/stickman_config.tres:54` |
| Plataforma atravesable | Plataforma de la capa `world_oneway` que se cruza desde abajo y se baja con abajo + saltar | `src/core/layers.gd:9-11` |
| Zona de muerte (`blast_rect`) | Rectángulo del nivel; salir de él con la cadera cuesta una vida | `src/levels/level.gd:66-67` |
| Vida (stock) | Cada una de las 3 oportunidades por ronda | `src/core/match_rules.gd:14` |
| KO | Pérdida de una vida al salir de la zona de muerte | `src/game/match_referee.gd:201-222` |
| Invencibilidad | 2000 ms tras reaparecer en los que no se recibe daño | `match_rules.gd:18` |
| Anfitrión (host) | PC que decide la partida (fases, golpes, KO, armas); en local, el propio PC | `src/autoload/net_manager.gd:10-11`; ADR-005 |
| Cliente | PC que se une a la partida de un anfitrión | `net_manager.gd:22-27` |
| Títere (`StickmanPuppet`) | Dibujo sin física del jugador de otro PC, movido por snapshots | `src/stickman/stickman_puppet.gd:1-12` |
| Snapshot | Pose de un jugador (74 bytes) que se envía 30 veces por segundo por un canal no fiable | `src/net/ragdoll_relay.gd:1-16` |
| RPC | Llamada remota de Godot; el juego tiene 6, todas en `NetManager` | `net_manager.gd:371-422` |
| Sala de entrada | Vestíbulo jugable (`ArenaLobby`) con el que abre el juego; hace de menú principal | `src/lobby/arena_lobby.gd:1-56` |
| Caja (de la sala) | Objeto de la sala que se golpea o en el que se entra para elegir color, nivel o modo de red (`LobbyCrate`, `LobbyBox`) | `arena_lobby.gd:19-42` |
| Guardián | Jefe del tema Jefes: trampa viva con patrón propio que se marea pero no muere (`MechBoss`) | `src/levels/mechanics/mech_boss.gd:3-13` |
| Aguante / mareo | Puntos que pierde un guardián o una pieza al recibir golpes; a 0 el guardián queda mareado 3000 ms | `src/levels/mechanics/mech_guardian.gd:13-17` |
| Trampa | Pieza del nivel que suma % y lanza como un golpe sin atacante; nunca mata sola | `src/levels/traps/trap.gd:3-4` |
| Mecánica de mapa | Pieza del nivel que cambia el terreno (plataformas, cintas, paredes, pilares, péndulos) | `02` §2.3 |
| Corona | Símbolo del lore que lleva el ganador de la partida anterior | `src/fx/crown.gd:2-5`; `docs/LORE.md:17-23` |
| Narrativa muda | Historia contada sin texto, solo con escenas y fondos (intro, mural, ceremonia, final oculto) | `docs/LORE.md:3-5` |
| Director de armas | Parte del anfitrión que decide qué arma cae y dónde con criterios de Teoría de Decisiones | `src/weapons/weapon_director.gd:1-41` |
| Input Map | Lista de acciones de entrada de Project Settings; tras P3 contiene las 18 acciones `kb1_*` y `kb2_*` | `project.godot:45-138` |
| Tecla física (`physical_keycode`) | Código de tecla que no depende de la distribución del teclado | `src/input/keyboard_input_provider.gd:1-14` |
| KB1 / KB2 | Las dos mitades del teclado para dos jugadores (KB1 con ratón) | `src/input/input_router.gd:27-33` |
| Autoload | Nodo global que Godot carga al arrancar; el juego tiene 5 | `project.godot:21-27` |
| Señal (signal) | Aviso de Godot entre nodos; todas las conexiones del juego se hacen por código | `03` §5 |
| Escena (`.tscn`) | Archivo de nodos de Godot; el juego tiene 9 (`main.tscn` y los niveles hechos a mano) | `03` §2.1 |
| Recurso (`.tres`) | Archivo de datos de Godot (`Resource`); 114 en `data/` | `03` §8.1 |
| `user://` | Carpeta del usuario del juego (en Windows, `%APPDATA%\stick-brawl\` según Godot; sin comprobar en un PC con el exportado) | `project.godot:17-18`; `03` §8.3 |
| Gate | `tools\gate.ps1`: import, lint, formato, GUT, escenarios M1 y pares M2; ningún commit sin gate en verde | `tools/gate.ps1:1`; `CLAUDE.md:31` |
| Escenario (`sc_*`) | Prueba que juega dentro de `Main` con entrada simulada y termina con un veredicto | `src/debug/scenarios/`; `04` §2.1 |
| M1 / M2 | Escenarios de un proceso headless (M1) y pares de red de 2 o 3 procesos en tiempo real (M2) | `04` §2.1 |
| Intermitente | Par M2 que falla y pasa 5 de 5 al repetirlo (ADR-007) | `tools/gate.ps1:3-29` |
| Sub-fase | Unidad de trabajo: 1 objetivo, como mucho 6 archivos nuevos, 1 gate y 1 commit | `CLAUDE.md:14` |
| Teoría de Decisiones | Asignatura cuyo proyecto de aula se ve en el juego (panel F2 y director de armas) | `docs/HANDOFF.md:11-12`; `docs/DECISIONES.md` |

### 16.2 Siglas

| Sigla | Significado |
|---|---|
| ADR | Registro de decisión de arquitectura (*Architecture Decision Record*) |
| C4 | Modelo de arquitectura en cuatro niveles: contexto, contenedores, componentes y código |
| CP | Caso de prueba funcional |
| CU | Caso de uso |
| DF | Defecto |
| DoD / DoR | Definición de terminado / definición de listo |
| DT | Deuda técnica |
| EDT | Estructura de desglose del trabajo |
| ENet | Biblioteca de red UDP que usa Godot para IP y red local |
| EOS / EOSG | Epic Online Services / extensión de Godot para EOS (EOSG 2.3.1) |
| GDD | Documento de diseño del juego (*Game Design Document*) |
| GUT | Godot Unit Test, complemento de pruebas unitarias (9.7.1) |
| HU | Historia de usuario |
| HUD | Información en pantalla durante la partida (*Heads-Up Display*) |
| LA | Lección aprendida |
| LAN | Red local |
| MoSCoW | Prioridad Must, Should, Could, Won't |
| PU | Prueba unitaria |
| PT | Hallazgo de playtesting |
| RACI | Matriz de responsables: responsable, rinde cuentas, consultado, informado |
| RF / RNF / RN | Requisito funcional / requisito no funcional / regla de negocio |
| SemVer | Versionado semántico (MAYOR.MENOR.PARCHE) |
| SUS | *System Usability Scale*, cuestionario de usabilidad (Brooke, 1996) |
| WIP | Trabajo en curso (*work in progress*); aquí, como mucho 3 agentes |

## 17. Pendientes que dependen de personas

1. Confirmar si el grupo es de 3 o de 4, y los nombres, roles y usuarios de GitHub de los integrantes 2 a 4
   (`docs/parcial/portada.md:7-10`); poner responsables en la EDT, la RACI y los riesgos.
2. Fecha de entrega, fecha de sustentación y fecha de aprobación del acta (docente).
3. Aprobación del docente de ADR-010 (sin `CharacterBody2D`) y ADR-011 (Godot 4.7.2).
4. Construir P1 (pausa local y `Reiniciar ronda`) con su ADR-013, sus pruebas y CP-07, CP-08.
5. Construir P2 (`Créditos`) y decidir si el botón va en `LobbyMenu` o en `MainMenu`; corregir `CREDITS.md` (Apache 2.0
   de rapier y salva; fuentes de GUT) y conseguir los textos de licencia del EOS SDK y de `xaudio2_9redist.dll`.
6. Confirmar el nivel completo (160 propuesto; alternativa 163).
7. Confirmar MoSCoW, puntos retrospectivos, P e I de los riesgos y severidad y prioridad de los defectos.
8. Hacer commit de P3 y pasar un gate completo en verde con P1, P2 y P3 (el del 2026-10-23 13:16 falló en `perf4`).
9. Equipo de referencia completo y medición de FPS con el monitor del panel Debugger (3 repeticiones, 2 escenarios).
10. Playtesting con 5 testers externos, cuestionario SUS y hallazgos PT-xx.
11. Ejecutar los CP en el build v1.0.0 (versión, fecha, quién) con su evidencia E-xx; probar EOS con credenciales.
12. Estrategia de ramas y pull requests para I4 (la guía pide al menos 8 PR revisados).
13. Tags anotados `v0.x.0` y `v1.0.0`, release de GitHub con el zip, `README.md` y `CHANGELOG.md`.
14. Decidir los defectos abiertos DF-02 (escopeta), DF-03 (granada) y DF-04 (espada en el aire).
15. Escuchar los 59 efectos de sonido y dar el visto bueno.
16. Tablero Kanban y canal de comunicación (enlaces).
17. Moodboard y bocetos o capturas para las fichas de personaje.
18. URL pública de itch.io, si las builds 0.1.0 y 0.2.0 se subieron de verdad, y visibilidad del repositorio en GitHub.
19. Probar el zip en otro PC (D3D12, icono) y con mandos reales.

Recuento de este registro: 4 iteraciones, 8 hitos, 50 paquetes de EDT (niveles 1 a 3), 50 RF, 16 RNF, 20 RN, 50 HU
(270 puntos), 11 CU, 92 PU, 62 CP, 15 R, 13 ADR, 20 DT, 12 LA, 29 DF, 33 DIAG, 4 integrantes, 44 términos y 24 siglas.

## 18. Revisión crítica del registro (2026-10-23)

Comprobado contra la guía (secciones 4, 5, 6, 10, 13.7, 17 y 18) y los inventarios `01` a `05`, solo leyendo código y
git:

- Mínimos de la Tabla 4 para 4 integrantes: se cumplen todos (15 RF → 50; 6 RNF → 16, con los cuatro obligatorios:
  RNF-01, RNF-04, RNF-07, RNF-08; 5 RN → 20; 15 HU → 50; 5 CU → 11, con movimiento especial CU-02 y persistencia y flujo
  de pantallas CU-04 y CU-01; 15 PU → 92; 20 CP → 62; 8 riesgos → 15; 3 ADR → 13; 4 hitos → 8; 3 iteraciones → 4;
  5 lecciones → 12).
- Hacia adelante: los 50 RF y los 16 RNF tienen al menos un PU o un CP (tabla §4.3 y §5.1); las referencias son
  simétricas (cada PU y CP que cita un RF aparece en la fila de ese RF, y cada HU que cita un RF está en su origen).
- Las 92 PU existen con ese archivo, esa función y esa línea en `tests/unit/`; todas salvo PU-80 y PU-81 (P3, sin
  commit) están ya en `7000834` y `76e0963`. Los 79 escenarios `sc_*` citados existen en `src/debug/scenarios/`; todos
  están en `tools/gate.ps1` (M1 o M2) salvo `sc_eos_room`, que el registro ya marca como fuera del gate (CP-49).
  Semillas y casos M2 citados coinciden con `tools/gate.ps1` (98 escenarios M1 con 262 corridas; 176 pares M2 de 56
  escenarios).
- Los 89 commits citados existen y sus fechas coinciden con `git log`; los recuentos por iteración (55, 67 y 26), los
  tags `fase-0` … `fase-4`, las líneas `Gate:` de `deff375`, `9e07bd7`, `7000834` y `76e0963`, el `.out/gut.xml`
  (1968 pruebas, 0 fallos) y la medida de `perf4` del 2026-10-23 (1,745 ms, p99 3,688) también.
- IDs únicos y consecutivos en todos los prefijos; ninguna referencia a un ID que no exista.
