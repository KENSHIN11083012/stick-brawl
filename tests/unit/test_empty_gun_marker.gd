extends GutTest
## Aviso de "sin balas" (EmptyGunMarker, sub-fase P5): la tecla para lanzar segun el dispositivo de
## cada jugador, el latido de un clic en vacio y que sin jugadores no se dibuja nada. Cuando sale y
## cuando no, con armas de verdad, lo prueba el escenario `empty_gun`.

const PAD: int = 3

var _weapons: WeaponAuthority = null
var _router: InputRouter = null
var _marker: EmptyGunMarker = null


func before_each() -> void:
	PlayerRegistry.host_clear()
	_weapons = WeaponAuthority.new()
	_router = InputRouter.new()
	add_child_autofree(_router)
	_router.set_physics_process(false)
	_marker = EmptyGunMarker.create(_weapons, null, _router)
	add_child_autofree(_marker)


func after_each() -> void:
	PlayerRegistry.host_clear()
	_weapons.free()


func test_throw_hint_follows_the_device_of_each_player() -> void:
	_router.bind_device(0, InputRouter.DeviceKind.KB1)
	_router.bind_device(1, InputRouter.DeviceKind.KB2)
	_router.bind_device(2, InputRouter.DeviceKind.PAD, PAD)
	var kb1: int = PlayerRegistry.host_add_player(1, 0, 0)
	var kb2: int = PlayerRegistry.host_add_player(1, 1, 1)
	var pad: int = PlayerRegistry.host_add_player(1, 2, 2)
	assert_eq(_marker.get_throw_hint(kb1), "F: lanzar", "teclado 1: la tecla de kb1_throw")
	assert_eq(_marker.get_throw_hint(kb2), "B: lanzar", "teclado 2: la tecla de kb2_throw")
	assert_eq(_marker.get_throw_hint(pad), "RB: lanzar", "mando: el boton de lanzar")


func test_a_player_without_a_device_gets_no_hint() -> void:
	var nobody: int = PlayerRegistry.host_add_player(1, 3, 3)
	assert_eq(_marker.get_throw_hint(nobody), "")


func test_a_dry_click_pulses_and_fades() -> void:
	_weapons.dry_fired.emit(2)
	assert_eq(_marker.dry_clicks_seen, 1)
	assert_eq(_marker.get_pulse(2), 1.0, "recien pulsado, late entero")
	assert_eq(_marker.get_pulse(1), 0.0, "solo ese jugador")
	_marker._process(EmptyGunMarker.PULSE_SECONDS * 0.5)
	assert_almost_eq(_marker.get_pulse(2), 0.5, 0.001, "a mitad, a medias")
	_marker._process(EmptyGunMarker.PULSE_SECONDS)
	assert_eq(_marker.get_pulse(2), 0.0, "y se apaga")


func test_nothing_is_drawn_without_players() -> void:
	_marker.refresh()
	assert_eq(_marker.describe(), "")
	assert_false(_marker.is_shown(0))
