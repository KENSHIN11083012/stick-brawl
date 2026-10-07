class_name CmdArgs
extends RefCounted
## Unico punto del proyecto que lee los argumentos de usuario de la linea de comandos
## (lo que va despues de "--"). Formato: --clave=valor o --bandera.

static var _args: Dictionary[String, String] = { }
static var _parsed: bool = false


## Convierte ["--scenario=empty", "--host"] en {"scenario": "empty", "host": ""}.
static func parse(raw_args: PackedStringArray) -> Dictionary[String, String]:
	var parsed: Dictionary[String, String] = { }
	for raw: String in raw_args:
		if not raw.begins_with("--") or raw.length() <= 2:
			continue
		var body: String = raw.substr(2)
		var eq: int = body.find("=")
		if eq < 0:
			parsed[body] = ""
		elif eq > 0:
			parsed[body.substr(0, eq)] = body.substr(eq + 1)
	return parsed


static func has_flag(key: String) -> bool:
	_ensure_parsed()
	return _args.has(key)


static func get_string(key: String, default_value: String = "") -> String:
	_ensure_parsed()
	return _args.get(key, default_value)


static func get_int(key: String, default_value: int = 0) -> int:
	_ensure_parsed()
	var text: String = _args.get(key, "")
	return text.to_int() if text.is_valid_int() else default_value


static func _ensure_parsed() -> void:
	if _parsed:
		return
	_parsed = true
	_args = parse(OS.get_cmdline_user_args())
