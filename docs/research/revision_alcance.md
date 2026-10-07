# Revision del plan: lente alcance

> Material de apoyo generado el 2026-10-07 por agentes de investigacion. **Si contradice `docs/PLAN.md`, manda `docs/PLAN.md`.**
> Nada de esto se ejecuto en Godot: los datos marcados como no verificados se comprueban en la sub-fase que los usa.

## Veredicto

La investigación (secciones 3 a 5.6) es sólida, pero como plan ejecutable el borrador se queda corto justo donde el usuario pidió 'muy específico' y 'fases atómicas'. Solo las fases 0-4 tienen criterio de hecho; las fases 5-11 no tienen criterio, varias no tienen commit y ninguna lista archivos. Las fases 1, 2 y 4 son de 6 a 8 entregas cada una con un solo commit.
Hay 3 fallos que obligan a rehacer trabajo si se ejecuta tal cual:
1) La Fase 1 se mide con input guionizado en headless, pero PlayerInput llega en la Fase 2 y el mecanismo '--scenario' no está definido en ninguna fase.
2) La única receta de corrida de 5.8 (--fixed-fps + --quit-after) no sirve para el par de red: la doc 4.7 dice que --fixed-fps desactiva la sincronización con tiempo real, así que el gate de la Fase 2 daría medidas falsas.
3) No hay árbol de escena fijo ni barrera de carga: los @rpc quedarían en game.tscn y en nodos que se destruyen en cada respawn, y el lobby de la Fase 3 rompería sus rutas.
Además hay dependencias invertidas (MatchState, RoundFlow, Level, cámara, export, parry antes que proyectiles) y contradicciones internas (PlayerInput 'alimentado por red' vs títeres; 'host dueño de proyectiles' vs 'atacante propone'; hit-stop global vs online; Blink y plataformas atravesables vs 'nunca mover el ragdoll').
Falta la regla de proceso que impide que offline y online diverjan. Adjunto sub-fases 0-4 con gate y commit, criterios para 5-11, interfaces, tabla de autoridad, estrategia de pruebas, matriz/gate/lint, decisiones abiertas con defaults y filas para las secciones 7 y 8. Nada de esto toca las decisiones cerradas: el online sigue entrando en la Fase 2.

## Problemas

### [blocker] 6 Fase 0 y Fase 1; 5.7

Los criterios de la Fase 1 ('camina 300 px', 'salta >= 120 px', 'recibe un impulso') se miden en headless, lo que exige input guionizado y un mecanismo de escenarios. Pero player_input.gd se crea en la Fase 2 y '--scenario=<nombre>' aparece en 5.8 sin estar definido en ninguna fase. Tal cual, el stickman de la Fase 1 leería Input directamente (y se reescribe en la Fase 2) o no sería medible.

- **Evidencia:** Fase 1 lista solo 'src/stickman/* (sin red todavía)'; Fase 2 lista player_input.gd; 5.7 dice que PlayerInput 'es lo único que lee el stickman'. La investigación de tooling indica que la simulación de input de los frameworks de test no funciona en headless.
- **Arreglo:** Mover a 0c: DebugHarness + contrato Scenario (bloque 'Interfaces'). Mover a 1a: src/input/player_input.gd, input_provider.gd, script_input_provider.gd y keyboard_input_provider.gd (solo KB1, para el gate humano 1j). Regla con lint: ningún archivo fuera de src/input/ llama a Input.*.

### [blocker] 5.8 (tabla de comandos), Fase 2, sección 10 paso 3

La única receta de corrida es '--fixed-fps 120 --quit-after 600'. Para el par de red no sirve: --fixed-fps desacopla la simulación del reloj real, así que host y cliente avanzan a velocidades distintas y 'enviar a 30 Hz' o 'buffer de 100 ms' dejan de significar nada. --quit-after cuenta iteraciones del bucle principal, no tiempo. El gate de la Fase 2 (error del títere, kbps) daría resultados falsos o intermitentes.

- **Evidencia:** Doc CLI 4.7 (https://docs.godotengine.org/en/stable/tutorials/editor/command_line_tutorial.html): '--fixed-fps: Force a fixed number of frames per second. This setting disables real-time synchronization.' y '--quit-after: Quit after the given number of iterations.' Que en headless las iteraciones no equivalgan a tiempo es inferencia mía.
- **Arreglo:** Dos modos de corrida en 5.8. (A) OFFLINE determinista: --headless --fixed-fps 120; el harness termina por tick físico con get_tree().quit(0|1); --quit-after solo como tope de seguridad. (B) RED en tiempo real: --headless --max-fps 120, SIN --fixed-fps ni --quit-after; el host emite start_scenario cuando todos los peers confirman 'listo' (barrera); cada peer cuenta sus ticks físicos desde ese RPC y termina solo; run_net_pair.ps1 mata ambos procesos si se supera timeout + 10 s. Recetas exactas en el bloque 'Comandos'.

### [blocker] 5.2, 5.6, Fases 2, 3, 8 y 9

No está definido el árbol de escena en ejecución ni cómo se sincronizan las transiciones. SpawnManager vive en game.tscn y menú/lobby/resultados son escenas de ui/: si se cambia de escena, las rutas de nodo de los @rpc dejan de coincidir entre peers. Además, con 'respawn = destruir e instanciar', cualquier @rpc puesto en el Stickman o en un arma recibirá snapshots no fiables dirigidos a un nodo que ya no existe en cada KO, y el gate busca 'ERROR:' en el log.

- **Evidencia:** Investigación multiplayer, hallazgo 6: la firma de cada @rpc incluye el NodePath y se valida con checksum; en GAPS: 'reinicio de ronda y cambio de mapa' sin especificar.
- **Arreglo:** Añadir a 5.2 el bloque 'Árbol de escena fijo'. Una única escena principal Main que nunca se cambia. Nodos con @rpc solo en autoloads y en hijos fijos de Main (SpawnManager, LevelLoader, RoundFlow, CombatAuthority, RagdollRelay; después WeaponAuthority y AbilityAuthority). Entidades dinámicas direccionadas por id (player_id, net_id) + spawn_seq dentro del mensaje, nunca por NodePath. Niveles bajo World/LevelSlot con barrera 'level_loaded' de todos los peers. Prohibido change_scene_to_* (lint). Fijarlo en 2c.

### [major] 6 Fases 1, 2 y 4

No son atómicas. Fase 1 = ragdoll pasivo + músculos + límites + equilibrio + caminar + salto + knockback + A/B de dos motores + rendimiento, con un commit. Fase 2 = sesión + registro + spawn + códec + interpolación + desconexión. Fase 4 = fórmula + datos + hitbox + tubería de red + knockback + zonas + HUD. Además, el A/B al final de la Fase 1 obliga a tunear equilibrio y locomoción dos veces.

- **Arreglo:** Sustituir por las sub-fases 0a-0c, 1a-1j, 2a-2g, 3a-3d y 4a-4h del bloque adjunto (objetivo, archivos, gate medible, commit). El A/B pasa a 1e, después de ragdoll pasivo + músculos y ANTES de tunear equilibrio y locomoción: se decide con escenarios baratos y solo se tunea el motor ganador.

### [major] 6 Fases 5 a 11

Las fases 5, 6b-6d, 7, 8, 9, 10 y 11 no tienen 'Hecho cuando'. 6c, 6d, 9, 10 y 11 no tienen mensaje de commit. Ninguna lista archivos. 6a mezcla marco de armas, spawner, recoger, soltar, lanzar y pistola.

- **Arreglo:** Pegar el bloque 'Criterios de hecho y commits fases 5-11'. Dividir 6a en 3 (entidades del host sincronizadas, recoger/soltar/lanzar, pistola) y 7 en 4 (marco + Embestida, Burbuja, Blink, Pisotón).

### [major] 6 (orden de fases)

Dependencias invertidas: (1) MatchState nace en la Fase 4 pero la Fase 3 necesita la fase de partida LOBBY/LOADING/FIGHT. (2) round_flow.gd y 'reinicio de ronda' están en la Fase 9 pero la Fase 4 ya necesita respawn y fin de partida. (3) level.gd, spawn_point.gd y blast_zone.gd pertenecen a la Fase 8 pero SpawnManager (Fase 2) necesita spawn points y la Fase 1 un nivel de prueba con límites. (4) La cámara llega en la Fase 5 pero las capturas con 2-4 stickmen empiezan en la Fase 1. (5) El parry 'refleja proyectiles' en la Fase 5 y los proyectiles llegan en la Fase 6. (6) 'Manejo de desconexiones' aparece en la Fase 2 y otra vez en la 9.

- **Arreglo:** MatchState.phase/rules/level_id/seed y RoundFlow mínimo en 3c; daño y vidas en 4d; Level + SpawnPoint + level_test + cámara fija en 1b; BlastZone en 4f; parry en 5c solo contra cuerpo a cuerpo y reflejo de balas en 6a3; desconexiones completas en 2f; la Fase 9 queda solo como UI y pulido de flujo.

### [major] 5.3, 5.6, Fase 2

El títere no está especificado. 5.6 dice 'cuerpos con freeze=true + FREEZE_MODE_KINEMATIC' pero 5.3 define una sola stickman.tscn con 10 PinJoint2D, músculos, equilibrio y ShapeCast. No se dice si el títere conserva joints, en qué callback se escriben los transforms, cómo se descartan snapshots de la vida anterior tras un respawn ni cuándo se corta la interpolación.

- **Evidencia:** Doc RigidBody2D 4.7: 'Changing the 2D transform or linear_velocity of a RigidBody2D very often may lead to some unpredictable behaviors'. Investigación multiplayer, GAPS: 'qué pasa con los joints en los títeres remotos' sin especificar.
- **Arreglo:** Stickman.setup(..., mode) con Mode {SIMULATED, PUPPET}. stickman_builder.gd crea en PUPPET los 11 cuerpos congelados cinemáticos SIN joints ni muscles/balance/locomotion, con hurtbox y vista. puppet_driver.gd escribe global_transform solo en _physics_process desde SnapshotBuffer. La cabecera del snapshot lleva spawn_seq (u8) y un bit 'teleported' que corta la interpolación; salto entre snapshots > 200 px = snap. El escenario area_events de 1e comprueba que hitbox/hurtbox detectan contra cuerpos cinemáticos congelados en el motor elegido.

### [major] 5.6 (Eventos) y Fase 6

Autoridad de detección contradictoria: 'el host es dueño de... proyectiles... validación de golpes' frente a 'Golpe: el atacante detecta y propone', y 'balas rápidas como raycast' sin decir en qué peer se lanza el raycast. Tampoco se dice quién detecta trampas, armas lanzadas o explosiones contra un ragdoll que en el host es un títere con ~100 ms de retraso.

- **Arreglo:** Pegar la tabla 'Quién detecta / decide / aplica'. Regla: lo instantáneo del jugador (cuerpo a cuerpo, hitscan) lo detecta el peer dueño del atacante contra títeres; lo que simula el host (proyectil lento, arma lanzada, explosión, trampa) lo detecta el host; el KO lo detecta el dueño de la víctima; el host siempre decide daño y knockback; el dueño de la víctima siempre aplica el impulso.

### [major] 5.7

PlayerInput lista (move, jump, attack, block, ability, throw) sin 'aim', imprescindible para armas de fuego y para Blink 'en la dirección del stick'. La frase 'el mismo objeto se alimenta de la red para títeres' contradice 5.6: los títeres se mueven por snapshots, no por input.

- **Evidencia:** La propia investigación multiplayer (hallazgo 6) define PlayerInput con 'move: Vector2, aim: Vector2, jump, attack, ability, throw + tick'.
- **Arreglo:** Fijar en 1a la interfaz PlayerInput del bloque adjunto (con aim: Vector2; ZERO = usar facing). Proveedores: teclado, mando, script. Borrar la frase sobre la red: en PUPPET input = null. Apuntado por defecto: mando = stick derecho; teclado = última dirección de movimiento no nula; sin ratón en v1.

### [major] 5.5 y Fase 4

No existe el AttackData del 'puñetazo' (daño, BKB, KBG, ángulo, alcance, ticks activos, cooldown) ni el repertorio sin arma; con un solo golpe débil no hay KO. Tampoco hay mecánica de recuperación (salto aéreo), así que cualquier lanzamiento fuera del escenario es muerte. El criterio 'a 0 % empuja poco y a 120 % saca de pantalla' no es medible: depende del ataque, del peso y de la distancia a la zona de muerte.

- **Evidencia:** Cálculo con la fórmula del plan (w=100): d=13, BKB 30, KBG 100, 100 % previo da KB 166.7 y 1200 px/s; a 40 grados con g=980 el alcance balístico es ~1450 px. El KO depende por completo de dónde esté la zona de muerte.
- **Arreglo:** Defaults en .tres. Jab (toque): 5 %, BKB 20, KBG 40, 30 grados, alcance 60 px, activo 6 ticks, cooldown 0.30 s. Golpe fuerte (mantener >= 0.30 s y soltar): 13 %, BKB 30, KBG 100, 40 grados, alcance 70 px, activo 8 ticks, cooldown 0.60 s. Un salto aéreo + control aéreo al 60 %. Criterio 4e: escenario ko_sweep (0-200 % en pasos de 20, víctima en el centro de level_test): desplazamiento máximo monótono (tolerancia 10 %), < 250 px a 0 % y % de KO del golpe fuerte en [90, 160]; si cae fuera se ajusta LAUNCH_K (7.2), no el test.

### [major] 5.5 / Fase 5 frente a 5.6

El hit-stop y la cámara lenta de game_feel.gd siguen la receta de la investigación (Engine.time_scale = 0.05). Engine.time_scale es global del proceso: en online frena la simulación del ragdoll propio y el ritmo de envío de snapshots de ese peer mientras los demás siguen, y cada peer lo aplicaría en instantes distintos. Rompe la promesa de 5.6 de que local y host ejecutan el mismo código.

- **Evidencia:** Doc Engine 4.7: time_scale es 'The speed multiplier at which the in-game clock updates, compared to real time'. Investigación combat: Smash reduce el hitlag con más jugadores.
- **Arreglo:** Un solo camino para local y online: hit-stop VISUAL (congelar 3-9 frames la vista de atacante y víctima, destello y sacudida) sin tocar Engine.time_scale durante FIGHT. Cámara lenta solo en MATCH_END. Lint: 'Engine.time_scale' solo en game_feel.gd.

### [major] Fase 7 (Blink), Fase 8 (plataformas atravesables), hallazgo 3

El hallazgo 3 fija 'nunca mover; respawn = destruir e instanciar', pero Blink teletransporta un ragdoll vivo de 11 cuerpos y la Fase 8 promete plataformas atravesables (one-way poco fiable con extremidades RigidBody2D; Rapier no admite colisión asimétrica). La pausa no aparece en el plan. Si fallan, se descubre en las fases 7-9 con el motor ya elegido 'para siempre'.

- **Evidencia:** Investigación ragdoll: 'one_way_collision con extremidades RigidBody2D es poco fiable'; README de Rapier: sin colisiones asimétricas; issues #63814 y #107542 sobre PinJoint2D al despausar o con process_mode.
- **Arreglo:** Añadir a 1e tres escenarios que cuentan para elegir motor. sc_teleport: mover los 11 cuerpos 200 px en el mismo tick con PhysicsServer2D.body_set_state; separación de joints <= 6 px en los 60 ticks siguientes. sc_oneway: atravesar una plataforma quitando su bit de la máscara de los 11 cuerpos durante 0.3 s. sc_pause: pausar 2 s y reanudar; separación <= 3 px. Sustitutos: si falla teleport, Blink pasa a ser 'Impulso aéreo'; si falla oneway, las plataformas atravesables van a 'Fuera de alcance v1'; pausa solo offline y solo si sc_pause pasa.

### [major] 5.2 (huecos)

Faltan módulos que varias fases necesitan: (a) carpeta de red: códec y puppet_driver están en stickman/ y no hay nada para sincronizar cuerpos del host (armas sueltas, granadas, cajas); (b) registro de contenido con ids estables: un RPC no puede enviar un .tres y listar data/ con DirAccess falla en builds exportadas; (c) constantes de capas (5.4 son números repetidos en 11 cuerpos x 4 jugadores); (d) RNG de partida con semilla; (e) ajustes persistentes (Fase 9) y audio (Fase 10); (f) docs/ de estado, decisiones y protocolo.

- **Arreglo:** Añadir a 5.2: src/net/{protocol.gd, ragdoll_codec.gd, snapshot_buffer.gd, ragdoll_relay.gd, net_rigid_sync.gd, transports/enet_transport.gd}; src/core/{layers.gd, content_db.gd, cmd_args.gd, match_rules.gd}; src/debug/{scenario.gd, scenarios/}; src/levels/level_loader.gd; src/stickman/{stickman_builder.gd, muscles.gd, attack_controller.gd}; src/autoload/{settings.gd (F9), audio.gd (F10)}; docs/{STATUS.md, DECISIONS.md, PROTOCOL.md, TUNING.md}; MatchState.rng con semilla, solo host. ContentDB = lista explícita de preload() con id entero fijo por ataque, arma, habilidad, nivel y color.

### [major] 5.2 (solapes)

Responsabilidades sin dueño único: (1) % y vidas entre match_state.gd, combat_authority.gd y round_flow.gd; (2) respawn entre SpawnManager, RoundFlow y MatchState; (3) slots entre player_registry.gd, device_join.gd y el lobby, mezclando datos replicados (peer, color) con locales (dispositivo); (4) debug_harness.gd parsea 'argumentos CLI' pero --host/--join/--input son de NetManager e InputRouter; (5) NetManager incluye un 'reloj de red' que el modelo de títeres con tick del emisor no necesita.

- **Arreglo:** Pegar la 'Matriz de responsabilidades'. MatchState = datos replicados + señales, sin reglas, con mutadores host_*. CombatAuthority = validar y calcular. RoundFlow = única máquina de fases y único que llama a SpawnManager y LevelLoader. SpawnManager = único que instancia o libera bajo World/Players y World/Entities. PlayerRegistry separa parte replicada y parte local. CmdArgs = clase estática única que lee OS.get_cmdline_user_args(). Quitar 'reloj de red' de NetManager en v1.

### [major] 5.4 y 5.6

5.4 hace chocar los cuerpos de un jugador con 'los otros 3 jugadores'. Con autoridad del dueño, el rival es en cada pantalla un títere cinemático (masa infinita) con ~100 ms de retraso: cada peer ve a su ragdoll empujado por un cuerpo inamovible y los resultados difieren entre pantallas.

- **Evidencia:** Doc RigidBody2D 4.7, FREEZE_MODE_KINEMATIC: 'collides with other bodies along its path when moved'. Investigación combat: 'solo torso choca con torso rival'.
- **Arreglo:** Decidir en 2e con el escenario net_body_block (dos jugadores caminan uno contra otro 5 s). Default: solo pecho y cadera chocan entre jugadores (bits 2-5 solo en esos 2 cuerpos; extremidades con máscara mundo + armas). Si la diferencia entre lo que ve cada peer supera 40 px de media o hay empujones > 300 px/s, desactivar toda colisión cuerpo-cuerpo entre jugadores en v1. Anotar ADR y corregir la tabla 5.4.

### [major] Fase 2, 'Hecho cuando'

'Error medio del títere < 12 px' y '< 40 kbps por jugador' no dicen cómo se miden. El títere muestra el pasado (buffer + latencia), así que comparar posiciones 'en el mismo instante' entre dos procesos da decenas de px en cuanto hay movimiento. Los 18 kbps de 5.6 son solo carga útil (75 B x 30 Hz).

- **Evidencia:** Doc 4.7: ENetMultiplayerPeer.host es 'The underlying ENetConnection'; ENetConnection.pop_statistic 'Returns and resets host statistics', HOST_TOTAL_SENT_DATA = 0.
- **Arreglo:** Cada snapshot lleva el tick del emisor (u16). El dueño vuelca {tick, cadera} por snapshot enviado; el remoto vuelca {tick_mostrado, cadera} por tick físico. tools/compare_dumps.gd (headless -s) interpola la serie del dueño en tick_mostrado y calcula media y p95. Umbrales: media <= 12 px, p95 <= 30 px, retardo mostrado medio <= 150 ms en localhost. Ancho de banda = peer.host.pop_statistic(ENetConnection.HOST_TOTAL_SENT_DATA) del cliente en 10 s; <= 5000 B/s por jugador local. Cadencia en ticks: 1 snapshot cada 4 ticks físicos.

### [major] 5.6 y Fase 6

5.6 solo presupuesta los 11 cuerpos del ragdoll. No dice cómo ven los demás peers un arma EN LA MANO (no está en el códec), cómo se sincronizan armas sueltas, granadas y cajas que simula el host, cómo se arbitra una recogida simultánea ni cómo se replica la munición.

- **Arreglo:** Arma en mano: no se sincroniza; cada peer la dibuja pegada al antebrazo (transform de LOWER_ARM_R + offset de agarre de WeaponData) y WeaponAuthority replica solo {player_id -> weapon_net_id, ammo}. Arma suelta y proyectil lento: RigidBody2D real en el host y títere cinemático en clientes con net_rigid_sync.gd, reutilizando SnapshotBuffer (pos + rot en int16, 8 B con id, 15 Hz, sin envío en reposo). Recogida: request_pickup(player_id, net_id); el host concede al primero y difunde pickup_result. Presupuesto extra aproximado: 3 armas x 8 B x 15 Hz = 3 kbps.

### [major] 5.2 (tests/), 6 y 10

La estrategia de pruebas es una línea en 5.2 y 5 pasos en la sección 10. No hay lista por fase, ni forma de evitar pruebas físicas intermitentes con un motor no determinista, ni tolerancias, ni política para tests inestables.

- **Arreglo:** Pegar el bloque 'Estrategia de pruebas'. Claves: física siempre a paso fijo contando ticks (GUT wait_physics_frames), nunca wait_seconds; se afirman invariantes y umbrales sobre ventanas, nunca trayectorias; 120 ticks de calentamiento; 3 semillas por escenario con perturbación; un test físico entra en la suite solo tras 20 corridas seguidas con margen >= 20 %; cuarentena máxima de 3 tests; campos autoritativos con igualdad exacta entre peers.

### [major] 2 (Online), 6 (cabecera), 10

Falta la regla que evita 'online funciona, local roto' o al revés. El plan solo exige 'prueba con 2 instancias en red' por fase. Nada obliga a volver a pasar el modo offline con 2-4 jugadores locales ni el caso mixto (host con 2 locales + cliente). Ahí se rompe: RPC sin call_local que offline no se ejecutan, lógica bajo is_server() que el cliente dueño nunca corre, peer_id usado donde va player_id.

- **Evidencia:** scene_rpc_interface.cpp rama 4.7: "RPC '...' on yourself is not allowed by selected mode." si el RPC no es call_local; en la llamada local se hace set_remote_sender_override(multiplayer->get_unique_id()).
- **Arreglo:** Pegar 'Matriz de pruebas, gate y lint'. Cada escenario de gameplay se escribe una vez y corre en M1 OFFLINE-2L, M2 RED-1+1 y, desde 3d, M3 RED-2+1; una mecánica no está hecha hasta que los tres dan el mismo resultado autoritativo. tools/gate.ps1 (import, lint, GUT, M1, M2, M3) es condición del commit. Convención de RPC: petición al host = @rpc('any_peer','call_local','reliable') invocada con rpc_id(1, ...); difusión del host = @rpc('authority','call_local','reliable'); 'call_remote' solo en los flujos de snapshots.

### [major] 4.2, 7 y Fase 11

La sección 7 pide 'un segundo PC o un amigo' desde la Fase 4 y Tailscale entra en '4+', pero los export templates y el preset de Windows no llegan hasta la Fase 11: sin build, el amigo necesitaría Godot y el repo. Exportar tan tarde además esconde fallos típicos de build (GDExtension de Rapier, recursos listados por directorio, harness activo).

- **Arreglo:** Mover a 2f: export templates 4.7.2 solo Windows (Erick, desde Editor > Manage Export Templates), export_presets.cfg versionado, tools/export.ps1 (--headless --export-release 'Windows Desktop' hacia .out/build/) y gate export_smoke: el exe exportado se une por 127.0.0.1 a un host lanzado desde el proyecto y pasa net_smoke. La Fase 11 queda para relay y publicación.

### [major] 6 (cabecera), 2 (Git), Fase 0

Las preferencias fijas del usuario están en una frase sin plantilla: no se define qué contiene el 'PLAN + árbol de archivos', ni que la entrega sea solo diffs y archivos nuevos, y los commits son 'por fase' aunque hay sub-fases. Tampoco hay artefacto de continuidad entre sesiones del agente; CLAUDE.md solo lista 3 reglas.

- **Arreglo:** Pegar 'Protocolo por sub-fase'. CLAUDE.md debe incluir: rutas $G y $P, comando de gate, reglas del lint, convención de RPC, prohibiciones (inventar uid, editar .godot/, change_scene, Input fuera de src/input) y 'lee docs/STATUS.md antes de empezar'. docs/STATUS.md se actualiza en cada commit; docs/DECISIONS.md con ADR numerados; docs/PROTOCOL.md con RPC, canales y PROTOCOL_VERSION. Un commit por sub-fase y un tag anotado por fase.

### [major] 6 y 8

No hay hitos ni puertas de decisión: 12 fases lineales con el online encareciendo cada una. La Fase 1 dice 'plan B si ninguno cumple' sin decir cuándo se deja de intentar. La primera vez que Erick puede comprobar si el juego es divertido (1v1 con puños) queda detrás de un lobby completo con navegación de menú por dispositivo.

- **Evidencia:** Investigación combat: 'la diversión 1v1 con solo puños es la primera puerta de validación'.
- **Arreglo:** Hitos: H1 = fin de Fase 1 (ragdoll controlable, gate humano 1j); H2 = fin de Fase 2 (dos ragdolls en red con clumsy); H3 = fin de Fase 4 (1v1 online con puños = puerta de diversión; si no divierte, iterar 4e y 1f-1i antes de armas). Tope: 3 iteraciones de tuning por sub-fase en 1f-1i; si no se cumplen los umbrales, plan B sin más discusión. La Fase 3 entrega un lobby FUNCIONAL con UI de depuración; la navegación por dispositivo y el pulido van a la Fase 9.

### [major] 4.1 y Fase 0

4.1 no da comandos ni verificación de instalación, y tiene datos erróneos: GDScript-formatter '~5 MB' (el zip de Windows pesa 0.9 MB) y Rapier '~49 MB' (v0.36.0 pesa 55.8 MB; 49 MB era v0.35.x). 'git init (rama main)' no fija la rama. El shell es Windows PowerShell 5.1 sin pwsh: no existe '&&', '2>&1' con exe nativos da falsos errores y un .ps1 con acentos sin BOM se lee mal.

- **Evidencia:** Comprobado en la máquina (solo lectura): git 2.50.1; init.defaultBranch y core.autocrlf vacíos en la config global; PowerShell 5.1.22621; pwsh no encontrado. API de GitHub: gdscript-formatter-0.27.0-windows-x86_64.exe.zip = 901 976 bytes; godot-rapier-2d-single.zip v0.36.0 = 55 781 083 bytes; tag de GUT 'v9.7.1', rama godot_4_7, 2026-07-10.
- **Arreglo:** Pegar el bloque 'Comandos de Fase 0 y recetas 5.8'. Usar 'git init -b main'. tools/*.ps1 en ASCII puro, invocados con 'powershell -NoProfile -ExecutionPolicy Bypass -File <ruta absoluta>'. Corregir tamaños en 4.1. Antes de cada descarga, decir a Erick nombre, origen y tamaño.

### [major] 7

A la sección 7 le faltan acciones y decisiones que solo Erick puede hacer y que bloquean sub-fases: identidad de git y copia de seguridad, permiso para abrir ventanas en su escritorio, aviso del Firewall, export templates, repertorio/salto aéreo/apuntado, confirmación del motor de físicas, tipo de teclado, número de jugadores online, cuenta de Tailscale y un segundo jugador para la puerta de diversión.

- **Arreglo:** Pegar el bloque 'Filas que faltan en la sección 7'.

### [major] 8

La tabla de riesgos no cubre: divergencia local/online, tests de física intermitentes, pérdida de contexto del agente, escenas .tscn rotas, rutas de RPC rotas por respawn o cambio de escena, colisión cuerpo a cuerpo con títeres, hit-stop global, Blink/one-way/pausa, ventaja del atacante con latencia, alcance sin hitos, diferencias de la build exportada, pérdida del repo, deriva de versiones y riesgo legal.

- **Arreglo:** Pegar el bloque 'Filas que faltan en la sección 8'.

### [minor] 5.8

'--log-file logs\import.log' es relativo al directorio de trabajo del agente, que se reinicia en cada comando. El comando de GUT no pide informe ni fija el paso de física. No se dice que hay que importar antes de GUT cuando hay scripts nuevos (caché de class_name y archivos .uid).

- **Evidencia:** Doc de GUT: 0 si todo pasa y 1 si algo falla; opciones -gjunit_xml_file y -gconfig (res://.gutconfig.json) existen.
- **Arreglo:** Rutas absolutas siempre. gate.ps1 ejecuta --import primero. GUT con --fixed-fps 120, --log-file absoluto y -gjunit_xml_file; usar $LASTEXITCODE y además escanear el log. El harness imprime una línea 'SCENARIO_RESULT {json}' y sale con get_tree().quit(0|1).

### [minor] 5.2 y Fase 0 (.gitignore)

logs/ y build/ están dentro del proyecto con nombre normal: Godot los escanea, cada PNG de captura se importaría como textura (.import + caché) y un exe o pck exportado dentro de res:// puede colarse en el siguiente export.

- **Arreglo:** Una sola carpeta de salida con punto, .out/ (logs, capturas, volcados JSON, builds), ignorada por git. Verificar en 0a que tras --import no aparece ningún .import dentro de .out/ ni de .tools/; si aparece, añadir un archivo vacío .gdignore en cada una. En el preset de export, excluir tests/*, tools/*, addons/gut/* y docs/*.

### [minor] 4.1 (Rapier), Fase 1, 8 (plan B)

El spike no dice cómo se alterna el motor ni qué pasa con git: si addons/godot-rapier2d/ (zip de 55.8 MB) se commitea y luego 'se borra', queda para siempre en el historial de la única rama. El plan B 'Godot 4.6.3 + Rapier 0.8.35' no es gratis: devuelve el device id de teclado a 0 y exige GUT 9.6.1.

- **Evidencia:** Doc ProjectSettings 4.7: 'Any project setting can be overridden by creating a file named override.cfg in the project's root directory'. README de GUT: 9.6.1 para Godot 4.6.x.
- **Arreglo:** Durante 1e, addons/godot-rapier2d/ y override.cfg van en .gitignore. tools/set_physics.ps1 escribe o borra override.cfg con la sección [physics] y la clave 2d/physics_engine = Rapier2D. Solo si Rapier gana se quita del .gitignore y se commitea junto al cambio en project.godot. Añadir a la fila del plan B: 'obliga a revisar InputRouter (device id) y cambiar GUT a 9.6.1'.

### [minor] 5.6 (Transporte), Fase 2

El primer host() escucha en todas las interfaces y Windows mostrará el aviso del Firewall para el exe de Godot, que requiere un clic de Erick. No hay puerto por defecto escrito. En pruebas con dos instancias un mando controla ambas ventanas.

- **Evidencia:** Doc ENetMultiplayerPeer 4.7: set_bind_ip, 'This is set to the wildcard "*" by default, which binds to all available interfaces'. ProjectSettings: input_devices/joypads/ignore_joypad_on_unfocused_application = false por defecto.
- **Arreglo:** NetManager.host(port, bind_ip). Las pruebas automáticas pasan --bind=127.0.0.1 (set_bind_ip antes de create_server). Puerto por defecto 7777 UDP, configurable. El aviso del Firewall solo aparecerá en la primera prueba LAN o Tailscale: añadirlo a la sección 7. tools/play_host.ps1 y play_join.ps1 fijan --players por instancia.

### [minor] 5.3 y Fase 1

stickman.tscn con 11 RigidBody2D + 10 PinJoint2D + 11 Line2D escrita a mano por el agente es frágil (ids, sub_resources, ancla del joint = posición global del nodo) y habría que duplicarla para el títere sin joints.

- **Evidencia:** Investigación tooling: los .tscn escritos a mano con errores 'producen escenas rotas' y para escenas repetitivas recomienda construirlas por código.
- **Arreglo:** stickman_builder.gd construye el stickman por código desde data/stickman_config.tres con un parámetro mode; stickman.tscn queda como raíz Node2D + script. Los niveles sí son .tscn pequeños, validados por tests/unit/test_levels_valid.gd (4 spawn points, bounds, blast_rect con margen >= 250 px, plataformas >= 32 px de grosor).

### [minor] 5.6 (Ciclo de vida)

Quedan sin regla: unión con la partida empezada, cómo recibe el lobby quien entra, empate al agotarse los 5 minutos y qué pasa si al desconectarse alguien queda un solo jugador.

- **Arreglo:** Defaults: sin unión a mitad de partida (el host rechaza con motivo 'match_in_progress' si phase != LOBBY); al conectar en LOBBY el host envía roster completo + reglas; tiempo agotado: gana quien tenga más vidas, luego menor %, y si persiste es empate; cliente desconectado: sus jugadores pierden todas las vidas y, si queda 1 vivo, MATCH_END; host desconectado: session_ended('host_closed') y vuelta al menú; sin pausa online.

### [minor] 9 y 10

La sección 9 no excluye cosas que alguien dará por incluidas (unión a mitad de partida, espectadores, pausa online, remapeo libre de controles, modo Rondas, equipos, DI, repeticiones, apuntar con ratón). La sección 10 no incluye el modo offline, el caso 2 locales + 1 remoto ni la build exportada.

- **Arreglo:** Añadir esos puntos a 'Fuera de alcance v1' (controles: solo elegir entre 2 esquemas fijos por dispositivo). En la sección 10, sustituir el paso 3 por 'tools\gate.ps1 completo (M1, M2, M3)' y añadir un paso 6: 'la build exportada pasa export_smoke contra el proyecto'.

## Bloques propuestos

### Protocolo por sub-fase (pegar al inicio de la sección 6)

Tamaño: 1 sub-fase = 1 objetivo, <= 6 archivos nuevos, ~400 líneas como máximo, 1 gate, 1 commit.

ANTES de empezar (mensaje a Erick; esperar 'OK'):
1. PLAN: objetivo en una frase y qué NO incluye.
2. ÁRBOL: archivos nuevos (N) y modificados (M) con ruta completa.
3. GATE: comandos exactos y umbrales numéricos.
4. PREGUNTAS: decisiones abiertas de esta sub-fase con su valor por defecto.

AL TERMINAR (mensaje a Erick):
1. Resumen de tools\gate.ps1, una línea por etapa.
2. 'git show --stat HEAD' + rutas de archivos nuevos. Solo diffs de los modificados; nunca volcar archivos completos.
3. Ruta de la captura PNG si hubo cambio visible.
4. docs/STATUS.md actualizado: sub-fase actual, hecho, siguiente, problemas conocidos, tests en cuarentena.

COMMITS: Conventional Commits, uno por sub-fase, solo con gate verde. Scopes: input, stickman, physics, net, lobby, game, combat, weapons, abilities, levels, ui, feel, tools. Cuerpo: 'Gate: import OK | gut X/X | M1 a/a | M2 b/b | M3 c/c'.
Al cerrar cada fase: git tag -a fase-N -m 'fin de fase N' (punto de retorno en rama única).
Si el gate falla 3 veces seguidas: parar, escribir el diagnóstico en STATUS.md y preguntar. Prohibido bajar un umbral sin OK explícito.
Descargas: antes de cada una, decir nombre de archivo, origen y tamaño.

### Sub-fases 0 a 4 (sustituyen a las fases 0-4 de la sección 6)

Formato: ID | Objetivo | Archivos | Hecho cuando (medible desde terminal) | Commit

FASE 0
0a | Carpeta, git y proyecto vacío | .gitignore, .gitattributes, project.godot, CLAUDE.md, VERSIONS.md, CREDITS.md, docs/STATUS.md, docs/DECISIONS.md | --headless --import deja el log sin 'ERROR:' ni 'SCRIPT ERROR'; 'git branch --show-current' = main; no hay .import dentro de .out/ ni .tools/ | chore: initialize godot 4.7.2 project
0b | GUT + formatter + runner | addons/gut/ (v9.7.1), .gutconfig.json, tests/unit/test_smoke.gd, tools/run_tests.ps1, tools/fmt.ps1 | run_tests.ps1 sale 0 y el JUnit XML dice tests=1 failures=0; con un assert falso temporal sale 1 (se revierte antes del commit) | test: add gut 9.7.1 and headless runner
0c | Harness, escenarios, captura y gate | src/core/cmd_args.gd, src/autoload/debug_harness.gd, src/debug/scenario.gd, src/debug/scenarios/sc_empty.gd, src/game/main.tscn + main.gd, tools/{run_scenario,shot,check_log,check_rules,gate}.ps1 | run_scenario.ps1 empty imprime SCENARIO_RESULT con pass=true y sale 0; shot.ps1 empty crea un PNG 1280x720 cuyo píxel central no es el color de fondo; ADR-001 documenta 3 sondas (error de parseo, error de runtime, push_error): qué sale en el log y qué exit code | chore(tools): add debug harness, scenario runner and gate

FASE 1
1a | PlayerInput y proveedores | src/input/{player_input,input_provider,script_input_provider,keyboard_input_provider}.gd, tests/unit/test_player_input.gd | GUT: just_pressed dura exactamente 1 tick; clear() anula todo; to_bits ida y vuelta | feat(input): add player input with script and keyboard providers
1b | Nivel de prueba, capas, cámara fija | src/core/layers.gd, src/levels/{level,spawn_point}.gd, src/levels/level_test.tscn, src/game/fixed_camera.gd | escenario level_smoke: 4 spawn points, bounds y blast_rect válidos; PNG muestra suelo y 2 plataformas | feat(levels): add test level, layer constants and fixed camera
1c | Ragdoll pasivo construido por código | src/stickman/{stickman_config,stickman_builder,segment,stickman_view,stickman}.gd, data/stickman_config.tres, tests/unit/test_stickman_config.gd | ragdoll_drop, 600 ticks: separación máxima de joints <= 3 px, sin NaN, 0 contactos entre cuerpos propios, ningún cuerpo bajo el suelo; ratio de masas <= 5:1 | feat(stickman): add passive ragdoll built from config
1d | Músculos PD y límites | src/stickman/{pose_library,muscles,joint_limits}.gd, tests/unit/test_pose_library.gd | pose_hold (gravedad 0): error angular medio <= 0.10 rad en el tick 120; |omega| media < 0.5 rad/s en ticks 240-360; con muscle_strength = 0 el error > 0.5 rad; pose espejada = ángulos con signo opuesto | feat(stickman): add pd muscles and scripted joint limits
1e | Spike A/B y elección de motor (ADR-002) | tools/set_physics.ps1, src/debug/scenarios/sc_{impulse_stress,area_events,teleport,oneway,pause,perf4}.gd | tabla en DECISIONS.md: 8 escenarios (los 6 nuevos + ragdoll_drop + pose_hold) x 2 motores x 3 corridas. Regla: gana Godot Physics si pasa los 5 obligatorios (drop, pose, impulse, area, perf4); si no, Rapier si los pasa; si ninguno, plan B. Erick confirma. Si Rapier pierde no queda nada suyo en git | chore(physics): choose 2d physics engine
1f | Equilibrio | src/stickman/balance.gd | stand_10s x 3 semillas (empujón lateral 50-150 px/s en el tick 300): cadera dentro de +-10 % de la altura objetivo en ticks 120-1200 salvo los 90 ticks tras el empujón; pecho <= 15 grados de la vertical al final | feat(stickman): add standing balance
1g | Caminar | src/stickman/locomotion.gd | walk_300: >= 300 px en <= 240 ticks; al soltar |vx| < 20 px/s en <= 60 ticks; izquierda y derecha difieren <= 10 % | feat(stickman): add walk cycle
1h | Salto (+ salto aéreo si se acepta el default) | locomotion.gd | apex >= 120 px; coyote: salta a 8 ticks de dejar el borde y no a 16; buffer: pulsar 12 ticks antes de aterrizar salta y 24 antes no | feat(stickman): add jump with coyote time and buffer
1i | Knockback, hitstun y levantarse | stickman.gd | kb_150 (1080 px/s): separación máxima <= 6 px; velocidad nunca por encima del tope; de pie <= 360 ticks tras el hitstun; perf4: media de TIME_PHYSICS_PROCESS < 4 ms en 600 ticks | feat(stickman): add knockback response and get-up
1j | Gate humano H1 | tools/play_local.ps1 | Erick juega 10 min con teclado y responde: ¿responde al input?, ¿se cae solo?, ¿el salto se siente bien? | chore(tools): add local play script

FASE 2
2a | Protocolo y sesión ENet | src/net/protocol.gd, src/net/transports/enet_transport.gd, src/autoload/net_manager.gd, tools/run_net_pair.ps1, sc_net_smoke.gd, tests/unit/{test_protocol,test_offline_rpc}.gd | par en 127.0.0.1: ambos imprimen 'NET_READY peers=2' en <= 5 s; con --proto=999 el cliente termina con session_ended(version_mismatch) y el host sigue; offline: un RPC call_local se ejecuta 1 vez con sender_id() = 1 | feat(net): add enet session with version handshake
2b | Registro replicado | src/autoload/player_registry.gd, tests/unit/test_player_registry.gd | GUT: 4 altas dan ids 0..3, la quinta se rechaza, una baja libera su id, remove_peer borra sus slots; par: ambos vuelcan el mismo roster | feat(net): add replicated player registry
2c | Spawn y árbol fijo | src/game/spawn_manager.gd, main.tscn (World/{LevelSlot,Players,Entities,Fx}), sc_net_spawn.gd | par: cada peer tiene World/Players/P0 y P1; el local es SIMULATED y el otro PUPPET sin joints; offline con 2 jugadores: 2 SIMULATED; despawn + respawn incrementa spawn_seq | feat(net): spawn players with owner authority
2d | Códec | src/net/ragdoll_codec.gd, tests/unit/test_ragdoll_codec.gd | GUT: tamaño exacto = SNAPSHOT_BYTES; error ida y vuelta <= 0.25 px y <= 0.001 rad; posiciones fuera de rango saturan; el tick 65535 -> 0 se trata como más nuevo | feat(net): add ragdoll snapshot codec
2e | Envío 30 Hz + buffer + títere | src/net/{snapshot_buffer,ragdoll_relay}.gd, src/stickman/puppet_driver.gd, tools/compare_dumps.gd, sc_net_walk.gd, sc_net_body_block.gd, tests/unit/test_snapshot_buffer.gd | par 10 s (caminar, saltar), 3 corridas: error de cadera alineado por tick media <= 12 px y p95 <= 30 px; <= 5000 B/s por jugador; ningún salto del títere > 40 px entre ticks; decisión de colisión cuerpo-cuerpo en ADR | feat(net): sync ragdolls with interpolated puppets
2f | Desconexiones, paridad offline, export | net_manager.gd, spawn_manager.gd, sc_net_disconnect.gd, export_presets.cfg, tools/{export,play_host,play_join}.ps1 | cliente terminado con Stop-Process: el host elimina su jugador en <= 6 s sin errores; host terminado: el cliente emite session_ended(host_closed); sc_net_walk pasa en M1; export_smoke: el exe exportado se une al host del proyecto | feat(net): handle disconnects and add windows export
2g | Gate humano H2 | (sin código) | Erick abre clumsy (100 ms, 3 % pérdida): el propio responde igual y el rival se ve fluido | (sin commit)

FASE 3
3a | InputRouter multi-dispositivo | src/input/{input_router,gamepad_input_provider}.gd, tests/unit/test_input_router.gd | GUT con Input.parse_input_event: una tecla (device 16) mueve solo KB1 o KB2 según la tecla; un botón de joypad device 0 mueve solo su slot; las acciones p{n}_* se crean y se borran | feat(input): add per-device input router
3b | Unirse y salir por dispositivo | src/input/device_join.gd, tests/unit/test_device_join.gd | GUT: botón de mando sin asignar llama request_join(GAMEPAD, id); teclas de unión de KB1 y KB2; B/Esc libera; desconectar el mando libera el slot | feat(input): add press-to-join device assignment
3c | Fases de partida y carga sincronizada | src/autoload/match_state.gd (phase, rules, level_id, seed), src/game/round_flow.gd, src/levels/level_loader.gd, tests/unit/test_match_state_phase.gd | par: ambos pasan LOBBY, LOADING, COUNTDOWN, FIGHT en el mismo orden; FIGHT no empieza hasta que todos confirman level_loaded; un tercer peer que conecta en FIGHT se rechaza con 'match_in_progress' | feat(game): add match phases and synced level load
3d | Lobby funcional (UI de depuración) | src/ui/lobby/lobby.tscn + lobby.gd, sc_net_lobby_3.gd | M3 (host con 2 guiones + cliente con 1): 3 stickmen; el guion de cada jugador mueve solo el suyo (los otros se desplazan < 20 px); colores únicos | feat(lobby): add local and online lobby

FASE 4
4a | Fórmula | src/combat/knockback.gd, tests/unit/test_knockback.gd | GUT: tabla de 7 casos del bloque de pruebas con tolerancia 0.05; monotonía en p; velocidad = KB x 7.2 | feat(combat): add smash knockback formula
4b | Datos y registro de contenido | src/combat/attack_data.gd, src/core/content_db.gd, data/attacks/{jab,heavy}.tres, tests/unit/test_content_db.gd | GUT: ids únicos y estables; ContentDB no usa DirAccess | feat(combat): add attack data and content registry
4c | Hitbox, hurtbox y ataques sin arma | src/combat/{hitbox,hurtbox}.gd, src/stickman/attack_controller.gd, sc_punch_detect.gd | M1: un jab a 60 px genera exactamente 1 propuesta por pulsación y a 300 px ninguna; nadie se golpea a sí mismo | feat(combat): add hitbox, hurtbox and unarmed attacks
4d | Tubería de golpe validada por el host | match_state.gd (daño), src/combat/combat_authority.gd, sc_net_hit.gd, tests/unit/test_combat_authority.gd | M1 y M2: tras 5 jabs ambos peers tienen el mismo % (igualdad exacta); hit_seq repetido se ignora; propuesta de un peer que no es dueño del atacante se rechaza; víctima invencible = 0 % | feat(combat): add host-validated hit pipeline
4e | Knockback y hitstun sobre el ragdoll | stickman.gd, combat_authority.gd, sc_ko_sweep.gd | ko_sweep 0-200 % en pasos de 20 con golpe fuerte desde el centro: desplazamiento máximo monótono (tolerancia 10 %), < 250 px a 0 %, % de KO en [90, 160] | feat(combat): apply knockback and hitstun to ragdoll
4f | Zonas de muerte, vidas, respawn | src/levels/blast_zone.gd, round_flow.gd, spawn_manager.gd, sc_net_ko.gd | M1 y M2: cruzar la zona resta 1 vida en ambos peers; respawn en <= 2 s con % a 0 y 2 s de invencibilidad (golpe en ese tiempo = 0 %); snapshots con spawn_seq viejo se descartan sin errores en el log | feat(combat): add blast zones, stocks and respawn
4g | HUD y fin de partida | src/ui/hud/hud.tscn + hud.gd, round_flow.gd (MATCH_END) | M1, M2 y M3: un guion quita 3 vidas a P1; todos los peers emiten match_ended con el mismo ganador y el texto del HUD coincide con MatchState | feat(ui): add damage and stock hud with match end
4h | Gate humano H3 (puerta de diversión) | (sin código) | Erick + 1 persona, 10 partidas (local u online por Tailscale): ¿divierte solo con puños? Si no, iterar 4e antes de la Fase 5 | (sin commit)

### Criterios de hecho y commits para las fases 5 a 11

5a | Cámara de grupo (camera_rig.gd) | camera_frame: 4 stickmen en las esquinas de level_test; todas las caderas dentro del viewport con margen >= 100 px; zoom en [0.45, 1.1]; ningún borde de blast_rect visible | feat(camera): add group camera
5b | Sensación de golpe visual (game_feel.gd, fx/) | hitstop_visual: durante el hit-stop el contador de ticks físicos de ambos peers sigue avanzando (diferencia <= 2); la sacudida vuelve a 0 en <= 0.5 s; Engine.time_scale = 1.0 durante todo FIGHT | feat(feel): add visual hit-stop, shake and impact particles
5c | Parry cuerpo a cuerpo (parry.gd) | M1 y M2: golpe dentro de la ventana (24 ticks) = 0 % y el atacante no puede atacar en 0.5 s; fuera de la ventana = daño normal; segundo parry antes de 0.8 s rechazado | feat(combat): add tap parry against melee
5d | Cámara lenta del KO final | solo en MATCH_END; al volver al lobby Engine.time_scale = 1.0 | feat(feel): add final ko slow motion

6a1 | Entidades del host sincronizadas (net_rigid_sync.gd, weapon_data.gd, weapon.gd, weapon_spawner.gd) | par: la primera arma cae a los 8 s en ambos peers con el mismo net_id; error de posición alineado <= 16 px; nunca más de 3 sueltas | feat(weapons): add host-owned weapon drops
6a2 | Recoger, soltar, lanzar (weapon_authority.gd) | net_pickup_race: dos peticiones en el mismo tick = exactamente 1 dueño, igual en ambos peers; arma lanzada que impacta = 9 % (detecta el host) | feat(weapons): add pickup, drop and throw
6a3 | Pistola hitscan + reflejo por parry | 15 disparos dejan la munición en 0 en ambos peers y el 16.º no dispara; cada impacto 6 %; bala parada con parry daña al tirador | feat(weapons): add pistol with hitscan bullets
6b | Espada y lanza | daño 12 % y 8 %; alcance de lanza >= 1.5 x espada; M1 = M2 | feat(weapons): add sword and spear
6c | Uzi, escopeta, sniper | uzi: 40 balas, >= 10 disparos/s, 2.5 % cada una; escopeta: un disparo a quemarropa <= 18 % y desplaza al tirador >= 80 px; sniper 18 % | feat(weapons): add uzi, shotgun and sniper
6d | Lanzacohetes y lanzagranadas | la explosión daña 16 % a todos en el radio, tirador incluido; la granada explota a 180 +-2 ticks en el host; proyectil simulado por el host | feat(weapons): add rocket and grenade launchers

7a | Marco + anillo + opción 'sin habilidades' + Embestida | segunda petición antes del cooldown rechazada por el host en M2; con la opción desactivada no se ejecuta ninguna | feat(abilities): add ability framework and dash
7b | Burbuja | durante 1.2 s (144 ticks) un golpe da 0 % y una bala se refleja | feat(abilities): add reflect bubble
7c | Blink (o Impulso aéreo si sc_teleport falló en 1e) | desplazamiento de 180-220 px con separación de joints <= 6 px; el títere hace snap, sin interpolar | feat(abilities): add blink
7d | Pisotón | la onda al aterrizar daña a quien esté a <= 150 px y no a 300 px | feat(abilities): add stomp

8 | Un commit por nivel | tests/unit/test_levels_valid.gd pasa para todos los niveles (4 spawn points fuera de trampas, bounds dentro de blast_rect con margen >= 250 px, plataformas >= 32 px de grosor); por trampa un escenario con daño exacto y signo del knockback; rotación: host y cliente cargan el mismo level_id 5 veces seguidas | feat(levels): add level NN with <trampa>

9 | Menús y flujo | flow_cycle x3 (menú, lobby, partida, resultados, revancha, menú) sin errores y sin crecer Performance.OBJECT_ORPHAN_NODE_COUNT; las opciones persisten en user://settings.cfg tras reiniciar; navegación de lobby por dispositivo probada con eventos sintéticos de 2 mandos | feat(ui): add main menu, results and options

10 | Arte y audio | tests/unit/test_credits_complete.gd: cada archivo de assets/ figura en CREDITS.md con licencia; buses Master, SFX y Music; corrida con ventana de 30 s con 4 jugadores: p95 de tiempo de frame < 8.3 ms | feat(audio): add sfx and music / feat(art): add backgrounds and glow

11 | Relay y publicación | el relay entra como src/net/transports/<x>_transport.gd sin cambios fuera de src/net/ y src/ui/; dos builds exportadas pasan net_smoke por el relay; el zip de la build arranca en un PC sin Godot | feat(net): add relay transport / chore(release): add windows release build

### Interfaces mínimas (PlayerInput en 1a; el resto en 2a-2c, 3c y 4d)

# --- src/input/player_input.gd (1a). Lo ÚNICO que lee el Stickman. En PUPPET es null.
class_name PlayerInput
extends RefCounted
const BUTTONS: Array[StringName] = [&'jump', &'attack', &'block', &'ability', &'throw']
var player_id: int = -1
var move: Vector2 = Vector2.ZERO        # componentes en [-1, 1]
var aim: Vector2 = Vector2.ZERO         # ZERO = usar facing
func set_held(button: StringName, held: bool) -> void
func is_held(button: StringName) -> bool
func just_pressed(button: StringName) -> bool     # verdadero exactamente 1 tick físico
func just_released(button: StringName) -> bool
func end_tick() -> void                            # lo llama InputRouter al final de cada tick físico
func clear() -> void                               # hitstun, fin de partida, pérdida de foco
func to_bits() -> int                              # 5 botones en 1 byte (volcados y guiones)

# --- src/input/input_provider.gd: lo implementan Keyboard, Gamepad y Script
class_name InputProvider
extends RefCounted
func poll(into: PlayerInput, tick: int) -> void

# --- src/net/protocol.gd (2a)
class_name Protocol
const VERSION: int = 1                  # +1 al cambiar cualquier firma @rpc o el códec
const DEFAULT_PORT: int = 7777
const CH_EVENTS: int = 1                # reliable
const CH_RAGDOLL: int = 2               # unreliable_ordered
const CH_WORLD: int = 3                 # unreliable_ordered (entidades del host)
const SNAPSHOT_EVERY_TICKS: int = 4     # 120 / 4 = 30 Hz
const INTERP_DELAY_TICKS: int = 12      # 100 ms
# En las anotaciones @rpc escribir el canal como literal (1, 2, 3) y comentar el nombre.

# --- src/autoload/net_manager.gd (2a). Solo transporte y sesión; no sabe de jugadores.
enum Mode { OFFLINE, HOST, CLIENT }
signal session_started(mode: Mode)
signal session_ended(reason: StringName)   # left, host_closed, version_mismatch, connect_failed, full, match_in_progress
signal peer_joined(peer_id: int)            # solo tras handshake de versión correcto
signal peer_left(peer_id: int)
func host(port: int = Protocol.DEFAULT_PORT, bind_ip: String = '*') -> Error
func join(address: String, port: int = Protocol.DEFAULT_PORT) -> Error
func leave(reason: StringName = &'left') -> void
func is_host() -> bool            # true en OFFLINE y HOST; único sitio que consulta multiplayer.is_server()
func is_online() -> bool
func local_peer_id() -> int       # 1 en OFFLINE y HOST
func sender_id() -> int           # envuelve multiplayer.get_remote_sender_id()
func peers() -> PackedInt32Array
func stats() -> Dictionary        # sent_bytes, recv_bytes, sent_packets, recv_packets (pop_statistic)

# --- src/autoload/player_registry.gd (2b). player_id 0..3 lo asigna SOLO el host.
enum DeviceKind { NONE, KEYBOARD_1, KEYBOARD_2, GAMEPAD, SCRIPT }
# Slot replicado: player_id, peer_id, color_id, ready, display_name
# Slot local (no replicado): device_kind, device_id
signal slot_added(player_id: int)
signal slot_removed(player_id: int)
signal slot_changed(player_id: int)
func request_join(kind: DeviceKind, device_id: int = -1) -> void
func request_leave(player_id: int) -> void
func request_set_color(player_id: int, color_id: int) -> void
func request_set_ready(player_id: int, ready: bool) -> void
func player_ids() -> PackedInt32Array
func local_player_ids() -> PackedInt32Array
func owner_of(player_id: int) -> int        # peer_id
func is_local(player_id: int) -> bool
func color_of(player_id: int) -> int
func all_ready() -> bool
func host_remove_peer(peer_id: int) -> void
func snapshot() -> Array[Dictionary]

# --- src/game/spawn_manager.gd (2c). Nodo fijo /root/Main/SpawnManager.
# ÚNICO que instancia o libera bajo World/Players (nombre 'P<player_id>') y World/Entities ('E<net_id>').
signal player_spawned(player_id: int, stickman: Stickman)
signal player_despawned(player_id: int)
signal entity_spawned(net_id: int, node: Node)
signal entity_despawned(net_id: int)
func host_spawn_player(player_id: int, spawn_index: int, invincible_s: float = 0.0) -> void
func host_despawn_player(player_id: int) -> void
func host_respawn_player(player_id: int, spawn_index: int, invincible_s: float) -> void   # spawn_seq + 1
func host_spawn_entity(kind: StringName, content_id: int, pos: Vector2, params: Dictionary = {}) -> int
func host_despawn_entity(net_id: int) -> void
func host_despawn_all() -> void
func get_stickman(player_id: int) -> Stickman    # null si no existe
func get_entity(net_id: int) -> Node
func spawn_seq_of(player_id: int) -> int

# --- src/autoload/match_state.gd (phase en 3c; daño y vidas en 4d). Datos replicados + señales; SIN reglas.
enum Phase { LOBBY, LOADING, COUNTDOWN, FIGHT, MATCH_END }
signal phase_changed(phase: Phase)
signal damage_changed(player_id: int, percent: float)
signal stocks_changed(player_id: int, stocks: int)
signal player_ko(player_id: int, by_player_id: int)
signal match_ended(winner_player_id: int)     # -1 = empate
var phase: Phase
var rules: MatchRules     # stocks = 3, time_limit_s = 300, respawn_invincible_s = 2.0, abilities_enabled = true
var level_id: int
var rng: RandomNumberGenerator    # sembrado por el host; ÚNICA fuente de azar de gameplay
func get_percent(player_id: int) -> float
func get_stocks(player_id: int) -> int
func is_alive(player_id: int) -> bool
func alive_player_ids() -> PackedInt32Array
func snapshot() -> Dictionary                  # volcados JSON y sincronización de un peer nuevo
# Solo host (assert NetManager.is_host()); cada uno difunde su cambio con RPC authority + call_local:
func host_reset(player_ids: PackedInt32Array, rules: MatchRules, level_id: int, rng_seed: int) -> void
func host_set_phase(p: Phase) -> void
func host_add_damage(player_id: int, amount: float) -> float    # devuelve el % nuevo
func host_lose_stock(player_id: int, by_player_id: int) -> int  # devuelve vidas restantes
func host_remove_player(player_id: int) -> void

# --- src/stickman/stickman.gd (1c; modo PUPPET en 2c). No conoce la red ni MatchState.
class_name Stickman
extends Node2D
enum Mode { SIMULATED, PUPPET }
enum Part { HEAD, CHEST, HIP, UPPER_ARM_L, LOWER_ARM_L, UPPER_ARM_R, LOWER_ARM_R, THIGH_L, CALF_L, THIGH_R, CALF_R }  # orden = orden del códec; NO reordenar
signal hitstun_started(duration_s: float)
signal hitstun_ended()
var player_id: int
var mode: Mode
var spawn_seq: int
var input: PlayerInput            # null en PUPPET
var muscle_strength: float        # 0..1
var facing: int                   # +1 o -1
func setup(p_player_id: int, p_mode: Mode, p_spawn_seq: int, config: StickmanConfig, color: Color, p_input: PlayerInput) -> void   # ANTES de add_child, con la raíz ya posicionada
func get_body(part: Part) -> RigidBody2D
func get_reference_position() -> Vector2      # cadera: cámara, zona de muerte, validaciones
func get_reference_velocity() -> Vector2
func is_grounded() -> bool
func is_invincible() -> bool
func set_invincible(seconds: float) -> void
func apply_knockback(velocity: Vector2, hit_part: Part, hitstun_s: float) -> void   # solo SIMULATED
func capture_snapshot(tick: int) -> PackedByteArray     # solo SIMULATED
func push_snapshot(data: PackedByteArray) -> void       # solo PUPPET
func debug_metrics() -> Dictionary    # hip_height, max_joint_sep_px, upright_deg, grounded, speed

# --- src/net/ragdoll_codec.gd (2d). SNAPSHOT_BYTES = 71.
# byte 0 player_id | byte 1 spawn_seq | byte 2 flags (b0 grounded, b1 hitstun, b2 invincible, b3 facing_left, b4 teleported)
# bytes 3-4 tick u16 | 11 x (x i16, y i16, rot i16); x,y en unidades de 0.25 px (+-8191 px); rot = round(rad / PI * 32767)
class_name RagdollCodec
static func encode(player_id: int, spawn_seq: int, flags: int, tick: int, bodies: Array[RigidBody2D]) -> PackedByteArray
static func decode(data: PackedByteArray) -> RagdollSnapshot    # null si el tamaño no coincide

# --- src/net/ragdoll_relay.gd (2e). Nodo fijo /root/Main/RagdollRelay. Los Stickman NO tienen @rpc.
func send(data: PackedByteArray) -> void
@rpc('any_peer', 'call_remote', 'unreliable_ordered', 2)
func _rpc_snapshot(data: PackedByteArray) -> void
# Valida PlayerRegistry.owner_of(player_id) == NetManager.sender_id() y spawn_seq; si no hay stickman, descarta en silencio.

# --- src/combat/combat_authority.gd (4d). Nodo fijo /root/Main/CombatAuthority.
signal hit_confirmed(victim_id: int, attacker_id: int, attack_id: int, new_percent: float, kb_velocity: Vector2, hitstun_s: float, hit_pos: Vector2)
func propose_hit(attacker_id: int, victim_id: int, attack_id: int, hit_seq: int, hit_pos: Vector2, dir_sign: int) -> void
func report_ko(player_id: int, spawn_seq: int) -> void
# Validación en el host: phase == FIGHT; el remitente es dueño de attacker_id; víctima viva y no invencible; attack_id existe;
# cooldown del ataque respetado; distancia atacante-víctima vista por el host <= alcance + 150 px; (attacker_id, hit_seq) no repetido.

# --- src/levels/level.gd (1b)
class_name Level
extends Node2D
@export var level_id: int
@export var bounds: Rect2          # zona jugable, la usa la cámara
@export var blast_rect: Rect2      # fuera de aquí = KO; contiene a bounds con margen >= 250 px
func spawn_points() -> Array[Vector2]         # exactamente 4, ordenados por nombre
func weapon_drop_xs() -> PackedFloat32Array

# --- src/debug/scenario.gd (0c)
class_name Scenario
extends RefCounted
func id() -> StringName
func duration_ticks() -> int
func on_start(ctx: ScenarioContext) -> void
func drive(player_id: int, tick: int, into: PlayerInput) -> void
func on_tick(ctx: ScenarioContext, tick: int) -> void
func verdict(ctx: ScenarioContext) -> Dictionary      # pass: bool, metrics: Dictionary, failures: Array

# Argumentos de usuario (después de '--'), leídos SOLO por src/core/cmd_args.gd:
# --mode=offline|host|join  --addr=  --port=  --bind=  --players=kb1,kb2,pad0,script  --scenario=  --seed=  --dump=  --shot=  --shot-at=  --proto=

### Árbol de escena fijo y matriz de responsabilidades (nueva sub-sección 5.2.1)

/root
  CmdArgs no es autoload (clase estática).
  Autoloads en este orden: NetManager, PlayerRegistry, MatchState, GameFeel, DebugHarness
  Main  (src/game/main.tscn; escena principal ÚNICA; nunca change_scene)
    World (Node2D; no se mueve nunca)
      LevelSlot   <- LevelLoader instancia aquí el nivel con nombre fijo 'Level'
      Players     <- P0..P3 (Stickman)
      Entities    <- E<net_id> (armas sueltas, proyectiles lentos, cajas)
      Fx          <- solo local, nunca replicado
    SpawnManager, LevelLoader, RoundFlow, CombatAuthority, RagdollRelay   (+ WeaponAuthority en F6, AbilityAuthority en F7)
    CameraRig
    UI (CanvasLayer): MainMenu, Lobby, Hud, Results, Options; se muestran u ocultan según MatchState.phase

Reglas:
1. Los @rpc viven solo en autoloads y en hijos fijos de Main. Nunca en Stickman, armas ni niveles.
2. Entidades dinámicas se direccionan por player_id o net_id + spawn_seq dentro del mensaje.
3. Cambio de nivel = RoundFlow (host) -> LevelLoader.load(level_id) en todos -> cada peer responde level_loaded -> el host espera a todos (timeout 10 s) -> spawn.
4. Spawn con RPC fiables explícitos del host (authority + call_local) y nombres deterministas; ADR-003 anota que MultiplayerSpawner queda como alternativa descartada, porque no hay unión a mitad de partida y hace falta spawn_seq y modo por peer.

Quién hace qué (y quién NO):
- NetManager: transporte, sesión, handshake de versión. No conoce jugadores.
- PlayerRegistry: quién juega (slots). No instancia nada.
- MatchState: datos replicados + señales. No contiene reglas; solo mutadores host_*.
- RoundFlow (host): única máquina de fases; único que llama a MatchState.host_set_phase, a SpawnManager.host_* de jugadores y a LevelLoader; decide respawn y fin de partida.
- SpawnManager: único que instancia o libera bajo World/Players y World/Entities.
- CombatAuthority (host): valida golpes y KO, calcula daño y knockback con knockback.gd, escribe en MatchState, difunde hit_confirmed.
- Stickman: física y pose. No conoce la red ni MatchState.
- RagdollRelay + PuppetDriver: único camino de los snapshots.
- InputRouter, DeviceJoin: dispositivos locales -> PlayerInput; DeviceJoin solo llama a PlayerRegistry.request_*.
- UI: escucha señales y llama a request_*; nunca muta estado.
- GameFeel: efectos visuales locales al oír hit_confirmed o match_ended; nunca cambia gameplay.
- DebugHarness: escenarios, volcados y capturas; inerte si no hay --scenario.

### Tabla 'Quién detecta / decide / aplica' (pegar en 5.6, sustituye a la lista de Eventos)

Evento | Lo detecta | Lo decide (siempre el host) | Lo aplica
Golpe sin arma o con arma blanca | peer dueño del atacante (hitbox real contra hurtbox del títere) | CombatAuthority valida y calcula daño + knockback | el dueño de la víctima aplica el impulso; todos actualizan %
Bala hitscan | peer dueño del tirador (raycast local contra títeres) | igual | igual
Proyectil lento, arma lanzada, explosión | host (simula la entidad y ve los títeres) | host | dueño de la víctima
Trampa | host (hurtbox del títere en el host) | host | dueño de la víctima
KO por zona de muerte | dueño de la víctima (su cadera real cruza blast_rect) | host confirma: phase FIGHT, jugador vivo, spawn_seq coincide | host: vida - 1 y respawn vía RoundFlow
Recoger, soltar, lanzar arma | el dueño lo pide | WeaponAuthority concede al primero en llegar | todos
Disparo | el dueño lo pide con origen y dirección | host valida munición y cadencia | todos reproducen el efecto con la semilla del evento
Habilidad | el dueño la pide | AbilityAuthority valida cooldown y opción de partida | el dueño ejecuta el efecto físico; todos el visual
Parry | el dueño de quien bloquea envía parry_started | host: el golpe se anula si llega dentro de ventana + tolerancia (RTT/2, máximo 100 ms) | host
Aparición de arma | host con MatchState.rng | host | todos

Consecuencias aceptadas (añadir a riesgos): gana el atacante en caso de duda; la víctima puede recibir un golpe que en su pantalla 'no llegó'; el parry online es más permisivo que en local.

### Estrategia de pruebas (nueva sección 5.9)

REGLAS PARA FÍSICA NO DETERMINISTA
1. Tests y escenarios offline corren con --fixed-fps 120 y cuentan ticks (GUT: await wait_physics_frames(n); escenarios: Engine.get_physics_frames()). Prohibido wait_seconds en pruebas de física.
2. Nunca se afirman posiciones o trayectorias exactas: solo invariantes y umbrales sobre ventanas de ticks (máximo, media, p95).
3. Calentamiento: se ignoran los primeros 120 ticks tras cada spawn.
4. Azar: todo el gameplay usa MatchState.rng con la semilla de --seed; los escenarios con perturbación corren con semillas 1, 2 y 3 y deben pasar las tres.
5. Admisión: un test físico entra en la suite cuando pasa 20 corridas seguidas (run_tests.ps1 -Repeat 20) y el valor medido tiene >= 20 % de margen sobre el umbral. Si no, se arregla el controlador o se renegocia el umbral con Erick.
6. Cuarentena: un test intermitente pasa a tests/quarantine/ con entrada en STATUS.md; máximo 3; no bloquean el commit pero sí el cierre de fase.
7. Red (2 procesos): tiempo real, --max-fps 120, host en 127.0.0.1, barrera de inicio, salida por el harness, watchdog en PowerShell; cada escenario de red corre 3 veces y deben pasar las 3.
8. Entre peers: phase, %, vidas, ganador, dueño de arma y munición con igualdad exacta; posiciones alineadas por tick del emisor (media <= 12 px, p95 <= 30 px).
9. Funciones puras (knockback, códec, registro, buffer, ContentDB): unitarios sin escena, tolerancia 1e-3.
10. Cada bug corregido deja un test o escenario que lo reproduce.

TABLA DE KNOCKBACK PARA test_knockback.gd (p = % después del golpe; tolerancia 0.05)
p=10, d=10, w=100, kbg=100, bkb=0 -> 26.4
p=10, d=10, w=100, kbg=100, bkb=30 -> 56.4
p=50, d=10, w=100, kbg=100, bkb=30 -> 90.0
p=120, d=10, w=100, kbg=100, bkb=30 -> 148.8
p=120, d=10, w=80, kbg=100, bkb=30 -> 160.0
p=120, d=10, w=100, kbg=50, bkb=0 -> 59.4
p=118, d=17.8, w=98, kbg=99, bkb=25 -> 206.37
Además: velocidad(KB = 150) = 1080 px/s; KB creciente en p; hitstun = clamp(KB * 0.4 / 60, 0.1, 0.9).

PRUEBAS POR FASE (U = unitario GUT, E = escenario; M1/M2/M3 = modos)
F0: U test_smoke. Sondas ADR-001.
F1: U player_input, pose_library, stickman_config. E (M1, 1 jugador): ragdoll_drop, pose_hold, impulse_stress, area_events, teleport, oneway, pause, perf4, stand_10s, walk_300, jump_apex, jump_coyote, jump_buffer, kb_150.
F2: U protocol, offline_rpc, player_registry, ragdoll_codec, snapshot_buffer. E (M2): net_smoke, net_spawn, net_walk, net_body_block, net_disconnect; (M1): net_walk en offline; export_smoke.
F3: U input_router, device_join, match_state_phase. E (M3): net_lobby_3; (M2): net_late_join_rejected.
F4: U knockback, content_db, combat_authority, match_state_damage. E (M1, M2, M3): punch_detect, net_hit, ko_sweep, net_ko, net_match_end.
F5: E camera_frame, hitstop_visual, parry_window (M1 y M2).
F6: U weapon_data. E net_weapon_drop, net_pickup_race, net_pistol_ammo, net_throw_hit, shotgun_recoil, grenade_fuse, explosion_radius.
F7: U ability_cooldown. E net_ability_reject + uno por habilidad.
F8: U levels_valid. E uno por trampa + net_level_rotation.
F9: E flow_cycle, settings_persist. F10: U credits_complete. F11: E export_smoke con relay.

Mandos sin hardware: InputRouter y DeviceJoin se prueban con eventos sintéticos (Input.parse_input_event con InputEventJoypadButton y device 0..3); la prueba con mandos reales es un gate humano aparte.

### Matriz de pruebas, gate y lint (regla de proceso contra 'local roto / online roto')

MODOS
M1 OFFLINE-2L : 1 proceso, 2 jugadores con guion, --headless --fixed-fps 120
M2 RED-1+1    : host (1 guion) + cliente (1 guion) en 127.0.0.1, tiempo real
M3 RED-2+1    : host (2 guiones) + cliente (1 guion) (desde 3d)
M4 VISUAL     : M1 con ventana y PNG que el agente abre (cuando hay cambio visible)
M5 HUMANO     : Erick juega (1j, 2g, 4h y cierre de cada fase desde la 5)

MÍNIMO POR FASE
F0: import + GUT | F1: M1 (1 jugador) + M4 + M5 | F2: M1 + M2 + M4 + M5 | F3 en adelante: M1 + M2 + M3 (+ M4 si es visible, + M5 al cerrar fase)

REGLA: un escenario de gameplay se escribe UNA vez (independiente del modo) y se ejecuta en todos los modos de su fase. La mecánica no está hecha hasta que todos dan el mismo resultado autoritativo. Lo que solo pasa en un modo no se commitea.

tools\gate.ps1 (condición de todo commit), en orden y parando al primer fallo:
1. --headless --import + escaneo del log
2. check_rules.ps1 (lint)
3. gdscript-formatter --check sobre src/ y tests/
4. GUT (unitarios)
5. Escenarios M1 de la fase y de TODAS las fases anteriores (regresión)
6. Escenarios M2 y M3 (ídem)
7. Resumen: 'Gate: import OK | gut X/X | M1 a/a | M2 b/b | M3 c/c'

LINT (check_rules.ps1, con Select-String sobre src/)
R1  'Input\.' fuera de src/input/
R2  'multiplayer\.is_server\(' o 'multiplayer_peer\s*=' fuera de src/autoload/net_manager.gd y src/net/transports/
R3  'get_remote_sender_id\(' fuera de net_manager.gd
R4  'randf|randi|randf_range|randi_range|randomize\(' fuera de src/fx/ y src/ui/
R5  'change_scene_to_|reload_current_scene' en cualquier sitio
R6  '@rpc' fuera de los archivos listados en docs/PROTOCOL.md
R7  'call_remote' fuera de ragdoll_relay.gd y net_rigid_sync.gd
R8  'Engine\.time_scale' fuera de src/autoload/game_feel.gd
R9  'queue_free\(' dentro de src/stickman/ y src/weapons/
R10 'OS\.get_cmdline' fuera de src/core/cmd_args.gd

CONVENCIÓN DE RPC (escribir en CLAUDE.md y docs/PROTOCOL.md)
- Petición al host: @rpc('any_peer', 'call_local', 'reliable', 1), invocada SIEMPRE con rpc_id(1, ...). En host y offline se ejecuta localmente; el remitente se lee con NetManager.sender_id().
- Difusión del host: @rpc('authority', 'call_local', 'reliable', 1), invocada con rpc(...).
- Flujos de estado: 'call_remote' + 'unreliable_ordered' en canal 2 (ragdoll) o 3 (mundo).
- Los mensajes llevan player_id (0..3), nunca peer_id.

### Decisiones abiertas: cuáles bloquean y cuáles tienen valor por defecto

BLOQUEAN (acción o juicio de Erick; sin default razonable)
1. OK al plan y OK antes de cada sub-fase (preferencia fija).
2. 0a: confirmar el renombrado de la carpeta. Hoy solo contiene los 2 exe y no hay proceso Godot abierto.
3. 0a: identidad de git. El user.name global existe; el user.email no se comprobó. Si falta, el primer commit falla.
4. 1j, 2g, 4h: veredicto de sensación. El agente no puede juzgarlo.
5. 2g: abrir clumsy como administrador.
6. 2f: instalar export templates desde el editor (o aceptar que el agente descargue el tpz de 1.28 GB).
7. Primera prueba LAN o Tailscale: aceptar el aviso del Firewall de Windows.
8. 4h online: cuenta de Tailscale propia y la del amigo.
9. Fase 10: nombre definitivo, plan de Higgsfield, fuentes.
10. Fase 11: Steam (100 USD), EOS o solo IP/Tailscale.

CON DEFAULT (se aplica si no responde y se anota en docs/DECISIONS.md)
D1. Motor de físicas: lo decide la regla de 1e. Si gana Rapier, se informa antes de commitear el addon (56 MB).
D2. Colisión entre cuerpos de jugadores distintos: solo pecho y cadera; se apaga si net_body_block falla.
D3. Repertorio sin arma: jab + golpe fuerte cargado (valores en el issue de 5.5).
D4. Recuperación: 1 salto aéreo + control aéreo al 60 %. Afecta a 1h.
D5. Apuntado: mando = stick derecho; teclado = última dirección de movimiento; sin ratón.
D6. Hit-stop: solo visual; cámara lenta solo en el KO final.
D7. Online: hasta 4 jugadores; se permite mezclar varios locales por PC.
D8. Unión a mitad de partida: no.
D9. Tiempo agotado: más vidas, luego menor %, luego empate.
D10. Desconexión de cliente: sus jugadores quedan eliminados; con 1 vivo termina la partida.
D11. Pausa: solo offline y solo si sc_pause pasa; online no.
D12. Puerto 7777 UDP; pruebas automáticas ligadas a 127.0.0.1.
D13. Repositorio solo local, sin remoto, hasta que Erick pida GitHub.
D14. Capturas con ventana: 1280x720 en la posición 40,40, pocos segundos, solo al final de una sub-fase con cambio visible.
D15. Sin mandos disponibles: soporte de mando con eventos sintéticos; prueba real aplazada y anotada en STATUS.md.
D16. Sin segundo jugador en 4h: se pasa con clumsy y 2 jugadores en un teclado; la puerta 'online real' queda pendiente, sin bloquear.
D17. Idioma de la interfaz: español, con los textos en un único archivo.
D18. Teclado: KB1 = WASD + F/G/H; KB2 = flechas + teclado numérico 1/2/3; máximo 3 teclas simultáneas por jugador.
D19. Blink: si sc_teleport falla, 'Impulso aéreo'. Plataformas atravesables: si sc_oneway falla, fuera de v1.

### Filas que faltan en la sección 7 (Lo que necesito de Erick)

Qué | Para cuándo
Confirmar nombre y correo para los commits (se configuran solo en el repo) y decidir si quieres copia en un repositorio privado de GitHub (gh ya está instalado; el 'gh auth login' lo haces tú) | Fase 0
Permiso para abrir ventanas del juego en tu escritorio durante las capturas (1280x720, unos segundos) y no tocar teclado ni ratón mientras duran | Fase 0
Elegir el repertorio sin arma, si hay salto aéreo y cómo se apunta (defaults D3, D4, D5) | antes de 1h y de 4b
Ver la tabla A/B de físicas y confirmar el motor; si gana Rapier, aceptar un addon de terceros de 56 MB en el repo | 1e
Instalar los export templates 4.7.2 (solo Windows) desde Editor > Manage Export Templates | 2f
Aceptar el aviso del Firewall de Windows la primera vez que se hostee fuera de 127.0.0.1 | primera prueba LAN o Tailscale
Si tu antivirus bloquea clumsy (usa el driver WinDivert), permitirlo temporalmente | 2g
Tipo de teclado (portátil de membrana o mecánico) y si jugarán 2 en el mismo teclado: decide los esquemas de teclas por el ghosting | Fase 3
Máximo de jugadores online (2 a 4) y confirmar que se mezclan varios jugadores locales por PC en una partida online | Fase 3
Crear tu cuenta de Tailscale, instalarlo tú y tu amigo, y compartir el equipo | antes de 4h
Una persona para la puerta de diversión 1v1 (10 partidas) | 4h
¿Tienes Stick Fight instalado o usarás vídeos? | Fase 5
Frecuencia de tu monitor (60/120/144 Hz): decide si se activa la interpolación de físicas | Fase 5
Idioma de la interfaz (por defecto español) | Fase 9
En cada gate humano: 10 minutos de juego y 3 respuestas concretas (qué responde mal, qué se cae, qué se siente lento) | 1j, 2g, 4h y cierre de cada fase

Correcciones a filas existentes: 'Un segundo PC o un amigo' necesita la build exportada de 2f. '¿Cuántos mandos tienes?' pasa a 'antes de 3a' (define qué se prueba con eventos sintéticos).

### Filas que faltan en la sección 8 (Riesgos y plan B)

Riesgo | Mitigación / plan B
Local y online divergen (uno se rompe mientras se trabaja en el otro) | Matriz M1-M3 y gate obligatorio por commit; convención de RPC call_local; lint R1-R10
Pruebas de física intermitentes que bloquean o se acaban ignorando | Paso fijo, umbrales sobre ventanas, 3 semillas, admisión tras 20 corridas con 20 % de margen, cuarentena máxima de 3
El agente pierde el contexto entre sesiones y rehace o contradice decisiones | docs/STATUS.md en cada commit, DECISIONS.md con ADR, PROTOCOL.md, CLAUDE.md con reglas y comandos
Rutas de RPC rotas por cambio de escena o por respawn | Escena Main única; @rpc solo en nodos fijos; ids + spawn_seq; lint R5 y R6
Escenas .tscn escritas a mano que se rompen en silencio | Stickman construido por código; niveles pequeños validados por test_levels_valid.gd y --import
Empujones incoherentes entre jugadores (títere cinemático de masa infinita y retrasado) | Solo pecho y cadera chocan entre jugadores; escenario net_body_block; plan B: sin colisión cuerpo-cuerpo en v1
Hit-stop o cámara lenta global desincronizan a los peers | Hit-stop visual; Engine.time_scale solo en MATCH_END (lint R8)
Blink, plataformas atravesables o pausa no viables con el motor elegido | Escenarios teleport, oneway y pause en 1e; sustitutos ya definidos (D19, D11)
Ventaja del atacante con latencia y parry casi imposible online | Tolerancia de parry RTT/2 (máx. 100 ms); impacto mostrado en el punto confirmado; aceptado en partidas privadas
El proyecto no llega a 'divertido' por coste del online | Hitos H1-H3, puerta de diversión en 4h antes de armas, tope de 3 iteraciones de tuning antes del plan B
La build exportada se comporta distinto que el proyecto (GDExtension, recursos, harness) | Export desde 2f y export_smoke en cada cierre de fase
Pérdida del trabajo (repo solo local en un portátil) | Remoto privado opcional en GitHub o copia semanal de la carpeta
Deriva de versiones (Godot, GUT, formatter y Rapier publican a menudo) | VERSIONS.md con versión y SHA256 de cada binario; addons dentro del repo; no actualizar a mitad de fase
Las pruebas en un solo PC engañan (latencia 0, un mando en dos ventanas, sin firewall) | --players por instancia, clumsy en 2g, prueba real por Tailscale en 4h
Plan B a Godot 4.6.3 no es gratis | Obliga a Rapier 0.8.35, GUT 9.6.1 y a revisar InputRouter (el teclado vuelve a device 0); solo si 1e falla con los dos motores en 4.7.2
Legal e identidad (nombre, niveles o armas icónicas de Stick Fight; código de repos sin licencia) | Arte, nombre y niveles propios; solo código MIT y assets CC0; test_credits_complete.gd

### Comandos de Fase 0 y recetas de 5.8 corregidas (Windows PowerShell 5.1)

# Reglas del shell: encadenar con ';' (no existe '&&'); no usar '2>&1' con exe nativos; rutas absolutas; .ps1 en ASCII puro.
$P = 'C:\Users\erick\Documents\stick-brawl'
$G = $P + '\.tools\godot\Godot_v4.7.2-stable_win64_console.exe'
$O = $P + '\.out'

# --- 0a ---
if (Get-Process -Name 'Godot*' -ErrorAction SilentlyContinue) { 'Cierra Godot primero'; return }
Rename-Item -LiteralPath 'C:\Users\erick\Documents\Nueva carpeta' -NewName 'stick-brawl'
New-Item -ItemType Directory -Force ($P + '\.tools\godot'), $O | Out-Null
Move-Item ($P + '\Godot_v4.7.2-stable_win64*.exe') ($P + '\.tools\godot')
git -C $P init -b main
git -C $P config core.autocrlf input
& $G --version
# .gitignore: .godot/  .tools/  .out/  override.cfg  *.translation   (NO ignorar *.uid ni *.import)

# --- 0b: descargas (decir antes nombre, origen y tamaño) ---
# GUT v9.7.1 (tag exacto, rama godot_4_7)
Invoke-WebRequest 'https://github.com/bitwes/Gut/archive/refs/tags/v9.7.1.zip' -OutFile ($env:TEMP + '\gut.zip')
Expand-Archive ($env:TEMP + '\gut.zip') ($env:TEMP + '\gut') -Force
Get-ChildItem ($env:TEMP + '\gut')      # confirmar la carpeta interna (se espera Gut-9.7.1)
Copy-Item ($env:TEMP + '\gut\Gut-9.7.1\addons\gut') ($P + '\addons\gut') -Recurse
# GDScript-formatter 0.27.0 (901 976 bytes)
Invoke-WebRequest 'https://github.com/GDQuest/GDScript-formatter/releases/download/0.27.0/gdscript-formatter-0.27.0-windows-x86_64.exe.zip' -OutFile ($env:TEMP + '\gdfmt.zip')
Expand-Archive ($env:TEMP + '\gdfmt.zip') ($P + '\.tools\gdscript-formatter') -Force
# Rapier 2D v0.36.0 (55 781 083 bytes), SOLO en 1e y sin commitear:
# https://github.com/appsinacup/godot-rapier-physics/releases/download/v0.36.0/godot-rapier-2d-single.zip

# --- Recetas 5.8 ---
# 1. Importar (siempre primero; genera la caché de class_name y los .uid)
& $G --headless --path $P --import --log-file ($O + '\import.log')
# 2. GUT a paso fijo
& $G --headless --path $P --fixed-fps 120 --log-file ($O + '\gut.log') -s addons/gut/gut_cmdln.gd -gdir=res://tests -ginclude_subdirs -gexit -gjunit_xml_file=res://.out/gut.xml
$gut = $LASTEXITCODE     # GUT documenta 0 = todo pasa, 1 = algo falla; además se escanea el log
# 3. Escenario OFFLINE determinista (M1); --quit-after es solo tope de seguridad
& $G --headless --path $P --fixed-fps 120 --quit-after 6000 --log-file ($O + '\sc.log') -- --mode=offline --players=script,script --scenario=walk_300 --seed=1 --dump=C:\Users\erick\Documents\stick-brawl\.out\sc.json
# 4. Captura (M4): igual que 3 pero sin --headless y con: --windowed --resolution 1280x720 --position 40,40  y  -- --shot=<ruta .png> --shot-at=240
# 5. Par de red (M2/M3): tiempo real, SIN --fixed-fps ni --quit-after
$h = Start-Process -FilePath $G -PassThru -WindowStyle Hidden -ArgumentList '--headless','--path',$P,'--max-fps','120','--log-file',($O + '\host.log'),'--','--mode=host','--bind=127.0.0.1','--port=7777','--players=script','--scenario=net_walk',('--dump=' + $O + '\host.json')
$null = $h.Handle        # necesario en PS 5.1 para poder leer ExitCode después
$c = Start-Process -FilePath $G -PassThru -WindowStyle Hidden -ArgumentList '--headless','--path',$P,'--max-fps','120','--log-file',($O + '\client.log'),'--','--mode=join','--addr=127.0.0.1','--port=7777','--players=script','--scenario=net_walk',('--dump=' + $O + '\client.json')
$null = $c.Handle
if (-not $h.WaitForExit(40000)) { $h.Kill() }
if (-not $c.WaitForExit(5000)) { $c.Kill() }
& $G --headless --path $P -s tools/compare_dumps.gd -- ($O + '\host.json') ($O + '\client.json')
# 6. Tras CADA corrida: escanear el log y filtrar con tools\log_allowlist.txt
Select-String -Path ($O + '\*.log') -Pattern 'SCRIPT ERROR|ERROR:|Parse Error'
# 7. Alternar motor en 1e: set_physics.ps1 escribe o borra $P\override.cfg con la sección [physics] y la clave 2d/physics_engine con valor Rapier2D
# 8. Export (2f)
& $G --headless --path $P --export-release 'Windows Desktop' ($O + '\build\stick-brawl.exe') --log-file ($O + '\export.log')

# La ruta sin espacios (stick-brawl) es lo que permite pasar -ArgumentList sin comillas: no mover el proyecto a una ruta con espacios.

### Critical Files for Implementation

- C:\Users\erick\.claude\plans\busca-todo-lo-necesario-noble-river.md (borrador a corregir: 5.2, 5.6, 5.7, 5.8, 6, 7, 8, 9 y 10)
- C:\Users\erick\Documents\stick-brawl\src\input\player_input.gd (se crea en 1a; contrato que leen stickman, escenarios y dispositivos)
- C:\Users\erick\Documents\stick-brawl\src\autoload\net_manager.gd (se crea en 2a; sesión, handshake, is_host y sender_id, base de la convención de RPC)
- C:\Users\erick\Documents\stick-brawl\src\game\spawn_manager.gd (se crea en 2c junto con main.tscn; árbol fijo, nombres deterministas y spawn_seq)
- C:\Users\erick\Documents\stick-brawl\tools\gate.ps1 (se crea en 0c con src\autoload\debug_harness.gd; aplica la matriz M1-M3 y el lint en cada commit)

## Comprobado y correcto

- La carpeta C:\Users\erick\Documents\Nueva carpeta existe y contiene exactamente Godot_v4.7.2-stable_win64.exe (180 858 888 bytes) y Godot_v4.7.2-stable_win64_console.exe (198 152 bytes): coincide con '2 exe, 181 MB'. No existe todavía stick-brawl y no hay ningún proceso Godot en ejecución.
- Documents NO está redirigido a OneDrive (la carpeta de shell 'Personal' es C:\Users\erick\Documents), así que la ubicación elegida no sufre sincronización de .godot/.
- En la máquina hay git 2.50.1, gh CLI, Node 24.4.1 y Python 3.11. El shell es Windows PowerShell 5.1 con ExecutionPolicy CurrentUser = RemoteSigned: los .ps1 locales se ejecutan sin tocar ajustes del sistema.
- Doc CLI 4.7: existen --headless, --import ('Implies --editor and --quit'), --quit-after ('given number of iterations'), --fixed-fps, --max-fps, --log-file, --resolution, --position y --write-movie; la página no dice nada de exit codes, así que 'leer siempre el log' es la regla correcta.
- 5.6 'el modo local ejecuta el mismo código que el host' es viable con RPC si son call_local: en scene_rpc_interface.cpp (rama 4.7) la llamada local se ejecuta con set_remote_sender_override(get_unique_id()) y un RPC a uno mismo sin call_local da error.
- ENetMultiplayerPeer 4.7: create_server(port, max_clients = 32, ...), create_client(address, port, ...), set_bind_ip (por defecto '*'), propiedad host (ENetConnection); ENetConnection.pop_statistic con HOST_TOTAL_SENT_DATA permite medir el ancho de banda desde el harness.
- GUT: el tag exacto es v9.7.1 (2026-07-10, rama godot_4_7). Las opciones -gdir, -ginclude_subdirs y -gexit del plan existen; también -gjunit_xml_file y -gconfig (res://.gutconfig.json). Devuelve 0/1 y GutTest tiene wait_physics_frames.
- GDScript-formatter 0.27.0 (2026-09-25) tiene el asset gdscript-formatter-0.27.0-windows-x86_64.exe.zip; instalarlo por zip y no por winget es correcto.
- Rapier v0.36.0 (2026-10-02, no prerelease) tiene el asset godot-rapier-2d-single.zip; lo incorrecto en el plan es solo el tamaño.
- Hallazgo 6 del plan: InputEvent.DEVICE_ID_KEYBOARD = 16 y DEVICE_ID_MOUSE = 32 en la doc 4.7.
- MultiplayerSpawner.spawn_function 'should return a Node that is not in the scene tree': compatible con 'posicionar la raíz antes de add_child' si se optara por MultiplayerSpawner.
- FREEZE_MODE_KINEMATIC existe y 'collides with other bodies along its path when moved': los títeres cinemáticos son válidos, con la consecuencia de colisión descrita en los issues.
- ProjectSettings 4.7: override.cfg en la raíz del proyecto sobrescribe cualquier ajuste; sirve para alternar el motor de físicas en el A/B sin tocar project.godot.
- Números internos del plan coherentes: KB 150 x 7.2 = 1080 px/s; 75 B x 30 Hz = 18 kbps de carga útil; ejemplos de la fórmula recalculados (56.4, 90, 148.8 y ~206.4) coinciden con la investigación.
- Coyote 0.1 s y buffer 0.15 s equivalen a 12 y 18 ticks a 120 Hz; los umbrales propuestos para 1h (8/16 y 12/24 ticks) son coherentes con ellos.

## No verificado

- Que con --fixed-fps 120 y physics_ticks_per_second = 120 cada iteración ejecute exactamente 1 tick físico, y que --fixed-fps funcione igual combinado con -s gut_cmdln.gd: comprobar en 0b/0c contando Engine.get_physics_frames().
- Comportamiento de OfflineMultiplayerPeer con rpc() de difusión (se espera llamada local y envío sin efecto ni error): no encontré su implementación en la ruta consultada; lo cubre tests/unit/test_offline_rpc.gd en 2a.
- Que override.cfg se aplique a physics/2d/physics_engine lo bastante pronto para cambiar de motor al arrancar, y que el valor exacto sea 'Rapier2D' (sale del README citado en la investigación): comprobar en 1e.
- Que Godot ignore las carpetas con punto (.tools, .out) al escanear e importar: comprobar en 0a; si no, usar .gdignore.
- Que GUT pueda escribir el JUnit XML en res://.out/ (carpeta con punto) y el nombre de la carpeta interna del zip de GUT (se espera Gut-9.7.1).
- Si init.defaultBranch está definido en la config de sistema de Git for Windows (solo miré la global, que está vacía) y si existe user.email global; 'git init -b main' y una comprobación en 0a lo resuelven.
- Que las anotaciones @rpc acepten constantes con nombre como canal; por eso se propone escribir literales 1, 2 y 3.
- Comportamiento de PinJoint2D con cuerpos congelados cinemáticos, y de Area2D con esos cuerpos en Rapier: por eso el títere se construye sin joints y area_events entra en el spike 1e.
- Que MultiplayerSpawner replique los nodos existentes a un peer que entra tarde (la doc de la clase no lo dice); irrelevante con el default 'sin unión a mitad de partida' y spawn por RPC explícito.
- Que Input.parse_input_event con eventos de joypad sintéticos funcione en headless bajo GUT para test_input_router y test_device_join (puede requerir Input.flush_buffered_events()).
- Que Performance.TIME_PHYSICS_PROCESS dé una medida útil en headless para el criterio '< 4 ms'; si no, medir con Time.get_ticks_usec() alrededor del tick en el harness.
- Exit code real de Godot ante error de parseo, error de runtime y push_error: lo fija la sonda ADR-001 de 0c.
- clumsy 0.3 sobre loopback y su convivencia con el antivirus: lo dice la investigación sin fuente primaria; se comprueba en 2g.
- No leí línea a línea godot_joints_2d.cpp ni los issues #120671, #122480, #63814 y #107542: los tomo de la investigación previa.
- Tamaño exacto de los export templates solo-Windows instalados desde el editor (el tpz completo pesa 1.28 GB según la verificación de tooling).
- Los valores por defecto de jab y golpe fuerte y el rango de KO [90, 160] son propuestas mías derivadas de la fórmula, no datos de una fuente; el alcance balístico citado ignora el amortiguamiento del ragdoll.

