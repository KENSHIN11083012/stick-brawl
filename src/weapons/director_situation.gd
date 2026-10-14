class_name DirectorSituation
extends RefCounted
## Lo que el host ve de la partida en el instante de decidir que arma suelta y donde: el dato de
## entrada del director de armas (WeaponDirector). Es solo datos, sin nodos: WeaponDirectorNode lo
## rellena con la partida de verdad y las pruebas lo montan a mano.
##
## Cada lista por jugador va en el mismo orden que `player_ids` (los jugadores que estan en el
## nivel). Probabilidad de victoria = la de la cadena de Markov de la partida (MatchChain, via
## DecisionTracker); `combat_forecast` = la de la cadena de Markov de sus acciones (ActionPredictor):
## probabilidad de que dentro de COMBAT_LOOKAHEAD cambios de accion este atacando, cubriendose o
## aturdido.

## Cambios de accion hacia delante en la prediccion de Markov de cada jugador.
const COMBAT_LOOKAHEAD: int = 3
## Sin dato de la cadena de acciones, la probabilidad de estar peleando que se supone.
const DEFAULT_COMBAT: float = 0.3
## Lo que dura "hubo golpes hace poco" (ms de red).
const RECENT_HITS_MS: int = 4000
## Espera que ofrece el director cuando aun queda margen dentro de los 8 a 12 s (ms).
const WAIT_STEP_MS: int = 2000
const NO_PLAYER: int = -1

var player_ids: PackedInt32Array = PackedInt32Array()
var names: PackedStringArray = PackedStringArray()
var positions: PackedVector2Array = PackedVector2Array()
## % de dano de cada jugador.
var percents: PackedFloat64Array = PackedFloat64Array()
var stocks: PackedInt32Array = PackedInt32Array()
## Probabilidad de victoria de cada uno (0 a 1), o -1 si no hay cadena (se reparte por igual).
var win_probs: PackedFloat64Array = PackedFloat64Array()
## Probabilidad de que cada uno este peleando dentro de COMBAT_LOOKAHEAD cambios de accion.
var combat_forecast: PackedFloat64Array = PackedFloat64Array()
## Accion prevista de cada uno (ActionStates.Action o NO_ACTION) y su probabilidad (solo se ensena).
var predicted_actions: PackedInt32Array = PackedInt32Array()
var predicted_chances: PackedFloat64Array = PackedFloat64Array()
## Hubo golpes (dano nuevo) en los ultimos RECENT_HITS_MS.
var recent_hits: bool = false
## El nivel: piezas, zona de muerte y rectangulos sobre los que no puede caer nada (cajas y tramos
## junto a una trampa que hace dano: WeaponSpawner.get_blocked_rects).
var pieces: Array[Level.Piece] = []
var blast_rect: Rect2 = Rect2()
var blocked: Array[Rect2] = []
## Tipos de arma sueltas ahora mismo (uno por arma) y el del ultimo arma soltada (0 = ninguna).
var loose_kinds: PackedInt32Array = PackedInt32Array()
var last_kind: int = WeaponData.NO_ID
## Cuanto se puede aplazar este intento sin salirse de los 12 s (ms); 0 = no se puede esperar.
var slack_ms: int = 0
var wait_ms: int = WAIT_STEP_MS


func count() -> int:
	return player_ids.size()


## Anade un jugador a la situacion (para montarla a mano). `win_prob` -1 = sin dato.
func add_player(
	player_id: int,
	position: Vector2,
	percent: float,
	stock: int,
	win_prob: float,
	combat: float = DEFAULT_COMBAT,
	label: String = "",
) -> void:
	player_ids.append(player_id)
	names.append(label if not label.is_empty() else "J%d" % (player_id + 1))
	positions.append(position)
	percents.append(percent)
	stocks.append(stock)
	win_probs.append(win_prob)
	combat_forecast.append(combat)
	predicted_actions.append(ActionStates.NO_ACTION)
	predicted_chances.append(0.0)


## Probabilidad de victoria de cada jugador, normalizada para que sume 1. Si de alguno no hay dato
## (cadena sin calcular), el reparto es por igual.
func get_win_shares() -> PackedFloat64Array:
	var shares: PackedFloat64Array = PackedFloat64Array()
	var total: float = 0.0
	var known: bool = true
	for value: float in win_probs:
		if value < 0.0 or is_nan(value):
			known = false
		total += maxf(value, 0.0)
	for value: float in win_probs:
		if known and total > 0.0:
			shares.append(value / total)
		else:
			shares.append(1.0 / float(win_probs.size()))
	return shares


## Indice (en las listas) del que va peor: menor probabilidad de victoria; a igualdad, mas %. Si
## empatan en todo, el primero. -1 si no hay jugadores.
func get_loser() -> int:
	return _extreme(false)


## Indice del que va mejor (mayor probabilidad de victoria; a igualdad, menos %). -1 si no hay.
func get_leader() -> int:
	return _extreme(true)


func _extreme(want_best: bool) -> int:
	var shares: PackedFloat64Array = get_win_shares()
	var found: int = -1
	for index: int in shares.size():
		if found < 0:
			found = index
			continue
		if _same_standing(index, found, shares):
			continue
		if _is_better(index, found, shares) == want_best:
			found = index
	return found


func _same_standing(first: int, second: int, shares: PackedFloat64Array) -> bool:
	return (
		is_equal_approx(shares[first], shares[second])
		and is_equal_approx(percents[first], percents[second])
	)


## Mejor = mas probabilidad de victoria; a igualdad, menos %.
func _is_better(first: int, second: int, shares: PackedFloat64Array) -> bool:
	if not is_equal_approx(shares[first], shares[second]):
		return shares[first] > shares[second]
	return percents[first] < percents[second]
