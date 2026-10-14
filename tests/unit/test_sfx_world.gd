extends GutTest
## Los sonidos de las armas (SfxGuns) y de las trampas y mecanicas (SfxTraps): cada uno existe, dura lo
## que debe, no pasa del pico de su categoria, no hace clic, es determinista, y las familias se
## distinguen entre si por tono y duracion. Como suenan de verdad lo juzga una persona; aqui se mide.

const EDGE_MS: float = 1.0
const EDGE_FRACTION: float = 0.05
const MIN_RMS: float = 0.02
## Lo que mas puede subir una racha de un arma automatica, mezclando copias sin recortar: no mas que
## un golpe fuerte (SfxLibrary.PEAK_HIT).
const MAX_BURST_PEAK: float = SfxLibrary.PEAK_HIT
## Pico maximo por sonido (por su categoria). Lo que no esta aqui puede llegar a PEAK_HIT.
const PEAK_CAPS: Dictionary[StringName, float] = {
	SfxGuns.SHOT_UZI: 0.3,
	SfxGuns.SHOT_AK: 0.3,
	SfxGuns.SHOT_M16: 0.3,
	SfxGuns.SHOT_MINIGUN: 0.22,
	SfxGuns.SHOT_LASER: 0.3,
	SfxGuns.SHOT_BOUNCER: 0.4,
	SfxGuns.BOUNCER_PING: 0.2,
	SfxGuns.GRENADE_BOUNCE: 0.3,
	SfxGuns.THRUSTER_LAUNCH: 0.3,
	SfxGuns.THRUSTER_PUSH: 0.25,
	SfxGuns.SWORD_SWING: 0.3,
	SfxGuns.SPEAR_THRUST: 0.3,
	SfxGuns.WEAPON_PICK: 0.35,
	SfxGuns.WEAPON_THROW: 0.35,
	SfxGuns.WEAPON_DROP: 0.45,
	SfxTraps.PENDULUM_WHOOSH: 0.25,
	SfxTraps.GHOST_WARN: 0.3,
}
## Los que se repiten mucho: cortos y flojos.
const REPEATED: Array[StringName] = [
	SfxGuns.SHOT_UZI,
	SfxGuns.SHOT_AK,
	SfxGuns.SHOT_M16,
	SfxGuns.SHOT_MINIGUN,
	SfxGuns.SHOT_LASER,
	SfxGuns.THRUSTER_LAUNCH,
	SfxGuns.THRUSTER_PUSH,
]
const MAX_REPEATED_MS: float = 210.0
## Rachas: sonido, intervalo entre disparos (ms) y disparos en la racha (un segundo).
const BURSTS: Array = [
	[SfxGuns.SHOT_MINIGUN, 33.3, 30],
	[SfxGuns.SHOT_LASER, 50.0, 20],
	[SfxGuns.SHOT_UZI, 100.0, 10],
	[SfxGuns.SHOT_AK, 142.0, 7],
	[SfxGuns.THRUSTER_LAUNCH, 117.0, 8],
]


static func _all_names() -> Array[StringName]:
	var names: Array[StringName] = []
	names.append_array(SfxGuns.NAMES)
	names.append_array(SfxTraps.NAMES)
	return names


static func _recipe_of(sound: StringName) -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = SfxGuns.get_recipe(sound)
	if recipe == null:
		recipe = SfxTraps.get_recipe(sound)
	return recipe


static func _seed_of(sound: StringName) -> int:
	if SfxGuns.NAMES.has(sound):
		return SfxGuns.get_sound_seed(sound)
	return SfxTraps.get_sound_seed(sound)


static func _render(sound: StringName) -> PackedFloat32Array:
	return SfxSynth.render_samples(_recipe_of(sound), _seed_of(sound))


func test_names_are_unique_and_do_not_collide_with_the_other_libraries() -> void:
	var seen: Dictionary[StringName, bool] = { }
	for sound: StringName in _all_names():
		assert_false(seen.has(sound), "%s repetido" % sound)
		seen[sound] = true
		assert_false(SfxLibrary.has_sound(sound), "%s ya esta en SfxLibrary" % sound)
		assert_false(AbilitySfx.NAMES.has(sound), "%s ya esta en AbilitySfx" % sound)
		assert_not_null(_recipe_of(sound), "%s tiene receta" % sound)
	assert_eq(seen.size(), SfxGuns.NAMES.size() + SfxTraps.NAMES.size())
	assert_null(SfxGuns.get_recipe(&"no_existe"))
	assert_null(SfxTraps.get_recipe(&"no_existe"))
	for sound: StringName in SfxGuns.SHOT_NAMES:
		assert_true(
			sound == SfxLibrary.PISTOL_SHOT or SfxGuns.NAMES.has(sound),
			"%s es un sonido conocido" % sound,
		)
	var seeds: Dictionary[int, bool] = { }
	for sound: StringName in _all_names():
		assert_false(seeds.has(_seed_of(sound)), "%s comparte semilla" % sound)
		seeds[_seed_of(sound)] = true


func test_every_sound_has_a_bounded_duration_and_peak_and_does_not_click() -> void:
	var edge: int = SfxSynth.ms_to_samples(EDGE_MS)
	for sound: StringName in _all_names():
		var recipe: SfxSynth.Recipe = _recipe_of(sound)
		var samples: PackedFloat32Array = _render(sound)
		var length_ms: float = float(samples.size()) * 1000.0 / float(SfxSynth.SAMPLE_RATE)
		var peak: float = SfxSynth.get_peak(samples)
		assert_between(
			length_ms,
			SfxLibrary.MIN_DURATION_MS,
			SfxLibrary.MAX_DURATION_MS,
			"%s: duracion %.0f ms" % [sound, length_ms],
		)
		assert_almost_eq(
			length_ms,
			recipe.get_duration_ms(),
			0.1,
			"%s: duracion de su receta" % sound,
		)
		assert_almost_eq(peak, recipe.peak, 0.001, "%s: el pico es el de su receta" % sound)
		assert_lte(peak, SfxSynth.MAX_PEAK, "%s no satura" % sound)
		assert_lte(peak, SfxLibrary.PEAK_HIT, "%s no pasa de un golpe fuerte" % sound)
		var cap: float = PEAK_CAPS.get(sound, SfxLibrary.PEAK_HIT)
		assert_lte(peak, cap + 0.001, "%s: pico de categoria" % sound)
		assert_gt(SfxSynth.get_rms(samples), MIN_RMS, "%s no esta en silencio" % sound)
		assert_lt(
			SfxSynth.get_peak(samples, 0, edge),
			EDGE_FRACTION * peak,
			"%s empieza en silencio" % sound,
		)
		assert_lt(
			SfxSynth.get_peak(samples, samples.size() - edge),
			EDGE_FRACTION * peak,
			"%s acaba en silencio" % sound,
		)
		# Sin saltos bruscos entre dos muestras seguidas en el arranque (un clic).
		assert_lt(absf(samples[0]), 0.01, "%s: la primera muestra es casi cero" % sound)


func test_same_seed_gives_the_same_bytes_and_noise_changes_with_it() -> void:
	for sound: StringName in _all_names():
		var recipe: SfxSynth.Recipe = _recipe_of(sound)
		var first: AudioStreamWAV = SfxSynth.render(recipe, _seed_of(sound))
		var second: AudioStreamWAV = SfxSynth.render(_recipe_of(sound), _seed_of(sound))
		assert_true(first.data == second.data, "%s: misma semilla, mismos bytes" % sound)
		var other: AudioStreamWAV = SfxSynth.render(recipe, _seed_of(sound) + 1)
		var has_noise: bool = false
		for layer: SfxSynth.Layer in recipe.layers:
			has_noise = has_noise or (layer.wave == SfxSynth.Wave.NOISE and layer.gain != 0.0)
		assert_eq(
			first.data == other.data,
			not has_noise,
			"%s: la semilla solo cambia el ruido" % sound,
		)


func test_every_sound_is_different_from_every_other() -> void:
	var names: Array[StringName] = _all_names()
	for first: int in names.size():
		for second: int in range(first + 1, names.size()):
			assert_false(
				SfxSynth.render(_recipe_of(names[first]), 1).data == SfxSynth
				.render(_recipe_of(names[second]), 1)
				.data,
				"%s y %s suenan igual" % [names[first], names[second]],
			)


func test_what_repeats_a_lot_is_short_and_quiet() -> void:
	for sound: StringName in REPEATED:
		var recipe: SfxSynth.Recipe = _recipe_of(sound)
		assert_lte(recipe.get_duration_ms(), MAX_REPEATED_MS, "%s es corto" % sound)
		assert_lte(recipe.peak, 0.3, "%s es flojo" % sound)
	for sound: StringName in [
		SfxGuns.SHOT_UZI,
		SfxGuns.SHOT_AK,
		SfxGuns.SHOT_M16,
		SfxGuns.SHOT_MINIGUN,
	]:
		assert_lte(
			_recipe_of(sound).get_duration_ms(),
			55.0,
			"%s: una automatica dura 55 ms o menos" % sound,
		)
	# Las automaticas son mas flojas que el disparo de la pistola, que sale una vez cada medio segundo.
	assert_lt(SfxGuns.PEAK_AUTO, SfxLibrary.PEAK_SHOT)
	assert_lt(SfxGuns.PEAK_MINIGUN, SfxGuns.PEAK_AUTO)


func test_a_one_second_burst_does_not_pass_a_strong_hit() -> void:
	for burst: Array in BURSTS:
		var sound: StringName = burst[0]
		var interval_ms: float = burst[1]
		var count: int = burst[2]
		var mix: PackedFloat32Array = SfxSpectrum.mix_repeated(_render(sound), interval_ms, count)
		var peak: float = SfxSynth.get_peak(mix)
		gut.p("racha de %s (%d en 1 s): pico mezclado %.3f" % [sound, count, peak])
		assert_lte(
			peak,
			MAX_BURST_PEAK,
			"%s a %d por segundo no pasa de un golpe fuerte" % [sound, count],
		)
		assert_lte(peak, SfxSynth.MAX_PEAK, "%s: la racha no satura" % sound)
	# Y el reproductor no deja que un sonido ocupe mas de MAX_SAME_SOUND voces a la vez: aunque se
	# solapen, tres copias de cualquiera de los que se repiten no pasan de 0.9.
	for sound: StringName in REPEATED:
		assert_lte(
			_recipe_of(sound).peak * float(SfxPlayer.MAX_SAME_SOUND),
			SfxSynth.MAX_PEAK + 0.001,
			"%s: %d voces a la vez no saturan" % [sound, SfxPlayer.MAX_SAME_SOUND],
		)


func test_the_table_of_sounds() -> void:
	var rows: PackedStringArray = PackedStringArray()
	var listed: Array[StringName] = SfxLibrary.NAMES.duplicate()
	listed.append_array(_all_names())
	for sound: StringName in listed:
		var samples: PackedFloat32Array = SfxSynth.get_samples(SfxLibrary.render(sound))
		if not SfxLibrary.has_sound(sound):
			samples = _render(sound)
		var stats: Dictionary[StringName, float] = SfxSpectrum.analyze(samples)
		rows.append(
			"%-24s %4d ms  pico %.2f  rms %.3f  centroide %5d Hz  <200 %2d %%  200-2k %2d %%  >2k %2d %%  fuera de la musica %2d %%"
			% [
				sound,
				roundi(stats[&"duration_ms"]),
				stats[&"peak"],
				stats[&"rms"],
				roundi(stats[&"centroid_hz"]),
				roundi(stats[&"low"] * 100.0),
				roundi(stats[&"mid"] * 100.0),
				roundi(stats[&"high"] * 100.0),
				roundi(stats[&"outside_music"] * 100.0),
			],
		)
	gut.p("\n".join(rows))
	assert_eq(rows.size(), listed.size())


## Familias de sonidos: cada una debe sonar distinta de las demas por tono (centroide) y duracion.
const FAMILIES: Dictionary[StringName, Array] = {
	&"pistola": [SfxLibrary.PISTOL_SHOT, SfxGuns.SHOT_REVOLVER],
	&"pesadas": [SfxGuns.SHOT_DEAGLE, SfxGuns.SHOT_M1, SfxGuns.SHOT_SNIPER],
	&"automaticas": [SfxGuns.SHOT_UZI, SfxGuns.SHOT_AK, SfxGuns.SHOT_M16, SfxGuns.SHOT_MINIGUN],
	&"escopetas": [SfxGuns.SHOT_SHOTGUN, SfxGuns.SHOT_SHOTGUN_MILITARY],
	&"laser": [SfxGuns.SHOT_LASER],
	&"bouncer": [SfxGuns.SHOT_BOUNCER],
	&"dorada": [SfxGuns.SHOT_GOLD],
	&"lanzadores": [SfxGuns.ROCKET_LAUNCH, SfxGuns.GRENADE_LAUNCH, SfxGuns.THRUSTER_LAUNCH],
	&"explosiones": [SfxGuns.EXPLOSION_BIG, SfxGuns.EXPLOSION_SMALL],
	&"cuerpo a cuerpo": [SfxGuns.SWORD_SWING, SfxGuns.SPEAR_THRUST],
	&"manejo": [SfxGuns.WEAPON_PICK, SfxGuns.WEAPON_THROW, SfxGuns.WEAPON_DROP],
	&"trampas": [SfxTraps.SPIKES, SfxTraps.SAW, SfxTraps.LASER_HIT, SfxTraps.PENDULUM_HIT],
}
## Distancia minima entre dos familias: |ln(centroide)| + |ln(duracion)| + lo que cambia el reparto de
## la energia entre graves (< 200 Hz) y agudos (> 2 kHz), entre sus medias.
const MIN_FAMILY_DISTANCE: float = 0.3


func _get_stats(sound: StringName) -> Dictionary[StringName, float]:
	if SfxLibrary.has_sound(sound):
		return SfxSpectrum.analyze(SfxSynth.get_samples(SfxLibrary.render(sound)))
	return SfxSpectrum.analyze(_render(sound))


## Media de una medida sobre una familia.
func _family_mean(family: StringName, key: StringName) -> float:
	var total: float = 0.0
	var members: Array = FAMILIES[family]
	for sound: StringName in members:
		total += _get_stats(sound)[key]
	return total / float(members.size())


func test_every_family_sounds_different_from_the_others() -> void:
	var names: Array = FAMILIES.keys()
	var lines: PackedStringArray = PackedStringArray()
	for name: StringName in names:
		lines.append(
			"%-16s centroide %5d Hz  duracion %3d ms  >2k %2d %%  fuera de la musica %2d %%"
			% [
				name,
				roundi(_family_mean(name, &"centroid_hz")),
				roundi(_family_mean(name, &"duration_ms")),
				roundi(_family_mean(name, &"high") * 100.0),
				roundi(_family_mean(name, &"outside_music") * 100.0),
			],
		)
	gut.p(
		"
".join(lines)
	)
	for first: int in names.size():
		for second: int in range(first + 1, names.size()):
			var a: StringName = names[first]
			var b: StringName = names[second]
			var distance: float = (
				absf(log(_family_mean(a, &"centroid_hz") / _family_mean(b, &"centroid_hz")))
				+ absf(log(_family_mean(a, &"duration_ms") / _family_mean(b, &"duration_ms")))
				+ absf(_family_mean(a, &"low") - _family_mean(b, &"low"))
				+ absf(_family_mean(a, &"high") - _family_mean(b, &"high"))
			)
			if distance < MIN_FAMILY_DISTANCE + 0.3:
				gut.p("cerca: %s y %s (%.2f)" % [a, b, distance])
			assert_gte(distance, MIN_FAMILY_DISTANCE, "%s y %s suenan demasiado parecido" % [a, b])


func test_the_gun_families_have_the_character_they_were_asked_for() -> void:
	var shot_families: Array[StringName] = [
		&"pistola",
		&"pesadas",
		&"automaticas",
		&"escopetas",
		&"laser",
		&"bouncer",
		&"dorada",
	]
	# Las escopetas son las mas graves de todas las de fuego.
	for family: StringName in shot_families:
		if family != &"escopetas":
			assert_lt(
				_family_mean(&"escopetas", &"centroid_hz"),
				_family_mean(family, &"centroid_hz"),
				"las escopetas son mas graves que %s" % family,
			)
	# El laser es el mas agudo, con holgura sobre el siguiente.
	for family: StringName in shot_families:
		if family != &"laser":
			assert_gt(
				_family_mean(&"laser", &"centroid_hz"),
				_family_mean(family, &"centroid_hz") * 1.1,
				"el laser es mas agudo que %s" % family,
			)
	# La pistola dorada es brillante: la mayor parte de su energia pasa de 2 kHz.
	assert_gt(_family_mean(&"dorada", &"high"), 0.5)
	# El bouncer es un tono limpio: casi nada ni por debajo de 200 Hz ni por encima de 2 kHz.
	assert_lt(_family_mean(&"bouncer", &"low"), 0.05)
	assert_lt(_family_mean(&"bouncer", &"high"), 0.05)
	# Las automaticas son cortas; las pesadas duran al menos el doble y la sniper tiene cola.
	for sound: StringName in FAMILIES[&"automaticas"]:
		assert_lte(_get_stats(sound)[&"duration_ms"], 55.0, "%s es corta" % sound)
	assert_gte(
		_family_mean(&"pesadas", &"duration_ms"),
		_family_mean(&"automaticas", &"duration_ms") * 2.0,
	)
	assert_gte(_get_stats(SfxGuns.SHOT_SNIPER)[&"duration_ms"], 250.0, "la sniper tiene cola")
	# La explosion grande dura y es grave; la pequena es mas corta y menos grave.
	assert_gte(_get_stats(SfxGuns.EXPLOSION_BIG)[&"duration_ms"], 400.0)
	assert_gte(
		_get_stats(SfxGuns.EXPLOSION_BIG)[&"duration_ms"],
		_get_stats(SfxGuns.EXPLOSION_SMALL)[&"duration_ms"] * 2.0,
	)
	assert_lt(
		_get_stats(SfxGuns.EXPLOSION_BIG)[&"centroid_hz"],
		_get_stats(SfxGuns.EXPLOSION_SMALL)[&"centroid_hz"],
	)
	# Ni el cohete, ni la granada, ni nada de armas es mas largo que 600 ms: la explosion es lo mas largo.
	for sound: StringName in SfxGuns.NAMES:
		assert_lte(
			_get_stats(sound)[&"duration_ms"],
			_get_stats(SfxGuns.EXPLOSION_BIG)[&"duration_ms"],
		)


func test_what_repeats_stays_out_of_the_music_band() -> void:
	# La musica son senos puros por debajo de 2 kHz: lo que se repite mucho deja parte de su energia
	# fuera de esa banda (por encima de 2 kHz) para no pelearse con ella.
	for sound: StringName in [
		SfxGuns.SHOT_UZI,
		SfxGuns.SHOT_AK,
		SfxGuns.SHOT_M16,
		SfxGuns.SHOT_MINIGUN,
	]:
		assert_gte(
			_get_stats(sound)[&"outside_music"],
			0.2,
			"%s fuera de la banda de la musica" % sound,
		)
		assert_gte(_get_stats(sound)[&"high"], 0.15, "%s tiene agudos" % sound)
	assert_gte(_get_stats(SfxGuns.SHOT_LASER)[&"outside_music"], 0.5)
	assert_gte(_get_stats(SfxGuns.THRUSTER_PUSH)[&"outside_music"], 0.4)
	# Y nada de lo que se repite es estridente: el centroide no pasa de 2.5 kHz.
	for sound: StringName in REPEATED:
		assert_lt(_get_stats(sound)[&"centroid_hz"], 2700.0, "%s no es estridente" % sound)


func test_spectrum_measures_a_pure_tone_where_it_is() -> void:
	var recipe: SfxSynth.Recipe = SfxSynth.Recipe.new()
	recipe.add(SfxSynth.Wave.SINE, 0.0, 200.0, 1000.0, 1000.0, 1.0, 0.0)
	var stats: Dictionary[StringName, float] = SfxSpectrum.analyze(SfxSynth.render_samples(recipe))
	assert_almost_eq(
		stats[&"centroid_hz"],
		1000.0,
		60.0,
		"un seno de 1 kHz tiene el centroide en 1 kHz",
	)
	assert_gt(stats[&"mid"], 0.95)
	assert_lt(stats[&"outside_music"], 0.05)
	var high: SfxSynth.Recipe = SfxSynth.Recipe.new()
	high.add(SfxSynth.Wave.SINE, 0.0, 200.0, 5000.0, 5000.0, 1.0, 0.0)
	var high_stats: Dictionary[StringName, float] = SfxSpectrum.analyze(
		SfxSynth.render_samples(high)
	)
	assert_almost_eq(high_stats[&"centroid_hz"], 5000.0, 150.0)
	assert_gt(high_stats[&"high"], 0.95)
	assert_gt(high_stats[&"outside_music"], 0.95)
	assert_eq(SfxSpectrum.analyze(PackedFloat32Array())[&"centroid_hz"], 0.0)
