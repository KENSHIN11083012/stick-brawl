# 7. Despliegue y cierre

Este capítulo reúne lo necesario para usar, reconstruir y continuar Super Stick Brawl: el manual de usuario, el manual
técnico, las notas de versión, las métricas de proceso con las contribuciones de cada integrante y la retrospectiva con
las lecciones aprendidas y el trabajo futuro.

<!-- Fuente de los hechos: docs/parcial/_ids.md (§1, §11, §13.2), docs/parcial/_hechos/05_proceso.md, docs/ITCH.md,
     tools/*.ps1 y git. Referencias del capítulo: docs/parcial/_refs/d9.md. -->

## 7.1 Manual de usuario

### 7.1.1 Qué es el juego

Super Stick Brawl es un juego de lucha de plataformas para 2 a 4 jugadores. Cada jugador maneja un muñeco de palo con
física: tropieza, sale volando y cae como un muñeco de verdad. Cada golpe sube el porcentaje de daño del rival y, cuanto
más alto, más lejos sale. Si lo sacas de la pantalla, pierde una vida. Gana el último que conserve vidas.

### 7.1.2 Requisitos del equipo

Tabla: Requisitos del equipo para jugar {#tab:d9-requisitos}

| Elemento | Requisito |
|---|---|
| Sistema operativo | Windows 10 u 11 de 64 bits |
| Gráfica | Compatible con DirectX 12 |
| Controles | Teclado y ratón; opcionalmente, un segundo jugador en el mismo teclado y hasta 4 mandos |
| Red (opcional) | Red local para jugar en la misma casa; conexión a internet para jugar con código de sala |
| Espacio | Unos 54 MB para el zip (53,7 MB en la versión 0.2.0) [PENDIENTE: tamaño de la versión 1.0.0] |

### 7.1.3 Descarga y ejecución

1. Descarga `super-stick-brawl-win64.zip` desde la página de itch.io o desde la release v1.0.0 del repositorio
   (enlaces en la portada).
2. Descomprime el zip en una carpeta (no hace falta instalar nada ni tener Godot).
3. Abre `super-stick-brawl.exe`.
4. La primera vez que crees o te unas a una partida en red, Windows pide permiso en el Firewall: marca las redes
   privadas y públicas y acepta.

La primera vez que se abre el juego se ve una introducción muda de unos 16 segundos; se puede saltar con cualquier
botón.

### 7.1.4 Controles

Tabla: Controles del juego {#tab:d9-controles}

| Acción | Teclado 1 (con ratón) | Teclado 2 | Mando |
|---|---|---|---|
| Moverse | A / D (W y S arriba y abajo) | Flechas | Stick izquierdo o cruceta |
| Apuntar | Ratón | Dirección en la que te mueves | Stick derecho |
| Saltar (y doble salto en el aire) | W o Espacio | Flecha arriba o Ctrl | A |
| Bajar de una plataforma | Abajo y saltar | Abajo y saltar | Abajo y A |
| Atacar: toque = golpe rápido; mantener y soltar = golpe fuerte | Clic izquierdo | C | X |
| Escudo | Clic derecho | V | B |
| Lanzar el arma | F | B | RB |
| Habilidad de tu color | Q | N | Y |
| Menú | Esc | — | Start |

La tabla completa también está dentro del juego, en `Opciones` > `Controles` (@tab:controles del capítulo 2).

### 7.1.5 Cómo se juega

1. **Entrar.** El juego abre en la sala de entrada. Cada jugador se une moviéndose o pulsando un botón de su teclado o
   mando. Para salir de la sala, mantén Tab (teclado 1), Retroceso (teclado 2) o Back (mando).
2. **Elegir.** Golpea la caja `COLOR` para cambiar de color: el color decide tu habilidad (rojo: Embestida, amarillo:
   Blink, verde: Pisoton, azul: Onda de choque). Quien hace de anfitrión golpea la caja `NIVEL` para elegir el mapa.
3. **Empezar.** Con 2 jugadores o más, lleva a un amigo al 50 % de daño: la partida empieza tras la cuenta atrás
   `3`, `2`, `1`, `¡YA!`.
4. **Pelear.** Golpea, carga golpes fuertes, usa tu habilidad, recoge las armas que caen del cielo y cuidado con las
   trampas y los guardianes. Si sales de la pantalla pierdes una vida y reapareces a los 1,5 s con 2 s de
   invencibilidad.
5. **Ganar.** Cada jugador tiene 3 vidas y la ronda dura como mucho 5 minutos. Gana el último que conserve vidas; si se
   acaba el tiempo, gana quien tenga más vidas y, si empatan, el que tenga menos %. Después se vuelve a la sala.

### 7.1.6 Pantallas y HUD

- **Sala de entrada** (@fig:d3-wf-sala): la sala `LOCAL` y, cruzando la puerta, la sala `ONLINE` con las cajas
  `CREAR PARTIDA`, `BUSCAR PARTIDA`, `UNIRSE POR IP` e `INTERNET`.
- **Menú** (Esc o Start, @fig:d3-wf-menu-principal): `Seguir`, `Opciones`, `Salir de la sala` y `Salir del juego`.
- **Opciones** (@fig:d3-wf-opciones): volúmenes, pantalla completa, sincronización vertical, sacudida de pantalla,
  ayuda en pantalla, brillo, zona muerta y calibración del mando, controles y nombre del jugador.
- **HUD de la partida** (@fig:d3-wf-hud): abajo, un panel por jugador con su color, nombre, un punto por cada vida, su
  % (de blanco a rojo según sube) y la línea de su habilidad; arriba, el reloj, que parpadea en rojo los últimos 10 s.
- **Menú de la partida** (Esc o Start, @fig:d3-wf-menu-partida): `Seguir`, `Opciones` y `Salir al lobby` (o `Salir de
  la partida` si te uniste a otro PC) [PENDIENTE: pausa y `Reiniciar ronda` de P1].
- **Resultados** (@fig:d3-wf-resultados): `GANADOR` con su ceremonia de la corona, `EMPATE` o `FIN DE LA PARTIDA`.
- **Créditos** [PENDIENTE: pantalla de P2].

### 7.1.7 Jugar en red

- **En la misma red:** un jugador golpea `CREAR PARTIDA`; los demás, `BUSCAR PARTIDA` (busca durante 4 s) o
  `UNIRSE POR IP` con la dirección que muestra el anfitrión y el puerto 24565.
- **Por internet:** un jugador golpea `INTERNET` y elige `Crear partida`: aparece un código de 6 letras y números.
  Los demás eligen `Unirse` y escriben ese código. No hace falta cuenta de Epic ni abrir puertos.
- En red no hay pausa: el menú se abre, pero la partida sigue.

### 7.1.8 Qué se guarda

El juego no guarda partidas. Guarda solo los ajustes de `Opciones`, el nombre, la calibración de los mandos y el
progreso de la historia (si viste la introducción y las victorias) en `settings.cfg`, dentro de la carpeta
`stick-brawl` de los datos de usuario de Windows [PENDIENTE: comprobar la ruta exacta en el build]. Se guarda solo: al
cerrar `Opciones`, al calibrar un mando y cuando gana un jugador de este PC. Si el archivo se borra o se estropea, el juego arranca con los valores de
fábrica.

### 7.1.9 Problemas frecuentes

Tabla: Problemas frecuentes y solución {#tab:d9-problemas}

| Problema | Solución |
|---|---|
| El juego no abre o se cierra al empezar | Comprueba que la gráfica admite DirectX 12 y actualiza su controlador. Descomprime el zip entero: el `.exe` necesita los archivos `.pck` y `.dll` que lo acompañan |
| No encuentro la partida de mi amigo en la red local | Acepta el aviso del Firewall de Windows (redes privadas y públicas). Si sigue sin aparecer, usa `UNIRSE POR IP` con la dirección que muestra el anfitrión |
| "Otra versión" al unirme | Los dos PCs deben tener la misma versión del juego |
| La caja `INTERNET` dice `SIN EOS` | Ese build no trae los servicios de Epic: usa la red local o la IP |
| Mi muñeco se mueve solo con el mando | Suelta los sticks y elige `Opciones` > `Calibrar mando`; si sigue, sube la `Zona muerta del mando` |
| Molesta el texto de ayuda de arriba | `Opciones` > `Ayuda en pantalla` > `No` |
| La pantalla tiembla demasiado | `Opciones` > `Sacudida de pantalla`, más bajo |

### 7.1.10 Créditos

Hecho por Erick Ocampo, Daniel Arteaga y Andres Rodriguez con Godot Engine (MIT), Godot Rapier Physics 2D (MIT), EOSG
(MIT) y el EOS SDK de Epic Games. Todo el arte, la música y los sonidos los genera el juego por código. El detalle de
licencias está en `CREDITS.md`, dentro del zip, y en el capítulo 2.7 [PENDIENTE: pantalla de créditos de P2].

## 7.2 Manual técnico

Este manual es para un desarrollador que recibe el proyecto. Los comandos se ejecutan en PowerShell desde la carpeta del
repositorio; los scripts de `tools\` se lanzan siempre con
`powershell -NoProfile -ExecutionPolicy Bypass -File tools\<script>.ps1`, porque la política de ejecución de Windows
bloquea los `.ps1` sueltos.

### 7.2.1 Clonar el repositorio

```powershell
git clone https://github.com/KENSHIN11083012/stick-brawl.git
cd stick-brawl
```

`.godot/`, `.tools/` y `.out/` no están en el repositorio (`.gitignore`): el primero lo crea Godot y los otros dos se
preparan en el paso siguiente.

### 7.2.2 Instalar Godot y las plantillas de exportación

Las versiones exactas, con su origen y su SHA-256, están en `VERSIONS.md` (@tab:config del capítulo 5). Hay que
comprobar el hash de cada descarga.

1. Descargar Godot 4.7.2-stable para Windows de 64 bits y dejar los dos ejecutables, sin renombrarlos, en
   `.tools\godot\`: `Godot_v4.7.2-stable_win64.exe` (editor) y `Godot_v4.7.2-stable_win64_console.exe` (consola, la
   que usan los scripts).
2. Instalar las plantillas de exportación de la misma versión en Editor › Manage Export Templates… (o descomprimir
   `Godot_v4.7.2-stable_export_templates.tpz` en `%APPDATA%\Godot\export_templates\4.7.2.stable\`) (Godot Engine,
   s. f.-c).
3. Descargar GDScript-formatter 0.27.0 en `.tools\gdscript-formatter\gdscript-formatter.exe` (solo para el gate).
4. Opcional, para publicar: butler 15.32.0 en `.tools\butler\` y GitHub CLI (`gh`).

El proyecto no abre en Godot 4.5 porque Rapier 2D 0.36.0 exige Godot 4.7 (ADR-011).

### 7.2.3 Abrir el proyecto

1. Abrir `.tools\godot\Godot_v4.7.2-stable_win64.exe` (o `edit.cmd`). En el Project Manager, `Import` y elegir el
   `project.godot` de la carpeta del repositorio.
2. La primera importación crea `.godot/`. Por línea de comandos se hace con `tools\import.ps1`, que también crea los
   `.uid` que falten (se versionan).
3. F5 ejecuta el juego desde la escena principal, `src/game/main.tscn`. Para lanzarlo sin el editor: `play.cmd`
   (`--quick` salta la sala); para probar en red en un solo PC: `host.cmd` y `join.cmd`.

### 7.2.4 Complementos

Tabla: Complementos del proyecto y su activación {#tab:d9-complementos}

| Complemento | Carpeta | Tipo | Activación |
|---|---|---|---|
| Godot Rapier Physics 2D 0.36.0 | `addons/godot-rapier2d/` | GDExtension | No hace falta activarlo: Godot lo carga solo, y `project.godot` lo elige como motor (`2d/physics_engine="Rapier2D"`) |
| EOSG 2.3.1 (solo la parte nativa) | `addons/epic-online-services-godot/` | GDExtension | Se carga solo. No se activa ningún plugin del editor (ADR-008) |
| GUT 9.7.1 | `addons/gut/` | Plugin del editor | Para las pruebas por línea de comandos no hace falta. Para usar el panel GUT del editor, activarlo en Project › Project Settings › Plugins |

**Credenciales de Epic Online Services.** La partida por internet necesita `data/eos/credentials.cfg`, que no está en el
repositorio. Se copia `data/eos/credentials.example.cfg` con ese nombre y se rellena con los datos del producto en el
Epic Developer Portal. Sin ese archivo el juego funciona igual y la caja `INTERNET` dice `SIN EOS`.

### 7.2.5 Ejecutar las pruebas

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools\run_tests.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File tools\run_scene.ps1 -Scenario perf4 -Seconds 32
powershell -NoProfile -ExecutionPolicy Bypass -File tools\gate.ps1
```

- `run_tests.ps1` corre las 1968 pruebas GUT y deja el reporte JUnit en `.out\gut.xml`.
- `run_scene.ps1` corre un escenario (`src/debug/scenarios/sc_<nombre>.gd`) y muestra su veredicto.
- `gate.ps1` encadena import, lint, formato, GUT, los escenarios M1 y los pares de red M2. Tarda unos 80 minutos y su
  última línea (`Gate: …`) va en el mensaje de cada commit. Con `-SkipM2` se salta la parte de red.

Una corrida es verde solo si no hay tiempo agotado, Godot sale con 0, el log existe, no hay líneas `ERROR:` y aparece el
centinela (ADR-001). No hay que lanzar Godot a mano ni matar procesos por nombre.

### 7.2.6 Exportar el build

- **Desde el editor:** Project › Export…, preset `Windows Desktop` (ya configurado en `export_presets.cfg`), y
  `Export Project…`. El preset excluye `tests/`, `tools/`, `docs/` y `addons/gut/`.
- **Por línea de comandos:** `tools\export.ps1` exporta a `.out\build\` y deja el zip
  `.out\build\super-stick-brawl-win64.zip` (exe, pck, las DLL y las licencias). Después, `tools\smoke_build.ps1`
  comprueba que el build exportado arranca y se une a un anfitrión.

### 7.2.7 Publicar una versión

1. Subir `config/version` en `project.godot` y `application/file_version` en `export_presets.cfg`, y añadir la sección
   de la versión a `CHANGELOG.md`.
2. Con el gate en verde y todo en `main`, crear el tag anotado y la release con el zip (GitHub, s. f.-b):

   ```powershell
   git tag -a v1.0.0 -m "Super Stick Brawl 1.0.0"
   git push origin v1.0.0
   gh release create v1.0.0 .out\build\super-stick-brawl-win64.zip --title "Super Stick Brawl 1.0.0" --notes-file <notas>
   ```

3. Subir el build a itch.io con `tools\publish_itch.ps1 -Target <usuario>/super-stick-brawl` (ADR-009; detalle en
   `docs/ITCH.md`).

[PENDIENTE: que una persona ajena al grupo siga este manual en un PC limpio y obtenga el mismo build (guía, lista de
chequeo 16)].

## 7.3 Notas de versión

`CHANGELOG.md`, en la raíz del repositorio, sigue el formato de Keep a Changelog (Keep a Changelog, s. f.) con una
sección por versión: 0.1.0 (2026-10-19), 0.2.0 (2026-10-21) y la 1.0.0 en preparación. Estas son las notas de la
versión 1.0.0 tal como quedan hoy:

**[1.0.0] - [PENDIENTE: fecha de entrega]**

- **Añadido:** las 18 acciones de teclado en el Input Map (`kb1_*` y `kb2_*`), leídas por tecla física (P3, ADR-012).
  [PENDIENTE: pausa en partida local y `Reiniciar ronda` (P1); pantalla `Créditos` (P2)].
- **Cambiado:** `ControlsScreen` muestra las teclas que dice el Input Map.
- **Corregido:** [PENDIENTE: lo que se corrija en I4, por ejemplo DF-04].

Limitaciones conocidas de la versión 1.0.0:

- Solo Windows de 64 bits con DirectX 12; no hay versión web ni de Linux.
- En red no hay pausa ni migración de anfitrión: si el anfitrión se va, la partida termina para todos.
- No se pueden reasignar las teclas dentro del juego.
- Defectos abiertos: la escopeta apenas empuja al rival (DF-02), la granada atraviesa a los jugadores (DF-03) y la
  espada no ataca en el aire (DF-04) [PENDIENTE: actualizar si se corrigen].
- Las credenciales de cliente de EOS van dentro del juego y se pueden extraer (ADR-008).
- El resto de la deuda técnica está en el capítulo 5.5.

## 7.4 Métricas de proceso

### 7.4.1 Velocidad por iteración

Las historias de usuario se estimaron en puntos al escribir este documento, a partir de lo que se construyó en cada
iteración (estimación retrospectiva, capítulo 1.5); en I1 a I3 no hubo compromiso previo, así que los puntos
comprometidos son los terminados. El backlog total es de 50 historias y 270 puntos.

Tabla: Velocidad por iteración {#tab:velocidad}

| Iteración | Fechas (días calendario) | Puntos comprometidos | Puntos terminados | Historias terminadas | Commits | Velocidad (puntos por día) |
|---|---|---|---|---|---|---|
| I1 | 2026-10-07 a 2026-10-08 (2 días) | 111 | 111 | 24 | 55 | 55,5 |
| I2 | 2026-10-12 a 2026-10-16 (5 días) | 92 | 92 | 14 | 67 | 18,4 |
| I3 | 2026-10-17 a 2026-10-21 (5 días) | 53 | 53 | 8 | 26 | 10,6 |
| I4 | 2026-10-23 a [PENDIENTE: entrega] | 14 | [PENDIENTE] | [PENDIENTE] (comprometidas: HU-06, HU-07, HU-11 y HU-46) | [PENDIENTE] | [PENDIENTE] |
| Total | 12 días con commits hasta I3 | 270 | 256 | 46 | 148 | 21,3 |

Nota. Puntos y commits de `docs/parcial/_ids.md` (§1) y de `git log` sobre `main` hasta `76e0963`.
[PENDIENTE: el equipo confirma la estimación retrospectiva].

### 7.4.2 Burndown

La @fig:burndown muestra los puntos que quedaban al final de cada iteración frente a la línea ideal, que reparte los
270 puntos por igual entre las 4 iteraciones.

![Burndown del proyecto: puntos de historia restantes por iteración](../diagramas/burndown.png){#fig:burndown}

Nota. Elaboración propia con `tools/docs/burndown_chart.py`. Datos en `docs/diagramas/burndown.csv` (DIAG-33): quedaban
270, 159, 67 y 14 puntos al empezar y al final de I1, I2 e I3. La línea real de I4 se completa al entregar.

Análisis:

- **El ritmo fue muy alto al principio y bajó después.** En I1 se terminó el 41 % del backlog en 2 días: el núcleo
  (ragdoll, red, combate y sala) se hizo con agentes de IA trabajando en paralelo, y cada historia era grande. La
  velocidad bajó de 55,5 a 18,4 y a 10,6 puntos por día porque las historias de I2 e I3 (armas, mapas, red por
  internet, narrativa) tenían más ajustes a ojo y más pruebas de red, que corren en tiempo real.
- **La línea real va siempre por debajo de la ideal:** el proyecto iba adelantado sobre un reparto uniforme. Al cerrar
  I3 quedaban 14 puntos, los de la iteración del parcial.
- **Lo que no muestra el burndown:** los puntos son retrospectivos, así que el gráfico mide lo que se hizo, no la
  precisión de una planificación previa. El trabajo de documentación de I4 no tiene historias de usuario y no aparece.

### 7.4.3 Contribuciones por integrante

Tabla: Contribuciones por integrante {#tab:d9-contribuciones}

| Integrante | Rol | Commits | PR creados | PR revisados | HU terminadas (puntos) |
|---|---|---|---|---|---|
| Erick Ocampo (`KENSHIN11083012`) | Líder técnico y desarrollo | 149 en `main`; 182 en todas las ramas | 0 [PENDIENTE] | 0 [PENDIENTE] | 46 (256) |
| Daniel Arteaga | Calidad y pruebas | 0 [PENDIENTE] | 0 [PENDIENTE] | 0 [PENDIENTE] | 0 [PENDIENTE] |
| Andres Rodriguez | Diseño y documentación | 0 [PENDIENTE] | 0 [PENDIENTE] | 0 [PENDIENTE] | 0 [PENDIENTE] |

Nota. Commits contados con `git shortlog -sn --no-merges` (Git, s. f.) el 2026-10-23. Todos los commits llevan la línea
`Co-Authored-By` de un agente de IA (Claude Opus 5.5 o Claude Fable 5.1; ver 2.7.6 y 1.3.2).

**Por qué la participación es tan desigual.** Hasta el 2026-10-21 el proyecto tuvo una sola rama y un solo autor en
git: Erick dirigió el desarrollo con agentes de IA, con la regla "una sola rama, nunca crear ramas", y por eso no hay
pull requests. El riesgo R-04 (un solo autor y 0 PR) se materializó. Desde el 2026-10-23 el equipo trabaja con ramas y
pull requests revisados por otro integrante (capítulo 5.3.2) [PENDIENTE: registrar aquí los commits, los PR y las
revisiones de Daniel y Andres en I4; la guía pide al menos 8 PR revisados, repartidos entre todos los integrantes].

## 7.5 Retrospectiva y lecciones aprendidas

### 7.5.1 Qué funcionó

- **El gate en cada commit.** 121 de los 148 commits de `main` llevan su línea `Gate:`. Las pruebas pasaron de 6 a
  1961 (GUT), de 1 a 262 corridas M1 y de 0 a 176 pares de red, y cada escenario nuevo se quedó en el gate como prueba
  de regresión.
- **Medir antes de decidir.** El motor de física (ADR-002), el umbral de las articulaciones (ADR-003) y la detección de
  caídas (ADR-006) se decidieron con mediciones y umbrales, y no hubo que volver atrás.
- **Un solo código para local y red.** La partida local es su propio anfitrión, así que cada prueba local prueba
  también la lógica del anfitrión; la red por internet (EOS) llegó en dos sub-fases y funcionó en la primera prueba
  entre dos redes (H-04).
- **Ritmo de entrega.** Dos versiones publicables (0.1.0 y 0.2.0) en 15 días.

### 7.5.2 Qué no funcionó

- **Las pruebas de red intermitentes** (R-05, DF-26): del 2026-10-14 al 2026-10-19 hubo gates repetidos por carreras de
  las propias pruebas, hasta el reintento acotado de ADR-007.
- **Una prueba que depende de la máquina** (R-06, DF-27): `perf4` falló en el equipo secundario con 1,745 ms y pasa en
  el de referencia con 0,83 ms.
- **La documentación de plan se quedó atrás** (R-07): `docs/PLAN.md`, `docs/PROTOCOL.md` y otros textos siguen con
  datos viejos ("56 mapas", `Protocol.VERSION` 7 y 20).
- **Proceso individual** (R-04): un autor, una rama y ningún pull request, que la guía exige.
- **Pocas pruebas con personas:** solo las pruebas a mano de Erick, con defectos abiertos desde el 2026-10-15 (DF-02 a
  DF-04), y ningún tester externo todavía.
- **Cortes de trabajo por la cuota de los agentes** (R-12): con más de 3 agentes a la vez la sesión se cortaba.

### 7.5.3 Qué haríamos distinto

- Trabajar con ramas y pull requests desde el primer día, con cada integrante como autor y como revisor.
- Probar el build exportado y con mandos reales desde la primera semana, no solo con entrada simulada.
- Hacer sesiones cortas de prueba con personas externas en cada iteración, no al final.
- Actualizar los documentos de diseño en el mismo commit que el código.
- Separar las pruebas de rendimiento del gate de cada commit, o medirlas con métricas que no dependan de la carga.

### 7.5.4 Lecciones aprendidas

<!-- GEN:LECCIONES -->
Tabla: Lecciones aprendidas {#tab:d9-lecciones}

| ID | Área | Situación (qué ocurrió) | Impacto en el proyecto | Recomendación |
|---|---|---|---|---|
| LA-01 | Física | Godot Physics separaba las articulaciones 13-39 px en un choque oblicuo a 2600 px/s (límite 6); una prueba A/B con umbrales numéricos llevó a Rapier 2D el primer día | El ragdoll aguanta; ~20 % más de coste por tick | Medir con umbrales antes de elegir el motor de física |
| LA-02 | Pruebas | El código de salida de Godot no sirve como veredicto: un error de parseo o un `push_error` salen con 0 | Sin un criterio propio habría falsos verdes | Exigir log sin `ERROR:`, centinela y `gut.xml` |
| LA-03 | Red | Con los ajustes por defecto de ENet el anfitrión recibía 121 de 152 snapshots y el títere se congelaba | Corrección de la red el primer día | Probar con dos procesos desde la primera sub-fase de red (M2) |
| LA-04 | Pruebas de red | Los pares M2 fallaban por carreras del guion, no del juego (con N = 130 y p = 1 %, solo el 27 % de gates limpios) | Gates repetidos (R-05) | Esperar condiciones observables, variantes `_late` y reintento acotado |
| LA-05 | Rendimiento | `perf4` dio 1,14 ms con 6 procesos de Godot y 1,68-1,87 ms con 12-16; hoy falló con 1,745 ms | Gates rojos que no son del juego | Medir en máquina en silencio o con métricas que no dependan de la carga |
| LA-06 | Build | Las teclas de prueba K, R, F6 y F7 funcionaban en el juego exportado, también en red | Se podía volar en una partida online | Separar las herramientas de depuración con `OS.is_debug_build()` y probar el exportado pronto |
| LA-07 | Proceso | Los documentos de plan no se actualizaron con el código (`docs/PLAN.md` §9, `docs/PROTOCOL.md`, "56 mapas") | Incoherencias que la guía penaliza (R-07) | Actualizar la documentación en el mismo commit que el código |
| LA-08 | Herramientas | `git worktree remove` siguió el enlace `.tools` y borró el formateador de `main` | Restauración y procedimiento nuevo | Procedimiento fijo de borrado de copias |
| LA-09 | Entrada | El mando real de Erick tenía un desvío de −0,88 en X en reposo: se unía y corría solo | Calibración del reposo (`PadCalibration`) | Probar pronto con hardware real; los eventos sintéticos no bastan |
| LA-10 | Red local | En un PC con WSL la sala mostraba la IP del adaptador virtual y los broadcast no cruzaban de cable a Wi-Fi | Unirse fallaba (DF-08, DF-09) | Saltar adaptadores virtuales y preguntar directamente a la red /24 |
| LA-11 | Motor | Una constante `Array[PackedStringArray]` con literales cuelga Godot 4.7.2 al recorrerla | Cuelgue del motor (DF-22) | Evitar construcciones poco usadas del motor y aislar el caso en una prueba |
| LA-12 | Narrativa | La intro de L1 "se partía por la mitad" y se rehízo en tres rondas con el visto bueno de Erick | Un día más de trabajo (`7000834`) | Validar pronto con quien decide el gusto |

Nota. Fuente de cada lección en `docs/parcial/_ids.md` (§13.2): ADR, defecto, commit o sección de `docs/STATUS.md`.
<!-- /GEN:LECCIONES -->

### 7.5.5 Trabajo futuro

Queda fuera de la versión 1.0.0 (ver "Fuera de alcance" en el capítulo 1 y los requisitos Won't del capítulo 3):

- Reasignar las teclas dentro del juego y probar con más modelos de mando.
- Pausa en red y migración de anfitrión; unirse a mitad de partida y reconexión.
- Bots para jugar solo; modo por rondas; equipos.
- Los mapas de los temas Desierto, Invierno y Oeste con las mecánicas físicas (cajas, barriles, hielo y cadenas), que
  hoy solo se usan en el nivel de prueba 201.
- Corregir los defectos abiertos (DF-02, DF-03 y DF-04) y pagar la deuda técnica del capítulo 5.5, empezando por la
  separación de quien va encima de una caja que cae en un cliente (DT-01).
- Versión para Linux y, si se mantiene Godot, versión web.
- Arte definitivo y nombres propios para las armas.
