# Relevo: cómo continuar este proyecto (escrito el 2026-10-14 al cerrar dos días de trabajo con subagentes)

Este archivo es **lo primero que hay que leer**. Con él, `docs/ESTILO.md`, `docs/DECISIONS.md` y la cabecera de
`docs/STATUS.md` se puede seguir sin el chat anterior. Sustituye al relevo del 2026-10-08.

## 0. Al día el 2026-10-26 (léelo antes que lo demás: las secciones 1-8 son del 2026-10-14)

- **Ramas encadenadas con PR** (decisión de Erick para el parcial, en contra de la "rama única" de `CLAUDE.md`): cada
  sub-fase sale de la anterior y su PR apunta a ella. Cadena, de `main` hacia arriba: #1 P3 Input Map → #2 P1 pausa →
  #3 P2 créditos → #4 P4 golpes en todo el cuerpo → #5 P5 SIN BALAS → #6 P6a cuerpo como el original → #7 P6b media
  luna → #8 P7 trampas mortales → #9 P8a fases de los jefes → #10 P6c golpe con todo el cuerpo → #11 P6d correr →
  #12 P8b ataque nuevo de los jefes → #13 P9 agacharse → #14 P10 partidas encadenadas. Todas con gate completo en
  verde (el último en `docs/STATUS.md`, sección "P10"). **Integradas en `main` el 2026-10-26**, en orden y con
  merge commit (Erick pidió integrarlas sin esperar la revisión de Daniel y Andrés). Después se borraron todas las
  ramas: solo queda `main`, en local y en GitHub.
  Las sub-fases P no son fases del plan (`docs/PLAN.md` sección 6): no cierran ninguna y no llevan tag `fase-N`.
- `Protocol.VERSION` 26 (P8b). Lo hecho en cada sub-fase, en las últimas secciones de `docs/STATUS.md`; los números
  en `docs/TUNING.md`; las decisiones nuevas, ADR-010 (trampas y jefes) y ADR-011 (partidas encadenadas).
- **Pendiente de Erick:** probar en el juego los jefes (mapas 160-163, más de 80 s), el agachado y las partidas
  encadenadas. La comparación del reposo y el salto con el original (lo último de la lista de P6a) **la descartó
  Erick el 2026-10-26**: no se hace ni se le vuelve a pedir el video.
- **Fase 10, sub-fase 10a hecha el 2026-10-27** (Erick dio el OK al plan): madera y bosque de fondo en los mapas del
  Bosque (`WoodSkin`, `WoodsBackdrop`), ver la última sección de `docs/STATUS.md`. Erick aprobó el aspecto y
  toda la serie 10b-10h (un tema por sub-fase). **10b hecha:** la Fábrica (`MetalSkin`, `FactoryBackdrop`; lo
  común de los paisajes en `ThemeScenery`). **10c hecha:** el Castillo (`StoneSkin`, `CastleBackdrop`). **10d hecha:** el Láser (`LabSkin`,
  `LaserBackdrop`). **10e hecha:** la Lava (`BasaltSkin`, `LavaBackdrop`).
  **10f hecha:** Halloween (`GraveSkin`, `HalloweenBackdrop`). **10g hecha:** los Jefes
  (`ThroneSkin`, `BossBackdrop`). **10h hecha:** fuentes Anton y Barlow con el juego. **10i hecha:** logo
  (`LogoView`) y hoja de armas (`WeaponSheet`). **10j hecha:** iconos de Kenney en la pantalla de controles
  (`InputPrompts`). Fase 10 cerrada (etiqueta `fase-10`). Fase 11: falta que Erick pruebe la build de itch.io en otro PC.
- **De otra sesión, no tocar aquí:** el arte definitivo (`docs/research/investigacion_arte_2026-10.md`, sección
  "Arte definitivo" de `docs/ESTILO.md`) y la intro al estilo Alan Becker. Sus archivos sin commitear (`AGENTS.md`,
  cambios de `docs/ESTILO.md`, la investigación) no van en los commits de las sub-fases.
- La narrativa (`docs/LORE.md`) se queda como está.
- **Versión 1.0.0 publicada el 2026-10-26:** commit `87a14fb`, tag `v1.0.0` y release en GitHub con el zip
  (SHA-256 `2d8fba6c…7c66`). La release v0.2.0 se borró; su tag sigue. itch.io sirve la build `1.0.0+87a14fb`
  (canal `windows`). El documento final del parcial es `docs/Parcial_SuperStickBrawl.pdf` (324 páginas; se rehace con
  `tools\build_docs.ps1`). **El repositorio sigue privado**: hacerlo público lo decide Erick.
- **Video demo del parcial** hecho y aprobado por Erick (tráiler v4 de 3:19, ver la última sección de `docs/STATUS.md`).
  Erick lo subió a Drive (https://drive.google.com/drive/folders/1CuGu0njepjeZ6Ck2Ate70r9dbvsa9eUs); no va en GitHub. Etiquetas `fase-5` a `fase-9` puestas el 2026-10-26; la 10 se puso el
  2026-10-28. La 11 sigue abierta: falta probar el zip en otro PC (`docs/ITCH.md`) y la build de itch.io es aún la 1.0.0,
  sin el arte de la fase 10 (subir otra espera el OK de Erick). Ver "Estado de la fase 11" en `docs/STATUS.md`.

## 1. Qué es y cómo trabaja Erick

- Juego 2D para Windows en **Godot 4.7.2**: "un Smash con armas y habilidades" al estilo de *Stick Fight: The Game*
  (ragdolls blandos, daño en %, vidas, armas que caen, una habilidad por color, online desde el inicio). Nombre
  provisional; el definitivo no puede contener "Stick Fight" ni "Smash".
- **También es el proyecto de aula (PPA) de la asignatura Teoría de Decisiones** de Erick: el juego aplica los métodos
  del programa (ver `docs/DECISIONES.md`). Es un requisito, no un extra.
- Erick habla español: **responder siempre en español**, corto y claro; explicar sin jerga cuando pregunte.
- Repo: `C:\Users\Usuario\Documents\GitHub\stick-brawl` (este PC; el usuario de Windows es `Usuario`). Remoto
  `origin` = `github.com/KENSHIN11083012/stick-brawl`. **Una sola rama `main`**; nunca crear ramas.
- Subido a GitHub hasta el 2026-10-15 (`main` y la etiqueta `wip-physics`, a petición de Erick); lo integrado el
  2026-10-16 (mecánicas físicas) aún no. Subir solo
  cuando Erick lo pida.
- Erick pidió repartir el trabajo entre subagentes según dificultad: Haiku/Sonnet para lo mecánico, Sonnet alto para
  implementación con especificación clara, Opus alto para diseño, red y fallos de causa desconocida. Como mucho
  **3 agentes a la vez** (con más, la cuota se gasta en 2–3 h y la sesión se corta).

## 2. Reglas que no se rompen

Las de `CLAUDE.md` (Godot solo por `tools\*.ps1`, gate verde antes de cada commit con su línea `Gate:` en el
mensaje, no bajar umbrales ni quitar comprobaciones sin OK de Erick, nada de descargas sin su OK, `.ps1` solo ASCII,
GDScript tipado estricto, 120 Hz, etc.). En `CLAUDE.md` las rutas dicen `C:\Users\erick\Documents\stick-brawl`: en
este PC son `C:\Users\Usuario\Documents\GitHub\stick-brawl` (no editar `CLAUDE.md`). Además, decidido por Erick:

1. **Build**: Erick pidió crearla el 2026-10-15. Plantillas 4.7.2 instaladas en `%APPDATA%\Godot\export_templates\`
   (hash en `VERSIONS.md`); `tools\export.ps1` deja `.out\build\stick-brawl-win64.zip` (exe + pck + DLL de Rapier)
   y `tools\smoke_build.ps1` comprueba que la build arranca y se conecta a un anfitrión (OK el 2026-10-15). Sin
   comprobar: el arranque con ventana en otro PC (renderer d3d12; el zip no lleva `D3D12Core.dll`) y el icono del
   `.exe` (incrustarlo necesita `rcedit`, descarga sin aprobar).
2. **No se añaden más armas ni más mapas** (2026-10-14). Excepción pendiente: los 7 mapas por tema con las
   piezas físicas (ver 4.2): preguntar a Erick antes de hacerlos.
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
`Gate: import OK | lint OK | fmt OK | gut 1918/1918 | M1 252/252 | M2 172/172 (intermitentes: ko_stocks/m3 5/5,
melee_weapons/client_attacks 5/5)` — `Protocol.VERSION = 20`. Red local (IP mostrada y búsqueda entre cable y Wi-Fi)
arreglada el 2026-10-18: ver la última sección de `docs/STATUS.md`.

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
- **Mecánicas físicas** (integradas el 2026-10-16, antes aparcadas en `wip-physics`): cajas físicas apilables
  (`boxes`), barriles explosivos (`barrel`), hielo rompible (`ice`) y cadenas (`chain_platform`, `chain`). Aún
  no las usa ningún mapa; nivel de prueba 201 (`play.cmd --quick --level=201`).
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
- **Nombre definitivo: Super Stick Brawl** (Erick, 2026-10-18; sub-fase 11a hecha). Plan aprobado para lo
  siguiente, sub-fase a sub-fase con su OK: 11b EOS base (**cerrada**: login anónimo verificado con las credenciales
  de Erick en `data\eos\credentials.cfg`, que no se versiona), 11c EOS partidas (**cerrada**: Erick jugó por internet entre dos PCs en redes distintas con el código), 11d
  itch.io (ver las últimas secciones de
  `docs/STATUS.md` y ADR-008).
- **Lore y jefes** (Erick, 2026-10-19): guion en `docs/LORE.md`, sin texto en el juego. Se hace en las sub-fases
  L1-L7 (ver la última sección de `docs/STATUS.md`).
- Dejado para después: juego por internet (relay Steam/EOS o solo IP/LAN; elegido EOS), arte definitivo,
  subir a GitHub, informe del PPA, remapeo de controles.

### 4.2 Mecánicas físicas: integradas; faltan los mapas
Lo aparcado el 2026-10-14 en la etiqueta `wip-physics` se integró en `main` el 2026-10-16 con OK de Erick: cuatro
commits (cajas, barriles, hielo, cadenas), cada uno con su gate completo (detalle en `docs/STATUS.md`, sección
"Mecánicas físicas: segunda tanda integrada"). La etiqueta `wip-physics` queda solo como historia. Erick había
pedido con esas piezas **7 mapas por tema** de Desierto, Invierno, Oeste, Castillo con cadenas y Lava con cadenas;
después dijo "no más mapas": **preguntarle antes de hacerlos** (guía: `docs/MAPAS.md`; al añadir el primer mapa de
un tema, sus semillas de `maps_smoke` y `weapon_drops` en `tools/gate.ps1`). Decisiones de diseño de esa tanda
abiertas para Erick (todas a ojo): las cajas no se empujan andando y se atraviesan mientras se mueven, golpe fuerte
a una caja = 910 px/s, barril de 25 % en el centro, el jab no rompe hielo ni cadenas, el hielo no resbala.

### 4.3 Deuda técnica conocida
- **Los 60 px de las cajas** (límite aceptado por Erick el 2026-10-15): quien va subido a una caja que cae, en un
  cliente, se separa hasta ~45 px (host: 22). Una causa (la hora de dibujo de las cajas a saltos) se arregló al
  integrar; queda otra con diagnóstico exacto en `docs/STATUS.md` ("Mecánicas físicas: segunda tanda
  integrada"): arranque con velocidad y el freno `LINEAR_DAMP` que la caída del cliente no modela.
- Pruebas frágiles (leer a una hora fija algo que cambia por red): de los ~10 sitios de la auditoría están arreglados
  los 10 (level_select, weapon_pickup, la ventana de "dar un arma" en pistol/guns/guns2/melee_weapons/weapon_rules,
  weapon_drops, la racha de la uzi en guns, net_sync, el disparo a un títere en weapon_rules, las esperas de un
  `DENIED` en level_select, lobby_flow, net_play y ability_dash, y en la tercera tanda sc_shield, sc_hit_pipeline,
  el rival invencible de sc_ability_dash y sc_guns2), cada uno con su variante `_late` en el gate salvo el jab del
  paso 5 de `sc_shield` (la comprobación del escudo bajado se arregló esperando al golpe, pero no se pudo provocar:
  un jab lo bastante tarde para pasar la hora vieja rompe también los pasos siguientes, que están medidos alrededor
  de él). Ver las tablas de `docs/STATUS.md` ("Pruebas de red frágiles": segunda y tercera tanda). Pendiente
  también: `weapon_drops` admite ahora 40 ms de desajuste de reloj en el cierre de ronda del cliente (antes 0, y 0
  no se puede cumplir). Con 120 ms en cada sentido `guns2` aún falla en `bouncer` y `military` por otros motivos
  del guion (no se añadió ese caso).
- Con mala red, el sonido y las chispas de un golpe de trampa salen del `HIT` del host, una ida y vuelta despues
  del rebote (el lanzamiento ya se predice en el PC de la victima); adelantarlos en `HitFeel` seria pequeno.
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
- El 2026-10-15 se borraron, a petición de Erick, todas las copias de `stick-brawl-wt\` ya integradas y la carpeta
  `_research` (la investigación del juego original y los logs de fallos), y después también `mech2`: no queda ninguna
  copia. El 2026-10-15 se crearon `physics` y `physics-docs` para integrar las mecánicas físicas (ver 4.2). Para
  borrar una copia, el procedimiento de la sección 7 (¡nunca `git worktree remove` a secas!).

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
