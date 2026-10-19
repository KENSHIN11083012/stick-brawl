class_name CrownCeremony
extends MuteScene
## La ceremonia de la corona al ganar una partida (docs/LORE.md), muda: en los resultados, el ganador (en su
## color) levanta la corona por encima de la cabeza, se la pone y lo celebra; los demas jugadores de la
## partida (en sus colores) estan tirados por el suelo a los lados. Dura menos que la fase MATCH_END.
##
## Se monta con setup(color del ganador, colores de los demas) ANTES de meterla en el arbol; la pone y la
## arranca ResultsOverlay. Coordenadas: el suelo es y = 0 y el ganador esta en x = 0.

const SECONDS: float = 2.4
const SCALE: float = 1.6
## Hora a la que la corona pasa de las manos a la cabeza.
const CROWNED_AT: float = 1.3
## Donde quedan tirados los demas (x), en orden; los que sobran no se ven.
const LOSER_X: Array[float] = [-150.0, 150.0, -260.0, 260.0]
const MAX_LOSERS: int = 3

var _winner_color: Color = Color.WHITE
var _loser_colors: Array[Color] = []


func _init() -> void:
	duration = SECONDS
	figure_scale = SCALE


## Colores de quien gano y de los demas (como mucho MAX_LOSERS). Antes de meterla en el arbol.
func setup(winner_color: Color, loser_colors: Array[Color]) -> void:
	_winner_color = winner_color
	_loser_colors = loser_colors.slice(0, MAX_LOSERS)


func get_loser_count() -> int:
	return _loser_colors.size()


func _compose() -> void:
	var winner: int = add_actor(_winner_color)
	key(winner, 0.0, 0.0, 0.0, 1, ScenePose.STAND)
	crown_in_hand(0.0, winner)
	key(winner, 0.6, 0.0, 0.0, 1, ScenePose.REACH_UP)
	key(winner, 1.1, 0.0, 0.0, 1, ScenePose.REACH_UP)
	key(winner, CROWNED_AT, 0.0, 0.0, 1, ScenePose.STAND)
	crown_on_head(CROWNED_AT, winner)
	key(winner, 1.6, 0.0, 0.0, 1, ScenePose.CHEER).flash = true
	key(winner, SECONDS, 0.0, 0.0, 1, ScenePose.CHEER)
	for index: int in _loser_colors.size():
		var loser: int = add_actor(_loser_colors[index])
		var x: float = LOSER_X[index] * SCALE
		var facing: int = 1 if x < 0.0 else -1
		key(loser, 0.0, x, 0.0, facing, ScenePose.LIE)
		key(loser, SECONDS, x, 0.0, facing, ScenePose.LIE)
