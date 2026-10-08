class_name PlayerNames
extends RefCounted
## Nombres de jugador: como se limpian y cual es el de cada uno. Funciones puras (y un acceso al
## nombre que quiere usar este PC). El nombre de cada jugador vive en PlayerRegistry, lo fija el host
## y llega a todos con la tabla; aqui no hay estado.
##
## Un nombre valido tiene como mucho MAX_LENGTH caracteres, todos imprimibles, sin espacios al
## principio ni al final ni dos seguidos. Lo que no cumple se limpia, igual en todos los procesos:
## los caracteres de control se quitan, los saltos de linea, tabuladores y espacios raros cuentan
## como un espacio, y lo que sobra se corta. Un nombre vacio significa "el de siempre": "Jugador N".

const MAX_LENGTH: int = 16
## Lo que ocupa como mucho un nombre ya limpio en UTF-8 (4 bytes por caracter).
const MAX_BYTES: int = 64
## --name=<texto>: nombre del primer jugador de este PC (pruebas y partida rapida).
const ARG_NAME: String = "name"


## El texto, limpio (ver la cabecera). Limpiar dos veces da lo mismo que una.
static func sanitize(text: String) -> String:
	var kept: String = ""
	var pending_space: bool = false
	for index: int in text.length():
		var code: int = text.unicode_at(index)
		if is_space(code):
			pending_space = not kept.is_empty()
			continue
		if not is_printable(code):
			continue
		var needed: int = 2 if pending_space else 1
		if kept.length() + needed > MAX_LENGTH:
			break
		if pending_space:
			kept += " "
			pending_space = false
		kept += String.chr(code)
	return kept


## Nombre por defecto del jugador: "Jugador 1" para el player_id 0.
static func get_default(player_id: int) -> String:
	return "Jugador %d" % (player_id + 1)


## El nombre que se ve: el guardado si lo hay; si no, el de por defecto.
static func get_display(player_id: int, stored: String) -> String:
	return get_default(player_id) if stored.is_empty() else stored


## Nombre que quiere el primer jugador de este PC: el de --name si se paso; si no, el de los
## ajustes. "" = ninguno (se queda con el de por defecto).
static func get_local_wish() -> String:
	if CmdArgs.has_flag(ARG_NAME):
		return sanitize(CmdArgs.get_string(ARG_NAME))
	return sanitize(Settings.get_player_name())


## El nombre que hay en esos bytes UTF-8, ya limpio. Si no son UTF-8 valido, "": se comprueba aqui,
## byte a byte, en vez de dejar que el motor lo intente (escribe un error por cada byte que no
## entiende, y estos bytes pueden venir de la red o de un archivo tocado a mano).
static func from_utf8(bytes: PackedByteArray) -> String:
	if not is_valid_utf8(bytes):
		return ""
	return sanitize(bytes.get_string_from_utf8())


## Verdadero si los bytes son UTF-8 bien formado y sin ceros: sin secuencias cortadas, ni mas
## largas de la cuenta, ni mitades de par sueltas, ni nada por encima de U+10FFFF.
static func is_valid_utf8(bytes: PackedByteArray) -> bool:
	var index: int = 0
	while index < bytes.size():
		var lead: int = bytes[index]
		var extra: int = 0
		var low: int = 0x80
		var high: int = 0xBF
		if lead == 0:
			return false
		if lead < 0x80:
			index += 1
			continue
		if lead >= 0xC2 and lead <= 0xDF:
			extra = 1
		elif lead >= 0xE0 and lead <= 0xEF:
			extra = 2
			if lead == 0xE0:
				low = 0xA0
			elif lead == 0xED:
				high = 0x9F
		elif lead >= 0xF0 and lead <= 0xF4:
			extra = 3
			if lead == 0xF0:
				low = 0x90
			elif lead == 0xF4:
				high = 0x8F
		else:
			return false
		if index + extra >= bytes.size():
			return false
		for offset: int in range(1, extra + 1):
			var next: int = bytes[index + offset]
			# Solo el primer byte de continuacion tiene el rango recortado.
			var floor_value: int = low if offset == 1 else 0x80
			var top_value: int = high if offset == 1 else 0xBF
			if next < floor_value or next > top_value:
				return false
		index += extra + 1
	return true


## Verdadero si el caracter cuenta como un espacio: el espacio, los saltos de linea y tabuladores,
## y los espacios de otros anchos.
static func is_space(code: int) -> bool:
	if code == 0x20 or (code >= 0x09 and code <= 0x0D) or code == 0xA0 or code == 0x85:
		return true
	if code == 0x1680 or (code >= 0x2000 and code <= 0x200A):
		return true
	return code == 0x2028 or code == 0x2029 or code == 0x202F or code == 0x205F or code == 0x3000


## Verdadero si el caracter se puede ver: ni de control, ni de formato invisible, ni suelto de un
## par, ni fuera de Unicode.
static func is_printable(code: int) -> bool:
	if code < 0x20 or (code >= 0x7F and code <= 0x9F):
		return false
	if code == 0xAD or (code >= 0x200B and code <= 0x200F):
		return false
	if (code >= 0x202A and code <= 0x202E) or (code >= 0x2060 and code <= 0x206F):
		return false
	if code == 0xFEFF or (code >= 0xD800 and code <= 0xDFFF):
		return false
	return code < 0xFFFE or (code > 0xFFFF and code <= 0x10FFFF)
