class_name EosRoom
extends Node
## Partidas por internet con Epic Online Services (sub-fase 11c): la sala de EOS ("lobby") que da el
## codigo corto con que se entra. La partida en si va por EosTransport (P2P de EOS); esto solo dice a quien
## conectarse.
##
##   quien hostea   host(nombre): entra en EOS (EosService) y crea una sala cuyo id es "SSB-" + un codigo
##                  de CODE_LENGTH caracteres (CODE_ALPHABET: sin 0/O ni 1/I). Si ese id ya existe, prueba
##                  con otro (CREATE_TRIES). Emite room_ready(codigo). close() la borra.
##   quien se une   find(codigo, nombre): entra en EOS, busca la sala por su id y emite
##                  owner_found(id del dueno): el id de jugador de EOS al que EosTransport se conecta.
##   los dos        failed(motivo) si algo no sale (sin credenciales, sin internet, codigo que no existe,
##                  sala llena, tiempo agotado).
##
## Como EosService, nunca nombra clases del addon: habla con el singleton IEOS y con los objetos que este
## devuelve (la busqueda y los detalles de la sala) por el nombre de sus metodos, y le pasa objetos propios
## con las propiedades de las opciones de eos.gd de EOSG (ADR-008). La sala no anuncia presencia: eso pide
## cuenta de Epic, y aqui se entra de forma anonima.

signal room_ready(code: String)
signal owner_found(owner_id: String)
signal failed(reason: String)

enum Step {
	IDLE,
	LOGGING_IN,
	CREATING,
	SEARCHING,
	OPEN,
	FOUND,
}

const CODE_LENGTH: int = 6
const CODE_ALPHABET: String = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const LOBBY_PREFIX: String = "SSB-"
const BUCKET_ID: String = "ssb"
const CREATE_TRIES: int = 3
## Lo mas que puede tardar crear o encontrar una sala, sin contar el login (ms, reloj de la maquina).
const STEP_TIMEOUT_MS: int = 15000
## EOS_EResult: el id de sala ya esta cogido (EOS_Lobby_LobbyAlreadyExists).
const RESULT_LOBBY_EXISTS: int = 9002
## Lo que se ve si algo falla (corto: va en el rotulo de la sala).
const TEXT_NO_EOS: String = "EOS NO ESTA EN ESTA BUILD"
const TEXT_NO_CREDENTIALS: String = "FALTAN LAS CREDENCIALES DE EPIC"
const TEXT_LOGIN_FAILED: String = "NO SE PUDO ENTRAR EN EPIC"
const TEXT_CREATE_FAILED: String = "NO SE PUDO CREAR LA SALA"
const TEXT_BAD_CODE: String = "ESE CODIGO NO ES VALIDO"
const TEXT_NOT_FOUND: String = "NO HAY NINGUNA PARTIDA CON ESE CODIGO"
const TEXT_FULL: String = "ESA PARTIDA ESTA LLENA"
const TEXT_TIMEOUT: String = "EPIC NO CONTESTA"

var step: Step = Step.IDLE
## (Quien hostea) El codigo de la sala abierta, o "".
var code: String = ""
## El servicio de EOS de este proceso (se crea con la sala; las pruebas pueden cambiar sus credenciales).
var service: EosService = null

var _ieos: Object = null
var _lobby_id: String = ""
var _tries_left: int = 0
var _step_started_ms: int = 0
var _wanted_code: String = ""
## Lo que toca hacer cuando termine el login.
var _after_login: Step = Step.IDLE
## Se guardan para que no los libere nadie mientras se usan.
var _search: Object = null


func _init() -> void:
	service = EosService.new()
	service.name = "EosService"
	add_child(service)
	service.login_finished.connect(_on_login_finished)
	# El servicio es hijo de este nodo y sale del arbol antes: la sala se borra justo antes de que cierre la
	# plataforma (despues, el SDK ya no tiene la interfaz de salas: "s_lobbyInterface is null").
	service.platform_closing.connect(close)


func _process(_delta: float) -> void:
	var busy: bool = step == Step.CREATING or step == Step.SEARCHING
	if busy and Time.get_ticks_msec() - _step_started_ms > STEP_TIMEOUT_MS:
		_fail(TEXT_TIMEOUT)


func _exit_tree() -> void:
	close()


## El codigo hecho con esos bytes al azar (uno por caracter).
static func make_code(random_bytes: PackedByteArray) -> String:
	var text: String = ""
	for index: int in CODE_LENGTH:
		var value: int = random_bytes[index] if index < random_bytes.size() else 0
		text += CODE_ALPHABET[value % CODE_ALPHABET.length()]
	return text


## Un codigo nuevo al azar (con el generador del sistema).
static func new_code() -> String:
	return make_code(Crypto.new().generate_random_bytes(CODE_LENGTH))


## El codigo tal como lo escribio alguien, limpio (en mayusculas, sin espacios ni guiones y sin el
## prefijo del id de la sala si lo copio entero), o "" si no es un codigo valido.
static func normalize_code(text: String) -> String:
	var clean: String = text.strip_edges().to_upper().replace(" ", "").replace("-", "")
	var prefix: String = LOBBY_PREFIX.replace("-", "")
	if clean.length() == prefix.length() + CODE_LENGTH and clean.begins_with(prefix):
		clean = clean.substr(prefix.length())
	if clean.length() != CODE_LENGTH:
		return ""
	for character: String in clean:
		if not CODE_ALPHABET.contains(character):
			return ""
	return clean


## El id de la sala de EOS de ese codigo.
static func lobby_id_for(room_code: String) -> String:
	return LOBBY_PREFIX + room_code


## Verdadero si se puede intentar jugar por internet en esta build (la extension carga). Que haya
## credenciales y red se sabe al intentarlo.
static func is_available() -> bool:
	return EosService.is_available()


## Crea la partida por internet (ver la cabecera). `display_name`: el nombre con que entra en EOS.
func host(display_name: String) -> void:
	if step != Step.IDLE:
		return
	_wanted_code = ""
	_tries_left = CREATE_TRIES
	_begin(Step.CREATING, display_name)


## Busca la partida de ese codigo (ver la cabecera).
func find(room_code: String, display_name: String) -> void:
	if step != Step.IDLE:
		return
	_wanted_code = normalize_code(room_code)
	if _wanted_code.is_empty():
		_fail(TEXT_BAD_CODE)
		return
	_begin(Step.SEARCHING, display_name)


## Borra la sala de quien hostea (si hay) y vuelve a IDLE. El login de EOS se queda hecho.
func close() -> void:
	var usable: bool = _ieos != null and service.is_platform_ready()
	if step == Step.OPEN and usable and not _lobby_id.is_empty():
		var destroy: DestroyLobbyOptions = DestroyLobbyOptions.new()
		destroy.local_user_id = service.product_user_id
		destroy.lobby_id = _lobby_id
		_ieos.call("lobby_interface_destroy_lobby", destroy)
	_lobby_id = ""
	code = ""
	_search = null
	step = Step.IDLE


func _begin(next: Step, display_name: String) -> void:
	_ieos = Engine.get_singleton(EosService.SINGLETON) if EosService.is_available() else null
	if _ieos == null:
		_fail(TEXT_NO_EOS)
		return
	if service.state == EosService.State.READY:
		_run(next)
		return
	step = Step.LOGGING_IN
	_after_login = next
	service.start(display_name)


func _on_login_finished(ok: bool, _user_id: String, _error: String) -> void:
	if step != Step.LOGGING_IN:
		return
	if not ok:
		var no_credentials: bool = service.state == EosService.State.NO_CREDENTIALS
		_fail(TEXT_NO_CREDENTIALS if no_credentials else TEXT_LOGIN_FAILED)
		return
	_run(_after_login)


func _run(next: Step) -> void:
	step = next
	_step_started_ms = Time.get_ticks_msec()
	if next == Step.CREATING:
		_create_lobby()
	else:
		_search_lobby()


func _create_lobby() -> void:
	code = new_code()
	_lobby_id = lobby_id_for(code)
	var create: CreateLobbyOptions = CreateLobbyOptions.new()
	create.local_user_id = service.product_user_id
	create.bucket_id = BUCKET_ID
	create.lobby_id = _lobby_id
	create.max_lobby_members = Protocol.MAX_PLAYERS
	if not _ieos.is_connected(&"lobby_interface_create_lobby_callback", _on_lobby_created):
		_ieos.connect(&"lobby_interface_create_lobby_callback", _on_lobby_created, CONNECT_ONE_SHOT)
	_ieos.call("lobby_interface_create_lobby", create)


func _on_lobby_created(data: Dictionary) -> void:
	if step != Step.CREATING:
		return
	var result: int = data.get("result_code", -1) as int
	if result == RESULT_LOBBY_EXISTS and _tries_left > 1:
		_tries_left -= 1
		_create_lobby()
		return
	if result != EosService.RESULT_SUCCESS:
		code = ""
		_lobby_id = ""
		_fail("%s (%d)" % [TEXT_CREATE_FAILED, result])
		return
	_lobby_id = str(data.get("lobby_id", _lobby_id))
	step = Step.OPEN
	room_ready.emit(code)


func _search_lobby() -> void:
	var options: CreateLobbySearchOptions = CreateLobbySearchOptions.new()
	var created: Variant = _ieos.call("lobby_interface_create_lobby_search", options)
	var search: Object = null
	if created is Dictionary:
		var search_value: Variant = (created as Dictionary).get("lobby_search")
		if search_value is Object:
			search = search_value as Object
	if search == null:
		_fail(TEXT_NOT_FOUND)
		return
	_search = search
	_search.call("set_lobby_id", lobby_id_for(_wanted_code))
	if not _ieos.is_connected(&"lobby_search_find_callback", _on_search_found):
		_ieos.connect(&"lobby_search_find_callback", _on_search_found, CONNECT_ONE_SHOT)
	_search.call("find", service.product_user_id)


func _on_search_found(data: Dictionary) -> void:
	if step != Step.SEARCHING or _search == null:
		return
	var result: int = data.get("result_code", -1) as int
	var count: int = _search.call("get_search_result_count") as int if result == 0 else 0
	if count <= 0:
		_fail(TEXT_NOT_FOUND)
		return
	var owner_id: String = ""
	var slots: int = 1
	var copied: Variant = _search.call("copy_search_result_by_index", 0)
	if copied is Dictionary:
		var details_value: Variant = (copied as Dictionary).get("lobby_details")
		if details_value is Object:
			var info: Variant = (details_value as Object).call("copy_info")
			if info is Dictionary:
				var details: Variant = (info as Dictionary).get("lobby_details")
				if details is Dictionary:
					owner_id = str((details as Dictionary).get("lobby_owner_user_id", ""))
					slots = (details as Dictionary).get("available_slots", 1) as int
	_search = null
	if owner_id.is_empty():
		_fail(TEXT_NOT_FOUND)
		return
	if slots <= 0:
		_fail(TEXT_FULL)
		return
	step = Step.FOUND
	owner_found.emit(owner_id)
	step = Step.IDLE


func _fail(reason: String) -> void:
	step = Step.IDLE
	_search = null
	failed.emit(reason)


## Opciones con las mismas propiedades que lee la extension (ver eos.gd de EOSG, EOS.Lobby).
class CreateLobbyOptions:
	extends RefCounted

	var bucket_id: String = ""
	var lobby_id: String = ""
	var disable_host_migration: bool = true
	var max_lobby_members: int = 4
	var rejoin_after_kick_requires_invite: bool = false
	var crossplay_opt_out: bool = false
	var enable_rtc_room: bool = false
	var allow_invites: bool = false
	var enable_join_by_id: bool = true
	var local_user_id: String = ""
	## PublicAdvertised: se encuentra buscando por id.
	var permission_level: int = 0
	var presence_enabled: bool = false
	var local_rtc_options: Variant = null
	var rtc_room_join_action_type: int = 0
	var client_data: Variant = null


class DestroyLobbyOptions:
	extends RefCounted

	var local_user_id: String = ""
	var lobby_id: String = ""
	var client_data: Variant = null


class CreateLobbySearchOptions:
	extends RefCounted

	var max_results: int = 1
