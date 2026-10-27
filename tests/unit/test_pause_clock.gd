extends GutTest
## Pausa de la partida en este PC (sub-fase P1): NetManager.set_clock_frozen congela la hora de la
## partida (now_ms) y, al soltarla, sigue desde donde estaba, sin contar el tiempo en pausa. Con una
## sesion de red no hay pausa.

## Tiempo real que se deja pasar con la hora congelada (ms).
const PAUSE_MS: int = 200
## Lo que puede avanzar la hora en una pausa de PAUSE_MS (lo que tarda la propia prueba).
const MAX_COUNTED_MS: int = 100


func after_each() -> void:
	NetManager.set_clock_frozen(false)
	NetManager.mode = NetManager.Mode.OFFLINE


func test_frozen_clock_does_not_advance() -> void:
	NetManager.set_clock_frozen(true)
	assert_true(NetManager.is_clock_frozen())
	var frozen_ms: int = NetManager.now_ms()
	OS.delay_msec(PAUSE_MS)
	await wait_physics_frames(30)
	assert_eq(NetManager.now_ms(), frozen_ms, "congelada, la hora no se mueve")


func test_unfreezing_continues_without_counting_the_pause() -> void:
	var before_ms: int = NetManager.now_ms()
	NetManager.set_clock_frozen(true)
	OS.delay_msec(PAUSE_MS)
	await wait_physics_frames(10)
	NetManager.set_clock_frozen(false)
	assert_false(NetManager.is_clock_frozen())
	var after_ms: int = NetManager.now_ms()
	assert_true(after_ms >= before_ms, "la hora nunca va hacia atras")
	assert_lt(after_ms - before_ms, MAX_COUNTED_MS, "el tiempo en pausa no cuenta")
	OS.delay_msec(20)
	await wait_physics_frames(5)
	assert_gt(NetManager.now_ms(), after_ms, "despues de la pausa la hora vuelve a correr")


func test_two_pauses_add_up() -> void:
	var before_ms: int = NetManager.now_ms()
	for pause: int in 2:
		NetManager.set_clock_frozen(true)
		OS.delay_msec(PAUSE_MS)
		await wait_physics_frames(5)
		NetManager.set_clock_frozen(false)
	assert_lt(NetManager.now_ms() - before_ms, PAUSE_MS, "ninguna de las dos pausas cuenta")


func test_asking_twice_changes_nothing() -> void:
	NetManager.set_clock_frozen(true)
	var frozen_ms: int = NetManager.now_ms()
	OS.delay_msec(20)
	NetManager.set_clock_frozen(true)
	assert_eq(NetManager.now_ms(), frozen_ms, "congelarla otra vez no la mueve")
	NetManager.set_clock_frozen(false)
	NetManager.set_clock_frozen(false)
	assert_false(NetManager.is_clock_frozen())


func test_no_pause_with_a_network_session() -> void:
	NetManager.mode = NetManager.Mode.HOSTING
	NetManager.set_clock_frozen(true)
	assert_false(NetManager.is_clock_frozen(), "en red no hay pausa")
	NetManager.mode = NetManager.Mode.CLIENT
	NetManager.set_clock_frozen(true)
	assert_false(NetManager.is_clock_frozen())
