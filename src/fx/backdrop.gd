class_name Backdrop
extends CanvasLayer
## Fondo del nivel: la vineta de BackdropDesign, pegada a la pantalla y estirada a su tamano. Va en
## su propia capa, por detras del mundo, y no cuelga de World: el mundo no se mueve nunca. No sigue
## a la camara (es un fondo plano); solo se recoloca si cambia el tamano de la pantalla.
##
## Solo se ve con un nivel cargado por LevelLoader (FxRig llama a show_design); sin nivel, nada.
## Encima de la vineta van el paisaje del tema, si lo tiene (ThemeScenery: el Bosque, la Fabrica...), y el
## momento del viaje de la corona del tema del nivel (ThemeStory, docs/LORE.md).

const LAYER_INDEX: int = -10

var _design: BackdropDesign = null
var _vignette: Mesh2D = null
var _scenery: ThemeScenery = null
var _story: ThemeStory = null
var _screen: Vector2 = Vector2.ZERO


## Una malla de BackdropDesign.Layer, dibujada de una vez.
class Mesh2D:
	extends Node2D

	var data: BackdropDesign.Layer = null


	func _draw() -> void:
		if data == null or data.indices.is_empty():
			return
		RenderingServer.canvas_item_add_triangle_array(
			get_canvas_item(),
			data.indices,
			data.points,
			data.colors,
		)


func _init() -> void:
	name = "Backdrop"
	layer = LAYER_INDEX
	follow_viewport_enabled = false
	visible = false
	_vignette = Mesh2D.new()
	_vignette.name = "Vignette"
	add_child(_vignette)
	_scenery = ThemeScenery.new()
	_scenery.name = "Scenery"
	add_child(_scenery)
	_story = ThemeStory.new()
	_story.name = "ThemeStory"
	add_child(_story)


func _process(_delta: float) -> void:
	if _design != null:
		_place()


## Muestra el fondo `design`.
func show_design(design: BackdropDesign) -> void:
	_design = design
	_vignette.data = design.vignette
	_vignette.queue_redraw()
	var theme: int = LevelTheme.get_of_level(design.level_id)
	_scenery.set_theme(theme)
	_story.set_theme(theme)
	visible = true
	_screen = Vector2.ZERO
	if is_inside_tree():
		_place()


## Quita el fondo (no hay nivel).
func clear() -> void:
	_design = null
	_vignette.data = null
	_scenery.set_theme(LevelTheme.Id.CLASSIC)
	_story.set_theme(LevelTheme.Id.CLASSIC)
	visible = false


func get_design() -> BackdropDesign:
	return _design


## El paisaje del tema del nivel (pruebas).
func get_scenery() -> ThemeScenery:
	return _scenery


## El dibujo del viaje de la corona (pruebas).
func get_story() -> ThemeStory:
	return _story


## Tamano de pantalla al que esta estirada la vineta (para pruebas).
func get_vignette_extent() -> Vector2:
	return _vignette.scale * 2.0


## Estira la vineta a la pantalla: va en coordenadas normalizadas, donde 1 es el borde.
func _place() -> void:
	var screen: Vector2 = get_viewport().get_visible_rect().size
	if screen == _screen:
		return
	_screen = screen
	_vignette.position = screen * 0.5
	_vignette.scale = screen * 0.5
