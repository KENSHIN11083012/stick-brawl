class_name AbilitySfx
extends RefCounted
## Los sonidos de las habilidades: un nombre y una receta de SfxSynth por habilidad, como los de
## SfxLibrary pero aparte (AbilityFx los da de alta en SfxPlayer al arrancar, con register_sound).
## Suenan cada pocos segundos, asi que son cortos y flojos: ninguno pasa de PEAK (0.5 es el tope
## pedido; los golpes van a 0.88).

const DASH: StringName = &"ability_dash"
const BLINK: StringName = &"ability_blink"
const STOMP: StringName = &"ability_stomp"
const WAVE: StringName = &"ability_wave"

## Todos, en orden fijo (el indice entra en la semilla de cada uno).
const NAMES: Array[StringName] = [DASH, BLINK, STOMP, WAVE]
const PEAK: float = 0.45
const SEED_BASE: int = 7001


## Receta de un sonido, o null si el nombre no existe.
static func get_recipe(sound: StringName) -> SfxSynth.Recipe:
	match sound:
		DASH:
			return _dash()
		BLINK:
			return _blink()
		STOMP:
			return _stomp()
		WAVE:
			return _wave()
	return null


static func get_sound_seed(sound: StringName) -> int:
	return SEED_BASE + NAMES.find(sound)


## Da de alta todos los sonidos en `player`. Devuelve cuantos entraron.
static func register_all(player: SfxPlayer) -> int:
	var added: int = 0
	for sound: StringName in NAMES:
		if player.register_sound(sound, get_recipe(sound), get_sound_seed(sound)):
			added += 1
	return added


## Embestida: un soplo de aire corto que se cierra, con un poco de cuerpo grave.
static func _dash() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe()
	var rush: SfxSynth.Layer = recipe.add(SfxSynth.Wave.NOISE, 0.0, 170.0, 7000.0, 7000.0, 1.0, 1.2)
	rush.attack_ms = 14.0
	rush.cutoff_from = 2400.0
	rush.cutoff_to = 450.0
	recipe.add(SfxSynth.Wave.SINE, 0.0, 140.0, 180.0, 85.0, 0.5, 2.0)
	return recipe


## Blink: un "zip" corto y limpio que sube, con un poco de aire.
static func _blink() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe()
	var zip: SfxSynth.Layer = recipe.add(SfxSynth.Wave.SINE, 0.0, 110.0, 520.0, 1250.0, 1.0, 1.5)
	zip.attack_ms = 4.0
	var shine: SfxSynth.Layer = recipe.add(
		SfxSynth.Wave.TRIANGLE,
		20.0,
		90.0,
		1040.0,
		2100.0,
		0.25,
		1.5,
	)
	shine.attack_ms = 6.0
	var air: SfxSynth.Layer = recipe.add(SfxSynth.Wave.NOISE, 0.0, 70.0, 6000.0, 6000.0, 0.3, 2.0)
	air.cutoff_from = 3000.0
	air.cutoff_to = 800.0
	return recipe


## Pisoton (al aterrizar): un golpe grave y sordo contra el suelo, con algo de polvo.
static func _stomp() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe()
	recipe.add(SfxSynth.Wave.SINE, 0.0, 230.0, 120.0, 38.0, 1.2, 1.6)
	var dust: SfxSynth.Layer = recipe.add(SfxSynth.Wave.NOISE, 0.0, 160.0, 4000.0, 4000.0, 0.7, 2.0)
	dust.attack_ms = 1.0
	dust.cutoff_from = 1800.0
	dust.cutoff_to = 200.0
	return recipe


## Onda de choque: un empujon de aire que se abre, con un grave corto debajo.
static func _wave() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe()
	var push: SfxSynth.Layer = recipe.add(SfxSynth.Wave.NOISE, 0.0, 200.0, 6000.0, 6000.0, 1.0, 1.3)
	push.attack_ms = 10.0
	push.cutoff_from = 700.0
	push.cutoff_to = 2400.0
	recipe.add(SfxSynth.Wave.SINE, 0.0, 180.0, 95.0, 60.0, 0.8, 1.5)
	return recipe


static func _recipe() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = SfxSynth.Recipe.new()
	recipe.peak = PEAK
	return recipe
