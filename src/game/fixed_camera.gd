class_name FixedCamera
extends Camera2D
## Camara fija que encuadra un rectangulo del nivel. La sustituye la camara de grupo en la sub-fase 5a.


## Centra la camara en `rect` y ajusta el zoom para que quepa entero en pantalla.
func frame(rect: Rect2) -> void:
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return
	var screen: Vector2 = get_viewport_rect().size
	var fit: float = minf(screen.x / rect.size.x, screen.y / rect.size.y)
	position = rect.get_center()
	zoom = Vector2(fit, fit)
	reset_smoothing()
