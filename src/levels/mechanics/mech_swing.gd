class_name MechSwing
extends Resource
## Datos de una bola de pinchos en pendulo (MechPendulum): cuanto abre, a que ritmo y el tamano de
## la bola. Es el recurso `params` de su HazardAnchor.

## Lo que se aparta de la vertical a cada lado (grados).
@export var swing_degrees: float = 55.0
## Ms de una oscilacion completa (ida y vuelta).
@export var period_ms: int = 3200
## Desfase (ms): a la hora `phase_ms` la bola esta en su extremo derecho.
@export var phase_ms: int = 0
## Radio de la bola (px): lo que hace dano.
@export var ball_radius: float = 34.0


## Problemas de los datos; vacio si valen.
func validate() -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	if swing_degrees <= 0.0 or swing_degrees > MechPendulum.MAX_SWING_DEGREES:
		problems.append("swing_degrees fuera de (0, %d]" % MechPendulum.MAX_SWING_DEGREES)
	if period_ms < MechPendulum.MIN_PERIOD_MS:
		problems.append("period_ms por debajo de %d" % MechPendulum.MIN_PERIOD_MS)
	if ball_radius < 12.0 or ball_radius > 96.0:
		problems.append("ball_radius fuera de 12-96")
	return problems
