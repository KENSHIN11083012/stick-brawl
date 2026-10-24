extends GutTest
## Estela del golpe (StrikeTrail, sub-fase P6b): solo aparece con el golpe saliendo, se apaga sola en
## FADE_TICKS al acabar y cada jugador lleva la suya. Con un Main de verdad lo prueba `strike_fx`.

const SHOULDER: Vector2 = Vector2(0.0, -40.0)
const FIST: Vector2 = Vector2(30.0, -40.0)

var _trail: StrikeTrail = null


func before_each() -> void:
	_trail = StrikeTrail.create()
	add_child_autofree(_trail)


func test_only_an_active_strike_draws() -> void:
	_trail.track(0, FIST, SHOULDER, false)
	assert_false(_trail.is_drawing(0), "sin golpe, nada")
	_trail.track(0, FIST, SHOULDER, true)
	assert_true(_trail.is_drawing(0))
	assert_eq(_trail.get_alpha(0), 1.0, "recien golpeado, entera")
	_trail.track(1, Vector2(INF, 0.0), SHOULDER, true)
	assert_false(_trail.is_drawing(1), "un punto no finito no entra")
	_trail.track(2, SHOULDER + Vector2(2.0, 0.0), SHOULDER, true)
	assert_false(_trail.is_drawing(2), "un brazo recogido no dibuja arco")


func test_it_stays_while_striking_and_fades_after() -> void:
	for tick: int in 6:
		_trail.track(1, FIST, SHOULDER, true)
		await wait_physics_frames(1)
	assert_eq(_trail.get_age(1), 0, "mientras golpea no envejece")
	_trail.track(1, FIST, SHOULDER, false)
	await wait_physics_frames(StrikeTrail.FADE_TICKS - 4)
	assert_true(_trail.is_drawing(1), "aun apagandose")
	assert_lt(_trail.get_alpha(1), 1.0)
	await wait_physics_frames(8)
	assert_false(_trail.is_drawing(1), "y se va sola")
	assert_eq(_trail.get_age(1), -1)


func test_each_player_has_its_own_and_forget_removes_it() -> void:
	_trail.track(2, FIST, SHOULDER, true)
	assert_false(_trail.is_drawing(3), "otro jugador no tiene nada")
	_trail.forget(2)
	assert_false(_trail.is_drawing(2))
