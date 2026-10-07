class_name Scenario
extends Node
## Guion de prueba que DebugHarness corre dentro del juego real y que termina solo con un veredicto.
## Cada escenario vive en res://src/debug/scenarios/sc_<nombre>.gd y hereda de esta clase.
## Reglas: contar ticks de fisica, nunca segundos; afirmar umbrales, nunca trayectorias exactas.

signal finished(passed: bool, message: String)

## Semilla de la corrida (--seed). Todo el azar del escenario sale de aqui.
var seed_value: int = 1
## Medidas que se vuelcan al JSON de resultado.
var metrics: Dictionary = { }

var _done: bool = false


## Ticks de fisica que el escenario espera durar. El vigilante corta a los max_ticks() + 600.
func max_ticks() -> int:
	return 600


## Se llama una vez, con la escena principal ya en el arbol.
func setup() -> void:
	pass


## Se llama en cada tick de fisica; el primero es el tick 1.
func step(_tick: int) -> void:
	pass


func is_done() -> bool:
	return _done


## Cierra el escenario. Las llamadas posteriores se ignoran.
func finish(passed: bool, message: String = "") -> void:
	if _done:
		return
	_done = true
	finished.emit(passed, message)
