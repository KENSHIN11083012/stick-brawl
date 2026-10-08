class_name SfxLibrary
extends RefCounted
## Los efectos de sonido del juego, por nombre: cada uno es una receta de SfxSynth. Ninguno viene
## de un archivo. SfxPlayer los genera todos al arrancar (render_all) y los reproduce por nombre.
## Los nombres son la API: quien quiera un sonido llama a SfxPlayer.play(SfxLibrary.JUMP).

const JUMP: StringName = &"jump"
const AIR_JUMP: StringName = &"air_jump"
const LAND: StringName = &"land"
const PUNCH_WHOOSH: StringName = &"punch_whoosh"
const HIT_LIGHT: StringName = &"hit_light"
const HIT_HEAVY: StringName = &"hit_heavy"
const KO: StringName = &"ko"
const RESPAWN: StringName = &"respawn"
const UI_MOVE: StringName = &"ui_move"
const UI_ACCEPT: StringName = &"ui_accept"
const UI_BACK: StringName = &"ui_back"
const COUNTDOWN_BEEP: StringName = &"countdown_beep"
const GO: StringName = &"go"
const ROUND_END: StringName = &"round_end"
const PISTOL_SHOT: StringName = &"pistol_shot"
const PISTOL_CLICK: StringName = &"pistol_click"

## Todos los sonidos, en orden fijo (el indice entra en la semilla de cada uno).
const NAMES: Array[StringName] = [
	JUMP,
	AIR_JUMP,
	LAND,
	PUNCH_WHOOSH,
	HIT_LIGHT,
	HIT_HEAVY,
	KO,
	RESPAWN,
	UI_MOVE,
	UI_ACCEPT,
	UI_BACK,
	COUNTDOWN_BEEP,
	GO,
	ROUND_END,
	PISTOL_SHOT,
	PISTOL_CLICK,
]
const DEFAULT_SEED: int = 1
const MIN_DURATION_MS: float = 30.0
const MAX_DURATION_MS: float = 600.0
const PEAK_GAME: float = 0.8
const PEAK_HIT: float = 0.88
const PEAK_UI: float = 0.5
## Volumen de los saltos: muy por debajo de los golpes. Suenan decenas de veces por partida y a Erick el
## primer intento (onda cuadrada subiendo, fuerte) le resulto fastidioso.
const PEAK_JUMP: float = 0.3
## Volumen de un disparo: se repite muchas veces seguidas, asi que va por debajo de los golpes.
const PEAK_SHOT: float = 0.5
const PEAK_CLICK: float = 0.3


static func has_sound(sound: StringName) -> bool:
	return NAMES.has(sound)


## Semilla con la que se genera cada sonido a partir de la semilla de la libreria.
static func get_sound_seed(sound: StringName, seed_value: int = DEFAULT_SEED) -> int:
	return seed_value * 31 + NAMES.find(sound)


## Genera un sonido. Nombre desconocido: null.
static func render(sound: StringName, seed_value: int = DEFAULT_SEED) -> AudioStreamWAV:
	var recipe: SfxSynth.Recipe = get_recipe(sound)
	if recipe == null:
		return null
	return SfxSynth.render(recipe, get_sound_seed(sound, seed_value))


## Genera todos los sonidos: nombre -> AudioStreamWAV.
static func render_all(seed_value: int = DEFAULT_SEED) -> Dictionary[StringName, AudioStreamWAV]:
	var streams: Dictionary[StringName, AudioStreamWAV] = { }
	for sound: StringName in NAMES:
		streams[sound] = render(sound, seed_value)
	return streams


## Receta de un sonido, o null si el nombre no existe.
static func get_recipe(sound: StringName) -> SfxSynth.Recipe:
	match sound:
		JUMP:
			return _jump()
		AIR_JUMP:
			return _air_jump()
		LAND:
			return _land()
		PUNCH_WHOOSH:
			return _punch_whoosh()
		HIT_LIGHT:
			return _hit_light()
		HIT_HEAVY:
			return _hit_heavy()
		KO:
			return _ko()
		RESPAWN:
			return _respawn()
		UI_MOVE:
			return _ui_move()
		UI_ACCEPT:
			return _two_notes(660.0, 990.0)
		UI_BACK:
			return _two_notes(620.0, 415.0)
		COUNTDOWN_BEEP:
			return _beep(440.0, 130.0, PEAK_GAME * 0.8)
		GO:
			return _go()
		ROUND_END:
			return _round_end()
		PISTOL_SHOT:
			return _pistol_shot()
		PISTOL_CLICK:
			return _pistol_click()
	return null


## Salto: un "bup" corto, grave y suave. Nada de ondas cuadradas ni barridos largos.
static func _jump() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe(PEAK_JUMP)
	var body: SfxSynth.Layer = recipe.add(SfxSynth.Wave.TRIANGLE, 0.0, 80.0, 200.0, 300.0, 1.0, 2.0)
	body.cutoff_from = 900.0
	body.cutoff_to = 500.0
	return recipe


## Salto aereo: igual de discreto, un poco mas agudo para distinguirlo del de suelo.
static func _air_jump() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe(PEAK_JUMP)
	var body: SfxSynth.Layer = recipe.add(SfxSynth.Wave.SINE, 0.0, 90.0, 320.0, 470.0, 1.0, 2.0)
	body.cutoff_from = 1400.0
	body.cutoff_to = 800.0
	return recipe


## Aterrizaje: golpe grave y sordo.
static func _land() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe(PEAK_GAME * 0.8)
	recipe.add(SfxSynth.Wave.SINE, 0.0, 110.0, 150.0, 55.0, 1.0, 2.0)
	var dust: SfxSynth.Layer = recipe.add(SfxSynth.Wave.NOISE, 0.0, 70.0, 3000.0, 3000.0, 0.5, 2.0)
	dust.cutoff_from = 900.0
	dust.cutoff_to = 200.0
	return recipe


## Punetazo al aire: ruido filtrado que se abre y se cierra.
static func _punch_whoosh() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe(PEAK_GAME * 0.7)
	var rise: SfxSynth.Layer = recipe.add(SfxSynth.Wave.NOISE, 0.0, 100.0, 9000.0, 9000.0, 1.0, 0.5)
	rise.attack_ms = 45.0
	rise.release_ms = 30.0
	rise.cutoff_from = 400.0
	rise.cutoff_to = 3000.0
	var fall: SfxSynth.Layer = recipe.add(
		SfxSynth.Wave.NOISE,
		70.0,
		100.0,
		9000.0,
		9000.0,
		1.0,
		1.5,
	)
	fall.attack_ms = 25.0
	fall.cutoff_from = 3000.0
	fall.cutoff_to = 500.0
	return recipe


## Golpe flojo: chasquido corto con algo de cuerpo.
static func _hit_light() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe(PEAK_HIT * 0.9)
	var snap: SfxSynth.Layer = recipe.add(SfxSynth.Wave.NOISE, 0.0, 55.0, 8000.0, 8000.0, 0.9, 2.0)
	snap.attack_ms = 1.0
	snap.cutoff_from = 5000.0
	snap.cutoff_to = 900.0
	recipe.add(SfxSynth.Wave.SINE, 0.0, 90.0, 260.0, 120.0, 0.8, 2.0)
	return recipe


## Golpe fuerte: mas largo, mas grave y con crujido.
static func _hit_heavy() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe(PEAK_HIT)
	var crash: SfxSynth.Layer = recipe.add(
		SfxSynth.Wave.NOISE,
		0.0,
		150.0,
		5000.0,
		5000.0,
		1.0,
		2.0,
	)
	crash.attack_ms = 1.0
	crash.cutoff_from = 3500.0
	crash.cutoff_to = 300.0
	recipe.add(SfxSynth.Wave.SINE, 0.0, 260.0, 130.0, 42.0, 1.2, 1.5)
	var crunch: SfxSynth.Layer = recipe.add(SfxSynth.Wave.SQUARE, 0.0, 120.0, 90.0, 45.0, 0.4, 2.0)
	crunch.cutoff_from = 600.0
	return recipe


## KO: caida larga de tono con un estallido al principio.
static func _ko() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe(PEAK_GAME)
	var fall: SfxSynth.Layer = recipe.add(SfxSynth.Wave.SAW, 0.0, 560.0, 880.0, 70.0, 0.8, 1.0)
	fall.cutoff_from = 4000.0
	fall.cutoff_to = 600.0
	fall.vibrato_hz = 9.0
	fall.vibrato_depth = 0.03
	var burst: SfxSynth.Layer = recipe.add(
		SfxSynth.Wave.NOISE,
		0.0,
		300.0,
		4000.0,
		4000.0,
		0.5,
		2.0,
	)
	burst.cutoff_from = 2500.0
	burst.cutoff_to = 200.0
	recipe.add(SfxSynth.Wave.SINE, 0.0, 200.0, 110.0, 40.0, 0.6, 2.0)
	return recipe


## Reaparicion: tono que sube con brillo.
static func _respawn() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe(PEAK_GAME * 0.8)
	var rise: SfxSynth.Layer = recipe.add(
		SfxSynth.Wave.TRIANGLE,
		0.0,
		360.0,
		330.0,
		990.0,
		0.8,
		0.5,
	)
	rise.attack_ms = 12.0
	rise.release_ms = 60.0
	rise.vibrato_hz = 14.0
	rise.vibrato_depth = 0.03
	var shine: SfxSynth.Layer = recipe.add(SfxSynth.Wave.SINE, 60.0, 300.0, 660.0, 1980.0, 0.3, 1.0)
	shine.attack_ms = 20.0
	return recipe


## Mover el foco: un toque muy corto.
static func _ui_move() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe(PEAK_UI * 0.8)
	recipe.add(SfxSynth.Wave.TRIANGLE, 0.0, 45.0, 780.0, 740.0, 1.0, 1.0)
	return recipe


## Dos notas seguidas: sube (aceptar) o baja (volver).
static func _two_notes(first: float, second: float) -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe(PEAK_UI)
	recipe.add(SfxSynth.Wave.TRIANGLE, 0.0, 62.0, first, first, 1.0, 0.5)
	recipe.add(SfxSynth.Wave.TRIANGLE, 55.0, 75.0, second, second, 1.0, 1.0)
	recipe.add(SfxSynth.Wave.SINE, 55.0, 75.0, second * 2.0, second * 2.0, 0.2, 1.0)
	return recipe


## Pitido de un solo tono (cuenta atras).
static func _beep(freq: float, duration_ms: float, peak: float) -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe(peak)
	var tone: SfxSynth.Layer = recipe.add(
		SfxSynth.Wave.SQUARE,
		0.0,
		duration_ms,
		freq,
		freq,
		0.5,
		0.5,
	)
	tone.cutoff_from = 2500.0
	recipe.add(SfxSynth.Wave.SINE, 0.0, duration_ms, freq, freq, 0.7, 0.5)
	return recipe


## "Ya": el pitido de la cuenta atras, una octava arriba y mas largo.
static func _go() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _beep(880.0, 380.0, PEAK_GAME)
	recipe.add(SfxSynth.Wave.SINE, 0.0, 380.0, 1320.0, 1320.0, 0.35, 1.0)
	return recipe


## Fin de ronda: tres notas que bajan.
static func _round_end() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe(PEAK_GAME * 0.85)
	var notes: Array[float] = [784.0, 587.0, 392.0]
	var starts: Array[float] = [0.0, 180.0, 360.0]
	var lengths: Array[float] = [190.0, 190.0, 240.0]
	for index: int in notes.size():
		recipe.add(
			SfxSynth.Wave.TRIANGLE,
			starts[index],
			lengths[index],
			notes[index],
			notes[index],
			1.0,
			0.7,
		)
		recipe.add(
			SfxSynth.Wave.SINE,
			starts[index],
			lengths[index],
			notes[index] * 0.5,
			notes[index] * 0.5,
			0.4,
			0.7,
		)
	return recipe


## Disparo de pistola: un "pop" seco y corto. Ruido que se cierra deprisa (sin agudos que raspen)
## sobre un golpe grave muy breve.
static func _pistol_shot() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe(PEAK_SHOT)
	var crack: SfxSynth.Layer = recipe.add(SfxSynth.Wave.NOISE, 0.0, 45.0, 6000.0, 6000.0, 1.0, 2.5)
	crack.attack_ms = 1.0
	crack.cutoff_from = 3800.0
	crack.cutoff_to = 700.0
	var thump: SfxSynth.Layer = recipe.add(SfxSynth.Wave.SINE, 0.0, 70.0, 190.0, 70.0, 0.8, 2.0)
	thump.attack_ms = 1.0
	return recipe


## Gatillo sin municion: un "clic" pequeno y seco.
static func _pistol_click() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe(PEAK_CLICK)
	var tick: SfxSynth.Layer = recipe.add(SfxSynth.Wave.NOISE, 0.0, 30.0, 5000.0, 5000.0, 1.0, 4.0)
	tick.attack_ms = 1.0
	tick.cutoff_from = 5000.0
	tick.cutoff_to = 2200.0
	recipe.add(SfxSynth.Wave.SINE, 0.0, 30.0, 1500.0, 1100.0, 0.5, 3.0)
	return recipe


static func _recipe(peak: float) -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = SfxSynth.Recipe.new()
	recipe.peak = peak
	return recipe
