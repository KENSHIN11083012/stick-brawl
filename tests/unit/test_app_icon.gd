extends GutTest
## Icono de la aplicacion: project.godot lo declara, el PNG existe y es el que dibuja IconMaker, y el
## dibujo es determinista y se parece a lo que dice docs/ESTILO.md (azulejo azul marino, figura roja).

const ICON_PATH: String = "res://icon.png"
const SIZE: int = 256
const HALF: int = 128
## Diferencia media por canal (0-1) con la que el PNG versionado y el dibujo actual cuentan como iguales.
const MAX_MEAN_DIFF: float = 0.004

var _icon: Image = null


func before_all() -> void:
	_icon = Image.load_from_file(ProjectSettings.globalize_path(ICON_PATH))


func test_project_declares_the_icon() -> void:
	var declared: String = ProjectSettings.get_setting("application/config/icon", "")
	assert_eq(declared, ICON_PATH)
	assert_true(FileAccess.file_exists(ICON_PATH), "existe el PNG")


func test_png_is_a_square_with_rounded_transparent_corners() -> void:
	assert_not_null(_icon, "el PNG se lee")
	assert_eq(_icon.get_width(), SIZE)
	assert_eq(_icon.get_height(), SIZE)
	assert_eq(_icon.get_pixel(0, 0).a, 0.0, "esquina arriba izquierda transparente")
	assert_eq(_icon.get_pixel(SIZE - 1, SIZE - 1).a, 0.0, "esquina abajo derecha transparente")
	assert_eq(_icon.get_pixel(HALF, 20).a, 1.0, "el borde de arriba, opaco")
	assert_eq(_icon.get_pixel(HALF, HALF).a, 1.0, "el centro, opaco")


func test_icon_follows_the_game_look() -> void:
	# Fondo: azul marino oscuro (mas azul que rojo, y oscuro). Figura: el rojo del jugador.
	var background: Color = _icon.get_pixel(24, 120)
	assert_gt(background.b, background.r, "fondo azulado")
	assert_lt(background.get_luminance(), 0.2, "fondo oscuro")
	var torso: Color = _icon.get_pixel(112, 126)
	assert_gt(torso.r, 0.9, "la figura es roja y viva")
	assert_gt(torso.r, torso.g * 2.0)
	assert_gt(torso.r, torso.b * 2.0)
	var crown: Color = _icon.get_pixel(125, 42)
	assert_gt(crown.r, 0.8, "la corona es dorada")
	assert_gt(crown.g, 0.55)
	assert_lt(crown.b, 0.4)


func test_png_is_what_the_generator_draws() -> void:
	var drawn: Image = IconMaker.make(SIZE)
	assert_eq(drawn.get_width(), SIZE)
	var sum: float = 0.0
	for y: int in SIZE:
		for x: int in SIZE:
			var a: Color = drawn.get_pixel(x, y)
			var b: Color = _icon.get_pixel(x, y)
			sum += absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) + absf(a.a - b.a)
	var mean: float = sum / float(SIZE * SIZE * 4)
	assert_lt(mean, MAX_MEAN_DIFF, "el PNG versionado no es lo que dibuja IconMaker (%.5f)" % mean)


func test_drawing_is_deterministic_and_scales() -> void:
	var first: Image = IconMaker.make(64)
	var second: Image = IconMaker.make(64)
	assert_eq(first.get_data(), second.get_data(), "dos dibujos, los mismos bytes")
	assert_eq(first.get_width(), 64)
	assert_eq(first.get_height(), 64)
	assert_eq(first.get_pixel(0, 0).a, 0.0)
	assert_eq(first.get_pixel(32, 32).a, 1.0)
