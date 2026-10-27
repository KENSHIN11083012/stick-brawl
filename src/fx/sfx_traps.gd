class_name SfxTraps
extends RefCounted
## Los sonidos de las trampas y de las mecanicas de los mapas, aparte de SfxLibrary (SfxPlayer los da
## de alta al arrancar con register_sound, igual que AbilitySfx). Ninguno viene de un archivo y
## ninguno suena en bucle: cada uno es un solo golpe corto, al tocar o en el instante en que algo
## cambia (el laser se enciende, las paredes se cierran, la plataforma va a desaparecer).
##
##   pinchos              un "tsk" metalico con un golpe sordo detras
##   lava                 un chisporroteo breve: siseo y unos estallidos pequenos
##   sierra               un rasgado metalico de sierra, al golpear
##   laser (encenderse)   un zumbido electrico corto, una vez por rayo
##   laser (tocar)        un chasquido electrico (tambien el del laser barredor)
##   cajas                un golpe de madera, y la rotura con astillas
##   paredes que aplastan un golpe sordo y grave al cerrarse
##   pendulo              un silbido bajo al pasar cerca, y un golpe seco al dar
##   plataforma fantasma  un aviso suave, dos notas que bajan, antes de desaparecer
##   guardianes (Jefes)   un golpe de piedra grave con cascajo, al dar su ataque
##   guardian (cambio     un rugido grave que tiembla y sube, al pasar a la fase 2 y a la 3 (P8a)
##   de fase)
##
## Misma regla que los de las armas: pico por debajo del de su categoria, fundido al principio y al
## final, nada de mas de 600 ms.

const SPIKES: StringName = &"trap_spikes"
const LAVA: StringName = &"trap_lava"
const SAW: StringName = &"trap_saw"
const LASER_ON: StringName = &"trap_laser_on"
const LASER_HIT: StringName = &"trap_laser_hit"
const CRATE_HIT: StringName = &"trap_crate_hit"
const CRATE_BREAK: StringName = &"trap_crate_break"
const CRUSH: StringName = &"trap_crush"
const PENDULUM_WHOOSH: StringName = &"trap_pendulum_whoosh"
const PENDULUM_HIT: StringName = &"trap_pendulum_hit"
const GHOST_WARN: StringName = &"trap_ghost_warn"
const BOSS_HIT: StringName = &"trap_boss_hit"
const BOSS_ROAR: StringName = &"trap_boss_roar"

## Todos, en orden fijo (el indice entra en la semilla de cada uno).
const NAMES: Array[StringName] = [
	SPIKES,
	LAVA,
	SAW,
	LASER_ON,
	LASER_HIT,
	CRATE_HIT,
	CRATE_BREAK,
	CRUSH,
	PENDULUM_WHOOSH,
	PENDULUM_HIT,
	GHOST_WARN,
	BOSS_HIT,
	BOSS_ROAR,
]
const SEED_BASE: int = 7201
const PEAK_HIT: float = 0.5
const PEAK_SOFT: float = 0.26
const PEAK_CRUSH: float = 0.65
## Volumenes (dB respecto al propio) de lo que no es un golpe a un jugador.
const LASER_ON_VOLUME_DB: float = -4.0
const CRUSH_VOLUME_DB: float = 0.0
const GHOST_VOLUME_DB: float = -3.0
const WHOOSH_VOLUME_DB: float = -6.0
const ROAR_VOLUME_DB: float = 0.0


## Sonido del golpe de una trampa (el `attack_id` del golpe, TrapAuthority.ATTACK_*). Vacio si ese
## golpe no lleva sonido propio (el de las paredes: ya suena al cerrarse).
static func get_hit_sound(attack_id: int) -> StringName:
	match attack_id:
		TrapAuthority.ATTACK_SPIKES:
			return SPIKES
		TrapAuthority.ATTACK_LAVA:
			return LAVA
		TrapAuthority.ATTACK_SAW:
			return SAW
		TrapAuthority.ATTACK_LASER, TrapAuthority.ATTACK_SWEEP_LASER:
			return LASER_HIT
		TrapAuthority.ATTACK_PENDULUM:
			return PENDULUM_HIT
		TrapAuthority.ATTACK_BOSS_DOORKEEPER, TrapAuthority.ATTACK_BOSS_ARMOUR:
			return BOSS_HIT
		TrapAuthority.ATTACK_BOSS_JESTER, TrapAuthority.ATTACK_BOSS_THRONE:
			return BOSS_HIT
	return &""


## Receta de un sonido, o null si el nombre no existe.
static func get_recipe(sound: StringName) -> SfxSynth.Recipe:
	match sound:
		SPIKES:
			return _spikes()
		LAVA:
			return _lava()
		SAW:
			return _saw()
		LASER_ON:
			return _laser_on()
		LASER_HIT:
			return _laser_hit()
		CRATE_HIT:
			return _crate_hit()
		CRATE_BREAK:
			return _crate_break()
		CRUSH:
			return _crush()
		PENDULUM_WHOOSH:
			return _pendulum_whoosh()
		PENDULUM_HIT:
			return _pendulum_hit()
		GHOST_WARN:
			return _ghost_warn()
		BOSS_HIT:
			return _boss_hit()
		BOSS_ROAR:
			return _boss_roar()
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


## Pinchos: un "tsk" metalico, un golpe sordo y un tintineo breve.
static func _spikes() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe(PEAK_HIT)
	_noise(recipe, 0.0, 40.0, 3.0, 2.5, 6000.0, 2500.0, 1500.0, 1500.0, 1.0, 16000.0)
	_tone(recipe, SfxSynth.Wave.SINE, 0.0, 90.0, 190.0, 80.0, 0.6, 2.0)
	_tone(recipe, SfxSynth.Wave.TRIANGLE, 0.0, 80.0, 1800.0, 1500.0, 0.3, 3.0)
	return recipe


## Lava: un siseo breve con cinco estallidos pequenos repartidos y un "bloop" grave.
static func _lava() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe(0.42)
	_noise(recipe, 0.0, 240.0, 0.8, 1.2, 7000.0, 7000.0, 2500.0, 2500.0, 10.0, 16000.0)
	var starts: Array[float] = [20.0, 55.0, 95.0, 140.0, 190.0]
	var gains: Array[float] = [1.0, 0.8, 0.9, 0.6, 0.5]
	for index: int in starts.size():
		_noise(
			recipe,
			starts[index],
			12.0,
			gains[index],
			2.0,
			5000.0,
			2500.0,
			1200.0,
			1200.0,
			1.0,
			16000.0,
		)
	_tone(recipe, SfxSynth.Wave.SINE, 0.0, 80.0, 110.0, 60.0, 0.5, 2.0)
	return recipe


## Sierra: un rasgado metalico (sierra con un temblor) con ruido agudo y un golpe seco.
static func _saw() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe(PEAK_HIT)
	var rasp: SfxSynth.Layer = _tone(recipe, SfxSynth.Wave.SAW, 0.0, 140.0, 520.0, 880.0, 0.5, 1.0)
	rasp.cutoff_from = 3200.0
	rasp.vibrato_hz = 45.0
	rasp.vibrato_depth = 0.05
	_noise(recipe, 0.0, 120.0, 0.6, 1.5, 7000.0, 7000.0, 1800.0, 1800.0, 2.0, 16000.0)
	_tone(recipe, SfxSynth.Wave.SINE, 0.0, 60.0, 160.0, 80.0, 0.6, 2.0)
	return recipe


## Laser al encenderse: un zumbido electrico corto (sierra grave), una barrida aguda y chisporroteo.
static func _laser_on() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe(0.4)
	var hum: SfxSynth.Layer = _tone(recipe, SfxSynth.Wave.SAW, 0.0, 160.0, 140.0, 140.0, 0.7, 0.8)
	hum.attack_ms = 12.0
	hum.cutoff_from = 1200.0
	var zap: SfxSynth.Layer = _tone(
		recipe,
		SfxSynth.Wave.SQUARE,
		0.0,
		70.0,
		1500.0,
		500.0,
		0.3,
		1.5,
	)
	zap.cutoff_from = 3000.0
	_noise(recipe, 0.0, 100.0, 0.25, 2.0, 7000.0, 7000.0, 3000.0, 3000.0, 1.0, 16000.0)
	return recipe


## Laser al tocar a alguien: un chasquido electrico agudo que cae.
static func _laser_hit() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe(0.45)
	var zap: SfxSynth.Layer = _tone(
		recipe,
		SfxSynth.Wave.SQUARE,
		0.0,
		90.0,
		2600.0,
		300.0,
		0.6,
		1.5,
	)
	zap.cutoff_from = 4000.0
	zap.vibrato_hz = 70.0
	zap.vibrato_depth = 0.1
	_tone(recipe, SfxSynth.Wave.SAW, 0.0, 90.0, 400.0, 120.0, 0.5, 1.5)
	_noise(recipe, 0.0, 40.0, 0.4, 2.0, 7000.0, 7000.0, 2500.0, 2500.0, 1.0, 16000.0)
	return recipe


## Caja: un golpe de madera, seco y corto.
static func _crate_hit() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe(0.4)
	_tone(recipe, SfxSynth.Wave.SINE, 0.0, 60.0, 220.0, 140.0, 1.0, 3.0)
	_tone(recipe, SfxSynth.Wave.TRIANGLE, 0.0, 50.0, 440.0, 300.0, 0.4, 3.0)
	_noise(recipe, 0.0, 25.0, 1.0, 2.0, 2500.0, 700.0, 300.0, 300.0, 1.0, 12000.0)
	return recipe


## Caja rota: un crujido, un golpe grave y astillas que caen una a una.
static func _crate_break() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe(PEAK_HIT)
	_noise(recipe, 0.0, 50.0, 0.9, 2.5, 4500.0, 900.0, 0.0, 0.0, 1.0, 14000.0)
	_tone(recipe, SfxSynth.Wave.SINE, 0.0, 100.0, 160.0, 70.0, 0.8, 2.0)
	var starts: Array[float] = [40.0, 75.0, 120.0, 170.0]
	var gains: Array[float] = [1.0, 0.8, 0.6, 0.4]
	for index: int in starts.size():
		_noise(
			recipe,
			starts[index],
			18.0,
			gains[index],
			2.0,
			3500.0,
			1500.0,
			900.0,
			900.0,
			1.0,
			14000.0,
		)
	return recipe


## Paredes que se cierran: un golpe sordo y grave, sin metal.
static func _crush() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe(PEAK_CRUSH)
	var thud: SfxSynth.Layer = _tone(recipe, SfxSynth.Wave.SINE, 0.0, 220.0, 110.0, 40.0, 1.0, 1.8)
	thud.attack_ms = 2.0
	_noise(recipe, 0.0, 120.0, 3.0, 2.0, 1000.0, 150.0, 0.0, 0.0, 1.0, 6000.0)
	var rumble: SfxSynth.Layer = _tone(
		recipe,
		SfxSynth.Wave.SQUARE,
		0.0,
		180.0,
		60.0,
		40.0,
		0.25,
		1.5,
	)
	rumble.cutoff_from = 300.0
	return recipe


## Pendulo al pasar cerca: un silbido bajo y suave, ruido que sube y baja.
static func _pendulum_whoosh() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe(PEAK_SOFT * 0.85)
	_noise(recipe, 0.0, 110.0, 1.0, 0.5, 150.0, 700.0, 0.0, 0.0, 70.0, 6000.0)
	_noise(recipe, 80.0, 120.0, 1.0, 1.5, 700.0, 150.0, 0.0, 0.0, 20.0, 6000.0)
	return recipe


## Pendulo al dar: un golpe seco con un "clonc" metalico.
static func _pendulum_hit() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe(PEAK_HIT)
	_tone(recipe, SfxSynth.Wave.SINE, 0.0, 100.0, 190.0, 80.0, 0.8, 2.0)
	_tone(recipe, SfxSynth.Wave.TRIANGLE, 0.0, 90.0, 650.0, 420.0, 0.5, 3.0)
	_noise(recipe, 0.0, 30.0, 1.6, 2.0, 3500.0, 1000.0, 0.0, 0.0, 1.0, 12000.0)
	return recipe


## Golpe de un guardian del trono: piedra grave que cae (seno que baja), un cuerpo de triangulo apagado y
## cascajo (ruido oscuro que se apaga despacio).
static func _boss_hit() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe(PEAK_HIT)
	_tone(recipe, SfxSynth.Wave.SINE, 0.0, 220.0, 110.0, 45.0, 0.9, 2.0)
	_tone(recipe, SfxSynth.Wave.TRIANGLE, 0.0, 140.0, 240.0, 150.0, 0.4, 2.5)
	_noise(recipe, 10.0, 260.0, 0.7, 2.0, 1800.0, 600.0, 0.0, 0.0, 1.0, 9000.0)
	return recipe


## Guardian que cambia de fase: un rugido grave (sierra filtrada que tiembla y sube un poco), un cuerpo de
## seno por debajo y aire ronco. Por debajo de 600 ms, como todos.
static func _boss_roar() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe(PEAK_CRUSH)
	var growl: SfxSynth.Layer = _tone(recipe, SfxSynth.Wave.SAW, 0.0, 520.0, 70.0, 95.0, 0.8, 1.2)
	growl.attack_ms = 40.0
	growl.cutoff_from = 500.0
	growl.cutoff_to = 900.0
	growl.vibrato_hz = 22.0
	growl.vibrato_depth = 0.08
	var body: SfxSynth.Layer = _tone(recipe, SfxSynth.Wave.SINE, 0.0, 480.0, 55.0, 65.0, 0.7, 1.0)
	body.attack_ms = 30.0
	_noise(recipe, 20.0, 450.0, 0.4, 1.2, 1200.0, 700.0, 0.0, 0.0, 30.0, 6000.0)
	return recipe


## Plataforma fantasma a punto de irse: dos notas suaves que bajan, sin ruido.
static func _ghost_warn() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe(PEAK_SOFT)
	var first: SfxSynth.Layer = _tone(
		recipe,
		SfxSynth.Wave.SINE,
		0.0,
		120.0,
		784.0,
		760.0,
		1.0,
		1.0,
	)
	first.attack_ms = 15.0
	var second: SfxSynth.Layer = _tone(
		recipe,
		SfxSynth.Wave.SINE,
		90.0,
		130.0,
		659.0,
		523.0,
		1.0,
		1.0,
	)
	second.attack_ms = 15.0
	_tone(recipe, SfxSynth.Wave.SINE, 90.0, 130.0, 1318.0, 1046.0, 0.12, 1.0)
	return recipe


static func _recipe(peak: float) -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = SfxSynth.Recipe.new()
	recipe.peak = peak
	return recipe


static func _tone(
	recipe: SfxSynth.Recipe,
	wave: SfxSynth.Wave,
	delay_ms: float,
	duration_ms: float,
	freq_from: float,
	freq_to: float,
	gain: float,
	decay: float,
) -> SfxSynth.Layer:
	return recipe.add(wave, delay_ms, duration_ms, freq_from, freq_to, gain, decay)


## Una capa de ruido con paso bajo (y paso alto si `high_from` > 0). Ver SfxGuns._noise.
static func _noise(
	recipe: SfxSynth.Recipe,
	delay_ms: float,
	duration_ms: float,
	gain: float,
	decay: float,
	low_from: float,
	low_to: float,
	high_from: float = 0.0,
	high_to: float = 0.0,
	attack_ms: float = 1.0,
	rate: float = 9000.0,
) -> SfxSynth.Layer:
	var layer: SfxSynth.Layer = recipe.add(
		SfxSynth.Wave.NOISE,
		delay_ms,
		duration_ms,
		rate,
		rate,
		gain,
		decay,
	)
	layer.attack_ms = attack_ms
	layer.cutoff_from = low_from
	layer.cutoff_to = low_to
	layer.highpass_from = high_from
	layer.highpass_to = high_to
	return layer
