extends Node
## Camara lenta del KO final (5d). Autoload `GameFeel`: el unico sitio del proyecto donde se toca
## Engine.time_scale (lo vigila check_rules.ps1, R7).
##
## Cuando llega el KO que DECIDE la partida (en la fase PLAYING, queda uno con vidas o ninguno), el
## juego baja a SlowMotionData.min_scale un momento y vuelve a la normalidad. Nunca en un KO normal,
## nunca en el golpe, nunca por tiempo agotado ni por "salir al lobby": solo en ese KO, y una vez por
## ronda.
##
## Por que se puede usar Engine.time_scale aqui (y no en el hit-stop de 5b):
##   - Lo que llega tras el ultimo KO ya no cambia nada de la partida: el ganador es el unico que queda
##     (o nadie), no quedan golpes que validar ni vidas que perder. Es solo dibujo.
##   - Godot reparte los 120 ticks de fisica por segundo igual con cualquier time_scale y solo recorta el
##     paso de cada uno (physics_step * time_scale). Los ticks, el reloj de red (que se mide con el reloj
##     de la maquina, no con delta), la cadencia de snapshots (cada 4 ticks), las fases de la partida y
##     las ventanas medidas en ms siguen exactamente a su ritmo. Lo que se frena es lo que integra delta:
##     la simulacion, la camara y los efectos.
##   - Cada proceso lo aplica al ver el evento KO (en el host y en el cliente llega con la latencia de la
##     red, unos ms): no hace falta que coincidan al milisegundo porque no se compara con nada.
## La duracion se cuenta en segundos REALES (delta / time_scale), asi que en las corridas con --fixed-fps
## dura los mismos ticks que con ventana.
##
## Bajo --scenario esta apagado (como la camara de grupo): un escenario que lo quiera enciende
## `slowmo_enabled`. Asi el resto de escenarios sigue midiendo la partida a velocidad normal.
##
## Los contadores publicos son para las pruebas.

## Empezo la camara lenta (el KO que decide la partida).
signal slow_motion_started
## Termino (la curva acabo, o la partida volvio al lobby, o se perdio la sesion). time_scale vale 1.0.
signal slow_motion_finished

const DATA: SlowMotionData = preload("res://data/slow_motion.tres")

## La camara lenta del KO final esta encendida.
var slowmo_enabled: bool = not CmdArgs.has_flag("scenario")

## Veces que empezo en esta sesion.
var activations: int = 0
## Veces que termino (las que ya volvieron a velocidad normal).
var completions: int = 0
## La velocidad mas baja que se puso, y los segundos reales de la ultima vez.
var lowest_scale: float = 1.0
var last_real_seconds: float = 0.0
## Ticks de fisica y milisegundos de pared que paso la ultima vez, para medir que los ticks siguen
## avanzando a su ritmo mientras el juego va lento.
var last_physics_ticks: int = 0
var last_wall_ms: int = 0

## Segundos reales desde que empezo; negativo = no esta activa.
var _elapsed: float = -1.0
## Esta ronda ya tuvo su camara lenta (solo una por ronda).
var _fired: bool = false
var _start_frame: int = 0
var _start_wall_ms: int = 0


func _ready() -> void:
	# Con el arbol en pausa (menu de la partida en local) el tiempo tiene que poder volver a 1.0.
	process_mode = Node.PROCESS_MODE_ALWAYS
	var problems: PackedStringArray = DATA.get_problems()
	if not problems.is_empty():
		push_error("data/slow_motion.tres: %s" % "; ".join(problems))
	MatchState.player_ko.connect(_on_player_ko)
	MatchState.phase_changed.connect(_on_phase_changed)
	NetManager.session_started.connect(_on_session_changed)
	NetManager.session_ended.connect(_on_session_changed)


func _process(delta: float) -> void:
	if _elapsed < 0.0:
		return
	# delta ya viene multiplicado por time_scale: se deshace para contar segundos reales.
	_elapsed += delta / maxf(Engine.time_scale, SlowMotionData.MIN_ALLOWED_SCALE)
	if _elapsed >= DATA.get_duration():
		_finish()
		return
	_set_scale(DATA.get_scale_at(_elapsed))


func _exit_tree() -> void:
	# Nunca dejar el motor lento al cerrar el juego o una prueba.
	if _elapsed >= 0.0:
		Engine.time_scale = 1.0

# --- Consultas ---


## Verdadero mientras dura la camara lenta.
func is_active() -> bool:
	return _elapsed >= 0.0


## Velocidad del motor ahora mismo (para que las pruebas la lean sin tocar Engine.time_scale).
func get_engine_scale() -> float:
	return Engine.time_scale


## Segundos reales que lleva (0 si no esta activa).
func get_elapsed_seconds() -> float:
	return maxf(_elapsed, 0.0)


## Los contadores en una linea.
func describe() -> String:
	return "slowmo %d/%d" % [activations, completions]

# --- Reglas ---


## Un KO decidido por el host. Cuando llega MatchState ya tiene las vidas nuevas.
func _on_player_ko(_ko: Protocol.KoEvent) -> void:
	if not slowmo_enabled or _fired or MatchState.phase != MatchState.Phase.PLAYING:
		return
	var started: int = SlowMotionData.count_players(MatchState.get_in_match_mask())
	var alive: int = MatchState.get_alive_ids().size()
	if SlowMotionData.decides_match(started, alive):
		_start()


## Cada ronda nueva (o el lobby) empieza a velocidad normal y con la camara lenta disponible.
func _on_phase_changed(phase: int, _previous: int) -> void:
	if phase == MatchState.Phase.LOBBY or phase == MatchState.Phase.LOADING:
		_fired = false
		_stop()
	elif phase == MatchState.Phase.COUNTDOWN:
		_stop()


## Empezo o termino una sesion de red: nada de lo anterior vale.
func _on_session_changed(_what: Variant) -> void:
	_fired = false
	_stop()

# --- Efecto ---


func _start() -> void:
	_fired = true
	_elapsed = 0.0
	activations += 1
	_start_frame = Engine.get_physics_frames()
	_start_wall_ms = Time.get_ticks_msec()
	slow_motion_started.emit()


## Fin natural de la curva.
func _finish() -> void:
	last_real_seconds = _elapsed
	last_physics_ticks = Engine.get_physics_frames() - _start_frame
	last_wall_ms = Time.get_ticks_msec() - _start_wall_ms
	_elapsed = -1.0
	Engine.time_scale = 1.0
	completions += 1
	slow_motion_finished.emit()


## Corte antes de tiempo (cambio de fase o de sesion): vuelve a 1.0 ya.
func _stop() -> void:
	if _elapsed < 0.0:
		return
	_finish()


func _set_scale(value: float) -> void:
	lowest_scale = minf(lowest_scale, value)
	if not is_equal_approx(Engine.time_scale, value):
		Engine.time_scale = value
