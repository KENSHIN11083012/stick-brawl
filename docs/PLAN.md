# Plan: "Stick Brawl" — platform fighter con ragdoll, armas y habilidades (Godot 4.7.2, online desde el inicio)

## 0. Resumen

- **Qué es**: pelea 2D de stickmen con ragdoll activo (como *Stick Fight: The Game*), reglas de Smash (daño en %,
  knockback, 3 vidas), armas que caen del cielo y una habilidad por color. Arte propio. Solo PC Windows.
- **Cómo se hizo el plan**: 9 agentes investigaron 5 áreas con verificación adversarial; 4 revisores criticaron el
  borrador (12 bloqueos y ~60 mejoras, ya integrados). Nada de Godot se ejecutó todavía: lo marcado "a validar" se
  comprueba en la fase indicada.
- **Tres consecuencias de elegir online desde el inicio** (para que no sorprendan):
  1. Los cuerpos de jugadores distintos **no chocan entre sí** en v1; el contacto es solo por golpes. El rival en tu
     pantalla es un títere con ~100 ms de retraso y hacerlo sólido da empujones distintos en cada PC.
  2. No hay congelación global del tiempo al golpear: el *hit-stop* es visual y por personaje.
  3. Cada mecánica cuesta aproximadamente el doble. Se compensa con alcance cerrado (8 armas, 5 niveles, 4 habilidades).
- **Hitos**: H1 ragdoll controlable (fin Fase 1) → H2 dos ragdolls en red (fin Fase 2) → **H3 1v1 online con puños =
  puerta de diversión** (fin Fase 4). Si H3 no divierte, se itera antes de hacer armas.

## 1. Decisiones cerradas

| Tema | Decisión |
|---|---|
| Combate | Smash con ragdoll: daño en %, knockback creciente, 3 vidas, muerte al salir de pantalla |
| Online | Desde la Fase 2; cada mecánica se prueba en local, en red 1+1 y en red 2+1 |
| Plataforma | Solo Windows → renderer Forward+ (glow HDR 2D), driver D3D12 |
| Dimensión | 2D. Stickmen dibujados por código; arte externo solo para fondos y UI |
| Carpeta | Renombrar `C:\Users\erick\Documents\Nueva carpeta` → `C:\Users\erick\Documents\stick-brawl` |
| Motor | Godot 4.7.2-stable estándar (GDScript). Los 2 exe ya están en esa carpeta |
| Físicas 2D | Rapier 2D 0.36.0 (decidido en la sub-fase 1e, ADR-002) |
| Git | Repo local, **una sola rama `main`**, un commit por sub-fase, un tag por fase |
| Nombre | `stick-brawl` provisional; el definitivo no debe contener "Stick Fight" ni "Smash" |

Estado del equipo (comprobado): git 2.50.1 con identidad configurada (`init.defaultBranch` = master → se usa
`git init -b main`), Python 3.11, Node 24, gh, winget, choco, git-lfs 3.7; Windows PowerShell 5.1; pantalla
1920×1080 a **120 Hz** (coincide con la física a 120 Hz, no hace falta interpolación); **ningún mando conectado**;
Godot cerrado; `Documents` es local (no OneDrive).

## 2. Hallazgos que fijan el diseño

1. **No hay base reutilizable**: ni clon open source de Stick Fight ni framework de platform fighter maduro para 4.7.
   Código propio; referencias MIT solo de lectura (`Ragdoll_Human_Being`, `physics-lab`, `godot-game-feel-lab`).
2. **`PinJoint2D` de Godot Physics tiene límites angulares y motor rotos** (issues #91691, #88481, #87513; PR #120623
   sin fusionar). → Músculos y límites por script; nunca `angular_limit_enabled` ni `motor_enabled`.
3. **Regresiones 4.7 de `RigidBody2D`** (#120671, #122480) si un ancestro se mueve. → Cuerpos hermanos bajo un `Node2D`
   que nunca se mueve; respawn = destruir e instanciar; sacudida de cámara solo en `Camera2D.offset`.
4. **Landfall equilibra con fuerzas "trampa"** (empuje vertical según distancia al suelo + torque de piernas por ciclo).
   Aturdir = bajar la fuerza muscular.
5. **Rollback y lockstep inviables**: la física 2D no es determinista ni se puede avanzar a mano. → Modelo híbrido:
   el dueño simula su ragdoll, los demás ven un títere interpolado, el host arbitra lo compartido.
6. **Godot 4.7 cambió los device id**: teclado = 16, ratón = 32 (ya no 0). → Capa de input propia.
7. **Sin MCP de Godot**: la CLI basta. Pero: en `--headless` no hay capturas; el exit code no es fiable; un error puede
   abrir un diálogo modal y colgar el proceso; GUT sin `--import` previo sale en verde sin correr nada.
   → Todo pasa por scripts con timeout, log y centinela (sección 5.9).
8. **Si el addon Rapier no carga, Godot usa su motor por defecto sin avisar** → el spike A/B lleva una sonda de identidad.
9. **Higgsfield** genera imagen y vídeo (no mallas 3D ni sprites limpios): útil para fondos y arte de menú. Plan y
   créditos sin confirmar en fuente oficial.

## 3. Herramientas

### 3.1 Descargas al aprobar (avisaré nombre, origen y tamaño antes de cada una)

| Herramienta | Versión | URL | Tamaño | Destino |
|---|---|---|---|---|
| Godot | 4.7.2-stable | ya está | 181 MB | `.tools\godot\` (los 2 exe juntos, sin renombrar) |
| GUT (tests) | v9.7.1 | `github.com/bitwes/Gut/archive/refs/tags/v9.7.1.zip` | 1.1 MB | `addons\gut\` (versionado) |
| GDScript-formatter | 0.27.0 | `github.com/GDQuest/GDScript-formatter/releases/download/0.27.0/gdscript-formatter-0.27.0-windows-x86_64.exe.zip` | 0.9 MB | `.tools\gdscript-formatter\` |
| Rapier 2D (solo sub-fase 1e) | v0.36.0 | `github.com/appsinacup/godot-rapier-physics/releases/download/v0.36.0/godot-rapier-2d-single.zip` | 55.8 MB | `addons\godot-rapier2d\`, ignorado por git durante el spike |

No se toca el PATH ni la configuración global: rutas absolutas dentro del proyecto y `git config` solo del repo.
Versiones y SHA-256 de cada descarga quedan en `VERSIONS.md`. Descargas con `curl.exe -fL`.

### 3.2 Más adelante

| Herramienta | Sub-fase | Vía |
|---|---|---|
| Export templates 4.7.2 (solo Windows) | 2f | Erick: Editor > Manage Export Templates |
| clumsy 0.3 win64-a (simula latencia) | 2g | zip de GitHub → `.tools\clumsy\`; lo abre Erick como administrador |
| Tailscale | 4h | Erick: `winget install --id Tailscale.Tailscale -e` |
| jsfxr 1.4.1 | 10 | `npm install --prefix tools\sfx --save-exact jsfxr@1.4.1` |
| Packs Kenney CC0 | 10 | descarga manual de Erick |
| Higgsfield MCP | 10 | `claude mcp add --transport http --scope local higgsfield https://mcp.higgsfield.ai/mcp` |
| GodotSteam 4.23.1 (Codeberg) o EOSG 2.3.1 | 11 | zip a `addons\` |

### 3.3 Descartado

MCP de Godot (la CLI basta; uno tuvo fallos RCE en 2026), Blender y generadores 3D, PixelLab, godot-box2d (archivado),
gdtoolkit (sin mantenimiento), netfox y addons de rollback (no funcionan con Godot oficial), Phantom Camera y State
Charts (se escriben a mano en pocas líneas), `MultiplayerSpawner`/`MultiplayerSynchronizer` (ver 5.6).

## 4. Estructura del proyecto

```
stick-brawl/
├─ .tools/   (git y Godot la ignoran)  godot/, gdscript-formatter/, clumsy/
├─ .out/     (git y Godot la ignoran)  logs/, shots/, dumps/, build/, gut.xml
├─ .gitignore .gitattributes .editorconfig .gutconfig.json project.godot export_presets.cfg
├─ CLAUDE.md VERSIONS.md CREDITS.md   play.cmd edit.cmd host.cmd join.cmd
├─ docs/     STATUS.md  DECISIONS.md  PROTOCOL.md  TUNING.md
├─ addons/gut/
├─ src/
│  ├─ autoload/  net_manager.gd  player_registry.gd  match_state.gd  game_feel.gd  debug_harness.gd
│  ├─ core/      layers.gd  cmd_args.gd  content_db.gd  match_rules.gd
│  ├─ input/     player_input.gd  input_provider.gd  {keyboard,gamepad,script}_input_provider.gd
│  │             input_router.gd  device_join.gd
│  ├─ net/       net_clock.gd  transport.gd  transports/enet_transport.gd  ragdoll_codec.gd
│  │             snapshot_buffer.gd  ragdoll_relay.gd  net_rigid_sync.gd
│  ├─ stickman/  stickman.gd/.tscn  stickman_builder.gd  stickman_config.gd  segment.gd  pose_library.gd
│  │             muscles.gd  joint_limits.gd  balance.gd  locomotion.gd  attack_controller.gd
│  │             stickman_view.gd  stickman_puppet.tscn  puppet_driver.gd
│  ├─ combat/    knockback.gd  attack_data.gd  hitbox.gd  hurtbox.gd  combat_authority.gd  parry.gd
│  ├─ weapons/   weapon_data.gd  weapon.gd  weapon_spawner.gd  weapon_authority.gd  projectile.gd  explosion.gd
│  ├─ abilities/ ability.gd  ability_authority.gd  dash.gd  reflect_bubble.gd  blink.gd  stomp.gd
│  ├─ levels/    level.gd  level_loader.gd  spawn_point.gd  hazards/  level_test.tscn  level_01..05.tscn
│  ├─ game/      main.tscn  main.gd  spawn_manager.gd  round_flow.gd  camera_rig.gd
│  ├─ ui/        main_menu  lobby  hud  results  options
│  ├─ fx/        partículas y shaders
│  └─ debug/     scenario.gd  scenarios/sc_*.gd
├─ data/     stickman_config.tres  attacks/  weapons/  abilities/
├─ assets/   fonts/ sfx/ music/ backgrounds/ ui/
├─ tests/    unit/test_*.gd   scenarios/*.json   quarantine/
└─ tools/    (.gdignore)  _godot.ps1 import.ps1 run_tests.ps1 run_scene.ps1 run_net_pair.ps1 net_compare.gd
             gate.ps1 check_rules.ps1 fmt.ps1 set_physics.ps1 export.ps1 bootstrap.ps1 log_allowlist.txt
```

**Árbol de escena fijo** (una sola escena `Main`; prohibido `change_scene_to_*`):

```
/root
  NetManager, PlayerRegistry, MatchState, GameFeel, DebugHarness      (autoloads, en este orden)
  Main
    World (Node2D, nunca se mueve)
      LevelSlot   ← el nivel activo, siempre con nombre "Level"
      Players     ← P{pid}_L{vida}
      Entities    ← W{id} armas sueltas, B{id} proyectiles
      Fx          ← solo local
    SpawnManager, LevelLoader, RoundFlow, CombatAuthority, RagdollRelay  (+WeaponAuthority F6, AbilityAuthority F7)
    CameraRig
    UI (CanvasLayer): MainMenu, Lobby, Hud, Results, Options
```

**Quién hace qué**: `NetManager` transporte y sesión (no conoce jugadores) · `PlayerRegistry` quién juega ·
`MatchState` datos replicados sin reglas · `RoundFlow` única máquina de fases · `SpawnManager` único que instancia o
libera bajo `World` · `CombatAuthority` valida y calcula · `Stickman` física y pose (no conoce la red) ·
`RagdollRelay` + `PuppetDriver` único camino de snapshots · UI solo escucha señales y pide.

## 5. Especificación técnica

### 5.1 `project.godot` (escrito a mano, claves comprobadas contra 4.7.2)

`config_version=5`; `run/main_scene="res://src/game/main.tscn"`; `config/use_custom_user_dir=true`
(`stick-brawl`); viewport 1920×1080, ventana 1280×720, stretch `canvas_items` / `expand`;
`renderer/rendering_method="forward_plus"`, `rendering_device/driver.windows="d3d12"`, `viewport/hdr_2d=true`;
`physics/common/physics_ticks_per_second=120`, `physics_jitter_fix=0.0`; gravedad 980 (defecto).
Avisos GDScript (solo 0 o 2: los de nivel 1 no se ven por CLI): `untyped_declaration=2`,
`unsafe_property_access=2`, `unsafe_method_access=2`, `unsafe_call_argument=2`. `res://addons` queda excluido por defecto.
**El tick de 120 Hz se fija en la Fase 0 y no se cambia**: la amortiguación de los músculos depende de él.

### 5.2 Capas de colisión

Regla válida para Godot Physics (evalúa por lado) y Rapier (evalúa por par): lo estático o solo-detectado lleva
`mask=0`; solo el lado que reacciona lleva máscara.

| Capa | Nombre | Nodo | mask | Notas |
|---|---|---|---|---|
| 1 | world_solid | StaticBody2D | 0 | grosor ≥ 48 px; suelos de una sola forma |
| 2 | world_oneway | StaticBody2D | 0 | sin `one_way_collision`; se atraviesa quitando el bit 2 de la máscara del ragdoll |
| 3–6 | body_p1..p4 | 11 RigidBody2D, solo en el PC dueño | 1, 2 | nunca su propio bit → sin auto-colisión; sin colisión entre jugadores en v1 |
| 7 | weapon_loose | RigidBody2D, solo en el host | 1, 2 | arma en mano = nodo visual, sin cuerpo |
| 8 | projectile | RigidBody2D, solo en el host | 1 | granadas; las balas son raycast |
| 9 | hitbox | Area2D | 10 | `monitoring` solo en el PC que detecta; lleva `owner_slot` y `attack_seq` |
| 10 | hurtbox | 3 Area2D (cabeza, pecho, cadera), también en títeres | 0 | nunca se desactiva: la invencibilidad es un flag del host |
| 11 | pickup | Area2D del arma suelta | 0 | la detecta el sensor del jugador |
| 12 | hazard | Area2D ≥ 48 px | 0 | la detecta el sensor del jugador |
| — | sensor del jugador | Area2D en la cadera, solo en el dueño | 11, 12 | recogida y trampas |
| — | zona de muerte | sin física | — | `blast_rect.has_point(get_center())` cada tick en el dueño |

Consultas: cast de suelo `mask = 1|2`; hitscan `mask = 1|10` con `collide_with_areas`.

### 5.3 Stickman

**Cuerpos** (de pie con `rotation = 0`, origen en el centro, inercia explícita). Construido **por código**
(`stickman_builder.gd`) desde `data/stickman_config.tres`; nada de escenas de 30 nodos escritas a mano.

| Cuerpo | masa | forma (px) | hueso | inercia |
|---|---|---|---|---|
| cabeza | 1.0 | círculo r 10 | 20 | 50 |
| pecho | 2.5 | cápsula r 6, h 40 | 28 | 363 |
| cadera | 2.5 | cápsula r 6, h 26 | 14 | 171 |
| brazo ×2 | 0.6 | cápsula r 4, h 28 | 20 | 42.4 |
| antebrazo ×2 | 0.5 | cápsula r 4, h 28 | 20 | 35.3 |
| muslo ×2 | 1.0 | cápsula r 4, h 32 | 24 | 90.7 |
| pantorrilla ×2 | 0.8 | cápsula r 4, h 32 | 24 | 72.5 |

Altura 110 px, masa 11.8, ratio máx. 5:1. Los 11 con `can_sleep=false`, `continuous_cd=CCD_MODE_CAST_RAY`,
`angular_damp` 4 (extremidades) y 2 (torso) en modo REPLACE; fricción 0.4 torso/brazos, 0.9 pantorrillas, rebote 0.
10 `PinJoint2D` colocados en la posición global del pivote, sin límites ni motor.

- **Jerarquía**: `Stickman (Node2D)` fijo → cuerpos y joints como hijos directos. Raíz posicionada antes de `add_child`.
  API pública: `get_center()` (cadera), `get_velocity()`, `is_grounded()`. **Prohibido leer la posición de la raíz.**
- **Músculos** (`muscles.gd`, PD por articulación, calculado en `stickman.gd` dentro de `_physics_process`):
  - Inercia efectiva `I_eff = I_hijo + m_hijo·|c_hijo − pivote|² + Σ M_subárbol·|pivote_k − pivote|²`, una vez en `_ready`.
    Con esta geometría: rodilla 188, cadera-muslo 696, codo 85, hombro 302, cuello 150.
  - `Kp = I_eff·ωn²`, `Kd = 2·ζ·I_eff·ωn`, `ωn = TAU·f`. Error saturado a ±1 rad con `angle_difference`.
  - `τ = I_eff·(fuerza·ωn²·err − amort·2ζωn·ω)`, `amort = 0.15 + 0.85·fuerza` (queda 15 % de amortiguación en hitstun).
  - Espacio por articulación: **MUNDO** (cadera, pecho, muslos: fuerza trampa, sin reacción) o **PADRE** (cuello,
    hombros, codos, rodillas: con `−τ` al padre).
  - Estabilidad a 120 Hz, con `assert` y test: `S = (Kp·dt² + 2·Kd·dt)/I_eff ≤ 2.0` (≤ 3.0 con límite activo).
    Rangos: extremidades 4–6 Hz, torso 6–8.5 Hz, ζ = 1.
- **Límites** (`joint_limits.gd`): resorte unilateral `3·Kp·exceso`, sin amortiguador, **no** escala con la fuerza muscular.
  Rangos (grados, adelante-positivo): cuello −35..35, cintura −20..35, hombro −60..175, codo 0..145, cadera −35..110, rodilla −140..0.
- **Equilibrio** (`balance.gd`): cast circular r 6 lanzado en global desde la cadera (no hijo de ella), 78 px, máscara 1|2.
  `F = clamp(M·(0.9g + ωs²·(h_obj − h) − 2ζωs·v), 0, 4Mg)·fuerza`, `h_obj = 56 px` (52 en el plan original; corregido en 1f), `fs = 3.5 Hz`, repartida entre cadera,
  pecho y cabeza por masa. En suelo si `h ≤ h_obj + 6` (sale con `> h_obj + 12`) y normal a < 50° de la vertical.
- **Locomoción** (`locomotion.gd`): empuje horizontal `F = M·clamp((v_obj − v)·12, −a, a)` en cadera y pecho;
  `run_speed 420 px/s`, `a = 2800` en suelo y 1400 en aire. Salto: fijar la velocidad vertical de los 11 cuerpos a
  `−626 px/s` (ápice 200 px). Coyote 0.1 s, buffer 0.15 s. 1 salto aéreo y control aéreo al 60 %.
- **Voltear**: nunca `scale` negativo; `θ = −facing·θ_adelante` y rangos espejados.
- **Plataformas atravesables**: el bit 2 está en la máscara solo si todo el cuerpo está por encima; abajo + salto lo quita 0.35 s.
- **Tope de velocidad**: 2600 px/s recortado en el origen; red de seguridad en `segment.gd` (`limit_length(3250)`, ±40 rad/s).
- **Dibujo** (`stickman_view.gd`): 11 `Line2D` con extremos redondos + cabeza, con `set_pose(33 floats)`.
  El ragdoll propio y el títere usan **el mismo** método; la vista no cuelga de los cuerpos.

**Poses iniciales** (grados adelante-positivo; W mundo, P padre; valores de partida a afinar):

| Articulación | esp. | Hz | STAND | RUN | SALTO | CAÍDA | PUÑO prep / golpe |
|---|---|---|---|---|---|---|---|
| cadera | W | 7 | 0 | 6 | 0 | 0 | 0 / 8 |
| pecho | W | 8 | 0 | 10 | −5 | 5 | −10 / 15 |
| muslo cercano / lejano | W | 5 | 8 / −8 | ±38·sin φ | 25 / −10 | 20 / −20 | 10 / −15 |
| rodillas | P | 5 | −10 | −(15 + 50·max(0, cos φ)) | −35 | −40 | −15 |
| hombro cercano / lejano | P | 5 | 15 / −10 | ∓30·sin φ | 150 | 70 | −30→85 / 20 |
| codos | P | 5 | 25 | 60 | 20 | 40 | 110→5 |

RUN: φ avanza `2π·clamp(|v|/70, 0.8, 3.2)` por segundo. PUÑO: 0.07 s preparación, 0.10 s activo, 0.15 s recuperación.

### 5.4 Combate

- **Fórmula** (`knockback.gd`, pura): `KB = ((p/10 + p·d/20)·200/(w+100)·1.4 + 18)·kbg/100 + bkb`, con `p` = % **después**
  de sumar el daño. `v = min(KB·LAUNCH_K, 2600)`, `LAUNCH_K = 7.2·√(g/980)`. Lanzamiento balístico (sin frenado extra en v1).
- **Aplicación** (en el dueño de la víctima, un solo tick): a cada cuerpo
  `apply_central_impulse(m·(v_launch + 0.2·v_com − v_i))` y giro ±6 rad/s en el torso; +15 % en el cuerpo más cercano al
  impacto. Todos los cuerpos salen con la misma velocidad → los joints no se estiran.
  Un lanzamiento hacia abajo a un stickman que está en el suelo rebota hacia arriba al 80 % (añadido en 1i).
- **Hitstun**: `fuerza = 0.02` (0.1 en el plan original: no se desplomaba; corregido en 1i) e input bloqueado `clamp(KB·0.4/60, 0.1, 0.9)` s; rampa a 1.0 en 0.25 s. KB < 30 solo "flinch".
- **Ataques sin arma** (`data/attacks/*.tres`):
  - Jab (toque): 5 %, bkb 20, kbg 40, 30°, alcance 60 px, activo 6 ticks, cooldown 0.30 s.
  - Golpe fuerte (mantener ≥ 0.30 s): 13 %, bkb 30, kbg 100, 40°, alcance 70 px, activo 8 ticks, cooldown 0.60 s.
- **Nivel de referencia** (`level_test`): plataforma de 1200 px; zona de muerte x = ±1260, arriba −1000, abajo +680.
  Objetivo de tuning: el golpe fuerte mata entre 90 % y 160 %.
- **Partida**: 3 vidas, 5 min; respawn a los 1.5 s con 2 s de invencibilidad. Tiempo agotado: más vidas, luego menor %.
- **Parry**: toque, ventana 0.2 s, cooldown 0.8 s; anula el golpe y deja al atacante 0.5 s sin atacar; refleja proyectiles.
- **Hit-stop**: solo visual y por personaje (60–120 ms en golpes ≥ 8 %). `Engine.time_scale ≠ 1` y `paused` prohibidos
  durante la partida; cámara lenta solo en el KO final.
  *Cambio de la sub-fase P1 (2026-10-23, ADR-013):* en una partida en este PC, sin red, el menú de la partida pone el
  árbol en pausa (`get_tree().paused`) y congela la hora de la partida (`NetManager.set_clock_frozen`). La regla de
  arriba sigue valiendo para el hit-stop y para cualquier partida en red, donde nunca hay pausa.

### 5.5 Input

`PlayerInput` (RefCounted) es lo único que lee el stickman: `move`, `aim`, botones `jump, attack, block, ability, throw`,
con `just_pressed` válido exactamente 1 tick. Proveedores: teclado, mando, guion de test. **Los títeres no tienen
input**: se mueven por snapshots. Regla con lint: nadie fuera de `src/input/` llama a `Input.*`.
Teclado 1 = WASD + F/G/H; teclado 2 = flechas + numérico 1/2/3; máximo 2 en teclado; apuntado = stick derecho o última
dirección de movimiento.

### 5.6 Red

**Principio**: el ataque se decide en la pantalla del atacante, la defensa en la del defensor, y daño, vidas, armas y
fase de partida solo los escribe el host. El modo local usa `OfflineMultiplayerPeer` (id 1, `is_server()` true) y
ejecuta **el mismo código** que el host.

**Transporte** (`net_manager.gd`, único script con `@rpc`; firmas congeladas, todo cambio va dentro de `data`):

| RPC | Anotación | Uso |
|---|---|---|
| `_rx_request(kind, data)` | `any_peer, call_local, reliable, 0` | peticiones al host, siempre `rpc_id(1, …)` |
| `_rx_event(seq, kind, data)` | `authority, call_local, reliable, 0` | eventos del host, numerados sin huecos |
| `_rx_state_up(data)` | `any_peer, call_remote, unreliable_ordered, 1` | snapshots cliente → host |
| `_rx_state_down(data)` | `authority, call_remote, unreliable_ordered, 1` | el host reenvía a cada cliente |
| `_rx_ping` / `_rx_pong` | `call_remote, unreliable, 2` | reloj de red |

- Puerto por defecto **24565/UDP**; `create_server(port, 3, 2)`. Pruebas automáticas con `--bind=127.0.0.1` (evita el
  aviso del Firewall). `leave()` siempre deja un `OfflineMultiplayerPeer`, nunca `null`.
- Topología estrella: los clientes solo hablan con el host. Ningún paquete no fiable > 1000 B.
- Saludo: `REQ_HELLO{protocolo, versión}` → `EV_WELCOME`; si no coincide, es el **cliente** quien sale y muestra el aviso.
- `enet_transport.gd` es el único archivo que nombra clases ENet → en la Fase 11 se añade otro transporte sin tocar el juego.

**Snapshot del ragdoll** (`ragdoll_codec.gd`): 74 bytes, 30 Hz (cada 4 ticks).

| Offset | Campo |
|---|---|
| 0–1 | `player_id`, `life_id` (snapshots de otra vida se descartan) |
| 2–3 | `t_src_ms` (u16 con wrap) |
| 4 | flags: en suelo, mirando izq., hitstun, ataque, defensa, con arma, invencible |
| 5–7 | `tp_seq` (teletransporte: no interpolar), `hit_ack`, reservado |
| 8–73 | 11 × (x, y, rot) en int16; posición ×4 (0.25 px, rango ±8191 px), rotación ×32767/π |

~28 kbps por jugador en el cable. Regla de niveles: todo dentro de ±8000 px del origen.

**Reloj** (`net_clock.gd`): ping/pong (5 muestras al conectar, luego 1 cada 500 ms), offset de la muestra de menor RTT;
todo tiempo de juego (cooldowns, invencibilidad, inicio de ronda, trampas móviles) se mide en `NetClock.now_ms()`.

**Títere** (`stickman_puppet.tscn`, sin cuerpos físicos ni joints): `puppet_driver.gd` interpola con 100 ms de retraso
(lineal en posición, `lerp_angle` en rotación); si falta un paquete mantiene la última pose sin extrapolar; mueve la vista
y las 3 hurtbox.

**Eventos** (valores absolutos, nunca deltas):

| Evento | Detecta | Decide | Aplica |
|---|---|---|---|
| Golpe cuerpo a cuerpo, bala hitscan | PC del atacante | host: valida y calcula daño + KB | PC de la víctima aplica el impulso |
| Defensa (parry, burbuja) | PC de la víctima, al recibir el golpe | host confirma el resultado | todos |
| Proyectil lento, arma lanzada, explosión | host | host | PC de la víctima |
| Trampa | PC de la víctima | host (cooldown 500 ms por trampa) | PC de la víctima |
| KO | PC de la víctima | host (respaldo: lo fuerza tras 1 s fuera o 3 s sin datos) | host: vida −1, respawn |
| Recoger arma | el jugador lo pide | host: gana la primera petición | todos |
| Disparo | el tirador, con origen, dirección y semilla | host: munición y cadencia | todos |
| Habilidad de movimiento | inmediata en el dueño | host valida el cooldown | todos el efecto visual |
| Aparición de arma, cambio de nivel | host | host | todos |

Golpe en 4 pasos: `REQ_HIT` → `EV_HIT` (ya con daño, KB y hitstun) → `REQ_HIT_RESULT` (HIT / PARRIED / REFLECTED / VOID;
a los 400 ms sin respuesta = HIT) → `EV_HIT_COMMIT` con el % absoluto. El host descarta en silencio: atacante ajeno,
víctima muerta o de otra vida, `attack_seq` repetido, cooldown, invencibilidad, o distancia > alcance + 250 px.

**Registro** (`player_registry.gd`): 4 slots `player_id` 0–3 asignados por el host; un PC puede aportar varios jugadores;
el dispositivo se enlaza en local y nunca viaja. `player_id`, `peer_id` y `device_id` son tres cosas distintas.

**Ciclo de vida** (`round_flow.gd`, solo el host): LOBBY → LOADING → COUNTDOWN → PLAYING → ROUND_END → (LOADING | MATCH_END) → LOBBY.

- Al salir del lobby se rechazan conexiones nuevas (sin unión a mitad de partida).
- LOADING espera el "nivel cargado" de todos (tope 10 s); el inicio se fija con una hora común (`t_start = now + 3 s`).
- Cliente desconectado: sus jugadores se eliminan y sueltan el arma; si queda 1 vivo, termina la ronda.
- Host desconectado: los clientes vuelven al menú con aviso. Sin migración de host. Sin pausa en online.

### 5.7 Armas y habilidades (v1)

| Arma | Munición | Daño | Nota |
|---|---|---|---|
| Pistola | 15 | 6 % | hitscan |
| Uzi | 40 | 2.5 % | automática, ≥ 10 disparos/s |
| Escopeta | 6 × 6 perdigones | 3 % c/u | el retroceso empuja al tirador ≥ 80 px |
| Sniper | 5 | 18 % | bkb alto |
| Lanzacohetes | 3 | 16 % radial | proyectil del host, trayectoria analítica |
| Lanzagranadas | 5 | 16 % radial | rebote, mecha 1.5 s |
| Espada | — | 12 % (lanzada 14 %) | cuerpo a cuerpo |
| Lanza | — | 8 % | alcance ≥ 1.5× espada, kbg alto |

Primera arma a los 8 s, luego cada 8–12 s, máximo 3 sueltas. Lanzar cualquier arma: 9 %.

| Color | Habilidad | Cooldown | Efecto |
|---|---|---|---|
| Rojo | Embestida | 5 s | impulso horizontal que golpea (10 %) |
| Azul | Burbuja reflectora | 8 s | 1.2 s: anula golpes y refleja proyectiles |
| Amarillo | Blink | 6 s | teletransporte ~200 px (plan B: impulso aéreo) |
| Verde | Pisotón | 7 s | caída rápida con onda al aterrizar (radio 150 px) |

Trampas (Fase 8) como daño + knockback, no muerte instantánea: pinchos 15 %, lava 12 % hacia arriba, láser 10 % por
tick, sierra 14 %, cajas rompibles. Su movimiento es función pura del reloj de red.

### 5.8 Estrategia de pruebas

- **Modos**: **M1** offline con 2 jugadores por guion (`--headless --fixed-fps 120`) · **M2** red 1+1 en 127.0.0.1,
  tiempo real · **M3** red 2+1 (desde 3d) · **M4** con ventana y PNG que yo abro · **M5** juega Erick.
- **Regla**: cada escenario se escribe una vez y corre en todos los modos de su fase; una mecánica no está hecha hasta
  que M1, M2 y M3 dan el mismo resultado autoritativo (%, vidas, ganador, dueño de arma, munición: igualdad exacta).
- **Física no determinista**: paso fijo y conteo de ticks (nunca `wait_seconds`); solo umbrales sobre ventanas, nunca
  trayectorias exactas; 120 ticks de calentamiento; 3 semillas por escenario; un test físico entra en la suite tras 20
  corridas seguidas con ≥ 20 % de margen; cuarentena máxima de 3 tests.
- **Red**: nunca `--fixed-fps` (desacopla del tiempo real); `--max-fps 120`, puerto aleatorio, inicio sincronizado por
  evento, fin por el harness, vigilante en PowerShell que mata por PID. Simulador de latencia propio
  `--net-sim=<lag>,<jitter>,<pérdida>` (sin administrador) en cada fase.
- **Tabla de la fórmula** (`test_knockback.gd`, tolerancia 0.05): (p 10, d 10, w 100, kbg 100, bkb 0) → 26.4 ·
  (10, 10, 100, 100, 30) → 56.4 · (50, …, 30) → 90.0 · (120, …, 30) → 148.8 · (120, 10, 80, 100, 30) → 160.0 ·
  (120, 10, 100, 50, 0) → 59.4.

### 5.9 Cómo verifico (scripts versionados, nunca comandos sueltos)

| Comprobación | Script | Verde cuando |
|---|---|---|
| Importar (obligatorio tras crear/mover archivos o copiar un addon) | `tools\import.ps1` | log sin errores |
| Tests | `tools\run_tests.ps1` | `gut.xml` con tests ≥ 1 y fallos = 0 |
| Escena determinista | `tools\run_scene.ps1 -Scenario x -Seconds n` | centinela `HARNESS_DONE ok` |
| Captura | `tools\run_scene.ps1 … -Visual` | PNG en `.out\shots\` |
| Par de red | `tools\run_net_pair.ps1 -Scenario x [-NetSim '50,10,3']` | ambos exit 0 + comparación de JSON |
| **Gate de commit** | `tools\gate.ps1` | import → lint → formato → GUT → M1 → M2 → M3, incluidas las fases anteriores |

**Veredicto de toda corrida** = sin timeout **y** exit 0 **y** el log existe **y** ninguna línea
`^(SCRIPT ERROR|SHADER ERROR|ERROR):` (salvo `log_allowlist.txt`) **y** centinela presente.
Timeouts: import y tests 300 s; escena 4×N + 60 s; par de red 90 s. Nunca `-d`, nunca `2>&1` sobre Godot, nunca matar
por nombre de proceso.

**Lint** (`check_rules.ps1`): `Input.` fuera de `src/input/` · `@rpc` fuera de `net_manager.gd` ·
`change_scene_to_` en cualquier sitio · `Engine.time_scale` fuera de `game_feel.gd` · `randf/randi` fuera de `fx/` y `ui/`
· `OS.get_cmdline` fuera de `cmd_args.gd` · `multiplayer.is_server(` fuera de `src/net/` y `net_manager.gd`.

## 6. Fases

**Protocolo por sub-fase** (1 objetivo, ≤ 6 archivos nuevos, 1 gate, 1 commit):
- **Antes**: te doy PLAN en una frase, árbol de archivos nuevos/modificados, gate con umbrales y preguntas abiertas con
  su valor por defecto. Espero tu OK.
- **Después**: resumen del gate en una línea por etapa, `git show --stat`, solo diffs de lo modificado, ruta de la
  captura si hubo cambio visible, y `docs/STATUS.md` actualizado.
- Si el gate falla 3 veces seguidas, paro y pregunto. No bajo un umbral sin tu OK. Tag `fase-N` al cerrar cada fase.

### Fase 0 — Entorno

| ID | Objetivo | Hecho cuando | Commit |
|---|---|---|---|
| 0a | Renombrar carpeta, mover Godot a `.tools\godot\`, `git init -b main`, `project.godot`, `.gitignore`, `CLAUDE.md`, `VERSIONS.md`, `docs/` con esta especificación | import limpio; rama `main`; ningún `.import` dentro de `.out\` ni `.tools\` | `chore: initialize godot 4.7.2 project` |
| 0b | GUT 9.7.1 + formatter + `run_tests.ps1` | 1 test pasa; un assert falso da rojo; **sin import previo da rojo, no verde** | `test: add gut 9.7.1 and headless runner` |
| 0c | `debug_harness.gd`, escenarios, captura, `gate.ps1`, `main.tscn` | escenario vacío da `HARNESS_DONE ok`; PNG 1280×720 no negro; sondas de error de parseo, de runtime, cuelgue y diálogo modal detectadas por el wrapper | `chore(tools): add debug harness, scenario runner and gate` |

Al terminar 0a muevo la sesión a `C:\Users\erick\Documents\stick-brawl` para que cargue su `CLAUDE.md`.

### Fase 1 — Stickman controlable → hito H1

| ID | Objetivo | Hecho cuando | Commit |
|---|---|---|---|
| 1a | `PlayerInput` + proveedores teclado y guion | `just_pressed` dura 1 tick exacto | `feat(input): add player input with script and keyboard providers` |
| 1b | Nivel de prueba, capas, cámara fija | 4 puntos de aparición y zona de muerte válidos; PNG con suelo y 2 plataformas | `feat(levels): add test level, layer constants and fixed camera` |
| 1c | Ragdoll pasivo por código + medidor de separación de joints | caída de 600 ticks × 3 semillas: pico de separación ≤ 6 px, nunca más de 3 ticks seguidos sobre 3 px, reposo ≤ 0.5 px (ADR-003); sin NaN, sin auto-contacto, nadie bajo el suelo | `feat(stickman): add passive ragdoll built from config` |
| 1d | Músculos PD y límites | sin gravedad: error ≤ 0.10 rad en el tick 120; `S ≤ 2.0` en todas las articulaciones | `feat(stickman): add pd muscles and scripted joint limits` |
| 1e | **Spike A/B: Godot Physics vs Rapier 2D** | tabla de la matriz de abajo; motor elegido y anotado como ADR | `chore(physics): choose 2d physics engine` |
| 1f | Equilibrio | de pie 10 s × 3 semillas con empujón: cadera ±5 px de 56, pecho ≤ 0.15 rad, pies apoyados | `feat(stickman): add standing balance` |
| 1g | Correr | 600 px en ≤ 1.7 s; frena a < 30 px/s en ≤ 0.3 s; izquierda = derecha ±10 % | `feat(stickman): add run cycle` |
| 1h | Salto + salto aéreo | ápice 200 ± 20 px; coyote y buffer correctos | `feat(stickman): add jump with coyote time and buffer` |
| 1i | Knockback, hitstun, levantarse | lanzado a 1080 y 2600 px/s contra pared y suelo: joints ≤ 6 px, nadie atraviesa, de pie ≤ 3 s tras tocar suelo | `feat(stickman): add knockback response and get-up` |
| 1j | **H1: juegas 10 min** | ¿responde?, ¿se cae solo?, ¿el salto se siente bien? | — |

**Matriz del spike 1e** (5 repeticiones cada una; mismo `stickman_config.tres` en ambos motores):

| Prueba | Umbral | Obligatoria |
|---|---|---|
| T0 identidad del motor (sonda de colisión asimétrica) | coincide con el esperado | sí, invalida la corrida |
| Caída pasiva y pose sostenida | los de 1c y 1d | sí |
| Estrés: 2600 px/s contra pared de 48 px | joints ≤ 6 px, ningún cuerpo al otro lado | sí |
| Area2D: hitbox a 1200 px/s contra hurtbox movida por script; raycast contra áreas | 1 detección exacta en 20 de 20 | sí |
| Pausa 1 s y reanudar | posiciones ±0.01 px, joints ≤ 1 px | sí |
| Respawn × 50 | 0 errores; nodos y ms por tick sin crecer | sí |
| Plataforma atravesable por máscara | 0 extremidades atascadas en 20 de 20 | sí |
| Teletransporte de los 11 cuerpos 200 px | joints ≤ 6 px en 60 ticks | no (decide Blink) |
| Coste: 4 stickmen + 12 cuerpos, 3600 ticks, reloj de pared | media ≤ 1.5 ms/tick, p99 ≤ 4 ms | no, desempate |

Regla: **gana Godot Physics si pasa todas las obligatorias**, aunque Rapier también pase. Rapier solo si Godot Physics
falla tras 2 sesiones de ajuste y Rapier las pasa. Si fallan los dos: control por velocidad angular (más estable, menos
reactivo). Si el motor elegido no cumple 1f–1i tras 3 iteraciones, se prueba el otro antes del plan B.
El motor se alterna con `tools\set_physics.ps1` (`override.cfg`, ignorado por git). Si Rapier pierde, no queda nada suyo en git.

### Fase 2 — Dos ragdolls en red → hito H2

| ID | Objetivo | Hecho cuando | Commit |
|---|---|---|---|
| 2a | `NetManager` (6 RPC), `enet_transport`, saludo de versión, `NetClock` | 2 instancias conectan y miden RTT; versión distinta → el cliente sale con código 11 y el host sigue; offline: un RPC `call_local` se ejecuta 1 vez | `feat(net): add net manager with enet transport, hello and net clock` |
| 2b | `run_net_pair.ps1`, `net_compare.gd`, `--net-sim`, guiones JSON | el par arranca, sincroniza, termina y se cierra solo en < 45 s; fallo forzado ≠ 0; no quedan procesos vivos | `test(net): add net pair runner, net-sim and json metrics` |
| 2c | `PlayerRegistry`, `SpawnManager`, eventos de spawn con `life_id` | ambos PCs tienen el mismo registro y los mismos nodos; offline con 2 jugadores funciona igual | `feat(net): add player registry and host-driven spawn events` |
| 2d | Códec, vista por pose, títere | tamaño exacto 74 B; error ≤ 0.125 px; el stickman local se ve igual que en la Fase 1 | `feat(net): add ragdoll codec and pose-driven stickman view` |
| 2e | Envío a 30 Hz, buffer, `puppet_driver`, HUD de debug | error del títere alineado en tiempo: media ≤ 2 px, p95 ≤ 6 px (con `50,10,3`: ≤ 4 y ≤ 15); retraso ≤ 150 ms; 0 underruns; subida ≤ 26 kbps | `feat(net): sync owner-simulated ragdolls to interpolated puppets` |
| 2f | Desconexiones, paridad offline, **export de Windows** | cliente matado: el host lo elimina en ≤ 6 s sin errores; host matado: el cliente vuelve al menú; el exe exportado se une a un host | `feat(net): handle disconnects and add windows export` |
| 2g | **H2: pruebas con 2 ventanas y clumsy** | tu personaje responde igual; el rival se ve fluido | — |

### Fase 3 — Lobby

| ID | Objetivo | Hecho cuando | Commit |
|---|---|---|---|
| 3a | `InputRouter` multi-dispositivo | con eventos sintéticos: cada tecla o mando mueve solo su jugador | `feat(input): add per-device input router` |
| 3b | Unirse y salir pulsando un botón | mando sin asignar pide unirse; desconectar el mando libera el slot | `feat(input): add press-to-join device assignment` |
| 3c | Fases de partida y carga sincronizada | ambos PCs pasan por las mismas fases en el mismo orden; quien conecta en plena partida es rechazado | `feat(game): add match phases and synced level load` |
| 3d | Lobby funcional (UI de depuración; el pulido va en la Fase 9) | M3: 3 stickmen; cada guion mueve solo el suyo; colores únicos | `feat(lobby): add local and online lobby` |

### Fase 4 — Combate Smash → hito H3

| ID | Objetivo | Hecho cuando | Commit |
|---|---|---|---|
| 4a | Fórmula | tabla de 5.8 en verde; KB creciente con el % | `feat(combat): add smash knockback formula` |
| 4b | `AttackData` + `ContentDB` | ids únicos y estables | `feat(combat): add attack data and content registry` |
| 4c | Hitbox, hurtbox, jab y golpe fuerte | 1 propuesta por pulsación a 60 px, ninguna a 300 px; nadie se golpea a sí mismo | `feat(combat): add hitbox, hurtbox and unarmed attacks` |
| 4d | Golpe validado por el host | M1 y M2: tras 5 jabs el % es idéntico; duplicados e impostores rechazados | `feat(combat): add host-validated hit pipeline` |
| 4e | Knockback y hitstun sobre el ragdoll | barrido 0–200 %: desplazamiento creciente; KO del golpe fuerte entre 90 % y 160 % | `feat(combat): apply knockback and hitstun to ragdoll` |
| 4f | Zonas de muerte, vidas, respawn | cruzar la zona resta 1 vida en todos; golpe durante la invencibilidad = 0 % | `feat(combat): add blast zones, stocks and respawn` |
| 4g | HUD y fin de partida | M1, M2 y M3 anuncian el mismo ganador | `feat(ui): add damage and stock hud with match end` |
| 4h | **H3: 10 partidas 1v1 con otra persona** | ¿divierte solo con puños? Si no, se itera 4e y 1f–1i | — |

### Fases 5 a 11

| ID | Objetivo | Hecho cuando | Commit |
|---|---|---|---|
| 5a | Cámara de grupo | 4 stickmen en las esquinas dentro del encuadre; zoom 0.45–1.1 | `feat(camera): add group camera` |
| 5b | Hit-stop visual, sacudida, partículas | los ticks de física siguen avanzando en ambos PCs durante el hit-stop | `feat(feel): add visual hit-stop, shake and impact particles` |
| 5c | Parry cuerpo a cuerpo | dentro de la ventana = 0 %; segundo parry antes de 0.8 s rechazado | `feat(combat): add tap parry against melee` |
| 5d | Cámara lenta del KO final | solo al terminar la partida | `feat(feel): add final ko slow motion` |
| 6a1 | Armas del host sincronizadas | la primera cae a los 8 s en ambos PCs con el mismo id; nunca más de 3 | `feat(weapons): add host-owned weapon drops` |
| 6a2 | Recoger, soltar, lanzar | 2 peticiones en el mismo tick = 1 solo dueño; arma lanzada = 9 % | `feat(weapons): add pickup, drop and throw` |
| 6a3 | Pistola + reflejo por parry | 15 disparos agotan la munición en ambos PCs | `feat(weapons): add pistol with hitscan bullets` |
| 6b | Espada y lanza | daños exactos; M1 = M2 | `feat(weapons): add sword and spear` |
| 6c | Uzi, escopeta, sniper | cadencia, retroceso y daños de la tabla 5.7 | `feat(weapons): add uzi, shotgun and sniper` |
| 6d | Lanzacohetes y lanzagranadas | explosión daña a todos en el radio; granada explota a 180 ± 2 ticks | `feat(weapons): add rocket and grenade launchers` |
| 7a | Marco de habilidades + Embestida + opción "sin habilidades" | petición antes del cooldown rechazada por el host | `feat(abilities): add ability framework and dash` |
| 7b / 7c / 7d | Burbuja / Blink / Pisotón | un escenario por habilidad con sus números | `feat(abilities): add <habilidad>` |
| 8 | 5 niveles con trampas, uno por commit | niveles válidos (aparición fuera de trampas, márgenes); daño exacto por trampa; rotación idéntica en host y cliente | `feat(levels): add level NN with <trampa>` |
| 9 | Menú, resultados con corona, opciones, navegación por mando | ciclo completo × 3 sin errores ni nodos huérfanos; opciones persisten | `feat(ui): add main menu, results and options` |
| 10 | Glow, fondos, sonido, música, fuentes | cada asset figura en `CREDITS.md`; 4 jugadores con ventana: p95 < 8.3 ms por frame | `feat(art): …` / `feat(audio): …` |
| 11 | Relay (Steam o EOS) y build publicable | el transporte entra sin tocar nada fuera de `src/net/` y el lobby; el zip arranca en un PC sin Godot | `feat(net): add relay transport` |

## 7. Lo que necesito de ti

| Qué | Cuándo |
|---|---|
| OK a este plan y OK antes de cada sub-fase | siempre |
| No tocar teclado ni ratón los segundos que dure una captura (abre una ventana 1280×720) | desde 0c |
| Jugar 10 min en cada hito y darme 3 respuestas concretas: yo no puedo juzgar la sensación | 1j, 2g, 4h y cierre de cada fase |
| Ver la tabla A/B y confirmar el motor; si gana Rapier, aceptar un addon de terceros en el repo | 1e |
| Instalar los export templates (solo Windows) desde el editor | 2f |
| Abrir clumsy como administrador; permitirlo si el antivirus lo bloquea | 2g |
| **Mandos**: no hay ninguno conectado. ¿Tienes? Mínimo recomendado 2. Sin ellos se prueban con eventos sintéticos | antes de 3a |
| Tipo de teclado (membrana o mecánico) si jugarán 2 en el mismo: decide las teclas por el ghosting | antes de 3a |
| Aceptar el aviso del Firewall de Windows (Redes privadas → Permitir) la primera vez que hostees fuera de localhost | 4h |
| Cuenta de Tailscale y **otra persona con otro PC** para la puerta de diversión | 4h |
| Ver Stick Fight o un vídeo y contarme cómo se siente la cámara, la caída de armas y el bloqueo | Fase 5 |
| Nombre definitivo, comprobado en Steam, itch.io, USPTO y EUIPO | antes de la Fase 10 |
| Plan y créditos de Higgsfield (higgsfield.ai/pricing con tu sesión); ZIP de Kenney; 1–2 fuentes de Google Fonts | Fase 10 |
| ¿Steam (100 USD), EOS (gratis) o solo IP/Tailscale? | antes de la Fase 11 |
| ¿Quieres copia en un repo privado de GitHub? Hoy el repo es solo local | cuando quieras |

**Valores por defecto si no dices nada** (se anotan en `docs/DECISIONS.md`): sin colisión entre cuerpos de jugadores ·
jab + golpe fuerte · 1 salto aéreo · apuntado con stick derecho o última dirección · hasta 4 jugadores online mezclando
locales · sin unión a mitad de partida · sin pausa en online · puerto 24565 · interfaz en español · repo solo local ·
si no hay segunda persona en 4h, se pasa con clumsy y 2 en un teclado y la prueba real queda pendiente.

## 8. Riesgos y plan B

| Riesgo | Mitigación |
|---|---|
| El ragdoll no se siente bien o es inestable | Sub-fases con umbrales; tope de 3 iteraciones; plan B por velocidad angular |
| El spike compara un motor consigo mismo | Sonda de identidad T0; import antes del brazo B |
| Local y online divergen | Matriz M1–M3 y gate obligatorio en cada commit, con regresión de fases anteriores |
| Tests de física intermitentes | Paso fijo, umbrales sobre ventanas, 3 semillas, admisión tras 20 corridas, cuarentena ≤ 3 |
| Procesos de Godot colgados o falsos verdes | Wrapper con timeout, kill por PID, centinela y lectura de log |
| El agente pierde contexto entre sesiones | `docs/STATUS.md` en cada commit; `DECISIONS.md`, `PROTOCOL.md`, `CLAUDE.md` |
| Rutas de RPC rotas por respawn o cambio de escena | Escena única; `@rpc` solo en `NetManager`; ids + `life_id` |
| Ventaja del atacante con latencia; parry difícil online | Defensa decidida en la pantalla del defensor; aceptado en partidas privadas |
| Trampas (cliente modificado) | Validaciones baratas en el host; sin matchmaking público ni ranking |
| El online impide llegar a "divertido" | Hitos H1–H3; puerta de diversión antes de las armas |
| La build exportada difiere del proyecto | Export desde 2f y prueba de humo en cada cierre de fase |
| Regresiones de Godot 4.7 | Sin ancestros móviles; plan B: 4.6.3 + Rapier 0.8.35 + GUT 9.6.1 (obliga a revisar el input) |
| Pérdida del trabajo (repo local en un portátil) | Remoto privado opcional o copia periódica de la carpeta |
| Legal e identidad | Nombre, niveles, HUD y sonidos propios; solo código MIT y assets CC0; IA declarada en `CREDITS.md` |

## 9. Fuera de alcance en v1

Colisión sólida entre jugadores, bots, matchmaking público, unión a mitad de partida, reconexión, espectadores,
migración de host, pausa en online, servidor dedicado, anti-trampas, escudo y agarres de Smash, DI, equipos, modo
rondas, apuntar con ratón, remapeo libre de controles, editor de niveles, export Web/móvil, más de 8 armas, más de 4
habilidades.

## 10. Verificación de extremo a extremo

1. `tools\gate.ps1` completo en verde (import, lint, formato, GUT, M1, M2, M3 con todas las fases anteriores).
2. `tools\run_net_pair.ps1` con `-NetSim '50,10,3'` en los escenarios de la fase.
3. Corrida con ventana y PNG revisado.
4. Build exportada de Windows que se une a un host lanzado desde el proyecto.
5. Juegas tú y das el visto bueno antes de cerrar la fase.

## 11. Material de apoyo

El detalle completo de la investigación y de la revisión está versionado en `docs/research/`:

- `investigacion_{ragdoll,combat,multiplayer,tooling,assets}.md`: hallazgos con fuente, recomendaciones, riesgos y
  verificación adversarial.
- `revision_{fisicas,red,herramientas,alcance}.md`: problemas encontrados en el borrador y bloques propuestos
  (tabla de capas, 6 RPC, formato del snapshot, `run_net_pair.ps1`, `project.godot`, interfaces, sub-fases).

`docs/PROTOCOL.md` y `docs/TUNING.md` son los extractos de trabajo de red y de físicas.
Si algo de `docs/research/` contradice este plan, manda este plan.
