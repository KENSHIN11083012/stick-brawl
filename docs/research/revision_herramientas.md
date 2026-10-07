# Revision del plan: lente herramientas

> Material de apoyo generado el 2026-10-07 por agentes de investigacion. **Si contradice `docs/PLAN.md`, manda `docs/PLAN.md`.**
> Nada de esto se ejecuto en Godot: los datos marcados como no verificados se comprueban en la sub-fase que los usa.

## Veredicto

La estrategia de herramientas es correcta (CLI + harness propio, sin MCP, zips fijados por tag, motor en .tools) y casi todos los flags, versiones y claves existen: lo contraste con el codigo fuente de Godot 4.7.2-stable, los tags/zips de GitHub y esta maquina. Pero la seccion 5.8 no es ejecutable tal como esta: ninguna corrida tiene timeout (y en Windows OS::alert es un MessageBox modal incluso con --headless), falta main_scene/--scene, $G/$P no sobreviven entre llamadas del agente, --log-file relativo apunta a una carpeta que nadie crea, y GUT sale con codigo 0 sin correr nada si no hubo --import. Ademas 'unsafe_* = warning' es invisible por CLI (los warnings de GDScript solo van al depurador), el par de red no puede usar --fixed-fps, y el spike A/B de Rapier no dice como se cambia de motor ni como se comprueba cual esta activo. Los tamanos de 4.1 estan mal (GUT 1.1 MB, formatter 0.9 MB, Rapier 55.8 MB zip / 166 MB descomprimido). Nada obliga a cambiar decisiones: se arregla con un wrapper tools\_godot.ps1, una carpeta de salida .out\, un project.godot completo y un protocolo de harness con centinela. Aviso: no ejecute Godot (solo lectura); lo marcado 'derivado del codigo' debe confirmarse en el experimento de la Fase 0.

## Problemas

### [blocker] 5.8 (todas las filas) + 5.1 + Fase 0

Ninguna corrida tiene timeout ni kill, y la fila 'Correr una escena N frames' no pasa --scene mientras 5.1 no define application/run/main_scene. Resultado literal: 'Error: Can't run project: no main scene defined in the project.' seguido de un MessageBox modal; el proceso queda vivo hasta que alguien pulse Aceptar. Lo mismo pasa con cualquier OS::alert (fallo de driver grafico, script de -s que no hereda de SceneTree) y con un await que nunca termina. --quit-after no ayuda porque no se llega al bucle principal.

- **Evidencia:** godot 4.7.2-stable main/main.cpp:2342-2349 (alert + goto error si main_args vacio y main_scene vacio); platform/windows/os_windows.cpp:247-249: OS_Windows::alert llama a MessageBoxW(MB_OK|MB_ICONEXCLAMATION|MB_TASKMODAL) sin mirar si es headless. La herramienta PowerShell del agente corta a los 120 s por defecto (max 600 s) y deja el proceso huerfano.
- **Arreglo:** (a) project.godot: [application] run/main_scene="res://src/game/boot.tscn" y ademas pasar siempre --scene res://... en corridas de escenario. (b) Toda invocacion pasa por tools\_godot.ps1 (ver additions): Start-Process -PassThru, WaitForExit(timeout) y, si vence, cmd /c "taskkill /PID <pid> /T /F". Timeouts: import 300 s, tests 300 s, escena = 4 x segundos simulados + 60 s, par de red 90 s. (c) Watchdog en DebugHarness: si pasan --ticks + 600 physics frames sin finish(), imprime 'HARNESS_DONE fail' y quit(1). (d) Regla en CLAUDE.md: nunca matar por nombre (Stop-Process -Name Godot*) porque mataria el editor de Erick; solo por PID con /T.

### [major] 5.8 fila Tests + Fase 0

GUT sin --import previo NO corre tests y sale con exit code 0 (falso verde). El comando del borrador no escribe log ni JUnit, y tampoco se comprueba que el numero de tests sea > 0 (un -gdir mal escrito tambien da exit 0).

- **Evidencia:** bitwes/Gut tag v9.7.1, addons/gut/gut_cmdln.gd: 'if(VersionConversion.error_if_not_all_classes_imported()): quit(0)'; version_conversion.gd:105-111 hace push_error('Some GUT class_names have not been imported. Please restart the Editor or run godot --headless --import'). El exit 1 solo sale de gui/GutRunner.gd:_handle_quit cuando gut.get_fail_count() > 0. JUnit raiz: <testsuites name="GutTests" failures="F" tests="N"> (junit_xml_export.gd:88-92).
- **Arreglo:** Orden obligatorio: tools\import.ps1 y despues tools\run_tests.ps1. Comando: --headless --fixed-fps 120 --log-file <abs> -s addons/gut/gut_cmdln.gd -gdir=res://tests -ginclude_subdirs -gexit -gdisable_colors -gjunit_xml_file=<abs>/.out/gut.xml. Veredicto = exit 0 AND sin timeout AND el XML existe AND testsuites.tests >= 1 AND testsuites.failures == 0 AND el log no contiene 'have not been imported' ni 'Parse Error'. No usar -d (ver verified_ok). No hace falta activar el plugin para la CLI. Archivos de test: tests/**/test_*.gd que extienden GutTest (prefijo 'test_' y sufijo '.gd' son los defaults de GUT).

### [major] 5.8 (definicion de G y P)

'G = C:\...' no es sintaxis PowerShell y, aunque se escriba $G = '...', las variables no persisten entre llamadas de la herramienta del agente (cada comando es un shell nuevo). Todos los comandos de la tabla fallan en la segunda llamada.

- **Evidencia:** Descripcion de la herramienta PowerShell de Claude Code: 'Working directory persists between commands; shell state (variables, functions) does not'. Shell real de esta maquina: Windows PowerShell 5.1.22621.6133; execution policy CurrentUser = RemoteSigned (scripts locales sin firmar corren).
- **Arreglo:** Ningun comando suelto en el plan: la tabla 5.8 llama a scripts versionados que calculan rutas con $PSScriptRoot, por ejemplo: & 'C:\Users\erick\Documents\stick-brawl\tools\import.ps1'; $LASTEXITCODE. Tabla corregida en additions.

### [major] 5.8 (--log-file logs\import.log) + 5.2 (falta carpeta de salida)

(1) --log-file relativo se resuelve contra la carpeta del proyecto, pero Godot no crea <proyecto>\logs: crea la carpeta base dentro de user:// y luego falla al abrir el archivo ('Failed to open log file for writing'). Sin log, la regla de deteccion no tiene nada que leer. (2) logs\ no empieza por punto: el editor la escanea, y cualquier PNG/JSON guardado ahi se importa. (3) No se dice donde caen PNG y JSON.

- **Evidencia:** Doc 4.7 command_line_tutorial: '--log-file: ... <file> path should be absolute or relative to the project directory'. core/io/logger.cpp:161-169 (RotatedFileLogger::rotate_file usa DirAccess::create(ACCESS_USERDATA)->make_dir_recursive(base_dir)) + core/io/dir_access.cpp:313-325 (ACCESS_USERDATA hace change_dir("user://")). Derivado de lectura de codigo, no ejecutado. editor/file_system/editor_file_system.cpp:1179 y 1475: el escaneo solo salta carpetas que empiezan por '.', y :3502 las que contienen .gdignore.
- **Arreglo:** Carpeta unica de salida C:\Users\erick\Documents\stick-brawl\.out\ con logs\, shots\, dumps\ y gut.xml; va en .gitignore; el wrapper la crea con New-Item -Force antes de lanzar y pasa siempre ruta ABSOLUTA a --log-file, --out= y --shot=. Sustituir 'logs/' por '.out/' en 5.2, 5.8 y Fase 0.

### [major] 5.1 (GDScript: unsafe_* = warning)

'unsafe_* = warning' no tiene efecto en el flujo del agente: por CLI los warnings de GDScript (nivel 1) no se imprimen ni llegan al log; solo se envian al depurador cuando hay uno activo. El agente nunca los vera, asi que la regla de calidad es un no-op.

- **Evidencia:** modules/gdscript/gdscript.cpp:872-880 (4.7.2-stable): 'for (const GDScriptWarning &warning : parser.get_warnings()) { if (EngineDebugger::is_active()) { ...send_error(...ERR_HANDLER_WARNING...) } }'. Los de nivel 2 si salen: gdscript.cpp:824/839 imprime 'Parse Error: ...' con ERR_HANDLER_SCRIPT, es decir linea 'SCRIPT ERROR: Parse Error: ...'.
- **Arreglo:** En project.godot usar solo 0 o 2: gdscript/warnings/untyped_declaration=2, unsafe_property_access=2, unsafe_method_access=2, unsafe_call_argument=2, unsafe_cast=0 (el cast es el remedio de los otros), inferred_declaration=0. Excepciones puntuales con @warning_ignore("unsafe_method_access") en la linea. res://addons queda excluido por defecto (debug/gdscript/warnings/directory_rules = {"res://addons": 0}), asi que GUT y Rapier no se ven afectados.

### [major] 5.8 fila 'Par de red' + Fase 2 'Hecho cuando'

No se dice en que modo de tiempo corre el par. Con --fixed-fps el motor desactiva la sincronizacion con el reloj real y corre tan rapido como puede: 600 iteraciones acaban en menos de 1 s de pared, antes de que el cliente termine de arrancar y conectar, y host y cliente avanzan a ritmos distintos (el buffer de 100 ms y los 30 Hz dejan de significar algo). Ademas --quit-after cuenta iteraciones del bucle, no ticks de fisica: sin --fixed-fps en headless son ~145/s; con ventana, los Hz del monitor. Y '--quit-after 600' a 120 Hz son 5 s, pero la Fase 1 pide 10 s de pie.

- **Evidencia:** Doc 4.7: '--fixed-fps <fps>: Force a fixed number of frames per second. This setting disables real-time synchronization.' main/main.cpp:5170 (con fixed_fps != -1 se salta OS::add_frame_delay) y :5157 (quit_after se compara con _process_frames); core/os/os.cpp:721-722 + servers/display/display_server_headless.h:139 (window_can_draw=false, duerme low_processor_mode_sleep_usec=6900 us por iteracion).
- **Arreglo:** Dos modos explicitos en 5.8. Determinista (1 proceso; fisica y tests): --headless --fixed-fps 120; el harness termina por ticks de fisica (--ticks=N, contados en _physics_process) y --quit-after N+600 es solo red de seguridad. Tiempo real (par de red): --headless --max-fps 120, SIN --fixed-fps y SIN --quit-after; protocolo: host imprime 'NET_LISTENING' -> el script espera esa linea en el log (max 15 s) -> lanza el cliente -> el guion empieza cuando ambos intercambian 'ready' -> cada peer vuelca su JSON y llama quit(0/1) -> timeout de pared 90 s y kill por PID de los dos. Fijar puerto (propuesta: UDP 24565, argumento --port=) y --bind=127.0.0.1 en pruebas automaticas.

### [major] Fase 1 (spike A/B) + 4.1 fila Rapier + 5.1 solver_iterations

(1) No se dice como se cambia de motor entre A y B ni como se comprueba cual esta activo: si la extension no carga, B corre en silencio con Godot Physics y la comparacion es falsa. (2) Tras copiar el addon hace falta un --import antes de correr el juego. (3) solver_iterations de 5.1 no afecta a Rapier. (4) Peso mal estimado: el zip trae 13 binarios de todas las plataformas.

- **Evidencia:** README v0.36.0: 'go to Advanced Settings -> Physics -> 2D ... Change Physics Engine to Rapier2D'; src/servers/mod.rs:42 register_server("Rapier2D"); clave physics/2d/physics_engine (default "DEFAULT", ProjectSettings.xml). core/extension/gdextension_manager.cpp:328 y 387-391: las extensiones se cargan desde .godot/extension_list.cfg, que escribe el escaneo del editor. src/servers/rapier_project_settings.rs: physics/rapier/solver/num_iterations, num_internal_pgs_iterations, num_internal_stabilization_iterations, physics/rapier/solver/length_unit_2d (default 100.0). Asset godot-rapier-2d-single.zip = 55,781,083 bytes; directorio central leido por rango HTTP: 81 entradas, 166,159,881 bytes descomprimidos; DLL Windows x64 = 11,517,952 bytes. godot-rapier2d.gdextension: compatibility_minimum = 4.7.
- **Arreglo:** A/B = una linea de project.godot ([physics] 2d/physics_engine="Rapier2D" frente a linea ausente), cambiada por tools\set_physics.ps1 -Engine Rapier2D|Default y seguida SIEMPRE de tools\import.ps1. El harness imprime al arrancar 'PHYSICS_ENGINE setting=<ProjectSettings.get_setting("physics/2d/physics_engine")> class=<PhysicsServer2D.get_class()>' y el escenario B falla si no se confirma Rapier (validar en el spike que get_class distingue; senal adicional: con el addon cargado y el ajuste en DEFAULT, Rapier imprime 'PHYSICS ENGINE 2D: DEFAULT. Go to Advanced Settings...'). En B tunear physics/rapier/solver/* en vez de physics/2d/solver/solver_iterations. Si Rapier gana: versionar addons/godot-rapier2d dejando en bin\ solo libgodot_rapier.windows.x86_64-pc-windows-msvc.dll (~12 MB en git en vez de 166 MB; validar en el spike que carga sin los otros 12). No es plugin de editor (plugin.info.cfg con script=""): no va en [editor_plugins].

### [major] 5.8 'Regla' de deteccion de errores

Buscar 'SCRIPT ERROR', 'ERROR:' y 'Parse Error' es necesario pero no suficiente: no detecta cuelgue, cierre prematuro sin error, log inexistente, crash nativo ni corridas que acaban por --quit-after antes de que el escenario termine (exit 0 y log limpio). Tambien dara falsos positivos si el --import o un addon imprime un ERROR benigno.

- **Evidencia:** Formato real del log (core/io/logger.cpp:65-75 + core/io/logger.h:57-69): '<TIPO>: <mensaje>' y debajo '   at: <func> (<archivo>:<linea>)', con TIPO en {ERROR, WARNING, SCRIPT ERROR, SHADER ERROR}. Parseo y compilacion salen como 'SCRIPT ERROR: Parse Error: ...' / 'SCRIPT ERROR: Compile Error: ...' (gdscript.cpp:824, 839, 853): 'Parse Error' ya queda cubierto por '^SCRIPT ERROR:'. Los errores de script en runtime no cambian el exit code; solo -s con script que no carga devuelve EXIT_FAILURE (main.cpp:4370).
- **Arreglo:** Veredicto de cada corrida = TODAS: (1) sin timeout; (2) exit code 0; (3) el log existe; (4) ninguna linea casa con ^(SCRIPT ERROR|SHADER ERROR|ERROR): ni contiene 'CrashHandlerException' o 'Debugger Break' (menos una allowlist versionada tools\log_allowlist.txt, vacia al inicio y rellenada con el baseline del primer --import); (5) aparece el centinela 'HARNESS_DONE ok' (escenas) o el XML de GUT con tests>=1 y failures=0 (tests). OS.add_logger existe en 4.7 y sirve para que el harness cuente errores y salga con quit(1), pero no sustituye al grep: si el autoload no parsea, el logger nunca se instala.

### [major] Fase 0 (CLAUDE.md) + seccion 7

El CLAUDE.md del proyecto y cualquier allowlist en .claude\settings.json solo se cargan si la sesion de Claude Code tiene la carpeta del proyecto como directorio de trabajo. Esta sesion corre en un scratch workspace, asi que las reglas Godot escritas en la Fase 0 no se aplicarian en las fases siguientes.

- **Evidencia:** Entorno de esta sesion: 'Primary working directory: C:\Users\erick\AppData\Roaming\Claude\scratch-workspaces\...\scratch-2026-10-07-cedc75'. Comportamiento de carga de CLAUDE.md fuera del cwd: conocimiento general de Claude Code, confirmar en la app de escritorio.
- **Arreglo:** Anadir a la seccion 7 (Fase 0): 'Al terminar la Fase 0, abrir las sesiones de Claude Code con C:\Users\erick\Documents\stick-brawl como carpeta de trabajo (o concederla cuando se pida)'. En Fase 0 crear tambien .claude\settings.json con permisos allow para los scripts de tools\ y git, y .claude/settings.local.json en .gitignore.

### [major] 5.8 titulo 'sin intervencion de Erick' + Fase 2

La primera vez que una instancia hace create_server sobre el comodin '*', Windows Defender Firewall muestra un dialogo para Godot_v4.7.2-stable_win64.exe (permitir exige admin). No esta previsto: rompe el 'sin intervencion' y, si Erick pulsa Cancelar, queda una regla de bloqueo que despues impide LAN/Tailscale.

- **Evidencia:** ENetMultiplayerPeer.xml 4.7.2: create_server '...The default IP is the wildcard "*", which listens on all available interfaces'; existe set_bind_ip(ip). El comportamiento del firewall es conocimiento general de Windows, no probado aqui.
- **Arreglo:** NetManager.host(port, bind_ip): las pruebas automaticas pasan --bind=127.0.0.1 (peer.set_bind_ip("127.0.0.1") antes de create_server). Para LAN/Tailscale anadir a la seccion 7: 'La primera vez que hostees, Windows preguntara por Godot: marcar Redes privadas y Permitir'. La regla va ligada a la ruta del exe: no mover .tools\godot despues.

### [minor] 4.1 tabla de herramientas

Tamanos y detalles inexactos y sin URL exacta: GUT '~2 MB' (el zip del tag pesa 1.12 MB; no hay asset de release, se usa el archive del tag y dentro solo viene Gut-9.7.1/addons/gut/); GDScript-formatter '~5 MB' (0.90 MB, un unico exe con la version en el nombre); Rapier '~49 MB' (55.8 MB; 49 era la serie 0.35.x).

- **Evidencia:** API de GitHub consultada el 2026-10-07: GUT v9.7.1 sin assets, zip de 1,118,303 bytes con 265 archivos (2,545,856 bytes) todos bajo Gut-9.7.1/addons/gut/; gdscript-formatter-0.27.0-windows-x86_64.exe.zip 901,976 bytes con 'gdscript-formatter-0.27.0-windows-x86_64.exe' (2,582,528 bytes); godot-rapier-2d-single.zip 55,781,083 bytes (v0.35.4 pesaba 48,391,283).
- **Arreglo:** Sustituir la tabla 4.1 por la de additions (URL, bytes, estructura y destino).

### [minor] 5.1 project.godot

Un project.godot escrito a mano no recibe los 'initial settings' del editor (stretch canvas_items/expand y driver.windows=d3d12): solo se aplican a proyectos creados por el Project Manager o a un project.godot VACIO. Sin escribirlo, el driver queda en vulkan. Tampoco se fijan config_version, config/features, main_scene, tamano de ventana de prueba ni un user dir estable (user:// depende de config/name, que es provisional).

- **Evidencia:** editor/editor_node.cpp:8340-8353 (get_initial_settings: 'also applies to empty project.godot files'); ProjectSettings.xml: rendering/rendering_device/driver.windows default "vulkan" y nota 'Starting with Godot 4.6, new projects are configured by default to use d3d12'; core/config/project_settings.h:161 CONFIG_VERSION = 5; editor/project_manager/project_dialog.cpp:583 feature "Forward Plus".
- **Arreglo:** Usar el bloque completo de additions. Nota: solver_iterations=16, max_physics_steps_per_frame=8 y default_gravity=980 ya son los valores por defecto (el editor los quitara del archivo al guardar; no es un error).

### [minor] 4.2 clumsy + Fase 2 prueba manual

'clumsy 0.3 (zip de GitHub)' es ambiguo: hay 6 zips (win32/win64 x a/b/c). '100 ms, 3 %' no dice si es ida o ida y vuelta, ni el filtro ni el puerto. En loopback clumsy solo ve paquetes 'outbound' y retrasa cada sentido.

- **Evidencia:** Release 0.3: clumsy-0.3-win64-a.zip (536,789 bytes), -b, -c; notas: 'provide 3 binaries each uses different WinDivert signs' (issue #84). Manual: 'Loopback inbound packets can't be captured or reinjected' y, con filtro 'outbound' y lag 500 ms, ping a localhost = 1000 ms. etc/config.txt: 'localhost ipv4 udp: udp and outbound and loopback'. Parametros CLI en el codigo: main.c 'filter', lag.c 'lag-time', drop.c 'drop-chance'. winget: Jagt.Clumsy 0.3 (consultado en esta maquina).
- **Arreglo:** Texto: 'clumsy 0.3 win64 variante a: https://github.com/jagt/clumsy/releases/download/0.3/clumsy-0.3-win64-a.zip -> .tools\clumsy\ (si el driver no carga, probar -b y -c); alternativa: winget install --id Jagt.Clumsy -e'. Prueba: filtro 'udp and outbound and loopback and (udp.DstPort == 24565 or udp.SrcPort == 24565)', Lag 50 ms (aprox. 100 ms ida y vuelta), Drop 3 %. Entregar tools\clumsy_100ms.cmd (additions) para que Erick lo abra con 'Ejecutar como administrador'. Para que el agente pueda probar latencia sin Erick: simulador opcional en NetManager (--net-lag=50 --net-loss=3) que retrase/descarte los paquetes de estado antes de enviarlos.

### [minor] 4.2 jsfxr + 5.2 tools/

'jsfxr (npm, en tools/)' crea node_modules dentro de una carpeta que Godot escanea; ademas tools\ y .tools\ tienen nombres casi iguales con politicas opuestas (una versionada y visible, otra ignorada).

- **Evidencia:** Registro npm: jsfxr 1.4.1 con bin 'sfxr-to-wav'; Node 24.4.1 y npm 11.4.2 ya instalados en esta maquina. editor_file_system.cpp:3502 (.gdignore hace que se salte la carpeta).
- **Arreglo:** Crear tools\.gdignore (archivo vacio) en Fase 0: Godot ignora tools\ entera. jsfxr en tools\sfx\: npm install --prefix C:\Users\erick\Documents\stick-brawl\tools\sfx --save-exact jsfxr@1.4.1; versionar package.json y package-lock.json; node_modules/ en .gitignore. Opcional: renombrar tools\ a dev\ para no confundirla con .tools\.

### [minor] 4.2 Higgsfield + hallazgo 3.8

'--scope user' registra el MCP para todos los proyectos de Erick, lo que contradice 'no se toca nada global' de 4.1. Ademas 'exige suscripcion de pago' no lo pude confirmar: la unica fuente que encontre es de terceros, confirma URL y comando, pero habla de un tier gratis de 150 creditos/mes.

- **Evidencia:** https://techsy.io/en/blog/higgsfield-mcp-claude-code (terceros, datos de mayo 2026). No encontre documentacion oficial de Higgsfield en esta pasada.
- **Arreglo:** Comando: claude mcp add --transport http --scope local higgsfield https://mcp.higgsfield.ai/mcp (ejecutado desde la carpeta del proyecto). Texto: 'comprobar plan y creditos en higgsfield.ai/pricing antes de generar; puede bastar el tier gratis'.

### [minor] 4.2 GodotSteam / EOSG

No se indica el origen. Segun la investigacion de multiplayer, el repo de GitHub de GodotSteam fue archivado el 2026-10-05 y la 4.23.1 solo esta en Codeberg. Ambos son GDExtension, con el mismo requisito de import que Rapier.

- **Evidencia:** Investigacion area multiplayer (no re-verificado por mi): GodotSteam 4.23 del 2026-10-05 con builds para 4.7.2; 4.23.1 en https://codeberg.org/godotsteam/godotsteam; EOSG 2.3.1 del 2026-09-15 con arreglo de carga en 4.7.
- **Arreglo:** Texto: 'GodotSteam GDExtension 4.23.1 desde https://codeberg.org/godotsteam/godotsteam (releases) o AssetLib "GodotSteam GDExtension 4.4+"; EOSG 2.3.1 desde https://github.com/3ddelano/epic-online-services-godot/releases. Tras copiar addons/: tools\import.ps1 y comprobar en el log que la extension carga'.

### [minor] Fase 0 (git)

.gitignore y .gitattributes incompletos; 'git init (rama main)' depende de init.defaultBranch, que en esta maquina esta vacio (crearia master); no se decide Git LFS; .tools\ queda ignorado sin forma de reconstruirlo.

- **Evidencia:** git 2.50.1.windows.1, init.defaultBranch vacio, git-lfs 3.7.0 instalado, user.name y user.email definidos (comprobado). Godot genera exactamente '.godot/' + '/android/' y '* text=auto eol=lf' (editor/version_control/editor_vcs_interface.cpp:384-401); la doc 4.7 de version control anade '*.translation' y pide decidir LFS antes del primer commit de binarios.
- **Arreglo:** git -C <P> init -b main; archivos de additions; decision escrita en VERSIONS.md: 'Sin Git LFS en v1 (arte por codigo, binarios < 15 MB); revisar antes de la Fase 10'; tools\bootstrap.ps1 que reconstruye .tools\ desde las URLs de VERSIONS.md verificando SHA-512 (Godot) y el SHA-256 anotado en la primera descarga (resto).

### [minor] Fase 0 (convenciones PowerShell 5.1 / Git Bash)

El plan no fija convenciones para el shell real (Windows PowerShell 5.1): (a) un .ps1 sin BOM se lee como ANSI y rompe tildes y enies; (b) 2>&1 sobre un exe convierte stderr en ErrorRecord y con $ErrorActionPreference='Stop' aborta en la primera linea de error de Godot; (c) && y || no existen; (d) curl es alias de Invoke-WebRequest, lentisimo con barra de progreso (zip de 56 MB); (e) Start-Process -PassThru devuelve ExitCode vacio si no se toca .Handle; (f) los dos exe llevan Mark-of-the-Web (Zone.Identifier): lanzados por ShellExecute o doble clic pueden mostrar un aviso que bloquea una corrida desatendida.

- **Evidencia:** Comprobado aqui: PS 5.1.22621.6133; Get-Item -Stream Zone.Identifier devuelve MOTW=True en ambos exe; firma Authenticode Valid, firmante CN=Prehensile Tales B.V. Notas de la propia herramienta PowerShell sobre 2>&1 y && en 5.1.
- **Arreglo:** Reglas en CLAUDE.md: scripts .ps1 solo ASCII; nunca 2>&1 con Godot (usar --log-file y -RedirectStandardOutput/-RedirectStandardError de Start-Process, que ademas usa CreateProcess y evita el aviso de MOTW); descargas con curl.exe -fL --retry 3 -o; encadenar con ';' e 'if ($LASTEXITCODE -ne 0)'. Opcional (lo decide Erick): Unblock-File sobre los dos exe. En Git Bash: rutas C:/..., y 'timeout 300 "$G" ...' (exit 124 = timeout).

### [minor] 5.8 fila Captura

'DebugHarness guarda PNG y yo lo leo' no fija ruta, momento ni tamano; una sola captura no muestra el movimiento del ragdoll; y user:// cambia si cambia el nombre del proyecto.

- **Evidencia:** Doc 4.7 viewports: 'await RenderingServer.frame_post_draw' antes de leer la textura. Doc data_paths: user:// en Windows = %APPDATA%\Godot\app_userdata\[project_name]. display_server_headless.h:60 get_name() = "headless". Doc CLI: --write-movie fuerza --fixed-fps (60 si no se indica, main.cpp:1965) y admite --quit-after para el numero de frames.
- **Arreglo:** Guardar en ruta absoluta <P>/.out/shots/<escenario>_<\tick>.png (res:// es escribible al correr desde el proyecto; la ruta absoluta evita depender de user://). Argumento --shot-ticks=60,120,240 para una tira de 3 a 6 PNG. Corrida: sin --headless, --resolution 1280x720 --position 40,40 --fixed-fps 120. Alternativa sin codigo: --write-movie <P>/.out/movie/f.png --fixed-fps 30 --quit-after 90 --disable-vsync (PNG numerados + .wav). Harness minimo en additions.

### [minor] Fase 0 + seccion 7 (como juega Erick; editor abierto)

Erick debe probar cada build, pero el plan no dice como lanza el juego o el editor (el exe ya no esta en la raiz). Ademas un --headless --import mientras su editor esta abierto son dos editores escribiendo .godot\ a la vez.

- **Evidencia:** Sin --path ni project.godot junto al exe, doble clic en .tools\godot\Godot_v4.7.2-stable_win64.exe abre el Project Manager (doc CLI: --path <directory> debe contener project.godot).
- **Arreglo:** Crear en la raiz (CRLF): play.cmd = "%~dp0.tools\godot\Godot_v4.7.2-stable_win64.exe" --path "%~dp0." ; edit.cmd = igual + --editor ; host.cmd = igual + -- --host ; join.cmd = igual + -- --join=127.0.0.1. tools\import.ps1 aborta con mensaje claro si detecta un editor del proyecto abierto: Get-CimInstance Win32_Process -Filter "Name LIKE 'Godot%'" | Where-Object { $_.CommandLine -match '--editor' }.

## Bloques propuestos

### 4.1 Tabla corregida (URL exacta, bytes, estructura, destino)

| Herramienta | Tag | URL | Zip (bytes) | Contenido | Destino |
|---|---|---|---|---|---|
| Godot 4.7.2-stable win64 | 4.7.2-stable (2026-08-18) | https://github.com/godotengine/godot-builds/releases/download/4.7.2-stable/Godot_v4.7.2-stable_win64.exe.zip | 86,013,866 | Godot_v4.7.2-stable_win64.exe (180,858,888) + Godot_v4.7.2-stable_win64_console.exe (198,152). Ya extraidos. | .tools\godot\ (los dos juntos y sin renombrar) |
| GUT | v9.7.1 (2026-07-10, rama godot_4_7) | https://github.com/bitwes/Gut/archive/refs/tags/v9.7.1.zip (no hay asset de release) | 1,118,303 (2.5 MB descomprimido, 265 archivos) | solo Gut-9.7.1/addons/gut/ | addons\gut\ (versionado) |
| GDScript-formatter | 0.27.0 (tag sin 'v', 2026-09-25) | https://github.com/GDQuest/GDScript-formatter/releases/download/0.27.0/gdscript-formatter-0.27.0-windows-x86_64.exe.zip | 901,976 | un archivo: gdscript-formatter-0.27.0-windows-x86_64.exe (2,582,528) | .tools\gdscript-formatter\gdscript-formatter.exe (renombrado) |
| Rapier 2D (Fase 1) | v0.36.0 (2026-10-02) | https://github.com/appsinacup/godot-rapier-physics/releases/download/v0.36.0/godot-rapier-2d-single.zip | 55,781,083 (166 MB descomprimido) | godot-rapier-2d-single/addons/godot-rapier2d/ con godot-rapier2d.gdextension (compatibility_minimum = 4.7), plugin.info.cfg y bin\ con 13 binarios; Windows x64 = bin/libgodot_rapier.windows.x86_64-pc-windows-msvc.dll (11,517,952) | addons\godot-rapier2d\ |

SHA-512 oficial del zip de Godot (SHA512-SUMS.txt del release): 83decd58fdf67b9d657958a1ae6bf1929c20785315a81effe245874cdc57acb709bf868e00778a96984338c1b29dafdb453c6847747694621c6ecf5da2259993
Los demas: anotar en VERSIONS.md el SHA-256 de la primera descarga (Get-FileHash -Algorithm SHA256). El zip 'archive' de GitHub no garantiza bytes estables: fijar GUT por tag y por version="9.7.1" en addons\gut\plugin.cfg.

### Fase 0: comandos PowerShell 5.1 exactos (renombrar, mover, git, GUT, formatter)

$ErrorActionPreference = 'Stop'
$old = 'C:\Users\erick\Documents\Nueva carpeta'
$P   = 'C:\Users\erick\Documents\stick-brawl'
if (Get-Process -Name 'Godot*' -ErrorAction SilentlyContinue) { throw 'Cierra Godot antes de renombrar' }
if (Test-Path -LiteralPath $P) { throw "Ya existe $P" }
Rename-Item -LiteralPath $old -NewName 'stick-brawl'
New-Item -ItemType Directory -Force -Path "$P\.tools\godot", "$P\.tools\gdscript-formatter", "$P\addons", "$P\tools", "$P\.out" | Out-Null
Move-Item -LiteralPath "$P\Godot_v4.7.2-stable_win64.exe", "$P\Godot_v4.7.2-stable_win64_console.exe" -Destination "$P\.tools\godot"
New-Item -ItemType File -Path "$P\tools\.gdignore" | Out-Null
$G = "$P\.tools\godot\Godot_v4.7.2-stable_win64_console.exe"
& $G --version                      # esperado: 4.7.2.stable.official.ed1daf0bf
git -C $P init -b main
git -C $P config core.autocrlf input

$tmp = Join-Path $env:TEMP 'stick-brawl-setup'; New-Item -ItemType Directory -Force -Path $tmp | Out-Null
curl.exe -fL --retry 3 -o "$tmp\gut.zip" 'https://github.com/bitwes/Gut/archive/refs/tags/v9.7.1.zip'
Expand-Archive -LiteralPath "$tmp\gut.zip" -DestinationPath "$tmp\gut" -Force
Copy-Item -LiteralPath "$tmp\gut\Gut-9.7.1\addons\gut" -Destination "$P\addons\gut" -Recurse
Select-String -LiteralPath "$P\addons\gut\plugin.cfg" -SimpleMatch -Pattern 'version="9.7.1"' -Quiet    # True

curl.exe -fL --retry 3 -o "$tmp\gdfmt.zip" 'https://github.com/GDQuest/GDScript-formatter/releases/download/0.27.0/gdscript-formatter-0.27.0-windows-x86_64.exe.zip'
Expand-Archive -LiteralPath "$tmp\gdfmt.zip" -DestinationPath "$P\.tools\gdscript-formatter" -Force
Rename-Item -LiteralPath "$P\.tools\gdscript-formatter\gdscript-formatter-0.27.0-windows-x86_64.exe" -NewName 'gdscript-formatter.exe'
Get-FileHash -Algorithm SHA256 "$tmp\gut.zip", "$tmp\gdfmt.zip" | Format-List     # copiar a VERSIONS.md

# Uso del formatter (verificado en el README 0.27.0):
$F = "$P\.tools\gdscript-formatter\gdscript-formatter.exe"
& $F --check "$P\src" "$P\tests"; $LASTEXITCODE     # 1 = hay archivos por formatear (no escribe)
& $F "$P\src" "$P\tests"                             # formatea en sitio (commit antes)
& $F lint "$P\src\autoload\debug_harness.gd"         # lint; reglas: & $F lint --list-rules ; excluir: -x addons
# Despues de formatear: tools\import.ps1 para validar con el compilador de Godot.

### project.godot escrito a mano para 4.7.2 (bloque completo)

; Engine configuration file.
; It's best edited using the editor UI and not directly,
; since the parameters that go here are not all obvious.
;
; Format:
;   [section] ; section goes between []
;   param=value ; assign values to parameters

config_version=5

[application]

config/name="Stick Brawl"
config/version="0.0.1"
config/use_custom_user_dir=true
config/custom_user_dir_name="stick-brawl"
run/main_scene="res://src/game/boot.tscn"
config/features=PackedStringArray("4.7", "Forward Plus")

[autoload]

DebugHarness="*res://src/autoload/debug_harness.gd"

[debug]

gdscript/warnings/untyped_declaration=2
gdscript/warnings/unsafe_property_access=2
gdscript/warnings/unsafe_method_access=2
gdscript/warnings/unsafe_call_argument=2

[display]

window/size/viewport_width=1920
window/size/viewport_height=1080
window/size/window_width_override=1280
window/size/window_height_override=720
window/stretch/mode="canvas_items"
window/stretch/aspect="expand"

[layer_names]

2d_physics/layer_1="world"
2d_physics/layer_2="body_p1"
2d_physics/layer_3="body_p2"
2d_physics/layer_4="body_p3"
2d_physics/layer_5="body_p4"
2d_physics/layer_6="weapons_loose"
2d_physics/layer_7="projectiles"
2d_physics/layer_8="hitbox"
2d_physics/layer_9="hurtbox"
2d_physics/layer_10="pickup_zones"
2d_physics/layer_11="hazards"
2d_physics/layer_12="blast_zones"

[physics]

common/physics_ticks_per_second=120

[rendering]

renderer/rendering_method="forward_plus"
rendering_device/driver.windows="d3d12"
viewport/hdr_2d=true

Notas:
- Claves comprobadas en doc/classes/ProjectSettings.xml de 4.7.2-stable. Valores por defecto que NO hace falta escribir: physics/common/max_physics_steps_per_frame=8, physics/2d/default_gravity=980.0, physics/2d/solver/solver_iterations=16, physics/common/physics_interpolation=false, debug/gdscript/warnings/unsafe_cast=0. Si se cambian, las claves son [physics] common/max_physics_steps_per_frame, 2d/default_gravity, 2d/solver/solver_iterations.
- Variante B del spike: anadir en [physics] la linea 2d/physics_engine="Rapier2D".
- Plugin GUT (solo si Erick quiere el panel en el editor; la CLI no lo necesita): [editor_plugins] enabled=PackedStringArray("res://addons/gut/plugin.cfg").
- Con custom_user_dir, user:// = %APPDATA%\stick-brawl\ y no cambia al renombrar el juego.
- El editor reescribe el archivo y borra comentarios y claves iguales al default: no documentar nada dentro de project.godot.
- Si D3D12 diera problemas en el portatil hibrido: anadir --rendering-driver vulkan a la corrida y decidir despues.

### .gitignore, .gitattributes, .editorconfig, .gutconfig.json

### .gitignore
# Godot 4
.godot/
/android/
*.translation
# herramientas locales y salidas del agente
.tools/
.out/
/build/
*.tmp
# generador de SFX (Fase 10)
node_modules/
# Claude Code
.claude/settings.local.json
# NO ignorar: *.uid, *.import, export_presets.cfg, .gutconfig.json, .editorconfig

### .gitattributes
* text=auto eol=lf
*.cmd text eol=crlf
*.bat text eol=crlf
*.png binary
*.jpg binary
*.webp binary
*.svg text eol=lf
*.wav binary
*.ogg binary
*.mp3 binary
*.ttf binary
*.otf binary
*.dll binary

### .editorconfig (lo lee GDScript-formatter)
root = true

[*]
charset = utf-8
end_of_line = lf
insert_final_newline = true
trim_trailing_whitespace = true

[*.gd]
indent_style = tab
max_line_length = 100

### .gutconfig.json (claves comprobadas en addons/gut/gut_config.gd de v9.7.1)
{
  "dirs": ["res://tests/"],
  "include_subdirs": true,
  "prefix": "test_",
  "suffix": ".gd",
  "should_exit": true,
  "log_level": 1,
  "disable_colors": true,
  "double_strategy": "SCRIPT_ONLY",
  "failure_error_types": ["engine", "gut", "push_error"]
}
(failure_error_types es el default de GUT 9.7.1: un push_error o error de motor durante un test lo hace fallar.)

### tools\_godot.ps1 + import.ps1 + run_tests.ps1 + run_scene.ps1 (PS 5.1, solo ASCII)

# ---------- tools\_godot.ps1 (dot-source) ----------
$ErrorActionPreference = 'Stop'
$P   = Split-Path -Parent $PSScriptRoot
$G   = Join-Path $P '.tools\godot\Godot_v4.7.2-stable_win64_console.exe'
$Out = Join-Path $P '.out'
$ErrRx = '^(SCRIPT ERROR|SHADER ERROR|UNKNOWN ERROR|ERROR):', 'CrashHandlerException', 'Debugger Break'

function Start-Godot([string]$Name, [string[]]$GodotArgs) {
    $logDir = Join-Path $Out 'logs'
    New-Item -ItemType Directory -Force -Path $logDir, (Join-Path $Out 'shots'), (Join-Path $Out 'dumps') | Out-Null
    $log = Join-Path $logDir "$Name.log"
    Remove-Item -LiteralPath $log -ErrorAction SilentlyContinue
    $line = (@('--path', $P, '--log-file', $log) + $GodotArgs | ForEach-Object { if ("$_" -match '\s') { '"' + $_ + '"' } else { "$_" } }) -join ' '
    $proc = Start-Process -FilePath $G -ArgumentList $line -PassThru -NoNewWindow -RedirectStandardOutput (Join-Path $logDir "$Name.out.txt") -RedirectStandardError (Join-Path $logDir "$Name.err.txt")
    $null = $proc.Handle          # sin esto ExitCode queda vacio en PS 5.1
    [pscustomobject]@{ Name = $Name; Proc = $proc; Log = $log }
}

function Complete-Godot($Run, [int]$TimeoutSec = 120, [string]$Sentinel = '') {
    $timedOut = -not $Run.Proc.WaitForExit($TimeoutSec * 1000)
    if ($timedOut) { cmd /c "taskkill /PID $($Run.Proc.Id) /T /F >nul 2>&1" }
    $code = if ($timedOut) { -1 } else { $Run.Proc.ExitCode }
    $hasLog = Test-Path -LiteralPath $Run.Log
    $errs = @(); $sentOk = ($Sentinel -eq '')
    if ($hasLog) {
        $errs = @(Select-String -LiteralPath $Run.Log -Pattern $ErrRx | ForEach-Object { $_.Line })
        if (-not $sentOk) { $sentOk = [bool](Select-String -LiteralPath $Run.Log -SimpleMatch -Pattern $Sentinel -Quiet) }
    }
    $ok = (-not $timedOut) -and ($code -eq 0) -and $hasLog -and ($errs.Count -eq 0) -and $sentOk
    [pscustomobject]@{ Name = $Run.Name; Ok = $ok; ExitCode = $code; TimedOut = $timedOut; SentinelOk = $sentOk; Log = $Run.Log; Errors = $errs }
}

function Invoke-Godot([string]$Name, [string[]]$GodotArgs, [int]$TimeoutSec = 120, [string]$Sentinel = '') {
    Complete-Godot (Start-Godot $Name $GodotArgs) $TimeoutSec $Sentinel
}

# ---------- tools\import.ps1 ----------
. "$PSScriptRoot\_godot.ps1"
$r = Invoke-Godot 'import' @('--headless', '--import') 300
$r | Format-List Ok, ExitCode, TimedOut, Log; $r.Errors
if (-not $r.Ok) { exit 1 }

# ---------- tools\run_tests.ps1 ----------
. "$PSScriptRoot\_godot.ps1"
$xml = (Join-Path $Out 'gut.xml') -replace '\\', '/'
Remove-Item -LiteralPath $xml -ErrorAction SilentlyContinue
$r = Invoke-Godot 'tests' @('--headless', '--fixed-fps', '120', '-s', 'addons/gut/gut_cmdln.gd', '-gdir=res://tests', '-ginclude_subdirs', '-gexit', '-gdisable_colors', "-gjunit_xml_file=$xml") 300
$tests = 0; $fail = -1
if (Test-Path -LiteralPath $xml) { [xml]$x = Get-Content -LiteralPath $xml -Raw; $tests = [int]$x.testsuites.tests; $fail = [int]$x.testsuites.failures }
$fatal = @(Select-String -LiteralPath $r.Log -Pattern 'have not been imported', 'Parse Error' -ErrorAction SilentlyContinue)
"tests=$tests failures=$fail exit=$($r.ExitCode) timedOut=$($r.TimedOut) log=$($r.Log)"
if ($r.TimedOut -or $r.ExitCode -ne 0 -or $tests -lt 1 -or $fail -ne 0 -or $fatal.Count -gt 0) { $fatal | ForEach-Object { $_.Line }; exit 1 }
# (en tests el veredicto es el de GUT; los 'ERROR:' provocados a proposito por un test no cuentan)

# ---------- tools\run_scene.ps1 -Scenario stand -Seconds 10 [-Visual] ----------
param([Parameter(Mandatory)][string]$Scenario, [double]$Seconds = 5, [switch]$Visual, [string]$Scene = 'res://src/game/scenario_runner.tscn')
. "$PSScriptRoot\_godot.ps1"
$ticks = [int]($Seconds * 120)
$o = $Out -replace '\\', '/'
$a = @('--scene', $Scene, '--fixed-fps', '120', '--quit-after', ($ticks + 600))
if ($Visual) { $a += @('--resolution', '1280x720', '--position', '40,40') } else { $a = @('--headless') + $a }
$a += @('--', "--scenario=$Scenario", "--ticks=$ticks", "--out=$o/dumps/$Scenario.json")
if ($Visual) { $a += "--shot=$o/shots/$Scenario.png" }
$r = Invoke-Godot "scene_$Scenario" $a ([int]($Seconds * 4 + 60)) 'HARNESS_DONE ok'
$r | Format-List Ok, ExitCode, TimedOut, SentinelOk, Log; $r.Errors
if (-not $r.Ok) { exit 1 }

Notas: (1) el param() de run_scene.ps1 debe ser la primera sentencia del archivo. (2) Matar el wrapper _console mata tambien al Godot hijo (job con KILL_ON_JOB_CLOSE), y /T lo refuerza. (3) No ejecutado: validar en Fase 0.

### 5.8 Tabla corregida (lo que el agente ejecuta de verdad)

Carpeta de salida unica: C:\Users\erick\Documents\stick-brawl\.out\ (logs\, shots\, dumps\, gut.xml). Ignorada por git y por Godot (empieza por punto).

| Comprobacion | Comando (PowerShell, desde cualquier cwd) | Timeout | Verde cuando |
|---|---|---|---|
| Importar y validar. OBLIGATORIO tras crear/mover/borrar archivos, tras copiar un addon y antes de tests o escenas en un clon nuevo | & 'C:\Users\erick\Documents\stick-brawl\tools\import.ps1' | 300 s | exit 0, log sin lineas de error (menos allowlist) |
| Tests | & '...\tools\run_tests.ps1' | 300 s | exit 0, gut.xml con tests>=1 y failures=0 |
| Escena determinista N s | & '...\tools\run_scene.ps1' -Scenario <nombre> -Seconds 10 | 4xN+60 s | exit 0, sin errores, 'HARNESS_DONE ok' |
| Captura | & '...\tools\run_scene.ps1' -Scenario <nombre> -Seconds 3 -Visual  -> PNG en .out\shots\ que se lee con Read | 4xN+60 s | idem + PNG existe |
| Par de red (tiempo real) | & '...\tools\run_net_pair.ps1' -Scenario <nombre> | 90 s | los dos procesos exit 0 + 'HARNESS_DONE ok' + comparacion de JSON |

Comandos crudos equivalentes (referencia):
  import:  <G> --headless --path <P> --log-file <P>\.out\logs\import.log --import
  tests:   <G> --headless --path <P> --log-file <P>\.out\logs\tests.log --fixed-fps 120 -s addons/gut/gut_cmdln.gd -gdir=res://tests -ginclude_subdirs -gexit -gdisable_colors -gjunit_xml_file=<P>/.out/gut.xml
  escena:  <G> --headless --path <P> --log-file <P>\.out\logs\scene_x.log --scene res://src/game/scenario_runner.tscn --fixed-fps 120 --quit-after <ticks+600> -- --scenario=x --ticks=<ticks> --out=<P>/.out/dumps/x.json
  captura: igual sin --headless, con --resolution 1280x720 --position 40,40 y -- ... --shot=<P>/.out/shots/x.png
  red:     <G> --headless --path <P> --log-file <...>\net_host.log --max-fps 120 --scene res://src/game/net_test.tscn -- --host --port=24565 --bind=127.0.0.1 --scenario=x --out=<...>/host.json
           <G> --headless --path <P> --log-file <...>\net_client.log --max-fps 120 --scene res://src/game/net_test.tscn -- --join=127.0.0.1 --port=24565 --scenario=x --out=<...>/client.json

Reglas:
- --fixed-fps solo en corridas de UN proceso (desactiva el tiempo real). El par de red corre en tiempo real y nunca con --fixed-fps ni --quit-after.
- --quit-after cuenta iteraciones del bucle, no ticks de fisica: es red de seguridad; quien termina la corrida es el harness.
- Nunca -d/--debug en corridas desatendidas (un error abre el prompt 'debug>' que lee stdin).
- Nunca 2>&1 sobre Godot en PowerShell 5.1; la salida va a --log-file y a .out\logs\<nombre>.out.txt / .err.txt.
- Argumentos de usuario: todo lo que va despues de '--' se lee con OS.get_cmdline_user_args() (PackedStringArray); formato --clave=valor.
- Veredicto = sin timeout AND exit 0 AND log existe AND ninguna linea ^(SCRIPT ERROR|SHADER ERROR|ERROR): ni CrashHandlerException AND centinela presente.

### debug_harness.gd minimo (logger de errores, argumentos, captura, cierre con centinela)

# res://src/autoload/debug_harness.gd  (autoload DebugHarness). No ejecutado: validar en Fase 0.
extends Node


class ErrorCounter:
	extends Logger

	var _mutex: Mutex = Mutex.new()
	var _count: int = 0

	# Firma de 4.7.2 (doc/classes/Logger.xml). Puede llamarse desde otros hilos: no tocar nodos aqui.
	func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String,
			_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == Logger.ERROR_TYPE_WARNING:
			return
		_mutex.lock()
		_count += 1
		_mutex.unlock()

	func _log_message(_message: String, _error: bool) -> void:
		pass

	func get_count() -> int:
		_mutex.lock()
		var c: int = _count
		_mutex.unlock()
		return c


var args: Dictionary[String, String] = {}
var _errors: ErrorCounter = ErrorCounter.new()


func _enter_tree() -> void:
	if not OS.is_debug_build():
		return
	OS.add_logger(_errors)
	for raw: String in OS.get_cmdline_user_args():
		var kv: PackedStringArray = raw.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"


func capture_png(abs_path: String) -> Error:
	if DisplayServer.get_name() == "headless":
		return ERR_UNAVAILABLE
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		return ERR_CANT_CREATE
	DirAccess.make_dir_recursive_absolute(abs_path.get_base_dir())
	return img.save_png(abs_path)


func finish(result: Dictionary) -> void:
	var engine_errors: int = _errors.get_count()
	result["engine_errors"] = engine_errors
	var ok: bool = engine_errors == 0 and bool(result.get("ok", true))
	if args.has("out"):
		var out_path: String = args["out"]
		DirAccess.make_dir_recursive_absolute(out_path.get_base_dir())
		var f: FileAccess = FileAccess.open(out_path, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(result, "  "))
			f.close()
	print("HARNESS_DONE ", "ok" if ok else "fail")
	get_tree().quit(0 if ok else 1)

Uso desde un escenario: 'await DebugHarness.capture_png(DebugHarness.args["shot"])' y al final 'DebugHarness.finish({"ok": true, ...})'. Falta anadir: watchdog por ticks (--ticks + 600 -> finish({"ok": false, "reason": "watchdog"})), linea 'PHYSICS_ENGINE ...' al arrancar, y --shot-ticks=60,120,240 para tiras de capturas.

### Fase 0: 'Hecho cuando' ampliado (experimento de deteccion, con controles negativos)

| # | Caso | Como | Resultado que debe dar el wrapper |
|---|---|---|---|
| 1 | Proyecto vacio importa | tools\import.ps1 | Ok=True. Guardar el log como baseline; si trae lineas ERROR benignas, copiarlas a tools\log_allowlist.txt |
| 2 | Test trivial | tests\unit\test_smoke.gd (extends GutTest; func test_ok() -> void: assert_true(true)) | tests=1 failures=0 exit 0 |
| 3 | Test que falla | assert_true(false) temporal | exit 1, failures=1 |
| 4 | GUT sin import | borrar .godot\ y lanzar run_tests.ps1 sin import | debe salir ROJO (tests=0 / 'have not been imported'), no verde |
| 5 | Error de parseo | script temporal con sintaxis rota usado por la escena | detecta 'SCRIPT ERROR: Parse Error' |
| 6 | Error de runtime | llamada a metodo inexistente en _ready | detecta 'SCRIPT ERROR:'; anotar el exit code real en CLAUDE.md |
| 7 | Cuelgue | escenario que nunca llama finish() | watchdog -> 'HARNESS_DONE fail'; con el watchdog desactivado, TimedOut=True y no queda ningun Godot vivo (Get-Process Godot*) |
| 8 | Dialogo modal | quitar --scene y main_scene | el wrapper corta por timeout (confirma el MessageBox de OS::alert) |
| 9 | Captura | run_scene.ps1 -Visual | PNG 1280x720 no negro en .out\shots\, leido con Read |
| 10 | .uid | crear un .gd nuevo y lanzar import.ps1 | aparece el .gd.uid en git status |
| 11 | Tiempo | medir pared de run_scene -Seconds 10 en headless | anotar cuanto tarda (deberia ser mucho menos de 10 s con --fixed-fps) |

Entregables extra de Fase 0 que faltan en el borrador: tools\.gdignore, .editorconfig, .gutconfig.json, .claude\settings.json (allow para los scripts de tools\ y git), tools\bootstrap.ps1 (reconstruye .tools\), tools\log_allowlist.txt, play.cmd / edit.cmd / host.cmd / join.cmd, src\game\boot.tscn (main scene) y src\game\scenario_runner.tscn.

### 4.2 Tabla corregida (instalacion exacta de las herramientas tardias)

| Herramienta | Fase | Via exacta | Notas |
|---|---|---|---|
| clumsy 0.3 | 2 | https://github.com/jagt/clumsy/releases/download/0.3/clumsy-0.3-win64-a.zip (536,789 bytes) -> .tools\clumsy\ ; o: winget install --id Jagt.Clumsy -e | Necesita admin (UAC): lo abre Erick. Variantes a/b/c = misma app con distinta firma del driver WinDivert; si 'a' no carga, probar b y c. En loopback solo existe trafico 'outbound' y se retrasa cada sentido: Lag 50 ms = ~100 ms ida y vuelta. Cerrarlo al acabar. |
| Tailscale | 4+ | winget install --id Tailscale.Tailscale -e (catalogo winget hoy: 1.102.4; pide UAC; lo ejecuta Erick) | Erick y su amigo en la misma tailnet; IP del host: tailscale ip -4 (100.x.y.z); en el juego 'Unirse por IP'. Aceptar el dialogo del firewall de Windows para Godot la primera vez que hostea. |
| jsfxr 1.4.1 | 10 | npm install --prefix C:\Users\erick\Documents\stick-brawl\tools\sfx --save-exact jsfxr@1.4.1 | Node 24.4.1 / npm 11.4.2 ya instalados. tools\ lleva .gdignore; node_modules/ en .gitignore; versionar package.json, package-lock.json y gen_sfx.mjs. API: sfxr.toWave(...); CLI: sfxr-to-wav. Tras generar WAV en assets\sfx\: tools\import.ps1. |
| Packs Kenney CC0 | 10 | descarga manual de kenney.nl | Copiar solo los archivos usados a assets\; despues tools\import.ps1 y commit de los .import. |
| Higgsfield MCP | 10 | claude mcp add --transport http --scope local higgsfield https://mcp.higgsfield.ai/mcp (desde la carpeta del proyecto) | URL y comando vistos solo en fuente de terceros; plan/creditos sin confirmar (puede haber tier gratis). OAuth en navegador: lo hace Erick. |
| Export templates 4.7.2 | 11 | Editor > Manage Export Templates > marcar solo Windows > instalar | El tpz completo pesa 1,281,349,702 bytes; no hace falta. Export por CLI: <G> --headless --path <P> --export-release "Windows Desktop" build\windows\stick-brawl.exe (requiere export_presets.cfg y crear build\windows\ antes; la ruta es relativa al proyecto). Excluir del export: addons/gut/*, tests/*. |
| GodotSteam 4.23.1 o EOSG 2.3.1 | 11 | GodotSteam: https://codeberg.org/godotsteam/godotsteam (el repo de GitHub esta archivado) o AssetLib 'GodotSteam GDExtension 4.4+'. EOSG: https://github.com/3ddelano/epic-online-services-godot/releases | GDExtension: tools\import.ps1 tras copiar addons\ y comprobar en el log que carga. |

### tools\clumsy_100ms.cmd (clic derecho > Ejecutar como administrador)
@echo off
"%~dp0..\.tools\clumsy\clumsy.exe" --filter "udp and outbound and loopback and (udp.DstPort == 24565 or udp.SrcPort == 24565)" --lag on --lag-time 50 --drop on --drop-chance 3.0
(nombres de parametro tomados del codigo de clumsy: filter, lag, lag-time, drop, drop-chance; formato de valores sin probar)

### Fase 1: instalar Rapier 2D 0.36.0 y alternar A/B

$P = 'C:\Users\erick\Documents\stick-brawl'
$tmp = Join-Path $env:TEMP 'stick-brawl-setup'; New-Item -ItemType Directory -Force -Path $tmp | Out-Null
curl.exe -fL --retry 3 -o "$tmp\rapier2d-0.36.0.zip" 'https://github.com/appsinacup/godot-rapier-physics/releases/download/v0.36.0/godot-rapier-2d-single.zip'
(Get-Item -LiteralPath "$tmp\rapier2d-0.36.0.zip").Length          # 55781083
Get-FileHash -Algorithm SHA256 "$tmp\rapier2d-0.36.0.zip"           # anotar en VERSIONS.md
Expand-Archive -LiteralPath "$tmp\rapier2d-0.36.0.zip" -DestinationPath "$tmp\rapier" -Force
Copy-Item -LiteralPath "$tmp\rapier\godot-rapier-2d-single\addons\godot-rapier2d" -Destination "$P\addons\godot-rapier2d" -Recurse
# Solo Windows x64 (166 MB -> ~12 MB). Validar en el spike que la extension carga igual:
Get-ChildItem -LiteralPath "$P\addons\godot-rapier2d\bin" | Where-Object { $_.Name -ne 'libgodot_rapier.windows.x86_64-pc-windows-msvc.dll' } | Remove-Item -Recurse -Force
& "$P\tools\import.ps1"                                             # escribe .godot\extension_list.cfg

Activacion (no es un plugin de editor; no va en [editor_plugins]):
  project.godot -> [physics] -> 2d/physics_engine="Rapier2D"      (valor exacto registrado por la extension)
  Variante A = linea ausente (DEFAULT = GodotPhysics2D).

Protocolo A/B:
  1. tools\set_physics.ps1 -Engine Default  ; tools\import.ps1 ; tools\run_scene.ps1 -Scenario stand -Seconds 10 ; guardar .out\dumps\stand.json como stand_A.json
  2. tools\set_physics.ps1 -Engine Rapier2D ; tools\import.ps1 ; mismo escenario ; stand_B.json
  3. Cada dump incluye 'physics_engine' leido en runtime; si en B no figura Rapier, la corrida es invalida.
  4. Ajustes de solver: A usa physics/2d/solver/solver_iterations; B usa physics/rapier/solver/num_iterations, num_internal_pgs_iterations, num_internal_stabilization_iterations y length_unit_2d (default 100 px).
  5. Si gana A: borrar addons\godot-rapier2d\, quitar la linea y tools\import.ps1. Si gana B: commit del addon recortado y dejar la linea.

### Reglas para CLAUDE.md del proyecto (tooling)

- Godot = .tools\godot\Godot_v4.7.2-stable_win64_console.exe (los dos exe juntos, sin renombrar). Nunca invocarlo a mano: usar tools\import.ps1, run_tests.ps1, run_scene.ps1, run_net_pair.ps1.
- Tras crear, mover o borrar cualquier archivo del proyecto, o copiar un addon: tools\import.ps1 antes de tests o escenas. El import crea los .uid que falten: commitearlos. Mover/borrar .gd junto con su .gd.uid (git mv de los dos).
- Nunca -d/--debug, nunca 2>&1 sobre Godot, nunca Stop-Process -Name Godot* (solo taskkill /PID <pid> /T /F del proceso que lanzaste).
- No lanzar import si Erick tiene el editor abierto con el proyecto.
- Todo lo que el agente genera (logs, PNG, JSON, XML) va a .out\ con ruta absoluta. Nada en user:// ni en carpetas que Godot escanea.
- Un resultado es verde solo si: sin timeout, exit 0, log existe, sin lineas ^(SCRIPT ERROR|SHADER ERROR|ERROR):, y centinela 'HARNESS_DONE ok' (o gut.xml con tests>=1 y failures=0).
- GDScript: los warnings de nivel 1 no se ven por CLI; las reglas van a 2 (error) o a 0. Excepciones con @warning_ignore en la linea.
- Tests: tests\**\test_*.gd, extends GutTest, metodos test_*; fisica con await wait_physics_frames(n); nunca wait_seconds con tiempos reales largos (--fixed-fps 120).
- No escribir uid= ni unique_id= a mano en .tscn/.tres; no editar .godot\; no dejar comentarios en project.godot.
- Scripts .ps1 solo ASCII; .cmd con CRLF; descargas con curl.exe -fL; versiones y hashes en VERSIONS.md.
- --fixed-fps solo en corridas de un proceso; el par de red corre en tiempo real con --max-fps 120.
- Pruebas de red automaticas: --bind=127.0.0.1 y puerto 24565.

### Equivalentes en Git Bash (herramienta Bash del agente)

G='C:/Users/erick/Documents/stick-brawl/.tools/godot/Godot_v4.7.2-stable_win64_console.exe'
P='C:/Users/erick/Documents/stick-brawl'
mkdir -p "$P/.out/logs"
timeout 300 "$G" --headless --path "$P" --log-file "$P/.out/logs/import.log" --import > /dev/null 2>&1; echo "exit=$?"     # 124 = timeout
grep -nE '^(SCRIPT ERROR|SHADER ERROR|ERROR):|CrashHandlerException' "$P/.out/logs/import.log"; echo "grep=$?"          # 1 = limpio
timeout 300 "$G" --headless --path "$P" --log-file "$P/.out/logs/tests.log" --fixed-fps 120 -s addons/gut/gut_cmdln.gd -gdir=res://tests -ginclude_subdirs -gexit -gdisable_colors "-gjunit_xml_file=$P/.out/gut.xml" > /dev/null 2>&1; echo "exit=$?"

Notas: las variables tampoco persisten entre llamadas (definirlas en cada comando). Usar rutas C:/... ; comprobado en esta maquina que Git Bash no altera 'res://...' y convierte /c/Users/... a C:/Users/... al pasar argumentos. En Bash 2>&1 es seguro (el problema es solo de PowerShell 5.1).

## Comprobado y correcto

- Flags de la CLI existen en 4.7 y con ese significado (doc 4.7 command_line_tutorial + main/main.cpp de 4.7.2-stable): --headless, --import (implica --editor y --quit; espera al primer escaneo), --path, --log-file, --fixed-fps, --quit-after, --resolution <W>x<H>, --position <X>,<Y>, -s/--script, --scene, --write-movie, --max-fps, --disable-vsync; separador '--' o '++' y lectura con OS.get_cmdline_user_args().
- --log-file funciona tambien en modo editor, o sea con --import (main.cpp:2325-2326: si log_file no esta vacio se crea el logger aunque editor=true) y desactiva la rotacion.
- Hace falta --import antes de tests o escenas en un proyecto recien creado: genera .godot/ (cache de class_name, extension_list.cfg) y crea los .uid que falten (editor_file_system.cpp:1386); GUT lo exige explicitamente y main.cpp:4341 dice 'Make sure the project is imported first'.
- GUT: el tag v9.7.1 existe (2026-07-10, rama godot_4_7), plugin.cfg trae version="9.7.1"; los flags -gdir, -ginclude_subdirs, -gexit y -gjunit_xml_file existen (addons/gut/cli/gut_cli.gd:114-150); exit 0 si todo pasa y 1 si algo falla; en headless GUT sale siempre al terminar; la CLI no necesita el plugin activado.
- El comando de tests del borrador no lleva -d: correcto. Con -d un error de script abre el depurador local, que imprime 'debug>' y lee stdin (core/debugger/local_debugger.cpp:136-143).
- El tipado estricto del proyecto no rompe GUT: res://addons esta excluido por defecto de los warnings (directory_rules) y gut_loader.gd excluye ademas su carpeta y sus scripts dinamicos (dobles).
- GDScript-formatter 0.27.0 existe (2026-09-25) con asset gdscript-formatter-0.27.0-windows-x86_64.exe.zip; winget solo ofrece 0.25.0 y 0.20.1 (consultado en esta maquina), asi que el zip es la via correcta.
- Rapier v0.36.0 existe (2026-10-02), asset godot-rapier-2d-single.zip, carpeta addons/godot-rapier2d, compatibility_minimum = 4.7; se activa con physics/2d/physics_engine="Rapier2D".
- Motor en .tools\godot\: Godot ignora al escanear las carpetas que empiezan por punto (editor_file_system.cpp:1179 y 1475), no hace falta .gdignore; no hay problema por usar --path sobre el proyecto que contiene el exe (solo se rechaza el modo self-contained con el exe en la raiz del proyecto, main.cpp:3155); los dos exe deben quedar juntos y sin renombrar porque el wrapper _console busca el exe hermano por nombre.
- Matar el wrapper de consola mata tambien al Godot hijo: lo lanza dentro de un job con JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE y devuelve su exit code (platform/windows/console_wrapper_windows.cpp).
- Rutas: Documents NO esta redirigido a OneDrive (User Shell Folders\Personal = C:\Users\erick\Documents; OneDrive vive en C:\Users\erick\OneDrive); 'stick-brawl' no existe todavia; 'Nueva carpeta' contiene solo los 2 exe (180,858,888 + 198,152 bytes = 181 MB), con firma valida de Prehensile Tales B.V.; no hay ningun Godot en ejecucion; 134 GB libres.
- Claves de 5.1 existen con esos nombres en ProjectSettings 4.7.2: rendering/renderer/rendering_method, display/window/size/viewport_width|height, display/window/stretch/mode|aspect, rendering/viewport/hdr_2d, physics/common/physics_ticks_per_second, physics/common/max_physics_steps_per_frame, physics/2d/default_gravity, physics/2d/solver/solver_iterations, debug/gdscript/warnings/*, layer_names/2d_physics/layer_N; config_version=5.
- OS.add_logger(logger: Logger) existe en 4.7.2. Virtuales de Logger: _log_error(function: String, file: String, line: int, code: String, rationale: String, editor_notify: bool, error_type: int, script_backtraces: Array[ScriptBacktrace]) y _log_message(message: String, error: bool); pueden llamarse desde otros hilos. ERROR_TYPE_ERROR=0, WARNING=1, SCRIPT=2, SHADER=3.
- user:// en Windows = %APPDATA%\Godot\app_userdata\[project_name] (doc 4.7 data_paths); la captura requiere 'await RenderingServer.frame_post_draw' (doc 4.7 viewports).
- .gitattributes '* text=auto eol=lf' y '.godot/' coinciden con lo que genera el propio Godot 4.7.2 (editor_vcs_interface.cpp:384-401); los .uid y .import se versionan.
- Paso de argumentos: en PowerShell 5.1 y en Git Bash los argumentos -gdir=res://tests, -gjunit_xml_file=res://.out/gut.xml, '--', --join=127.0.0.1 y 40,40 llegan intactos al exe (probado con cmd /c echo en esta maquina).
- Herramientas ya presentes en la maquina: git 2.50.1.windows.1 (user.name y user.email definidos), git-lfs 3.7.0, node 24.4.1, npm 11.4.2, gh, winget; execution policy CurrentUser = RemoteSigned. En winget existen Tailscale.Tailscale (1.102.4) y Jagt.Clumsy (0.3). jsfxr 1.4.1 existe en npm.
- ENetMultiplayerPeer tiene set_bind_ip(ip) y create_server(port, max_clients=32, max_channels=0, ...) en 4.7.2.

## No verificado

- No ejecute Godot ni ningun script (solo lectura). Todo comportamiento en ejecucion esta derivado de codigo fuente y documentacion: que --log-file relativo falle si la carpeta no existe, que el MessageBox de OS::alert aparezca tambien en --headless, exit codes ante errores de runtime, que GUT se comporte bien con --fixed-fps 120, y los scripts .ps1 y el debug_harness.gd de additions.
- Si el primer --headless --import de un proyecto vacio imprime lineas ERROR benignas (de ahi la allowlist y el baseline de la Fase 0).
- Que PhysicsServer2D.get_class() distinga Rapier de Godot Physics en runtime, y que la extension de Rapier cargue tras borrar los binarios de otras plataformas.
- Diferencia exacta entre las variantes a/b/c de clumsy 0.3 (solo consta 'different WinDivert signs'), formato de valores de sus parametros de linea de comandos, y si el zip 0.3 trae el mismo config.txt con el filtro 'loopback' que el master.
- Comportamiento real del dialogo de Windows Defender Firewall al hostear, y si enlazar a 127.0.0.1 lo evita por completo.
- Higgsfield: URL y comando del MCP solo confirmados en una fuente de terceros (techsy.io); no confirme si exige plan de pago.
- Nombre de la carpeta de export templates (%APPDATA%\Godot\export_templates\4.7.2.stable) y estructura interna del tpz.
- gdscript-formatter: que 'lint' acepte carpetas (el README solo muestra archivos) y la existencia de --version; usar --help.
- GodotSteam 4.23.1 en Codeberg y EOSG 2.3.1: tomados de la investigacion de multiplayer, no re-verificados.
- SHA-256 de los zips de GUT, formatter, Rapier y clumsy (la API de GitHub corto por limite de peticiones): calcularlos en la primera descarga.
- Si D3D12 o Vulkan va mejor en este portatil hibrido (Radeon integrada + RTX 4050); el bloque propone d3d12 por ser el default de proyectos nuevos desde 4.6.
- Como carga la app de escritorio de Claude el CLAUDE.md de una carpeta que no es el directorio de trabajo de la sesion.

