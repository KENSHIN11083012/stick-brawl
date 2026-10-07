# Investigacion: Multijugador local y online en Godot 4.7

> Material de apoyo generado el 2026-10-07 por agentes de investigacion. **Si contradice `docs/PLAN.md`, manda `docs/PLAN.md`.**
> Nada de esto se ejecuto en Godot: los datos marcados como no verificados se comprueban en la sub-fase que los usa.

## Resumen

Multijugador local: en Godot 4.7 se resuelve con el singleton Input (get_connected_joypads, senal joy_connection_changed, event.device) y acciones por jugador creadas por codigo en InputMap. OJO con un cambio de 4.7: los eventos de teclado y raton ya NO usan device 0, usan InputEvent.DEVICE_ID_KEYBOARD (16) y DEVICE_ID_MOUSE (32); tutoriales y addons antiguos que comparan device == 0 quedan mal. Godot no distingue varios teclados: 2 jugadores en un teclado = dos esquemas de teclas, con limite fisico de ghosting (2KRO en membrana, 6 teclas + modificadores en USB HID). Mandos via SDL3 desde 4.5; la doc de 4.7 sigue diciendo max 4 mandos en Windows.
Online: la API de alto nivel (ENetMultiplayerPeer, MultiplayerSpawner, MultiplayerSynchronizer, @rpc) no tiene cambios rompedores entre 4.3 y 4.7 segun las guias de migracion (solo 4.6 movio metodos de StreamPeerTCP/TCPServer a clases base). El peer por defecto es OfflineMultiplayerPeer (is_server() = true, id 1), lo que permite escribir desde el dia 1 logica 'host autoritativo' que funciona igual en local.
Problema central: Godot Physics 2D no es determinista y los builds oficiales no permiten avanzar la fisica manualmente (PR #76462 space_step sigue abierto en oct 2026). Por tanto rollback y lockstep NO son viables con RigidBody2D en Godot 4.7 estandar; netfox solo hace rollback de fisica con build custom, Rapier o Blazium. Lo viable es sincronizacion de estado sin determinismo: host autoritativo con interpolacion, o (recomendado) hibrido estilo Stick Fight: cada cliente simula y envia su propio ragdoll, el host arbitra armas, objetos, mapa, dano y stocks. La lista de paquetes de Stick Fight (playerUpdate, playerTookDamage, playerForceAdded, clientRequestingWeaponPickUp, objectUpdate) apunta a ese hibrido sobre Steam P2P; ROUNDS usa Photon con 'el atacante decide el golpe'.
Ancho de banda estimado: 4 ragdolls de 11 cuerpos a 30 Hz = 60-250 kbps por cliente segun cuantizacion; cabe en un paquete (limite 1350 bytes de SceneMultiplayer).
Transporte: ENet para LAN/IP directa/Tailscale en desarrollo; para lanzamiento GodotSteam 4.23 (5-oct-2026, builds para Godot 4.7.2, MIT) con SteamMultiplayerPeer incluido en la GDExtension y relay SDR sin abrir puertos (requiere app en Steam, 100 USD). Alternativa gratis sin Steam: EOSG 2.3.1 (arreglo explicito para Godot 4.7) o noray autoalojado.
Pruebas en un PC: Debug > Customize Run Instances con argumentos por instancia; Steam no permite 2 cuentas en la misma maquina.
Alcance: disenar la arquitectura lista para red desde el dia 1, pero implementar el online solo despues de que el juego local este completo y divertido; mientras tanto Parsec o Steam Remote Play Together dan 'online' sin escribir netcode.

## Recomendaciones

### Modelo de red para los ragdolls

- **Recomendado:** Hibrido estilo Stick Fight: cada peer simula y es autoridad del ragdoll de sus jugadores locales y envia su estado a 30 Hz (unreliable_ordered, un PackedByteArray por personaje); los ragdolls remotos se muestran como titeres cinematicos interpolados (freeze + FREEZE_MODE_KINEMATIC, buffer de 66-100 ms). El host es autoridad de todo lo compartido: MatchState (dano %, stocks, fases), spawns de armas, recogida y lanzamiento de armas, proyectiles, trampas, zonas de muerte. Los golpes viajan como eventos: el atacante propone, el host valida y fija dano y knockback, la victima aplica el impulso a su propio ragdoll.
- **Por que:** Godot Physics 2D no es determinista y Godot 4.7 oficial no tiene stepping manual (PR #76462 abierto), asi que rollback y lockstep quedan descartados. Con host autoritativo puro el jugador cliente siente su personaje con retardo de ida y vuelta porque no se puede predecir sin re-simular. La autoridad del propietario da respuesta inmediata al personaje propio, sube solo ~32 kbps por jugador y es coherente con los tipos de paquete de Stick Fight y con como se describe ROUNDS. El coste es desync visual en choques cuerpo a cuerpo y nula proteccion anti-trampas, aceptable en un party game entre amigos.
- **Alternativas:** (a) Host autoritativo puro con clientes que solo envian input y muestran snapshots: mas simple y sirve como primer hito tecnico, pero lag de input en clientes. (b) Rollback con netfox + Rapier 2D: unica via a rollback en 4.7 sin compilar el motor, pero obliga a cambiar de motor de fisica antes de hacer el ragdoll y no hay ejemplos con ragdolls. (c) Lockstep: descartado.

### Formato de sincronizacion

- **Recomendado:** MultiplayerSpawner para jugadores, armas y proyectiles; estado del ragdoll en un unico RPC o una unica propiedad PackedByteArray por personaje, cuantizada a int16, a 30 Hz en canal propio; eventos de juego por @rpc reliable en otro canal. No poner un MultiplayerSynchronizer por cada hueso ni sincronizar position de RigidBody2D directamente.
- **Por que:** Como Variants sueltos son ~40 bytes por cuerpo frente a 6-12 empaquetado; un solo paquete por personaje llega atomico (todos los huesos del mismo tick); los hilos del foro documentan jitter al sincronizar position de RigidBody con MultiplayerSynchronizer. Separar canales evita que un evento reliable retrase el flujo de estado.
- **Alternativas:** MultiplayerSynchronizer con replication_interval = 0.033 sobre una propiedad net_state: menos codigo, mismo resultado si la propiedad es un PackedByteArray. netfox TickInterpolator y NetworkTime (sin rollback) para reloj comun e interpolacion ya resuelta, previa prueba en 4.7.

### Transporte y conexion

- **Recomendado:** Fase de desarrollo: ENetMultiplayerPeer con 'Hostear / Unirse por IP' (localhost, LAN, Tailscale), puerto UDP fijo configurable (p.ej. 7777) y UPnP opcional en un Thread. Lanzamiento: GodotSteam GDExtension 4.23 con SteamMultiplayerPeer y lobbies por invitacion de amigo. Todo detras de un autoload NetworkManager con host(), join() y leave() que solo cambia el peer.
- **Por que:** ENet viene integrado, no requiere cuentas y permite iterar con varias instancias en un PC. GodotSteam tiene builds para 4.7.2 publicados esta semana, es MIT y da relay SDR sin abrir puertos; como la API de alto nivel es identica con ambos peers, el cambio se limita a la capa de conexion.
- **Alternativas:** EOSG 2.3.1 (gratis, relay incluido, con arreglo para 4.7) si no se quiere pagar Steam Direct o publicar fuera de Steam; noray autoalojado en un VPS; WebRTC solo si hubiera export Web.

### Input local

- **Recomendado:** Capa propia pequena: autoload PlayerRegistry + InputRouter que genera acciones 'p{n}_{accion}' en InputMap por codigo para cada slot (mando por device id, KB1 = WASD, KB2 = flechas), pantalla de union por dispositivo y un objeto PlayerInput por jugador que es lo unico que lee el stickman. Maximo 2 jugadores de teclado; 3 y 4 con mando.
- **Por que:** Son ~150-250 lineas, evita depender de addons no verificados con el cambio de device id de 4.7, permite 2 jugadores en teclado (los addons vistos solo dan 1) y el mismo PlayerInput sirve despues para red, IA y replays.
- **Alternativas:** Godot Couch Party 0.1.0 (declarado para 4.7, MIT) como base o referencia de lobby local; matjlars/godot-multiplayer-input (MIT, listado para 4.2, 1 jugador de teclado).

### Motor de fisica 2D

- **Recomendado:** Godot Physics 2D por defecto para el ragdoll (el plan de red recomendado no necesita determinismo). Fijar physics_ticks_per_second en 60 y no cambiarlo despues.
- **Por que:** Es el motor con el que encajan los tutoriales de ragdoll 2D y no anade dependencias. El hibrido de autoridad del propietario tolera la no-determinacion.
- **Alternativas:** Rapier 2D v0.36.0 solo si en la fase 0 se decide apostar por rollback; hay que decidirlo antes de tunear joints y fuerzas porque cambia todo el comportamiento.

### En que fase meter el online y cuanto esfuerzo supone

- **Recomendado:** Fase 0: arquitectura lista para red (PlayerInput, PlayerRegistry, SpawnManager, MatchState, autoridad via is_server). Fases siguientes: juego local completo (ragdoll, combate, reglas tipo Smash, armas, habilidades, niveles, menus). Hacer pronto un spike tecnico de 2-3 dias con 2 instancias y un ragdoll sincronizado por ENet para validar el modelo y luego aparcarlo. Online real como hito propio al final, cuando el local sea divertido con 4 mandos: (1) ENet por IP con lobby minimo, (2) sincronizacion de ragdolls y armas, (3) pulido de latencia y desconexiones, (4) Steam. Mientras tanto, playtests remotos con Parsec.
- **Por que:** Estimacion propia: el online de un juego de fisicas anade del orden de 30-50 % al esfuerzo total y es la parte con mas riesgo de no terminarse; cada mecanica nueva (arma, habilidad, trampa) cuesta aproximadamente el doble una vez hay red. Hacerlo al final con arquitectura preparada evita reescribir y evita sincronizar mecanicas que luego se descartan. El spike temprano detecta sorpresas de joints y titeres antes de que sea caro.
- **Alternativas:** Online desde el dia 1: solo si el online es el objetivo principal; ralentiza todo el prototipado. Sin netcode propio: publicar con local + Steam Remote Play Together.

### Como probar online durante el desarrollo

- **Recomendado:** Debug > Customize Run Instances con 2-4 instancias y argumentos por instancia ('-- --host', '-- --join=127.0.0.1', '--input=kb|pad0|none'); clumsy para simular 80-150 ms y 2-5 % de perdida en localhost; Network Profiler del Debugger para medir; luego prueba real con un amigo por Tailscale; Steam (app 480 o app propio) con segunda cuenta en otro PC al final.
- **Por que:** Ciclo de iteracion de segundos sin exportar, y permite al agente de IA automatizar el arranque en modo host o cliente por linea de comandos. Probar con latencia artificial desde el primer dia evita un netcode que solo funciona en localhost.
- **Alternativas:** Exportar y lanzar ejecutables con un .bat; simulador de red de netfox si se adopta netfox.

## Hallazgos

### 1. Local - API de mandos

Godot 4.7 expone deteccion y hotplug de mandos via el singleton Input: get_connected_joypads() -> Array[int], senal joy_connection_changed(device: int, connected: bool), get_joy_name(device), get_joy_guid(device), get_joy_info(device), is_joy_known(device).

El orden de get_connected_joypads() no esta garantizado tras reiniciar (aclarado en 4.7, GH-114372): no asumir que device 0 = jugador 1; asignar slots por orden de 'pulsa para unirte'. get_joy_info devuelve raw_name, vendor_id, product_id, serial_number, steam_input_index y xinput_index (Windows). Conectar Input.joy_connection_changed en un autoload para pausar y mostrar 'mando desconectado' y liberar/reasignar el slot.

- Fuente: https://docs.godotengine.org/en/stable/classes/class_input.html
- Confianza: high

### 1. Local - cambio rompedor de device id en 4.7

En Godot 4.7 los eventos de teclado y raton dejaron de usar device 0: ahora usan InputEvent.DEVICE_ID_KEYBOARD (16) e InputEvent.DEVICE_ID_MOUSE (32); DEVICE_ID_EMULATION es -1.

Texto de la guia: los IDs de raton y teclado cambiaron de 0 a las constantes porque algunos mandos usan 0. Consecuencia practica: no escribir 'if event.device == 0' para detectar teclado; usar 'event is InputEventKey' o comparar con las constantes. Segun el commit original (visto via buscador, sin poder abrir el diff) los IDs 0-15 quedan reservados a mandos y 17-31 a futuros teclados multiples (confianza media en ese detalle). Tutoriales y addons anteriores a 4.7 (p.ej. matjlars/godot-multiplayer-input, listado para 4.2) pueden necesitar ajuste. Constantes documentadas en https://docs.godotengine.org/en/stable/classes/class_inputevent.html

- Fuente: https://docs.godotengine.org/en/stable/tutorials/migrating/upgrading_to_godot_4.7.html
- Confianza: high

### 1. Local - acciones por jugador en InputMap por codigo

Las acciones por jugador se crean en runtime con InputMap.add_action(action: StringName, deadzone: float = 0.2) e InputMap.action_add_event(action, event), poniendo event.device al id del mando.

Patron: definir acciones base en Project Settings (move_left, move_right, jump, attack, ability, throw, aim_x/aim_y) y en un autoload generar 'p{slot}_{accion}'. Para mando: var e := InputEventJoypadButton.new(); e.device = device_id; e.button_index = JOY_BUTTON_A; InputMap.add_action('p2_jump'); InputMap.action_add_event('p2_jump', e). Para sticks: InputEventJoypadMotion con .axis = JOY_AXIS_LEFT_X y .axis_value = -1.0 / 1.0. Para teclado: InputEventKey con .physical_keycode. Otros metodos: action_erase_events(action), erase_action(action), has_action(action), action_set_deadzone(action, deadzone), action_get_events(action). Lectura: Input.get_vector('p1_left','p1_right','p1_up','p1_down'), Input.is_action_just_pressed('p1_jump'). El deadzone por defecto de acciones nuevas bajo de 0.5 a 0.2 en 4.4 (GH-97281).

- Fuente: https://docs.godotengine.org/en/stable/classes/class_inputmap.html
- Confianza: high

### 1. Local - teclado compartido y ghosting

Godot no distingue entre varios teclados fisicos, asi que 2 jugadores en teclado comparten un unico dispositivo con dos esquemas de teclas, limitado por el rollover del hardware: teclados de membrana tipicos son 2KRO y el protocolo USB HID estandar reporta como maximo 6 teclas normales + 4 modificadores.

2KRO = cualquier combinacion de 2 teclas garantizada; algunas de 3+ fallan cuando 3 teclas forman un rectangulo en la matriz. Los fabricantes optimizan el cluster WASD. Calculo propio: 2 jugadores moviendose en diagonal (2 teclas) + salto + ataque = 8 teclas simultaneas, por encima de 6KRO. Mitigaciones: (a) maximo 2 jugadores en teclado, el resto con mando; (b) disenar para que cada jugador necesite <= 3 teclas a la vez; (c) usar modificadores (Shift, Ctrl, Alt) como botones de accion de un jugador porque van en un campo aparte del reporte HID; (d) separar esquemas (WASD + F/G/H frente a flechas + Numpad o Ctrl/Shift derechos); (e) pantalla de prueba de teclas. Que Godot no soporta teclados multiples sale de discusiones de la comunidad y de la reserva de IDs 17-31 'para el futuro', no de una pagina de docs explicita.

- Fuente: https://deskthority.net/wiki/Rollover,_blocking_and_ghosting
- Confianza: medium

### 1. Local - pantalla 'pulsa un boton para unirte'

El patron de union por dispositivo se implementa leyendo event.device en _input: el primer boton de un mando aun no asignado crea un slot de jugador ligado a ese device; el teclado se une con una tecla distinta por esquema.

Diseno propuesto (sintesis a partir de la API, no de un tutorial oficial): autoload PlayerRegistry con slots[0..3] = {player_id, device_type: PAD|KB1|KB2|REMOTE, device_id, color, ready}. En _input(event): si event is InputEventJoypadButton and event.pressed and device no asignado -> asignar slot y generar sus acciones p{n}_*; si event is InputEventKey con la tecla de union de KB1 (p.ej. Espacio) o KB2 (p.ej. Enter) -> slot de teclado. Boton B/Escape para salir del slot; Start con >= 2 listos para empezar. Addons de referencia: matjlars/godot-multiplayer-input (MIT, 1 jugador de teclado + hasta 8 mandos, API MultiplayerInput.is_action_pressed(device, 'jump') y DeviceInput.new(device), convencion device -1 = teclado, listado para Godot 4.2, compatibilidad con 4.7 NO confirmada) y Godot Couch Party 0.1.0 de Domogo (MIT, declarado para Godot 4.7, actualizado 2026-07-20, lobby de hasta 6, GDScript). Ninguno soporta 2 jugadores en un teclado de serie segun sus descripciones.

- Fuente: https://docs.godotengine.org/en/stable/classes/class_inputevent.html
- Confianza: medium

### 1. Local - mapeo SDL y limite de mandos

Desde Godot 4.5 el motor usa SDL 3 para mandos en Windows, macOS y Linux, con la base de datos de mapeos de SDL mas una propia; la doc de 4.7 sigue afirmando que en Windows solo se soportan 4 mandos a la vez por XInput.

Los botones se exponen con layout tipo Xbox (JOY_BUTTON_A/B/X/Y, JOY_AXIS_LEFT_X...) sea cual sea la marca, asi que Xbox, DualShock/DualSense y Switch Pro llegan ya remapeados. Mapeos custom: Input.add_joy_mapping(mapping: String, update_existing: bool = false) o variable de entorno SDL_GAMECONTROLLERCONFIG antes de lanzar. La frase del limite de 4 mandos puede ser texto heredado de antes de SDL3 (no pude confirmar si sigue vigente); para 2-4 jugadores no afecta. Los mandos reciben input aunque la ventana no tenga foco salvo que se active ProjectSettings input_devices/joypads/ignore_joypad_on_unfocused_application (default false, nuevo en 4.7, GH-115119). Los botones de mando no generan eventos echo. 4.6 anadio set_joy_light (LED) y 4.7 sensores de movimiento (experimental).

- Fuente: https://docs.godotengine.org/en/stable/tutorials/inputs/controllers_gamepads_joysticks.html
- Confianza: medium

### 1. Local - vibracion

La vibracion se controla con Input.start_joy_vibration(device: int, weak_magnitude: float, strong_magnitude: float, duration: float = 0) e Input.stop_joy_vibration(device).

Magnitudes 0.0-1.0 para motor debil y fuerte; duration en segundos, 0 = hasta ~65 s o hasta stop. Uso sugerido: golpe recibido start_joy_vibration(dev, 0.3, 0.6, 0.15); KO 1.0/1.0 0.4 s. En online vibrar solo el device del jugador local afectado. En macOS solo 11+ y por USB limitado. Metodos experimentales: is_joy_vibrating, get_joy_vibration_remaining_duration.

- Fuente: https://docs.godotengine.org/en/stable/classes/class_input.html
- Confianza: high

### 2. Online - API de alto nivel en 4.7

El flujo basico en Godot 4.7 es ENetMultiplayerPeer.create_server(port, max_clients = 32, ...) o create_client(address, port, ...) y asignarlo a multiplayer.multiplayer_peer; el servidor siempre tiene id 1 y los clientes un entero positivo aleatorio.

Senales de MultiplayerAPI: peer_connected(id), peer_disconnected(id), connected_to_server(), connection_failed(), server_disconnected(). @rpc por defecto = @rpc('authority', 'call_remote', 'reliable', 0); parametros: 'authority'|'any_peer', 'call_remote'|'call_local', 'unreliable'|'unreliable_ordered'|'reliable', canal entero. TODAS las funciones @rpc de un script deben existir con la misma firma en todos los peers (se valida con checksum que incluye anotacion, funcion, tipo de retorno y NodePath): cliente y host deben correr el mismo build y el mismo arbol de nodos. El canal 0 son en realidad 3 canales (uno por modo). ENet solo usa UDP: para hosting casero hay que reenviar el puerto en UDP. Firmas exactas en https://docs.godotengine.org/en/stable/classes/class_enetmultiplayerpeer.html (create_server(port, max_clients=32, max_channels=0, in_bandwidth=0, out_bandwidth=0); create_client(address, port, channel_count=0, in_bandwidth=0, out_bandwidth=0, local_port=0); hasta 4095 clientes).

- Fuente: https://docs.godotengine.org/en/stable/tutorials/networking/high_level_multiplayer.html
- Confianza: high

### 2. Online - MultiplayerSpawner y MultiplayerSynchronizer

MultiplayerSpawner replica automaticamente nodos instanciados por la autoridad bajo spawn_path, y MultiplayerSynchronizer replica propiedades desde la autoridad con replication_interval y delta_interval configurables; no sincroniza propiedades de tipo Object ni RIDs.

Spawner: propiedades spawn_path, spawn_limit, spawn_function; metodos add_spawnable_scene(path), spawn(data) (devuelve el nodo ya emparentado, no llamar add_child sobre el); senales spawned, despawned; solo la autoridad puede spawnear (https://docs.godotengine.org/en/stable/classes/class_multiplayerspawner.html). Synchronizer: replication_interval (0 = cada frame de red), delta_interval, replication_config, root_path ('..'), public_visibility, visibility_update_mode; senales synchronized, delta_synchronized. SceneMultiplayer: server_relay = true por defecto (el host reenvia entre clientes, topologia estrella), max_sync_packet_size = 1350 bytes, max_delta_packet_size = 65535, auth_callback/auth_timeout 3.0 (https://docs.godotengine.org/en/stable/classes/class_scenemultiplayer.html).

- Fuente: https://docs.godotengine.org/en/stable/classes/class_multiplayersynchronizer.html
- Confianza: high

### 2. Online - peer offline por defecto

El multiplayer_peer por defecto de Godot es OfflineMultiplayerPeer, con el que multiplayer.is_server() devuelve true y get_unique_id() devuelve 1 (TARGET_PEER_SERVER).

Clave de arquitectura: la logica escrita como 'solo el host decide' (if not multiplayer.is_server(): return) funciona sin cambios en partidas 100% locales porque offline el arbol actua como autoridad. Node.get_multiplayer_authority() vale 1 por defecto; set_multiplayer_authority(id, recursive = true); is_multiplayer_authority() (https://docs.godotengine.org/en/stable/classes/class_node.html). La doc no detalla el comportamiento de RPC con el peer offline; usar 'call_local' en los RPC que tambien deban ejecutarse en el emisor.

- Fuente: https://docs.godotengine.org/en/stable/classes/class_offlinemultiplayerpeer.html
- Confianza: high

### 2. Online - WebRTC y WebSocket

WebRTC en escritorio requiere la GDExtension externa webrtc-native (v1.2.2, publicada 2026-09-30, para Godot 4.3+) y un servidor de senalizacion; solo en Web viene integrado.

Clases: WebRTCPeerConnection, WebRTCDataChannel, WebRTCMultiplayerPeer. La pagina de docs esta marcada como no actualizada para 4.7. Releases: https://api.github.com/repos/godotengine/webrtc-native/releases. WebSocketMultiplayerPeer va sobre TCP: una perdida de paquete bloquea todo lo posterior, mal encaje para estado de fisicas a 20-30 Hz (valoracion propia). Para un juego de escritorio no aportan ventaja frente a ENet + Steam; solo tendrian sentido para un export Web.

- Fuente: https://docs.godotengine.org/en/stable/tutorials/networking/webrtc.html
- Confianza: high

### 2. Online - cambios de red entre 4.3 y 4.7

Las guias oficiales de migracion a 4.4, 4.5, 4.6 y 4.7 no listan ningun cambio rompedor en la API de multijugador de alto nivel; el unico cambio de red listado es que en 4.6 metodos de StreamPeerTCP y TCPServer pasaron a las clases base StreamPeerSocket y SocketServer.

4.6: StreamPeerTCP.disconnect_from_host/get_status/poll -> StreamPeerSocket; TCPServer.is_connection_available/is_listening/stop -> SocketServer (compatibles a nivel de codigo). 4.5: arreglo de errores de cache de nodos en MultiplayerSpawners anidados (visto en notas de 4.5 beta 4). Los articulos de beta 1 de 4.4, 4.5, 4.6 y 4.7 no tienen seccion de Network en destacados. No pude leer el changelog interactivo (pagina dinamica) ni el CHANGELOG.md completo, asi que puede haber arreglos menores no listados aqui. Cambios colaterales relevantes: 4.4 ventana de juego embebida y deadzone 0.2; 4.5 driver de mandos SDL3; 4.6 Jolt por defecto solo en 3D nuevo; 4.7 IDs de dispositivo de teclado/raton, ajuste ignore_joypad_on_unfocused_application y colision one-way con direccion en CollisionShape2D (GH-104736). Conclusion: tutoriales de red de 4.3 siguen validos en 4.7. Godot 4.7 salio el 2026-06-18 y 4.7.2 el 2026-08-18.

- Fuente: https://docs.godotengine.org/en/stable/tutorials/migrating/upgrading_to_godot_4.6.html
- Confianza: medium

### 3. Ragdolls - por que no rollback ni lockstep

Los builds oficiales de Godot (incluido 4.7) no permiten avanzar manualmente la simulacion de fisicas: el PR godotengine/godot#76462 que anade PhysicsServer2D/3D.space_step() sigue abierto con milestone 4.x.

En diciembre de 2025 un mantenedor (Clayjohn) explico que no hay mantenedor de fisicas para evaluarlo y que prefieren no fusionar funciones que no pueden soportar; habia actividad en agosto-septiembre de 2026 sobre determinismo y colisiones en rollback. Sin re-simular varios ticks en un frame no hay rollback; y como Godot Physics 2D no es determinista entre maquinas, lockstep (enviar solo inputs) tampoco se sostiene. Un mantenedor de netfox lo dijo asi en 2024: los RigidBody no pueden participar en rollback porque la fisica de Godot no es determinista y no hay interfaz para re-simular; recomendaron copiar el estado fisico del servidor a los clientes (https://github.com/foxssake/netfox/discussions/272).

- Fuente: https://github.com/godotengine/godot/pull/76462
- Confianza: high

### 3. Ragdolls - rollback de fisica en netfox

El rollback de fisica de netfox no funciona con un Godot oficial: exige un build custom con el PR de stepping, el addon Rapier, o el fork Blazium.

Nodos: PhysicsDriver2D/3D (Godot custom o Blazium) o RapierPhysicsDriver2D/3D; NetworkRigidBody2D/3D; mover la logica de _physics_process a _physics_rollback_tick; se activa en Project > Tools > Enable physics driver. Limitaciones documentadas: no mezclar StateSynchronizer con NetworkRigidBody, el driver desactiva el procesado de fisica por defecto, y el coste crece con la complejidad de la escena. Rapier probado por netfox en 0.8.26. Para ragdolls de 11 cuerpos con joints x 4 jugadores, re-simular varios ticks por frame es caro y no encontre ningun ejemplo publico con ragdolls: riesgo alto para un desarrollador solo.

- Fuente: https://foxssake.github.io/netfox/latest/netfox.extras/guides/physics/
- Confianza: high

### 3. Ragdolls - alternativa Rapier 2D

El addon godot-rapier-physics (MIT) publico v0.36.0 el 2026-10-02, declara soporte de Godot 4.7 en su repositorio, ofrece variantes localmente determinista y determinista entre plataformas, serializacion del estado fisico y soporta PinJoint2D, DampedSpringJoint2D y GrooveJoint2D.

Se instala desde Asset Store/AssetLib o copiando addons/ y eligiendo Rapier2D en Project Settings > Physics > 2D > Physics Engine. Limitaciones listadas: sin colision asimetrica, intersect_point distinto, doble precision requiere compilar. Es la unica via realista hacia rollback con fisica en Godot 4.7 sin compilar el motor, pero cambia el comportamiento de todo el ragdoll (hay que re-tunear joints y fuerzas) y habria que decidirlo ANTES de construir el ragdoll. No verifique el comportamiento de ragdolls activos con Rapier.

- Fuente: https://github.com/appsinacup/godot-rapier-physics
- Confianza: medium

### 3. Ragdolls - como lo hizo Stick Fight

Stick Fight: The Game usa un modelo host-cliente P2P sobre Steam, y su lista de tipos de paquete (reconstruida por un servidor dedicado comunitario) indica un hibrido: actualizaciones de estado por jugador mas eventos de dano y fuerza, con peticiones de armas arbitradas por el host.

Tipos relevantes: playerUpdate (10), playerTookDamage (11), playerTalked (12), playerForceAdded (13), playerForceAddedAndBlock (14), playerLavaForceAdded (15), playerFallOut (16), mapChange (18), weaponSpawned (19), weaponThrown (20), clientRequestingWeaponThrow (21), clientRequestingWeaponDrop (22), weaponDropped (23), weaponWasPickedUp (24), clientRequestingWeaponPickUp (25), objectUpdate (26), objectSpawned (27), startMatch (35), kickPlayer (38). Cabecera: timestamp uint32 + tipo de 1 byte; cola: SteamID de 64 bits + canal. INFERENCIA (no documentada por Landfall): cada cliente envia el estado de su propio stickman (playerUpdate), los golpes viajan como eventos de fuerza y dano en vez de depender de que la fisica coincida, y el host arbitra recogida/lanzamiento de armas, objetos y cambio de mapa. El archivo no describe el contenido de playerUpdate ni la frecuencia de envio. Un post de la comunidad fijado por una desarrolladora (Botten Hanna, 15-oct-2017, 'We're working on decreasing desync') describe al host como autoridad y el desync como problema conocido: https://steamcommunity.com/app/674940/discussions/0/1483232961040177497

- Fuente: https://raw.githubusercontent.com/StickFightDev/StickFightDedicatedSrv/master/packets.go
- Confianza: medium

### 3. Ragdolls - juegos similares

ROUNDS (Landfall) usa Photon PUN con resolucion repartida: el golpe se decide en la pantalla del atacante y el bloqueo en la pantalla del rival, segun explicaciones de la comunidad; de Gang Beasts solo pude confirmar que usa servidores con lista por regiones, y de SpiderHeck no encontre informacion tecnica.

Cita de un usuario (Sid, 20-feb-2024), no de Landfall: si le das a alguien en tu pantalla recibe el golpe en la suya. Landfall paga el ancho de banda de Photon (lo mencionan modders). Gang Beasts: notas del parche 0.5.1 hablan de capacidad de servidores, filtros geograficos y de un arreglo para que la fisica del personaje sea independiente del frame rate (https://gangbeasts.game/posts/2017/5/30/patch-notes-for-the-gang-beasts-051-beta-and-information-on-issues-with-the-050-beta-build); no describen el esquema de sincronizacion. Leccion comun: ninguno usa rollback determinista; aceptan desync visual y resuelven los golpes con eventos. Un devlog de otro proyecto (Photon Fusion 2) sincroniza solo la cadera y deja el resto del ragdoll a la fisica local de cada cliente: https://projectnightmares.itch.io/project-nightmares-multiplayer-demo/devlog/751303/synchronizing-a-ragdoll-in-networking-with-photon-fusion-2

- Fuente: https://steamcommunity.com/app/1557740/discussions/0/4336473780320777414
- Confianza: low

### 3. Ragdolls - que sincronizar por cuerpo

La tecnica estandar de sincronizacion de estado para cuerpos rigidos sin determinismo envia por cuerpo posicion, orientacion, velocidad lineal, velocidad angular y un flag de reposo, y suaviza el error solo en lo visual.

Numeros del articulo (3D, 901 cubos): envio a 60 Hz, presupuesto 256 kbps, max 64 actualizaciones por paquete con acumulador de prioridad, jitter buffer de 4-5 frames, error visual multiplicado por 0.95 por frame si es pequeno (<= 25 cm) y 0.85 si es grande (>= 1 m). Alternativa snapshot interpolation (https://gafferongames.com/post/snapshot_interpolation/): los remotos no se simulan, se interpolan entre snapshots con un buffer de retardo; a 10 pps necesita ~350 ms, a 30 pps ~150 ms y a 60 pps ~85 ms; interpolacion hermite (con velocidad) elimina artefactos; la extrapolacion falla con cuerpos rigidos. En 2D por cuerpo: position (Vector2), rotation (float), linear_velocity (Vector2), angular_velocity (float) = 6 floats; si el remoto es un titere interpolado bastan position + rotation = 3 floats.

- Fuente: https://gafferongames.com/post/state_synchronization/
- Confianza: high

### 3. Ragdolls - como aplicarlo en Godot

En Godot no se debe escribir position/linear_velocity de un RigidBody2D directamente desde la red: la doc advierte de comportamientos impredecibles y remite a _integrate_forces(state: PhysicsDirectBodyState2D); para titeres remotos existe freeze = true con freeze_mode = FREEZE_MODE_KINEMATIC.

FREEZE_MODE_KINEMATIC: el cuerpo no recibe gravedad ni fuerzas pero colisiona con otros al moverlo por codigo. Dos formas de mostrar un ragdoll remoto: (A) titere cinematico: cuerpos con freeze cinematico, se les fija global_transform interpolando entre los 2 ultimos snapshots con 66-100 ms de retardo; estable y barato, sin joints que exploten; (B) simulado con correccion: se simula localmente y en _integrate_forces se corrige state.transform, state.linear_velocity y state.angular_velocity hacia el estado recibido (lerp si el error es pequeno, snap si es grande); mas reactivo pero los PinJoint2D pueden dar tirones al corregir 11 cuerpos a la vez. Hilos del foro de Godot: MultiplayerSynchronizer sobre position de un RigidBody produce jitter; solucion: sincronizar variables 'placeholder' y aplicarlas en el paso de fisica; los paquetes se procesan en el ciclo de process, asi que hay que bufferizarlos hasta el ciclo de fisica (https://forum.godotengine.org/t/how-do-you-correctly-sycronize-rigidbody-2d-movement-online/94117 y https://forum.godotengine.org/t/jittery-rigidbody-movement-on-client-side/38377, ejemplos en 3D con Godot 4.1-4.3).

- Fuente: https://docs.godotengine.org/en/stable/classes/class_rigidbody2d.html
- Confianza: high

### 3. Ragdolls - frecuencia y ancho de banda (estimacion propia)

Estimacion: 4 stickmen de 11 cuerpos enviados a 30 Hz ocupan entre ~63 kbps (solo transform cuantizado a 6 bytes por cuerpo) y ~253 kbps (estado completo en float32, 24 bytes por cuerpo) por cliente, y caben en un solo paquete bajo el limite de 1350 bytes de SceneMultiplayer.

CALCULO PROPIO, no medido. Supuesto de 11 cuerpos: cabeza, torso, cadera, 2 brazos, 2 antebrazos, 2 muslos, 2 pantorrillas. Tamanos: como Variant de Godot un float son 8 bytes (4 de cabecera + 4) y un Vector2 12; sincronizar 4 propiedades por cuerpo con MultiplayerSynchronizer = 40 bytes por cuerpo. Empaquetado a mano en PackedByteArray: estado completo float32 = 24 B; estado completo cuantizado int16 = 12 B; solo pos + rot int16 = 6 B. Por snapshot de 44 cuerpos: 1056 B / 528 B / 264 B. A 30 Hz por cliente: 31.7 / 15.8 / 7.9 kB/s = 253 / 127 / 63 kbps; a 20 Hz, dos tercios. Subida del host hacia 3 clientes: x3 (190-760 kbps). Sumar ~40-50 B de cabeceras por paquete (1.2-1.5 kB/s a 30 Hz) y armas/proyectiles. En el modelo de autoridad del propietario cada cliente sube solo su ragdoll (11 x 12 B x 30 = ~4 kB/s = 32 kbps) y el host reenvia. Recomendacion: 30 Hz (cada 2 ticks de fisica a 60), unreliable_ordered, canal propio; eventos (golpe, KO, pickup, spawn) por RPC reliable en otro canal. Cuantizacion sugerida: posicion en 1/8 px en int16, rotacion en int16 (65536 pasos por vuelta).

- Fuente: https://docs.godotengine.org/en/stable/tutorials/io/binary_serialization_api.html
- Confianza: medium

### 3. Ragdolls - patron oficial input vs estado

El patron recomendado por los desarrolladores de Godot para un modelo servidor-autoritativo separa dos sincronizadores por jugador: uno de input con autoridad del cliente y otro de estado con autoridad del servidor, con jugadores instanciados por un MultiplayerSpawner bajo un nodo Players y nombrados con str(peer_id).

El host conecta multiplayer.peer_connected a add_player; el nivel tambien se instancia via MultiplayerSpawner para que los clientes que entran reciban el nivel correcto; acciones criticas (salto) por RPC reliable, direccion por synchronizer. Con ragdolls este modelo puro implica que el cliente ve su propio personaje con retardo de ida y vuelta (no hay prediccion posible sin re-simular): aceptable en LAN o < 50 ms, se siente pesado a > 80-100 ms. Por eso se propone el hibrido con autoridad del propietario sobre su ragdoll.

- Fuente: https://godotengine.org/article/multiplayer-in-godot-4-0-scene-replication/
- Confianza: high

### 4. Addons - netfox

netfox (foxssake/netfox, MIT, gratis) esta activo: la rama main declara version 1.49.4 con commits del 2026-09-26, y su ultima release de GitHub es v1.35.3 del 2025-11-23; declara soporte de 'Godot 4.x' sin mencion explicita de 4.7.

Addons: netfox (nucleo: NetworkTime, RollbackSynchronizer, TickInterpolator), netfox.noray, netfox.extras, netfox.internals. Los ejemplos estan escritos para Godot 4.1. v1.35.3 anadio rollback de fisica (con las condiciones ya descritas), simulador de condiciones de red (latencia y perdida desde Project Settings), RollbackSynchronizer sin input y filtros de visibilidad. Compatibilidad con 4.7: NO confirmada por escrito; hay actividad reciente pero hay que probarlo. Sirve con fisicas: solo con stepping (build custom, Rapier o Blazium). Version en main: https://raw.githubusercontent.com/foxssake/netfox/main/addons/netfox/plugin.cfg ; releases: https://api.github.com/repos/foxssake/netfox/releases

- Fuente: https://github.com/foxssake/netfox
- Confianza: medium

### 4. Addons - Delta Rollback y godot-rollback-netcode

Delta Rollback (GitLab BimDav, MIT) publico el tag 0.10.0 el 2026-10-04 y godot-rollback-netcode de Snopek Games (MIT) publico v1.0.0 el 2026-06-06; ambos son rollback de logica determinista y no resuelven la fisica RigidBody2D de Godot.

Delta Rollback: listado en la Asset Library como 0.5 para Godot 4.2; el tag 0.7 dice 'go back to 4.2 for retro compatibility'; compatibilidad con 4.7 no confirmada. godot-rollback-netcode: tags en https://gitlab.com/snopek-games/godot-rollback-netcode/-/tags ; la entrada de Asset Library es 1.0.0-alpha para 4.2. El juego de su autor (Retro Tank Party) tuvo que reescribir la fisica con un motor determinista propio para usar rollback (https://dsnopek.itch.io/retro-tank-party/devlog/330853/retro-tank-party-v12-rollback-netcode). No pude leer los README para confirmar requisitos exactos. Conclusion: descartados para un juego de ragdolls con Godot Physics.

- Fuente: https://gitlab.com/BimDav/delta-rollback/-/tags
- Confianza: medium

### 4. Addons - GodotSteam

GodotSteam 4.23 se publico el 2026-10-05 con builds para Godot 4.5.2 y 4.7.2 sobre Steamworks SDK 1.65, es MIT y gratuito, y su GDExtension ('GodotSteam GDExtension 4.4+' en la Asset Library) incluye SteamMultiplayerPeer desde GodotSteam 4.17 (diciembre 2025).

El soporte de 4.7 empezo con GodotSteam 4.20 (2026-06-24, https://godotsteam.com/blog/2026/06/24/new-godot-new-godotsteam-and-more/). El repo de GitHub fue archivado el 2026-10-05 y el desarrollo sigue en https://codeberg.org/godotsteam/godotsteam (alli figura 4.23.1). API de SteamMultiplayerPeer (https://godotsteam.com/classes/multiplayer_peer/): create_host(virtual_port = 0), create_client(steam_id, virtual_port = 0), host_with_lobby(lobby_id), connect_to_lobby(lobby_id), get_steam_id_for_peer_id(peer_id), get_peer_id_for_steam_id(steam_id), propiedades no_nagle y no_delay; usa Steam Networking Sockets, con relay automatico. Se asigna a multiplayer.multiplayer_peer y funcionan RPC, MultiplayerSpawner y MultiplayerSynchronizer igual que con ENet. Inicializacion: Steam.steamInitEx(app_id, embed_callbacks) devuelve {status, verbal} (0 = ok, 2 = Steam no esta abierto) y hay que llamar Steam.run_callbacks() en _process si no se embeben (https://godotsteam.com/tutorials/initializing/). Lobbies: Steam.createLobby(tipo, max_players), setLobbyData, requestLobbyList con filtros (https://godotsteam.com/tutorials/lobbies/). No mezclar la GDExtension con el editor precompilado de GodotSteam ni con la GDExtension SMP de ExpressoBits. Al exportar hay que distribuir steam_api64.dll junto al ejecutable.

- Fuente: https://api.github.com/repos/GodotSteam/GodotSteam/releases?per_page=6
- Confianza: high

### 4. Addons - Epic Online Services

El plugin EOSG (3ddelano/epic-online-services-godot, MIT) publico la version 2.3.1 el 2026-09-15 con una correccion explicita de carga del plugin en Godot 4.7; ofrece lobbies y P2P con relay sobre EOS, que es gratuito.

Soporta Godot 4.2+, Windows x64, Linux, macOS, Android e iOS. 2.3.0 (2026-06-09) actualizo a EOS-SDK v1.19.1.2. Incluye un MultiplayerPeer propio para la API de alto nivel segun su README (no verifique el nombre exacto de la clase en esta version). Ventaja: relay y NAT traversal gratis sin pagar Steam Direct y sin depender de la tienda. Coste: crear producto en el Epic Developer Portal, gestionar credenciales y login de jugadores (anonimo/Device ID o cuenta Epic); mas friccion de integracion que GodotSteam. Que EOS da relays gratis y no servidores sale de fuentes de terceros.

- Fuente: https://api.github.com/repos/3ddelano/epic-online-services-godot/releases?per_page=3
- Confianza: high

### 4. Addons - Nakama, W4 Cloud y noray

Nakama (cliente nakama-godot, Apache-2.0, ultima release v3.4.0 del 2024-03-19) y W4 Cloud (backend de codigo abierto, AGPL segun la prensa) exigen operar o pagar un servidor backend; noray (MIT) es un orquestador ligero de NAT punchthrough con relay UDP de respaldo que hay que autoalojar.

Nakama: soporta Godot 4.0+, trae NakamaMultiplayerBridge para usar la API de alto nivel, todo el trafico pasa por el servidor Nakama via WebSocket (TCP + salto extra de latencia, mal encaje para estado de fisica a 30 Hz); autoalojado con Docker (docker-compose con Postgres); Heroic Cloud no muestra tier gratuito (https://heroiclabs.com/pricing/); compatibilidad con 4.7 no confirmada y sin release desde 2024 (https://api.github.com/repos/heroiclabs/nakama-godot/releases). W4 Cloud: lobbies, matchmaking, servidores dedicados autoescalables; precios del servicio gestionado no confirmados (un resultado de busqueda mencionaba 3 planes desde 45 USD/mes en 2024; las paginas de producto dieron 404). noray: runtime Bun v1.3+, imagen Docker ghcr.io/foxssake/noray:main, puertos 8890 (registro de clientes, protocolo de texto sobre TCP), 8891 (metricas), 8809 (registrar remoto) y 49152-51200 (relays UDP); se usa desde Godot con netfox.noray (Noray.connect_to_host, register_host, register_remote, OpenID publico y PrivateID, handshake con Noray.local_port). No pude confirmar que exista una instancia publica de uso libre. Veredicto: Nakama y W4 son excesivos para partidas privadas de 2-4 jugadores; noray solo si se quiere online sin Steam ni Epic y se acepta mantener un VPS.

- Fuente: https://github.com/foxssake/noray
- Confianza: medium

### 5. Conexion - Steam Datagram Relay y coste

Steam Datagram Relay exige tener el juego publicado en Steam, oculta las IP de los jugadores y soporta P2P via ISteamNetworkingSockets; la tasa de Steam Direct es de 100 USD por app, no reembolsable pero recuperable al superar 1000 USD de ingresos brutos ajustados.

SDR: https://partner.steamgames.com/doc/features/multiplayer/steamdatagramrelay (trafico autenticado, cifrado y con limite de tasa; la pagina no indica coste adicional por el relay). Con GodotSteam, host_with_lobby y connect_to_lobby de SteamMultiplayerPeer lo usan por debajo, sin abrir puertos. Pueden aplicarse impuestos sobre la tasa segun el pais. Con el juego en Steam y etiquetado como multijugador local, Remote Play Together se activa automaticamente: solo el anfitrion necesita el juego y los invitados juegan por streaming, sin netcode (https://partner.steamgames.com/doc/features/remoteplay).

- Fuente: https://partner.steamgames.com/doc/gettingstarted/appfee
- Confianza: high

### 5. Conexion - pruebas gratis con Spacewar (app 480)

La documentacion de GodotSteam indica usar el app ID 480 (SpaceWar de Valve) para desarrollo, y advierte que su lista de lobbies esta llena de lobbies de prueba ajenos, por lo que hay que filtrar por metadatos propios.

Formas de fijar el id: Steam.steamInitEx(480, true), Project Settings > Steam > Initialization (GodotSteam 4.14+), OS.set_environment('SteamAppId', '480') + 'SteamGameId', o steam_appid.txt junto al editor (no recomendado, no distribuir). Para probar hacen falta 2 cuentas de Steam en 2 maquinas o VMs: Steam no permite dos sesiones en el mismo equipo; el mantenedor confirma que 480 o el app id propio con una segunda cuenta de playtester son las rutas habituales (https://github.com/GodotSteam/GodotSteam/discussions/881). Filtrar con setLobbyData('game', 'mi_juego') y addRequestLobbyListStringFilter, o unirse por invitacion de amigo. Advertencias sin verificar: un hilo del foro de Godot (enero 2026) recoge una afirmacion de ChatGPT de que createLobby no funciona con 480, que contradice la doc de GodotSteam y nadie la comprobo, y otro usuario opina que usar un app id ajeno incumple los terminos (https://forum.godotengine.org/t/if-i-want-to-test-the-online-multiplayer-functionality-using-steam-do-i-need-to-register-a-game-or-will-using-the-480-app-be-sufficient/131625). Usar 480 solo para prototipar, nunca para distribuir.

- Fuente: https://godotsteam.com/tutorials/lobbies/
- Confianza: medium

### 5. Conexion - UPnP en Godot

Godot incluye la clase UPNP para abrir puertos automaticamente: discover(timeout = 2000, ttl = 2, device_filter = 'InternetGatewayDevice') seguido de add_port_mapping(port, port_internal = 0, desc = '', proto = 'UDP', duration = 0); el descubrimiento bloquea el hilo y no todos los routers lo soportan.

Ejecutar en un Thread para no congelar el juego; query_external_address() da la IP publica para mostrarla al anfitrion; delete_port_mapping(port, proto) al cerrar. La doc recomienda refrescar el mapeo cada ~5 minutos, puerto configurable con reintento, y ofrecer alternativa manual. Sirve como mejora opcional de 'Hostear por IP', no como solucion unica: falla con CGNAT (frecuente en ISP de Latinoamerica y en redes moviles) o con UPnP desactivado.

- Fuente: https://docs.godotengine.org/en/stable/classes/class_upnp.html
- Confianza: high

### 5. Conexion - VPN virtuales, streaming y VPS

Para probar online real sin abrir puertos ni publicar existen redes virtuales con plan gratuito: Tailscale Personal (hasta 6 usuarios, dispositivos ilimitados), ZeroTier (10 dispositivos, 1 red) y Hamachi (5 equipos); con ellas el juego usa ENet contra la IP virtual del anfitrion.

Cifras de paginas de terceros consultadas en 2026 (Tailscale cambio precios el 2026-04-08), no de las paginas oficiales: verificar antes de depender de ellas. Cada tester instala el cliente y se une a la red; en el juego, 'Unirse por IP' con la IP 100.x.y.z. Alternativa sin netcode: Parsec (plan gratuito de uso personal, streaming del PC anfitrion con mandos de los invitados) para playtests remotos del modo local. Servidor barato para noray o servidor dedicado headless: Hetzner CX23 ~5.49 EUR/mes tras la subida de junio de 2026 y Oracle Always Free ARM reducido a 2 OCPU / 12 GB desde el 2026-08-18 (fuentes de terceros, confianza baja). Godot exporta servidor dedicado con el preset 'Export as dedicated server' (feature tag dedicated_server, --headless): https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_dedicated_servers.html

- Fuente: https://costbench.com/software/business-vpn/tailscale/free-plan
- Confianza: medium

### 6. Arquitectura desde el dia 1

La firma de cada @rpc incluye el NodePath y se valida con un checksum de todos los RPC del script, por lo que rutas de nodos, nombres y scripts deben ser identicos en todos los peers: los spawns tienen que pasar por un gestor con nombres deterministas desde el principio.

Decisiones derivadas (sintesis propia apoyada en la doc y en el articulo de scene replication): (1) PlayerInput como objeto de datos por jugador (move: Vector2, aim: Vector2, jump, attack, ability, throw + tick); el stickman nunca llama a Input, solo lee su PlayerInput, que puede rellenarse desde teclado, mando, IA, red o replay. (2) player_id estable 0-3 por slot, distinto de device_id y de peer_id; tabla en PlayerRegistry {player_id, peer_id, device, color, habilidad}. (3) Todo spawn/despawn (jugadores, armas, proyectiles, efectos con gameplay) via SpawnManager con contenedores fijos (World/Players, World/Weapons, World/Projectiles) y nombres deterministas (str(player_id), 'w_%d' % contador). (4) MatchState centralizado en un autoload o nodo unico: dano %, stocks, fase (LOBBY, COUNTDOWN, FIGHT, ROUND_END, RESULTS), semilla de RNG, mapa actual; la UI solo escucha senales, nunca muta estado. (5) Toda decision de reglas (aplicar dano, KO por zona de muerte, recoger arma, soltar arma del cielo, cooldown de habilidad) en funciones que solo ejecuta la autoridad (if not multiplayer.is_server(): return), que offline es el propio juego. (6) Golpes como eventos explicitos apply_hit(attacker_id, victim_id, damage, knockback: Vector2, hit_pos) en vez de efectos implicitos de colisiones dispersas. (7) RNG de gameplay con una sola instancia RandomNumberGenerator con semilla en MatchState, usada solo por la autoridad. (8) Gameplay solo en _physics_process a 60 ticks fijos, nada dependiente de delta de render. (9) Carga de nivel por un LevelLoader unico, nunca change_scene desde un boton. (10) Capa NetworkManager que oculta el peer concreto (Offline, ENet, Steam) tras host(), join(), leave(). (11) Sin referencias cruzadas por ruta absoluta ni grupos para la logica; ids.

- Fuente: https://docs.godotengine.org/en/stable/tutorials/networking/high_level_multiplayer.html
- Confianza: high

### 7. Pruebas en una sola maquina

El editor de Godot 4.7 lanza varias instancias con Debug > Customize Run Instances: 'Enable Multiple Instances', numero de instancias, 'Main Run Args' y, por instancia, argumentos de lanzamiento y feature tags con opcion de sobrescribir los globales.

Lectura en script: OS.get_cmdline_args() y OS.get_cmdline_user_args() (estos ultimos son los que van despues de un ' -- ' separado por espacios); feature tags con OS.has_feature('tag'). Montaje sugerido de 4 instancias: instancia 1 con '-- --host --input=kb' y las 2-4 con '-- --join=127.0.0.1 --input=pad0', '--input=none', etc.; en un autoload: if '--host' in OS.get_cmdline_user_args(): NetworkManager.host(). El panel Debugger tiene Network Profiler (nodos que usan la API multijugador, contadores de entrada/salida y medidor de ancho de banda que no refleja la compresion): https://docs.godotengine.org/en/stable/tutorials/scripting/debug/debugger_panel.html . Trampas: el teclado solo llega a la ventana con foco, pero los mandos llegan a TODAS las instancias porque input_devices/joypads/ignore_joypad_on_unfocused_application es false por defecto, de ahi el argumento --input por instancia. Latencia y perdida artificiales: clumsy (jagt/clumsy, MIT, Windows, basado en WinDivert, funciona tambien de localhost a localhost; https://github.com/jagt/clumsy) o el simulador de red de netfox. Steam no se puede probar con dos cuentas en un mismo PC.

- Fuente: https://docs.godotengine.org/en/stable/tutorials/scripting/debug/overview_of_debugging_tools.html
- Confianza: high

### 8. Alcance - online sin netcode como puente

Steam Remote Play Together se activa automaticamente en juegos etiquetados como multijugador local o pantalla compartida y solo el anfitrion necesita tener el juego; permite jugar online a un juego puramente local sin escribir netcode.

Requiere que el juego este en Steam. Es streaming: los invitados sufren latencia de video e input y su mando aparece como mando local en el PC anfitrion, por lo que el soporte solido de 4 mandos locales es prerequisito. API opcional ISteamRemotePlay::BSendRemotePlayTogetherInvite. Antes de estar en Steam, Parsec cumple el mismo papel gratis. Implicacion de alcance: el modo local completo ya da una forma de jugar a distancia; el netcode propio pasa a ser una mejora de calidad, no un requisito para tener juego.

- Fuente: https://partner.steamgames.com/doc/features/remoteplay
- Confianza: high

## Herramientas

- **GodotSteam GDExtension 4.4+** 4.23 (2026-10-05), Steamworks SDK 1.65 (opcional): Steamworks en Godot: lobbies, invitaciones y SteamMultiplayerPeer con relay SDR para el online de lanzamiento. Instalar solo al llegar al hito de Steam.
  - Instalacion: `Desde el editor: AssetLib > buscar 'GodotSteam GDExtension 4.4+' > Download > Install (queda en res://addons/godotsteam). Alternativa: descargar el zip de releases en Codeberg y copiar addons/godotsteam.`
  - https://codeberg.org/godotsteam/godotsteam | MIT, gratis (publicar en Steam cuesta 100 USD de Steam Direct)
- **clumsy** no confirmada (ultima estable conocida 0.3) (opcional): Simular latencia, perdida y desorden de paquetes en Windows, tambien en trafico localhost, para probar el netcode con varias instancias en un PC.
  - Instalacion: `Descargar el zip de GitHub Releases y ejecutar clumsy.exe como administrador (comprobar si existe paquete con: choco search clumsy).`
  - https://github.com/jagt/clumsy | MIT, gratis
- **Tailscale** ultima (opcional): Red privada virtual para probar online real por IP con amigos sin abrir puertos ni Steam.
  - Instalacion: `winget install Tailscale.Tailscale (verificar el id con: winget search tailscale)`
  - https://tailscale.com | Plan Personal gratuito (hasta 6 usuarios segun fuentes de terceros en 2026; verificar)
- **Parsec** ultima (opcional): Playtests remotos del modo local por streaming, sin netcode, antes de tener online propio o estar en Steam.
  - Instalacion: `winget install Parsec.Parsec (verificar el id con: winget search parsec)`
  - https://parsec.app | Plan gratuito de uso personal
- **netfox (netfox, netfox.extras, netfox.noray)** 1.49.4 en main; release v1.35.3 (2025-11-23) (opcional): Opcional: reloj de red comun, TickInterpolator y simulador de condiciones de red; su rollback de fisica no sirve con Godot oficial.
  - Instalacion: `AssetLib > buscar 'netfox' > Install, y activar los plugins en Project Settings > Plugins. Compatibilidad con 4.7 por probar.`
  - https://github.com/foxssake/netfox | MIT, gratis
- **Epic Online Services Godot (EOSG)** 2.3.1 (2026-09-15) (opcional): Alternativa a Steam: lobbies y P2P con relay gratuito, multiplataforma.
  - Instalacion: `Descargar el zip de GitHub Releases y copiar addons/ al proyecto; crear producto y credenciales en el Epic Developer Portal.`
  - https://github.com/3ddelano/epic-online-services-godot | MIT; EOS gratuito
- **godot-rapier-physics (Rapier 2D)** v0.36.0 (2026-10-02) (opcional): Motor de fisica 2D alternativo con variantes deterministas y stepping; solo si se decide apostar por rollback con netfox.
  - Instalacion: `AssetLib o Asset Store > buscar 'Rapier Physics 2D' > Install; luego Project Settings > Physics > 2D > Physics Engine = Rapier2D.`
  - https://github.com/appsinacup/godot-rapier-physics | MIT, gratis
- **Godot Couch Party** 0.1.0 (2026-07-20) (opcional): Referencia o base de lobby local con union por mando y aislamiento de input, declarado para Godot 4.7.
  - Instalacion: `AssetLib > buscar 'Godot Couch Party' > Install.`
  - https://github.com/Domogo/godot-couch-party | MIT, gratis
- **noray** imagen main (opcional): Orquestador de NAT punchthrough con relay UDP autoalojado, para online sin Steam ni Epic.
  - Instalacion: `docker run -p 8890:8890 -p 8809:8809/udp -p 49152-51200:49152-51200/udp ghcr.io/foxssake/noray:main (mapeo de puertos orientativo; revisar el README).`
  - https://github.com/foxssake/noray | MIT; requiere un VPS propio

## Lo que debe aportar el usuario

- Decidir si el juego se publicara en Steam (implica pagar 100 USD de Steam Direct y crear cuenta de Steamworks); de eso depende usar GodotSteam + relay de Steam o una alternativa gratuita como EOS.
- Decidir el objetivo del online: solo partidas privadas entre amigos por invitacion (recomendado) o tambien matchmaking publico; y si el online es requisito de la primera version o una mejora posterior.
- Cuantos mandos tiene disponibles y de que tipo (Xbox, PlayStation, Switch, genericos) para probar 2-4 jugadores locales; minimo recomendable 2 mandos mas el teclado.
- Modelo o tipo de teclado (membrana de portatil o mecanico con NKRO) para dimensionar cuantas teclas simultaneas aguanta con 2 jugadores.
- Para pruebas de online real: un segundo PC o un amigo con otra conexion a internet; para pruebas con Steam, una segunda cuenta de Steam en otra maquina o VM.
- Confirmar si su router permite UPnP o reenvio de puertos y si su proveedor usa CGNAT (afecta solo a 'hostear por IP').
- Numero maximo de jugadores en online (2 o 4) y si se permite mezclar varios jugadores locales en un mismo PC dentro de una partida online.
- Tolerancia al desync visual y a las trampas: confirmar que se acepta el modelo hibrido sin anti-trampas a cambio de respuesta inmediata del personaje propio.

## Riesgos

- **Desync visible en choques cuerpo a cuerpo: con autoridad del propietario cada pantalla ve al rival con 66-150 ms de retraso, y un golpe que conecta en una pantalla puede no verse igual en la otra.**
  - Mitigacion: Resolver los golpes como eventos (atacante propone, host valida con tolerancia de distancia, victima aplica el knockback) en vez de depender de que la fisica coincida; hitboxes generosas; efecto de impacto en el punto de golpe confirmado; limitar el retardo de interpolacion a 2-3 snapshots.
- **Los joints del ragdoll explotan o dan tirones al corregir cuerpos remotos por red.**
  - Mitigacion: Ragdolls remotos como titeres cinematicos (freeze + FREEZE_MODE_KINEMATIC) sin joints activos, interpolando transforms; nunca escribir position fuera del paso de fisica; teletransportar en vez de interpolar cuando el salto sea grande (respawn).
- **El online nunca se termina o se come el proyecto: es la parte de mayor esfuerzo y riesgo para una sola persona.**
  - Mitigacion: Tratarlo como hito opcional al final; el juego debe ser completo y publicable en local; usar Parsec y Steam Remote Play Together como online sin netcode; spike tecnico corto al principio para validar el modelo.
- **Reescritura al anadir red porque la logica quedo acoplada a Input, a nodos de UI o a spawns dispersos.**
  - Mitigacion: Aplicar desde la fase 0 las reglas de arquitectura (PlayerInput, PlayerRegistry con player_id, SpawnManager, MatchState, reglas solo en la autoridad) y revisarlas en cada mecanica nueva; probar periodicamente con 2 instancias aunque el online no este terminado.
- **Addons y tutoriales de input anteriores a 4.7 fallan por el cambio de device id de teclado y raton (0 pasa a 16 y 32).**
  - Mitigacion: Capa de input propia que compara por tipo de evento (event is InputEventKey) o por constantes; probar cualquier addon de input en 4.7.2 antes de adoptarlo.
- **Errores de checksum de RPC o de ruta de nodo ('Node not found', RPC rechazados) cuando host y cliente tienen arboles o versiones distintas.**
  - Mitigacion: Mismo build en todos los peers con numero de version comprobado al conectar; nombres deterministas en spawns; todos los nodos replicados bajo contenedores fijos con MultiplayerSpawner; declarar los @rpc en scripts presentes en ambos lados.
- **NAT y CGNAT impiden conectar por IP directa; UPnP no esta disponible en muchos routers.**
  - Mitigacion: No prometer online por IP como via principal; usar relay (Steam SDR con GodotSteam o EOS) para el lanzamiento; Tailscale para pruebas; mantener IP directa solo para LAN.
- **Dependencia de Steam: coste de 100 USD, proceso de alta de la app, pruebas que requieren 2 cuentas y 2 maquinas, y app 480 compartida con lobbies ajenos y sin garantias.**
  - Mitigacion: Aislar Steam tras NetworkManager; desarrollar y depurar todo el netcode con ENet; usar 480 solo para prototipar la capa de lobby; evaluar EOSG como alternativa gratuita.
- **Ghosting de teclado con 2 jugadores compartiendo teclado (limite 2KRO en membrana, 6 teclas + modificadores en USB HID).**
  - Mitigacion: Maximo 2 jugadores en teclado; esquemas que no requieran mas de 3 teclas simultaneas por jugador; usar modificadores como botones de accion; recomendar mandos en la UI; pantalla de prueba de teclas.
- **Ancho de banda o tamano de paquete por encima de lo previsto al anadir armas, proyectiles y objetos fisicos del nivel (limite de 1350 bytes por paquete de sincronizacion).**
  - Mitigacion: Cuantizar a int16, enviar solo transform para titeres, 20-30 Hz, flag de reposo para objetos quietos, proyectiles como evento de spawn con semilla y simulacion local en vez de estado continuo; medir con Network Profiler.
- **Ventaja del host y trampas: con autoridad repartida un cliente modificado puede mentir sobre su posicion o sus golpes.**
  - Mitigacion: Aceptarlo para partidas privadas entre amigos; validaciones baratas en el host (distancia maxima de golpe, cooldowns, velocidad maxima); no ofrecer matchmaking publico ni ranking sin revisar el modelo.
- **Compatibilidad no confirmada con Godot 4.7 de netfox, Delta Rollback, godot-rollback-netcode, nakama-godot y godot-multiplayer-input.**
  - Mitigacion: El plan recomendado no depende de ninguno; si se adopta alguno, probarlo primero en un proyecto vacio con 4.7.2 y fijar la version.
- **Durante las pruebas con varias instancias en un PC, un mando controla todas las ventanas a la vez porque el input de mando llega sin foco por defecto.**
  - Mitigacion: Argumento por instancia que decide que dispositivo usa el jugador local (--input=kb, --input=pad0, --input=none), o activar input_devices/joypads/ignore_joypad_on_unfocused_application en un perfil de pruebas.

## Verificacion adversarial

- **[confirmed]** 1. Los builds oficiales de Godot 4.7 no tienen API para avanzar manualmente la fisica: el PR godotengine/godot#76462 (PhysicsServer2D.space_step) sigue abierto (milestone 4.x) en octubre de 2026; no hay rollback de RigidBody2D con Godot Physics sin build custom o motor alternativo.
  - Correccion: Evidencia directa: la pagina del PR muestra estado Open, milestone 4.x, ultima actividad 2026-08-17, y un mantenedor indica que no hay consenso para fusionarlo (falta mantenedor de fisica). La referencia de clase PhysicsServer2D de la doc 4.7 solo lista space_create, space_get_direct_state, space_get_param, space_is_active, space_set_active, space_set_param: no existe space_step. La doc de netfox dice lo mismo ('official Godot releases have no support for manually stepping physics simulations').
  - Fuente: https://github.com/godotengine/godot/pull/76462
- **[confirmed]** 2. GodotSteam 4.23 (2026-10-05) ofrece builds para Godot 4.7.2 con Steamworks SDK 1.65, licencia MIT, y su GDExtension incluye SteamMultiplayerPeer (integrado en el proyecto principal desde GodotSteam 4.17, diciembre 2025).
  - Correccion: Confirmado con dos matices. (a) Ya NO es la ultima: en Codeberg existe 'v4.23.1 (GDExtension)' del 2026-10-07 (asset godotsteam-4.23.1-gdextension-plugin-4.4.zip.tar.xz); el AssetLib (asset id 2445 'GodotSteam GDExtension 4.4+') sigue en 4.23 con fecha 2026-10-05. (b) Los 'builds para Godot 4.7.2 / 4.5.2' son los del sabor pre-compilado (editor + export templates propios, tag v4.23); el GDExtension es un unico plugin 'plugin-4.4' para Godot 4.4+ (tag v4.23-gde) que usa los templates estandar de Godot. El blog de GodotSteam (2025-12-09, version 4.17) dice que MultiplayerPeer se integro en el proyecto principal y en la GDExtension principal; el tutorial oficial usa SteamMultiplayerPeer.new(), peer.create_host(0) y peer.create_client(server_steam_id, 0); la clase tambien expone host_with_lobby(), connect_to_lobby(), no_nagle, no_delay. Aviso oficial: no combinar con la GDExtension steam-multiplayer-peer de ExpressoBits (choque de registro de clase). Los builds 'server' de GodotSteam no incluyen MultiplayerPeer.
  - Fuente: https://codeberg.org/godotsteam/godotsteam/releases
- **[confirmed]** 3. En Godot 4.7 los eventos de teclado y raton ya no usan device 0: usan InputEvent.DEVICE_ID_KEYBOARD (16) e InputEvent.DEVICE_ID_MOUSE (32), cambio listado como rompedor en la guia de migracion 4.6 -> 4.7.
  - Correccion: Valores confirmados en doc/classes/InputEvent.xml de la rama 4.7: DEVICE_ID_EMULATION = -1, DEVICE_ID_KEYBOARD = 16, DEVICE_ID_MOUSE = 32. Matiz: en la guia 'Upgrading from Godot 4.6 to 4.7' aparece en la seccion 'Behavior changes > Input' (no en las tablas de 'Breaking changes'). Texto: los IDs de raton y teclado cambiaron de 0 a las constantes porque algunos joypads usan 0; se recomienda comprobar por tipo de evento o comparar InputEvent.device con las constantes.
  - Fuente: https://docs.godotengine.org/en/stable/tutorials/migrating/upgrading_to_godot_4.7.html
- **[confirmed]** 4a. La tasa de Steam Direct es de 100 USD por aplicacion, recuperable tras 1000 USD de ingresos brutos ajustados.
  - Correccion: Texto oficial: tarifa de 100 USD (o equivalente) por cada app nueva, recuperable en el pago posterior a que el producto alcance al menos 1.000 USD de Adjusted Gross Revenue en Steam Store o compras in-app.
  - Fuente: https://partner.steamgames.com/doc/gettingstarted/appfee
- **[refuted]** 4b. Steam Datagram Relay requiere tener una version del juego publicada en Steam.
  - Correccion: Mal leido el alcance. La frase 'Have a version of your game shipping on Steam' de la doc de SDR es una de las condiciones para dar acceso a la red de relays a jugadores de OTRAS plataformas/tiendas (no-Steam), junto con comprometerse a actualizar el juego cuando Valve lo pida. Para jugadores de Steam lo que hace falta es un AppID de Steamworks (propio = 100 USD de Steam Direct; no encontre texto que exija que el juego este ya publicado). Ademas el tutorial oficial de lobbies de GodotSteam indica que se puede probar con el AppID 480 (Spacewar), filtrando lobbies con un dato de busqueda porque el 480 esta lleno de lobbies ajenos; la intro de GodotSteam avisa que 'sin tu propio app ID estas muy limitado en lo que puedes probar' (sin Inventory, Workshop ni backend). No verificado con fuente primaria: que SDR funcione con un AppID propio aun no lanzado (es lo habitual, confidence media). Un hilo del foro de Godot afirma que con 480 createLobby no crea lobby, pero cita a ChatGPT y contradice el tutorial oficial: tratarlo como no fiable.
  - Fuente: https://partner.steamgames.com/doc/features/multiplayer/steamdatagramrelay
- **[confirmed]** 5. El multiplayer_peer por defecto de Godot es OfflineMultiplayerPeer; con el, multiplayer.is_server() devuelve true y multiplayer.get_unique_id() devuelve 1.
  - Correccion: Doc 4.7 de OfflineMultiplayerPeer: es el MultiplayerAPI.multiplayer_peer por defecto de Node.multiplayer; is_server() devuelve true y get_unique_id() devuelve MultiplayerPeer.TARGET_PEER_SERVER (= 1). La guia high-level 4.7 usa multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new() para cerrar la red.
  - Fuente: https://docs.godotengine.org/en/stable/classes/class_offlinemultiplayerpeer.html
- **[confirmed]** 6. El editor de Godot 4.7 incluye Debug > Customize Run Instances, que permite lanzar varias instancias con argumentos y feature tags distintos por instancia, legibles con OS.get_cmdline_args() y OS.get_cmdline_user_args().
  - Correccion: Doc 4.7 'Overview of debugging tools': opciones Enable Multiple Instances (con selector de cantidad), Main Run Args, Main Feature Tags y, por instancia, Launch Arguments, Feature Tags, Override Main Run Args, Override Main Tags. Detalle a respetar: get_cmdline_user_args() solo devuelve lo que va despues del separador '--' (o '++'); la doc de OS desaconseja pasar argumentos propios sin ese separador. Ej. Launch Arguments de la instancia 1: '-- --host', instancia 2: '-- --join=127.0.0.1'.
  - Fuente: https://docs.godotengine.org/en/stable/tutorials/scripting/debug/overview_of_debugging_tools.html
- **[confirmed]** 7. El rollback de fisica de netfox (MIT; 1.49.4 en main, ultima release GitHub v1.35.3 del 2025-11-23) requiere build custom de Godot con stepping, el addon Rapier o el fork Blazium, segun su documentacion.
  - Correccion: Confirmado: addons/netfox/plugin.cfg en main dice version 1.49.4; la API de GitHub da v1.35.3 publicada 2025-11-23T15:20:53Z como ultima release y ultimo tag (no hay tags posteriores); licencia MIT. La guia de fisica lista exactamente 3 opciones: Godot compilado con el PR #76462, Rapier Physics Addon, o Blazium; hay que anadir un nodo PhysicsDriver2D (Godot parcheado/Blazium) o RapierPhysicsDriver2D (Rapier) y usar NetworkRigidBody2D. Riesgos anadidos que el investigador no menciono: (1) la doc dice que los drivers de Rapier se probaron contra Godot Rapier 0.8.26, y Rapier va por v0.36.0: compatibilidad no garantizada; (2) el AssetLib instala netfox 1.35.3 (assets 2375/2376/2377, Godot minimo 4.1), no 1.49.4; (3) el README solo dice 'Godot 4.x is supported', sin confirmar 4.7; (4) la doc advierte no usar StateSynchronizer con NetworkRigidBody. La URL correcta de la guia es la de netfox.extras (la de /netfox/guides/physics/ da 404).
  - Fuente: https://foxssake.github.io/netfox/latest/netfox.extras/guides/physics/
- **[confirmed]** 8. Las guias de migracion a Godot 4.4, 4.5, 4.6 y 4.7 no listan cambios rompedores en la API multijugador de alto nivel; el unico cambio de red es el traslado en 4.6 de metodos de StreamPeerTCP y TCPServer a StreamPeerSocket y SocketServer.
  - Correccion: Revisados los .rst de la rama 4.7 de godot-docs: 4.4 y 4.5 no tienen seccion Networking ni filas de multijugador; 4.6 tiene seccion 'Networking' con 6 filas, todas de GH-107954 (StreamPeerTCP: disconnect_from_host, get_status, poll -> StreamPeerSocket; TCPServer: is_connection_available, is_listening, stop -> SocketServer), todas compatibles con GDScript (solo get_status rompe compatibilidad binaria en C#); 4.7 no tiene filas de red. Limite de la verificacion: las guias solo listan roturas de API, no bugs; las notas de 4.7.2 mencionan arreglos de 'networking' que no revise.
  - Fuente: https://docs.godotengine.org/en/stable/tutorials/migrating/upgrading_to_godot_4.6.html
- **[confirmed]** Herramienta: GodotSteam GDExtension 4.4+ version 4.23, instalable desde AssetLib buscando 'GodotSteam GDExtension 4.4+', MIT.
  - Correccion: Existe en el AssetLib como asset id 2445, titulo exacto 'GodotSteam GDExtension 4.4+', autor Gramps, version 4.23, modificado 2026-10-05, MIT. En Codeberg ya hay 4.23.1 GDExtension (2026-10-07), descargable como zip. No confundir con 'GodotSteam Server GDExtension 4.4+' (id 3901, sin MultiplayerPeer). El plugin no requiere activarse en Project Settings > Plugins, pero puede pedir reiniciar el editor.
  - Fuente: https://godotengine.org/asset-library/api/asset?filter=godotsteam&godot_version=any
- **[confirmed]** Herramienta: clumsy, ultima estable 0.3, MIT, descargar zip de GitHub Releases y ejecutar como administrador; comprobar paquete con choco search clumsy.
  - Correccion: Release 0.3 publicada 2023-10-21T14:24:02Z (binarios identicos a 0.3 RC4); assets clumsy-0.3-win64-a.zip, -b.zip, -c.zip (y win32). Licencia MIT (archivo LICENSE). El paquete de Chocolatey 'clumsy' EXISTE pero esta en la version 0.2 (obsoleta): no usar choco, descargar el zip de GitHub. No verifique que variante (a/b/c) conviene ni el comportamiento exacto en loopback (confidence low).
  - Fuente: https://github.com/jagt/clumsy/releases
- **[confirmed]** Herramienta: Tailscale, winget install Tailscale.Tailscale, plan Personal gratuito hasta 6 usuarios.
  - Correccion: La pagina oficial de precios dice plan Personal: 0 USD 'Free forever', 'Up to 6 users', 'Unlimited user devices'. El id de winget Tailscale.Tailscale existe (version 1.102.4 segun winstall.app, espejo de winget-pkgs). Comando recomendado: winget install -e --id Tailscale.Tailscale.
  - Fuente: https://tailscale.com/pricing
- **[confirmed]** Herramienta: Parsec, winget install Parsec.Parsec, plan gratuito de uso personal.
  - Correccion: Id de winget Parsec.Parsec confirmado via winstall.app (version 150.104.1.0). La pagina de precios confirma plan Personal Use gratuito (60 FPS, mando/teclado/raton, P2P cifrado). Restriccion: los planes Personal y Warp estan licenciados solo para uso personal no comercial.
  - Fuente: https://parsec.app/pricing
- **[confirmed]** Herramienta: netfox 1.49.4 en main, release v1.35.3; instalar desde AssetLib buscando 'netfox'.
  - Correccion: Existe y es MIT, pero el AssetLib instala la 1.35.3 (netfox id 2375, netfox.noray id 2376, netfox.extras id 2377; Godot minimo declarado 4.1; modificados 2025-11-23). Para la 1.49.4 hay que copiar addons/ desde la rama main. netfox.internals es dependencia obligatoria. Sin declaracion oficial de compatibilidad con Godot 4.7.
  - Fuente: https://godotengine.org/asset-library/api/asset?filter=netfox&godot_version=any
- **[confirmed]** Herramienta: Epic Online Services Godot (EOSG) 2.3.1 (2026-09-15), MIT, con arreglo explicito para Godot 4.7.
  - Correccion: API de GitHub: tag 2.3.1 publicado 2026-09-15T05:27:47Z; notas incluyen 'Fix plugin failing to load on Godot 4.7 by adding explicit GDScript types', soporte de paginas de 16 KB en Android y arreglos de auth/sesiones. 2.3.0 (2026-06-09) actualizo a EOS SDK v1.19.1.2. Licencia MIT (spdx). Descripcion del repo: Godot 4.2+. El tag es '2.3.1' sin prefijo v.
  - Fuente: https://github.com/3ddelano/epic-online-services-godot/releases
- **[uncertain]** Herramienta: godot-rapier-physics v0.36.0 (2026-10-02), MIT; instalar desde AssetLib/Asset Store buscando 'Rapier Physics 2D'; Project Settings > Physics > 2D > Physics Engine = Rapier2D.
  - Correccion: Version, fecha y licencia confirmadas (v0.36.0 publicado 2026-10-02T13:02:58Z; assets godot-rapier-2d-single.zip, godot-rapier-3d-single.zip y variantes static). Ajuste confirmado en el README: activar Advanced Settings y poner Physics > 2D > Physics Engine = 'Rapier2D'. PERO los canales de instalacion no dan esa version: el AssetLib clasico lista 'Rapier Physics 2D - Fast Version with Parallel SIMD Solver' (id 2267) y 'Rapier Physics 2D - Slower Version with Cross Platform Deterministic' (id 2815) en la version 0.8.34 para Godot 4.6 (2026-06-15); el Asset Store nuevo (store.godotengine.org) lista 'Rapier Physics 2D - Parallel SIMD Solver and Cross Platform Determinism' v0.35.2 marcada como inestable (2026-09-20). Para v0.36.0 hay que bajar godot-rapier-2d-single.zip de GitHub Releases y copiar addons/. No pude confirmar con claridad el rango de versiones de Godot soportado por v0.36.0 (el README menciona api-4-7; confidence low). Limitaciones 2D declaradas: sin colisiones asimetricas; intersect_point ignora objetos con input_pickable desactivado.
  - Fuente: https://github.com/appsinacup/godot-rapier-physics/releases
- **[confirmed]** Herramienta: Godot Couch Party 0.1.0 (2026-07-20), MIT, instalable desde AssetLib.
  - Correccion: Esta en el AssetLib (asset id 5361, version 0.1.0, Godot 4.7, MIT, modificado 2026-07-20). Pero en GitHub la ultima es v0.1.3 (2026-07-30T09:02:04Z; v0.1.1 el 2026-07-23; v0.1.0 se publico el 2026-07-19). El README solo documenta instalacion manual copiando addons/couch_party/ (libreria runtime, no hay plugin que activar). Requiere 'Godot 4.7 or later'. Hasta 8 slots (6 por defecto), humanos y bots. Clases: PartySession, DeviceInputRouter, CouchPartyLobbyController (senales state_changed, start_requested, action_resolved), PartyLobby. Usa IDs de dispositivo sinteticos negativos para los esquemas de teclado. Proyecto muy joven (8 commits, un autor): tratar como referencia, no como dependencia critica.
  - Fuente: https://github.com/Domogo/godot-couch-party
- **[confirmed]** Herramienta: noray, docker run -p 8890:8890 -p 8809:8809/udp -p 49152-51200:49152-51200/udp ghcr.io/foxssake/noray:main, MIT.
  - Correccion: Imagen y puertos correctos, pero el comando del README es: docker run -p 8890:8890 -p 8891:8891 -p 8809:8809/udp -p 49152-51200:49152-51200/udp --env-file=.env -t ghcr.io/foxssake/noray:main. Faltaban 8891 (HTTP de metricas, opcional) y --env-file=.env. Puertos: 8890 TCP (registro/peticiones de clientes), 8809 UDP (remote registrar), 49152-51200 UDP (relays). Tambien hay docker-compose. Licencia MIT.
  - Fuente: https://github.com/foxssake/noray
- **[confirmed]** Resumen: la doc de Godot 4.7 sigue diciendo maximo 4 mandos en Windows, con mandos via SDL3 desde 4.5.
  - Correccion: La pagina 'Controllers, gamepads, and joysticks' de la doc 4.7 dice a la vez que desde Godot 4.5 se usa SDL 3 en Windows/macOS/Linux y que 'On Windows Godot only supports up to 4 controllers at a time' por XInput. La doc es internamente contradictoria; para 2-4 jugadores no afecta, pero el limite real con SDL3 no esta verificado.
  - Fuente: https://docs.godotengine.org/en/stable/tutorials/inputs/controllers_gamepads_joysticks.html
- **[uncertain]** Resumen: limite de 1350 bytes de SceneMultiplayer en el que 'cabe' el estado de los ragdolls.
  - Correccion: El numero existe pero esta mal atribuido: en modules/multiplayer/scene_replication_interface.h (rama 4.7) hay 'int sync_mtu = 1350; // Highly dependent on underlying protocol.' y 'int delta_mtu = 65535;'. Es el MTU de los paquetes de sincronizacion de MultiplayerSynchronizer, no un limite general de SceneMultiplayer ni de los RPC. Si los ragdolls se envian con RPC unreliable o send_bytes propios, el limite relevante es el del transporte (ENet / Steam), que no verifique.
  - Fuente: https://raw.githubusercontent.com/godotengine/godot/4.7/modules/multiplayer/scene_replication_interface.h
- **[uncertain]** Resumen: Steam no permite 2 cuentas en la misma maquina (para probar online en un solo PC).
  - Correccion: Solo encontre respaldo en fuentes de terceros (discusion de GodotSteam en GitHub citada por el buscador: Steam no permite dos logins en la misma sesion; la gente usa maquinas separadas o VMs). Ni la doc de Steamworks ni los tutoriales de GodotSteam que revise lo dicen de forma explicita. Planificar igualmente una segunda maquina o VM con una segunda cuenta de Steam para probar el transporte Steam.
  - Fuente: https://github.com/GodotSteam/GodotSteam/discussions/881
- **[uncertain]** Resumen: Steam Remote Play Together da 'online' sin escribir netcode mientras tanto.
  - Correccion: Solo vale si el juego ya esta en Steam: la doc de Steamworks dice que Remote Play Together se habilita automaticamente para juegos listados con Local Multiplayer / Local Co-op / Shared-Split Screen y que solo el anfitrion necesita tener el juego. Es decir, requiere AppID propio (100 USD); antes de eso la unica opcion sin coste de las dos es Parsec (uso personal no comercial). La doc no indica limite de jugadores.
  - Fuente: https://partner.steamgames.com/doc/features/remoteplay

### Huecos detectados

- Versiones ya desfasadas en el resumen: GodotSteam GDExtension va por 4.23.1 (2026-10-07) en Codeberg, Godot Couch Party por v0.1.3 en GitHub, y el AssetLib sirve versiones mas viejas de netfox (1.35.3) y Rapier (0.8.34). El plan debe fijar para cada addon el canal exacto (AssetLib, Asset Store o zip de releases) y la version, y guardarlos en el repo.
- Cadena de compatibilidad netfox + Rapier sin verificar: la doc de netfox dice que sus drivers de Rapier se probaron contra Godot Rapier 0.8.26; Rapier actual es v0.36.0 y el Asset Store marca la v0.35.2 como inestable. Nadie ha comprobado netfox 1.49.4 + Rapier 0.36 + Godot 4.7.2. Si se quisiera rollback, hace falta un spike de 1-2 dias antes de comprometerse.
- Existe en el AssetLib 'Delta Rollback Rapier' de BimDav (asset id 5515, version 0.10.0, Godot 4.7, MIT, modificado 2026-10-04): alternativa de rollback sobre Rapier que el investigador no evaluo. No la revise a fondo (confidence low).
- La decision de motor de fisica (Godot Physics 2D vs Rapier2D) debe tomarse ANTES de afinar el ragdoll: cambiar de motor altera el comportamiento de joints, friccion y estabilidad, y Rapier 2D declara que no soporta colisiones asimetricas. El resumen trata Rapier solo como opcion de netcode, no como decision que condiciona todo el tuning del ragdoll activo.
- Falta el como tecnico de sincronizar RigidBody2D remotos en el modelo hibrido: no se puede escribir position/rotation de un RigidBody2D desde fuera sin pelear con el solver (hay que usar _integrate_forces con state.transform / linear_velocity, o congelar los cuerpos remotos con freeze y FREEZE_MODE_KINEMATIC), como interpolar 11 cuerpos unidos por joints, buffer de interpolacion y que pasa con los joints en los titeres remotos. Es el mayor riesgo tecnico del online y no esta especificado.
- Falta definir la autoridad de golpes en el hibrido: quien decide el dano y el knockback (atacante, victima o host), como se aplica una fuerza a un ragdoll cuyo dueno es otro peer (RPC al dueno, con latencia visible), quien decide el KO al cruzar la blast zone, y la validacion minima de RPC any_peer con multiplayer.get_remote_sender_id(). Con reglas tipo Smash (porcentaje + knockback) los desacuerdos entre peers se notan mas que en Stick Fight.
- Steam: el requisito real para SDR es un AppID, no un juego publicado; se puede prototipar con AppID 480 (lobbies compartidos con desconocidos, hay que filtrar) pero con limitaciones. Falta en el plan: steam_appid.txt, cliente de Steam abierto, segunda cuenta en segunda maquina o VM, y que muchos tutoriales usan la API de ExpressoBits (distinta y que choca con la clase SteamMultiplayerPeer de GodotSteam 4.17+).
- Efecto del cambio de device IDs de 4.7 sobre InputMap no verificado: como deben configurarse los InputEventKey creados por codigo con InputMap.action_add_event (device -1 = todos, o DEVICE_ID_KEYBOARD) para que coincidan en 4.7, y si los addons de input local (incluido Godot Couch Party, que usa IDs negativos sinteticos para teclado) se comportan bien en 4.7.2. Requiere una prueba corta en el editor.
- Menus para 2-4 jugadores locales: el sistema de foco de Control en Godot es de un solo foco, asi que la pantalla de unirse / elegir color con varios mandos a la vez necesita navegacion propia por dispositivo. No se menciona.
- Ciclo de vida de la partida online sin especificar: lobby y estado 'listo', desconexion a mitad de ronda, que pasa si se va el host (ENet y Steam P2P de alto nivel no tienen migracion de host), reinicio de ronda y cambio de mapa con MultiplayerSpawner, y sincronizacion del spawn de armas con semilla o decidido por el host.
- ENet sin Steam fuera de LAN: la doc 4.7 recuerda que hay que redirigir el puerto UDP en el router; no se evaluo la clase UPNP de Godot ni WebRTC (webrtc-native) como alternativa. Tailscale obliga a que cada amigo instale el cliente y entre en la tailnet (gratis hasta 6 usuarios): sirve para playtests, no para lanzamiento.
- EOSG: confirmado que 2.3.1 arregla la carga en Godot 4.7, pero no se verifico el flujo completo (cuenta en Epic Developer Portal, credenciales embebidas en el cliente, tipo de login, relay P2P) ni que su MultiplayerPeer funcione en 4.7.2.
- El calculo de ancho de banda (60-250 kbps) no esta derivado ni verificado, y el limite de 1350 bytes citado es el sync_mtu de MultiplayerSynchronizer, no un limite de RPC. Falta fijar tasa de envio (20-30 Hz), esquema de cuantizacion por cuerpo y canal/modo de transferencia (unreliable_ordered en canal propio para estado, reliable para eventos).
- Pruebas en un solo PC: clumsy por Chocolatey esta obsoleto (0.2), usar el zip 0.3 de GitHub; no se verifico su comportamiento sobre loopback (127.0.0.1) ni posibles conflictos del driver WinDivert con antivirus. Con Customize Run Instances los argumentos propios deben ir despues de '--' para leerlos con OS.get_cmdline_user_args().
- No se revisaron issues abiertos de Godot 4.7.x sobre MultiplayerSpawner / MultiplayerSynchronizer ni las notas de 4.7.1 y 4.7.2 (que mencionan arreglos de red): las guias de migracion solo cubren roturas de API, no bugs conocidos.
- Limite metodologico de esta verificacion: las paginas se leyeron mediante un resumidor automatico; las fechas se tomaron de la API JSON de GitHub y del AssetLib cuando fue posible. Los ids de winget se confirmaron en winstall.app (espejo), no ejecutando winget search.

