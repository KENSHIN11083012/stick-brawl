class_name GunLooks
extends RefCounted
## El dibujo de las armas de fuego de la segunda tanda (revolver, Desert Eagle, AK-47, M1, M16, escopeta
## militar, pistola dorada, minigun, laser y bouncer). Formas planas hechas por codigo, como las de
## WeaponView, en un solo color y distinguibles por la silueta. La empunadura es el origen y el arma
## apunta a +X con la empunadura hacia abajo. WeaponView.build_polygons las pide aqui.


## Los poligonos de ese dibujo, o una lista vacia si no es de esta tanda.
static func build_polygons(look: WeaponData.Look) -> Array[PackedVector2Array]:
	var polygons: Array[PackedVector2Array] = []
	match look:
		WeaponData.Look.REVOLVER:
			# Canon largo, tambor redondo, martillo atras y culata curva.
			polygons.append(
				PackedVector2Array(
					[
						Vector2(14.0, -11.0),
						Vector2(34.0, -11.0),
						Vector2(34.0, -7.0),
						Vector2(14.0, -7.0),
					],
				),
			)
			polygons.append(
				PackedVector2Array(
					[
						Vector2(1.0, -14.0),
						Vector2(11.0, -14.0),
						Vector2(13.0, -11.0),
						Vector2(13.0, -6.0),
						Vector2(11.0, -3.0),
						Vector2(1.0, -3.0),
						Vector2(-1.0, -6.0),
						Vector2(-1.0, -11.0),
					],
				),
			)
			polygons.append(
				PackedVector2Array(
					[
						Vector2(-7.0, -15.0),
						Vector2(-1.0, -13.0),
						Vector2(-1.0, -9.0),
						Vector2(-4.0, -9.0),
					],
				),
			)
			polygons.append(
				PackedVector2Array(
					[Vector2(-5.0, -5.0), Vector2(2.0, -5.0), Vector2(0.0, 9.0), Vector2(-8.0, 7.0)],
				),
			)
		WeaponData.Look.DEAGLE:
			# Corredera ancha y alta con miras, bloque bajo el canon y empunadura grande.
			polygons.append(
				PackedVector2Array(
					[
						Vector2(-6.0, -14.0),
						Vector2(30.0, -14.0),
						Vector2(32.0, -11.0),
						Vector2(32.0, -5.0),
						Vector2(-6.0, -5.0),
					],
				),
			)
			polygons.append(
				PackedVector2Array(
					[
						Vector2(14.0, -5.0),
						Vector2(30.0, -5.0),
						Vector2(30.0, -1.0),
						Vector2(14.0, -1.0),
					],
				),
			)
			polygons.append(
				PackedVector2Array(
					[
						Vector2(-5.0, -5.0),
						Vector2(5.0, -5.0),
						Vector2(2.0, 10.0),
						Vector2(-8.0, 10.0),
					],
				),
			)
			polygons.append(
				PackedVector2Array(
					[
						Vector2(-4.0, -17.0),
						Vector2(0.0, -17.0),
						Vector2(0.0, -14.0),
						Vector2(-4.0, -14.0),
					],
				),
			)
			polygons.append(
				PackedVector2Array(
					[
						Vector2(28.0, -17.0),
						Vector2(31.0, -17.0),
						Vector2(31.0, -14.0),
						Vector2(28.0, -14.0),
					],
				),
			)
		WeaponData.Look.AK47:
			# Cargador curvo, guardamano largo y culata inclinada.
			polygons.append(
				PackedVector2Array(
					[
						Vector2(-24.0, -10.0),
						Vector2(-6.0, -12.0),
						Vector2(-6.0, -4.0),
						Vector2(-22.0, -1.0),
					],
				),
			)
			polygons.append(
				PackedVector2Array(
					[
						Vector2(-6.0, -13.0),
						Vector2(16.0, -13.0),
						Vector2(16.0, -4.0),
						Vector2(-6.0, -4.0),
					],
				),
			)
			polygons.append(
				PackedVector2Array(
					[
						Vector2(16.0, -12.0),
						Vector2(34.0, -12.0),
						Vector2(34.0, -5.0),
						Vector2(16.0, -5.0),
					],
				),
			)
			polygons.append(
				PackedVector2Array(
					[
						Vector2(34.0, -10.0),
						Vector2(50.0, -10.0),
						Vector2(50.0, -7.0),
						Vector2(34.0, -7.0),
					],
				),
			)
			polygons.append(
				PackedVector2Array(
					[
						Vector2(46.0, -13.0),
						Vector2(49.0, -13.0),
						Vector2(49.0, -10.0),
						Vector2(46.0, -10.0),
					],
				),
			)
			polygons.append(
				PackedVector2Array(
					[
						Vector2(2.0, -4.0),
						Vector2(10.0, -4.0),
						Vector2(13.0, 4.0),
						Vector2(18.0, 12.0),
						Vector2(11.0, 13.0),
						Vector2(5.0, 5.0),
					],
				),
			)
			polygons.append(
				PackedVector2Array(
					[
						Vector2(-6.0, -4.0),
						Vector2(-1.0, -4.0),
						Vector2(-3.0, 7.0),
						Vector2(-8.0, 7.0),
					],
				),
			)
		WeaponData.Look.M1:
			# Fusil largo de madera: culata gruesa, sin cargador a la vista ni mira encima.
			polygons.append(
				PackedVector2Array(
					[
						Vector2(-22.0, -9.0),
						Vector2(-4.0, -11.0),
						Vector2(22.0, -7.0),
						Vector2(22.0, -3.0),
						Vector2(-4.0, -2.0),
						Vector2(-20.0, 3.0),
					],
				),
			)
			polygons.append(
				PackedVector2Array(
					[
						Vector2(22.0, -9.0),
						Vector2(56.0, -9.0),
						Vector2(56.0, -6.0),
						Vector2(22.0, -6.0),
					],
				),
			)
			polygons.append(
				PackedVector2Array(
					[
						Vector2(0.0, -14.0),
						Vector2(14.0, -14.0),
						Vector2(14.0, -10.0),
						Vector2(0.0, -10.0),
					],
				),
			)
			polygons.append(
				PackedVector2Array(
					[Vector2(-3.0, -3.0), Vector2(3.0, -3.0), Vector2(1.0, 7.0), Vector2(-5.0, 7.0)],
				),
			)
		WeaponData.Look.M16:
			# Asa de transporte encima, cargador recto y culata recta.
			polygons.append(
				PackedVector2Array(
					[
						Vector2(-22.0, -12.0),
						Vector2(-6.0, -12.0),
						Vector2(-6.0, -3.0),
						Vector2(-22.0, -6.0),
					],
				),
			)
			polygons.append(
				PackedVector2Array(
					[
						Vector2(-6.0, -13.0),
						Vector2(18.0, -13.0),
						Vector2(18.0, -4.0),
						Vector2(-6.0, -4.0),
					],
				),
			)
			polygons.append(
				PackedVector2Array(
					[
						Vector2(0.0, -19.0),
						Vector2(14.0, -19.0),
						Vector2(16.0, -13.0),
						Vector2(-2.0, -13.0),
					],
				),
			)
			polygons.append(
				PackedVector2Array(
					[
						Vector2(18.0, -11.0),
						Vector2(36.0, -11.0),
						Vector2(36.0, -5.0),
						Vector2(18.0, -5.0),
					],
				),
			)
			polygons.append(
				PackedVector2Array(
					[
						Vector2(36.0, -10.0),
						Vector2(46.0, -10.0),
						Vector2(46.0, -7.0),
						Vector2(36.0, -7.0),
					],
				),
			)
			polygons.append(
				PackedVector2Array(
					[Vector2(43.0, -14.0), Vector2(46.0, -10.0), Vector2(40.0, -10.0)],
				),
			)
			polygons.append(
				PackedVector2Array(
					[
						Vector2(4.0, -4.0),
						Vector2(11.0, -4.0),
						Vector2(11.0, 10.0),
						Vector2(4.0, 10.0),
					],
				),
			)
			polygons.append(
				PackedVector2Array(
					[
						Vector2(-6.0, -4.0),
						Vector2(-1.0, -4.0),
						Vector2(-3.0, 7.0),
						Vector2(-8.0, 7.0),
					],
				),
			)
		WeaponData.Look.MILITARY:
			# Cana larga con tubo de cartuchos debajo y la bomba de corredera.
			polygons.append(
				PackedVector2Array(
					[
						Vector2(-24.0, -10.0),
						Vector2(-4.0, -12.0),
						Vector2(-4.0, -3.0),
						Vector2(-22.0, 2.0),
					],
				),
			)
			polygons.append(
				PackedVector2Array(
					[
						Vector2(-4.0, -12.0),
						Vector2(14.0, -12.0),
						Vector2(14.0, -3.0),
						Vector2(-4.0, -3.0),
					],
				),
			)
			polygons.append(
				PackedVector2Array(
					[
						Vector2(14.0, -11.0),
						Vector2(54.0, -11.0),
						Vector2(54.0, -7.0),
						Vector2(14.0, -7.0),
					],
				),
			)
			polygons.append(
				PackedVector2Array(
					[
						Vector2(14.0, -6.0),
						Vector2(48.0, -6.0),
						Vector2(48.0, -3.0),
						Vector2(14.0, -3.0),
					],
				),
			)
			polygons.append(
				PackedVector2Array(
					[
						Vector2(22.0, -3.0),
						Vector2(36.0, -3.0),
						Vector2(36.0, 2.0),
						Vector2(22.0, 2.0),
					],
				),
			)
			polygons.append(
				PackedVector2Array(
					[Vector2(0.0, -3.0), Vector2(6.0, -3.0), Vector2(4.0, 6.0), Vector2(-2.0, 6.0)],
				),
			)
		WeaponData.Look.GOLD:
			# Corredera esbelta, culata curva con anilla y guardamonte de barra.
			polygons.append(
				PackedVector2Array(
					[
						Vector2(-4.0, -11.0),
						Vector2(24.0, -11.0),
						Vector2(26.0, -9.0),
						Vector2(26.0, -5.0),
						Vector2(-4.0, -5.0),
					],
				),
			)
			polygons.append(
				PackedVector2Array(
					[
						Vector2(-4.0, -5.0),
						Vector2(4.0, -5.0),
						Vector2(3.0, 3.0),
						Vector2(6.0, 10.0),
						Vector2(-4.0, 10.0),
						Vector2(-6.0, 3.0),
					],
				),
			)
			polygons.append(
				PackedVector2Array(
					[Vector2(-5.0, 10.0), Vector2(0.0, 13.0), Vector2(5.0, 10.0), Vector2(0.0, 7.0)],
				),
			)
			polygons.append(
				PackedVector2Array(
					[
						Vector2(5.0, -5.0),
						Vector2(12.0, -5.0),
						Vector2(12.0, -2.0),
						Vector2(5.0, -2.0),
					],
				),
			)
		WeaponData.Look.MINIGUN:
			# Tres canones en paralelo, abrazadera, caja de municion y asa encima.
			polygons.append(
				PackedVector2Array(
					[
						Vector2(-8.0, -14.0),
						Vector2(10.0, -14.0),
						Vector2(10.0, 2.0),
						Vector2(-8.0, 2.0),
					],
				),
			)
			polygons.append(
				PackedVector2Array(
					[
						Vector2(-12.0, 2.0),
						Vector2(10.0, 2.0),
						Vector2(10.0, 14.0),
						Vector2(-12.0, 14.0),
					],
				),
			)
			polygons.append(
				PackedVector2Array(
					[
						Vector2(10.0, -14.0),
						Vector2(44.0, -14.0),
						Vector2(44.0, -11.0),
						Vector2(10.0, -11.0),
					],
				),
			)
			polygons.append(
				PackedVector2Array(
					[
						Vector2(10.0, -9.0),
						Vector2(44.0, -9.0),
						Vector2(44.0, -6.0),
						Vector2(10.0, -6.0),
					],
				),
			)
			polygons.append(
				PackedVector2Array(
					[
						Vector2(10.0, -4.0),
						Vector2(44.0, -4.0),
						Vector2(44.0, -1.0),
						Vector2(10.0, -1.0),
					],
				),
			)
			polygons.append(
				PackedVector2Array(
					[
						Vector2(30.0, -15.0),
						Vector2(34.0, -15.0),
						Vector2(34.0, 0.0),
						Vector2(30.0, 0.0),
					],
				),
			)
			polygons.append(
				PackedVector2Array(
					[
						Vector2(-6.0, -14.0),
						Vector2(-4.0, -20.0),
						Vector2(8.0, -20.0),
						Vector2(10.0, -14.0),
					],
				),
			)
		WeaponData.Look.LASER:
			# Cuerpo afilado, aleta atras y un emisor de dos puas.
			polygons.append(
				PackedVector2Array(
					[
						Vector2(-8.0, -12.0),
						Vector2(10.0, -14.0),
						Vector2(26.0, -12.0),
						Vector2(26.0, -4.0),
						Vector2(10.0, -2.0),
						Vector2(-8.0, -4.0),
					],
				),
			)
			polygons.append(
				PackedVector2Array(
					[
						Vector2(26.0, -15.0),
						Vector2(40.0, -13.0),
						Vector2(40.0, -11.0),
						Vector2(26.0, -11.0),
					],
				),
			)
			polygons.append(
				PackedVector2Array(
					[
						Vector2(26.0, -5.0),
						Vector2(40.0, -5.0),
						Vector2(40.0, -3.0),
						Vector2(26.0, -1.0),
					],
				),
			)
			polygons.append(
				PackedVector2Array(
					[Vector2(-4.0, -3.0), Vector2(3.0, -3.0), Vector2(1.0, 8.0), Vector2(-6.0, 8.0)],
				),
			)
			polygons.append(
				PackedVector2Array(
					[Vector2(-10.0, -12.0), Vector2(-16.0, -19.0), Vector2(-6.0, -12.0)],
				),
			)
		WeaponData.Look.BOUNCER:
			# Canon en zigzag como un muelle y un deposito redondo bajo el cuerpo.
			polygons.append(
				PackedVector2Array(
					[
						Vector2(-8.0, -12.0),
						Vector2(14.0, -12.0),
						Vector2(14.0, -4.0),
						Vector2(-8.0, -4.0),
					],
				),
			)
			polygons.append(
				PackedVector2Array(
					[
						Vector2(14.0, -12.0),
						Vector2(22.0, -8.0),
						Vector2(30.0, -12.0),
						Vector2(38.0, -8.0),
						Vector2(46.0, -12.0),
						Vector2(46.0, -9.0),
						Vector2(38.0, -5.0),
						Vector2(30.0, -9.0),
						Vector2(22.0, -5.0),
						Vector2(14.0, -9.0),
					],
				),
			)
			polygons.append(
				PackedVector2Array(
					[
						Vector2(11.0, 4.0),
						Vector2(9.0, 9.0),
						Vector2(4.0, 11.0),
						Vector2(-1.0, 9.0),
						Vector2(-3.0, 4.0),
						Vector2(-1.0, -1.0),
						Vector2(4.0, -3.0),
						Vector2(9.0, -1.0),
					],
				),
			)
			polygons.append(
				PackedVector2Array(
					[
						Vector2(-8.0, -4.0),
						Vector2(-3.0, -4.0),
						Vector2(-5.0, 5.0),
						Vector2(-11.0, 5.0),
					],
				),
			)
	return polygons
