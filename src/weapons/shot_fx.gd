class_name ShotFx
extends Node2D
## Lo que se ve de un disparo: el trazo de la bala (una linea fina y clara que se apaga en
## TRACER_SECONDS) y un fogonazo pequeno en la boca del canon. Un solo nodo para todos los disparos
## (hijo de WeaponAuthority): no se crea ni se libera nada por disparo, y no cuelga de World.
## Solo adorno: es local, no viaja por la red y no toca la fisica.
##
## Sobrio a proposito (docs/ESTILO.md): un trazo de 2 px, sin estela ni particulas propias. Las
## chispas del impacto las pone quien dispara con FxRig.spawn_burst.

const TRACER_SECONDS: float = 0.08
const TRACER_WIDTH: float = 2.0
const FLASH_SECONDS: float = 0.05
const FLASH_LENGTH: float = 13.0
const FLASH_WIDTH: float = 4.5
## Un disparo que no llega a ningun sitio no se dibuja hasta el final de su alcance.
const MAX_DRAWN_LENGTH: float = 2600.0
## Por encima de los jugadores y de las armas.
const Z_INDEX: int = 6
## Blanco calido, por encima de 1.0 para que el glow lo recoja.
const COLOR_TRACER: Color = Color(1.35, 1.3, 1.1)
const COLOR_FLASH: Color = Color(1.6, 1.5, 1.2)
const MAX_SHOTS: int = 48

## Trazos y fogonazos pedidos desde que existe el nodo (para las pruebas).
var tracers_shown: int = 0
var flashes_shown: int = 0

var _shots: Array[Shot] = []


static func create() -> ShotFx:
	var fx: ShotFx = ShotFx.new()
	fx.name = "ShotFx"
	fx.z_index = Z_INDEX
	fx.set_process(false)
	return fx


## Muestra un disparo de `from` a `to`. `with_flash`: con fogonazo en `from` (la boca del canon);
## una bala devuelta por un escudo no lo lleva.
func show_shot(from: Vector2, to: Vector2, with_flash: bool = true) -> void:
	var shot: Shot = Shot.new()
	shot.from = from
	shot.to = from + (to - from).limit_length(MAX_DRAWN_LENGTH)
	shot.flash = with_flash
	_shots.append(shot)
	if _shots.size() > MAX_SHOTS:
		_shots.remove_at(0)
	tracers_shown += 1
	if with_flash:
		flashes_shown += 1
	set_process(true)
	queue_redraw()


## Trazos que aun se ven.
func get_live_count() -> int:
	return _shots.size()


func clear() -> void:
	_shots.clear()
	set_process(false)
	queue_redraw()


func _process(delta: float) -> void:
	for index: int in range(_shots.size() - 1, -1, -1):
		_shots[index].age += delta
		if _shots[index].age >= TRACER_SECONDS:
			_shots.remove_at(index)
	if _shots.is_empty():
		set_process(false)
	queue_redraw()


func _draw() -> void:
	for shot: Shot in _shots:
		var left: float = 1.0 - shot.age / TRACER_SECONDS
		var color: Color = COLOR_TRACER
		color.a = clampf(left, 0.0, 1.0)
		draw_line(shot.from, shot.to, color, TRACER_WIDTH, true)
		if shot.flash and shot.age < FLASH_SECONDS:
			_draw_flash(shot)


## Fogonazo: un rombo corto y estrecho que sale de la boca del canon hacia donde va la bala.
func _draw_flash(shot: Shot) -> void:
	var along: Vector2 = (shot.to - shot.from).normalized()
	if along == Vector2.ZERO:
		return
	var side: Vector2 = along.orthogonal()
	var color: Color = COLOR_FLASH
	color.a = 1.0 - shot.age / FLASH_SECONDS
	draw_colored_polygon(
		PackedVector2Array(
			[
				shot.from - along * 2.0,
				shot.from + along * FLASH_LENGTH * 0.4 + side * FLASH_WIDTH,
				shot.from + along * FLASH_LENGTH,
				shot.from + along * FLASH_LENGTH * 0.4 - side * FLASH_WIDTH,
			],
		),
		color,
	)


class Shot:
	extends RefCounted

	var from: Vector2 = Vector2.ZERO
	var to: Vector2 = Vector2.ZERO
	var flash: bool = true
	var age: float = 0.0
