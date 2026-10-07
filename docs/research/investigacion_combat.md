# Investigacion: Diseno de combate tipo Smash + armas y niveles de Stick Fight

> Material de apoyo generado el 2026-10-07 por agentes de investigacion. **Si contradice `docs/PLAN.md`, manda `docs/PLAN.md`.**
> Nada de esto se ejecuto en Godot: los datos marcados como no verificados se comprueban en la sub-fase que los usa.

## Resumen

AREA: diseno de juego (reglas Smash + combate por fisicas Stick Fight). Investigacion solo web, sin tocar el sistema.
1) Reglas Smash confirmadas en SmashWiki con numeros: formula de knockback KB = ((((p/10 + p*d/20) * 200/(w+100) * 1.4) + 18) * s + b) * r; velocidad de lanzamiento = KB*0.03 u/frame con decaimiento 0.051/frame; tumble a KB > 80; hitstun = 0.4*KB frames; hitlag Ultimate = floor((d*0.65+6)*h) max 30 frames (x0.925 con 3 jugadores, x0.862 con 4); DI max ~18 grados (Melee) / 0.17 rad (Ultimate); respawn con 120 frames de invencibilidad; escudo 50 HP.
2) Adaptacion a ragdoll (propuesta derivada, no fuente unica): calcular KB con la formula Smash y convertirlo en un cambio de velocidad aplicado a TODAS las partes del ragdoll a la vez (impulso = masa_parte * v_launch) para que el centro de masa salga determinista; dano y knockback salen de datos (AttackData), nunca de la velocidad de la colision fisica; durante hitstun se baja la 'fuerza muscular' del ragdoll a ~0.1 y se recupera en rampa.
3) Stick Fight: Landfall West, 28-sep-2017, Unity, 2-4 jugadores, 100 niveles oficiales, HP 100 (no %), punos 22 dano, arma lanzada 55, ~40 armas (lista con stats de guia comunitaria), armas aparecen aleatorias ~15 s tras empezar, bloqueo por toque que refleja balas, rondas sin final de partida, corona en el ganador previo. Landfall anima con fuerzas: 'standing handler' (fuerza hacia arriba segun distancia cabeza-suelo via curva) + torque en piernas.
4) No existe un framework maduro de platform fighter para Godot 4.7: Fray (MIT, 4.2+, alpha, ultimo commit ene-2024), PlatformFighterGodot (sin licencia, 2021), DrawFight (sin licencia, C#). Lo mas util: godot-game-feel-lab (MIT, probado en 4.7.2) y Phantom Camera (MIT, 4.4+, group follow + auto zoom). Recomendacion: codigo propio, usar repos solo como referencia.
5) APIs Godot 4.7 verificadas en docs oficiales: RigidBody2D.apply_impulse/apply_central_impulse/apply_torque, PinJoint2D (angular_limit_*, motor_*), Engine.time_scale (no afecta audio), SceneTree.create_timer(..., ignore_time_scale), Tween.set_ignore_time_scale, Camera2D (zoom, offset, limits, process_callback), Area2D (gravity_point, linear_damp override).
6) Se proponen 8 habilidades por color con numeros iniciales (4 para el MVP) y un orden de prototipado con 'puertas' de diversion.
NO CONFIRMADO: comportamiento exacto de la camara de Stick Fight, lista oficial de temas/niveles (fandom/tvtropes devolvieron 402/403), formula interna de Rivals of Aether, formula exacta de hitstun tumble de Ultimate (SmashWiki dice que no se ha encontrado).

## Recomendaciones

### Formula de knockback

- **Recomendado:** Usar la formula Smash tal cual como funcion pura: kb(p_after, d, w, bkb, kbg) = ((((p/10 + p*d/20) * 200/(w+100) * 1.4) + 18) * kbg/100 + bkb) * r, y convertir a velocidad con v_px_s = KB * 7.2 (constante LAUNCH_K ajustable) y desaceleracion 730 px/s^2 durante hitstun.
- **Por que:** Es la formula publicada en SmashWiki, tiene decadas de tuning y permite reutilizar valores BKB/KBG conocidos; una funcion pura se puede testear (simular % de KO por arma) sin abrir el juego.
- **Alternativas:** Formula Brawlhalla: fuerza = fija + variable*(d/100 + d^2/220000) con stun fijo por ataque (mas simple, menos 'Smash'). Formula lineal propia KB = bkb + kbg*p/100.

### Como aplicar el knockback al ragdoll

- **Recomendado:** Cambio de velocidad igual para todas las partes (apply_central_impulse(mass_i * v)) tras poner su velocidad previa a 0-30%, mas 10-20% extra en la parte golpeada y un apply_torque_impulse al torso para el giro; hurtbox unica en torso.
- **Por que:** Hace que la distancia de lanzamiento dependa solo de %, peso y ataque (justo y legible) conservando el aspecto fisico caotico; evita estirar PinJoint2D.
- **Alternativas:** apply_impulse solo en la parte golpeada (mas 'real', pero impredecible y con articulaciones que se estiran). Cambiar a un CharacterBody2D durante el hitstun (mas control, pierde la gracia del ragdoll).

### Hitstun en un ragdoll

- **Recomendado:** muscle_strength = 0.1 e input bloqueado durante hitstun_s = clamp(KB*0.4/60, 0.1, 0.9); luego rampa a 1.0 en 0.25 s; golpes con KB < 30 solo 'flinch' sin perder control.
- **Por que:** Replica el 0.4*KB de Smash con tope (Ultimate tambien reduce hitstun a KB alto) y usa el mismo mecanismo que Landfall (quitar la fuerza de mantenerse de pie).
- **Alternativas:** Stun fijo por ataque a la Brawlhalla (campo fixed_hitstun_frames en AttackData) para armas concretas.

### Defensa: escudo Smash vs bloqueo Stick Fight

- **Recomendado:** Parry de toque estilo Stick Fight: ventana activa 12 frames (0.2 s), cooldown 0.8 s, refleja proyectiles, anula KB de melee y deja al atacante 0.5 s sin atacar; sin burbuja de escudo ni agarres en v1.
- **Por que:** Un escudo con HP exige agarres para contrarrestarlo y mas estados; el parry es 1 Area2D + timer, ya probado en Stick Fight y ROUNDS, y da jugadas espectaculares contra armas.
- **Alternativas:** Escudo Smash (50 HP, -0.15/frame, +0.08/frame, parry 5 frames al soltar). Air dodge direccional (1 por salto) como segunda opcion defensiva en v2.

### Estructura de partida

- **Recomendado:** Modo principal 'Stocks': 3 stocks por jugador, limite 5 min, gana el ultimo en pie; respawn en plataforma (max 5 s) + 2 s de invencibilidad; al terminar, pantalla de resultados, corona al ganador y siguiente mapa aleatorio. Modo secundario 'Rondas' (1 stock, primero a 5 victorias) reutilizando el mismo codigo con stocks = 1.
- **Por que:** Cumple la meta 'Smash con armas' y conserva el ritmo de rotacion de mapas y la corona de Stick Fight; el original no tenia final de partida y la comunidad lo pedia.
- **Alternativas:** Modo tiempo (+1 KO, -1 caida). Rondas con carta de mejora para el perdedor estilo ROUNDS (v2).

### Trampas bajo reglas de %

- **Recomendado:** Convertir las trampas letales de Stick Fight en fuentes de dano + knockback: pinchos 15% BKB 60 KBG 80 alejando de la superficie; lava 12% con lanzamiento vertical (angulo 90) BKB 70; laser 10% por tick cada 0.3 s; sierra 14% BKB 50 KBG 100; el vacio y los bordes son la unica muerte directa (blast zone).
- **Por que:** Con stocks y %, una muerte instantanea a 0% rompe la logica Smash; trampas como 'atacantes neutrales' mantienen el peligro y generan KOs a % alto.
- **Alternativas:** Mantener muerte instantanea solo en el modo Rondas.

### Hit-stop

- **Recomendado:** Autoload GameFeel con hit_stop global solo para golpes con dano >= 8% o KO: frames = floor((d*0.65+6) * {1.0, 0.925, 0.862 segun 2/3/4 jugadores}) limitado a 3-9 frames, Engine.time_scale = 0.05 y timer con ignore_time_scale = true; golpes debiles solo flash + shake leve.
- **Por que:** Un freeze global es trivial con RigidBody2D (congelar solo a dos ragdolls exige guardar y restaurar velocidades de todas sus partes); limitarlo a golpes fuertes evita interrumpir a los otros 2 jugadores.
- **Alternativas:** Hitlag por personaje (congelar partes del atacante y victima con freeze y restaurar velocidades) si el global molesta en 4 jugadores.

### Camara

- **Recomendado:** Script propio en Camera2D (~60 lineas) basado en la receta KidsCanCode: centro del Rect2 de torsos vivos, margen (350,220), zoom clamp [0.45, 1.1], suavizado exponencial, limites dentro de las blast zones, shake por trauma en offset, process_callback fisico.
- **Por que:** Es poco codigo, sin dependencias, y se controla exactamente la relacion camara/blast zone y el zoom del KO final.
- **Alternativas:** Phantom Camera (MIT, Godot 4.4+, Group follow + auto_zoom_min/max/margin); ProCam2D (MIT, 4.2).

### Framework de combate

- **Recomendado:** Escribir FSM, hitbox/hurtbox y buffer de input propios en GDScript; clonar godot-game-feel-lab (MIT, 4.7.2) y leer PlatformFighterGodot/DrawFight solo como referencia de estructura.
- **Por que:** Fray esta inactivo desde ene-2024 y en alpha; FightEngine es v0.0.2 y pensado para fighters por animacion; ninguno contempla ragdolls. Los repos Smash-like carecen de licencia (no se puede copiar codigo).
- **Alternativas:** Usar un kit de hitbox MIT (Saltmire Hitbox Lite 4.6+, godot-health-hitbox-hurtbox 4.4) si se quiere ahorrar ese modulo.

### Alcance de armas para la v1

- **Recomendado:** 8 armas que cubren los arquetipos: Pistola (15 balas, 6% c/u, KB bajo), Uzi (40, 2.5%, auto), Escopeta recortada (6 tiros de 6 perdigones x 3%, retroceso que empuja al tirador), Sniper (5, 18%, BKB alto), Lanzacohetes (3, explosion radial 16% BKB 60 KBG 90), Lanzagranadas (5, rebote + mecha 1.5 s), Espada (melee 12%, lanzable 14%), Lanza (melee largo 8%, KBG alto). Primera arma a los 8 s y luego cada 8-12 s, maximo 3 armas libres, cae con paracaidas/gravedad desde arriba en puntos aleatorios validos; lanzar arma = 9% + KB medio.
- **Por que:** Reproduce las familias de Stick Fight con valores convertidos de HP a % (aprox dano_SF/5 para armas de fuego) sin las ~40 armas; el retroceso fisico y el arma lanzable son la firma del original.
- **Alternativas:** Anadir despues: laser, rebote (Bouncer), hielo, pegamento, serpientes, burbuja de tiempo, agujero negro (cada una es un .tres + una escena de proyectil).

### Habilidades por color en el MVP

- **Recomendado:** Implementar solo 4: Rojo Embestida (CD 5 s), Azul Burbuja reflectora (CD 8 s), Amarillo Blink (CD 6 s), Naranja Pisoton (CD 7 s); pasivas limitadas a peso 90-115 y +-8% velocidad; anillo de cooldown visible sobre el jugador.
- **Por que:** Las cuatro son impulso, Area2D o traslacion: no requieren animacion ni nuevas uniones; cubren ofensiva, defensa, movilidad y control de zona.
- **Alternativas:** Verde Gancho, Morado Pulso gravitatorio, Cian Campo lento, Blanco Iman de armas para la v2; modo 'sin habilidades' como opcion de partida (leccion TowerFall).

### Online

- **Recomendado:** Solo multijugador local (2-4 mandos/teclado) en v1; si se quiere jugar a distancia, usar Steam Remote Play Together o Parsec en vez de netcode.
- **Por que:** Los addons de rollback para Godot son alpha para 4.2 y un ragdoll con RigidBody2D no es practico de rebobinar; es el error de alcance mas caro del genero.
- **Alternativas:** Host autoritativo con sincronizacion de estado (MultiplayerSynchronizer) en una fase muy posterior.

## Hallazgos

### 1. Smash - knockback

Formula oficial de knockback (Melee en adelante): KB = ((((p/10 + p*d/20) * 200/(w+100) * 1.4) + 18) * s + b) * r

p = % del objetivo DESPUES de sumar el dano del golpe; d = dano del ataque; w = peso del objetivo (100 si el ataque es weight-independent); s = knockback growth/100; b = base knockback; r = multiplicadores (rage, crouch, etc.). Ejemplos calculados por mi con w=100, d=10, b=30, s=1.0: p=10 -> KB 56.4 (sin tumble); p=50 -> KB 90; p=120 -> KB 148.8. Smash fuerte tipo fsmash (d=17.8, b=25, s=0.99, w=98, p=118) -> KB ~206 (orden de magnitud de un KO desde el centro). Set knockback = valor fijo independiente del %.

- Fuente: https://www.ssbwiki.com/Knockback
- Confianza: high

### 1. Smash - launch speed y decaimiento

El knockback se convierte en velocidad: launch_speed = KB * 0.03 unidades/frame, y decae 0.051 unidades/frame cada frame (desaceleracion constante, no exponencial). Tumble a partir de ~80 KB.

Derivado: frames hasta parar = v0/0.051; distancia sin gravedad = v0^2/(2*0.051) -> KB 90: 71 u; KB 150: 198 u; KB 200: 353 u. En Ultimate la velocidad de caida se homogeniza a 1.8 durante hitstun y ya no se suma la formula de gravedad (g-0.075)*5 de Brawl/Smash4. Rebote contra superficies reduce KB 20% (Melee/Smash4), 5% (Ultimate). Ultimate acelera visualmente el lanzamiento cuando hitstun > 32 frames ('balloon knockback').

- Fuente: https://www.ssbwiki.com/Launch
- Confianza: high

### 1. Smash - hitstun

Hitstun = KB * 0.4 frames (Melee/Brawl); Smash 4 y Ultimate restan 1 frame; en Ultimate el hitstun a KB alto es mucho menor y la formula exacta de tumble NO esta descubierta.

Ejemplo: 100 KB = 40 frames. Tabla empirica Ultimate: KB 80.85 -> 31 frames; 138.15 -> 40; 219.62 -> 53 (Smash 4 daba 32/55/87). Brawl permitia cancelar hitstun (air dodge a los 13 frames, aereo a los 25). Para el juego: hitstun_s = clamp(KB*0.4/60, 0.1, 0.9) es una aproximacion razonable (propuesta).

- Fuente: https://www.ssbwiki.com/User:DrakRoar/SSBU_tumble_hitstun
- Confianza: high

### 1. Smash - hitlag / freeze frames

Hitlag Ultimate = floor(floor(floor((d*0.65+6)*h*e*s)*p)*c), max 30 frames. Melee = floor(d/3+3), max 20. Brawl/Smash4 = floor((d*0.3846154+5)*h*e), max 30.

d = dano; h = multiplicador de hitlag del hitbox (1.0 por defecto, Marth tipper 1.25); e = 1.5 si es electrico; s = 0.67 si golpea escudo; p = multiplicador por numero de jugadores: 2 jug = 1.0, 3 jug = 0.925, 4 jug = 0.862; c = 0.67 crouch. Ejemplos Ultimate 1v1: d=5 -> 9 frames; d=10 -> 12; d=20 -> 19. Relevante: Smash REDUCE el hitlag con mas jugadores, senal de que un hit-stop global en partidas de 4 molesta.

- Fuente: https://www.ssbwiki.com/Hitlag
- Confianza: high

### 1. Smash - launch angle y Sakurai angle

Convencion de angulos: 0 = alejandose del atacante, 90 = arriba, 180 = hacia el atacante, 270 = abajo (meteor). Angulo 361 (Sakurai) en Ultimate: 0 grados en suelo si KB < 60, escala lineal hasta 38 grados entre 60 y 88 KB, 38 grados en aire.

Melee: suelo 0 grados si KB<32, 44 si KB>=32.1, aire 45. Smash4: 0 -> 40 grados entre 60-88 KB, aire 45.26. Angulos autolink 363-368 igualan el movimiento del atacante para encadenar multi-hits. Para el juego: guardar angle_deg en AttackData y espejar en X segun el lado del atacante; un 'angulo dinamico' tipo Sakurai (0 en suelo a bajo %, ~40 a alto %) evita que los golpes debiles levanten al ragdoll.

- Fuente: https://www.ssbwiki.com/Sakurai_angle
- Confianza: high

### 1. Smash - DI

DI: la desviacion maxima de trayectoria es ~18 grados en Melee y 0.17 rad (~9.74 grados) en Smash 4/Ultimate, maxima al sostener el stick perpendicular al angulo de lanzamiento. LSI: stick arriba x1.095 de velocidad, abajo x0.92.

Sostener el stick paralelo al lanzamiento no cambia el angulo. No hay DI en knockback que no causa tumble (Brawl+). LSI no aplica en angulos 65-115 y 245-295. Implementacion propuesta en Godot: leer stick al terminar el hitlag y rotar el vector: launch_dir = launch_dir.rotated(0.17 * perp_component), donde perp_component = stick.normalized().dot(launch_dir.orthogonal()) en [-1,1].

- Fuente: https://www.ssbwiki.com/Directional_Influence
- Confianza: high

### 1. Smash - blast zones

Las blast lines son 4 limites invisibles (izq, der, arriba, abajo) fuera del encuadre de camara; la superior solo mata si el personaje va propulsado por knockback con suficiente velocidad vertical (no por saltar).

La camara nunca hace zoom/pan suficiente para mostrar las blast lines. Ultimate tiene una 'meteor blast line' que afecta a luchadores con velocidad > 3. La pagina NO da distancias numericas por escenario. Para el juego: Rect2 de muerte = limites de camara + margen (propuesta 250-350 px a 1920x1080); techo solo mata si estado == HITSTUN.

- Fuente: https://www.ssbwiki.com/Blast_line
- Confianza: high

### 1. Smash - stocks, tiempo, respawn

Stock = vidas, gana el ultimo en pie; estandar competitivo Ultimate 3 stocks (Melee 4, Smash4 2) con limite de tiempo. Respawn: plataforma de revival hasta 5 s con intangibilidad total y luego 120 frames (2 s) de invencibilidad; en Ultimate se reduce segun lo que esperaste (minimo 60 frames).

Stocks configurables 1-99. Con limite de tiempo gana quien tenga mas stocks; empate -> sudden death o % como desempate. Varias plataformas aparecen lado a lado si mueren varios a la vez. Peso Ultimate: Bowser 135, DK 127, Mario 98, Fox 77, Pichu 62, media ~95.9. Damage: 0% a 999%.

- Fuente: https://www.ssbwiki.com/Revival_platform
- Confianza: high

### 1. Smash - shield y dodge

Escudo Ultimate: 50 HP, pierde 0.15 HP/frame al mantenerlo, regenera 0.08 HP/frame, shieldstun = dano*0.8*mult + 2 frames, shield drop 11 frames, perfect shield (parry) = ventana de 5 frames al SOLTAR el boton. Air dodge: 1 por vuelo hasta aterrizar/ser golpeado.

Air dodge neutral: intangible aprox frames 2-26 a 4-32 segun personaje, lag de aterrizaje 10 frames; direccional: distancia 20 unidades, lag 11-19 frames; esquivas repetidas se 'gastan' (-33% al maximo). Escudo roto = aturdimiento largo. Para este juego se recomienda NO replicar la burbuja de escudo sino un parry de toque estilo Stick Fight (ver recomendaciones).

- Fuente: https://www.ssbwiki.com/Shield
- Confianza: high

### 2. Adaptacion a ragdoll - impulso

PROPUESTA (derivada de la fisica + API Godot): aplicar el knockback como cambio de velocidad a TODAS las partes del ragdoll en el mismo tick (parte.apply_central_impulse(parte.mass * v_launch)), mas un impulso extra pequeno (10-20%) en la parte golpeada para el giro.

Razon: las articulaciones son fuerzas internas, asi que el centro de masa siempre recibe J/M_total; pero si todo el impulso entra por una mano el solver estira PinJoint2D y parte de la energia se va a rotacion, haciendo el resultado impredecible. Repartido por masa, el cuerpo sale como bloque y la distancia es determinista. Numeros iniciales para arena 1920x1080 con blast zone lateral a ~1400 px del centro: v_launch(px/s) = KB * 7.2; desaceleracion 730 px/s^2 durante hitstun (equivale a escalar 0.03 u/frame y 0.051 u/frame^2 con 4 px por unidad Smash) -> KB 80 recorre ~225 px, KB 200 ~1410 px. Antes de lanzar: poner linear_velocity de las partes a 0 (o a 30%) para que el golpe no dependa de la velocidad previa. Docs: apply_impulse(impulse, position) es independiente del tiempo; no llamarlo cada frame.

- Fuente: https://docs.godotengine.org/en/stable/classes/class_rigidbody2d.html
- Confianza: medium

### 2. Adaptacion a ragdoll - hitstun flojo y recuperacion

PROPUESTA: un unico parametro muscle_strength (0..1) que multiplica los torques de pose y la fuerza de 'mantenerse de pie'; en hitstun baja a 0.1 y se ignora input; al terminar sube en rampa a 1.0 en 0.2-0.3 s.

Encaja con como Landfall anima: 'standing handler' aplica fuerza hacia arriba en torso y cabeza segun distancia cabeza-suelo (curva X = distancia, Y = fuerza) y torque en las piernas segun curvas de animacion; quitar el standing handler = ragdoll flojo. En Godot: torque por parte = (kp * angle_difference(rot, target) - kd * angular_velocity) * muscle_strength via apply_torque en _physics_process; PinJoint2D.angular_limit_enabled/lower/upper para que codos y rodillas no se doblen al reves. Estados: HITSTUN (muscle 0.1, t = KB*0.4/60 s, max 0.9 s) -> TUMBLE_RECOVER (rampa 0.25 s, control aereo 50%) -> normal. Tech opcional: pulsar salto en los ultimos 0.1 s del hitstun al tocar suelo = levantarse al instante.

- Fuente: https://gamedeveloper.com/design/how-landfall-games-finds-the-fun-in-physics-engines
- Confianza: medium

### 2. Adaptacion a ragdoll - justicia

PROPUESTA: separar 'gameplay determinista' de 'apariencia fisica': dano, KB y angulo salen de Resources; los golpes se detectan con Area2D (hitbox/hurtbox), no con contactos fisicos ni con la velocidad del impacto.

Reglas concretas: (1) un hitbox golpea a cada victima una sola vez por ataque (lista already_hit); (2) hurtbox unica en el torso (capsula) + opcional cabeza, no una por extremidad, para que la pose del ragdoll no cambie el alcance; (3) i-frames 0.1 s tras recibir golpe para evitar doble impacto del mismo proyectil/explosion; (4) el knockback ignora la velocidad previa; (5) tope de KB por golpe (p.ej. 300) y de hitstun (0.9 s); (6) cuerpos de jugadores: solo torso choca con torso rival, extremidades solo con el mundo (menos jitter y menos 'me empujo sin querer'); (7) el empuje fisico entre jugadores no hace dano. Articulo de referencia: RigidBody2D da respuesta fisica gratis pero 'pelea' contra el input; por eso la capa de control debe ser fuerzas/torques y no setear posiciones.

- Fuente: https://dev.to/saltmire/rigidbody2d-vs-characterbody2d-for-knockback-in-godot-4-which-and-when-1f56
- Confianza: medium

### 2. Como anima Landfall (Stick Fight/TABS)

Landfall usa animacion por fisicas basada en componentes: standing handler (fuerza hacia arriba segun distancia cabeza-suelo via curva), torque en piernas segun curvas para el ciclo de caminar, step handler y balance script; las serpientes de Stick Fight reutilizan el codigo sin standing handler.

Balance script: si ambos pies quedan delante del centro de masa, uno debe moverse atras. Filosofia: aceptar la imprecision ('si nadie se toma el juego tan en serio podemos hacer mas cosas') permite iterar armas rapido sin balance obsesivo. Steam confirma: 'Procedural Animations using the system from Totally Accurate Battle Simulator'.

- Fuente: https://gamedeveloper.com/design/how-landfall-games-finds-the-fun-in-physics-engines
- Confianza: high

### 2. Lecciones de otros juegos - Brawlhalla

Brawlhalla (platform fighter con armas que se recogen) no muestra numeros: el dano se indica por color (blanco 0, amarillo 50, naranja 100, rojo 150, mas oscuro 200+, negro 300+) y la fuerza = fixed force + variable force * (d/100 + d^2/220000); el stun de cada ataque es FIJO, no depende del dano.

La mayoria de KOs ocurren a 150-200 de dano. Ataques cargados x1.25 dano y fuerza variable. Jugadores aturdidos rebotan en superficies (velocidad x0.8). Desarme: el arma se cae si (mult*dano/70) * (fuerza/65) >= 1. Lecciones: (a) stun fijo por ataque es mas simple y predecible que hitstun proporcional; (b) tenir al stickman/HUD segun % es ideal para un juego donde el color es la identidad (usar brillo/humo en vez de cambiar el color base); (c) soltar el arma al recibir un golpe fuerte.

- Fuente: https://brawlhalla.wiki.gg/wiki/Attacks
- Confianza: high

### 2. Lecciones de otros juegos - Rivals of Aether

La API de workshop de Rivals expone get_kb_formula(player_damage, knockback_adj, KB_multiplier, hitbox_damage, hitbox_BKB, hitbox_KB_scale) y get_hitstun_formula con los mismos 6 argumentos; cada hitbox define base knockback, knockback scaling, base hitpause y hitpause scaling.

La formula matematica interna NO aparece en la documentacion publica consultada (no confirmada). Leccion util: el modelo de datos por hitbox (BKB, KB scaling, hitpause base, hitpause scaling, angulo) y un multiplicador por personaje (knockback_adj) en vez de 'peso' son suficientes; conviene exponer funciones puras kb_formula()/hitstun_formula() para tests automaticos de % de KO.

- Fuente: https://rivalsofaether.com/get_kb_formula/
- Confianza: medium

### 2. Lecciones de otros juegos - party/physics

Gang Beasts/Party Animals: el control torpe es simetrico para todos y eso lo vuelve 'justo'; Duck Game: muerte de 1 golpe, rondas cortas, 50+ armas, controles minimos; TowerFall: municion limitada recuperable, el dodge atrapa flechas, y el disenador rechazo habilidades unicas por personaje para no diluir el nucleo; ROUNDS: el perdedor de la ronda elige carta de mejora (rubber banding) y el bloqueo con cooldown es la defensa principal; SpiderHeck: balanceo con telarana por fisicas y espadas que desvian disparos; Supreme Duelist Stickman: cronometrar el golpe con el impulso del ragdoll rinde mas que spamear, armas pesadas te ralentizan.

Gang Beasts: barra de stamina para agarre, golpes repetidos a la cabeza noquean temporalmente. ROUNDS: mejor de 5 sets, cada set a 2 rondas, 70+ cartas. Aplicacion: (1) rondas cortas y reinicio instantaneo; (2) municion escasa crea puntos calientes; (3) una mecanica defensiva unica con cooldown (parry) que tambien devuelve proyectiles; (4) cuidado: las habilidades por color van contra la leccion de TowerFall, deben ser 1 boton, 1 efecto, y no sustituir al nucleo.

- Fuente: https://gamedeveloper.com/design/the-magic-of-i-towerfall-i-depth-simplicity-community
- Confianza: medium

### 3. Stick Fight - datos generales

Stick Fight: The Game: desarrollado por Landfall West, publicado por Landfall, lanzado el 28-sep-2017 (Unity), 2 a 4 jugadores local u online, '100 Highly Interactive Levels', editor de niveles y 100.000+ niveles de comunidad.

Wikipedia: colores rojo, amarillo, verde, azul; armas aparecen periodicamente; parry bloquea todo el dano; laseres o pinchos matan al instante; barriles explosivos; algunas rondas son boss fights donde un jugador gana poderes; caer del mapa = derrota. Sitios de terceros hablan de '120 niveles en 10 localizaciones' (confianza baja; el dato oficial de Steam es 100).

- Fuente: https://store.steampowered.com/app/674940/Stick_Fight_The_Game/
- Confianza: high

### 3. Stick Fight - vida, punos, controles

Stick Fight usa HP (por defecto 100, configurable), no porcentaje: punos 22 de dano, headshot x2, cuello x1.5, arma lanzada 55 de dano. Controles PC: W salto, A/D mover, S agacharse, clic izq golpear/disparar, clic der bloquear, F lanzar arma; clic izq en el aire = patada aerea.

La direccion del golpe depende de la posicion del cursor. Tecnicas: punch jump (media distancia), block punch jump (maxima), wall jump, recoil jump con armas de mucho retroceso, 'quickdraw' (el primer disparo tras recoger no sufre penalizacion de precision), relanzar y recoger un arma recarga municion (segun gamerant). Opcion 'automatic weapon pickup'.

- Fuente: https://kosgames.com/stick-fight-the-game-controls-and-techniques-43863/
- Confianza: medium

### 3. Stick Fight - lista de armas con stats

Lista de armas (guia comunitaria; dano/municion/cadencia/knockback): Pistola 32/15, Revolver 44/6 (mucho retroceso), Deagle 56/15 (KB muy alto), Uzi 14/40 (KB medio), God Pistol 30-60/infinita, AK47 23/30 auto, M16 20 por rafaga de 3, M1 35/8, Sniper 75/5, Sawed-Off 10-30 por perdigon (dispersion amplia, gran retroceso), Military Shotgun 5-6 por perdigon/10 (dispersion estrecha), Bouncer 45/30 (rebota), Lanzagranadas 50-80/5, Thruster 15/20 (empuja), RPG 300+/3, Minigun 5/200, Lanzallamas 5+quemadura/100, Laser 10/60 (KB muy alto), Ice Gun 7.7/40 (ralentiza), Glue Gun 5/40 (pega), Time Bubble 12.5 + 200 explosion/5 (congela y luego dana), Black Hole infinito/1 (crece, atrae y mata al contacto).

Serpientes (5 por mordida, gigantes 25): Snake Pistol 6, Snake Shotgun 10 (3 serpientes por tiro, mucho retroceso), Snake Grenade 5 (4 serpientes), Snake Launcher gigante 3, Flying Snake 3 (casi ignora gravedad), Snake Minigun 40. Lava: Spike Ball 20-40/5 (anillo de pinchos al detonar), Lava Beam 215/25 (atraviesa paredes), Lava Stream ~60/s durante 6-10 s, Lava Spray 5-20/40-45, Spike gun 10-15/25 (3 pinchos donde impacta). Melee: Espada 68 (estocada en picado, excelente lanzada), Lanza 20 (KB alto), Blink Dagger 22-50 (teletransporte corto por estocada), Laser Sword/Lightsaber (mas dano; desaparece si te la quitan). Eliminadas: Shotgun, Laser Planter. INCONSISTENCIAS entre guias: Sawed-Off municion 50 vs 10, M16 '88 rafagas' vs 30 balas, Lava Stream 10 s vs 6 s. Las armas con retroceso alto empujan fisicamente al tirador (se usa para moverse).

- Fuente: https://steamcommunity.com/sharedfiles/filedetails/?id=1153249149
- Confianza: medium

### 3. Stick Fight - aparicion de armas

El desarrollador (Wilnyl) confirmo que la aparicion de armas es totalmente aleatoria; jugadores reportan que la primera arma aparece ~15 s despues de empezar la ronda; algunos mapas tienen armas colocadas al inicio y otros un unico punto de spawn.

El host puede activar/desactivar armas o categorias y cambiar la frecuencia ('Weapon Spawn') en Opciones > Weapons. Diseno intencional: un punto de spawn central obliga a converger y pelear en vez de esperar en lados opuestos. Que 'caen del cielo' lo afirma una wiki de terceros (vikidia) y el enunciado; no pude verificar en fuente primaria la altura/forma exacta de caida.

- Fuente: https://steamcommunity.com/app/674940/discussions/0/1519260397785874052/
- Confianza: medium

### 3. Stick Fight - bloqueo

El bloqueo es de toque (clic derecho): protege solo la fraccion de segundo en que el personaje se ve blanco; bloquear un puno deja al atacante sin poder atacar ~2 s; bloquear una bala la desvia hacia donde apuntas; no bloquea laseres, pinchos, lava ni peligros del entorno.

Consejo de la comunidad: 'always tap block, never hold it'; un jugador indica que el bloqueo se 'recarga' y pierde eficacia si se abusa. No se encontraron los numeros exactos de ventana/cooldown (no confirmado). Propuesta para el clon: ventana activa 12 frames (0.2 s), cooldown 0.8 s, stagger al atacante 0.5 s.

- Fuente: https://steamcommunity.com/app/674940/discussions/0/1479856439023735650
- Confianza: medium

### 3. Stick Fight - rondas, corona, final

Ronda = ultimo en pie; al haber ganador el mapa cambia inmediatamente a otro; el juego original no tiene final de partida ni anuncia ganador global (declaracion del desarrollador en 2017: 'no pretende ser competitivo'); el ganador de la ronda anterior aparece con una corona al reaparecer.

En local aparecen algunas estadisticas tras varias partidas. La comunidad pidio sistema de puntos y meta de victorias. Esto deja espacio claro para el giro Smash: stocks + marcador + pantalla de resultados.

- Fuente: https://steamcommunity.com/app/674940/discussions/0/1488861734121829454/
- Confianza: high

### 3. Stick Fight - peligros, temas y jefes

Peligros documentados: pinchos, bolas de pinchos y vacio (muerte instantanea), lava (35 de dano), barriles explosivos (10-55 segun cercania), laseres, sierras/cuchillas giratorias, plataformas colgadas de cadenas con pinchos debajo que se pueden soltar, serpientes que salen de barriles en mapas Western, hielo resbaladizo, cajas apilables/que se equilibran (Desert), partes del nivel que giran (Factory).

Temas citados por guias: Desert (cajas y equilibrio), Castle (complejos, trampas), Factory (piezas giratorias), Woods/Forest (simples), Ice, Western, Halloween. Jefes: azul (fases Bounce, Shotgun, Rapid-Fire), amarillo (revolver y laseres), rojo (Pew, Ring, Saw), arcoiris (Pew, Wave, Implosion; la implosion se puede devolver bloqueando); tambien un jefe de Halloween. No pude abrir la wiki fandom (HTTP 402) ni TVTropes (403) para una lista oficial por tema.

- Fuente: https://steamcommunity.com/sharedfiles/filedetails/?id=1500250345
- Confianza: medium

### 3. Stick Fight - camara

NO CONFIRMADO: no encontre ninguna fuente que describa la camara de Stick Fight (fija por nivel vs seguimiento, shake, camara lenta).

Las busquedas no devolvieron documentacion. Hay que observarlo directamente en el juego o en video. No basar el plan en un supuesto; la camara del clon se disena estilo Smash (ver seccion 7).

- Fuente: https://en.wikipedia.org/wiki/Stick_Fight:_The_Game
- Confianza: low

### 4. Habilidades por color - propuesta

PROPUESTA de 8 habilidades (1 boton, cooldown, 1 efecto fisico cada una): Rojo Embestida, Azul Burbuja reflectora, Amarillo Blink, Verde Gancho, Naranja Pisoton, Morado Pulso gravitatorio, Cian Campo lento, Blanco Iman de armas. MVP: Rojo, Azul, Amarillo, Naranja.

ROJO Embestida: impulso horizontal a todas las partes equivalente a 900 px/s, hitbox activa 0.18 s, 8%, BKB 40, KBG 80, angulo 35; CD 5 s; pasiva: +10% KB infligido con % propio > 100 (rage Ultimate = hasta x1.10 a 150%). AZUL Burbuja: Area2D radio 70 px 0.6 s, refleja proyectiles (invierte velocidad y cambia dueno) y empuja con KB fijo 35; CD 8 s; pasiva: +3 frames de ventana de parry. AMARILLO Blink: teletransporte 220 px en direccion del stick (raycast contra mundo), conserva 50% de velocidad; CD 6 s; pasiva: peso 90, +8% velocidad. VERDE Gancho: raycast 450 px, si toca mundo crea union temporal 1.2 s o fuerza de traccion 2500; CD 7 s (la mas dificil, dejar para despues). NARANJA Pisoton: solo en aire, velocidad hacia abajo 1400 px/s, al aterrizar hitbox radial 140 px, 10%, BKB 45, KBG 90, angulo 80; CD 7 s; pasiva: peso 115, -8% velocidad. MORADO Pulso: Area2D con gravity_point radio 220 px 1.0 s y al final explosion 6%, BKB 50, KBG 60; CD 10 s. CIAN Campo lento: Area2D radio 180 px 2.0 s con linear_damp override 6 para enemigos y proyectiles; CD 12 s. BLANCO Iman: atrae el arma libre mas cercana (<400 px) a la mano; CD 9 s; pasiva +20% municion. Area2D soporta gravity_point, gravity_point_center, gravity_point_unit_distance y linear_damp_space_override (docs 4.7). Balance: presupuesto 'cada habilidad vale 1 golpe gratis o 1 escape gratis cada 6-10 s'; ninguna mata sola por debajo de ~120%; no usable en hitstun; el cooldown es la perilla principal (pasos de 1 s); registrar win-rate y KOs por habilidad en un CSV de playtest; pesos entre 90 y 115 solamente.

- Fuente: https://docs.godotengine.org/en/stable/classes/class_area2d.html
- Confianza: medium

### 5. Arquitectura - hitbox/hurtbox

Patron GDQuest para Godot 4: HitArea2D (Area2D con @export damage, collision_layer = capa 'hitboxes', mask = 0) y HurtArea2D (layer 0, mask = 'hitboxes') que escucha area_entered y llama owner.take_damage(); la deteccion es unidireccional en Godot 4.

Trampas citadas: desactivar monitoring en hitboxes que no detectan nada; desactivar el CollisionShape2D cuando no se ataca. Ampliacion propuesta: HitBox lleva referencia a AttackData (Resource) y a attacker_id; HurtBox ignora si attacker_id == propio, si esta en already_hit, o si el jugador esta invencible; emite senal hit_received(attack_data, attacker, hit_position). Usar set_deferred('disabled', ...) para togglear shapes dentro de callbacks de fisica.

- Fuente: https://gdquest.com/library/hitbox_hurtbox_godot4
- Confianza: high

### 5. Arquitectura - capas de colision

Godot 4.7: collision_layer = en que capas ESTA el objeto, collision_mask = que capas ESCANEA; 32 capas 2D; se nombran en Project Settings > Layer Names > 2D Physics; por codigo set_collision_layer_value(n, bool) / set_collision_mask_value(n, bool).

PROPUESTA de capas: 1 world (StaticBody2D), 2 one_way_platforms, 3 player_torso (choca con 1,2,3), 4 player_limbs (choca solo con 1,2), 5 hurtbox (Area2D, layer 5, mask 0), 6 hitbox (Area2D, layer 0, mask 5), 7 projectiles (mask 1 + Area hacia 5), 8 pickups/armas en suelo (RigidBody2D, mask 1,2), 9 hazards (Area2D, mask 5), 10 blast_zone, 11 props/cajas (mask 1,2,3,11), 12 ability_fields. Partes del mismo jugador: Joint2D.disable_collision = true y add_collision_exception_with entre partes no contiguas. Docs: no modificar position/velocity de RigidBody2D directamente; usar _integrate_forces.

- Fuente: https://docs.godotengine.org/en/stable/tutorials/physics/physics_introduction.html
- Confianza: high

### 5. Arquitectura - maquina de estados

PROPUESTA: dos FSM por jugador. Locomocion: IDLE, RUN, JUMP_RISE, FALL, WALL_SLIDE (opcional), HITSTUN, TUMBLE_RECOVER, KNOCKDOWN, GETUP, DEAD, RESPAWN_PLATFORM. Accion (tronco superior, corre en paralelo): NONE, MELEE_STARTUP, MELEE_ACTIVE, MELEE_RECOVERY, AIM/SHOOT, THROW, BLOCK_ACTIVE, BLOCK_COOLDOWN, ABILITY.

Transiciones clave: cualquiera -> HITSTUN al recibir golpe con KB > 0 (cancela la FSM de accion; suelta el arma si KB > 120); HITSTUN -> TUMBLE_RECOVER al expirar el timer; TUMBLE_RECOVER -> FALL/IDLE tras la rampa de muscle_strength; HITSTUN + toca suelo con KB > 80 -> KNOCKDOWN (0.4 s) -> GETUP (0.25 s, invencible); cruzar blast zone -> DEAD -> (stocks > 0) RESPAWN_PLATFORM (max 5 s) -> FALL con 2 s de invencibilidad; stocks == 0 -> espectador. Golpe con KB < 30 = 'flinch' sin cambiar de estado (solo impulso). Contar duraciones en frames enteros a 60 Hz (como hace DrawFight) dentro de _physics_process para reproducibilidad. Smash usa frame data startup/active/endlag; mismo esquema en AttackData.

- Fuente: https://github.com/eclancy/DrawFight
- Confianza: medium

### 5. Arquitectura - datos como Resources

Godot 4.7: un Resource propio se crea con 'extends Resource' + class_name + @export, se guarda como .tres (texto) y al exportar se convierte a .res; el motor carga cada recurso de disco UNA sola vez (las instancias lo comparten).

PROPUESTA de clases: AttackData (damage, base_kb, kb_growth, angle_deg, use_dynamic_angle, hitlag_mult, fixed_hitstun_frames (-1 = formula), startup/active/recovery frames, self_impulse, sfx, vfx); WeaponData (id, scene, kind enum {MELEE, HITSCAN, PROJECTILE, BEAM, SPRAY}, ammo, fire_interval, auto, pellets, spread_deg, recoil_impulse, projectile_scene, projectile_speed, gravity_scale, attack: AttackData, throw_attack: AttackData, spawn_weight, despawn_time); AbilityData (cooldown, duration, strength, radius, attack); FighterData (color, weight, run_speed, jump_impulse, ability). Consecuencia del recurso compartido: el estado mutable (municion restante, cooldown) vive en el nodo, no en el .tres (o usar duplicate()). Rutas: res://data/attacks/*.tres, res://data/weapons/*.tres, res://data/abilities/*.tres.

- Fuente: https://docs.godotengine.org/en/stable/tutorials/scripting/resources.html
- Confianza: high

### 5. Arquitectura - buffer de input y coyote time

Valores tipicos documentados en tutoriales Godot 4: jump buffer 100 ms (estricto), 150 ms (permisivo), 200 ms (muy permisivo); coyote time 0.1-0.15 s; se implementan como contadores float que bajan con delta en _physics_process.

PROPUESTA: buffer generico por accion (dict accion -> frames restantes), 6 frames (0.1 s) para salto/ataque/bloqueo/habilidad; coyote 6 frames; en ragdoll 'en suelo' = RayCast2D/ShapeCast2D desde la cadera o contacto de pies (contact_monitor = true y max_contacts_reported > 0 en los pies). El salto aplica impulso a todas las partes para no estirar el cuerpo.

- Fuente: https://forum.godotengine.org/t/need-help-to-make-jump-buffering-and-coyote-jumping/73876
- Confianza: medium

### 6. Referencias open source - platform fighters en Godot

No hay un framework de platform fighter maduro y con licencia permisiva para Godot 4.7. L4igi/PlatformFighterGodot: sin licencia declarada, ultimo commit 30-may-2021, usa KinematicBody (Godot 3), 8 estrellas. eclancy/DrawFight: Godot 4.5.1 Mono C#, 'no licence chosen... all rights reserved', 18 commits, 0 estrellas.

PlatformFighterGodot: emula Smash Ultimate, state machine (Ground, Air, AttackAir, DamageTaken), ataques y stats en JSON, UI de stocks/%/timer; sirve solo para leer. DrawFight: % + knockback + stocks, hitlag, shake, DI, ledge, dodges, 17 movimientos por luchador, frames enteros a 60 Hz, RegressionChecks que simulan % de KO para balance, clases de peso Light/Medium/Heavy; sin licencia = no copiar codigo. Springroll Platform Fighter Engine es GameMaker (Core gratis, completo 30 USD), solo referencia de diseno.

- Fuente: https://github.com/L4igi/PlatformFighterGodot
- Confianza: high

### 6. Referencias open source - addons de combate

Fray (Pyxus/fray): MIT, Godot 4.2+, alpha sin release, 310 estrellas, ultimos commits 29/30-ene-2024 (inactivo). FightEngine (Fxll3n): MIT, Godot 4.5+, v0.0.2-Alpha, depende de LimboAI (GDExtension), orientado a fighters tradicionales, 24 estrellas. godot-game-feel-lab (CodingQuests): MIT, GDScript, requiere Godot 4.7+ y esta probado en 4.7.2, 1 commit.

Fray: state machine jerarquica basada en Resources, inputs compuestos/secuencias, input buffering, gestion de hitboxes; el autor avisa que no esta probado para uso serio y la API puede cambiar; compatibilidad con 4.7 NO verificada. game-feel-lab: demo de knockback (fuerza + friccion), hitstun, hit-stop (Engine.time_scale o flag), screen shake (trauma al cuadrado + ruido + roll), chispas, flash/squash y sonido procedural, todo conmutable en vivo; autoload GameFeel con report_hit(position, direction); ~20 KB. Otros kits hitbox (segun Asset Library, no abiertos uno a uno): Saltmire Hitbox Lite (MIT, 4.6+), AcroProjects/AcrosHitboxsG4 (MIT, 4.4), cluttered-code/godot-health-hitbox-hurtbox (MIT, 4.4). Ragdoll 2D: bruno365oficial-hash/Ragdoll_Human_Being (MIT, stickman que camina, 7 commits) y video 'How to make 2D Active Ragdolls in Godot' (youtube mSoJzEyXwUc) citado en el foro en jun-2026. Rollback: Godot Rollback Netcode 1.0.0-alpha y Delta Rollback 0.5, ambos para 4.2.

- Fuente: https://github.com/CodingQuests/godot-game-feel-lab
- Confianza: high

### 7. Camara - multi-target

Receta KidsCanCode Godot 4: Camera2D con lista de targets; posicion = promedio de posiciones con lerp(move_speed*delta); Rect2 que se expande con cada target + margen (400,200); zoom = 1/clamp(tamano_rect/tamano_pantalla, max_zoom 0.5, min_zoom 5) eligiendo eje segun aspect; lerp de zoom con zoom_speed 3.0.

En Godot 4 zoom > 1 acerca (Vector2(2,2) muestra un area 4 veces menor). Mejoras propuestas: centrar en el centro del Rect2 (no el promedio, que se sesga con 3-4 jugadores); usar torso.global_position; suavizado independiente de framerate: t = 1 - exp(-k*delta); zoom clamp [0.45, 1.1]; limit_left/right/top/bottom = limites de camara dentro de las blast zones; excluir jugadores muertos y, tras 0.5 s, a los que salieron del limite de camara (mostrar indicador de borde tipo lupa de Smash); process_callback = CAMERA2D_PROCESS_PHYSICS si los targets son RigidBody2D para evitar jitter. El shake va en Camera2D.offset para no pelear con el seguimiento.

- Fuente: https://kidscancode.org/godot_recipes/4.x/2d/multi_target_camera/index.html
- Confianza: high

### 7. Camara - addon Phantom Camera

Phantom Camera (ramokz/phantom-camera): MIT, 3.6k estrellas, requiere Godot 4.4+; el release v0.11.0.3 corrige un problema introducido en Godot 4.7.1 (autoload PhantomCameraManager); tiene Group follow + auto zoom 2D.

Propiedades PhantomCamera2D en modo Group: follow_targets (Array[Node2D]), append_follow_targets()/erase_follow_targets(), follow_damping (bool) y follow_damping_value (Vector2, def 0.1,0.1), auto_zoom (bool), auto_zoom_min (def 1; cuanto puede alejarse), auto_zoom_max (def 5), auto_zoom_margin (Vector4 L,T,R,B). La fecha del release aparece como '19 Jul' sin ano visible (por mencionar 4.7.1 deberia ser 2026). No probe el addon en 4.7.2. Alternativa: ProCam2D (MIT, Godot 4.2, v1.0, multi-target y varios shakes).

- Fuente: https://github.com/ramokz/phantom-camera/releases/latest
- Confianza: medium

### 7. Screen shake

Receta de shake por 'trauma' (KidsCanCode, Godot 4): trauma 0..1 que decae (decay 0.8/s), amount = trauma^trauma_power (2 o 3), offset.x = max_offset.x*amount*rand, rotation = max_roll*amount*rand; max_offset (100,75), max_roll 0.1 rad; version mejorada con ruido (FastNoiseLite) para movimiento mas suave.

add_trauma(x) = min(trauma + x, 1). Valores propuestos: golpe debil 0.15, golpe fuerte 0.35, KO 0.6, explosion 0.5; max_offset (24,16) px y max_roll 0.03 rad para no marear en pantalla compartida; decay 2.5-4/s. Camera2D.ignore_rotation es true por defecto: para que el roll se vea hay que ponerlo en false. Ofrecer slider de intensidad de shake en opciones.

- Fuente: https://kidscancode.org/godot_recipes/4.x/2d/screen_shake/index.html
- Confianza: high

### 7. Hit-stop y camara lenta en Godot 4.7

Engine.time_scale escala Timer, SceneTreeTimer, _process y _physics_process pero NO el audio (para eso AudioServer.playback_speed_scale) y no ajusta physics_ticks_per_second (60 por defecto). SceneTree.create_timer(time_sec, process_always=true, process_in_physics=false, ignore_time_scale=false) y Tween.set_ignore_time_scale(ignore=true) existen en 4.7.

Hit-stop: func hit_stop(duration := 0.08, scale := 0.05): Engine.time_scale = scale; await get_tree().create_timer(duration, true, false, true).timeout; Engine.time_scale = 1.0. Recomendado 60-120 ms; mas se siente como lag. Cuidado con hit-stops solapados: usar un contador/tiempo de fin (hitstop_until = max(actual, nuevo)) en un autoload y restaurar solo al vencer. Propuesta de duracion: frames = floor((d*0.65+6) * mult_jugadores), solo si d >= 8 o es KO; mult 1.0/0.925/0.862 para 2/3/4 jugadores. Slow-mo de KO final: Engine.time_scale = 0.25 durante 0.8 s reales, tween de zoom con set_ignore_time_scale(true), AudioServer.playback_speed_scale = 0.6, luego restaurar. Evitar time_scale = 0 exacto (usar 0.05): pausar el arbol detiene fisicas y senales de colision. max_physics_steps_per_frame por defecto 8.

- Fuente: https://docs.godotengine.org/en/stable/classes/class_engine.html
- Confianza: high

### Godot 4.7 - version y APIs de fisica 2D

Godot 4.7.2-stable se publico el 18-ago-2026 (57 fixes, sin incompatibilidades conocidas con 4.7.1). En docs 4.7: PinJoint2D tiene softness, angular_limit_enabled, angular_limit_lower, angular_limit_upper, motor_enabled, motor_target_velocity (rad/s). RigidBody2D: continuous_cd {DISABLED, CAST_RAY, CAST_SHAPE}, contact_monitor, max_contacts_reported, freeze/freeze_mode {STATIC, KINEMATIC}, lock_rotation, custom_integrator.

Advertencia de docs: cambiar a menudo el transform o linear_velocity de un RigidBody2D puede dar comportamientos impredecibles; tambien si es hijo de un nodo que se mueve constantemente (p.ej. otro RigidBody2D) -> las partes del ragdoll deben ser HERMANAS bajo un Node2D, no anidadas. apply_torque_impulse requiere CollisionShape2D para tener inercia. Para proyectiles rapidos usar continuous_cd = CAST_RAY o hitscan con RayCast2D.

- Fuente: https://godotengine.org/article/maintenance-release-godot-4-7-2/
- Confianza: high

### 8. Orden de prototipado

PROPUESTA de orden con puertas de validacion: (1) ragdoll activo de 1 jugador que corre/salta/se levanta en caja gris; (2) 2 jugadores locales + puno con hitbox + % + knockback + blast zones + stocks + respawn; (3) hitstun flojo + DI + hit-stop + shake + camara dinamica; (4) armas: pistola, espada, escopeta, lanzacohetes + spawner; (5) parry; (6) 1 habilidad, luego 3 mas; (7) 3-5 niveles con 3 trampas; (8) 3-4 jugadores, HUD, menus, marcador/corona; (9) arte y sonido.

Puerta 1: se cruza un nivel de plataformas sin frustracion 9 de 10 veces; si moverse no es agradable, nada mas importa. Puerta 2 (la decisiva): 1v1 solo con punos y % es divertido 10 minutos seguidos con otra persona real. Puerta 3: los KOs se sienten merecidos (el perdedor entiende por que murio). Puerta 4: las armas generan disputas por el spawn. Regla: cada fase termina en build jugable y un playtest con 2+ personas; todos los numeros en .tres y con overlay de debug (KB, hitstun, estado). Articulos de prototipado consultados coinciden: probar el nucleo antes de construir alrededor, ciclos cortos con jugadores reales.

- Fuente: https://dev.to/sam_novak_574b07811e18495/game-prototyping-how-to-find-the-fun-before-you-build-the-wrong-thing-4m7
- Confianza: medium

### 8. Errores tipicos de alcance

Errores a evitar en un primer juego de pelea (sintesis de fuentes + inferencia): querer el moveset completo de Smash, demasiadas armas/niveles (Stick Fight tiene ~40 armas y 100 niveles), online con fisicas, bots, y balancear antes de validar la diversion.

Concreto: NO hacer en v1 ledge grab, agarres, tilts/smashes/aereos diferenciados, escudo burbuja, rollback netcode (los addons de rollback para Godot son alpha para 4.2 y un ragdoll RigidBody2D no es facilmente determinista/rebobinable), IA, editor de niveles, jefes. Tope v1: 1 cuerpo comun, 4 colores/habilidades, 6-8 armas, 4-5 niveles, 3 trampas, solo local. Otros errores: knockback dependiente de la velocidad de colision; fisicas atadas al framerate (todo en _physics_process a 60 Hz); recursos .tres con estado mutable compartido; hit-stop global en cada golpe con 4 jugadores; habilidades que sustituyen al combate base. Leccion de devs de platform fighters: con pocos personajes se tiende a sobrecargar cada uno de herramientas; aqui cada color tiene solo 1 activa + 1 pasiva.

- Fuente: https://springrollgames.itch.io/platform-fighter-engine
- Confianza: medium

## Herramientas

- **godot-game-feel-lab (repo de referencia)** main (1 commit); requiere Godot 4.7+, probado en 4.7.2 (opcional): Demo GDScript de knockback, hitstun, hit-stop, screen shake, chispas y sonido procedural, conmutables en vivo; sirve de plantilla para el autoload GameFeel.
  - Instalacion: `git clone https://github.com/CodingQuests/godot-game-feel-lab.git`
  - https://github.com/CodingQuests/godot-game-feel-lab | MIT, gratis
- **Phantom Camera (addon opcional)** v0.11.0.3 (ultimo release visto; requiere Godot 4.4+) (opcional): Camara 2D con Group follow y auto zoom (auto_zoom_min/max/margin) si no se quiere escribir la camara multi-target a mano.
  - Instalacion: `git clone https://github.com/ramokz/phantom-camera.git  (copiar addons/phantom_camera a res://addons/ y activar en Project Settings > Plugins)`
  - https://github.com/ramokz/phantom-camera | MIT, gratis
- **SSBU-Calculator (referencia)** main (opcional): Calculadora open source de knockback, hitstun, trayectoria y % de KO de Smash Ultimate para contrastar la funcion kb() propia.
  - Instalacion: `git clone https://github.com/rubendal/SSBU-Calculator.git`
  - https://github.com/rubendal/SSBU-Calculator | MIT, gratis
- **PlatformFighterGodot (solo lectura)** main (ultimo commit may-2021, Godot 3.x) (opcional): Referencia de estructura de un Smash-like en Godot (state machine, ataques en JSON, HUD de stocks/%). No copiar codigo: sin licencia.
  - Instalacion: `git clone https://github.com/L4igi/PlatformFighterGodot.git`
  - https://github.com/L4igi/PlatformFighterGodot | Sin licencia declarada (todos los derechos reservados)
- **Fray (no recomendado para produccion)** main, alpha, Godot 4.2+ (ultimos commits ene-2024; no verificado en 4.7) (opcional): Addon de combate con state machine jerarquica, buffer de input y gestion de hitboxes; util para leer ideas.
  - Instalacion: `git clone https://github.com/Pyxus/fray.git`
  - https://github.com/Pyxus/fray | MIT, gratis

## Lo que debe aportar el usuario

- Decidir el modo principal: Stocks estilo Smash (3 vidas, %), Rondas estilo Stick Fight (1 vida, primero a N victorias) o ambos.
- Cuantos mandos tiene disponibles y de que tipo (Xbox/PS/genericos) y si quiere soportar 2 jugadores en un mismo teclado.
- Confirmar que v1 es solo multijugador local (sin online ni bots).
- Cuantos colores/habilidades quiere en la primera version (se recomiendan 4) y si aprueba la lista propuesta (Embestida, Burbuja reflectora, Blink, Pisoton).
- Si quiere conservar trampas de muerte instantanea como en Stick Fight o convertirlas en dano + knockback.
- Si tiene Stick Fight: The Game instalado (o puede ver gameplay) para observar y describir la camara, la caida de armas y el bloqueo, que no estan documentados.
- Estilo de arte propio deseado (grosor y forma del stickman, paleta por color, tema de los 4-5 niveles iniciales) y nombre provisional del juego.
- Al menos 1-3 personas para playtests locales periodicos (la diversion 1v1 con solo punos es la primera puerta de validacion).

## Riesgos

- **El ragdoll activo hace que el control se sienta impreciso y el sistema de % parezca injusto (mismo golpe, resultados distintos).**
  - Mitigacion: Dano/KB/angulo siempre desde AttackData; impulso repartido a todas las partes; hurtbox unica en torso; velocidad previa anulada al lanzar; overlay de debug con KB y hitstun; test automatico que simula % de KO por arma.
- **PinJoint2D se estira o explota con impulsos grandes (KB > 200, explosiones, teletransporte).**
  - Mitigacion: Aplicar el mismo delta de velocidad a todas las partes; tope de velocidad por parte en _integrate_forces; teletransportar todas las partes con el mismo offset en el mismo tick; partes como hermanas (no anidadas); probar physics_ticks_per_second 120 si hay inestabilidad (no verificado el coste).
- **Hit-stop y slow-mo globales con Engine.time_scale afectan a los 4 jugadores, a timers de cooldown y no al audio.**
  - Mitigacion: Solo en golpes fuertes/KO; un unico gestor con tiempo de fin (sin solapes); timers de hit-stop con ignore_time_scale; ajustar AudioServer.playback_speed_scale en el slow-mo final; restaurar time_scale = 1.0 al cambiar de escena.
- **Las habilidades por color desbalancean o diluyen el nucleo (advertencia explicita del disenador de TowerFall).**
  - Mitigacion: 1 activa + 1 pasiva pequena, cooldown como unica perilla, ninguna mata sola antes de ~120%, registrar win-rate por color, opcion de partida 'sin habilidades', empezar con 4.
- **Explosion de alcance: Stick Fight tiene ~40 armas, 100 niveles y jefes; Smash tiene decenas de mecanicas.**
  - Mitigacion: Tope v1: 8 armas, 4-5 niveles, 3 trampas, 4 colores, solo local, sin ledge/grab/escudo; cada fase cierra con build jugable y playtest.
- **Datos de Stick Fight provienen de guias comunitarias con inconsistencias (municion Sawed-Off 50 vs 10, Lava Stream 10 s vs 6 s) y no pude abrir la wiki fandom (402) ni TVTropes (403); la camara original no esta documentada.**
  - Mitigacion: Tratar los numeros como punto de partida; que el usuario observe el juego original o videos para camara, caida de armas y sensacion de bloqueo; todos los valores en .tres para retocar.
- **Riesgo legal/identidad: recrear Stick Fight demasiado literalmente (nombre, niveles, armas iconicas como las serpientes) o copiar codigo de repos sin licencia.**
  - Mitigacion: Arte, nombre y niveles propios; mecanicas genericas no son protegibles pero no clonar assets ni layouts; no copiar codigo de PlatformFighterGodot ni DrawFight (sin licencia = todos los derechos reservados); solo MIT.
- **Compatibilidad de addons con Godot 4.7.2 no probada (Fray 4.2+, ProCam2D 4.2, rollback 4.2; Phantom Camera tuvo un bug con 4.7.1).**
  - Mitigacion: Preferir codigo propio para camara y combate; si se instala Phantom Camera usar el ultimo release y probarlo en un proyecto vacio antes de integrarlo.


