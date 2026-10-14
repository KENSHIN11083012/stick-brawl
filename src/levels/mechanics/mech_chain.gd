class_name MechChain
extends MechProp
## Cadena suelta rompible (Castillo y Lava): una cadena que cuelga del centro del lado de arriba de su
## rectangulo hasta el de abajo. No es solida (no se pisa ni para nada: las balas la atraviesan), pero
## las balas que la cruzan, los golpes fuertes y las explosiones le quitan aguante, y a 0 se rompe: el
## trozo de abajo cae y desaparece. Se coloca con un HazardAnchor de tipo CHAIN y su `params` es un
## MechLink. Es tambien la base de la plataforma colgada (MechHang), que tiene una cadena por parte.
##
## Lo decide el host (PropAuthority): resta el aguante y difunde el que queda (PROP_STATE).

## Medio ancho de una cadena para las balas, los golpes y las explosiones (px).
const HALF_WIDTH: float = 7.0
## Eslabones: uno cada LINK_STEP px, de LINK_SIZE.
const LINK_STEP: float = 13.0
const LINK_SIZE: Vector2 = Vector2(9.0, 14.0)
const LINK_WIDTH: float = 3.0
const COLOR_LINK: Color = Color(0.62, 0.62, 0.68)
const COLOR_LINK_DARK: Color = Color(0.36, 0.36, 0.42)
const COLOR_ANCHOR: Color = Color(0.3, 0.3, 0.35)
const ANCHOR_SIZE: Vector2 = Vector2(24.0, 10.0)
## Lo que queda colgando de donde se engancha una cadena rota (px) y lo que tarda en desaparecer el
## trozo que cae (ms).
const STUB: float = 22.0
const DROP_MS: int = 600

var link: MechLink = MechLink.new()

## Hora de red (de este proceso) a la que se rompio cada parte, para el dibujo; -1 = entera.
var _broken_at: PackedInt32Array = PackedInt32Array()


func configure(params: Resource) -> void:
	if params is MechLink:
		link = params as MechLink


func _ready() -> void:
	super._ready()
	_broken_at.resize(get_part_count())
	_broken_at.fill(-1)
	set_process(false)


func _process(_delta: float) -> void:
	if not _is_dropping():
		set_process(false)
	queue_redraw()


func get_max_toughness(_part: int) -> int:
	return link.toughness


## De donde cuelga la cadena `part` (en el mundo) y donde acaba ahora.
func get_chain_top(_part: int) -> Vector2:
	return Vector2(zone.get_center().x, zone.position.y)


func get_chain_bottom(_part: int) -> Vector2:
	return Vector2(zone.get_center().x, zone.end.y)


## Lo que ocupa la cadena `part` para las balas, los golpes y las explosiones.
func get_chain_rect(part: int) -> Rect2:
	var top: Vector2 = get_chain_top(part)
	var bottom: Vector2 = get_chain_bottom(part)
	var rect: Rect2 = Rect2(top, Vector2.ZERO).expand(bottom)
	return rect.grow(HALF_WIDTH)


func get_strike_loss(_part: int, attack: AttackData) -> int:
	if attack.damage < link.min_strike_damage:
		return 0
	return maxi(roundi(attack.damage), 1)


func get_bullet_loss(_part: int, damage: float) -> int:
	return maxi(roundi(damage), 1)


func get_blast_loss(_part: int, factor: float, damage: float) -> int:
	if link.blast_factor <= 0.0:
		return 0
	return maxi(roundi(damage * link.blast_factor * factor), 1)


func touches_capsule(
	part: int,
	center: Vector2,
	direction: Vector2,
	reach: float,
	radius: float,
) -> bool:
	var half_core: float = maxf(reach * 0.5 - radius, 0.0)
	return LobbyCrate.segment_rect_distance(
		center - direction * half_core,
		center + direction * half_core,
		get_chain_rect(part),
	) <= radius


## Una bala atraviesa las cadenas: cuenta la primera entera que cruza cualquier tramo de su recorrido.
func find_bullet_part(line: PackedVector2Array, _on_world: bool) -> int:
	for part: int in get_part_count():
		if is_part_broken(part):
			continue
		var rect: Rect2 = get_chain_rect(part)
		for index: int in range(1, line.size()):
			if LobbyCrate.segment_rect_distance(line[index - 1], line[index], rect) <= 0.0:
				return part
	return NO_PART


func get_blast_gap(part: int, center: Vector2) -> float:
	return Level.get_point_gap(center, get_chain_rect(part))


func on_state_changed(part: int, previous: int) -> void:
	if is_part_broken(part) and previous > 0:
		_broken_at[part] = NetManager.now_ms()
		set_process(true)


## Verdadero mientras cae el trozo de alguna cadena rota.
func _is_dropping() -> bool:
	var now_ms: int = NetManager.now_ms()
	for at: int in _broken_at:
		if at >= 0 and now_ms - at <= DROP_MS:
			return true
	return false


func draw_trap(_rect: Rect2) -> void:
	draw_chains()


## Dibuja cada cadena: entera, de donde cuelga a donde acaba; rota, un trozo colgando y, un momento,
## el resto cayendo.
func draw_chains() -> void:
	var origin: Vector2 = zone.get_center()
	var now_ms: int = NetManager.now_ms()
	for part: int in get_part_count():
		var top: Vector2 = get_chain_top(part) - origin
		var bottom: Vector2 = get_chain_bottom(part) - origin
		draw_rect(
			Rect2(top - Vector2(ANCHOR_SIZE.x * 0.5, ANCHOR_SIZE.y), ANCHOR_SIZE),
			COLOR_ANCHOR,
		)
		if not is_part_broken(part):
			_draw_links(top, bottom, 1.0)
			continue
		var stub_end: Vector2 = top + (bottom - top).limit_length(STUB)
		_draw_links(top, stub_end, 1.0)
		var at: int = _broken_at[part]
		if at < 0 or now_ms - at > DROP_MS:
			continue
		var seconds: float = (now_ms - at) / 1000.0
		var fall: Vector2 = Vector2(0.0, 0.5 * 980.0 * seconds * seconds)
		_draw_links(stub_end + fall, bottom + fall, 1.0 - float(now_ms - at) / DROP_MS)


func _draw_links(from: Vector2, to: Vector2, alpha: float) -> void:
	var length: float = from.distance_to(to)
	if length < 1.0:
		return
	var along: Vector2 = (to - from) / length
	var count: int = maxi(floori(length / LINK_STEP), 1)
	for index: int in count:
		var center: Vector2 = from + along * (index + 0.5) * (length / count)
		if index % 2 == 0:
			# Un eslabon de frente: un aro.
			draw_rect(
				Rect2(center - LINK_SIZE * 0.5, LINK_SIZE),
				Color(COLOR_LINK, alpha),
				false,
				LINK_WIDTH,
			)
		else:
			# Uno de canto: una barra.
			var size: Vector2 = Vector2(LINK_WIDTH, LINK_SIZE.y)
			draw_rect(Rect2(center - size * 0.5, size), Color(COLOR_LINK_DARK, alpha))
