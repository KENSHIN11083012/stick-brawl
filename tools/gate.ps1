# Gate de commit: import -> lint -> formato -> tests -> escenarios (M1) -> pares de red (M2).
# Import, lint, formato, GUT y M1 son deterministas: paran al primer fallo y salen con 1, sin reintentos.
# M2 (tiempo real, ~130 pares en serie) sigue la regla de ADR-007 (decision de Erick, 2026-10-14):
#   1. M2 no se para en el primer fallo: corre todos los pares y anota los que fallan.
#   2. Antes de repetir nada, los logs de cada par fallido (todo lo que empieza por net_<escenario>_<caso>.
#      en .out\logs\ y .out\net\, mas la salida del lanzador) se guardan en
#      .out\failures\<fecha-hora>_<escenario>_<caso>\ (subcarpetas logs y net, y salida_lanzador.txt).
#      Un fallo de M1 guarda sus logs igual (.out\failures\<fecha-hora>_<escenario>_s<semilla>\), pero
#      M1 no se reintenta.
#   3. Al terminar M2, cada par fallido se repite 5 veces seguidas (las 5, aunque una falle: asi se sabe
#      cuantas fallaron), solo, con la maquina en silencio: M2 es serie y no hay nada en paralelo.
#      Si alguna de las 5 falla es un FALLO REAL: el gate falla, y los logs de cada repeticion fallida se
#      guardan en .out\failures\<fecha-hora>_<escenario>_<caso>_rep<n>\.
#      Si pasan las 5 es un INTERMITENTE: cuenta como OK, pero la linea final lo nombra.
#   4. Tope: mas de 2 intermitentes en un mismo gate y el gate falla igualmente.
#      Y si en la primera pasada fallan mas de 2 pares, el gate ya es FAIL pase lo que pase (o hay un
#      fallo real o hay mas de 2 intermitentes): no se repite nada, solo se guardan los logs de cada
#      fallo, y acaba con
#        Gate: FAIL en M2: n pares fallan en la primera pasada (sin repetir) | import OK | ... | M1 x/x | fallan: a/b, c/d, ...
#      Con 1 o 2 fallos iniciales, todo como se describe arriba.
#   5. Ultima linea. Sin intermitentes, la de siempre:
#        Gate: import OK | lint OK | fmt OK | gut N/N | M1 x/x | M2 y/y
#      Con intermitentes (siguen siendo OK):
#        Gate: ... | M2 y/y (intermitentes: escenario/caso 5/5, otro/caso 5/5)
#      Con un fallo real:
#        Gate: FAIL en M2 escenario/caso (falla al repetir: k de 5) | import OK | ... | M1 x/x
#      Con mas de 2 intermitentes:
#        Gate: FAIL en M2: demasiados intermitentes (n) | import OK | ... | M1 x/x | intermitentes: a/b 5/5, ...
#      "5/5" son las repeticiones que pasaron.
#   6. Cada intermitente y cada fallo real quedan, con sus tiempos, en .out\gate_times.txt (lineas
#      m2_retry, m2_intermitente y m2_real) y, acumulativo, en .out\failures\resumen.txt
#      (fecha | par | real/intermitente | carpetas de logs).
#   -Only y -SkipM2 siguen igual; la misma regla vale para los pares que corran (Gate (parcial: x): ...).
# Solo para probar el propio gate (no tocar el juego): la variable de entorno
#   SB_GATE_TEST_FAIL=<escenario>/<caso>:<veces>[,<escenario>/<caso>:<veces>...]
# hace que cada par nombrado falle sus primeras <veces> ejecuciones dentro de este proceso del gate (la
# primera y luego las repeticiones, en ese orden) sin lanzar Godot: run_net_pair.ps1 -SimulateFail escribe un log
# falso y sale con 1. Solo vale con -Only (un gate completo la rechaza), y el gate lo avisa al empezar
# y marca la linea final con "SIMULADO", asi que esa linea no sirve para un commit. Apagado por defecto.
# Ningun commit sin gate verde. La ultima linea ("Gate: ...") va en el cuerpo del mensaje de commit.
# Uso: powershell -NoProfile -ExecutionPolicy Bypass -File tools\gate.ps1 [-Jobs n] [-SkipM2] [-Only texto]
#
# -Jobs n   Cuantas corridas M1 a la vez (por defecto 4). Son de un proceso, headless y --fixed-fps, asi
#           que su resultado no depende del reloj y pueden compartir la maquina. Las semillas de un mismo
#           escenario van siempre una detras de otra y en el orden de la lista; los escenarios de
#           $soloScenarios corren solos, antes que los demas. Si una corrida falla no se lanza ninguna
#           mas, se espera a las que estan en marcha y se informa de todas las que fallaron.
#           Medido con 55 corridas (8 nucleos): M1 tarda 147 s con 1, 86 s con 2, 49-53 s con 4, 43 s
#           con 6 y 42 s con 8. Por encima de 4 casi no se gana (manda la cadena de semillas mas larga)
#           y las medidas de reloj de pared de algunos escenarios pierden margen.
#           -Jobs 1 es el gate de siempre, corrida a corrida y en el orden de la lista: usarlo si se
#           sospecha del paralelismo (un fallo que con -Jobs 1 no sale es de carga, no del juego).
#           M2 corre en tiempo real: siempre caso a caso y con todo lo de M1 ya terminado.
# -SkipM2   Todo menos M2. Para quien trabaja en otra copia a la vez que otros gates: las pruebas en
#           tiempo real no valen con la maquina cargada. Acaba con "Gate (sin M2): ... | M2 OMITIDO",
#           que NO es un gate completo y no sirve para un commit.
# -Only t   Solo los escenarios M1 y los casos M2 cuyo nombre contiene t (mas import, lint y formato;
#           sin GUT). Acaba con "Gate (parcial: t): ...", que tampoco es un gate completo.
# Lo que tardo cada paso y cada corrida queda en .out\gate_times.txt.
param(
    [int]$Jobs = 4,
    [switch]$SkipM2,
    [string]$Only = ''
)

# Escenarios deterministas (un proceso, headless). Cada sub-fase anade los suyos y nunca se quitan:
# el gate es tambien la regresion de todas las fases anteriores.
$scenarios = @(
    # Primero: si no corre el motor de fisicas configurado, nada de lo demas vale.
    @{ Name = 'engine_probe'; Seconds = 2; Seeds = @(1) },
    @{ Name = 'empty'; Seconds = 2; Seeds = @(1) },
    @{ Name = 'level_smoke'; Seconds = 2; Seeds = @(1) },
    @{ Name = 'ragdoll_drop'; Seconds = 6; Seeds = @(1, 2, 3) },
    @{ Name = 'pose_hold'; Seconds = 7; Seeds = @(1, 2, 3) },
    @{ Name = 'impulse_stress'; Seconds = 9; Seeds = @(1, 2, 3) },
    @{ Name = 'area_events'; Seconds = 14; Seeds = @(1) },
    @{ Name = 'respawn'; Seconds = 26; Seeds = @(1) },
    @{ Name = 'oneway'; Seconds = 26; Seeds = @(1, 2, 3) },
    @{ Name = 'pause'; Seconds = 5; Seeds = @(1) },
    @{ Name = 'teleport'; Seconds = 7; Seeds = @(1) },
    @{ Name = 'perf4'; Seconds = 32; Seeds = @(1) },
    @{ Name = 'stand'; Seconds = 10; Seeds = @(1, 2, 3) },
    @{ Name = 'run'; Seconds = 8; Seeds = @(1, 2, 3) },
    @{ Name = 'jump'; Seconds = 20; Seeds = @(1) },
    @{ Name = 'knockback'; Seconds = 21; Seeds = @(1, 2, 3) },
    @{ Name = 'boot_local'; Seconds = 12; Seeds = @(1, 2) },
    @{ Name = 'net_spawn'; Seconds = 4; Seeds = @(1) },
    @{ Name = 'codec_mirror'; Seconds = 6; Seeds = @(1) },
    @{ Name = 'net_sync'; Seconds = 6; Seeds = @(1) },
    @{ Name = 'net_drop'; Seconds = 6; Seeds = @(1) },
    @{ Name = 'net_play'; Seconds = 14; Seeds = @(1) },
    @{ Name = 'input_router'; Seconds = 50; Seeds = @(1) },
    @{ Name = 'device_join'; Seconds = 90; Seeds = @(1) },
    @{ Name = 'match_flow'; Seconds = 30; Seeds = @(1) },
    @{ Name = 'lobby_flow'; Seconds = 75; Seeds = @(1) },
    # Semilla 1: el menu. Semilla 2: el lobby con 3 huecos ocupados.
    @{ Name = 'lobby_shot'; Seconds = 4; Seeds = @(1, 2) },
    # Semillas pares: el atacante a la derecha, mirando a la izquierda.
    @{ Name = 'punch'; Seconds = 50; Seeds = @(1, 2, 3) },
    # P4: golpes en todo el cuerpo (brazos y piernas) y a un rival tumbado. Semillas pares: a la izquierda.
    @{ Name = 'limb_hits'; Seconds = 40; Seeds = @(1, 2) },
    @{ Name = 'body_feel'; Seconds = 60; Seeds = @(1, 2) },
    @{ Name = 'strike_fx'; Seconds = 60; Seeds = @(1) },
    @{ Name = 'camera_group'; Seconds = 40; Seeds = @(1, 2, 3) },
    # Los 6 niveles: validos, de pie en los 4 puntos, recorrido por todas las plataformas y caida por los lados.
    @{ Name = 'levels_all'; Seconds = 120; Seeds = @(1, 2, 3) },
    # Semilla 1: cambia todos los ajustes desde la pantalla y los guarda. Semilla 2: otro proceso los
    # encuentra (va siempre despues de la 1). Semilla 3: la pantalla quieta, para ver que todo cabe.
    @{ Name = 'options'; Seconds = 25; Seeds = @(1, 2, 3) },
    @{ Name = 'sfx'; Seconds = 30; Seeds = @(1) },
    # Semilla 1: elegir nivel en el lobby y jugar 5 partidas. Semilla 2: el lobby quieto con un nivel elegido.
    @{ Name = 'level_select'; Seconds = 80; Seeds = @(1, 2) },
    # Semilla 1: el menu de la partida de principio a fin. Semillas 2 y 3: quieto (lista y confirmacion).
    @{ Name = 'match_menu'; Seconds = 60; Seeds = @(1, 2, 3) },
    # P1: pausa en una partida en este PC (nada se mueve, la hora no corre) y Reiniciar ronda.
    @{ Name = 'pause_local'; Seconds = 60; Seeds = @(1) },
    # Semillas pares: el atacante a la derecha. Semilla 4: el dueno de la victima no responde (plazo
    # de 400 ms) y un golpe a una victima que reaparece antes de cerrarse.
    @{ Name = 'hit_pipeline'; Seconds = 45; Seeds = @(1, 2, 3, 4) },
    # Barrido de % (golpe fuerte y jab) sobre el nivel de prueba: tabla de KO, flinch y aturdimiento.
    # Semillas pares: el atacante a la derecha.
    @{ Name = 'knockback_sweep'; Seconds = 150; Seeds = @(1, 2, 3) },
    @{ Name = 'knockback_net'; Seconds = 40; Seeds = @(1) },
    # Glow, fondos, particulas y cuenta atras en una partida de 4 (lo que se comprueba sin pantalla).
    @{ Name = 'fx_showcase'; Seconds = 90; Seeds = @(1) },
    # El tema comun de los menus, pantalla por pantalla: tema, foco, sitio y contraste (sin pantalla).
    @{ Name = 'ui_style'; Seconds = 50; Seeds = @(1) },
    # Raton: botones, apuntado en coordenadas del mundo (tambien con la camara de grupo) y golpes hacia
    # 8 direcciones contra un titere a 60 px. Las semillas cambian la duracion del clic y las esperas.
    @{ Name = 'aim_punch'; Seconds = 60; Seeds = @(1, 2, 3) },
    # Pantalla "Controles". Semilla 1: desde el menu principal. Semilla 2: desde el menu de la partida.
    @{ Name = 'controls_shot'; Seconds = 15; Seeds = @(1, 2) },
    # Escudo (bloquear): golpes de frente bloqueados, por la espalda no, tiempos del escudo y castigo al
    # atacante. Semilla par: el atacante a la derecha (todo espejado).
    @{ Name = 'shield'; Seconds = 45; Seeds = @(1, 2) },
    # Lo que se ve y se oye al golpear: chispas, sonidos, pausa de golpe, destello y sacudida, contados.
    @{ Name = 'hit_feel'; Seconds = 45; Seeds = @(1) },
    # Cuerpos de gelatina: vaivenes tras un flinch, brazos con retraso, aterrizaje, vuelo y levantarse
    # sin tirones. Semillas pares: el golpe llega desde la derecha.
    @{ Name = 'jelly'; Seconds = 45; Seeds = @(1, 2, 3) },
    # Humo de ataque: una bocanada por ataque, en el puno que golpea y hacia donde va (8 direcciones,
    # clic y toque, sin apuntar, cargado, en el aire, con golpe y cortado). Las semillas cambian el clic.
    @{ Name = 'attack_smoke'; Seconds = 55; Seeds = @(1, 2, 3) },
    # Sonda de Rapier: excepciones de colision cuerpo-plataforma y consultas con exclusiones, que es
    # con lo que el stickman decide cada plataforma atravesable por separado.
    @{ Name = 'oneway_probe'; Seconds = 15; Seeds = @(1) },
    # Dos plataformas atravesables una sobre otra (a 150, 180, 220 y 300 px): bajar, andar por debajo,
    # subir saltando y 8 lanzamientos por semilla.
    @{ Name = 'oneway_stack'; Seconds = 120; Seeds = @(1, 2, 3) },
    # Mando simulado con desvio en el stick (-0.88): no se une ni corre solo, al unirse se aprende y se
    # guarda su reposo, y la cruceta lo mueve. Semilla 2: otro proceso encuentra el reposo guardado (va
    # siempre despues de la 1). Semilla 3: el eje desviado no da senal hasta despues de unirse.
    # Con un mando de verdad es 'pad_live' (manual, con ventana; no va aqui).
    @{ Name = 'pad_drift'; Seconds = 45; Seeds = @(1, 2, 3) },
    # Zonas de muerte, vidas, reaparicion y fin de partida. Semilla 1: 2 jugadores. Semilla 2: 3.
    @{ Name = 'ko_stocks'; Seconds = 75; Seeds = @(1, 2) },
    # HUD, nombres, resultado y corona. Semilla 1: 2 jugadores. Semilla 2: 3. Semilla 3: 4.
    @{ Name = 'hud_crown'; Seconds = 60; Seeds = @(1, 2, 3) },
    # Vestibulo jugable: entrar moviendose, cajas a golpes, nadie se sale, eliminar a un amigo para
    # empezar, dos partidas y vuelta, salir y menu. Las semillas cambian el jaleo de los 20 s.
    # Semillas 101-105: capturas (sala vacia, con 3 jugadores, una caja recien golpeada, con 1 y con 2).
    @{ Name = 'arena_lobby'; Seconds = 170; Seeds = @(1, 2, 3, 101, 102, 103, 104, 105) },
    # La puerta entre las dos salas (empujar, pasar, no aplastar), la camara, la caja de meterse dentro
    # (CREAR PARTIDA), el recuadro de unirse por IP y cerrar la partida. Las semillas cambian las
    # pasadas con salto. Semillas 101-104: capturas (sala online, recuadro, partida creada, puerta).
    @{ Name = 'arena_rooms'; Seconds = 150; Seeds = @(1, 2, 3, 101, 102, 103, 104) },
    # Buscar partida en la red local: la caja que se cierra y busca, cancelar, rendirse a los 4 s, y
    # cuando se anuncia y cuando no la partida de este proceso (todo por 127.0.0.1).
    # Semilla 101: captura (la caja cerrada, buscando).
    @{ Name = 'arena_search'; Seconds = 90; Seeds = @(1, 101) },
    # Habilidades (Fase 7). Embestida y marco: movimiento en el tick de la pulsacion, distancia, cooldown,
    # peticiones falsas, golpe, escudo y aire. Semilla par: espejado. Semilla 4: "sin habilidades".
    @{ Name = 'ability_dash'; Seconds = 45; Seeds = @(1, 2, 3, 4) },
    # Blink: 200 px en 8 direcciones, nunca dentro de geometria, sin sitio no sale, zona de muerte y
    # cooldown. Semilla par: espejado.
    @{ Name = 'ability_blink'; Seconds = 40; Seeds = @(1, 2, 3) },
    # Pisoton: en el suelo no sale; la caida, el aterrizaje, a quien da la onda (cerca si, lejos y un piso
    # mas arriba no), plataforma atravesable y cooldown. Semilla par: espejado.
    @{ Name = 'ability_stomp'; Seconds = 35; Seeds = @(1, 2, 3) },
    # Onda de choque: +5.0 % y empujon a lo largo del apuntado (250-350 px desde el centro; fuera de la
    # plataforma desde 150 px del borde), dentro y fuera del cono, escudo, hacia abajo y cooldown.
    # Semilla par: espejado.
    @{ Name = 'ability_shockwave'; Seconds = 50; Seeds = @(1, 2, 3) },
    # Camara lenta del KO final (5d): solo en el KO que decide la partida, una vez, y el motor vuelve a 1.0
    # al terminar y en el lobby; no hay camara lenta en un KO normal, por tiempo ni cerrando a mano.
    @{ Name = 'final_slowmo'; Seconds = 120; Seeds = @(1) },
    # Cierre de la Fase 9. Semilla 1: menu, opciones y controles solo con el mando, opciones guardadas, y tres
    # ciclos sala > partida > resultados > sala sin que crezcan los nodos, los huerfanos ni los objetos.
    # Semillas 101 a 103: capturas (resultados; opciones con el mando; controles con el mando).
    @{ Name = 'ui_cycle'; Seconds = 120; Seeds = @(1, 101, 102, 103) },
    # P2: pantalla de creditos desde el menu de la sala, con teclado y con mando. Semilla 2: captura.
    @{ Name = 'credits'; Seconds = 60; Seeds = @(1, 2) },
    # Cuerpo vivo sin que nadie le pegue: en reposo respira y no se va del sitio (tambien su titere),
    # corriendo se inclina segun la velocidad, al frenar se echa atras, y en el salto se estira, se
    # recoge y cede al aterrizar. Semillas pares: mirando a la izquierda.
    @{ Name = 'motion'; Seconds = 25; Seeds = @(1, 2, 3) },
    # Teoria de decisiones (docs/DECISIONES.md): una partida guionizada a 3 vidas con siete cruces y cuatro KO.
    # Filas de las matrices de transicion que suman 1, probabilidad de victoria en [0, 1] y con el valor hecho
    # a mano en cada KO (1 en el KO final), matriz de pagos y solucion del juego, linea de resultados, y el
    # panel de F2: cerrado no trabaja, abierto cabe entero. Semillas 101 a 105: capturas (las cuatro paginas
    # del panel y los resultados).
    @{ Name = 'decision'; Seconds = 70; Seeds = @(1, 101, 102, 103, 104, 105) },
    # Trampas de los niveles (Fase 8). Pinchos (nivel 4) y marco: al lado no pasa nada; dentro, +15.0 % y
    # lanzado; un golpe cada 0.5 s; invencible, no; escudo hacia los pinchos; avisos falsos descartados.
    # Semilla par: espejado (los pinchos de la izquierda).
    @{ Name = 'trap_spikes'; Seconds = 40; Seeds = @(1, 2) },
    # Lava (nivel 5): sobre el islote no pasa nada; al caer, +12.0 % y recto hacia arriba; tres rebotes
    # sin hundirse ni perder la vida; rebotar y volver al islote; con el escudo hacia abajo, bloqueado (y
    # se hunde). Semilla par: cae por el otro lado del islote.
    @{ Name = 'trap_lava'; Seconds = 45; Seeds = @(1, 2) },
    # Sierra (nivel 2): su posicion y su giro en cada marca de 250 ms salen del reloj de la ronda y el nodo
    # ensena justo eso; junto a ella, +14.0 % y lanzado a 45 grados; abajo en el hueco solo da mientras
    # pasa por alli (un golpe cada 0.5 s). Semilla par: espejado.
    @{ Name = 'trap_saw'; Seconds = 35; Seeds = @(1, 2) },
    # Laser (nivel 3): apagado, aviso y encendido en cada marca de 100 ms segun el reloj de la ronda; al
    # lado no da; dentro, nada hasta que se enciende y luego +10.0 % cada 0.25 s (cuatro por rayo); de pie
    # dentro, un golpe y fuera; un aviso con el laser apagado se descarta. Semilla par: espejado.
    @{ Name = 'trap_laser'; Seconds = 40; Seeds = @(1, 2) },
    # Cajas rompibles (nivel 1): solidas (correr contra una no la atraviesa); cuatro jabs la rompen (15,
    # 10, 5, 0 de aguante, decidido por el host) y entonces se pasa; avisos falsos descartados; nadie
    # recibe dano. Semilla par: espejado (la caja de la izquierda).
    @{ Name = 'trap_crates'; Seconds = 30; Seeds = @(1, 2) },
    # Armas que caen del cielo: una partida de dos rondas (60 s + 11 s) con los jugadores quietos.
    # Semillas 1 a 3: cambia el azar del host. Semilla 4: sin partida, 12 armas sobre cada uno de los 6 niveles.
    # Semilla 500 + N: 12 pistolas sobre cada mapa del catalogo del tema N (que se asienten, que viajen con
    # una pieza que se mueve o que esta se las lleve fuera; ninguna flotando ni junto a una trampa). Semilla
    # 600 + N: lo mismo con todas las armas del juego, una tras otra. Repartido por temas por decision de
    # Erick (2026-10-14), como maps_smoke: las semillas 5 y 6 (todo el catalogo) siguen existiendo para
    # usarlas a mano, pero no caben en su tiempo. Al anadir el primer mapa de un tema, se anaden aqui sus
    # dos semillas (temas: 1 bosque, 2 desierto, 3 fabrica, 4 castillo, 5 invierno, 6 laser, 7 oeste,
    # 8 lava, 9 halloween, 10 jefes).
    @{ Name = 'weapon_drops'; Seconds = 260; Seeds = @(1, 2, 3, 4, 501, 503, 504, 506, 508, 509, 510, 601, 603, 604, 606, 608, 609, 610) },
    # Recoger, soltar y lanzar armas con tres jugadores de este PC: una sola arma para dos que la piden,
    # arma lanzada (9 %), escudo, 8 direcciones, reaparicion del que la lleva y peticiones falsas.
    # Semilla par: el que lanza a la derecha (todo espejado).
    @{ Name = 'weapon_pickup'; Seconds = 60; Seeds = @(1, 2, 3) },
    # La pistola con tres jugadores de este PC: cargador de 15, 6 % por disparo, cadencia, punteria en 8
    # direcciones, pared, escudo que devuelve la bala y peticiones falsas. Semilla par: todo espejado.
    @{ Name = 'pistol'; Seconds = 75; Seeds = @(1, 2, 3) },
    # P5: aviso de sin balas sobre el jugador (pistola), y nunca con la pistola dorada ni la espada.
    @{ Name = 'empty_gun'; Seconds = 60; Seeds = @(1) },
    # Las capturas de las armas, sin ventana: solo que la escena se monta (se miran con -Visual).
    @{ Name = 'weapon_shot'; Seconds = 15; Seeds = @(1, 2, 4, 5, 7) },
    # La espada y la lanza con tres jugadores de este PC: dano exacto de cada una (12 % y 8 %), alcance
    # (a 125 px la lanza llega y la espada no), lanzadas (14 % y 9 %), escudo con castigo y peticiones
    # falsas (el ataque de un arma sin llevarla). Semilla par: todo espejado.
    @{ Name = 'melee_weapons'; Seconds = 45; Seeds = @(1, 2, 3) },
    # Las armas con las reglas de partida: un KO de verdad suelta el arma, contra un jugador invencible
    # ni la bala ni el arma lanzada cuentan, y quien queda eliminado no se queda con ella.
    @{ Name = 'weapon_rules'; Seconds = 45; Seeds = @(1) },
    # La uzi, la escopeta y el sniper con tres jugadores de este PC: uzi a 10 disparos por segundo o mas,
    # cartucho de escopeta = 6 perdigones y 18 %, empujon de la escopeta al tirador (80 px o mas), sniper
    # 18 % y su linea de mira cortada por una pared. Semilla par: todo espejado.
    @{ Name = 'guns'; Seconds = 90; Seeds = @(1, 2, 3) },
    # Mecanicas de mapa. Sonda de Rapier: que manera de mover un cuerpo arrastra lo que lleva encima (un
    # AnimatableBody2D con sync_to_physics, que es lo que usa el juego; y la cinta, constant_linear_velocity).
    @{ Name = 'mech_probe'; Seconds = 30; Seeds = @(1) },
    # Plataforma movil y ascensor: quieto encima viaja con ella (arrastre, altura, sin despegarse), corre y
    # salta encima, y cada plataforma esta donde dice el reloj de la ronda. Semilla par: espejado.
    @{ Name = 'mech_platform'; Seconds = 50; Seeds = @(1, 2) },
    # Plataforma giratoria: con poca inclinacion sigue de pie girando con ella; al inclinarse mas resbala,
    # cae y acaba de pie en el suelo; cerca de la punta el suelo se mueve bajo los pies; salta y vuelve a
    # caer encima. Semilla par: en la otra punta.
    @{ Name = 'mech_spin'; Seconds = 40; Seeds = @(1, 2) },
    # Cinta transportadora: quieto encima, la cinta se lo lleva a su velocidad y lo deja caer por el extremo;
    # corre en contra (carrera menos cinta) y a favor (carrera mas cinta).
    @{ Name = 'mech_belt'; Seconds = 25; Seeds = @(1, 2) },
    # Plataforma fantasma: el ciclo firme / aviso / fuera sale del reloj de la ronda y el choque va con el;
    # aguanta el aviso, cae al desaparecer, no expulsa a quien esta dentro al volver y se atraviesa saltando.
    @{ Name = 'mech_ghost'; Seconds = 30; Seeds = @(1, 2) },
    # Paredes que aplastan: el hueco en cada marca de 50 ms sale del reloj de la ronda; fuera no pasa nada;
    # en el centro, +30.0 % y lanzado hacia arriba, un golpe por cierre; junto a una pared, lo empuja y lo
    # golpea sin romper el cuerpo; un aviso con las paredes abiertas se descarta.
    @{ Name = 'mech_crusher'; Seconds = 45; Seeds = @(1, 2) },
    # Pilar que se hunde: sin nadie no se mueve; con alguien encima el host anuncia que baja y baja con el
    # hasta el fondo; al irse, sube; a medio subir vuelve a bajar sin saltos; acaba arriba (4 cambios).
    @{ Name = 'mech_pillar'; Seconds = 30; Seeds = @(1, 2) },
    # Laser de barrido: el angulo en cada marca de 100 ms sale del reloj de la ronda; fuera del barrido no
    # da; a 120 px del eje, +10.0 % y empujado hacia donde barre (a la ida y a la vuelta); bajo el emisor,
    # un golpe por pasada. Semilla par: al otro lado.
    @{ Name = 'mech_sweep'; Seconds = 40; Seeds = @(1, 2) },
    # Bola de pinchos en pendulo: donde esta la bola en cada marca de 100 ms sale del reloj de la ronda;
    # fuera del vaiven no da; a 60 px del eje, +20.0 % y lanzado hacia donde va la bola; bajo el eje, un
    # golpe por pasada (cuatro en dos oscilaciones). Semilla par: al otro lado.
    @{ Name = 'mech_pendulum'; Seconds = 45; Seeds = @(1, 2) },
    # Todo el catalogo de mapas de datos (data/maps), un mapa por ronda de una partida de 4 jugadores:
    # carga rapida del nivel anunciado, los cuatro de pie en puntos de aparicion distintos tras la
    # cuenta atras, a la vista de la camara de grupo, sin dano, sin KO y sin golpes de trampa, el fondo
    # del tema, y los mismos nodos en el arbol al volver al lobby. Semilla 100 + N: los mapas del tema N
    # (1000 + id: captura). Repartido por temas por decision de Erick (2026-10-14): la corrida unica de
    # todos los mapas (semilla 1) ya no cabia en su tiempo con el catalogo creciendo; cada tema con mapas
    # tiene su semilla y comprueba lo mismo, mapa por mapa. Al anadir el primer mapa de un tema, se anade
    # aqui su semilla (101 bosque, 102 desierto, 103 fabrica, 104 castillo, 105 invierno, 106 laser,
    # 107 oeste, 108 lava, 109 halloween, 110 jefes).
    @{ Name = 'maps_smoke'; Seconds = 120; Seeds = @(101, 103, 104, 106, 108, 109, 110) },
    # Explosivas (6d). El marco de proyectiles, la explosion y el lanzacohetes con tres jugadores de este
    # PC: 16.0 % en el centro, el dano del borde a 8 px del radio y nada 12 px mas alla; una pared la tapa;
    # el que dispara tambien recibe; escudo; impacto directo; salto con cohete (60 px o mas) y peticiones
    # falsas. Semilla par: todo espejado.
    @{ Name = 'rocket'; Seconds = 75; Seeds = @(1, 2, 3) },
    # El lanzagranadas con tres jugadores de este PC: la granada rebota (suelo, pared, plataforma
    # atravesable solo por arriba), atraviesa a los jugadores y explota al acabar la mecha, 180 +- 2 ticks
    # despues de salir; dano segun la distancia; el que dispara tambien recibe. Semilla par: espejado.
    @{ Name = 'grenade'; Seconds = 75; Seeds = @(1, 2, 3) },
    # El propulsor con tres jugadores de este PC: se pega a la victima sin dano, la empuja hacia donde
    # iba y explota a su hora (2 %); se pega al suelo; clavado por debajo la levanta (150 px o mas); cuatro
    # seguidos la sacan del nivel y desaparecen con ella. Semilla par: espejado.
    @{ Name = 'thruster'; Seconds = 60; Seeds = @(1, 2, 3) },
    # Las explosivas en los niveles de verdad (la semilla es el nivel, 1 a 5). Nivel 1: un cohete rompe una
    # caja, la granada posada sobre otra cae al romperse y un propulsor le quita 3 de aguante a la tercera.
    # Niveles 2 a 5: una tanda de nueve proyectiles entre las trampas vivas; todos acaban y no hay errores.
    @{ Name = 'explosive_levels'; Seconds = 25; Seeds = @(1, 2, 3, 4, 5) },
    # Las armas de fuego de la segunda tanda (ids 10 a 19): revolver, Desert Eagle, AK-47, M1 y escopeta
    # militar con su % exacto, municion, cadencia y retroceso. Semilla par: todo espejado.
    @{ Name = 'guns2'; Seconds = 170; Seeds = @(1, 2, 3) },
    # El director de armas (docs/DECISIONES.md): partida local de dos rondas en el nivel 1 con la partida
    # desequilibrada (J1: 1 vida y 140 %; J2: 3 vidas y 10 %). Semilla 1: modo Azar, tiene que dar lo de
    # siempre (se emula el sorteo antiguo). Semillas 2 a 8: Bayes, Wald, Maximax, Hurwicz, Savage, Laplace y
    # Posibilidad: la decision coincide con lo calculado, el arma anunciada es la decidida, nunca sobre una
    # caja, 8 s la primera y 8 a 12 s las demas, decision en microsegundos. Semillas 101 a 103: capturas
    # de la pagina del director en el panel de F2 (Bayes, Wald, Azar). Las semillas 2 a 8 eligen entre las
    # seis armas de la cuenta a mano; las 12 a 18 son los mismos siete modos con todas las armas del juego.
    @{ Name = 'director'; Seconds = 80; Seeds = @(1, 2, 3, 4, 5, 6, 7, 8, 101, 102, 103, 12, 13, 14, 15, 16, 17, 18) },
    # Lo que se cruza entre explosivas y armas de fuego: el laser empuja una pistola suelta y no una granada
    # posada; las balas del Bouncer atraviesan un cohete en vuelo; una explosion no mueve una pistola
    # posada; un dardo del propulsor la atraviesa. Sin errores ni estados rotos. Semilla par: espejado.
    @{ Name = 'weapon_mix'; Seconds = 45; Seeds = @(1, 2) },
    # Cajas fisicas (segunda tanda de mecanicas, nivel de prueba 201): una pila despertada no tiembla y se
    # vuelve a congelar; un golpe fuerte derriba una torre; quien esta encima de una caja que cae cae con
    # ella; un cohete derriba un campo de 40 cajas, con el coste por tick medido; todo acaba quieto donde
    # dice el ultimo reposo anunciado. Semilla par: el golpe desde el otro lado.
    @{ Name = 'mech_boxes'; Seconds = 70; Seeds = @(1, 2) },
    # Barriles explosivos (nivel de prueba 201): un jab enciende un barril, parpadea y explota 1.2 s despues
    # con el dano entero del centro (25.0 %) a quien esta pegado, a nombre de quien lo encendio; una bala de
    # pistola enciende otro y su explosion enciende al de al lado, que explota 250 ms despues; el lejano
    # sigue entero.
    @{ Name = 'mech_barrels'; Seconds = 45; Seeds = @(1, 2) },
    # Hielo rompible (nivel de prueba 201): un jab no le hace nada; dos golpes fuertes rompen la losa
    # (26 de aguante: 13 y 0) y quien esta encima cae; cinco balas de pistola rompen el bloque del suelo
    # (20, 14, 8, 2 y 0).
    @{ Name = 'mech_ice'; Seconds = 40; Seeds = @(1, 2) },
    # Cadenas (nivel de prueba 201): quien cae sobre la plataforma colgada la balancea un poco y se para;
    # dos balas por cadena (12 de aguante): con una rota sigue colgada, con las dos cae con quien esta
    # encima y se posa en el suelo; dos balas rompen la cadena suelta.
    @{ Name = 'mech_chains'; Seconds = 45; Seeds = @(1, 2) },
    # Lore (docs/LORE.md), sub-fase L1: el mural de la sala local (detras de los jugadores y en marcha) y la
    # introduccion muda (sin entrada mientras dura, la corona en la cabeza de Azul a mitad, acaba sola, queda
    # apuntada como vista y una tecla la salta).
    @{ Name = 'lore_intro'; Seconds = 40; Seeds = @(1) },
    # Sub-fase L2: la ceremonia de la corona en los resultados (ganador y demas, corona en la cabeza, cabe en
    # pantalla y se va al volver al lobby).
    @{ Name = 'lore_ceremony'; Seconds = 15; Seeds = @(1, 2) },
    # Sub-fase L3: el final oculto (la decima victoria lo desbloquea, sale al volver al lobby, una tecla lo
    # salta, queda la corona sin rotulo en la sala y golpearla lo vuelve a poner).
    @{ Name = 'lore_ending'; Seconds = 30; Seeds = @(1) },
    # Video del parcial: el final oculto entero, abierto como al golpear la corona, se cierra solo.
    @{ Name = 'trailer_ending'; Seconds = 25; Seeds = @(1) },
    # Video del parcial: pelea de cuatro con pilotos en la fabrica y la lava (tiene que haber golpes).
    @{ Name = 'trailer_brawl'; Seconds = 60; Seeds = @(43, 130) },
    # Sub-fase 10a: arte del Bosque (madera en los mapas 10-13, bosque de fondo en capas con paralaje, oscuro
    # para que se vea a los cuatro jugadores; los demas temas sin cambios).
    @{ Name = 'woods_art'; Seconds = 30; Seeds = @(1) },
    # Sub-fases 10b-10g: arte de cada tema (aspecto propio, paisaje oscuro en capas, colision igual en todos sus
    # mapas, los demas temas sin cambios). La semilla es el tema (LevelTheme.Id): 3 Fabrica, 4 Castillo, 6 Laser, 8 Lava, 9 Halloween, 10 Jefes.
    @{ Name = 'theme_art'; Seconds = 30; Seeds = @(3, 4, 6, 8, 9, 10) },
    # Sub-fase 10i: logo (LogoView, dos lineas del mismo ancho, cabe en pantalla) y hoja de siluetas de armas
    # (WeaponSheet, siempre igual y con silueta en cada celda). Deja .out\brand\weapons.png.
    @{ Name = 'brand_art'; Seconds = 15; Seeds = @(1) },
    # Sub-fase 10j: iconos de Kenney en la pantalla de controles (todas las celdas con teclas menos una, cada
    # icono de su tamano, dentro de su celda y sin pisar a otro).
    @{ Name = 'controls_icons'; Seconds = 15; Seeds = @(1) },
    # Sub-fase L7: los guardianes del trono en "La puerta del castillo" (160): la onda del Portero da una vez,
    # cinco golpes fuertes entre ondas lo marean, mareado no da y al pasar la hora vuelve entero. Semilla 2:
    # espejado.
    @{ Name = 'boss'; Seconds = 40; Seeds = @(1, 2) },
    # Sub-fase P8a: fases y castigo de los guardianes, uno por semilla (1 Portero, 2 Armadura, 3 Bufon,
    # 4 Trono), con fases cortas: destella y ruge al pasar a la 2 y a la 3; su golpe al 0 % da 25-30 % y no
    # saca del nivel, al 30 % tampoco y al 90 % si.
    @{ Name = 'boss_stages'; Seconds = 60; Seeds = @(1, 2, 3, 4) },
    # Sub-fase P6c: el golpe con todo el cuerpo. Jab apuntado y sin apuntar: el pecho pasa de 55 grados
    # en 16 ticks como mucho y vuelve derecho; golpe fuerte de 75 grados o mas; los pies se separan al
    # menos el 35 % de la altura; 10 jabs seguidos sin dejar el suelo. Semilla 2: espejado.
    @{ Name = 'punch_body'; Seconds = 25; Seeds = @(1, 2) },
    # Sub-fase P6d: correr como el original. A fondo el pecho va a 30 grados o mas de media, los pies se
    # separan al menos la mitad de la altura, pisa el suelo el 95 % de los ticks y al soltar queda parado
    # y derecho en 90 ticks como mucho. Semilla 2: espejado.
    @{ Name = 'run_body'; Seconds = 15; Seeds = @(1, 2) },
    # Sub-fase P8b: el ataque nuevo de cada guardian (1 Portero, 2 Armadura, 3 Bufon, 4 Trono), con fases
    # cortas: en la fase 2 deja 25-30 % y no saca del nivel; en la fase 3 mata aunque lleve el escudo; el
    # de siempre en la fase 3 sigue sin matar.
    @{ Name = 'boss_attacks'; Seconds = 70; Seeds = @(1, 2, 3, 4) },
    # Sub-fase P9: agacharse con abajo. La cadera baja 18 px en 30 ticks, nada del cuerpo pasa de 70 px (el
    # tajo alto de la Armadura le pasa por encima), no deja el suelo ni se va del sitio, vuelve a su altura
    # en 40 ticks y abajo + salto sigue atravesando una plataforma. Semilla 2: espejado.
    @{ Name = 'crouch_body'; Seconds = 20; Seeds = @(1, 2) },
    # Sub-fase P10: partidas encadenadas. Al cerrar la partida no se pasa por la sala: la siguiente empieza en
    # otro nivel en 6 s y cada uno aparece en el punto libre mas cerca de su sitio; "Salir al lobby" vuelve a
    # la sala y alli se queda.
    @{ Name = 'chained_matches'; Seconds = 60; Seeds = @(1, 2) }
)

# Pruebas de red (M2): host y cliente como dos procesos en 127.0.0.1, en tiempo real.
# Los casos estan definidos en run_net_pair.ps1.
$netPairs = @(
    @{ Scenario = 'net_smoke'; Case = 'basic' },
    @{ Scenario = 'net_smoke'; Case = 'version_mismatch' },
    @{ Scenario = 'net_smoke'; Case = 'host_leaves' },
    @{ Scenario = 'net_spawn'; Case = 'basic' },
    @{ Scenario = 'net_sync'; Case = 'basic' },
    @{ Scenario = 'net_sync'; Case = 'three' },
    @{ Scenario = 'net_sync'; Case = 'lag' },
    @{ Scenario = 'net_sync'; Case = 'three_lag' },
    @{ Scenario = 'net_drop'; Case = 'client_killed' },
    @{ Scenario = 'net_drop'; Case = 'host_killed' },
    @{ Scenario = 'net_play'; Case = 'basic' },
    @{ Scenario = 'net_play'; Case = 'host_killed' },
    @{ Scenario = 'net_play'; Case = 'no_host' },
    @{ Scenario = 'device_join'; Case = 'basic' },
    @{ Scenario = 'match_flow'; Case = 'basic' },
    # Y con el cliente tardando en mirar el lobby (regresion de una carrera del guion).
    @{ Scenario = 'match_flow'; Case = 'basic_late' },
    @{ Scenario = 'match_flow'; Case = 'lag' },
    @{ Scenario = 'match_flow'; Case = 'late_join' },
    @{ Scenario = 'match_flow'; Case = 'load_timeout' },
    # M3: host con 2 jugadores locales + 1 cliente = 3 stickmen, por el menu y el lobby.
    @{ Scenario = 'lobby_flow'; Case = 'm3' },
    @{ Scenario = 'level_select'; Case = 'basic' },
    @{ Scenario = 'match_menu'; Case = 'basic' },
    # Golpes validados por el host: atacante en el cliente, en el host, 2 + 1 (M3), dueno de la victima
    # que no responde, y mala red con dos clientes.
    @{ Scenario = 'hit_pipeline'; Case = 'client_attacks' },
    @{ Scenario = 'hit_pipeline'; Case = 'host_attacks' },
    @{ Scenario = 'hit_pipeline'; Case = 'm3' },
    @{ Scenario = 'hit_pipeline'; Case = 'mute' },
    @{ Scenario = 'hit_pipeline'; Case = 'lag' },
    # Knockback en red: la victima vuela en el proceso que la simula y su titere la sigue en el otro.
    @{ Scenario = 'knockback_net'; Case = 'host_attacks' },
    @{ Scenario = 'knockback_net'; Case = 'client_attacks' },
    # Escudo en red: la defensa la decide el proceso del que se defiende; mismo registro y mismo % en
    # todos. Atacante en el host, atacante en el cliente, y con mala red.
    @{ Scenario = 'shield'; Case = 'host_attacks' },
    @{ Scenario = 'shield'; Case = 'client_attacks' },
    @{ Scenario = 'shield'; Case = 'lag' },
    # HitFeel en red: los mismos efectos en los dos procesos, tambien con mala red.
    @{ Scenario = 'hit_feel'; Case = 'host_attacks' },
    @{ Scenario = 'hit_feel'; Case = 'lag' },
    # Humo de ataque en red: el titere del atacante echa una bocanada por golpe, a tiempo y en su puno.
    @{ Scenario = 'attack_smoke'; Case = 'basic' },
    # Vidas y KO en red: la victima en el cliente, en el host, 2 + 1 (M3) y con mala red.
    @{ Scenario = 'ko_stocks'; Case = 'client_victim' },
    @{ Scenario = 'ko_stocks'; Case = 'host_victim' },
    @{ Scenario = 'ko_stocks'; Case = 'm3' },
    @{ Scenario = 'ko_stocks'; Case = 'lag' },
    # Y con la semilla de mala red que separa el KO de la desaparicion (regresion de una carrera del guion).
    @{ Scenario = 'ko_stocks'; Case = 'lag_split' },
    # HUD y corona en red: gana el del host, gana el del cliente (con nombre propio) y 2 + 1 (M3).
    @{ Scenario = 'hud_crown'; Case = 'host_wins' },
    @{ Scenario = 'hud_crown'; Case = 'client_wins' },
    @{ Scenario = 'hud_crown'; Case = 'm3' },
    # Vestibulo jugable en red: la sala del anfitrion replicada (2 procesos, y 2 + 1 jugadores),
    # eliminar para empezar, las cajas de crear y unirse, y los fallos escritos en la sala.
    @{ Scenario = 'arena_online'; Case = 'basic' },
    @{ Scenario = 'arena_online'; Case = 'm3' },
    @{ Scenario = 'arena_online'; Case = 'crates' },
    @{ Scenario = 'arena_online'; Case = 'no_host' },
    @{ Scenario = 'arena_online'; Case = 'in_progress' },
    @{ Scenario = 'arena_online'; Case = 'version' },
    # Buscar partida en la red local: encontrarla y entrar, y las que no se ofrecen (llena, ya
    # empezada, otra version).
    @{ Scenario = 'arena_search'; Case = 'found' },
    @{ Scenario = 'arena_search'; Case = 'full' },
    @{ Scenario = 'arena_search'; Case = 'match' },
    @{ Scenario = 'arena_search'; Case = 'version' },
    # Habilidades en red. Embestida: el que embiste en el host, en el cliente, con mala red, y la opcion
    # "sin habilidades" del lobby.
    @{ Scenario = 'ability_dash'; Case = 'user_host' },
    @{ Scenario = 'ability_dash'; Case = 'user_client' },
    @{ Scenario = 'ability_dash'; Case = 'lag' },
    @{ Scenario = 'ability_dash'; Case = 'off' },
    # Blink: el que salta en el host y en el cliente; su titere nunca se dibuja a medio camino.
    @{ Scenario = 'ability_blink'; Case = 'user_host' },
    @{ Scenario = 'ability_blink'; Case = 'user_client' },
    # Pisoton: el que pisa en el host y en el cliente; mismos golpes de onda y mismo % en los dos.
    @{ Scenario = 'ability_stomp'; Case = 'user_host' },
    @{ Scenario = 'ability_stomp'; Case = 'user_client' },
    # Onda de choque: el que empuja en el host y en el cliente; mismos golpes y mismo % en los dos.
    @{ Scenario = 'ability_shockwave'; Case = 'user_host' },
    @{ Scenario = 'ability_shockwave'; Case = 'user_client' },
    # Camara lenta del KO final en red: la victima en el cliente, en el host y con mala red.
    @{ Scenario = 'final_slowmo'; Case = 'client_victim' },
    @{ Scenario = 'final_slowmo'; Case = 'host_victim' },
    # Y con el cliente llegando tarde a cada KO (regresion de una carrera del guion).
    @{ Scenario = 'final_slowmo'; Case = 'host_victim_late' },
    @{ Scenario = 'final_slowmo'; Case = 'lag' },
    # Teoria de decisiones en red: host y cliente llegan al mismo historial de probabilidad de victoria (se
    # calcula en cada proceso, no viaja), mismo ganador y mismos golpes; nada rechazado. Y con mala red.
    @{ Scenario = 'decision'; Case = 'basic' },
    @{ Scenario = 'decision'; Case = 'lag' },
    # Trampas en red. Pinchos: la victima en el host y en el cliente; mismo %, mismos golpes confirmados
    # y misma lista de golpes de trampa en los dos procesos.
    @{ Scenario = 'trap_spikes'; Case = 'victim_host' },
    @{ Scenario = 'trap_spikes'; Case = 'victim_client' },
    # Lava: la victima en el host y en el cliente; mismos rebotes (12.0, 24.0, 36.0 %) en los dos.
    @{ Scenario = 'trap_lava'; Case = 'victim_host' },
    @{ Scenario = 'trap_lava'; Case = 'victim_client' },
    # Y con el cliente llegando tarde al cierre del paso A (regresion de una carrera del guion).
    @{ Scenario = 'trap_lava'; Case = 'victim_client_late' },
    # Sierra: la victima en el host y en el cliente; la misma posicion de la sierra a la misma hora de red
    # en los dos procesos, mismos golpes y mismo %.
    @{ Scenario = 'trap_saw'; Case = 'victim_host' },
    @{ Scenario = 'trap_saw'; Case = 'victim_client' },
    # Laser: la victima en el host y en el cliente; el mismo ciclo a la misma hora de red en los dos
    # procesos, mismos golpes y mismo %.
    @{ Scenario = 'trap_laser'; Case = 'victim_host' },
    @{ Scenario = 'trap_laser'; Case = 'victim_client' },
    # Cajas rompibles: quien pega en el host y en el cliente; el aguante lo decide el host y los dos
    # procesos acaban con la misma lista de cambios y las mismas cajas rotas.
    @{ Scenario = 'trap_crates'; Case = 'puncher_host' },
    @{ Scenario = 'trap_crates'; Case = 'puncher_client' },
    # Armas sueltas en red: las suelta y las simula el host; el cliente las dibuja con lo que le llega.
    # Mismo registro de apariciones en los dos, y el arma dibujada sigue al cuerpo del host. Y con mala red.
    @{ Scenario = 'weapon_drops'; Case = 'basic' },
    @{ Scenario = 'weapon_drops'; Case = 'lag' },
    # Recoger y lanzar armas en red: el que lanza en el host, en el cliente, y 2 + 1 (M3). Mismo dueno
    # de cada arma, mismo % y mismos registros en todos los procesos.
    @{ Scenario = 'weapon_pickup'; Case = 'host_throws' },
    @{ Scenario = 'weapon_pickup'; Case = 'client_throws' },
    # Y con el cliente llegando tarde a la hora en que el host quita el arma (regresion de una carrera del guion).
    @{ Scenario = 'weapon_pickup'; Case = 'client_throws_late' },
    # Y con el host llegando tarde a medir el arma en la mano (regresion de una carrera del guion).
    @{ Scenario = 'weapon_pickup'; Case = 'client_throws_host_late' },
    @{ Scenario = 'weapon_pickup'; Case = 'm3' },
    # La pistola en red: el tirador en el host, en el cliente, 2 + 1 (M3) y con mala red. Misma municion,
    # mismo % y mismos registros de disparos y golpes en todos los procesos.
    @{ Scenario = 'pistol'; Case = 'host_shoots' },
    @{ Scenario = 'pistol'; Case = 'client_shoots' },
    @{ Scenario = 'pistol'; Case = 'm3' },
    @{ Scenario = 'pistol'; Case = 'lag' },
    # La espada y la lanza en red: el atacante en el host, en el cliente, 2 + 1 (M3) y con mala red.
    # Mismo % y mismos registros de golpes en todos los procesos.
    @{ Scenario = 'melee_weapons'; Case = 'host_attacks' },
    @{ Scenario = 'melee_weapons'; Case = 'client_attacks' },
    @{ Scenario = 'melee_weapons'; Case = 'm3' },
    @{ Scenario = 'melee_weapons'; Case = 'lag' },
    # Las armas con las reglas de partida, en red: quien pierde las vidas en el host, en el cliente, y
    # con mala red.
    @{ Scenario = 'weapon_rules'; Case = 'host_holder' },
    @{ Scenario = 'weapon_rules'; Case = 'client_holder' },
    @{ Scenario = 'weapon_rules'; Case = 'lag' },
    # La uzi, la escopeta y el sniper en red: el tirador en el host, en el cliente y con mala red. Misma
    # municion, mismo % y mismos registros de disparos (un perdigon es un disparo) y golpes en todos.
    @{ Scenario = 'guns'; Case = 'host_shoots' },
    @{ Scenario = 'guns'; Case = 'client_shoots' },
    @{ Scenario = 'guns'; Case = 'lag' },
    # Mecanicas de mapa en red. Plataforma movil y ascensor: quien se sube en el host y en el cliente; la
    # misma posicion de cada plataforma a la misma hora de red y el titere encima de ella en el otro proceso.
    @{ Scenario = 'mech_platform'; Case = 'rider_host' },
    @{ Scenario = 'mech_platform'; Case = 'rider_client' },
    # Plataforma giratoria: quien se sube en el host y en el cliente; mismo centro y mismo giro a la misma
    # hora de red, y el titere en el mismo punto de la plataforma.
    @{ Scenario = 'mech_spin'; Case = 'rider_host' },
    @{ Scenario = 'mech_spin'; Case = 'rider_client' },
    # Cinta transportadora: quien se sube en el host y en el cliente; el titere viaja a la velocidad de la cinta.
    @{ Scenario = 'mech_belt'; Case = 'rider_host' },
    @{ Scenario = 'mech_belt'; Case = 'rider_client' },
    # Plataforma fantasma: quien se sube en el host y en el cliente; el mismo ciclo a la misma hora de red.
    @{ Scenario = 'mech_ghost'; Case = 'rider_host' },
    @{ Scenario = 'mech_ghost'; Case = 'rider_client' },
    # Paredes que aplastan: la victima en el host y en el cliente; el mismo hueco a la misma hora de red,
    # mismos golpes y mismo %.
    @{ Scenario = 'mech_crusher'; Case = 'victim_host' },
    @{ Scenario = 'mech_crusher'; Case = 'victim_client' },
    # Pilar que se hunde: quien se sube en el host y en el cliente; la misma lista de cambios y la misma
    # posicion del pilar en los dos procesos.
    @{ Scenario = 'mech_pillar'; Case = 'rider_host' },
    @{ Scenario = 'mech_pillar'; Case = 'rider_client' },
    # Laser de barrido: la victima en el host y en el cliente; el mismo angulo a la misma hora de red,
    # mismos golpes y mismo %.
    @{ Scenario = 'mech_sweep'; Case = 'victim_host' },
    @{ Scenario = 'mech_sweep'; Case = 'victim_client' },
    # Bola de pinchos en pendulo: la victima en el host y en el cliente; la misma posicion de la bola a la
    # misma hora de red, mismos golpes y mismo %.
    @{ Scenario = 'mech_pendulum'; Case = 'victim_host' },
    @{ Scenario = 'mech_pendulum'; Case = 'victim_client' },
    # Rotacion de mapas: cuatro partidas por rondas con cuatro reglas (en orden, al azar en un tema, al
    # azar entre todos con un tema fuera y un mapa concreto); host y cliente cargan el mismo mapa en
    # cada ronda y ven las mismas opciones.
    @{ Scenario = 'maps_smoke'; Case = 'rotation' },
    # Paredes con el cliente llegando tarde a cada cierre de paso (el host ya hizo reaparecer a la victima):
    # las medidas de % no dependen de cuando se miren.
    @{ Scenario = 'mech_crusher'; Case = 'victim_host_late' },
    # El lanzacohetes en red (6d): el tirador en el host, en el cliente y con mala red. Mismo %, misma
    # municion y mismos registros de disparos, finales de proyectil y golpes en los dos procesos.
    @{ Scenario = 'rocket'; Case = 'host_shoots' },
    @{ Scenario = 'rocket'; Case = 'client_shoots' },
    @{ Scenario = 'rocket'; Case = 'lag' },
    # El lanzagranadas en red (6d): el tirador en el host, en el cliente y con mala red. Mismo %, misma
    # municion y mismos registros de disparos, rebotes y explosiones en los dos procesos; los rebotes que
    # calcula cada uno coinciden con los que anuncia el host.
    @{ Scenario = 'grenade'; Case = 'host_shoots' },
    @{ Scenario = 'grenade'; Case = 'client_shoots' },
    @{ Scenario = 'grenade'; Case = 'lag' },
    # El propulsor en red (6d): el tirador en el host, en el cliente y con mala red. Mismo %, mismas
    # vidas, misma municion y mismos registros de disparos, pegados y finales en los dos procesos.
    @{ Scenario = 'thruster'; Case = 'host_shoots' },
    @{ Scenario = 'thruster'; Case = 'client_shoots' },
    @{ Scenario = 'thruster'; Case = 'lag' },
    # Explosiones y cajas rompibles en red (nivel 1): las mismas cajas rotas y la misma lista de cambios
    # en los dos procesos.
    @{ Scenario = 'explosive_levels'; Case = 'crates' },
    # Las armas de fuego de la segunda tanda en red: el tirador en el host, en el cliente y con mala red.
    @{ Scenario = 'guns2'; Case = 'host_shoots' },
    @{ Scenario = 'guns2'; Case = 'client_shoots' },
    @{ Scenario = 'guns2'; Case = 'lag' },
    # El director de armas en red (modo Bayes): decide el host; el cliente ve aparecer las mismas armas en
    # los mismos sitios y a las mismas horas (nada nuevo viaja por la red); ninguna peticion rechazada.
    @{ Scenario = 'director'; Case = 'basic' },
    @{ Scenario = 'director'; Case = 'lag' },
    # La lava con mala red, la victima en el cliente: su PC aplica el rebote al tocar la lava sin esperar
    # al host (que solo lo confirma), asi que se hunde y sube lo mismo que sin latencia.
    @{ Scenario = 'trap_lava'; Case = 'lag' },
    # Y con el cliente parado 260 ms al ver un cambio de nivel (regresion de una carrera del guion).
    @{ Scenario = 'level_select'; Case = 'basic_late' },
    # Y con las respuestas del anfitrion llegando 300 ms tarde al rechazo de una peticion del cliente.
    @{ Scenario = 'level_select'; Case = 'denied_late' },
    # Y con el cliente tarde a la peticion falsa de fuera de juego (regresion de una carrera del guion).
    @{ Scenario = 'ability_dash'; Case = 'user_client_late' },
    # Y con el cliente llegando tarde a la hora en que los dos piden el arma del paso A (regresion de una carrera del guion).
    @{ Scenario = 'weapon_pickup'; Case = 'contest_late' },
    # Y con el cliente enterandose tarde de los rechazos del host (regresion de una carrera del guion).
    @{ Scenario = 'net_play'; Case = 'basic_late' },
    # Y con el host midiendo 120 ticks tarde: el cliente no se va hasta que el host avisa de que ha medido (regresion de una carrera del guion).
    @{ Scenario = 'net_sync'; Case = 'basic_late' },
    # Y con el cliente pidiendo el arma casi al final de la ventana, con mala red (regresion de una carrera del guion).
    @{ Scenario = 'guns'; Case = 'lag_late' },
    # Y con el observador tarde a la racha de la uzi y parado 600 ms a mitad de ella (regresion de otras dos carreras del guion).
    @{ Scenario = 'guns'; Case = 'host_shoots_late' },
    # Y con las respuestas del anfitrion llegando 300 ms tarde al rechazo de un color cogido (regresion de una carrera del guion).
    @{ Scenario = 'lobby_flow'; Case = 'm3_late' },
    # Y con el cliente pidiendo la espada casi al final de la ventana y 120 ms en cada sentido (regresion de una carrera del guion).
    @{ Scenario = 'melee_weapons'; Case = 'lag_late' },
    # Y con el cliente leyendo la hora de la ronda 30 ms por detras (regresion de una carrera del guion).
    @{ Scenario = 'weapon_drops'; Case = 'basic_late' },
    # Y con el cliente pidiendo la pistola casi al final de la ventana, con mala red (regresion de una carrera del guion).
    @{ Scenario = 'pistol'; Case = 'lag_late' },
    # Y sin margen de asentado: el disparo espera a ver los titeres en su sitio (regresion de una carrera del guion).
    @{ Scenario = 'weapon_rules'; Case = 'host_holder_late' },
    # Y con el cliente pidiendo el arma casi al final de la ventana, con mala red.
    @{ Scenario = 'weapon_rules'; Case = 'lag_late' },
    # Y con el ultimo propulsor de T4 saliendo 5 ticks tarde, con mala red: la victima no se suelta hasta llevar los cuatro (regresion de una carrera del guion).
    @{ Scenario = 'thruster'; Case = 'lag_late' },
    # Y con el cliente pidiendo el arma casi al final de la ventana, con mala red (armas de fuego de la segunda tanda).
    @{ Scenario = 'guns2'; Case = 'lag_late' },
    # Y con el atacante pulsando tarde el golpe fuerte del paso 5 (regresion de una carrera del guion).
    @{ Scenario = 'shield'; Case = 'strong_late' },
    # Y con el proceso que mira parado 500 ms antes del ultimo cambio del escudo (regresion de otra carrera del guion).
    @{ Scenario = 'shield'; Case = 'stall_late' },
    # Y con el rival invencible colocado 90 ticks tarde: quien embiste espera a verlo en su sitio (regresion de una carrera del guion).
    @{ Scenario = 'ability_dash'; Case = 'rival_late' },
    # Y con el cliente enviando tarde las peticiones falsas de despues del golpe fuerte (regresion de una carrera del guion).
    @{ Scenario = 'hit_pipeline'; Case = 'forge_late' },
    # Y con los dos clientes colocando a sus jugadores tarde para la peticion de lejos, con mala red (regresion de una carrera del guion).
    @{ Scenario = 'hit_pipeline'; Case = 'place_late' },
    # Cajas fisicas en red: quien pega en el host, en el cliente, con mala red y con el cliente llegando
    # tarde a cada paso. La misma lista de reposos (pose exacta de cada caja al quedarse quieta), las
    # mismas cajas quitadas y la misma pose final de cada caja en los dos procesos.
    @{ Scenario = 'mech_boxes'; Case = 'puncher_host' },
    @{ Scenario = 'mech_boxes'; Case = 'puncher_client' },
    @{ Scenario = 'mech_boxes'; Case = 'lag' },
    @{ Scenario = 'mech_boxes'; Case = 'puncher_host_late' },
    # Barriles en red: quien enciende en el host, en el cliente, con mala red y con el cliente llegando
    # tarde. Los mismos cambios de estado, las mismas explosiones a la misma hora de red y el mismo %.
    @{ Scenario = 'mech_barrels'; Case = 'lighter_host' },
    @{ Scenario = 'mech_barrels'; Case = 'lighter_client' },
    @{ Scenario = 'mech_barrels'; Case = 'lag' },
    @{ Scenario = 'mech_barrels'; Case = 'lighter_host_late' },
    # Hielo en red: quien rompe en el host, en el cliente, con mala red y con el cliente llegando tarde.
    # Los mismos cambios de aguante en el mismo orden en los dos procesos.
    @{ Scenario = 'mech_ice'; Case = 'breaker_host' },
    @{ Scenario = 'mech_ice'; Case = 'breaker_client' },
    @{ Scenario = 'mech_ice'; Case = 'lag' },
    @{ Scenario = 'mech_ice'; Case = 'breaker_host_late' },
    # Cadenas en red: quien dispara en el host, en el cliente, con mala red y con el cliente llegando tarde.
    # Los mismos cambios (cadenas y vaiven) y la plataforma en el mismo sitio en cada marca.
    @{ Scenario = 'mech_chains'; Case = 'shooter_host' },
    @{ Scenario = 'mech_chains'; Case = 'shooter_client' },
    @{ Scenario = 'mech_chains'; Case = 'lag' },
    @{ Scenario = 'mech_chains'; Case = 'shooter_host_late' },
    # Guardianes del trono (sub-fase L7): la onda del Portero da una vez, cinco golpes fuertes lo marean (el
    # host decide el aguante y la hora a la que despierta), mareado no da y al despertar vuelve entero; igual
    # en los dos procesos, con quien pega en el host, en el cliente, con mala red y llegando tarde.
    @{ Scenario = 'boss'; Case = 'striker_host' },
    @{ Scenario = 'boss'; Case = 'striker_client' },
    @{ Scenario = 'boss'; Case = 'lag' },
    @{ Scenario = 'boss'; Case = 'striker_host_late' },
    @{ Scenario = 'boss_attacks'; Case = 'lethal_client' }
)

# Escenarios M1 que corren solos (ningun otro Godot del gate a la vez) y antes que los demas, en el
# orden de la lista de arriba. Con -Jobs 1 no cambia nada: todo corre solo y en el orden de la lista.
#   engine_probe: si no corre el motor de fisicas configurado, nada de lo demas vale.
#   perf4: mide con el reloj de la maquina lo que cuesta un tick; con otros procesos al lado saldria
#          mas caro de lo que es (medido: media 0.95 ms solo, 1.14 ms con 4 corridas a la vez; max 1.5).
$soloScenarios = @('engine_probe', 'perf4')

# Margen del gate sobre el timeout propio de run_scene.ps1 (4 x Seconds + 60 s), por si lo que no
# termina es el propio lanzador. Pasado ese tiempo se mata su arbol de procesos por su PID.
$launcherGraceSec = 60
# Memoria que se reserva por corrida en paralelo. Medido: ~130 MB el Godot headless de un escenario y
# ~70 MB su PowerShell. Si no hay tanta libre para -Jobs corridas, se lanzan menos a la vez.
$jobMemoryMb = 300

# Reintentos de M2 (ADR-007): cuantas veces se repite un par que fallo, y el tope de intermitentes.
$retryCount = 5
$maxIntermittent = 2

# Solo para probar el gate: SB_GATE_TEST_FAIL=<escenario>/<caso>:<veces>[,<escenario>/<caso>:<veces>...].
# Ver la cabecera.
$simLeft = @{}
$simRaw = [string]$env:SB_GATE_TEST_FAIL
if ($simRaw) {
    foreach ($entry in $simRaw.Split(',')) {
        $simValid = $entry -match '^([a-z0-9_]+/[a-z0-9_]+):([1-9][0-9]{0,2})$'
        if (-not $simValid) {
            Write-Output ("Gate: FAIL en SB_GATE_TEST_FAIL: '{0}' no es <escenario>/<caso>:<veces>" -f $entry)
            exit 1
        }
        $simLeft[$Matches[1]] = [int]$Matches[2]
    }
    if (-not $Only) {
        Write-Output 'Gate: FAIL en SB_GATE_TEST_FAIL: solo se admite junto a -Only (un gate completo no se simula)'
        exit 1
    }
    foreach ($simKey in @($simLeft.Keys | Sort-Object)) {
        Write-Output ("AVISO: SB_GATE_TEST_FAIL activo: el par {0} fallara SIMULADO sus primeras {1} ejecuciones (sin Godot)" -f $simKey, $simLeft[$simKey])
    }
}

$summary = @()
$tags = @()
if ($Only) { $tags += "parcial: $Only" }
if ($SkipM2) { $tags += 'sin M2' }
if ($simLeft.Count -gt 0) { $tags += 'SIMULADO' }
$gateLabel = 'Gate'
if ($tags.Count -gt 0) { $gateLabel = 'Gate ({0})' -f ($tags -join ', ') }
if ($Jobs -lt 1) { $Jobs = 1 }

$outDir = Join-Path (Split-Path -Parent $PSScriptRoot) '.out'
$gateLogDir = Join-Path $outDir 'logs\gate'
$timesPath = Join-Path $outDir 'gate_times.txt'
$failuresDir = Join-Path $outDir 'failures'
$summaryPath = Join-Path $failuresDir 'resumen.txt'
$times = New-Object System.Collections.ArrayList
$gateClock = [System.Diagnostics.Stopwatch]::StartNew()
# La salida de un PowerShell hijo redirigida a un archivo va en la codificacion de la consola.
$childEncoding = [System.Text.Encoding]::Default
try { $childEncoding = [Console]::OutputEncoding } catch { $childEncoding = [System.Text.Encoding]::Default }

function Format-Sec {
    param([double]$Value)
    return $Value.ToString('0.0', [System.Globalization.CultureInfo]::InvariantCulture)
}

function Add-Time {
    # Una linea de .out\gate_times.txt: "<que> <segundos de reloj> [mas datos]".
    param([string]$What, [double]$Sec, [string]$More = '')
    $null = $script:times.Add(("{0} {1} {2}" -f $What, (Format-Sec $Sec), $More).Trim())
}

function Save-Times {
    Add-Time 'total' $script:gateClock.Elapsed.TotalSeconds
    New-Item -ItemType Directory -Force -Path $script:outDir | Out-Null
    Set-Content -LiteralPath $script:timesPath -Value $script:times -Encoding ASCII
}

function Invoke-Step {
    # Corre un script de tools\ en un PowerShell hijo y devuelve su salida y su exit code.
    param([string]$Script, [string[]]$StepArgs = @())
    $path = Join-Path $PSScriptRoot $Script
    $clock = [System.Diagnostics.Stopwatch]::StartNew()
    $output = @(& powershell -NoProfile -ExecutionPolicy Bypass -File $path @StepArgs)
    return [pscustomobject]@{ Code = $LASTEXITCODE; Output = $output; Seconds = $clock.Elapsed.TotalSeconds }
}

function Stop-Gate {
    param([string]$Step, $Result)
    $Result.Output | ForEach-Object { Write-Output "  $_" }
    Write-Output ("{0}: FAIL en {1} | {2}" -f $script:gateLabel, $Step, ($script:summary -join ' | '))
    Save-Times
    exit 1
}

function Copy-FileShared {
    # Copia un archivo aunque otro proceso lo tenga abierto para escribir (lectura compartida).
    param([string]$From, [string]$To)
    $in = New-Object System.IO.FileStream($From, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read,
        [System.IO.FileShare]::ReadWrite)
    try {
        $out = New-Object System.IO.FileStream($To, [System.IO.FileMode]::Create, [System.IO.FileAccess]::Write)
        try { $in.CopyTo($out) } finally { $out.Dispose() }
    } finally {
        $in.Dispose()
    }
}

function Save-FailureLogs {
    # Guarda en .out\failures\<fecha-hora>_<nombre>\ los archivos de una corrida fallida: de cada
    # { Dir; Filter } de $Sources, los archivos que casan, en la subcarpeta $Sub (logs, net...), y la
    # salida del lanzador en salida_lanzador.txt. Devuelve la ruta de la carpeta (relativa al proyecto).
    # Se llama antes de repetir nada: una repeticion sobrescribe los logs del par.
    param([string]$Name, [object[]]$Sources, [string[]]$Output = @())
    $stamp = (Get-Date).ToString('yyyyMMdd-HHmmss')
    $safe = $Name -replace '[^A-Za-z0-9_.-]', '_'
    $dir = Join-Path $script:failuresDir ("{0}_{1}" -f $stamp, $safe)
    $n = 1
    while (Test-Path -LiteralPath $dir) {
        $n++
        $dir = Join-Path $script:failuresDir ("{0}_{1}_{2}" -f $stamp, $safe, $n)
    }
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    $copied = 0
    foreach ($src in $Sources) {
        if (-not (Test-Path -LiteralPath $src.Dir)) { continue }
        $dest = Join-Path $dir $src.Sub
        foreach ($file in @(Get-ChildItem -LiteralPath $src.Dir -Filter $src.Filter -File -ErrorAction SilentlyContinue)) {
            New-Item -ItemType Directory -Force -Path $dest | Out-Null
            try {
                Copy-FileShared $file.FullName (Join-Path $dest $file.Name)
                $copied++
            } catch {
                $Output += ("GATE: no se pudo copiar {0}: {1}" -f $file.FullName, $_.Exception.Message)
            }
        }
    }
    $lines = @($Output) + @("GATE: {0} archivos de log copiados" -f $copied)
    [System.IO.File]::WriteAllLines((Join-Path $dir 'salida_lanzador.txt'), [string[]]$lines,
        (New-Object System.Text.UTF8Encoding($false)))
    $root = Split-Path -Parent $script:outDir
    return $dir.Substring($root.Length).TrimStart('\')
}

function Add-FailureSummary {
    # Una linea de .out\failures\resumen.txt (acumulativo): fecha | par | real/intermitente | carpetas.
    param([string]$Pair, [string]$Kind, [string[]]$Folders)
    New-Item -ItemType Directory -Force -Path $script:failuresDir | Out-Null
    $line = '{0} | {1} | {2} | {3}' -f (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'), $Pair, $Kind, ($Folders -join '; ')
    Add-Content -LiteralPath $script:summaryPath -Value $line -Encoding ASCII
}

function Save-SceneFailure {
    # Logs de una corrida M1 fallida (sin reintento): el log, la salida y el volcado de run_scene.ps1 y,
    # si hubo pool, la salida de la corrida que guardo el gate. Devuelve la carpeta.
    param([string]$Scenario, [int]$Seed, [string[]]$Output)
    $label = 'scene_{0}_s{1}_headless' -f $Scenario, $Seed
    $sources = @(
        @{ Dir = (Join-Path $script:outDir 'logs'); Filter = "$label.*"; Sub = 'logs' },
        @{ Dir = (Join-Path $script:outDir 'dumps'); Filter = "$label.*"; Sub = 'dumps' },
        @{ Dir = $script:gateLogDir; Filter = ('{0}_s{1}.*' -f $Scenario, $Seed); Sub = 'logs_gate' }
    )
    $folder = Save-FailureLogs ('{0}_s{1}' -f $Scenario, $Seed) $sources $Output
    Add-FailureSummary ('M1 {0} seed {1}' -f $Scenario, $Seed) 'real (M1, sin reintento)' @($folder)
    return $folder
}

function Save-PairFailure {
    # Logs de una ejecucion fallida de un par M2: todo lo que empieza por net_<escenario>_<caso>. en
    # .out\logs\ y .out\net\ (el punto final evita confundirlo con net_sync_three_lag). $Suffix es '' para
    # la primera ejecucion y '_rep<n>' para una repeticion.
    param($Pair, [string]$Suffix, [string[]]$Output)
    $label = 'net_{0}_{1}' -f $Pair.Scenario, $Pair.Case
    $sources = @(
        @{ Dir = (Join-Path $script:outDir 'logs'); Filter = "$label.*"; Sub = 'logs' },
        @{ Dir = (Join-Path $script:outDir 'net'); Filter = "$label.*"; Sub = 'net' }
    )
    return (Save-FailureLogs ('{0}_{1}{2}' -f $Pair.Scenario, $Pair.Case, $Suffix) $sources $Output)
}

function Invoke-NetPair {
    # Una ejecucion de un par M2 con run_net_pair.ps1. Con SB_GATE_TEST_FAIL activo para este par y
    # ejecuciones simuladas pendientes, la ejecucion es simulada (el lanzador no arranca Godot).
    param($Pair)
    $key = '{0}/{1}' -f $Pair.Scenario, $Pair.Case
    $stepArgs = @('-Scenario', $Pair.Scenario, '-Case', $Pair.Case)
    $simulated = $false
    if ($script:simLeft.ContainsKey($key) -and $script:simLeft[$key] -gt 0) {
        $script:simLeft[$key]--
        $stepArgs += '-SimulateFail'
        $simulated = $true
    }
    $r = Invoke-Step 'run_net_pair.ps1' $stepArgs
    return [pscustomobject]@{ Code = $r.Code; Output = $r.Output; Seconds = $r.Seconds; Simulated = $simulated }
}

function Test-Selected {
    # Sin -Only entra todo; con -Only, lo que contiene ese texto (sin distinguir mayusculas).
    param([string]$Name)
    if (-not $script:Only) { return $true }
    return ($Name.IndexOf($script:Only, [System.StringComparison]::OrdinalIgnoreCase) -ge 0)
}

function Get-SceneTimeout {
    # El timeout de reloj que run_scene.ps1 da a una corrida de $Seconds segundos de simulacion.
    param([int]$Seconds)
    return (4 * $Seconds + 60)
}

function Invoke-SceneAlone {
    # Una corrida M1 sola, como siempre: si falla, el gate acaba aqui.
    param($Sc, [int]$Seed)
    $r = Invoke-Step 'run_scene.ps1' @('-Scenario', $Sc.Name, '-Seconds', "$($Sc.Seconds)", '-Seed', "$Seed")
    Add-Time 'm1_run' $r.Seconds ("{0} seed {1} timeout {2} solo" -f $Sc.Name, $Seed, (Get-SceneTimeout $Sc.Seconds))
    if ($r.Code -ne 0) {
        $folder = Save-SceneFailure $Sc.Name $Seed $r.Output
        $r.Output = @($r.Output) + ("logs guardados en {0}" -f $folder)
        Stop-Gate ("M1 {0} seed {1}" -f $Sc.Name, $Seed) $r
    }
}

function Read-ChildLines {
    # Lineas de un archivo de salida de un proceso hijo. Lectura compartida: un nieto que siguiera vivo
    # tendria heredado el archivo abierto para escribir.
    param([string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) { return @() }
    $lines = @()
    $stream = New-Object System.IO.FileStream($Path, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read,
        [System.IO.FileShare]::ReadWrite)
    try {
        $reader = New-Object System.IO.StreamReader($stream, $script:childEncoding)
        while ($true) {
            $line = $reader.ReadLine()
            if ($null -eq $line) { break }
            $lines += $line
        }
    } finally {
        $stream.Dispose()
    }
    return $lines
}

function Start-SceneRun {
    # Lanza run_scene.ps1 en un PowerShell hijo, con su salida a un archivo, y vuelve sin esperar.
    # El veredicto de la corrida es el de siempre: lo calcula run_scene.ps1 (su exit code y su salida).
    param($Chain, [int]$Seed)
    $label = '{0}_s{1}' -f $Chain.Name, $Seed
    $stdout = Join-Path $script:gateLogDir "$label.out.txt"
    $stderr = Join-Path $script:gateLogDir "$label.err.txt"
    Remove-Item -LiteralPath $stdout, $stderr -Force -ErrorAction SilentlyContinue
    $scriptPath = Join-Path $PSScriptRoot 'run_scene.ps1'
    $argLine = '-NoProfile -ExecutionPolicy Bypass -File "{0}" -Scenario {1} -Seconds {2} -Seed {3}' -f `
        $scriptPath, $Chain.Name, $Chain.Seconds, $Seed
    $proc = Start-Process -FilePath 'powershell.exe' -ArgumentList $argLine -PassThru -WindowStyle Hidden `
        -RedirectStandardOutput $stdout -RedirectStandardError $stderr
    $null = $proc.Handle  # necesario para que ExitCode se rellene
    $limit = (Get-SceneTimeout $Chain.Seconds) + $script:launcherGraceSec
    return [pscustomobject]@{
        Chain    = $Chain
        Name     = $Chain.Name
        Seed     = $Seed
        Order    = $Chain.Order * 1000 + $Chain.Next
        Process  = $proc
        Stdout   = $stdout
        Stderr   = $stderr
        Clock    = [System.Diagnostics.Stopwatch]::StartNew()
        LimitSec = $limit
        Deadline = (Get-Date).AddSeconds($limit)
    }
}

function Complete-SceneRun {
    # Recoge una corrida lanzada con Start-SceneRun que ya termino o a la que se le acabo el tiempo.
    param($Run)
    $proc = $Run.Process
    $killed = $false
    if (-not $proc.HasExited) {
        $killed = $true
        & taskkill /PID $proc.Id /T /F | Out-Null
        $proc.WaitForExit(5000) | Out-Null
    } else {
        $proc.WaitForExit()
    }
    $seconds = $Run.Clock.Elapsed.TotalSeconds
    $code = if ($killed) { -1 } else { $proc.ExitCode }
    $output = @(Read-ChildLines $Run.Stdout)
    $output += @(Read-ChildLines $Run.Stderr | Where-Object { $_.Trim() } | ForEach-Object { "stderr: $_" })
    if ($killed) {
        $output += ("GATE: el lanzador de {0} seed {1} no termino en {2} s; matado por su PID" -f `
                $Run.Name, $Run.Seed, $Run.LimitSec)
    }
    Add-Time 'm1_run' $seconds ("{0} seed {1} timeout {2}" -f $Run.Name, $Run.Seed, (Get-SceneTimeout $Run.Chain.Seconds))
    return [pscustomobject]@{
        Name = $Run.Name; Seed = $Run.Seed; Order = $Run.Order; Code = $code; Output = $output; Seconds = $seconds
    }
}

function Invoke-ScenePool {
    # Corre los escenarios dados, como mucho $MaxJobs corridas a la vez. Las semillas de un mismo
    # escenario van una detras de otra y en su orden. Al primer fallo no lanza ninguna mas y espera a
    # las que estan en marcha. Devuelve el resultado de cada corrida lanzada.
    param([object[]]$Scenarios, [int]$MaxJobs)
    New-Item -ItemType Directory -Force -Path $script:gateLogDir | Out-Null
    $chains = @()
    $order = 0
    foreach ($sc in $Scenarios) {
        $chains += [pscustomobject]@{
            Name = $sc.Name; Seconds = [int]$sc.Seconds; Seeds = @($sc.Seeds); Next = 0; Busy = $false; Order = $order
        }
        $order++
    }
    $running = @()
    $done = @()
    $failed = $false
    try {
        while ($true) {
            $still = @()
            foreach ($run in $running) {
                if ($run.Process.HasExited -or (Get-Date) -gt $run.Deadline) {
                    $result = Complete-SceneRun $run
                    $run.Chain.Busy = $false
                    if ($result.Code -ne 0) { $failed = $true }
                    $done += $result
                } else {
                    $still += $run
                }
            }
            $running = $still
            while ((-not $failed) -and $running.Count -lt $MaxJobs) {
                # La cadena libre a la que mas simulacion le queda: asi las largas no se quedan para el
                # final, cuando ya no habria nada con que solaparlas.
                $next = $null
                $nextLeft = -1
                foreach ($chain in $chains) {
                    if ($chain.Busy -or $chain.Next -ge $chain.Seeds.Count) { continue }
                    $left = ($chain.Seeds.Count - $chain.Next) * $chain.Seconds
                    if ($left -gt $nextLeft) { $next = $chain; $nextLeft = $left }
                }
                if ($null -eq $next) { break }
                $next.Busy = $true
                $running += Start-SceneRun $next ([int]$next.Seeds[$next.Next])
                $next.Next++
            }
            if ($running.Count -eq 0) { break }
            Start-Sleep -Milliseconds 100
        }
    } finally {
        # Solo se llega aqui con algo vivo si el gate se interrumpe: no dejar procesos huerfanos.
        foreach ($run in $running) {
            if (-not $run.Process.HasExited) { & taskkill /PID $run.Process.Id /T /F | Out-Null }
        }
    }
    return $done
}

$m1 = @($scenarios | Where-Object { Test-Selected $_.Name })
$m2 = @()
if (-not $SkipM2) { $m2 = @($netPairs | Where-Object { Test-Selected ('{0}/{1}' -f $_.Scenario, $_.Case) }) }
if ($Only -and ($m1.Count + $m2.Count) -eq 0) {
    Stop-Gate 'seleccion' ([pscustomobject]@{ Output = @("ningun escenario M1 ni caso M2 de los que corren contiene '$Only'") })
}
Add-Time 'gate' 0 ("jobs {0} skipm2 {1} only '{2}'" -f $Jobs, [bool]$SkipM2, $Only)

$r = Invoke-Step 'import.ps1'
Add-Time 'import' $r.Seconds
if ($r.Code -ne 0) { Stop-Gate 'import' $r }
$summary += 'import OK'

$r = Invoke-Step 'check_rules.ps1'
Add-Time 'lint' $r.Seconds
if ($r.Code -ne 0) { Stop-Gate 'lint' $r }
$summary += 'lint OK'

$r = Invoke-Step 'fmt.ps1'
Add-Time 'fmt' $r.Seconds
if ($r.Code -ne 0) { Stop-Gate 'fmt' $r }
$summary += 'fmt OK'

if ($Only) {
    $summary += 'gut OMITIDO'
} else {
    $r = Invoke-Step 'run_tests.ps1'
    Add-Time 'gut' $r.Seconds
    if ($r.Code -ne 0) { Stop-Gate 'gut' $r }
    $gutLine = @($r.Output | Where-Object { $_ -match '^gut: tests=(\d+) failures=(\d+)' })[-1]
    $null = $gutLine -match 'tests=(\d+) failures=(\d+)'
    $summary += ("gut {0}/{0}" -f $Matches[1])
}

if ($Jobs -gt 1) {
    $freeMb = 0
    try { $freeMb = [int]((Get-CimInstance Win32_OperatingSystem -ErrorAction Stop).FreePhysicalMemory / 1024) } catch { $freeMb = 0 }
    $fit = [int][Math]::Max(1, [Math]::Floor($freeMb / $jobMemoryMb))
    if ($freeMb -gt 0 -and $fit -lt $Jobs) {
        Write-Output ("AVISO: {0} MB de memoria libre: M1 corre con -Jobs {1} en vez de {2}" -f $freeMb, $fit, $Jobs)
        $Jobs = $fit
    }
    Add-Time 'm1_jobs' 0 ("jobs {0} libre_mb {1}" -f $Jobs, $freeMb)
}

$m1Clock = [System.Diagnostics.Stopwatch]::StartNew()
$runs = 0
$wanted = 0
$pooled = @()
foreach ($sc in $m1) {
    $wanted += @($sc.Seeds).Count
    if ($Jobs -gt 1 -and ($soloScenarios -notcontains $sc.Name)) { $pooled += $sc; continue }
    foreach ($seed in $sc.Seeds) {
        Invoke-SceneAlone $sc $seed
        $runs++
    }
}
if ($pooled.Count -gt 0) {
    $poolClock = [System.Diagnostics.Stopwatch]::StartNew()
    $results = @(Invoke-ScenePool -Scenarios $pooled -MaxJobs $Jobs | Sort-Object Order)
    Add-Time 'm1_pool' $poolClock.Elapsed.TotalSeconds ("jobs {0} corridas {1}" -f $Jobs, $results.Count)
    $bad = @($results | Where-Object { $_.Code -ne 0 })
    $runs += ($results.Count - $bad.Count)
    if ($bad.Count -gt 0) {
        # La salida de cada corrida que fallo, como siempre, y una linea con lo que paso con las demas.
        $lines = @()
        foreach ($item in $bad) {
            $lines += $item.Output
            $lines += ("logs guardados en {0}" -f (Save-SceneFailure $item.Name $item.Seed $item.Output))
        }
        $lines += ("M1 con -Jobs {0}: {1} OK, {2} FAIL, {3} sin lanzar; la salida de cada corrida esta en {4}" -f `
                $Jobs, $runs, $bad.Count, ($wanted - $runs - $bad.Count), $gateLogDir)
        $steps = @($bad | ForEach-Object { 'M1 {0} seed {1}' -f $_.Name, $_.Seed })
        Add-Time 'm1' $m1Clock.Elapsed.TotalSeconds
        Stop-Gate ($steps -join ', ') ([pscustomobject]@{ Output = $lines })
    }
}
Add-Time 'm1' $m1Clock.Elapsed.TotalSeconds
if ($runs -ne $wanted) {
    Stop-Gate 'M1' ([pscustomobject]@{ Output = @("se esperaban $wanted corridas y terminaron $runs") })
}
$summary += ("M1 {0}/{0}" -f $runs)

if ($SkipM2) {
    $summary += 'M2 OMITIDO'
} else {
    $m2Clock = [System.Diagnostics.Stopwatch]::StartNew()
    foreach ($simKey in @($simLeft.Keys | Sort-Object)) {
        if (@($m2 | Where-Object { ('{0}/{1}' -f $_.Scenario, $_.Case) -eq $simKey }).Count -eq 0) {
            Write-Output ("AVISO: SB_GATE_TEST_FAIL: el par {0} no corre con este -Only; no se simula nada con el" -f $simKey)
        }
    }

    # Paso 1: todos los pares, uno tras otro. Un par que falla se anota, con sus logs ya guardados, y
    # el gate sigue (ADR-007). Los logs se guardan ahora, antes de repetir nada.
    $m2Failed = @()
    foreach ($pair in $m2) {
        $key = '{0}/{1}' -f $pair.Scenario, $pair.Case
        $r = Invoke-NetPair $pair
        Add-Time 'm2_case' $r.Seconds $key
        if ($r.Code -eq 0) { continue }
        $folder = Save-PairFailure $pair '' $r.Output
        Write-Output ("M2 {0}: FAIL en {1} s; logs en {2}" -f $key, (Format-Sec $r.Seconds), $folder)
        $m2Failed += [pscustomobject]@{
            Pair = $pair; Key = $key; Output = $r.Output; Folders = @($folder); Simulated = $r.Simulated
            RepFailed = 0; RepOutputs = @(); RepSeconds = 0.0
        }
    }

    # Mas de $maxIntermittent pares fallidos en la primera pasada: el gate ya es FAIL pase lo que pase
    # (o hay un fallo real, o hay mas de $maxIntermittent intermitentes), asi que repetirlos solo cuesta
    # tiempo. Sus logs ya estan guardados; no se repite nada.
    if ($m2Failed.Count -gt $maxIntermittent) {
        foreach ($f in $m2Failed) {
            $mark = if ($f.Simulated) { ' [SIMULADO]' } else { '' }
            Add-FailureSummary $f.Key ("fallo en la primera pasada, sin repetir ({0} pares fallaron){1}" -f $m2Failed.Count, $mark) $f.Folders
            Write-Output ("  {0}: salida de la primera ejecucion (logs en {1}):" -f $f.Key, $f.Folders[0])
            $f.Output | ForEach-Object { Write-Output "    $_" }
        }
        Add-Time 'm2_sin_repetir' 0 ("{0} pares fallan en la primera pasada" -f $m2Failed.Count)
        Add-Time 'm2' $m2Clock.Elapsed.TotalSeconds
        $tail = @($summary) + ('fallan: ' + ((@($m2Failed | ForEach-Object { $_.Key })) -join ', '))
        Write-Output ("{0}: FAIL en M2: {1} pares fallan en la primera pasada (sin repetir) | {2}" -f $gateLabel, $m2Failed.Count, ($tail -join ' | '))
        Save-Times
        exit 1
    }

    # Paso 2: cada par fallido, 5 veces seguidas (las 5 aunque una falle, para saber cuantas fallaron).
    # Alguna falla: fallo real. Pasan las 5: intermitente.
    $real = @()
    $intermittent = @()
    foreach ($f in $m2Failed) {
        for ($n = 1; $n -le $retryCount; $n++) {
            $r = Invoke-NetPair $f.Pair
            if ($r.Simulated) { $f.Simulated = $true }
            $f.RepSeconds += $r.Seconds
            $verdict = if ($r.Code -eq 0) { 'OK' } else { 'FAIL' }
            Add-Time 'm2_retry' $r.Seconds ("{0} rep {1} de {2} {3}" -f $f.Key, $n, $retryCount, $verdict)
            if ($r.Code -eq 0) { continue }
            $f.RepFailed++
            $folder = Save-PairFailure $f.Pair ("_rep{0}" -f $n) $r.Output
            $f.Folders += $folder
            $repLines = @(("repeticion {0} de {1} (logs en {2}):" -f $n, $retryCount, $folder)) + @($r.Output)
            $f.RepOutputs += ,$repLines
        }
        $mark = if ($f.Simulated) { ' [SIMULADO]' } else { '' }
        if ($f.RepFailed -eq 0) {
            $intermittent += $f
            Add-Time 'm2_intermitente' $f.RepSeconds ("{0} {1}/{1} {2}" -f $f.Key, $retryCount, $mark.Trim())
            Add-FailureSummary $f.Key ("intermitente ({0}/{0} repeticiones OK){1}" -f $retryCount, $mark) $f.Folders
        } else {
            $real += $f
            Add-Time 'm2_real' $f.RepSeconds ("{0} falla al repetir: {1} de {2} {3}" -f $f.Key, $f.RepFailed, $retryCount, $mark.Trim())
            Add-FailureSummary $f.Key ("real (falla al repetir: {0} de {1}){2}" -f $f.RepFailed, $retryCount, $mark) $f.Folders
        }
    }
    Add-Time 'm2' $m2Clock.Elapsed.TotalSeconds

    $tooMany = $intermittent.Count -gt $maxIntermittent
    $named = @($intermittent | ForEach-Object { '{0} {1}/{1}' -f $_.Key, $retryCount }) -join ', '
    if ($real.Count -gt 0 -or $tooMany) {
        # Fallo del gate. Se ensena la salida de la primera ejecucion de cada fallo real y de sus
        # repeticiones fallidas; los logs de todas estan en .out\failures\.
        foreach ($f in $real) {
            Write-Output ("  {0}: salida de la primera ejecucion (logs en {1}):" -f $f.Key, $f.Folders[0])
            $f.Output | ForEach-Object { Write-Output "    $_" }
            foreach ($rep in $f.RepOutputs) { $rep | ForEach-Object { Write-Output "    $_" } }
        }
        $parts = @()
        if ($real.Count -gt 0) {
            $parts += ('M2 ' + (@($real | ForEach-Object { '{0} (falla al repetir: {1} de {2})' -f $_.Key, $_.RepFailed, $retryCount }) -join ', '))
            if ($tooMany) { $parts[0] += (', demasiados intermitentes ({0})' -f $intermittent.Count) }
        } else {
            $parts += ('M2: demasiados intermitentes ({0})' -f $intermittent.Count)
        }
        $tail = @($summary)
        if ($intermittent.Count -gt 0) { $tail += ('intermitentes: ' + $named) }
        Write-Output ("{0}: FAIL en {1} | {2}" -f $gateLabel, $parts[0], ($tail -join ' | '))
        Save-Times
        exit 1
    }
    $m2Text = "M2 {0}/{0}" -f $m2.Count
    if ($intermittent.Count -gt 0) { $m2Text += (' (intermitentes: {0})' -f $named) }
    $summary += $m2Text
}

Write-Output ("{0}: {1}" -f $gateLabel, ($summary -join ' | '))
Save-Times
exit 0
