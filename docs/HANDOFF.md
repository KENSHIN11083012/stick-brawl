# Relevo: cómo continuar este proyecto (escrito el 2026-10-14 al cerrar dos días de trabajo con subagentes)

Este archivo es **lo primero que hay que leer**. Con él, `docs/ESTILO.md`, `docs/DECISIONS.md` y la cabecera de
`docs/STATUS.md` se puede seguir sin el chat anterior. Sustituye al relevo del 2026-10-08.

## 1. Qué es y cómo trabaja Erick

- Juego 2D para Windows en **Godot 4.7.2**: "un Smash con armas y habilidades" al estilo de *Stick Fight: The Game*
  (ragdolls blandos, daño en %, vidas, armas que caen, una habilidad por color, online desde el inicio). Nombre
  provisional; el definitivo no puede contener "Stick Fight" ni "Smash".
- **También es el proyecto de aula (PPA) de la asignatura Teoría de Decisiones** de Erick: el juego aplica los métodos
  del programa (ver `docs/DECISIONES.md`). Es un requisito, no un extra.
- Erick habla español: **responder siempre en español**, corto y claro; explicar sin jerga cuando pregunte.
- Repo: `C:\Users\Usuario\Documents\GitHub\stick-brawl` (este PC; el usuario de Windows es `Usuario`). Remoto
  `origin` = `github.com/KENSHIN11083012/stick-brawl`. **Una sola rama `main`**; nunca crear ramas.
- **Nada de lo hecho el 2026-10-12/14 está subido a GitHub** (50 commits locales hasta este relevo). Subir solo si Erick lo pide.
- Erick pidió repartir el trabajo entre subagentes según dificultad: Haiku/Sonnet para lo mecánico, Sonnet alto para
  implementación con especificación clara, Opus alto para diseño, red y fallos de causa desconocida. Como mucho
  **3 agentes a la vez** (con más, la cuota se gasta en 2–3 h y la sesión se corta).

## 2. Reglas que no se rompen

Las de `CLAUDE.md` (Godot solo por `tools\*.ps1`, gate verde antes de cada commit con su línea `Gate:` en el
mensaje, no bajar umbrales ni quitar comprobaciones sin OK de Erick, nada de descargas sin su OK, `.ps1` solo ASCII,
GDScript tipado estricto, 120 Hz, etc.). En `CLAUDE.md` las rutas dicen `C:\Users\erick\Documents\stick-brawl`: en
este PC son `C:\Users\Usuario\Documents\GitHub\stick-brawl` (no editar `CLAUDE.md`). Además, decidido por Erick:

1. **No se crea la build exportada ni se descargan las plantillas de exportación (1,28 GB) hasta que Erick haya
   jugado y validado todo.** El preset y `tools\export.ps1` / `tools\smoke_build.ps1` ya están preparados y fallan
   limpio sin plantillas.
2. **No se añaden más armas ni más mapas** (2026-10-14). Excepción aparcada: ver 4.2.
3. **Reintento de pares de red en el gate (ADR-007, 2026-10-14):** M2 corre entero; cada par fallido se repite 5 veces;
   si pasa, la línea final lo nombra (`M2 n/n (intermitentes: ...)`) y queda como tarea; tope de 2 intermitentes;
   con más de 2 fallos iniciales termina sin repetir. Logs de cada fallo en `.out\failures\` + `resumen.txt`.
4. **Pruebas que recorren todo el catálogo de mapas van por temas** (2026-10-14): `maps_smoke` con semillas `100 + N`
   y `weapon_drops` con `500 + N` (pistolas) y `600 + N` (las 19 armas). Al añadir el primer mapa de un tema nuevo,
   se añaden sus semillas en `tools/gate.ps1`.
5. Umbral BEYOND de `punch` a 110 px y recorte del impulso hacia arriba del golpe en el aire: decisiones de Erick
   (2026-10-13), en `docs/ESTILO.md`.

## 3. Estado exacto al dejarlo

`main` está limpio y su último gate completo es (ver el último commit de código):
`Gate: import OK | lint OK | fmt OK | gut 1871/1871 | M1 244/244 | M2 149/149 (intermitentes: thruster/lag 5/5)` —
`Protocol.VERSION = 16`.

Lo que hay en `main` (todo con gate completo en verde):

- Lo de antes del 2026-10-12: ragdoll blando, red host-autoritativa, combate apuntado, escudo, vidas/KO, HUD, corona,
  cámara de grupo, 5 niveles clásicos, opciones, mandos, sala de entrada jugable, 4 habilidades por color.
- Música procedural, icono, aviso de conexión perdida; cámara lenta del KO final; menús con mando (Fase 9).
- Dibujo nuevo del stickman (trazo fino, cabeza pequeña, MSAA 2D), poses vivas y blandura de base.
- Golpe con impulso hacia el apuntado (freno en bordes, recorte en el aire), brillo de carga, animación del ataque.
- **Teoría de Decisiones** (`src/decision/`, panel F2 de 5 páginas, `docs/DECISIONES.md`) y **director de armas**.
- **19 armas**: pistola, revólver, Desert Eagle, pistola dorada, uzi, AK-47, M16, M1, sniper, minigun, láser,
  Bouncer, escopeta, escopeta militar, lanzacohetes, lanzagranadas, propulsor, espada y lanza.
- **5 trampas** (pinchos, lava, sierra, láser, cajas rompibles) y **8 mecánicas de mapa** (plataforma móvil/ascensor,
  giratoria, cinta, fantasma, paredes que aplastan, pilar que se hunde, láser de barrido, péndulo).
- **56 mapas**: 5 clásicos + 51 de datos (`data/maps/<tema>/*.tres`): Bosque 4, Fábrica 12, Castillo 12, Láser 8,
  Lava 8, Halloween 7. Catálogo por temas, rotación (azar, por tema, en orden, fija) y validación automática.
- Sonidos propios por código para armas, explosiones, trampas y mecánicas (WAV de referencia: `run_tests.ps1` los
  deja en `.out\sfx\`; en el juego, `play.cmd --sfx-demo`).
- Exportación preparada sin ejecutar (ver 2.1).

**Nadie ha jugado todavía a mano casi nada de esto**: todo está comprobado con entrada simulada y pares de red en
127.0.0.1. Lo primero que hay que hacer con Erick es que juegue (`play.cmd`, `play.cmd --quick=2`, `host.cmd`,
`join.cmd`) y recoger sus impresiones.

## 4. Aparcado y pendiente

### 4.1 Pendiente de Erick (no bloquea)
- Jugar y validar (después: plantillas de exportación y build).
- Juicios de gusto, todos a ojo: retroceso de la escopeta (800 px/s; cae de la plataforma si dispara a ≤ 80 px del
  borde), empuje del láser (~219 px), cámara lenta (0.30 durante 1.08 s), música, sonidos (nadie los ha oído), MSAA en
  la interfaz, trampas y mecánicas que no matan, ritmo de giratorias/pilares/péndulos, impulso de espada (100) y lanza
  (140), torso vertical en reposo (lo limitan dos pruebas de `jelly`), anticipación del salto, nombres de armas (hoy
  los del original: hay que poner nombres propios).
- PPA: "pago máximo" está como maximin (= Wald; maximax también existe); las constantes del modelo del director son
  supuestos razonados; el selector del director es solo de ratón y el cliente no ve la decisión.
- Dejado para después: juego por internet (relay Steam/EOS o solo IP/LAN), nombre definitivo, arte definitivo,
  subir a GitHub, informe del PPA, remapeo de controles.

### 4.2 Mecánicas físicas (aparcadas el 2026-10-14 "para la otra semana")
Etiqueta **`wip-physics`** (`cbf3080`, sobre `d82373b`; copia `stick-brawl-wt\mech2`): cajas físicas apilables,
barriles explosivos, hielo rompible y cadenas, hechas y probadas en M1 y en pares de red, **sin gate completo** y con
un problema conocido (un jugador del cliente subido a una caja que cae se separa hasta 45 px). Todo lo necesario para
retomarlo (qué está verificado, qué falta, ids de red 150–152 y paquete de estado 0xF1, pasos) está en el
`docs/STATUS.md` de ese commit, sección "Mecánicas físicas (aparcado el 2026-10-14)". Habrá que rehacerlo sobre `main`
y subir `Protocol.VERSION`. Erick pidió además, con esas piezas, **7 mapas por tema** de Desierto, Invierno, Oeste,
Castillo con cadenas y Lava con cadenas; después dijo "no más mapas": **preguntarle antes de hacerlos**.

### 4.3 Deuda técnica conocida
- Pruebas frágiles (leer a una hora fija algo que cambia por red): de los ~10 sitios de la auditoría quedan arreglados
  8 (level_select, weapon_pickup, la ventana de "dar un arma" en pistol/guns/melee_weapons/weapon_rules, weapon_drops,
  la racha de la uzi en guns, net_sync, el disparo a un títere en weapon_rules y las esperas de un `DENIED` en
  level_select, lobby_flow, net_play y ability_dash), cada uno con su variante `_late` en el gate. Ver la tabla en
  `docs/STATUS.md` ("Pruebas de red frágiles: segunda tanda"). Quedan **sin tocar**: `sc_shield` (~418, comprobación
  del escudo bajado tras el jab) y `sc_hit_pipeline` (~249, peticiones falsas fuera de PLAYING), con 450 ms y 1000 ms de
  margen y sin forma de reproducirlos sin rehacer su guion; el rival invencible de `sc_ability_dash` (~563), que
  tampoco falla con 6 ticks de asentado; y `sc_guns2`, que tiene el mismo `_give_weapon_to` que `sc_guns` (sin la
  confirmación con plazo) y no estaba en la lista. Pendiente también: `weapon_drops` admite ahora 40 ms de desajuste
  de reloj en el cierre de ronda del cliente (antes 0, y 0 no se puede cumplir).
- Con mala red, el sonido y las chispas de un golpe de trampa salen del `HIT` del host, una ida y vuelta despues
  del rebote (el lanzamiento ya se predice en el PC de la victima); adelantarlos en `HitFeel` seria pequeno.
- **Intermitente pendiente (ADR-007):** `thruster/lag` fallo una vez en el gate final y paso 5 de 5 al repetirlo
  (logs en `.outailures61015-012033_thruster_lag`). Aun sin causa: mismo tratamiento que los demas (causa
  demostrada con un proceso retrasado, arreglo sin aflojar, variante `_late`). Ya habia fallado una vez antes, en
  `client_shoots`: el cuarto dardo llegaba cuando la victima ya habia salido del nivel.
- Un arma quieta bajo un ascensor que baja se queda dentro de la plataforma hasta que vuelve a subir.
- La espada y la lanza de otros jugadores no suenan al atacar (el ataque del títere no viaja), solo al conectar.

## 5. Cómo se trabajó (y conviene seguir)

- **Una copia por tramo** en `C:\Users\Usuario\Documents\GitHub\stick-brawl-wt\<nombre>`
  (`git worktree add --detach`, sin ramas) con un enlace `.tools` →
  `cmd /c mklink /J <copia>\.tools C:\Users\Usuario\Documents\GitHub\stick-brawl\.tools`. En `main` no trabaja ningún
  agente. Los agentes hacen commits `wip(...)`; quien integra los reescribe como `feat/fix/test(...)` con la línea
  `Gate:` (con `git commit-tree` sobre los árboles ya probados, para no tocar el contenido).
- **Candados** en `stick-brawl-wt\`: `_quiet.lock` (lo pone solo quien integra durante TODO su gate completo: nadie
  lanza Godot mientras exista; hay que comprobarlo antes de cada lanzamiento) y `_heavy.lock` (un solo `gate.ps1` o
  `run_net_pair.ps1` a la vez: `mkdir` para cogerlo, `rmdir` siempre al terminar, 60 s antes de volver a cogerlo;
  nunca darlo por abandonado si existe `_quiet.lock`).
- **Al integrar**: comprobar que en las listas de `tools/gate.ps1` no quedan entradas duplicadas ni comas que falten
  (git mezcla esas listas sin avisar). Un gate completo tarda ~80 min (M2 = 134 pares en tiempo real).
- **Lección de las pruebas de red**: no leer en un instante fijo nada que el otro proceso cambie por red (%, vidas,
  posición de un títere, tabla de armas): esperar a una condición observable con plazo o apuntar el valor cuando se
  confirma. Cada par nuevo lleva una variante `_late` con un proceso retrasado (`--late=N` / `--host-late=N`). Así se
  arreglaron los 11 intermitentes de estos dos días.
- Las copias de `stick-brawl-wt\` de este trabajo ya están integradas salvo `mech2` (aparcada). Se pueden borrar con
  el procedimiento de la sección 7 (¡nunca `git worktree remove` a secas!). La copia `integ` era la de montar lotes.
  `stick-brawl-wt\_research\` tiene la investigación del juego original (armas y mapas) y logs de fallos.

## 6. Gate y herramientas

`tools\gate.ps1 [-Jobs n] [-SkipM2] [-Only texto]` (ver su cabecera), `run_scene.ps1`, `run_net_pair.ps1`,
`import.ps1`, `run_tests.ps1`, `fmt.ps1`, `check_rules.ps1`, `export.ps1` y `smoke_build.ps1` (bloqueados sin
plantillas). Ventanas de prueba sin audio salvo `-Audio`. `perf4` mide con reloj de pared: el gate de integración se
corre con todos los demás procesos de Godot parados.

## 7. Borrar una copia de trabajo (obligatorio hacerlo así)

`git worktree remove` sigue el enlace `.tools` y **borra las herramientas de `main`**. Procedimiento:
1. `cmd /c rmdir <copia>\.tools` (quita solo el enlace).
2. Comprobar que siguen existiendo `.tools\godot\Godot_v4.7.2-stable_win64_console.exe` y
   `.tools\gdscript-formatter\gdscript-formatter.exe` en `main`.
3. `Remove-Item -Recurse -Force <copia>` y `git worktree prune`.

## 8. Montar el proyecto en otro PC

Lo que no viaja (ignorado): `.tools\` (Godot y el formateador), `.out\`, `.godot\`, ajustes y calibración de mandos.
1. Clonar el repo (las rutas de los documentos asumen `Documents\stick-brawl` o `Documents\GitHub\stick-brawl`; los
   scripts no tienen rutas fijas).
2. Crear `.tools\godot\` con los dos ejecutables de Godot 4.7.2 y `.tools\gdscript-formatter\gdscript-formatter.exe`
   (versiones, URLs y SHA-256 en `VERSIONS.md`; son descargas: pedir OK a Erick diciendo archivo, origen y tamaño, y
   comprobar el SHA-256).
3. `tools\import.ps1` y `tools\gate.ps1`: debe dar la misma línea verde que el último commit de código.
4. Para retomar lo aparcado: `git worktree add --detach ..\stick-brawl-wt\mech2 wip-physics` y el enlace `.tools`.
