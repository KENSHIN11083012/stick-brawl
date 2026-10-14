class_name MechSink
extends Resource
## Datos de un pilar que se hunde (MechPillar): cuanto baja, a que velocidad y lo que tarda en
## reaccionar. Es el recurso `params` de su HazardAnchor.

## Lo mas que se hunde (px) con alguien encima.
@export var sink_depth: float = 140.0
## Velocidad (px/s) a la que baja con alguien encima, y a la que sube cuando no hay nadie.
@export var sink_speed: float = 70.0
@export var rise_speed: float = 50.0
## Ms que tiene que llevar alguien encima para que empiece a bajar, y ms sin nadie para que
## empiece a subir (asi un salto corto encima no lo hace subir y bajar a tirones).
@export var load_delay_ms: int = 150
@export var release_delay_ms: int = 400


## Problemas de los datos; vacio si valen.
func validate() -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	if sink_depth <= 0.0 or sink_depth > MechPillar.MAX_DEPTH:
		problems.append("sink_depth fuera de (0, %d]" % MechPillar.MAX_DEPTH)
	if sink_speed <= 0.0 or rise_speed <= 0.0:
		problems.append("sink_speed y rise_speed deben ser positivas")
	if sink_speed > MechPillar.MAX_SPEED or rise_speed > MechPillar.MAX_SPEED:
		problems.append("velocidad por encima de %d px/s" % MechPillar.MAX_SPEED)
	if load_delay_ms < 0 or release_delay_ms < 0:
		problems.append("retardos negativos")
	return problems
