class_name Trap
extends Node2D
## Trampa de un nivel: una zona del mundo que hace dano y lanza a quien la toca, como un golpe sin
## atacante. Las de LETHAL_KINDS (lava, laseres y paredes que aplastan) matan al tocarlas: el host
## decide el KO (MatchReferee.host_trap_ko), como en el original. Hasta la sub-fase P7 ninguna mataba
## por si sola (plan 5.7); lo cambio Erick el 2026-10-24.
##
## Esta clase es la trampa mas simple, una zona rectangular fija que pincha siempre: los PINCHOS.
## Las demas heredan de ella y cambian la forma de la zona, cuando esta activa, como se mueve o
## como se dibuja. Las crea TrapAuthority al cargar el nivel, una por cada HazardAnchor (de el salen
## el tipo y el rectangulo), y cuelgan del nivel.
##
## Todo lo que depende del tiempo es FUNCION PURA de `elapsed_ms`, los ms de red desde que empezo la
## ronda (NetManager.now_ms() - MatchState.start_time_ms, la misma cuenta en todos los procesos):
## donde esta la zona, si esta activa, a quien toca. No hay estado que enviar: el host y cada
## cliente calculan lo mismo con su reloj de red. Nada de aqui usa azar.
##
## Reparto (plan 5.6, "Trampa"): detecta el PC que simula a la victima (TrapAuthority mira cada
## tick si alguno de sus stickmen toca una zona), decide el host (valida y calcula dano y
## lanzamiento) y aplica el PC de la victima, por la cadena de golpes de siempre.
##
## Los numeros del golpe son un AttackData (data/traps/): dano, bkb, kbg, angulo sobre la
## horizontal y `cooldown_ticks`, que aqui es lo que tarda la misma trampa en volver a danar al
## mismo jugador. El lanzamiento sale hacia el lado de la trampa en el que esta la victima.

## Lo mas lejos de la cadera que llega un cuerpo del stickman (px): holgura de las comprobaciones
## que solo conocen la cadera (las del host).
const BODY_REACH: float = 90.0
## Tope del aturdimiento de un golpe de trampa, en ticks (0.3 s). La formula daria hasta 1.2 s, y
## quien cae aturdido sobre la misma trampa encadenaria golpes sin poder salir: con este tope
## recupera el control a tiempo de apartarse.
const MAX_HITSTUN_TICKS: int = 36
## Las que matan al tocarlas (sub-fase P7).
const LETHAL_KINDS: Array[int] = [
	HazardAnchor.Kind.LAVA,
	HazardAnchor.Kind.LASER,
	HazardAnchor.Kind.SWEEP_LASER,
	HazardAnchor.Kind.CRUSHER,
]
## "No toca": lo que devuelve find_touch cuando ningun cuerpo esta dentro.
const NO_TOUCH: Vector2 = Vector2.INF
const POSE_STRIDE: int = 3
const COLOR_SPIKE: Color = Color(0.8, 0.82, 0.9)
const COLOR_SPIKE_BASE: Color = Color(0.4, 0.42, 0.5)
const SPIKE_WIDTH: float = 16.0
const SPIKE_BASE_HEIGHT: float = 8.0

## Numero de la trampa dentro de su nivel: 1, 2... en el orden de los HazardAnchor de la escena
## (el mismo en todos los procesos). El 0 es "ninguna". Viaja en los mensajes.
var trap_id: int = 0
## HazardAnchor.Kind.
var kind: int = HazardAnchor.Kind.NONE
## Rectangulo del mundo que declara su HazardAnchor.
var zone: Rect2 = Rect2()
## Numeros de su golpe, o null si esta trampa no hace dano.
var attack: AttackData = null
## (Trampas que cambian con el reloj) Hora de la ronda a la que corresponde lo que ensena el nodo
## ahora mismo: la del ultimo sync_to.
var shown_ms: int = 0


## Hora de la ronda en este proceso: ms de red desde que empezo (negativa durante la cuenta atras).
static func get_elapsed_ms() -> int:
	return NetManager.now_ms() - MatchState.start_time_ms


## Lo llama quien crea la trampa, antes de meterla en el arbol.
func setup(p_trap_id: int, p_kind: int, p_zone: Rect2, p_attack: AttackData) -> void:
	trap_id = p_trap_id
	kind = p_kind
	zone = p_zone
	attack = p_attack
	name = "Trap%d" % p_trap_id


## Parametros propios de la trampa: el recurso `params` de su HazardAnchor (null si no lleva). Lo
## llama quien la crea, despues de setup y antes de meterla en el arbol.
func configure(_params: Resource) -> void:
	pass


func _ready() -> void:
	global_position = zone.get_center()
	set_process(is_clock_driven())
	if is_clock_driven():
		_show(get_elapsed_ms())


func _process(_delta: float) -> void:
	_show(get_elapsed_ms())


func _show(elapsed_ms: int) -> void:
	shown_ms = elapsed_ms
	sync_to(elapsed_ms)


func _draw() -> void:
	draw_trap(Rect2(-zone.size * 0.5, zone.size))

# --- Lo que redefine cada trampa ---


## Verdadero si la trampa cambia con el reloj (se mueve, se enciende y apaga): su nodo se pone al
## dia en cada frame con sync_to.
func is_clock_driven() -> bool:
	return false


## Pone el nodo (posicion, giro, dibujo) como toca a esa hora de la ronda. Solo es lo que se ve: a
## quien toca la trampa lo deciden las funciones puras de abajo, no el nodo.
func sync_to(_elapsed_ms: int) -> void:
	pass


## Verdadero si a esa hora la trampa hace dano.
func is_active_at(_elapsed_ms: int) -> bool:
	return true


## Centro de la zona de dano a esa hora.
func get_center_at(_elapsed_ms: int) -> Vector2:
	return zone.get_center()


## Distancia (px) de un punto del mundo a la zona de dano a esa hora; 0 si esta dentro.
func get_gap_at(point: Vector2, _elapsed_ms: int) -> float:
	return Level.get_point_gap(point, zone)


## Todo lo que la zona de dano llega a ocupar a lo largo del tiempo: lo que hay que mantener lejos
## de los puntos de aparicion.
func get_reach_rect() -> Rect2:
	return zone


## De donde le viene el golpe a una victima con la cadera en `hip`: el punto de la trampa hacia el
## que tendria que mirar su escudo para pararlo, y donde saltan las chispas. En una zona rectangular,
## el punto mas cercano de su eje largo (bajo los pies en un suelo de pinchos, a la altura de la
## cadera en una columna).
func get_source_point(hip: Vector2, _elapsed_ms: int) -> Vector2:
	return get_axis_point(zone, hip)


## Como esta la trampa a esa hora de la ronda, en texto (donde, cuanto ha girado, encendida o no):
## lo que debe salir igual en todos los procesos. Las fijas no tienen nada que contar.
func describe_at(_elapsed_ms: int) -> String:
	return ""


## Lo que se aparta el nodo (px) de lo que tocaria ensenar a la hora `shown_ms`. 0 = lo que se ve es
## exactamente lo que dice la funcion del reloj.
func get_show_error() -> float:
	return 0.0


## (Trampas con cuerpos que se mueven) Donde estaba el cuerpo de una de sus superficies (centro y
## giro, en el mundo) a esa hora de la ronda. Por defecto, donde esta ahora.
func get_surface_transform_at(surface: MechSurface, _time_ms: float) -> Transform2D:
	return surface.get_body().global_transform


## Dibuja la trampa dentro de `rect` (coordenadas del nodo, centrado en el). Aqui, los pinchos: una
## fila de puas claras sobre una base oscura.
func draw_trap(rect: Rect2) -> void:
	var count: int = maxi(roundi(rect.size.x / SPIKE_WIDTH), 1)
	var width: float = rect.size.x / count
	var base_top: float = rect.end.y - SPIKE_BASE_HEIGHT
	draw_rect(Rect2(rect.position.x, base_top, rect.size.x, SPIKE_BASE_HEIGHT), COLOR_SPIKE_BASE)
	for index: int in count:
		var left: float = rect.position.x + index * width
		draw_colored_polygon(
			PackedVector2Array(
				[
					Vector2(left, base_top),
					Vector2(left + width * 0.5, rect.position.y),
					Vector2(left + width, base_top),
				]
			),
			COLOR_SPIKE,
		)

# --- Comun a todas ---


## Verdadero si tocarla cuesta la vida (LETHAL_KINDS) en vez de un golpe.
func is_lethal() -> bool:
	return LETHAL_KINDS.has(kind)


## Verdadero si tocarla a esa hora de la ronda cuesta la vida. Casi todas matan siempre o nunca
## (is_lethal); un guardian del trono mata solo con su ataque nuevo en la fase 3 (P8b, MechBoss).
func is_lethal_at(_elapsed_ms: int) -> bool:
	return is_lethal()


func hurts() -> bool:
	return attack != null


## Ms que tarda esta trampa en volver a danar al mismo jugador.
func get_cooldown_ms() -> int:
	if attack == null:
		return 0
	return roundi(attack.cooldown_ticks * 1000.0 / Engine.physics_ticks_per_second)


## Tope del aturdimiento de su golpe, en ticks de fisica.
func get_max_hitstun_ticks() -> int:
	return MAX_HITSTUN_TICKS


## Hacia que lado sale lanzada una victima con la cadera en `hip`: +1 derecha, -1 izquierda. Es el
## lado de la trampa en el que esta.
func get_push_side(hip: Vector2, elapsed_ms: int) -> int:
	return -1 if hip.x < get_center_at(elapsed_ms).x else 1


## Mira si un cuerpo toca la zona de dano a esa hora. `pose`: x, y y giro de cada segmento
## (Stickman.get_pose). Cuenta el centro de cada segmento, no su grosor. Devuelve de donde le viene
## el golpe (get_source_point), o NO_TOUCH si no toca o la trampa esta apagada.
func find_touch(pose: PackedFloat32Array, elapsed_ms: int) -> Vector2:
	if not hurts() or not is_active_at(elapsed_ms):
		return NO_TOUCH
	var index: int = 0
	while index + 1 < pose.size():
		if get_gap_at(Vector2(pose[index], pose[index + 1]), elapsed_ms) <= 0.0:
			var hip_at: int = Segment.Id.HIP * POSE_STRIDE
			return get_source_point(Vector2(pose[hip_at], pose[hip_at + 1]), elapsed_ms)
		index += POSE_STRIDE
	return NO_TOUCH


## (Host) Verdadero si un jugador con la cadera en `hip` puede estar tocando la trampa a esa hora:
## la zona queda a menos de un cuerpo mas `margin` px (lo que da de si el retraso con que el host
## ve a los jugadores de otros PCs).
func is_within_reach(hip: Vector2, elapsed_ms: int, margin: float) -> bool:
	return get_gap_at(hip, elapsed_ms) <= BODY_REACH + margin


## Punto del eje largo de un rectangulo mas cercano a `point`. El eje va por el centro, a lo largo
## del lado mayor, y se queda a medio lado menor de cada extremo (en un cuadrado es el centro).
static func get_axis_point(rect: Rect2, point: Vector2) -> Vector2:
	var center: Vector2 = rect.get_center()
	var half: float = absf(rect.size.x - rect.size.y) * 0.5
	if rect.size.x >= rect.size.y:
		return Vector2(clampf(point.x, center.x - half, center.x + half), center.y)
	return Vector2(center.x, clampf(point.y, center.y - half, center.y + half))
