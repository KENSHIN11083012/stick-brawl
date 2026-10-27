extends GutTest
## Deja todos los efectos de sonido como archivos WAV en `.out\sfx\` para oirlos fuera del juego (con
## cualquier reproductor), mas LEEME.txt (que es cada uno y cuando suena) y tabla.txt (duracion, pico y
## espectro de cada uno). Tambien deja unas rachas de ejemplo (minigun a 30 disparos por segundo...)
## para oir como suenan al repetirse. Es una prueba normal: comprueba que los archivos quedan bien
## escritos (cabecera RIFF, 16 bits, mono, la duracion del sonido).

const OUT_DIR: String = ".out/sfx"
const HEADER_BYTES: int = 44
## Que es cada sonido nuevo y cuando suena: "que es | cuando suena".
const INFO: Dictionary[StringName, String] = {
	SfxGuns.SHOT_REVOLVER: "Disparo del revolver: pop seco con mas cuerpo | cada disparo del revolver",
	SfxGuns.SHOT_DEAGLE: "Disparo de la Desert Eagle: estampido grave con cola corta | cada disparo",
	SfxGuns.SHOT_M1: "Disparo del M1: chasquido seco con un ping fino | cada disparo",
	SfxGuns.SHOT_SNIPER: "Disparo de la sniper: chasquido y estampido con cola larga | cada disparo",
	SfxGuns.SHOT_UZI: "Disparo de la uzi: tic muy corto y flojo | cada disparo (10 por segundo)",
	SfxGuns.SHOT_AK: "Disparo del AK-47: tic corto, un poco mas redondo | cada disparo",
	SfxGuns.SHOT_M16: "Disparo del M16: tic seco y claro | cada bala de la rafaga de 3",
	SfxGuns.SHOT_MINIGUN: "Disparo de la minigun: tic minimo | cada disparo (30 por segundo)",
	SfxGuns.SHOT_SHOTGUN: "Disparo de la escopeta: estampido grave y ancho | cada cartucho",
	SfxGuns.SHOT_SHOTGUN_MILITARY: "Disparo de la escopeta militar: mas grave y seco | cada cartucho",
	SfxGuns.SHOT_LASER: "Disparo del laser: chasquido electrico agudo, muy corto | cada disparo",
	SfxGuns.SHOT_BOUNCER: "Disparo del bouncer: bloop suave que cae | cada disparo",
	SfxGuns.BOUNCER_PING: "Ping fino, suave | cada rebote de una bala del bouncer (uno tras otro)",
	SfxGuns.SHOT_GOLD: "Disparo de la pistola dorada: pop con campanilla brillante | cada disparo",
	SfxGuns.ROCKET_LAUNCH: "Salida del cohete: encendido y soplido | cada cohete lanzado",
	SfxGuns.GRENADE_LAUNCH: "Salida de la granada: tonk hueco | cada granada lanzada",
	SfxGuns.GRENADE_BOUNCE: "Rebote de la granada: tok pequeno (flojo) | cada rebote con velocidad",
	SfxGuns.THRUSTER_LAUNCH: "Salida del propulsor: pff corto y flojo | cada propulsor lanzado",
	SfxGuns.THRUSTER_STICK: "El propulsor se pega: clac metalico y arranque de siseo | al pegarse a algo",
	SfxGuns.THRUSTER_PUSH: "Empuje del propulsor: siseo corto y discreto | al pegarse a un jugador",
	SfxGuns.EXPLOSION_BIG: "Explosion grande: golpe grave, rugido y crujido | explota un cohete o una granada",
	SfxGuns.EXPLOSION_SMALL: "Explosion pequena | explota la bala dorada o un propulsor",
	SfxGuns.SWORD_SWING: "Tajo de espada: silbido agudo que sube y baja | cada ataque con la espada en la mano",
	SfxGuns.SPEAR_THRUST: "Estocada de lanza: fwip corto y estrecho | cada ataque con la lanza en la mano",
	SfxGuns.WEAPON_PICK: "Recoger un arma: clic-clac | al coger un arma del suelo",
	SfxGuns.WEAPON_THROW: "Lanzar un arma: soplido corto y flojo | al lanzar el arma",
	SfxGuns.WEAPON_DROP: "Arma que cae: golpe sordo y traqueteo | cuando un arma suelta se queda quieta en el suelo",
	SfxTraps.SPIKES: "Pinchos: tsk metalico y golpe sordo | un jugador toca los pinchos",
	SfxTraps.LAVA: "Lava: chisporroteo breve | un jugador toca la lava",
	SfxTraps.SAW: "Sierra: rasgado metalico | un jugador toca la sierra (no en bucle)",
	SfxTraps.LASER_ON: "Zumbido electrico corto | cada vez que un laser se enciende (no continuo)",
	SfxTraps.LASER_HIT: "Chasquido electrico | un jugador toca un rayo laser o el laser barredor",
	SfxTraps.CRATE_HIT: "Golpe de madera | una caja rompible recibe un golpe",
	SfxTraps.CRATE_BREAK: "Rotura de caja con astillas | una caja rompible se rompe",
	SfxTraps.CRUSH: "Golpe sordo y grave | las paredes que aplastan acaban de cerrarse",
	SfxTraps.PENDULUM_WHOOSH: "Silbido bajo y suave | la bola del pendulo pasa por abajo con un jugador a menos de 320 px",
	SfxTraps.PENDULUM_HIT: "Golpe seco con clonc metalico | la bola del pendulo da a un jugador",
	SfxTraps.GHOST_WARN: "Dos notas suaves que bajan | la plataforma fantasma empieza a avisar de que se va",
	SfxTraps.BOSS_HIT: "Golpe de piedra grave con cascajo | el ataque de un guardian del trono (Jefes) da a un jugador",
	SfxTraps.BOSS_ROAR: "Rugido grave que tiembla y sube | un guardian del trono pasa a la fase 2 o a la 3",
}
## Rachas de ejemplo: archivo, sonido, intervalo (ms) y disparos.
const BURSTS: Array = [
	["rafaga_minigun_30_por_segundo", SfxGuns.SHOT_MINIGUN, 33.3, 30],
	["rafaga_uzi_10_por_segundo", SfxGuns.SHOT_UZI, 100.0, 10],
	["rafaga_laser_20_por_segundo", SfxGuns.SHOT_LASER, 50.0, 20],
	["rafaga_ak_7_por_segundo", SfxGuns.SHOT_AK, 142.0, 7],
	["rafaga_m16_3_balas", SfxGuns.SHOT_M16, 66.0, 3],
]


static func _get_dir() -> String:
	return ProjectSettings.globalize_path("res://").path_join(OUT_DIR)


static func _all_new_names() -> Array[StringName]:
	var names: Array[StringName] = []
	names.append_array(SfxGuns.NAMES)
	names.append_array(SfxTraps.NAMES)
	return names


static func _get_stream(sound: StringName) -> AudioStreamWAV:
	if SfxLibrary.has_sound(sound):
		return SfxLibrary.render(sound)
	var recipe: SfxSynth.Recipe = AbilitySfx.get_recipe(sound)
	if recipe != null:
		return SfxSynth.render(recipe, AbilitySfx.get_sound_seed(sound))
	recipe = SfxGuns.get_recipe(sound)
	if recipe != null:
		return SfxSynth.render(recipe, SfxGuns.get_sound_seed(sound))
	return SfxSynth.render(SfxTraps.get_recipe(sound), SfxTraps.get_sound_seed(sound))


func test_every_new_sound_has_a_description() -> void:
	for sound: StringName in _all_new_names():
		assert_true(INFO.has(sound), "%s no tiene descripcion" % sound)
		assert_true(INFO[sound].contains(" | "), "%s: 'que es | cuando suena'" % sound)
	assert_eq(INFO.size(), _all_new_names().size())


func test_wavs_readme_and_table_are_written() -> void:
	var dir: String = _get_dir()
	assert_eq(DirAccess.make_dir_recursive_absolute(dir), OK, "se crea %s" % dir)
	var readme: PackedStringArray = PackedStringArray()
	readme.append(
		"Efectos de sonido de Super Stick Brawl, generados por codigo (ningun archivo de audio en el juego)."
	)
	readme.append("Estos WAV son lo mismo que suena dentro del juego (22050 Hz, 16 bits, mono).")
	readme.append(
		"Dentro del juego cada reproduccion varia el tono +/- 4 % y se coloca a izquierda o derecha."
	)
	readme.append("")
	readme.append("== Nuevos: armas, lanzadores, cuerpo a cuerpo y manejo del arma (SfxGuns) ==")
	for sound: StringName in SfxGuns.NAMES:
		readme.append(_describe(sound))
	readme.append("")
	readme.append("== Nuevos: trampas y mecanicas de los mapas (SfxTraps) ==")
	for sound: StringName in SfxTraps.NAMES:
		readme.append(_describe(sound))
	readme.append("")
	readme.append("== Que ya existian (para comparar) ==")
	for sound: StringName in SfxLibrary.NAMES:
		readme.append(_describe_old(sound))
	for sound: StringName in AbilitySfx.NAMES:
		readme.append(_describe_old(sound))
	readme.append("")
	readme.append(
		"== Rachas de ejemplo (como suenan al repetirse; en el juego el reproductor limita a 3 voces del mismo sonido) =="
	)
	for burst: Array in BURSTS:
		var interval_ms: float = burst[2]
		var count: int = burst[3]
		readme.append(
			"%s.wav: %s, %d veces en %d ms"
			% [burst[0], burst[1], count, roundi(interval_ms * float(count - 1))],
		)
	assert_true(_write_text(dir.path_join("LEEME.txt"), "\r\n".join(readme) + "\r\n"))

	var every: Array[StringName] = SfxLibrary.NAMES.duplicate()
	every.append_array(AbilitySfx.NAMES)
	every.append_array(_all_new_names())
	var table: PackedStringArray = PackedStringArray()
	table.append(
		"| Sonido | Duracion (ms) | Pico | Centroide (Hz) | < 200 Hz | 200 Hz - 2 kHz | > 2 kHz |"
	)
	table.append("|---|---:|---:|---:|---:|---:|---:|")
	for sound: StringName in every:
		var stream: AudioStreamWAV = _get_stream(sound)
		var path: String = dir.path_join("%s.wav" % sound)
		assert_eq(stream.save_to_wav(path), OK, "se escribe %s" % path)
		_check_wav(path, stream)
		var stats: Dictionary[StringName, float] = SfxSpectrum.analyze(SfxSynth.get_samples(stream))
		table.append(
			"| `%s` | %d | %.2f | %d | %d %% | %d %% | %d %% |"
			% [
				sound,
				roundi(stats[&"duration_ms"]),
				stats[&"peak"],
				roundi(stats[&"centroid_hz"]),
				roundi(stats[&"low"] * 100.0),
				roundi(stats[&"mid"] * 100.0),
				roundi(stats[&"high"] * 100.0),
			],
		)
	for burst: Array in BURSTS:
		var sound: StringName = burst[1]
		var interval_ms: float = burst[2]
		var count: int = burst[3]
		var mix: PackedFloat32Array = SfxSpectrum.mix_repeated(
			SfxSynth.get_samples(_get_stream(sound)),
			interval_ms,
			count,
		)
		var stream: AudioStreamWAV = SfxSynth.to_stream(mix)
		var path: String = dir.path_join("%s.wav" % burst[0])
		assert_eq(stream.save_to_wav(path), OK)
		_check_wav(path, stream)
		table.append(
			"| racha `%s` (%d en %d ms) | %d | %.2f | | | | |"
			% [
				sound,
				count,
				roundi(interval_ms * float(count - 1)),
				roundi(float(mix.size()) * 1000.0 / float(SfxSynth.SAMPLE_RATE)),
				SfxSynth.get_peak(mix),
			],
		)
	assert_true(_write_text(dir.path_join("tabla.txt"), "\n".join(table) + "\n"))
	gut.p("WAV, LEEME.txt y tabla.txt en %s" % dir)


## Las dos pistas de musica (un bucle entero cada una, empezando en el primer pulso) en
## `.out\sfx\music_<pista>.wav`, para oirlas y para el video del parcial.
func test_music_tracks_are_written() -> void:
	var dir: String = _get_dir()
	assert_eq(DirAccess.make_dir_recursive_absolute(dir), OK)
	for track: StringName in MusicSynth.NAMES:
		var stream: AudioStreamWAV = MusicSynth.render(track)
		assert_not_null(stream, "se genera %s" % track)
		if stream == null:
			continue
		var path: String = dir.path_join("music_%s.wav" % String(track).to_lower())
		assert_eq(stream.save_to_wav(path), OK, "se escribe %s" % path)
		var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
		assert_eq(bytes.slice(0, 4).get_string_from_ascii(), "RIFF", "%s: cabecera RIFF" % path)
		assert_eq(bytes.decode_u32(24), MusicSynth.SAMPLE_RATE, "%s: frecuencia" % path)
		@warning_ignore("integer_division")
		var samples: int = (bytes.size() - HEADER_BYTES) / 2
		assert_eq(samples, MusicSynth.get_loop_samples(track), "%s: un bucle entero" % path)


func _describe(sound: StringName) -> String:
	var parts: PackedStringArray = INFO[sound].split(" | ")
	var stream: AudioStreamWAV = _get_stream(sound)
	return "%s.wav (%d ms, pico %.2f)\r\n    Es: %s\r\n    Suena: %s" % [
		sound,
		roundi(stream.get_length() * 1000.0),
		SfxSynth.get_peak(SfxSynth.get_samples(stream)),
		parts[0],
		parts[1],
	]


func _describe_old(sound: StringName) -> String:
	var stream: AudioStreamWAV = _get_stream(sound)
	return "%s.wav (%d ms, pico %.2f)" % [
		sound,
		roundi(stream.get_length() * 1000.0),
		SfxSynth.get_peak(SfxSynth.get_samples(stream)),
	]


func _write_text(path: String, text: String) -> bool:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(text)
	file.close()
	return true


## Un WAV bien escrito: cabecera RIFF/WAVE, mono de 16 bits a 22050 Hz y las muestras del sonido.
func _check_wav(path: String, stream: AudioStreamWAV) -> void:
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	assert_gt(bytes.size(), HEADER_BYTES, "%s tiene datos" % path)
	assert_eq(bytes.slice(0, 4).get_string_from_ascii(), "RIFF", "%s: cabecera RIFF" % path)
	assert_eq(bytes.slice(8, 12).get_string_from_ascii(), "WAVE", "%s: formato WAVE" % path)
	assert_eq(bytes.decode_u16(22), 1, "%s: mono" % path)
	assert_eq(bytes.decode_u32(24), SfxSynth.SAMPLE_RATE, "%s: frecuencia" % path)
	assert_eq(bytes.decode_u16(34), 16, "%s: 16 bits" % path)
	assert_eq(
		bytes.size() - HEADER_BYTES,
		stream.data.size(),
		"%s: tantas muestras como el sonido" % path,
	)
