class_name MechBlink
extends Resource
## Ciclo de una plataforma fantasma (MechGhost): cuanto dura firme, cuanto avisa antes de irse y
## cuanto pasa desaparecida. Es el recurso `params` de su HazardAnchor.

## Ms que esta firme (sin contar el aviso).
@export var solid_ms: int = 2600
## Ms de aviso antes de irse: parpadea, pero sigue sosteniendo.
@export var warning_ms: int = 900
## Ms que pasa desaparecida.
@export var gone_ms: int = 1500
## Desfase del ciclo (ms): dos fantasmas con medio ciclo de diferencia se alternan.
@export var phase_ms: int = 0


func get_cycle_ms() -> int:
	return solid_ms + warning_ms + gone_ms


## Problemas de los datos; vacio si valen.
func validate() -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	if solid_ms <= 0 or warning_ms < 0 or gone_ms <= 0:
		problems.append("solid_ms y gone_ms deben ser positivos y warning_ms no negativo")
	if warning_ms < MechGhost.MIN_WARNING_MS:
		problems.append("avisa menos de %d ms antes de irse" % MechGhost.MIN_WARNING_MS)
	return problems
