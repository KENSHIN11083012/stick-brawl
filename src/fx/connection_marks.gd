class_name ConnectionMarks
extends Node2D
## Aviso de conexion perdida: una marca discreta (el simbolo de "sin senal", tres arcos con una barra
## cruzada) sobre la cabeza de un jugador remoto del que llevan SilenceWatch.WARN_MS (2 s) sin llegar
## datos. Se quita sola en cuanto vuelve a llegar algo, o cuando el host lo da por caido (4 s,
## SilenceWatch.TIMEOUT_MS) y su jugador desaparece. Solo se dibuja: no manda ni espera ningun mensaje.
##
## De donde sale el silencio (NetManager.get_peer_silence_ms, que es el de SilenceWatch):
##   - si este proceso es el host: el del peer dueno de ese jugador;
##   - si es un cliente: el del host, que es de quien le llega todo. Si el host calla, todos los jugadores
##     remotos se marcan. Un cliente no ve el silencio de OTRO cliente (el host sigue enviando); se entera
##     cuando el host lo quita.
## Los jugadores de este PC y la partida local no se marcan nunca. Nodo `Main/ConnectionMarks`, dibujado
## por codigo en coordenadas del mundo, por encima de la vista del stickman y de la corona.

## Donde va el punto del simbolo respecto al centro de la cabeza (arriba, por encima de la corona).
const OFFSET: Vector2 = Vector2(0.0, -36.0)
const Z_INDEX: int = 7
## Tres arcos concentricos que abren hacia arriba, el punto de abajo y la barra que los tacha. Medidas en px.
const ARC_RADII: PackedFloat32Array = [4.0, 7.5, 11.0]
const ARC_FROM: float = -PI * 0.75
const ARC_TO: float = -PI * 0.25
const ARC_POINTS: int = 10
const ARC_WIDTH: float = 2.2
const DOT_RADIUS: float = 1.9
const SLASH_FROM: Vector2 = Vector2(-9.0, -13.0)
const SLASH_TO: Vector2 = Vector2(9.0, 5.0)
const SLASH_WIDTH: float = 2.4
const GLYPH_COLOR: Color = Color(1.0, 1.0, 1.0)
const SLASH_COLOR: Color = Color(1.0, 0.45, 0.35)
## La marca respira despacio entre estas dos opacidades.
const ALPHA_MIN: float = 0.5
const ALPHA_MAX: float = 0.85
const PULSE_HZ: float = 0.8

## Quien da los nodos de los jugadores (SpawnManager). Las pruebas lo cambian con `node_source`.
var _spawner: SpawnManager = null
## Si es valido, `node_source.call(player_id)` da el nodo (Node2D) del jugador en vez del SpawnManager.
var node_source: Callable = Callable()
## Si es valido, `silence_source.call(peer_id)` da el silencio de un peer (ms) en vez de NetManager.
var silence_source: Callable = Callable()
## Donde se dibuja la marca de cada jugador marcado ahora (mundo).
var _marks: Dictionary[int, Vector2] = { }


static func create(spawner: SpawnManager) -> ConnectionMarks:
	var marks: ConnectionMarks = ConnectionMarks.new()
	marks.name = "ConnectionMarks"
	marks.z_index = Z_INDEX
	marks._spawner = spawner
	return marks


## Ms que lleva callado el jugador `player_id` segun lo que mide este proceso, o -1 si no se mide: es
## de este PC, no esta en la partida o no hay sesion de red. `silence_of` (peer_id -> ms) sustituye a
## NetManager.get_peer_silence_ms en las pruebas.
static func get_player_silence_ms(player_id: int, silence_of: Callable = Callable()) -> int:
	if not PlayerRegistry.is_joined(player_id) or PlayerRegistry.is_local(player_id):
		return -1
	var peer_id: int = 0
	match NetManager.mode:
		NetManager.Mode.HOSTING:
			peer_id = PlayerRegistry.get_owner_peer(player_id)
		NetManager.Mode.CLIENT:
			peer_id = NetManager.HOST_PEER_ID
		_:
			return -1
	if silence_of.is_valid():
		return silence_of.call(peer_id)
	return NetManager.get_peer_silence_ms(peer_id)


func _process(_delta: float) -> void:
	var had_marks: bool = not _marks.is_empty()
	var silences: Dictionary[int, int] = { }
	for player_id: int in PlayerRegistry.get_player_ids():
		silences[player_id] = get_player_silence_ms(player_id, silence_source)
	refresh(silences)
	if had_marks or not _marks.is_empty():
		queue_redraw()


## Pone una marca a cada jugador de `silences` (player_id -> ms callado) que ya pasa del plazo y tiene
## nodo, y quita las demas. La llama _process; las pruebas, a mano.
func refresh(silences: Dictionary[int, int]) -> void:
	var shown: Dictionary[int, bool] = { }
	for player_id: int in silences:
		if not SilenceWatch.is_warning(silences[player_id]):
			continue
		var node: Node2D = _get_node(player_id)
		if node == null:
			continue
		_marks[player_id] = AbilityFx.get_body_point(node, Segment.Id.HEAD) + OFFSET
		shown[player_id] = true
	for player_id: int in _marks.keys():
		if not shown.has(player_id):
			_marks.erase(player_id)


func get_marked_ids() -> PackedInt32Array:
	var ids: PackedInt32Array = PackedInt32Array()
	for player_id: int in _marks:
		ids.append(player_id)
	return ids


func is_marked(player_id: int) -> bool:
	return _marks.has(player_id)


## Donde se dibuja la marca de un jugador (mundo), o Vector2.INF si no la lleva.
func get_mark_position(player_id: int) -> Vector2:
	return _marks.get(player_id, Vector2.INF)


func _get_node(player_id: int) -> Node2D:
	if node_source.is_valid():
		return node_source.call(player_id)
	return _spawner.get_player_node(player_id) if _spawner != null else null


func _draw() -> void:
	if _marks.is_empty():
		return
	var wave: float = 0.5 + 0.5 * sin(TAU * PULSE_HZ * float(Time.get_ticks_msec()) / 1000.0)
	var alpha: float = lerpf(ALPHA_MIN, ALPHA_MAX, wave)
	for player_id: int in _marks:
		var at: Vector2 = _marks[player_id]
		draw_circle(at, DOT_RADIUS, Color(GLYPH_COLOR, alpha))
		for radius: float in ARC_RADII:
			draw_arc(
				at,
				radius,
				ARC_FROM,
				ARC_TO,
				ARC_POINTS,
				Color(GLYPH_COLOR, alpha),
				ARC_WIDTH,
				true,
			)
		draw_line(at + SLASH_FROM, at + SLASH_TO, Color(SLASH_COLOR, alpha), SLASH_WIDTH, true)
