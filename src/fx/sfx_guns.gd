class_name SfxGuns
extends RefCounted
## Los sonidos de las armas, aparte de SfxLibrary (SfxPlayer los da de alta al arrancar con
## register_sound, igual que AbilitySfx): un disparo por familia, los lanzadores y su explosion, los
## golpes de espada y lanza y el manejo del arma (recoger, lanzar, caer). Ninguno viene de un archivo.
##
## Familias (cada una se distingue de las demas por tono, duracion y cola; ver docs/TUNING.md):
##   pistola y revolver   un "pop" seco; el revolver, con mas cuerpo y un ladrido
##   pesadas              Desert Eagle (golpe grave), M1 (seco, con un "ping" fino) y sniper (cola larga)
##   automaticas          uzi, AK, M16 y minigun: de 34 a 50 ms y flojas, porque se repiten mucho
##   escopetas            mas grave y ancho: un estampido de ruido grave con cola
##   laser                agudo y electrico, una sola barrida corta
##   bouncer              un "bloop" suave, y un "ping" fino en cada rebote
##   pistola dorada       el pop de la pistola con una campanilla brillante encima
## Lanzadores: salida del cohete (un soplido), de la granada (un "tonk" hueco) y del propulsor (un
## "pff"), el rebote de la granada, el propulsor pegandose y su empuje (un siseo) y la explosion, grande
## (cohete y granada) y pequena (bala dorada y propulsor).
##
## Reglas de oido, sin poder oirlos: ningun pico pasa del de su categoria (PEAK_*), todos empiezan y
## acaban en silencio (el sintetizador les pone un fundido), nada pasa de 600 ms, y lo que se repite
## (automaticas, laser, empuje) es corto, flojo y con la mayor parte de la energia por encima de los
## 2 kHz, que es donde la musica (senos puros por debajo de 2 kHz) no llega.

const SHOT_REVOLVER: StringName = &"shot_revolver"
const SHOT_DEAGLE: StringName = &"shot_deagle"
const SHOT_M1: StringName = &"shot_m1"
const SHOT_SNIPER: StringName = &"shot_sniper"
const SHOT_UZI: StringName = &"shot_uzi"
const SHOT_AK: StringName = &"shot_ak"
const SHOT_M16: StringName = &"shot_m16"
const SHOT_MINIGUN: StringName = &"shot_minigun"
const SHOT_SHOTGUN: StringName = &"shot_shotgun"
const SHOT_SHOTGUN_MILITARY: StringName = &"shot_shotgun_military"
const SHOT_LASER: StringName = &"shot_laser"
const SHOT_BOUNCER: StringName = &"shot_bouncer"
const BOUNCER_PING: StringName = &"bouncer_ping"
const SHOT_GOLD: StringName = &"shot_gold"
const ROCKET_LAUNCH: StringName = &"rocket_launch"
const GRENADE_LAUNCH: StringName = &"grenade_launch"
const GRENADE_BOUNCE: StringName = &"grenade_bounce"
const THRUSTER_LAUNCH: StringName = &"thruster_launch"
const THRUSTER_STICK: StringName = &"thruster_stick"
const THRUSTER_PUSH: StringName = &"thruster_push"
const EXPLOSION_BIG: StringName = &"explosion_big"
const EXPLOSION_SMALL: StringName = &"explosion_small"
const SWORD_SWING: StringName = &"sword_swing"
const SPEAR_THRUST: StringName = &"spear_thrust"
const WEAPON_PICK: StringName = &"weapon_pick"
const WEAPON_THROW: StringName = &"weapon_throw"
const WEAPON_DROP: StringName = &"weapon_drop"

## Todos, en orden fijo (el indice entra en la semilla de cada uno).
const NAMES: Array[StringName] = [
	SHOT_REVOLVER,
	SHOT_DEAGLE,
	SHOT_M1,
	SHOT_SNIPER,
	SHOT_UZI,
	SHOT_AK,
	SHOT_M16,
	SHOT_MINIGUN,
	SHOT_SHOTGUN,
	SHOT_SHOTGUN_MILITARY,
	SHOT_LASER,
	SHOT_BOUNCER,
	BOUNCER_PING,
	SHOT_GOLD,
	ROCKET_LAUNCH,
	GRENADE_LAUNCH,
	GRENADE_BOUNCE,
	THRUSTER_LAUNCH,
	THRUSTER_STICK,
	THRUSTER_PUSH,
	EXPLOSION_BIG,
	EXPLOSION_SMALL,
	SWORD_SWING,
	SPEAR_THRUST,
	WEAPON_PICK,
	WEAPON_THROW,
	WEAPON_DROP,
]
## Todo lo que puede sonar al disparar un arma de fuego (la pistola incluida): los escenarios que
## cuentan disparos suman los de esta lista.
const SHOT_NAMES: Array[StringName] = [
	SfxLibrary.PISTOL_SHOT,
	SHOT_REVOLVER,
	SHOT_DEAGLE,
	SHOT_M1,
	SHOT_SNIPER,
	SHOT_UZI,
	SHOT_AK,
	SHOT_M16,
	SHOT_MINIGUN,
	SHOT_SHOTGUN,
	SHOT_SHOTGUN_MILITARY,
	SHOT_LASER,
	SHOT_BOUNCER,
	SHOT_GOLD,
]
const SEED_BASE: int = 7101
## Picos por categoria (todos por debajo de los golpes, que van a 0.88).
const PEAK_AUTO: float = 0.3
const PEAK_MINIGUN: float = 0.22
const PEAK_SHOT_HEAVY: float = 0.6
const PEAK_SHOTGUN: float = 0.62
const PEAK_LASER: float = 0.24
const PEAK_BOUNCER: float = 0.4
const PEAK_PING: float = 0.2
const PEAK_LAUNCH: float = 0.45
const PEAK_EXPLOSION_BIG: float = 0.85
const PEAK_EXPLOSION_SMALL: float = 0.6
const PEAK_MELEE: float = 0.26
const PEAK_HANDLING: float = 0.34
## Volumen del golpe de espada y de lanza respecto al suyo (el puñetazo al aire va a -12 dB).
const SWING_VOLUME_DB: float = -3.0
## Los rebotes de una bala del bouncer suenan uno tras otro: cuantos px de recorrido por segundo se
## cuentan para espaciarlos, y lo que como mucho se retrasa uno.
const PING_SPEED: float = 5000.0
const PING_MAX_DELAY: float = 0.25
const PING_VOLUME_DB: float = -4.0
## Una explosion con menos radio (px) que esto es la pequena (bala dorada, propulsor).
const SMALL_BLAST_RADIUS: float = 100.0


## Sonido de salida de un arma de fuego (de rayo). Sin arma, el de la pistola.
static func get_shot_sound(weapon: WeaponData) -> StringName:
	if weapon == null:
		return SfxLibrary.PISTOL_SHOT
	match weapon.look:
		WeaponData.Look.REVOLVER:
			return SHOT_REVOLVER
		WeaponData.Look.DEAGLE:
			return SHOT_DEAGLE
		WeaponData.Look.M1:
			return SHOT_M1
		WeaponData.Look.SNIPER:
			return SHOT_SNIPER
		WeaponData.Look.UZI:
			return SHOT_UZI
		WeaponData.Look.AK47:
			return SHOT_AK
		WeaponData.Look.M16:
			return SHOT_M16
		WeaponData.Look.MINIGUN:
			return SHOT_MINIGUN
		WeaponData.Look.SHOTGUN:
			return SHOT_SHOTGUN
		WeaponData.Look.MILITARY:
			return SHOT_SHOTGUN_MILITARY
		WeaponData.Look.LASER:
			return SHOT_LASER
		WeaponData.Look.BOUNCER:
			return SHOT_BOUNCER
		WeaponData.Look.GOLD:
			return SHOT_GOLD
	return SfxLibrary.PISTOL_SHOT


## Sonido de salida de un proyectil (cohete, granada o propulsor).
static func get_launch_sound(shell: ProjectileData) -> StringName:
	if shell == null:
		return ROCKET_LAUNCH
	match shell.look:
		ProjectileData.Look.GRENADE:
			return GRENADE_LAUNCH
		ProjectileData.Look.THRUSTER:
			return THRUSTER_LAUNCH
	return ROCKET_LAUNCH


## La explosion de un proyectil segun su radio: pequena por debajo de SMALL_BLAST_RADIUS.
static func get_explosion_sound(blast_radius: float) -> StringName:
	return EXPLOSION_SMALL if blast_radius < SMALL_BLAST_RADIUS else EXPLOSION_BIG


## Sonido del ataque de un arma cuerpo a cuerpo; sin arma (o con una de fuego), el del puñetazo.
static func get_swing_sound(weapon: WeaponData) -> StringName:
	if weapon != null and weapon.kind == WeaponData.Kind.MELEE:
		if weapon.look == WeaponData.Look.SPEAR:
			return SPEAR_THRUST
		return SWORD_SWING
	return SfxLibrary.PUNCH_WHOOSH


## Volumen (dB) del ataque de esa arma.
static func get_swing_volume_db(weapon: WeaponData, punch_db: float) -> float:
	if weapon != null and weapon.kind == WeaponData.Kind.MELEE:
		return SWING_VOLUME_DB
	return punch_db


## Receta de un sonido, o null si el nombre no existe.
static func get_recipe(sound: StringName) -> SfxSynth.Recipe:
	match sound:
		SHOT_REVOLVER:
			return _revolver()
		SHOT_DEAGLE:
			return _deagle()
		SHOT_M1:
			return _m1()
		SHOT_SNIPER:
			return _sniper()
		SHOT_UZI:
			return _auto(PEAK_AUTO, 42.0, 28.0, 4300.0, 1700.0, 160.0, 90.0, 0.2, 0.0)
		SHOT_AK:
			return _auto(PEAK_AUTO, 52.0, 38.0, 4200.0, 1500.0, 150.0, 65.0, 0.2, 0.2)
		SHOT_M16:
			return _auto(PEAK_AUTO * 0.9, 44.0, 26.0, 4200.0, 1800.0, 190.0, 100.0, 0.2, 0.0)
		SHOT_MINIGUN:
			return _auto(PEAK_MINIGUN, 34.0, 20.0, 5200.0, 2000.0, 120.0, 80.0, 0.25, 0.0)
		SHOT_SHOTGUN:
			return _shotgun()
		SHOT_SHOTGUN_MILITARY:
			return _shotgun_military()
		SHOT_LASER:
			return _laser()
		SHOT_BOUNCER:
			return _bouncer()
		BOUNCER_PING:
			return _bouncer_ping()
		SHOT_GOLD:
			return _gold()
		ROCKET_LAUNCH:
			return _rocket_launch()
		GRENADE_LAUNCH:
			return _grenade_launch()
		GRENADE_BOUNCE:
			return _grenade_bounce()
		THRUSTER_LAUNCH:
			return _thruster_launch()
		THRUSTER_STICK:
			return _thruster_stick()
		THRUSTER_PUSH:
			return _thruster_push()
		EXPLOSION_BIG:
			return _explosion_big()
		EXPLOSION_SMALL:
			return _explosion_small()
		SWORD_SWING:
			return _sword_swing()
		SPEAR_THRUST:
			return _spear_thrust()
		WEAPON_PICK:
			return _weapon_pick()
		WEAPON_THROW:
			return _weapon_throw()
		WEAPON_DROP:
			return _weapon_drop()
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

# --- Disparos ---


## Revolver: un pop seco con mas cuerpo que el de la pistola y un ladrido corto de cuadrada.
static func _revolver() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe(SfxLibrary.PEAK_SHOT)
	_noise(recipe, 0.0, 55.0, 1.3, 2.5, 4000.0, 800.0, 0.0, 0.0, 1.0, 16000.0)
	_tone(recipe, SfxSynth.Wave.SINE, 0.0, 100.0, 230.0, 75.0, 0.6, 2.0)
	var bark: SfxSynth.Layer = _tone(
		recipe,
		SfxSynth.Wave.SQUARE,
		0.0,
		45.0,
		420.0,
		200.0,
		0.3,
		2.0,
	)
	bark.cutoff_from = 1400.0
	_noise(recipe, 18.0, 75.0, 0.7, 1.5, 1500.0, 300.0)
	return recipe


## Desert Eagle: un estampido grave con crujido y una cola corta.
static func _deagle() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe(PEAK_SHOT_HEAVY)
	_noise(recipe, 0.0, 60.0, 1.8, 2.5, 5000.0, 700.0, 0.0, 0.0, 1.0, 16000.0)
	_tone(recipe, SfxSynth.Wave.SINE, 0.0, 130.0, 160.0, 50.0, 0.9, 1.8)
	_noise(recipe, 25.0, 120.0, 1.1, 1.5, 1800.0, 250.0)
	var body: SfxSynth.Layer = _tone(recipe, SfxSynth.Wave.SQUARE, 0.0, 90.0, 180.0, 90.0, 0.3, 2.0)
	body.cutoff_from = 700.0
	return recipe


## M1: un chasquido seco y un "ping" fino y breve encima, como el del cargador del fusil.
static func _m1() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe(PEAK_SHOT_HEAVY * 0.95)
	_noise(recipe, 0.0, 50.0, 2.2, 2.5, 5000.0, 1000.0, 0.0, 0.0, 1.0, 16000.0)
	_tone(recipe, SfxSynth.Wave.SINE, 0.0, 100.0, 200.0, 70.0, 0.7, 2.0)
	_tone(recipe, SfxSynth.Wave.SINE, 8.0, 70.0, 1900.0, 1650.0, 0.28, 3.0)
	_noise(recipe, 15.0, 80.0, 0.9, 1.5, 1600.0, 300.0)
	return recipe


## Sniper: un chasquido muy seco y un estampido grave con una cola larga que se apaga despacio.
static func _sniper() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe(PEAK_SHOT_HEAVY * 1.05)
	_noise(recipe, 0.0, 70.0, 2.0, 3.0, 6000.0, 800.0, 0.0, 0.0, 1.0, 16000.0)
	_tone(recipe, SfxSynth.Wave.SINE, 0.0, 280.0, 120.0, 38.0, 1.0, 1.6)
	_noise(recipe, 30.0, 290.0, 1.5, 1.4, 1400.0, 150.0)
	return recipe


## Una automatica: crujido y golpe grave de unos 40 ms. Cambian el tono del golpe, lo que dura y lo
## abierto que queda el crujido; `body` suma una cuadrada grave (el AK, mas redondo).
static func _auto(
	peak: float,
	duration_ms: float,
	crack_ms: float,
	crack_from: float,
	crack_to: float,
	thump_from: float,
	thump_to: float,
	thump_gain: float,
	body_gain: float,
) -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe(peak)
	_noise(recipe, 0.0, crack_ms, 1.0, 3.0, crack_from, crack_to, 0.0, 0.0, 1.0, 16000.0)
	_tone(recipe, SfxSynth.Wave.SINE, 0.0, duration_ms, thump_from, thump_to, thump_gain, 2.5)
	if body_gain > 0.0:
		var body: SfxSynth.Layer = _tone(
			recipe,
			SfxSynth.Wave.SQUARE,
			0.0,
			duration_ms * 0.8,
			thump_from * 1.4,
			thump_to * 1.4,
			body_gain,
			2.0,
		)
		body.cutoff_from = 900.0
	return recipe


## Escopeta: un estampido ancho de ruido grave, un golpe muy bajo y una segunda capa de ruido oscuro.
static func _shotgun() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe(PEAK_SHOTGUN)
	_noise(recipe, 0.0, 160.0, 2.2, 2.0, 2200.0, 180.0, 0.0, 0.0, 1.0, 12000.0)
	_tone(recipe, SfxSynth.Wave.SINE, 0.0, 200.0, 110.0, 38.0, 1.0, 1.7)
	_noise(recipe, 15.0, 210.0, 2.0, 1.5, 700.0, 120.0, 0.0, 0.0, 2.0, 6000.0)
	return recipe


## Escopeta militar: mas corta y mas grave, con un golpe seco de cuadrada.
static func _shotgun_military() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe(PEAK_SHOTGUN * 0.97)
	_noise(recipe, 0.0, 130.0, 1.5, 2.2, 1800.0, 160.0, 0.0, 0.0, 1.0, 12000.0)
	_tone(recipe, SfxSynth.Wave.SINE, 0.0, 170.0, 90.0, 34.0, 1.0, 1.7)
	var thud: SfxSynth.Layer = _tone(recipe, SfxSynth.Wave.SQUARE, 0.0, 80.0, 70.0, 40.0, 0.3, 2.0)
	thud.cutoff_from = 400.0
	_noise(recipe, 12.0, 160.0, 1.6, 1.5, 600.0, 110.0, 0.0, 0.0, 2.0, 6000.0)
	return recipe


## Laser: una sola barrida electrica de cuadrada y sierra que cae, con un temblor, muy corta.
static func _laser() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe(PEAK_LASER)
	var zap: SfxSynth.Layer = _tone(
		recipe,
		SfxSynth.Wave.SQUARE,
		0.0,
		55.0,
		3200.0,
		900.0,
		0.7,
		1.3,
	)
	zap.cutoff_from = 6000.0
	zap.cutoff_to = 3000.0
	zap.vibrato_hz = 60.0
	zap.vibrato_depth = 0.08
	zap.duty = 0.3
	_tone(recipe, SfxSynth.Wave.SINE, 0.0, 55.0, 1400.0, 500.0, 0.3, 1.5)
	_noise(recipe, 0.0, 18.0, 0.5, 2.0, 7000.0, 3500.0, 2500.0, 2500.0, 1.0, 16000.0)
	return recipe


## Bouncer: un "bloop" suave que cae, sin ruido.
static func _bouncer() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe(PEAK_BOUNCER)
	var body: SfxSynth.Layer = _tone(recipe, SfxSynth.Wave.SINE, 0.0, 90.0, 640.0, 300.0, 1.0, 1.5)
	body.attack_ms = 3.0
	_tone(recipe, SfxSynth.Wave.TRIANGLE, 0.0, 70.0, 1280.0, 620.0, 0.3, 2.0)
	_noise(recipe, 0.0, 15.0, 0.12, 2.0, 3000.0, 1500.0)
	return recipe


## El "ping" de cada rebote del bouncer: una campanilla fina y suave (un seno y su parcial inarmonico).
static func _bouncer_ping() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe(PEAK_PING)
	var bell: SfxSynth.Layer = _tone(
		recipe,
		SfxSynth.Wave.SINE,
		0.0,
		110.0,
		1500.0,
		1500.0,
		1.0,
		2.0,
	)
	bell.attack_ms = 1.0
	_tone(recipe, SfxSynth.Wave.SINE, 0.0, 70.0, 4140.0, 4140.0, 0.22, 3.0)
	return recipe


## Pistola dorada: el pop de la pistola con una campanilla brillante que se queda un momento.
static func _gold() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe(SfxLibrary.PEAK_SHOT)
	_noise(recipe, 0.0, 40.0, 0.8, 2.5, 5000.0, 1500.0)
	_tone(recipe, SfxSynth.Wave.SINE, 0.0, 70.0, 200.0, 90.0, 0.55, 2.0)
	var bell: SfxSynth.Layer = _tone(
		recipe,
		SfxSynth.Wave.SINE,
		0.0,
		170.0,
		2093.0,
		2093.0,
		0.4,
		2.0,
	)
	bell.attack_ms = 1.0
	_tone(recipe, SfxSynth.Wave.SINE, 12.0, 130.0, 3136.0, 3136.0, 0.2, 2.0)
	_tone(recipe, SfxSynth.Wave.SINE, 25.0, 100.0, 4186.0, 4186.0, 0.1, 2.5)
	return recipe

# --- Lanzadores y explosiones ---


## Salida del cohete: el encendido (un chasquido) y un soplido que sube y se apaga, con un zumbido grave.
static func _rocket_launch() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe(PEAK_LAUNCH)
	_noise(recipe, 0.0, 30.0, 1.5, 2.0, 3000.0, 1200.0)
	_noise(recipe, 0.0, 250.0, 4.0, 1.2, 600.0, 2600.0, 200.0, 200.0, 25.0, 12000.0)
	_tone(recipe, SfxSynth.Wave.SINE, 0.0, 200.0, 120.0, 60.0, 0.5, 1.5)
	return recipe


## Salida de la granada: un "tonk" hueco que cae, con un tic de aire.
static func _grenade_launch() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe(PEAK_LAUNCH)
	_tone(recipe, SfxSynth.Wave.SINE, 0.0, 95.0, 300.0, 105.0, 1.0, 2.0)
	_tone(recipe, SfxSynth.Wave.TRIANGLE, 0.0, 75.0, 620.0, 220.0, 0.3, 2.0)
	_noise(recipe, 0.0, 25.0, 0.4, 2.5, 2500.0, 600.0)
	return recipe


## Rebote de la granada: un "tok" pequeno y metalico.
static func _grenade_bounce() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe(0.28)
	_tone(recipe, SfxSynth.Wave.TRIANGLE, 0.0, 55.0, 520.0, 330.0, 1.0, 3.0)
	_noise(recipe, 0.0, 20.0, 0.5, 2.5, 4000.0, 1500.0)
	_tone(recipe, SfxSynth.Wave.SINE, 0.0, 50.0, 180.0, 100.0, 0.4, 2.0)
	return recipe


## Salida del propulsor: un "pff" corto y flojo.
static func _thruster_launch() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe(0.3)
	_noise(recipe, 0.0, 60.0, 1.0, 2.0, 3000.0, 800.0)
	_tone(recipe, SfxSynth.Wave.SINE, 0.0, 60.0, 240.0, 120.0, 0.5, 2.0)
	return recipe


## El propulsor se pega: un golpe metalico seco y, detras, el arranque de un siseo.
static func _thruster_stick() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe(0.38)
	_tone(recipe, SfxSynth.Wave.TRIANGLE, 0.0, 45.0, 1400.0, 700.0, 0.6, 3.0)
	_noise(recipe, 0.0, 30.0, 0.8, 2.5, 5000.0, 2000.0)
	_noise(recipe, 30.0, 70.0, 0.45, 1.0, 3500.0, 3500.0, 1200.0, 1200.0, 20.0, 12000.0)
	return recipe


## El empuje del propulsor: un siseo corto y discreto, sin graves.
static func _thruster_push() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe(0.22)
	_noise(recipe, 0.0, 200.0, 1.0, 0.8, 3200.0, 2000.0, 900.0, 900.0, 40.0, 12000.0)
	return recipe


## Explosion grande: un golpe muy grave, un rugido de ruido que se cierra y un crujido al principio.
static func _explosion_big() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe(PEAK_EXPLOSION_BIG)
	var boom: SfxSynth.Layer = _tone(recipe, SfxSynth.Wave.SINE, 0.0, 480.0, 100.0, 30.0, 1.0, 1.3)
	boom.attack_ms = 3.0
	_noise(recipe, 0.0, 520.0, 2.6, 1.6, 2400.0, 100.0, 0.0, 0.0, 1.0, 12000.0)
	_noise(recipe, 40.0, 530.0, 2.0, 1.2, 300.0, 100.0, 0.0, 0.0, 6.0, 800.0)
	_noise(recipe, 0.0, 60.0, 0.9, 2.0, 5000.0, 2000.0, 0.0, 0.0, 1.0, 16000.0)
	return recipe


## Explosion pequena: lo mismo mas corto, mas agudo y mas flojo.
static func _explosion_small() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe(PEAK_EXPLOSION_SMALL)
	var boom: SfxSynth.Layer = _tone(recipe, SfxSynth.Wave.SINE, 0.0, 220.0, 130.0, 45.0, 0.8, 1.8)
	boom.attack_ms = 2.0
	_noise(recipe, 0.0, 200.0, 2.2, 2.0, 2400.0, 150.0, 0.0, 0.0, 1.0, 12000.0)
	_noise(recipe, 0.0, 30.0, 0.8, 2.0, 5500.0, 2500.0, 0.0, 0.0, 1.0, 16000.0)
	return recipe

# --- Cuerpo a cuerpo ---


## Espada: un tajo, un silbido de ruido agudo que sube y baja, mas largo y brillante que el punetazo.
static func _sword_swing() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe(PEAK_MELEE)
	var rise: SfxSynth.Layer = _noise(
		recipe,
		0.0,
		95.0,
		1.0,
		0.4,
		800.0,
		3500.0,
		400.0,
		800.0,
		50.0,
		14000.0,
	)
	rise.release_ms = 20.0
	_noise(recipe, 60.0, 95.0, 0.9, 1.5, 3500.0, 1000.0, 800.0, 800.0, 20.0, 14000.0)
	_tone(recipe, SfxSynth.Wave.SINE, 20.0, 110.0, 2700.0, 2500.0, 0.04, 1.5)
	return recipe


## Lanza: una estocada, un "fwip" mas corto y estrecho que el tajo, con un golpe sordo detras.
static func _spear_thrust() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe(PEAK_MELEE * 1.1)
	_noise(recipe, 0.0, 100.0, 1.0, 1.4, 2600.0, 1200.0, 700.0, 500.0, 12.0, 12000.0)
	_tone(recipe, SfxSynth.Wave.SINE, 0.0, 90.0, 300.0, 200.0, 0.3, 2.0)
	return recipe

# --- Manejo ---


## Recoger: dos clics mecanicos seguidos, "clic-clac".
static func _weapon_pick() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe(PEAK_HANDLING)
	_noise(recipe, 0.0, 16.0, 1.0, 2.5, 4500.0, 3000.0, 1500.0, 1500.0, 1.0, 14000.0)
	_noise(recipe, 36.0, 18.0, 0.8, 2.5, 4000.0, 2500.0, 1200.0, 1200.0, 1.0, 14000.0)
	_tone(recipe, SfxSynth.Wave.TRIANGLE, 36.0, 40.0, 520.0, 380.0, 0.35, 3.0)
	return recipe


## Lanzar: un soplido corto y flojo (menos que el tajo).
static func _weapon_throw() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe(PEAK_HANDLING)
	_noise(recipe, 0.0, 85.0, 1.0, 1.0, 400.0, 2000.0, 250.0, 250.0, 20.0, 12000.0)
	return recipe


## Caer al suelo: un golpe sordo y tres traqueteos que se apagan.
static func _weapon_drop() -> SfxSynth.Recipe:
	var recipe: SfxSynth.Recipe = _recipe(PEAK_HANDLING * 1.2)
	_tone(recipe, SfxSynth.Wave.SINE, 0.0, 90.0, 140.0, 70.0, 1.0, 2.0)
	var gains: Array[float] = [2.0, 1.3, 0.8]
	var starts: Array[float] = [0.0, 28.0, 56.0]
	for index: int in gains.size():
		_noise(
			recipe,
			starts[index],
			22.0,
			gains[index],
			2.0,
			3500.0,
			1200.0,
			400.0,
			400.0,
			1.0,
			12000.0,
		)
	_tone(recipe, SfxSynth.Wave.TRIANGLE, 0.0, 110.0, 380.0, 300.0, 0.18, 2.5)
	return recipe

# --- Ayudas ---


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


## Una capa de ruido con paso bajo (y paso alto si `high_from` > 0). `rate`: cuantas veces por
## segundo cambia el valor (cerca de la frecuencia de muestreo es ruido blanco).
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
