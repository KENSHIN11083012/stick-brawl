extends "res://src/debug/scenarios/sc_theme_art.gd"
## Arte del Bosque (sub-fase 10a): el escenario theme_art con el tema fijo en el Bosque, sea cual sea la
## semilla. Se queda en el gate con su nombre de siempre; las capturas van a .out/shots/art/woods_*.png.


func get_theme() -> int:
	return LevelTheme.Id.WOODS
