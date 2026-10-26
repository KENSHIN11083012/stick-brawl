extends GutTest

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")

var _controller: AttackController
var _input: PlayerInput
var _jab: AttackData
var _strong: AttackData


func before_each() -> void:
	# Aqui se prueba la logica de fases y poses base: los ataques van sin la animacion del golpe
	# (AttackData "Animacion"), que se prueba en test_attack_style.gd.
	_jab = _plain(ContentDB.get_attack(ContentDB.ATTACK_JAB))
	_strong = _plain(ContentDB.get_attack(ContentDB.ATTACK_STRONG_PUNCH))
	_controller = AttackController.new()
	_controller.setup(_jab, _strong)
	_input = PlayerInput.new()


func _plain(attack: AttackData) -> AttackData:
	var copy: AttackData = attack.duplicate() as AttackData
	copy.windup_chest_degrees = 0.0
	copy.strike_chest_degrees = 0.0
	copy.swing_arc_degrees = 0.0
	copy.counter_arm_degrees = 0.0
	copy.air_leg_degrees = 0.0
	copy.alternate_arms = false
	return copy


func test_nothing_happens_without_pressing() -> void:
	_idle(50)
	assert_eq(_controller.phase, AttackController.Phase.IDLE)
	assert_eq(_controller.attack_seq, 0)
	assert_eq(_controller.get_attack_id(), AttackData.NO_ID)
	assert_false(_controller.is_attacking())
	assert_false(_controller.is_hitbox_active())
	assert_eq(_controller.get_pose_stage(), AttackController.PoseStage.NONE)


func test_a_tap_starts_a_jab_on_the_release_tick() -> void:
	_hold(3)
	assert_false(_controller.is_attacking(), "mientras se mantiene no sale nada")
	_tick(false)
	assert_true(_controller.is_attacking())
	assert_eq(_controller.phase, AttackController.Phase.STARTUP)
	assert_eq(_controller.get_attack_id(), ContentDB.ATTACK_JAB)
	assert_eq(_controller.attack_seq, 1)


func test_jab_phases_last_what_the_data_says() -> void:
	_tap()
	var counts: Dictionary[int, int] = _run_attack()
	assert_eq(counts[AttackController.Phase.STARTUP], _jab.startup_ticks)
	assert_eq(counts[AttackController.Phase.ACTIVE], _jab.active_ticks)
	assert_eq(counts[AttackController.Phase.RECOVERY], _jab.recovery_ticks)
	assert_false(_controller.is_attacking(), "al terminar vuelve a no atacar")
	assert_eq(_controller.get_attack_id(), AttackData.NO_ID)


func test_strong_punch_phases_last_what_the_data_says() -> void:
	_tap(_strong.charge_ticks)
	assert_eq(_controller.get_attack_id(), ContentDB.ATTACK_STRONG_PUNCH)
	var counts: Dictionary[int, int] = _run_attack()
	assert_eq(counts[AttackController.Phase.STARTUP], _strong.startup_ticks)
	assert_eq(counts[AttackController.Phase.ACTIVE], _strong.active_ticks)
	assert_eq(counts[AttackController.Phase.RECOVERY], _strong.recovery_ticks)


func test_hold_length_picks_the_attack() -> void:
	_tap(_strong.charge_ticks - 1)
	assert_eq(_controller.get_attack_id(), ContentDB.ATTACK_JAB, "35 ticks: todavia es un jab")
	_idle(200)
	_tap(_strong.charge_ticks)
	assert_eq(_controller.get_attack_id(), ContentDB.ATTACK_STRONG_PUNCH, "36 ticks: golpe fuerte")
	_idle(200)
	_tap(_strong.charge_ticks + 100)
	assert_eq(_controller.get_attack_id(), ContentDB.ATTACK_STRONG_PUNCH, "mas tiempo: igual")
	_idle(200)
	_tap(1)
	assert_eq(_controller.get_attack_id(), ContentDB.ATTACK_JAB, "un toque de un tick")


func test_holding_without_releasing_never_attacks() -> void:
	_hold(_strong.charge_ticks - 1)
	assert_true(_controller.is_charging())
	assert_false(_controller.is_charged())
	_hold(1)
	assert_true(_controller.is_charged(), "a los 36 ticks ya esta cargado")
	_hold(300)
	assert_eq(_controller.attack_seq, 0)
	assert_false(_controller.is_attacking())
	assert_eq(_controller.get_pose_stage(), AttackController.PoseStage.PREP, "se le ve cargar")
	assert_eq(_controller.get_held_ticks(), _strong.charge_ticks + 300)


func test_hitbox_is_active_exactly_the_active_ticks() -> void:
	_tap()
	assert_eq(_count_active(), _jab.active_ticks)
	_idle(100)
	_tap(_strong.charge_ticks)
	assert_eq(_count_active(), _strong.active_ticks)


func test_jab_cooldown_counts_from_the_start() -> void:
	_tap()
	assert_eq(_controller.get_cooldown_left(), _jab.cooldown_ticks)
	assert_eq(_ticks_until_next_attack(), _jab.cooldown_ticks)
	assert_eq(_controller.get_attack_id(), ContentDB.ATTACK_JAB)
	assert_eq(_controller.attack_seq, 2)
	# Y otra vez igual: los jabs encadenados salen cada 36 ticks.
	assert_eq(_ticks_until_next_attack(), _jab.cooldown_ticks)
	assert_eq(_controller.attack_seq, 3)


func test_strong_punch_cooldown_counts_from_the_start() -> void:
	_tap(_strong.charge_ticks)
	assert_eq(_ticks_until_next_attack(), _strong.cooldown_ticks)
	assert_eq(_controller.get_attack_id(), ContentDB.ATTACK_JAB, "lo que sale despues es un jab")


func test_a_release_during_cooldown_is_not_saved_for_later() -> void:
	_tap()
	_idle(5)
	_tap()
	_idle(4)
	_tap()
	_idle(300)
	assert_eq(_controller.attack_seq, 1, "los toques durante el ataque y el cooldown se pierden")
	_tap()
	assert_eq(_controller.attack_seq, 2, "pasado el cooldown vuelve a atacar")


func test_a_charge_started_during_cooldown_counts() -> void:
	_tap()
	# Se vuelve a pulsar enseguida y se suelta cuando ya paso el cooldown del jab y la carga.
	_tap(_strong.charge_ticks + 2)
	assert_eq(_controller.attack_seq, 2)
	assert_eq(_controller.get_attack_id(), ContentDB.ATTACK_STRONG_PUNCH)


func test_being_stunned_cancels_the_attack() -> void:
	_tap()
	_idle(_jab.startup_ticks)
	assert_true(_controller.is_hitbox_active())
	_tick(false, true)
	assert_false(_controller.is_attacking())
	assert_false(_controller.is_hitbox_active())
	assert_eq(_controller.get_attack_id(), AttackData.NO_ID)
	assert_eq(_controller.get_pose_stage(), AttackController.PoseStage.NONE)


func test_cannot_attack_while_stunned() -> void:
	for round_index: int in 20:
		_tick(true, true)
		_tick(true, true)
		_tick(false, true)
	assert_eq(_controller.attack_seq, 0)
	assert_false(_controller.is_charging())


func test_charge_is_lost_when_stunned() -> void:
	_hold(_strong.charge_ticks + 10)
	_tick(true, true)
	assert_eq(_controller.get_held_ticks(), 0)
	# Sigue manteniendo al terminar el aturdimiento: cuenta desde ahi, asi que al soltar sale un jab.
	_hold(5)
	_tick(false)
	assert_eq(_controller.get_attack_id(), ContentDB.ATTACK_JAB)


func test_releasing_while_stunned_does_nothing_afterwards() -> void:
	_hold(10)
	_tick(true, true)
	_tick(false, true)
	_idle(10)
	assert_eq(_controller.attack_seq, 0)


func test_cooldown_keeps_running_while_stunned() -> void:
	_tap()
	for tick: int in _jab.cooldown_ticks - 1:
		_tick(false, true)
	assert_eq(_controller.get_cooldown_left(), 1)
	_tick(false, true)
	assert_eq(_controller.get_cooldown_left(), 0)
	_tap()
	assert_eq(_controller.attack_seq, 2)


func test_attack_seq_wraps_inside_sixteen_bits_and_skips_zero() -> void:
	_controller.attack_seq = AttackController.SEQ_MAX - 1
	_tap()
	assert_eq(_controller.attack_seq, AttackController.SEQ_MAX)
	_idle(100)
	_tap()
	assert_eq(_controller.attack_seq, 1, "el 0 significa 'ningun ataque todavia'")


func test_pose_stages_follow_the_attack() -> void:
	_tap()
	var stages: Dictionary[int, int] = {
		AttackController.PoseStage.NONE: 0,
		AttackController.PoseStage.PREP: 0,
		AttackController.PoseStage.STRIKE: 0,
	}
	var order: Array[int] = []
	while _controller.is_attacking():
		var stage: int = _controller.get_pose_stage()
		stages[stage] += 1
		if order.is_empty() or order[-1] != stage:
			order.append(stage)
		_tick(false)
	# La pose de golpe empieza con el ataque (el brazo sale ya en la preparacion) y dura hasta
	# `strike_pose_ticks` despues del primer tick activo.
	assert_eq(stages[AttackController.PoseStage.PREP], 0)
	assert_eq(
		stages[AttackController.PoseStage.STRIKE],
		_jab.startup_ticks + _jab.strike_pose_ticks,
	)
	assert_eq(
		stages[AttackController.PoseStage.NONE],
		_jab.get_total_ticks() - _jab.startup_ticks - _jab.strike_pose_ticks,
	)
	assert_eq(
		order,
		[AttackController.PoseStage.STRIKE, AttackController.PoseStage.NONE] as Array[int],
	)


func test_pose_is_untouched_when_not_attacking() -> void:
	var base: PackedFloat32Array = PoseLibrary.run(1.0)
	assert_eq(_controller.apply_pose(base, true), base)
	assert_eq(_controller.get_muscle_scales(CONFIG).size(), 0, "ningun musculo acelerado")


func test_a_quick_tap_does_not_show_the_charge_pose() -> void:
	_hold(AttackController.CHARGE_POSE_DELAY_TICKS)
	assert_true(_controller.is_charging())
	assert_eq(
		_controller.get_pose_stage(),
		AttackController.PoseStage.NONE,
		"aun no recoge el brazo",
	)
	_hold(1)
	assert_eq(_controller.get_pose_stage(), AttackController.PoseStage.PREP)


func test_attack_pose_replaces_the_whole_body_when_standing() -> void:
	_hold(AttackController.CHARGE_POSE_DELAY_TICKS + 1)
	var pose: PackedFloat32Array = _controller.apply_pose(PoseLibrary.stand(), true)
	assert_eq(pose, PoseLibrary.attack_prep(PoseLibrary.AttackPose.PUNCH), "cargando: preparacion")
	_tick(false)
	pose = _controller.apply_pose(PoseLibrary.stand(), true)
	assert_eq(pose, PoseLibrary.attack_strike(PoseLibrary.AttackPose.PUNCH), "al soltar: golpe")
	_idle(_jab.startup_ticks)
	pose = _controller.apply_pose(PoseLibrary.stand(), true)
	assert_eq(pose, PoseLibrary.attack_strike(PoseLibrary.AttackPose.PUNCH), "activo: golpe")


func test_striking_arm_is_faster_only_during_the_strike_pose() -> void:
	_hold(4)
	assert_eq(_controller.get_muscle_scales(CONFIG).size(), 0, "cargando no se acelera nada")
	_tick(false)
	var scales: PackedFloat32Array = _controller.get_muscle_scales(CONFIG)
	assert_eq(scales.size(), Segment.COUNT)
	for id: int in Segment.COUNT:
		# Desde P6c al brazo que golpea lo lleva Stickman (musculos sueltos, 0) y pecho y cadera se
		# lanzan hacia el golpe (attack_lean_speed).
		var expected: float = 1.0
		if id == Segment.Id.UPPER_ARM_NEAR or id == Segment.Id.FOREARM_NEAR:
			expected = 0.0
		elif PoseLibrary.LEAN_SEGMENTS.has(id):
			expected = CONFIG.attack_lean_speed
		assert_almost_eq(scales[id], expected, 0.0001, "%s" % Segment.NAMES[id])
	_idle(_jab.startup_ticks + _jab.strike_pose_ticks)
	assert_true(_controller.is_attacking(), "sigue en recuperacion")
	assert_eq(_controller.get_muscle_scales(CONFIG).size(), 0, "pasada la pose de golpe, normal")


func test_attack_pose_keeps_the_legs_when_running() -> void:
	_tap()
	_idle(_jab.startup_ticks)
	var base: PackedFloat32Array = PoseLibrary.run(1.0)
	var strike: PackedFloat32Array = PoseLibrary.attack_strike(PoseLibrary.AttackPose.PUNCH)
	var pose: PackedFloat32Array = _controller.apply_pose(base, false)
	for id: int in [
		Segment.Id.THIGH_NEAR,
		Segment.Id.SHIN_NEAR,
		Segment.Id.THIGH_FAR,
		Segment.Id.SHIN_FAR,
	]:
		assert_eq(pose[id], base[id], "%s sigue corriendo" % Segment.NAMES[id])
	for id: int in [
		Segment.Id.CHEST,
		Segment.Id.HIP,
		Segment.Id.UPPER_ARM_NEAR,
		Segment.Id.FOREARM_NEAR,
		Segment.Id.UPPER_ARM_FAR,
		Segment.Id.FOREARM_FAR,
	]:
		assert_eq(pose[id], strike[id], "%s golpea" % Segment.NAMES[id])
	assert_eq(base, PoseLibrary.run(1.0), "la pose de partida no se modifica")


func test_no_input_and_no_attacks_do_nothing() -> void:
	_controller.update(null, false)
	assert_false(_controller.is_attacking())
	var empty: AttackController = AttackController.new()
	_input.set_held(&"attack", true)
	empty.update(_input, false)
	_input.set_held(&"attack", false)
	empty.update(_input, false)
	assert_eq(empty.attack_seq, 0, "sin ataques configurados no hay nada que disparar")
	assert_false(empty.is_attacking())


## Un tick con el boton pulsado o suelto.
func _tick(held: bool, blocked: bool = false) -> void:
	_input.end_tick()
	_input.set_held(&"attack", held)
	_controller.update(_input, blocked)


func _hold(ticks: int) -> void:
	for tick: int in ticks:
		_tick(true)


func _idle(ticks: int) -> void:
	for tick: int in ticks:
		_tick(false)


## Mantiene el boton `held_ticks` ticks y lo suelta: el ultimo tick es el de soltar.
func _tap(held_ticks: int = 2) -> void:
	_hold(held_ticks)
	_tick(false)


## Con un ataque recien disparado, deja pasar ticks hasta que termina y cuenta los de cada fase.
func _run_attack() -> Dictionary[int, int]:
	var counts: Dictionary[int, int] = {
		AttackController.Phase.STARTUP: 0,
		AttackController.Phase.ACTIVE: 0,
		AttackController.Phase.RECOVERY: 0,
	}
	while _controller.is_attacking():
		counts[_controller.phase] += 1
		_tick(false)
	return counts


func _count_active() -> int:
	var active: int = 0
	while _controller.is_attacking():
		if _controller.is_hitbox_active():
			active += 1
		_tick(false)
	return active


## Con un ataque recien disparado, machaca el boton (pulsar un tick, soltar el siguiente) y devuelve
## cuantos ticks pasan hasta que se dispara el ataque siguiente.
func _ticks_until_next_attack() -> int:
	var seq: int = _controller.attack_seq
	var ticks: int = 0
	while _controller.attack_seq == seq and ticks < 1000:
		ticks += 1
		_tick(ticks % 2 == 1)
	return ticks
