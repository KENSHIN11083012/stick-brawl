class_name PoseLibrary
extends RefCounted
## Poses objetivo del stickman: un angulo por segmento, en orden de Segment.Id, en grados y con
## "hacia delante" positivo. Cada angulo es absoluto o relativo al padre segun
## StickmanConfig.muscle_spaces. La conversion a radianes de Godot (y el espejado al mirar a la
## izquierda) la hace StickmanConfig.to_godot_angle().
##
## Orden: cabeza, pecho, cadera, brazo cercano, antebrazo cercano, brazo lejano, antebrazo lejano,
## muslo cercano, pantorrilla cercana, muslo lejano, pantorrilla lejana.
## Son valores de partida; se afinan en docs/TUNING.md.

const STAND: Array[float] = [0.0, 0.0, 0.0, 15.0, 25.0, -10.0, 25.0, 8.0, -10.0, -8.0, -10.0]
const JUMP_RISE: Array[float] = [
	0.0,
	-5.0,
	0.0,
	150.0,
	20.0,
	150.0,
	20.0,
	25.0,
	-35.0,
	-10.0,
	-35.0,
]
const FALL: Array[float] = [0.0, 5.0, 0.0, 70.0, 40.0, 70.0, 40.0, 20.0, -40.0, -20.0, -40.0]


static func stand() -> PackedFloat32Array:
	return PackedFloat32Array(STAND)


static func jump_rise() -> PackedFloat32Array:
	return PackedFloat32Array(JUMP_RISE)


static func fall() -> PackedFloat32Array:
	return PackedFloat32Array(FALL)
