extends Scenario
## Arte del Bosque (sub-fase 10a, docs/ESTILO.md "Arte definitivo") por el camino de verdad: Main,
## LevelLoader y FxRig. Carga cada mapa del Bosque, lo encuadra y comprueba:
##   - el nivel se pinta con madera (WoodSkin) y el fondo lleva el bosque (WoodsBackdrop);
##   - el mapa sigue siendo valido (Level.validate): la madera solo cambia el dibujo;
##   - el bosque es siempre el mismo (la misma huella en todos los mapas y al rehacerlo) y ningun color
##     suyo pasa de BackdropDesign.MAX_LUMINANCE ni baja de BackdropDesign.MIN_CONTRAST con un jugador;
##   - paralaje: con la camara movida PAN_DISTANCE a la derecha, las capas se desplazan a la izquierda,
##     la cercana mas que la lejana, y vuelven a su sitio con la camara.
## Despues carga un mapa de otro tema y uno clasico (sin bosque y sin madera) y quita el nivel (sin fondo).
## Con -Visual guarda una captura de cada mapa del Bosque en .out/shots/woods/ para compararla con el
## original. El guion es una corrutina que avanza un paso cada vez que el harness llama a step().

signal stepped
signal parked

const SHOW_TICKS: int = 90
const PAN_TICKS: int = 30
const PAN_DISTANCE: float = 600.0
## Lo que puede quedar de desplazamiento al volver la camara a su sitio (px del lienzo).
const MAX_REST_SHIFT: float = 0.5

var _main: Main = null
var _loader: LevelLoader = null
var _backdrop: Backdrop = null
var _problems: PackedStringArray = PackedStringArray()


func max_ticks() -> int:
	return 1800


func setup() -> void:
	_main = get_tree().current_scene as Main
	var rig: FxRig = _main.get_node_or_null("FxRig") as FxRig
	if rig == null:
		finish(false, "Main no tiene FxRig")
		return
	_loader = _main.get_level_loader()
	_backdrop = rig.get_backdrop()
	_run()


func step(_tick: int) -> void:
	if is_done():
		return
	stepped.emit()


func _run() -> void:
	var woods: WoodsBackdrop = _backdrop.get_woods()
	var sums: PackedStringArray = PackedStringArray()
	var shown: PackedInt32Array = PackedInt32Array()
	var first: int = LevelTheme.FIRST_ID[LevelTheme.Id.WOODS]
	for level_id: int in range(first, LevelTheme.LAST_ID[LevelTheme.Id.WOODS] + 1):
		if not LevelLoader.has_level(level_id):
			continue
		shown.append(level_id)
		await _show(level_id)
		var level: Level = _loader.get_level()
		_expect(level.get_skin() is WoodSkin, "el mapa %d no se pinta con madera" % level_id)
		var problems: PackedStringArray = level.validate()
		_expect(problems.is_empty(), "mapa %d invalido: %s" % [level_id, ", ".join(problems)])
		_expect(
			_backdrop.visible and woods.visible and woods.get_theme() == LevelTheme.Id.WOODS,
			"el mapa %d no tiene el bosque de fondo" % level_id,
		)
		sums.append(WoodsBackdrop.checksum(woods.get_layers()))
		if not _is_headless():
			_save_image(await _grab(), "bosque_%d" % level_id)
	metrics["woods_maps"] = shown
	if shown.is_empty():
		await _abort("no hay ningun mapa del Bosque")
	_check_forest(sums)
	await _check_parallax(shown[shown.size() - 1])
	for level_id: int in PackedInt32Array([_first_level_not_woods(), LevelLoader.LEVEL_01]):
		await _show(level_id)
		_expect(not woods.visible, "el mapa %d tiene el bosque y no es del Bosque" % level_id)
		_expect(
			not (_loader.get_level().get_skin() is WoodSkin),
			"el mapa %d se pinta con madera y no es del Bosque" % level_id,
		)
	_loader.unload_level()
	await _wait(2)
	_expect(not _backdrop.visible and not woods.visible, "sin nivel queda fondo")
	_close()


func _show(level_id: int) -> void:
	if not _loader.load_level(level_id):
		await _abort("no se pudo cargar el mapa %d" % level_id)
	frame_camera(_loader.get_level().get_camera_rect())
	await _wait(SHOW_TICKS)


## El mismo bosque en todos los mapas y al rehacerlo, y oscuro: se ve a los cuatro jugadores.
func _check_forest(sums: PackedStringArray) -> void:
	for index: int in sums.size():
		_expect(sums[index] == sums[0], "el bosque cambia de un mapa a otro")
	metrics["woods_checksum"] = sums[0]
	_expect(
		WoodsBackdrop.checksum(WoodsBackdrop.build_layers()) == sums[0],
		"el bosque no sale igual al rehacerlo",
	)
	var luminances: PackedFloat32Array = PackedFloat32Array()
	var worst: float = INF
	for color: Color in WoodsBackdrop.get_colors():
		var luminance: float = BackdropDesign.luminance(color)
		luminances.append(snappedf(luminance, 0.0001))
		_expect(
			luminance <= BackdropDesign.MAX_LUMINANCE,
			"una capa del bosque tiene luminancia %.4f" % luminance,
		)
		for player_color: Color in PlayerRegistry.COLORS:
			worst = minf(worst, BackdropDesign.contrast_ratio(player_color, color))
	metrics["woods_luminance"] = luminances
	metrics["woods_min_contrast"] = snappedf(worst, 0.01)
	_expect(worst >= BackdropDesign.MIN_CONTRAST, "contraste minimo %.2f con un jugador" % worst)


## Camara movida a la derecha: las capas a la izquierda, la cercana mas; de vuelta, a su sitio.
func _check_parallax(level_id: int) -> void:
	var woods: WoodsBackdrop = _backdrop.get_woods()
	var rect: Rect2 = _loader.get_level().get_camera_rect()
	frame_camera(Rect2(rect.position + Vector2(PAN_DISTANCE, 0.0), rect.size))
	await _wait(PAN_TICKS)
	var offsets: PackedFloat32Array = PackedFloat32Array()
	for layer: int in WoodsBackdrop.LAYER_COUNT:
		offsets.append(snappedf(woods.get_layer_offset(layer), 0.01))
	metrics["parallax_offsets"] = offsets
	_expect(offsets[0] < 0.0, "mapa %d: la capa lejana no se desplaza" % level_id)
	for layer: int in range(1, WoodsBackdrop.LAYER_COUNT):
		_expect(
			offsets[layer] < offsets[layer - 1],
			"mapa %d: la capa %d no se desplaza mas que la de detras" % [level_id, layer],
		)
	if not _is_headless():
		_save_image(await _grab(), "bosque_paralaje")
	frame_camera(rect)
	await _wait(PAN_TICKS)
	for layer: int in WoodsBackdrop.LAYER_COUNT:
		_expect(
			absf(woods.get_layer_offset(layer)) <= MAX_REST_SHIFT,
			"la capa %d no vuelve a su sitio" % layer,
		)


## El primer mapa que existe de un tema que no es el clasico ni el Bosque.
func _first_level_not_woods() -> int:
	for theme: int in LevelTheme.COUNT:
		if theme == LevelTheme.Id.CLASSIC or theme == LevelTheme.Id.WOODS:
			continue
		for level_id: int in range(LevelTheme.FIRST_ID[theme], LevelTheme.LAST_ID[theme] + 1):
			if LevelLoader.has_level(level_id):
				return level_id
	return LevelLoader.LEVEL_02


## La imagen del frame que se esta dibujando, ya en sRGB (como en sc_fx_showcase).
func _grab() -> Image:
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	if get_viewport().use_hdr_2d:
		return ShotImage.to_srgb8(image)
	image.convert(Image.FORMAT_RGB8)
	return image


func _save_image(image: Image, shot_name: String) -> void:
	var folder: String = CmdArgs.get_string("out").get_base_dir().get_base_dir().path_join(
		"shots/woods"
	)
	DirAccess.make_dir_recursive_absolute(folder)
	var path: String = folder.path_join("%s.png" % shot_name)
	var error: Error = image.save_png(path)
	if error != OK:
		_problems.append("no se pudo guardar %s (error %d)" % [path, error])
	metrics["shot_%s" % shot_name] = path


func _is_headless() -> bool:
	return DisplayServer.get_name() == "headless"


func _expect(condition: bool, problem: String) -> void:
	if not condition:
		_problems.append(problem)


func _wait(ticks: int) -> void:
	for tick: int in ticks:
		await stepped


func _close() -> void:
	metrics["problems"] = _problems.size()
	finish(_problems.is_empty(), "; ".join(_problems))


## Cierra el escenario como fallido y deja la corrutina que lo llama parada para siempre.
func _abort(problem: String) -> void:
	_problems.append(problem)
	_close()
	await parked
