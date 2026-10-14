extends GutTest
## Las piezas puras del marco de habilidades: las cuentas del cooldown (AbilityLedger), el formato de
## los mensajes (AbilityMessage y las opciones del lobby), el contenido (AbilityDB, el ataque de la
## embestida) y sus sonidos y particulas.

const COOLDOWN_MS: int = 5000


func _use(player_id: int, life_id: int, time_ms: int, seq: int = 1) -> AbilityMessage:
	var use: AbilityMessage = AbilityMessage.new()
	use.valid = true
	use.player_id = player_id
	use.life_id = life_id
	use.ability_id = Ability.Id.DASH
	use.stage = Ability.Stage.START
	use.use_seq = seq
	use.time_ms = time_ms
	use.origin = Vector2(12.5, -56.0)
	use.vector = Vector2(-1.0, 0.0)
	return use

# --- Cooldown ---


func test_claimed_time_is_clamped_around_the_host_clock() -> void:
	var now: int = 100000
	assert_eq(AbilityLedger.clamp_time(now - 60, now), now - 60, "una hora razonable se respeta")
	assert_eq(AbilityLedger.clamp_time(now + 20, now), now + 20)
	assert_eq(
		AbilityLedger.clamp_time(now - 5000, now),
		now - AbilityLedger.MAX_AGE_MS,
		"una hora demasiado vieja cuenta como hace MAX_AGE_MS",
	)
	assert_eq(AbilityLedger.clamp_time(now + 5000, now), now + AbilityLedger.MAX_FUTURE_MS)
	assert_eq(AbilityLedger.clamp_time(-50, 100), 0, "nunca negativa")


func test_remaining_and_fraction_follow_the_clock() -> void:
	assert_eq(AbilityLedger.get_remaining_ms(false, 0, COOLDOWN_MS, 123), 0, "sin uso: lista")
	assert_eq(AbilityLedger.get_fraction(false, 0, COOLDOWN_MS, 123), 1.0)
	assert_eq(AbilityLedger.get_remaining_ms(true, 1000, COOLDOWN_MS, 1000), COOLDOWN_MS)
	assert_eq(AbilityLedger.get_fraction(true, 1000, COOLDOWN_MS, 1000), 0.0)
	assert_eq(AbilityLedger.get_remaining_ms(true, 1000, COOLDOWN_MS, 3500), 2500)
	assert_almost_eq(AbilityLedger.get_fraction(true, 1000, COOLDOWN_MS, 3500), 0.5, 0.0001)
	assert_eq(AbilityLedger.get_remaining_ms(true, 1000, COOLDOWN_MS, 5999), 1)
	assert_eq(AbilityLedger.get_remaining_ms(true, 1000, COOLDOWN_MS, 6000), 0, "justo a los 5.0 s")
	assert_eq(AbilityLedger.get_fraction(true, 1000, COOLDOWN_MS, 9000), 1.0, "no pasa de 1")
	assert_eq(AbilityLedger.get_fraction(true, 1000, 0, 1000), 1.0, "sin cooldown siempre lista")


func test_fraction_never_goes_down_while_recovering() -> void:
	var before: float = -1.0
	for now: int in range(1000, 7000, 50):
		var fraction: float = AbilityLedger.get_fraction(true, 1000, COOLDOWN_MS, now)
		assert_gte(fraction, before, "a los %d ms" % now)
		before = fraction


func test_use_before_the_cooldown_is_refused_and_after_it_is_fine() -> void:
	var ledger: AbilityLedger = AbilityLedger.new()
	assert_eq(ledger.check(0, 0, 1000, COOLDOWN_MS), AbilityLedger.Verdict.OK, "sin uso anterior")
	ledger.record(_use(0, 0, 1000))
	assert_eq(ledger.check(0, 0, 1001, COOLDOWN_MS), AbilityLedger.Verdict.COOLDOWN)
	assert_eq(ledger.check(0, 0, 3500, COOLDOWN_MS), AbilityLedger.Verdict.COOLDOWN)
	var edge: int = 1000 + COOLDOWN_MS - AbilityLedger.TOLERANCE_MS
	assert_eq(ledger.check(0, 0, edge - 1, COOLDOWN_MS), AbilityLedger.Verdict.COOLDOWN)
	assert_eq(ledger.check(0, 0, edge, COOLDOWN_MS), AbilityLedger.Verdict.OK, "con la tolerancia")
	assert_eq(ledger.check(0, 0, 1000 + COOLDOWN_MS, COOLDOWN_MS), AbilityLedger.Verdict.OK)
	assert_eq(ledger.check(1, 0, 1001, COOLDOWN_MS), AbilityLedger.Verdict.OK, "otro jugador")


func test_checking_changes_nothing_and_recording_replaces() -> void:
	var ledger: AbilityLedger = AbilityLedger.new()
	ledger.record(_use(2, 3, 1000, 1))
	ledger.check(2, 3, 9000, COOLDOWN_MS)
	assert_eq(ledger.get_entry(2).time_ms, 1000, "check no apunta nada")
	var entry: AbilityLedger.Entry = ledger.record(_use(2, 3, 9000, 2))
	assert_same(ledger.get_entry(2), entry)
	assert_eq(entry.use_seq, 2)
	assert_eq(entry.time_ms, 9000)
	assert_eq(entry.vector, Vector2(-1.0, 0.0))
	assert_false(entry.impact_done)
	ledger.forget(2)
	assert_null(ledger.get_entry(2))


func test_every_life_starts_with_the_ability_ready() -> void:
	var ledger: AbilityLedger = AbilityLedger.new()
	ledger.record(_use(0, 4, 1000))
	assert_eq(ledger.check(0, 5, 1001, COOLDOWN_MS), AbilityLedger.Verdict.OK, "otra vida")
	assert_not_null(ledger.get_entry_of_life(0, 4))
	assert_null(ledger.get_entry_of_life(0, 5))
	assert_null(ledger.get_entry_of_life(1, 4))
	ledger.clear()
	assert_null(ledger.get_entry(0))


func test_ten_uses_at_the_exact_cooldown_never_drift() -> void:
	# El dueno usa la habilidad cada COOLDOWN_MS justos y el host apunta la hora que dice el dueno:
	# tras diez usos la cuenta de los dos es la misma, aunque cada mensaje tarde distinto en llegar.
	var ledger: AbilityLedger = AbilityLedger.new()
	var lags: Array[int] = [40, 75, 52, 90, 61, 48, 70, 44, 83, 57]
	var time_ms: int = 20000
	for index: int in lags.size():
		var arrives_ms: int = time_ms + lags[index]
		var accepted: int = AbilityLedger.clamp_time(time_ms, arrives_ms)
		assert_eq(accepted, time_ms, "uso %d: la hora del dueno vale" % index)
		assert_eq(ledger.check(0, 0, accepted, COOLDOWN_MS), AbilityLedger.Verdict.OK)
		ledger.record(_use(0, 0, accepted, index + 1))
		time_ms += COOLDOWN_MS
	assert_eq(ledger.get_entry(0).time_ms, 20000 + 9 * COOLDOWN_MS)

# --- Mensajes ---


func test_use_message_round_trip() -> void:
	var use: AbilityMessage = _use(3, 200, 4000000000, 65535)
	use.stage = Ability.Stage.IMPACT
	var data: PackedByteArray = AbilityMessage.encode(use)
	assert_eq(data.size(), AbilityMessage.BYTES)
	assert_eq(AbilityMessage.BYTES, 26)
	var decoded: AbilityMessage = AbilityMessage.decode(data)
	assert_true(decoded.valid)
	assert_eq(decoded.player_id, 3)
	assert_eq(decoded.life_id, 200)
	assert_eq(decoded.ability_id, Ability.Id.DASH)
	assert_eq(decoded.stage, Ability.Stage.IMPACT)
	assert_eq(decoded.use_seq, 65535)
	assert_eq(decoded.time_ms, 4000000000, "la hora cabe en 32 bits sin signo")
	assert_eq(decoded.origin, Vector2(12.5, -56.0))
	assert_eq(decoded.vector, Vector2(-1.0, 0.0))
	assert_eq(decoded.describe(), use.describe())
	assert_eq(use.duplicate().describe(), use.describe())


func test_malformed_use_messages_are_invalid() -> void:
	assert_false(AbilityMessage.decode(PackedByteArray()).valid, "vacio")
	var data: PackedByteArray = AbilityMessage.encode(_use(0, 0, 1000))
	assert_false(AbilityMessage.decode(data.slice(0, 25)).valid, "corto")
	var longer: PackedByteArray = data.duplicate()
	longer.append(0)
	assert_false(AbilityMessage.decode(longer).valid, "largo")
	var bad_player: PackedByteArray = data.duplicate()
	bad_player[0] = Protocol.MAX_PLAYERS
	assert_false(AbilityMessage.decode(bad_player).valid, "jugador imposible")
	assert_false(AbilityMessage.decode(AbilityMessage.encode(_use(0, 0, 1000, 0))).valid, "numero 0")
	var not_finite: AbilityMessage = _use(0, 0, 1000)
	not_finite.vector = Vector2(NAN, 0.0)
	assert_false(AbilityMessage.decode(AbilityMessage.encode(not_finite)).valid, "vector no finito")


func test_denial_round_trip() -> void:
	var denial: AbilityMessage.Denial = AbilityMessage.Denial.new()
	denial.player_id = 2
	denial.ability_id = Ability.Id.DASH
	denial.stage = Ability.Stage.START
	denial.reason = AbilityAuthority.Denial.COOLDOWN
	denial.use_seq = 9
	denial.has_last = true
	denial.last_time_ms = 123456
	var data: PackedByteArray = AbilityMessage.encode_denial(denial)
	assert_eq(data.size(), AbilityMessage.DENIAL_BYTES)
	var decoded: AbilityMessage.Denial = AbilityMessage.decode_denial(data)
	assert_true(decoded.valid)
	assert_eq(decoded.player_id, 2)
	assert_eq(decoded.reason, AbilityAuthority.Denial.COOLDOWN)
	assert_eq(decoded.use_seq, 9)
	assert_true(decoded.has_last)
	assert_eq(decoded.last_time_ms, 123456)
	denial.has_last = false
	decoded = AbilityMessage.decode_denial(AbilityMessage.encode_denial(denial))
	assert_false(decoded.has_last)
	assert_eq(decoded.last_time_ms, 0, "sin uso aceptado no viaja ninguna hora")
	assert_false(AbilityMessage.decode_denial(PackedByteArray([1, 2, 3])).valid)


func test_protocol_numbers_are_reserved() -> void:
	# Estos numeros viajan por la red: no se cambian.
	assert_eq(int(Protocol.Request.ABILITY), 90)
	assert_eq(int(Protocol.Event.ABILITY), 90)
	assert_eq(int(Protocol.Event.ABILITY_DENIED), 91)
	assert_eq(int(Ability.Id.DASH), 1)
	assert_eq(int(Ability.Id.BLINK), 2)
	assert_eq(int(Ability.Id.STOMP), 3)
	assert_eq(int(Ability.Id.SHOCKWAVE), 4)
	assert_eq(AbilityAuthority.DENIAL_NAMES.size(), AbilityAuthority.Denial.size())


func test_lobby_options_carry_the_abilities_flag() -> void:
	assert_eq(Protocol.LOBBY_OPTIONS_BYTES, 5)
	var on: PackedByteArray = Protocol.encode_lobby_options(LevelLoader.LEVEL_02)
	assert_eq(on.size(), Protocol.LOBBY_OPTIONS_BYTES)
	assert_true(Protocol.decode_lobby_options(on).abilities_enabled, "por defecto, con habilidades")
	var off: PackedByteArray = Protocol.encode_lobby_options(LevelPicker.RANDOM, false)
	var decoded: Protocol.LobbyOptionsData = Protocol.decode_lobby_options(off)
	assert_true(decoded.valid)
	assert_false(decoded.abilities_enabled)
	assert_eq(decoded.level_choice, LevelPicker.RANDOM)
	assert_false(Protocol.decode_lobby_options(PackedByteArray([1])).valid, "formato viejo")
	assert_false(Protocol.decode_lobby_options(PackedByteArray([1, 0, 0])).valid, "de mas")
	assert_false(Protocol.decode_lobby_options(PackedByteArray([1, 0])).valid, "formato de 2 bytes")
	assert_false(Protocol.decode_lobby_options(PackedByteArray([1, 7, 255, 0, 0])).valid, "marca desconocida")

# --- Contenido ---


func test_abilities_are_valid_and_found_by_color_id_and_attack() -> void:
	var problems: PackedStringArray = AbilityDB.validate()
	assert_eq(problems.size(), 0, "problemas: %s" % ", ".join(problems))
	assert_eq(AbilityDB.report_problems(), 0)
	assert_eq(ContentDB.validate().size(), 0)
	var seen: Dictionary[int, bool] = { }
	for ability: Ability in AbilityDB.get_abilities():
		assert_false(seen.has(ability.color_id), "un color, una habilidad")
		seen[ability.color_id] = true
		assert_same(AbilityDB.get_for_color(ability.color_id), ability)
		assert_same(AbilityDB.get_by_id(ability.id), ability)
		if ability.attack != null:
			assert_same(AbilityDB.get_for_attack(ability.attack.id), ability)
			assert_same(ContentDB.get_attack(ability.attack.id), ability.attack)
			assert_gte(ability.attack.id, 20, "los ataques de habilidad empiezan en el 20")
	assert_null(AbilityDB.get_by_id(Ability.Id.NONE))
	assert_null(AbilityDB.get_by_id(99))
	assert_null(AbilityDB.get_for_color(7))
	assert_null(AbilityDB.get_for_attack(AttackData.NO_ID))
	assert_null(AbilityDB.get_for_attack(ContentDB.ATTACK_JAB), "un punetazo no es de habilidad")


func test_broken_ability_lists_are_reported() -> void:
	var dash: Ability = AbilityDB.get_by_id(Ability.Id.DASH)
	var twice: Array[Ability] = [dash, dash]
	var problems: String = ", ".join(AbilityDB.validate_list(twice))
	assert_string_contains(problems, "id repetido")
	assert_string_contains(problems, "el color 1 ya tiene")
	var broken: AbilityDash = AbilityDash.new()
	broken.id = Ability.Id.DASH
	broken.display_name = ""
	broken.color_id = 9
	broken.cooldown_ticks = 0
	broken.duration_ticks = 0
	broken.ground_speed = 99999.0
	var listed: Array[Ability] = [broken, null]
	problems = ", ".join(AbilityDB.validate_list(listed))
	for wanted: String in ["sin nombre", "color 9", "cooldown de 0", "dura 0", "no tiene ataque"]:
		assert_string_contains(problems, wanted)
	assert_string_contains(problems, "no se pudo cargar")


func test_dash_has_the_plan_numbers() -> void:
	var dash: AbilityDash = AbilityDB.get_for_color(1) as AbilityDash
	assert_not_null(dash, "el rojo tiene la embestida")
	assert_eq(dash.id, Ability.Id.DASH)
	assert_almost_eq(dash.get_cooldown_seconds(), 5.0, 0.0001)
	assert_eq(dash.get_cooldown_ms(), 5000)
	assert_almost_eq(dash.get_ground_distance(), 250.0, 0.01, "250 px en 0.2 s")
	assert_lt(dash.air_speed, dash.ground_speed, "en el aire recorre menos")
	assert_lte(dash.ground_speed, Ability.MAX_SPEED)
	var attack: AttackData = dash.attack
	assert_eq(attack.id, ContentDB.ATTACK_DASH)
	assert_eq(attack.id, 20)
	assert_eq(attack.damage, 10.0)
	assert_gte(dash.hit_window_ticks, dash.duration_ticks, "sus golpes valen mientras dura")
	# El cooldown de su ataque no pasa de lo que el host perdona: un punetazo dado justo despues
	# de un golpe de embestida nunca se rechaza por "demasiado rapido".
	assert_lte(
		roundi(attack.get_cooldown_seconds() * 1000.0),
		CombatAuthority.COOLDOWN_TOLERANCE_MS,
	)
	# Algo mas fuerte que el jab y menos que el golpe fuerte, y siempre lanza (no es un flinch).
	var jab: AttackData = ContentDB.get_attack(ContentDB.ATTACK_JAB)
	var strong: AttackData = ContentDB.get_attack(ContentDB.ATTACK_STRONG_PUNCH)
	for percent: float in [0.0, 50.0, 100.0, 150.0]:
		var kb: float = attack.compute_knockback(percent + attack.damage)
		assert_gt(kb, jab.compute_knockback(percent + jab.damage), "al %d %%" % percent)
		assert_lt(kb, strong.compute_knockback(percent + strong.damage), "al %d %%" % percent)
		assert_false(Knockback.is_flinch(kb), "al %d %% lanza" % percent)
	assert_almost_eq(attack.compute_knockback(10.0), 45.84, 0.01)

# --- Sonidos y particulas ---


func test_ability_sounds_are_short_and_quiet() -> void:
	assert_lte(AbilitySfx.PEAK, 0.5, "el tope pedido")
	for sound: StringName in AbilitySfx.NAMES:
		assert_false(SfxLibrary.has_sound(sound), "%s no pisa un nombre de SfxLibrary" % sound)
		var recipe: SfxSynth.Recipe = AbilitySfx.get_recipe(sound)
		assert_not_null(recipe, "%s tiene receta" % sound)
		assert_between(recipe.get_duration_ms(), 30.0, 600.0, "%s dura lo normal" % sound)
		var samples: PackedFloat32Array = SfxSynth.render_samples(
			recipe,
			AbilitySfx.get_sound_seed(sound),
		)
		var peak: float = SfxSynth.get_peak(samples)
		assert_between(peak, 0.2, 0.5, "%s: pico %.3f" % [sound, peak])
		assert_lt(absf(samples[0]), 0.02, "%s empieza sin clic" % sound)
		assert_lt(absf(samples[samples.size() - 1]), 0.02, "%s acaba sin clic" % sound)
	assert_null(AbilitySfx.get_recipe(&"no_existe"))


func test_ability_sounds_register_in_the_player_and_are_counted() -> void:
	var sfx: SfxPlayer = SfxPlayer.create(null)
	add_child_autofree(sfx)
	var before: int = sfx.get_sound_names().size()
	# Los de las armas y los de las trampas ya vienen dados de alta con el propio reproductor.
	assert_eq(before, SfxLibrary.NAMES.size() + SfxGuns.NAMES.size() + SfxTraps.NAMES.size())
	assert_eq(AbilitySfx.register_all(sfx), AbilitySfx.NAMES.size())
	assert_eq(AbilitySfx.register_all(sfx), 0, "dos veces no los repite")
	assert_eq(sfx.get_sound_names().size(), before + AbilitySfx.NAMES.size())
	for sound: StringName in AbilitySfx.NAMES:
		assert_true(sfx.has_sound(sound))
		assert_eq(sfx.get_request_count(sound), 0)
		sfx.play(sound, 100.0)
		assert_eq(sfx.get_request_count(sound), 1)
	assert_eq(sfx.get_unknown_request_count(), 0)
	assert_false(sfx.register_sound(SfxLibrary.JUMP, AbilitySfx.get_recipe(AbilitySfx.DASH)))
	assert_false(
		sfx.register_sound(&"vacio", SfxSynth.Recipe.new()),
		"una receta sin capas no vale",
	)
	assert_false(sfx.register_sound(&"nada", null))


func test_trail_is_a_small_burst_in_the_player_color() -> void:
	var particles: FxParticles = FxParticles.new()
	add_child_autofree(particles)
	particles.set_seed(5)
	var emitted: int = particles.burst(
		FxParticles.KIND_TRAIL,
		Vector2(100.0, -70.0),
		Color.RED,
		Vector2.LEFT,
	)
	assert_eq(emitted, FxParticles.TRAIL_COUNT)
	assert_lte(emitted, 3, "una estela son muy pocas particulas por rafaga")
	assert_eq(particles.get_burst_count(FxParticles.KIND_TRAIL), 1)
	for index: int in emitted:
		var at: Vector2 = particles.get_particle_position(index)
		assert_lt(at.distance_to(Vector2(100.0, -70.0)), 40.0, "nacen junto al jugador")
	# Se apagan enseguida.
	for step: int in 30:
		particles.step(1.0 / 60.0)
	assert_eq(particles.get_live_count(), 0)
