extends Scenario
## Prueba de conexion entre dos procesos reales (lo lanza tools\run_net_pair.ps1, en tiempo real).
## El mismo escenario hace de host o de cliente segun los argumentos:
##   --host --port=<n> --bind=<ip> --expect-peers=<n> --ready-file=<ruta> [--hold-ticks=<n>] [--host-leaves-first]
##   --join=<ip> --port=<n> [--fake-protocol=<n>] [--expect-end=<motivo>]
## Host: escucha, espera a los clientes, y termina cuando se van (o se va el primero si se le pide).
## Cliente: conecta, saluda, sincroniza el reloj y se va (o espera a que la sesion termine con un motivo).

const EXIT_PEERS_MISSING: int = 10
const EXIT_VERSION_MISMATCH: int = 11
const EXIT_TIMEOUT: int = 13
const WAIT_TICKS: int = 1200
const DEFAULT_HOLD_TICKS: int = 240
const CLIENT_HOLD_TICKS: int = 120

var _is_host: bool = false
var _expect_peers: int = 0
var _hold_ticks: int = DEFAULT_HOLD_TICKS
var _expect_end: String = ""
var _joined: int = 0
var _left: int = 0
var _session_started: bool = false
var _end_reason: String = ""
var _synced_tick: int = -1
var _all_joined_tick: int = -1
var _leaving: bool = false


func max_ticks() -> int:
	return WAIT_TICKS * 3


func setup() -> void:
	_is_host = CmdArgs.has_flag("host")
	_expect_peers = CmdArgs.get_int("expect-peers", 1)
	_hold_ticks = CmdArgs.get_int("hold-ticks", DEFAULT_HOLD_TICKS)
	_expect_end = CmdArgs.get_string("expect-end")
	NetManager.session_started.connect(
		func(_mode: int) -> void:
			_session_started = true,
	)
	NetManager.session_ended.connect(
		func(reason: StringName) -> void:
			_end_reason = String(reason),
	)
	NetManager.peer_joined.connect(
		func(_peer: int) -> void:
			_joined += 1,
	)
	NetManager.peer_left.connect(
		func(_peer: int) -> void:
			_left += 1,
	)
	metrics["role"] = "host" if _is_host else "client"

	var port: int = CmdArgs.get_int("port", Protocol.DEFAULT_PORT)
	if _is_host:
		var error: Error = NetManager.host(port, CmdArgs.get_string("bind", "127.0.0.1"))
		if error != OK:
			finish(false, "no se pudo hostear en el puerto %d (error %d)" % [port, error])
			return
		_write_ready_file(CmdArgs.get_string("ready-file"))
	else:
		if CmdArgs.has_flag("fake-protocol"):
			NetManager.protocol_version = CmdArgs.get_int("fake-protocol", Protocol.VERSION)
		var error: Error = NetManager.join(CmdArgs.get_string("join", "127.0.0.1"), port)
		if error != OK:
			finish(false, "no se pudo empezar a conectar (error %d)" % error)


func step(tick: int) -> void:
	if is_done():
		return
	if _is_host:
		_step_host(tick)
	else:
		_step_client(tick)


func _step_host(tick: int) -> void:
	if _all_joined_tick < 0:
		if _joined >= _expect_peers:
			_all_joined_tick = tick
		elif tick > WAIT_TICKS:
			exit_code = EXIT_PEERS_MISSING
			_finish_host(false, "llegaron %d de %d peers" % [_joined, _expect_peers])
		return
	var held: int = tick - _all_joined_tick
	if held < _hold_ticks:
		return
	if CmdArgs.has_flag("host-leaves-first"):
		_finish_host(true, "")
	elif _left >= _joined:
		# Todos los clientes se fueron por su cuenta (o no se esperaba ninguno).
		var still_hosting: bool = NetManager.mode == NetManager.Mode.HOSTING
		_finish_host(
			still_hosting and _joined == _expect_peers,
			"el host dejo de hostear o cambio el numero de peers",
		)
	elif held > _hold_ticks + WAIT_TICKS:
		exit_code = EXIT_TIMEOUT
		_finish_host(false, "se fueron %d de %d peers" % [_left, _joined])


func _finish_host(passed: bool, message: String) -> void:
	metrics["peers_joined"] = _joined
	metrics["peers_left"] = _left
	metrics["rejected_requests"] = NetManager.get_rejected_request_count()
	NetManager.leave()
	metrics["offline_after_leave"] = (
		NetManager.mode == NetManager.Mode.OFFLINE and NetManager.is_offline_peer()
	)
	var offline: bool = metrics["offline_after_leave"]
	finish(passed and offline, message if not passed else "tras salir no quedo en modo local")


func _step_client(tick: int) -> void:
	if not _end_reason.is_empty() and not _leaving:
		_on_client_session_ended()
		return
	if not _session_started:
		if tick > WAIT_TICKS:
			exit_code = EXIT_TIMEOUT
			_finish_client(false, "no se establecio la sesion en %d ticks" % WAIT_TICKS)
		return
	if _synced_tick < 0:
		if NetManager.clock.is_synced():
			_synced_tick = tick
			metrics["rtt_ms"] = NetManager.clock.get_rtt_ms()
			metrics["clock_samples"] = NetManager.clock.get_sample_count()
		elif tick > WAIT_TICKS:
			exit_code = EXIT_TIMEOUT
			_finish_client(
				false,
				"el reloj no se sincronizo (%d muestras)" % NetManager.clock.get_sample_count(),
			)
		return
	if tick < _synced_tick + CLIENT_HOLD_TICKS:
		return
	if _expect_end.is_empty():
		_finish_client(true, "")
	elif tick > _synced_tick + WAIT_TICKS:
		exit_code = EXIT_TIMEOUT
		_finish_client(false, "la sesion no termino con el motivo esperado '%s'" % _expect_end)


## La sesion termino sin que este cliente lo pidiera.
func _on_client_session_ended() -> void:
	metrics["end_reason"] = _end_reason
	if not _expect_end.is_empty() and _end_reason == _expect_end:
		_finish_client(true, "")
		return
	if _end_reason == String(NetManager.REASON_VERSION_MISMATCH):
		exit_code = EXIT_VERSION_MISMATCH
	_finish_client(false, "la sesion termino: %s" % _end_reason)


func _finish_client(passed: bool, message: String) -> void:
	_leaving = true
	metrics["session_started"] = _session_started
	NetManager.leave()
	metrics["offline_after_leave"] = (
		NetManager.mode == NetManager.Mode.OFFLINE and NetManager.is_offline_peer()
	)
	var offline: bool = metrics["offline_after_leave"]
	finish(passed and offline, message if not passed else "tras salir no quedo en modo local")


## Avisa al lanzador de que el host ya escucha: los clientes no se lanzan antes.
func _write_ready_file(path: String) -> void:
	if path.is_empty():
		return
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("net_smoke: no se pudo escribir %s" % path)
		return
	file.store_string("listening")
	file.close()
