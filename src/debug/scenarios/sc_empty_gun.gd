extends Scenario
## Aviso de "sin balas" (sub-fase P5) por el camino de verdad: partida en este PC con un jugador de
## teclado (KB1), que dispara con el clic izquierdo y lanza con F, como un jugador.
##   1. Con una pistola (15 balas) el aviso no sale mientras quedan balas, y sale en el mismo tick en
##      que se gasta la ultima, encima de la cabeza del jugador, con "F: lanzar". En el HUD, el 0.
##   2. Un clic en vacio lo hace latir (WeaponAuthority.dry_fired).
##   3. F lanza la pistola vacia y el aviso desaparece.
##   4. Con la pistola dorada (balas infinitas) y con la espada nunca sale.

signal stepped

const WAIT_TICKS: int = 1200
const SETTLE_TICKS: int = 120
const DROP_Y: float = -170.0
const PRESS_TICKS: int = 2
const KEY_TICKS: int = 4
const GAP_TICKS: int = 6
## Donde hace clic el raton simulado (pantalla): el KB1 apunta con el; da igual adonde.
const CLICK_AT: Vector2 = Vector2(1200.0, 300.0)
const THROW_HINT: String = "F: lanzar"
## Ticks que se mira tras cada clic que el aviso no sale.
const WATCH_TICKS: int = 30

var _main: Main = null
var _weapons: WeaponAuthority = null
var _marker: EmptyGunMarker = null
var _player_id: int = 0
var _problems: PackedStringArray = PackedStringArray()


func max_ticks() -> int:
	return 6000


func setup() -> void:
	_main = get_tree().current_scene as Main
	_weapons = _main.get_node("WeaponAuthority") as WeaponAuthority
	_main.enable_quick(1)
	_main.start_local_game()
	_run()


func step(_tick: int) -> void:
	if not is_done():
		stepped.emit()


func _run() -> void:
	await _wait_until(_is_playing_with_player, "que empiece la partida")
	_player_id = _main.get_player().player_id
	await _wait(SETTLE_TICKS)
	_marker = _weapons.get_empty_marker()
	if _marker == null:
		_fail("WeaponAuthority no creo el aviso de sin balas")
		return
	await _check_empty_pistol()
	await _check_never_shown(ContentDB.WEAPON_GOLD_PISTOL, "la pistola dorada")
	await _check_never_shown(ContentDB.WEAPON_SWORD, "la espada")
	metrics["dry_clicks_seen"] = _marker.dry_clicks_seen
	_finish()

# --- 1 a 3: la pistola ---


func _check_empty_pistol() -> void:
	var weapon_id: int = await _give(ContentDB.WEAPON_PISTOL)
	if weapon_id < 0:
		return
	var data: WeaponData = _weapons.get_weapon_data(weapon_id)
	var shown_early: int = 0
	var shown_at_last: bool = false
	for shot: int in data.ammo:
		await _click()
		var left: int = _weapons.get_predicted_ammo(weapon_id)
		if left > 0 and _marker.is_shown(_player_id):
			shown_early += 1
		if left == 0:
			shown_at_last = _marker.is_shown(_player_id)
		await _wait(data.fire_cooldown_ticks)
	metrics["shown_with_ammo"] = shown_early
	_expect(shown_early == 0, "el aviso salio %d veces quedando balas" % shown_early)
	_expect(
		_weapons.get_predicted_ammo(weapon_id) == 0,
		"tras %d disparos quedan balas" % data.ammo,
	)
	_expect(shown_at_last, "el aviso no salio en el tick de la ultima bala")
	_expect(
		_marker.get_hint(_player_id) == THROW_HINT,
		"el aviso dice '%s' en vez de '%s'" % [_marker.get_hint(_player_id), THROW_HINT],
	)
	var ammo_text: String = AmmoHud.get_ammo_text(_weapons, _player_id)
	_expect(ammo_text == AmmoHud.EMPTY_TEXT, "el HUD dice '%s' con el arma vacia" % ammo_text)
	# 2. Clic en vacio: late.
	var clicks: int = _marker.dry_clicks_seen
	await _click()
	_expect(_marker.dry_clicks_seen == clicks + 1, "el clic en vacio no llego al aviso")
	_expect(_marker.get_pulse(_player_id) > 0.5, "el clic en vacio no hizo latir el aviso")
	await _wait(SETTLE_TICKS)
	_expect(_marker.get_pulse(_player_id) == 0.0, "el latido no se apaga")
	_expect(_marker.is_shown(_player_id), "el aviso se fue sin lanzar el arma")
	# 3. Lanzarla: el aviso se va.
	await _tap_key(KEY_F)
	await _wait_until(_holds_nothing, "que lance la pistola")
	await _wait(2)
	_expect(not _marker.is_shown(_player_id), "lanzada el arma, el aviso sigue")

# --- 4: armas sin municion que gastar ---


func _check_never_shown(kind: int, what: String) -> void:
	var weapon_id: int = await _give(kind)
	if weapon_id < 0:
		return
	var shown: int = 0
	for click: int in 4:
		await _click()
		for tick: int in WATCH_TICKS:
			await stepped
			if _marker.is_shown(_player_id):
				shown += 1
	_expect(shown == 0, "con %s el aviso salio %d ticks" % [what, shown])
	await _tap_key(KEY_F)
	await _wait_until(_holds_nothing, "que lance %s" % what)
	await _wait(SETTLE_TICKS)

# --- Ayudas ---


## Quita las armas que haya, suelta una de `kind` sobre el jugador y espera a que la coja. -1 si no.
func _give(kind: int) -> int:
	for weapon_id: int in _weapons.get_weapon_ids():
		_weapons.host_remove_weapon(weapon_id)
	await _wait(2)
	var x: float = _main.get_player().get_center().x
	var weapon_id: int = _weapons.host_spawn_weapon(kind, Vector2(x, DROP_Y))
	for tick: int in WAIT_TICKS:
		if _weapons.get_holder(weapon_id) == _player_id:
			await _wait(GAP_TICKS)
			return weapon_id
		await stepped
	_fail("el jugador no recogio el arma %d" % kind)
	return -1


func _holds_nothing() -> bool:
	return _weapons.get_held_weapon_id(_player_id) == WeaponMessages.NO_WEAPON


func _is_playing_with_player() -> bool:
	return MatchState.phase == MatchState.Phase.PLAYING and _main.get_player() != null


func _click() -> void:
	DebugInput.simulate_mouse_button(get_viewport(), CLICK_AT, MOUSE_BUTTON_LEFT, true)
	await _wait(PRESS_TICKS)
	DebugInput.simulate_mouse_button(get_viewport(), CLICK_AT, MOUSE_BUTTON_LEFT, false)
	await _wait(1)


func _tap_key(key: Key) -> void:
	DebugInput.simulate_key(key, true)
	await _wait(KEY_TICKS)
	DebugInput.simulate_key(key, false)
	await _wait(GAP_TICKS)


func _wait(ticks: int) -> void:
	for tick: int in ticks:
		await stepped


func _wait_until(condition: Callable, what: String) -> void:
	for tick: int in WAIT_TICKS:
		if condition.call():
			return
		await stepped
	_fail("no se llego a tiempo a %s" % what)


func _expect(condition: bool, problem: String) -> void:
	if not condition:
		_problems.append(problem)


func _fail(problem: String) -> void:
	_problems.append(problem)
	_finish()


func _finish() -> void:
	if is_done():
		return
	DebugInput.simulate_key(KEY_F, false)
	DebugInput.simulate_mouse_button(get_viewport(), CLICK_AT, MOUSE_BUTTON_LEFT, false)
	finish(_problems.is_empty(), "; ".join(_problems))
