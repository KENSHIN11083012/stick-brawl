# Hechos A4: proceso, planeación y versiones

Inventario de hechos del repositorio para el capítulo 1 (acta, metodología, iteraciones, hitos, riesgos), el
capítulo 5 (control de versiones, gestión de configuración) y el capítulo 7 (notas de versión, métricas,
retrospectiva). No va en el PDF. Cada dato lleva su fuente: `ruta:línea`, un commit (`abc1234`) o un comando de git
de solo lectura.

- Base: commit `76e0963` (2026-10-21 09:07, "chore(release): version 0.2.0") más los cambios sin commit de la
  sub-fase P3 (`project.godot` sección `[input]` en `project.godot:45`, `src/input/keyboard_input_provider.gd`,
  `src/ui/controls_screen.gd`, `tests/unit/test_input_map_actions.gd`). Inventario hecho el 2026-10-23.
- Comandos usados: `git log --date=short`, `git log --reverse --date=format:'%Y-%m-%d %H:%M'`, `git shortlog -sne HEAD`,
  `git tag -n9`, `git cat-file -t <tag>`, `git merge-base --is-ancestor`, `git branch -a`, `git worktree list`,
  `git log --merges`, `git show --stat`, `git ls-remote --tags origin`.
- Fechas: las de git son de autor (`%ad`), zona -0500. Solo 5 commits tienen fecha de commit distinta de la de autor
  (los de habilidades `7db44a8`, `bbd11d5`, `1113c47`, `034c83c`, `deff375`: hechos en una copia entre 07:00 y 17:05 del
  2026-10-08 y rehechos sobre `main` a las 17:06-17:43 del mismo día; `docs/STATUS.md:1415-1416`). No cambia ningún día.

---

## 1. Historial git

### 1.1 Resumen

| Dato | Valor | Fuente |
|---|---|---|
| Commits en `main` | 148 | `git log --oneline \| wc -l` |
| Primer commit | `2097a68` 2026-10-07 13:32 "chore: initialize godot 4.7.2 project" | `git log --reverse` |
| Último commit | `76e0963` 2026-10-21 09:07 "chore(release): version 0.2.0" | `git log -1` |
| Días naturales del proyecto (hasta el último commit) | 15 (2026-10-07 a 2026-10-21); 12 con commits | `git log --date=short` |
| Días sin commits | 2026-10-09, 2026-10-10, 2026-10-11, 2026-10-22 | idem |
| Autor (y committer) | 1: `KENSHIN11083012 <132079809+KENSHIN11083012@users.noreply.github.com>`, 148 commits | `git shortlog -sne HEAD`; `git log --format='%an %cn'` |
| Coautoría declarada | 148/148 commits con `Co-Authored-By`: 146 "Claude Opus 5.5", 2 "Claude Fable 5.1" (`deff375`, `1ae7521`) | `git log --format='%(trailers:key=Co-Authored-By)'` |
| Ramas | Solo `main` (local) y `origin/main`; `origin/HEAD -> origin/main` | `git branch -a` |
| Commits de merge | 0 | `git log --merges` |
| Pull requests | Ninguno: una sola rama por regla ("Una sola rama (`main`). Nunca crear ramas", `CLAUDE.md:17`; `docs/PLAN.md:29`). No se consultó la API de GitHub | `CLAUDE.md:17` |
| Remoto | `origin` = `github.com/KENSHIN11083012/stick-brawl` (`docs/HANDOFF.md:15`); privado al crearlo el 2026-10-08 (diff de `faff515` en `docs/HANDOFF.md`). `origin/main` = `76e0963` y los 9 tags están en el remoto | `git ls-remote --tags origin`; `git log -1 origin/main` |
| Copias de trabajo (worktrees) hoy | Ninguna además de la principal | `git worktree list` |

Nota: `VERSIONS.md:21-22` y `docs/DECISIONS.md:32` (D13) siguen diciendo "repo solo local", ya no es cierto
(ver `docs/HANDOFF.md:14-18`).

### 1.2 Commits por día

| Día | Commits | Acumulado | Iteración propuesta (sección 3) |
|---|---|---|---|
| 2026-10-07 | 37 | 37 | I1 |
| 2026-10-08 | 18 | 55 | I1 |
| 2026-10-09 a 2026-10-11 | 0 | 55 | (mudanza de PC el 2026-10-08, `faff515`; nada más registrado) |
| 2026-10-12 | 6 | 61 | I2 |
| 2026-10-13 | 19 | 80 | I2 |
| 2026-10-14 | 22 | 102 | I2 |
| 2026-10-15 | 18 | 120 | I2 |
| 2026-10-16 | 2 | 122 | I2 |
| 2026-10-17 | 1 | 123 | I3 |
| 2026-10-18 | 8 | 131 | I3 |
| 2026-10-19 | 9 | 140 | I3 |
| 2026-10-20 | 5 | 145 | I3 |
| 2026-10-21 | 3 | 148 | I3 |
| 2026-10-22 | 0 | 148 | — |
| 2026-10-23 | 0 (cambios sin commit de P3 y carpeta `docs/parcial/` sin seguimiento) | 148 | I4 |

Fuente: `git log --date=short --pretty=format:'%ad' | sort | uniq -c` y `git status` de la sesión.

Muchos commits comparten minuto (p. ej. 12 a las 2026-10-13 03:46, 6 a las 2026-10-14 04:00, 7 a las 08:38): son
integraciones por lotes de trabajo hecho en copias aparte (ver 1.6 y `docs/STATUS.md:1411-1413`).

### 1.3 Por tipo de Conventional Commit

| Tipo | Commits | % | I1 | I2 | I3 |
|---|---|---|---|---|---|
| `feat` | 90 | 60,8 % | 41 | 37 | 12 |
| `docs` | 27 | 18,2 % | 5 | 13 | 9 |
| `test` | 11 | 7,4 % | 2 | 9 | 0 |
| `fix` | 9 | 6,1 % | 2 | 4 | 3 |
| `chore` | 8 | 5,4 % | 5 | 1 | 2 |
| `build` | 2 | 1,4 % | 0 | 2 | 0 |
| `refactor` | 1 | 0,7 % | 0 | 1 | 0 |
| **Total** | **148** | 100 % | 55 | 67 | 26 |

- Cumplimiento del formato `tipo(ámbito): descripción` (regex `^[a-z]+(\([a-z0-9_-]+\))?!?: .+`): **148/148 (100 %)**.
  Con ámbito: **116/148 (78,4 %)**; sin ámbito: 32 (26 `docs`, 2 `chore`, 2 `build`, 1 `fix`, 1 `test`).
  Descripciones en inglés, en imperativo y minúscula (p. ej. `feat(combat): add smash knockback formula`).
- Ámbitos usados (veces): `net` 22, `levels` 16, `decision` 8, `weapons` 7, `stickman` 7, `combat` 7, `input` 6,
  `tools` 5, `lore` 5, `audio` 5, `abilities` 5, `ui` 4, `feel` 4, `lobby` 3, `bosses` 3, `art` 3, `game` 2,
  `status` 1, `release` 1, `physics` 1, `camera` 1.
- Tipo `wip`: 0 en `main`. Existe solo en los commits de las etiquetas `wip-*` que no están en `main`: 25 commits
  (16 `wip`, 5 `docs`, 4 `feat`) (`git log HEAD..wip-physics`, `HEAD..wip-strike`, `HEAD..wip-weapons`). Por regla,
  "Los agentes hacen commits `wip(...)`; quien integra los reescribe como `feat/fix/test(...)` con la línea `Gate:`"
  (`docs/HANDOFF.md:135-136`).
- Línea `Gate:` en el cuerpo: 121/148 commits. La llevan todos los `feat` (90), `fix` (9), `test` (11), `refactor` (1),
  `chore` (8) y 1 de 2 `build`; de los `docs`, solo 1 de 27 (`1ca38bf`). Regla: "Ningún commit sin `gate.ps1` en
  verde; su última línea (`Gate: …`) va en el cuerpo del commit" (`CLAUDE.md:31`). Los `docs` sin gate no tocan código.

### 1.4 Tags

| Tag | Tipo | Fecha | Apunta a | Mensaje | ¿En `main`? |
|---|---|---|---|---|---|
| `fase-0` | anotado | 2026-10-07 | `e0d2148` chore(tools): add lint rules and commit gate | "fin de fase 0: entorno, tests, harness y gate" | sí |
| `fase-1` | anotado | 2026-10-07 | `9a0b2af` docs: close phase 1 after the H1 gate | "fin de fase 1: stickman controlable (hito H1)" | sí |
| `fase-2` | anotado | 2026-10-07 | `89f4652` feat(net): handle disconnects and add manual host and join | "Fase 2: ragdolls sincronizados en red (codigo). Pendiente de Erick: hito H2 y export de Windows." | sí |
| `fase-3` | anotado | 2026-10-07 | `a713496` feat(lobby): add local and online lobby | "Fase 3: enrutado de entrada, pulsa para unirte, fases de partida y lobby" | sí |
| `fase-4` | ligero (sin mensaje ni fecha propia) | commit del 2026-10-08 | `2492a21` feat(combat): add blast zones, stocks, respawn, smash-style hud, names and winner crown | — | sí |
| `wip-abilities` | ligero | commit del 2026-10-08 | `deff375` feat(abilities): add hud cooldown line and remeasure on match rules | — | sí |
| `wip-strike` | ligero | commit del 2026-10-08 | `922086a` wip(combat): charge glow on the striking arm (NOT gated) | — | no (2 commits fuera; base `faff515`) |
| `wip-weapons` | ligero | commit del 2026-10-08 | `952dc0a` docs(weapons): note 6c state and what is left | — | no (7 commits fuera; base `faff515`) |
| `wip-physics` | ligero | commit del 2026-10-14 | `cbf3080` docs(levels): document the parked second tranche of map mechanics (NOT gated) | — | no (16 commits fuera; base `c0c79b9`) |

Fuente: `git tag -n9`, `git cat-file -t`, `git merge-base --is-ancestor <tag> HEAD`. De los tags ligeros no se puede
saber cuándo se crearon, solo la fecha del commit al que apuntan.

- **No hay tags de versión** (`v0.1.0`, `v0.2.0`): las versiones solo están en `config/version` (sección 8).
- **No hay tags `fase-5` … `fase-11`**, aunque la regla pide "tag `fase-N` al cerrar cada fase" (`CLAUDE.md:17`,
  `docs/PLAN.md:399`). A partir de la Fase 5 el trabajo se hizo en paralelo y por lotes (sección 2.7).
- `wip-physics` se integró después con commits nuevos (`5b69fdd`, `057ca91`, `19b0aa4`, `9e07bd7`); la etiqueta "queda
  solo como historia" (`docs/HANDOFF.md:100-102`).

### 1.5 Otras observaciones medibles

- **Gate por lotes.** 50 commits llevan "Gate del arbol final del lote (…)": el gate completo se corrió sobre el árbol
  final de un lote y la misma línea va en todos sus commits. 11 lotes, todos entre 2026-10-12 y 2026-10-15
  (`git log --format=%b`):

| Lote (texto del commit) | Commits | Gate del árbol final |
|---|---|---|
| musica, icono y aviso de conexion | 4 | gut 1088/1088 \| M1 126/126 \| M2 61/61 |
| camara lenta del KO final y cierre de la Fase 9 | 2 | gut 1103/1103 \| M1 131/131 \| M2 64/64 |
| dibujo del stickman, poses y blandura, exportacion preparada | 4 | gut 1144/1144 \| M1 134/134 \| M2 64/64 |
| teoria de decisiones y trampas de la Fase 8 | 12 | gut 1477/1477 \| M1 150/150 \| M2 76/76 |
| armas 6a-6c y arreglos de pruebas intermitentes | 3 | gut 1583/1583 \| M1 171/171 \| M2 97/97 |
| golpe, mecanicas de mapa, catalogo de mapas y arreglos de pruebas | 6 | gut 1716/1716 \| M1 191/191 \| M2 118/118 |
| armas nuevas, director de armas y reintento en el gate | 7 | gut 1825/1825 \| M1 229/229 \| M2 134/134 |
| 40 mapas, pruebas por temas y armas lejos de trampas | 4 | gut 1826/1826 \| M1 244/244 \| M2 134/134 |
| sonidos propios y municion predicha por el tirador | 4 | gut 1862/1862 \| M1 244/244 \| M2 134/134 |
| lanzamiento de trampa predicho y pruebas de red frageles | 2 | gut 1871/1871 \| M1 244/244 \| M2 149/149 (intermitentes: thruster/lag 5/5) |
| intermitente del propulsor y ultimas pruebas de red frageles | 2 | gut 1871/1871 \| M1 244/244 \| M2 156/156 |

- **Regla "≤ 6 archivos nuevos por sub-fase"** (`CLAUDE.md:14`): 23 de 148 commits añaden más de 6 archivos (contando
  scripts, escenas, datos `.tres` y tests; sin `.uid` ni `addons/`). Los mayores: `291d785` (37, mecánicas de mapa),
  `b532b2b` (33, armas 6a-6c), `2097a68` (26, inicio), `050c4b6` (23, catálogo de mapas), `cfada0c` y `ad8379b`
  (20 cada uno, mapas). Fuente: `git show --diff-filter=A --name-only`.
- **Crecimiento de las pruebas** (última línea `Gate:` de cada día; sección 3.3).
- **Horas de commit** (hora local): hay commits a todas las horas salvo 05 y 10; máximos a las 03 (15), 07 (13),
  08 y 15 (12), 22 (11) (`git log --date=format:'%H'`).

---

## 2. Fases y sub-fases: plan frente a lo hecho

### 2.1 Protocolo del plan

"Protocolo por sub-fase (1 objetivo, ≤ 6 archivos nuevos, 1 gate, 1 commit)": antes, plan en una frase, árbol de
archivos, gate con umbrales y preguntas abiertas con su valor por defecto, y esperar el OK; después, resumen del gate,
`git show --stat`, diffs y `docs/STATUS.md` actualizado; si el gate falla 3 veces, parar; tag `fase-N` al cerrar
cada fase (`docs/PLAN.md:392-399`, igual en `CLAUDE.md:14-18`).

El plan **no tiene fechas de calendario**: solo orden de fases, criterios "Hecho cuando" e hitos
(`docs/PLAN.md:15-16`, `docs/PLAN.md:401-498`; `grep 2026 docs/PLAN.md` no da ninguna fecha del proyecto).
`docs/PLAN.md` se tocó por última vez el 2026-10-07 (`2f1df03`), así que no recoge los cambios posteriores.

### 2.2 Fase 0 — Entorno (tag `fase-0`)

| Plan | Commit real | Fecha y hora | Gate del commit |
|---|---|---|---|
| 0a proyecto, `.gitignore`, `CLAUDE.md`, `VERSIONS.md` | `2097a68` chore: initialize godot 4.7.2 project | 2026-10-07 13:32 | import OK \| branch main \| no .import/.uid inside .out, .tools or tools |
| 0b GUT 9.7.1 + formateador | `ac4393b` test: add gut 9.7.1 and headless runner | 13:41 | import OK \| fmt OK \| gut 2/2 |
| 0c harness, escenarios, captura | `805300a` chore(tools): add debug harness and scenario runner | 13:44 | gut 5/5 \| scene empty OK \| capture 1280x720 OK |
| 0d (0c partida en dos) lint, gate y sondas; ADR-001 | `e0d2148` chore(tools): add lint rules and commit gate | 13:47 | gut 6/6 \| M1 1/1 |

"La 0c del plan se partió en 0c (harness y captura) y 0d (lint, gate y sondas)" (`docs/STATUS.md:31`).

### 2.3 Fase 1 — Stickman controlable → hito H1 (tag `fase-1`)

| Plan (`docs/PLAN.md:411-424`) | Commit real | Hora (2026-10-07) | Gate |
|---|---|---|---|
| 1a `PlayerInput` + teclado y guion | `e78d13a` | 13:49 | gut 16/16 \| M1 1/1 |
| 1b nivel de prueba, capas, cámara fija | `a3a9517` | 13:51 | gut 16/16 \| M1 2/2 |
| 1c ragdoll pasivo (ADR-003) | `ec953b5` | 14:04 | gut 24/24 \| M1 5/5 |
| 1d músculos PD y límites (ADR-004) | `1834c5c` | 14:12 | gut 37/37 \| M1 8/8 |
| 1e spike A/B Godot Physics frente a Rapier (ADR-002) | `4b064fa` chore(physics): choose 2d physics engine | 14:28 | gut 37/37 \| M1 20/20 |
| 1f equilibrio | `1ff3203` | 14:33 | gut 44/44 \| M1 23/23 |
| 1g correr | `42e9f7e` | 14:41 | gut 54/54 \| M1 26/26 |
| 1h salto, coyote y buffer | `fd77c27` | 14:59 | gut 64/64 \| M1 27/27 |
| 1i knockback y levantarse | `2f1df03` | 15:10 | gut 74/74 \| M1 30/30 |
| 1j H1: escena jugable con teclado | `c7e9515` feat(game): add keyboard playable test scene | 15:27 | gut 74/74 \| M1 31/31 |
| cierre de fase tras H1 | `9a0b2af` docs: close phase 1 after the H1 gate | 15:32 | (docs) |

### 2.4 Fase 2 — Dos ragdolls en red → hito H2 (tag `fase-2`)

| Plan (`docs/PLAN.md:445-455`) | Commit real | Hora (2026-10-07) | Gate |
|---|---|---|---|
| 2a `NetManager`, `enet_transport`, saludo, `NetClock` | `65869ef` | 15:39 | gut 95/95 \| M1 31/31 |
| 2b `run_net_pair.ps1` (en el repo se llamó 2a2, `docs/STATUS.md:31`, `:964-966`) | `cfc474b` test(net): add net pair runner and connection smoke test | 15:44 | gut 95/95 \| M1 31/31 \| M2 3/3 |
| 2c `PlayerRegistry`, `SpawnManager` | `b7240d5` | 15:56 | gut 110/110 \| M1 32/32 \| M2 4/4 |
| 2d códec y títere | `de2df7b` | 16:03 | gut 120/120 \| M1 33/33 \| M2 4/4 |
| 2e (2e1) envío a 30 Hz, `PuppetDriver` (ADR-005) | `11f8059` | 16:27 | gut 134/134 \| M1 34/34 \| M2 6/6 |
| 2e2 simulador de latencia y overlay F3 | `6ae891c` | 16:52 | gut 152/152 \| M1 34/34 \| M2 7/7 |
| 2e3 retraso de interpolación adaptativo | `ac0a5d0` | 17:15 | gut 171/171 \| M1 34/34 \| M2 8/8 |
| 2f desconexiones (ADR-006); **sin** export de Windows | `89f4652` | 17:38 | gut 183/183 \| M1 36/36 \| M2 13/13 |
| 2g H2: prueba con 2 ventanas | — (ver 2.11) | — | — |

El export de 2f quedó fuera de la fase: "The Windows export from the plan's 2f is NOT included: it needs the export
templates download" (cuerpo de `89f4652`); se hizo el 2026-10-15 (`4ef070d`).

### 2.5 Fase 3 — Lobby (tag `fase-3`)

| Plan (`docs/PLAN.md:457-464`) | Commit | Hora (2026-10-07) | Gate |
|---|---|---|---|
| 3a `InputRouter` | `5ca950d` | 18:06 | gut 218/218 \| M1 37/37 \| M2 13/13 |
| 3b pulsar para unirse | `cfb408f` | 18:20 | gut 239/239 \| M1 38/38 \| M2 14/14 |
| 3c fases de partida y carga sincronizada | `edb2c1c` | 19:10 | gut 271/271 \| M1 39/39 \| M2 18/18 |
| 3d lobby local y online | `a713496` | 19:46 | gut 287/287 \| M1 42/42 \| M2 19/19 |

`docs/STATUS.md:21` dice todavía "La Fase 3 quedó terminada sin tag `fase-3`": está desactualizado (el tag existe).

### 2.6 Fase 4 — Combate Smash → hito H3 (tag `fase-4`)

| Plan (`docs/PLAN.md:466-477`) | Commit | Fecha y hora | Gate |
|---|---|---|---|
| 4a fórmula | `9472dec` | 2026-10-07 21:09 | gut 301/301 \| M1 42/42 \| M2 19/19 |
| 4b `AttackData` + `ContentDB` | `133c01a` | 2026-10-07 21:17 | gut 326/326 \| M1 42/42 \| M2 19/19 |
| 4c hitbox, hurtbox, jab y golpe fuerte | `6424e8c` | 2026-10-07 21:54 | gut 368/368 \| M1 45/45 \| M2 19/19 |
| 4d + 4e golpe validado por el host y knockback afinado (un commit) | `b33791e` | 2026-10-07 23:41 | gut 588/588 \| M1 68/68 \| M2 28/28 |
| 4f + 4g zonas de muerte, vidas, HUD, corona (un commit; copia `integ`, `docs/STATUS.md:1546-1550`) | `2492a21` | 2026-10-08 12:17 | gut 939/939 \| M1 96/96 \| M2 41/41 |
| 4h H3: 10 partidas 1v1 | — (ver 2.11) | — | — |

### 2.7 Fases 5 a 11 (sin tags; hechas en paralelo en copias y traídas a `main`)

"Desde 4c varios subagentes trabajan a la vez en copias aparte (…) Sus commits se traen a `main` con
`git cherry-pick -n`, se pasa el gate completo aquí y se confirma" (`docs/STATUS.md:1411-1413`).

| Plan (`docs/PLAN.md:479-498`) | Lo hecho (commit, fecha) | Cambio frente al plan |
|---|---|---|
| 5a cámara de grupo | `3b53864` 2026-10-07 | — |
| 5b hit-stop visual, sacudida, partículas | `d88b2ea` 2026-10-08 | — |
| 5c parry de toque | sustituido por **escudo** temporizado: `968cfb1` 2026-10-08 ("add mouse aim, aimed attacks and timed shield block") | Pedido por Erick (`docs/ESTILO.md:39`; `docs/STATUS.md:1690`) |
| 5d cámara lenta del KO final | `f9057a5` 2026-10-12 | — |
| 6a1-6c caída, recoger/lanzar, pistola, espada y lanza, uzi, escopeta, sniper | `b532b2b` 2026-10-13 (un solo commit "add weapons 6a-6c"; cierre en `docs/STATUS.md:3189`) | 6 sub-fases en 1 commit |
| 6d lanzacohetes y lanzagranadas | `4390012` 2026-10-14 (más propulsor) | — |
| (fuera del plan) diez armas más del juego original | `153131a` 2026-10-14 | 19 armas en total (`docs/HANDOFF.md:61-63`); el plan decía 8 |
| 7a-7d habilidades | `7db44a8` (marco + embestida), `bbd11d5` (blink), `1113c47` (pisotón), `034c83c` (onda de choque), `deff375` (HUD), todos 2026-10-08 | Azul: onda de choque en vez de burbuja reflectora (`docs/STATUS.md:138-142`) |
| 8 cinco niveles con trampas | geometría `b3e9de5` 2026-10-07; trampas `63a3a3f`, `ecb2eaf`, `9aee1c1`, `35d5c5a`, `916f900` 2026-10-13 | — |
| (fuera del plan) mecánicas y catálogo de mapas | `291d785` mecánicas, `050c4b6` catálogo, `cfada0c`, `ad8379b` mapas (2026-10-14); mecánicas físicas `5b69fdd`, `057ca91`, `19b0aa4` (2026-10-15), `9e07bd7` (2026-10-16) | 56 mapas, 8 mecánicas de mapa más 4 físicas (`docs/HANDOFF.md:63-69`); el plan decía 5 niveles |
| 9 menú, resultados, opciones, mando | opciones `157ad58` y menú en partida `ca03e4c` (2026-10-07); tema `9efe1c9`, controles `762bd95` (2026-10-08); sala jugable `20919de` (2026-10-08); cierre `b4440ea` 2026-10-12 | Sala de entrada jugable en vez de menú (`docs/ESTILO.md:54-64`) |
| 10 glow, fondos, sonido, música | arte `b5622b4` 2026-10-07; música `25d1760` e icono `c440798` 2026-10-12; dibujo nuevo `9c634dd` 2026-10-13; sonidos `6b2968b`, `0103447`, `a40be12` 2026-10-14 | Todo generado por código (`docs/ITCH.md`, créditos) |
| 11 relay y build publicable | export preparada `b980b1a` 2026-10-13 (copia del 2026-10-12, "sin ejecutar", `docs/STATUS.md:2548-2551`); primera build `4ef070d` 2026-10-15; 11a-11d (2.9) | Relay = EOS (ADR-008) |
| (fuera del plan) Teoría de Decisiones (PPA) | `c1790af`, `10f1a6c`, `d664ee6`, `d8224bc`, `ef6e52a`, `63b1358`, `bbe6634` 2026-10-13; director de armas `92837cc` 2026-10-14 | Requisito de otra asignatura (`docs/HANDOFF.md:11-12`) |

### 2.8 Otros tramos fuera del plan (en `main`)

| Tramo | Commits | Fecha |
|---|---|---|
| Gate en paralelo (`-Jobs`) | `052504e` | 2026-10-08 |
| Ratón, golpes apuntados y escudo | `968cfb1` | 2026-10-08 |
| Cuerpos de gelatina | `40118ca` | 2026-10-08 |
| Mando con desvío (calibración) | `0537b38` | 2026-10-08 |
| Golpe con impulso, brillo de carga | `f500f35`, `8a6f5a0` | 2026-10-14 |
| Reintento de pares de red en el gate (ADR-007) | `9998b97` | 2026-10-14 |
| Pruebas de red frágiles y predicción | `c442ae3`, `06f10e5`, `f40f661`, `c0c79b9`, `e3d09a1`, `07aa126`, `2e94b87`, `789288e`, `e6ba154`, `9b1591d` | 2026-10-13 a 2026-10-15 |
| Pruebas a mano de Erick (`docs/PRUEBAS.md`) | `69d243e`, `f9d3639`, `065552e` | 2026-10-15 |
| Red local: IP real y búsqueda directa | `c09ad33` (2026-10-17), `4ee6ef5` (2026-10-18) | 2026-10-17/18 |

### 2.9 Fase 11 por sub-fases (11a-11d no están en el plan; se definieron el 2026-10-18, `docs/STATUS.md:4364-4365`)

| Sub-fase | Objetivo | Commits | Fecha | Gate | Cierre |
|---|---|---|---|---|---|
| 11a | Nombre "Super Stick Brawl" | `9a85923`, `5615326` | 2026-10-18 | gut 1918/1918 \| M1 252/252 \| M2 172/172 | `docs/STATUS.md:4348-4362` |
| 11b | EOS base: SDK y login anónimo (ADR-008) | `fcc4f63`, `c27196d`, `050a679`, `f0f0fe7` | 2026-10-18 | gut 1923/1923 \| M1 252/252 \| M2 172/172 (intermitentes: weapon_pickup/m3 5/5) | "CERRADA el 2026-10-18" (`docs/STATUS.md:4367`, `:4388-4397`) |
| 11c | Partidas por internet con código de sala EOS | `30a1ed5`, `80abdea`, `a4be7e9` | 2026-10-19 | gut 1930/1930 \| M1 252/252 \| M2 172/172 (intermitentes: weapon_pickup/client_throws_late 5/5) | Erick jugó entre dos PCs en redes distintas (`docs/STATUS.md:4421-4424`) |
| 11d | Publicar en itch.io con butler (ADR-009); versión 0.1.0 | `a2f084f` | 2026-10-19 11:12 | gut 1930/1930 \| M1 252/252 \| M2 172/172 (intermitentes: guns2/client_shoots 5/5, melee_weapons/lag_late 5/5) | Sin sección propia en `docs/STATUS.md`; texto y lista previa en `docs/ITCH.md` |

### 2.10 Lore y jefes (L1-L7), intro rehecha y versión 0.2.0

Plan de siete sub-fases decidido por Erick el 2026-10-19 (`docs/STATUS.md:4428-4431`; guion en `docs/LORE.md`).

| Sub-fase | Objetivo | Commit | Fecha y hora | Gate | Fuente |
|---|---|---|---|---|---|
| L1 | Intro muda al primer arranque y mural de la corona | `b9f5cc8` (+ `01ff075` docs) | 2026-10-19 13:17 | gut 1938/1938 \| M1 253/253 \| M2 172/172 | `docs/STATUS.md:4433-4442` |
| L2 | Ceremonia de la corona en resultados | `e3d1605` | 2026-10-19 15:23 | gut 1942/1942 \| M1 255/255 \| M2 172/172 (2 intermitentes) | `docs/STATUS.md:4446-4449` |
| L3 | Final oculto tras 10 victorias | `352e5cf` | 2026-10-19 21:16 | gut 1947/1947 \| M1 256/256 \| M2 172/172 | `docs/STATUS.md:4451-4457` |
| L4 | Viaje de la corona en el fondo de cada tema | `eb3d160` | 2026-10-19 23:19 | gut 1950/1950 \| M1 256/256 \| M2 172/172 (1 intermitente) | `docs/STATUS.md:4459-4464` |
| L5 | Base de jefes y el Portero (`boss_doorkeeper`, mapa 160) | `14cd0b8` | 2026-10-20 03:16 | gut 1954/1954 \| M1 259/259 \| M2 172/172 | `docs/STATUS.md:4466-4474` |
| L6 | La Armadura Vacía (`boss_armour`) y el Bufón (`boss_jester`), mapas 161-162 | `4043c66` | 2026-10-20 09:10 | gut 1957/1957 \| M1 259/259 \| M2 172/172 (1 intermitente; tercer intento) | `docs/STATUS.md:4476-4482` |
| L7 | El Trono (`boss_throne`, mapa 163), escenario de red `boss` y docs | `900bc8a` (+ `b39da33` docs) | 2026-10-20 11:10 | gut 1958/1958 \| M1 261/261 \| M2 176/176 | `docs/STATUS.md:4484-4489` |
| — | Teclas y datos de prueba fuera del juego exportado | `cc0e5b3` | 2026-10-20 19:56 | gut 1958/1958 \| M1 262/262 \| M2 176/176 | cuerpo de `cc0e5b3` |
| — | Intro rehecha (pelea dirigida con cámara, luz y sonido) | `7000834` (+ `176e878` docs) | 2026-10-21 02:17 (trabajo 2026-10-20/21) | gut 1961/1961 \| M1 262/262 \| M2 176/176 | `docs/STATUS.md:4501-4516` |
| — | Versión 0.2.0 | `76e0963` | 2026-10-21 09:07 | gut 1961/1961 \| M1 262/262 \| M2 176/176 | cuerpo de `76e0963` |

Mapas de jefes: `data/maps/boss/la_puerta_del_castillo.tres`, `la_armeria.tres`, `la_sala_del_bufon.tres`,
`el_salon_del_trono.tres`. `Protocol.VERSION` = 23 (`src/net/protocol.gd:10`).

### 2.11 Hitos

Hitos del plan: "H1 ragdoll controlable (fin Fase 1) → H2 dos ragdolls en red (fin Fase 2) → H3 1v1 online con puños
= puerta de diversión (fin Fase 4)" (`docs/PLAN.md:15-16`).

| Hito | Criterio del plan | Fecha prevista | Fecha real / estado | Evidencia |
|---|---|---|---|---|
| H1 | Erick juega 10 min: ¿responde?, ¿se cae solo?, ¿el salto? (`docs/PLAN.md:424`) | [DESCONOCIDO: el plan no fija fechas] | **2026-10-07, cumplido**: "Erick dio el OK para pasar a la Fase 2 el 2026-10-07, sin comentarios sobre la sensación de control" | `docs/STATUS.md:12`; `9a0b2af` (15:32); tag `fase-1` |
| H2 | 2 ventanas + latencia: tu personaje responde igual, el rival fluido (`docs/PLAN.md:455`) | [DESCONOCIDO] | [DESCONOCIDO: no hay registro formal de cierre]. `docs/STATUS.md:87-89` lo da como pendiente. Indicios de juego en red con personas: primera prueba a mano "dos PCs distintos, la build … del 2026-10-15" (`docs/PRUEBAS.md:13`); red local con la build del 2026-10-16 (`docs/STATUS.md:4330-4332`) | tag `fase-2` dice "Pendiente de Erick: hito H2" |
| H3 | 10 partidas 1v1 con otra persona: ¿divierte solo con puños? (`docs/PLAN.md:477`) | [DESCONOCIDO] | [DESCONOCIDO: no hay registro de las 10 partidas ni de la respuesta]. Valor por defecto D16: "Sin segunda persona en el hito H3: se pasa con clumsy y 2 jugadores en un teclado" (`docs/DECISIONS.md:35`). Indicio: partida por internet entre dos PCs el 2026-10-19 (`docs/STATUS.md:4421-4423`) | — |

Propuesta para la Tabla 9 de la guía (4 hitos; `.out/agent/guia_parcial.txt:420-431`), con hechos del repo:

| ID | Hito | Fecha real | Evidencia |
|---|---|---|---|
| H-01 | Stickman controlable (H1) | 2026-10-07 | `9a0b2af`, tag `fase-1`, `docs/STATUS.md:12` |
| H-02 | Combate Smash local y en red (fin Fase 4) | 2026-10-08 | `2492a21`, tag `fase-4` |
| H-03 | Primera build de Windows exportada y probada a mano en dos PCs | 2026-10-15 | `4ef070d` ("EXPORT OK … SMOKE OK"), `docs/PRUEBAS.md:13` |
| H-04 | Juego por internet (EOS) verificado entre dos redes | 2026-10-19 | `a4be7e9`, `docs/STATUS.md:4421-4424` |
| (H-05) | Versión 0.2.0 (lore y jefes) | 2026-10-21 | `76e0963` |
| (H-06) | Entrega v1.0.0 | [PENDIENTE: fecha de entrega del docente] | — |

---

## 3. Propuesta de 4 iteraciones (cortes de revisión)

Los cortes salen de los datos: los dos huecos sin commits (2026-10-09/11 y 2026-10-22) y los relevos escritos
(`1ae7521` el 2026-10-08, `c96d4d8` el 2026-10-14). Las fechas del borrador del encargo se confirman salvo I2, que
empieza el 2026-10-12 (no hay commits del 9 al 11).

| Iteración | Fechas reales | Objetivo | Commits | Gate al cierre | Tag / versión |
|---|---|---|---|---|---|
| I1 | 2026-10-07 → 2026-10-08 (2 días) | Base jugable: entorno, stickman ragdoll, red, lobby, combate Smash (Fases 0-4) y habilidades | 55 | `deff375`: gut 1048/1048 \| M1 126/126 \| M2 61/61 | `fase-0` … `fase-4`; `config/version` 0.0.1 |
| I2 | 2026-10-12 → 2026-10-16 (5 días) | Contenido: armas, mapas, trampas, mecánicas, Teoría de Decisiones, menús, música y sonido, primera build | 67 | `9e07bd7`: gut 1911/1911 \| M1 252/252 \| M2 172/172 | sin tag; build `4ef070d` (sin número de versión) |
| I3 | 2026-10-17 → 2026-10-21 (5 días) | Publicación y narrativa: red local, nombre, EOS/internet, itch.io, lore y jefes | 26 | `76e0963`: gut 1961/1961 \| M1 262/262 \| M2 176/176 | `config/version` 0.1.0 (`a2f084f`) y 0.2.0 (`76e0963`); sin tag git |
| I4 | desde 2026-10-23 → [PENDIENTE: fecha de entrega] | Parcial: P1 pausa local + "Reiniciar ronda", P2 "Créditos", P3 Input Map, documentación, v1.0.0, playtesting | 0 hasta hoy (P3 sin commit) | [PENDIENTE] | [PENDIENTE: v1.0.0] |

### 3.1 Entregables por iteración

**I1 (2026-10-07/08)**
- Fase 0: entorno, GUT 9.7.1, harness, lint y gate (`2097a68` … `e0d2148`), ADR-001.
- Fase 1: ragdoll, músculos, Rapier 2D (ADR-002, ADR-003, ADR-004), equilibrio, carrera, salto, knockback; H1.
- Fase 2: red ENet host-autoritativa, códec, títeres, simulador de latencia, desconexiones (ADR-005, ADR-006).
- Fase 3: `InputRouter`, unirse pulsando, fases de partida, lobby.
- Fase 4: fórmula de knockback, ataques, golpe validado por el host, vidas, HUD, corona.
- Adelantos de las Fases 5, 8, 9 y 10: cámara de grupo, hit-stop, 5 niveles sin trampa, opciones, sonidos sintetizados,
  selector de nivel y menú en partida, brillo y fondo, menús con tema (`docs/STATUS.md:1409-1550`).
- Fase 7: 4 habilidades por color (2026-10-08).
- Fuera del plan: ratón y escudo, cuerpos de gelatina, calibración del mando, sala de entrada jugable.
- Relevo `1ae7521` y mudanza de PC (`faff515`), armas y golpe con impulso guardados como `wip-weapons` y `wip-strike`.

**I2 (2026-10-12/16)**
- Música, icono, aviso de conexión perdida, cámara lenta del KO final, cierre de la Fase 9 (2026-10-12).
- Nuevo dibujo y poses del stickman, export preparada sin ejecutar, Teoría de Decisiones (panel F2), trampas de la
  Fase 8, armas 6a-6c (2026-10-13).
- Armas 6d y diez armas más, director de armas, mecánicas de mapa, catálogo de 51 mapas de datos, golpe con impulso,
  sonidos propios, ADR-007, relevo `c96d4d8` (2026-10-14).
- Pruebas de red frágiles arregladas, primera build de Windows (`4ef070d`), pruebas a mano de Erick (`docs/PRUEBAS.md`),
  subida a GitHub (`a807d92`), mecánicas físicas (cajas, barriles, hielo, cadenas) (2026-10-15/16).

**I3 (2026-10-17/21)**
- Red local entre cable y Wi-Fi (`c09ad33`, `4ee6ef5`).
- 11a nombre, 11b EOS base, 11c internet con código, 11d itch.io y versión 0.1.0.
- L1-L7: intro, mural, ceremonia, final oculto, fondos por tema, 4 guardianes y 4 mapas de jefes.
- Teclas de prueba fuera de la build exportada (`cc0e5b3`), intro rehecha (`7000834`), versión 0.2.0 (`76e0963`).

**I4 (desde 2026-10-23)** [PENDIENTE: todo]
- P3 Input Map: acciones `kb1_move_left`, `kb1_move_right`, `kb1_move_up`, `kb1_move_down`, `kb1_jump`, `kb1_attack`,
  `kb1_block`, `kb1_ability`, `kb1_throw` y las mismas con `kb2_` (`project.godot:47-134`, sin commit;
  `git diff --stat`: `project.godot` +95, `src/input/keyboard_input_provider.gd` 82 líneas, `src/ui/controls_screen.gd`
  29 líneas; `tests/unit/test_input_map_actions.gd` sin seguimiento).
- P1 pausa en partida local y "Reiniciar ronda" en el menú de partida: no existe hoy ("En partida: Esc o Start abre un
  menú solo en ese PC (…). **La partida no se pausa.**", `docs/STATUS.md:1469-1472`).
- P2 botón "Créditos" en el menú principal y su pantalla.
- Documentación del parcial (`docs/parcial/`, `tools/build_docs.ps1`, `tools/docs/`: sin seguimiento en git).
- v1.0.0, tag y release; playtesting con externos.

### 3.2 Métricas de proceso disponibles (no hay puntos de historia)

- Puntos de historia, velocidad y burndown: [DESCONOCIDO: el repo no tiene historias de usuario ni estimación; el
  trabajo se midió por sub-fases y gates]. Sustitutos medibles: commits por iteración (55 / 67 / 26), sub-fases
  cerradas (tablas de la sección 2) y crecimiento de las pruebas (3.3).
- Contribuciones por integrante: Erick 148 commits, 0 PR creados, 0 PR revisados (`git shortlog -sne HEAD`); los
  demás integrantes [PENDIENTE: nombres y aportes].

### 3.3 Crecimiento de las pruebas (última línea `Gate:` de cada día)

| Día | Commit | GUT | M1 (escenarios) | M2 (pares de red) |
|---|---|---|---|---|
| 2026-10-07 (primer gate) | `e0d2148` | 6 | 1 | — |
| 2026-10-07 | `b5622b4` | 635 | 69 | 28 |
| 2026-10-08 | `deff375` | 1048 | 126 | 61 |
| 2026-10-12 | `b4440ea` | 1103 | 131 | 64 |
| 2026-10-13 | `06f10e5` | 1583 | 171 | 97 |
| 2026-10-14 | `07aa126` | 1862 | 244 | 134 |
| 2026-10-15 | `19b0aa4` | 1905 | 250 | 168 |
| 2026-10-16 | `9e07bd7` | 1911 | 252 | 172 |
| 2026-10-17 | `c09ad33` | 1914 | 252 | 172 |
| 2026-10-18 | `050a679` | 1923 | 252 | 172 |
| 2026-10-19 | `eb3d160` | 1950 | 256 | 172 |
| 2026-10-20 | `cc0e5b3` | 1958 | 262 | 176 |
| 2026-10-21 | `76e0963` | 1961 | 262 | 176 |

Un gate completo tarda unos 80 min ("M2 = 134 pares en tiempo real", `docs/HANDOFF.md:141-142`).

---

## 4. Riesgos

### 4.1 Riesgos del plan (`docs/PLAN.md:525-542`) y qué pasó

| # | Riesgo del plan | Mitigación del plan | Qué pasó (fuente) |
|---|---|---|---|
| 1 | El ragdoll no se siente bien o es inestable | Sub-fases con umbrales; 3 iteraciones; plan B por velocidad angular | Se materializó: Godot Physics falla el choque oblicuo; se cambió a Rapier 2D (ADR-002, `4b064fa`, 2026-10-07). El PD explícito divergía: PD implícito (ADR-004) |
| 2 | El spike compara un motor consigo mismo | Sonda T0 | `engine_probe` es el primer escenario del gate (`docs/DECISIONS.md:176`) |
| 3 | Local y online divergen | Matriz M1-M3 y gate en cada commit | Gate con M1 y M2 en cada commit de código (sección 1.3) |
| 4 | Tests de física intermitentes | Paso fijo, umbrales por ventanas, 3 semillas | "Tests en cuarentena: Ninguno" (`docs/STATUS.md:3499-3501`); los intermitentes reales fueron de red (fila 4.2-f) |
| 5 | Procesos colgados o falsos verdes | Wrapper con timeout, kill por PID, centinela | ADR-001 (`docs/DECISIONS.md:44-66`); veredicto en `CLAUDE.md:37-38` |
| 6 | El agente pierde contexto entre sesiones | `docs/STATUS.md` en cada commit, `DECISIONS.md`, `CLAUDE.md` | Se materializó al cambiar de chat: "Los subagentes del chat anterior ya no existen" (diff de `faff515`); respuesta: `docs/HANDOFF.md` (relevos 2026-10-08 y 2026-10-14) |
| 7 | Rutas de RPC rotas | Escena única; `@rpc` solo en `NetManager` | Reglas de lint (`CLAUDE.md:59-62`) |
| 8 | Ventaja del atacante con latencia | Defensa en la pantalla del defensor | Retraso visible de 0,1-0,3 s (`docs/STATUS.md:1386-1387`); predicciones en el PC de la víctima y del tirador (`2e94b87`, `07aa126`) |
| 9 | Trampas de clientes modificados | Validaciones baratas, sin ranking | Vigente; credenciales EOS extraíbles aceptadas (ADR-008, `docs/ITCH.md`) |
| 10 | El online impide llegar a "divertido" | Hitos H1-H3 | H2 y H3 sin registro formal (2.11) |
| 11 | La build exportada difiere del proyecto | Export desde 2f y prueba de humo | Se retrasó: plantillas sin aprobar hasta el 2026-10-15 (`docs/STATUS.md:2548-2551`; `VERSIONS.md:12`); `smoke_build.ps1` OK (`4ef070d`) |
| 12 | Regresiones de Godot 4.7 | Sin ancestros móviles; plan B 4.6.3 | No hizo falta el plan B (sin registro de uso) |
| 13 | Pérdida del trabajo (repo local) | Remoto privado opcional | Remoto en GitHub desde la mudanza del 2026-10-08 (`faff515`); subido hasta el 2026-10-15 (`docs/HANDOFF.md:16-18`) |
| 14 | Legal e identidad | Nombre, niveles, HUD y sonidos propios; MIT y CC0 | Abierto: USPTO/EUIPO sin mirar (`docs/STATUS.md:4350-4352`); nombres de armas "hoy los del original: hay que poner nombres propios" (`docs/HANDOFF.md:85-86`) |

### 4.2 Riesgos que se materializaron (con fecha y respuesta)

| Id | Fecha | Riesgo (causa → efecto) | Respuesta | Fuente |
|---|---|---|---|---|
| a | 2026-10-07 | Física: `PinJoint2D` y choque oblicuo de Godot Physics separan articulaciones 13-39 px a 2600 px/s (límite 6) → ragdoll roto | Rapier 2D 0.36.0, confirmado por Erick | ADR-002 (`docs/DECISIONS.md:119-176`), `4b064fa` |
| b | 2026-10-07 | Ajustes por defecto de ENet tiran snapshots (121 de 152) → títere congelado | 3 ajustes fijos | ADR-005 (`docs/DECISIONS.md:183-202`) |
| c | 2026-10-07 | ENet detecta caídas en 5,4-5,9 s (límite 6) → margen 2-4 % | `SilenceWatch` de 4 s | ADR-006 (`docs/DECISIONS.md:204-224`) |
| d | 2026-10-07 | `git worktree remove` sigue el enlace `.tools` y borra el formateador de `main` | Restaurado; procedimiento fijo de borrado | `docs/STATUS.md:1552-1554`; `docs/HANDOFF.md:159-165` |
| e | 2026-10-08 | Mando real de Erick con desvío (−0,88 en X en reposo) → se une y corre solo | `PadCalibration` | `docs/ESTILO.md:79-83`; `0537b38` |
| f | 2026-10-14 → 2026-10-19 | Pares de red intermitentes por carreras de las pruebas → el gate cae (con N=130 y p=1 %, solo 27 % de gates limpios) | ADR-007 (reintento ×5, tope 2); 11 intermitentes arreglados esperando condiciones observables; desde el 2026-10-19 "9 al día frente a 1-4", deuda abierta | `docs/DECISIONS.md:226-265`; `docs/HANDOFF.md:143-146`; `docs/STATUS.md:4491-4494` |
| g | registrado en el relevo del 2026-10-14 | Cuota de los agentes: con más de 3 a la vez "la cuota se gasta en 2–3 h y la sesión se corta" | Límite de 3 agentes simultáneos | `docs/HANDOFF.md:19-21` |
| h | 2026-10-08 | Mudanza de PC con trabajo sin commit en copias | Commits `wip` sin gate con etiqueta (`wip-abilities`, `wip-weapons`) y repo en GitHub | diff de `faff515` |
| i | 2026-10-08 y 2026-10-18 | Carga de la máquina rompe escenarios con reloj de pared (`perf4`; `mech_boxes` con "Atomic Heart y Roblox abiertos") | Repetir con la máquina en silencio; `_quiet.lock` | `docs/STATUS.md:1542-1545`; `docs/STATUS.md:4396` |
| j | 2026-10-13 y 2026-10-19 | Git mezcla mal las listas de `tools/gate.ps1`; un gate salió verde sin el escenario nuevo (L3) | Revisar listas al integrar; gate repetido | `docs/STATUS.md:3191-3194`; `docs/STATUS.md:4455-4456`; `docs/HANDOFF.md:141-142` |
| k | 2026-10-12 → 2026-10-15 | Build sin probar por falta de plantillas (descarga de 1,28 GB sin aprobar) | Descarga aprobada el 2026-10-15; `export.ps1` y `smoke_build.ps1` OK. Sin comprobar: `D3D12Core.dll` en otro PC e icono del `.exe` (falta `rcedit`) | `docs/STATUS.md:2548-2610`; `VERSIONS.md:12`; `docs/HANDOFF.md:30-34` |
| l | hasta el 2026-10-15 | "Nadie ha jugado todavía a mano casi nada de esto" | Pruebas a mano desde el 2026-10-15: 4 entradas (1 resuelta, 3 pendientes) | `docs/HANDOFF.md:74-76`; `docs/PRUEBAS.md:8-13` |
| m | 2026-10-16/17 | Red local: la sala mostraba la IP de WSL y buscar no cruzaba de cable a Wi-Fi | `pick_lan_address` salta adaptadores virtuales; pregunta directa a la red /24 | `docs/STATUS.md:4328-4346`; `c09ad33`, `4ee6ef5` |
| n | 2026-10-20 | Teclas de prueba (K, R, F6, F7) activas en la build exportada: se podía volar también en red | Solo con `DebugInput.test_tools_enabled` (builds de depuración) | cuerpo de `cc0e5b3` |
| o | 2026-10-20 | Intro L1 "fea": el muñeco "se partía por la mitad" | Intro rehecha en tres rondas con el visto bueno de Erick | `docs/STATUS.md:4501-4516`; `7000834` |
| p | todo el proyecto | Mandos: "nunca se ha probado uno de verdad" (salvo el desvío) | Eventos sintéticos; prueba real pendiente (D15) | `docs/STATUS.md:93-95`; `docs/STATUS.md:2515`; `docs/DECISIONS.md:34` |
| q | 2026-10-18 | EOS usa el entorno Live (sin sandbox de desarrollo) | Pendiente antes de publicar | `docs/STATUS.md:4397`; `docs/ITCH.md` |

Probabilidad e impacto (1-5) de cada riesgo: [PENDIENTE: el repo no los califica; los pone el equipo].

### 4.3 Riesgos del parcial frente a la guía (abiertos)

| Riesgo | Hecho del repo | Requisito de la guía |
|---|---|---|
| Versión del motor | Godot 4.7.2 (`VERSIONS.md:7`; `CLAUDE.md:3`); Erick lo acepta en el encargo de esta sesión (2026-10-23, no está registrado en el repo) | Godot 4.5 o 4.5.x (`.out/agent/guia_parcial.txt:44-45`) |
| Sin PR ni ramas | 0 merges; una rama por regla (`CLAUDE.md:17`) | "Nadie integra directamente en main"; al menos 8 PR revisados (`guia_parcial.txt:813-822`) |
| Tags de versión | No hay `v0.x.0` ni `v1.0.0`; solo `fase-0..3` anotados y `fase-4` ligero | Al menos dos releases con tags anotados (`guia_parcial.txt:824-826`) |
| README y CHANGELOG | No existen en la raíz (`ls`) | `README.md CHANGELOG.md` obligatorios (`guia_parcial.txt:126`, `:140-142`, `:1041-1045`) |
| Tablero | No hay tablero en el repo | Tablero enlazado (`guia_parcial.txt:78-79`) |
| Equipo | Un solo autor en git | Grupos de 3 o 4 (`guia_parcial.txt:12-13`); [PENDIENTE: integrantes] |
| Playtesting | Solo Erick (`docs/PRUEBAS.md`) | 5 testers externos (`guia_parcial.txt:268`) |
| Coherencia | `docs/PLAN.md` §9 y D5, D13 desactualizados (sección 5) | Lo documentado debe existir en el build (`guia_parcial.txt:34-36`, `:187-214`) |

---

## 5. Fuera de alcance

### 5.1 La lista del plan (`docs/PLAN.md:544-549`) contra el build

| Ítem del plan | Estado en el build | Fuente |
|---|---|---|
| Colisión sólida entre jugadores | Sigue fuera | D2 (`docs/DECISIONS.md:21`); `docs/PLAN.md:11-12` |
| Bots | Sigue fuera ("No hay bots") | `docs/DECISIONES.md:8` |
| Matchmaking público | Sigue fuera (internet solo con código de sala) | `docs/STATUS.md:4399-4403` |
| Unión a mitad de partida | Sigue fuera | D8; `docs/PLAN.md:326` |
| Reconexión, espectadores, servidor dedicado, editor de niveles, equipos, DI | Siguen fuera (sin código: búsquedas en `src/` sin resultados) | `grep` en `src/` |
| Migración de host | Sigue fuera | `docs/PLAN.md:329` |
| Pausa en online | Sigue fuera (D11). **La pausa local tampoco existe aún** (P1) | `docs/DECISIONS.md:30`; `docs/STATUS.md:1469-1472` |
| Anti-trampas | Sigue fuera (solo validaciones del host) | `docs/PLAN.md:537` |
| Escudo de Smash | **Se construyó** (escudo temporizado, `data/shield.tres`) | `docs/ESTILO.md:39`; `968cfb1` |
| Agarres | Sigue fuera | — |
| Modo rondas | Sigue fuera (`rounds_per_match = 1`) | `src/game/round_flow.gd:18`; `docs/STATUS.md:116-117` |
| Apuntar con ratón | **Se construyó** (teclado 1 apunta con el ratón) | `docs/ESTILO.md:38`; `968cfb1` |
| Remapeo libre de controles | Sigue fuera: pantalla de controles de solo lectura. P3 pasa las teclas al Input Map, sin remapeo dentro del juego | `docs/STATUS.md:2513`; `docs/HANDOFF.md:96-97` |
| Export Web o móvil | Sigue fuera (solo "Windows Desktop") | `export_presets.cfg:4`; C3 |
| Más de 8 armas | **Se superó**: 19 armas | `docs/HANDOFF.md:61-63` |
| Más de 4 habilidades | Se mantiene: 4 | `docs/HANDOFF.md:56` |

Para el acta: el apartado "Fuera de alcance" no puede copiar la lista del plan tal cual; escudo, apuntado con ratón
y más de 8 armas están en el build.

### 5.2 Aparcado, descartado o dejado para después

| Ítem | Estado | Fuente |
|---|---|---|
| 7 mapas por tema con las piezas físicas (Desierto, Invierno, Oeste, Castillo con cadenas, Lava con cadenas) | Aparcado: "no más mapas"; preguntar a Erick antes | `docs/HANDOFF.md:35-36`, `:102-105` |
| Más armas o más mapas | Descartado por Erick (2026-10-14) | `docs/HANDOFF.md:35` |
| Arte definitivo | Dejado para después | `docs/HANDOFF.md:96-97` |
| Remapeo de controles | Dejado para después | `docs/HANDOFF.md:96-97` |
| Informe del PPA (Teoría de Decisiones) | Dejado para después | `docs/HANDOFF.md:97` |
| Modo rondas | Fuera de v1 | `src/game/round_flow.gd:18` |
| Burbuja reflectora (azul) | Sustituida por onda de choque | `docs/STATUS.md:138-142` |
| Parry de toque | Sustituido por escudo | `docs/ESTILO.md:39` |
| Menú principal y lobby de paneles | Sustituidos por la sala de entrada jugable (`--classic-menu` abre el antiguo) | `docs/ESTILO.md:54-64`; `docs/parcial/_hechos/01_juego.md` (tabla 1.1) |
| Vídeo de intro hecho con IA | Descartado: intro por código; la IA queda para un tráiler | `docs/STATUS.md:4443-4444` |
| Arma que cae del cielo en la intro | Propuesto, sin hacer | `docs/STATUS.md:4516` |
| Icono dentro del `.exe` (`rcedit`) | Sin hacer (descarga sin aprobar) | `docs/HANDOFF.md:33-34` |
| Sandbox de desarrollo de EOS | Pendiente | `docs/STATUS.md:4397` |
| Comprobación de marcas (USPTO, EUIPO) | Pendiente | `docs/STATUS.md:4350-4352`; `docs/ITCH.md` |
| Nombres propios para las armas | Pendiente | `docs/HANDOFF.md:85-86` |
| Defectos de las pruebas a mano #2 (escopeta), #3 (granada), #4 (espada en el aire) | Pendientes | `docs/PRUEBAS.md:9-11` |
| Deuda conocida (cajas 60 px, pruebas frágiles, sonidos de trampa con mala red, arma bajo ascensor, espada ajena muda) | Abierta | `docs/HANDOFF.md:109-128` |
| Pares de red más frágiles desde el 2026-10-19 | Tarea propuesta, sin hacer | `docs/STATUS.md:4491-4494` |

---

## 6. Decisiones

### 6.1 Cerradas por Erick (2026-10-07) (`docs/DECISIONS.md:5-14`)

| # | Decisión | Estado hoy |
|---|---|---|
| C1 | Combate tipo Smash sobre ragdoll: %, knockback creciente, 3 vidas, muerte al salir de pantalla | Vigente |
| C2 | Online desde el inicio (Fase 2) | Vigente |
| C3 | Solo PC Windows | Vigente |
| C4 | 2D; stickmen dibujados por código | Vigente |
| C5 | Carpeta `C:\Users\erick\Documents\stick-brawl`; una sola rama `main` | Rama: vigente. Carpeta: hoy `C:\Users\Usuario\Documents\stick-brawl` (`docs/HANDOFF.md:14` dice `...\GitHub\stick-brawl`) |
| C6 | Una habilidad única con cooldown por color; armas que caen del cielo | Vigente |

### 6.2 Valores por defecto (`docs/DECISIONS.md:16-38`)

| # | Tema | Valor | Estado hoy |
|---|---|---|---|
| D1 | Motor de físicas | Lo decide 1e | Resuelto: Rapier 2D (ADR-002) |
| D2 | Colisión entre jugadores | No en v1 | Vigente |
| D3 | Ataques sin arma | Jab + golpe fuerte | Vigente |
| D4 | Recuperación | 1 salto aéreo, control aéreo 60 % | [DESCONOCIDO: no verificado en este inventario; ver `01_juego.md`] |
| D5 | Apuntado | Mando: stick derecho; teclado: última dirección; **sin ratón** | **Cambiado**: teclado 1 apunta con ratón (`docs/ESTILO.md:38`) |
| D6 | Hit-stop | Visual por personaje; cámara lenta solo en el KO final | Vigente (`d88b2ea`, `f9057a5`) |
| D7 | Jugadores | Hasta 4 online, mezclando locales | Vigente (`MAX_PLAYERS: int = 4`, `src/net/protocol.gd:23`) |
| D8 | Unión a mitad de partida | No | Vigente |
| D9 | Tiempo agotado | Más vidas, luego menor %, luego empate | [DESCONOCIDO: no verificado aquí] |
| D10 | Desconexión de un cliente | Sus jugadores eliminados; con 1 vivo termina la ronda | Vigente según `docs/PLAN.md:328` |
| D11 | Pausa | Solo offline; en online no | Sin pausa offline todavía (P1) |
| D12 | Puerto | 24565/UDP | Vigente |
| D13 | Repositorio | Solo local, sin remoto | **Cambiado**: GitHub (`docs/HANDOFF.md:15-18`) |
| D14 | Capturas con ventana | 1280×720 | Vigente |
| D15 | Sin mandos | Eventos sintéticos; prueba real aplazada | Parcial: mando con desvío probado (`docs/ESTILO.md:79-83`) |
| D16 | Sin segunda persona en H3 | Pasa con clumsy y 2 en un teclado | Sin registro de H3 (2.11) |
| D17 | Idioma | Español | Vigente |
| D18 | Teclado | KB1 = WASD + F/G/H; KB2 = flechas + numérico 1/2/3 | **Cambiado**: KB1 con ratón, KB2 flechas + C/V/B/N (`docs/ITCH.md`, tabla de controles); P3 las pasa al Input Map |
| D19 | Sustitutos | Blink → impulso si falla; atravesables fuera si fallan | No hizo falta: Blink viable (`docs/DECISIONS.md:174`) |

### 6.3 ADR (`docs/DECISIONS.md`)

El archivo no tiene campo "Estado"; ninguna ADR está marcada como sustituida. El encabezado aún dice
"Prevista: ADR-002 motor de físicas (1e)" (`docs/DECISIONS.md:42`), desactualizado.

| ADR | Título | Fecha (sub-fase) | Línea | Resumen |
|---|---|---|---|---|
| ADR-001 | Cómo se detectan los errores de Godot por línea de comandos | 2026-10-07 (0d) | `:44` | El exit code de Godot no sirve como veredicto. Verde = sin timeout, exit 0, log, sin líneas `ERROR:` y centinela; `test_scripts_compile.gd` cubre los scripts sin `class_name` |
| ADR-003 | Umbral de separación de articulaciones del ragdoll | 2026-10-07 (1c) | `:68` | Decisión de Erick: pico ≤ 6 px, ≤ 3 ticks seguidos sobre 3 px, ≤ 0,5 px en reposo. Anexo de 1i: con Rapier hasta 5,8 px a 2600 px/s; pendiente si subir ese caso a 8 px |
| ADR-004 | Músculos y límites con PD implícito | 2026-10-07 (1d) | `:89` | El PD explícito del plan divergía en < 1 s. Mismas ganancias resueltas de forma implícita para un tick: estable con cualquier ganancia |
| ADR-002 | Motor de físicas 2D: Rapier 2D 0.36.0 | 2026-10-07 (1e) | `:119` | Godot Physics falla `impulse_stress` tras 2 sesiones de ajuste; Rapier pasa las 12 pruebas. Confirmada por Erick; ~20 % más de coste por tick |
| ADR-005 | Ajustes obligatorios de ENet y de la red de Godot | 2026-10-07 (2e1) | `:183` | Servidor sin número de canales, limitador de no fiables desactivado y `server_relay = false`. No cambiar sin repetir `net_sync` |
| ADR-006 | Las caídas bruscas las detecta el juego, no solo ENet | 2026-10-07 (2f) | `:204` | `SilenceWatch`: 4 s sin datos = caído (medido 3,99-4,00 s); tope de 8 s para conectar |
| ADR-007 | Reintento de pares de red intermitentes en el gate | 2026-10-14 (decisión de Erick) | `:226` | M2 corre entero, cada par fallido se repite 5 veces; intermitentes nombrados, tope de 2; logs en `.out\failures\`. Los umbrales no se tocan |
| ADR-008 | Epic Online Services con la parte nativa de EOSG | 2026-10-18 (11b) | `:267` | Internet por EOS (gratis), no Steam. Solo la parte nativa de EOSG 2.3.1; login anónimo con Device ID; credenciales no versionadas; +21 MB |
| ADR-009 | Publicar en itch.io con butler | 2026-10-19 (11d) | `:291` | itch.io con butler 15.32.0 por `tools\publish_itch.ps1`, que solo sube un commit limpio; la sesión la abre Erick. Primera build publicada: 0.1.0 |

### 6.4 Otras decisiones de Erick con fecha

| Fecha | Decisión | Fuente |
|---|---|---|
| 2026-10-07 | Estilo y sensación del original (sala jugable, ratón, escudo, HUD abajo, corona); manda sobre el plan | `docs/ESTILO.md:1-42` |
| 2026-10-07 | "Completar el plan entero, con subagentes, sin OK por sub-fase" (objetivo de esa sesión) | `docs/STATUS.md:84-85` |
| 2026-10-08 | HUD más pequeño, escudo de 1 s, sala de entrada en vez de menú | `docs/ESTILO.md:44-77` |
| 2026-10-13 | Umbral BEYOND de `punch` a 110 px y recorte del impulso en el aire | `docs/HANDOFF.md:43-44` |
| 2026-10-14 | No más armas ni mapas; ADR-007; pruebas de catálogo por temas | `docs/HANDOFF.md:35-42`; cuerpo de `c96d4d8` |
| 2026-10-15 | Crear la build (plantillas aprobadas); borrar copias integradas; límite de 60 px de las cajas aceptado | `docs/HANDOFF.md:30`, `:110`, `:147`; `VERSIONS.md:12` |
| 2026-10-16 | Integrar las mecánicas físicas de `wip-physics` | `docs/HANDOFF.md:100-101` |
| 2026-10-18 | Nombre Super Stick Brawl; EOS en vez de Steam; descarga de EOSG | `docs/STATUS.md:4350`; ADR-008; `VERSIONS.md:13` |
| 2026-10-18/19 | Publicar en itch.io; descarga de butler | ADR-009; `VERSIONS.md:14` |
| 2026-10-19 | Lore sin texto y siete sub-fases L1-L7 | `docs/STATUS.md:4428-4431` |
| 2026-10-23 | Se acepta Godot 4.7.2; los stickman siguen siendo ragdoll (sin `CharacterBody2D`); narrativa muda válida; P1, P2 y P3 antes de la entrega | Encargo de esta sesión; [PENDIENTE: registrarlo en `docs/DECISIONS.md`] |

---

## 7. Método de trabajo real (encaja con Kanban)

### 7.1 Políticas explícitas (`CLAUDE.md:12-19`, `:31-32`)

1. Una sub-fase = 1 objetivo, ≤ 6 archivos nuevos, 1 gate, 1 commit (`CLAUDE.md:14`).
2. Antes de escribir código: plan en una frase, árbol de archivos y gate con umbrales; esperar el OK (`CLAUDE.md:14-15`).
3. Al terminar: resumen del gate, `git show --stat`, diffs y `docs/STATUS.md` actualizado (`CLAUDE.md:16`).
4. Una sola rama `main`; Conventional Commits; tag `fase-N` al cerrar cada fase (`CLAUDE.md:17`).
5. Si el gate falla 3 veces seguidas, parar y preguntar; nunca bajar un umbral sin OK (`CLAUDE.md:18`).
6. Antes de cada descarga: nombre, origen y tamaño; versión y SHA-256 en `VERSIONS.md` (`CLAUDE.md:19`).
7. Ningún commit sin `gate.ps1` en verde, con su línea `Gate:` en el cuerpo; cada sub-fase añade sus escenarios al
   gate y nunca se quitan (`CLAUDE.md:31-32`).
8. Decisiones cerradas no se reabren sin que Erick lo pida (`CLAUDE.md:10`; `docs/DECISIONS.md:3`).

### 7.2 Definición de listo y de terminado

- **Listo (DoR)**: la sub-fase tiene plan en una frase, árbol de archivos, gate con umbrales y preguntas abiertas con
  su valor por defecto, y Erick dio el OK (`docs/PLAN.md:395-396`). Evidencias de OK con fecha: 11b "Plan aprobado por
  Erick el 2026-10-18" (`docs/STATUS.md:4369`), 11c "Plan aprobado por Erick el 2026-10-19" (`docs/STATUS.md:4401`).
- **Terminado (DoD)**: `tools\gate.ps1` en verde (import → lint → formato → GUT → M1 → M2; `tools/gate.ps1:1`) con la
  línea `Gate:` en el commit; "una mecánica no está hecha hasta que M1, M2 y M3 dan el mismo resultado autoritativo"
  (`docs/PLAN.md:360-361`); veredicto de cada corrida en `CLAUDE.md:37-38`; `docs/STATUS.md` actualizado. Para los
  hitos y algunas sub-fases, además, la prueba a mano de Erick (`docs/PLAN.md:557`; cierre de 11c, `docs/STATUS.md:4421`).

### 7.3 Límites de trabajo en curso (WIP) y copias de trabajo

- **Máximo 3 agentes a la vez** (`docs/HANDOFF.md:19-21`), repartidos por dificultad (Haiku/Sonnet lo mecánico,
  Sonnet alto implementación, Opus alto diseño, red y fallos).
- **Una copia por tramo** en `stick-brawl-wt\<nombre>` con `git worktree add --detach` (sin ramas) y enlace a `.tools`;
  "En `main` no trabaja ningún agente" (`docs/HANDOFF.md:132-136`). Copias con nombre en `docs/STATUS.md`: `controls`,
  `arena`, `abilities`, `integ`, `weapons`, `polish`, `feel`, `look`, `export`, `decision`, `traps`, `motion`, `mech`,
  `maps`, `director`, `merge1`, `merge2`, `explosives`, `guns2`, `maps2`, `maps3`, `gatefix`, `maps40fix`, `sfx`,
  `lavanet`, `fragile`, `thrust`, `physics` (`docs/STATUS.md:1409-4328`); además `strike`, `mech2` y
  `physics-docs` (`docs/HANDOFF.md:147-150`; diff de `1ae7521`).
- **Candados**: `_quiet.lock` (nadie lanza Godot durante el gate de integración) y `_heavy.lock` (un solo `gate.ps1` o
  `run_net_pair.ps1` a la vez; `mkdir` para cogerlo, `rmdir` al terminar) (`docs/HANDOFF.md:137-140`).
- Integración: `git cherry-pick -n` y gate completo en `main` (`docs/STATUS.md:1411-1413`), o `git commit-tree` sobre
  los árboles ya probados (`docs/HANDOFF.md:135-136`).

### 7.4 Columnas de tablero que salen del flujo real (propuesta)

| Columna | Qué hay en ella | Evidencia |
|---|---|---|
| Propuesto | Plan de la sub-fase esperando OK | `docs/PLAN.md:395-396` |
| En curso (copia) | Trabajo de un agente en su copia, commits `wip` | `docs/HANDOFF.md:132-136`; etiquetas `wip-*` |
| Gate en la copia | Gate parcial o completo sobre el árbol de la copia | `docs/STATUS.md:3220-3223` |
| Integración | Traer a `main`, gate completo con `_quiet.lock` | `docs/HANDOFF.md:137-142` |
| Hecho | Commit con línea `Gate:` y `docs/STATUS.md` al día | `CLAUDE.md:31` |
| Validar con Erick | Pruebas a mano, juicios de gusto | `docs/PRUEBAS.md`; `docs/HANDOFF.md:80-86` |

Herramienta de tablero: [PENDIENTE: no hay tablero en el repo (la guía pide enlazarlo, `guia_parcial.txt:78-79`)].
Canal de comunicación: el chat con los agentes [DESCONOCIDO: no hay registro de otro canal].

### 7.5 Cadencias de revisión

- Por sub-fase: resumen del gate y `docs/STATUS.md` (`CLAUDE.md:16`).
- Por hito: H1-H3 (`docs/PLAN.md:15-16`, `:506`).
- Relevos escritos: 2026-10-08 (`1ae7521`, `faff515`) y 2026-10-14 (`c96d4d8`), al día el 2026-10-16
  (`docs/STATUS.md:1-2`).
- Pruebas a mano de Erick por tandas desde el 2026-10-15 (`docs/PRUEBAS.md:3-4`).

### 7.6 Desviaciones del método (medidas)

- El 2026-10-07 Erick pidió trabajar "sin OK por sub-fase" en esa sesión, aunque `CLAUDE.md` siguió diciendo "esperar
  el OK" (`docs/STATUS.md:84-85`).
- 50 commits con gate por lote en vez de uno por commit (1.5).
- 23 commits con más de 6 archivos nuevos (1.5); sub-fases juntadas en un commit (4d+4e `b33791e`, 4f+4g `2492a21`,
  6a-6c `b532b2b`).
- Sin tags `fase-5` … `fase-11`; `fase-4` ligero (1.4).
- Gates que fallaron antes de pasar: L5 (primer intento, M2), L6 (dos intentos), L3 (sin el escenario en la lista),
  intro rehecha (`lore_intro` esperaba tiempos viejos) (`docs/STATUS.md:4455-4456`, `:4473-4474`, `:4481-4482`, `:4514`).
- Documentos desactualizados: cabecera de `docs/STATUS.md:14-30` (dice "sub-fase actual 4e"), `docs/STATUS.md:21`
  (tag `fase-3`), `VERSIONS.md:22`, D5, D13, `docs/DECISIONS.md:42`, `docs/PLAN.md` §9.

### 7.7 Roles

Product Owner / patrocinador del producto, desarrollador y tester a mano: Erick (decisiones con fecha en 6.4).
Implementación: agentes Claude Code (coautoría en 148/148 commits). Para la guía, el docente es cliente y
patrocinador (`guia_parcial.txt:81-82`). Integrantes del grupo y sus roles: [PENDIENTE: nombres].

---

## 8. Versiones

### 8.1 Historia de `config/version` (`project.godot:14`)

| Versión | Commit | Fecha | Qué la cambia | Fuente |
|---|---|---|---|---|
| 0.0.1 | `2097a68` | 2026-10-07 | Inicio del proyecto | `git log -G config/version -- project.godot` |
| 0.1.0 | `a2f084f` feat(tools): publish builds to itch.io with butler | 2026-10-19 11:12 | "The game version becomes 0.1.0" | cuerpo de `a2f084f`; ADR-009 (`docs/DECISIONS.md:305-306`) |
| 0.2.0 | `76e0963` chore(release): version 0.2.0 | 2026-10-21 09:07 | "the second public build. Protocol.VERSION 23: builds of 0.1.0 cannot join 0.2.0 sessions" | cuerpo de `76e0963` (toca `export_presets.cfg` y `project.godot`) |

- Commits `chore(release)`: solo `76e0963`. La 0.1.0 entró dentro de un `feat(tools)`.
- `Protocol.VERSION` es aparte y solo cambia con la red: 20 en la 0.1.0 (`docs/DECISIONS.md:305-306`), 23 en la 0.2.0
  (`src/net/protocol.gd:10`).
- ¿Se subieron de verdad a itch.io? [DESCONOCIDO: el repo no registra ninguna subida; `docs/ITCH.md` pide la página en
  "Draft" hasta completar su lista, toda sin marcar; el cuerpo de `76e0963` llama a la 0.2.0 "second public build"].
- Build de Windows: `.out\build\super-stick-brawl-win64.zip` (no se versiona) con `tools\export.ps1` y
  `tools\smoke_build.ps1` (`docs/STATUS.md:4354-4362`; `docs/ITCH.md`).

### 8.2 Borrador de CHANGELOG por versión (Keep a Changelog; hoy no existe `CHANGELOG.md`)

**[0.1.0] - 2026-10-19** (commits `2097a68` … `a2f084f`)
- Añadido: stickman ragdoll con músculos y equilibrio sobre Rapier 2D; combate tipo Smash (%, knockback, 3 vidas,
  zonas de muerte, HUD, corona); jab y golpe fuerte apuntados, escudo; 4 habilidades por color (embestida, blink,
  pisotón, onda de choque); 19 armas; 5 trampas, 8 mecánicas de mapa y 4 mecánicas físicas; 56 mapas por temas;
  sala de entrada jugable; partida local con 2 teclados y mandos; red local (crear, buscar, por IP) e internet con
  código de sala EOS; opciones, controles, música y sonidos generados por código; panel F2 de Teoría de Decisiones y
  director de armas; script de publicación en itch.io. Fuentes: secciones 2.2-2.9; `docs/HANDOFF.md:53-72`.
- Cambiado: nombre a Super Stick Brawl (`9a85923`).
- Corregido: IP de la sala con WSL y búsqueda entre cable y Wi-Fi (`c09ad33`, `4ee6ef5`); cierre de EOS con login a
  medias (`050a679`); otros `fix` de la tabla 1.3.

**[0.2.0] - 2026-10-21** (commits `b9f5cc8` … `76e0963`)
- Añadido: intro muda al primer arranque (`b9f5cc8`, rehecha en `7000834`) y mural de la corona en la sala local;
  ceremonia de la corona en resultados (`e3d1605`); final oculto tras 10 victorias (`352e5cf`); viaje de la corona
  en el fondo de cada tema (`eb3d160`); 4 guardianes del trono y 4 mapas de Jefes (160-163) (`14cd0b8`, `4043c66`,
  `900bc8a`).
- Cambiado: `Protocol.VERSION` 23, incompatible con la 0.1.0 (cuerpo de `76e0963`).
- Corregido: las teclas y datos de prueba ya no funcionan en el juego exportado (`cc0e5b3`).

**[Sin publicar]** (I4)
- Cambiado: el teclado se lee del Input Map (`kb1_*`, `kb2_*`) (P3, sin commit).
- [PENDIENTE: P1 pausa local y "Reiniciar ronda"; P2 pantalla de créditos; v1.0.0].

### 8.3 Elementos de configuración (`VERSIONS.md:5-14`)

| Elemento | Versión | Fuente |
|---|---|---|
| Godot (editor y consola) | 4.7.2-stable (`4.7.2.stable.official.ed1daf0bf`) | `VERSIONS.md:7-8` |
| Plantillas de exportación | 4.7.2-stable (aprobadas el 2026-10-15) | `VERSIONS.md:12` |
| GUT | 9.7.1 | `VERSIONS.md:9` |
| GDScript-formatter | 0.27.0 | `VERSIONS.md:10` |
| Rapier 2D | 0.36.0 | `VERSIONS.md:11` |
| EOSG | 2.3.1 (EOS SDK 1.19.1.2; aprobada el 2026-10-18) | `VERSIONS.md:13` |
| butler | 15.32.0 (aprobada el 2026-10-19; no va en la build) | `VERSIONS.md:14` |

---

## 9. Teoría de Decisiones (funcionalidad observable del build)

Es el proyecto de aula de otra asignatura de Erick ("Es un requisito, no un extra", `docs/HANDOFF.md:11-12`), pero
se ve en el juego, así que el GDD y los requisitos deben recogerlo. Código en `src/decision/` y el panel
`src/ui/analysis_panel.gd`; el director en `src/weapons/` (`docs/DECISIONES.md:7-12`). No hay bots: el juego observa
la partida y solo toma una decisión propia (qué arma cae y dónde). Nada nuevo viaja por la red.

### 9.1 Panel F2

- Tecla: `KEY_ANALYSIS: Key = KEY_F2` (`src/input/debug_input.gd:25`). Cada pulsación pasa de página; la sexta cierra
  ("F2  pagina siguiente (%d de %d); la ultima cierra el panel", `src/ui/analysis_panel.gd:43`;
  `docs/DECISIONES.md:17-18`). Funciona en partida, resultados y sala. F2 y F3 siguen en el juego exportado (cuerpo
  de `cc0e5b3`).

| Página | Qué enseña | Unidad | Código principal |
|---|---|---|---|
| 1 | Cadena de Markov de las acciones de cada jugador, predicción, acierto, 3 pasos, distribución a la larga | 4 | `action_predictor.gd`, `markov_chain.gd` |
| 2 | La partida como cadena absorbente: probabilidad de victoria, historial KO a KO | 4 | `match_chain.gd` |
| 3 | Atacar / cubrirse / esperar como juego de suma cero: dominadas, punto de silla, mezcla óptima, valor | 3 | `zero_sum_game.gd`, `encounter_log.gd`, `game_report.gd` |
| 4 | Criterios Wald, Maximax, Hurwicz, Savage, Laplace, máxima posibilidad y Bayes; VEIP; a posteriori; árbol; utilidad | 1 y 2 | `payoff_matrix.gd`, `bayes_posterior.gd`, `decision_tree.gd`, `utility_function.gd`, `decision_advice.gd` |
| 5 | Director de armas: última decisión del anfitrión | 1, 2 y 4 | `director_text.gd` y `src/weapons/director_*.gd` |

Fuente: `docs/DECISIONES.md:20-26`, tabla de `:39-61`. Además, en resultados sale "probabilidad de victoria antes
del último KO" (`docs/DECISIONES.md:28`).

### 9.2 Métodos y dónde están

| Método | Función | Fuente |
|---|---|---|
| Wald (maximin, "pago máximo") | `PayoffMatrix.wald()` / `maximin_payoff()` | `src/decision/payoff_matrix.gd:75`, `:86` |
| Maximax | `maximax()` | `payoff_matrix.gd:90` |
| Hurwicz (α) | `hurwicz()` | `payoff_matrix.gd:101` |
| Laplace | `laplace()` | `payoff_matrix.gd:113` |
| Savage (arrepentimiento) | `savage()` | `payoff_matrix.gd:137` |
| Máxima posibilidad | `maximum_likelihood()` | `payoff_matrix.gd:155` |
| Regla de Bayes | `bayes()` | `payoff_matrix.gd:172` |
| PEIP y VEIP | `perfect_information()` | `payoff_matrix.gd:181` |
| Despacho por criterio | `decide()` | `payoff_matrix.gd:51` |
| A posteriori, árbol de probabilidad | `BayesPosterior.compute()`, `update()` | `docs/DECISIONES.md:46-47` |
| Árbol de decisión | `DecisionTree.evaluate()` | `docs/DECISIONES.md:48` |
| Utilidad exponencial, equivalente cierto, indiferencia | `UtilityFunction.utility()`, `certainty_equivalent()`, `indifference_probability()` | `docs/DECISIONES.md:50-51` |
| Juegos de suma cero | `ZeroSumGame.find_saddle()`, `solve()`, `eliminate_dominated()` | `docs/DECISIONES.md:52-55` |
| Cadenas de Markov | `MarkovChain.estimate()`, `n_step()`, `classify()`, `stationary()`, `absorption()` | `docs/DECISIONES.md:56-60` |
| Proyecto predictivo | `decision_tracker.gd` | `docs/DECISIONES.md:61` |

### 9.3 Director de armas (decisión real del anfitrión)

- Cadena de llamadas: `weapon_authority.gd` `_host_step_spawner()` (`src/weapons/weapon_authority.gd:1605`) →
  `_host_director_attempt()` (`:1635`) → `weapon_director_node.gd` `host_attempt()` (`src/weapons/weapon_director_node.gd:125`)
  → `weapon_director.gd` `decide()` (`src/weapons/weapon_director.gd:166`); el criterio sale de `criterion_of()`
  (`weapon_director.gd:130`); la situación de `build_situation()` (`weapon_director_node.gd:174`).
- Modos: Azar, **Bayes (por defecto)**, Wald, Maximax, Hurwicz, Savage, Laplace, Posibilidad; selector en Opciones
  ("Director de armas (anfitrion)"); solo cuenta en el anfitrión (`docs/DECISIONES.md:230`, `:288-299`). Ajuste
  `WEAPON_DIRECTOR = &"weapon_director"`, `DEFAULT_WEAPON_DIRECTOR = 1`, `MAX_WEAPON_DIRECTOR = 7`
  (`src/core/settings.gd:98-101`). Por línea de comandos: `--director`, `--director-alpha`, `--director-risk`.
- Modelo: alternativas = arma × zona (5 zonas que salen del nivel); 4 estados = igualada / domina uno × cerca / lejos;
  a priori de las cadenas de Markov; a posteriori por "hubo golpes en los últimos 4 s"; utilidad
  `U(x) = R(1 − e^(−x/R))`; árbol "¿suelto ya o espero?" (`docs/DECISIONES.md:235-333`).
- No cambia las reglas de caída: la primera a los 8 s, luego cada 8 a 12 s, máximo 3 sueltas (`docs/DECISIONES.md:220-223`).
- Comprobación: `test_weapon_director.gd`, escenario `director` (M1) y casos de red `director/basic` y `director/lag`
  (`docs/DECISIONES.md:417-427`).
- Límites declarados: constantes de diseño razonadas, no aprendidas; un solo hallazgo para el a posteriori; el cliente
  no ve la decisión; curva de indiferencia es "el tema más débil" (`docs/DECISIONES.md:375-400`).

---

## 10. Datos que faltan (resumen)

- Fechas previstas de fases e hitos: el plan no tiene calendario.
- Registro formal de H2 y H3.
- Puntos de historia, velocidad y burndown (no hay historias de usuario en el repo).
- Integrantes del grupo, roles, testers externos, fecha de aprobación del acta y fecha de entrega.
- Tablero de tareas y canal de comunicación.
- Si las builds 0.1.0 y 0.2.0 se subieron de verdad a itch.io; visibilidad actual del repo en GitHub.
- Probabilidad e impacto de cada riesgo.
