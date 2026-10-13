extends GutTest
## StickmanView: dibuja la pose que se le da y, con hold_for, se queda clavada en la que se ve
## mientras sigue recibiendo la real; al soltarse la alcanza sin salto. Y el destello. Los frames se
## pasan a mano (_process) para que cada cuenta sea exacta.

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")
const FRAME: float = 1.0 / 120.0
## Del centro de la cadera a su extremo de abajo, de pie.
const HIP_HALF: float = 7.0

var _view: StickmanView = null


func before_each() -> void:
	_view = StickmanView.new()
	_view.setup(CONFIG, Color(0.2, 0.4, 1.0))
	add_child_autofree(_view)


## Pose de pie con la cadera en `hip` y todos los segmentos girados `turn`.
func _pose_at(hip: Vector2, turn: float = 0.0) -> PackedFloat32Array:
	var pose: PackedFloat32Array = StickmanPuppet.make_standing_pose(CONFIG, hip)
	for id: int in Segment.COUNT:
		pose[id * 3 + 2] = turn
	return pose


func _hip_of(pose: PackedFloat32Array) -> Vector2:
	return Vector2(pose[Segment.Id.HIP * 3], pose[Segment.Id.HIP * 3 + 1])


func _line(limb: int) -> Line2D:
	return _view.get_node(NodePath(LimbPath.NAMES[limb])) as Line2D


## El punto de la linea del torso que cae en la cadera (el ultimo: el extremo de abajo del hueso).
func _crotch() -> Vector2:
	return _line(LimbPath.Limb.TORSO).points[-1]


func test_set_pose_draws_it_at_once() -> void:
	assert_eq(_view.get_drawn_pose().size(), 0, "sin pose aun no hay nada dibujado")
	var pose: PackedFloat32Array = _pose_at(Vector2(100.0, -50.0), 0.3)
	_view.set_pose(pose)
	assert_eq(_view.get_drawn_pose(), pose)
	assert_true(_view.is_processing(), "las lineas se rehacen en el siguiente frame")
	_view._process(0.0)
	var hip_bottom: Vector2 = Vector2(100.0, -50.0) + Vector2(0.0, HIP_HALF).rotated(0.3)
	assert_almost_eq(_crotch(), hip_bottom, Vector2(0.001, 0.001))
	assert_almost_eq((_view.get_node("Head") as Node2D).rotation, 0.3, 0.0001)
	assert_false(_view.is_holding())
	assert_false(_view.is_catching_up())
	assert_false(_view.is_processing(), "sin pausa ni destello no gasta frames")
	# Una pose de otro tamano se ignora.
	_view.set_pose(PackedFloat32Array([1.0, 2.0, 3.0]))
	assert_eq(_view.get_drawn_pose(), pose)


func test_hold_keeps_the_drawn_pose_while_the_real_one_moves() -> void:
	var start: PackedFloat32Array = _pose_at(Vector2(0.0, 0.0))
	_view.set_pose(start)
	_view.hold_for(0.085)
	assert_true(_view.is_holding())
	assert_true(_view.is_processing())
	var held_frames: int = 0
	# El cuerpo se aleja 5 px por frame; la figura no se mueve mientras dura la pausa.
	for frame: int in 30:
		_view.set_pose(_pose_at(Vector2(5.0 * (frame + 1), 0.0)))
		_view._process(FRAME)
		if not _view.is_holding():
			break
		held_frames += 1
		assert_eq(_view.get_drawn_pose(), start, "frame %d: sigue clavada" % frame)
		assert_eq(
			_crotch(),
			Vector2(0.0, HIP_HALF),
			"frame %d: y las lineas, donde estaban" % frame,
		)
	assert_eq(held_frames, 10, "85 ms a 120 frames por segundo")
	assert_almost_eq(_view.get_hold_left(), 0.0, 0.0001)


func test_after_the_hold_the_view_catches_up_without_a_jump() -> void:
	_view.set_pose(_pose_at(Vector2.ZERO))
	_view.hold_for(0.085)
	var frame: int = 0
	while _view.is_holding():
		frame += 1
		_view.set_pose(_pose_at(Vector2(5.0 * frame, 0.0)))
		_view._process(FRAME)
	# El frame en que se suelta ya cuenta: la figura ha empezado a moverse hacia la pose real.
	var travelled: float = 5.0 * frame
	var last_x: float = _hip_of(_view.get_drawn_pose()).x
	assert_gt(last_x, 0.0, "al soltarse ya no esta en la pose clavada")
	assert_lt(last_x, travelled, "ni ha saltado a la real")
	var catch_frames: int = 1
	var worst_jump: float = last_x
	while _view.is_catching_up():
		frame += 1
		catch_frames += 1
		_view.set_pose(_pose_at(Vector2(5.0 * frame, 0.0)))
		_view._process(FRAME)
		var x: float = _hip_of(_view.get_drawn_pose()).x
		assert_gt(x, last_x, "nunca retrocede")
		worst_jump = maxf(worst_jump, x - last_x)
		last_x = x
	assert_lte(catch_frames, 6, "alcanza la pose real en pocos frames")
	assert_almost_eq(last_x, 5.0 * frame, 0.001, "y acaba justo sobre ella")
	assert_lt(worst_jump, travelled, "ningun salto mayor que lo que recorrio el cuerpo")
	assert_false(_view.is_processing(), "al acabar deja de gastar frames")
	# Y desde ahi, cada pose se dibuja tal cual.
	var after: PackedFloat32Array = _pose_at(Vector2(999.0, 1.0))
	_view.set_pose(after)
	assert_eq(_view.get_drawn_pose(), after)


func test_set_pose_order_within_a_frame_does_not_matter() -> void:
	# El stickman propio pone la pose antes del _process de la vista; el titere, despues.
	_view.set_pose(_pose_at(Vector2.ZERO))
	_view.hold_for(0.05)
	for frame: int in 3:
		_view._process(FRAME)
		_view.set_pose(_pose_at(Vector2(40.0, 0.0)))
		assert_eq(_hip_of(_view.get_drawn_pose()), Vector2.ZERO, "frame %d" % frame)


func test_a_second_hold_keeps_the_same_frozen_pose_and_the_longer_time() -> void:
	var start: PackedFloat32Array = _pose_at(Vector2.ZERO)
	_view.set_pose(start)
	_view.hold_for(0.1)
	_view.set_pose(_pose_at(Vector2(30.0, 0.0)))
	_view._process(0.05)
	_view.hold_for(0.02)
	assert_almost_eq(_view.get_hold_left(), 0.05, 0.0001, "una pausa mas corta no la acorta")
	_view.hold_for(0.08)
	assert_almost_eq(_view.get_hold_left(), 0.08, 0.0001, "una mas larga la alarga, sin sumarse")
	assert_eq(_view.get_drawn_pose(), start, "sobre la misma pose clavada")
	_view.hold_for(5.0)
	assert_almost_eq(_view.get_hold_left(), StickmanView.MAX_HOLD_SECONDS, 0.0001, "con tope")


func test_hold_during_the_blend_freezes_what_is_drawn_then() -> void:
	_view.set_pose(_pose_at(Vector2.ZERO))
	_view.hold_for(0.02)
	_view.set_pose(_pose_at(Vector2(60.0, 0.0)))
	_view._process(0.03)
	assert_false(_view.is_holding())
	assert_true(_view.is_catching_up())
	var mid_x: float = _hip_of(_view.get_drawn_pose()).x
	assert_between(mid_x, 1.0, 59.0)
	_view.hold_for(0.05)
	_view.set_pose(_pose_at(Vector2(200.0, 0.0)))
	_view._process(FRAME)
	assert_almost_eq(_hip_of(_view.get_drawn_pose()).x, mid_x, 0.001)


func test_rotations_blend_the_short_way() -> void:
	_view.set_pose(_pose_at(Vector2.ZERO, PI - 0.1))
	_view.hold_for(0.01)
	_view.set_pose(_pose_at(Vector2.ZERO, -PI + 0.1))
	_view._process(0.03)
	assert_true(_view.is_catching_up())
	var turn: float = _view.get_drawn_pose()[Segment.Id.CHEST * 3 + 2]
	assert_gt(absf(turn), PI - 0.11, "de 174 a -174 grados se va por 180, no por 0")


func test_hold_is_ignored_without_a_pose_or_without_time() -> void:
	_view.hold_for(0.1)
	assert_false(_view.is_holding(), "aun no hay nada dibujado que clavar")
	_view.set_pose(_pose_at(Vector2.ZERO))
	_view.hold_for(0.0)
	_view.hold_for(-1.0)
	assert_false(_view.is_holding())


func test_a_huge_frame_ends_hold_and_blend_at_once() -> void:
	_view.set_pose(_pose_at(Vector2.ZERO))
	_view.hold_for(0.1)
	var real: PackedFloat32Array = _pose_at(Vector2(300.0, 0.0))
	_view.set_pose(real)
	_view._process(1.0)
	assert_false(_view.is_catching_up())
	assert_eq(_view.get_drawn_pose(), real)


func test_flash_goes_towards_white_and_comes_back() -> void:
	_view.set_pose(_pose_at(Vector2.ZERO))
	var torso: Line2D = _line(LimbPath.Limb.TORSO)
	var head: Polygon2D = _view.get_node("Head") as Polygon2D
	var torso_color: Color = torso.default_color
	var head_color: Color = head.color
	_view.flash_for(0.05)
	assert_true(_view.is_flashing())
	assert_gt(torso.default_color.r, torso_color.r + 0.3, "el torso se aclara")
	assert_gt(head.color.g, head_color.g + 0.2, "y la cabeza")
	_view._process(0.025)
	assert_between(torso.default_color.r, torso_color.r + 0.05, 0.9)
	_view._process(0.03)
	assert_false(_view.is_flashing())
	assert_eq(torso.default_color, torso_color, "vuelve a su color exacto")
	assert_eq(head.color, head_color)
	assert_false(_view.is_processing())
	# El destello no mueve nada ni clava la figura.
	assert_false(_view.is_holding())
