class_name WeaponView
extends Node2D
## Dibuja un arma con formas planas hechas por codigo, en un solo color claro y sin contorno (como
## el stickman: fino, plano, sobrio). El origen del dibujo es la empunadura y el arma apunta a +X
## con la empunadura hacia abajo. La usan igual el arma suelta (LooseWeapon) y el arma en la mano.
## Trabaja en coordenadas globales (top_level): quien la usa le dice donde esta con place().
##
## Para que un arma apunte a la izquierda sin quedar boca abajo se voltea en vertical (`flipped`):
## es solo dibujo, aqui no hay cuerpos.

## Por encima de la vista del stickman (0) y por debajo de su escudo (5).
const Z_INDEX: int = 3
## Linea de mira (sniper): fina y tenue, para que se vea sin hacer ruido.
const SIGHT_WIDTH: float = 1.0
const SIGHT_COLOR: Color = Color(1.0, 0.4, 0.35, 0.3)

var data: WeaponData = null

var _flipped: bool = false
var _sight_length: float = 0.0


static func create(weapon: WeaponData) -> WeaponView:
	var view: WeaponView = WeaponView.new()
	view.name = "View"
	view.data = weapon
	view.top_level = true
	view.z_index = Z_INDEX
	return view


## Coloca el arma: `grip` es donde queda la empunadura (mundo), `angle` hacia donde apunta (rad) y
## `flipped` si va volteada en vertical (apuntando hacia la izquierda con la empunadura abajo).
func place(grip: Vector2, angle: float, flipped: bool = false) -> void:
	position = grip
	rotation = angle
	if flipped != _flipped:
		_flipped = flipped
		scale = Vector2(1.0, -1.0 if flipped else 1.0)


func is_flipped() -> bool:
	return _flipped


## Lo largo de la linea de mira, en px desde la boca del canon (la pone quien sostiene el arma). Solo
## se dibuja si el arma tiene `laser_sight`; 0 la apaga.
func set_sight_length(length: float) -> void:
	var clamped: float = maxf(length, 0.0) if is_finite(length) else 0.0
	if is_equal_approx(clamped, _sight_length):
		return
	_sight_length = clamped
	queue_redraw()


func get_sight_length() -> float:
	return _sight_length


## Verdadero si ahora mismo se dibuja la linea de mira.
func is_sight_visible() -> bool:
	return data != null and data.laser_sight and _sight_length > 0.0


## Punto del mundo donde esta la boca del canon tal como esta colocada.
func get_muzzle_position() -> Vector2:
	return to_global(data.muzzle_offset) if data != null else global_position


## Los poligonos del dibujo de un arma, en sus coordenadas (empunadura en el origen, apuntando a +X).
static func build_polygons(look: WeaponData.Look) -> Array[PackedVector2Array]:
	var polygons: Array[PackedVector2Array] = []
	match look:
		WeaponData.Look.PISTOL:
			# Corredera y canon: un bloque largo y bajo.
			polygons.append(
				PackedVector2Array(
					[
						Vector2(-5.0, -11.0),
						Vector2(22.0, -11.0),
						Vector2(22.0, -4.5),
						Vector2(-5.0, -4.5),
					],
				),
			)
			# Empunadura: inclinada hacia atras.
			polygons.append(
				PackedVector2Array(
					[Vector2(-4.0, -5.0), Vector2(4.5, -5.0), Vector2(1.5, 7.0), Vector2(-6.0, 7.0)],
				),
			)
			# Guardamonte: un liston fino por delante de la empunadura.
			polygons.append(
				PackedVector2Array(
					[
						Vector2(4.0, -5.0),
						Vector2(10.5, -5.0),
						Vector2(10.5, -0.5),
						Vector2(3.0, -0.5),
						Vector2(3.3, -2.0),
						Vector2(9.0, -2.0),
						Vector2(9.0, -4.0),
						Vector2(4.0, -4.0),
					],
				),
			)
		WeaponData.Look.SWORD:
			# Hoja con punta, guarda y mango: simetrica, apunta a +X desde la mano.
			polygons.append(
				PackedVector2Array(
					[
						Vector2(4.0, -2.5),
						Vector2(44.0, -2.5),
						Vector2(50.0, 0.0),
						Vector2(44.0, 2.5),
						Vector2(4.0, 2.5),
					],
				),
			)
			polygons.append(
				PackedVector2Array(
					[Vector2(1.5, -7.0), Vector2(4.5, -7.0), Vector2(4.5, 7.0), Vector2(1.5, 7.0)],
				),
			)
			polygons.append(
				PackedVector2Array(
					[Vector2(-9.0, -2.0), Vector2(1.5, -2.0), Vector2(1.5, 2.0), Vector2(-9.0, 2.0)],
				),
			)
		WeaponData.Look.SPEAR:
			# Asta larga y fina, cogida por el tercio de atras, con la punta en rombo.
			polygons.append(
				PackedVector2Array(
					[
						Vector2(-30.0, -1.5),
						Vector2(84.0, -1.5),
						Vector2(84.0, 1.5),
						Vector2(-30.0, 1.5),
					],
				),
			)
			polygons.append(
				PackedVector2Array(
					[
						Vector2(80.0, 0.0),
						Vector2(86.0, -4.5),
						Vector2(98.0, 0.0),
						Vector2(86.0, 4.5),
					],
				),
			)
		WeaponData.Look.UZI:
			# Cuerpo corto y alto con el canon asomando, cargador largo bajo la empunadura.
			polygons.append(
				PackedVector2Array(
					[
						Vector2(-7.0, -13.0),
						Vector2(16.0, -13.0),
						Vector2(16.0, -3.0),
						Vector2(-7.0, -3.0),
					],
				),
			)
			polygons.append(
				PackedVector2Array(
					[
						Vector2(16.0, -10.0),
						Vector2(24.0, -10.0),
						Vector2(24.0, -6.0),
						Vector2(16.0, -6.0),
					],
				),
			)
			polygons.append(
				PackedVector2Array(
					[
						Vector2(-3.0, -3.0),
						Vector2(4.0, -3.0),
						Vector2(4.0, 12.0),
						Vector2(-3.0, 12.0),
					],
				),
			)
		WeaponData.Look.SHOTGUN:
			# Culata atras, caja y un canon largo y grueso.
			polygons.append(
				PackedVector2Array(
					[
						Vector2(-16.0, -9.0),
						Vector2(-2.0, -11.0),
						Vector2(-2.0, -3.0),
						Vector2(-14.0, 2.0),
					],
				),
			)
			polygons.append(
				PackedVector2Array(
					[
						Vector2(-2.0, -12.0),
						Vector2(14.0, -12.0),
						Vector2(14.0, -3.0),
						Vector2(-2.0, -3.0),
					],
				),
			)
			polygons.append(
				PackedVector2Array(
					[
						Vector2(14.0, -11.0),
						Vector2(46.0, -11.0),
						Vector2(46.0, -5.0),
						Vector2(14.0, -5.0),
					],
				),
			)
			polygons.append(
				PackedVector2Array(
					[Vector2(0.0, -3.0), Vector2(6.0, -3.0), Vector2(4.0, 6.0), Vector2(-2.0, 6.0)],
				),
			)
		WeaponData.Look.SNIPER:
			# Canon muy largo y fino, culata, y la mira encima.
			polygons.append(
				PackedVector2Array(
					[
						Vector2(-18.0, -8.0),
						Vector2(-4.0, -10.0),
						Vector2(-4.0, -3.0),
						Vector2(-16.0, 2.0),
					],
				),
			)
			polygons.append(
				PackedVector2Array(
					[
						Vector2(-4.0, -11.0),
						Vector2(16.0, -11.0),
						Vector2(16.0, -4.0),
						Vector2(-4.0, -4.0),
					],
				),
			)
			polygons.append(
				PackedVector2Array(
					[
						Vector2(16.0, -10.0),
						Vector2(58.0, -10.0),
						Vector2(58.0, -6.0),
						Vector2(16.0, -6.0),
					],
				),
			)
			polygons.append(
				PackedVector2Array(
					[
						Vector2(0.0, -16.0),
						Vector2(14.0, -16.0),
						Vector2(14.0, -11.0),
						Vector2(0.0, -11.0),
					],
				),
			)
			polygons.append(
				PackedVector2Array(
					[Vector2(0.0, -4.0), Vector2(6.0, -4.0), Vector2(4.0, 5.0), Vector2(-2.0, 5.0)],
				),
			)
		# --- Explosivas (6d) ---
		WeaponData.Look.ROCKET_LAUNCHER:
			# Un tubo largo al hombro, abierto por detras, con la boca ensanchada y una mira encima.
			polygons.append(_box(-24.0, -13.0, 40.0, -5.0))
			polygons.append(_box(40.0, -15.0, 46.0, -3.0))
			polygons.append(
				PackedVector2Array(
					[
						Vector2(-30.0, -15.0),
						Vector2(-24.0, -13.0),
						Vector2(-24.0, -5.0),
						Vector2(-30.0, -3.0),
					],
				),
			)
			polygons.append(_box(8.0, -17.0, 14.0, -13.0))
			polygons.append(
				PackedVector2Array(
					[Vector2(0.0, -5.0), Vector2(6.0, -5.0), Vector2(4.0, 6.0), Vector2(-2.0, 6.0)],
				),
			)
		WeaponData.Look.GRENADE_LAUNCHER:
			# Culata, caja, un canon corto y gordo y el tambor debajo.
			polygons.append(
				PackedVector2Array(
					[
						Vector2(-18.0, -9.0),
						Vector2(-4.0, -11.0),
						Vector2(-4.0, -3.0),
						Vector2(-16.0, 2.0),
					],
				),
			)
			polygons.append(_box(-4.0, -12.0, 10.0, -3.0))
			polygons.append(_box(10.0, -14.0, 36.0, -4.0))
			polygons.append(_box(9.0, -4.0, 21.0, 7.0))
			polygons.append(
				PackedVector2Array(
					[Vector2(0.0, -3.0), Vector2(6.0, -3.0), Vector2(4.0, 6.0), Vector2(-2.0, 6.0)],
				),
			)
		WeaponData.Look.THRUSTER:
			# Cuerpo corto con un deposito encima y la boca en embudo.
			polygons.append(_box(-6.0, -12.0, 18.0, -4.0))
			polygons.append(_box(-2.0, -17.0, 12.0, -12.0))
			polygons.append(
				PackedVector2Array(
					[
						Vector2(18.0, -11.0),
						Vector2(28.0, -14.0),
						Vector2(28.0, -2.0),
						Vector2(18.0, -5.0),
					],
				),
			)
			polygons.append(
				PackedVector2Array(
					[Vector2(-3.0, -4.0), Vector2(4.0, -4.0), Vector2(2.0, 7.0), Vector2(-5.0, 7.0)],
				),
			)
		_:
			# Las armas de fuego de la segunda tanda: sus formas estan en GunLooks.
			polygons = GunLooks.build_polygons(look)
	return polygons


## Un rectangulo de (left, top) a (right, bottom), como poligono.
static func _box(left: float, top: float, right: float, bottom: float) -> PackedVector2Array:
	return PackedVector2Array(
		[Vector2(left, top), Vector2(right, top), Vector2(right, bottom), Vector2(left, bottom)],
	)


func _draw() -> void:
	if data == null:
		return
	for polygon: PackedVector2Array in build_polygons(data.look):
		draw_colored_polygon(polygon, data.color)
	if is_sight_visible():
		# En coordenadas del arma: +X es hacia donde apunta, tambien con el dibujo volteado.
		draw_line(
			data.muzzle_offset,
			data.muzzle_offset + Vector2(_sight_length, 0.0),
			SIGHT_COLOR,
			SIGHT_WIDTH,
		)
