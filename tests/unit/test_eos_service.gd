extends GutTest
## EosService sin red ni credenciales: la extension nativa de EOSG carga, las credenciales se leen y se
## rechazan bien, y sin credenciales no se toca el SDK (el juego y el gate van igual que sin EOS).

const GOOD: String = """
[eos]
product_name="Super Stick Brawl"
product_id="p"
sandbox_id="s"
deployment_id="d"
client_id="c"
client_secret="x"
"""


func test_the_native_extension_loads_with_its_multiplayer_peer() -> void:
	assert_true(EosService.is_available(), "el singleton IEOS de EOSG no esta")
	assert_true(ClassDB.class_exists(EosService.PEER_CLASS), "falta la clase del peer P2P de EOSG")


func test_good_credentials_are_read() -> void:
	var values: Dictionary = EosService.parse_credentials(GOOD)
	assert_eq(values.size(), EosService.REQUIRED_KEYS.size())
	assert_eq(str(values.get("product_name", "")), "Super Stick Brawl")
	assert_eq(str(values.get("client_secret", "")), "x")


func test_incomplete_or_broken_credentials_are_refused() -> void:
	assert_true(EosService.parse_credentials("").is_empty(), "vacio")
	assert_true(EosService.parse_credentials("esto no es un cfg [[[").is_empty(), "roto")
	assert_true(
		EosService.parse_credentials("[otra]\nproduct_id=\"p\"").is_empty(),
		"sin seccion [eos]",
	)
	assert_true(EosService.parse_credentials(GOOD.replace('client_id="c"', 'client_id=""')).is_empty(), "un valor vacio")
	assert_true(EosService.parse_credentials(GOOD.replace('sandbox_id="s"\n', "")).is_empty(), "falta una clave")
	var template: String = FileAccess.get_file_as_string("res://data/eos/credentials.example.cfg")
	assert_false(template.is_empty(), "la plantilla existe")
	assert_true(
		EosService.parse_credentials(template).is_empty(),
		"la plantilla sin rellenar no vale",
	)


func test_without_credentials_nothing_touches_the_sdk() -> void:
	var service: EosService = EosService.new()
	service.credentials_path = "res://data/eos/no_existe.cfg"
	add_child_autofree(service)
	watch_signals(service)
	service.start("PRUEBA")
	assert_eq(service.state, EosService.State.NO_CREDENTIALS)
	assert_signal_emitted_with_parameters(
		service,
		"login_finished",
		[false, "", service.last_error],
	)
	assert_string_contains(service.last_error, "no_existe.cfg")
	await wait_physics_frames(3)
	assert_eq(service.state, EosService.State.NO_CREDENTIALS, "sigue igual: nada en marcha")
	assert_eq(service.product_user_id, "")


func test_closing_in_the_middle_of_a_login_stops_it() -> void:
	# Lo que pasaba al cerrar el juego con un login a medias: lo pendiente de EOS no debe seguir.
	var service: EosService = EosService.new()
	add_child(service)
	watch_signals(service)
	service.state = EosService.State.LOGGING_IN
	remove_child(service)
	assert_eq(service.state, EosService.State.FAILED)
	assert_string_contains(service.last_error, "cerro")
	assert_signal_emitted(service, "login_finished")
	service.free()
