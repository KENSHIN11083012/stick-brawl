class_name AbilityCooldownView
extends Node2D
## Indicador del cooldown de la habilidad, para los jugadores de ESTE PC: un arco fino sobre la
## cabeza de cada uno que se va cerrando mientras la habilidad se recupera. Con la habilidad lista
## no se ve nada (da un destello corto al completarse y se apaga): solo aparece cuando se acaba de
## usar. Nodo hijo de AbilityAuthority, dibujado por codigo en coordenadas del mundo.
##
## No es el HUD: el panel de cada jugador (nombre, vidas, %) es de quien lleve las reglas, que puede
## pedir lo mismo con AbilityAuthority.get_ability_cooldown_fraction(player_id).

## Radio y grosor del arco (px), y donde va respecto al centro de la cabeza.
const RADIUS: float = 7.0
const WIDTH: float = 2.5
const OFFSET: Vector2 = Vector2(0.0, -24.0)
const ARC_POINTS: int = 24
## Opacidad del aro de fondo y del arco que avanza.
const TRACK_ALPHA: float = 0.16
const FILL_ALPHA: float = 0.8
## Destello al completarse: lo que dura (s) y cuanto crece.
const READY_SECONDS: float = 0.22
const READY_SCALE: float = 1.5
## Por encima de la vista del stickman.
const Z_INDEX: int = 6

var _authority: AbilityAuthority = null
var _spawner: SpawnManager = null
## Lo que se ve ahora, por jugador de este PC.
var _marks: Dictionary[int, Mark] = { }


class Mark:
	extends RefCounted

	var fraction: float = 1.0
	var ready_left: float = 0.0
	var at: Vector2 = Vector2.ZERO
	var color: Color = Color.WHITE


static func create(authority: AbilityAuthority, spawner: SpawnManager) -> AbilityCooldownView:
	var view: AbilityCooldownView = AbilityCooldownView.new()
	view.name = "AbilityCooldownView"
	view.z_index = Z_INDEX
	view._authority = authority
	view._spawner = spawner
	return view


func _process(delta: float) -> void:
	var had_marks: bool = not _marks.is_empty()
	var alive: Dictionary[int, bool] = { }
	for player_id: int in PlayerRegistry.get_local_player_ids():
		var controller: AbilityController = _authority.get_controller(player_id)
		var node: Node2D = _spawner.get_player_node(player_id) if _spawner != null else null
		if controller == null or node == null or not _authority.is_enabled():
			continue
		var fraction: float = controller.get_cooldown_fraction()
		var mark: Mark = _marks.get(player_id)
		if fraction >= 1.0:
			if mark == null:
				continue
			if mark.fraction < 1.0:
				# Acaba de completarse: un destello y fuera.
				mark.fraction = 1.0
				mark.ready_left = READY_SECONDS
			else:
				mark.ready_left -= delta
			if mark.ready_left <= 0.0:
				continue
		else:
			if mark == null:
				mark = Mark.new()
				_marks[player_id] = mark
			mark.fraction = fraction
			mark.ready_left = 0.0
		mark.at = AbilityFx.get_body_point(node, Segment.Id.HEAD) + OFFSET
		mark.color = StickmanView.boost(PlayerRegistry.get_color(player_id))
		alive[player_id] = true
	for player_id: int in _marks.keys():
		if not alive.has(player_id):
			_marks.erase(player_id)
	if had_marks or not _marks.is_empty():
		queue_redraw()


## Cuantos indicadores se ven ahora.
func get_shown_count() -> int:
	return _marks.size()


## Lo que ensena el indicador de un jugador (0..1), o -1 si no se ve.
func get_shown_fraction(player_id: int) -> float:
	var mark: Mark = _marks.get(player_id)
	return mark.fraction if mark != null else -1.0


## Donde se dibuja el indicador de un jugador (mundo), o Vector2.INF si no se ve.
func get_shown_position(player_id: int) -> Vector2:
	var mark: Mark = _marks.get(player_id)
	return mark.at if mark != null else Vector2.INF


func _draw() -> void:
	for player_id: int in _marks:
		var mark: Mark = _marks[player_id]
		if mark.fraction >= 1.0:
			# Destello de "lista": el aro entero, un poco mas grande, apagandose.
			var left: float = clampf(mark.ready_left / READY_SECONDS, 0.0, 1.0)
			var radius: float = RADIUS * lerpf(READY_SCALE, 1.0, left)
			draw_arc(mark.at, radius, 0.0, TAU, ARC_POINTS, Color(1.0, 1.0, 1.0, left), WIDTH, true)
			continue
		draw_arc(mark.at, RADIUS, 0.0, TAU, ARC_POINTS, Color(mark.color, TRACK_ALPHA), WIDTH, true)
		# Empieza arriba y avanza en el sentido de las agujas del reloj.
		var sweep: float = TAU * clampf(mark.fraction, 0.0, 1.0)
		if sweep > 0.01:
			draw_arc(
				mark.at,
				RADIUS,
				-PI * 0.5,
				-PI * 0.5 + sweep,
				maxi(3, ceili(ARC_POINTS * mark.fraction)),
				Color(mark.color.lerp(Color.WHITE, 0.5), FILL_ALPHA),
				WIDTH,
				true,
			)
