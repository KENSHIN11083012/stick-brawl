class_name ProjectileFx
extends Node2D
## Lo que se ve de los proyectiles y de sus explosiones. Un solo nodo para todos (hijo de
## ProjectileAuthority): quien lleva la cuenta le dice en cada frame donde esta cada proyectil y
## cuando explota algo. Solo adorno: es local, no viaja por la red y no toca la fisica.
##
## Sobrio a proposito (docs/ESTILO.md): formas planas pequenas, sin estela. Una explosion es un
## destello breve (un disco claro que se apaga en FLASH_SECONDS y un anillo fino que llega hasta
## el radio que hace dano), sin particulas.

const FLASH_SECONDS: float = 0.18
## El disco del destello, como parte del radio de la explosion: de lo que mide al nacer a lo que
## mide al apagarse.
const FLASH_START: float = 0.22
const FLASH_END: float = 0.42
## Lo opaco que nace el disco (se apaga hasta 0).
const FLASH_ALPHA: float = 0.85
const RING_WIDTH: float = 3.0
## Por encima de los jugadores y de las armas.
const Z_INDEX: int = 6
## Blanco calido, por encima de 1.0 para que el glow lo recoja (como el fogonazo de un disparo).
const COLOR_FLASH: Color = Color(1.4, 1.28, 1.0)
const COLOR_RING: Color = Color(1.25, 1.05, 0.75)
const COLOR_FLAME: Color = Color(1.5, 1.1, 0.5)
const MAX_FLASHES: int = 24

## Destellos pedidos desde que existe el nodo (para las pruebas).
var flashes_shown: int = 0

var _sprites: Array[Sprite] = []
var _flashes: Array[Flash] = []


static func create() -> ProjectileFx:
	var fx: ProjectileFx = ProjectileFx.new()
	fx.name = "ProjectileFx"
	fx.z_index = Z_INDEX
	return fx


## Los proyectiles que hay que dibujar en este frame (sustituyen a los del frame anterior).
func set_sprites(sprites: Array[Sprite]) -> void:
	if sprites.is_empty() and _sprites.is_empty():
		return
	_sprites = sprites
	queue_redraw()


## Una explosion con el centro en `center` que llega hasta `radius` px.
func show_explosion(center: Vector2, radius: float) -> void:
	var flash: Flash = Flash.new()
	flash.center = center
	flash.radius = radius
	_flashes.append(flash)
	if _flashes.size() > MAX_FLASHES:
		_flashes.remove_at(0)
	flashes_shown += 1
	queue_redraw()


## Proyectiles que se estan dibujando y destellos que aun se ven.
func get_sprite_count() -> int:
	return _sprites.size()


func get_flash_count() -> int:
	return _flashes.size()


func clear() -> void:
	_sprites.clear()
	_flashes.clear()
	queue_redraw()


func _process(delta: float) -> void:
	if _flashes.is_empty():
		return
	for index: int in range(_flashes.size() - 1, -1, -1):
		_flashes[index].age += delta
		if _flashes[index].age >= FLASH_SECONDS:
			_flashes.remove_at(index)
	queue_redraw()


func _draw() -> void:
	for sprite: Sprite in _sprites:
		_draw_sprite(sprite)
	for flash: Flash in _flashes:
		var progress: float = clampf(flash.age / FLASH_SECONDS, 0.0, 1.0)
		var left: float = 1.0 - progress
		var disc: Color = COLOR_FLASH
		disc.a = FLASH_ALPHA * left * left
		draw_circle(flash.center, flash.radius * lerpf(FLASH_START, FLASH_END, progress), disc)
		var ring: Color = COLOR_RING
		ring.a = left * 0.8
		draw_arc(
			flash.center,
			flash.radius * (0.5 + 0.5 * sqrt(progress)),
			0.0,
			TAU,
			48,
			ring,
			RING_WIDTH,
			true,
		)


func _draw_sprite(sprite: Sprite) -> void:
	var along: Vector2 = sprite.direction
	if along.length_squared() < 0.0001:
		along = Vector2.RIGHT
	var side: Vector2 = along.orthogonal()
	var at: Vector2 = sprite.position
	var size: float = sprite.radius
	match sprite.look:
		ProjectileData.Look.GRENADE:
			draw_circle(at, size, sprite.color)
			draw_circle(at, size * 0.4, sprite.color.darkened(0.45))
		ProjectileData.Look.THRUSTER:
			# Un dardo corto con la llama por detras (siempre encendida: es lo que empuja).
			draw_colored_polygon(
				PackedVector2Array(
					[
						at + along * size * 1.8,
						at - along * size * 1.2 + side * size * 0.8,
						at - along * size * 1.2 - side * size * 0.8,
					],
				),
				sprite.color,
			)
			_draw_flame(at - along * size * 1.2, -along, size)
		_:
			# Cohete: cuerpo alargado con la punta hacia donde va, y la llama por detras.
			draw_colored_polygon(
				PackedVector2Array(
					[
						at + along * size * 2.4,
						at + along * size * 1.2 + side * size * 0.75,
						at - along * size * 1.6 + side * size * 0.75,
						at - along * size * 1.6 - side * size * 0.75,
						at + along * size * 1.2 - side * size * 0.75,
					],
				),
				sprite.color,
			)
			_draw_flame(at - along * size * 1.6, -along, size)


func _draw_flame(from: Vector2, back: Vector2, size: float) -> void:
	var side: Vector2 = back.orthogonal()
	draw_colored_polygon(
		PackedVector2Array(
			[from + side * size * 0.55, from + back * size * 1.8, from - side * size * 0.55],
		),
		COLOR_FLAME,
	)


## Un proyectil que hay que dibujar.
class Sprite:
	extends RefCounted

	var position: Vector2 = Vector2.ZERO
	## Hacia donde mira (unitaria).
	var direction: Vector2 = Vector2.RIGHT
	var look: int = ProjectileData.Look.ROCKET
	var radius: float = 5.0
	var color: Color = Color.WHITE


class Flash:
	extends RefCounted

	var center: Vector2 = Vector2.ZERO
	var radius: float = 0.0
	var age: float = 0.0
