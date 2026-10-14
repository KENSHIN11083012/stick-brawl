class_name MechCrush
extends Resource
## Datos de unas paredes que aplastan (MechCrusher): el tamano de los bloques, hasta donde se
## cierran y los tiempos del ciclo. Es el recurso `params` de su HazardAnchor.

## Ancho de cada bloque (px). Su alto es el del HazardAnchor.
@export var block_width: float = 90.0
## Hueco (px) que queda entre los dos bloques cuando estan cerrados. Es mas ancho que un stickman
## tumbado a proposito: los bloques son solidos y, si llegaran a tocarse, estrujarian el ragdoll
## (el motor no sabria donde ponerlo). El dano no lo hace el choque, sino la trampa.
@export var closed_gap: float = 120.0
## Con el hueco por debajo de esto (px), mientras se cierran o estan cerradas, quien este entre
## ellas recibe el golpe.
@export var crush_gap: float = 150.0
## Largo (px) de los dientes de las caras de dentro. Solo se ven: no chocan.
@export var spike_depth: float = 28.0
## Ciclo (ms): abiertas, avisando (los dientes parpadean), cerrandose, cerradas y abriendose.
@export var open_ms: int = 2000
@export var warning_ms: int = 800
@export var close_ms: int = 350
@export var hold_ms: int = 500
@export var reopen_ms: int = 900
## Desfase del ciclo (ms).
@export var phase_ms: int = 0


func get_cycle_ms() -> int:
	return open_ms + warning_ms + close_ms + hold_ms + reopen_ms


## Problemas de los datos; vacio si valen.
func validate() -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	if block_width < 32.0:
		problems.append("bloques de menos de 32 px")
	if closed_gap < MechCrusher.MIN_CLOSED_GAP:
		problems.append("cerradas dejan menos de %d px" % MechCrusher.MIN_CLOSED_GAP)
	if crush_gap < closed_gap:
		problems.append("crush_gap por debajo de closed_gap: nunca harian dano")
	if spike_depth < 0.0 or spike_depth * 2.0 > closed_gap:
		problems.append("los dientes no caben en el hueco cerrado")
	if open_ms <= 0 or close_ms <= 0 or hold_ms < 0 or reopen_ms <= 0:
		problems.append("open_ms, close_ms y reopen_ms deben ser positivos")
	if warning_ms < MechCrusher.MIN_WARNING_MS:
		problems.append("avisan menos de %d ms antes de cerrarse" % MechCrusher.MIN_WARNING_MS)
	return problems
