extends GutTest
## Vidas, reloj e invencibilidad en MatchState (partida local: este proceso hace de host) y los
## mensajes que los llevan. El estado solo cambia al aplicar los eventos del host.

var _stock_changes: Array = []
var _kos: Array[Protocol.KoEvent] = []
var _rules_changes: int = 0
var _invincible_changes: Array = []


func before_each() -> void:
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	_stock_changes.clear()
	_kos.clear()
	_rules_changes = 0
	_invincible_changes.clear()
	MatchState.stocks_changed.connect(_on_stocks_changed)
	MatchState.player_ko.connect(_on_player_ko)
	MatchState.rules_changed.connect(_on_rules_changed)
	MatchState.invincibility_changed.connect(_on_invincibility_changed)


func after_each() -> void:
	MatchState.stocks_changed.disconnect(_on_stocks_changed)
	MatchState.player_ko.disconnect(_on_player_ko)
	MatchState.rules_changed.disconnect(_on_rules_changed)
	MatchState.invincibility_changed.disconnect(_on_invincibility_changed)
	NetManager.mode = NetManager.Mode.OFFLINE
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)

# --- Mensajes ---


func test_new_messages_use_their_reserved_numbers() -> void:
	assert_eq(Protocol.Request.KO, 70)
	assert_eq(Protocol.Event.KO, 70)
	assert_eq(Protocol.Event.MATCH_STOCKS, 71)
	assert_eq(Protocol.Event.INVINCIBLE, 72)


func test_ko_report_round_trip() -> void:
	var data: PackedByteArray = Protocol.encode_ko_report(2, 250, Vector2(-1300.5, 720.25))
	assert_eq(data.size(), Protocol.KO_REPORT_BYTES)
	var report: Protocol.KoReport = Protocol.decode_ko_report(data)
	assert_true(report.valid)
	assert_eq(report.player_id, 2)
	assert_eq(report.life_id, 250)
	assert_eq(report.position, Vector2(-1300.5, 720.25))


func test_ko_report_rejects_bad_data() -> void:
	assert_false(Protocol.decode_ko_report(PackedByteArray([1, 2, 3])).valid, "corto")
	assert_false(Protocol.decode_ko_report(Protocol.encode_ko_report(4, 0, Vector2.ZERO)).valid)
	var nan_position: PackedByteArray = Protocol.encode_ko_report(1, 0, Vector2(NAN, 0.0))
	assert_false(Protocol.decode_ko_report(nan_position).valid, "posicion no finita")


func test_ko_event_round_trip() -> void:
	var ko: Protocol.KoEvent = _make_ko(3, 7, 2, 1, Protocol.KoCause.HOST_OUTSIDE)
	ko.position = Vector2(1261.0, -40.0)
	var data: PackedByteArray = Protocol.encode_ko_event(ko)
	assert_eq(data.size(), Protocol.KO_EVENT_BYTES)
	var back: Protocol.KoEvent = Protocol.decode_ko_event(data)
	assert_true(back.valid)
	assert_eq(back.victim_id, 3)
	assert_eq(back.victim_life, 7)
	assert_eq(back.stocks_left, 2)
	assert_eq(back.attacker_id, 1)
	assert_eq(back.cause, Protocol.KoCause.HOST_OUTSIDE)
	assert_eq(back.position, Vector2(1261.0, -40.0))


func test_ko_event_without_attacker_and_bad_data() -> void:
	var ko: Protocol.KoEvent = _make_ko(0, 0, 0, -1, Protocol.KoCause.REPORTED)
	assert_eq(Protocol.decode_ko_event(Protocol.encode_ko_event(ko)).attacker_id, -1)
	var data: PackedByteArray = Protocol.encode_ko_event(ko)
	data[0] = 9
	assert_false(Protocol.decode_ko_event(data).valid, "victima imposible")
	data = Protocol.encode_ko_event(ko)
	data[3] = 9
	assert_false(Protocol.decode_ko_event(data).valid, "atacante imposible")
	data = Protocol.encode_ko_event(ko)
	data[4] = 4
	assert_false(Protocol.decode_ko_event(data).valid, "causa desconocida")
	data = Protocol.encode_ko_event(ko)
	data[2] = Protocol.MAX_STOCKS + 1
	assert_false(Protocol.decode_ko_event(data).valid, "vidas imposibles")
	assert_false(Protocol.decode_ko_event(PackedByteArray([0, 0])).valid)


func test_match_stocks_round_trip() -> void:
	var state: Protocol.MatchStocks = _make_state(0b0111, 3, [3, 2, 0, 0], 300)
	state.clock_stop_ms = 123456
	var data: PackedByteArray = Protocol.encode_match_stocks(state)
	assert_eq(data.size(), Protocol.MATCH_STOCKS_BYTES)
	var back: Protocol.MatchStocks = Protocol.decode_match_stocks(data)
	assert_true(back.valid)
	assert_eq(back.in_match_mask, 0b0111)
	assert_eq(back.stocks_per_player, 3)
	assert_eq(back.stocks, PackedInt32Array([3, 2, 0, 0]))
	assert_eq(back.time_limit_s, 300)
	assert_eq(back.clock_stop_ms, 123456)


func test_match_stocks_rejects_bad_data() -> void:
	var data: PackedByteArray = Protocol.encode_match_stocks(
		_make_state(0b0011, 3, [3, 3, 0, 0], 300)
	)
	assert_false(Protocol.decode_match_stocks(data.slice(0, 11)).valid, "corto")
	var bad_mask: PackedByteArray = data.duplicate()
	bad_mask[0] = 16
	assert_false(Protocol.decode_match_stocks(bad_mask).valid, "jugador que no existe")
	var bad_stocks: PackedByteArray = data.duplicate()
	bad_stocks[3] = 200
	assert_false(Protocol.decode_match_stocks(bad_stocks).valid, "vidas imposibles")


func test_invincible_round_trip() -> void:
	var data: PackedByteArray = Protocol.encode_invincible(1, 9, 3000000000)
	assert_eq(data.size(), Protocol.INVINCIBLE_BYTES)
	var back: Protocol.Invincible = Protocol.decode_invincible(data)
	assert_true(back.valid)
	assert_eq(back.player_id, 1)
	assert_eq(back.life_id, 9)
	assert_eq(back.until_ms, 3000000000, "la hora de red cabe en 32 bits sin signo")
	assert_false(Protocol.decode_invincible(PackedByteArray([1, 2])).valid)
	assert_false(Protocol.decode_invincible(Protocol.encode_invincible(5, 0, 10)).valid)

# --- Estado ---


func test_lobby_has_no_stocks_and_no_clock() -> void:
	assert_eq(MatchState.describe_stocks(), "")
	assert_eq(MatchState.get_stocks(0), 0)
	assert_false(MatchState.is_in_match(0))
	assert_false(MatchState.is_eliminated(0), "sin partida nadie esta eliminado")
	assert_eq(MatchState.get_time_left_ms(), -1)
	assert_null(MatchState.last_ko)
	assert_eq(MatchState.get_alive_ids(), PackedInt32Array())


func test_stocks_event_sets_the_whole_state() -> void:
	MatchState.host_announce_stocks(_make_state(0b0101, 3, [3, 0, 3, 0], 300))
	assert_eq(MatchState.describe_stocks(), "0:3 2:3")
	assert_eq(MatchState.stocks_per_player, 3)
	assert_eq(MatchState.time_limit_ms, 300000)
	assert_true(MatchState.is_in_match(2))
	assert_false(MatchState.is_in_match(1))
	assert_eq(MatchState.get_alive_ids(), PackedInt32Array([0, 2]))
	assert_eq(_stock_changes, [[0, 3], [2, 3]])
	assert_eq(_rules_changes, 1)
	MatchState.host_announce_stocks(_make_state(0b0101, 3, [3, 0, 3, 0], 300))
	assert_eq(_stock_changes.size(), 2, "el mismo estado otra vez no cambia las vidas de nadie")


func test_ko_event_sets_absolute_stocks_once() -> void:
	MatchState.host_announce_stocks(_make_state(0b0011, 3, [3, 3, 0, 0], 300))
	_stock_changes.clear()
	MatchState.host_announce_ko(_make_ko(1, 0, 2, 0, Protocol.KoCause.REPORTED))
	assert_eq(MatchState.get_stocks(1), 2)
	assert_eq(MatchState.get_stocks(0), 3)
	assert_eq(_stock_changes, [[1, 2]])
	assert_eq(_kos.size(), 1)
	assert_eq(MatchState.ko_count, 1)
	assert_eq(MatchState.last_ko.victim_id, 1)
	assert_eq(MatchState.get_ko_credits(0), 1, "acreditado al atacante")
	assert_eq(MatchState.get_ko_credits(1), 0)
	# El valor es absoluto: el mismo evento otra vez no resta otra vida.
	MatchState.host_announce_ko(_make_ko(1, 0, 2, -1, Protocol.KoCause.REPORTED))
	assert_eq(MatchState.get_stocks(1), 2)
	assert_eq(_stock_changes.size(), 1)


func test_player_without_stocks_is_eliminated() -> void:
	MatchState.host_announce_stocks(_make_state(0b0011, 1, [1, 1, 0, 0], 0))
	assert_false(MatchState.is_eliminated(1))
	MatchState.host_announce_ko(_make_ko(1, 0, 0, -1, Protocol.KoCause.REPORTED))
	assert_true(MatchState.is_eliminated(1))
	assert_false(MatchState.is_eliminated(0))
	assert_false(MatchState.is_eliminated(3), "el 3 no juega")
	assert_eq(MatchState.get_alive_ids(), PackedInt32Array([0]))


func test_back_to_lobby_and_new_round_clear_everything() -> void:
	MatchState.host_announce_stocks(_make_state(0b0011, 3, [3, 1, 0, 0], 300))
	MatchState.host_announce_ko(_make_ko(1, 0, 0, 0, Protocol.KoCause.REPORTED))
	MatchState.host_announce_invincible(0, 0, 999999999)
	MatchState.host_announce(MatchState.Phase.LOADING, 2, 0)
	assert_eq(MatchState.describe_stocks(), "", "otra ronda: aun sin repartir")
	assert_null(MatchState.last_ko)
	assert_eq(MatchState.ko_count, 0)
	assert_eq(MatchState.get_ko_credits(0), 0)
	assert_false(MatchState.is_invincible(0, 5))
	MatchState.host_announce_stocks(_make_state(0b0011, 3, [3, 3, 0, 0], 300))
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	assert_eq(MatchState.describe_stocks(), "")
	assert_eq(MatchState.time_limit_ms, 0)
	assert_eq(MatchState.stocks_per_player, 0)


func test_clock_is_full_until_the_round_starts_then_runs_and_freezes() -> void:
	var now_ms: int = NetManager.now_ms()
	MatchState.host_announce(MatchState.Phase.COUNTDOWN, 1, 0, now_ms + 60000)
	MatchState.host_announce_stocks(_make_state(0b0011, 3, [3, 3, 0, 0], 300))
	assert_eq(MatchState.get_time_left_ms(), 300000, "en la cuenta atras, entero")
	MatchState.host_announce(MatchState.Phase.PLAYING, 1, 0, now_ms)
	var left_ms: int = MatchState.get_time_left_ms()
	assert_between(left_ms, 290000, 300000, "recien empezada, corre")
	var state: Protocol.MatchStocks = _make_state(0b0011, 3, [3, 3, 0, 0], 300)
	state.clock_stop_ms = now_ms + 100000
	MatchState.host_announce_stocks(state)
	assert_eq(MatchState.get_time_left_ms(), 200000, "parado donde dijo el host")
	MatchState.host_announce(MatchState.Phase.ROUND_END, 1, 0, now_ms, 0)
	assert_eq(MatchState.get_time_left_ms(), 200000)


func test_clock_without_limit() -> void:
	var now_ms: int = NetManager.now_ms()
	MatchState.host_announce_stocks(_make_state(0b0001, 3, [3, 0, 0, 0], 0))
	MatchState.host_announce(MatchState.Phase.PLAYING, 1, 0, now_ms)
	assert_eq(MatchState.get_time_left_ms(), -1)


func test_invincibility_lasts_until_its_time_and_a_new_life_clears_it() -> void:
	MatchState.host_announce_stocks(_make_state(0b0011, 3, [3, 3, 0, 0], 300))
	MatchState.host_announce_invincible(1, 4, 20000)
	assert_true(MatchState.is_invincible(1, 19999))
	assert_false(MatchState.is_invincible(1, 20000), "a su hora ya no lo es")
	assert_false(MatchState.is_invincible(0, 19999))
	assert_eq(MatchState.get_invincible_until_ms(1), 20000)
	assert_eq(MatchState.get_invincible_life(1), 4)
	assert_eq(_invincible_changes, [[1, 20000]])
	# Otra aparicion del mismo jugador: no es invencible hasta que el host lo diga.
	NetManager.broadcast_event(
		Protocol.Event.SPAWN_PLAYER,
		Protocol.encode_spawn_player(1, 5, Vector2.ZERO),
	)
	assert_false(MatchState.is_invincible(1, 19999))
	assert_eq(_invincible_changes, [[1, 20000], [1, 0]])


func test_a_client_cannot_announce_anything() -> void:
	NetManager.mode = NetManager.Mode.CLIENT
	MatchState.host_announce_stocks(_make_state(0b0011, 3, [3, 3, 0, 0], 300))
	MatchState.host_announce_ko(_make_ko(1, 0, 2, 0, Protocol.KoCause.REPORTED))
	MatchState.host_announce_invincible(1, 0, 5000)
	NetManager.mode = NetManager.Mode.OFFLINE
	assert_eq(MatchState.describe_stocks(), "")
	assert_eq(_kos.size(), 0)
	assert_eq(_invincible_changes.size(), 0)

# --- Utilidades ---


func _make_state(
	mask: int,
	per_player: int,
	stocks: Array[int],
	time_limit_s: int,
) -> Protocol.MatchStocks:
	var state: Protocol.MatchStocks = Protocol.MatchStocks.new()
	state.in_match_mask = mask
	state.stocks_per_player = per_player
	state.stocks = PackedInt32Array(stocks)
	state.time_limit_s = time_limit_s
	return state


func _make_ko(
	victim_id: int,
	victim_life: int,
	stocks_left: int,
	attacker_id: int,
	cause: int,
) -> Protocol.KoEvent:
	var ko: Protocol.KoEvent = Protocol.KoEvent.new()
	ko.valid = true
	ko.victim_id = victim_id
	ko.victim_life = victim_life
	ko.stocks_left = stocks_left
	ko.attacker_id = attacker_id
	ko.cause = cause
	return ko


func _on_stocks_changed(player_id: int, stocks: int) -> void:
	_stock_changes.append([player_id, stocks])


func _on_player_ko(ko: Protocol.KoEvent) -> void:
	_kos.append(ko)


func _on_rules_changed() -> void:
	_rules_changes += 1


func _on_invincibility_changed(player_id: int, until_ms: int) -> void:
	_invincible_changes.append([player_id, until_ms])
