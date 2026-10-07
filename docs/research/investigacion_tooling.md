# Investigacion: Herramientas, instalacion y flujo de trabajo en Windows

> Material de apoyo generado el 2026-10-07 por agentes de investigacion. **Si contradice `docs/PLAN.md`, manda `docs/PLAN.md`.**
> Nada de esto se ejecuto en Godot: los datos marcados como no verificados se comprueban en la sub-fase que los usa.

## Resumen

Investigacion web (solo lectura) hecha el 2026-10-07. Resultado principal: Godot 4.7.2-stable (18-ago-2026, commit ed1daf0bf) ES la ultima estable hoy; 4.8 solo va por dev7 (29-sep-2026). 4.7-stable salio el 18-jun-2026 y 4.7.1 el 14-jul-2026. Conviene la build estandar (GDScript): C# no exporta a Web en Godot 4 y todo el ecosistema de pruebas/lint es GDScript.
El zip de Windows trae dos exe: Godot_v4.7.2-stable_win64.exe (GUI) y Godot_v4.7.2-stable_win64_console.exe (wrapper de consola, el que debe usar el agente). Hay paquetes winget (GodotEngine.GodotEngine 4.7.2), choco (godot 4.7.2) y scoop (extras/godot 4.7.2), pero como el zip ya esta descargado basta extraerlo a C:\Tools\Godot\4.7.2 y definir variables GODOT/GODOT_BIN.
La CLI de Godot 4.7 alcanza para el bucle del agente: --headless --import (valida/importa), --headless --quit-after N --log-file (correr N frames y leer errores), --scene, --fixed-fps, --write-movie, --export-release. Limite clave: en --headless el render es Dummy y NO se pueden sacar capturas (get_image() devuelve null); para capturas hay que correr con ventana real. Otro limite: Godot suele devolver exit code 0 aunque haya errores de script, asi que hay que leer el log.
Formato de archivos: .tscn/.tres siguen en format=3; desde 4.6 ya no se escribe load_steps y cada nodo lleva unique_id; .gd/.gdshader generan .uid (4.4+) que SI se versionan junto con los .import; .godot/ se ignora.
Calidad: gdtoolkit esta parado en 4.5.0 (9-oct-2025, sin pushes desde entonces); GDQuest GDScript-formatter 0.27.0 (25-sep-2026) esta activo y tiene paquete winget. Lo mas fiable es tipado estatico + warnings como error en project.godot.
Tests: GUT 9.7.1 (10-jul-2026) es la version para Godot 4.7.x y corre limpio en headless; gdUnit4 v6.2.1 (20-ago-2026) soporta 4.5 a 4.8-dev7 pero bloquea headless salvo --ignoreHeadlessMode.
MCP: no es imprescindible. Opciones vivas en 2026: Coding-Solo/godot-mcp (MIT, npx, sin capturas), satelliteoflove/godot-mcp (MIT, capturas + inyeccion de input + paso de frames, Godot 4.5+), hi-godot/godot-ai v4.3.0 (MIT, Godot 4.7+, requiere uv, telemetria opt-out), GDAI MCP ($19), Godot MCP Pro ($15). En Windows nativo los servidores npx se registran con 'cmd /c npx'.
Publicacion: export Windows sin rcedit desde 4.5; Web solo con renderer Compatibility, monohilo por defecto, GDExtension requiere compilacion web + cabeceras COOP/COEP; butler para itch.io; firebelley/godot-export@v8.0.0 y la imagen barichello/godot-ci:4.7.2 existen; Steam Direct cuesta 100 USD por app.
Addons con soporte 4.7 confirmado: Phantom Camera v0.11.0.3, Godot State Charts v0.22.5, LimboAI v1.8.1, Beehave v2.9.3. Sin confirmacion para 4.7: Input Helper (4.4), Shaker (4.2), Debug Draw 3D (4.4.1+).
Aviso de fiabilidad: varias fechas de releases de GitHub fueron contrastadas con la API; lo no verificado en fuente primaria va marcado con confidence medium/low.

## Recomendaciones

### Build de Godot

- **Recomendado:** Godot 4.7.2-stable estandar (GDScript), el zip ya descargado.
- **Por que:** Es la ultima estable a 7-oct-2026; C# no exporta a Web; GUT/gdtoolkit/GDScript-formatter son solo GDScript; menos dependencias (no .NET SDK).
- **Alternativas:** Build .NET (solo si se quisiera C#; pierde export Web). 4.8-dev7 no recomendable (inestable, addons sin soporte).

### Forma de instalar Godot en Windows

- **Recomendado:** Extraer el zip a C:\Tools\Godot\4.7.2, conservar los nombres originales, anadir la carpeta al PATH de usuario, crear godot.cmd como shim y definir GODOT y GODOT_BIN apuntando a Godot_v4.7.2-stable_win64_console.exe.
- **Por que:** Reproducible, sin admin, version fijada (los addons estan casados con 4.7.x), y el agente siempre invoca el exe de consola por ruta absoluta desde PowerShell o Git Bash.
- **Alternativas:** scoop install extras/godot (crea shim 'godot' al exe de consola y modo self-contained); winget install --id GodotEngine.GodotEngine -e --version 4.7.2; choco install godot --version 4.7.2 -y.

### Renderer del proyecto

- **Recomendado:** Compatibility (rendering_method gl_compatibility) desde el inicio.
- **Por que:** Es el unico renderer admitido en Web; un juego 2D de stickmen no necesita Forward+; asi la version de escritorio y la web se ven igual y se evita el D3D12 por defecto de proyectos nuevos en Windows.
- **Alternativas:** Forward+ o Mobile si se descarta el export Web y se quieren efectos 2D avanzados (HDR/glow).

### Como verifica el juego el agente

- **Recomendado:** CLI de Godot + un autoload DebugHarness propio: --headless --import, corrida headless con --fixed-fps 60 --quit-after N --log-file y volcado de estado a JSON; para ver el juego, corrida con ventana (--resolution 1280x720) que guarda PNG tras frame_post_draw, o --write-movie con secuencia PNG.
- **Por que:** No depende de terceros, funciona con 4.7.2 seguro, es determinista y scripteable; cubre errores, estado y capturas. El headless no renderiza, por eso las capturas van en corrida con ventana.
- **Alternativas:** Servidor MCP con runtime (satelliteoflove/godot-mcp o hi-godot/godot-ai) para capturas, input y paso de frames sin escribir el harness.

### Servidor MCP de Godot

- **Recomendado:** No instalar ninguno al principio. Si mas adelante se quiere control interactivo del juego en ejecucion: satelliteoflove/godot-mcp (gratis, MIT, capturas + input + step de frames) o hi-godot/godot-ai v4.3.0 (gratis, MIT, exige 4.7+). Si solo se quiere lanzar editor/proyecto y leer salida: Coding-Solo/godot-mcp.
- **Por que:** La CLI ya cubre el bucle esencial; cada MCP anade superficie de fallo (addon en el proyecto, puertos, auto-reload del editor, telemetria en godot-ai, historial de fixes RCE en Coding-Solo). Ninguno de pago aporta algo imprescindible.
- **Alternativas:** GDAI MCP (19 USD, 4.2+, sin mencion de 4.7 en changelog); Godot MCP Pro (15 USD, propietario); tugcantopaloglu/godot-mcp (157 tools, probado con 4.7, hay que compilarlo).

### Framework de tests

- **Recomendado:** GUT 9.7.1 (rama/release godot_4_7 desde GitHub, no desde la Asset Library).
- **Por que:** Version emparejada explicitamente con Godot 4.7.x, GDScript puro, CLI simple con exit code 0/1 y JUnit XML, corre en headless sin flags especiales; suficiente para tests de fisicas esperando physics frames y comprobando estado.
- **Alternativas:** gdUnit4 v6.2.1 (scene runner con simulacion de input y reportes HTML, pero headless bloqueado salvo --ignoreHeadlessMode y la simulacion de input no funciona en headless).

### Calidad de codigo GDScript

- **Recomendado:** Tipado estatico obligatorio via warnings (untyped_declaration=2, unsafe_*=1) + GDQuest GDScript-formatter 0.27.0 para formato/lint; gdtoolkit 4.5.0 (gdlint) como comprobacion secundaria opcional.
- **Por que:** El compilador de Godot es el linter mas fiable y siempre esta al dia con 4.7; GDScript-formatter esta activo en 2026; gdtoolkit lleva un ano sin releases.
- **Alternativas:** Solo gdtoolkit (pip install "gdtoolkit==4.*"); o solo warnings del motor sin formateador externo.

### Como crea el agente escenas y recursos

- **Recomendado:** Escribir .tscn/.tres a mano solo para escenas pequenas (sin uid= ni unique_id, ids simples, sub_resource antes de usarlos) y validar cada cambio con --headless --import mas una corrida corta; para escenas grandes o repetitivas, construirlas por codigo en _ready() o con un script de herramienta ejecutado con --headless -s que use PackedScene.pack() y ResourceSaver.save().
- **Por que:** El formato de texto es estable (format=3) pero un id o parent mal escrito rompe la escena en silencio; dejar que Godot genere uid/unique_id evita colisiones; generar por codigo elimina errores de sintaxis del formato.
- **Alternativas:** Usar tools create_scene/add_node de un MCP; o que el usuario monte las escenas en el editor siguiendo instrucciones.

### Control de versiones

- **Recomendado:** git con .gitignore (.godot/, /android/, *.translation, build/, logs/, reports/, .shots/), .gitattributes '* text=auto eol=lf', git config --global core.autocrlf input; versionar .import, .uid y export_presets.cfg; commit antes de cada formateo o refactor del agente.
- **Por que:** Es lo que indica la doc oficial; los .uid son obligatorios desde 4.4; los commits frecuentes dan punto de retorno ante cambios del agente o del formateador.
- **Alternativas:** Anadir Git LFS para png/wav/ogg si el arte crece.

### Canal de publicacion

- **Recomendado:** Primero itch.io con butler (canales windows y html5); automatizar despues con GitHub Actions (barichello/godot-ci:4.7.2 o firebelley/godot-export@v8.0.0); Steam solo cuando el juego este maduro.
- **Por que:** itch.io es gratis e inmediato y permite version web para probar con amigos; Steam cuesta 100 USD por app y exige revisiones de 3-5 dias habiles y 2 semanas de Coming Soon.
- **Alternativas:** Solo zip de Windows en GitHub Releases (gh release create).

### Addons del juego

- **Recomendado:** Minimo: GUT (tests). Opcionales en GDScript puro: Phantom Camera v0.11.0.3+ (camara de grupo con zoom para 2-4 luchadores) y Godot State Charts v0.22.5 (estados del luchador). Screen shake, debug draw e input multi-dispositivo: implementarlos a mano.
- **Por que:** Los tres tienen soporte 4.7 confirmado y no son GDExtension (compatibles con Web). Shaker, Input Helper y Debug Draw 3D no confirman 4.7 y su funcionalidad es pequena de reimplementar.
- **Alternativas:** Maquina de estados propia con enum; Beehave v2.9.3 o LimboAI v1.8.1 si se anaden bots; Camera2D propia que encuadre el bounding box de los jugadores.

### Editor externo

- **Recomendado:** Opcional: VS Code con godot-tools 2.7.1 para leer codigo y depurar; el editor de Godot sigue siendo necesario para escenas, InputMap, presets de export y templates.
- **Por que:** Claude Code escribe el codigo; el usuario principiante se beneficia mas del editor integrado. godot-tools necesita el editor abierto (o LSP headless) para funcionar.
- **Alternativas:** Solo el editor de scripts integrado de Godot.

## Hallazgos

### 1. Godot versiones

Godot 4.7.2-stable (18-ago-2026) es la ultima version estable a 7-oct-2026; no existe 4.7.3 y 4.8 solo tiene builds dev (dev7, 29-sep-2026).

Archivo oficial: 4.8-dev7 29-sep-2026, 4.8-dev6 15-sep, 4.8-dev5 10-sep, 4.8-dev4 26-ago, 4.7.2-stable 18-ago-2026, 4.7.2-rc1 3-ago, 4.7.1-stable 14-jul-2026, 4.7-stable 18-jun-2026, 4.7-rc3 15-jun. 4.7.2: commit ed1daf0bf001b61586d9930840f2f1394092c079, 39 contribuyentes, 57 fixes, sin incompatibilidades conocidas (fix de rendimiento con ratones de alto polling rate en Windows, 'imposible tener mas de un main thread', mbedTLS usa entropia del OS). Articulo: https://godotengine.org/article/maintenance-release-godot-4-7-2/

- Fuente: https://godotengine.org/download/archive/
- Confianza: high

### 1. Godot versiones

Novedades de 4.7 utiles para un juego 2D de pelea: direccion configurable de one-way collision en CollisionShape2D, Tween.tween_await(), opcion para ignorar gamepad con ventana sin foco, IDs de dispositivo separados para teclado/raton, nodo VirtualJoystick, 2D scene painter, descarga selectiva de export templates, control del tamano de la ventana de juego embebida.

CollisionShape2D en 4.7 tiene: one_way_collision (bool, false), one_way_collision_direction (Vector2, default Vector2(0, 1)), one_way_collision_margin (float, 1.0) -> plataformas atravesables en cualquier direccion (https://docs.godotengine.org/en/stable/classes/class_collisionshape2d.html). Otras: GradientTexture2D conico, AtlasTexture con tiling, PopupMenu con busqueda, Asset Store nuevo en el editor, HDR output, soporte giroscopio. El motor de fisicas 2D sigue siendo GodotPhysics2D (Jolt es solo 3D).

- Fuente: https://godotengine.org/releases/4.7/
- Confianza: high

### 1. Godot versiones

Cambios de comportamiento de 4.7 que afectan al plan: stretch mode por defecto pasa a canvas_items; teclado y raton ya no usan device 0 sino InputEvent.DEVICE_ID_KEYBOARD / InputEvent.DEVICE_ID_MOUSE; los metodos hijos deben respetar el tipo de retorno del padre (return explicito); las lineas de CanvasItem ya no aplican feather de antialiasing.

Guia de migracion 4.7: (1) display/window/stretch/mode default canvas_items (antes disabled). (2) Device IDs: codigo/tutoriales de multijugador local que asumen event.device == 0 para teclado dejan de ser validos; los joypads conservan sus ids 0..3. (3) GDScript: asignar un elemento de un Packed*Array ya no dispara el setter de la propiedad; herencia de tipo de retorno exige 'return null' explicito. (4) draw_line y similares cambian de grosor aparente (relevante para stickmen dibujados con _draw()). (5) AudioStreamPlayer area_mask default 1 -> 0. (6) Font hinting default 1 -> 3.

- Fuente: https://docs.godotengine.org/en/stable/tutorials/migrating/upgrading_to_godot_4.7.html
- Confianza: high

### 1. Godot versiones

Godot 4.6 (finales de enero 2026): IDs unicos de nodo guardados en .tscn, load_steps deja de escribirse, D3D12 por defecto en proyectos nuevos de Windows, Jolt por defecto solo para 3D, boton Step Out en el depurador, controles de velocidad de juego al probar, docks movibles, tema Modern, PCK con delta encoding, soporte Tracy.

Para 2D: 'Rotatable Scene Tiles' en TileMapLayer. Editor: arrastrar recursos al script crea @export, pivot_offset_ratio en Control, foco de raton/teclado separados. La fecha exacta de 4.6-stable no aparece en la pagina de release; un articulo de prensa esta fechado 2026-01-28 (https://digitalproduction.com/2026/01/28/godot-4-6-arrives-with-major-cg-friendly-updates/). Cambios de formato: https://docs.godotengine.org/en/stable/tutorials/migrating/upgrading_to_godot_4.6.html

- Fuente: https://godotengine.org/releases/4.6/
- Confianza: medium

### 1. Godot versiones

Godot 4.5 aporto: chunk tilemap physics (fusiona colisiones de celdas), clases y metodos abstractos (@abstract), argumentos variadicos, duplicate_deep(), backtraces de script incluso en release, clase Logger personalizada (OS.add_logger), driver de gamepad SDL3, metadatos de exe Windows sin rcedit, WASM SIMD, Shader Baker, servidor de navegacion 2D dedicado.

La pagina de release muestra como fecha la del mantenimiento 4.5.2 (19-mar-2026); la fecha de 4.5-stable (aprox. septiembre 2025) no fue confirmada en esta sesion. Relevante para el agente: backtraces y Logger permiten capturar errores con origen exacto en un log propio.

- Fuente: https://godotengine.org/releases/4.5/
- Confianza: medium

### 1. Build estandar vs .NET

Conviene la build estandar: los proyectos C# de Godot 4 no pueden exportarse a Web, y la build .NET pesa mas (zip 111 MB vs 82 MB) y exige el SDK de .NET sin aportar nada a un proyecto GDScript.

Docs Web export: 'Projects written in C# using Godot 4 currently cannot be exported to the web.' Assets de 4.7.2: Godot_v4.7.2-stable_win64.exe.zip (82.0 MB), Godot_v4.7.2-stable_mono_win64.zip (111.2 MB). GUT, gdtoolkit y GDScript-formatter son solo GDScript.

- Fuente: https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html
- Confianza: high

### 1. Instalacion en Windows

El zip de Windows contiene dos ejecutables: Godot_v4.7.2-stable_win64.exe y Godot_v4.7.2-stable_win64_console.exe; el agente debe invocar el _console.exe para recibir stdout/stderr en la terminal.

El manifiesto de Scoop renombra 'Godot_*_console.exe' y 'Godot_*.exe' y apunta el shim 'godot' al de consola, lo que confirma el contenido del zip. PowerShell propuesto (no ejecutado): $zip = "$env:USERPROFILE\Downloads\Godot_v4.7.2-stable_win64.exe.zip"; $dir = 'C:\Tools\Godot\4.7.2'; New-Item -ItemType Directory -Force $dir | Out-Null; Expand-Archive -LiteralPath $zip -DestinationPath $dir -Force; $con = Join-Path $dir 'Godot_v4.7.2-stable_win64_console.exe'; Set-Content -Path (Join-Path $dir 'godot.cmd') -Value '@"%~dp0Godot_v4.7.2-stable_win64_console.exe" %*' -Encoding ascii; [Environment]::SetEnvironmentVariable('GODOT', $con, 'User'); [Environment]::SetEnvironmentVariable('GODOT_BIN', $con, 'User'); $p = [Environment]::GetEnvironmentVariable('Path','User'); if ($p -notlike "*$dir*") { [Environment]::SetEnvironmentVariable('Path', "$p;$dir", 'User') }; & $con --version  (esperado: 4.7.2.stable.official.ed1daf0bf). No renombrar el wrapper de consola salvo copiando el esquema de Scoop (godot.exe + godot.console.exe). En Git Bash 'godot.cmd' no se resuelve como 'godot': usar "$GODOT". Ruta sin espacios y fuera de Program Files para no requerir admin.

- Fuente: https://raw.githubusercontent.com/ScoopInstaller/Extras/master/bucket/godot.json
- Confianza: high

### 1. Gestores de paquetes

Existen paquetes actualizados a 4.7.2: winget GodotEngine.GodotEngine (y GodotEngine.GodotEngine.Mono), Chocolatey 'godot' 4.7.2 (aprobado 19-ago-2026) y Scoop extras/godot 4.7.2.

Comandos: winget install --id GodotEngine.GodotEngine -e --version 4.7.2 | choco install godot --version 4.7.2 -y | scoop bucket add extras; scoop install extras/godot. Ojo: choco lista tambien prereleases 4.8.0-dev7 (2-oct-2026), fijar --version. Scoop activa modo self-contained (archivo ._sc_) y entonces los export templates van a <dir>\editor_data\export_templates en vez de %APPDATA%. winget-pkgs: https://github.com/microsoft/winget-pkgs/tree/master/manifests/g/GodotEngine/GodotEngine ; choco: https://community.chocolatey.org/packages/godot. Como el zip ya esta descargado, ningun gestor es necesario.

- Fuente: https://community.chocolatey.org/packages/godot
- Confianza: high

### 1. Export templates

Los export templates se instalan desde Editor > Manage Export Templates (en 4.7 se pueden marcar solo las plataformas necesarias) o desde el archivo Godot_v4.7.2-stable_export_templates.tpz (1.22 GB); en Windows quedan en %APPDATA%\Godot\export_templates\4.7.2.stable.

URL del tpz: https://github.com/godotengine/godot-builds/releases/download/4.7.2-stable/Godot_v4.7.2-stable_export_templates.tpz (1222.6 MB). Docs: 'There is no inherent advantage to using the TPZ file for all platforms' -> preferir la descarga selectiva (Windows + Web) desde el editor. Instalacion manual sin editor (estructura interna 'templates/' y nombre de carpeta '4.7.2.stable' NO verificados en doc primaria, confianza media): $ver='4.7.2'; $tpz="$env:TEMP\godot_templates.zip"; Invoke-WebRequest "https://github.com/godotengine/godot-builds/releases/download/$ver-stable/Godot_v$ver-stable_export_templates.tpz" -OutFile $tpz; Expand-Archive $tpz "$env:TEMP\godot_tpl" -Force; $dst="$env:APPDATA\Godot\export_templates\$ver.stable"; New-Item -ItemType Directory -Force $dst | Out-Null; Move-Item "$env:TEMP\godot_tpl\templates\*" $dst -Force. Rutas de datos del editor: https://docs.godotengine.org/en/stable/tutorials/io/data_paths.html

- Fuente: https://docs.godotengine.org/en/stable/tutorials/export/exporting_projects.html
- Confianza: medium

### 2. CLI de Godot

La referencia CLI de Godot 4.7 confirma todas las opciones que necesita el agente: --headless, --import, --quit, --quit-after <N>, --check-only, -s/--script, --path, --scene, -d/--debug, -v/--verbose, --log-file, --write-movie, --fixed-fps, --resolution, --position, --export-release/--export-debug/--export-pack, --doctool, --debug-collisions, --time-scale, --print-fps.

Definiciones literales: --headless = '--display-driver headless --audio-driver Dummy'. --import = espera a que termine la importacion y sale; implica --editor y --quit. --quit = sale tras la primera iteracion. --quit-after <N> = sale tras N iteraciones (0 desactiva). --check-only = solo parsea y sale (usar con --script). --scene <path> = ruta o UID de la escena a iniciar. --log-file <file> = redirige el log. --fixed-fps <fps> = fuerza fps fijos (determinismo). --export-debug implica --import. '--' o '++' separa argumentos de usuario leibles con OS.get_cmdline_user_args(). --doctool [path] vuelca la API en XML. --gdscript-docs <path> genera docs de scripts. --lsp-port / --dap-port fijan puertos. --test requiere compilar con tests=yes (no sirve para tests de proyecto; para eso GUT con -s).

- Fuente: https://docs.godotengine.org/en/stable/tutorials/editor/command_line_tutorial.html
- Confianza: high

### 2. CLI de Godot

Receta de validacion para el agente: (1) importar, (2) arrancar el proyecto N frames en headless con log a archivo, (3) buscar 'ERROR'/'SCRIPT ERROR'/'Parse Error' en el log, porque el exit code suele ser 0 aunque haya errores de script y --check-only no conoce los autoloads.

Comandos PowerShell (no usar '2>&1' con exe nativos en PS 5.1; usar --log-file): & $env:GODOT --headless --path C:\dev\juego --import ; & $env:GODOT --headless --path C:\dev\juego --fixed-fps 60 --quit-after 300 --log-file C:\dev\juego\logs\run.log ; Select-String -Path C:\dev\juego\logs\run.log -Pattern 'SCRIPT ERROR|ERROR:|Parse Error|WARNING:' . Escena concreta: anadir --scene res://scenes/arena_test.tscn. Un solo script: & $env:GODOT --headless --path . --check-only --script res://src/player.gd (da falsos 'Identifier not found' si el script usa autoloads). Las afirmaciones sobre exit code 0 y autoloads vienen de fuentes secundarias (foro y guias), no de la doc oficial: https://godotforums.org/d/40011-ci-validate-all-gdscript y https://skills.sh/sethcarney/custom-plugins/godot-cli -> verificarlo empiricamente en el primer hito.

- Fuente: https://godotforums.org/d/40011-ci-validate-all-gdscript
- Confianza: medium

### 2. Capturas de pantalla

Las capturas se hacen con 'await RenderingServer.frame_post_draw' seguido de get_viewport().get_texture().get_image().save_png(ruta); NO funcionan con --headless porque el servidor de render es Dummy y get_image() devuelve null.

Doc oficial de viewports: hay que esperar a frame_post_draw; en _ready() o en el primer frame la textura sale vacia. Patron propuesto: autoload 'DebugHarness' que lee OS.get_cmdline_user_args() (p.ej. --shot=res://.shots/a.png --shot-frame=120), espera N physics frames, guarda PNG y llama get_tree().quit(). Ejecucion con ventana real: & $env:GODOT --path C:\dev\juego --resolution 1280x720 --position 40,40 --fixed-fps 60 --quit-after 400 -- --shot=user://shot.png . El agente lee luego el PNG con su herramienta Read. Limite headless (fuente secundaria Q&A oficial): https://ask.godotengine.org/150510/godot-headless-not-same-godot-window-cant-render-the-backend . Alternativa sin render: volcar estado (posiciones, velocidades, %dano) a JSON por stdout en headless.

- Fuente: https://docs.godotengine.org/en/stable/tutorials/rendering/viewports.html
- Confianza: medium

### 2. Movie Maker

--write-movie graba video o secuencia PNG de forma determinista: formatos .avi (MJPEG), secuencia .png + .wav, y .ogv (Theora/Vorbis, recomendado); se combina con --fixed-fps y --quit-after.

Ejemplos de la doc: godot --path /path/to/your_project --write-movie output.avi ; ... --write-movie output.avi --resolution 1280x720 ; ... --write-movie output.avi --fixed-fps 30 ; anadir --quit-after N. Con extension .png genera archivos numerados con 8 digitos (frame00000000.png) -> util para que el agente vea varios frames de una pelea: & $env:GODOT --path . --write-movie C:\dev\juego\.shots\f.png --fixed-fps 30 --quit-after 90. Parar desde script: get_tree().quit(). Ajustes en Project Settings > Editor > Movie Writer (movie_file, fps). La doc no menciona compatibilidad con --headless (no usar).

- Fuente: https://docs.godotengine.org/en/stable/tutorials/animation/creating_movies.html
- Confianza: high

### 2. Logs

Godot escribe por defecto user://logs/godot.log (rota 5 archivos); user:// en Windows es %APPDATA%\Godot\app_userdata\[nombre_proyecto]; se controla con debug/file_logging/enable_file_logging, log_path y max_log_files.

Funciones: print(), print_rich(), printerr(), push_error(), push_warning(). Desde 4.5 se puede registrar un Logger propio con OS.add_logger() implementando _log_message() y _log_error() (p.ej. para escribir errores a un JSON que lea el agente). Backtraces de GDScript activos en debug. Rutas: https://docs.godotengine.org/en/stable/tutorials/io/data_paths.html

- Fuente: https://docs.godotengine.org/en/stable/tutorials/scripting/logging.html
- Confianza: high

### 3. Formato .tscn/.tres

El formato de texto sigue siendo format=3; 'load_steps' esta deprecado y se ignora (4.6+); los nodos guardados con 4.6+ llevan unique_id; el orden de secciones es descriptor, ext_resource, sub_resource, node, connection.

Cabecera: [gd_scene format=3 uid="uid://cecaux1sm7mo0"]. Externo: [ext_resource type="Script" uid="uid://..." path="res://player.gd" id="1_abc12"]. Interno: [sub_resource type="RectangleShape2D" id="RectangleShape2D_xyz"] seguido de 'size = Vector2(32, 32)'; un sub_resource referenciado por otro debe aparecer ANTES. Nodos: [node name="Player" type="RigidBody2D"] (raiz sin parent), [node name="CollisionShape2D" type="CollisionShape2D" parent="."], nietos con parent="Arm/Hand" (sin el nombre de la raiz). Atributos opcionales: instance=ExtResource("id"), groups=[...], owner, index, unique_id=<int>. Valores: Vector2(x, y), Color(r, g, b, a), NodePath("A/B"), ExtResource("id"), SubResource("id"), PackedVector2Array(...). Conexion: [connection signal="body_entered" from="Hitbox" to="." method="_on_hit"]. Comentarios con ';' se pierden al guardar; propiedades con valor por defecto no se guardan. Consejo de escritura a mano (inferencia a partir de la doc, confianza media): omitir uid= y unique_id (el path se guarda como fallback y el editor los genera al guardar), usar ids simples unicos, y validar siempre con --headless --import + cargar la escena.

- Fuente: https://docs.godotengine.org/en/stable/engine_details/file_formats/tscn.html
- Confianza: high

### 3. Archivos .uid

Desde Godot 4.4 cada script .gd y shader .gdshader tiene un archivo hermano .uid (p.ej. player.gd.uid) que DEBE versionarse; al mover o borrar el script fuera del editor hay que mover/borrar tambien su .uid.

Cita: 'make sure .uid files are committed to version control ... *.uid should not be added to .gitignore'. Si falta el .uid, Godot resuelve por path si no cambio, con warning. Para el agente: tras crear .gd nuevos desde la terminal, ejecutar --headless --import para que Godot genere los .uid (que --import los genere no esta confirmado en doc; verificar con 'git status' en el primer uso) y commitearlos. Usar 'git mv' para script y .uid juntos.

- Fuente: https://godotengine.org/article/uid-changes-coming-to-godot-4-4/
- Confianza: high

### 3. Control de versiones

Se ignora .godot/ (cache) y *.translation; se versionan los .import, los .uid y export_presets.cfg (desde 4.1 las credenciales van a .godot/export_credentials.cfg); .gitattributes recomendado: '* text=auto eol=lf'; en Windows 'git config --global core.autocrlf input'.

.gitignore propuesto: '.godot/' , '/android/' , '*.translation' , 'build/' , 'logs/' , 'reports/' , '.shots/' , '*.tmp'. .gitattributes: '* text=auto eol=lf' mas (opcional, Git LFS) lineas como '*.png filter=lfs diff=lfs merge=lfs -text', '*.wav ...', '*.ogg ...'. El Project Manager puede generar ambos archivos al crear el proyecto con la opcion Git. Doc de importacion: 'Make sure to commit these [.import] files ... committing the .godot/ folder ... is not recommended' (https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/import_process.html).

- Fuente: https://docs.godotengine.org/en/stable/tutorials/best_practices/version_control_systems.html
- Confianza: high

### 3. project.godot

project.godot es un archivo de texto tipo INI editable a mano; lo seguro es escribir un minimo y dejar que Godot lo normalice, y definir el InputMap de 4 jugadores por codigo en vez de serializar eventos a mano.

NO verificado en fuente primaria durante esta sesion (conocimiento general, confianza media): cabecera 'config_version=5'; secciones [application] (config/name, run/main_scene, config/features=PackedStringArray("4.7", "GL Compatibility")), [autoload] (Nombre="*res://ruta.gd"), [display] (window/size/viewport_width, window/stretch/mode), [physics], [rendering] (renderer/rendering_method="gl_compatibility"), [debug] (gdscript/warnings/...), [editor_plugins] (enabled=PackedStringArray("res://addons/gut/plugin.cfg")). Los eventos de [input] se serializan como Object(InputEventKey,...) muy verbosos y frágiles: mejor un autoload que llame InputMap.add_action('p1_jump') e InputMap.action_add_event(...) por jugador/dispositivo. Los nombres de ajustes debug/gdscript/warnings/* si estan confirmados en la referencia de ProjectSettings.

- Fuente: https://docs.godotengine.org/en/stable/classes/class_projectsettings.html
- Confianza: medium

### 4. gdtoolkit

gdtoolkit (gdlint, gdformat, gdparse, gdradon; MIT) esta en la version 4.5.0 publicada el 9-oct-2025; no hay release 4.6 ni 4.7 y el repositorio no recibe pushes desde 2025-10-09.

Instalacion: pip install "gdtoolkit==4.*" (o pipx install "gdtoolkit==4.*"); requiere Python >=3.7 (hay 3.11.9). 4.5.0 anadio soporte de funciones @abstract y variadicas; 4.3.2 diccionarios tipados y lambdas multi-sentencia. Las paginas de release de Godot 4.6 y 4.7 no listan sintaxis nueva de GDScript, por lo que deberia parsear codigo 4.7 (inferencia, confianza media). Uso: gdformat --check src/ ; gdformat src/ ; gdlint src/ ; gdparse archivo.gd. Aviso del README: 'Formatting may lead to data loss' -> commitear antes. PyPI: https://pypi.org/project/gdtoolkit/ ; repo: https://github.com/Scony/godot-gdscript-toolkit (1.6k estrellas, 52 issues abiertas, no archivado).

- Fuente: https://pypi.org/project/gdtoolkit/
- Confianza: high

### 4. GDScript-formatter (GDQuest)

GDQuest/GDScript-formatter (Rust + tree-sitter, MIT) esta activo: version 0.27.0 publicada el 25-sep-2026, con binario Windows y paquete winget comunitario GDQuest.GDScript.Formatter; incluye formateo, --check, subcomando lint y --reorder-code.

Assets: gdscript-formatter-0.27.0-windows-x86_64.exe.zip. Instalacion: winget install GDQuest.GDScript.Formatter (o descargar el zip y poner el exe en PATH). Uso: gdscript-formatter ruta/archivo.gd ; gdscript-formatter --check ruta/archivo.gd ; gdscript-formatter lint ruta/archivo.gd ; flag --reorder-code. Tiene addon oficial para el editor. Es 0.x: cambios frecuentes (4 releases entre el 13 y el 25 de septiembre). No hay mencion explicita de Godot 4.7 en las notas.

- Fuente: https://github.com/GDQuest/GDScript-formatter
- Confianza: high

### 4. Formateador oficial

No pude confirmar el estado de un formateador oficial de GDScript integrado en Godot (ni en 4.7 ni en 4.8-dev); las paginas de release 4.5/4.6/4.7 no lo mencionan.

La busqueda solo devolvio formateadores de terceros (Simple Gdscript Formatter, gdstyle, pretty.gd, GDgdtoolkit que envuelve gdtoolkit y exige Godot 4.7+: https://godotengine.org/asset-library/asset/4173). La extension godot-tools de VS Code trae un formateador propio ('builtin code formatter').

- Fuente: https://godotengine.org/releases/4.7/
- Confianza: low

### 4. Tipado estatico y warnings

Los warnings de GDScript se configuran en debug/gdscript/warnings/<nombre> con valores 0=Ignore, 1=Warn, 2=Error; por defecto untyped_declaration, unsafe_property_access, unsafe_method_access, unsafe_cast, unsafe_call_argument, inferred_declaration, return_value_discarded y missing_await valen 0.

Defaults confirmados en la referencia: get_node_default_without_onready=2, inference_on_variant=2, native_method_override=2, onready_with_export=2, unused_variable=1, unused_parameter=1, shadowed_variable=1, integer_division=1, narrowing_conversion=1, unused_signal=1, unreachable_code=1. Bloque propuesto para project.godot: [debug] gdscript/warnings/untyped_declaration=2 ; gdscript/warnings/unsafe_property_access=1 ; gdscript/warnings/unsafe_method_access=1 ; gdscript/warnings/unsafe_cast=1 ; gdscript/warnings/unsafe_call_argument=1 ; gdscript/warnings/missing_await=1 ; dejar inferred_declaration=0 para permitir ':='. La regla debug/gdscript/warnings/directory_rules excluye res://addons por defecto (asi GUT y otros addons no rompen). Supresion puntual: @warning_ignore("nombre"), @warning_ignore_start / @warning_ignore_restore. Editor: Text Editor > Completion > Add Type Hints. El codigo tipado usa opcodes optimizados. Docs: https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/static_typing.html y https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/warning_system.html

- Fuente: https://docs.godotengine.org/en/stable/classes/class_projectsettings.html
- Confianza: high

### 5. GUT

GUT 9.7.1 (MIT, publicado el 10-jul, rama godot_4_7) es la version para Godot 4.7.x; 9.6.1 es para 4.6.x y 9.5.0 para 4.5.x. Se ejecuta por CLI con gut_cmdln.gd y devuelve 0 si todo pasa y 1 si algo falla.

Tabla del README: 9.7.1 -> 4.7.x ; 9.6.1 -> 4.6.x (rama main y Asset Library) ; 9.5.0 -> 4.5.x ; 9.4.0 -> 4.3-4.4. OJO: la Asset Library sirve la 9.6.x; para 4.7 hay que bajar el release/rama godot_4_7 desde GitHub. 9.7.0 (19-jun) tuvo cambios incompatibles por el tipado mas estricto de 4.7 en los doubles; 9.7.1 corrige errores de parseo. Instalar: copiar addons/gut al proyecto y activar el plugin. Comando base documentado: godot -d -s --path "$PWD" addons/gut/gut_cmdln.gd. Para el agente: & $env:GODOT --headless -d -s --path C:\dev\juego addons/gut/gut_cmdln.gd -gdir=res://test -ginclude_subdirs -gexit -gjunit_xml_file=res://reports/gut.xml . Opciones: -gdir, -gtest, -gprefix (test_), -gsuffix (.gd), -ginclude_subdirs, -gexit, -gexit_on_success, -glog 0-3, -gselect, -gunit_test_name, -gconfig (res://.gutconfig.json), -gjunit_xml_file, -gdisable_colors, -gpo. Ejemplo .gutconfig.json: {"dirs":["res://test/unit/","res://test/integration/"],"include_subdirs":true,"log_level":3,"prefix":"test_","suffix":".gd","should_exit":true}. Ejecutar --headless --import antes en un clon limpio (necesidad no confirmada en la doc de GUT). El ano de los releases (2026) se infiere por coherencia con Godot 4.7. Releases: https://github.com/bitwes/Gut/releases ; CLI: https://gut.readthedocs.io/en/v9.7.0/Command-Line.html

- Fuente: https://github.com/bitwes/Gut
- Confianza: high

### 5. gdUnit4

gdUnit4 v6.2.1 (MIT, 20-ago-2026) declara compatibilidad con Godot 4.5 a 4.8.dev7; v6.2.0 cubre 4.5-4.7.1. Su runner CLI rechaza el modo headless salvo que se pase --ignoreHeadlessMode, porque los InputEvents no se transportan en headless.

Tabla: master (v6.2.1) v4.5-v4.8.dev7 ; v6.2.0 v4.5-v4.7.1 ; v6.1.x v4.5-v4.6.3 ; v5.x v4.3-v4.4.1. CLI: definir GODOT_BIN (setx GODOT_BIN D:\ruta\Godot.exe) y usar addons\gdUnit4\runtest.cmd -a res://test -c . Opciones: -a/--add, -i/--ignore, -c/--continue, -conf/--config (GdUnitRunner.cfg), -rd/--report-directory (res://reports/), -rc/--report-count (20), --info, --selftest, --ignoreHeadlessMode. Exit codes: 0 ok, 100 fallos, 101 warnings (103 para headless no soportado: inferido del nombre de la constante RETURN_ERROR_HEADLESS_NOT_SUPPORTED, no confirmado). Reportes: res://reports/ con index.htm y results.xml (JUnit). Mensaje literal del runner: 'Headless mode is not supported! ... Godot InputEvents are not transported by the Godot engine in headless mode'. Fuente del mensaje: https://raw.githubusercontent.com/godot-gdunit-labs/gdUnit4/master/addons/gdUnit4/src/core/runners/GdUnitTestCIRunner.gd ; CLI: https://godot-gdunit-labs.github.io/gdUnit4/latest/advanced_testing/cmd/

- Fuente: https://github.com/godot-gdunit-labs/gdUnit4
- Confianza: high

### 6. MCP: Coding-Solo/godot-mcp

Coding-Solo/godot-mcp (MIT, ~6k estrellas, npm @coding-solo/godot-mcp 0.1.1) expone 14 herramientas via CLI de Godot sin addon en el proyecto, no saca capturas, y su ultimo commit es del 16-abr-2026.

Tools: launch_editor, run_project, get_debug_output, stop_project, get_godot_version, list_projects, get_project_info, create_scene, add_node, load_sprite, export_mesh_library, save_scene, get_uid, update_project_uids (las dos ultimas Godot 4.4+). Requiere Node >=18. Variables: GODOT_PATH (ruta al exe), DEBUG=true. Comando oficial: claude mcp add godot -- npx @coding-solo/godot-mcp ; con variables: claude mcp add godot -e GODOT_PATH=/path/to/godot -e DEBUG=true -- npx @coding-solo/godot-mcp. En Windows nativo (ver hallazgo sobre cmd /c): claude mcp add godot --scope project -e GODOT_PATH=C:\Tools\Godot\4.7.2\Godot_v4.7.2-stable_win64_console.exe -- cmd /c npx -y @coding-solo/godot-mcp. Historial de seguridad: 27-ene-2026 'switch to execFile to mitigate shell injection', 16-abr-2026 'prevent arbitrary GDScript instantiation via add_node/create_scene' -> usar siempre la ultima version. No declara compatibilidad explicita con 4.7 (usa la CLI estandar). Commits: https://github.com/Coding-Solo/godot-mcp/commits/main

- Fuente: https://github.com/Coding-Solo/godot-mcp
- Confianza: high

### 6. MCP: satelliteoflove/godot-mcp

satelliteoflove/godot-mcp (MIT, 172 estrellas, ultimo push 2-oct-2026) da control de editor y de runtime: capturas, inyeccion de input (acciones, joypad, teclas), congelar tiempo y avanzar frames, estado del juego en JSON y ejecucion de GDScript; requiere Godot 4.5+ y Node 20+.

Arquitectura: cliente MCP (stdio) -> servidor Node -> WebSocket puerto 6550 -> addon puente en el editor -> juego via protocolo del depurador. 21 tools / 86 acciones: godot_scene, godot_node_read/edit, godot_editor_read/edit (estado, capturas, run/stop), godot_animation_*, godot_tilemap_*, godot_input, godot_game_time (freeze, step, step-until), godot_runtime_state, godot_exec, godot_profiler. Instalacion: npx @satelliteoflove/godot-mcp --install-addon C:\dev\juego ; activar Project > Project Settings > Plugins > Godot MCP; config JSON documentada: {"mcpServers":{"godot-mcp":{"command":"npx","args":["-y","@satelliteoflove/godot-mcp"]}}}. Equivalente para Claude Code en Windows (derivado, no literal del README): claude mcp add godot-mcp --scope project -- cmd /c npx -y @satelliteoflove/godot-mcp. Requiere el editor de Godot abierto. No menciona 4.7 explicitamente (minimo 4.5 por la clase Logger). API repo: https://api.github.com/repos/satelliteoflove/godot-mcp

- Fuente: https://github.com/satelliteoflove/godot-mcp
- Confianza: medium

### 6. MCP: hi-godot/godot-ai

Godot AI (hi-godot/godot-ai, MIT, 2.8k estrellas) v4.3.0 se publico el 3-oct-2026 y exige Godot 4.7+; es plugin de editor + servidor Python via uv, con 46 tools / 120+ operaciones y telemetria activada por defecto (opt-out).

Arquitectura: plugin (WebSocket autenticado, puerto 9500, solo loopback) + servidor Python lanzado con uvx (HTTP autenticado, puerto 8000) + puente 'godot-ai attach' por stdio. Instalacion: bajar release, extraer a <proyecto>/addons/godot_ai/, activar en Project Settings > Plugins, y en el dock 'Godot AI' pulsar Configure para Claude Code (o copiar el comando de 'Run this manually'); el README NO publica un 'claude mcp add' literal. Telemetria: registra UUID de instalacion, evento, resultado, duracion, plataforma y version; desactivar con GODOT_AI_DISABLE_TELEMETRY=true o DISABLE_TELEMETRY=true. C# solo texto; GDScript con validacion de parseo y hot-reload. La ficha de la Asset Store (v3.2.1, 27-ago-2026) dice 'Godot 4.5+ (4.7+ recommended)' y menciona 'smart screenshots': https://store.godotengine.org/asset/dlight/godot-ai/

- Fuente: https://github.com/hi-godot/godot-ai
- Confianza: high

### 6. MCP: GDAI MCP

GDAI MCP es de pago (19 USD pago unico), soporta Godot 4.2+, requiere uv, y ofrece capturas automaticas de editor y juego, lectura de errores del depurador y simulacion de input; su changelog (ultima 0.3.3) menciona ajustes para Godot 4.6 pero no 4.7.

Instalacion: cerrar Godot, copiar addons/gdai-mcp-plugin-godot/ a res://addons/, activar plugin 'GDAI MCP', copiar la config del panel inferior. uv: powershell -ExecutionPolicy ByPass -c "irm https://astral.sh/uv/install.ps1 | iex". Comando documentado para Claude Code: claude mcp add gdai-mcp uv run C:/Projects/MyGame/addons/gdai-mcp-plugin-godot/gdai_mcp_server.py. 0.3.3 anade transporte Streamable HTTP; 0.3.2 anade search_nodes y get_node_properties; 0.3.0 actualiza get_godot_errors y clear_output_logs para 4.6. Web: https://gdaimcp.com/ ; changelog: https://gdaimcp.com/docs/changelog

- Fuente: https://gdaimcp.com/docs/installation
- Confianza: high

### 6. MCP: otros

Otras opciones: Godot MCP Pro v1.16.0 (propietario, 15 USD, 163 tools, Godot 4.4+, actualizado 3-ago-2026); tugcantopaloglu/godot-mcp (MIT, 157 tools, 'Tested with Godot 4.7', ultimo push 13-jul-2026, se clona y compila); bradypp/godot-mcp (fork de Coding-Solo, 90 estrellas, 10 commits, instalacion desde fuente); ee0pdt/Godot-MCP (MIT, 617 estrellas, 53 commits, orientado a Claude Desktop, sin version de Godot documentada ni fecha de ultimo commit confirmada).

Godot MCP Pro: autor y1uda, repo https://github.com/youichi-uda/godot-mcp-pro, incluye capturas y simulacion de input, requiere Node 18+ y .mcp.json (https://godotengine.org/asset-library/asset/4961). tugcantopaloglu: git clone + npm install + npm run build, config {command:'node', args:['<ruta>/build/index.js'], env:{GODOT_PATH, DEBUG}}, runtime tools requieren autoload 'McpInteractionServer', Godot 4.4+ (https://github.com/tugcantopaloglu/godot-mcp). bradypp tools: get_godot_version, launch_editor, run_project, list_projects, get_project_info, create_scene, add_node, edit_node, remove_node, load_sprite, export_mesh_library, save_scene, get_debug_output, stop_project, get_uid, update_project_uids (https://github.com/bradypp/godot-mcp). ee0pdt: https://github.com/ee0pdt/Godot-MCP. Comparativa de un proveedor interesado (Summer Engine, sesgada): https://www.summerengine.com/blog/best-godot-mcp-server

- Fuente: https://godotengine.org/asset-library/asset/4961
- Confianza: medium

### 6. Registro MCP en Claude Code

Sintaxis: 'claude mcp add [opciones] <nombre> -- <comando> [args]' con -e/--env KEY=valor y -s/--scope local|project|user antes del '--'; en Windows nativo los servidores npx deben envolverse con 'cmd /c'.

Ejemplo de la doc: claude mcp add --transport stdio myserver -- cmd /c npx server. Otros: claude mcp add-json <nombre> '<json>' ; claude mcp list ; claude mcp get <nombre> ; claude mcp remove <nombre>. Scope project escribe .mcp.json en la raiz: {"mcpServers":{"nombre":{"type":"stdio","command":"cmd","args":["/c","npx","-y","@coding-solo/godot-mcp"],"env":{"GODOT_PATH":"C:/Tools/Godot/4.7.2/Godot_v4.7.2-stable_win64_console.exe"}}}}. Precedencia: local > project > user.

- Fuente: https://code.claude.com/docs/en/mcp
- Confianza: high

### 7. Editor externo

La extension godot-tools de VS Code (id geequlim.godot-tools, version 2.7.1, ~738k instalaciones) da LSP, depurador GDScript, formateador integrado, resaltado de .tscn/.tres/.gdshader y preview de escenas; el LSP necesita el editor de Godot abierto o el modo headless (godotTools.lsp.headless, Godot >4.2).

Instalar: code --install-extension geequlim.godot-tools. Ajustes: godotTools.editorPath.godot4 = ruta al exe; LSP en puerto 6005; el README indica puerto 6007 para el depurador. launch.json minimo: {"name":"Launch","type":"godot","request":"launch"}. Limite: IntelliSense completo depende de tipado estatico; hay que haber abierto el proyecto en Godot al menos una vez. Fecha de ultima actualizacion del marketplace aproximadamente junio 2026 (derivada de un timestamp, confianza media). Para un flujo donde Claude Code escribe el codigo, VS Code es opcional. Marketplace: https://marketplace.visualstudio.com/items?itemName=geequlim.godot-tools

- Fuente: https://github.com/godotengine/godot-vscode-plugin
- Confianza: high

### 8. Export Windows

Export por CLI: godot --path <proyecto> --export-release "Windows Desktop" ruta.exe; la ruta de salida es relativa al proyecto (no al directorio actual); desde 4.5 ya no hace falta rcedit para icono/metadatos; la firma de codigo es opcional y usa SignTool u osslsigncode.

Comando para el agente: & $env:GODOT --headless --path C:\dev\juego --export-release 'Windows Desktop' build/windows/Juego.exe (el nombre del preset debe coincidir exactamente con export_presets.cfg; crear antes la carpeta de salida). --export-pack genera solo .pck/.zip. Arquitecturas: x86_64 (default), x86_32, arm64. El icono del proyecto se convierte a ICO automaticamente. Limite exe + PCK embebido ~3.89 GB. export_presets.cfg es versionable. Docs: https://docs.godotengine.org/en/stable/tutorials/export/exporting_projects.html ; 'Windows Metadata Without rcedit': https://godotengine.org/releases/4.5/

- Fuente: https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_windows.html
- Confianza: high

### 8. Export Web

El export Web de Godot 4.7 solo admite el renderer Compatibility (WebGL 2), no admite C#, es monohilo por defecto desde 4.3; activar hilos o GDExtension exige cabeceras COOP/COEP y las GDExtensions deben compilarse especificamente para web.

Citas: 'Godot 4 can only target WebGL 2.0 (using the Compatibility rendering method). Forward+/Mobile are not supported on the web platform.' ; 'GDExtensions still need to be specifically compiled for the web platform to work. Like thread support, enabling this feature requires cross-origin isolation headers.' Cabeceras: Cross-Origin-Opener-Policy: same-origin y Cross-Origin-Embedder-Policy: require-corp. Audio: por defecto usa samples (sin efectos de bus). Gamepads: no se detectan hasta pulsar un boton y pueden tener mapeos incorrectos. Fullscreen/captura de raton solo en respuesta a un evento de input. Consecuencia: si se quiere version web (itch.io), crear el proyecto con rendering_method gl_compatibility y evitar addons GDExtension (LimboAI GDExtension, Debug Draw 3D).

- Fuente: https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html
- Confianza: high

### 8. itch.io / butler

butler sube builds con 'butler push <directorio> usuario/juego:canal'; el nombre del canal etiqueta la plataforma (win/windows, linux, mac/osx, android); en CI se autentica con la variable BUTLER_API_KEY.

Descarga Windows: https://broth.itch.zone/butler/windows-amd64/LATEST/archive/default (zip con butler.exe; ponerlo en PATH). Comandos: butler login ; butler push build\windows USUARIO/JUEGO:windows --userversion 0.1.0 ; butler push build\web USUARIO/JUEGO:html5 --userversion 0.1.0 . Flags: --if-changed, --ignore, --userversion-file. Convencion de canales en kebab-case. Marcar el canal web como jugable en el navegador se hace en la pagina del juego de itch.io (no verificado en esta sesion).

- Fuente: https://itch.io/docs/butler/pushing.html
- Confianza: high

### 8. GitHub Actions

firebelley/godot-export esta en v8.0.0 (28-may-2026, runtime Node 24, MIT) y debe correr en ubuntu-latest; la imagen Docker barichello/godot-ci tiene tags 4.7.2, mono-4.7.2, 4.7.1 y 4.7.

firebelley: - uses: firebelley/godot-export@v8.0.0 con inputs godot_executable_download_url (zip Linux de Godot 4.7.2, patron https://github.com/godotengine/godot-builds/releases/download/4.7.2-stable/Godot_v4.7.2-stable_linux.x86_64.zip, nombre exacto no verificado), godot_export_templates_download_url (https://github.com/godotengine/godot-builds/releases/download/4.7.2-stable/Godot_v4.7.2-stable_export_templates.tpz), relative_project_path: ./ , archive_output: true, cache. No documenta compatibilidad especifica por version de Godot 4.x. godot-ci (MIT, 1.1k estrellas): container barichello/godot-ci:4.7.2, plantilla .github/workflows/godot-ci.yml, deploy a itch.io con butler y a GitHub Pages; requisitos: export_presets.cfg NO debe estar en .gitignore y los nombres de preset distinguen mayusculas. Tags: https://hub.docker.com/r/barichello/godot-ci/tags ; repo: https://github.com/abarichello/godot-ci ; release: https://api.github.com/repos/firebelley/godot-export/releases/latest

- Fuente: https://github.com/firebelley/godot-export
- Confianza: high

### 8. Steam

Steam Direct cobra 100 USD por cada app nueva, recuperables tras 1.000 USD de ingreso bruto ajustado; la revision de la pagina de tienda y la del build tardan 3-5 dias habiles cada una y la pagina debe estar en 'Coming Soon' al menos 2 semanas antes del lanzamiento.

Citas: '$100 USD (or equivalent) fee for each new app' ; 'recoupable in the payment made after your product has at least $1,000.00 Adjusted Gross Revenue' ; 'review of your store presence typically takes 3-5 business days ... submit your page for review at least 7 days before'. Hay dos checklists (Store Presence y Game Build) y el lanzamiento es manual ('Release App'). La espera de 30 dias tras pagar la tarifa NO aparece en las paginas consultadas (no confirmada). Tarifa: https://partner.steamgames.com/doc/gettingstarted/appfee

- Fuente: https://partner.steamgames.com/doc/store/releasing
- Confianza: high

### 9. Addons: Phantom Camera

Phantom Camera v0.11.0.3 (MIT, publicado 2026-07-19) corrige un problema del autoload PhantomCameraManager introducido en Godot 4.7.1; el proyecto declara soporte 'Godot 4.4+'.

2D: modos de seguimiento Glued, Simple (offset + damping), Group (centro de varios objetivos, ideal para encuadrar 2-4 luchadores con zoom automatico), Path y Framed (dead zones); zoom y tweens entre camaras. Addon GDScript puro (apto para Web). Usar v0.11.0.3 o posterior con 4.7.2. Las notas no declaran una matriz de versiones explicita. Release: https://api.github.com/repos/ramokz/phantom-camera/releases/latest

- Fuente: https://github.com/ramokz/phantom-camera
- Confianza: medium

### 9. Addons: Godot State Charts

Godot State Charts v0.22.5 (25-jun-2026) incluye el cambio 'Fixed a type hint to ensure compatibility with Godot 4.7'.

Historial: 0.22.4 (24-mar-2026) arreglos de dialogo de eventos y UIDs; 0.22.3 (20-feb-2026) type hints en todo el proyecto. Addon GDScript puro. Licencia y version minima de Godot no aparecen en el changelog consultado (no confirmadas). Repo: https://github.com/derkork/godot-statecharts

- Fuente: https://raw.githubusercontent.com/derkork/godot-statecharts/main/CHANGES.md
- Confianza: high

### 9. Addons: IA (LimboAI / Beehave)

LimboAI v1.8.1 (20-ago-2026) esta compilado para Godot 4.7.2 (v1.8.0 del 19-jun-2026 anadio 'Support Godot 4.7'); Beehave v2.9.3 (2026-08-18) declara compatibilidad con Godot 4.7 y corrige un conflicto de singleton de 4.7.1.

LimboAI se distribuye como GDExtension y como modulo (C++): para Web requiere binario web + cabeceras de aislamiento; su compatibilidad web no esta documentada en las notas de release. Beehave es GDScript puro (arboles de comportamiento). Solo hacen falta si se anaden bots; para 2-4 jugadores humanos no son necesarios. Licencias no confirmadas en las paginas consultadas. Beehave: https://api.github.com/repos/bitbrain/beehave/releases/latest

- Fuente: https://github.com/limbonaut/limboai/releases
- Confianza: high

### 9. Addons: otros

Sin confirmacion de compatibilidad con 4.7: Input Helper v4.7.0 (8-jun-2025, 'for Godot 4.4', MIT), Shaker de Eneskp3441 (v1.0.7 listada para Godot 4.2, MIT) y Debug Draw 3D 1.7.3 (4-abr-2026, '[4.4.1+]', GDExtension). Dialogic 2.0 Alpha 20 pide Godot 4.5+ y corrige problemas con 4.7, pero no es necesario para este juego.

Input Helper: deteccion de dispositivo activo, cambio de dispositivo, remapeo, rumble (https://github.com/nathanhoad/godot_input_helper). Shaker: https://github.com/Eneskp3441/Shaker (alternativa: screen shake propio basado en 'trauma' con FastNoiseLite, unas 30 lineas). Debug Draw 3D esta orientado a 3D (DebugDraw2D solo texto/graficas) y es GDExtension: para 2D basta _draw() propio y --debug-collisions (https://github.com/DmitriySalnikov/godot_debug_draw_3d/releases). Dialogic: https://github.com/dialogic-godot/dialogic/releases (fecha del Alpha 20 no confirmada con ano).

- Fuente: https://github.com/nathanhoad/godot_input_helper
- Confianza: medium

## Herramientas

- **Godot Engine 4.7.2-stable (estandar, win64)** 4.7.2-stable (commit ed1daf0bf) (obligatoria): Motor y editor; el exe _console es el que usa el agente por CLI.
  - Instalacion: `$zip = "$env:USERPROFILE\Downloads\Godot_v4.7.2-stable_win64.exe.zip"; $dir = 'C:\Tools\Godot\4.7.2'; New-Item -ItemType Directory -Force $dir | Out-Null; Expand-Archive -LiteralPath $zip -DestinationPath $dir -Force; $con = Join-Path $dir 'Godot_v4.7.2-stable_win64_console.exe'; Set-Content -Path (Join-Path $dir 'godot.cmd') -Value '@"%~dp0Godot_v4.7.2-stable_win64_console.exe" %*' -Encoding ascii; [Environment]::SetEnvironmentVariable('GODOT', $con, 'User'); [Environment]::SetEnvironmentVariable('GODOT_BIN', $con, 'User'); $p = [Environment]::GetEnvironmentVariable('Path','User'); if ($p -notlike "*$dir*") { [Environment]::SetEnvironmentVariable('Path', "$p;$dir", 'User') }; & $con --version`
  - https://github.com/godotengine/godot-builds/releases/download/4.7.2-stable/Godot_v4.7.2-stable_win64.exe.zip | MIT, gratis
- **Godot export templates 4.7.2** 4.7.2.stable (obligatoria): Necesarios para exportar a Windows y Web (no para desarrollar).
  - Instalacion: `Preferido: en el editor, Editor > Manage Export Templates > marcar Windows y Web > Install Selected Templates. Manual (sin verificar estructura): $ver='4.7.2'; $tpz="$env:TEMP\godot_templates.zip"; Invoke-WebRequest "https://github.com/godotengine/godot-builds/releases/download/$ver-stable/Godot_v$ver-stable_export_templates.tpz" -OutFile $tpz; Expand-Archive $tpz "$env:TEMP\godot_tpl" -Force; $dst="$env:APPDATA\Godot\export_templates\$ver.stable"; New-Item -ItemType Directory -Force $dst | Out-Null; Move-Item "$env:TEMP\godot_tpl\templates\*" $dst -Force`
  - https://github.com/godotengine/godot-builds/releases/download/4.7.2-stable/Godot_v4.7.2-stable_export_templates.tpz | MIT, gratis (tpz completo 1.22 GB)
- **GUT (Godot Unit Test)** 9.7.1 (para Godot 4.7.x) (obligatoria): Tests unitarios y de integracion en GDScript, ejecutables en headless por CLI.
  - Instalacion: `$v='9.7.1'; Invoke-WebRequest "https://github.com/bitwes/Gut/archive/refs/tags/v$v.zip" -OutFile "$env:TEMP\gut.zip"; Expand-Archive "$env:TEMP\gut.zip" "$env:TEMP\gut" -Force; Copy-Item "$env:TEMP\gut\Gut-$v\addons\gut" 'C:\dev\juego\addons\gut' -Recurse  (nombre exacto del tag y de la carpeta sin verificar; comprobar en la pagina de releases). Luego activar el plugin en Project Settings > Plugins. Ejecutar: & $env:GODOT --headless -d -s --path C:\dev\juego addons/gut/gut_cmdln.gd -gdir=res://test -ginclude_subdirs -gexit`
  - https://github.com/bitwes/Gut/releases | MIT, gratis
- **GDScript-formatter (GDQuest)** 0.27.0 (25-sep-2026) (opcional): Formateador y linter de GDScript rapido (tree-sitter).
  - Instalacion: `winget install GDQuest.GDScript.Formatter   (alternativa: descargar gdscript-formatter-0.27.0-windows-x86_64.exe.zip, extraer y poner el exe en una carpeta del PATH)`
  - https://github.com/GDQuest/GDScript-formatter/releases | MIT, gratis
- **gdtoolkit (gdlint, gdformat, gdparse, gdradon)** 4.5.0 (9-oct-2025) (opcional): Linter/formateador/parser de GDScript en Python; comprobacion secundaria.
  - Instalacion: `python -m pip install --user "gdtoolkit==4.*"   (o: pipx install "gdtoolkit==4.*")`
  - https://pypi.org/project/gdtoolkit/ | MIT, gratis
- **gdUnit4** v6.2.1 (20-ago-2026; Godot 4.5 a 4.8.dev7) (opcional): Alternativa a GUT con scene runner y reportes HTML/JUnit.
  - Instalacion: `Descargar el release v6.2.1, copiar addons/gdUnit4 al proyecto y activar el plugin; setx GODOT_BIN C:\Tools\Godot\4.7.2\Godot_v4.7.2-stable_win64_console.exe ; ejecutar: .\addons\gdUnit4\runtest.cmd -a res://test -c`
  - https://github.com/godot-gdunit-labs/gdUnit4/releases | MIT, gratis
- **Coding-Solo/godot-mcp** npm @coding-solo/godot-mcp 0.1.1 (ultimo commit 16-abr-2026) (opcional): MCP ligero: lanzar editor, correr proyecto, leer salida de debug, crear escenas/nodos, gestionar UIDs.
  - Instalacion: `claude mcp add godot --scope project -e GODOT_PATH=C:\Tools\Godot\4.7.2\Godot_v4.7.2-stable_win64_console.exe -- cmd /c npx -y @coding-solo/godot-mcp   (comando oficial multiplataforma: claude mcp add godot -- npx @coding-solo/godot-mcp)`
  - https://github.com/Coding-Solo/godot-mcp | MIT, gratis
- **satelliteoflove/godot-mcp** v4+ del paquete npm (ultimo push 2-oct-2026); Godot 4.5+, Node 20+ (opcional): MCP con control de runtime: capturas, inyeccion de input, congelar/avanzar frames, estado JSON, profiler.
  - Instalacion: `npx @satelliteoflove/godot-mcp --install-addon C:\dev\juego ; activar Project > Project Settings > Plugins > Godot MCP ; claude mcp add godot-mcp --scope project -- cmd /c npx -y @satelliteoflove/godot-mcp   (linea claude derivada de la config JSON del README)`
  - https://github.com/satelliteoflove/godot-mcp | MIT, gratis
- **Godot AI (hi-godot/godot-ai)** v4.3.0 (3-oct-2026) (opcional): MCP de editor en vivo con 46 tools / 120+ operaciones; exige Godot 4.7+.
  - Instalacion: `Instalar uv; extraer el release a C:\dev\juego\addons\godot_ai\ ; activar el plugin; en el dock 'Godot AI' pulsar Configure junto a Claude Code (o copiar el comando de 'Run this manually').`
  - https://github.com/hi-godot/godot-ai/releases | MIT, gratis (telemetria opt-out: GODOT_AI_DISABLE_TELEMETRY=true)
- **uv (Astral)** ultima (opcional): Requisito solo si se usa Godot AI o GDAI MCP (lanza el servidor Python).
  - Instalacion: `powershell -ExecutionPolicy ByPass -c "irm https://astral.sh/uv/install.ps1 | iex"`
  - https://astral.sh/uv/ | Gratis, codigo abierto
- **GDAI MCP** 0.3.3 (Godot 4.2+; sin mencion de 4.7) (opcional): MCP de pago con capturas automaticas, errores del depurador y simulacion de input.
  - Instalacion: `Copiar addons/gdai-mcp-plugin-godot/ al proyecto, activar plugin 'GDAI MCP'; claude mcp add gdai-mcp uv run C:/dev/juego/addons/gdai-mcp-plugin-godot/gdai_mcp_server.py`
  - https://gdaimcp.com/ | 19 USD pago unico, propietario
- **Visual Studio Code + extension godot-tools** godot-tools 2.7.1 (opcional): Editor externo con LSP, depurador GDScript y resaltado de .tscn/.tres.
  - Instalacion: `winget install --id Microsoft.VisualStudioCode -e ; code --install-extension geequlim.godot-tools ; ajustar godotTools.editorPath.godot4 a C:\Tools\Godot\4.7.2\Godot_v4.7.2-stable_win64.exe`
  - https://marketplace.visualstudio.com/items?itemName=geequlim.godot-tools | Extension MIT, gratis
- **butler (itch.io)** LATEST (opcional): Subir builds de Windows y Web a itch.io desde la terminal o CI.
  - Instalacion: `Invoke-WebRequest 'https://broth.itch.zone/butler/windows-amd64/LATEST/archive/default' -OutFile "$env:TEMP\butler.zip"; Expand-Archive "$env:TEMP\butler.zip" 'C:\Tools\butler' -Force; anadir C:\Tools\butler al PATH de usuario; butler login`
  - https://broth.itch.zone/butler/windows-amd64/LATEST/archive/default | MIT, gratis
- **Phantom Camera** v0.11.0.3 (2026-07-19) (opcional): Camara 2D con modo Group/Framed y zoom para encuadrar 2-4 luchadores.
  - Instalacion: `Descargar el release v0.11.0.3, copiar addons/phantom_camera al proyecto y activar el plugin en Project Settings > Plugins.`
  - https://github.com/ramokz/phantom-camera/releases | MIT, gratis
- **Godot State Charts** v0.22.5 (25-jun-2026, fix de compatibilidad 4.7) (opcional): Maquinas de estado visuales para los estados del luchador (idle, aire, golpeado, habilidad).
  - Instalacion: `Descargar el release v0.22.5, copiar addons/godot_state_charts al proyecto y activar el plugin.`
  - https://github.com/derkork/godot-statecharts/releases | Gratis, codigo abierto (licencia no confirmada en esta sesion)
- **firebelley/godot-export (GitHub Action) o imagen barichello/godot-ci:4.7.2** godot-export v8.0.0 (28-may-2026) / godot-ci tag 4.7.2 (opcional): Export automatico en GitHub Actions (Windows, Web) y deploy a itch.io.
  - Instalacion: `Sin instalacion local: anadir .github/workflows/export.yml con 'uses: firebelley/godot-export@v8.0.0' en ubuntu-latest, o 'container: barichello/godot-ci:4.7.2'.`
  - https://github.com/firebelley/godot-export | MIT, gratis
- **Git LFS** incluido normalmente con Git for Windows 2.50 (opcional): Versionar binarios grandes (png, wav, ogg) si el arte crece.
  - Instalacion: `git lfs install`
  - https://git-lfs.com/ | MIT, gratis

## Lo que debe aportar el usuario

- Ruta exacta del zip de Godot ya descargado (por ejemplo C:\Users\erick\Downloads\Godot_v4.7.2-stable_win64.exe.zip) y confirmacion de que es la build estandar win64, no la mono.
- Carpeta donde vivira el proyecto (sin espacios ni acentos, por ejemplo C:\dev\stick-smash) y nombre del juego.
- Decision: se quiere version Web (itch.io en navegador) ademas de Windows? Determina el renderer (Compatibility) y descarta addons GDExtension.
- Cuenta de GitHub con 'gh auth login' hecho y nombre del repositorio (publico o privado) si se quiere remoto y CI.
- Cuenta de itch.io, URL usuario/juego y ejecutar 'butler login' en persona (la clave API no debe darsela al agente; para CI se guarda como secreto BUTLER_API_KEY).
- Si se apunta a Steam: cuenta de Steamworks, datos fiscales/bancarios y el pago de 100 USD por app (tramite personal del usuario).
- Mandos disponibles para probar 2-4 jugadores (cuantos y de que tipo) y el esquema de teclado compartido deseado.
- Abrir el editor de Godot una vez para: aceptar la importacion inicial, instalar export templates (Windows y Web) y crear los presets de export 'Windows Desktop' y 'Web'.
- Decision sobre MCP: ninguno (recomendado al inicio), uno gratuito (satelliteoflove o godot-ai) o de pago (GDAI 19 USD / Godot MCP Pro 15 USD).
- Confirmar si VS Code esta instalado o si se trabajara solo con el editor de Godot.
- Permiso explicito para que el agente instale herramientas (pip, winget, npx) y modifique el PATH de usuario.

## Riesgos

- **Godot devuelve exit code 0 aunque haya errores de script en tiempo de ejecucion, y --check-only da falsos errores con autoloads (dato de fuentes secundarias).**
  - Mitigacion: Nunca confiar en el exit code: usar --log-file y buscar 'SCRIPT ERROR', 'ERROR:', 'Parse Error'; anadir un Logger propio (OS.add_logger, 4.5+) que escriba errores a un archivo y haga quit con codigo distinto de 0 via get_tree().quit(1). Verificar el comportamiento real en el primer hito.
- **No hay capturas en --headless; las corridas con ventana abren una ventana real en el escritorio del usuario y dependen de GPU/driver.**
  - Mitigacion: Separar dos modos: headless para logica/tests/estado JSON y 'visual' con --resolution 1280x720 --position 40,40 --quit-after N para PNG. Mantener N pequeno y cerrar siempre con quit.
- **gdtoolkit sin mantenimiento desde octubre de 2025: puede fallar al parsear sintaxis nueva o formatear mal.**
  - Mitigacion: Usarlo solo como comprobacion secundaria; commit antes de formatear; preferir GDScript-formatter 0.27.0 y los warnings del motor; si gdparse falla en un archivo valido para Godot, excluirlo.
- **GDScript-formatter es 0.x con releases muy frecuentes; puede cambiar el estilo o introducir regresiones.**
  - Mitigacion: Fijar la version (0.27.0), ejecutar --check en vez de reescribir a ciegas, y validar con Godot (--headless --import) despues de formatear.
- **.tscn/.tres escritos a mano con errores (id inexistente, sub_resource fuera de orden, parent incorrecto, UID inventado duplicado) producen escenas rotas o warnings dificiles de rastrear.**
  - Mitigacion: Omitir uid y unique_id al escribir a mano, validar cada escena con --import y una corrida de carga, mantener escenas pequenas y componer por instancias; alternativa: generar escenas por codigo.
- **Olvidar los .uid al crear, mover o borrar scripts desde la terminal rompe referencias uid:// al clonar.**
  - Mitigacion: Tras crear scripts ejecutar --headless --import y revisar git status; usar git mv para .gd y .gd.uid juntos; nunca poner *.uid en .gitignore.
- **Cambio de 4.7: teclado y raton ya no usan device 0; tutoriales y codigo de multijugador local anteriores a 4.7 asignan mal los dispositivos.**
  - Mitigacion: Disenar la asignacion de jugadores con InputEvent.DEVICE_ID_KEYBOARD / DEVICE_ID_MOUSE y los ids de joypad de Input.get_connected_joypads(); cubrirlo con un test.
- **Cambios de defaults en 4.7 (stretch mode canvas_items, lineas sin feather, font hinting) hacen que ejemplos antiguos se vean distinto.**
  - Mitigacion: Fijar explicitamente en project.godot display/window/stretch/mode, aspect y tamano de viewport; revisar grosores de draw_line en los stickmen.
- **Addons GDExtension (LimboAI, Debug Draw 3D) complican o impiden el export Web.**
  - Mitigacion: Usar solo addons GDScript puro si hay objetivo web; si se necesita un GDExtension, comprobar que trae binario web y que el hosting envia COOP/COEP.
- **Servidores MCP de terceros ejecutan codigo en el editor/juego: Coding-Solo tuvo dos fixes de RCE en 2026, godot-ai envia telemetria por defecto, y el auto-reload de scripts del editor puede interferir con sesiones del agente.**
  - Mitigacion: No instalar MCP hasta necesitarlo; usar siempre la ultima version; registrar con scope project; definir GODOT_AI_DISABLE_TELEMETRY=true si se usa godot-ai; no exponer puertos fuera de loopback.
- **gdUnit4 bloquea headless y su simulacion de input no funciona en headless.**
  - Mitigacion: Usar GUT como framework principal; si se usa gdUnit4, correr sin --headless en la maquina local o con --ignoreHeadlessMode solo para tests sin input.
- **La Asset Library integrada sirve GUT 9.6.x (para Godot 4.6), no la 9.7.1 de 4.7.**
  - Mitigacion: Descargar GUT 9.7.1 desde los releases de GitHub (rama godot_4_7) y copiar addons/gut manualmente.
- **PowerShell 5.1: '2>&1' con exe nativos envuelve stderr en ErrorRecord y '&&' no existe; puede dar falsos fallos al agente.**
  - Mitigacion: Usar --log-file para capturar salida, encadenar con ';' e 'if ($?)', o ejecutar Godot desde la herramienta Bash (Git Bash) con "$GODOT" ... 2>&1 | tee.
- **Version de export templates distinta a la del editor impide exportar; el tpz completo pesa 1.22 GB.**
  - Mitigacion: Instalar templates 4.7.2 exactos desde Editor > Manage Export Templates marcando solo Windows y Web; no actualizar el editor sin actualizar templates.
- **Algunos datos no se pudieron confirmar en fuente primaria: estructura interna del tpz y nombre de carpeta 4.7.2.stable, config_version de project.godot, estado del formateador oficial de GDScript, espera de 30 dias de Steam, necesidad de --import antes de GUT, y licencias de State Charts/LimboAI/Beehave.**
  - Mitigacion: Tratar esos puntos como hipotesis y comprobarlos al ejecutar (primer export, primer test, lectura de LICENSE de cada addon) antes de fijarlos en el plan.

## Verificacion adversarial

- **[confirmed]** 1. Godot 4.7.2-stable se publico el 18-ago-2026 y es la ultima estable a 7-oct-2026; 4.8 solo tiene builds dev (ultima 4.8-dev7 del 29-sep-2026); 4.7-stable salio el 18-jun-2026.
  - Correccion: Confirmado con matiz de fecha: API de GitHub godot-builds da 4.7.2-stable published_at 2026-08-18T15:56:46Z (prerelease=false) y /releases/latest devuelve 4.7.2-stable; 4.7-stable 2026-06-18T11:50:23Z. El tag 4.7.2-stable del repo godotengine/godot apunta al commit ed1daf0bf001b61586d9930840f2f1394092c079. 4.8-dev7: godotengine.org/download/archive lo fecha 29-sep-2026, pero el release de GitHub godot-builds se publico el 2026-10-01T14:33:18Z (commit c971f93e7). No existe 4.7.3 ni 4.8 beta/rc/stable en el archivo oficial.
  - Fuente: https://api.github.com/repos/godotengine/godot-builds/releases/latest
- **[confirmed]** 2. GUT (bitwes/Gut, MIT) 9.7.1 es la version para Godot 4.7.x (rama godot_4_7); se ejecuta con 'godot -d -s --path <proyecto> addons/gut/gut_cmdln.gd'; exit code 0 si todo pasa, 1 si algo falla.
  - Correccion: Confirmado. README: tabla '9.7.1 (godot_4_7 branch) -> 4.7.x'; OJO: la rama main es para Godot 4.6.x, NO clonar main ni bajar el zip de main. Tag exacto 'v9.7.1' publicado 2026-07-10 (zipball https://api.github.com/repos/bitwes/Gut/zipball/v9.7.1). Docs CLI: comando literal 'godot -d -s --path "$PWD" addons/gut/gut_cmdln.gd' y '0 will be returned if all tests pass and 1 will be returned if any fail'. Opciones confirmadas: -gdir, -ginclude_subdirs, -gexit, -gconfig (default res://.gutconfig.json), -gjunit_xml_file, -gexit_on_success. NO confirmado: la doc CLI no menciona --headless ni la necesidad de 'godot --headless --import' previo; hay que probarlo en local. Nombre de carpeta 'Gut-9.7.1' dentro del zip del tag es convencion de GitHub, no verificado directamente.
  - Fuente: https://gut.readthedocs.io/en/latest/Command-Line.html
- **[confirmed]** 3. La ultima version de gdtoolkit en PyPI es 4.5.0 (9-oct-2025); no existe 4.6 ni 4.7.
  - Correccion: Confirmado: PyPI JSON info.version=4.5.0 (2025-10-09), anteriores 4.3.4, 4.3.3, 4.3.2, 4.3.1; licencia MIT. Repo Scony/godot-gdscript-toolkit pushed_at 2025-10-09T14:26:40Z (sin commits desde hace un ano, no archivado, 52 issues abiertos). NO verificado: que gdtoolkit 4.5.0 parsee toda la sintaxis GDScript de 4.7; tratar gdlint/gdformat como opcional y no bloquear el flujo si falla el parser.
  - Fuente: https://pypi.org/pypi/gdtoolkit/json
- **[confirmed]** 4. En Godot 4, --headless usa render Dummy; get_viewport().get_texture().get_image() no produce imagen (null) y no se pueden tomar capturas en headless.
  - Correccion: Confirmado combinando fuentes: docs 4.7 definen --headless como '--display-driver headless --audio-driver Dummy'. En el codigo 4.7-stable servers/rendering/dummy/storage/texture_storage.h, render_target_create() y render_target_get_texture() devuelven RID() vacio y texture_2d_get() devuelve Ref<Image>() nulo si la textura no existe; por tanto la textura del viewport no tiene imagen. Reportes de comunidad coinciden. La doc oficial no lo dice textualmente ('returns null' sale del codigo fuente, no de la doc). Consecuencia: capturas y --write-movie requieren ejecutar con ventana real (sin --headless).
  - Fuente: https://raw.githubusercontent.com/godotengine/godot/4.7-stable/servers/rendering/dummy/storage/texture_storage.h
- **[confirmed]** 5. Desde Godot 4.6 los .tscn ya no escriben load_steps (deprecado, se ignora) y cada nodo guarda unique_id; el formato sigue siendo format=3.
  - Correccion: Confirmado en la doc 4.7 del formato TSCN: load_steps 'now deprecated and should be ignored if present' (solo en escenas guardadas antes de 4.6); unique_id 'only present in scenes saved with Godot 4.6 or later' (no garantizado); cabecera ejemplo: [gd_scene format=3 uid="uid://cecaux1sm7mo0"]. Implicacion para el agente: al escribir .tscn a mano NO poner load_steps y puede omitir unique_id (el editor lo anade al guardar, generando diff).
  - Fuente: https://docs.godotengine.org/en/4.7/engine_details/file_formats/tscn.html
- **[confirmed]** 6. Desde Godot 4.4 los .gd y .gdshader generan un .uid hermano que debe versionarse; .godot/ se ignora; los .import se versionan.
  - Correccion: Confirmado lo de .uid (articulo oficial: se generan al guardar script o shader; '*.uid should not be added to .gitignore') y lo de ignorar .godot/ (doc 4.7 de VCS). La doc 4.7 tambien manda ignorar *.translation y recomienda en Windows 'git config --global core.autocrlf input'. Lo de versionar .import no aparece textual en la pagina consultada (se deduce de que solo se excluyen .godot/ y *.translation); confianza media en esa parte. Ademas: export_presets.cfg SI se versiona; .godot/export_credentials.cfg NO.
  - Fuente: https://godotengine.org/article/uid-changes-coming-to-godot-4-4/
- **[confirmed]** 7. Coding-Solo/godot-mcp (MIT, npm @coding-solo/godot-mcp) se registra con 'claude mcp add godot -- npx @coding-solo/godot-mcp', ofrece launch_editor, run_project, get_debug_output, stop_project y no tiene herramienta de captura.
  - Correccion: Confirmado: comando literal del README; herramientas: launch_editor, run_project, get_debug_output, stop_project, get_godot_version, list_projects, get_project_info, create_scene, add_node, load_sprite, export_mesh_library, save_scene, get_uid, update_project_uids; ninguna de screenshot. npm dist-tags.latest=0.1.1 (unica version, publicada 2026-02-03), MIT. Ultimo commit 2026-04-16 (fix de RCE por instanciacion arbitraria de GDScript en add_node/create_scene: el paquete npm 0.1.1 de febrero es ANTERIOR a ese fix; si se usa, instalar desde el repo o asumir el riesgo). El README no declara versiones de Godot soportadas (solo 'UID Management for Godot 4.4+'); compatibilidad con 4.7 no declarada. En Windows nativo la doc de Claude Code exige envolver npx con 'cmd /c'. GODOT_PATH es la variable para fijar el ejecutable.
  - Fuente: https://raw.githubusercontent.com/Coding-Solo/godot-mcp/main/README.md
- **[confirmed]** 8. El export Web de Godot 4 solo admite Compatibility (WebGL 2.0), no exporta C#, y las GDExtensions requieren compilacion web + cabeceras COOP/COEP.
  - Correccion: Confirmado en doc 4.7: 'Godot 4 can only target WebGL 2.0 (using the Compatibility rendering method). Forward+/Mobile are not supported on the web platform'; 'Projects written in C# using Godot 4 currently cannot be exported to the web'; Extensions Support: 'GDExtensions still need to be specifically compiled for the web platform' y 'Like thread support, enabling this feature requires the use of cross-origin isolation headers' (COOP same-origin / COEP require-corp). Export monohilo es el default recomendado (compatible con itch.io sin cabeceras). Existe opcion PWA que simula las cabeceras via service worker. Limitaciones extra: efectos de audio no soportados en modo sample por defecto; gamepads no detectados hasta pulsar un boton.
  - Fuente: https://docs.godotengine.org/en/4.7/tutorials/export/exporting_for_web.html
- **[confirmed]** Herramienta: Godot 4.7.2 win64 zip contiene Godot_v4.7.2-stable_win64.exe y Godot_v4.7.2-stable_win64_console.exe; script de extraccion a C:\Tools\Godot\4.7.2 con variables GODOT/GODOT_BIN.
  - Correccion: Verificado leyendo (sin extraer) el zip local C:\Users\erick\Downloads\Godot_v4.7.2-stable_win64.exe.zip: exactamente 2 entradas en la raiz, Godot_v4.7.2-stable_win64.exe (180.858.888 bytes) y Godot_v4.7.2-stable_win64_console.exe (198.152 bytes); tamano del zip 86.013.866 bytes, identico al asset de GitHub (descarga integra). Los nombres del script son correctos. Avisos: (a) las variables puestas con SetEnvironmentVariable(...,'User') y el PATH NO existen en el proceso/terminal ya abierto ni en la sesion actual de Claude Code: hay que reiniciar terminal/Claude Code o usar la ruta absoluta; (b) el console.exe es un wrapper que necesita el exe GUI al lado. winget-pkgs si tiene manifests/g/GodotEngine/GodotEngine/4.7.2.
  - Fuente: https://api.github.com/repos/godotengine/godot-builds/releases/tags/4.7.2-stable
- **[uncertain]** Herramienta: export templates 4.7.2 (tpz completo 1.22 GB); instalacion por Editor > Manage Export Templates marcando Windows y Web > Install Selected Templates; manual a %APPDATA%\Godot\export_templates\4.7.2.stable.
  - Correccion: Existe el asset Godot_v4.7.2-stable_export_templates.tpz pero pesa 1.281.349.702 bytes (1,28 GB decimales / 1,19 GiB), no 1,22 GB. La doc 4.7 confirma 'Editor > Manage Export Templates...', seleccion de plataformas/arquitecturas e 'Install Selected Templates' (o instalar desde TPZ). Confirmado que los datos del editor en Windows estan en %APPDATA%\Godot\. NO verificado en esta sesion: nombre exacto de subcarpeta 'export_templates\4.7.2.stable' ni que el tpz contenga carpeta raiz 'templates/' (convencion historica, probable). Usar la via del editor; si se hace manual, comprobar que exista version.txt con '4.7.2.stable'. Expand-Archive de PowerShell 5.1 solo acepta extension .zip (el script ya renombra a .zip, correcto).
  - Fuente: https://docs.godotengine.org/en/4.7/tutorials/export/exporting_projects.html
- **[refuted]** Herramienta: GDScript-formatter (GDQuest) 0.27.0 del 25-sep-2026, instalable con 'winget install GDQuest.GDScript.Formatter', MIT.
  - Correccion: La version 0.27.0 (2026-09-25T13:34:13Z), el asset gdscript-formatter-0.27.0-windows-x86_64.exe.zip, la licencia MIT y el id winget GDQuest.GDScript.Formatter existen. PERO winget-pkgs solo tiene las versiones 0.20.1 y 0.25.0: 'winget install GDQuest.GDScript.Formatter' instala 0.25.0, NO 0.27.0. Para 0.27.0 hay que bajar el zip del release y poner el exe en el PATH (o 'scoop install extras/gdscript-formatter', version no verificada). CLI confirmada: 'gdscript-formatter archivo.gd', '--check' (exit 1 si hay cambios), '--verify-structure', '--reorder-code', subcomando 'lint'. Proyecto 0.x con releases cada pocos dias (0.25.0 6-sep, 0.26.0 13-sep, 0.26.1 15-sep, 0.26.2 20-sep, 0.27.0 25-sep): fijar version y hacer commit antes de formatear.
  - Fuente: https://github.com/microsoft/winget-pkgs/tree/master/manifests/g/GDQuest/GDScript/Formatter
- **[confirmed]** Herramienta: gdUnit4 v6.2.1 (20-ago-2026) soporta Godot 4.5 a 4.8.dev7; se ejecuta con addons\gdUnit4\runtest.cmd -a res://test -c y GODOT_BIN; bloquea headless salvo --ignoreHeadlessMode; MIT.
  - Correccion: Confirmado con matices: release v6.2.1 publicado 2026-08-20T11:42:50Z; tabla del README 'master (v6.2.1): v4.5, v4.5.1, v4.5.2, v4.6, v4.6.1, v4.6.2, v4.6.3, v4.7, v4.7.1, v4.8.dev7' (4.7.2 NO aparece listado explicitamente, aunque es release de mantenimiento). El release v6.2.1 NO trae assets zip (assets vacio en la API): usar el zip de codigo fuente del tag o la AssetLib. Flags: -a/--add, -c/--continue; exit codes 0 = ok, 100 = fallos, 101 = warnings (distinto de GUT). Headless 'not supported' (InputEvents/UI del scene runner), bypass --ignoreHeadlessMode. En Windows pide HKCU\Console\VirtualTerminalLevel=1 para colores ANSI. 'setx GODOT_BIN' solo afecta a terminales nuevas. Recomendacion: elegir UN framework (GUT), no instalar ambos.
  - Fuente: https://raw.githubusercontent.com/godot-gdunit-labs/gdUnit4/master/README.md
- **[uncertain]** Herramienta: comando Windows 'claude mcp add godot --scope project -e GODOT_PATH=... -- cmd /c npx -y @coding-solo/godot-mcp'.
  - Correccion: La doc de Claude Code confirma: sintaxis 'claude mcp add [options] <name> -- <command> [args...]', alias -e/--env y -s/--scope validos, scopes local/project/user (project escribe .mcp.json en la raiz del proyecto), y que en Windows nativo los servidores npx requieren 'cmd /c'. Todos los ejemplos oficiales ponen las opciones ANTES del nombre (p.ej. 'claude mcp add --scope project --env K=V --transport stdio nombre -- cmd /c npx -y paquete'); el orden propuesto (opciones despues del nombre) no esta documentado: usar el orden oficial con --transport stdio entre --env y el nombre, y verificar con 'claude mcp list'.
  - Fuente: https://code.claude.com/docs/en/mcp
- **[confirmed]** Herramienta: satelliteoflove/godot-mcp (MIT), paquete npm v4+, ultimo push 2-oct-2026, Godot 4.5+, Node 20+, 'npx @satelliteoflove/godot-mcp --install-addon <proyecto>', plugin 'Godot MCP', con capturas e inyeccion de input.
  - Correccion: Confirmado: README 'Godot 4.5+ (the addon uses the Logger class introduced in 4.5)', 'Node.js 20+', comando --install-addon literal, activar en Project > Project Settings > Plugins > Godot MCP, config JSON command npx args ['-y','@satelliteoflove/godot-mcp']. 21 herramientas: screenshots, run/stop, inyeccion de input (acciones, joypad, teclado, raton), congelar tiempo y avanzar frames, ejecutar GDScript en el juego. npm latest=4.1.11, engines node>=20, MIT. Repo pushed_at 2026-10-02T22:35:26Z, 172 estrellas (proyecto pequeno, un solo mantenedor). El README no menciona 4.7 explicitamente. La linea 'claude mcp add ... cmd /c npx' es derivada, no esta en el README.
  - Fuente: https://raw.githubusercontent.com/satelliteoflove/godot-mcp/main/README.md
- **[confirmed]** Herramienta: Godot AI (hi-godot/godot-ai) v4.3.0 del 3-oct-2026, MIT, requiere Godot 4.7+ y uv, addon en addons/godot_ai/, dock 'Godot AI' con boton Configure, telemetria opt-out con GODOT_AI_DISABLE_TELEMETRY=true.
  - Correccion: Confirmado: release v4.3.0 publicado 3-oct-2026 (assets godot-ai-plugin.zip y godot-ai-v4-plugin.zip + firmas); README: 'Godot 4.7+ within the 4.x line for Godot AI v4', uv (uvx) para el servidor Python, extraer a your-project/addons/godot_ai/, activar plugin 'Godot AI', boton Configure del dock genera el comando para Claude Code; telemetria (UUID de instalacion, evento, duracion, plataforma, version) desactivable con GODOT_AI_DISABLE_TELEMETRY=true o DISABLE_TELEMETRY=true. Ritmo de releases muy alto (5 releases entre 22-sep y 3-oct-2026): fijar version.
  - Fuente: https://raw.githubusercontent.com/hi-godot/godot-ai/main/README.md
- **[confirmed]** Herramienta: uv se instala con powershell -ExecutionPolicy ByPass -c "irm https://astral.sh/uv/install.ps1 | iex".
  - Correccion: Comando literal confirmado en la doc oficial. Alternativa mas auditable: 'winget install --id=astral-sh.uv -e'. Licencia no verificada en esta sesion.
  - Fuente: https://docs.astral.sh/uv/getting-started/installation/
- **[confirmed]** Herramienta: GDAI MCP 0.3.3, Godot 4.2+, 19 USD pago unico, propietario; 'claude mcp add gdai-mcp uv run <ruta>/addons/gdai-mcp-plugin-godot/gdai_mcp_server.py'.
  - Correccion: Confirmado: '$19 one-time payment', 'Godot 4.2+', v0.3.3, carpeta addons/gdai-mcp-plugin-godot/, plugin 'GDAI MCP', comando Claude Code literal, requiere uv; incluye capturas del editor y del juego y simulacion de input. Sin mencion explicita de 4.7 (compatibilidad no garantizada; es de pago, no prioritario).
  - Fuente: https://gdaimcp.com/docs/installation
- **[confirmed]** Herramienta: VS Code + extension godot-tools 2.7.1 (id geequlim.godot-tools), ajuste godotTools.editorPath.godot4.
  - Correccion: Confirmado: release 2.7.1 publicado 2026-06-17T21:23:32Z en godotengine/godot-vscode-plugin; id geequlim.godot-tools; ajuste godotTools.editorPath.godot4; existe godotTools.lsp.headless (LSP sin ventana con Godot >4.2). El id winget Microsoft.VisualStudioCode no se verifico aqui. Es opcional si el desarrollo lo hace Claude Code.
  - Fuente: https://api.github.com/repos/godotengine/godot-vscode-plugin/releases?per_page=4
- **[confirmed]** Herramienta: butler (itch.io) desde https://broth.itch.zone/butler/windows-amd64/LATEST/archive/default, MIT.
  - Correccion: La doc oficial de butler da el patron https://broth.itch.zone/butler/<canal>/LATEST/archive/default (ejemplo con linux-amd64; windows-amd64 por sustitucion de canal, no listado textualmente en la pagina leida). Instalacion Windows: extraer zip, anadir carpeta al PATH, 'butler version', 'butler login' (abre navegador: lo hace el usuario). Repo itchio/butler licencia MIT, activo (push 2026-10-06).
  - Fuente: https://itch.io/docs/butler/installing.html
- **[uncertain]** Herramienta: Phantom Camera v0.11.0.3 (2026-07-19), MIT, con soporte 4.7 confirmado.
  - Correccion: Existe v0.11.0.3 (2026-07-19) y corrige un problema aparecido con Godot 4.7.1 (faltaba Engine.unregister_singleton de PhantomCameraManager; error 'Node not found: "PhantomCameraManager" (relative to "/root")', PR #669 / issue #666). Las notas dicen que parte del arreglo estaba 'pending a PR merge on Godot's side' y no confirman 4.7.2; no pude verificar si 4.7.2 lo incluye. Licencia MIT no verificada en esta sesion. Para un juego tipo Smash con camara que encuadra a 2-4 jugadores, una Camera2D propia (promedio de posiciones + zoom por bounding box) evita la dependencia.
  - Fuente: https://api.github.com/repos/ramokz/phantom-camera/releases/tags/v0.11.0.3
- **[confirmed]** Herramienta: Godot State Charts v0.22.5 (25-jun-2026, fix de compatibilidad 4.7), licencia no confirmada.
  - Correccion: CHANGES.md: '[0.22.5] - 2026-06-25: Fixed a type hint to ensure compatibility with Godot 4.7'. El release de GitHub figura publicado el 2026-06-26. Licencia: MIT (API de GitHub, spdx_id MIT), queda resuelto lo de 'licencia no confirmada'. Sin commits desde 2026-06-26.
  - Fuente: https://raw.githubusercontent.com/derkork/godot-statecharts/main/CHANGES.md
- **[confirmed]** Herramienta: firebelley/godot-export v8.0.0 (28-may-2026) e imagen barichello/godot-ci:4.7.2 existen.
  - Correccion: Confirmado: godot-export v8.0.0 publicado 2026-05-28 (bump a Node 24); Docker Hub barichello/godot-ci tiene tag 4.7.2 (2026-08-18T23:51:41Z) y mono-4.7.2. CI es opcional para un desarrollador solo.
  - Fuente: https://hub.docker.com/v2/repositories/barichello/godot-ci/tags?page_size=15&ordering=last_updated
- **[uncertain]** Herramienta: Git LFS viene incluido con Git for Windows 2.50; basta 'git lfs install'.
  - Correccion: No verificado en fuente primaria en esta sesion. Comprobar en la maquina con 'git lfs version' antes de planificar; si falta: 'winget install GitHub.GitLFS' (id no verificado). La doc 4.7 de Godot recomienda configurar LFS y .gitattributes ANTES del primer commit de binarios para evitar migraciones.
  - Fuente: https://docs.godotengine.org/en/4.7/tutorials/best_practices/version_control_systems.html
- **[confirmed]** Resumen: flags CLI de Godot 4.7 --headless, --import, --quit-after N, --log-file, --scene, --fixed-fps, --write-movie, --export-release existen.
  - Correccion: Todos presentes en la doc 4.7: --import ('Starts the editor, waits for any resources to be imported, and then quits. Implies --editor and --quit'), --quit-after ('Quit after the given number of iterations'), --log-file, --scene ('Path or UID of a scene'), --fixed-fps ('disables real-time synchronization'), --write-movie (.avi o .png), --export-release/--export-debug/--export-pack (el nombre del preset debe coincidir con export_presets.cfg y requieren templates instalados), --check-only (con --script), --debug-collisions, --time-scale, --resolution, --position, --windowed, --disable-render-loop, --rendering-method (forward_plus|mobile|gl_compatibility).
  - Fuente: https://docs.godotengine.org/en/4.7/tutorials/editor/command_line_tutorial.html
- **[uncertain]** Resumen: Godot suele devolver exit code 0 aunque haya errores de script, asi que hay que leer el log.
  - Correccion: La doc oficial 4.7 de linea de comandos no habla de exit codes. Solo fuentes secundarias lo afirman (y anaden que un error de runtime puede dejar el proceso colgado si nunca se llega a quit()). Plausible pero sin fuente primaria: validar con un experimento local y, en todo caso, usar siempre --quit-after N o timeout y buscar en el log 'SCRIPT ERROR', 'Parse Error', 'ERROR:'.
  - Fuente: https://docs.godotengine.org/en/4.7/tutorials/editor/command_line_tutorial.html
- **[uncertain]** Resumen: export Windows sin rcedit desde 4.5; Steam Direct cuesta 100 USD por app.
  - Correccion: Steam Direct: confirmado '$100 USD (or equivalent) fee for each new app', recuperable al superar 1.000 USD de ingresos ajustados (https://partner.steamgames.com/doc/gettingstarted/appfee). rcedit: la doc 4.7 de export Windows ya no menciona rcedit y dice que Godot convierte el icono del proyecto a ICO automaticamente, lo cual es coherente, pero el dato 'desde 4.5' no lo pude confirmar en fuente primaria.
  - Fuente: https://docs.godotengine.org/en/4.7/tutorials/export/exporting_for_windows.html

### Huecos detectados

- Variables de entorno y sesion: GODOT/GODOT_BIN/PATH puestas a nivel 'User' (o con setx) no existen en la terminal ni en la sesion de Claude Code ya abiertas; el plan debe incluir reiniciar Claude Code o usar siempre la ruta absoluta C:\Tools\Godot\4.7.2\Godot_v4.7.2-stable_win64_console.exe. Tampoco se trato el quoting de rutas Windows desde la herramienta Bash (Git Bash) frente a PowerShell.
- Bucle de verificacion visual del agente sin MCP: no se especifica el mecanismo concreto para capturas con ventana real (autoload de debug que haga get_viewport().get_texture().get_image().save_png('user://shot.png') tras N frames, o --write-movie a PNG con --fixed-fps, mas --resolution/--position) ni donde cae user:// en Windows (%APPDATA%\Godot\app_userdata\<proyecto>). Sin esto el agente no puede comprobar ragdoll, knockback ni arte.
- Orden de arranque en CLI/CI: falta dejar explicito que tras clonar o crear archivos nuevos hay que ejecutar 'godot --headless --import --path <proyecto>' para generar .godot/ (cache de class_name e imports) antes de lanzar GUT o --export-release; la doc de GUT no lo cubre y no se verifico experimentalmente.
- Comportamiento de exit codes y cuelgues de Godot ante errores de script: solo hay fuentes secundarias. Falta un experimento local (script con error de parseo y con error de runtime) para fijar la regla de deteccion (grep de 'SCRIPT ERROR'/'ERROR:' en --log-file y timeout obligatorio).
- Seguridad de los servidores MCP: Coding-Solo/godot-mcp tuvo un fix de RCE el 16-abr-2026 y el paquete npm 0.1.1 es del 3-feb-2026 (anterior al fix); satelliteoflove y godot-ai exponen ejecucion de GDScript arbitrario en el juego. Falta decidir uno solo, fijar version exacta (no 'npx -y' flotante) y valorar si hace falta MCP en absoluto.
- winget va por detras en GDScript-formatter (0.25.0 frente a 0.27.0) y el formatter es 0.x con releases cada pocos dias: falta politica de pin de versiones de todas las herramientas y addons (registrar versiones en un archivo del repo, addons vendorizados en git).
- Elegir un unico framework de tests: se proponen GUT y gdUnit4 a la vez (exit codes distintos: GUT 0/1, gdUnit4 0/100/101; gdUnit4 no soporta headless). Falta la decision y como testear fisica (ragdoll, knockback) de forma determinista: physics ticks fijos, --fixed-fps, semillas, await de physics_frame.
- Motor de fisica 2D para ragdoll activo: no se investigo si usar Godot Physics 2D o el addon Rapier 2D (godot-rapier-2d) y su compatibilidad con 4.7 y con export Web (es GDExtension: en Web exige build web + cabeceras COOP/COEP, lo que complica itch.io). Es una decision de herramienta que condiciona el export.
- Decision de renderer desde el dia 1: si se quiere export Web hay que crear el proyecto con renderer Compatibility (gl_compatibility); no se menciona ni el impacto en shaders/efectos 2D ni el portatil con grafica hibrida (iGPU AMD + RTX 4050).
- Herramientas de arte y audio para 'arte propio' no cubiertas: editor vectorial/pixel (Inkscape, Krita, Aseprite de pago o LibreSprite, Pixelorama hecho en Godot), SFX (jsfxr, ChipTone, Audacity), musica, fuentes con licencia; ni el pipeline de importacion (SVG a que escala, filtros de textura, atlas).
- Pruebas de multijugador local 2-4 jugadores: no se cubre como probar con un solo desarrollador (mandos reales, mapeo por device id en InputMap, inyeccion de input con Input.parse_input_event, 'Debug > Customize Run Instances'), ni herramientas de mando en Windows (Steam Input, drivers de mandos, deteccion SDL).
- Configuracion de Claude Code para el proyecto: falta CLAUDE.md con convenciones Godot (no escribir load_steps, no inventar uid, nunca editar .godot/), allowlist de permisos para los comandos de godot/gut, hooks post-edicion (formatter + 'godot --headless --check-only -s'), y si existe un LSP de GDScript utilizable por el agente (puerto LSP del editor, godotTools.lsp.headless).
- Configuracion Git concreta ausente: .gitignore exacto (.godot/, *.translation, export_credentials, builds/), .gitattributes (eol=lf, patrones LFS), 'git config core.autocrlf input', comprobar 'git lfs version', creacion del repo con gh, y evitar carpetas sincronizadas por OneDrive o rutas con espacios/acentos.
- Publicacion en Windows: no se trata SmartScreen/Defender con exe sin firmar, firma de codigo (SignTool/osslsigncode), opcion de PCK embebido, ni las obligaciones de licencia (incluir texto MIT de Godot y licencias de terceros de los addons en creditos).
- Prueba local del export Web: falta como servirlo (boton 'Run in Browser' del editor o servidor local), opcion de threads vs monohilo, 'SharedArrayBuffer support' de itch.io, tamano de descarga y limitaciones de audio/gamepad en navegador para un juego de 4 mandos.
- Riesgo legal/IP no mencionado: recrear 'Stick Fight: The Game' exige nombre, arte, niveles y sonidos propios; no reutilizar assets ni marca de Landfall si se va a publicar en itch.io o Steam.
- Compatibilidad real con 4.7.2 sin confirmar para varios addons: gdUnit4 lista hasta 4.7.1; Phantom Camera v0.11.0.3 menciona un arreglo pendiente en el lado de Godot; LimboAI v1.8.1 y Beehave v2.9.3 no fueron verificados en esta pasada; gdtoolkit 4.5.0 no se probo contra sintaxis 4.7. Todo addon debe pasar una prueba de humo local (activar plugin + abrir proyecto con --headless --import y revisar el log) antes de entrar al plan.

