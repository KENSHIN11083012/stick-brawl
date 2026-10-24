extends Scenario
## Golpes en todo el cuerpo (sub-fase P4): brazos y piernas reciben golpes y balas, y un golpe sin
## apuntar alcanza a un rival tumbado. El atacante es un stickman simulado que ataca con su entrada
## (jab, sin apuntar: en horizontal hacia donde mira); la victima es un titere (StickmanPuppet, como
## el jugador de otro PC) al que el escenario le pone la pose, asi cada caso es exacto. Solo se
## cuentan las propuestas de golpe del atacante (Stickman.hit_proposed), como en `punch`.
##   lying      victima tumbada en el suelo delante: todo su cuerpo queda por debajo de la capsula
##              del pecho, y cada jab la alcanza (la capsula baja)
##   arm        victima de pie fuera del alcance, con un antebrazo estirado hacia el atacante y dentro:
##              cada jab da en ese antebrazo
##   air        victima de pie a AIR_DISTANCE, sin nada dentro del alcance: ningun jab cuenta
##   shots      rayos de bala (Hitscan.cast): a la altura de la espinilla dan en una pierna y a la
##              del antebrazo estirado, en el brazo; los dos cuentan como disparo al jugador
## Semilla par: el atacante mira a la izquierda.

signal stepped

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")
const ATTACKER: int = 0
const VICTIM: int = 1
const FLOOR_RECT: Rect2 = Rect2(-1200.0, 0.0, 2400.0, 48.0)
const HIP_START: Vector2 = Vector2(0.0, -56.0)
const SETTLE_TICKS: int = 360
const JABS: int = 3
const PRESS_TICKS: int = 2
const JAB_GAP_TICKS: int = 60
## Distancias (px, en horizontal desde el centro del atacante hasta la cadera de la victima).
const LYING_DISTANCE: float = 70.0
const ARM_DISTANCE: float = 130.0
const AIR_DISTANCE: float = 160.0
const SHOT_DISTANCE: float = 300.0
## El antebrazo estirado: a tantos px de la cadera, hacia el atacante, a la altura del pecho.
const ARM_REACH: float = 70.0
const SHOT_RANGE: float = 1000.0
const LEG_SEGMENTS: Array[int] = [
	Segment.Id.THIGH_NEAR,
	Segment.Id.SHIN_NEAR,
	Segment.Id.THIGH_FAR,
	Segment.Id.SHIN_FAR,
]

var _attacker: Stickman = null
var _input: PlayerInput = PlayerInput.new()
var _victim: StickmanPuppet = null
var _side: int = 1
var _proposals: int = 0
var _problems: PackedStringArray = PackedStringArray()


func max_ticks() -> int:
	return 3000


func setup() -> void:
	_side = -1 if seed_value % 2 == 0 else 1
	add_static_box(FLOOR_RECT)
	frame_camera(Rect2(Vector2(-600.0, -400.0), Vector2(1200.0, 500.0)))
	_attacker = spawn_stickman(CONFIG, HIP_START, ATTACKER)
	_attacker.input = _input
	_attacker.set_facing(_side)
	_attacker.hit_proposed.connect(_on_hit_proposed)
	_victim = StickmanPuppet.create(
		CONFIG,
		VICTIM,
		HIP_START + Vector2(_side * 600.0, 0.0),
		Color.WHITE,
	)
	get_world_slot("Players").add_child(_victim)
	metrics["side"] = _side
	_run()


func step(_tick: int) -> void:
	if is_done():
		return
	_input.end_tick()
	stepped.emit()


func _run() -> void:
	await _wait(SETTLE_TICKS)
	await _check_lying()
	await _check_arm()
	await _check_air()
	await _check_shots()
	finish(_problems.is_empty(), "; ".join(_problems))

# --- Casos ---


func _check_lying() -> void:
	_set_victim_pose(_lying_pose(_victim_hip_x(LYING_DISTANCE)))
	await _wait(2)
	# El caso solo vale si toda la victima queda por debajo de la capsula del pecho.
	var chest_bottom: float = _attacker.get_hitbox_origin().y + _jab().hitbox_radius
	var victim_top: float = INF
	for hurtbox: Hurtbox in _victim.get_hurtboxes():
		victim_top = minf(victim_top, hurtbox.global_position.y - CONFIG.radii[hurtbox.segment_id])
	metrics["lying_gap_px"] = snappedf(victim_top - chest_bottom, 0.1)
	_expect(
		victim_top > chest_bottom,
		"la victima tumbada llega a la altura del pecho: el caso no prueba nada",
	)
	var hits: int = await _jab_times(LYING_DISTANCE, _lying_pose)
	metrics["lying_hits"] = hits
	_expect(hits == JABS, "a un rival tumbado le dieron %d de %d jabs sin apuntar" % [hits, JABS])


func _check_arm() -> void:
	var hits: int = await _jab_times(ARM_DISTANCE, _arm_pose)
	metrics["arm_hits"] = hits
	_expect(hits == JABS, "en el antebrazo estirado dieron %d de %d jabs" % [hits, JABS])


func _check_air() -> void:
	var hits: int = await _jab_times(AIR_DISTANCE, _standing_pose)
	metrics["air_hits"] = hits
	_expect(hits == 0, "%d jabs al aire, a %.0f px, contaron como golpe" % [hits, AIR_DISTANCE])


func _check_shots() -> void:
	var hip_x: float = _victim_hip_x(SHOT_DISTANCE)
	_set_victim_pose(_arm_pose(hip_x))
	await _wait(2)
	var space: PhysicsDirectSpaceState2D = _attacker.get_world_2d().direct_space_state
	var exclude: Array[RID] = Hitscan.get_hurtbox_rids(_attacker)
	var start_x: float = _attacker.get_center().x
	var shin_y: float = _pose_point(_arm_pose(hip_x), Segment.Id.SHIN_NEAR).y
	var arm_y: float = _pose_point(_arm_pose(hip_x), Segment.Id.FOREARM_NEAR).y
	var leg_hit: int = _segment_hit(space, Vector2(start_x, shin_y), exclude)
	var arm_hit: int = _segment_hit(space, Vector2(start_x, arm_y), exclude)
	metrics["shot_leg_segment"] = leg_hit
	metrics["shot_arm_segment"] = arm_hit
	_expect(
		LEG_SEGMENTS.has(leg_hit),
		"una bala a la altura de la espinilla no da en una pierna (%d)" % leg_hit,
	)
	_expect(
		arm_hit == Segment.Id.FOREARM_NEAR,
		"una bala al antebrazo estirado no da en el (%d)" % arm_hit,
	)
	for y: float in [shin_y, arm_y]:
		var result: Hitscan.Result = Hitscan.cast(
			space,
			Vector2(start_x, y),
			Vector2(_side, 0.0),
			SHOT_RANGE,
			exclude,
		)
		_expect(
			result.victim_id == VICTIM,
			"el disparo a y=%.0f no cuenta como disparo al jugador" % y,
		)

# --- Ataques ---


## Recoloca a la victima (pose de `pose_at`, a `distance` del atacante) antes de cada jab, porque cada
## jab empuja al atacante hacia delante, y cuenta los jabs que proponen un golpe a la victima.
func _jab_times(distance: float, pose_at: Callable) -> int:
	var hits: int = 0
	for jab: int in JABS:
		var pose: PackedFloat32Array = pose_at.call(_victim_hip_x(distance))
		_set_victim_pose(pose)
		await _wait(2)
		var before: int = _proposals
		_input.set_held(&"attack", true)
		await _wait(PRESS_TICKS)
		_input.set_held(&"attack", false)
		await _wait(JAB_GAP_TICKS)
		if _proposals > before:
			hits += 1
	return hits


func _jab() -> AttackData:
	return ContentDB.get_attack(ContentDB.ATTACK_JAB)


func _on_hit_proposed(proposal: HitProposal) -> void:
	if proposal.victim_id == VICTIM:
		_proposals += 1

# --- Poses de la victima ---


func _victim_hip_x(distance: float) -> float:
	return _attacker.get_hitbox_origin().x + _side * distance


func _standing_pose(hip_x: float) -> PackedFloat32Array:
	return StickmanPuppet.make_standing_pose(CONFIG, Vector2(hip_x, HIP_START.y))


## De pie, con el antebrazo cercano en horizontal, ARM_REACH px por delante de la cadera (hacia el
## atacante) y a la altura del pecho. Las demas partes, como de pie.
func _arm_pose(hip_x: float) -> PackedFloat32Array:
	var pose: PackedFloat32Array = _standing_pose(hip_x)
	var chest: Vector2 = _pose_point(pose, Segment.Id.CHEST)
	var at: int = Segment.Id.FOREARM_NEAR * 3
	pose[at] = hip_x - _side * ARM_REACH
	pose[at + 1] = chest.y
	pose[at + 2] = PI * 0.5
	return pose


## Tumbada en el suelo: la pose de pie girada un cuarto de vuelta sobre la cadera y apoyada en el
## suelo, con la cabeza hacia el lado contrario al atacante.
func _lying_pose(hip_x: float) -> PackedFloat32Array:
	var standing: PackedFloat32Array = _standing_pose(hip_x)
	var hip: Vector2 = _pose_point(standing, Segment.Id.HIP)
	var turn: float = PI * 0.5 * _side
	var pose: PackedFloat32Array = standing.duplicate()
	var lowest: float = -INF
	for id: int in Segment.COUNT:
		var point: Vector2 = hip + (_pose_point(standing, id) - hip).rotated(turn)
		pose[id * 3] = point.x
		pose[id * 3 + 1] = point.y
		pose[id * 3 + 2] = standing[id * 3 + 2] + turn
		lowest = maxf(lowest, point.y + CONFIG.radii[id])
	# Que lo mas bajo toque el suelo (y = 0).
	for id: int in Segment.COUNT:
		pose[id * 3 + 1] -= lowest
	return pose


func _pose_point(pose: PackedFloat32Array, id: int) -> Vector2:
	return Vector2(pose[id * 3], pose[id * 3 + 1])


func _set_victim_pose(pose: PackedFloat32Array) -> void:
	_victim.set_pose(pose)


## Segmento del primer hurtbox de la victima que corta un rayo horizontal hacia ella, o -1.
func _segment_hit(space: PhysicsDirectSpaceState2D, origin: Vector2, exclude: Array[RID]) -> int:
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
		origin,
		origin + Vector2(_side * SHOT_RANGE, 0.0),
		Layers.HURTBOX,
		exclude,
	)
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var found: Dictionary = space.intersect_ray(query)
	var hurtbox: Hurtbox = found.get("collider") as Hurtbox if not found.is_empty() else null
	if hurtbox == null or hurtbox.player_id != VICTIM:
		return -1
	return hurtbox.segment_id

# --- Ayudas ---


func _wait(ticks: int) -> void:
	for tick: int in ticks:
		await stepped


func _expect(condition: bool, problem: String) -> void:
	if not condition:
		_problems.append(problem)
