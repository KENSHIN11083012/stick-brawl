# Protocolo de red

Version de protocolo: `Protocol.VERSION = 7` (4d: peticiones `HIT` y `HIT_RESULT`, eventos `HIT`, `HIT_COMMIT` y `PLAYER_PERCENT`; la 6 fue de 3d: peticiones `SET_COLOR` y `SET_READY`, y "listo" en la tabla del registro; la 5 fue de 3c: evento `MATCH_PHASE`, evento `GOODBYE`, peticion `LEVEL_LOADED`; la 4 de 2f, peticion `RESPAWN`; la 3 de 2e1, snapshots de ragdoll por el canal de estado). Unico archivo con `@rpc`: `src/autoload/net_manager.gd`.

## Estado de la implementacion

| Pieza | Archivo | Desde |
|---|---|---|
| Version, canales, tipos de mensaje, saludo | `src/net/protocol.gd` | 2a |
| Transporte ENet | `src/net/transport.gd`, `src/net/transports/enet_transport.gd` | 2a |
| Reloj de red | `src/net/net_clock.gd` | 2a |
| Sesion y los 6 RPC | `src/autoload/net_manager.gd` | 2a |
| Registro de jugadores (4 slots, peticiones de alta y baja) | `src/autoload/player_registry.gd` | 2c |
| Aparicion y desaparicion con `life_id` | `src/game/spawn_manager.gd`, `src/stickman/stickman_puppet.gd` | 2c |
| Snapshot del ragdoll (74 B) | `src/net/ragdoll_codec.gd` | 2d |
| Envio, reenvio y reparto de snapshots | `src/net/ragdoll_relay.gd` | 2e1 |
| Buffer e interpolacion del titere | `src/net/snapshot_buffer.gd`, `src/stickman/puppet_driver.gd` | 2e1 |
| Retraso de interpolacion adaptativo por titere | `src/net/interp_delay.gd` (lo usa `puppet_driver.gd`) | 2e3 |
| Vigilante de silencio (caidas bruscas) y tope de conexion | `src/net/silence_watch.gd` (lo aplica `net_manager.gd`) | 2f |
| Reaparicion a peticion del dueno (`RESPAWN`) | `src/game/spawn_manager.gd` | 2f |
| Partida manual: `--host` / `--join=IP`, aviso y vuelta a local | `src/game/main.gd`, `host.cmd`, `join.cmd` | 2f |
| Simulador de mala red (`--net-sim`) | `src/net/net_sim.gd` (lo aplica `net_manager.gd`) | 2e2 |
| Datos de red en pantalla (F3) | `src/ui/net_debug_overlay.gd` | 2e2 |
| Dispositivo de cada jugador local (nunca viaja por red) | `src/input/input_router.gd` | 3a |
| Unirse y salir pulsando un boton, mando desconectado | `src/input/device_join.gd` | 3b |
| Estado de la partida replicado (fase, ronda, nivel, hora de inicio, ganador) | `src/autoload/match_state.gd` | 3c |
| Maquina de fases, solo en el host | `src/game/round_flow.gd` | 3c |
| Carga del nivel por numero y aviso de "nivel cargado" | `src/levels/level_loader.gd` | 3c |
| Admision: despedida con motivo a quien llega con la partida en marcha, o a quien el host echa | `src/autoload/net_manager.gd` | 3c |
| Color y "listo" de cada jugador (peticiones del lobby) | `src/autoload/player_registry.gd` | 3d |
| Botones del lobby: unirse, listo, color, salir, empezar, volver | `src/input/device_join.gd` | 3d |
| Menu, lobby y paso de una pantalla a otra | `src/ui/main_menu.gd`, `src/ui/lobby.gd`, `src/game/main.gd` | 3d |
| Formula de knockback (la usara el host al validar un golpe) | `src/combat/knockback.gd` | 4a |
| Ids estables de contenido (ataques) | `src/core/content_db.gd`, `src/combat/attack_data.gd`, `data/attacks/` | 4b |
| Deteccion del golpe en el PC del atacante y propuesta local | `src/combat/hitbox.gd`, `src/combat/hurtbox.gd`, `src/combat/hit_proposal.gd`, `src/stickman/attack_controller.gd` | 4c |
| Golpe en 4 pasos: peticion, validacion del host, respuesta del dueno de la victima y confirmacion | `src/combat/combat_authority.gd` | 4d |
| Memoria del host para golpes repetidos y cooldown | `src/combat/attack_ledger.gd` | 4d |
| % de dano de cada jugador (replicado, valores absolutos) | `src/autoload/match_state.gd` | 4d |
| Aplicacion del golpe en el dueno de la victima: lanzamiento o flinch; marcas del snapshot en el titere | `src/stickman/stickman.gd`, `src/stickman/stickman_puppet.gd` | 4e |

Diferencias de lo implementado respecto a la especificacion de abajo:
- Los metodos publicos son `send_request`, `broadcast_event`, `send_event_to`, `send_state_to_host` y
  `send_state_to_peer`; los `_rx_*` no se llaman nunca desde fuera.
- `REQ_HELLO` es `Protocol.Request.HELLO` y `EV_WELCOME` es `Protocol.Event.WELCOME`; la bienvenida lleva tambien el
  ultimo numero de secuencia emitido.
- Los eventos a un solo peer llevan `seq = 0` (`Protocol.SEQ_DIRECT`).
- Mensajes de 2c (`Protocol.Request` / `Protocol.Event`): `ADD_PLAYER` (indice local u8, color preferido u8),
  `REMOVE_PLAYER` (player_id u8, 0), `REGISTRY` (4 x [ocupado u8, peer_id u32, indice local u8, color u8,
  listo u8] = 32 B desde 3d; antes 28 B, sin "listo"), `DENIED` (tipo de peticion u8, solo a quien la hizo),
  `SPAWN_PLAYER` (player_id u8, vida u8, x f32, y f32), `DESPAWN_PLAYER` (player_id u8, vida u8).
- El slot del registro lleva `ready` desde 3d (ver "Lobby (3d)"). Sigue sin `name` ni el estado `LEFT`: un slot
  esta ocupado o vacio.
- Al aceptar a un peer, el host le envia solo a el (seq 0) el registro y una aparicion por cada jugador ya en
  juego, con su posicion actual: los eventos difundidos antes de su bienvenida no le llegaron.
- Una desaparicion solo se aplica si su vida coincide con la vida actual de ese jugador.
- El titere se construye por codigo (`StickmanPuppet.create`), no desde un `.tscn`.
- Snapshot (2d): implementado tal cual la tabla de abajo. `RagdollCodec.capture(stickman, vida, hora)` rellena hoy
  las marcas en suelo, mirando a la izquierda, aturdido y, desde 4c, ataque (b3: encendida durante todo el
  ataque, arranque y recuperacion incluidos, no solo con el hitbox activo); las demas quedan a 0 hasta que
  existan defensa y armas. La version de protocolo no cambia por esto: el bit ya estaba en el formato. Valores no finitos se envian como 0. Las horas de 16 bits se comparan con `RagdollCodec.time_diff_ms`.
  El error de 0.125 px es por eje. Todavia no se envia nada por red: eso es 2e.
- Snapshots en red (2e1): paquete = u8 n + n x 74 B. Cliente -> host: sus jugadores, cada 4 ticks. Host -> cliente:
  los propios cada 4 ticks, y los de otro cliente reenviados en cuanto llegan (un paquete aparte, no agrupado).
  El host descarta el snapshot de un jugador que no es de quien lo envia, y todos descartan los de otra vida.
  El bloque de armas sueltas del paquete host -> cliente llega con las armas (Fase 6).
- La hora de cada snapshot no es `now_ms()` directo sino `RagdollRelay.get_tick_time_ms()`: avanza 1/120 s por tick
  y se corrige un 2 % por tick hacia la hora de red (salta si se aleja mas de 50 ms).
- El titere muestra `now_ms() - retraso`, mezclando los dos snapshots vecinos; si faltan datos mantiene el ultimo.
  El retraso ya no es fijo (2e3): 100 ms como minimo y mas si los snapshots de ese titere llegan tarde; ver
  "Retraso de interpolacion adaptativo" mas abajo. `INTERP_DELAY_MS` de los bloques de abajo ya no existe.
- Un cliente no envia ni acepta snapshots hasta que su reloj esta sincronizado (`NetClock.is_synced()`, 5 muestras,
  ~0.5 s tras la bienvenida): antes de eso su hora de red no vale y los snapshots saldrian mal fechados. Los
  paquetes que llegan en ese rato se cuentan en `RagdollRelay.rejected_unsynced`. El host nunca espera (es la
  referencia del reloj).
- No se piden canales a ENet y `server_relay` esta apagado: ver ADR-005 en `docs/DECISIONS.md`. Los bloques de
  codigo de abajo que usan `CUSTOM_CHANNELS` ya no valen.
- `broadcast_event` envia solo a los peers aceptados (los que aun no han saludado lo ignoraban de todos modos).
- `NetClock` no lee la hora del sistema: recibe el reloj local como parametro (`get_time_ms(local_ms)`);
  `NetManager.now_ms()` lo envuelve.
- Cada `_rx_*` (2e2) solo decide si el mensaje pasa por el simulador de mala red y llama a su `_handle_*`, que hace
  el trabajo. Los eventos del propio host van directos a `_handle_event`, sin pasar por `_rx_event`.
- Un snapshot de un jugador que aqui todavia no ha aparecido se tira y se cuenta aparte
  (`RagdollRelay.rejected_unspawned`): con retraso, el primero puede adelantarse al evento de aparicion, que viaja
  por otro canal. No es un error. `rejected_life` queda para "vida distinta de la actual".
- Enlace de dispositivos (3a): `InputRouter` no crea acciones `p{pid}_*` en el InputMap. Guarda por cada indice
  local un dispositivo (KB1, KB2, PAD + `device`, SCRIPT) y un `PlayerInput`, y lee teclas y botones directamente.
  El `player_id` de cada indice local lo saca de `PlayerRegistry` (`find_player(mi peer, indice local)`) cada vez
  que cambia el registro. Nada de esto se envia: los demas peers solo ven `peer_id` e indice local.
- Flujo de union (3b), como en "PlayerRegistry y varios jugadores locales por peer" con estas precisiones:
  `DeviceJoin` enlaza el dispositivo ANTES de enviar `ADD_PLAYER` (asi una segunda pulsacion no pide otro jugador)
  y lo suelta si llega `DENIED`. `DENIED` no dice que peticion fue: se atribuye al alta mas antigua sin respuesta
  de este peer (las respuestas llegan en orden). Con 4 jugadores locales no queda indice local que pedir y el
  rechazo es local, sin enviar nada. En modo `CONNECTING` no se pide nada. Salir y mando desconectado =
  `REMOVE_PLAYER` del jugador de ese dispositivo; el dispositivo queda libre cuando el registro confirma la baja.
  No hay mensajes nuevos: la version de protocolo sigue en 4.
- Golpes: el PC del atacante detecta (hitbox contra los hurtbox de los demas, tambien los de los titeres) y
  emite una propuesta local por (atacante, `attack_seq`, victima) (4c). Desde 4d esa propuesta sale como
  peticion `HIT` y recorre los 4 pasos: ver "Golpe validado por el host (4d)" mas abajo. Los ids de ataque
  (1 = jab, 2 = golpe fuerte) estan en `ContentDB`.
- Desde 3c las altas (`ADD_PLAYER`) solo se atienden con la partida en LOBBY; fuera, `DENIED`. Las bajas
  (`REMOVE_PLAYER`), siempre. `DeviceJoin` solo atiende los botones de unirse y salir en el lobby (lo activa
  `Main` segun la fase); un mando que se desconecta pierde a su jugador en cualquier fase.

### Nombres y corona (4g)

Mensajes nuevos (**hay que subir `Protocol.VERSION` al integrar**: la tabla del registro cambia de formato):

| Mensaje | Bytes | Quien | Para que |
|---|---|---|---|
| Peticion `SET_NAME` = 71 | 1 + nombre | el dueno del jugador | (lobby) poner nombre a un jugador propio: player_id (u8) y el nombre en UTF-8 (el resto del mensaje; hasta 256 bytes antes de limpiar). Fuera del lobby o para un jugador ajeno: `DENIED` |
| Evento `CROWN` = 73 | 1 | host | quien lleva la corona: player_id (u8; 255 = nadie). Quien entra en el lobby lo recibe tambien, sin numerar |

Tabla del registro (`REGISTRY`): los 4 x 8 bytes de siempre y, **solo si algun jugador tiene nombre propio**, un
bloque de nombres detras: por cada player_id (0-3), longitud en bytes (u8, hasta 64) y el nombre en UTF-8. Sin
nombres la tabla sigue ocupando 32 bytes. El bloque tiene que cuadrar hasta el ultimo byte; si no, la tabla
entera se descarta.

Nombres (`PlayerNames`, `src/core/`): hasta 16 caracteres imprimibles. El host limpia lo que le llega (y quien
lee la tabla lo vuelve a limpiar, que da lo mismo): fuera caracteres de control y de formato invisible, los
saltos de linea, tabuladores y espacios raros cuentan como un espacio, sin espacios al principio ni al final ni
dos seguidos, y se corta a 16. Unos bytes que no son UTF-8 valido son "sin nombre" (se comprueba a mano, sin
dejar que el motor escriba errores). Sin nombre propio el jugador se llama "Jugador N" (N = player_id + 1); ese
texto no viaja, lo pone cada proceso.

Corona: `MatchState.crown_player_id`. El host la anuncia al entrar en MATCH_END (el ganador, o nadie si no lo
hubo) y cuando quien la lleva deja el registro (nadie). No se borra al volver al lobby; si al empezar o
terminar una sesion.

### Zonas de muerte, vidas y reaparicion (4f)

Las reglas (`MatchRules`, funciones puras en `src/core/`) las aplica `MatchReferee` (nodo `Main/MatchReferee`,
solo trabaja en el host y en la partida local) y el resultado vive en `MatchState`, igual en todos.

Mensajes nuevos (numeros a partir de 70; **hay que subir `Protocol.VERSION` al integrar**), todos por el canal
de eventos (fiable y ordenado):

| Mensaje | Bytes | Quien | Para que |
|---|---|---|---|
| Peticion `KO` = 70 | 10 | el PC que simula al jugador | "mi jugador ha salido de la zona de muerte": player_id (u8), vida (u8), donde estaba (f32 x, f32 y). Una vez por vida |
| Evento `KO` = 70 | 13 | host | KO decidido: victima (u8), su vida (u8), **vidas absolutas que le quedan** (u8), a quien se acredita (u8; 255 = nadie), causa (u8: 0 aviso, 1 el host lo vio fuera, 2 el host dejo de recibir datos) y donde fue (f32 x, f32 y) |
| Evento `MATCH_STOCKS` = 71 | 12 | host | estado entero de vidas y reloj: quien juega la ronda (u8, un bit por player_id), vidas iniciales (u8), vidas de cada player_id (4 x u8), limite de tiempo en s (u16; 0 = sin limite) y hora de red a la que se paro el reloj (u32; 0 = corre) |
| Evento `INVINCIBLE` = 72 | 6 | host | esa vida de ese jugador es invencible hasta una hora de red: player_id (u8), vida (u8), hora (u32) |

Orden de los eventos (lo ven igual todos los procesos):

- Empieza una ronda: `MATCH_STOCKS` (todos con sus vidas, reloj corriendo) -> `MATCH_PHASE` COUNTDOWN ->
  `SPAWN_PLAYER` de cada uno. `RoundFlow` emite `round_starting` justo antes de anunciar la cuenta atras y ahi
  reparte el arbitro.
- KO: `KO` (vidas absolutas) -> `DESPAWN_PLAYER`. Si le quedan vidas, 1.5 s despues: `SPAWN_PLAYER` (vida
  nueva, 0 %) -> `INVINCIBLE` (hasta dentro de 2 s).
- Fin por vidas: `MATCH_STOCKS` con el reloj parado en el instante del ultimo KO; 0.7 s despues, `MATCH_PHASE`
  ROUND_END con el ganador. Fin por tiempo: `MATCH_STOCKS` con el reloj parado en inicio + limite y, en el mismo
  tick, ROUND_END.
- Un jugador deja la partida a mitad: `REGISTRY` sin el -> `DESPAWN_PLAYER` -> (en el tick siguiente del
  host) `MATCH_STOCKS` sin su bit.

Validacion de la peticion `KO` en el host (lo que no vale se descarta en silencio y se cuenta,
`MatchReferee.Discard`): bytes mal formados (`MALFORMED`), fase distinta de PLAYING (`PHASE`), ronda ya decidida
(`DECIDED`), jugador que no es de quien lo envia (`NOT_OWNER`), jugador que no esta en juego -aviso repetido-
(`GONE`) u otra vida (`LIFE`).

Respaldo del host (`MatchRules.OUTSIDE_FALLBACK_MS` = 1000, `SILENCE_FALLBACK_MS` = 3000): si el propio host ve
a un jugador (su stickman o el titere) fuera de la zona 1 s seguido sin aviso, o no le llega ningun snapshot de
un jugador de otro PC en 3 s (contados desde el inicio de la ronda), decide el KO el.

El reloj no viaja: cada proceso lo saca de `MatchState.start_time_ms` (la misma hora de red en todos), su
reloj de red y el limite. La marca `INVINCIBLE` del snapshot (bit 6 del byte de marcas) la pone el dueno
mientras `MatchState.is_invincible(jugador)`; la escribe `RagdollRelay` al enviar, no `RagdollCodec.capture`.

### Golpe validado por el host (4d)

Todo en `CombatAuthority` (nodo `Main/CombatAuthority`), igual en local, en el host y en los clientes. El % de
dano vive en `MatchState` (en decimas de %, enteras: las sumas son exactas) y solo cambia al aplicar un evento
del host.

Mensajes nuevos (version 7), todos por el canal de eventos (fiable y ordenado):

| Mensaje | Bytes | Quien | Para que |
|---|---|---|---|
| `Request.HIT` (8) | atacante u8, vida del atacante u8, victima u8, vida de la victima u8, id de ataque u8, orientacion u8 (0 derecha, 1 izquierda), `attack_seq` u16, punto de impacto f32 x, f32 y = 16 B | PC del atacante -> host | paso 1: "mi ataque numero `attack_seq` ha tocado a este jugador" |
| `Event.HIT` (8) | numero de golpe u16, atacante u8 (255 = nadie), victima u8, vida de la victima u8, id de ataque u8, `attack_seq` u16, marcas u8 (b0 flinch, b1 el atacante miraba a la izquierda), dano u16 (decimas de %), aturdimiento u16 (ticks de fisica), velocidad de lanzamiento f32 x, f32 y, punto de impacto f32 x, f32 y = 29 B | host -> todos, numerado | paso 2: el golpe vale y estos son sus numeros. El % AUN NO cambia |
| `Request.HIT_RESULT` (9) | numero de golpe u16, resultado u8 = 3 B | PC que simula a la victima -> host | paso 3: que paso con ese golpe |
| `Event.HIT_COMMIT` (9) | numero de golpe u16, resultado u8, atacante u8 (255 = nadie), victima u8, vida de la victima u8, % de la victima u16 (decimas, ABSOLUTO) = 8 B | host -> todos, numerado | paso 4: resultado definitivo. Con `HIT`, el % de la victima pasa a ser ese |
| `Event.PLAYER_PERCENT` (10) | jugador u8, % u16 (decimas, absoluto) = 3 B | host -> todos, numerado | fija el % de un jugador fuera de un golpe (`MatchState.host_set_percent`; hoy solo lo usan las pruebas) |

Resultados (`Protocol.HitResult`): `HIT` 1, `PARRIED` 2, `REFLECTED` 3, `VOID` 4. Hoy el dueno de una victima
solo puede responder `HIT` o `VOID`; `PARRIED` y `REFLECTED` estan en el formato y en los codecs, pero el host
ignora una respuesta con ellos hasta que exista la defensa (Fase 5: se activa en
`CombatAuthority._is_result_enabled` y se decide en `CombatAuthority._decide`).

Los 4 pasos, tal como estan implementados:

1. **Propone el PC del atacante.** `Stickman.hit_proposed` llega en mitad de los avisos del motor de fisicas;
   `CombatAuthority` lo apunta y envia `HIT` en su `_physics_process` de ese mismo tick.
2. **Valida el host**, contra su estado de ese instante y en este orden; al primer fallo descarta la peticion
   **en silencio** (sin `DENIED`) y cuenta el motivo (`CombatAuthority.Discard`, `get_discard_count`,
   `describe_discards`):

   | Motivo | Cuando |
   |---|---|
   | `MALFORMED` | los bytes no son una peticion de golpe (tamano, jugador imposible, `attack_seq` 0, punto no finito) |
   | `PHASE` | la partida no esta en `PLAYING` |
   | `NOT_OWNER` | el atacante no es un jugador de quien envia |
   | `SELF` | atacante y victima son el mismo jugador |
   | `UNKNOWN_ATTACK` | `ContentDB` no conoce ese id de ataque |
   | `ATTACKER_LIFE` | el atacante no esta en juego o esta en otra vida |
   | `VICTIM_GONE` | la victima no esta en juego |
   | `VICTIM_LIFE` | la victima esta en otra vida |
   | `DUPLICATE_SEQ` | ese (atacante, `attack_seq`, victima) ya se acepto, o el `attack_seq` es anterior al ultimo aceptado de ese atacante |
   | `COOLDOWN` | es un ataque nuevo y desde el anterior aceptado de ese atacante ha pasado menos que el cooldown de aquel menos 100 ms (hora de red a la que le LLEGAN al host) |
   | `INVINCIBLE` | la victima es invencible ahora (`CombatAuthority.host_set_invincible_until`; nadie lo usa hasta 4f) |
   | `DISTANCE` | entre las caderas de atacante y victima, tal como las ve el host (stickman o titere), hay mas que el alcance del ataque + 250 px |

   Si vale: lo apunta (para los repetidos y el cooldown; un descarte no apunta nada, asi que una peticion
   falsa no "gasta" el numero de ataque siguiente), le da un numero de golpe (1-65535, da la vuelta) y calcula
   dano, lanzamiento y aturdimiento con `Knockback.resolve` y el % que tendra la victima con este golpe y con
   los que aun esperan respuesta. Difunde `Event.HIT`. Un mismo ataque puede golpear a varias victimas: cada
   una es un golpe distinto.
3. **Decide el PC que simula a la victima**, en su `_physics_process` siguiente (no dentro del reparto del
   evento): si la victima sigue en esa vida, **le aplica el lanzamiento y el aturdimiento en ese momento** y
   responde `HIT`; si no, responde `VOID` y no aplica nada.
4. **Confirma el host** al recibir la respuesta, o **a los 400 ms de red sin respuesta, dando `HIT`**
   (`RESULT_TIMEOUT_MS`; lo mira en cada tick de fisica). Si para entonces la victima ya no esta en la vida
   que recibio el golpe (desaparecio, reaparecio o su jugador se fue), el resultado es `VOID`. Difunde
   `Event.HIT_COMMIT` con el % absoluto: el que tenia mas el dano si es `HIT`, el que tenia si no. Una
   respuesta que no es del dueno de la victima, de un golpe ya cerrado o con un resultado que aun no existe no
   se atiende (`ignored_answers`).

**Cuando sale lanzada la victima, exactamente:** en el paso 3 (latencia: atacante -> host -> dueno de la
victima). Y el paso 4 lo cierra: si a un proceso le llega un `HIT_COMMIT` con `HIT` de un golpe a un jugador
suyo que NO habia aplicado (no respondio a tiempo, o respondio otra cosa y llego tarde), lo aplica entonces.
Con eso, para una vida que sigue en juego: confirmado como `HIT` = el % sube y la victima sale lanzada una
sola vez; `VOID` = ni % ni lanzamiento. El unico `VOID` con lanzamiento ya aplicado es el de una victima a la
que el host hizo desaparecer o reaparecer entre medias, y esa vida ya no existe en ningun proceso. El % en
pantalla va, eso si, una ida y vuelta por detras del lanzamiento.

**El %:** `MatchState.get_percent(jugador)` / `get_percent_tenths` y la senal `percent_changed`. Cambia solo
al aplicar `HIT_COMMIT` (con `HIT`), `PLAYER_PERCENT` o `SPAWN_PLAYER` (cada vida empieza en 0, en todos los
procesos, sin mensaje aparte), y al volver a `LOBBY` (todos a 0).

**Nada se hace dentro del reparto de un evento ni de los avisos del motor de fisicas** (la misma trampa que en
`RoundFlow`): propuestas y golpes recibidos se apuntan y se atienden en el `_physics_process` de
`CombatAuthority`. En local y en el host la respuesta del paso 3 llega al host dentro de la propia llamada,
asi que un golpe entre jugadores del mismo proceso recorre los 4 pasos en un solo tick.

Diferencias con el bloque "GOLPE" de la especificacion de abajo: los mensajes llevan tambien la vida del
atacante, el punto de impacto y la orientacion (en vez de `dir`), y `Event.HIT` el `attack_seq` (para que el
atacante sepa cual de sus ataques se acepto); el aturdimiento viaja en ticks, no en ms; atacante y victima
"no ALIVE" son hoy "no esta en juego"; el `hit_ack` del snapshot sigue a 0 (nadie lo necesita todavia: el
titere muestra el aturdimiento con su marca `HITSTUN`); no hay efectos locales inmediatos en el atacante
(hit-stop y chispas son de la Fase 5); y lo de "si la victima es del host se resuelve en el mismo frame" se
cumple en el tick de fisica en que llega la peticion.

Desde 4e el paso 3 distingue dos formas de aplicar el golpe, segun la marca `flinch` del evento `HIT`: un
flinch sacude a la victima en el sitio (`Stickman.apply_flinch`, con la orientacion del evento) y lo demas la
lanza (`Stickman.apply_knockback`, con la velocidad y el punto de impacto del evento). El formato no cambia y
la version de protocolo sigue en 7: los numeros los calcula el host y viajan en el evento, asi que afinar
`Knockback.LAUNCH_FACTOR` (3.6) o el tope del aturdimiento (1.2 s = 144 ticks) no afecta a los mensajes. Los
demas procesos ven el resultado en el titere, sin nada nuevo en el cable: la pose de siempre y la marca
`HITSTUN` del snapshot, que ahora llega tambien al titere (`StickmanPuppet.is_stunned()`).

Latencias medidas (`hit_pipeline`, de la propuesta en el PC del atacante al lanzamiento en el PC de la
victima, con el reloj de la maquina): 8-13 ms en 127.0.0.1 sin simulador; 112-145 ms con `--net-sim=50,10,3` y
el camino mas largo (cliente -> host -> otro cliente). El atacante ve reaccionar al titere de la victima
101-126 ms despues de su golpe en limpio (es el retraso de interpolacion) y 284-325 ms con esa mala red.

### Escudo y golpes bloqueados (pendiente de integrar: cambia el formato del snapshot)

**Hay que subir `Protocol.VERSION` al integrar esto** (en la copia de trabajo sigue en 7): un proceso con el
formato viejo enviaria el byte 7 a 0 y no entenderia la marca. No hay peticiones ni eventos nuevos.

Lo que cambia en el cable:

| Donde | Antes | Ahora |
|---|---|---|
| Snapshot, byte 4, bit 4 (`BLOCKING`) | siempre 0 | 1 mientras el escudo de ese jugador se ve (levantandose o levantado) |
| Snapshot, byte 7 | reservado, siempre 0 | direccion del escudo en 256 pasos: `round(angulo / TAU * 256) mod 256`, con el angulo de Godot (0 = derecha, 64 = abajo, 128 = izquierda, 192 = arriba). Solo cuenta con `BLOCKING`; sin escudo va a 0 |
| `Request.HIT_RESULT`, resultado | el host solo atendia `HIT` y `VOID` | tambien `PARRIED` (2) |
| `Event.HIT_COMMIT`, resultado | `HIT` o `VOID` | tambien `PARRIED`: el % que lleva es el que la victima ya tenia |

El snapshot sigue midiendo 74 bytes. Cabecera completa: 0 jugador, 1 vida, 2-3 hora (u16), 4 marcas, 5 contador
de teletransportes, 6 `hit_ack`, **7 direccion del escudo**, 8-73 los 11 segmentos. `RagdollCodec.pack_direction`
y `unpack_direction` hacen la cuenta (error maximo 0.7 grados). En el titere, marcas y direccion salen del
snapshot mas cercano a la hora mostrada (no se mezclan).

Esto sustituye al parrafo "Resultados" de la seccion de 4d: `REFLECTED` es ya el unico resultado que el host
ignora (llegara con los proyectiles).

Como se decide y se confirma un golpe bloqueado (los 4 pasos de 4d, sin mensajes nuevos):

1. Igual: el PC del atacante propone (`Request.HIT`).
2. Igual, con un motivo de descarte mas, el ultimo que se mira: `PARRY_LOCKOUT`, si a ese atacante el host le
   confirmo un golpe bloqueado hace menos de 500 ms (hora de red del host). Se cuenta como los demas
   (`CombatAuthority.get_discard_count`); como ellos, es silencioso.
3. El PC que simula a la victima decide en su tick de fisica, con lo que ve EN ESE MOMENTO: si la victima tiene
   el escudo protegiendo (`Stickman.is_shield_up()`: pasados los 2 ticks de levantarlo y sin estar aturdida) y
   el atacante esta dentro del arco que cubre (el angulo entre la direccion del escudo y la que va de la
   cadera de la victima a la cadera del atacante, tal como lo ve ese PC -stickman o titere-, es <= 100 grados),
   no le aplica nada y responde `PARRIED`. Si no hay atacante en juego se usa el punto de impacto del evento.
   En otro caso, como antes: aplica y responde `HIT`.
4. El host confirma lo que diga el dueno: con `PARRIED` el % no cambia y apunta el castigo del atacante (hora
   de red + 500 ms). Si el dueno no responde en 400 ms manda el plazo de siempre (`HIT`), y el dueno aplica el
   golpe al llegarle esa confirmacion aunque el lo hubiera bloqueado.

Castigo al atacante (0.5 s sin empezar otro ataque): cada proceso, al recibir un `HIT_COMMIT` con `PARRIED`
cuyo atacante es un stickman suyo, le pone 60 ticks sin poder empezar un ataque (`Stickman.lock_attack`; el
ataque en curso termina). El atacante de verdad nunca tropieza con el descarte del host: su castigo empieza
cuando le llega la confirmacion, que es despues de que el host la emitiera, asi que su siguiente golpe llega al
host pasados los 500 ms. El descarte del host es para quien no se lo aplique.

Con latencia, el atacante puede ver entrar un golpe que queda bloqueado (su rival levanto el escudo y a el aun
no le habia llegado) y ver dar en el escudo un golpe que entra (el rival ya lo habia bajado). Es lo que pide el
plan 5.6: la defensa se decide en la pantalla del que se defiende. Medido (`shield`): el titere ensena el
escudo 96-121 ms despues de que su dueno lo levante o lo baje en 127.0.0.1 (el retraso de interpolacion, 100 ms,
mas hasta un intervalo de envio) y 93-126 ms con `--net-sim=50,10,3`.

### Fases de partida y carga de nivel (3c)

Tres piezas: `MatchState` (autoload, datos replicados sin reglas), `RoundFlow` (nodo de `Main`, la unica maquina
de fases, solo trabaja en el host y en la partida local) y `LevelLoader` (nodo de `Main`, pone y quita el nivel).

Mensajes nuevos (version 5):

| Mensaje | Bytes | Quien | Para que |
|---|---|---|---|
| `Event.MATCH_PHASE` | fase u8, ronda u8, nivel u8 (255 = ninguno), ganador u8 (255 = nadie), hora de inicio u32 (ms de red) = 8 B | host -> todos, numerado | el estado entero de la partida en cada cambio (valores absolutos) |
| `Request.LEVEL_LOADED` | ronda u8, nivel u8 | cada peer -> host | "ya tengo cargado el nivel de esta ronda". No lleva jugador: lo envia cada proceso, tenga jugadores o no |
| `Event.GOODBYE` | motivo u8 (`Protocol.Goodbye`: 1 `MATCH_IN_PROGRESS`, 2 `LOAD_TIMEOUT`) | host -> un peer, sin numerar | el host no admite a ese peer o lo echa; quien lo recibe cierra su sesion con ese motivo |

Un solo evento (`MATCH_PHASE`) sustituye a `EV_LOAD_LEVEL`, `EV_ROUND_START`, `EV_ROUND_END`, `EV_MATCH_END` y
`EV_RETURN_LOBBY` de la especificacion de abajo: cada uno era "la fase X con sus datos".

Fases (`MatchState.Phase`, en este orden en el byte): `LOBBY` 0, `LOADING` 1, `COUNTDOWN` 2, `PLAYING` 3,
`ROUND_END` 4, `MATCH_END` 5.

| Transicion | Quien | Que ocurre |
|---|---|---|
| `LOBBY -> LOADING` | host: `RoundFlow.host_start_match(nivel)` | exige estar en LOBBY, que el nivel exista y `min_players` jugadores (2; bajarlo a 1 es solo para pruebas). Anuncia `LOADING`, ronda 1 |
| al aplicar `LOADING` | cada proceso | `SpawnManager` vacia el mundo, `LevelLoader` instancia el nivel bajo `World/LevelSlot` (siempre con nombre `Level`) y envia `LEVEL_LOADED{ronda, nivel}`; la entrada queda bloqueada (`InputRouter.frozen`) |
| `LOADING -> COUNTDOWN` | host | cuando avisaron todos los peers aceptados (el propio host incluido), o a los 10 s (`LOAD_TIMEOUT_MS`): a quien falte se le echa con `NetManager.host_kick_peer(peer, LOAD_TIMEOUT)` y la ronda sigue con el resto. Anuncia `COUNTDOWN` con `hora de inicio = now_ms() + 3000` y despues hace aparecer a cada jugador (`SPAWN_PLAYER`) en el punto de aparicion mas alejado de los demas |
| `COUNTDOWN -> PLAYING` | cada proceso, sin evento | `MatchState` lo comprueba en cada tick de fisica: cuando `NetManager.now_ms() >= hora de inicio` (y el reloj esta sincronizado) pasa a `PLAYING` y `Main` desbloquea la entrada |
| `PLAYING -> ROUND_END` | host: `RoundFlow.host_end_round(ganador o -1)` | anuncia `ROUND_END` con el ganador. Los jugadores siguen en el nivel |
| `ROUND_END -> LOADING` o `MATCH_END` | host, a los `round_end_ms` (3000) | si la ronda era la ultima (`rounds_per_match`, 1 por defecto), `MATCH_END` con el ganador de esa ronda; si no, `LOADING` de la ronda siguiente (los niveles rotan por orden) |
| cualquiera `-> MATCH_END` | host: `RoundFlow.host_end_match(ganador o -1)` | cierra la partida ya, queden las rondas que queden |
| `MATCH_END -> LOBBY` | host, a los `match_end_ms` (3000) | anuncia `LOBBY` (ronda 0, sin nivel). Cada proceso vacia el mundo y quita el nivel |

Reglas:

- **Todos, el host incluido, cambian `MatchState` solo al aplicar el evento.** Las dos excepciones no las decide
  nadie: el paso a `PLAYING` (cada proceso con su reloj) y la vuelta a `LOBBY` de cada proceso al empezar o
  terminar una sesion de red.
- **`RoundFlow` nunca cambia de fase dentro del reparto de un evento**: lo hace desde su `_physics_process` o
  desde una llamada de fuera. Si no, un evento emitido a mitad del reparto de otro llegaria a algunos nodos
  antes que el primero (la peticion `LEVEL_LOADED` del propio host se atiende dentro del evento `LOADING`: se
  apunta, y la fase cambia en el tick siguiente).
- El aviso `LEVEL_LOADED` solo cuenta si habla de la ronda y el nivel que se estan cargando; otro se ignora
  (`RoundFlow.get_ignored_report_count()`), sin `DENIED`.
- **Nadie entra a mitad.** Mientras la fase no es `LOBBY`, `RoundFlow` (host) pone
  `NetManager.set_join_refusal(MATCH_IN_PROGRESS)`: al saludo (`HELLO`) de un peer nuevo con la version correcta
  se responde con `GOODBYE` en vez de `WELCOME`, no se le acepta, y ese cliente termina su sesion con el motivo
  `match_in_progress` (medido: 33-41 ms en localhost). Si no se va, se le corta a los 3 s como a cualquiera que
  no salude bien. Con otra version sigue recibiendo `WELCOME` para poder decir "otra version". El registro
  rechaza ademas las altas fuera del lobby. **No se usa `refuse_new_connections` del transporte** (como decia la
  especificacion): con el, el cliente solo veria "no se pudo conectar", sin motivo.
- **Echar a un peer** (`host_kick_peer`): se le envia `GOODBYE`, deja de contar en el acto (`peer_left`: el
  registro quita a sus jugadores) y, si en 1 s no se ha ido por su cuenta, se corta su conexion. Se despide en
  vez de cortar porque `disconnect_peer` puede tirar lo que aun no ha salido, y el motivo no llegaria.
- Motivos de fin de sesion nuevos en `NetManager.session_ended`: `match_in_progress`, `load_timeout` y `kicked`
  (despedida con un motivo que esta version no conoce).
- **Vidas entre rondas:** al cargar una ronda y al volver al lobby cada proceso vacia el mundo por su cuenta
  (sin un `DESPAWN_PLAYER` por jugador), pero la cuenta de vidas de cada jugador sigue (`P0_L0` en la primera
  ronda, `P0_L1` en la segunda...): un snapshot atrasado de la ronda anterior no puede pasar por uno de la nueva.
  Solo vuelve a 0 al terminar la sesion.
- **Reaparecer** (`RESPAWN`) solo se concede en `PLAYING`. Quien detecta la caida es el dueno, solo en `PLAYING`.
- Si un cliente se va a mitad, sus jugadores desaparecen (registro y `DESPAWN_PLAYER`, como en 2f), el host deja
  de esperarle en `LOADING` y la partida sigue. Si no queda ningun jugador, el host vuelve a `LOBBY`. Si se va
  el host, cada cliente termina la sesion, vuelve a `LOBBY` en local y se queda sin mundo (2f); desde 3d,
  ademas, en el menu.
- Un peer nuevo recibe, ademas del registro, el `MATCH_PHASE` actual solo para el (siempre sera `LOBBY`).
- **La carga no bloquea:** los niveles estan precargados con el script (`preload`), asi que cargar es instanciar
  (medido: 0.6-0.8 ms el nivel de prueba). `LevelLoader.get_last_load_ms()` lo mide y el escenario `match_flow`
  falla si pasa de 500 ms. Un proceso parado mas de 4 s perderia la sesion (ADR-006).
- Lo que no hay todavia: condiciones de victoria, vidas y tiempo de ronda (`t_end_ms`): los pondra la Fase 4
  llamando a `host_end_round` / `host_end_match`. Los jugadores de un cliente que se desconecta a mitad no
  "quedan eliminados con vidas a 0" (no hay vidas): simplemente salen.

Reloj en las corridas de un proceso: con `--tick-clock` (lo pasa `tools\run_scene.ps1` cuando corre con
`--fixed-fps`) el reloj de referencia de `NetManager` cuenta ticks de fisica en vez de tiempo real, porque en esas
corridas el juego va mas deprisa que el reloj de la maquina: 3 s de cuenta atras son siempre 360 ticks. En red y
con ventana no se usa.

### Lobby (3d)

Mensajes nuevos (version 6), los dos del canal de eventos y solo validos con la partida en `LOBBY`:

| Mensaje | Bytes | Que hace el host |
|---|---|---|
| `Request.SET_COLOR` | player_id u8, color u8 (0-3) | si el jugador es de quien lo pide y **ningun otro jugador tiene ese color**, lo cambia y difunde `REGISTRY`; si no, `DENIED` y no cambia nada |
| `Request.SET_READY` | player_id u8, listo u8 (0 o 1) | si el jugador es de quien lo pide, lo marca y difunde `REGISTRY`; si no, `DENIED` |

- **Colores unicos, dos reglas distintas.** Al entrar (`ADD_PLAYER`) el host da el color pedido si esta libre y,
  si no, el siguiente libre (como en 2c). Al cambiar (`SET_COLOR`) se pide un color concreto y, **si esta
  cogido, se rechaza** (no se da "el siguiente"): quien elige el siguiente libre es quien pide
  (`PlayerRegistry.get_next_free_color(jugador, sentido)`, que es lo que hace el lobby con izquierda y derecha).
  Si dos piden a la vez el mismo, gana el primero que llega al host y el otro recibe `DENIED` y se queda como
  estaba. Con los 4 colores cogidos no hay a cual cambiar. Pedir el color que ya se tiene vale y no difunde nada.
- **"Listo"** nace en falso al entrar, lo cambia solo el dueno, y el host lo pone a falso a todos al volver al
  lobby (`PlayerRegistry.host_clear_ready()`, justo despues de anunciar `LOBBY`). Durante la partida se queda
  como estaba (todos listos).
- **Empezar** no es un mensaje: lo hace el host en local (`RoundFlow.host_start_match`), que ahora exige ademas
  que todos los jugadores esten listos (`REFUSED_NOT_READY`). Un cliente que pulsa "empezar" solo ve un aviso.
- **Botones** (`DeviceJoin`, solo con la fase en `LOBBY` y una sesion abierta): el boton de unirse de un
  dispositivo sin jugador pide el alta; el de uno con jugador alterna `SET_READY`; izquierda o derecha (el
  empujon, no el mantenerlo) pide `SET_COLOR` con el siguiente libre; el de salir de uno con jugador pide la
  baja y el de uno sin jugador es "volver al menu" (`back_pressed`); F5 o la Y de un mando es "empezar"
  (`start_pressed`). Nada de esto lleva `peer_id` ni dispositivo: solo `player_id`.
- **Sesion y pantallas** (`Main`): sin sesion se ve el menu; con sesion y fase `LOBBY`, el lobby; con sesion y
  otra fase, la partida. "Volver" es `NetManager.leave()` (el host deja de existir para sus clientes, que
  terminan con `host_closed`; un cliente que se va deja libres sus huecos en el host, como cualquier
  desconexion). Cuando una sesion termina por lo que sea, `Main` vuelve al menu, y si no fue este proceso quien
  salio el menu muestra el motivo (`host_closed`, `connect_failed`, `version_mismatch`, `match_in_progress`,
  `load_timeout`, `kicked`). Ya no se sigue en una partida local por cuenta propia (era lo de 2f y 3c).
- La IP y el puerto del menu salen de `--join` y `--port` si se pasaron; "Crear partida" escucha en `--bind`
  (por defecto `127.0.0.1`).
- `--quick[=N]` (desde 3c) ademas marca listo al jugador de teclado de cada proceso; el anfitrion empieza cuando
  hay N jugadores y todos estan listos.

### Sala de entrada jugable (copia `arena`, puesta sobre `main` 2492a21; `Protocol.VERSION = 11`)

Con el vestibulo jugable (`ArenaLobby`), la fase `LOBBY` deja de ser "sin jugadores en el mundo": la sala es un
sitio replicado igual que un nivel. Hay un evento nuevo y cambian reglas que deben coincidir en todos
(apariciones y golpes en `LOBBY`), asi que la version sube de 10 (reglas de partida) a **11**: un proceso con
la 10 no espera stickmen ni golpes en el lobby.

| Mensaje | Bytes | Que significa |
|---|---|---|
| `Event.LOBBY_KO = 100` | player_id u8, vida u8, x f32, y f32 (el formato de `SPAWN_PLAYER`) | el host da por eliminado a ese jugador de la sala, que estaba en ese punto. Es solo el aviso (estallido y sonido en todos los procesos) |

- **Apariciones en `LOBBY`.** En su tick, el host hace aparecer (`SPAWN_PLAYER`) a todo jugador del registro que
  no este en el mundo: arriba de la sala, para que caiga dentro. Quien entra despues recibe las apariciones que
  ya habia (como siempre) y, de `ArenaLobby`, un `PLAYER_PERCENT` por cada jugador con dano. Al pasar a `LOADING`
  y al volver a `LOBBY` el mundo se vacia en cada proceso, como antes, y el host vuelve a poblar la sala.
- **Golpes en `LOBBY`.** El host acepta peticiones `HIT` tambien en `LOBBY` si `CombatAuthority.lobby_hits_enabled`
  (lo enciende la sala). Mismos 4 pasos, mismos descartes, mismo `HIT_COMMIT` con el % absoluto.
- **Eliminar para empezar.** Con 2 jugadores o mas, cuando el % de uno llega a `ArenaLobby.elimination_percent`
  (50), el host difunde `LOBBY_KO`, despues `DESPAWN_PLAYER` de ese jugador y, `START_DELAY_MS` (500 ms de red)
  mas tarde, empieza la partida como siempre (`MATCH_PHASE` con `LOADING`). Lo decide el host con el % que el
  lleva: **no hay peticion de cliente** que elimine a nadie ni que empiece la partida. Mientras hay una
  eliminacion en marcha no se hace otra. Si a la hora de empezar ya no se puede (queda un jugador), el eliminado
  vuelve a aparecer y no pasa nada mas.
- **"Listo"** no se usa en la sala: `RoundFlow.require_ready` esta apagado y `SET_READY` no lo envia nadie.
- **Cajas.** No tienen mensajes propios: la de nivel envia `LOBBY_OPTIONS` (solo vale la del host) y la de color
  `SET_COLOR` con el siguiente libre. El host, al ver que un jugador de la sala cambia de color, lo hace
  reaparecer donde estaba y le devuelve su % con `PLAYER_PERCENT`.
- **Mezclas.** Lo que decide que haya sala es el host (el que hace aparecer a los jugadores). Un cliente con el
  lobby de paneles (`--classic-menu`) en la sala de un host veria stickmen sin sala: es una combinacion solo de
  desarrollo y no se ha probado.

### Buscar partidas en la red local (copia `arena`; no es parte del protocolo del juego)

`LanDiscovery` (`src/net/lan_discovery.gd`) no usa los 6 RPC ni pasa por `NetManager`: son paquetes UDP sueltos
que solo sirven para saber a que direccion conectarse. Por eso no tienen numero de mensaje ni cuentan para
`Protocol.VERSION`; llevan la version para que quien busca no ofrezca una partida incompatible.

| Campo | Bytes | |
|---|---|---|
| identificador | 6 | `SBLAN1` (ASCII). Otro valor: no es una baliza |
| version | u16 | `NetManager.protocol_version` de quien hostea |
| puerto | u16 | el de la partida (no el de las balizas) |
| jugadores, maximo | u8, u8 | huecos ocupados y totales |
| banderas | u8 | bit 0: la partida esta en el lobby |
| nombre | u8 + hasta 24 | longitud y nombre del PC en UTF-8 |

- **Puerto de las balizas:** el de la partida + 1 (24566/UDP). Una baliza por segundo mientras la partida esta
  en el lobby y con hueco (lo decide `ArenaLobby`); fuera de eso, ninguna.
- **Destinos:** 255.255.255.255, la x.y.z.255 de cada direccion privada de este PC y 127.0.0.1. Si la partida
  solo escucha en 127.0.0.1, o con `--lan-loopback` / `--scenario`, solo 127.0.0.1.
- **Quien busca** escucha en ese puerto (en todas las interfaces; con `--lan-loopback` / `--scenario`, solo en
  127.0.0.1), descarta lo que no sea una baliza bien formada y se une a la primera con su misma version, en el
  lobby y con hueco, a la direccion de la que llego el paquete y al puerto que dice. Lo demas es un `join`
  normal: saludo de version, registro, y si entretanto la partida empezo o se lleno, la despedida de siempre.
- Nada de esto es de fiar (cualquiera en la red puede enviar balizas): solo decide a quien se le pide entrar.
- **Preguntas (2026-10-17).** Quien busca, ademas de escuchar, pregunta una vez por segundo: `SBASK1` (6 bytes,
  ASCII) + su version (u16) = 8 B, enviada desde su puerto de balizas (24566) al puerto de preguntas de la partida
  (el de la partida + 2: 24567/UDP). Destinos: los de las balizas y, uno a uno, cada x.y.z.1-254 de la red /24 de
  cada direccion privada de una tarjeta de verdad de este PC (no WSL/Hyper-V, Docker, VirtualBox, VMware, VPN/TAP:
  `LanDiscovery.VIRTUAL_ADAPTER_HINTS`); con `--lan-loopback` / `--scenario`, solo 127.0.0.1. Quien anuncia escucha
  en 24567 mientras anuncia (en 127.0.0.1 si la partida solo escucha ahi) y contesta a cada pregunta bien formada
  con su baliza, solo a la direccion y el puerto de quien pregunto. Motivo: con el anfitrion por cable y quien
  busca por Wi-Fi, las difusiones no llegaban (unirse por IP si); una pregunta y su respuesta directas pasan como
  la conexion de la partida. Siguen sin contar para `Protocol.VERSION` (20): la baliza ya lleva la version. Una
  build sin preguntas sigue anunciando y encontrando por difusion como antes.
- **IP que se ensena al hostear (2026-10-17):** la de la tarjeta de verdad (`LanDiscovery.pick_lan_address`, con
  `IP.get_local_interfaces()`): antes era la primera privada que daba Windows, y con WSL era la 172.20.x del
  vEthernet, a la que no llega ningun otro PC.

### Desconexiones y partida manual (2f)

Mensaje nuevo (version 4): `Protocol.Request.RESPAWN` = player_id u8 + vida actual u8 (mismo formato que
`REMOVE_PLAYER`). Lo envia el dueno de un jugador cuando se sale de la zona de muerte (o con la tecla R de prueba):
`SpawnManager.request_respawn(pid)`, una sola vez por vida. El host (`SpawnManager._on_request`) lo acepta solo si el
jugador es de quien lo pide, esta en juego y la vida es la actual; entonces emite `respawn_requested(pid)` y quien
lleva las reglas (hoy `Main`) lo hace reaparecer con `host_spawn_player` en el punto de aparicion mas alejado de los
demas. Si no, responde `DENIED` al remitente y lo cuenta (`get_rejected_respawn_count()`), sin `push_error`.
En local es el mismo camino (remitente 1, en el acto). Cuando exista el KO (Fase 4) lo sustituye `REQ_KO`.

Caida brusca de un proceso (sin despedida):

- **Vigilante de silencio** (`SilenceWatch`, en `NetManager`): quien lleva 4 s sin enviar NADA (peticion, evento,
  estado, ping o pong; se cuenta al llegar, antes del simulador de mala red) se da por caido. Siempre hay trafico:
  cada cliente envia un ping cada 0.5 s y el host responde.
  - Host: expulsa a ese cliente (`disconnect_peer`) y emite `peer_left` en el acto; cuando el transporte confirme
    la desconexion ya no pasa nada. Lo demas es el camino de siempre: `PlayerRegistry.host_remove_peer` difunde el
    registro sin sus jugadores y `SpawnManager` difunde su desaparicion. El host sigue hosteando.
  - Cliente: `leave(host_closed)`. **`host_closed` vale para "el host cerro" y para "el host dejo de responder"**:
    Godot no los distingue y el juego tampoco. Al terminar la sesion `PlayerRegistry` vacia la tabla y
    `SpawnManager` vacia el mundo (ya lo hacian), y queda `OfflineMultiplayerPeer`.
  - El silencio se acumula con el tiempo que este proceso ha estado funcionando (un frame propio de mas de 100 ms
    cuenta 100 ms): si quien se quedo parado es uno mismo, no expulsa a nadie al volver.
- **Por que no basta el transporte:** con los ajustes de ENet (limite 32, 3000-8000 ms) la deteccion medida en
  localhost fue de 5.4-5.9 s, y por como reintenta ENet (63 x su tiempo de reenvio, que depende del ping) puede ir
  de 3 a mas de 6.5 s (esto ultimo sale de leer como reintenta ENet, no de una medida). El plan pide <= 6 s.
  Ver ADR-006. Los ajustes de ENet no se tocaron: sigue siendo el respaldo.
- **Tope de conexion:** un cliente que a los 8 s de `join()` aun no ha sido aceptado termina con `connect_failed`
  (`NetManager.CONNECT_TIMEOUT_MS`). ENet tarda mas de 10 s en rendirse si nadie escucha en esa direccion.
- Los clientes no actuan sobre la caida de otro cliente: esperan los eventos del host (registro y desaparicion).
- Sigue sin hacerse (de la especificacion de abajo): el icono de conexion a los 2 s sin estado de un jugador, y
  soltar su arma o cerrar la ronda al caer (no hay armas ni rondas todavia).

Partida manual (`Main`, sin `--scenario`): `--host [--port=N] [--bind=IP]` hostea (por defecto en `127.0.0.1`;
`--bind=*` para todas las interfaces), `--join=IP [--port=N]` se une, sin argumentos es local. Puerto por defecto
`Protocol.DEFAULT_PORT` (24565). Desde 3c `--host` y `--join` dejan el juego en el LOBBY: los jugadores entran
pulsando su boton de unirse y el anfitrion empieza la partida (ver "Fases de partida"). Desde 3d, sin
argumentos se abre el menu (ver "Lobby (3d)"). Con `--quick[=N]` el teclado KB1 de cada proceso entra solo y
se marca listo, y el anfitrion (o la sesion local) empieza la primera partida en cuanto hay N jugadores (por
defecto 1 en local y 2 hosteando). Si la sesion termina sin que este proceso lo pidiera (`host_closed`,
`connect_failed`, `version_mismatch`, `match_in_progress`, `load_timeout`), `Main` vuelve al menu y muestra
el motivo. `play.cmd`, `host.cmd` y `join.cmd [IP]` lanzan esos modos y pasan el resto de argumentos
(`--net-sim=50,10,3`, `--port=...`, `--quick`).

### Retraso de interpolacion adaptativo (2e3)

Cada `PuppetDriver` tiene su `InterpDelay`. No cambia ningun mensaje: todo se calcula en quien recibe.

- **Edad** de un snapshot = hora de red de este proceso al llegar - hora de red del snapshot. Con `50,10,3` mide
  45-65 ms en un tramo (host <-> cliente) y 100-130 ms en dos (cliente -> host -> cliente).
- **Retraso pedido** = edad alta + 40 ms, entre 100 ms y 300 ms. La edad alta es la segunda mayor de los ultimos
  2 s (la mayor se descarta: un snapshot aislado que llega tardisimo no cuenta). Los 40 ms son un intervalo de
  envio (33 ms: el snapshot actual tiene que durar hasta que llegue el siguiente) mas 7 ms de holgura.
- **Cambio suave:** el retraso aplicado sigue al pedido subiendo como mucho 40 ms por segundo y bajando como mucho
  10 ms por segundo, en tiempo real (el titere se ve un 4 % mas lento o un 1 % mas rapido mientras cambia). La hora
  mostrada nunca retrocede: si el retraso sube mas deprisa de lo que avanza el reloj, el titere espera.
- **Arranque:** con los 10 primeros snapshots de un titere (0.33 s) el retraso salta directo hacia arriba, usando
  la edad mayor. El titere acaba de aparecer y no hay movimiento que estropear.
- Sin snapshots nuevos (el dueno dejo de enviar) el retraso se queda donde estaba.
- En una red local las edades son de 5-25 ms: el pedido no pasa de 65 ms y el retraso se queda en el minimo de
  100 ms, igual que en 2e1.
- F3 muestra el retraso de cada titere (`retraso 175 ms`).
- Limite conocido: un snapshot perdido sigue dejando un hueco (hasta 27 ms sin datos): el margen cubre el
  intervalo de envio, no una perdida completa. Cubrirla costaria 33 ms mas de retraso para todos.

### Simulador de mala red (2e2)

`--net-sim=<lag_ms>,<jitter_ms>,<perdida_%>` (y opcional `--net-sim-seed=<n>`, por defecto 1) en cualquier proceso:
partida normal o escenario, host o cliente. Sin el argumento no cambia nada: los mensajes se procesan en el mismo
instante en que llegan, como antes. No cambia el formato de ningun mensaje.

- Se aplica al RECIBIR, y solo a lo que llega de otro peer: peticiones, eventos, estado y ping/pong. Lo local
  (partida sin red, peticiones y eventos del propio host) nunca se retrasa.
- Cada mensaje espera `lag +/- jitter` ms (entero al azar, nunca menos de 0) en una cola y `NetManager._process`
  lo entrega cuando llega su hora: el retraso real es el pedido mas hasta un frame.
- Como cada proceso retrasa lo que recibe, con el mismo ajuste en host y cliente el ping mide 2 x lag mas un
  frame (`50,10,3` -> 100-108 ms).
- Fiable (peticiones y eventos): nunca se pierde y conserva el orden de cada remitente; si a un mensaje le toca
  menos retraso que al anterior, espera a que salga el anterior.
- No fiable ordenado (estado): se pierde con la probabilidad pedida y nunca se entrega antes que el anterior del
  mismo remitente (sale a la vez, detras). ENet tiraria el atrasado; aqui se conserva para que la perdida sea
  exactamente la pedida. Con jitter menor que el intervalo de envio (33 ms) no hay diferencia.
- No fiable (ping/pong): se pierde con la probabilidad pedida y puede llegar desordenado.
- El azar sale de un generador con semilla por tipo de entrega: el enesimo mensaje de cada tipo corre siempre la
  misma suerte. Host y cliente usan semillas distintas (semilla + modo).
- Al empezar o cerrar una sesion, y cuando un peer se desconecta, se tira lo que hubiera en cola.
- Limites: trabaja por mensaje, no por datagrama (dos mensajes enviados en el mismo tick corren suertes
  distintas), y no simula la desconexion con retraso. Lag y jitter admiten hasta 1000 ms cada uno.
- F3 en la partida local muestra modo, ping, subida, ajuste del simulador (con mensajes en cola y perdidos) y, por
  cada titere, su estado, su retraso de interpolacion, el % de frames sin datos y los snapshots aplicados.

> Especificacion de partida escrita antes de implementar (sub-fase 2a en adelante). Se actualiza en el mismo commit que cambie el protocolo.
> Correcciones respecto a los bloques de abajo, segun `docs/PLAN.md`:
> - El arbol de escena es `Main/World/{LevelSlot, Players, Entities, Fx}` (no `game.tscn` con `World/Weapons` y `World/Projectiles`).
> - Las capas de colision son las de `docs/PLAN.md` seccion 5.2.
> - El script del par de pruebas escribe en `.out\`, no en `logs\`.

### Habilidades de color (Fase 7; `Protocol.VERSION` = 12)

**Con esto `Protocol.VERSION` pasa de 11 a 12** (subido al poner la copia de trabajo `abilities` encima de
la sala de entrada, `faff515`; los cuatro commits de las habilidades no lo tocan, lo sube el quinto):
hay dos mensajes nuevos, las opciones del lobby pasan de 1 a 2 bytes y el contador de teletransportes del
snapshot (byte 5) empieza a usarse.

Con las reglas de partida no viaja nada mas: un golpe de habilidad contra un jugador invencible lo descarta el
host como cualquier otro (`INVINCIBLE`; la puerta de las habilidades se mira antes, asi que un golpe de
habilidad sin uso aceptado sigue contando como `ABILITY_UNUSED`), y la vida nueva de quien reaparece llega
con `SPAWN_PLAYER`, que es lo que deja su habilidad lista en todos los procesos.

Numeros reservados (los de habilidades empiezan en 90): `Request.ABILITY = 90`, `Event.ABILITY = 90`,
`Event.ABILITY_DENIED = 91`. Ids de habilidad (`Ability.Id`, un byte): 1 embestida, 2 blink, 3 pisoton, 4 onda.
Ids de ataque de las habilidades (`ContentDB`, del 20 en adelante; del 3 al 19 quedan para las armas): 20
embestida, 21 pisoton, 22 onda de choque.

Uso de una habilidad (`AbilityMessage`, 26 bytes; la peticion y el evento llevan lo mismo):

| Offset | Campo |
|---|---|
| 0 | `player_id` (u8) |
| 1 | vida del jugador (u8) |
| 2 | id de la habilidad (u8) |
| 3 | tiempo (u8): 0 `START` (la pulsacion), 1 `IMPACT` (segundo tiempo de las que lo tienen) |
| 4-5 | numero de uso de ese jugador en esa vida (u16, 1-65535; el segundo tiempo repite el del uso) |
| 6-9 | hora de red del uso en ms (u32). En la peticion, la del dueno; en el evento, la que el host da por buena |
| 10-17 | origen (f32 x, f32 y): la cadera del jugador al usarla (en `IMPACT`, el punto de impacto) |
| 18-25 | vector (f32 x, f32 y): direccion unitaria (embestida) o desplazamiento en px (blink) |

Rechazo (`Event.ABILITY_DENIED`, 11 bytes, sin numerar y solo para quien pidio): jugador (u8), habilidad (u8),
tiempo (u8), motivo (u8, `AbilityAuthority.Denial`), numero de uso (u16), marcas (u8: b0 = el host tiene un uso
aceptado de ese jugador en esa vida) y la hora de red de ese ultimo uso aceptado (u32; 0 sin la marca). Un
mensaje que no se entiende se responde con el `DENIED` generico (tipo de peticion 90).

Opciones del lobby (`LOBBY_OPTIONS = 40`, peticion y evento): **5 bytes** desde el catalogo de mapas (antes 2; ver
"Mapas por temas y rotacion"): nivel (u8; 255 = automatico), marcas (u8: b0 = sin habilidades), lista de mapas
(u8) y temas excluidos (u16). Un mensaje de otro tamano o con una marca desconocida no vale.

Reparto (plan 5.6, "habilidad de movimiento"):

1. El PC del dueno la dispara en el tick de la pulsacion (`AbilityController`), sin esperar a nadie, y envia
   `Request.ABILITY` con su hora de red. Antes mira lo que puede mirar el: opcion del lobby y fase
   (`PLAYING`), que no este aturdido, su cooldown local y lo que diga la habilidad (el pisoton en el suelo no
   sale). Si algo falla no hay uso, no se envia nada y el cooldown no empieza.
2. El host (`AbilityAuthority`) comprueba, en este orden: mensaje bien formado (`MALFORMED`), habilidades
   encendidas (`DISABLED`), fase `PLAYING` (`PHASE`), que el jugador sea de quien envia (`NOT_OWNER`), que
   hable de su vida actual (`LIFE`), que esa sea la habilidad de su color (`WRONG_ABILITY`) y el cooldown
   (`COOLDOWN`). Un `IMPACT` vale una sola vez, con el mismo numero que su uso aceptado y dentro del plazo de
   la habilidad (`NO_START`).
3. Si vale, difunde `Event.ABILITY` (numerado, a todos): cada proceso apunta el uso (cooldown de ese jugador)
   y ensena el efecto; el dueno, que ya lo enseno al pulsar, no lo repite y pone su cooldown a contar desde la
   hora del evento. Si no vale, lo cuenta y responde `ABILITY_DENIED` solo a quien pidio: el dueno deja su
   cooldown como lo lleva el host. Nadie mas se entera.

Cooldown (`AbilityLedger`). La hora de un uso la dice el dueno: asi el cooldown se mide entre dos pulsaciones
del mismo reloj y no depende de lo que tarde cada mensaje (con latencia, quien juega bien nunca es
rechazado: medido, 10 usos seguidos con el cooldown justo y `--net-sim=50,10,3`, 0 rechazos). El host solo
acota esa hora a `[su hora - 400 ms, su hora + 100 ms]` y exige `hora - hora del ultimo aceptado >= cooldown -
50 ms`. Mintiendo con la hora se rascan como mucho 550 ms por uso. Cada vida empieza con la habilidad lista
(lo apuntado solo vale para la vida en la que se apunto), y al cargar una ronda o volver al lobby se olvida
todo.

Lo que el host NO hace: validar ni deshacer el movimiento (cada PC mueve a sus jugadores). A un uso que no
acepta le niega lo que depende de el: el efecto en los demas procesos y los golpes.

Golpes de las habilidades: van por la cadena de 4d sin cambios de formato (`Request.HIT` con el id de ataque
de la habilidad; su numero de ataque sale de la misma cuenta que los punetazos del jugador). En el host,
`CombatAuthority` pregunta a `AbilityAuthority` (su `ability_gate`):
- motivo de descarte nuevo, `ABILITY_UNUSED` (despues de `VICTIM_LIFE`): el ataque es de una habilidad y ese
  atacante no tiene, en esa vida, un uso aceptado de ESA habilidad dentro de su ventana de golpes (embestida:
  500 ms desde la hora del uso);
- a esos golpes no se les aplica el descarte `COOLDOWN` de los punetazos (su ritmo lo vigila el cooldown de la
  habilidad); el de duplicados (`DUPLICATE_SEQ`) y todos los demas, si;
- la habilidad puede cambiar la velocidad de lanzamiento del golpe aceptado (`host_get_launch`; la embestida no
  lo hace: lanza con el angulo de su ataque hacia donde embestia).
El escudo, el plazo de 400 ms y `HitFeel` no distinguen estos golpes de un punetazo.

Limite conocido: el host descarta un golpe si ve al atacante a mas de `alcance + 250 px` de la victima
(`DISTANCE`). La embestida recorre 250 px en 0.2 s y el host ve al que embiste con retraso: un golpe dado
justo al final de la embestida, con mucha latencia, puede quedar en el limite (70 + 250 px).

Blink (7b). Un solo mensaje (`START`): el origen es la cadera antes de saltar y el vector, el desplazamiento
de verdad en px (ya recortado por la geometria y por la zona de muerte: lo calcula el PC del dueno; el host
no lo comprueba). Todos ensenan un destello en el origen y otro en `origen + vector`.
**El byte 5 del snapshot (contador de teletransportes) deja de ir a 0:** `RagdollCodec.capture` copia
`Stickman.get_pose_teleport_seq()`: el contador `teleport_seq`, que sube 1 en cada `Stickman.teleport()` (el
blink, y tambien las recolocaciones de los escenarios de prueba), pero visto junto con la pose. Un
teletransporte se pide al motor de fisicas y los nodos no cambian de sitio hasta el paso de fisica de ese
tick; `RagdollRelay` toma el snapshot despues de los stickmen, asi que en ese tick la pose aun es la de antes
y el contador que viaja tambien (el nuevo sale con el snapshot siguiente, que ya lleva la pose nueva). Sin
eso, 1 de cada 4 blinks (los que caen en tick de snapshot) viajaba con el contador nuevo y la pose vieja, y
el titere cruzaba el hueco interpolando (medido: se dibujaba a 78.8 px del origen y del destino).
`SnapshotBuffer` ya miraba el contador: entre dos snapshots con el contador distinto el titere no mezcla
posiciones, se queda en el anterior y salta al llegar la hora del siguiente. Medido (`ability_blink`, con el
blink en tick de snapshot): el titere nunca se dibuja a mas de 0.2 px del origen o del destino, y esta en
el destino 113-139 ms despues de la hora del uso (retraso de interpolacion 100 ms, mas hasta un intervalo
de envio).

Pisoton (7c). Ataque 21. Es la unica habilidad con dos mensajes: `START` al pulsar (empieza la caida; origen
= la cadera, vector = (0, 1)) e `IMPACT` al aterrizar (origen = el punto de impacto, sobre la linea del
suelo bajo la cadera). El host acepta un solo `IMPACT` por uso, con el mismo numero que su `START` aceptado y
como mucho `max_dive_ticks` (2 s) + 400 ms despues de la hora de aquel; si no, `NO_START`. El cooldown cuenta
desde el `START`. Los golpes de la onda (`Request.HIT` con el ataque 21, uno por golpeado, todos con el mismo
numero de ataque) solo valen tras ese `IMPACT` aceptado y durante 500 ms desde su hora: antes o sin el,
`ABILITY_UNUSED`. A quien alcanza la onda lo decide el PC del que pisa con lo que ve al aterrizar (los demas,
como titeres); el host comprueba lo de siempre (vidas, duplicados, distancia <= 150 + 250 px). El lado hacia
el que sale cada golpeado va en el campo `facing` de la peticion: hacia fuera del punto de impacto.

Onda de choque (7d). Ataque 22. Un solo mensaje (`START`): origen = la cadera del que empuja, vector = la
direccion unitaria del apuntado. Quien esta dentro del cono (170 px, 35 grados a cada lado, de cadera a
cadera) lo decide el PC del que empuja con lo que ve en ese tick, y propone un golpe por cada uno
(`Request.HIT`, ataque 22, todos con el mismo numero de ataque). En el host valen durante 500 ms desde la hora
del uso aceptado (`ABILITY_UNUSED` si no), y es la unica habilidad que cambia el lanzamiento
(`host_get_launch`): la rapidez es la de la formula de siempre (KB del ataque x `LAUNCH_K`) y la direccion,
la del vector del USO ACEPTADO (no nada que diga la peticion del golpe) con (0, -0.35) sumado y normalizada.
El escudo responde `PARRIED` como a cualquier golpe.
Gancho para los proyectiles (aun sin usar): `AbilityAuthority.find_shockwave_at(punto, hora)` devuelve el
jugador cuya onda cubre ese punto (mismo cono, durante 150 ms desde la hora del uso), o -1; vale en cualquier
proceso, porque sale de los eventos `ABILITY`.

### Trampas de los niveles (Fase 8; `Protocol.VERSION` = 13)

**Hay que subir `Protocol.VERSION` al integrar** (en la copia sigue en 12): hay una peticion nueva y una regla
que debe coincidir en todos (las trampas hacen dano en `PLAYING`). Con las cajas son dos peticiones y un
evento. Numeros reservados: del 120 en adelante (peticiones 120 y 121, evento 120).
Ids de los golpes de las trampas (`AttackData.id`, en `TrapAuthority.ATTACKS`, **no** en `ContentDB`): del 40 en
adelante; 40 pinchos, 41 lava, 42 sierra, 43 laser.

| Mensaje | Bytes | Quien | Para que |
|---|---|---|---|
| `Request.TRAP_HIT` = 120 | jugador u8, su vida u8, numero de trampa u8 (1-255), marcas u8 (b0 = sale lanzado hacia la izquierda), hora de red del toque u32 (ms), de donde le viene el golpe f32 x, f32 y = 16 B | PC que simula a la victima -> host | "mi jugador toca esta trampa". El host lo valida; si no vale lo descarta en silencio |

| `Request.TRAP_STRIKE` = 121 | jugador u8, su vida u8, numero de trampa u8, id de ataque u8, numero de ataque u16 = 6 B | PC que maneja al que pega -> host | "el ataque de mi jugador toca esta caja rompible". El host lo valida; si no vale lo descarta en silencio |
| `Event.TRAP_STATE` = 120 | numero de trampa u8, aguante **absoluto** que le queda u8 (0-20; 0 = rota), quien le dio u8 (255 = nadie) = 3 B | host -> todos, numerado | estado de una caja tras un golpe aceptado. Cada proceso lo aplica: la caja tiembla o se rompe (deja de ser solida) |

Para el dano no hay evento propio: el de una trampa es un golpe mas de la cadena de 4d, **sin cambios de formato**.
El host abre un `Event.HIT` con atacante 255 (nadie; el formato ya lo tenia previsto), el id de ataque de la
trampa (40+) y el **numero de la trampa en el campo `attack_seq`**; el dueno de la victima decide y responde
(`HIT_RESULT`) y el host confirma el % absoluto (`HIT_COMMIT`), como siempre.

Numero de trampa: su posicion (desde 1) entre los `HazardAnchor` de la escena del nivel, en orden. Es el mismo
en todos los procesos porque todos cargan la misma escena.

**Nada del estado de una trampa viaja.** Donde esta su zona de dano y si esta activa es funcion pura de la
hora de la ronda, `NetManager.now_ms() - MatchState.start_time_ms` (`Trap.get_elapsed_ms()`): cada proceso
la calcula con su reloj de red y sale lo mismo. Los pinchos y la lava son fijos y estan siempre activos. La
sierra (`TrapSaw`) va y viene por un tramo recto con `0.5 - 0.5 * cos(TAU * t / 4000 ms)` y gira una vuelta
cada 900 ms, con `t` = esa hora (las horas negativas de la cuenta atras siguen la misma funcion, con
`posmod`). El laser (`TrapLaser`) repite un ciclo de 4000 ms: 2200 apagado, 800 de aviso y 1000 encendido
(solo entonces esta activo); el host comprueba que lo estaba a la hora del aviso, con 100 ms de margen a
cada lado (`INACTIVE` si no). El nodo de cada trampa se pone al dia en cada frame (`Trap.sync_to`) y solo es lo que se ve: a
quien toca lo deciden las funciones puras, con la hora del aviso.

Reparto (plan 5.6, "Trampa"):

1. **Detecta el PC que simula a la victima** (`TrapAuthority._watch_own_players`, en cada tick de fisica y solo
   en `PLAYING`): si el centro de alguno de los 11 cuerpos de un stickman suyo esta dentro de la zona de dano de
   una trampa activa, **le aplica ya el lanzamiento** (prediccion, ver "Lanzamiento de trampa predicho" mas
   abajo) y envia `TRAP_HIT` con su hora de red. No avisa de un jugador invencible (todos lo saben,
   `MatchState`) ni en los 50 ms siguientes a dejar de serlo (por si el reloj del host va algo por detras:
   un aviso descartado costaria un cooldown entero), y despues de avisar no repite esa trampa para ese jugador hasta que pasa el cooldown de la
   trampa (500 ms los pinchos).
2. **Valida el host**, en este orden; al primer fallo descarta **en silencio** y cuenta el motivo
   (`TrapAuthority.Discard`, `describe_discards`):

   | Motivo | Cuando |
   |---|---|
   | `MALFORMED` | los bytes no son un aviso (tamano, jugador imposible, trampa 0, marca desconocida, punto no finito) |
   | `PHASE` | la partida no esta en `PLAYING` (en el lobby y en fin de ronda las trampas no hacen dano) |
   | `NOT_OWNER` | el jugador no es de quien envia |
   | `LIFE` | el jugador no esta en juego o esta en otra vida |
   | `UNKNOWN_TRAP` | ese numero de trampa no existe en el nivel cargado, o es una trampa que no hace dano |
   | `INACTIVE` | a la hora del aviso (y 100 ms antes y despues) la trampa estaba apagada |
   | `COOLDOWN` | desde el ultimo aviso aceptado de esa trampa para ese jugador y esa vida ha pasado menos que su cooldown menos 50 ms |
   | `INVINCIBLE` | el jugador es invencible ahora |
   | `DISTANCE` | el host ve la cadera del jugador (stickman o titere) a mas de 90 px (un cuerpo) + 250 px de la zona de dano |

   La hora del aviso la dice el dueno, como en las habilidades: el host solo la acota a
   `[su hora - 400 ms, su hora + 100 ms]`. Asi el cooldown se mide entre dos toques del mismo reloj y quien
   se queda dentro de una trampa recibe un golpe cada cooldown exacto, con o sin latencia.
3. Si vale, apunta la hora (para el cooldown) y **abre el golpe** con
   `CombatAuthority.host_open_trap_hit(victima, vida, AttackData, trampa, lado, punto, tope de aturdimiento)`:
   dano y lanzamiento con la formula de siempre (el KB usa el % de la victima con este golpe), angulo del
   `AttackData` hacia el lado que dijo el aviso (el lado de la trampa en el que esta la victima), y el
   aturdimiento recortado a `Trap.MAX_HITSTUN_TICKS` (36 ticks, 0.3 s). `CombatAuthority` vuelve a mirar fase,
   vida e invencibilidad.
4. Pasos 3 y 4 del golpe: quien simula a la victima ya lo aplico al detectar el toque y responde lo que hizo;
   **el escudo lo para** (`PARRIED`) si en el instante del toque mira hacia el punto de donde viene el golpe
   (`Trap.get_source_point`: bajo la cadera en un suelo de pinchos); el plazo de 400 ms tambien vale.
   `MatchReferee` no acredita el KO a nadie (atacante 255).

Lo que no se puede hacer: pedir un golpe (`Request.HIT`) con el ataque de una trampa. Esos ids no estan en
`ContentDB`, asi que el host lo descarta como `UNKNOWN_ATTACK`.

**Cajas rompibles** (`TrapCrate`, nivel 1; las lleva `CrateAuthority`, hijo de `TrapAuthority`). Son las
unicas trampas con estado, y el estado es del host. No hacen dano (un `TRAP_HIT` que hable de una caja se
descarta como `UNKNOWN_TRAP`).

1. **Detecta el PC que maneja al que pega** (`CrateAuthority.watch_own_attacks`, cada tick en `PLAYING`): si
   el hitbox activo de un stickman suyo toca una caja entera (agrandada 16 px), envia `TRAP_STRIKE`. Un ataque
   avisa de una sola caja y una sola vez.
2. **Valida el host**, en este orden, y descarta en silencio contando el motivo (`CrateAuthority.Discard`):
   `MALFORMED`, `PHASE` (no esta en `PLAYING`), `NOT_OWNER`, `LIFE`, `UNKNOWN_ATTACK` (el id no esta en
   `ContentDB`), `UNKNOWN_TRAP` (no existe o no es una caja), `BROKEN` (ya esta rota), `DUPLICATE` (ese numero
   de ataque de ese jugador ya conto, o es anterior al ultimo que conto), `COOLDOWN` (desde el aviso anterior
   aceptado de ese jugador ha pasado menos que el cooldown de aquel ataque menos 100 ms) y `DISTANCE` (el host
   ve su cadera a mas del alcance del ataque + 250 px de la caja).
3. Si vale, le quita a la caja tanto aguante como dano hace el ataque (`AttackData.damage` redondeado, minimo
   1; una caja entera tiene 20) y difunde `TRAP_STATE` con el aguante absoluto. **Todos, el host incluido,
   cambian la caja solo al aplicar el evento.**

Una caja rota sigue rota hasta que el nivel se carga otra vez (la ronda siguiente): cada proceso crea las suyas
enteras al cargar, sin mensajes. Como nadie entra a mitad de partida, no hay que enviar el estado a quien llega.

Diferencias con el bloque "TRAMPAS" de la especificacion de abajo: `REQ_HAZARD` es `TRAP_HIT` y lleva ademas
el lado, la hora del toque y de donde viene el golpe; el cooldown por (jugador, trampa) sale de los datos de
cada trampa (500 ms; 250 el laser) y se mide con la hora que dice el dueno; `EV_HAZARD_STATE` es `TRAP_STATE`.
La capa de colision `hazard` y el sensor del jugador del plan 5.2 no se usan: el toque se decide con cuentas
sobre la pose (un punto dentro de una zona), que es lo que deja que la zona sea funcion pura del reloj.

Mejora anotada para despues de integrar las armas: `host_open_trap_hit` puede pasar a ser
`host_open_hit(HitSpec)` con un `Protocol.HitSource.TRAP` nuevo (hoy no usa los 3 bits de origen de las
marcas). Con eso un golpe de trampa bloqueado dejaria de apuntar un castigo al "atacante" 255 (no hace nada,
pero sobra) y `HitFeel` podria distinguirlo.

#### Lanzamiento de trampa predicho (copia `lavanet`, 2026-10-14; sin cambios en el cable)

**No cambia ningun mensaje ni ningun byte** (`TRAP_HIT`, `HIT`, `HIT_RESULT` y `HIT_COMMIT` iguales); cambia
CUANDO aplica el lanzamiento el PC de la victima. Antes lo aplicaba en el paso 3, al llegarle el `HIT` del
host: una ida y vuelta despues del toque (~10 ms en 127.0.0.1, 108-133 ms con `--net-sim=50,10,3`), y en
ese rato la lava se tragaba a la victima. Ahora (`CombatAuthority.predict_trap_hit`, llamado por
`TrapAuthority._watch_own_players` justo antes de enviar el aviso):

1. **Al detectar el toque**, el PC de la victima calcula el golpe con la misma cuenta que el host
   (`CombatAuthority._fill_launch`: los numeros del `AttackData` de la trampa, el lado del aviso, el tope de
   aturdimiento de la trampa) y el % que el conoce: el de `MatchState` mas el de sus golpes abiertos sin
   confirmar y el de sus toques predichos que aun no tienen golpe (lo mismo que suma el host con sus
   pendientes). **El escudo se decide ahi**, con lo que se ve en el instante del toque: si cubre el punto de
   la trampa, no se aplica nada (`PARRIED`); si no, se aplica el lanzamiento (`HIT`). Queda apuntado como
   prediccion pendiente (victima, vida, ataque, numero de trampa, hora de red).
2. El host valida el aviso como siempre y, si vale, abre el golpe (`Event.HIT`). El % y las vidas siguen
   siendo solo suyos.
3. **Al llegar ese `HIT`** al PC de la victima se empareja con la prediccion mas vieja de la misma victima,
   vida, ataque y trampa. No se lanza otra vez: se responde (`HIT_RESULT`) lo que se hizo en el toque. Si la
   velocidad del host se aparta de la predicha mas de `PREDICTION_CORRECTION_SPEED` (40 px/s), se suma la
   diferencia a la que lleva el cuerpo (`Stickman.correct_launch`; no se relanza). Con el mismo % salen
   identicas: medido 0.00 px/s en todos los pares de trampas y mecanicas.
4. El `HIT_COMMIT` cierra el golpe como siempre. Si el host lo da por bueno por plazo (400 ms) tampoco se
   lanza otra vez; si la prediccion fue `PARRIED` y el host manda `HIT`, se aplica entonces (como antes).

**Si el host descarta el aviso** (invencible, cooldown, distancia, apagada, otra vida, fuera de `PLAYING`),
no llega ningun `HIT` (los descartes son silenciosos). Decision: **la victima se queda como esta**: ya salio
lanzada y no se deshace (anularlo a los 100-1000 ms seria un tiron mas raro que el golpe). No suma %, no
cuenta como golpe, no suena (el sonido y las chispas siguen saliendo del `HIT`, `HitFeel`) y no entra en el
registro. La prediccion se olvida a los `PREDICTION_TIMEOUT_MS` (1000 ms de red) sin su golpe
(`predictions_expired`). En la practica casi no pasa: el PC de la victima ya no avisa de un invencible ni
dentro del cooldown, y la hora del aviso la pone el. Un descarte por `DISTANCE` o `INACTIVE` seria un
proceso con el reloj o la posicion muy desfasados, o un tramposo, que solo se lanzaria a si mismo.

Vale igual para las siete que hacen dano por esta cadena: pinchos, lava, sierra, laser, paredes, laser de
barrido y pendulo (todas avisan desde `_watch_own_players`). Los avisos falsos de los escenarios
(`forge_touch`) no se predicen. Las cajas no hacen dano y no cambian.

Medido con `--net-sim=50,10,3` y la victima en el cliente (`trap_lava/lag`): antes, la cadera bajaba hasta
y = 216-231 y el primer rebote subia 130-141 px; ahora, y = 156.2 y 195.7 px, lo mismo que sin latencia.

### `Protocol.VERSION` = 16 (armas explosivas, segunda tanda de armas de fuego y director; copia `merge2`)

Encima de la 15 entran tres tramos de armas a la vez: las explosivas (6d), la segunda tanda de armas de fuego y el
director de armas. Lo que cambia en red respecto a la 15:

- Mensajes nuevos de las explosivas: `Request.WEAPON_LAUNCH` 87; `Event.PROJECTILE_FIRED` 87,
  `PROJECTILE_BOUNCE` 88, `PROJECTILE_END` 89, `PROJECTILE_STUCK` 92 (seccion "6d"). Origen de golpe nuevo
  `HitSource.EXPLOSION` = 4 (lo usan tambien la bala de la pistola dorada).
- Segunda tanda: `WEAPON_FIRE` con el orden de rafaga (b15) y `WEAPON_SHOT` con los rebotes (b3), seccion
  "Armas de fuego, segunda tanda". **Sin `WEAPON_WAKE`** (95): la copia `guns2` lo traia para que el laser
  despertara un arma posada, pero `main` ya despierta las armas sin apoyo con un `WEAPON_DROPPED` sin dueno
  (`_host_wake_unsupported`). Se deja un solo mecanismo: `WEAPON_DROPPED` sin dueno y sin la marca de lanzada =
  "esta arma suelta vuelve a ponerse en marcha desde aqui, con esta velocidad", por cualquiera de las dos causas
  (sin apoyo: velocidad cero; empujada por una bala: su velocidad mas el empujon). El 95 queda libre.
- Ids de arma nuevos: 10-19 (fuego) y 20-22 (explosivas). El director no manda nada nuevo.

### `Protocol.VERSION` = 15 (golpe con impulso + mapas por temas, sobre armas y mecanicas; copia `merge1`)

Unico cambio de version al juntar el golpe (`strike`), la primera tanda de mecanicas de mapa (`mech`) y el
catalogo de mapas (`maps`) sobre las armas (14). Lo que cambia en los bytes: el bit 7 del byte de marcas del
snapshot (`CHARGING`, ver la tabla del snapshot; nunca junto con el bit 5 `ARMED`), `LOBBY_OPTIONS` de 2 a 5
bytes y los ids de nivel del catalogo. Reparto final del byte de marcas: b0 en suelo, b1 mirando a la izquierda,
b2 aturdido, b3 atacando, b4 escudo, b5 con arma, b6 invencible, b7 cargando un golpe (los 8 bits ocupados).

### Mecanicas de mapa, primera tanda (copia `mech`; `Protocol.VERSION` sin tocar: lo fija quien integra)

**Hay que subir `Protocol.VERSION` al integrar**: hay un evento nuevo, tres ids de golpe de trampa nuevos y
reglas que deben coincidir en todos (donde esta cada pieza a cada hora). Numeros reservados: **del 140 en
adelante** (solo se usa el evento 140; no hay peticiones nuevas).

Casi todo es **funcion pura de la hora de la ronda** (`Trap.get_elapsed_ms()` = `NetManager.now_ms() -
MatchState.start_time_ms`), como la sierra y el laser de la Fase 8: **no viaja nada**. Cada proceso calcula lo
mismo con su reloj de red:

| Pieza | Lo que sale del reloj | Funcion |
|---|---|---|
| Plataforma movil, ascensor, giratoria (`MechPlatform`) | centro y giro | `MechPath.get_offset_at(ms)` = recorrido x (0.5 - 0.5 cos(TAU (ms - fase) / periodo)); `get_angle_at(ms)` = vueltas uniformes o +-`swing_degrees` x seno |
| Cinta (`MechConveyor`) | solo el dibujo de las marcas | velocidad x ms / 1000, modulo 40 px. La cinta no tiene estado |
| Fantasma (`MechGhost`) | firme / aviso / fuera | `get_state_at(ms)`: `posmod(ms - fase, ciclo)` contra `solid_ms`, `warning_ms`, `gone_ms` |
| Paredes (`MechCrusher`) | el hueco entre las dos caras | `get_half_gap_at(ms)`: abiertas, aviso, se cierran con t^2, cerradas, se abren con smoothstep |
| Laser de barrido (`MechSweepLaser`) | angulo del rayo | centro + apertura x sen(TAU (ms - fase) / periodo), o vueltas enteras |
| Pendulo (`MechPendulum`) | angulo de la cadena | apertura x cos(TAU (ms - fase) / periodo) |

Las horas llevan decimales donde hay un cuerpo que se mueve (`MechSurface.Clock`: el cuerpo avanza un tick
exacto por tick de fisica y se acerca a la hora de red; va 9-10 ms por detras). Lo que se compara entre
procesos en las pruebas es la funcion en marcas de hora fijas (`mech_marks`), no donde esta el cuerpo en un
tick dado.

**Golpes.** Las tres que hacen dano usan la cadena de las trampas tal cual (`Request.TRAP_HIT` = 120 del PC de
la victima, `Event.HIT` sin atacante del host, `HIT_RESULT`, `HIT_COMMIT`), sin cambios de formato. Ids de
golpe nuevos en `TrapAuthority.ATTACKS` (no en `ContentDB`): **44** paredes (`data/traps/crusher.tres`), **45**
laser de barrido (`sweep_laser.tres`), **46** pendulo (`pendulum.tres`). Hacia que lado sale la victima lo
dice el aviso, como siempre (`Trap.get_push_side`): el laser de barrido y el pendulo empujan hacia donde se
mueven en ese instante, las paredes hacia el centro. El host valida con su cuenta de la misma funcion
(`INACTIVE` si a esa hora, +-100 ms, las paredes no estaban cerrandose o cerradas con el hueco estrecho; el
laser de barrido y el pendulo estan siempre activos, y los frena `DISTANCE`).

**El unico estado que viaja: el pilar que se hunde** (`MechPillar`, lo lleva `PillarAuthority`, hijo de
`TrapAuthority`). Baja mientras hay alguien encima y sube cuando no: depende de los jugadores, no del reloj.

| Mensaje | Bytes | Quien | Para que |
|---|---|---|---|
| `Event.MECH_STATE` = 140 | numero de trampa u8, marcas u8 (b0 = baja: hay alguien encima), lo hundido que esta en ese instante u16 (decimas de px), hora de red u32 (ms) = 8 B | host -> todos, numerado | "desde esta hora y desde este punto, el pilar baja (o sube)". Cada proceso lo aplica (`MechPillar.apply_state`) y lo guarda |

1. **Decide el host**, sin peticion de nadie (`PillarAuthority.host_watch`, en cada tick de fisica y solo en
   `PLAYING`): mira si hay alguien de pie sobre el pilar. Sus propios stickmen, por lo que dice su `Balance`
   (`Stickman.get_ground_surface`); los de los demas, por su titere (marca `GROUNDED` del snapshot y el pilar
   bajo la cadera). Cuando lo que ve lleva `load_delay_ms` (150) o `release_delay_ms` (400) sin coincidir con
   lo que hace el pilar, difunde el cambio con lo hundido que esta en ese instante segun su cuenta.
2. **Todos, el host incluido**, guardan el cambio (hora de la ronda, hundido, sentido). Entre cambio y cambio
   lo hundido es funcion pura de la hora: `hundido + velocidad x (ms - hora del cambio)`, con tope en 0 y en
   `sink_depth`. Con la lista de cambios (hasta 64) cada proceso sabe tambien donde estaba el pilar a una hora
   pasada, que es lo que necesita el titere que va subido.
3. El evento lleva la hora del host; al cliente le llega unos ms despues. Su pilar no salta: el cuerpo recorre
   la diferencia a no mas del doble de su velocidad (`MechPillar.BODY_SPEED_FACTOR`).

No hay nada que validar (no hay peticion: un cliente no puede hundir un pilar mas que subiendose). Al jugador
de un cliente el host lo ve con el retraso de su titere: su pilar empieza a bajar ese rato mas tarde (ver los
numeros en `docs/STATUS.md`). Un pilar vuelve arriba al cargarse el nivel otra vez; nadie entra a mitad de
partida, asi que no se envia el estado a quien llega.

**Titeres sobre piezas que se mueven.** No cambia el snapshot. `PuppetDriver` desplaza la pose mostrada lo que
la pieza se ha movido desde la hora de esa pose (`MechSurface.find_carry`), si la marca `GROUNDED` esta puesta
y a esa hora tenia la pieza bajo la cadera. Es solo lo que se ve (y donde quedan sus hurtbox, que van con la
pose).

**Niveles de prueba.** `LevelLoader.TEST_LEVELS` (numeros del 200 en adelante; hoy solo `LEVEL_MECH` = 200) no
estan en `LEVELS`: no cuentan en `get_level_count()`, no salen en el selector y no entran en la rotacion de
rondas (`LevelLoader.get_round_level`: una partida empezada en uno se queda en el). El numero viaja como
cualquier otro `level_id` (u8).

**Tipos de `HazardAnchor`** (se guardan en las escenas; solo se anade al final): 6 `PLATFORM`, 7 `CONVEYOR`,
8 `GHOST`, 9 `CRUSHER`, 10 `PILLAR`, 11 `SWEEP_LASER`, 12 `PENDULUM`. El numero de trampa sigue siendo la
posicion del ancla en la escena (todas cuentan, hagan dano o no).

### Mecanicas de mapa, segunda tanda (integradas el 2026-10-15; `Protocol.VERSION` = 20)

**`Protocol.VERSION` paso de 16 a 20**, uno por mecanica integrada (17 cajas, 18 barriles, 19 hielo, 20
cadenas): una marca nueva del canal de estado, dos peticiones y tres eventos nuevos, ids de
`HazardAnchor.Kind` nuevos y reglas que deben coincidir en todos. Ids de mensaje
reservados para esta tanda: **150-169** (peticiones y eventos por separado).

| Mensaje | Bytes | Quien | Para que |
|---|---|---|---|
| Canal de estado, marca `Protocol.STATE_PACKET_BOXES` = 0xF1 | u8 marca, u16 hora de red (16 bits bajos), u8 (b0-b6: n; b7: alguna choco desde el paquete anterior, si no el cliente sigue la caida libre entre poses), n x (caja u8, s16 x, s16 y, s16 giro) = 4 + 7n B (40 cajas: 284 B) | host -> cada cliente, no fiable, cada 8 ticks (15/s) y **solo mientras alguna caja esta despierta** | pose de las cajas fisicas que se mueven (cuartos de px y 1/32767 de media vuelta, como el snapshot). `RagdollRelay` y `WeaponAuthority` lo ignoran |
| `Request.BOX_STRIKE` = 150 | jugador u8, vida u8, caja u8, id de ataque u8, numero de ataque u16, punto f32 x2, direccion f32 x2 = 22 B | PC del que pega -> host | el ataque en curso de un jugador propio toca una caja. Validacion como `TRAP_STRIKE` (MALFORMED, PHASE, NOT_OWNER, LIFE, UNKNOWN_ATTACK, UNKNOWN_BOX, DUPLICATE, COOLDOWN, DISTANCE). Si vale, el host empuja la caja (dano x `hit_speed`, en la direccion del golpe y en el punto donde toca) |
| `Event.BOX_REST` = 150 | caja u8, hora de red u32, x f32, y f32, giro f32 = 17 B | host -> todos, numerado | la caja se quedo quieta: pose exacta. Es la ultima palabra: con todo quieto, todos los procesos tienen cada caja en la misma pose (diferencia medida: 0.003 px, el giro viaja en f32) |
| `Event.BOX_GONE` = 151 | caja u8 = 1 B | host -> todos, numerado | la caja salio de la zona de muerte y deja de existir |
| `Request.PROP_STRIKE` = 151 | jugador u8, vida u8, trampa u8, parte u8, id de ataque u8, numero de ataque u16 = 7 B | PC del que pega -> host | el ataque toca una parte de una pieza con estado (barril, hielo, cadena). Misma validacion (UNKNOWN_PROP, BROKEN en vez de UNKNOWN_BOX). Si vale y a esa pieza ese ataque le hace algo (el jab no rompe hielo ni cadenas), el host difunde `PROP_STATE` |
| `Event.PROP_STATE` = 152 | trampa u8, parte u8, aguante ABSOLUTO u8, quien u8 (255 = nadie), hora de red u32 = 8 B | host -> todos, numerado | estado de una parte. Barril: aguante 0 = encendido y la hora es **la hora de red a la que explota** (todos lo hacen explotar a esa hora con su reloj; el host, ademas, abre los golpes; otro `PROP_STATE` con una hora anterior lo adelanta). Hielo y cadenas: aguante que queda (0 = roto). Plataforma colgada: la parte 254 (`MechHang.SWAY_PART`) es "alguien cayo encima a esta hora" (vaiven) |

**Cajas fisicas (`BoxAuthority`).** El host las simula en un mundo de fisica aparte (`World2D` propio, sin
nodos: `PhysicsServer2D`), con solo la geometria fija del nivel y las cajas. Cada proceso tiene por caja un
cuerpo cinematico (`AnimatableBody2D` + `MechSurface`) que copia la pose: la del host en el host (1 tick
despues), la recibida en los clientes (mezclando las dos que rodean la hora que se ensena, como las armas
sueltas: `LooseWeapon.Track`; unos 100 ms por detras). Al cargar el nivel las cajas estan quietas donde dice
el mapa en todos los procesos, sin mensajes. Una caja quieta esta congelada (cuerpo fijo); se despierta (con
todas las congeladas que toca) con un golpe, una bala, una explosion, una caja que llega deprisa o si
desaparece una que tocaba. Las despiertas que llevan 0.2 s casi quietas, junto con las que tocan, se
congelan y se anuncian (`BOX_REST`). Los clientes ignoran el estado anterior a un reposo; un estado posterior
la despierta (arranca de la pose quieta 67 ms antes).

**Balas y explosiones.** Ninguna peticion nueva: el host ya las conoce. `WeaponAuthority` (disparo aceptado)
llama a `TrapAuthority.host_notice_bullet(recorrido, dano, tirador, acaba_en_el_mundo)` y
`ProjectileAuthority` (explosion de un proyectil) a `host_notice_blast(centro, radio, dano, dueno)`; de ahi a
`BoxAuthority` y `PropAuthority`. Una caja o un bloque reciben la bala si el recorrido acaba en ellos; una
cadena, si el recorrido la cruza (las balas atraviesan las cadenas).

**Explosion de un barril.** Como la de un cohete (`Explosion.host_open_hits`): golpe de origen `EXPLOSION`,
`attack_id` = 60 (`PropAuthority.BARREL_SOURCE_ID`, fuera de los ids de arma), `attack_seq` = numero de la
trampa, punto de impacto = centro del barril, atacante = quien lo encendio (nadie si se lo hizo el mismo).
Despues avisa a `host_notice_blast`: otros barriles se encienden con la mecha corta, las cajas salen
volando, el hielo y las cadenas pierden aguante.

**Tipos de `HazardAnchor`** nuevos (solo se anade al final): 13 `BOXES`, 14 `BARREL`, 15 `ICE`, 16 `CHAIN`,
17 `CHAIN_PLATFORM`. Nivel de prueba nuevo: `LevelLoader.LEVEL_MECH2` = 201.

### Mapas por temas y rotacion (copia `maps`; `Protocol.VERSION` sin tocar: lo fija quien integra)

**El id de nivel no cambia de formato**: sigue viajando en un byte en `MATCH_PHASE` y en `LEVEL_LOADED`, con
255 = ninguno. Lo que cambia es que ahora hay mas ids validos y que estan repartidos por temas
(`LevelTheme.FIRST_ID` / `LAST_ID`):

| Ids | Que son |
|---|---|
| 0-9 | tema clasico: los niveles de escena (0 el de prueba, 1-5 los de juego; 6-9 sin usar) |
| 10-19 | `woods` (bosque) |
| 20-34 | `desert` |
| 35-54 | `factory` |
| 55-79 | `castle` |
| 80-99 | `winter` |
| 100-114 | `laser` |
| 115-129 | `western` |
| 130-144 | `lava` |
| 145-159 | `halloween` |
| 160-169 | `boss` |
| 170-199 | libres |
| 200-254 | niveles de prueba (`LevelLoader.TEST_LEVELS`) |

Un id no se cambia ni se reutiliza nunca. Dos procesos con catalogos distintos (uno tiene un mapa que el otro
no) no son compatibles: el que no lo tiene no puede cargarlo. Por eso **anadir mapas tambien pide subir
`Protocol.VERSION`** al integrar, aunque no cambie ningun byte.

**Unico cambio de formato: `LOBBY_OPTIONS` (40), peticion y evento, pasa de 2 a 5 bytes** (`Protocol.
encode_lobby_options` / `decode_lobby_options`, `LOBBY_OPTIONS_BYTES`):

| Byte | Campo | Valores |
|---|---|---|
| 0 | nivel elegido (u8) | 255 = automatico (al azar o, en la lista "en orden", el que toque); si no, un id de nivel |
| 1 | marcas (u8) | b0 = sin habilidades (como antes) |
| 2 | lista de mapas (u8) | 255 = todos, al azar (`LOBBY_THEME_ALL`); 254 = todos, en orden (`LOBBY_THEME_ORDER`); 0-10 = un tema (`LevelTheme.Id`) |
| 3-4 | temas excluidos (u16, byte bajo primero) | bit N = el tema N no entra en las listas de todos |

El host rechaza (`DENIED`, como siempre) una peticion con un nivel que no existe, una lista que no es 255, 254
ni un tema, o un bit de tema que no existe; y, como antes, la de cualquiera que no sea el propio host o fuera
del lobby. Quien entra recibe el valor entero, sin numerar.

**No hay mensajes nuevos.** La rotacion no viaja: el nivel de cada ronda lo decide el host al cargarla
(`LobbyOptions.host_pick_level`, con su `LevelPicker` y su semilla) y llega a todos en el `MATCH_PHASE` de
`LOADING`, como siempre; cada proceso lo carga y avisa con `LEVEL_LOADED`. Los clientes no eligen ni predicen
nada. Lo que sale de cada combinacion:

| Lista | Nivel | Que se juega |
|---|---|---|
| todos (255) | automatico | uno al azar entre los niveles de juego de los temas no excluidos, sin repetir el anterior |
| un tema | automatico | uno al azar de ese tema, sin repetir el anterior (si el tema esta excluido, cuenta como "todos") |
| en orden (254) | automatico | el siguiente por id entre los de los temas no excluidos; tras el ultimo, el primero |
| cualquiera | un id | ese nivel, siempre |

Si con las exclusiones no queda ningun nivel, las exclusiones no cuentan. En una partida de varias rondas
(`RoundFlow.rounds_per_match` > 1) cada ronda pide el suyo con la misma regla.

Comprobado en red por el par `maps_smoke/rotation` (cuatro partidas por rondas con cuatro reglas: la misma
lista de niveles anunciados, de niveles cargados y de opciones en los dos procesos).

## 5.6 - Transporte, canales y los 6 RPC (sustituye a 'Transporte' y 'Estado/Eventos' en 5.6)

```gdscript
# src/autoload/net_manager.gd -- unico script del juego con @rpc. Ruta /root/NetManager en todos los peers.
# Las 6 firmas NO cambian nunca entre versiones; todo cambio de protocolo va dentro de 'data'.
const PROTOCOL_VERSION := 1      # subir al cambiar codec, eventos o reglas
const DEFAULT_PORT := 24565      # UDP
const MAX_REMOTE_PEERS := 3      # host + 3 peers
const CUSTOM_CHANNELS := 2       # canales 1 y 2; Godot suma los 2 de sistema de ENet
const CH_EVENTS := 0             # reliable: peticiones y eventos, un unico flujo ordenado
const CH_STATE := 1              # unreliable_ordered: snapshots de ragdolls y armas sueltas
const CH_CLOCK := 2              # unreliable: ping/pong
const SNAPSHOT_EVERY_TICKS := 4  # 120 Hz / 4 = 30 Hz
const INTERP_DELAY_MS := 100
const MAX_UNRELIABLE_BYTES := 1000

func host(port: int = DEFAULT_PORT, bind_ip: String = "*") -> Error:
	var p := ENetMultiplayerPeer.new()
	p.set_bind_ip(bind_ip)
	var err := p.create_server(port, MAX_REMOTE_PEERS, CUSTOM_CHANNELS)
	if err != OK:
		return err  # nunca asignar un peer fallido
	multiplayer.multiplayer_peer = p
	return OK

func join(address: String, port: int = DEFAULT_PORT) -> Error:
	var p := ENetMultiplayerPeer.new()
	var err := p.create_client(address, port, CUSTOM_CHANNELS)
	if err != OK:
		return err
	multiplayer.multiplayer_peer = p
	return OK

func leave() -> void:  # tambien desde connection_failed y server_disconnected
	SpawnManager.clear_world()
	multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()  # nunca null

@rpc("any_peer", "call_local", "reliable", 0)
func _rx_request(kind: int, data: PackedByteArray) -> void: pass  # peer -> host: _rx_request.rpc_id(1, kind, data)

@rpc("authority", "call_local", "reliable", 0)
func _rx_event(seq: int, kind: int, data: PackedByteArray) -> void: pass  # host -> todos: _rx_event.rpc(seq, kind, data)

@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func _rx_state_up(data: PackedByteArray) -> void: pass  # cliente -> host: rpc_id(1, data), solo si not multiplayer.is_server()

@rpc("authority", "call_remote", "unreliable_ordered", 1)
func _rx_state_down(data: PackedByteArray) -> void: pass  # host -> cada cliente: rpc_id(peer, data)

@rpc("any_peer", "call_remote", "unreliable", 2)
func _rx_ping(t_client_ms: int) -> void: pass

@rpc("authority", "call_remote", "unreliable", 2)
func _rx_pong(t_client_ms: int, t_host_ms: int) -> void: pass
```
Reglas:
- En el cuerpo real de los metodos (aqui 'pass' para abreviar), la primera linea de todo _rx_* es `var sender := multiplayer.get_remote_sender_id()`; nunca despues de un await; nunca llamar a un _rx_* como funcion normal.
- _rx_request: `if not multiplayer.is_server(): return`. Toda peticion con pid exige `PlayerRegistry.slots[pid].peer_id == sender`; si no, se descarta con print y contador (no push_error).
- _rx_event: exige `seq == _last_seq + 1`; un hueco es un bug (push_error).
- _rx_state_up: el host comprueba que cada snapshot es de un pid del remitente.
- Los clientes nunca envian a otro cliente: todo va a peer 1 y el host reenvia. _rx_state_down junta en un paquete los snapshots de todos los jugadores que no son del peer destino, en el mismo tick en que el host muestrea los suyos.
- Mapeo ENet en 4.7: canal 0 = canal ENet 0 (reliable) y 1 (unreliable); canal N>0 = canal ENet N+1, compartido por los tres modos -> no mezclar reliable y unreliable en un mismo canal N>0.
- Ningun paquete unreliable > 1000 B (assert en el codec). Referencias: MTU ENet 1392, Tailscale 1280, Steam ~1200.
- En OFFLINE (peer por defecto, id 1, is_server() true): rpc_id(1, ...) y .rpc(...) de los metodos call_local se ejecutan localmente con sender = 1; los call_remote no hacen nada y no se deben dirigir a uno mismo.

## 5.6 - Formato del snapshot (ragdoll_codec.gd)

Snapshot de un jugador = 74 bytes, little-endian (PackedByteArray.encode_u8 / encode_u16 / encode_s16).

| Offset | Tipo | Campo |
|---|---|---|
| 0 | u8 | player_id (0-3) |
| 1 | u8 | life_id: contador de spawns de ese jugador; el receptor descarta snapshots de otra vida |
| 2 | u16 | t_src_ms = tiempo de red del tick muestreado, & 0xFFFF (comparar con wrap) |
| 4 | u8 | flags: b0 en_suelo, b1 mirando_izq, b2 hitstun, b3 ataque_activo, b4 defensa_activa, b5 con_arma, b6 invencible, b7 cargando (el dueno mantiene el boton de atacar sin golpe en curso y sin arma en la mano: nunca va junto con b5, las armas no se cargan; el titere hace brillar el brazo y estima cuanto lleva contando desde que ve el bit. Era "reservado" hasta el aviso de carga; usarlo sube `Protocol.VERSION`) |
| 5 | u8 | tp_seq: +1 en cada discontinuidad (blink); el titere no interpola entre tp_seq distintos |
| 6 | u8 | hit_ack: byte bajo del ultimo event_seq de golpe ya aplicado por el dueno |
| 7 | u8 | direccion del escudo en 256 pasos (0 derecha, 64 abajo, 128 izquierda, 192 arriba); solo cuenta con b4 defensa_activa. Era "reservado" hasta el escudo: ver "Escudo y golpes bloqueados" |
| 8 | 11 x (s16 x, s16 y, s16 rot) | orden fijo Segment.ID. x,y = clampi(roundi(px * 4.0), -32768, 32767). rot = roundi(wrapf(r, -PI, PI) * 32767.0 / PI) |

- Precision: 0.25 px (error maximo 0.125 px), 0.0055 grados. Rango: +/-8191 px. Regla de niveles: geometria y zonas de muerte dentro de +/-8000 px del origen (test al cargar cada nivel).
- Paquete cliente -> host: u8 n + n snapshots (n = jugadores locales de ese peer). Paquete host -> cliente: u8 n + n snapshots (todos los jugadores que no son de ese peer) + u8 m + m x (u16 wid, s16 x, s16 y, s16 rot) para armas sueltas despiertas (este bloque 1 de cada 2 envios = 15 Hz).
- Tamanos (calculo propio): 1 jugador = 75 B de argumento + 3 B RPC + 8 B comando ENet + 4 B cabecera ENet + 28 B UDP/IPv4 = 118 B -> 28.3 kbps en cable; ENet cuenta 90 B -> 21.6 kbps. Partida de 4 peers con 1 jugador: cada cliente sube 28 kbps y baja 64 kbps; el host sube 191 kbps y baja 85 kbps. Peor paquete (3 jugadores + 3 armas) = 248 B.
- Tests (tests/unit/test_ragdoll_codec.gd): tamano == 74; ida y vuelta con error <= 0.125 px y <= 0.006 grados; saturacion en +/-8191 px sin dar la vuelta; wrap de t_src_ms; rechazo de buffers de tamano incorrecto sin error de script.

## 5.6 - NetClock y puppet_driver (reloj de red e interpolacion)

NetClock (dentro de net_manager.gd o src/autoload/net_clock.gd):
- now_ms() -> int. Host y OFFLINE: Time.get_ticks_msec() - _t0. Cliente: Time.get_ticks_msec() + _offset_ms.
- Sincronizacion: el cliente envia _rx_ping(Time.get_ticks_msec()) 5 veces cada 100 ms al conectar y luego 1 vez cada 500 ms. El host responde _rx_pong(t_client_ms, now_ms()) solo a ese peer. Cliente: rtt = Time.get_ticks_msec() - t_client_ms; candidato = t_host_ms + rtt / 2 - Time.get_ticks_msec(). Guarda las 8 ultimas muestras y usa el candidato de la de menor rtt. Si |candidato - _offset_ms| > 100 -> salta; si no, corrige como maximo 1 ms por frame.
- rtt_ms publico (HUD de debug, metricas). No se puede empezar partida con menos de 5 muestras.
- Todo tiempo de juego (inicio de ronda, invencibilidad, cooldowns, limite de 5 min, trampas moviles) se expresa en now_ms().

Envio (dueno, en _physics_process):
- Cadencia: `Engine.get_physics_frames() % SNAPSHOT_EVERY_TICKS == 0` (todos los jugadores locales en el mismo tick -> un solo paquete).
- Sello con tiempo de simulacion, no con el reloj de pared del momento de envio: t_src = _anchor_ms + (Engine.get_physics_frames() - _anchor_tick) * 1000 / 120. El ancla se fija con NetClock.now_ms() al empezar la ronda y se vuelve a fijar si |t_src - NetClock.now_ms()| > 30 ms.

Recepcion (puppet_driver.gd):
- Reconstruccion a 32 bits: d = (now_ms - t16) & 0xFFFF; si d > 32768 entonces d -= 65536; t = now_ms - d.
- Buffer por jugador: anillo de 32 snapshots ordenado por t; descarta t <= ultimo y life_id distinto del actual.
- En _process: render_ms = NetClock.now_ms() - INTERP_DELAY_MS. Busca a, b con a.t <= render_ms < b.t; k = (render_ms - a.t) / (b.t - a.t); por segmento x,y = lerp y rot = lerp_angle; view.set_pose(pose); hurtbox.position = pose de pecho.
- Si a.tp_seq != b.tp_seq: muestra a hasta que render_ms >= b.t y entonces salta a b (sin interpolar).
- Underrun (no hay b): mantiene la ultima pose, sin extrapolar; cuenta underruns; a los 250 ms muestra icono de conexion sobre ese jugador.
- Primer snapshot de una vida: se coloca directamente.
- Retraso total esperado de un rival: lat(dueno -> host) + lat(host -> yo) + 100 ms + hasta 33 ms de muestreo. Con 30 Hz y 100 ms el buffer absorbe la perdida de 2 paquetes seguidos.

Tests: tests/unit/test_net_clock.gd (pongs simulados con rtt variable -> offset dentro de +/-5 ms) y tests/unit/test_puppet_buffer.gd (orden, wrap, tp_seq, underrun).

## 5.6 - Protocolo de eventos y reglas de carrera (sustituye a 'Eventos')

Principio: el ataque se decide en la pantalla del atacante, la defensa en la del defensor, y dano, vidas, armas y fase de partida solo los escribe el host. Peticiones (REQ_*) van por _rx_request a peer 1; eventos (EV_*) salen del host por _rx_event con event_seq u32 creciente. El host procesa las peticiones de una en una, en orden de llegada, contra su estado actual. Valores absolutos, nunca deltas.

GOLPE (punetazo, armas cuerpo a cuerpo, embestida, pisoton, bala hitscan)
1. Solo detecta el peer dueno del atacante (en titeres hitbox.monitoring = false). Al solapar: efectos locales inmediatos (chispa, sonido, hit-stop del atacante, flinch visual del titere) y REQ_HIT{attacker_pid, attack_seq u16, attack_id, victim_pid, victim_life, dir}. attack_seq sube 1 por ataque iniciado; una sola peticion por (attack_seq, victima).
2. Host descarta en silencio (contador de debug) si: el atacante no es del remitente; atacante o victima no ALIVE; victim_life != vida actual; (atacante, attack_seq, victima) ya visto; cooldown del ataque no cumplido (tolerancia 100 ms); now < invincible_until[victima]; distancia cadera-cadera en la vista del host > attack.reach_px + 250. Si pasa: calcula damage, kb_vec (formula de 5.5 con el % del host) y hitstun_ms, y difunde EV_HIT{seq, attacker, victim, victim_life, attack_id, damage, kb_x, kb_y, hitstun_ms}.
3. El dueno de la victima, al recibir EV_HIT: victima ya en KO -> VOID; parry o burbuja activos ahora o en los ultimos 50 ms -> PARRIED o REFLECTED, sin impulso; si no -> hit-stop propio, impulso y hitstun en ese tick -> HIT. Envia REQ_HIT_RESULT{seq, outcome} y pone hit_ack en sus snapshots. Si la victima es del host se resuelve en el mismo frame.
4. Host: al recibir el resultado (o a los 400 ms sin respuesta -> HIT) escribe MatchState y difunde EV_HIT_COMMIT{seq, outcome, victim_percent_after}. Si la victima murio o se desconecto entre 2 y 4, se descarta.

KO
- Detecta el dueno (cadera fuera de la zona de muerte): REQ_KO{pid, life_id}; deja de simular y de enviar esa vida.
- Host: si es la vida actual y esta ALIVE -> stocks - 1; KO acreditado al atacante del ultimo EV_HIT_COMMIT de los ultimos 5 s; EV_KO{pid, life_id, killer_pid, stocks_after}; si quedan vidas EV_SPAWN_PLAYER{pid, life_id + 1, spawn_idx, t_spawn_ms = now + 1500, invincible_until_ms = t_spawn_ms + 2000}.
- Respaldo: si en la vista del host la cadera lleva > 1.0 s mas alla de la zona + 200 px sin REQ_KO, o no llegan snapshots de ese jugador en 3 s, el host fuerza el KO.

ARMAS
- Aparicion: solo el host. EV_WEAPON_SPAWN{wid, type, x, y, t_ms}. Arma suelta = RigidBody2D solo en el host (mascara: mundo); en clientes, titere movido por el bloque de armas del paquete de estado.
- Recoger: detecta el dueno del jugador (su Area2D de recogida solapa el arma y no lleva otra) -> REQ_PICKUP{pid, wid}. Host acepta si el arma esta LOOSE, el jugador ALIVE sin arma y a <= radio + 120 px en su vista -> EV_WEAPON_PICKED{wid, pid, ammo}; si no, EV_DENIED{req_kind, id} solo al solicitante. Dos peticiones por la misma arma: gana la primera que llega al host. El cliente no predice la recogida.
- En mano: nodo visual hijo del segmento mano en todos los peers; sin cuerpo fisico.
- Soltar o lanzar: REQ_THROW{pid, dir} -> el host crea el arma suelta en la mano segun su vista -> EV_WEAPON_DROPPED{wid, x, y, vx, vy}. El golpe del arma lanzada (9 %) lo detecta el host y entra en el paso 2.
- KO o desconexion con arma: el host la suelta en la ultima posicion de la cadera.
- Disparo hitscan: el tirador hace el raycast en su pantalla (mundo + hurtboxes), dibuja el trazo y aplica su retroceso al instante; REQ_FIRE{pid, wid, shot_seq, origin, dir, seed, hits[]}. Host valida: arma en mano de ese pid, ammo > 0, cadencia, |origin - mano en su vista| <= 150 px -> ammo - 1, EV_SHOT{pid, wid, shot_seq, origin, dir, seed, ammo_after} y, por cada victima propuesta, paso 2 del golpe. Si no: EV_DENIED al tirador con la municion real.
- Proyectiles lentos: del host. EV_PROJECTILE_SPAWN{bid, type, owner_pid, x, y, vx, vy, t0_ms}. Cohete: trayectoria analitica que cada peer evalua con NetClock. Granada: RigidBody2D en el host + titere por el bloque de estado. Impacto y explosion solo los decide el host: EV_EXPLOSION{bid, x, y} + un EV_HIT por victima en el radio.
- Reflejo: lo decide el dueno de la victima (REFLECTED). El host elimina el proyectil y crea otro (bid nuevo, owner = victima, velocidad invertida, reflect_count + 1, maximo 3). Para hitscan, el host lanza el rayo de vuelta desde el punto de parry en su propia vista.

HABILIDADES
- Las que solo mueven el ragdoll propio (embestida, blink, caida del pisoton): inmediatas en el dueno, cooldown local con NetClock, REQ_ABILITY{pid, ability_id, t_ms, dir}; el host valida cooldown (tolerancia 100 ms) y difunde EV_ABILITY. Si no valida: se registra y se rechazan los REQ_HIT de esa habilidad; no se revierte el movimiento.
- Blink: tp_seq + 1. Burbuja: estado defensivo local, se resuelve en el paso 3.

TRAMPAS
- Detecta el dueno de la victima en su pantalla: REQ_HAZARD{pid, life_id, hazard_id}; host valida hazard_id y un cooldown por (pid, hazard) de 500 ms (laser 250 ms) -> EV_HIT con atacante = -1.
- Trampas moviles: posicion = funcion pura de (NetClock.now_ms() - round_start_ms). Cajas rompibles: EV_HAZARD_STATE del host.

HIT-STOP Y TIEMPO
- Prohibido Engine.time_scale != 1 y get_tree().paused en COUNTDOWN y PLAYING. Hit-stop por personaje en el dueno (60-120 ms, golpes >= 8 %), luego el impulso. Camara lenta solo en MATCH_END.

LATENCIA DEL KNOCKBACK (para que nadie lo trate como bug)
- La victima sale despedida lat(atacante -> host) + lat(host -> victima) despues del golpe. El atacante lo ve tras ~2 x RTT + 100 ms; el flinch local cubre ese hueco y se retira al llegar un snapshot con hit_ack >= seq.

## 5.6 - PlayerRegistry y varios jugadores locales por peer

PlayerRegistry (autoload). Solo el host escribe; se difunde ENTERA en cada cambio con EV_REGISTRY (menos de 100 B).

slots[4], indice = player_id (pid):
- state: EMPTY | JOINED | LEFT
- peer_id: int (dueno)
- local_idx: int 0-3 (indice del jugador dentro de su peer)
- color: int 0-3, unico (color = habilidad)
- ready: bool
- name: String (<= 16)

Solo local, nunca viaja: bindings[local_idx] = { device_type: KB1 | KB2 | PAD | SCRIPT, device_id: int }.

Flujo de union (identico en OFFLINE, donde sender = 1):
1. Un dispositivo sin asignar pulsa 'unirse' -> el peer reserva el local_idx libre mas bajo y envia REQ_ADD_PLAYER{local_idx, color_pref}.
2. Host: asigna el pid libre mas bajo, el color libre mas cercano al pedido y peer_id = sender. Sin hueco -> EV_DENIED al solicitante.
3. EV_REGISTRY a todos.
4. Cada peer: para cada slot con peer_id == multiplayer.get_unique_id(), InputRouter enlaza bindings[local_idx] con ese pid (acciones 'p{pid}_*').

Otras peticiones: REQ_REMOVE_PLAYER{pid}, REQ_SET_COLOR{pid, color}, REQ_SET_READY{pid, ready}.

Reglas:
- Al instanciar: node.set_multiplayer_authority(slots[pid].peer_id). Varios nodos pueden tener el mismo peer. Solo se usa para 'is_multiplayer_authority() == simulo este ragdoll'; ningun RPC depende de ella.
- El host exige slots[pid].peer_id == sender en toda peticion y en todo snapshot.
- player_id, peer_id y device_id son tres cosas distintas; nunca usar una por otra. Del peer_id solo se asume que el host es 1.
- Capacidad: 4 slots en total y 3 peers remotos como maximo; un peer puede ocupar varios slots.
- Arranque de partida: >= 2 slots JOINED y todos ready; lo pulsa el host.

## 5.6 - Ciclo de vida (NetManager.mode y RoundFlow.state)

> Implementado en 3c. Lo que vale es "Fases de partida y carga de nivel (3c)", mas arriba; las diferencias con
> este bloque: un solo evento `MATCH_PHASE` en vez de cinco, la fase vive en `MatchState.phase` (no hay
> `RoundFlow.state`), no se usa `refuse_new_connections` (se despide con motivo), el tope de `LOADING` echa con
> motivo en vez de cortar, y aun no hay `t_end_ms`, vidas ni ranking.

NetManager.mode: OFFLINE -> HOSTING (host() OK) | CONNECTING (join() OK) -> CLIENT (EV_WELCOME con version igual) -> OFFLINE (leave(), connection_failed, server_disconnected, version distinta).

RoundFlow.state (solo lo escribe el host; viaja en eventos): LOBBY -> LOADING -> COUNTDOWN -> PLAYING -> ROUND_END -> LOADING | MATCH_END -> LOBBY.

Escena: game.tscn es persistente desde el lobby, con hijos fijos Level, World/Players, World/Weapons, World/Projectiles. En red no se usa get_tree().change_scene_to_file; cambiar de mapa = sustituir el hijo de Level.

| Transicion | Quien | Que ocurre |
|---|---|---|
| entrar en LOBBY | host | multiplayer.multiplayer_peer.refuse_new_connections = false; ready = false en todos los slots |
| LOBBY -> LOADING | host | refuse_new_connections = true; EV_LOAD_LEVEL{round_idx, level_id, seed} |
| en LOADING | cada peer | SpawnManager.clear_world(); instancia el nivel bajo Level; REQ_LEVEL_LOADED{round_idx} |
| LOADING -> COUNTDOWN | host | cuando todos los peers respondieron (tope 10 s; despues expulsa a los que falten): EV_SPAWN_PLAYER por jugador + EV_ROUND_START{t_start_ms = now + 3000, t_end_ms = t_start_ms + 300000} |
| COUNTDOWN -> PLAYING | cada peer | cuando NetClock.now_ms() >= t_start_ms se desbloquea el input |
| PLAYING -> ROUND_END | host | queda <= 1 jugador con vidas o now >= t_end_ms: EV_ROUND_END{winner_pid}; deja de aceptar REQ de combate |
| ROUND_END -> LOADING o MATCH_END | host | a los 3 s: siguiente nivel, o EV_MATCH_END{t_ms, ranking} |
| MATCH_END -> LOBBY | host | EV_RETURN_LOBBY |

Desconexiones:
- Cliente se va o se cae (host recibe peer_disconnected(id)): en LOBBY, libera sus slots + EV_REGISTRY. En el resto: por cada pid de ese peer EV_DESPAWN_PLAYER, vidas = 0, suelta su arma, descarta sus golpes pendientes; deja de esperarle en LOADING; si queda <= 1 jugador con vidas -> ROUND_END. Los clientes no actuan sobre su propio peer_disconnected: esperan los eventos del host.
- Host se va o se cae (clientes reciben server_disconnected): leave() y menu principal con 'El anfitrion cerro la partida'. Sin migracion de host.
- Salida voluntaria y cierre de ventana (NOTIFICATION_WM_CLOSE_REQUEST): leave() antes de salir.
- Deteccion de cuelgue: timeout ENet (3000-8000 ms) en enet_transport.gd; ademas 2 s sin estado de un peer = icono de conexion; 8 s = el host lo expulsa con disconnect_peer.
- Sin pausa en online: el menu de pausa es una capa encima; la partida sigue.
- Fuera de v1: union a mitad de partida y reconexion.

## Fase 11 - Preparacion obligatoria desde la Fase 2 (para que cambiar de transporte sea cambiar el peer)

1. src/net/transport.gd (clase base): host(opts: Dictionary) -> Error, join(opts: Dictionary) -> Error, close() -> void, make_peer() -> MultiplayerPeer, rtt_ms(peer_id: int) -> int (-1 si no lo sabe), bytes_sent() -> int, display_name() -> String, tune_peer(peer_id: int) -> void. NetManager.host/join reciben transport_id (&"enet", &"steam", &"eos").
2. enet_transport.gd es el UNICO archivo que nombra ENetMultiplayerPeer, ENetConnection o ENetPacketPeer (estadisticas, set_timeout, set_bind_ip).
3. Ninguna IP ni puerto fuera del transporte: el lobby pasa a NetManager un texto 'destino' (ip:puerto en ENet, id de lobby en Steam/EOS).
4. Topologia estrella explicita: los clientes solo envian a peer 1 y el host reenvia. No depender de SceneMultiplayer.server_relay ni de is_server_relay_supported().
5. No depender de unreliable_ordered ni de canales para la correccion: cada snapshot lleva t_src y life_id y el receptor descarta lo viejo; todo lo critico va por un unico flujo reliable con event_seq. Los canales son solo una optimizacion.
6. Paquetes unreliable <= 1000 B.
7. RTT y reloj por ping/pong propio (NetClock), no por estadisticas del transporte.
8. Del peer id solo se asume que el host es 1; nunca se guarda en disco ni se muestra.
9. Nombre visible en PlayerRegistry.name, rellenado por transport.display_name() (texto del lobby en ENet, nombre de la plataforma en Steam/EOS).
10. refuse_new_connections, disconnect_peer y close solo a traves de la API base de MultiplayerPeer.
11. Sin referencias estaticas a clases de addons: steam_transport.gd / eos_transport.gd se cargan con load() solo si ClassDB.class_exists(&"SteamMultiplayerPeer") (o la clase de EOSG) y crean el peer con ClassDB.instantiate(). Asi el proyecto importa y pasa los tests sin el addon y con untyped_declaration = error.
12. El saludo de version (REQ_HELLO) es un mensaje del juego, no del transporte: funciona igual con cualquier peer.
13. run_net_pair se queda en ENet (para Steam hacen falta 2 cuentas en 2 maquinas): la capa Steam/EOS debe ser tan fina que solo necesite probar 'crear lobby, unirse, llegar a LOBBY del juego'.
14. Criterio de la Fase 11: 'ningun archivo fuera de src/net/ y ui/lobby cambia al anadir el transporte'.



## Armas (sub-fases 6a a 6c; `Protocol.VERSION` = 14)

Lo implementado en las sub-fases 6a1 a 6a3, tal cual esta en el codigo (sustituye, donde difiera, al apartado
ARMAS de la especificacion de arriba). **La version de protocolo no se subio en la copia de trabajo: hay que
subirla al integrar.** Numeros de mensaje nuevos, todos del 80 en adelante (`Protocol.Request` y
`Protocol.Event`); sus bytes estan en `src/weapons/weapon_messages.gd` (`WeaponMessages`).

### 6a1: armas sueltas

Todo en `WeaponAuthority` (nodo `Main/WeaponAuthority`), igual en local, en el host y en los clientes. Cada arma
tiene un numero (`weapon_id`, u16 desde 1, sin repetirse en la sesion) y un tipo (el id de su `WeaponData` en
`ContentDB`; 1 = pistola). La tabla de armas de cada proceso solo cambia al aplicar eventos del host.

| Mensaje | Bytes | Quien | Para que |
|---|---|---|---|
| `Event.WEAPON_SPAWN` (80) | arma u16, tipo u8, municion u16, x f32, y f32, hora de red u32 = 17 B | host -> todos, numerado | anuncia un arma nueva y la hora de red a la que aparece (el centro de su caja). El host lo envia `SPAWN_LEAD_MS` = 400 ms antes; cada proceso la crea al llegar esa hora |
| `Event.WEAPON_REST` (81) | arma u16, hora de red u32, x f32, y f32, giro f32 = 18 B | host -> todos, numerado | el arma se quedo quieta ahi (el host la congela). Posicion definitiva y exacta |
| `Event.WEAPON_GONE` (82) | arma u16, motivo u8 = 3 B | host -> todos, numerado | el arma deja de existir. Motivos (`WeaponMessages.GoneReason`): 1 se salio de la zona de muerte, 2 la quito el host |

Paquete de estado de armas (canal de estado, no fiable, host -> cada cliente; va aparte de los snapshots de
ragdoll, no dentro de su paquete):

| Offset | Campo |
|---|---|
| 0 | u8 marca `Protocol.STATE_PACKET_WEAPONS` = 0xF0 (como cuenta de snapshots seria imposible: asi `RagdollRelay` sabe que no es suyo y lo ignora) |
| 1-2 | u16 hora de red del tick (16 bits bajos, como en el snapshot) |
| 3 | u8: bits 0-6 = n (hasta 100); bit 7 = alguna de estas armas acaba de chocar con algo |
| 4... | n x (arma u16, s16 x, s16 y, s16 giro): posicion en cuartos de pixel y giro en 1/32767 de media vuelta |

- Sale cada 8 ticks de fisica (15 Hz) y solo lleva las armas sueltas que se mueven; con todas quietas no sale
  ningun paquete. Ademas sale uno fuera de turno en el tick en que un arma choca (cambio brusco de velocidad),
  con el bit 7 puesto: quien la dibuja tiene asi una posicion justo en el choque y no "corta la esquina".
  1 arma = 12 B; 100 armas = 804 B (tope `MAX_UNRELIABLE_BYTES` = 1000).
- Quien no es el host dibuja cada arma suelta en `now_ms() - retraso`, mezclando las dos posiciones que rodean
  esa hora (`LooseWeapon.Track`). El retraso lo lleva un `InterpDelay` comun a todas las armas, alimentado con la
  edad de cada paquete + 34 ms (el estado de armas llega cada 66 ms y no cada 33): 100 ms en una red buena,
  ~137 ms con `--net-sim=50,10,3`.
- Si se pierde un paquete en plena caida, el arma no se queda parada: se sigue su caida hasta 100 ms con la
  velocidad de sus dos ultimas posiciones y la gravedad del juego. Solo mientras no haya llegado ninguna
  posicion "de choque" (bit 7) de esa arma: despues rueda o resbala y la gravedad sola no dice donde estara.
  Y nunca a traves del mundo: quien la dibuja lanza un rayo de la ultima posicion conocida a la adelantada y
  la deja apoyada en el primer suelo o pared (el paquete perdido puede ser justo el del aterrizaje). Es la
  unica diferencia con los titeres, que nunca extrapolan.
- La posicion inicial (hora y sitio del `WEAPON_SPAWN`) y la final (`WEAPON_REST`) entran en la misma lista que
  las del canal de estado. Un `WEAPON_REST` descarta lo que hubiera con hora posterior.
- Una posicion de un arma que en ese proceso aun no esta suelta (su evento, que va por otro canal, no ha
  llegado) no es un error: se guardan hasta 8 por arma y se aplican cuando llega el evento.
- Al entrar en `LOADING` o en `LOBBY`, y al empezar o acabar una sesion, cada proceso borra sus armas por su
  cuenta (sin eventos). El contador de numeros de arma solo vuelve a 1 al cambiar de sesion.
- No hay union a mitad de partida, asi que no hace falta enviar la tabla de armas a quien entra.

### 6a2: recoger, soltar y lanzar

| Mensaje | Bytes | Quien | Para que |
|---|---|---|---|
| `Request.WEAPON_PICKUP` (80) | jugador u8, vida u8, arma u16 = 4 B | PC del jugador -> host | "mi jugador, que no lleva arma, toca esta arma suelta" (lo detecta su sensor; se envia solo) |
| `Request.WEAPON_THROW` (81) | jugador u8, vida u8, arma u16, direccion f32 x, f32 y = 12 B | PC del que la lleva -> host | lanzar (o soltar) el arma hacia donde apunta |
| `Event.WEAPON_PICKED` (83) | arma u16, jugador u8, vida u8, municion u16 = 6 B | host -> todos, numerado | ese jugador la lleva desde ahora: desaparece del suelo y se dibuja en su mano |
| `Event.WEAPON_DROPPED` (84) | arma u16, jugador u8 (quien la llevaba; 255 = nadie), marcas u8 (b0 lanzada), municion u16, x f32, y f32, giro f32, vx f32, vy f32, velocidad de giro f32, hora de red u32 = 34 B | host -> todos, numerado | el arma vuelve a estar suelta con ese estado inicial. Con b0, hace dano hasta su `WEAPON_SAFE`. Con jugador 255 y sin b0 sobre un arma que ya estaba suelta y quieta: el host la "despierta" porque se quedo sin apoyo (plataforma fantasma que se va, caja rota, plataforma movil que se aparta) y vuelve a caer desde donde estaba, sin velocidad; mismo formato |
| `Event.WEAPON_SAFE` (85) | arma u16, motivo u8 = 3 B | host -> todos, numerado | el arma lanzada ya no hace dano y se puede recoger. Motivos (`WeaponMessages.SafeReason`): 1 toco el mundo, 2 dio a un jugador, 3 paso su tiempo (1.5 s) |

- El host valida cada peticion y, si no vale, la descarta en silencio y cuenta el motivo
  (`WeaponAuthority.Discard`, en este orden): `MALFORMED`, `PHASE` (solo valen en PLAYING y ROUND_END),
  `NOT_OWNER` (el jugador no es de quien la envia), `PLAYER_LIFE` (no esta en juego o es otra vida),
  `ALREADY_ARMED`, `NOT_LOOSE` (el arma no existe, no ha aparecido o la lleva alguien), `FLYING` (va lanzada),
  `DISTANCE` (jugador y arma, tal como los ve el host, a mas de 150 px), `NOT_HOLDER` (lanzar un arma que no
  lleva) y `BAD_DIRECTION`. No hay `DENIED`: quien pide vuelve a intentarlo a los 300 ms si sigue tocandola.
- Dos peticiones por la misma arma: gana la primera que llega al host; la otra se descarta con `NOT_LOOSE`. Si
  los dos jugadores son del mismo proceso, salen igualmente las dos peticiones (se decide lo que quiere cada
  uno antes de enviar ninguna).
- Lanzar: el host crea el arma suelta 12 px por delante de la mano del que la lleva tal como EL lo ve
  (stickman o titere), con velocidad `direccion x throw_speed` y girando. Si entre el centro del jugador y ese
  punto hay mundo solido, sale del centro del jugador.
- Golpe del arma lanzada: lo detecta el host (un sensor del arma, mascara `hurtbox`, encendido solo mientras
  va lanzada) y lo abre con `CombatAuthority.host_open_hit`: mismo evento `HIT`, misma respuesta del dueno de
  la victima (`HIT`, `PARRIED` si su escudo cubre el punto de impacto, `VOID`) y mismo `HIT_COMMIT`.
  Un arma lanzada da como mucho a un jugador por lanzamiento y nunca a quien la lanzo.
- **Origen de un golpe** (`Protocol.HitSource`, en los bits 2-4 del byte de marcas del evento `HIT`; el evento
  sigue midiendo 29 B): 0 ataque sin arma (`attack_id` = ataque, `attack_seq` = numero de ataque), 1 arma
  lanzada (`attack_id` = tipo de arma, `attack_seq` = numero del arma), 2 disparo y 3 disparo devuelto (6a3).
  El castigo por golpe bloqueado (0.5 s sin atacar) solo se aplica con origen 0.
- Quien lleva un arma desaparece (reaparicion, baja, desconexion): en su siguiente tick el host difunde
  `WEAPON_DROPPED` sin marca, en el ultimo sitio donde vio su mano y sin velocidad.
- Snapshot: la marca `ARMED` (b5) va encendida mientras el jugador lleva un arma. El arma en la mano no viaja:
  cada proceso la dibuja con la pose del jugador (la punta del antebrazo cercano y su direccion).

### 6a3: pistola (disparos)

| Mensaje | Bytes | Quien | Para que |
|---|---|---|---|
| `Request.WEAPON_FIRE` (82) | jugador u8, vida u8, arma u16, numero de disparo u16, semilla u16 (para armas con dispersion; la pistola no la usa), origen f32 x, f32 y, direccion f32 x, f32 y, distancia f32 (donde acaba la bala segun el tirador), victima u8 (255 = nadie), vida de la victima u8 = 30 B | PC del tirador -> host | "he disparado desde aqui, hacia alla, y en mi pantalla da a este" |
| `Event.WEAPON_SHOT` (86) | arma u16, jugador u8 (quien dispara, o quien devuelve la bala), marcas u8 (b0 bala devuelta, b1 dio en algo), numero de disparo u16, municion que queda u16 (ABSOLUTA), origen f32 x, f32 y, direccion f32 x, f32 y, distancia f32, victima u8 (255 = nadie) = 29 B | host -> todos, numerado | el disparo vale: todos fijan la municion y dibujan el trazo (el proceso del tirador ya lo dibujo al apretar el gatillo y lo reconoce por su numero de disparo) |

- El tirador lanza el rayo en su proceso (`Hitscan.cast`): mascara mundo solido + hurtbox, con areas; se salta
  sus propios hurtbox; lo primero que toca gana. Las plataformas atravesables (capa `world_oneway`) no paran
  la bala. Antes, del pecho a la boca del canon: si ahi hay mundo solido, la bala se queda en el origen.
- El host descarta y cuenta (`WeaponAuthority.Discard`): lo comun (`MALFORMED`, `PHASE`, `NOT_OWNER`,
  `PLAYER_LIFE`), `NOT_HOLDER`, `BAD_DIRECTION`, `NOT_A_GUN`, `NO_AMMO`, `FIRE_RATE` (llega antes de la cadencia
  del arma menos 100 ms de tolerancia; la hora permitida avanza una cadencia por disparo aceptado, asi que a
  la larga nadie dispara mas deprisa que el arma), `ORIGIN` (origen a mas de 150 px de la mano del tirador: la
  que el host dibuja y, si el tirador es de otro PC, tambien la de su ultimo snapshot; al titere se le dibuja
  con 0.1 s de retraso o mas y tras un blink de 200 px su mano dibujada ya no vale), `VICTIM_FAR` (la cadera de la victima que dice, tal como la ve el host, a mas de 160 px de la
  linea de tiro o de la distancia que dice; o la victima es el propio tirador o no existe) y `BLOCKED` (mundo
  solido entre el origen y donde dice que dio, con 24 px de tolerancia). Una victima que ya no esta en la vida
  que dice el tirador no invalida el disparo: la bala sale y no da a nadie.
- Si vale: municion - 1, `WEAPON_SHOT` y, si hay victima, `CombatAuthority.host_open_hit` con origen 2
  (`SHOT`; `attack_id` = tipo de arma, `attack_seq` = numero de disparo). El % sube en el `HIT_COMMIT`, como en
  cualquier golpe.
- **Escudo y `REFLECTED`:** el PC que simula a la victima responde `REFLECTED` (ya estaba en el formato) si su
  escudo cubre al tirador; el host solo acepta ese resultado para golpes de origen `SHOT`. Al confirmarlo
  (`HIT_COMMIT` con `REFLECTED`, % sin cambios), el host lanza en su siguiente tick un rayo desde el punto de
  impacto por la misma linea hacia atras, saltandose los hurtbox de quien la devuelve. Difunde `WEAPON_SHOT`
  con b0 (jugador = quien la devuelve; la municion no cambia) y, si el rayo toca a un jugador, abre un golpe
  de origen 3 (`REFLECTED_SHOT`, atacante = quien la devolvio) con el mismo dano. **Un golpe de origen 3
  nunca se responde con `REFLECTED`** (contra un escudo es `PARRIED`): una bala rebota como mucho una vez y no
  hay bucle posible entre dos escudos.
- Sin balas el tirador no envia nada (clic en seco local). Lanzar un arma vacia vale.

### 6b: espada y lanza (sin mensajes nuevos)

- El golpe de un arma cuerpo a cuerpo es un `Request.HIT` normal (origen 0, `ATTACK`) con el `attack_id` del
  ataque del arma: 3 (espadazo) o 4 (lanzazo). Pasa por los 4 pasos de siempre; el escudo lo para (`PARRIED`) y
  el host castiga al atacante como con un punetazo.
- Descarte nuevo en `CombatAuthority.Discard`, al final: `WRONG_WEAPON`. El host pregunta a `WeaponAuthority`
  (`CombatAuthority.attack_gate` -> `host_can_use_attack(player_id, attack_id)`): el ataque de un arma solo vale
  si el atacante lleva esa arma; con cualquier arma en la mano no valen los punetazos. Se comprueba despues de
  la vida del atacante y antes de todo lo demas (victima, numero de ataque, cadencia, distancia).
- Ids nuevos que viajan por la red: ataques 3 y 4 (`ContentDB.ATTACK_SWORD`, `ATTACK_SPEAR`), armas 2 y 3
  (`WEAPON_SWORD`, `WEAPON_SPEAR`). Un proceso de una version anterior no los conoce: otro motivo para subir
  `Protocol.VERSION` al integrar.

### Sobre main (`2492a21`): `Protocol.VERSION = 11`

- Las armas van encima de la version 10 (reglas de partida: peticiones `KO` 70 y `SET_NAME` 71; eventos `KO` 70,
  `MATCH_STOCKS` 71, `INVINCIBLE` 72, `CROWN` 73). Los numeros de armas no cambian: peticiones 80 a 82 y
  eventos 80 a 86. La version sube a 11 (el numero final lo pone quien integre).
- Sin mensajes nuevos para convivir con las reglas: un KO o una eliminacion despawnea al jugador
  (`DESPAWN_PLAYER`) y el host suelta su arma en el tick siguiente (`WEAPON_DROPPED`, sin lanzar, donde vio su
  mano por ultima vez; si es fuera de la zona de muerte, `WEAPON_GONE` con motivo 1 acto seguido). Contra una
  victima invencible, `WEAPON_SHOT` se difunde igual (la bala se gasta) pero no hay `HIT`; un arma lanzada no
  abre golpe y sigue su camino.
- La municion que ensena el HUD sale de `WEAPON_SPAWN` / `WEAPON_PICKED` / `WEAPON_SHOT` (absoluta): no viaja
  nada nuevo.

### 6d: proyectiles y explosiones (lanzacohetes, lanzagranadas y propulsor)

**`Protocol.VERSION` no se ha tocado en la copia de trabajo (sigue en 14): hay que subirla al integrar.** Lo que
cambia en red: una peticion y cuatro eventos nuevos, un origen de golpe nuevo y tres ids de arma. Sus bytes estan
en `src/weapons/projectile_messages.gd` (`ProjectileMessages`). El rango pedido era 87-94, pero **el 90 y el 91
ya son de las habilidades** (`Request.ABILITY`, `Event.ABILITY` y `Event.ABILITY_DENIED`): se usan 87, 88, 89 y
92; el 93 y el 94 quedan libres.

| Mensaje | Bytes | Quien | Para que |
|---|---|---|---|
| `Request.WEAPON_LAUNCH` (87) | jugador u8, vida u8, arma u16, numero de disparo u16, origen f32 x, f32 y, direccion f32 x, f32 y = 22 B | PC del tirador -> host | "disparo el lanzador que llevo desde aqui, hacia alla" |
| `Event.PROJECTILE_FIRED` (87) | proyectil u16, arma u16, tipo de arma u8, jugador u8 (255 = nadie), numero de disparo u16, municion que queda u16 (ABSOLUTA), origen f32 x, f32 y, velocidad f32 x, f32 y, hora de red u32 = 30 B | host -> todos, numerado | sale un proyectil: es el primer tramo de su trayectoria. Todos fijan la municion y lo crean |
| `Event.PROJECTILE_BOUNCE` (88) | proyectil u16, indice del tramo u8 (1 = primer rebote; como mucho 31), marcas u8 (b0 rueda), origen f32 x, f32 y, velocidad f32 x, f32 y, hora de red u32 = 24 B | host -> todos, numerado | un tramo nuevo de su trayectoria: un rebote, echar a rodar o caerse de donde rodaba |
| `Event.PROJECTILE_END` (89) | proyectil u16, tipo de arma u8, motivo u8, x f32, y f32, hora de red u32 = 16 B | host -> todos, numerado | el proyectil deja de existir. Motivos (`ProjectileMessages.EndReason`): 1 choco con el mundo, 2 con un jugador, 3 se acabo la mecha, 4 se acabo su tiempo pegado (los cuatro **explotan** ahi); 5 se salio de la zona de muerte, 6 desaparecio el jugador al que iba pegado, 7 lo quito el host (sin explosion) |
| `Event.PROJECTILE_STUCK` (92) | proyectil u16, jugador u8 (a quien se pega; 255 = al mundo), vida u8, x f32, y f32, direccion f32 x, f32 y, hora de red u32 a la que se pego, hora de red u32 a la que explota = 28 B | host -> todos, numerado | el proyectil (propulsor) se queda pegado y empuja hacia `direccion` hasta esa hora |

- **Origen de golpe 4, `HitSource.EXPLOSION`** (en los 3 bits de marcas del evento `HIT`, que sigue midiendo
  29 B): `attack_id` = tipo de arma, `attack_seq` = numero del proyectil, punto de impacto = centro de la
  explosion. El atacante es quien disparo, o **nadie (255) si la victima es el propio tirador** (el host no abre
  golpes de un jugador a si mismo, y asi nadie se acredita su propio KO). El resultado `REFLECTED` no vale para
  este origen: un escudo que mira al centro responde `PARRIED` (sin castigo para nadie).
- **Ids de arma nuevos** (`ContentDB`): 20 lanzacohetes, 21 lanzagranadas, 22 propulsor. Viajan en
  `WEAPON_SPAWN` y en los mensajes de arriba. `WeaponData.Look` 30, 31 y 32 (no viajan; al juntarlo con la segunda tanda de armas de fuego, que usa 20-29, pasaron de 20-22 a 30-32).
- **La trayectoria no viaja tick a tick.** Es una cadena de tramos (`ProjectilePath`): cada tramo es un origen,
  una velocidad, una gravedad y la hora de red a la que empieza, y la posicion a cualquier hora posterior sale
  de una formula (parabola; rodando, un frenado exponencial). Por red solo van el primer tramo
  (`PROJECTILE_FIRED`), cada tramo nuevo (`PROJECTILE_BOUNCE`) y el final (`PROJECTILE_END`): una granada que
  rebota tres veces son 30 + 3 x 24 + 16 = 118 B en total, todos por el canal fiable.
- **Como sale el mismo rebote en todos los procesos.** Los choques con el mundo no se buscan "en el tick de cada
  uno" sino en pasos fijos de 1/120 s contados desde el inicio del tramo (el paso k va de k/120 s a (k+1)/120 s);
  en cada paso, un rayo de donde estaba a donde estaria, contra el mundo solido y contra las plataformas
  atravesables solo si cae sobre ellas. Cada proceso da los pasos que ya han vencido a su hora de red. Mismo
  tramo + misma geometria + mismos pasos = mismo punto, misma velocidad de salida y misma hora (en ms enteros),
  lleguen como lleguen los ticks de cada uno (test `test_stepping_a_grenade_bounces_the_same_however_the_steps_are_taken`).
  El host anuncia cada tramo; el cliente lo calcula por su cuenta antes de que llegue el aviso (para no dibujar
  la granada atravesando el suelo mientras viaja el mensaje) y, al llegar, lo compara: si coincide (0.5 px, 1 ms)
  sigue con el suyo; si no (una caja que alli aun no se habia roto), se queda con el del host.
- **Lo que solo decide el host:** tocar a un jugador (cada proceso ve a los demas con retraso), pegarse, explotar,
  salirse del nivel y a quien alcanza cada explosion. Para un cliente, un choque que haria explotar al proyectil
  solo lo deja quieto en ese punto hasta que llega el `PROJECTILE_END` (500 ms como mucho; despues sigue lo que
  diga el host).
- **Validacion de `WEAPON_LAUNCH`** (descartes de `WeaponAuthority.Discard`, sin motivos nuevos): lo comun
  (`MALFORMED`, `PHASE`, `NOT_OWNER`, `PLAYER_LIFE`), `NOT_HOLDER`, `BAD_DIRECTION`, `NOT_A_GUN` (lo que lleva no
  es un lanzador; y al reves, un `WEAPON_FIRE` con un lanzador), `NO_AMMO`, `FIRE_RATE` y `ORIGIN` (a mas de
  150 px de su mano). La velocidad la pone el host (direccion normalizada x `speed` del arma) y la hora de
  salida es la del host al aceptar la peticion.
- **Explosion:** al difundir un `PROJECTILE_END` de los que explotan, el host abre un golpe por jugador dentro
  del radio y a la vista (`CombatAuthority.host_open_hit`), en orden de `player_id`, y despues difunde
  `TRAP_STATE` (el evento de siempre) por cada caja rompible dentro del radio. Contra un invencible, o fuera de
  `PLAYING`, la explosion se ve pero no abre golpe.
- **Pegado:** el empuje lo aplica el proceso que simula al jugador que lo lleva, en cada tick mientras la hora
  de red sea menor que la del evento y siga en esa vida. No viaja nada mas: el movimiento llega por los
  snapshots de siempre.
- Al entrar en `LOADING` o en `LOBBY`, y al empezar o acabar una sesion, cada proceso borra sus proyectiles
  (sin eventos).
### Armas de fuego, segunda tanda (copia `guns2`, ids de arma 10 a 19; ids de mensaje 95 a 99 reservados)

Revolver, Desert Eagle, AK-47, M1, escopeta militar, M16, pistola dorada, minigun, laser y Bouncer. Los ids de
arma 10 a 19 viajan en `WEAPON_SPAWN` (tipo u8) como los de antes: un proceso de una version anterior no los
conoce (otro motivo para subir `Protocol.VERSION`; el numero lo pone quien integre). **Lo nuevo en la red, sin
cambiar el tamano de ningun mensaje que ya existia:**

| Mensaje | Que cambia |
|---|---|
| `Request.WEAPON_FIRE` (82), 30 B | El campo u16 que era el numero de perdigon (`WeaponMessages.Fire.pellet`) es ahora el "orden" de la bala: **sin la marca b15 vale tal cual** (numero de perdigon, 0 a 15), como siempre. **Con b15** (solo una bala de rafaga de orden 1 en adelante): b8-b14 = orden de la bala dentro de la rafaga (`Fire.burst`, 1 o 2 en el M16) y b0-b7 = perdigon. La primera bala de una rafaga va con b15 apagada y pasa por municion y cadencia como cualquier disparo |
| `Event.WEAPON_SHOT` (86), 29 B o 30 + 8n B | Marca nueva **b3** (`SHOT_FLAG_PATH`): detras de los 29 bytes de siempre van n u8 (1 a 8) y n puntos (f32 x, f32 y): los rebotes de la bala y, el ultimo, donde acaba. `distancia` es el recorrido entero y `direccion`, la del primer tramo. Sin b3 el mensaje es identico al de antes. Un 29 B con b3, o un 30 + 8n con n distinto del que dice, no vale (`Shot.valid = false`) |
| ~~`Event.WEAPON_WAKE` (95)~~ | **Quitado en la version 16** (ver abajo): el empujon del laser a un arma suelta viaja ahora como un `WEAPON_DROPPED` sin dueno, el mismo mensaje con el que el host despierta un arma que se quedo sin apoyo. El 95 queda libre |

- **Rafaga (M16, `GunHost`).** Cada pulsacion saca 3 balas con 4 ticks entre ellas; cada una es un disparo entero
  (su `WEAPON_FIRE`, su `WEAPON_SHOT` con municion absoluta, fogonazo y sonido). El host acepta la bala de orden
  k (1 o 2) solo si hay una rafaga abierta de esa arma, es la que toca (en orden), llega antes de `BURST_STALE_MS`
  = 450 ms desde la anterior y queda municion. Si no: `Discard.BURST` (descarte nuevo, el ultimo de la lista). La
  cadencia (30 ticks) se cuenta del INICIO de una rafaga al inicio de la siguiente, con la tolerancia de siempre
  (`FIRE_RATE`).
- **Municion infinita (pistola dorada).** `WeaponData.infinite_ammo`: el host no resta (`WEAPON_SHOT.municion`
  es la misma) y no exige balas (`NO_AMMO` no aplica). El HUD escribe `INF`.
- **Explosion de la bala (pistola dorada).** Sin mensaje propio: cuando un disparo con `blast_radius` acaba en algo
  (mundo o jugador), el host abre un golpe de origen **`EXPLOSION`** (4; `attack_id` = tipo de arma, `attack_seq` =
  numero de disparo) a cada jugador a 70 px o menos del punto final (del punto de su cuerpo mas cercano: cabeza,
  pecho o cadera, tal como lo ve el host) y sin pared de por medio, salvo a quien ya recibio la bala. Al propio
  tirador se le abre **sin atacante** (`attacker_id` = -1, como las trampas). Es la misma cuenta que la explosion
  de un proyectil (`Explosion.host_open_hits`), con el dano igual en todo el radio y el angulo de salida fijo del
  arma. (Hasta la integracion con las explosivas era de origen `SHOT`, contaba solo la cadera y no miraba paredes.)
  Los procesos dibujan la chispa al llegar `WEAPON_SHOT` (marca b1, el arma tiene explosion).
- **Bala que rebota (Bouncer, `BulletPath`).** El tirador calcula el recorrido contra el mundo solido y los
  hurtbox (el primer tramo se salta los propios; los siguientes no), manda en `WEAPON_FIRE` el recorrido entero
  como `distancia` y a quien da. **El host recalcula el recorrido solo con el mundo solido** y: descarta con
  `BLOCKED` si la distancia pasa de lo que mide su recorrido mas 24 px; con `VICTIM_FAR` si la cadera de la
  victima esta a mas de 160 px del punto del recorrido al que dice haber llegado, o si la victima es el propio
  tirador y la bala no ha rebotado todavia. Si vale, difunde los puntos del recorrido del HOST (recortado a la
  distancia): los demas procesos dibujan lo que decidio el host, no lo que calcularian. Una bala que se da a si
  misma abre un golpe sin atacante y no se devuelve con el escudo. Para los demas, una bala que da a otro tras
  rebotar se devuelve con el escudo como siempre, por la linea de su ultimo tramo, sin rebotar.
- **Sin mensajes para el resto:** el empuje al tirador (`recoil_thrust`, minigun y los fusiles) lo aplica el PC
  del tirador a su propio cuerpo (`Stickman.apply_thrust`) y viaja en el snapshot; la imprecision de la minigun
  es un patron fijo por numero de disparo en el PC del tirador (el host nunca comprueba hacia donde apunta, solo
  que la linea de tiro es posible).

### Por internet con Epic Online Services (sub-fase 11c, 2026-10-19; `Protocol.VERSION` sigue en 20)

EOS solo cambia por donde viajan los mensajes: el juego, el saludo de version y todo lo demas son los de siempre.

- **Transporte:** `src/net/transports/eos_transport.gd` (`EosTransport`), el peer nativo `EOSGMultiplayerPeer` de
  EOSG (P2P de EOS, con relay de Epic si no hay conexion directa). Socket `SSBGAME`. El host hace
  `create_server(socket)` y el cliente `create_client(socket, id de jugador de EOS del host)`; el `address` del
  transporte es ese id y el puerto no se usa. `NetManager.use_transport(t)` lo elige para la siguiente sesion; al
  cerrarla, o si no se puede abrir, vuelve a ENet.
- **Sala y codigo:** `src/net/transports/eos_room.gd` (`EosRoom`). Quien crea entra en EOS (`EosService`, anonimo
  con Device ID) y crea una sala de EOS ("lobby") con `lobby_id` = `SSB-` + codigo (6 caracteres de
  `ABCDEFGHJKLMNPQRSTUVWXYZ23456789`), `bucket_id` `ssb`, 4 plazas, publica, sin presencia (pide cuenta de Epic)
  ni sala de voz. Si el id ya existe (`EOS_Lobby_LobbyAlreadyExists`, 9002) prueba otro codigo (3 veces). Quien se
  une busca la sala por su id, lee `lobby_owner_user_id` y se conecta a el; no entra en la sala. La sala se
  borra al cerrar la sesion o justo antes de que se cierre la plataforma de EOS.
- **Lo que no viaja:** ninguna IP. La partida por internet no se anuncia en la red local (`LanDiscovery`).
- Las pruebas de red automaticas siguen con ENet (regla 13 de la Fase 11): dos procesos del mismo PC entran en
  EOS con el mismo Device ID y no pueden conectarse entre si. `sc_eos_room` (a mano) prueba crear la sala y
  encontrarla desde otro proceso.
