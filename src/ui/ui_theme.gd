class_name UiTheme
extends RefCounted
## Lo que comparten los textos grandes de la interfaz. De momento, la fuente de titulos: mayusculas
## condensadas y muy gruesas.
##
##   UiTheme.get_title_font()   Font para titulos y textos grandes (cuenta atras, fin de ronda,
##                              cabeceras de menu). Siempre la misma instancia.
##
## No hay ningun archivo de fuente en el proyecto: es una SystemFont, que pide al sistema la primera
## que tenga de TITLE_FONT_NAMES (Impact viene con Windows). Si no hay ninguna, o no hay sistema al
## que pedirsela, el texto sale con la fuente por defecto del motor, sin errores.

## Fuentes del sistema que valen para titulos, por orden de preferencia.
const TITLE_FONT_NAMES: PackedStringArray = ["Impact", "Haettenschweiler", "Arial Black"]

static var _title_font: SystemFont = null


## Fuente de titulos (ver la cabecera). Se crea la primera vez que se pide.
static func get_title_font() -> Font:
	if _title_font == null:
		var font: SystemFont = SystemFont.new()
		font.font_names = TITLE_FONT_NAMES
		font.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
		font.allow_system_fallback = true
		_title_font = font
	return _title_font


## Nombre de la fuente del sistema que se esta usando para los titulos, o "" si no hay ninguna de
## TITLE_FONT_NAMES instalada (entonces se ve la fuente por defecto del motor).
static func get_title_font_name() -> String:
	for font_name: String in TITLE_FONT_NAMES:
		if not OS.get_system_font_path(font_name).is_empty():
			return font_name
	return ""
