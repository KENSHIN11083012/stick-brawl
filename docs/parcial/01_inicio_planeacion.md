# 1. Inicio y planeación

Este capítulo fija qué se construye y cómo se organiza el trabajo: acta de constitución, interesados, metodología,
EDT, estimación, cronograma, riesgos y matriz RACI. Las fechas son días calendario de 2026. El día 1 del proyecto es el
7 de octubre, fecha del primer commit (`2097a68`, "chore: initialize godot 4.7.2 project").

## 1.1 Acta de constitución

### 1.1.1 Proyecto y juego

- Proyecto: Super Stick Brawl, documentación de ingeniería y build del videojuego. Parcial de Diseño Multimedia y Videojuegos, Fundación de Estudios Superiores Comfanorte (FESC).
- Juego: *Super Stick Brawl*. Juego de lucha de plataformas 2D para 2 a 4 jugadores. Los luchadores son stickmen con física de ragdoll, el daño se acumula en % y gana quien conserva vidas. Caen armas durante la partida y cada color de jugador tiene una habilidad.
- Nombre técnico del repositorio: `stick-brawl`. El nombre del juego se fijó en la sub-fase 11a (`9a85923`, 2026-10-18).
- Repositorio: [https://github.com/KENSHIN11083012/stick-brawl](https://github.com/KENSHIN11083012/stick-brawl). Página de descarga: [https://kenshin1108.itch.io/super-stick-brawl](https://kenshin1108.itch.io/super-stick-brawl).
- Versión que se entrega: v1.0.0, exportada para Windows x86_64. Versión actual en `project.godot`: 0.2.0 (`76e0963`, 2026-10-21).

### 1.1.2 Objetivo general

Entregar la versión 1.0.0 de Super Stick Brawl, hecha en Godot 4.7.2 con GDScript, con su build de Windows, su
repositorio y este documento, de modo que todo lo documentado exista en el build y todo lo que se ve en el build esté
documentado y trazado hasta una prueba con resultado, antes de la fecha de entrega [PENDIENTE: fecha y hora límite que
fije el docente].

### 1.1.3 Objetivos específicos

Cada objetivo dice con qué se comprueba.

1. Añadir la pausa de la partida local y la opción `Reiniciar ronda` del menú de partida (RF-06, RF-07; sub-fase P1), y el botón `Créditos` con su pantalla (RF-11; sub-fase P2). Se comprueba con CP-07, CP-08 y CP-12 ejecutados en el build v1.0.0.
2. Dejar el mapa 160 `La puerta del castillo`, con el guardián `BossDoorkeeper`, jugable de principio a fin en el exportado y con los cinco elementos de la Tabla 3 de la guía. Se comprueba con CP-39 en el build v1.0.0.
3. Llegar al commit del tag `v1.0.0` con el gate completo en verde: import, lint, formato, 100 % de las pruebas GUT, escenarios M1 y pares de red M2 (RNF-10). Se comprueba con la línea `Gate:` de ese commit (CP-61).
4. Medir el rendimiento frente a RNF-01 (FPS medio de 60 o más y mínimo de 30 o más en el mapa 160 con 4 jugadores) y RNF-02 (media de 1,5 ms o menos por tick de física con 4 stickmen). Se comprueba con CP-57 y CP-56, tres mediciones cada uno en el equipo de referencia.
5. Hacer playtesting con al menos 5 testers externos: el 80 % o más completa una partida local sin ayuda y el SUS medio es de 68 o más (RNF-04; Brooke, 1996). Se comprueba con CP-59 y sus hallazgos.
6. Publicar la release `v1.0.0` de GitHub con tag anotado, el zip de Windows y sus notas, y comprobar que el zip arranca en Windows 10 y en Windows 11 sin Godot instalado (RNF-07). Se comprueba con el hito H-07 y con CP-58.
7. Trazar el 100 % de los RF y RNF hasta una prueba con resultado. Se comprueba con la matriz de trazabilidad (@tab:trazabilidad) y su resumen de cobertura (@tab:cobertura).

### 1.1.4 Justificación

La guía pide un videojuego en Godot y la documentación de ingeniería que lo respalda. Super Stick Brawl cumple ese
encargo y además es el proyecto de aula de la asignatura Teoría de Decisiones de Erick Ocampo: el panel F2 y el
director de armas aplican sus métodos dentro de la partida (RF-31, RF-48).

El tipo de juego obliga a resolver los problemas que la guía evalúa. La física decide la jugabilidad: cada stickman es
un ragdoll de 11 cuerpos rígidos y 10 articulaciones (RF-26). Hay movimientos especiales con su acción del Input Map
(RF-18, RF-19, RF-22 a RF-25, RF-47). La red usa al anfitrión como autoridad (RF-44 a RF-46). Las pruebas automáticas
comprueban que una mecánica da el mismo resultado en local y en red.

Las iteraciones I1 a I3 (2026-10-07 a 2026-10-21) dejaron el juego en la versión 0.2.0. Partir de esa base permite
dedicar la cuarta iteración a lo que falta para la guía: la pausa local y el reinicio de ronda (P1), la pantalla de
créditos (P2), las teclas en el Input Map (P3), las pruebas en el build, el playtesting y este documento.

### 1.1.5 Alcance de la versión 1.0.0

El alcance es la base de los requisitos del capítulo 3. Cada funcionalidad lleva sus RF; las marcadas como pendientes
se construyen en I4.

- Sala de entrada jugable (`ArenaLobby`) como pantalla de inicio: cada dispositivo une a su jugador y el color y el nivel se eligen golpeando cajas (RF-01, RF-03).
- Menú de la sala `LobbyMenu` (Esc o Start), que hace de menú principal. El menú clásico `MainMenu` solo sale con `--classic-menu` (RF-02, RF-12).
- Partida: empieza al eliminar a un amigo en la sala, cuenta atrás, menú de partida `MatchMenu`, resultados y regreso a la sala (RF-04, RF-05, RF-08).
- Pausa en partida local y opción `Reiniciar ronda` (RF-06, RF-07). Pendiente: P1.
- Opciones y pantalla de controles (RF-09, RF-10). Pantalla de créditos (RF-11). Pendiente: P2.
- Combate tipo Smash: % de daño y knockback, 3 vidas, KO y reaparición, victoria, derrota y empate, y HUD (RF-13 a RF-16).
- Stickman ragdoll activo sobre Rapier 2D: correr, saltar, doble salto, golpe fuerte cargado, escudo y apuntado (RF-17 a RF-21, RF-26).
- Una habilidad por color: `Embestida`, `Blink`, `Pisoton` y `Onda de choque` (RF-22 a RF-25).
- 19 armas que caen durante la partida y director de armas con criterios de Teoría de Decisiones (RF-27 a RF-31).
- 60 niveles jugables (5 escenas del tema `Clasico` y 55 mapas `LevelDef`), trampas, mecánicas de mapa, niveles de prueba y cuatro guardianes del trono. Nivel completo de la Tabla 3: mapa 160 `La puerta del castillo` (RF-32 a RF-36).
- Música y 59 efectos de sonido generados por código (RF-37, RF-38).
- Narrativa muda: introducción, ceremonia de la corona, mural de la sala, fondos por tema y final oculto (RF-39 a RF-42).
- Persistencia de ajustes y progreso en `user://settings.cfg` (RF-43).
- Red local (crear, buscar y unirse por IP), internet con Epic Online Services y manejo de desconexiones (RF-44 a RF-46).
- Dos teclados y mandos por PC, con las teclas del teclado en el Input Map (`kb1_*`, `kb2_*`) (RF-47). P3 está hecho en el árbol de trabajo, sin commit.
- Panel de análisis F2, ayuda en pantalla, datos de red, respuesta visual a los golpes y cámara de grupo (RF-48 a RF-50).
- Entregables: build de Windows x86_64 en zip, repositorio con las pruebas y los diagramas fuente, este documento en PDF y video demo [PENDIENTE: enlace del video].

### 1.1.6 Fuera de alcance

Lo siguiente no se construye en la v1.0.0 y no figura como requisito:

- Colisión sólida entre los cuerpos de jugadores distintos: el contacto es solo por golpes.
- Bots o jugadores controlados por el juego.
- Matchmaking público, espectadores, servidor dedicado, migración del anfitrión, unión a mitad de partida y reconexión.
- Pausa en partidas en red. Solo hay pausa en partida local (RN-17).
- Anti-trampas más allá de las validaciones del anfitrión.
- Agarres e influencia direccional (DI) de Smash.
- Equipos y modo por rondas: una partida es una sola ronda (`rounds_per_match = 1` en `src/game/round_flow.gd`).
- Remapeo de controles dentro del juego. La pantalla `CONTROLES` es de solo lectura; con P3 las teclas se cambian en Project Settings > Input Map.
- Editor de niveles.
- Exportación web o móvil. Solo hay build de Windows.
- Mapas de los temas Desierto, Invierno y Oeste. Los temas existen en el código, pero no tienen mapas y no salen en el juego.
- Más armas o más mapas (descartado por Erick el 2026-10-14).
- Mapas por tema con las piezas físicas (cajas, barriles, hielo, cadenas y plataforma colgada). Esas piezas solo están en el nivel de prueba 201 (RF-35).
- Arte definitivo, icono dentro del `.exe` y video de introducción hecho con IA. La introducción se hizo por código.
- El informe del proyecto de aula de Teoría de Decisiones, que se entrega en esa asignatura.

La lista de fuera de alcance del plan inicial (`docs/PLAN.md`, sección 9) está desactualizada: el escudo, el apuntado
con ratón y más de 8 armas sí se construyeron y están en el alcance (RF-20, RF-21, RF-28 a RF-30).

### 1.1.7 Supuestos

- El docente acepta Godot 4.7.2 (ADR-011) y el ragdoll de cuerpos rígidos sin `CharacterBody2D` (ADR-010) [PENDIENTE: aprobación escrita del docente]. Si no los acepta, se materializan R-01 y R-02.
- Hay al menos 5 testers externos disponibles en I4 [PENDIENTE: nombres o perfiles de los testers].
- El PC de referencia (Ryzen 7 7800X3D) está disponible para el gate completo, la exportación y la release, sin otras cargas abiertas mientras corre el gate.
- La build de v1.0.0 lleva las credenciales de EOS (`data/eos/credentials.cfg`, fuera del repositorio) [PENDIENTE: comprobarlo en el zip].
- Epic Online Services e itch.io siguen disponibles sin coste durante el parcial.
- Daniel Arteaga y Andres Rodriguez tienen acceso de escritura al repositorio y pueden abrir el proyecto y correr las pruebas [PENDIENTE: usuarios de GitHub].

### 1.1.8 Restricciones

- Motor: Godot 4.7.2-stable (`4.7.2.stable.official.ed1daf0bf`) con GDScript. La guía pide 4.5 o 4.5.x. El proyecto se empezó en 4.7.2 el 2026-10-07 (`2097a68`) y la desviación queda registrada en ADR-011.
- Fecha: entrega el [PENDIENTE: fecha y hora límite]. Se califica el último commit anterior a la hora límite. Sustentación de 30 minutos el [PENDIENTE: fecha].
- Equipo: 3 integrantes.
- Recursos con licencia: el motor y las bibliotecas que van en la build tienen licencia MIT o Apache 2.0, y la fuente Open Sans, incluida en el motor, licencia SIL OFL 1.1. El EOS SDK y `xaudio2_9redist.dll` se distribuyen con la licencia del SDK de Epic (@tab:licencias). El arte, los efectos de sonido y la música los genera el juego por código, sin archivos de terceros ni IA generativa (`CREDITS.md`).
- Plataforma y reglas técnicas fijas: solo Windows x86_64 con D3D12, física a 120 ticks por segundo y una sola escena principal (`Main`) (`CLAUDE.md`).
- Repositorio público en GitHub, con `project.godot` en la raíz [PENDIENTE: confirmar que el repositorio es público].

### 1.1.9 Criterios de éxito

- El build v1.0.0 se ejecuta fuera del editor sin errores y contiene el mapa 160 con los cinco elementos de la Tabla 3, el menú principal, la pantalla de créditos y el flujo completo de pantallas: inicio, juego, pausa, victoria o derrota y regreso al inicio.
- Se cumplen los objetivos específicos 1 a 7 con su evidencia.
- Se cumplen los mínimos de la Tabla 4 de la guía para un grupo de 3 y se entregan los cuatro ítems opcionales (1.8).
- Hay al menos 8 pull requests revisados por un integrante distinto del autor y dos releases con tag anotado, una `v0.x.0` y `v1.0.0` (guía, sección 12.3).
- El docente aprueba ADR-010 y ADR-011 y en la sustentación todas las filas elegidas de la matriz de trazabilidad se recorren completas.

### 1.1.10 Integrantes y patrocinador

Tabla: Integrantes y patrocinador del proyecto {#tab:d1-integrantes}

| Persona | Papel | Rol en el proyecto | Usuario de GitHub |
|---|---|---|---|
| Erick Ocampo | Integrante 1 | Líder técnico y desarrollo | `KENSHIN11083012` |
| Daniel Arteaga | Integrante 2 | Calidad y pruebas | [PENDIENTE] |
| Andres Rodriguez | Integrante 3 | Diseño y documentación | [PENDIENTE] |
| Yeison Sanabria Ascanio | Docente | Cliente y patrocinador: aprueba el acta y fija las restricciones | — |

Nota. Fecha de aprobación del acta por el docente: [PENDIENTE: fecha y constancia de la aprobación].

## 1.2 Interesados

La @tab:d1-interesados registra a quienes afectan el proyecto o se ven afectados por él. La influencia es alta (A),
media (M) o baja (B).

Tabla: Registro de interesados {#tab:d1-interesados}

| Interesado | Rol en el proyecto | Interés o expectativa | Influencia (A/M/B) | Estrategia de gestión |
|---|---|---|---|---|
| Yeison Sanabria Ascanio, docente | Cliente y patrocinador; evalúa documento, build y sustentación | Build v1.0.0 con los cinco elementos de la Tabla 3, documento coherente con el build y mínimos de la Tabla 4 cumplidos | A | Pedir por escrito la aprobación del acta, de ADR-010 y de ADR-011 antes de la entrega; consultarle las dudas de alcance [PENDIENTE: canal y frecuencia de contacto] |
| Erick Ocampo, integrante 1 | Líder técnico y desarrollo; autor del código de I1 a I3 | Un build estable y un código que pueda defender en la sustentación | A | Decide lo técnico; construye P1, P2 y P3 y responde por los riesgos técnicos (@tab:riesgos) |
| Daniel Arteaga, integrante 2 | Calidad y pruebas | Casos funcionales ejecutados en el build, playtesting con evidencia y defectos registrados | M | Recibe cada build candidato para ejecutar los casos funcionales y revisa pull requests [PENDIENTE: política de pull requests de I4] |
| Andres Rodriguez, integrante 3 | Diseño y documentación | Un documento completo, en APA 7, que coincida con el build | M | Revisa pull requests; contrasta cada capítulo con el repositorio y pide a Erick los datos que falten |
| Público objetivo | Jugadores de PC con Windows que juegan de 2 a 4 en el mismo PC, en red local o por internet (`docs/ITCH.md`) | Partidas cortas entre amigos, controles claros, juego gratis | B | Representado por los testers externos; la descarga está en itch.io. Edad y clasificación en el GDD (capítulo 2) |
| Testers externos (5) [PENDIENTE: nombres o perfiles] | Usuarios de las sesiones de playtesting (CP-59, RNF-04) | Probar el juego y que sus comentarios cuenten | M | Protocolo de sesión y cuestionario SUS; se les informa qué cambió por sus hallazgos |
| Asignatura Teoría de Decisiones [PENDIENTE: nombre del docente] | El juego es su proyecto de aula (panel F2, director de armas) | Que los métodos de la asignatura se vean en la partida | M | El panel F2 y el director de armas se mantienen en el alcance (RF-31, RF-48); su informe va fuera de este documento |
| Epic Games (Epic Online Services) | Servicio de las partidas por internet: login anónimo y salas con código (ADR-008; Epic Games, s. f.) | Uso conforme a sus pautas y credenciales protegidas | M | Credenciales fuera del repositorio (RNF-15); sandbox de desarrollo antes de publicar (R-11) |
| itch.io | Plataforma de descarga del build, que se sube con butler (ADR-009; itch.io, s. f.) | Builds subidas desde un commit limpio y página conforme a sus términos | B | Publicar con `tools\publish_itch.ps1` desde el PC de referencia; revisar la lista de `docs/ITCH.md` antes de cada versión |

## 1.3 Metodología, roles e iteraciones

### 1.3.1 Marco elegido: Kanban

El proyecto se gestiona con Kanban: flujo visible, límite de trabajo en curso y políticas explícitas (Kanban
University, s. f.). El trabajo fluyó como sub-fases de un solo objetivo, cada una por los mismos pasos: plan aprobado,
trabajo en una copia, gate, integración y commit. No hubo sprints de duración fija ni eventos de planning, review y
retrospectiva con fecha, por eso no se eligió Scrum (Schwaber y Sutherland, 2020).

Las iteraciones I1 a I4 son cortes de revisión, no sprints planificados. Se sacan de los días sin commits (2026-10-09
a 2026-10-11 y 2026-10-22), de los relevos escritos (`1ae7521`, 2026-10-08; `c96d4d8`, 2026-10-14) y del cambio de
objetivo del 2026-10-17, cuando el trabajo pasó del contenido a la publicación. Su duración no es fija: I1 duró 2 días
calendario, I2 e I3 5 días cada una, e I4 empieza el 2026-10-23 y termina con la entrega [PENDIENTE: fecha].

### 1.3.2 Forma real de trabajo

En I1, I2 e I3 hubo un solo desarrollador, Erick Ocampo, que dirigió agentes de IA de Claude Code (Anthropic, s. f.).
Los 148 commits de `main` tienen un solo autor (`KENSHIN11083012`) y todos declaran la coautoría de un modelo de IA:
146 de Claude Opus 5.5 y 2 de Claude Fable 5.1. Erick fijaba el objetivo de cada sub-fase, aprobaba el plan, decidía lo
que es cuestión de gusto (sensación de control, estilo, nombre) y probaba a mano. Los agentes escribían el código, las
pruebas y la documentación técnica en copias de trabajo, y cada cambio de código entraba en `main` con el gate
completo en verde. El arte, el sonido y la música los genera el juego por código, sin IA generativa (`CREDITS.md`).

En I4 trabaja el equipo completo con los roles de la @tab:d1-roles. El borrador de este documento se preparó con agentes
de IA a partir del repositorio, y cada responsable de la RACI (@tab:raci) revisa su capítulo [PENDIENTE: revisión de cada
capítulo por su responsable].

### 1.3.3 Tablero, límites de trabajo en curso y políticas

La @tab:d1-tablero muestra las columnas del tablero, sacadas del flujo real de I1 a I3.

Tabla: Columnas del tablero Kanban y límites de trabajo en curso {#tab:d1-tablero}

| Columna | Qué contiene | Límite WIP | Para pasar a la siguiente |
|---|---|---|---|
| Propuesto | Plan de la sub-fase: objetivo en una frase, árbol de archivos, gate con umbrales y preguntas abiertas con su valor por defecto | Sin límite | OK de Erick (definición de listo) |
| En curso (copia) | Trabajo de un agente en su copia `stick-brawl-wt\<nombre>` (`git worktree add --detach`), con commits `wip` | 3 agentes a la vez | El agente da su trabajo por acabado |
| Gate en la copia | Gate parcial o completo sobre el árbol de la copia | 1 gate o par de red a la vez en el PC (candado `_heavy.lock`) | Gate en verde |
| Integración | Llevar el trabajo a `main` (`git cherry-pick -n`) y pasar el gate completo | 1 (candado `_quiet.lock`: nadie lanza Godot mientras tanto) | Gate completo en verde en `main` |
| Hecho | Commit con la línea `Gate:` y `docs/STATUS.md` al día | Sin límite | Si hace falta, prueba a mano |
| Validar con Erick | Pruebas a mano y juicios de gusto | Sin límite | Visto bueno de Erick o defecto anotado en `docs/PRUEBAS.md` |

Nota. Herramienta del tablero: [PENDIENTE: no hay tablero en el repositorio; enlace al tablero de I4]. Canal de
comunicación del equipo: [PENDIENTE: canal y enlace].

Políticas explícitas, escritas en `CLAUDE.md`:

1. Una sub-fase es 1 objetivo, como mucho 6 archivos nuevos, 1 gate y 1 commit.
2. Antes de escribir código: plan en una frase, árbol de archivos y gate con umbrales; esperar el OK.
3. Al terminar: resumen del gate, `git show --stat`, diffs y `docs/STATUS.md` actualizado.
4. Una sola rama, `main`; commits con Conventional Commits (Conventional Commits, s. f.); tag `fase-N` al cerrar cada fase.
5. Si el gate falla 3 veces seguidas, parar y preguntar. Nunca bajar un umbral sin OK.
6. Antes de cada descarga, decir nombre, origen y tamaño; anotar versión y SHA-256 en `VERSIONS.md`.
7. Ningún commit sin `tools\gate.ps1` en verde, con su línea `Gate:` en el cuerpo. Cada sub-fase añade sus escenarios al gate y nunca se quitan.
8. Las decisiones cerradas de `docs/DECISIONS.md` no se reabren sin que Erick lo pida.

Cumplimiento medido en git: 148 de 148 commits siguen Conventional Commits; 121 llevan la línea `Gate:` (no la llevan
26 commits `docs`, que no tocan código, y 1 `build`); 23 commits añaden más de 6 archivos; 50 commits comparten el gate
de un lote (del 2026-10-12 al 2026-10-15); no hay tags `fase-5` a `fase-11`. El 2026-10-07 Erick pidió trabajar sin OK
por sub-fase durante esa sesión. En I4 la política de una sola rama choca con la guía, que pide pull requests revisados
(R-04) [PENDIENTE: política de ramas y pull requests de I4].

### 1.3.4 Definición de listo y de terminado

- Listo (DoR): la sub-fase tiene plan en una frase, árbol de archivos, gate con umbrales y preguntas abiertas con su valor por defecto, y Erick dio el OK. Ejemplos con fecha: plan de 11b aprobado el 2026-10-18 y plan de 11c aprobado el 2026-10-19 (`docs/STATUS.md`).
- Terminado (DoD): `tools\gate.ps1` en verde (import, lint, formato, GUT, M1 y M2) con su línea `Gate:` en el commit, el mismo resultado de la mecánica en local y en red, y `docs/STATUS.md` al día. En los hitos y en algunas sub-fases, además, la prueba a mano de Erick.
- Añadidos de I4 a la definición de terminado: [PENDIENTE: revisión del pull request por otro integrante y caso funcional ejecutado en el build, como acuerde el equipo].

### 1.3.5 Cadencias de revisión

- Por sub-fase: resumen del gate y actualización de `docs/STATUS.md`.
- Por hito: prueba a mano de Erick en los hitos H1 a H3 del plan.
- Relevos escritos al cambiar de sesión: 2026-10-08 (`1ae7521`) y 2026-10-14 (`c96d4d8`), en `docs/HANDOFF.md`.
- Pruebas a mano por tandas desde el 2026-10-15 (`docs/PRUEBAS.md`).
- Revisión de la matriz de riesgos al cierre de cada iteración (1.6).
- I4: [PENDIENTE: reunión del equipo, su frecuencia y las revisiones con el docente].

### 1.3.6 Roles

Kanban no impone roles fijos. El equipo reparte el trabajo como muestra la @tab:d1-roles.

Tabla: Roles del equipo {#tab:d1-roles}

| Integrante | Rol | Responsable de | Iteraciones |
|---|---|---|---|
| Erick Ocampo | Líder técnico y desarrollo | Motor, stickman y física, red, combate, armas, habilidades, niveles, jefes, audio y arte por código, persistencia, build y exportación, gate. En I1-I3 dirigió a los agentes de IA | I1 a I4 |
| Daniel Arteaga | Calidad y pruebas | Plan de pruebas, casos funcionales en el build, playtesting con 5 testers y SUS, registro de defectos, rendimiento (FPS), revisión de pull requests | I4 |
| Andres Rodriguez | Diseño y documentación | GDD, requisitos, diagramas UML y C4, manuales, notas de versión, release v1.0.0 y video demo, revisión de pull requests | I4 |

### 1.3.7 Registro de iteraciones

La @tab:iteraciones sigue la Tabla 8 de la guía. En I1, I2 e I3 no hubo compromiso previo de historias: las historias
de usuario y sus puntos se escribieron después (1.5), así que lo comprometido es igual a lo terminado.

Tabla: Registro de iteraciones {#tab:iteraciones}

| Iteración | Fechas | Objetivo | HU comprometidas (puntos) | HU terminadas (puntos) | Release o tag |
|---|---|---|---|---|---|
| I1 | 2026-10-07 a 2026-10-08 (días 1-2; 2 días) | Base jugable: entorno, stickman ragdoll, red, lobby, combate tipo Smash y habilidades (fases 0 a 4 y 7) | 24 (111) | 24 (111) | Tags `fase-0` a `fase-4`; versión 0.0.1 |
| I2 | 2026-10-12 a 2026-10-16 (días 6-10; 5 días) | Contenido: armas, mapas, trampas, mecánicas, Teoría de Decisiones, música y sonido, primera build | 14 (92) | 14 (92) | Sin tag; primera build (`4ef070d`) |
| I3 | 2026-10-17 a 2026-10-21 (días 11-15; 5 días) | Publicación y narrativa: red local, nombre, internet con EOS, itch.io, lore y jefes | 8 (53) | 8 (53) | Versiones 0.1.0 (`a2f084f`) y 0.2.0 (`76e0963`), sin tag de git |
| I4 | Desde 2026-10-23 (día 17) hasta [PENDIENTE: fecha de entrega] | Parcial: P1 pausa local y `Reiniciar ronda`, P2 `Créditos`, P3 Input Map, documento, v1.0.0 y playtesting | 4 (14): HU-06, HU-07, HU-11, HU-46 | 0 hasta el 2026-10-23 (HU-46 en curso) | [PENDIENTE: tag `v1.0.0`] |

Nota. Los puntos son la estimación retrospectiva del equipo (1.5.1). Total del backlog: 50 HU y 270 puntos.

Tabla: Entregables, commits y gate de cada iteración {#tab:d1-iter-detalle}

| Iteración | Entregables principales (commits) | Commits | Gate al cierre |
|---|---|---|---|
| I1 | Fase 0 (`2097a68` … `e0d2148`); fase 1 y hito H1 (`c7e9515`, `9a0b2af`); fase 2, red ENet (`65869ef` … `89f4652`); fase 3, entrada y lobby (`5ca950d` … `a713496`); fase 4, combate (`9472dec` … `2492a21`); habilidades (`7db44a8` … `deff375`); sala jugable (`20919de`); ratón y escudo (`968cfb1`) | 55 | `deff375`: gut 1048/1048 \| M1 126/126 \| M2 61/61 |
| I2 | Música (`25d1760`); cámara lenta (`f9057a5`); trampas (`63a3a3f`, `ecb2eaf`, `9aee1c1`, `35d5c5a`, `916f900`); Teoría de Decisiones (`c1790af` … `63b1358`); armas (`b532b2b`, `4390012`, `153131a`); director de armas (`92837cc`); mecánicas y catálogo de mapas (`291d785`, `050c4b6`, `cfada0c`, `ad8379b`); sonidos propios (`6b2968b`, `0103447`, `a40be12`); primera build (`4ef070d`); mecánicas físicas (`5b69fdd`, `057ca91`, `19b0aa4`, `9e07bd7`) | 67 | `9e07bd7`: gut 1911/1911 \| M1 252/252 \| M2 172/172 |
| I3 | Red local (`c09ad33`, `4ee6ef5`); nombre (`9a85923`); EOS (`fcc4f63` … `a4be7e9`); itch.io y versión 0.1.0 (`a2f084f`); lore L1-L4 (`b9f5cc8`, `e3d1605`, `352e5cf`, `eb3d160`); jefes L5-L7 (`14cd0b8`, `4043c66`, `900bc8a`); teclas de prueba fuera del exportado (`cc0e5b3`); intro rehecha (`7000834`); versión 0.2.0 (`76e0963`) | 26 | `76e0963`: gut 1961/1961 \| M1 262/262 \| M2 176/176 |
| I4 | P3 en el árbol, sin commit (`project.godot` sección `[input]`, `src/input/keyboard_input_provider.gd`, `src/ui/controls_screen.gd`, `tests/unit/test_input_map_actions.gd`); [PENDIENTE: P1, P2, documento, tag `v1.0.0` y release] | 0 hasta el 2026-10-23 | GUT 1968/1968 en el árbol con P3 (2026-10-23). El gate completo falló en `perf4`: 1,745 y 1,756 ms por tick en el PC de la documentación (Ryzen 3 PRO 4350G; umbral 1,5) [PENDIENTE: gate verde en el PC de referencia] |

Nota. Recuento de commits por día con `git log --date=short`; la línea de gate es la del último commit de la iteración.

Las evidencias de los eventos de revisión de I1 a I3 son las decisiones con fecha que quedaron en el repositorio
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
| 2026-10-23 | I4 | Inicio del parcial | Erick Ocampo | Godot 4.7.2 (ADR-011); ragdoll sin `CharacterBody2D` (ADR-010); narrativa muda; P1, P2 y P3 antes de la entrega; grupo de 3 con sus roles; gate y release en el PC de referencia | [PENDIENTE: registrarlo en `docs/DECISIONS.md`] |

Nota. Los eventos de I4 con el equipo completo se registran en los anexos [PENDIENTE: fecha, asistentes y decisiones].

## 1.4 Estructura de desglose del trabajo (EDT)

La EDT descompone el alcance en 10 entregables y 39 paquetes de trabajo (@fig:edt). Hay tres niveles: proyecto (1),
entregables (1.x) y paquetes (1.x.y) (Project Management Institute, 2021). El diccionario (@tab:d1-edt-diccionario)
relaciona cada paquete con su entregable, su responsable y las historias del backlog.

![Estructura de desglose del trabajo de Super Stick Brawl v1.0.0](../diagramas/edt.png){#fig:edt}

Nota. Fuente PlantUML: `docs/diagramas/edt.puml`. Las ramas 1.1 a 1.5 van a la izquierda y 1.6 a 1.10 a la derecha.

Tabla: Diccionario de la EDT {#tab:d1-edt-diccionario}

| Código | Descripción | Entregable | Responsable | HU |
|---|---|---|---|---|
| 1 | Super Stick Brawl v1.0.0 | Build de Windows, repositorio y documento | Erick Ocampo | Todas |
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
| 1.3.1 | Stickman ragdoll y movimiento | `src/stickman/` (RF-17, RF-18, RF-26) | Erick Ocampo | HU-16, HU-17, HU-25 |
| 1.3.2 | Combate: %, knockback, golpes, escudo y apuntado | `src/combat/`, `AttackController`, `ShieldController` (RF-13, RF-19 a RF-21) | Erick Ocampo | HU-12, HU-18, HU-19, HU-20 |
| 1.3.3 | Reglas y fases de partida | `RoundFlow`, `MatchReferee`, `MatchRules`, `MatchState` (RF-04, RF-14, RF-15) | Erick Ocampo | HU-04, HU-13, HU-14 |
| 1.3.4 | Habilidades por color | `src/abilities/` (RF-22 a RF-25) | Erick Ocampo | HU-21 a HU-24 |
| 1.3.5 | Armas y director de armas | `src/weapons/` (RF-27 a RF-31) | Erick Ocampo | HU-26 a HU-30 |
| 1.4 | Mundo | Niveles, trampas, mecánicas y jefes en el build | Erick Ocampo | — |
| 1.4.1 | Niveles y catálogo de mapas | `src/levels/`, `data/maps/` (RF-32, RF-03) | Erick Ocampo | HU-03, HU-31 |
| 1.4.2 | Trampas y mecánicas de mapa | `src/levels/traps/`, `src/levels/mechanics/` (RF-33 a RF-35) | Erick Ocampo | HU-32, HU-33, HU-34 |
| 1.4.3 | Guardianes del trono | `MechBoss` y los 4 guardianes (RF-36) | Erick Ocampo | HU-35 |
| 1.5 | Interfaz y presentación | Pantallas, HUD, audio, efectos y narrativa en el build | Erick Ocampo | — |
| 1.5.1 | Sala de entrada y menús (incluye P1 y P2) | `ArenaLobby`, `LobbyMenu`, `MatchMenu`, pausa, `Reiniciar ronda`, `Créditos` (RF-01, RF-02, RF-05 a RF-07, RF-11) | Erick Ocampo; textos de créditos: Andres Rodriguez | HU-01, HU-02, HU-05, HU-06, HU-07, HU-11 |
| 1.5.2 | HUD y resultados | `Hud`, `ResultsOverlay` (RF-08, RF-16) | Erick Ocampo | HU-08, HU-15 |
| 1.5.3 | Opciones, controles e Input Map (incluye P3) | `Options`, `ControlsScreen`, `project.godot` sección `[input]` (RF-09, RF-10, RF-47) | Erick Ocampo | HU-09, HU-10, HU-45, HU-46 |
| 1.5.4 | Efectos visuales, cámara y ayudas | `FxRig`, `HitFeel`, `CameraRig`, `GameFeel`, `DebugOverlay` (RF-49, RF-50) | Erick Ocampo | HU-48, HU-49 |
| 1.5.5 | Audio: música y efectos | `MusicPlayer`, `SfxPlayer` y sintetizadores (RF-37, RF-38) | Erick Ocampo | HU-36, HU-37 |
| 1.5.6 | Narrativa muda | `IntroOverlay`, `CrownLoop`, `CrownCeremony`, `EndingOverlay`, `ThemeStory` (RF-39 a RF-42) | Erick Ocampo | HU-38 a HU-41 |
| 1.6 | Red y persistencia | Sesiones en red y archivo de ajustes en el build | Erick Ocampo | — |
| 1.6.1 | Red local e IP | `NetManager`, `EnetTransport`, `LanDiscovery`, `JoinOverlay` (RF-44, RF-46) | Erick Ocampo | HU-42, HU-44 |
| 1.6.2 | Internet con EOS | `EosService`, `EosRoom`, `EosTransport`, `CodeOverlay` (RF-45) | Erick Ocampo | HU-43 |
| 1.6.3 | Persistencia de ajustes y progreso | `Settings` y `user://settings.cfg` (RF-43) | Erick Ocampo | HU-09 |
| 1.7 | Análisis y arranque | Panel F2 (Teoría de Decisiones) y arranque por argumentos | Erick Ocampo | — |
| 1.7.1 | Panel F2 y `DecisionTracker` | `src/decision/`, `AnalysisPanel` (RF-48) | Erick Ocampo | HU-47 |
| 1.7.2 | Arranque por argumentos | `CmdArgs`, `Main.start_from_args` (RF-12) | Erick Ocampo | HU-50 |
| 1.8 | Calidad y pruebas | Capítulo 6 y evidencias | Daniel Arteaga | — |
| 1.8.1 | Pruebas unitarias GUT | `tests/unit/`, PU-01 a PU-92, reporte JUnit | Erick Ocampo | Todas |
| 1.8.2 | Escenarios M1/M2 y gate | `src/debug/scenarios/`, `tools/gate.ps1` | Erick Ocampo | Todas |
| 1.8.3 | Casos funcionales en el build | CP-01 a CP-62 ejecutados en v1.0.0 | Daniel Arteaga | Todas |
| 1.8.4 | Rendimiento | Mediciones con el panel Debugger (RNF-01 a RNF-03) | Daniel Arteaga; gate con `perf4`: Erick Ocampo | — |
| 1.8.5 | Playtesting y defectos | Sesiones con 5 testers, SUS, hallazgos PT y defectos DF | Daniel Arteaga | — |
| 1.9 | Despliegue y cierre | Capítulo 7, build y release | Andres Rodriguez | — |
| 1.9.1 | Exportación y prueba de humo | `tools/export.ps1`, `tools/smoke_build.ps1`, zip | Erick Ocampo; prueba en otro PC (CP-58): Daniel Arteaga | — |
| 1.9.2 | Release y publicación | Tag `v1.0.0`, release de GitHub, itch.io (`tools/publish_itch.ps1`) | Andres Rodriguez; subida a itch.io: Erick Ocampo | — |
| 1.9.3 | Manuales y notas de versión | Manual de usuario, manual técnico, `CHANGELOG.md`, `README.md` | Andres Rodriguez | — |
| 1.9.4 | Retrospectiva y sustentación | Lecciones aprendidas, métricas y preparación de la sustentación | Los tres; coordina Erick Ocampo | — |
| 1.10 | Documentación técnica | Capítulos 3 a 5 | Andres Rodriguez | — |
| 1.10.1 | Requisitos y backlog | RF, RNF, RN, HU y CU | Andres Rodriguez | Todas |
| 1.10.2 | Análisis y diseño | C4, patrones, UML, escenas, señales, Input Map, capas, datos y ADR | Andres Rodriguez; ADR: Erick Ocampo | — |
| 1.10.3 | Construcción | Estándar de codificación, carpetas, control de versiones, configuración y deuda técnica | Erick Ocampo | — |

Nota. Responsable es quien hace el paquete (R en la @tab:raci). Los paquetes de construcción del juego (1.3 a 1.7,
1.8.1 y 1.8.2) se hicieron en I1 a I3; P1, P2 y P3 (1.5.1 y 1.5.3) y los paquetes de documentación, pruebas en el
build y despliegue son trabajo de I4.

## 1.5 Estimación y cronograma

### 1.5.1 Escala y técnica de estimación

Las historias de usuario se estiman en puntos de historia (Cohn, 2004) con la serie de Fibonacci 1, 2, 3, 5, 8 y 13,
según su complejidad relativa. La estimación es retrospectiva y se declara así: el repositorio no tenía historias ni
puntos, y las 50 historias se escribieron después a partir de los commits que terminaron cada funcionalidad. La
técnica es planning poker aplicado de forma retrospectiva: cada integrante vota los puntos de una historia ya
construida comparándola con las historias de referencia de la @tab:d1-escala [PENDIENTE: fecha y asistentes de la
sesión]. HU-06, HU-07 y HU-11, de I4, se estimaron antes de construirse.

Tabla: Escala de puntos e historias de referencia {#tab:d1-escala}

| Puntos | HU con ese valor | Historia de referencia |
|---|---|---|
| 1 | 0 | — |
| 2 | 4 | HU-17, doble salto |
| 3 | 15 | HU-02, menú de la sala |
| 5 | 17 | HU-16, correr, saltar y bajar de plataformas |
| 8 | 10 | HU-12, % de daño y knockback |
| 13 | 4 | HU-25, ragdoll activo |
| Total | 50 | 270 puntos |

### 1.5.2 Velocidad

Velocidad observada (estimación retrospectiva): I1 terminó 111 puntos en 2 días, I2 92 puntos en 5 días e I3 53 puntos
en 5 días. La media de I1 a I3 es de 85,3 puntos por iteración, o 21,3 puntos por día calendario (256 puntos en 12 días).

Velocidad prevista para I4: 14 puntos, los de las cuatro historias comprometidas. El grueso de I4 (documento, casos
funcionales en el build, playtesting, release) no son historias del backlog: se sigue con los paquetes 1.8, 1.9 y 1.10
de la EDT. La velocidad por iteración y el burndown están en el capítulo 7 (@tab:velocidad, @fig:burndown).

### 1.5.3 Cronograma

La @fig:gantt muestra cada iteración con sus sub-fases y los hitos que ya tienen fecha real. Las columnas grises son días
sin commits.

![Cronograma real por iteración e hitos](../diagramas/gantt.png){#fig:gantt}

Nota. Fuente PlantUML: `docs/diagramas/gantt.puml`. Fechas de autor de los commits (`git log`). Los hitos H-06, H-07 y
H-08 y el fin de I4 no se dibujan porque aún no tienen fecha [PENDIENTE: fecha de entrega y de sustentación].

### 1.5.4 Hitos

El plan del proyecto no fijaba fechas de calendario, solo el orden de las fases. Por eso la fecha prevista de H-01 a
H-04 es el fin de una fase, sin día (@tab:d1-hitos).

Tabla: Hitos del proyecto {#tab:d1-hitos}

| ID | Hito | Fecha prevista | Fecha real | Criterio de cumplimiento (evidencia) |
|---|---|---|---|---|
| H-01 | Stickman controlable (H1 del plan) | Fin de la fase 1 [DESCONOCIDO: el plan no fija día] | 2026-10-07 (día 1) | Erick dio el OK para pasar a la fase 2 (`docs/STATUS.md`); commit `9a0b2af`; tag `fase-1` |
| H-02 | Combate tipo Smash local y en red (fin de la fase 4) | Fin de la fase 4 [DESCONOCIDO: el plan no fija día] | 2026-10-08 (día 2) | `2492a21` (zonas de muerte, vidas, HUD y corona); tag `fase-4`. Las 10 partidas 1v1 del hito H3 del plan no tienen registro |
| H-03 | Primera build de Windows exportada y probada a mano en dos PCs | Fase 11 [DESCONOCIDO: el plan no fija día] | 2026-10-15 (día 9) | `4ef070d` ("EXPORT OK … SMOKE OK"); primera prueba a mano en dos PCs (`docs/PRUEBAS.md`) |
| H-04 | Juego por internet (EOS) verificado entre dos redes | Sub-fase 11c [DESCONOCIDO: el plan no fija día] | 2026-10-19 (día 13) | `a4be7e9`, cierre de 11c tras la prueba de Erick entre dos PCs en redes distintas (`docs/STATUS.md`) |
| H-05 | Versión 0.2.0 con lore y jefes | Sin fecha prevista (no estaba en el plan) | 2026-10-21 (día 15) | `76e0963`; gate gut 1961/1961 \| M1 262/262 \| M2 176/176 |
| H-06 | P1, P2 y P3 terminadas con gate verde | [PENDIENTE: fecha] | [PENDIENTE] | Commits de P1, P2 y P3 con su línea `Gate:` |
| H-07 | Entrega v1.0.0: tag anotado, release con el zip y documento | [PENDIENTE: fecha de entrega del docente] | [PENDIENTE] | Tag `v1.0.0`, release de GitHub y PDF del documento |
| H-08 | Sustentación | [PENDIENTE: fecha que fije el docente] | [PENDIENTE] | Acta del docente con el commit y el tag evaluados |

## 1.6 Matriz de riesgos

La @tab:riesgos sigue la Tabla 10 de la guía. Hay 15 riesgos técnicos, de equipo, de alcance y de calendario. La
probabilidad (P) y el impacto (I) son estimaciones del equipo en una escala de 1 (muy bajo) a 5 (muy alto); la exposición
es P × I. Los riesgos con exposición de 12 o más necesitan un plan de mitigación activo: son R-01, R-02, R-04, R-05,
R-06, R-07, R-08 y R-10. R-04 aún no tiene plan, porque depende de la política de ramas y pull requests de I4.

Tabla: Matriz de riesgos {#tab:riesgos}

| ID | Riesgo (causa y efecto) | P | I | P × I | Respuesta y mitigación | Disparador | Responsable | Estado |
|---|---|---|---|---|---|---|---|---|
| R-01 | El proyecto usa Godot 4.7.2 y la guía pide 4.5 o 4.5.x → el docente puede no aceptar el build | 3 | 5 | 15 | ADR-011 y aprobación escrita del docente antes de la entrega | Respuesta del docente | Erick Ocampo | Abierto |
| R-02 | No hay `CharacterBody2D` con `move_and_slide()`, que la Tabla 3 pide para la física → el elemento Física puede darse por faltante y el build calificarse con 0,0 | 3 | 5 | 15 | ADR-010 con sus evidencias (`RigidBody2D`, `PinJoint2D`, `Area2D`, PU-42, CP-28) y aprobación del docente | Respuesta del docente | Erick Ocampo | Abierto |
| R-03 | P1 (pausa y `Reiniciar ronda`) y P2 (`Créditos`) no llegan a v1.0.0 → faltan elementos de la Tabla 3 y del flujo de pantallas | 2 | 5 | 10 | Hacerlos los primeros en I4, con sus pruebas y CP-07, CP-08 y CP-12 | Faltan [PENDIENTE: N] días para la entrega y no están en `main` | Erick Ocampo | Abierto |
| R-04 | Un solo autor en git (148 de 148 commits), una sola rama y ningún pull request → no se cumplen los 8 pull requests revisados ni el registro de commits por integrante (guía, 12.3 y 14.4) | 5 | 4 | 20 | [PENDIENTE: decisión del equipo sobre ramas y pull requests para I4] | Ya ocurre | Erick Ocampo | Materializado |
| R-05 | Pares de red M2 intermitentes por los tiempos de las pruebas → gates que caen y se repiten (DF-26) | 4 | 3 | 12 | ADR-007 (cada par fallido se repite 5 veces, tope de 2 intermitentes); esperar condiciones observables y variantes `_late` | Más de 2 intermitentes en un gate | Erick Ocampo | Materializado (2026-10-14 a 2026-10-19), mitigado |
| R-06 | `perf4` mide con reloj de pared y falla con la máquina cargada o lenta → falsos rojos que bloquean commits (DF-27, DT-03) | 4 | 3 | 12 | Gate con la máquina en silencio (`_quiet.lock`); gate de v1.0.0 en el PC de referencia (Ryzen 7 7800X3D); [PENDIENTE: medida que no dependa de la carga] | Gate rojo en `perf4` | Erick Ocampo | Materializado (2026-10-23: 1,745 y 1,756 ms por tick en el Ryzen 3 PRO 4350G) |
| R-07 | Documentos del repositorio desactualizados frente al build ("56 mapas", `Protocol.VERSION` 7 y 20, `docs/PLAN.md` sección 9, `docs/LORE.md`) → incoherencia entre documento y build y entrega inválida (guía, sección 16) | 4 | 5 | 20 | Registro único de identificadores con la fuente de cada dato; revisión cruzada de los capítulos contra el código (DT-18) | Un dato del documento sin fuente o distinto del código | Andres Rodriguez | Abierto |
| R-08 | Sin playtesting con testers externos (`docs/PRUEBAS.md` solo tiene pruebas de Erick) → sin evidencia de RNF-04 ni hallazgos de playtesting | 3 | 4 | 12 | Sesiones con 5 testers en I4, con protocolo y SUS (CP-59) | Fecha de entrega cerca sin sesiones hechas | Daniel Arteaga | Abierto |
| R-09 | El exportado difiere del proyecto: zip sin `D3D12Core.dll`, `src/debug` dentro del `.pck`, `.exe` sin icono (DT-04 a DT-06) → no arranca o se ve distinto en otro PC | 2 | 4 | 8 | `tools\smoke_build.ps1` y arranque en otro PC antes de v1.0.0 (CP-58) | Fallo al arrancar el zip en otro PC | Erick Ocampo | Abierto |
| R-10 | No hay tags `v0.x.0` ni `v1.0.0` ni release con el build → no se cumple la guía (12.3) | 3 | 4 | 12 | Tags anotados y release de GitHub con el zip y sus notas (H-07) | Entrega sin tag | Andres Rodriguez | Abierto |
| R-11 | Credenciales de cliente de EOS extraíbles del `.pck` y entorno Live sin sandbox de desarrollo (DT-07) → uso indebido de la organización de Epic | 2 | 3 | 6 | Aceptado en ADR-008; separar un sandbox de desarrollo antes de publicar (`docs/ITCH.md`) | Uso anómalo en el portal de Epic | Erick Ocampo | Abierto |
| R-12 | Más de 3 agentes de IA a la vez agotan la cuota y un cambio de sesión pierde el contexto → trabajo cortado | 3 | 3 | 9 | Máximo 3 agentes a la vez; relevos escritos en `docs/HANDOFF.md` (`1ae7521`, `c96d4d8`) | Sesión cortada | Erick Ocampo | Materializado (2026-10-08, 2026-10-14), mitigado |
| R-13 | Mandos reales casi sin probar (solo el desvío del mando de Erick) → controles de mando que fallan en la sustentación | 3 | 3 | 9 | `PadCalibration`; probar con mandos reales antes de v1.0.0 | Un mando que no responde | Daniel Arteaga | Abierto |
| R-14 | Nombres de armas tomados del juego original y marcas sin revisar → reclamación de un titular de marca | 2 | 3 | 6 | Nombres propios para las armas y revisión en los registros USPTO y EUIPO | Aviso o reclamación de un titular | Andres Rodriguez | Abierto |
| R-15 | Defectos abiertos de `docs/PRUEBAS.md` (escopeta, granada, espada en el aire) → comportamiento erróneo visible en la sustentación | 3 | 2 | 6 | Decidir o corregir en I4 (DF-02, DF-03, DF-04) | Defecto visto en una prueba en el build | Daniel Arteaga | Abierto |

Nota. Responsable según los roles de la @tab:d1-roles. Matriz al inicio de I4 (2026-10-23); se revisa al cierre de I4
[PENDIENTE: revisión al cierre de I4].

La @tab:d1-mapa-calor sitúa cada riesgo según su probabilidad y su impacto. Colores: verde, exposición de 1 a 4;
amarillo, de 5 a 9; naranja, de 10 a 14; rojo, de 15 a 25. Cada celda muestra su exposición y los riesgos que caen en
ella.

Tabla: Mapa de calor de probabilidad frente a impacto {#tab:d1-mapa-calor}

| Probabilidad / Impacto | 1 (muy bajo) | 2 (bajo) | 3 (medio) | 4 (alto) | 5 (muy alto) |
|---|---|---|---|---|---|
| 5 (muy alta) | {bg:FFEB9C} 5 | {bg:FCC08A} 10 | {bg:FF9999} 15 | {bg:FF9999} 20<br>**R-04** | {bg:FF9999} 25 |
| 4 (alta) | {bg:C6EFCE} 4 | {bg:FFEB9C} 8 | {bg:FCC08A} 12<br>**R-05, R-06** | {bg:FF9999} 16 | {bg:FF9999} 20<br>**R-07** |
| 3 (media) | {bg:C6EFCE} 3 | {bg:FFEB9C} 6<br>**R-15** | {bg:FFEB9C} 9<br>**R-12, R-13** | {bg:FCC08A} 12<br>**R-08, R-10** | {bg:FF9999} 15<br>**R-01, R-02** |
| 2 (baja) | {bg:C6EFCE} 2 | {bg:C6EFCE} 4 | {bg:FFEB9C} 6<br>**R-11, R-14** | {bg:FFEB9C} 8<br>**R-09** | {bg:FCC08A} 10<br>**R-03** |
| 1 (muy baja) | {bg:C6EFCE} 1 | {bg:C6EFCE} 2 | {bg:C6EFCE} 3 | {bg:C6EFCE} 4 | {bg:FFEB9C} 5 |

Nota. Cuatro riesgos en rojo (R-01, R-02, R-04, R-07), cinco en naranja (R-03, R-05, R-06, R-08, R-10) y seis en
amarillo (R-09, R-11 a R-15). Ninguno en verde.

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
| I4 | `perf4` en rojo en el PC de la documentación (2026-10-23) (R-06) | Gate de v1.0.0 en el PC de referencia | Materializado |
| I4 | Un solo autor y ningún pull request (R-04) | [PENDIENTE: política de ramas y pull requests] | Materializado |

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
| Referencias, anexos y formato APA | I | C | A/R | I |
| Jugador: stickman, movimiento, combate, habilidades y armas | A/R | C | I | I |
| Enemigos: guardianes del trono | A/R | C | I | I |
| Niveles: catálogo, trampas, mecánicas y nivel 160 | A/R | C | C | I |
| Interfaz: sala, menús, HUD, opciones y controles | A/R | C | C | I |
| P1 pausa local y `Reiniciar ronda`; P2 `Créditos` | A/R | C | R | I |
| Audio: música y efectos de sonido | A/R | C | I | I |
| Narrativa muda y efectos visuales | A/R | I | C | I |
| Persistencia de ajustes y progreso | A/R | C | I | I |
| Red: red local, IP e internet con EOS | A/R | C | I | I |
| Panel F2 y director de armas | A/R | I | I | I |
| Pruebas unitarias GUT y gate (M1, M2) | A/R | C | I | I |
| Plan de pruebas y casos funcionales en el build | C | A/R | I | I |
| Rendimiento (`perf4` y FPS) | R | A/R | I | I |
| Playtesting y registro de defectos | C | A/R | C | I |
| Revisión de pull requests | A/R | R | R | I |
| Exportación y prueba de humo | A/R | R | I | I |
| Release v1.0.0, tag y publicación en itch.io | R | C | A/R | I |
| Manuales, notas de versión y video demo | C | C | A/R | I |
| Sustentación | A/R | R | R | C |

Nota. En P1 y P2, Andres Rodriguez hace los textos de la pantalla de créditos y la tabla de licencias. En la revisión de
pull requests, Erick crea los de P1, P2 y P3 y Daniel y Andres los revisan. En la sustentación cada integrante responde
por su parte. El docente es consultado al aprobar el acta y los ADR de las desviaciones (ADR-010, ADR-011) y al fijar la
sustentación.

## 1.8 Ítems opcionales que entrega el grupo de 3

Con 3 integrantes, la Tabla 4 de la guía hace opcionales cuatro ítems. El grupo los entrega todos, con la exigencia de
un grupo de 4, para la bonificación de la sección 18.3 de la guía (0,1 cada uno; la nota final no pasa de 5,0):

- Arquitectura C4, nivel 3 (componentes) (Brown, s. f.): sección 4.1, @fig:c4-componentes.
- Registros de decisiones de arquitectura: ADR-001 a ADR-013 con el formato de Nygard (2011), en `docs/adr/` (sección 4.6, @tab:adr). ADR-013 está en estado Propuesta hasta que se construya P1.
- Informe de pruebas de rendimiento: dos escenarios (`perf4`, CP-56, y FPS en el mapa 160, CP-57) con tres mediciones cada uno (sección 6.4, @tab:rendimiento) [PENDIENTE: mediciones sobre v1.0.0].
- Métricas de velocidad y burndown de todas las iteraciones, con su análisis (sección 7.4, @tab:velocidad y @fig:burndown).
