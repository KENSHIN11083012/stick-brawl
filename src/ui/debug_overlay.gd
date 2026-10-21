class_name DebugOverlay
extends Label
## Texto de ayuda y estado del jugador durante la partida (interfaz de prueba: el HUD llega en la
## Fase 4), mas un aviso temporal (conectado, la partida esta llena...). Main lo muestra solo con la
## partida en marcha; en el lobby el aviso se ve en la pantalla del lobby. Solo escucha: no cambia
## nada del juego.
## En el juego exportado (sin DebugInput.test_tools_enabled) solo se ven los controles de verdad de los
## tres tipos de jugador (PLAYER_HELP) y el aviso: ni las teclas de prueba ni los datos de prueba.

const HELP: String = "A / D  mover     W o Espacio  saltar     S + salto  bajar     Raton  apuntar     Clic izq.  jab (mantener y soltar = golpe fuerte)     Clic der.  bloquear\nF  lanzar     Q  habilidad     K  golpe de prueba     R  reaparecer     F3  datos de red     Anfitrion: F6 / F7 fin de ronda / partida     Esc o Start  menu"
## Los controles, para quien juega (juego exportado): teclado 1, teclado 2 y mando.
const PLAYER_HELP: String = (
	"Teclado 1  A / D mover     W o Espacio saltar     Raton apuntar     "
	+ "Clic izq. atacar (mantener = fuerte)     Clic der. bloquear     F lanzar     Q habilidad\n"
	+ "Teclado 2  flechas mover y apuntar     flecha arriba o Ctrl saltar     C atacar     V bloquear     "
	+ "B lanzar     N habilidad\n"
	+ "Mando  stick izq. mover     stick der. apuntar     A saltar     X atacar     B bloquear     "
	+ "RB lanzar     Y habilidad\n"
	+ "Abajo + saltar  bajar de una plataforma     F3  datos de red     Esc o Start  menu"
)
const FONT_SIZE: int = 26
const MARGIN: Vector2 = Vector2(32.0, 24.0)
## Lo que dura en pantalla un aviso (salvo los fijos, que duran hasta el siguiente).
const NOTICE_MS: int = 8000
const NEVER_EXPIRES: int = -1

var _target: Stickman = null
var _router: InputRouter = null
var _notice: String = ""
var _notice_until_ms: int = 0


func _ready() -> void:
	position = MARGIN
	# Datos de prueba: la fuente normal del motor, no la de la interfaz.
	theme_type_variation = UiTheme.TYPE_DEBUG
	add_theme_font_size_override("font_size", FONT_SIZE)
	add_theme_color_override("font_color", Color(0.92, 0.92, 0.95))
	text = build_text()


func set_target(stickman: Stickman) -> void:
	_target = stickman


## De donde sale la linea de dispositivos (que maneja a cada jugador local de este PC).
func set_router(router: InputRouter) -> void:
	_router = router


## Muestra un aviso corto bajo la ayuda durante NOTICE_MS; con `fixed`, hasta que llegue otro (para
## lo que sigue en marcha: "conectando..."). Uno nuevo sustituye al anterior.
func show_notice(message: String, fixed: bool = false) -> void:
	_notice = message
	_notice_until_ms = NEVER_EXPIRES if fixed else Time.get_ticks_msec() + NOTICE_MS
	text = build_text()


## Aviso que se esta mostrando, o "" si no hay ninguno.
func get_notice() -> String:
	if _notice_until_ms == NEVER_EXPIRES or Time.get_ticks_msec() < _notice_until_ms:
		return _notice
	return ""


func _process(_delta: float) -> void:
	text = build_text()


## Texto completo con el estado de este instante.
func build_text() -> String:
	if not DebugInput.test_tools_enabled:
		var notice_only: String = get_notice()
		if notice_only.is_empty():
			return PLAYER_HELP
		return "%s\n\n>> %s" % [PLAYER_HELP, notice_only]
	var lines: String = HELP
	if is_instance_valid(_target):
		var velocity: Vector2 = _target.get_velocity()
		var state: String = "en el aire"
		if _target.is_stunned():
			state = "aturdido"
		elif _target.is_grounded():
			state = "en suelo"
		if _target.is_attacking():
			state += ", atacando"
		elif _target.is_charging():
			state += ", cargando"
		if _target.is_shielding():
			state += ", escudo"
		elif _target.get_shield_cooldown_left() > 0:
			var seconds: float = (
				_target.get_shield_cooldown_left() / float(Engine.physics_ticks_per_second)
			)
			state += ", escudo en %.1f s" % seconds
		if _target.ability != null and _target.ability.get_cooldown_left_ms() > 0:
			state += ", habilidad en %.1f s" % (_target.ability.get_cooldown_left_ms() / 1000.0)
		lines += "\n\nvelocidad  %4d, %4d px/s     %s     %d fps" % [
			roundi(velocity.x),
			roundi(velocity.y),
			state,
			roundi(Engine.get_frames_per_second()),
		]
	if is_instance_valid(_router):
		lines += "\ndispositivos  %s" % _router.describe()
		if _router.get_keyboard_device() != InputRouter.NO_DEVICE:
			lines += "     teclado = dispositivo %d" % _router.get_keyboard_device()
		var pads: String = _router.describe_pads()
		if not pads.is_empty():
			lines += "\nsticks  %s" % pads
	lines += "\n%s" % build_match_line()
	var damage: String = build_damage_line()
	if not damage.is_empty():
		lines += "\n%s" % damage
	var notice: String = get_notice()
	if not notice.is_empty():
		lines += "\n\n>> %s" % notice
	return lines


## El % de dano de cada jugador ("J1  25.0 %     J2  0.0 %"), o "" si no hay nadie. Es lo minimo
## para jugar mientras no existe el HUD.
func build_damage_line() -> String:
	var parts: PackedStringArray = PackedStringArray()
	for player_id: int in PlayerRegistry.get_player_ids():
		parts.append("J%d  %.1f %%" % [player_id + 1, MatchState.get_percent(player_id)])
	if parts.is_empty():
		return ""
	return "dano  %s" % "     ".join(parts)


## En que fase esta la partida, y lo que falta para empezar durante la cuenta atras.
func build_match_line() -> String:
	var players: int = PlayerRegistry.get_player_count()
	match MatchState.phase:
		MatchState.Phase.LOBBY:
			return "partida  LOBBY     jugadores %d" % players
		MatchState.Phase.COUNTDOWN:
			return "partida  COUNTDOWN     ronda %d     empieza en %.1f s" % [
				MatchState.round_number,
				MatchState.get_countdown_left_ms() / 1000.0,
			]
		MatchState.Phase.ROUND_END, MatchState.Phase.MATCH_END:
			var winner: String = "nadie"
			if MatchState.winner_id != MatchState.NO_WINNER:
				winner = "jugador %d" % (MatchState.winner_id + 1)
			return "partida  %s     ronda %d     gana: %s" % [
				MatchState.get_phase_name(),
				MatchState.round_number,
				winner,
			]
	return "partida  %s     ronda %d" % [MatchState.get_phase_name(), MatchState.round_number]
