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

## Lo mas lejos que se dibuja la linea de mira (px), aunque el rayo llegue mas lejos.
const SIGHT_MAX_LENGTH: float = 2600.0

var weapon_id: int = 0
var data: WeaponData = null
## Municion que le queda (la pone WeaponAuthority). Aqui no se dibuja: se ve junto al panel del
## jugador en el HUD (AmmoHud).
var ammo: int = 0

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
	return held


func _ready() -> void:
	set_physics_process(data != null and data.laser_sight)
	refresh()


## La linea de mira (si el arma la tiene) se recalcula en el tick de fisica: es un rayo.
func _physics_process(_delta: float) -> void:
	if data == null or not data.laser_sight or not is_inside_tree():
		return
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	_view.set_sight_length(
		get_sight_length(
			space,
			get_muzzle_position(),
			_direction,
			data,
			Hitscan.get_hurtbox_rids(get_parent()),
		),
	)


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


## Lo largo de la linea de mira: hasta donde daria la bala (mundo solido o jugador, sin contar a
## `exclude`), con tope en SIGHT_MAX_LENGTH.
static func get_sight_length(
	space: PhysicsDirectSpaceState2D,
	muzzle: Vector2,
	direction: Vector2,
	weapon: WeaponData,
	exclude: Array[RID],
) -> float:
	var result: Hitscan.Result = Hitscan.cast(space, muzzle, direction, weapon.max_range, exclude)
	return minf(result.distance, SIGHT_MAX_LENGTH)


## Pose (33 numeros) que DIBUJA un nodo de jugador (la suya, o la que su vista tiene clavada por un
## golpe); vacia si no es ni Stickman ni StickmanPuppet.
static func get_pose_of(holder: Node) -> PackedFloat32Array:
	if holder is Stickman:
		return (holder as Stickman).get_drawn_pose()
	if holder is StickmanPuppet:
		return (holder as StickmanPuppet).get_drawn_pose()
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
