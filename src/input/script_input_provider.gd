class_name ScriptInputProvider
extends InputProvider
## Entrada guionizada por tick de fisica, para escenarios y tests. El estado persiste entre eventos:
## un boton pulsado sigue pulsado hasta su evento de soltar. Como en el teclado y el mando, pulsar y
## soltar en el mismo tick cuenta como una pulsacion de un tick (ButtonLatch).
##
##   var script := ScriptInputProvider.new()
##   script.move(10, Vector2.RIGHT).tap(60, &"jump").move(240, Vector2.ZERO)

var _events: Array[Event] = []
var _cursor: int = 0
var _sorted: bool = true
## Solo los botones que aparecen en el guion: los demas no se tocan.
var _latches: Dictionary[StringName, ButtonLatch] = { }
var _down: Dictionary[StringName, bool] = { }


## Fija la direccion de movimiento a partir del tick dado.
func move(tick: int, direction: Vector2) -> ScriptInputProvider:
	return _add(Event.new(tick, Event.Kind.MOVE, &"", false, direction))


## Fija la direccion de apuntado a partir del tick dado.
func aim(tick: int, direction: Vector2) -> ScriptInputProvider:
	return _add(Event.new(tick, Event.Kind.AIM, &"", false, direction))


func press(tick: int, button: StringName) -> ScriptInputProvider:
	return _add(Event.new(tick, Event.Kind.BUTTON, button, true, Vector2.ZERO))


func release(tick: int, button: StringName) -> ScriptInputProvider:
	return _add(Event.new(tick, Event.Kind.BUTTON, button, false, Vector2.ZERO))


## Pulsa en `tick` y suelta `held_ticks` despues (1 = un toque de un tick).
func tap(tick: int, button: StringName, held_ticks: int = 1) -> ScriptInputProvider:
	press(tick, button)
	return release(tick + maxi(held_ticks, 1), button)


## Ultimo tick con algun evento (para saber cuanto dura el guion).
func last_tick() -> int:
	var last: int = 0
	for event: Event in _events:
		last = maxi(last, event.tick)
	return last


func poll(into: PlayerInput, tick: int) -> void:
	if not _sorted:
		# Orden estable por tick: dos eventos del mismo tick conservan el orden en que se anadieron.
		_events.sort_custom(
			func(a: Event, b: Event) -> bool:
				return a.tick < b.tick or (a.tick == b.tick and a.order < b.order),
		)
		_sorted = true
	while _cursor < _events.size() and _events[_cursor].tick <= tick:
		var event: Event = _events[_cursor]
		match event.kind:
			Event.Kind.MOVE:
				into.move = event.vector
			Event.Kind.AIM:
				into.aim = event.vector
			Event.Kind.BUTTON:
				if not _latches.has(event.button):
					_latches[event.button] = ButtonLatch.new()
				_latches[event.button].note(event.pressed)
				_down[event.button] = event.pressed
		_cursor += 1
	for button: StringName in _latches:
		into.set_held(button, _latches[button].sample(_down[button]))


func reset() -> void:
	for button: StringName in _latches:
		_latches[button].reset(_down[button])


func _add(event: Event) -> ScriptInputProvider:
	event.order = _events.size()
	if not _events.is_empty() and event.tick < _events[-1].tick:
		_sorted = false
	_events.append(event)
	return self


class Event:
	enum Kind {
		MOVE,
		AIM,
		BUTTON,
	}

	var tick: int
	var kind: Kind
	var button: StringName
	var pressed: bool
	var vector: Vector2
	var order: int = 0


	func _init(
		p_tick: int,
		p_kind: Kind,
		p_button: StringName,
		p_pressed: bool,
		p_vector: Vector2,
	) -> void:
		tick = p_tick
		kind = p_kind
		button = p_button
		pressed = p_pressed
		vector = p_vector
