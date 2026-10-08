class_name MatchRules
extends RefCounted
## Reglas de una partida por vidas, como funciones puras: no leen el arbol, ni la red, ni la hora.
## Quien las aplica es MatchReferee (en el host); el estado que resulta vive en MatchState.
##
##   - cada jugador empieza con DEFAULT_STOCKS vidas; salir de la zona de muerte quita una;
##   - con vidas, reaparece a los RESPAWN_DELAY_MS en el punto de aparicion mas alejado de los que
##     siguen en el nivel, con 0 % y INVINCIBLE_MS de invencibilidad; sin vidas queda eliminado;
##   - la ronda termina cuando solo queda uno con vidas (gana ese) o al agotarse el tiempo (gana
##     quien tenga mas vidas; a igualdad, el de menor %; a igualdad de las dos cosas, nadie);
##   - una partida que empezo con un solo jugador (pruebas, --quick) no termina por "queda uno":
##     termina cuando ese jugador se queda sin vidas o por tiempo, y no la gana nadie.

const DEFAULT_STOCKS: int = 3
const DEFAULT_TIME_LIMIT_S: int = 300
## Del KO a la reaparicion, y lo que dura la invencibilidad al reaparecer (ms de red).
const RESPAWN_DELAY_MS: int = 1500
const INVINCIBLE_MS: int = 2000
## Respaldo del host: un jugador que el ve fuera de la zona de muerte este tiempo sin que su dueno
## avise, o del que no recibe datos en este otro, se da por KO.
const OUTSIDE_FALLBACK_MS: int = 1000
const SILENCE_FALLBACK_MS: int = 3000
## Un KO se acredita a quien dio el ultimo golpe confirmado a esa vida en este tiempo.
const KO_CREDIT_WINDOW_MS: int = 5000
## De que se decide la ronda a que se cierra: lo justo para ver el ultimo KO.
const END_PAUSE_MS: int = 700
const NO_WINNER: int = -1
const NO_ATTACKER: int = -1


## Vidas tras un KO: una menos, nunca por debajo de 0.
static func stocks_after_ko(stocks: int) -> int:
	return maxi(stocks - 1, 0)


## Jugadores de `in_match_mask` (un bit por player_id) a los que les quedan vidas, en orden.
static func get_alive(stocks: PackedInt32Array, in_match_mask: int) -> PackedInt32Array:
	var alive: PackedInt32Array = PackedInt32Array()
	for player_id: int in stocks.size():
		if in_match_mask & (1 << player_id) != 0 and stocks[player_id] > 0:
			alive.append(player_id)
	return alive


## Verdadero si la ronda ya esta decidida por vidas: empezo con varios jugadores y queda uno o
## ninguno, o empezo con uno solo y ya no le quedan.
static func is_decided(started_players: int, alive_count: int) -> bool:
	if started_players <= 1:
		return alive_count <= 0
	return alive_count <= 1


## Ganador de una ronda decidida por vidas: el unico que queda, si la ronda empezo con varios; si
## no, nadie.
static func get_last_standing(started_players: int, alive: PackedInt32Array) -> int:
	if started_players >= 2 and alive.size() == 1:
		return alive[0]
	return NO_WINNER


## Ganador al agotarse el tiempo: de los que quedan, quien tenga mas vidas; a igualdad, el de menor
## % (en decimas, el valor exacto que viaja); si los dos mejores empatan en todo, nadie. Una ronda
## que empezo con un solo jugador no la gana nadie.
static func pick_time_winner(
	started_players: int,
	stocks: PackedInt32Array,
	percent_tenths: PackedInt32Array,
	in_match_mask: int,
) -> int:
	if started_players <= 1:
		return NO_WINNER
	var best: int = NO_WINNER
	var tied: bool = false
	for player_id: int in get_alive(stocks, in_match_mask):
		if best == NO_WINNER:
			best = player_id
			continue
		var order: int = _compare(
			stocks[player_id],
			percent_tenths[player_id],
			stocks[best],
			percent_tenths[best],
		)
		if order > 0:
			best = player_id
			tied = false
		elif order == 0:
			tied = true
	return NO_WINNER if tied else best


## Ms que le quedan al reloj de la ronda. `limit_ms` <= 0: sin limite (devuelve -1). Antes de
## `start_ms` el reloj esta entero; con `stop_ms` > 0 se quedo parado a esa hora.
static func get_time_left_ms(limit_ms: int, start_ms: int, now_ms: int, stop_ms: int = 0) -> int:
	if limit_ms <= 0:
		return -1
	var at_ms: int = stop_ms if stop_ms > 0 else now_ms
	return clampi(limit_ms - (at_ms - start_ms), 0, limit_ms)


## Indice del punto de `points` mas alejado de todos los `others` (distancia al mas cercano). A
## igualdad, o sin nadie mas, el primero que se mira empezando por `first`: asi reaparecer sin
## rivales no cae siempre en el mismo sitio. -1 si no hay puntos.
static func pick_farthest_spawn(
	points: PackedVector2Array,
	others: PackedVector2Array,
	first: int = 0,
) -> int:
	var best: int = -1
	var best_distance: float = -1.0
	for offset: int in points.size():
		var index: int = posmod(first + offset, points.size())
		var nearest: float = INF
		for other: Vector2 in others:
			nearest = minf(nearest, points[index].distance_to(other))
		if nearest > best_distance:
			best = index
			best_distance = nearest
	return best


## A quien se acredita un KO ocurrido a la hora `now_ms`: a `attacker_id` si su ultimo golpe
## confirmado a la victima fue hace KO_CREDIT_WINDOW_MS o menos; si no, a nadie.
static func credit_ko(attacker_id: int, last_hit_ms: int, now_ms: int, victim_id: int) -> int:
	if attacker_id < 0 or attacker_id == victim_id:
		return NO_ATTACKER
	var age_ms: int = now_ms - last_hit_ms
	if age_ms < 0 or age_ms > KO_CREDIT_WINDOW_MS:
		return NO_ATTACKER
	return attacker_id


## > 0 si (vidas a, % a) es mejor que (vidas b, % b); < 0 si es peor; 0 si empatan.
static func _compare(stocks_a: int, tenths_a: int, stocks_b: int, tenths_b: int) -> int:
	if stocks_a != stocks_b:
		return stocks_a - stocks_b
	return tenths_b - tenths_a
