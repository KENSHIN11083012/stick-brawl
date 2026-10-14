class_name MechProp
extends Trap
## Base de las piezas del nivel con estado que decide el host y que reaccionan a golpes, balas y
## explosiones (segunda tanda de mecanicas): barriles explosivos, hielo rompible, cadenas. Las lleva
## PropAuthority (un hijo de TrapAuthority): quien pega avisa (peticion PROP_STRIKE), las balas y las
## explosiones las ve el host, y el host decide y difunde el estado ABSOLUTO de cada parte de la
## pieza (evento PROP_STATE: aguante que le queda, quien fue y una hora de red). Cada proceso lo
## aplica con apply_state.
##
## Una pieza tiene una o varias partes (una cadena por cada cadena de una plataforma colgada), cada
## una con su aguante (0-255). Lo que quita cada cosa lo dice cada pieza (get_strike_loss,
## get_bullet_loss, get_blast_loss): 0 = no le hace nada.
##
## Al cargar el nivel cada proceso crea las piezas enteras, sin mensajes. Nadie entra a mitad de
## partida.

const MAX_TOUGHNESS: int = 255
const NO_PART: int = -1
## Lo que se agranda la pieza para decidir si un golpe la toca (px), como las cajas rompibles.
const STRIKE_MARGIN: float = 16.0
## Una bala que acaba en el mundo acaba "en" una pieza solida si su punto final queda a menos de
## esto (px): la pieza no se mueve, asi que el tirador la ve donde esta.
const BULLET_REACH: float = 8.0

## Quien dio el ultimo golpe que conto (-1 = nadie) y la hora de red del ultimo cambio.
var last_by: int = -1
var last_change_ms: int = 0

var _toughness: PackedInt32Array = PackedInt32Array()
var _body: StaticBody2D = null
var _shape_node: CollisionShape2D = null


func _ready() -> void:
	super._ready()
	_toughness.resize(get_part_count())
	for part: int in get_part_count():
		_toughness[part] = get_max_toughness(part)

# --- Lo que redefine cada pieza ---


## Cuantas partes tiene (cada una con su aguante).
func get_part_count() -> int:
	return 1


## Aguante de una parte entera.
func get_max_toughness(_part: int) -> int:
	return 1


## (Host) Aguante que quita un golpe cuerpo a cuerpo con ese ataque; 0 = nada.
func get_strike_loss(_part: int, attack: AttackData) -> int:
	return maxi(roundi(attack.damage), 1)


## (Host) Aguante que quita una bala con ese dano; 0 = nada.
func get_bullet_loss(_part: int, damage: float) -> int:
	return maxi(roundi(damage), 1)


## (Host) Aguante que quita una explosion con ese dano en el centro que llega con esa parte de su
## fuerza (`factor`: 1 en el centro, 0 en el borde); 0 = nada.
func get_blast_loss(_part: int, factor: float, damage: float) -> int:
	return maxi(roundi(damage * factor), 1)


## Verdadero si una capsula (la de un hitbox) toca esa parte. Por defecto, la zona agrandada.
func touches_capsule(
	_part: int,
	center: Vector2,
	direction: Vector2,
	reach: float,
	radius: float,
) -> bool:
	var half_core: float = maxf(reach * 0.5 - radius, 0.0)
	return LobbyCrate.segment_rect_distance(
		center - direction * half_core,
		center + direction * half_core,
		zone.grow(STRIKE_MARGIN),
	) <= radius


## Que parte toca una bala con ese recorrido (de donde sale a donde acaba, con los rebotes), o
## NO_PART. `on_world`: la bala acaba en el mundo. Por defecto (piezas solidas): la parte 0 si la
## bala acaba en ella.
func find_bullet_part(line: PackedVector2Array, on_world: bool) -> int:
	if not on_world or line.is_empty():
		return NO_PART
	return 0 if Level.get_point_gap(line[line.size() - 1], zone) <= BULLET_REACH else NO_PART


## Distancia (px) del centro de una explosion a esa parte.
func get_blast_gap(_part: int, center: Vector2) -> float:
	return Level.get_point_gap(center, zone)


## Lo que pasa al cambiar el aguante de una parte (ya apuntado): la pieza se rompe, se enciende...
func on_state_changed(_part: int, _previous: int) -> void:
	pass

# --- Comun ---


func get_toughness(part: int) -> int:
	return _toughness[part] if part >= 0 and part < _toughness.size() else 0


func is_part_broken(part: int) -> bool:
	return get_toughness(part) <= 0


## Aplica el estado que dice el host. Devuelve verdadero si cambio algo.
func apply_state(part: int, toughness: int, time_ms: int, by: int) -> bool:
	if part < 0 or part >= _toughness.size():
		return false
	var clamped: int = clampi(toughness, 0, get_max_toughness(part))
	var previous: int = _toughness[part]
	if clamped == previous and time_ms == last_change_ms:
		return false
	_toughness[part] = clamped
	last_by = by
	last_change_ms = time_ms
	on_state_changed(part, previous)
	queue_redraw()
	return true


## Aguante de cada parte, separado por comas: lo que debe salir igual en todos los procesos.
func describe_at(_elapsed_ms: int) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for value: int in _toughness:
		parts.append(str(value))
	return ",".join(parts)


## Crea el cuerpo solido de la pieza (la zona entera): capa world_solid, mascara 0, fuera de la
## geometria del nivel. Llamar desde _ready.
func make_solid_body() -> void:
	_body = StaticBody2D.new()
	_body.name = "Body"
	_body.collision_layer = Layers.WORLD_SOLID
	_body.collision_mask = 0
	_body.add_to_group(Level.GROUP_NOT_GEOMETRY)
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = zone.size
	_shape_node = CollisionShape2D.new()
	_shape_node.name = "Shape"
	_shape_node.shape = shape
	_body.add_child(_shape_node)
	add_child(_body)


## Verdadero si su cuerpo solido existe y choca.
func is_solid() -> bool:
	return _shape_node != null and not _shape_node.disabled


## Quita (o devuelve) el choque de su cuerpo. Puede llegar en mitad de un tick: se deja para despues.
func set_solid(solid: bool) -> void:
	if _shape_node != null and _shape_node.disabled == solid:
		_shape_node.set_deferred(&"disabled", not solid)
