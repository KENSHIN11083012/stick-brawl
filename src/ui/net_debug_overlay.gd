class_name NetDebugOverlay
extends Label
## Datos de red en pantalla (F3): modo, ping, subida, simulador de mala red y, por cada jugador de
## otro PC, como va su titere (estado, retraso de interpolacion, frames sin datos). Solo lee: no
## cambia nada del juego. Nace oculto y, mientras lo esta, no hace nada. La tecla la lee quien lo
## crea (Main, con DebugInput) y llama a toggle().

const FONT_SIZE: int = 22
const MARGIN: Vector2 = Vector2(32.0, 370.0)
## La subida se promedia en ventanas de este tamano.
const RATE_WINDOW_MS: int = 500
## Nombres en el orden de NetManager.Mode y de SnapshotBuffer.State.
const MODE_NAMES: PackedStringArray = ["local (sin red)", "host", "conectando", "cliente"]
const STATE_NAMES: PackedStringArray = [
	"sin datos todavia",
	"arrancando",
	"al dia",
	"esperando datos",
]

var _relay: RagdollRelay = null
var _rate_start_ms: int = 0
var _rate_start_bytes: int = 0
var _upload_kbps: float = 0.0


## Crea la pantalla, oculta. `relay` es de donde salen los datos de los titeres.
static func create(relay: RagdollRelay) -> NetDebugOverlay:
	var overlay: NetDebugOverlay = NetDebugOverlay.new()
	overlay.name = "NetDebugOverlay"
	overlay._relay = relay
	return overlay


func _ready() -> void:
	position = MARGIN
	theme_type_variation = UiTheme.TYPE_DEBUG
	add_theme_font_size_override("font_size", FONT_SIZE)
	add_theme_color_override("font_color", Color(0.6, 0.95, 0.75))
	set_shown(false)


func _process(_delta: float) -> void:
	_update_upload(Time.get_ticks_msec())
	text = build_text()


func toggle() -> void:
	set_shown(not visible)


func set_shown(shown: bool) -> void:
	visible = shown
	set_process(shown)
	if shown:
		_rate_start_ms = Time.get_ticks_msec()
		_rate_start_bytes = NetManager.get_sent_bytes_total()
		_upload_kbps = 0.0
		text = build_text()


## Texto completo con el estado de este instante.
func build_text() -> String:
	var lines: PackedStringArray = PackedStringArray()
	var mode_name: String = MODE_NAMES[int(NetManager.mode)]
	if NetManager.is_online():
		var rtt: int = NetManager.clock.get_rtt_ms()
		var ping: String = "midiendo" if rtt < 0 else "%d ms" % rtt
		lines.append("RED  %s     ping %s     subida %.1f kbps" % [mode_name, ping, _upload_kbps])
	else:
		lines.append("RED  %s" % mode_name)
	var sim: NetSim = NetManager.get_net_sim()
	if sim.is_enabled():
		var lost: int = (
			sim.get_dropped_count(NetSim.Delivery.ORDERED)
			+ sim.get_dropped_count(NetSim.Delivery.UNORDERED)
		)
		lines.append(
			"net-sim  %s     en cola %d     perdidos %d"
			% [sim.describe(), sim.get_pending_count(), lost]
		)
	else:
		lines.append("net-sim  apagado")
	for player_id: int in PlayerRegistry.get_player_ids():
		var driver: PuppetDriver = _relay.get_driver(player_id) if _relay != null else null
		if driver == null:
			continue
		lines.append(
			"jugador %d  %s     retraso %d ms     sin datos %.1f %%     snapshots %d"
			% [
				player_id + 1,
				STATE_NAMES[int(driver.get_state())],
				driver.get_delay_ms(),
				driver.get_underrun_percent(),
				driver.snapshots_applied,
			]
		)
	return "\n".join(lines)


func _update_upload(local_ms: int) -> void:
	var elapsed_ms: int = local_ms - _rate_start_ms
	if elapsed_ms < RATE_WINDOW_MS:
		return
	var total: int = NetManager.get_sent_bytes_total()
	# Al cambiar de sesion el total vuelve a cero: esa ventana no cuenta.
	var sent: int = maxi(0, total - _rate_start_bytes)
	_upload_kbps = sent * 8.0 / elapsed_ms
	_rate_start_ms = local_ms
	_rate_start_bytes = total
