# Glosario de términos y siglas

Tabla: Glosario de términos {#tab:d1-glosario-terminos}

| Término | Definición en este proyecto |
|---|---|
| Agacharse | Postura del stickman de pie y quieto con abajo mantenido 15 ticks: rodillas dobladas y cadera 32 px más baja (sub-fase P9) |
| Aguante / mareo | Puntos que pierde un guardián o una pieza al recibir golpes; a 0 el guardián queda mareado 3000 ms |
| Anfitrión (host) | PC que decide la partida (fases, golpes, KO, armas); en una partida local, el propio PC |
| Aturdimiento (hitstun) | Tiempo sin control tras un golpe, entre 0,1 y 1,2 s |
| Autoload | Nodo global que Godot carga al arrancar; el juego tiene 5 |
| Buffer de salto | Una pulsación de salto sigue valiendo 18 ticks si se aterriza después |
| Caja (de la sala) | Objeto de la sala que se golpea o en el que se entra para elegir color, nivel o modo de red (`LobbyCrate`, `LobbyBox`) |
| Cliente | PC que se une a la partida de un anfitrión |
| Corona | Símbolo del lore que lleva el ganador de la partida anterior |
| Coyote | Margen de 12 ticks para saltar desde el suelo después de dejar un borde |
| Desviación (D-NN) | Requisito de la guía del parcial final que la versión 2.0.0 no cumple tal como se pide, declarado con su causa y su propuesta en la sección 1.9 |
| Director de armas | Parte del anfitrión que decide qué arma cae y dónde con criterios de Teoría de Decisiones |
| Fase del guardián | Tramo de la ronda que fija el ritmo y el castigo de un guardián: 0-40 s, 40-80 s y desde 80 s; en la fase 3 su ataque nuevo mata al tocarlo (sub-fases P8a y P8b) |
| Escena (`.tscn`) | Archivo de nodos de Godot; el juego tiene 9 (`main.tscn` y los niveles hechos a mano) |
| Escenario (`sc_*`) | Prueba que juega dentro de `Main` con entrada simulada y termina con un veredicto |
| Flinch | Sacudida sin lanzamiento cuando el knockback es menor de 30 |
| Gate | `tools\gate.ps1`: import, lint, formato, GUT, escenarios M1 y pares M2; ningún commit de código sin gate en verde |
| Guardián | Jefe del tema Jefes: trampa viva con patrón propio que se marea pero no muere (`MechBoss`) |
| Input Map | Lista de acciones de entrada de Project Settings; tras P3 contiene las 18 acciones `kb1_*` y `kb2_*` |
| Intermitente | Par M2 que falla y pasa 5 de 5 veces al repetirlo (ADR-007) |
| Invencibilidad | 2000 ms tras reaparecer en los que no se recibe daño |
| KB1 / KB2 | Las dos mitades del teclado para dos jugadores (KB1 con ratón) |
| Knockback (KB) | Fuerza de lanzamiento de un golpe, calculada con `Knockback.compute` |
| KO | Pérdida de una vida al salir de la zona de muerte |
| M1 / M2 | Escenarios de un proceso headless (M1) y pares de red de 2 o 3 procesos en tiempo real (M2) |
| Mecánica de mapa | Pieza del nivel que cambia el terreno (plataformas, cintas, paredes, pilares, péndulos) |
| Merge commit | Commit de integración que une una rama a `main` y conserva sus commits; así entraron los 14 pull requests del parcial |
| Movie Maker | Modo de Godot que graba la ventana y el sonido de una ejecución en un `.avi` a ritmo fijo; lo usa `tools\run_scene.ps1 -Movie` para el video demo (Godot Engine, s. f.-p) |
| Narrativa muda | Historia contada sin texto, solo con escenas y fondos (intro, mural, ceremonia, final oculto) |
| Partidas encadenadas | Al acabar una partida empieza la siguiente en el nivel siguiente con los mismos jugadores, sin volver a la sala (sub-fase P10) |
| `PinJoint2D` | Articulación de Godot que une dos cuerpos por un punto; el stickman tiene 10 |
| Plataforma atravesable | Plataforma de la capa `world_oneway` que se cruza desde abajo y se baja con abajo + saltar |
| Porcentaje de daño (%) | Porcentaje acumulado de la víctima; cuanto más alto, más lejos sale lanzada |
| Piel de plataforma | Dibujo de los bloques y plataformas de un tema (madera, chapa, piedra…), hecho por código; no cambia la colisión (versión 2.0.0) |
| Pull request | Petición de integrar una rama en otra en GitHub, con su descripción, su gate y su historial (GitHub, s. f.-a) |
| Ragdoll activo | Personaje hecho de cuerpos rígidos unidos por articulaciones que se mantiene de pie con músculos simulados |
| Rama (branch) | Línea de commits de git separada de `main`; en I4 cada sub-fase tuvo la suya, encadenada a la anterior |
| Rapier 2D | Motor de física 2D (GDExtension Godot Rapier Physics 2D 0.36.0) usado en lugar de Godot Physics |
| Recurso (`.tres`) | Archivo de datos de Godot (`Resource`); hay 99 en `data/`, de ellos 55 mapas |
| `RigidBody2D` | Cuerpo rígido de Godot que mueve el motor de física; cada `Segment` del stickman lo es |
| RPC | Llamada remota de Godot; el juego tiene 6, todas en `NetManager` |
| Sala de entrada | Vestíbulo jugable (`ArenaLobby`) con el que abre el juego; hace de menú principal |
| Señal (signal) | Aviso de Godot entre nodos; todas las conexiones del juego se hacen por código |
| Snapshot | Pose de un jugador (74 bytes) que se envía 30 veces por segundo por un canal no fiable |
| Sub-fase | Unidad de trabajo: 1 objetivo, como mucho 6 archivos nuevos, 1 gate y 1 commit. Las del parcial se llaman P1 a P10 |
| Tecla física (`physical_keycode`) | Código de tecla que no depende de la distribución del teclado |
| Teoría de Decisiones | Asignatura cuyo proyecto de aula se ve en el juego (panel F2 y director de armas) |
| Tick | Paso fijo de física: 1/120 s |
| Títere (`StickmanPuppet`) | Dibujo sin física del jugador de otro PC, movido por snapshots |
| Trampa | Pieza del nivel que suma % y lanza como un golpe sin atacante. Desde P7, la lava, los láseres y las paredes que aplastan matan al tocarlas |
| `user://` | Carpeta del usuario del juego; en Windows, `%APPDATA%\stick-brawl\`, por `config/custom_user_dir_name` de `project.godot` (Godot Engine, s. f.-n) |
| Video demo | Tráiler de 3:19 grabado con tomas del propio juego que muestra los cinco elementos de la Tabla 3 de la guía |
| Vacío declarado | Algo que la guía pide y que no existe en el repositorio, escrito como tal en lugar de presentarlo como hecho |
| Vida (stock) | Cada una de las 3 oportunidades por ronda |
| Zona de muerte (`blast_rect`) | Rectángulo del nivel; salir de él con la cadera cuesta una vida |

Tabla: Siglas {#tab:d1-glosario-siglas}

| Sigla | Significado |
|---|---|
| ADR | Registro de decisión de arquitectura (*Architecture Decision Record*) |
| C4 | Modelo de arquitectura en cuatro niveles: contexto, contenedores, componentes y código (Brown, s. f.) |
| CP | Caso de prueba funcional |
| CU | Caso de uso |
| DF | Defecto |
| DoD / DoR | Definición de terminado / definición de listo |
| DT | Deuda técnica |
| EDT | Estructura de desglose del trabajo |
| ENet | Biblioteca de red UDP que usa Godot para IP y red local |
| EOS / EOSG | Epic Online Services / extensión de Godot para EOS (EOSG 2.3.1) |
| GDD | Documento de diseño del juego (*Game Design Document*) |
| GUT | Godot Unit Test, complemento de pruebas unitarias, versión 9.7.1 (Bitwes, s. f.) |
| HU | Historia de usuario |
| HUD | Información en pantalla durante la partida (*Heads-Up Display*) |
| LA | Lección aprendida |
| LAN | Red local |
| MoSCoW | Prioridad Must, Should, Could, Won't |
| PT | Hallazgo de playtesting |
| PR | *Pull request* |
| PU | Prueba unitaria |
| RACI | Matriz de responsables: responsable, rinde cuentas, consultado, informado |
| RF / RNF / RN | Requisito funcional / requisito no funcional / regla de negocio |
| SemVer | Versionado semántico (MAYOR.MENOR.PARCHE) (Preston-Werner, s. f.) |
| SUS | *System Usability Scale*, cuestionario de usabilidad (Brooke, 1996) |
| WIP | Trabajo en curso (*work in progress*); aquí, como mucho 3 agentes a la vez |
