class_name EosService
extends Node
## Epic Online Services (EOS) a traves de la parte nativa de EOSG 2.3.1 (`addons/epic-online-services-godot`,
## ADR-008): arranca la plataforma y entra de forma anonima con el identificador de este dispositivo (Device ID:
## el jugador no necesita cuenta de Epic). Todavia no crea ni une partidas (eso es eos_transport, 11c).
##
## Solo se usa si alguien llama a start(): sin eso no toca el SDK, asi que el juego, las pruebas y el gate van
## igual que sin EOS. Nunca nombra clases del addon (regla 11 de la Fase 11, docs/PROTOCOL.md): habla con el
## singleton IEOS por su nombre y le pasa objetos con las mismas propiedades que espera (las clases de opciones
## de abajo copian las de eos.gd del addon, que no se trae porque necesita sus 10 autoloads).
##
## Credenciales: res://data/eos/credentials.cfg (no se versiona; plantilla en credentials.example.cfg), seccion
## [eos] con product_name, product_id, sandbox_id, deployment_id, client_id y client_secret. Sin el archivo, o
## con algun valor vacio, el estado es NO_CREDENTIALS y no se toca el SDK.
##
##   start(nombre)  inicializa el SDK, crea la plataforma, crea el Device ID (si ya existe, vale) y entra con el
##                  (si EOS no conoce a ese dispositivo, crea el usuario). Termina en READY con
##                  product_user_id, o en FAILED con last_error; en los dos casos emite login_finished.

signal login_finished(ok: bool, product_user_id: String, error: String)
## La plataforma se va a cerrar (este nodo sale del arbol): ultimo momento para usar EOS (p. ej. borrar la sala).
signal platform_closing

enum State {
	IDLE,
	UNAVAILABLE,
	NO_CREDENTIALS,
	LOGGING_IN,
	READY,
	FAILED,
}

const SINGLETON: StringName = &"IEOS"
## Clase nativa de EOSG para la red de alto nivel de Godot sobre el P2P de EOS (la usara eos_transport).
const PEER_CLASS: StringName = &"EOSGMultiplayerPeer"
const CREDENTIALS_PATH: String = "res://data/eos/credentials.cfg"
const SECTION: String = "eos"
const REQUIRED_KEYS: Array[String] = [
	"product_name",
	"product_id",
	"sandbox_id",
	"deployment_id",
	"client_id",
	"client_secret",
]
## Codigos de EOS (EOS_EResult) que se miran aqui.
const RESULT_SUCCESS: int = 0
const RESULT_INVALID_USER: int = 3
const RESULT_ALREADY_CONFIGURED: int = 15
const RESULT_DUPLICATE_NOT_ALLOWED: int = 24
## EOS_EExternalCredentialType: el token del Device ID de este PC.
const CREDENTIAL_DEVICE_ID: int = 10
## EOS_EPlatformFlags: sin la superposicion de Epic (no hay cuenta de Epic que mostrar).
const PLATFORM_FLAGS: int = 0x00002 | 0x00004
const TICK_BUDGET_MS: int = 2
## Lo mas que puede tardar todo el inicio de sesion (ms, reloj de la maquina).
const LOGIN_TIMEOUT_MS: int = 20000

var state: State = State.IDLE
var product_user_id: String = ""
var last_error: String = ""
## Donde se leen las credenciales (las pruebas lo cambian).
var credentials_path: String = CREDENTIALS_PATH

var _ieos: Object = null
var _platform_created: bool = false
var _started_ms: int = 0
var _display_name: String = ""


## Verdadero si la plataforma de EOS esta creada y se puede usar (entre start() y la salida del arbol).
func is_platform_ready() -> bool:
	return _platform_created


## Verdadero si la extension nativa de EOSG ha cargado en este proceso.
static func is_available() -> bool:
	return Engine.has_singleton(SINGLETON)


## Las credenciales de ese texto (formato ConfigFile), o un diccionario vacio si falta la seccion, falta alguna
## clave o alguna esta vacia.
static func parse_credentials(text: String) -> Dictionary:
	var config: ConfigFile = ConfigFile.new()
	if config.parse(text) != OK or not config.has_section(SECTION):
		return { }
	var values: Dictionary = { }
	for key: String in REQUIRED_KEYS:
		var value: String = str(config.get_value(SECTION, key, "")).strip_edges()
		if value.is_empty():
			return { }
		values[key] = value
	return values


func _process(_delta: float) -> void:
	if _platform_created:
		_ieos.call("tick")
	if state == State.LOGGING_IN and Time.get_ticks_msec() - _started_ms > LOGIN_TIMEOUT_MS:
		_fail("tiempo agotado (%d ms)" % LOGIN_TIMEOUT_MS)


func _exit_tree() -> void:
	# Con un login a medias, liberar la plataforma hace que EOS lo termine en ese momento: el login seguia con
	# la plataforma ya liberada ("s_connectInterface is null") y el mediador P2P de EOSG intentaba registrarse
	# en ella (3 lineas ERROR). Asi que entonces no se libera: esto pasa al cerrar el juego, y el proceso la
	# suelta al salir. Con el estado fuera de LOGGING_IN, lo que llegue tarde no hace nada.
	var interrupted: bool = state == State.LOGGING_IN
	if interrupted:
		_fail("se cerro antes de terminar")
	if _platform_created:
		platform_closing.emit()
		_platform_created = false
		if interrupted:
			return
		_ieos.call("platform_interface_release")
		_ieos.call("platform_interface_shutdown")


## Empieza el inicio de sesion anonimo (ver la cabecera). `display_name`: el nombre con que entra este jugador.
func start(display_name: String) -> void:
	if state == State.LOGGING_IN or state == State.READY:
		return
	product_user_id = ""
	last_error = ""
	if not is_available():
		_finish_without_sdk(State.UNAVAILABLE, "la extension de EOS no ha cargado")
		return
	var credentials: Dictionary = parse_credentials(_read_credentials_text())
	if credentials.is_empty():
		_finish_without_sdk(State.NO_CREDENTIALS, "faltan credenciales en %s" % credentials_path)
		return
	_ieos = Engine.get_singleton(SINGLETON)
	_display_name = display_name.strip_edges() if not display_name.strip_edges().is_empty() else "Jugador"
	state = State.LOGGING_IN
	_started_ms = Time.get_ticks_msec()
	var init: InitializeOptions = InitializeOptions.new()
	init.product_name = str(credentials["product_name"])
	init.product_version = str(ProjectSettings.get_setting("application/config/version", "0.0.0"))
	var init_result: int = _ieos.call("platform_interface_initialize", init) as int
	if init_result != RESULT_SUCCESS and init_result != RESULT_ALREADY_CONFIGURED:
		_fail("no se pudo iniciar el SDK (resultado %d)" % init_result)
		return
	var create: CreateOptions = CreateOptions.new()
	create.product_id = str(credentials["product_id"])
	create.sandbox_id = str(credentials["sandbox_id"])
	create.deployment_id = str(credentials["deployment_id"])
	create.client_id = str(credentials["client_id"])
	create.client_secret = str(credentials["client_secret"])
	create.flags = PLATFORM_FLAGS
	create.tick_budget_in_milliseconds = TICK_BUDGET_MS
	if not _is_success(_ieos.call("platform_interface_create", create)):
		_fail("no se pudo crear la plataforma (revisa los identificadores del producto)")
		return
	_platform_created = true
	_connect_once(&"connect_interface_create_device_id_callback", _on_device_id_created)
	var device: CreateDeviceIdOptions = CreateDeviceIdOptions.new()
	device.device_model = " ".join(PackedStringArray([OS.get_name(), OS.get_model_name()]))
	_ieos.call("connect_interface_create_device_id", device)


func _on_device_id_created(data: Dictionary) -> void:
	if state != State.LOGGING_IN:
		return
	var result: int = data.get("result_code", -1) as int
	# Si este PC ya tenia Device ID, EOS dice "duplicado": se entra con el que hay.
	if result != RESULT_SUCCESS and result != RESULT_DUPLICATE_NOT_ALLOWED:
		_fail("no se pudo crear el Device ID (resultado %d)" % result)
		return
	_connect_once(&"connect_interface_login_callback", _on_login)
	var login: LoginOptions = LoginOptions.new()
	login.credentials = Credentials.new()
	login.credentials.type = CREDENTIAL_DEVICE_ID
	login.user_login_info = UserLoginInfo.new()
	login.user_login_info.display_name = _display_name
	_ieos.call("connect_interface_login", login)


func _on_login(data: Dictionary) -> void:
	if state != State.LOGGING_IN:
		return
	var result: int = data.get("result_code", -1) as int
	if result == RESULT_INVALID_USER and data.get("continuance_token") is Object:
		# Primera vez de este dispositivo en el producto: se crea su usuario.
		_connect_once(&"connect_interface_create_user_callback", _on_user_created)
		var create: CreateUserOptions = CreateUserOptions.new()
		create.continuance_token = data["continuance_token"] as Object
		_ieos.call("connect_interface_create_user", create)
		return
	if result != RESULT_SUCCESS:
		_fail("no se pudo entrar (resultado %d)" % result)
		return
	_succeed(str(data.get("local_user_id", "")))


func _on_user_created(data: Dictionary) -> void:
	if state != State.LOGGING_IN:
		return
	var result: int = data.get("result_code", -1) as int
	if result != RESULT_SUCCESS:
		_fail("no se pudo crear el usuario (resultado %d)" % result)
		return
	_succeed(str(data.get("local_user_id", "")))


func _succeed(user_id: String) -> void:
	if user_id.is_empty():
		_fail("EOS no devolvio el id del jugador")
		return
	product_user_id = user_id
	state = State.READY
	login_finished.emit(true, product_user_id, "")


func _fail(reason: String) -> void:
	last_error = reason
	state = State.FAILED
	login_finished.emit(false, "", reason)


func _finish_without_sdk(final_state: State, reason: String) -> void:
	last_error = reason
	state = final_state
	login_finished.emit(false, "", reason)


func _read_credentials_text() -> String:
	if not FileAccess.file_exists(credentials_path):
		return ""
	return FileAccess.get_file_as_string(credentials_path)


## Conecta `method` a esa senal de IEOS para una sola llamada.
func _connect_once(signal_name: StringName, method: Callable) -> void:
	if not _ieos.is_connected(signal_name, method):
		_ieos.connect(signal_name, method, CONNECT_ONE_SHOT)


## Lo que devuelve IEOS al crear la plataforma: bool o codigo de EOS.
static func _is_success(value: Variant) -> bool:
	if value is bool:
		return value as bool
	return (value as int) == RESULT_SUCCESS


## Opciones con las mismas propiedades que lee la extension (ver eos.gd de EOSG, EOS.Platform y EOS.Connect).
class InitializeOptions:
	extends RefCounted

	var product_name: String = ""
	var product_version: String = ""


class RTCOptions:
	extends RefCounted

	var background_mode: Variant = null


class CreateOptions:
	extends RefCounted

	var client_id: String = ""
	var client_secret: String = ""
	var deployment_id: String = ""
	var encryption_key: String = ""
	var product_id: String = ""
	var sandbox_id: String = ""
	var cache_directory: String = ProjectSettings.globalize_path("user://eosg-cache")
	var flags: int = 0
	var is_server: bool = false
	var override_country_code: String = ""
	var override_locale_code: String = ""
	var tick_budget_in_milliseconds: int = 0
	var task_network_timeout_seconds: Variant = null
	var rtc_options: RTCOptions = RTCOptions.new()


class CreateDeviceIdOptions:
	extends RefCounted

	var device_model: String = ""
	var client_data: Variant = null


class Credentials:
	extends RefCounted

	var type: int = -1
	var token: Variant = null


class UserLoginInfo:
	extends RefCounted

	var display_name: String = ""
	var nsa_id_token: String = ""


class LoginOptions:
	extends RefCounted

	var credentials: Credentials = null
	var user_login_info: UserLoginInfo = null
	var client_data: Variant = null


class CreateUserOptions:
	extends RefCounted

	var continuance_token: Object = null
	var client_data: Variant = null
