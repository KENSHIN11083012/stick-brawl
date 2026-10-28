extends GutTest
## Pantalla de creditos (CreditsScreen, sub-fase P2): lo que dice y como se cierra.

var _screen: CreditsScreen = null
var _closed: int = 0


func before_each() -> void:
	_screen = CreditsScreen.new()
	add_child_autofree(_screen)
	_screen.closed.connect(_on_closed)
	_closed = 0


func test_names_the_team_and_every_third_party_piece_with_its_license() -> void:
	var shown: String = "\n".join(_screen.get_shown_text())
	for text: String in [
		"Erick Ocampo",
		"Daniel Arteaga",
		"Andres Rodriguez",
		"Godot Engine 4.7.2",
		"Godot Rapier Physics 2D 0.36.0",
		"Rapier y Salva",
		"Apache 2.0",
		"EOSG 2.3.1",
		"EOS SDK 1.19.1.2",
		"xaudio2_9redist.dll",
		"Anton",
		"Barlow",
		"Open Sans",
		"SIL Open Font License 1.1",
	]:
		assert_true(shown.contains(text), "los creditos dicen '%s'" % text)
	assert_eq(shown.count("licencia MIT"), 3, "Godot, Rapier 2D y EOSG son MIT")


func test_headings_are_shown_without_their_mark() -> void:
	var headings: int = 0
	for line: String in CreditsScreen.LINES:
		if line.begins_with(CreditsScreen.HEADING_MARK):
			headings += 1
	assert_eq(headings, 5, "equipo, motor, fuentes, arte y sonido, IA")
	for text: String in _screen.get_shown_text():
		assert_false(text.begins_with(CreditsScreen.HEADING_MARK), "'%s' sale con la marca" % text)


func test_texts_have_no_accents_like_the_rest_of_the_game() -> void:
	for line: String in CreditsScreen.LINES:
		assert_eq(line, line.to_ascii_buffer().get_string_from_ascii(), "'%s' es ASCII" % line)


func test_escape_closes_and_tells() -> void:
	_screen.open()
	assert_true(_screen.is_open())
	var event: InputEventAction = InputEventAction.new()
	event.action = &"ui_cancel"
	event.pressed = true
	get_viewport().push_input(event)
	assert_false(_screen.is_open(), "Esc o B cierran los creditos")
	assert_eq(_closed, 1)


func test_dismiss_closes_without_telling() -> void:
	_screen.open()
	_screen.dismiss()
	assert_false(_screen.is_open())
	assert_eq(_closed, 0, "cerrarlos desde fuera no avisa")


func _on_closed() -> void:
	_closed += 1
