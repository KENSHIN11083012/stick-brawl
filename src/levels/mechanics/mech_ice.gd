class_name MechIce
extends MechProp
## Bloque de hielo rompible (Invierno): un bloque solido de suelo (se pisa, para a quien va lanzado
## contra el y tapa balas y explosiones) que se rompe al recibir balas, golpes fuertes o explosiones.
## Se coloca con un HazardAnchor de tipo ICE (su rectangulo es el bloque) y su `params` (MechFrost)
## dice cuanto aguanta y que le quita cada cosa. Un jab no le hace nada.
##
## Lo decide el host (PropAuthority): resta el aguante y difunde el que queda (PROP_STATE). A 0 se
## rompe en todos los procesos: deja de ser solido (quien esta encima cae, un arma posada vuelve a
## caer) y se ve como se deshace en trozos. No vuelve hasta la ronda siguiente.

const COLOR_FILL: Color = Color(0.68, 0.86, 0.97, 0.82)
const COLOR_EDGE: Color = Color(0.9, 0.97, 1.0)
const COLOR_SHINE: Color = Color(1.0, 1.0, 1.0, 0.45)
const COLOR_CRACK: Color = Color(0.36, 0.55, 0.7)
const EDGE_WIDTH: float = 3.0
const CRACK_WIDTH: float = 2.0
## Lo que tardan en caer y desaparecer los trozos al romperse (ms) y cuanto caen (px).
const SHARDS_MS: int = 500
const SHARD_FALL: float = 90.0
const SHARD_COLUMNS: int = 4

var frost: MechFrost = MechFrost.new()

var _broken_at_ms: int = -1


func configure(params: Resource) -> void:
	if params is MechFrost:
		frost = params as MechFrost


func _ready() -> void:
	super._ready()
	make_solid_body()
	set_process(false)


func _process(_delta: float) -> void:
	if _broken_at_ms >= 0 and NetManager.now_ms() - _broken_at_ms > SHARDS_MS:
		set_process(false)
	queue_redraw()


func get_max_toughness(_part: int) -> int:
	return frost.toughness


func get_strike_loss(_part: int, attack: AttackData) -> int:
	if attack.damage < frost.min_strike_damage:
		return 0
	return maxi(roundi(attack.damage * frost.strike_factor), 1)


func get_bullet_loss(_part: int, damage: float) -> int:
	return maxi(roundi(damage * frost.bullet_factor), 1) if frost.bullet_factor > 0.0 else 0


func get_blast_loss(_part: int, factor: float, damage: float) -> int:
	if frost.blast_factor <= 0.0:
		return 0
	return maxi(roundi(damage * frost.blast_factor * factor), 1)


func is_broken() -> bool:
	return is_part_broken(0)


func on_state_changed(_part: int, previous: int) -> void:
	if is_broken() and previous > 0:
		set_solid(false)
		_broken_at_ms = NetManager.now_ms()
		set_process(true)


## Un bloque de hielo: azul claro translucido con un brillo; se agrieta segun pierde aguante y, roto,
## se deshace en trozos que caen.
func draw_trap(rect: Rect2) -> void:
	if is_broken():
		if _broken_at_ms < 0:
			return
		var age: float = float(NetManager.now_ms() - _broken_at_ms) / SHARDS_MS
		if age >= 1.0:
			return
		var width: float = rect.size.x / SHARD_COLUMNS
		for column: int in SHARD_COLUMNS:
			var drift: float = (column - (SHARD_COLUMNS - 1) * 0.5) * 10.0 * age
			var fall: float = SHARD_FALL * age * age * (1.0 + 0.15 * column)
			draw_rect(
				Rect2(
					rect.position.x + column * width + drift,
					rect.position.y + fall,
					width * 0.8,
					rect.size.y * 0.5,
				),
				Color(COLOR_FILL, COLOR_FILL.a * (1.0 - age)),
			)
		return
	draw_rect(rect, COLOR_FILL)
	draw_rect(
		Rect2(rect.position + Vector2(6.0, 5.0), Vector2(rect.size.x * 0.4, 4.0)),
		COLOR_SHINE,
	)
	draw_rect(rect.grow(-EDGE_WIDTH * 0.5), COLOR_EDGE, false, EDGE_WIDTH)
	# Una grieta mas por cada cuarto de aguante perdido.
	var lost: float = 1.0 - float(get_toughness(0)) / maxf(frost.toughness, 1.0)
	var cracks: int = clampi(ceili(lost * 4.0), 0, 3)
	for index: int in cracks:
		var x: float = rect.position.x + rect.size.x * (0.25 + 0.25 * index)
		var top: Vector2 = Vector2(x, rect.position.y + EDGE_WIDTH)
		var middle: Vector2 = top + Vector2(rect.size.x * 0.06, rect.size.y * 0.45)
		var bottom: Vector2 = middle + Vector2(-rect.size.x * 0.08, rect.size.y * 0.4)
		draw_polyline(PackedVector2Array([top, middle, bottom]), COLOR_CRACK, CRACK_WIDTH)
