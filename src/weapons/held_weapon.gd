class_name HeldWeapon
extends Node2D
## El arma en la mano de un jugador. Es solo dibujo (plan 5.2: sin cuerpo): cuelga del nodo del
## jugador, sea el stickman simulado o un titere, y en cada frame se coloca con la pose que ese nodo
## esta mostrando: la empunadura en la mano (la punta del antebrazo cercano) y el canon hacia donde
## apunta el brazo. Asi se ve igual en el PC de su dueno y en los demas, sin que nada viaje por la
## red: la pose ya trae el brazo apuntando (lo lleva Stickman con un arma en la mano).
##
## Hacia donde apunta el arma: el antebrazo va medio codo por delante de la linea de apuntado (ver
## Stickman._drive_striking_arm), asi que se le resta medio codo (`hold_bend_degrees` del arma).
## Mirando a la izquierda el dibujo se voltea en vertical para que la empunadura quede abajo.

## Lo que sube el numero de municion sobre el centro de la cabeza (px).
const AMMO_TAG_RISE: float = 30.0

var weapon_id: int = 0
var data: WeaponData = null
## Municion que le queda (la pone WeaponAuthority): se ve como un numero pequeno sobre la cabeza
## de quien la lleva. Es lo minimo para jugar mientras no exista el HUD de verdad.
var ammo: int = 0:
	set = set_ammo

var _tag: AmmoTag = null
var _view: WeaponView = null
var _config: StickmanConfig = null
var _grip: Vector2 = Vector2.ZERO
var _direction: Vector2 = Vector2.RIGHT


## Crea el arma en la mano. Hay que colgarla del nodo del jugador (Stickman o StickmanPuppet).
static func create(p_weapon_id: int, weapon: WeaponData, config: StickmanConfig) -> HeldWeapon:
	var held: HeldWeapon = HeldWeapon.new()
	held.name = "HeldWeapon"
	held.weapon_id = p_weapon_id
	held.data = weapon
	held._config = config
	held._view = WeaponView.create(weapon)
	held.add_child(held._view)
	if weapon.uses_ammo():
		held._tag = AmmoTag.new()
		held._tag.name = "AmmoTag"
		held._tag.top_level = true
		held._tag.z_index = WeaponView.Z_INDEX
		held.add_child(held._tag)
	return held


func _ready() -> void:
	refresh()


func _process(_delta: float) -> void:
	refresh()


## Coloca el arma con la pose que su jugador muestra ahora mismo.
func refresh() -> void:
	var holder: Node = get_parent()
	var pose: PackedFloat32Array = get_pose_of(holder)
	if pose.size() != StickmanView.POSE_FLOATS:
		return
	var facing_left: bool = is_facing_left(holder)
	_grip = get_hand(pose, _config)
	_direction = get_aim_line(pose, facing_left, data.hold_bend_degrees)
	_view.place(_grip, _direction.angle(), facing_left)
	if _tag != null:
		var head: int = Segment.Id.HEAD * 3
		_tag.position = Vector2(pose[head], pose[head + 1] - AMMO_TAG_RISE)


func set_ammo(value: int) -> void:
	ammo = value
	if _tag != null:
		_tag.set_number(value)


## Donde esta la empunadura (la mano que la lleva).
func get_grip_position() -> Vector2:
	return _grip


## Hacia donde apunta el arma (unitaria).
func get_direction() -> Vector2:
	return _direction


## Donde esta la boca del canon.
func get_muzzle_position() -> Vector2:
	return _view.get_muzzle_position()


func get_view() -> WeaponView:
	return _view


## El numero de municion dibujado sobre quien lleva el arma.
func get_ammo_tag() -> AmmoTag:
	return _tag


## Pose (33 numeros) que muestra un nodo de jugador; vacia si no es ni Stickman ni StickmanPuppet.
static func get_pose_of(holder: Node) -> PackedFloat32Array:
	if holder is Stickman:
		return (holder as Stickman).get_pose()
	if holder is StickmanPuppet:
		return (holder as StickmanPuppet).get_pose()
	return PackedFloat32Array()


static func is_facing_left(holder: Node) -> bool:
	if holder is Stickman:
		return (holder as Stickman).facing < 0
	if holder is StickmanPuppet:
		return (holder as StickmanPuppet).has_flag(RagdollCodec.Flag.FACING_LEFT)
	return false


## La mano que lleva el arma en una pose: la punta del antebrazo cercano.
static func get_hand(pose: PackedFloat32Array, config: StickmanConfig) -> Vector2:
	var at: int = Segment.Id.FOREARM_NEAR * 3
	var half: float = config.bone_lengths[Segment.Id.FOREARM_NEAR] * 0.5
	return Vector2(pose[at], pose[at + 1]) + Vector2(0.0, half).rotated(pose[at + 2])


## Hacia donde apunta el brazo del arma en una pose (unitaria): la linea del hombro a la mano cuando
## el codo esta doblado `bend_degrees`.
static func get_aim_line(
	pose: PackedFloat32Array,
	facing_left: bool,
	bend_degrees: float,
) -> Vector2:
	var forearm_rotation: float = pose[Segment.Id.FOREARM_NEAR * 3 + 2]
	# Para un brazo, "hacia delante" es rotacion negativa mirando a la derecha.
	var side: float = 1.0 if facing_left else -1.0
	var line: float = forearm_rotation - side * deg_to_rad(bend_degrees) * 0.5
	# Un hueso con rotacion 0 cuelga hacia abajo.
	return Vector2(0.0, 1.0).rotated(line)


## Un numero pequeno y apagado, centrado en su posicion (la municion del arma).
class AmmoTag:
	extends Node2D

	const FONT_SIZE: int = 18
	const COLOR: Color = Color(0.86, 0.88, 0.92, 0.75)
	const COLOR_EMPTY: Color = Color(0.95, 0.45, 0.4, 0.85)

	var number: int = 0


	func set_number(value: int) -> void:
		if value != number:
			number = value
			queue_redraw()


	func _draw() -> void:
		var font: Font = ThemeDB.fallback_font
		var text: String = str(number)
		var size: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE)
		draw_string(
			font,
			Vector2(-size.x * 0.5, 0.0),
			text,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1.0,
			FONT_SIZE,
			COLOR if number > 0 else COLOR_EMPTY,
		)
