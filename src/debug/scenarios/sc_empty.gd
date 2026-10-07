extends Scenario
## Escenario minimo: comprueba que el harness arranca, cuenta ticks y cierra solo.

const TICKS: int = 60


func max_ticks() -> int:
	return TICKS


func step(tick: int) -> void:
	if tick < TICKS:
		return
	metrics["main_scene"] = get_tree().current_scene != null
	metrics["physics_ticks_per_second"] = Engine.physics_ticks_per_second
	finish(get_tree().current_scene != null, "no hay escena principal")
