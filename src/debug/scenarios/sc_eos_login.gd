extends Scenario
## Prueba de aceptacion de la sub-fase 11b, a mano y fuera del gate (necesita internet y las credenciales de
## data/eos/credentials.cfg): EosService entra en EOS de forma anonima con el Device ID de este PC. Verde si
## llega a READY con un id de jugador antes de TIMEOUT_MS de reloj de la maquina (con --fixed-fps los ticks
## no son tiempo real: el plazo se mide con el reloj). Escribe "EOS OK <id>" o "EOS FAIL <motivo>".
## Correr con muchos ticks, que con --fixed-fps pasan mas deprisa que el reloj:
##   tools\run_scene.ps1 -Scenario eos_login -Seconds 600   (2026-10-18: EOS OK en 1272 ms)

const TIMEOUT_MS: int = 15000
const MAX_TICKS: int = 120 * 600

var _service: EosService = null
var _started_ms: int = 0


func max_ticks() -> int:
	return MAX_TICKS


func setup() -> void:
	_service = EosService.new()
	add_child(_service)
	_started_ms = Time.get_ticks_msec()
	_service.start("Super Stick Brawl (prueba)")


func step(_tick: int) -> void:
	var elapsed: int = Time.get_ticks_msec() - _started_ms
	match _service.state:
		EosService.State.READY:
			metrics["login_ms"] = elapsed
			metrics["product_user_id"] = _service.product_user_id
			print("EOS OK %s" % _service.product_user_id)
			finish(true, "")
		EosService.State.FAILED, EosService.State.NO_CREDENTIALS, EosService.State.UNAVAILABLE:
			metrics["login_ms"] = elapsed
			print("EOS FAIL %s" % _service.last_error)
			finish(false, "EOS: %s" % _service.last_error)
		_:
			if elapsed > TIMEOUT_MS:
				print("EOS FAIL tiempo agotado")
				finish(false, "EOS: sin respuesta en %d ms" % TIMEOUT_MS)
