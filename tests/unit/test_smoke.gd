extends GutTest
## Comprueba que el runner de tests funciona y que la fisica corre al tick fijado.


func test_runner_works() -> void:
	assert_true(true, "el runner ejecuta tests")


func test_physics_tick_rate_is_120() -> void:
	assert_eq(Engine.physics_ticks_per_second, 120, "el tick de fisica no se cambia")
