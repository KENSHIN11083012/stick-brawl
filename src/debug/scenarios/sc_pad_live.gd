extends "res://src/debug/scenarios/sc_pad_drift.gd"
## Prueba de aceptacion con un mando de VERDAD (herramienta manual: no va en el gate, porque sin
## ventana el motor no ve mandos). Es el guion de `pad_drift` con el primer mando conectado en vez
## del simulado: lee sus ejes de verdad y, como nadie puede pulsarle nada desde aqui, los botones y
## la cruceta son eventos simulados para ese mismo `device`. Nadie debe tocar el mando mientras corre.
##   tools\run_scene.ps1 -Scenario pad_live -Seconds 45 -Visual -Extra 'real-pads'
##   tools\run_scene.ps1 -Scenario pad_live -Seconds 45 -Visual -Extra 'real-pads' -Seed 2
##   tools\run_scene.ps1 -Scenario pad_live -Seconds 45 -Visual -Extra 'real-pads;no-pad-compensation'
## La primera aprende el reposo y lo guarda en .out\settings\pad_live.cfg; la segunda (semilla 2) lo
## encuentra al arrancar; la tercera apaga la compensacion y TIENE que fallar (el stickman se va
## corriendo) si el mando tiene desvio. Sin --real-pads, o sin ningun mando conectado, falla
## diciendolo. Ademas del guion, anota el nombre del mando y si el motor conoce su mapeo.
## Lo que NO prueba: que los botones fisicos sean los que se esperan (eso solo se ve pulsandolos).


func _uses_real_pad() -> bool:
	return true
