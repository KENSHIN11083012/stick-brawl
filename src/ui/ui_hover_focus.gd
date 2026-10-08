class_name UiHoverFocus
extends Node
## Lleva el foco a la entrada sobre la que pasa el raton, para que raton, teclado y mando elijan
## siempre la misma: asi nunca hay dos entradas resaltadas a la vez (una por el foco y otra por el
## raton). Lo anade UiTheme.attach() a la capa de la interfaz; vale para todas las pantallas.
##
## Solo actua con botones que admiten foco (los del lobby no lo admiten: alli el raton solo los
## resalta) y solo cuando el raton se mueve de verdad. Los campos de texto no cambian: se eligen
## con un clic, y mientras se escribe en uno el raton no le quita el foco.
## Un clic da el foco sin ensenarlo (el motor reserva el resalte para teclado y mando): al
## siguiente movimiento del raton sobre ese boton, el foco se vuelve a pedir y ya se ve.
##
## Bajo --scenario nace apagado: una prueba con ventana no debe depender de por donde ande el raton
## de quien esta usando el PC. El escenario que lo prueba lo enciende.

var enabled: bool = not CmdArgs.has_flag("scenario")


func _init() -> void:
	name = "UiHoverFocus"


func _input(event: InputEvent) -> void:
	if not enabled:
		return
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion == null or motion.relative.is_zero_approx():
		return
	focus_hovered()


## Da el foco al boton que el raton tiene debajo, si lo hay y lo admite. Devuelve si lo cambio.
func focus_hovered() -> bool:
	var hovered: Control = get_viewport().gui_get_hovered_control()
	if not wants_focus(hovered) or get_viewport().gui_get_focus_owner() is LineEdit:
		return false
	hovered.grab_focus()
	return true


## `control` es un boton a la vista, activo, que admite foco y no lo tiene (o lo tiene sin que se
## vea, que es como lo deja un clic).
static func wants_focus(control: Control) -> bool:
	var button: BaseButton = control as BaseButton
	if button == null or button.disabled or not button.is_visible_in_tree():
		return false
	return button.focus_mode == Control.FOCUS_ALL and not button.has_focus(true)
