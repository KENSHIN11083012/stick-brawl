class_name AbilitySfx
extends RefCounted
## Los sonidos de las habilidades: un nombre y una receta de SfxSynth por habilidad, como los de
## SfxLibrary pero aparte (AbilityFx los da de alta en SfxPlayer al arrancar, con register_sound).
## Suenan cada pocos segundos, asi que son cortos y flojos: ninguno pasa de PEAK (0.5 es el tope
## pedido; los golpes van a 0.88).

const DASH: StringName = &"ability_dash"

## Todos, en orden fijo (el indice entra en la semilla de cada uno).
const NAMES: Array[StringName] = [DASH]
const PEAK: float = 0.45
const SEED_BASE: int = 7001


## Receta de un sonido, o null si el nombre no existe.
static func get_recipe(sound: StringName) -> SfxSynth.Recipe:
	match sound:
		DASH:
			return _dash()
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


static func _recipe() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = SfxSynth.Recipe.new()
	recipe.peak = PEAK
	return recipe
