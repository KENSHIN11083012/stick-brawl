**Fases 0 y 1 cerradas (tags `fase-0`, `fase-1`).** **Motor de físicas: Rapier 2D 0.36.0** (ADR-002).
**Hito H1:** Erick dio el OK para pasar a la Fase 2 el 2026-10-07, sin comentarios sobre la sensación de control.
Si más adelante quiere retocar carrera, salto o aturdimiento, los valores están en `data/stickman_config.tres`.
**Sub-fase actual:** 2e3 terminada (retraso de interpolación adaptativo por títere: 100 ms en red local, ~110 ms
con un tramo de 50 ms y ~175 ms entre dos clientes; con `50,10,3`, host y 2 clientes, todos los títeres van con
0.5-2.7 % de frames sin datos, también el de un cliente visto por otro, que antes iba al 98 %).
**Siguiente:** 2f (desconexiones y partida manual con `host.cmd` / `join.cmd`; el export de Windows queda pendiente
de una descarga). Luego 2g (hito H2).
La 0c del plan se partió en 0c (harness y captura) y 0d (lint, gate y sondas); la 2a, en 2a (núcleo) y 2a2 (dos instancias).

## Pendiente de Erick (no bloquea; se sigue con lo demás)

- El 2026-10-07 Erick fijó el objetivo de la sesión: completar el plan entero, con subagentes, sin OK por sub-fase.
  `CLAUDE.md` sigue diciendo "esperar el OK": si quiere que valga en otras sesiones, lo cambia él.
- Hito H1 (jugar 10 min `play.cmd`): sin comentarios de sensación todavía. Hito H2 (2 ventanas + latencia): pendiente.
- ¿Tienes mandos? No hay ninguno conectado: la Fase 3 se prueba con eventos sintéticos hasta que los haya.
- ¿Apareció el aviso del Firewall de Windows durante las pruebas de red? (no debería: se escucha en 127.0.0.1).
- Caso de knockback a 2600 px/s: el pico de separación de articulaciones llega a 5.8 px con límite 6 (margen < 20 %).
  ¿Subir ese caso a 8 px o dejarlo?
- `net_spawn`: el títere debía estar a ≤ 1 px de donde apareció; desde 2e1 se mueve, y el criterio pasó a ≤ 40 px.
- Descargas que harán falta y no se hacen sin tu OK: export templates de Godot 4.7.2 para Windows (2f, export),
  clumsy (2g), jsfxr / packs Kenney / fuentes (Fase 10), GodotSteam o EOS (Fase 11).
- **Retraso de interpolación adaptativo (2e3): valores elegidos sin ti**, por si quieres otros: margen de 40 ms sobre
  la edad de los snapshots, mínimo 100 ms, máximo 300 ms, sube 40 ms/s y baja 10 ms/s. Están en
  `src/net/interp_delay.gd`. Con `--net-sim=50,10,3` lo normal es 0.5-2.7 % de frames sin datos (umbral 5 %); el
  peor caso visto en 12 semillas × 6 títeres fue 3.6 %. Subir el margen a ~75 ms cubriría un snapshot perdido
  entero, a cambio de 35 ms más de retraso visible en cualquier red con latencia.

## Fase 2 — hecho

- 2a: `Protocol` (versión, canales, tipos de mensaje, saludo), `Transport` + `EnetTransport`, `NetClock`,
  autoload `NetManager` (host / join / leave, 6 RPC con firmas congeladas, saludo de versión, expulsión de peers
  que no saludan en 3 s, señales). 95 tests.

- 2a2: `tools\run_net_pair.ps1 -Scenario <s> -Case <c>` (lanza host y clientes en 127.0.0.1 en tiempo real, espera el
  archivo "listo" del host, mata lo que quede y da el veredicto), escenario `net_smoke` con 3 casos, etapa M2 en
  `gate.ps1`, `Start-Godot` / `Complete-Godot` en `_godot.ps1`, código de salida propio por escenario.

- 2c: autoload `PlayerRegistry` (4 slots; alta y baja por petición al host; la tabla se difunde entera),
  `SpawnManager` bajo `Main` (único que crea y libera stickmen; cada aparición es una vida `P{pid}_L{vida}`),
  `StickmanPuppet` (solo la vista, para los jugadores de otro PC; aún no se mueve). `Main` arranca la partida local
  por ese mismo camino. Escenario `net_spawn` (M1 con 2 jugadores locales y M2 host + cliente),
  `Scenario.start_net_from_args()`, comparación de medidas entre procesos en `run_net_pair.ps1` (`Compare`).
  Protocolo en versión 2. 110 tests.

- 2d: `RagdollCodec` (`capture` / `encode` / `decode` / `time_diff_ms`, clase `Snapshot`), escenario
  `codec_mirror` (un stickman corre, salta y recibe un golpe; un títere encima muestra su pose pasada por el códec).
  `stickman.gd` no se tocó: el códec lee su estado con la API que ya había. 120 tests.

- 2e1: `RagdollRelay` (nodo bajo `Main`: envía cada 4 ticks, el host reenvía, reparte a los títeres),
  `SnapshotBuffer`, `PuppetDriver` (100 ms de retraso), escenario `net_sync` (M1 local, M2 con 1 y con 2 clientes),
  `tools\_traces.ps1` (cruza las trazas de pose de todos los procesos), ADR-005. Protocolo en versión 3. 134 tests.

- 2e2: `NetSim` (`src/net/net_sim.gd`: retraso, jitter y pérdida con semilla, sobre lo que llega de otros peers),
  aplicado en `NetManager` (los 6 RPC conservan su firma; cada uno pasa por `_hold` y luego por su `_handle_*`),
  `NetDebugOverlay` (F3: modo, ping, subida, simulador y estado de cada títere), caso `net_sync/lag` en M2
  (`--net-sim=50,10,3` en host y cliente) y `run_net_pair.ps1 -SimSeed <n>`. `NetManager.get_sent_bytes_total()`
  (contador que no se pone a cero), `get_last_event_seq()`, `get_net_sim()`. El protocolo no cambia. 152 tests.

- 2e3: `InterpDelay` (`src/net/interp_delay.gd`: retraso de interpolación por títere según lo tarde que llegan sus
  snapshots; lógica pura, 19 tests), `PuppetDriver` lo usa y no deja que la hora mostrada retroceda, F3 muestra
  el retraso de cada títere, caso `net_sync/three_lag` en M2 (host + 2 clientes con `50,10,3`) y límite de retraso
  propio para los títeres que cruzan dos tramos (`_traces.ps1`: ≤ 150 ms un tramo, ≤ 250 ms dos). Un cliente ya no
  envía ni acepta snapshots hasta tener el reloj sincronizado. El protocolo no cambia. 171 tests.

## Observaciones de 2e3

- **Resultado de `net_sync/three_lag` (semilla 1, 5 ejecuciones seguidas, todas verdes).** Títeres de un tramo
  (host ↔ cliente): error medio 0.43-0.62 px, p95 0.87-2.24 px, máximo 5.7-15.7 px, retraso medido 103-114 ms.
  Títeres de dos tramos (cliente visto por cliente): error medio 0.47-0.68 px, p95 1.44-2.54 px, máximo
  6.1-15.1 px, retraso medido 167-176 ms. Frames sin datos, el peor títere de cada proceso: 0.55-2.65 %.
  473-550 muestras por títere. Retraso que marca F3: 107-117 ms (un tramo) y 174-181 ms (dos tramos).
- **Otras 11 semillas (2 a 12), una ejecución cada una:** todas verdes; frames sin datos 0.4-3.4 % (3.6 % el peor
  si se cuenta desde 1.5 s), retraso de dos tramos 169-187 ms, de un tramo 105-120 ms.
- **Sin calentamiento:** los frames sin datos se cuentan desde el primer frame de cada títere. Se probó contar
  desde 1.5 s y no cambiaba nada (0.7-1.4 % frente a 0.7-2.1 %), así que el umbral del 5 % se aplica a todo.
- **Los casos de antes no empeoran** (2 ejecuciones cada uno): `basic` media 0.41-0.42 px, p95 0.79-0.93 px,
  0 frames sin datos, retraso medido 98-103 ms; `three` media 0.36-0.43 px, p95 0.70-0.86 px, 0 frames sin datos,
  96-105 ms; `lag` media 0.49-0.64 px, p95 1.12-1.71 px, 0.9-1.3 % de frames sin datos (antes 1.2-3.3 %),
  106-113 ms. En `basic` y `three` el escenario exige además que el retraso se quede exactamente en 100 ms.
- **Fallo que ya estaba y salió al probar otras semillas: un cliente enviaba snapshots antes de tener hora de red.**
  Si el primer ping o su respuesta se perdía, el cliente aparecía y enviaba sus dos primeros snapshots con el reloj
  sin sincronizar (130 ms de error en la prueba). Con el retraso fijo no se notaba; con el adaptativo, esos dos
  snapshots "viejísimos" subían el retraso de ese jugador a 240-300 ms durante 15-20 s (3 de 8 semillas fallaban
  el límite de retraso). Ahora `RagdollRelay` no envía ni acepta snapshots hasta `NetClock.is_synced()` (5
  muestras, ~0.5 s): en ese rato el títere se queda de pie donde apareció. La semilla 1 (la del gate) no lo
  provocaba.
- El mismo fallo podía dejar un títere congelado varios segundos si el reloj local del cliente iba por delante del
  de la partida (el buffer rechaza todo lo "anterior" a lo que ya tiene). No se llegó a ver; ya no puede pasar.
- La medida de subida de `net_sync` empieza cuando ya circulan todos los snapshots (antes, en el tick 60 fijo): si
  no, el medio segundo de espera del reloj bajaba la media y el límite de 26 kbps comprobaba menos.
- Un snapshot perdido sigue dejando un hueco corto: el margen (40 ms) cubre el intervalo de envío, no una pérdida
  entera. De ahí el 0.5-2.7 %.
- El retraso solo salta de golpe en los 10 primeros snapshots de un títere (0.33 s); después sube 40 ms/s y baja
  10 ms/s. Si una racha mala lo sube al máximo (300 ms), tarda 20 s en volver a 100.

## Observaciones de 2e2

- **Uso:** `--net-sim=50,10,3` detrás de `--` en cualquier proceso (también en la partida normal). Cada proceso
  retrasa lo que RECIBE: con el mismo ajuste en los dos lados el ping sale 2 × lag más un frame.
- **Resultado con `50,10,3`, 1 cliente, semilla 1 (la del gate), 11 ejecuciones:** error medio 0.49-0.67 px,
  p95 1.0-2.4 px, máximo 10-25 px (en el golpe), retraso 95-106 ms, frames sin datos 1.2-3.3 % por títere,
  ping 100-108 ms, eventos completos y en orden (mismo registro, mismos nodos, mismo último número de evento).
- **Con otras 10 semillas (14 ejecuciones):** error medio 0.41-0.76 px, p95 0.8-2.6 px, máximo 8-26 px, frames sin
  datos 0.3-4.3 %, ping 100-109 ms. Dentro de los umbrales, pero el de frames sin datos (5 %) queda cerca. 3 de esas
  14 fallaron por otra cosa (la cuenta de rechazos; ver el hallazgo de abajo), que se corrigió después: de esas 3
  no hay medida de error de posición, solo de frames sin datos y ping.
- **Por qué faltan datos:** un snapshot tarda en estar disponible 50 ± 10 ms de red + hasta 2 frames (8 ms cada
  uno) de espera en el receptor; el títere muestra la pose de hace 100 ms y los snapshots salen cada 33 ms. Cada
  snapshot perdido deja al títere ~25 ms sin datos (3 % de pérdida → ~2 % de los frames), y cuando el jitter y la
  fase de los frames coinciden en lo peor falta algún frame aunque no se pierda nada. Con la misma semilla el
  resultado varía entre ejecuciones (1.2-3.3 %) por esa fase, no por la pérdida.
- **Los errores de posición tienen mucho margen** (media 0.7 de 4 px, p95 2.6 de 15 px): mantener la última pose
  25 ms casi no se nota en la medida.
- **Hallazgo: un snapshot puede llegar antes que el evento que hace aparecer a su jugador** (canales distintos,
  retrasos distintos). Pasó en 4 de 14 ejecuciones con otras semillas; nunca con la semilla 1. Antes se contaba
  como "vida equivocada"; ahora `RagdollRelay.rejected_unspawned` lo cuenta aparte. Se tira igual y no hace daño.
- `net_sync` con `--net-sim` cambia tres comprobaciones y solo entonces: frames sin datos ≤ 5 % (sin simulador
  sigue siendo 0), los snapshots falsos pueden haberse perdido antes de llegar (nunca puede haber rechazos de más)
  y el ping del cliente debe estar entre 90 y 130 ms. **La comprobación de los falsos queda débil con pérdida:**
  solo asegura que no sobran rechazos; que se rechazan lo prueban los casos sin simulador (cuenta exacta).
- El simulador trabaja por mensaje y no por datagrama, y entrega una vez por frame. Para el orden del estado no
  fiable se eligió "esperar al anterior" en vez de "tirar el atrasado" (lo que haría ENet): con jitter 10 ms y
  envíos cada 33 ms da lo mismo, y así la pérdida es exactamente la pedida.
- La pantalla de F3 se probó sola en `boot_local` (tecla simulada) y con títeres reales en `net_sync` (una línea
  por títere). Captura revisada: `.out\shots\scene_boot_local_s1_visual.png`.
- `PROTOCOL.md` tenía una viñeta cortada (la de `NetClock`): reconstruida a partir del comentario del código.

## Observaciones de 2e1

- Resultado típico en localhost (títere frente al stickman real a la misma hora de red, peor de los 11 segmentos):
  error medio 0.4 px, p95 0.8 px, máximo 5-9 px (en el golpe), retraso 97-107 ms, 0 frames sin datos,
  21.4-22.0 kbps de subida por jugador. Con 2 clientes cada uno ve al otro a través del host con los mismos números.
- Un cliente envía dos snapshots falsos (jugador del host; vida inexistente): el host los cuenta y los tira.
- **Tres trampas de ENet/Godot** encontradas y arregladas: ver ADR-005. La primera ejecución perdía 2 de cada 3
  snapshots del cliente. Sin las sondas (`ENetPacketPeer.get_statistic`) no se habría visto la causa.
- Una vez (1 de ~25 ejecuciones) hubo un pico aislado de 40 px en un frame con el p95 normal: probablemente un
  paquete perdido justo en el golpe. No afecta al gate (media y p95); 2e2 medirá la pérdida de paquetes a propósito.
- `net_spawn` comprobaba que el títere no se movía de su sitio (≤ 1 px): ya no es cierto, ahora sigue a su dueño.
  La comprobación pasa a "cerca de donde apareció" (≤ 40 px; el dueño está de pie sin moverse).
- El caso con 2 clientes (`net_sync/three`) se adelantó a esta sub-fase porque es la única forma de probar el reenvío.
- `Compare-Traces` va en un archivo aparte (`tools\_traces.ps1`) que `run_net_pair.ps1` carga con punto.

## Observaciones de 2d

- Espejo de 700 ticks: error máximo 0.125 px por eje y 0.000048 rad; 0 marcas y 0 cabeceras distintas; la hora de
  16 bits da la vuelta a mitad de la prueba y los pasos siguen midiendo 8-9 ms.
- Captura revisada (`.out\shots\scene_codec_mirror_s1_visual.png`): el títere azul repite la pose del stickman
  amarillo en pleno salto.
- En ese guion el stickman solo figura "en suelo" 242 de 700 ticks (dos saltos, un golpe y parpadeo al correr).
  Si la marca se usa para algo visible en el títere (2e en adelante), conviene filtrarla.

## Observaciones de 2c

- M2 `net_spawn/basic`: host y cliente acaban con el mismo registro (`0:p1/0/c0 1:p<peer>/0/c1`) y los mismos nodos
  (`P0_L1 P1_L0`); en cada uno hay 1 stickman simulado y 1 títere. El cliente pide dos cosas prohibidas (repetir
  jugador, quitar al del host) y recibe 2 rechazos. Al irse el cliente, el host se queda solo con `P0_L1`.
- El cliente llega cuando el jugador del host ya está en juego: lo recibe por el envío directo al entrar.
- La comparación entre procesos está probada en negativo: una medida distinta da `NET FAIL`.
- **El formateador trata `puppet` como palabra reservada** (lo era en Godot 3): una variable con ese nombre da
  "parse errors" aunque Godot la compile. Tampoco usar `master`, `remote`, `remotesync`, `puppetsync`.
- Un títere no tiene cuerpos físicos ni hurtbox todavía: las hurtbox llegan con el combate (4c).
- Los eventos que el host emite al cerrar su sesión (vaciar registro, desapariciones) ya corren en modo local.

## Observaciones de 2a2

- Primera conexión real: saludo aceptado, 5 muestras de reloj, ida y vuelta de 8 ms en localhost (un frame a 120 fps).
- Versión distinta: el cliente recibe la bienvenida, ve que no coincide y sale con código 11 en 9 ticks; el host
  sigue hosteando con 0 peers aceptados.
- Si el host se va, el cliente termina con el motivo `host_closed` en el acto (no espera al tiempo de espera de ENet).
- El gate completo tarda ~55 s (31 escenarios + 3 pares de red). No quedan procesos de Godot vivos.
- Los casos de red se definen dentro de `run_net_pair.ps1` (tabla `escenario/caso`), porque pasar arrays como
  argumentos a `powershell -File` no es fiable.
- **No meter código PowerShell dentro de un `node -e '…'` de bash**: las comillas simples se pierden y el archivo
  queda roto (pasó con `_godot.ps1`; se restauró con `git checkout`). Los `.ps1` se escriben con la herramienta Write.
- En PowerShell las variables no distinguen mayúsculas: `$case` y el parámetro `$Case` son la misma.

## Observaciones de 2a

- Confirmado en Godot 4.7.2: con `OfflineMultiplayerPeer`, `rpc_id(1, …)` y `.rpc(…)` de un método `call_local` se
  ejecutan en el acto, una sola vez, y `get_remote_sender_id()` devuelve 1. El modo local usa el mismo camino que el host.
- **Lo que NO está probado todavía**: nada que cruce la red de verdad (saludo entre dos procesos, ping/pong, canales
  no fiables, desconexiones). Eso es 2a2.
- Eventos: los difundidos van numerados desde 1 sin huecos; los enviados a un solo peer llevan `seq = 0`. La
  bienvenida lleva el último número emitido para que el cliente empiece a contar desde ahí.
- El saludo se responde siempre, también si la versión no coincide: quien se va es el cliente, para poder mostrar
  qué versión tiene el host.
- GDScript: `-1 << 30` no compila (desplazar un negativo); `Dictionary[String, Variant]` como resultado obliga a
  copiar cada valor a una variable tipada: mejor una clase interna (`Protocol.Hello`, `Protocol.Welcome`).
- Hostear en `127.0.0.1` dentro de un test no dispara el aviso del Firewall de Windows.

## Hito H1: qué tiene que probar Erick

`play.cmd` abre el nivel de prueba con un stickman amarillo. A/D mover, W o Espacio saltar (otra vez en el aire =
salto aéreo), S + salto bajar de una plataforma, K golpe de prueba, R reaparecer. Diez minutos y tres respuestas:
¿responde al control?, ¿se cae solo?, ¿el salto se siente bien? Candidatos conocidos a retocar: balanceo de piernas
al correr (fricción de los pies), fuerza del aturdimiento, velocidad de carrera y de salto. Todo está en
`data/stickman_config.tres`.

## Hecho

- 1j: `Main` (`src/game/main.gd`) arranca la partida local de prueba cuando no hay `--scenario`: nivel, cámara,
  jugador de teclado, reaparición al salir de la zona de muerte. `DebugInput` (teclas K y R, y simulación de teclas
  para pruebas), `DebugOverlay` (ayuda y estado en pantalla). Escenario `boot_local`, que maneja el juego con teclas
  simuladas de punta a punta.

## Observaciones de 1j

- `Input.parse_input_event` + `Input.flush_buffered_events()` con un `InputEventKey` (con `physical_keycode`) sí
  actualiza `Input.is_physical_key_pressed` en `--headless`: el camino del teclado se puede probar sin persona.
- `Main` procesa antes que sus hijos: lee la entrada al empezar el tick y el stickman ya la encuentra lista.
- GDScript-formatter no es estable con un ternario anidado partido en varias líneas (formatea y luego `--check`
  falla): usar `if/elif`.
- Arranque normal sin escenario en headless: sin errores en el log.

- 1i: `Stickman.apply_knockback(velocidad, segundos de aturdimiento, punto de impacto)`, `is_stunned()`,
  `get_effective_strength()`, señal `knocked_back`. Aturdido ignora la entrada, se desploma y al terminar recupera la
  fuerza en 30 ticks y se levanta solo. Escenario `knockback` (4 casos × 3 semillas). 74 tests.

## Observaciones de 1i

- **Fuerza durante el aturdimiento: 0.02, no el 0.1 del plan.** Con 0.1 el stickman seguía de pie junto a la pared: el
  PD implícito sostiene la pose aunque se reduzca la ganancia. Con 0.02 la cadera baja a 10–28 px del suelo y se
  levanta en 41–93 ticks. Se vio en la captura, no en las métricas: el escenario mide ahora cuánto cae.
- **Golpe hacia abajo a alguien en el suelo: rebota hacia arriba al 80 %** (`knockback_ground_bounce`). Sin esa regla,
  lanzar a 2600 px/s contra el suelo a un stickman que ya lo pisa lo hundía y Rapier lo expulsaba a 2310 px/s hacia
  arriba (subía 1800 px). El choque real contra el suelo se prueba con el golpe recibido en el aire.
- Separación de articulaciones al tope de velocidad (2600 px/s): entre 1 y 5.8 px según la semilla y sin relación
  clara con ningún ajuste (iteraciones de Rapier, extra de impacto, giro, tope más bajo). Siempre por debajo de 6,
  pero **sin el 20 % de margen** que pide la estrategia de pruebas. A 1080 px/s el pico es ≤ 1.4 px.
  Los resultados del gate son deterministas (semillas fijas), así que no es un test intermitente. Ver ADR-003.
- Los ajustes de Rapier viven en `physics/rapier/solver/*` (`num_iterations`, `num_internal_pgs_iterations`) y se
  pueden probar con `override.cfg`. Subir `num_iterations` de 4 a 8 cuesta un 3 % de CPU y baja la mayoría de los
  picos, pero no todos: se dejó en 4.
- Stickman dentro del árbol en los tests que usan posiciones globales (`add_child_autofree`).

- 1h: `Jump` (salto de suelo, coyote, buffer, salto aéreo, bajar de plataforma), control en el aire en `Balance`,
  regla de plataformas atravesables dentro de `Stickman` (`_update_oneway`), poses de subida y de caída, señales
  `jumped(air)` y `dropped`. Escenario `jump` (6 fases) y `oneway` reescrito con entrada del jugador. 64 tests.

## Observaciones de 1h

- Ápice 200.1 px con `jump_speed = 652` (con los 626 del cálculo en vacío se quedaba en 184). Vuelve a estar de pie
  31 ticks después de aterrizar.
- Coyote: pulsar 8 ticks después de dejar el borde da salto de suelo; 16 después ya es el salto aéreo.
  Buffer (con el salto aéreo gastado): 12 ticks antes de aterrizar salta; 24 antes no.
- Una pulsación en el aire con salto aéreo disponible se gasta como salto aéreo, no se guarda en el buffer.
- Tras saltar, la detección de suelo tarda 2–3 ticks en apagarse: `Jump` ignora el suelo 8 ticks para no repetir.
- Plataformas: se busca la plataforma atravesable más cercana bajo la cadera (barrido de 300 px). Es sólida solo si
  todo el cuerpo está por encima; por eso se camina por debajo sin chocar. Sin plataforma debajo, la colisión con
  esa capa queda apagada.
- El escenario mide el aterrizaje con una predicción balística; las fases de buffer necesitan 420 ticks porque hacen
  dos saltos seguidos (con 330 la fase terminaba antes de aterrizar y parecía un fallo del buffer).
- En el aire solo se dirige mientras el jugador empuja el mando (1400 px/s², la mitad que en suelo); sin entrada se
  conserva la inercia.

- 1g: `Locomotion` (de `PlayerInput` a velocidad pedida, orientación y pose), `PoseLibrary.run(fase)`,
  `Stickman.input`. Escenario `run` con 3 semillas, controlado por `ScriptInputProvider`. 54 tests.
  El harness admite `--shot-tick=<n>` y `run_scene.ps1 -ShotTick <n>` para capturar a mitad de escenario.

## Observaciones de 1g

- Corre 658 px en 1.7 s (velocidad máxima 430 px/s), frena por debajo de 30 px/s en 22 ticks, y los dos lados
  difieren un 0.2 %. Pecho a 0.23 rad como mucho.
- **Las piernas no seguían la pose**: con los músculos de las piernas a 5 Hz y cadencia máxima 3.2 zancadas/s el muslo
  solo llegaba a 10° hacia delante de los 38° pedidos (el stickman "patinaba"). Con piernas a 8 Hz y cadencia máxima
  2.4 llega a 24° delante y 34° detrás. El escenario exige ahora al menos 19° (0.33 rad) en ambos sentidos.
- Con fricción de pie 0.3 el balanceo es completo (38–40°) pero pierde el suelo un 7 % del tiempo y frena peor: se
  deja en 0.9. Es un candidato a retocar cuando Erick juegue (hito H1).
- Quien controla un stickman hace `input.end_tick()` y luego `provider.poll(input, tick)` al empezar cada tick, antes
  de que el stickman procese. En el juego lo hará `InputRouter` (3a).
- Sin `input` (null) el stickman respeta la pose y la velocidad puestas desde fuera: así siguen funcionando los
  escenarios anteriores.

- 1f: `Balance` (fuerza de sostén vertical con suelo debajo, control de velocidad horizontal, detección de suelo con
  histéresis por barrido de un círculo), `Stickman.is_grounded()`, `get_ground_distance()`, `move_target_speed`.
  Escenario `stand` con 3 semillas. 44 tests. **La altura objetivo de la cadera es 56 px, no los 52 del plan.**

## Observaciones de 1f

- Con 52 px las piernas sostenían la cadera a 57 px (por encima del objetivo) y la fuerza de sostén quedaba a cero:
  el plan no contó los 4 px que la cápsula del pie sobresale del hueso. Con 56: error de altura 1.2 px, pies a 0.05 px
  del suelo, pose a 0.07 rad.
- `PhysicsDirectSpaceState2D.cast_motion` funciona con Rapier; devuelve `[1, 1]` si no hay suelo al alcance.
- `float(ProjectSettings.get_setting(...))` choca con los avisos de tipado: asignar el `Variant` a una variable tipada.
- La detección de suelo todavía no mira la inclinación de la superficie (los niveles actuales son planos).
- El freno horizontal de `Balance` detiene un empujón de 150 px/s en menos de 90 ticks; en 1g pasa a seguir
  `move_target_speed`.

- 1e: comparación Godot Physics / Rapier 2D con 12 pruebas; se adopta Rapier. Escenarios nuevos en el gate:
  `engine_probe`, `impulse_stress`, `area_events`, `respawn`, `oneway`, `pause`, `teleport`, `perf4` (20 corridas, ~30 s).
  `Stickman` gana `set_oneway_enabled`, `set_uniform_velocity`, `teleport`, `get_bottom_y`. `Scenario` gana ayudas
  (`add_level`, `add_static_box`, `spawn_stickman`, `frame_camera`). El harness sigue contando ticks en pausa.
  `toolsset_physics.ps1 -Engine Project|GodotPhysics2D|Rapier2D` para medir con otro motor sin tocar el proyecto.

- 1d: `Muscles` (PD implícito por segmento, espacio mundo o relativo al padre), `JointLimits` (resorte implícito fuera
  de rango), `PoseLibrary` (STAND, JUMP_RISE, FALL), `Stickman.facing`, `muscle_strength`, `set_target_pose`,
  `get_pose_error`. Escenario `pose_hold` con 3 semillas. 37 tests.
  `ragdoll_drop` corre ahora con fuerza muscular 0 (flojo) y límites activos.

- 1c: stickman pasivo construido por código: `Segment` (11 ids fijos), `StickmanConfig` + `data/stickman_config.tres`,
  `StickmanBuilder`, `StickmanView` (`set_pose` de 33 números), `Stickman` (`get_center`, `get_velocity`, `get_pose`,
  medidor de separación de articulaciones). Escenario `ragdoll_drop` con 3 semillas. 24 tests.
  Sin músculos ni límites todavía: al caer se pliega en un montón.
  Se movieron los puntos de aparición 0 y 3 de `level_test` a encima de las plataformas (debajo no cabía de pie).

- 1b: `Layers` (constantes de capas), `Level` (se dibuja desde sus colisiones, `validate()`, `get_camera_rect()`),
  `SpawnPoint`, `level_test.tscn` (suelo de 1200 px con su parte superior en y = 0, dos plataformas atravesables con
  su parte superior en y = −160, 4 puntos de aparición en y = −80, zona de muerte x ±1260 / −1000 / +680),
  `FixedCamera` en `Main/CameraRig`, escenario `level_smoke`.
- 1a: `PlayerInput` (move, aim, 5 botones con "recién pulsado" de 1 tick), `InputProvider`, `ScriptInputProvider`
  (guion por tick) y `KeyboardInputProvider` (KB1: WASD, saltar W/Espacio, F atacar, G bloquear, H habilidad, T lanzar).
  16 tests. **El proveedor de teclado no tiene test automático**: se prueba a mano en el hito H1 (1j).
- 0d: `tools\check_rules.ps1` (9 reglas de lint), `tools\gate.ps1`, `play.cmd`, `test_scripts_compile.gd`,
  ADR-001 en `docs/DECISIONS.md` con el resultado de las sondas de error. 6 tests.
- 0c: `src/game/main.tscn` (árbol fijo), autoload `DebugHarness`, clase base `Scenario`, `CmdArgs`, `sc_empty`,
  `tools\run_scene.ps1` (headless determinista o con ventana y captura). 5 tests.
- 0b: GUT 9.7.1 en `addons\gut\`, GDScript-formatter 0.27.0 en `.tools\`, `tools\run_tests.ps1` y `tools\fmt.ps1`,
  `tests\unit\test_smoke.gd` (2 tests).
- 0a: carpeta renombrada a `stick-brawl`, Godot 4.7.2 en `.tools\godot\`, repo git en `main`, `project.godot`,
  `tools\_godot.ps1` e `import.ps1`, especificación en `docs/`. Primer import limpio.

## Observaciones de 0a

- Godot ignora de verdad las carpetas que empiezan por punto (`.out\`, `.tools\`): tras el import no aparece ningún
  `.import` ni `.uid` dentro. `tools\` lleva `.gdignore`.
- El primer `--headless --import` de un proyecto vacío no imprime ninguna línea `ERROR:`; `log_allowlist.txt` sigue vacío.
- `Get-ChildItem -LiteralPath … -Include` no filtra en PowerShell 5.1: filtrar con `Where-Object`.
- Los scripts `.ps1` hay que lanzarlos con `powershell -NoProfile -ExecutionPolicy Bypass -File <ruta>`.
- `project.godot` todavía no define `run/main_scene` ni autoloads: entran en 0c con `main.tscn` y `debug_harness.gd`.

## Observaciones de 0b

- Confirmado: **Godot sale con exit 0 aunque haya un `ERROR:`** (GUT sin import previo). El wrapper lo marca rojo por
  la línea de error del log y porque no existe `gut.xml`.
- Un test que falla da exit 1 y `failures=1` en `.out\gut.xml`.
- El plugin de GUT no hace falta activarlo en `project.godot` para la CLI.
- PowerShell 5.1: una tubería con un solo resultado devuelve un string; al hacer splat (`@var`) se pasa letra a letra.
  Envolver siempre en `@( … )`.

## Observaciones de 0c

- `--headless --fixed-fps 120`: un escenario de 60 ticks termina en menos de 1 s de reloj; 1 iteración = 1 tick de física.
- El vigilante del harness corta un escenario que no termina (exit 3, `HARNESS_DONE fail`); un escenario inexistente da exit 2.
- **El import no compila los scripts de `tests\`**: un error de tipos en un test solo aparece al correr `run_tests.ps1`.
- Con HDR 2D el viewport es lineal y de medio flotante: la captura necesita `convert(RGBA8)` + `linear_to_srgb()`.
- `Dictionary.get()` devuelve `Variant` y choca con `unsafe_call_argument`; con diccionarios tipados usar `dict[clave]`.
- GDScript-formatter escribe `{ }` para diccionarios vacíos; correr `tools\fmt.ps1 -Write` antes del gate.
- La captura abre una ventana real en (40,40); el escenario vacío tarda ~3 s en total.

## Observaciones de 1c

- El solver de Godot Physics deja 1.5–4.4 px de separación durante 1–2 ticks en el impacto; ver ADR-003.
- `override.cfg` en la raíz del proyecto SÍ se aplica a `physics/2d/solver/*` (sirve para el spike 1e).
- Los resultados de un escenario con `--fixed-fps 120` y la misma semilla se repiten exactamente entre corridas.
- Operador ternario con dos tipos distintos (`Line2D`/`Polygon2D`): usar `if/else` para no perder el tipo.

## Observaciones de 1d

- El PD explícito del plan diverge con el cuerpo en el aire; se sustituyó por un PD implícito (ADR-004).
- Convención de signos: en Godot la rotación positiva es horaria. Un hueso que cuelga va hacia delante con rotación
  negativa; uno que apunta hacia arriba (cadera, pecho, cabeza), con positiva. Lo resuelve
  `StickmanConfig.get_forward_sign()`; las poses se escriben siempre con "hacia delante" positivo.
- La "inercia efectiva" coincide con los valores del plan (rodilla 188, muslo 696, codo 85, hombro 302, cuello 150,
  cintura 3124, cadera 627).
- Con la fuerza muscular a 0 queda el 15 % de la amortiguación y los límites: el ragdoll flojo ya no se pliega del todo.

## Observaciones de 1e

- Godot Physics separa las articulaciones hasta 39 px en un choque oblicuo a 2600 px/s; ningún ajuste lo corrige.
- `override.cfg` cambia de motor al arrancar; `physics/2d/physics_engine` acepta `"GodotPhysics2D"` y `"Rapier2D"`.
- El log de Godot imprime `PHYSICS ENGINE 2D: Rapier2D v0.36.0` al cargar la extensión.
- Regla de plataformas atravesables: sólida al tener todo el cuerpo por encima y dejar de subir; se suelta solo a más
  de 24 px por debajo de su parte superior o al pedir "bajar" (0.35 s). Falta moverla del escenario al stickman (1h).
- Cambiar `collision_mask` solo cuando cambia de valor, no en cada tick.
- `PhysicsServer2D.body_set_state(BODY_STATE_TRANSFORM)` sobre los 11 cuerpos en el mismo tick teletransporta sin
  estirar articulaciones ni cambiar la velocidad, en ambos motores.
- Con el árbol en pausa la física se detiene y al reanudar sigue igual; el harness usa `PROCESS_MODE_ALWAYS`.
- En bash, un heredoc dentro de un comando con `node -e` falló sin aplicar nada: crear archivos con la herramienta Write.

## Problemas conocidos

Ninguno abierto. (El de 2e2, "títere de otro cliente con latencia: siempre sin datos", se arregló en 2e3 con el
retraso adaptativo.)

## Tests en cuarentena

Ninguno.

## Pendiente de Erick

- ¿Tienes mandos? (antes de 3a)
