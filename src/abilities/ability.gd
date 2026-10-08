class_name Ability
extends Resource
## Una habilidad de color: sus numeros (este recurso, un archivo en data/abilities/) y lo que hace
## (los metodos, que cada habilidad redefine en su script). El color del jugador decide cual tiene
## (AbilityDB); los colores son unicos, asi que cada habilidad la lleva un solo jugador por partida.
##
## Como se reparte el trabajo (docs/PROTOCOL.md, "Habilidades"):
##   - el proceso que simula al jugador la ejecuta EN EL TICK de la pulsacion (prepare, start y tick,
##     con su AbilityController como contexto) y avisa al host;
##   - el host valida el uso (AbilityAuthority) y lo difunde: todos ensenan el efecto;
##   - si la habilidad golpea, lo hace con un AttackData normal (`attack`) por la cadena de golpes de
##     siempre (CombatAuthority): el host solo acepta esos golpes si el uso fue aceptado
##     (host_allows_hit) y puede decidir hacia donde lanzan (host_get_launch).
## El recurso no guarda nada de un uso: lo que dura un uso vive en el AbilityController.

## Ids estables: viajan por la red (un byte) y no se reutilizan.
enum Id {
	NONE = 0,
	DASH = 1,
	BLINK = 2,
	STOMP = 3,
	SHOCKWAVE = 4,
}

## Tiempos de un uso que se anuncian al host.
enum Stage {
	## La pulsacion: la habilidad se dispara.
	START = 0,
	## Segundo tiempo de las habilidades que lo tienen (el pisoton, al aterrizar).
	IMPACT = 1,
}

const MAX_COOLDOWN_TICKS: int = 3600
const MAX_HIT_WINDOW_TICKS: int = 600
## Ninguna habilidad mueve al jugador mas deprisa que el tope de un lanzamiento
## (StickmanConfig.max_launch_speed, px/s).
const MAX_SPEED: float = 2600.0

@export var id: int = Id.NONE
@export var display_name: String = ""
## Color (PlayerRegistry: 0 amarillo, 1 rojo, 2 verde, 3 azul) cuyo jugador tiene esta habilidad.
@export var color_id: int = 0
## Ticks de fisica entre un uso y el siguiente.
@export var cooldown_ticks: int = 600
## El golpe de la habilidad, o null si no golpea. Su id debe estar tambien en ContentDB.
@export var attack: AttackData = null
## (Host) Ticks, desde el uso aceptado (o desde su segundo tiempo), durante los que valen sus golpes.
@export var hit_window_ticks: int = 60


func get_cooldown_ms() -> int:
	return roundi(cooldown_ticks * 1000.0 / Engine.physics_ticks_per_second)


func get_cooldown_seconds() -> float:
	return float(cooldown_ticks) / Engine.physics_ticks_per_second


func get_hit_window_ms() -> int:
	return roundi(hit_window_ticks * 1000.0 / Engine.physics_ticks_per_second)


func get_attack_id() -> int:
	return attack.id if attack != null else AttackData.NO_ID

# --- Lo que hace (en el proceso que simula al jugador; `ctx` es su controlador) ---


## Se puede disparar ahora? Si no (el pisoton en el suelo, el blink sin sitio), devuelve false sin
## tocar nada: no hay uso y el cooldown no empieza. Puede ajustar `ctx.use_origin` y
## `ctx.use_vector` (lo que se anuncia al host).
func prepare(_ctx: AbilityController) -> bool:
	return true


## El uso empieza (mismo tick que la pulsacion).
func start(_ctx: AbilityController) -> void:
	pass


## Un tick del uso; el primero (ctx.elapsed_ticks == 0) va en el mismo tick que start. Devuelve
## true mientras el uso siga en marcha.
func tick(_ctx: AbilityController) -> bool:
	return false


## El uso termina: `interrupted` si lo corto un aturdimiento.
func finish(_ctx: AbilityController, _interrupted: bool) -> void:
	pass


## Mientras el uso esta en marcha, el jugador no puede atacar ni levantar el escudo. (El tick de la
## pulsacion corta siempre el ataque en curso y baja el escudo, en todas las habilidades.)
func blocks_actions() -> bool:
	return true

# --- Lo que decide el host ---


## (Host) Vale un golpe de `attack` a la hora `now_ms`, con ese uso aceptado apuntado?
func host_allows_hit(entry: AbilityLedger.Entry, now_ms: int) -> bool:
	return now_ms - entry.time_ms <= get_hit_window_ms()


## (Host) Velocidad con la que sale lanzada la victima de un golpe de esta habilidad. `velocity` es
## la que da la formula de siempre (angulo del ataque hacia donde dice la peticion).
func host_get_launch(
	_entry: AbilityLedger.Entry,
	_request: Protocol.HitRequest,
	velocity: Vector2,
) -> Vector2:
	return velocity


## (Host) Segundos tiempos de esta habilidad que se aceptan tras el uso: 0 = no tiene.
func get_impact_window_ms() -> int:
	return 0


## Lista de problemas de los numeros comunes; vacia si tienen sentido. Cada habilidad anade los suyos.
func validate() -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	if id <= Id.NONE or id > Id.SHOCKWAVE:
		problems.append("id %d desconocido" % id)
	if display_name.strip_edges().is_empty():
		problems.append("sin nombre")
	if color_id < 0 or color_id >= Protocol.MAX_PLAYERS:
		problems.append("color %d fuera de 0-%d" % [color_id, Protocol.MAX_PLAYERS - 1])
	if cooldown_ticks < 1 or cooldown_ticks > MAX_COOLDOWN_TICKS:
		problems.append("cooldown de %d ticks fuera de 1-%d" % [cooldown_ticks, MAX_COOLDOWN_TICKS])
	if hit_window_ticks < 0 or hit_window_ticks > MAX_HIT_WINDOW_TICKS:
		problems.append(
			"ventana de golpes de %d ticks fuera de 0-%d" % [hit_window_ticks, MAX_HIT_WINDOW_TICKS]
		)
	if attack != null:
		for problem: String in attack.validate():
			problems.append("su ataque: %s" % problem)
	return problems
