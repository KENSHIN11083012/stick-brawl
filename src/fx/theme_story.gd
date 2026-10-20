class_name ThemeStory
extends Node2D
## El viaje de la corona en el fondo de cada tema (docs/LORE.md, "El viaje de la corona"): un dibujo tenue y
## lejano, sin texto, de lo que paso alli. Va en la capa del fondo (Backdrop), pegado a la pantalla y escalado
## a su alto, por encima de la vineta y por detras del mundo. No choca ni se mueve con la camara.
##
##   Bosque     el hoyo que dejo la corona al caer del cielo, con ella encima
##   Desierto   huellas que se pierden en un monton de cajas derrumbadas
##   Oeste      un cartel de "se busca" con el dibujo de la corona (sin letras)
##   Fabrica    una cinta con coronas falsas
##   Laser      un pedestal vacio entre dos laseres
##   Invierno   un bloque de hielo con el hueco de la corona
##   Lava       una corona derretida
##   Halloween  fantasmas de antiguos duenos, con corona
##   Castillo   el trono vacio
##   Jefes      las siluetas de los cuatro guardianes del trono
##   Clasico    nada (los niveles de siempre no son parte del viaje)
##
## Todo se dibuja en un lienzo de REFERENCE (1920 x 1080) que se escala al alto de la pantalla y se centra.

## Lienzo de referencia y donde va el centro del dibujo en el (arriba, para no tapar donde se juega).
const REFERENCE: Vector2 = Vector2(1920.0, 1080.0)
const ANCHOR: Vector2 = Vector2(960.0, 270.0)
## Lo poco que se ve: el dibujo es fondo. La mezcla va en espacio lineal (HDR 2D), asi que una opacidad baja
## ya se nota mucho mas de lo que dice el numero; con mas, se confunde con las plataformas.
const ALPHA: float = 0.035
const INK: Color = Color(0.78, 0.8, 0.88)
const FILL_SHARE: float = 0.5
const CROWN_INK: Color = Color(1.0, 0.82, 0.3)

var _theme: int = LevelTheme.Id.CLASSIC
var _screen: Vector2 = Vector2.ZERO


func _process(_delta: float) -> void:
	var screen: Vector2 = get_viewport_rect().size
	if screen != _screen:
		_screen = screen
		_place()


## Tema cuyo momento del viaje se dibuja (LevelTheme.Id); con el clasico, nada.
func set_theme(theme: int) -> void:
	_theme = theme
	queue_redraw()


func get_theme() -> int:
	return _theme


## Verdadero si con ese tema se dibuja algo.
static func has_story(theme: int) -> bool:
	return LevelTheme.is_valid(theme) and theme != LevelTheme.Id.CLASSIC


func _place() -> void:
	var factor: float = _screen.y / REFERENCE.y
	scale = Vector2.ONE * factor
	position = Vector2((_screen.x - REFERENCE.x * factor) * 0.5, 0.0)


func _draw() -> void:
	if not has_story(_theme):
		return
	var ink: Color = Color(INK, ALPHA)
	# Lo relleno pesa mucho mas que un contorno: va con menos.
	var fill: Color = Color(INK, ALPHA * FILL_SHARE)
	var gold: Color = Color(CROWN_INK, ALPHA * 1.4)
	draw_set_transform(ANCHOR, 0.0, Vector2.ONE)
	match LevelTheme.get_key(_theme):
		&"woods":
			draw_arc(Vector2(0.0, 40.0), 90.0, PI * 1.05, TAU * 0.98, 24, ink, 8.0)
			_crown(Vector2(0.0, 22.0), 70.0, gold)
		&"desert":
			for step: int in 6:
				var foot: Vector2 = Vector2(
					-330.0 + step * 70.0,
					70.0 + (12.0 if step % 2 == 0 else -12.0),
				)
				draw_circle(foot, 9.0, ink)
			for box: Rect2 in [
				Rect2(40.0, 10.0, 80.0, 80.0),
				Rect2(130.0, 10.0, 80.0, 80.0),
				Rect2(85.0, -70.0, 80.0, 80.0),
			]:
				draw_rect(box, ink, false, 6.0)
			_crown(Vector2(212.0, -6.0), 34.0, gold)
		&"western":
			draw_rect(Rect2(-90.0, -120.0, 180.0, 230.0), ink, false, 7.0)
			draw_circle(Vector2(0.0, -132.0), 7.0, ink)
			_crown(Vector2(0.0, 10.0), 110.0, gold)
			for line: int in 3:
				draw_line(
					Vector2(-60.0, 50.0 + line * 18.0),
					Vector2(60.0, 50.0 + line * 18.0),
					ink,
					5.0,
				)
		&"factory":
			draw_line(Vector2(-320.0, 60.0), Vector2(320.0, 60.0), ink, 8.0)
			for wheel: int in 5:
				draw_arc(Vector2(-280.0 + wheel * 140.0, 82.0), 18.0, 0.0, TAU, 12, ink, 5.0)
			for copy: int in 3:
				_crown(Vector2(-180.0 + copy * 180.0, 54.0), 60.0, gold)
		&"laser":
			draw_rect(Rect2(-50.0, -10.0, 100.0, 110.0), ink, false, 7.0)
			draw_line(Vector2(-60.0, -10.0), Vector2(60.0, -10.0), ink, 7.0)
			for side: float in [-1.0, 1.0]:
				draw_line(
					Vector2(side * 200.0, -160.0),
					Vector2(side * 120.0, 100.0),
					Color(1.0, 0.3, 0.3, ALPHA),
					5.0,
				)
		&"winter":
			draw_rect(Rect2(-110.0, -90.0, 220.0, 180.0), Color(0.7, 0.88, 1.0, ALPHA * 0.8))
			var hollow: PackedVector2Array = Crown.make_points(Vector2(90.0, 56.0))
			for index: int in hollow.size():
				hollow[index] += Vector2(0.0, 30.0)
			hollow.append(hollow[0])
			draw_polyline(hollow, ink, 5.0)
		&"lava":
			draw_arc(
				Vector2(0.0, 140.0),
				260.0,
				PI * 1.25,
				PI * 1.75,
				24,
				Color(1.0, 0.45, 0.2, ALPHA),
				10.0,
			)
			var melted: PackedVector2Array = Crown.make_points(Vector2(100.0, 60.0))
			for index: int in melted.size():
				melted[index] = Vector2(
					melted[index].x,
					melted[index].y * 0.45 + absf(melted[index].x) * 0.15,
				)
			draw_set_transform(ANCHOR + Vector2(0.0, 30.0), 0.12, Vector2.ONE)
			draw_colored_polygon(melted, gold)
		&"halloween":
			for ghost: int in 2:
				var at: Vector2 = Vector2(-120.0 + ghost * 240.0, 0.0)
				draw_circle(at + Vector2(0.0, -60.0), 26.0, fill)
				draw_rect(Rect2(at.x - 30.0, at.y - 40.0, 60.0, 110.0), fill)
				_crown(at + Vector2(0.0, -88.0), 40.0, gold)
		&"castle":
			draw_rect(Rect2(-70.0, -140.0, 140.0, 240.0), ink, false, 8.0)
			draw_rect(Rect2(-95.0, 40.0, 190.0, 30.0), ink, false, 8.0)
			draw_line(Vector2(-140.0, 120.0), Vector2(140.0, 120.0), ink, 8.0)
		&"boss":
			draw_circle(Vector2(-300.0, -40.0), 60.0, fill)
			draw_rect(Rect2(-360.0, 20.0, 120.0, 130.0), fill)
			draw_rect(Rect2(-130.0, -70.0, 60.0, 50.0), ink, false, 6.0)
			draw_rect(Rect2(-140.0, -20.0, 80.0, 130.0), ink, false, 6.0)
			draw_colored_polygon(
				PackedVector2Array(
					[Vector2(60.0, -40.0), Vector2(130.0, -40.0), Vector2(160.0, -10.0)]
				),
				fill,
			)
			draw_circle(Vector2(95.0, 0.0), 28.0, fill)
			draw_rect(Rect2(250.0, -110.0, 120.0, 220.0), ink, false, 8.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _crown(base: Vector2, width: float, color: Color) -> void:
	var points: PackedVector2Array = Crown.make_points(Vector2(width, width * Crown.ICON_ASPECT))
	for index: int in points.size():
		points[index] += base
	draw_colored_polygon(points, color)
