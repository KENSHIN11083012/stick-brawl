extends GutTest
## El viaje de la corona en los fondos (sub-fase L4, docs/LORE.md): cada tema del viaje tiene su dibujo y el
## clasico ninguno; el fondo (Backdrop) pone el del tema del nivel y lo quita sin nivel; y cada dibujo se pinta
## sin errores, escalado al alto de la pantalla.

var _backdrop: Backdrop = null


func before_each() -> void:
	_backdrop = Backdrop.new()
	add_child_autofree(_backdrop)


func test_every_theme_of_the_journey_has_its_moment() -> void:
	assert_false(
		ThemeStory.has_story(LevelTheme.Id.CLASSIC),
		"los niveles de siempre no son del viaje",
	)
	assert_false(ThemeStory.has_story(LevelTheme.NONE))
	for theme: int in range(1, LevelTheme.COUNT):
		assert_true(ThemeStory.has_story(theme), LevelTheme.get_key(theme))


func test_the_backdrop_shows_the_theme_of_the_level() -> void:
	var story: ThemeStory = _backdrop.get_story()
	for theme: int in range(1, LevelTheme.COUNT):
		var level_id: int = LevelTheme.FIRST_ID[theme]
		_backdrop.show_design(BackdropDesign.build(level_id))
		assert_eq(story.get_theme(), theme, "nivel %d" % level_id)
	_backdrop.show_design(BackdropDesign.build(0))
	assert_eq(story.get_theme(), LevelTheme.Id.CLASSIC, "un clasico, sin dibujo")
	_backdrop.show_design(BackdropDesign.build(LevelTheme.FIRST_ID[LevelTheme.Id.CASTLE]))
	_backdrop.clear()
	assert_eq(story.get_theme(), LevelTheme.Id.CLASSIC, "sin nivel, nada")


func test_each_moment_draws_and_fits_the_screen_height() -> void:
	# El fondo solo se ve con un nivel: con uno puesto, se fuerza cada tema y se deja pintar.
	_backdrop.show_design(BackdropDesign.build(LevelTheme.FIRST_ID[LevelTheme.Id.WOODS]))
	var story: ThemeStory = _backdrop.get_story()
	for theme: int in LevelTheme.COUNT:
		story.set_theme(theme)
		await wait_physics_frames(2)
	var screen: Vector2 = story.get_viewport_rect().size
	assert_almost_eq(story.scale.y, screen.y / ThemeStory.REFERENCE.y, 0.001, "escalado al alto")
	assert_almost_eq(
		story.position.x * 2.0 + ThemeStory.REFERENCE.x * story.scale.x,
		screen.x,
		1.0,
		"centrado",
	)
