# Revision del plan: lente red

> Material de apoyo generado el 2026-10-07 por agentes de investigacion. **Si contradice `docs/PLAN.md`, manda `docs/PLAN.md`.**
> Nada de esto se ejecuto en Godot: los datos marcados como no verificados se comprueban en la sub-fase que los usa.

## Veredicto

El modelo hibrido (dueno simula, remotos titeres, host arbitra) es correcto y viable en Godot 4.7.2, y las piezas de API que cita el borrador existen. Pero 5.6 es una declaracion de intenciones, no una especificacion: tal como esta, las Fases 2, 4 y 5 obligan a rehacer trabajo. Hay 5 bloqueos: (1) el titere como RigidBody2D congelado, sin reglas, justo en la zona de la regresion de 4.7; (2) capas que hacen chocar titeres con el ragdoll dinamico local; (3) spawns y RPC sobre nodos dinamicos sin orden respecto a los eventos; (4) 'el mismo codigo en local' falla con RPC call_remote hacia uno mismo y con peer null; (5) nadie resuelve la defensa (parry/burbuja), lo que rompe el protocolo de golpe al llegar la Fase 5. Faltan ademas: escala del int16, kbps reales (28 en cable, no 18), reloj de red, algoritmo de interpolacion, reglas de carrera de armas/KO/habilidades/trampas, hit-stop sin Engine.time_scale, flujo de lobby/carga/desconexion y el diseno del par de pruebas (no puede usar --fixed-fps ni el _console.exe). Nada exige quitar ni retrasar el online: se arregla fijando un protocolo unico (6 RPC en NetManager, eventos con event_seq, snapshot de 74 B), titeres sin fisica y partiendo la Fase 2 en 5 sub-fases con metricas automaticas. No ejecute nada: lo propuesto sale de la doc 4.7 y del codigo fuente de la rama 4.7 y hay que validarlo en las sub-fases 2a-2e.

## Problemas

### [blocker] 5.6 Autoridad (titeres) + 5.3 Dibujo + Fase 2

El titere se define solo como 'cuerpos con freeze=true + FREEZE_MODE_KINEMATIC movidos por puppet_driver'. No dice en que callback se escribe el transform, que pasa con los 10 PinJoint2D ni con los scripts de musculos/equilibrio/locomocion, ni como se comporta en Rapier si gana el spike. Ademas 5.3 ata el dibujo a 'un Line2D hijo de cada cuerpo', lo que obliga a que el titere tenga 11 RigidBody2D.

- **Evidencia:** rigid_body_2d.cpp (rama 4.7), _sync_body_state: 'Transform2D new_transform = p_state->get_transform(); if (likely(new_transform != get_global_transform())) { set_global_transform(new_transform); }' sin excepcion para freeze cinematico (es el cambio del PR #118080 que la investigacion senala como causa del issue #120671 citado en el hallazgo 3 del plan). Un cuerpo BODY_MODE_KINEMATIC no adopta el transform escrito hasta el siguiente step y las consultas de estado se vuelcan antes de _physics_process: si se escribe desde _process, el nodo vuelve un tick al valor viejo (tiron). Es lectura de codigo, no ejecutado. godot_joints_2d.cpp: GodotPinJoint2D::setup devuelve false si ninguno de los dos cuerpos es dinamico (en Godot Physics el joint entre dos cinematicos no hace nada; en Rapier 0.36 no esta verificado). https://github.com/godotengine/godot/blob/4.7/scene/2d/physics/rigid_body_2d.cpp
- **Arreglo:** Titere SIN RigidBody2D ni joints. (1) Nueva escena src/stickman/stickman_puppet.tscn: Node2D raiz fija + StickmanView + Area2D hurtbox (torso) + Area2D de recogida. (2) Cambiar 5.3 Dibujo: StickmanView ya no cuelga de cada cuerpo; tiene sus 11 Line2D y un metodo set_pose(pose: PackedFloat32Array) con 33 floats (x, y, rot por segmento, orden fijo Segment.ID). El ragdoll propio llama set_pose desde sus cuerpos en _physics_process; el titere, desde puppet_driver en _process. (3) ragdoll_codec.encode(pose) -> PackedByteArray y decode(bytes) -> pose: el codec no conoce nodos. (4) SpawnManager instancia stickman.tscn si slots[pid].peer_id == multiplayer.get_unique_id() y stickman_puppet.tscn en caso contrario. Alternativa solo si se quiere una unica escena: antes de add_child, en cada cuerpo freeze_mode = FREEZE_MODE_KINEMATIC, freeze = true, collision_layer = 0, collision_mask = 0; queue_free() de los 10 PinJoint2D; set_physics_process(false) en musculos, balance, locomotion y joint_limits; escribir global_transform SOLO en _physics_process y en todos los ticks; repetir la prueba con Rapier antes de darlo por bueno.

### [blocker] 5.4 Capas de colision

La tabla hace chocar 'cuerpo jugador 1-4' con 'los otros 3 jugadores' y con 'armas sueltas'. En red los otros jugadores son titeres y las armas sueltas las simula el host: es una colision entre algo movido por la red (sin masa finita) y el ragdoll dinamico local.

- **Evidencia:** Un titere solido no puede ser empujado: aplasta al ragdoll local contra paredes y le transmite la velocidad derivada de cada salto de interpolacion (perder 2 paquetes seguidos = un 'golpe fantasma' que no paso por el host). El resultado es distinto en cada pantalla (en A el titere de B empuja a A; en B el titere de A empuja a B) y ninguno puede frenar al otro. Con armas sueltas: el host las patea con su ragdoll dinamico; los clientes solo ven un titere del arma y no pueden moverla.
- **Arreglo:** Sustituir las filas 2-7 de 5.4 por: capa 2 'cuerpos de jugador' (todos los jugadores) con mascara = 1 (mundo) unicamente -> sin auto-colision y sin colision entre jugadores; capas 3-5 libres; capa 6 'armas sueltas' con mascara = 1; capa 7 'proyectiles' con mascara = 1. Toda interaccion jugador-jugador y arma-jugador pasa por Area2D (capas 8/9/10) + evento validado por el host. Borrar la frase 'Un jugador no enmascara su propia capa'. Anadir a la seccion 9: 'colision solida entre cuerpos de jugadores distintos'. Si mas adelante se quiere el empujon de Stick Fight: fuerza de separacion suave que aplica el DUENO a su propia cadera cuando su hurtbox solapa la de un titere (aceleracion = 30 * solape_px, tope 400 px/s2), nunca colision solida.

### [blocker] 5.6 Red + 5.2 spawn_manager.gd + Fase 2

No se define como se crean y destruyen jugadores, armas y proyectiles en red (MultiplayerSpawner o RPC), ni en que nodo viven los @rpc, ni como se nombran los nodos. Las opciones 'por defecto' chocan con el resto del plan.

- **Evidencia:** (a) MultiplayerSpawner envia sus spawns por canal 0 reliable (scene_replication_interface.cpp, _send_raw: set_transfer_channel(0)); 5.6 pone los eventos en 'otro canal' y ENet solo ordena dentro de un canal: 'arma recogida w7' puede llegar antes que el spawn de w7. (b) Hallazgo 3: respawn = destruir e instanciar; queue_free no saca el nodo hasta fin de frame y el nuevo con el mismo nombre se renombra en el host -> rutas distintas entre peers. (c) Con @rpc en el nodo del stickman, los snapshots unreliable en vuelo tras el despawn dan 'Invalid packet received. Requested node was not found.' y rompen el criterio 'sin errores en el log' de la Fase 2; ademas, hasta que cada peer confirma el path cache de un nodo nuevo, cada paquete lleva la ruta completa. https://github.com/godotengine/godot/blob/4.7/modules/multiplayer/scene_rpc_interface.cpp
- **Arreglo:** Regla en 5.6: 'Ningun @rpc en nodos dinamicos. Los 6 @rpc del juego viven en el autoload NetManager (/root/NetManager)'. Spawns y despawns son eventos del host en el MISMO flujo reliable (canal 0) que golpes, KO y armas, numerados con event_seq: EV_SPAWN_PLAYER{pid, life_id, spawn_idx, t_spawn_ms, invincible_until_ms}, EV_DESPAWN_PLAYER{pid, life_id}, EV_WEAPON_SPAWN{wid, type, x, y, t_ms}, EV_WEAPON_DESPAWN{wid}, EV_PROJECTILE_SPAWN{bid, ...}. SpawnManager los ejecuta en cada peer y mantiene players[pid] y weapons[wid] (busqueda por diccionario, nunca get_node por nombre). Nombres: 'P%d_L%d' % [pid, life_id], 'W%d' % wid, 'B%d' % bid; ids del host, crecientes, nunca reutilizados en la partida. No usar MultiplayerSpawner ni MultiplayerSynchronizer (su ventaja es la union a mitad de partida, que queda fuera de v1). Si aun asi se elige MultiplayerSpawner: eventos en canal 0, spawn_function + spawn({pid, peer, life}) y barrera REQ_LEVEL_LOADED antes del primer spawn.

### [blocker] 5.6 Transporte ('el modo local ejecuta el mismo codigo que el host')

Es cierto para is_server() y get_unique_id(), pero con los RPC tal como estan descritos ('RPC reliable', modo por defecto call_remote) fallan el modo local y el propio host, y hay tres formas de quedarse sin peer valido.

- **Evidencia:** scene_rpc_interface.cpp 4.7, rpcp: error "RPC '<metodo>' on yourself is not allowed by selected mode." cuando el destino es uno mismo y el RPC no es call_local: toda peticion al host hecha con rpc_id(1, ...) falla en local y en el host. En la llamada local via rpc el motor fija el remitente al id propio (set_remote_sender_override(get_unique_id())); fuera de un RPC o tras await, get_remote_sender_id() devuelve 0 (doc MultiplayerAPI 4.7). scene_multiplayer.cpp: set_multiplayer_peer(null) se acepta y is_server() pasa a false; la doc 4.7 cierra la red con multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new(). Tras connection_failed el ENetMultiplayerPeer sigue asignado. Asignar un peer cuyo create_* fallo da 'Supplied MultiplayerPeer must be connecting or connected.' https://docs.godotengine.org/en/4.7/tutorials/networking/high_level_multiplayer.html
- **Arreglo:** Anadir a 5.6: (1) Peticion peer->host: @rpc("any_peer", "call_local", "reliable", 0) y siempre rpc_id(1, ...). Difusion host->todos: @rpc("authority", "call_local", "reliable", 0) con .rpc(...). (2) Nunca llamar a un _rx_* como funcion normal; la primera linea del receptor es 'var sender := multiplayer.get_remote_sender_id()', antes de cualquier await. (3) Los RPC de estado son call_remote: el host/local no se envia estado a si mismo ('if multiplayer.is_server(): return' en el envio cliente->host). (4) NetManager.leave(), connection_failed y server_disconnected hacen, en este orden: SpawnManager.clear_world(); multiplayer.multiplayer_peer.close(); multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new(). Prohibido '= null'. (5) Comprobar el Error de create_server/create_client antes de asignar el peer. (6) NetManager.mode en {OFFLINE, HOSTING, CONNECTING, CLIENT}; en CONNECTING no corre logica de partida. (7) Test GUT tests/unit/test_offline_flow.gd: en OFFLINE, add_player -> spawn -> golpe -> KO -> respawn recorre los mismos _rx_request/_rx_event sin errores.

### [blocker] 5.6 Eventos/Golpe + Fase 4 + Fase 5 (parry) + Fase 7 (burbuja)

El flujo de golpe no dice quien resuelve la defensa (parry de 0.2 s, burbuja reflectora, reflejo de proyectiles). Con 'el host valida y fija dano y knockback' la decide el host con su vista retrasada de la victima.

- **Evidencia:** El defensor ve el golpe con lat(atacante->host) + lat(host->defensor) + 100 ms de buffer de retraso y su parry tarda otro lat(defensor->host) en llegar: cuando el host lo recibe ya confirmo el golpe; un parry hecho a tiempo en pantalla falla siempre con ping apreciable. Stick Fight tiene un paquete propio playerForceAddedAndBlock y ROUNDS resuelve el bloqueo en la pantalla del rival (investigacion, area multiplayer). Si la Fase 4 implementa el flujo de 2 pasos, la Fase 5 obliga a rehacer protocolo, codec de eventos y tests.
- **Arreglo:** Fijar desde la Fase 4 el golpe en 3 pasos (bloque 'Protocolo de eventos'): REQ_HIT (dueno del atacante -> host) / EV_HIT (host -> todos; el dueno de la victima decide HIT, PARRIED, REFLECTED o VOID con su estado local y aplica el impulso en ese mismo tick) / REQ_HIT_RESULT (dueno de la victima -> host) / EV_HIT_COMMIT (host -> todos, con el % absoluto). Frase para 5.6: 'el ataque se decide en la pantalla del atacante, la defensa en la del defensor, y el dano y las vidas solo los escribe el host'. Invencibilidad de respawn: la decide el host (invincible_until_ms). Sin REQ_HIT_RESULT en 400 ms el host confirma como HIT. En la Fase 4 el dueno de la victima responde siempre HIT o VOID; la Fase 5 solo anade PARRIED y REFLECTED.

### [major] 5.6 Estado del ragdoll (11 x int16 x,y,rot a 30 Hz, ~75 B, ~18 kbps)

No se define la escala del int16 ni la cabecera, y los 18 kbps son solo payload. El criterio '< 40 kbps por jugador' de la Fase 2 no dice donde se mide.

- **Evidencia:** int16 = +/-32767 unidades. A 1 unidad/px sobra rango pero el error es +/-0.5 px por cuerpo (temblor visible en lineas finas con zoom 1.1); a 1/8 px el rango es +/-4095 px y un nivel de varios miles de px con zonas de muerte fuera de camara (zoom 0.45 -> 4267x2400 px visibles) lo desborda. Calculo propio en cable, 1 jugador a 30 Hz: 75 B (1 + 74) + 3 B cabecera RPC (meta + id de nodo + id de metodo; un unico argumento PackedByteArray viaja sin cabecera Variant) + 8 B comando ENet unreliable + 4 B cabecera ENet + 28 B UDP/IPv4 = 118 B -> 3540 B/s = 28.3 kbps. Con Tailscale (+60 B de WireGuard) 178 B -> 42.7 kbps: supera el criterio sin que haya ningun fallo. Host con 4 peers de 1 jugador: baja 3 x 28 = 85 kbps; sube 3 x 266 B x 30 = 191 kbps.
- **Arreglo:** Pegar el bloque 'Formato del snapshot'. POS_SCALE = 4.0 (0.25 px, rango +/-8191 px, error maximo 0.125 px); regla de niveles: toda la geometria y las zonas de muerte dentro de +/-8000 px del origen, comprobado por un test al cargar cada nivel; el codec satura con clampi. ROT: round(wrapf(rot, -PI, PI) * 32767.0 / PI). Sustituir '~75 bytes -> ~18 kbps por jugador' por '74 B por jugador; ~28 kbps en cable por jugador y enlace (ENet + UDP + IP incluidos)'. Criterio Fase 2: '<= 26 kbps de subida en un cliente con 1 jugador, medido con (multiplayer.multiplayer_peer as ENetMultiplayerPeer).host.pop_statistic(ENetConnection.HOST_TOTAL_SENT_DATA) * 8 / segundos' (esperado 21.6 kbps + pings).

### [major] 5.6 ('canal propio unreliable_ordered', 'RPC reliable, otro canal')

No se declaran los indices de canal, ni su relacion con los canales de ENet, ni el limite de tamano de paquete. El dato de 1350 B heredado de la investigacion no aplica a RPC.

- **Evidencia:** enet_multiplayer_peer.h/.cpp 4.7: SYSCH_RELIABLE = 0, SYSCH_UNRELIABLE = 1, SYSCH_MAX = 2; transfer_channel 0 -> canal ENet 0 (reliable) o 1 (los dos modos unreliable); transfer_channel N>0 -> 'channel = SYSCH_MAX + tr_channel - 1', compartido por los tres modos. create_server(port, max_clients = 32, max_channels = 0, ...) y create_client(address, port, channel_count = 0, ...); Godot suma SYSCH_MAX a los canales pedidos. thirdparty/enet (1.3.18): ENET_HOST_DEFAULT_MTU = 1392; por encima, los unreliable se fragmentan sin fiabilidad y Godot emite un aviso. 1350 es max_sync_packet_size de MultiplayerSynchronizer (doc SceneMultiplayer 4.7). La doc de @rpc: el canal es el 4o argumento y debe ir el ultimo. https://github.com/godotengine/godot/blob/4.7/modules/enet/enet_multiplayer_peer.cpp
- **Arreglo:** Pegar el bloque 'Transporte, canales y los 6 RPC': CH_EVENTS = 0 (reliable), CH_STATE = 1 (unreliable_ordered), CH_CLOCK = 2 (unreliable); create_server(port, 3, 2) y create_client(ip, port, 2). En las anotaciones @rpc el canal va como literal entero (0, 1, 2) con comentario, no como constante con nombre. Regla: no mezclar reliable y unreliable en un mismo canal N>0. Regla de tamano: ningun paquete unreliable > 1000 B (assert en el codec), margen para Tailscale (MTU 1280) y Steam (~1200).

### [major] 5.6 ('interpolando un buffer de ~100 ms') + net_manager.gd ('reloj de red')

El reloj de red y la interpolacion se nombran pero no se especifican: como se sincroniza el reloj, con que se sella un snapshot, que hace el titere si falta un paquete, como se evita interpolar a traves de un teletransporte (blink, respawn) y que retraso total se espera.

- **Evidencia:** Sin sello de origen y reloj comun no se puede interpolar bien (los paquetes llegan a rafagas) ni fechar eventos (inicio de ronda, invencibilidad, cooldowns, trampas moviles). La fisica a 120 Hz se ejecuta a rafagas dentro de cada frame de render: sellar con el reloj de pared del momento de envio mete un error de hasta 1 frame (a 600 px/s y 144 Hz, ~4 px).
- **Arreglo:** Pegar el bloque 'NetClock y puppet_driver'. Resumen: ping/pong por CH_CLOCK (5 muestras cada 100 ms al conectar, luego 1 cada 500 ms), offset de la muestra de menor RTT entre las 8 ultimas, correccion maxima 1 ms/frame salvo salto > 100 ms; snapshot cada 4 ticks de fisica sellado con tiempo de simulacion; render_ms = NetClock.now_ms() - 100; interpolacion lineal de x,y y lerp_angle de rot; underrun = mantener la ultima pose sin extrapolar; tp_seq distinto = no interpolar; life_id distinto = descartar. Retraso esperado de un rival = lat(dueno->host) + lat(host->yo) + 100 ms + hasta 33 ms.

### [major] Fase 2 ('Hecho cuando': error medio del titere < 12 px; < 40 kbps)

El criterio de error no es medible tal como esta: no dice contra que se compara ni en que instante.

- **Evidencia:** Sin alinear tiempos, un rival a 600 px/s con ~130 ms de retraso esta a ~80 px de su posicion real (fallaria siempre). Alineando tiempos el error esperado es < 1 px (cuantizacion 0.125 px + interpolacion lineal a 33 ms: a*dt^2/8 = 3000*0.033^2/8 = 0.4 px), asi que 12 px no detectaria un codec roto ni un reloj mal sincronizado.
- **Arreglo:** Sustituir por: 'error alineado en tiempo (cadera del titere en su t_src frente a la cadera real del dueno interpolada en ese t_src): media <= 2 px, p95 <= 6 px, max <= 25 px en localhost; con --net-sim=50,10,3: media <= 4 px, p95 <= 15 px. Retraso efectivo medio del titere <= 150 ms en localhost. Underruns del buffer: 0 en localhost, <= 2 por segundo con net-sim. Subida del cliente <= 26 kbps (ENet). |reloj host - reloj cliente| <= 10 ms. 0 lineas SCRIPT ERROR / ERROR: en los logs de ambos'. La parte manual con clumsy queda como comprobacion de sensacion, no como criterio de paso.

### [major] 5.6 Eventos/Golpe + Fase 4 (combat_authority.gd)

Carreras sin regla: (a) quien detecta el solape cuando el atacante es remoto (pueden proponer dos peers el mismo golpe); (b) el mismo ataque solapa varios frames -> propuestas duplicadas; (c) golpe a un jugador que ya murio o reaparecio en el host; (d) 'validar distancia' sin numero y con dos vistas retrasadas; (e) el knockback llega tarde y el atacante tarda ~2 x RTT + 100 ms en ver volar al rival.

- **Evidencia:** El atacante golpea a un titere que va lat + 100 ms por detras; el host ve a ambos retrasados; a 2500 px/s y 250 ms de retraso combinado la discrepancia de posicion supera 600 px: una tolerancia 'ajustada' rechaza golpes legitimos y una amplia no valida nada. El plan declara partidas privadas entre amigos (riesgo de trampas aceptado en la seccion 8).
- **Arreglo:** Reglas (detalle en 'Protocolo de eventos'): (a) solo detecta el peer dueno del atacante; en titeres hitbox.monitoring = false. (b) attack_seq u16 por atacante, +1 por ataque iniciado; una peticion por (attack_seq, victima); el host descarta (atacante, attack_seq, victima) repetidos. (c) REQ_HIT lleva victim_life; el host descarta si la victima no esta ALIVE, si victim_life != vida actual o si now < invincible_until; descarte silencioso con contador, no push_error. (d) saneado unico: distancia cadera-cadera en la vista del host <= attack.reach_px + 250, y cooldown del ataque con 100 ms de tolerancia. (e) EV_HIT lleva kb_vec y hitstun ya calculados por el host y EV_HIT_COMMIT el % absoluto; al detectar, el atacante muestra de inmediato chispa, sonido, su propio hit-stop y un 'flinch' visual del titere (12 px en la direccion del golpe, decae en 150 ms) que se retira cuando llega un snapshot con hit_ack >= seq.

### [major] 5.6 Eventos/KO

'El dueno detecta su salida por la zona de muerte -> el host confirma' deja sin dueno: cliente colgado o lento que nunca informa, KO que se cruza con un golpe pendiente, snapshots de la vida anterior que llegan tras el respawn, a quien se acredita el KO y quien elige punto y momento de reaparicion.

- **Evidencia:** El respawn es destruir e instanciar (hallazgo 3); sin un identificador de vida, un snapshot o un EV_HIT tardio se aplica al ragdoll nuevo.
- **Arreglo:** KO: (1) el dueno detecta (cadera fuera de la zona de muerte), envia REQ_KO{pid, life_id} y deja de simular y de enviar esa vida. (2) Host: si life_id es la actual y el jugador esta ALIVE -> stocks - 1, acredita al atacante del ultimo EV_HIT_COMMIT de los ultimos 5 s, EV_KO{pid, life_id, killer_pid, stocks_after}; si quedan vidas, EV_SPAWN_PLAYER{pid, life_id + 1, spawn_idx, t_spawn_ms = now + 1500, invincible_until_ms = t_spawn_ms + 2000}. (3) Respaldo en el host: si en su vista la cadera lleva > 1.0 s mas alla de la zona + 200 px sin REQ_KO, o no llegan snapshots de ese jugador en 3 s, fuerza el KO. (4) Todo mensaje con life_id antiguo se descarta. (5) Un EV_HIT que llega al dueno con la victima ya en KO responde VOID.

### [major] 5.6 Eventos/Armas + Fase 6

Sin regla para: dos jugadores que recogen la misma arma, quien simula el arma suelta y el arma en la mano, quien calcula el impacto de una bala raycast, como se replican cohetes y granadas, quien detecta el dano de un arma lanzada, y el reflejo de proyectiles por parry. 'El host decide aparicion (con semilla)' mezcla dos modelos.

- **Evidencia:** 'Balas rapidas como raycast' (Fase 6) + 'el host es dueno de proyectiles' (5.6): si el raycast lo hace el host contra titeres retrasados, el tirador falla tiros que ve acertar. Un arma en mano como RigidBody2D unida por joint a la mano seria fisica del dueno, contradiciendo 'el host es dueno de las armas'.
- **Arreglo:** Reglas (detalle en 'Protocolo de eventos'): aparicion solo del host (EV_WEAPON_SPAWN); la semilla solo sirve para dispersion de perdigones. Arma suelta: RigidBody2D solo en el host; titere en clientes por un bloque de estado a 15 Hz. Recoger: REQ_PICKUP{pid, wid} del dueno del jugador; el host atiende por orden de llegada y acepta si el arma esta LOOSE, el jugador ALIVE sin arma y a <= radio + 120 px -> EV_WEAPON_PICKED; el segundo recibe EV_DENIED; el cliente no predice la recogida. Arma en mano: nodo visual hijo del segmento mano en todos los peers, sin cuerpo fisico. Lanzar/soltar: REQ_THROW -> el host crea el arma suelta; su golpe (9 %) lo detecta el HOST. Hitscan: el tirador hace el raycast y propone victimas (REQ_FIRE con origin, dir, seed, hits[]); el host valida arma, municion, cadencia y |origin - mano| <= 150 px. Cohete: trayectoria analitica evaluada con NetClock; granada: RigidBody2D del host; explosion e impacto solo los decide el host. Reflejo: lo decide el dueno de la victima (REFLECTED); el host destruye el proyectil y crea otro con owner = victima, velocidad invertida y reflect_count + 1 (maximo 3). KO o desconexion con arma: el host la suelta.

### [major] 5.6 Eventos/Habilidades + Fase 7

'Peticion -> el host valida cooldown -> difusion' para embestida, blink y pisoton hace que el jugador espere un RTT para mover su propio personaje, contra el objetivo de la Fase 2 ('el personaje propio responde igual'). Ademas el blink teletransporta el ragdoll y el titere interpolaria a traves del salto.

- **Evidencia:** La razon de elegir autoridad del dueno (hallazgo 5) es la respuesta inmediata del personaje propio; pedir permiso al host la anula justo en las acciones mas visibles.
- **Arreglo:** Las habilidades que solo mueven el ragdoll propio se ejecutan al instante en el dueno, que lleva su cooldown con NetClock, y avisan con REQ_ABILITY{pid, ability_id, t_ms, dir}; el host valida el cooldown (100 ms de tolerancia) y difunde EV_ABILITY (efectos y anillo de cooldown en los demas). Si no valida: lo registra y rechaza los REQ_HIT de esa habilidad; no se revierte el movimiento. Golpes de habilidad (embestida 10 %, onda del pisoton) van por REQ_HIT. La burbuja es un estado defensivo local que se resuelve en el paso 3 del golpe. Blink: el dueno incrementa tp_seq en la cabecera del snapshot.

### [major] Fase 5 (game_feel.gd: hit-stop, camara lenta en el KO final) + 5.2

No se dice como se implementa el hit-stop. La investigacion de combate propone Engine.time_scale = 0.05; en red eso no funciona.

- **Evidencia:** Engine.time_scale escala _process, _physics_process, Timer y SceneTreeTimer (investigacion combate, punto 7). En red: cada peer se congelaria en un instante real distinto (el evento llega con latencias distintas); el dueno dejaria de producir snapshots (cadencia en ticks) y los demas tendrian underrun; los cooldowns medidos con Timer se desfasan del host; y en partidas de 4 un golpe entre A y B congela a C y D (Smash reduce el hitlag con mas jugadores, misma investigacion).
- **Arreglo:** Anadir a 5.6 y a la Fase 5: 'Prohibido Engine.time_scale != 1 y get_tree().paused mientras RoundFlow.state sea COUNTDOWN o PLAYING. Hit-stop por personaje: stickman.hitstop(ms) en el dueno guarda velocidades, congela sus 11 cuerpos durante 60-120 ms (solo golpes >= 8 %) y al terminar aplica el impulso de knockback. El atacante se congela al detectar; la victima al recibir EV_HIT. Los titeres lo muestran solos a traves de los snapshots. Cooldowns, ventanas de parry, invencibilidad y limite de partida se miden en NetClock ms, nunca con Timer. La camara lenta del KO final solo ocurre en MATCH_END (ya no se aceptan peticiones), disparada por EV_MATCH_END{t_ms}'.

### [major] Fase 8 (trampas) + 5.6 ('el host es dueno de trampas')

No se dice quien detecta el contacto con una trampa ni como se sincronizan las trampas moviles (sierra, laser).

- **Evidencia:** Si detecta el host con su vista retrasada, el jugador recibe dano de pinchos que en su pantalla no toco (o no lo recibe tocandolos). Una sierra animada con AnimationPlayer o fisica arranca en un instante distinto en cada peer y acaba en posiciones distintas.
- **Arreglo:** Dano de entorno: lo detecta el dueno de la victima en su pantalla -> REQ_HAZARD{pid, life_id, hazard_id}; el host valida que hazard_id existe y un cooldown por (pid, hazard) de 500 ms (laser: 250 ms, que define su 'tick' de 10 %) -> EV_HIT con atacante = -1. Trampas moviles: posicion y estado = funcion pura de (NetClock.now_ms() - round_start_ms); prohibido AnimationPlayer libre o fisica en trampas. Cajas rompibles: estado del host (EV_HAZARD_STATE{hazard_id, state}). hazard_id = indice estable del nodo en el grupo 'hazards' del nivel, ordenado por nombre.

### [major] 5.6 Identidad + Fase 3

'player_id 0-3 asignado por el host; un mismo PC puede aportar varios jugadores locales' no dice como se pide un slot, como se enlaza con el dispositivo local, como se fija la autoridad por nodo ni como valida el host de quien es cada jugador.

- **Evidencia:** Node.set_multiplayer_authority(id, recursive) es por nodo y varios nodos pueden compartir peer; la doc recuerda que la autoridad es el servidor por defecto. Sin tabla pid -> peer en el host, cualquier peer puede enviar estado o peticiones de un jugador ajeno.
- **Arreglo:** Pegar el bloque 'PlayerRegistry y varios jugadores locales por peer': REQ_ADD_PLAYER{local_idx, color_pref} -> el host asigna el pid libre mas bajo y difunde EV_REGISTRY (tabla completa); el dispositivo se enlaza localmente por local_idx y nunca viaja; node.set_multiplayer_authority(slots[pid].peer_id) al instanciar; el host exige slots[pid].peer_id == sender en toda peticion y snapshot. Criterio Fase 3 automatizable: escenario net_lobby_2local_1remote (host con --local-players=2 + 1 cliente): la tabla es identica en ambos JSON y cada guion de input mueve solo a su pid (los demas se desplazan < 20 px).

### [major] 5.6 Ciclo de vida + Fase 3 + Fase 9

Solo hay tres frases. Falta: estados y transiciones, condicion de 'listo', carga de mapa sincronizada con todos los peers, inicio de ronda con hora comun, conexiones nuevas durante la partida, que se limpia al desconectar un cliente (jugadores, arma en mano, golpes pendientes, esperas de carga), salida del host y cierre de ventana.

- **Evidencia:** El ejemplo de lobby de la doc 4.7 hace que el servidor cuente los 'player_loaded' antes de start_game. Sin esa barrera, los eventos de spawn llegan a un peer que aun no tiene el nivel. ENet por defecto tarda entre 5 y 30 s en detectar un peer caido (enet.h: ENET_PEER_TIMEOUT_MINIMUM 5000, MAXIMUM 30000).
- **Arreglo:** Pegar el bloque 'Ciclo de vida'. Claves: Game persistente con contenedores fijos (no change_scene_to_file en red); refuse_new_connections = true al salir del lobby; EV_LOAD_LEVEL -> REQ_LEVEL_LOADED de todos (10 s, luego expulsion) -> EV_SPAWN_PLAYER x N -> EV_ROUND_START{t_start_ms = now + 3000}; peer_disconnected en el host despawnea todos los pid de ese peer, pone sus vidas a 0, suelta sus armas y cierra la ronda si queda <= 1; server_disconnected en clientes -> leave() + menu con mensaje; NOTIFICATION_WM_CLOSE_REQUEST llama a leave().

### [major] 5.8 (fila 'Par de red') + Fase 0 (scripts de tools/) + 10.3

tools\run_net_pair.ps1 no tiene diseno: como arranca, como sincroniza el inicio, como se alimenta el input, como cierra y que compara. Los flags de la fila 'Correr una escena N frames' (--fixed-fps 120 --quit-after 600) no sirven para el par, y lanzar el _console.exe impide matar el proceso real.

- **Evidencia:** CLI 4.7: --fixed-fps 'Force a fixed number of frames per second. This setting disables real-time synchronization': en headless cada proceso corre tan rapido como puede, 600 iteraciones duran decimas de segundo y ENet (saludo, RTT, timeouts) va por reloj real. El _console.exe es un envoltorio que lanza el exe real (console wrapper de Godot en Windows): el PID de Start-Process no seria el del juego y un Stop-Process dejaria el puerto UDP ocupado. https://docs.godotengine.org/en/4.7/tutorials/editor/command_line_tutorial.html
- **Arreglo:** Pegar el bloque 'run_net_pair.ps1 y metricas'. Claves: exe sin _console; --headless --max-fps 120 (tiempo real) y --quit-after 6000 solo como perro guardian; puerto UDP aleatorio 20000-29999 y --bind=127.0.0.1; el host crea logs\net\host.ready al escuchar y el script espera ese archivo antes de lanzar clientes; inicio sincronizado por EV_ROUND_START; input por guion (tests/scenarios/<nombre>.json) aplicado a PlayerInput; fin por EV_TEST_END -> cada peer escribe su JSON y hace get_tree().quit(codigo); el script espera con tope de 45 s y mata por PID con taskkill /T /F; comparacion en tools/net_compare.gd. Anadir a 5.8: 'el par de red nunca usa --fixed-fps'.

### [major] Fase 2 (prueba manual con clumsy: 100 ms, 3 %) + 4.2

No se indica el filtro ni como interpretar los numeros; en localhost clumsy procesa cada paquete dos veces. Y es la unica prueba con latencia, manual y con permisos de administrador.

- **Evidencia:** Manual de clumsy: 'Loopback inbound packets can't be captured or reinjected' y 'Loopback packets are captured twice' (un lag de 500 ms sobre localhost da 1000 ms). https://jagt.github.io/clumsy/manual.html
- **Arreglo:** (1) Simulador propio en NetManager, sin administrador: argumento --net-sim=<lag_ms>,<jitter_ms>,<perdida_%>; los receptores _rx_* encolan (hora_de_entrega, sender, kind, data) y los entregan en _process; la perdida solo se aplica a CH_STATE y CH_CLOCK, los reliable solo se retrasan conservando el orden. run_net_pair lo usa en cada fase (-NetSim '50,10,3' = ~100 ms de RTT). (2) Para la prueba manual con clumsy escribir en el plan: filtro 'udp and (udp.DstPort == 24565 or udp.SrcPort == 24565)', Lag 25 ms y Drop 1.5 % como punto de partida y ajustar hasta que el HUD de debug muestre RTT ~100 ms; no fiarse del numero escrito en clumsy.

### [major] Fase 11 + 5.6 ('detras de NetManager')

'Relay detras de NetManager' no dice que debe respetar el codigo desde la Fase 2 para que el cambio sea solo de peer. Sin reglas, el juego acabara dependiendo de detalles de ENet.

- **Evidencia:** La pagina de SteamMultiplayerPeer de GodotSteam solo documenta create_host(virtual_port), create_client(steam_id, virtual_port), host_with_lobby(lobby_id), connect_to_lobby(lobby_id), add_peer, get_peer, conversiones peer_id <-> steam_id, no_nagle y no_delay; no dice nada de canales, de orden en unreliable, de relay entre clientes ni de tamano maximo. Las estadisticas (ENetConnection.pop_statistic, ENetPacketPeer.get_statistic/set_timeout) son solo de ENet. https://godotsteam.com/classes/multiplayer_peer/
- **Arreglo:** Pegar el bloque 'Preparacion para la Fase 11' en 5.6 y como criterio de la sub-fase 2a. Lo esencial: clase Transport (host/join/close/rtt_ms/bytes_sent/display_name) con enet_transport.gd como unico archivo que nombra clases ENet; los clientes solo envian a peer 1 y el host reenvia; cada snapshot lleva t_src y el receptor descarta los viejos (no depender de unreliable_ordered ni de canales para la correccion); paquetes unreliable <= 1000 B; RTT por ping propio; ninguna IP ni puerto fuera del transporte y del campo de texto del lobby; el transporte de Steam/EOS se carga solo si ClassDB.class_exists y sin referencias estaticas a clases del addon.

### [major] 5.7 Input ('El mismo objeto se alimenta de la red para titeres')

Contradice el modelo de 5.6: los titeres se mueven por snapshots, no por input. Tal como esta escrito invita a replicar input y a simular titeres con musculos, que es el modelo que el hallazgo 5 descarta.

- **Evidencia:** 5.6: 'Ragdolls remotos = titeres ... movidos por puppet_driver.gd interpolando un buffer'. Enviar ademas el input duplica trafico y abre dos fuentes de verdad para el mismo personaje.
- **Arreglo:** Cambiar la frase por: 'PlayerInput solo existe para jugadores locales (teclado, mando o guion de test). Los titeres no tienen PlayerInput: su pose llega por snapshot y sus estados visibles (en suelo, mirando a la izquierda, hitstun, atacando, defendiendo, con arma, invencible) van en el byte de flags del snapshot'.

### [major] 6 Fases (2, 3, 4, 8, 9)

La Fase 2 no es atomica (6 archivos, 4 sistemas y 3 criterios distintos en un commit). El manejo de desconexiones a mitad de partida esta en la Fase 9, el cambio de mapa en la 8 y el reinicio de ronda en la 9, pero desde la Fase 4 hay rondas con vidas, armas y golpes pendientes que una desconexion deja colgados, y 'cada fase se prueba con 2 instancias'.

- **Evidencia:** Seccion 6: 'Cada fase termina con ... prueba con 2 instancias en red (desde la Fase 2)'. Fase 9: 'manejo de desconexiones a mitad de partida'. Fase 2: 'conectar, desconectar y version distinta se manejan sin errores'.
- **Arreglo:** Partir la Fase 2 en 2a-2e (bloque 'Fase 2 dividida'). Mover a la Fase 3 el flujo LOBBY -> LOADING -> COUNTDOWN -> PLAYING con EV_LOAD_LEVEL / REQ_LEVEL_LOADED / EV_ROUND_START. Mover a la Fase 4 'ROUND_END, reinicio de ronda en el mismo nivel y limpieza por desconexion de jugadores, golpes pendientes y vidas'. Fase 6a: 'limpieza de armas por desconexion y KO'. La Fase 9 se queda con menus, resultados, opciones y mensajes de desconexion en la UI. Cada fase anade su escenario de desconexion a run_net_pair (net_client_quit, net_host_quit).

### [major] 5.6 Ciclo de vida ('comprobacion de version al conectar')

No se dice como se comprueba la version ni que ve el jugador. Si dos builds tienen scripts con @rpc distintos, el propio saludo puede fallar de forma confusa.

- **Evidencia:** Doc 4.7 de high-level multiplayer: los RPC deben declararse igual en ambos lados ('The signature of the RPC includes the @rpc() declaration, the function, return type, and the NodePath') y un desajuste puede dar errores no relacionados.
- **Arreglo:** (1) Los 6 @rpc de NetManager tienen firmas genericas (kind: int, data: PackedByteArray) congeladas para siempre; todo cambio de protocolo va dentro de data y sube PROTOCOL_VERSION. (2) Primer mensaje tras connected_to_server: REQ_HELLO{protocol u16, game_version String}; el host responde EV_WELCOME{protocol, game_version} solo a ese peer. (3) Si no coincide, es el CLIENTE quien llama a leave() y muestra 'Version distinta: tu X, anfitrion Y' (asi el mensaje no se pierde por una desconexion del host). (4) El host expulsa con multiplayer.multiplayer_peer.disconnect_peer(id) a quien no envie un REQ_HELLO valido en 3 s e ignora cualquier otra peticion suya. (5) Prueba: argumento --fake-protocol=999 en el cliente; esperado: cliente sale con codigo 11, host sigue en LOBBY, sin lineas ERROR (usar print, no push_error, para rechazos esperados).

### [minor] 5.2 match_state.gd ('solo el host escribe') + Fase 4

No se dice como llega MatchState a los clientes ni como se detecta una divergencia.

- **Evidencia:** El criterio de la Fase 4 ('ambos peers muestran el mismo % y las mismas vidas') necesita una comparacion exacta y automatica.
- **Arreglo:** Los eventos llevan valores absolutos (victim_percent_after, stocks_after), nunca deltas. El host difunde ademas EV_STATE_SYNC{round_idx, state, t_end_ms, percent[4], stocks[4], last_event_seq} al empezar la ronda y cada 2 s; el cliente sobrescribe y cuenta las diferencias (metrica state_mismatches, esperado 0). El JSON de run_net_pair incluye percent[], stocks[], last_event_seq y un hash del registro de eventos; deben ser identicos.

### [minor] 5.6 Ciclo de vida (salida del host)

Con los tiempos por defecto de ENet, un host que se cuelga tarda entre 5 y 30 s en detectarse; el cliente ve titeres congelados sin explicacion.

- **Evidencia:** thirdparty/enet/enet/enet.h 4.7: ENET_PEER_TIMEOUT_LIMIT 32, ENET_PEER_TIMEOUT_MINIMUM 5000, ENET_PEER_TIMEOUT_MAXIMUM 30000. ENetPacketPeer.set_timeout(timeout, timeout_min, timeout_max) existe en 4.7.
- **Arreglo:** En enet_transport.gd (y solo ahi): al conectar, peer.get_peer(id).set_timeout(32, 3000, 8000) en host (por cada cliente) y en cliente (id 1); valores a ajustar. Independiente del transporte: si no llega ningun paquete de estado de un peer en 2 s, icono de 'conexion inestable' sobre sus jugadores; a los 8 s el host lo expulsa con disconnect_peer.

### [minor] Fase 2 (argumentos) + 4.2 (Tailscale 'Fase 4+') + 7 (segundo PC 'Fase 4 en adelante')

No hay puerto por defecto ni argumentos de puerto/enlace; la primera prueba por red real se retrasa a la Fase 4, cuando ya hay dos fases de netcode solo probadas en localhost.

- **Evidencia:** La doc 4.7 recuerda que ENet es UDP y exige reenviar el puerto fuera de LAN. Problemas de MTU, NAT y cortafuegos solo aparecen con dos maquinas.
- **Arreglo:** Fase 2: argumentos completos '-- --host [--port=24565] [--bind=*|127.0.0.1] | --join=<ip> [--port=24565] --input=kb|pad0|script|none --local-players=N --net-sim=l,j,p'. Puerto por defecto 24565/UDP (fuera del rango efimero de Windows 49152-65535). En tests, --bind=127.0.0.1. Mover Tailscale y 'segundo PC o amigo' al final de la Fase 2 (sub-fase 2e): una prueba de 5 minutos por Tailscale anotando RTT y kbps del HUD. Anadir a la seccion 7: 'la primera vez que hostees, Windows pedira permiso de red para Godot: aceptar en redes privadas'.

### [minor] 5.2 tests/integration ('de pie, red') + 10.2

'integration/red' dentro de GUT es ambiguo: GUT corre en un solo proceso y NetManager es un autoload unico; no puede haber host y cliente a la vez.

- **Evidencia:** Un proceso tiene un solo /root/NetManager; dos SceneMultiplayer en un mismo arbol exigen ramas separadas (root_path) y duplicar autoloads.
- **Arreglo:** Aclarar: 'GUT cubre lo que cabe en un proceso: test_ragdoll_codec, test_player_registry, test_event_codec, test_net_clock (con pongs simulados), test_offline_flow. Toda prueba con 2 o mas peers es de run_net_pair.ps1 con escenarios en tests/scenarios/'. Quitar 'red' de tests/integration.

### [minor] 9 Fuera de alcance + 5.6

Faltan en la lista exclusiones que el diseno de red da por hechas; si no se escriben, alguien las pedira a mitad de fase. Ademas 5.6 dice 'su jugador se elimina' en singular.

- **Evidencia:** 5.6 solo excluye la migracion de host.
- **Arreglo:** Anadir a la seccion 9: 'union a mitad de partida, reconexion a una partida en curso, espectadores, pausa en online, colision solida entre cuerpos de jugadores, servidor dedicado, anti-trampas'. En 5.6: 'desconexion de un cliente = se eliminan TODOS sus jugadores, se sueltan sus armas y se descartan sus golpes pendientes'.

## Bloques propuestos

### 5.6 - Transporte, canales y los 6 RPC (sustituye a 'Transporte' y 'Estado/Eventos' en 5.6)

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

### 5.6 - Formato del snapshot (ragdoll_codec.gd)

Snapshot de un jugador = 74 bytes, little-endian (PackedByteArray.encode_u8 / encode_u16 / encode_s16).

| Offset | Tipo | Campo |
|---|---|---|
| 0 | u8 | player_id (0-3) |
| 1 | u8 | life_id: contador de spawns de ese jugador; el receptor descarta snapshots de otra vida |
| 2 | u16 | t_src_ms = tiempo de red del tick muestreado, & 0xFFFF (comparar con wrap) |
| 4 | u8 | flags: b0 en_suelo, b1 mirando_izq, b2 hitstun, b3 ataque_activo, b4 defensa_activa, b5 con_arma, b6 invencible, b7 reservado |
| 5 | u8 | tp_seq: +1 en cada discontinuidad (blink); el titere no interpola entre tp_seq distintos |
| 6 | u8 | hit_ack: byte bajo del ultimo event_seq de golpe ya aplicado por el dueno |
| 7 | u8 | reservado (id de ataque/animacion) |
| 8 | 11 x (s16 x, s16 y, s16 rot) | orden fijo Segment.ID. x,y = clampi(roundi(px * 4.0), -32768, 32767). rot = roundi(wrapf(r, -PI, PI) * 32767.0 / PI) |

- Precision: 0.25 px (error maximo 0.125 px), 0.0055 grados. Rango: +/-8191 px. Regla de niveles: geometria y zonas de muerte dentro de +/-8000 px del origen (test al cargar cada nivel).
- Paquete cliente -> host: u8 n + n snapshots (n = jugadores locales de ese peer). Paquete host -> cliente: u8 n + n snapshots (todos los jugadores que no son de ese peer) + u8 m + m x (u16 wid, s16 x, s16 y, s16 rot) para armas sueltas despiertas (este bloque 1 de cada 2 envios = 15 Hz).
- Tamanos (calculo propio): 1 jugador = 75 B de argumento + 3 B RPC + 8 B comando ENet + 4 B cabecera ENet + 28 B UDP/IPv4 = 118 B -> 28.3 kbps en cable; ENet cuenta 90 B -> 21.6 kbps. Partida de 4 peers con 1 jugador: cada cliente sube 28 kbps y baja 64 kbps; el host sube 191 kbps y baja 85 kbps. Peor paquete (3 jugadores + 3 armas) = 248 B.
- Tests (tests/unit/test_ragdoll_codec.gd): tamano == 74; ida y vuelta con error <= 0.125 px y <= 0.006 grados; saturacion en +/-8191 px sin dar la vuelta; wrap de t_src_ms; rechazo de buffers de tamano incorrecto sin error de script.

### 5.6 - NetClock y puppet_driver (reloj de red e interpolacion)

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

### 5.6 - Protocolo de eventos y reglas de carrera (sustituye a 'Eventos')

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

### 5.6 - PlayerRegistry y varios jugadores locales por peer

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

### 5.6 - Ciclo de vida (NetManager.mode y RoundFlow.state)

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

### 5.8 - Diseno de tools\run_net_pair.ps1, argumentos, JSON y metricas

Argumentos de juego (leidos por DebugHarness con OS.get_cmdline_user_args()):
`--net-test --host | --join=<ip> --port=<n> --bind=<ip> --expect-peers=<n> --local-players=<n> --scenario=<nombre> --input=script --net-sim=<lag>,<jitter>,<perdida> --out=<ruta.json> --fake-protocol=<n>`

```powershell
# tools\run_net_pair.ps1  (PowerShell 5.1; la ruta del proyecto no debe tener espacios)
param([string]$Scenario = 'net_basic', [int]$Clients = 1, [int]$HostPlayers = 1,
      [string]$NetSim = '0,0,0', [int]$TimeoutSec = 45)
$P  = Split-Path -Parent $PSScriptRoot
$G  = Join-Path $P '.tools\godot\Godot_v4.7.2-stable_win64.exe'          # exe real, NO el _console
$Gc = Join-Path $P '.tools\godot\Godot_v4.7.2-stable_win64_console.exe'  # solo para el comparador
$L  = Join-Path $P 'logs\net'
New-Item -ItemType Directory -Force $L | Out-Null
Remove-Item (Join-Path $L '*') -Force -ErrorAction SilentlyContinue
$port = Get-Random -Minimum 20000 -Maximum 29999
$base = @('--headless', '--path', $P, '--max-fps', '120', '--quit-after', '6000')
$procs = @()
try {
    $a = $base + @('--log-file', "$L\host.log", '--', '--net-test', '--host', "--port=$port", '--bind=127.0.0.1',
        "--expect-peers=$Clients", "--local-players=$HostPlayers", "--scenario=$Scenario", '--input=script',
        "--net-sim=$NetSim", "--out=$L\host.json")
    $h = Start-Process -FilePath $G -ArgumentList $a -PassThru -WindowStyle Hidden
    $null = $h.Handle; $procs += $h          # leer Handle para que ExitCode se rellene
    $n = 0
    while ($n -lt 100 -and -not (Test-Path "$L\host.ready")) { Start-Sleep -Milliseconds 100; $n++ }
    for ($i = 1; $i -le $Clients; $i++) {
        $a = $base + @('--log-file', "$L\client$i.log", '--', '--net-test', '--join=127.0.0.1', "--port=$port",
            "--scenario=$Scenario", '--input=script', "--net-sim=$NetSim", "--out=$L\client$i.json")
        $c = Start-Process -FilePath $G -ArgumentList $a -PassThru -WindowStyle Hidden
        $null = $c.Handle; $procs += $c
    }
    $deadline = (Get-Date).AddSeconds($TimeoutSec)
    foreach ($p in $procs) {
        $ms = [int][Math]::Max(0, ($deadline - (Get-Date)).TotalMilliseconds)
        [void]$p.WaitForExit($ms)
    }
} finally {
    foreach ($p in $procs) { if (-not $p.HasExited) { & taskkill /PID $p.Id /T /F | Out-Null } }
}
$fail = 0
foreach ($p in $procs) { if ($p.ExitCode -ne 0) { $fail++ } }
& $Gc --headless --path $P -s res://tools/net_compare.gd -- "--dir=$L" "--scenario=$Scenario"
if ($LASTEXITCODE -ne 0) { $fail++ }
if (Select-String -Path "$L\*.log" -Pattern 'SCRIPT ERROR|ERROR:|Parse Error' -Quiet) { $fail++ }
exit $fail
```

Secuencia dentro del juego en modo --net-test:
1. Host: host(port, bind); al escuchar escribe logs\net\host.ready (FileAccess, cerrado) y espera expect-peers.
2. Cliente: join; si connection_failed, reintenta cada 500 ms hasta 10 veces; REQ_HELLO; espera 5 muestras de NetClock; REQ_ADD_PLAYER.
3. Host: con todos los jugadores esperados en el registro -> EV_LOAD_LEVEL -> REQ_LEVEL_LOADED de todos -> EV_SPAWN_PLAYER -> EV_ROUND_START{t_start_ms}.
4. Cada peer aplica a sus PlayerInput locales el guion tests/scenarios/<nombre>.json: lista de {t_ms desde t_start, pid, action, value}.
5. Host, en t_start + duracion del guion: EV_TEST_END. Cada peer escribe su JSON y llama a get_tree().quit(codigo). El cliente sale al momento; el host, al recibir peer_disconnected de todos o a los 2 s.
6. Codigos de salida: 0 ok, 10 no llegaron los peers, 11 version distinta, 12 errores capturados, 13 tiempo agotado.

JSON por peer (--out):
```json
{ "role": "host", "peer_id": 1, "protocol": 1, "scenario": "net_basic", "t_start_ms": 4200, "unix_at_start": 1791370000.123,
  "owned":   { "0": [[4208, 512.0, 300.5]] },
  "puppets": { "1": [[4208, 900.2, 301.0]] },
  "match":   { "last_event_seq": 12, "percent": [0.0, 34.5], "stocks": [3, 3], "events_hash": "..." },
  "net":     { "duration_s": 10.0, "sent_bytes": 27000, "recv_bytes": 27100, "rtt_ms": 1, "snap_sent": 300, "snap_recv": 299,
               "snap_old_dropped": 0, "underruns": 0, "delay_ms_avg": 108.0, "state_mismatches": 0, "requests_rejected": 0 },
  "errors": 0 }
```
- owned: cadera real de cada jugador propio, cada tick de fisica: [t_ms, x, y]. puppets: cadera dibujada de cada titere, cada frame: [t_src que representa, x, y].

tools/net_compare.gd (extends SceneTree; sale con 0 o 1 e imprime una linea por metrica):
- Error alineado en tiempo: por cada muestra de titere, distancia a la verdad del dueno interpolada en ese t_src. Localhost: media <= 2 px, p95 <= 6 px, max <= 25 px. Con net-sim 50,10,3: media <= 4 px, p95 <= 15 px.
- delay_ms_avg <= 150 en localhost. underruns == 0 en localhost; <= 2 por segundo con net-sim.
- Subida del cliente: sent_bytes * 8 / duration_s / 1000 <= 26 kbps por jugador local.
- Reloj: |unix_at_start(host) - unix_at_start(cliente)| <= 10 ms.
- match identico en todos los JSON (last_event_seq, percent, stocks, events_hash). state_mismatches == 0. errors == 0.

Escenarios por fase: F2 net_basic, net_basic con -NetSim '50,10,3', net_version_mismatch, net_client_quit, net_host_quit. F3 net_lobby_2local_1remote. F4 net_combat_0, net_combat_120 (peticion de debug REQ_DEBUG_SET_PERCENT, solo con --net-test), net_ko_stocks. F6 net_pickup_race (dos jugadores piden la misma arma en el mismo tick: exactamente un EV_WEAPON_PICKED), net_fire. F7 net_ability_cooldown.

Nota para 5.8: 'El par de red corre en tiempo real: nunca --fixed-fps. --quit-after es solo un perro guardian'.

### 6 - Fase 2 dividida en sub-fases atomicas (un commit cada una)

### Fase 2a - Transporte, saludo y reloj
- net_manager.gd (mode, host/join/leave, los 6 RPC, REQ_HELLO/EV_WELCOME, NetClock), src/net/transport.gd, src/net/enet_transport.gd, argumentos --host/--join/--port/--bind.
- Hecho cuando: 2 instancias headless conectan y miden RTT; --fake-protocol=999 hace salir al cliente con codigo 11 y el host sigue; tras cerrar el cliente y tras cerrar el host no hay lineas ERROR; en ambos casos se vuelve a OfflineMultiplayerPeer.
- Commit: `feat(net): add net manager with enet transport, hello and net clock`

### Fase 2b - Arnes de pruebas de red
- tools\run_net_pair.ps1, tools/net_compare.gd, --net-test, --net-sim, tests/scenarios/, volcado JSON en debug_harness.gd.
- Hecho cuando: el par arranca, sincroniza el inicio, termina y se cierra solo en < 45 s; un fallo forzado da codigo != 0; no quedan procesos Godot vivos.
- Commit: `test(net): add net pair runner, net-sim and json metrics`

### Fase 2c - Codec y vista por pose
- ragdoll_codec.gd + tests; StickmanView.set_pose(); stickman_puppet.tscn.
- Hecho cuando: tests del codec en verde; el stickman local se dibuja igual que en la Fase 1 a traves de set_pose.
- Commit: `feat(net): add ragdoll codec and pose-driven stickman view`

### Fase 2d - Registro y spawns por eventos
- player_registry.gd, spawn_manager.gd, player_input.gd, EV_REGISTRY, EV_SPAWN_PLAYER/EV_DESPAWN_PLAYER, life_id.
- Hecho cuando: test_offline_flow en verde; en el par, ambos peers tienen el mismo registro y los mismos nodos P{pid}_L{life}.
- Commit: `feat(net): add player registry and host-driven spawn events`

### Fase 2e - Ragdolls sincronizados
- Envio de estado cada 4 ticks, reenvio del host, puppet_driver.gd, HUD de debug (RTT, kbps, underruns).
- Hecho cuando: net_basic cumple los umbrales del bloque de metricas en localhost y con -NetSim '50,10,3'; prueba manual de Erick con 2 ventanas y, si puede, 5 minutos por Tailscale con otra maquina.
- Commit: `feat(net): sync owner-simulated ragdolls to interpolated puppets`

### Fase 11 - Preparacion obligatoria desde la Fase 2 (para que cambiar de transporte sea cambiar el peer)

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

### 5.4 - Tabla de capas corregida para red

| # | Capa | Mascara (choca con) | Notas |
|---|---|---|---|
| 1 | mundo | - | estatico |
| 2 | cuerpos de jugador (todos) | 1 | sin auto-colision y sin colision entre jugadores; solo existen en el peer que simula ese jugador |
| 3-5 | libres | | |
| 6 | armas sueltas | 1 | RigidBody2D solo en el host; no chocan con jugadores |
| 7 | proyectiles fisicos (granada) | 1 | solo en el host |
| 8 | hitbox (Area2D) | 9 | monitoring activo solo en el peer dueno del atacante (y en el host para armas lanzadas, proyectiles y explosiones) |
| 9 | hurtbox (Area2D) | - | existe en ragdolls propios y en titeres |
| 10 | zona de recogida (Area2D del jugador) | 6 (area del arma) | detecta el dueno del jugador |
| 11 | trampas (Area2D) | 9 | detecta el dueno de la victima |
| 12 | zonas de muerte (Area2D) | 9 | detecta el dueno de la victima; respaldo en el host |

Todas las relaciones son simetricas o Area-contra-Area, validas para Godot Physics y para Rapier. Los titeres no tienen cuerpos en las capas 2, 6 ni 7.

## Comprobado y correcto

- El peer por defecto es OfflineMultiplayerPeer: is_server() devuelve true y get_unique_id() devuelve 1 (doc 4.7 de OfflineMultiplayerPeer y constructor de SceneMultiplayer en la rama 4.7). La idea de 5.6 de reutilizar el codigo del host en local es correcta si se anaden las reglas de call_local y de no dejar el peer en null.
- @rpc por defecto es ("authority", "call_remote", "reliable", 0); los tres primeros argumentos pueden ir en cualquier orden y el canal debe ir el ultimo (doc 4.7 de high-level multiplayer). Los modos unreliable, unreliable_ordered y reliable existen con ese nombre.
- Separar estado (unreliable_ordered) y eventos (reliable) en canales distintos es correcto: en ENetMultiplayerPeer 4.7 el canal 0 usa el canal ENet 0 para reliable y el 1 para unreliable, y cada canal N>0 usa un unico canal ENet (N+1) para los tres modos.
- La aritmetica de payload del borrador es correcta: 11 cuerpos x 6 B = 66 B + cabecera ~ 75 B; 75 B x 30 Hz = 18 kbps de payload (falta la sobrecarga de RPC, ENet, UDP e IP).
- Un snapshot por jugador cabe con mucho margen en un datagrama: MTU por defecto de ENet en Godot 4.7 = 1392 B (ENet 1.3.18). El limite de 1350 B solo afecta a MultiplayerSynchronizer.
- Un unico argumento PackedByteArray en un RPC se envia sin cabecera de Variant (optimizacion byte-only en scene_rpc_interface.cpp): 'un PackedByteArray por jugador' es la forma eficiente.
- freeze + FREEZE_MODE_KINEMATIC existe en 4.7 y se traduce a PhysicsServer2D.BODY_MODE_KINEMATIC; en Godot Physics 2D un PinJoint2D entre dos cuerpos no dinamicos no se resuelve (setup devuelve false).
- La API de alto nivel no ofrece migracion de host; el servidor siempre es el peer 1; los clientes reciben peer_connected/peer_disconnected de otros clientes y server_disconnected (doc MultiplayerAPI 4.7). 'Si el host se va, la partida termina' es coherente.
- Las opciones de CLI que usa 5.8 existen en 4.7: --headless, --fixed-fps, --max-fps, --quit-after, --log-file, y los argumentos tras '--' se leen con OS.get_cmdline_user_args().
- Hay medidas disponibles en headless para los criterios de la Fase 2: ENetConnection.pop_statistic (bytes y paquetes enviados/recibidos) y ENetPacketPeer.get_statistic (RTT, perdida), accesibles via ENetMultiplayerPeer.host y get_peer(id).
- clumsy necesita ejecutarse como administrador (manual de clumsy), como dice 4.2.
- MultiplayerPeer.refuse_new_connections, SceneMultiplayer.server_relay (true por defecto), disconnect_peer y send_bytes existen en 4.7.
- SteamMultiplayerPeer de GodotSteam expone create_host, create_client, host_with_lobby y connect_to_lobby y se asigna a multiplayer.multiplayer_peer como cualquier otro peer (godotsteam.com/classes/multiplayer_peer).

## No verificado

- No ejecute Godot ni ningun script (solo lectura): todo el diseno propuesto (titere sin cuerpos, NetClock, protocolo de 3 pasos, run_net_pair.ps1) esta sin probar y debe validarse en las sub-fases 2a-2e.
- El codigo de la rama 4.7 (rigid_body_2d.cpp, scene_rpc_interface.cpp, enet_multiplayer_peer.cpp/.h, scene_multiplayer.cpp, scene_replication_interface.cpp, godot_joints_2d.cpp, enet.h) se leyo a traves de un resumidor automatico de paginas; las citas literales conviene confirmarlas abriendo los archivos. En particular: que _sync_body_state ya no excluye el freeze cinematico y que en la llamada local de un RPC el remitente es el id propio.
- El 'tiron de un tick' al escribir el transform de un cuerpo cinematico desde _process es una deduccion del orden del bucle principal (volcado de consultas antes de _physics_process, step despues); no esta reproducido.
- Comportamiento en Rapier 2D 0.36.0 de cuerpos congelados cinematicos, de joints entre cuerpos no dinamicos y de Area2D movidas por transform: sin verificar. Es un motivo mas para que el titere no tenga cuerpos.
- GodotSteam 4.23.1: su documentacion no dice si SteamMultiplayerPeer soporta transfer_channel, si respeta el orden en unreliable_ordered, si permite relay entre clientes ni su tamano maximo de paquete. EOSG 2.3.1: no revise su clase de peer ni su flujo de login. La lista de preparacion de la Fase 11 esta escrita para no depender de ninguna de esas respuestas.
- Si @rpc acepta una constante con nombre como canal (en vez de un literal entero): no confirmado; por eso se recomiendan literales.
- Que max_channels = 0 en create_server/create_client signifique 'maximo de ENet' y que pedir 2 canales en ambos lados sea suficiente para usar los canales 1 y 2: deducido de 'p_max_channels + SYSCH_MAX'; confirmar en 2a enviando por el canal 2.
- Que matar el _console.exe deje huerfano al proceso real y que su codigo de salida no sea el del juego: no lo encontre documentado; el diseno lo evita lanzando el exe sin _console y matando con taskkill /T.
- Que enlazar el servidor solo a 127.0.0.1 evite el aviso del Firewall de Windows en las pruebas automaticas: no verificado.
- Que lineas escribe el motor en el log cuando un peer se desconecta, falla la conexion o se expulsa a un cliente (si alguna empieza por 'ERROR:', el criterio 'sin errores en el log' necesita una lista de excepciones por escenario).
- Valores concretos propuestos (tolerancias de 250/150/120 px, 400 ms de espera del resultado del golpe, timeouts 3000-8000 ms, umbrales de error 2/6/25 px, flinch de 12 px): son puntos de partida razonados, no medidos.
- Efecto exacto de clumsy sobre loopback con un filtro por puerto (si duplica lag y perdida): el manual dice que los paquetes de loopback se procesan dos veces; hay que medir el RTT real en el HUD.
- Sobrecarga de Tailscale/WireGuard (~60 B por paquete) y MTU 1280: cifras de memoria, no medidas.
- Los issues #120671 y #122480 y el PR #118080 solo los conozco por la investigacion previa; no abri los hilos.

