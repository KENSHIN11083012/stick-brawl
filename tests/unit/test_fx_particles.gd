extends GutTest
## FxParticles: tipos de rafaga, tope de particulas vivas, caducidad y azar con semilla. Lo que se ve
## lo juzga una captura; aqui, las cuentas.

const STEP: float = 1.0 / 120.0

var _particles: FxParticles = null


func before_each() -> void:
	_particles = FxParticles.new()
	add_child_autofree(_particles)
	_particles.set_seed(7)


func test_starts_empty_with_one_draw_node() -> void:
	assert_eq(_particles.get_live_count(), 0)
	assert_eq(_particles.get_child_count(), 0, "no crea nodos hijos")
	assert_eq(_particles.multimesh.instance_count, FxParticles.MAX_PARTICLES)
	assert_eq(_particles.multimesh.visible_instance_count, 0)
	assert_not_null(_particles.texture)
	assert_eq(String(_particles.name), "Particles")


func test_every_kind_emits_particles() -> void:
	for kind: StringName in [&"hit_light", &"hit_heavy", &"ko", &"dust", &"spawn", &"smoke"]:
		assert_true(FxParticles.KINDS.has(kind), "%s es un tipo" % kind)
	for kind: StringName in FxParticles.KINDS:
		var before: int = _particles.get_live_count()
		var emitted: int = _particles.burst(kind, Vector2(100.0, -50.0), Color(1.0, 0.85, 0.2))
		assert_gt(emitted, 0, "%s emite" % kind)
		assert_eq(_particles.get_live_count(), before + emitted)
		assert_eq(_particles.get_burst_count(kind), 1)
	assert_eq(_particles.get_total_bursts(), FxParticles.KINDS.size())
	assert_eq(_particles.get_emitted_count(), _particles.get_live_count())
	assert_string_contains(_particles.describe_bursts(), "dust=1 smoke=1 spawn=1 hit_light=1")


func test_everyday_bursts_are_small_and_only_the_ko_is_big() -> void:
	var counts: Dictionary[StringName, int] = { }
	for kind: StringName in FxParticles.KINDS:
		counts[kind] = _particles.burst(kind, Vector2.ZERO, Color.WHITE)
		_particles.clear()
	gut.p("particulas por rafaga: %s" % str(counts))
	assert_between(counts[FxParticles.KIND_DUST], 3, 6, "el polvo son 3-6 particulas")
	assert_eq(counts[FxParticles.KIND_DUST], FxParticles.DUST_COUNT)
	assert_between(counts[FxParticles.KIND_SMOKE], 3, 6, "el humo de un ataque, tambien")
	assert_eq(counts[FxParticles.KIND_SMOKE], FxParticles.SMOKE_COUNT)
	assert_lte(counts[FxParticles.KIND_SPAWN], 10, "el anillo de aparicion es pequeno")
	assert_eq(counts[FxParticles.KIND_SPAWN], FxParticles.SPAWN_COUNT)
	assert_lte(counts[FxParticles.KIND_HIT_LIGHT], 6)
	assert_gte(
		counts[FxParticles.KIND_HIT_HEAVY],
		2 * counts[FxParticles.KIND_HIT_LIGHT],
		"un golpe fuerte echa claramente mas chispas que uno flojo",
	)
	assert_gte(
		counts[FxParticles.KIND_KO],
		2 * counts[FxParticles.KIND_HIT_HEAVY],
		"el KO es el unico estallido grande",
	)
	assert_lte(counts[FxParticles.KIND_KO], 32)
	assert_gte(
		FxParticles.MAX_PARTICLES,
		4 * counts[FxParticles.KIND_KO],
		"en el tope caben 4 KO a la vez",
	)
	assert_lte(FxParticles.MAX_PARTICLES, 200)
	assert_lte(FxParticles.DUST_ALPHA, 0.35, "el polvo es casi transparente")


func test_dust_is_short_lived() -> void:
	_particles.burst(FxParticles.KIND_DUST, Vector2.ZERO, Color.WHITE)
	var ticks: int = 0
	while _particles.get_live_count() > 0 and ticks < 600:
		_particles.step(STEP)
		ticks += 1
	assert_lte(ticks, 37, "una bocanada de polvo no dura mas de 0.3 s")
	_particles.burst(FxParticles.KIND_SMOKE, Vector2.ZERO, Color.RED, Vector2.RIGHT)
	ticks = 0
	while _particles.get_live_count() > 0 and ticks < 600:
		_particles.step(STEP)
		ticks += 1
	assert_lte(ticks, 40, "el humo de un ataque, un tercio de segundo")
	_particles.burst(FxParticles.KIND_SPAWN, Vector2.ZERO, Color.WHITE)
	ticks = 0
	while _particles.get_live_count() > 0 and ticks < 600:
		_particles.step(STEP)
		ticks += 1
	assert_lte(ticks, 40, "el anillo de aparicion, un tercio de segundo")


func test_unknown_kind_and_bad_position_emit_nothing() -> void:
	assert_eq(_particles.burst(&"no_existe", Vector2.ZERO, Color.WHITE), 0)
	assert_eq(_particles.burst(&"", Vector2.ZERO, Color.WHITE), 0)
	assert_eq(_particles.burst(FxParticles.KIND_KO, Vector2(NAN, 0.0), Color.WHITE), 0)
	assert_eq(_particles.burst(FxParticles.KIND_KO, Vector2(INF, 0.0), Color.WHITE), 0)
	assert_eq(_particles.get_unknown_burst_count(), 4)
	assert_eq(_particles.get_live_count(), 0)
	assert_eq(_particles.get_total_bursts(), 0)
	assert_eq(_particles.get_burst_count(&"no_existe"), 0)
	# Una direccion no finita se trata como "sin direccion".
	assert_gt(
		_particles.burst(FxParticles.KIND_HIT_LIGHT, Vector2.ZERO, Color.WHITE, Vector2(NAN, 1.0)),
		0,
	)


func test_live_particles_never_exceed_the_cap() -> void:
	var worst: int = 0
	for index: int in 60:
		_particles.burst(FxParticles.KIND_KO, Vector2(float(index), 0.0), Color.WHITE)
		worst = maxi(worst, _particles.get_live_count())
	assert_eq(worst, FxParticles.MAX_PARTICLES, "la avalancha llena el tope y no lo pasa")
	assert_eq(_particles.get_peak_live(), FxParticles.MAX_PARTICLES)
	assert_gt(_particles.get_dropped_count(), 0, "lo que no cabe se descarta")
	assert_eq(
		_particles.get_emitted_count(),
		FxParticles.MAX_PARTICLES,
		"solo cuenta como emitido lo que salio",
	)
	# Con el tope lleno, una rafaga mas no emite nada y sigue contando como pedida.
	var bursts: int = _particles.get_total_bursts()
	assert_eq(_particles.burst(FxParticles.KIND_DUST, Vector2.ZERO, Color.WHITE), 0)
	assert_eq(_particles.get_total_bursts(), bursts + 1)
	# Cuando caducan vuelve a haber sitio.
	for tick: int in 240:
		_particles.step(STEP)
	assert_eq(_particles.get_live_count(), 0)
	assert_gt(_particles.burst(FxParticles.KIND_DUST, Vector2.ZERO, Color.WHITE), 0)


func test_every_particle_expires() -> void:
	for kind: StringName in FxParticles.KINDS:
		_particles.burst(kind, Vector2.ZERO, Color.WHITE, Vector2.RIGHT)
	var live_before: int = _particles.get_live_count()
	var ticks: int = 0
	while _particles.get_live_count() > 0 and ticks < 600:
		_particles.step(STEP)
		ticks += 1
	assert_eq(_particles.get_live_count(), 0, "de %d no queda ninguna" % live_before)
	# Desde P6b las que mas duran son las manchas (FxParticles.SPLAT_MAX_LIFE, 1.4 s).
	var longest: int = ceili(FxParticles.SPLAT_MAX_LIFE / STEP) + 1
	assert_lte(ticks, longest, "la que mas dura (una mancha) no pasa de SPLAT_MAX_LIFE")
	gut.p("la ultima particula caduco a los %d ticks" % ticks)


func test_particles_move_and_fall() -> void:
	_particles.burst(FxParticles.KIND_HIT_LIGHT, Vector2(10.0, 20.0), Color.WHITE, Vector2.RIGHT)
	var count: int = _particles.get_live_count()
	for index: int in count:
		assert_eq(_particles.get_particle_position(index), Vector2(10.0, 20.0))
	for tick: int in 6:
		_particles.step(STEP)
	var to_the_right: int = 0
	for index: int in _particles.get_live_count():
		if _particles.get_particle_position(index).x > 10.0:
			to_the_right += 1
	assert_eq(
		to_the_right,
		_particles.get_live_count(),
		"las chispas van hacia la direccion pedida",
	)
	assert_eq(_particles.get_particle_position(-1), Vector2.INF)
	assert_eq(_particles.get_particle_position(_particles.get_live_count()), Vector2.INF)


func test_a_frame_hitch_does_not_teleport_particles() -> void:
	_particles.burst(FxParticles.KIND_KO, Vector2.ZERO, Color.WHITE)
	_particles.step(5.0)
	assert_gt(_particles.get_live_count(), 0, "un tiron de 5 s cuenta como un paso corto")
	var farthest: float = 0.0
	for index: int in _particles.get_live_count():
		farthest = maxf(farthest, _particles.get_particle_position(index).length())
	assert_lt(farthest, 2000.0 * FxParticles.MAX_STEP_SECONDS)
	_particles.step(-1.0)
	assert_gt(_particles.get_live_count(), 0, "un delta negativo no hace nada")


func test_same_seed_gives_the_same_particles() -> void:
	var other: FxParticles = FxParticles.new()
	add_child_autofree(other)
	other.set_seed(7)
	for kind: StringName in FxParticles.KINDS:
		_particles.burst(kind, Vector2(5.0, 5.0), Color.RED, Vector2.UP)
		other.burst(kind, Vector2(5.0, 5.0), Color.RED, Vector2.UP)
	for tick: int in 10:
		_particles.step(STEP)
		other.step(STEP)
	assert_eq(_particles.get_live_count(), other.get_live_count())
	var same: bool = true
	for index: int in _particles.get_live_count():
		same = (
			same and (_particles.get_particle_position(index) == other.get_particle_position(index))
		)
	assert_true(same, "mismas posiciones con la misma semilla")
	other.set_seed(8)
	_particles.set_seed(7)
	_particles.clear()
	other.clear()
	_particles.burst(FxParticles.KIND_KO, Vector2.ZERO, Color.RED)
	other.burst(FxParticles.KIND_KO, Vector2.ZERO, Color.RED)
	_particles.step(STEP)
	other.step(STEP)
	assert_ne(_particles.get_particle_position(0), other.get_particle_position(0))


func test_clear_removes_everything() -> void:
	_particles.burst(FxParticles.KIND_SPAWN, Vector2.ZERO, Color.WHITE)
	assert_gt(_particles.get_live_count(), 0)
	_particles.clear()
	assert_eq(_particles.get_live_count(), 0)
	assert_eq(_particles.multimesh.visible_instance_count, 0)


func test_process_uploads_only_the_live_ones() -> void:
	_particles.burst(FxParticles.KIND_DUST, Vector2.ZERO, Color.WHITE)
	var live: int = _particles.get_live_count()
	await wait_physics_frames(2)
	assert_eq(_particles.multimesh.visible_instance_count, _particles.get_live_count())
	assert_lte(_particles.get_live_count(), live)
	await wait_physics_frames(90)
	assert_eq(_particles.get_live_count(), 0, "el polvo se va solo mucho antes de 0.75 s")
	assert_eq(_particles.multimesh.visible_instance_count, 0)
	assert_eq(_particles.get_child_count(), 0)


func test_boosted_colors_go_over_one_for_the_glow() -> void:
	var bright: Color = FxParticles.boosted(Color(1.0, 0.5, 0.25, 1.0), 1.5, 0.4)
	assert_almost_eq(bright.r, 1.5, 0.0001)
	assert_almost_eq(bright.g, 0.75, 0.0001)
	assert_almost_eq(bright.b, 0.375, 0.0001)
	assert_almost_eq(bright.a, 0.4, 0.0001)
	assert_gt(FxParticles.SPARK_BOOST, 1.0)
