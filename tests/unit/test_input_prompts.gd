extends GutTest
## Iconos de teclas y botones (sub-fase 10j): la imagen tiene un icono de verdad en cada celda, solo
## lleva los que usa la pantalla de controles, y cada celda de la tabla sale con los iconos de las
## mismas teclas que nombra su texto (menos "Ultima direccion", que no es una tecla).

## Parte de cada celda de la imagen con algo pintado: ni vacia ni un cuadrado lleno.
const MIN_INK: float = 0.15
const MAX_INK: float = 0.95
const ICON_CELLS: int = 23


func test_atlas_holds_every_icon_once() -> void:
	var atlas: Texture2D = InputPrompts.get_atlas()
	assert_not_null(atlas, "la imagen de iconos existe")
	if atlas == null:
		return
	var image: Image = atlas.get_image()
	if image.is_compressed():
		image.decompress()
	assert_eq(image.get_size(), InputPrompts.get_atlas_size(), "una celda por icono")
	var seen: Dictionary[String, bool] = { }
	for icon: String in InputPrompts.ICONS:
		assert_false(seen.has(icon), "%s esta una sola vez" % icon)
		seen[icon] = true
		var region: Rect2i = InputPrompts.get_region(icon)
		var inked: int = 0
		for y: int in range(region.position.y, region.end.y):
			for x: int in range(region.position.x, region.end.x):
				if image.get_pixel(x, y).a > 0.5:
					inked += 1
		var share: float = float(inked) / float(region.get_area())
		assert_between(
			share,
			MIN_INK,
			MAX_INK,
			"%s tiene un icono en su celda (%.2f)" % [icon, share],
		)


func test_every_mapped_icon_is_in_the_atlas() -> void:
	var mapped: PackedStringArray = PackedStringArray(
		[
			InputPrompts.ICON_ARROWS,
			InputPrompts.ICON_MOUSE_MOVE,
			InputPrompts.ICON_STICK_LEFT,
			InputPrompts.ICON_DPAD,
			InputPrompts.ICON_STICK_RIGHT,
		]
	)
	mapped.append_array(PackedStringArray(InputPrompts.KEY_ICONS.values()))
	mapped.append_array(PackedStringArray(InputPrompts.MOUSE_ICONS.values()))
	mapped.append_array(PackedStringArray(InputPrompts.PAD_ICONS.values()))
	for icon: String in mapped:
		assert_true(InputPrompts.has_icon(icon), "%s esta en la imagen" % icon)
		var texture: Texture2D = InputPrompts.get_texture(icon)
		assert_not_null(texture)
		if texture != null:
			assert_eq(texture.get_size(), Vector2.ONE * InputPrompts.CELL)


func test_inputs_without_icon_fall_back_to_text() -> void:
	assert_eq(InputPrompts.for_key(KEY_W), "keyboard_w")
	assert_eq(InputPrompts.for_key(KEY_F12), "", "sin icono: F12")
	assert_eq(InputPrompts.for_key(KEY_Z), "", "sin icono: una letra que no se usa")
	assert_eq(InputPrompts.for_mouse(MOUSE_BUTTON_MIDDLE), "")
	assert_eq(InputPrompts.for_pad(JOY_BUTTON_LEFT_SHOULDER), "")
	assert_null(InputPrompts.get_texture("keyboard_z"))
	assert_eq(InputPrompts.get_region("keyboard_z"), Rect2i())


func test_table_cells_use_the_icons_of_their_keys() -> void:
	var sep: String = InputPrompts.SEPARATOR
	assert_eq(
		ControlsScreen.get_cell_icons(&"move", 1),
		PackedStringArray(["keyboard_w", "keyboard_a", "keyboard_s", "keyboard_d"]),
	)
	assert_eq(ControlsScreen.get_cell_icons(&"move", 2), PackedStringArray(["keyboard_arrows"]))
	assert_eq(
		ControlsScreen.get_cell_icons(&"move", 3),
		PackedStringArray(["xbox_stick_l", sep, "xbox_dpad"]),
	)
	assert_eq(ControlsScreen.get_cell_icons(&"aim", 1), PackedStringArray(["mouse_move"]))
	assert_eq(ControlsScreen.get_cell_icons(&"aim", 2), PackedStringArray(), "va en texto")
	assert_eq(
		ControlsScreen.get_cell_icons(&"jump", 1),
		PackedStringArray(["keyboard_w", sep, "keyboard_space"]),
	)
	assert_eq(
		ControlsScreen.get_cell_icons(&"jump", 2),
		PackedStringArray(["keyboard_arrow_up", sep, "keyboard_ctrl"]),
	)
	assert_eq(ControlsScreen.get_cell_icons(&"attack", 1), PackedStringArray(["mouse_left"]))
	assert_eq(ControlsScreen.get_cell_icons(&"jump", 3), PackedStringArray(["xbox_button_color_a"]))
	assert_eq(ControlsScreen.get_cell_icons(&"menu", 1), PackedStringArray(["keyboard_escape"]))
	assert_eq(ControlsScreen.get_cell_icons(&"menu", 3), PackedStringArray(["xbox_button_menu"]))


func test_icons_follow_the_cell_text() -> void:
	# Cada icono de una celda corresponde a un trozo de su texto: tantos separadores como " / ".
	for row: int in ControlsScreen.get_row_count():
		for column: int in range(1, ControlsScreen.COLUMNS):
			var icons: PackedStringArray = ControlsScreen.get_cell_icons(
				ControlsScreen.ACTIONS[row],
				column,
			)
			if icons.is_empty():
				continue
			var text: String = ControlsScreen.get_cell_text(row, column)
			assert_eq(
				icons.count(InputPrompts.SEPARATOR),
				text.count(ControlsScreen.TEXT_OR),
				"%s, columna %d: '%s'" % [ControlsScreen.ACTIONS[row], column, text],
			)


func test_only_used_icons_ship() -> void:
	var used: Dictionary[String, bool] = { }
	var cells: int = 0
	for action: StringName in ControlsScreen.ACTIONS:
		for column: int in range(1, ControlsScreen.COLUMNS):
			var icons: PackedStringArray = ControlsScreen.get_cell_icons(action, column)
			if not icons.is_empty():
				cells += 1
			for icon: String in icons:
				used[icon] = true
	assert_eq(cells, ICON_CELLS, "todas las celdas con icono menos 'Ultima direccion'")
	for icon: String in InputPrompts.ICONS:
		assert_true(used.has(icon), "%s se usa en la tabla" % icon)


func test_screen_draws_the_icons() -> void:
	var screen: ControlsScreen = ControlsScreen.new()
	add_child_autofree(screen)
	assert_eq(screen.get_icon_cell_count(), ICON_CELLS)
	var pictures: Array[Node] = screen.find_children("*", "TextureRect", true, false)
	assert_gt(pictures.size(), ICON_CELLS, "las celdas de varias teclas tienen varios iconos")
	for node: Node in pictures:
		var picture: TextureRect = node as TextureRect
		assert_not_null(picture.texture, "cada icono tiene su textura")
		assert_eq(picture.custom_minimum_size, Vector2.ONE * ControlsScreen.ICON_SIZE)
