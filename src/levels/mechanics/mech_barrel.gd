class_name MechBarrel
extends MechProp
## Barril explosivo (Oeste): un bloque solido que, al recibir un golpe, una bala o una explosion, se
## enciende (parpadea) y explota `fuse_ms` despues con una explosion como la de un cohete: dano segun
## la distancia y empuje a todos los que alcanza, y enciende a los barriles cercanos (en cadena,
## `chain_fuse_ms`), empuja las cajas fisicas y rompe lo que se rompe con explosiones. Se coloca con
## un HazardAnchor de tipo BARREL (su rectangulo es el barril) y su `params` es un MechKeg.
##
## Lo decide el host (PropAuthority): al encenderlo difunde a que hora de red explota (evento
## PROP_STATE con aguante 0 y esa hora). Cada proceso lo hace explotar a esa hora con su reloj (deja
## de ser solido, se ve y se oye); el host, ademas, abre los golpes. Si mientras parpadea le llega
## otra explosion, el host puede adelantar la hora (otro PROP_STATE). Un barril que exploto no vuelve
## hasta la ronda siguiente.

const COLOR_BODY: Color = Color(0.7, 0.17, 0.12)
const COLOR_BAND: Color = Color(0.32, 0.1, 0.08)
const COLOR_TOP: Color = Color(0.85, 0.3, 0.2)
const COLOR_FLASH: Color = Color(1.0, 0.86, 0.35)
const COLOR_BLAST: Color = Color(1.0, 0.62, 0.22)
const COLOR_SCORCH: Color = Color(0.08, 0.06, 0.05, 0.75)
const BAND_HEIGHT: float = 6.0
const TOP_HEIGHT: float = 6.0
## Parpadeo mientras esta encendido: de un destello cada FLASH_SLOW_MS a uno cada FLASH_FAST_MS.
const FLASH_SLOW_MS: float = 260.0
const FLASH_FAST_MS: float = 70.0
## Lo que dura el dibujo de la explosion (ms).
const BLAST_SHOW_MS: int = 420
const SCORCH_HEIGHT: float = 8.0
const NO_TIME: int = -1

var keg: MechKeg = MechKeg.new()

var _exploded: bool = false
var _exploded_at_ms: int = NO_TIME


func configure(params: Resource) -> void:
	if params is MechKeg:
		keg = params as MechKeg


func _ready() -> void:
	super._ready()
	make_solid_body()
	set_process(false)


func _process(_delta: float) -> void:
	if _exploded and NetManager.now_ms() - _exploded_at_ms > BLAST_SHOW_MS:
		set_process(false)
	queue_redraw()


## Encendido: parpadea y va a explotar (o ya exploto).
func is_lit() -> bool:
	return is_part_broken(0)


func is_exploded() -> bool:
	return _exploded


## Hora de red a la que explota (o exploto); NO_TIME si no esta encendido.
func get_explode_ms() -> int:
	return last_change_ms if is_lit() else NO_TIME


## Llamar en cada tick de fisica con la hora de red: si ya es la hora, explota (deja de ser solido y
## empieza su dibujo) y devuelve verdadero (solo en ese tick).
func step_clock(now_ms: int) -> bool:
	if _exploded or not is_lit() or now_ms < last_change_ms:
		return false
	_exploded = true
	# El dibujo cuenta desde ahora con el reloj de este proceso.
	_exploded_at_ms = mini(now_ms, NetManager.now_ms())
	set_solid(false)
	set_process(true)
	queue_redraw()
	return true


## Centro de su explosion.
func get_blast_center() -> Vector2:
	return zone.get_center()


func get_strike_loss(_part: int, _attack: AttackData) -> int:
	return 1


func get_bullet_loss(_part: int, _damage: float) -> int:
	return 1


func get_blast_loss(_part: int, _factor: float, _damage: float) -> int:
	return 1


func on_state_changed(_part: int, _previous: int) -> void:
	if is_lit() and not _exploded:
		set_process(true)


## "intact", "lit@hora" o "exploded@hora" (hora de red): lo que debe salir igual en todos.
func describe_at(_elapsed_ms: int) -> String:
	if _exploded:
		return "exploded@%d" % last_change_ms
	if is_lit():
		return "lit@%d" % last_change_ms
	return "intact"


func draw_trap(rect: Rect2) -> void:
	var now_ms: int = NetManager.now_ms()
	if _exploded:
		draw_rect(
			Rect2(
				rect.position.x - 6.0,
				rect.end.y - SCORCH_HEIGHT,
				rect.size.x + 12.0,
				SCORCH_HEIGHT,
			),
			COLOR_SCORCH,
		)
		var age: float = maxf(float(now_ms - _exploded_at_ms) / BLAST_SHOW_MS, 0.0)
		if age < 1.0:
			var radius: float = lerpf(rect.size.x * 0.5, keg.blast_radius, sqrt(age))
			var center: Vector2 = rect.get_center()
			if age < 0.3:
				draw_circle(center, radius * 0.8, Color(COLOR_FLASH, 0.55 * (1.0 - age / 0.3)))
			draw_arc(center, radius, 0.0, TAU, 48, Color(COLOR_BLAST, 1.0 - age), 6.0)
		return
	var fill: Color = COLOR_BODY
	if is_lit():
		var left: float = clampf(float(last_change_ms - now_ms) / maxf(keg.fuse_ms, 1.0), 0.0, 1.0)
		var period: float = lerpf(FLASH_FAST_MS, FLASH_SLOW_MS, left)
		if fmod(float(now_ms), period) < period * 0.5:
			fill = COLOR_FLASH
	draw_rect(rect, fill)
	draw_rect(Rect2(rect.position, Vector2(rect.size.x, TOP_HEIGHT)), COLOR_TOP)
	for at: float in [0.3, 0.7]:
		draw_rect(
			Rect2(
				rect.position.x,
				rect.position.y + rect.size.y * at - BAND_HEIGHT * 0.5,
				rect.size.x,
				BAND_HEIGHT,
			),
			COLOR_BAND,
		)
