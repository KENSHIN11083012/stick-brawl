class_name MechSweep
extends Resource
## Datos de un laser de barrido (MechSweepLaser): cuanto abre, a que ritmo y lo grueso que es el
## rayo. Es el recurso `params` de su HazardAnchor.

## Lo que se aparta el rayo a cada lado de su direccion central (grados). Con `spin` no se usa.
@export var half_angle_degrees: float = 40.0
## Direccion central (grados): 0 = recto hacia abajo, positivo = hacia la derecha.
@export var center_degrees: float = 0.0
## Ms de un vaiven completo (ida y vuelta) o, con `spin`, de una vuelta.
@export var period_ms: int = 5000
## Desfase (ms): a la hora `phase_ms` el rayo pasa por su direccion central hacia la derecha.
@export var phase_ms: int = 0
## En vez de ir y venir, da vueltas enteras (hacia la derecha por abajo; con periodo negativo, al
## reves). El emisor va entonces en el centro del HazardAnchor.
@export var spin: bool = false
## Grosor (px) de la parte del rayo que quema.
@export var beam_width: float = 14.0


## Problemas de los datos; vacio si valen.
func validate() -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	if period_ms == 0 or (period_ms < 0 and not spin):
		problems.append("period_ms debe ser positivo (o negativo solo con spin)")
	if not spin and (half_angle_degrees <= 0.0 or half_angle_degrees > 90.0):
		problems.append("half_angle_degrees fuera de (0, 90]")
	if beam_width < 4.0 or beam_width > 64.0:
		problems.append("beam_width fuera de 4-64")
	return problems
