class_name AbilityTarget
extends RefCounted
## Un jugador en juego tal como lo ve este proceso (simulado aqui o titere de otro PC), para las
## habilidades que buscan a quien dar por geometria.

var player_id: int = -1
## Vida en la que esta: un golpe propuesto contra otra vida no vale.
var life_id: int = 0
## Centro de su cadera en el mundo.
var center: Vector2 = Vector2.ZERO


static func create(p_player_id: int, p_life_id: int, p_center: Vector2) -> AbilityTarget:
	var target: AbilityTarget = AbilityTarget.new()
	target.player_id = p_player_id
	target.life_id = p_life_id
	target.center = p_center
	return target
