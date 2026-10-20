extends GutTest
## El final oculto del lore (sub-fase L3, docs/LORE.md): LoreProgress cuenta una victoria por partida ganada por
## un jugador de este PC (no las de otros PCs, ni empates) y, en la decima, avisa al volver al lobby; y la escena
## del final (la corona vuelve al trono y Amarillo se la lleva).

const HOST: int = 1
const OTHER_PEER: int = 7

var _lore: LoreProgress = null


func before_each() -> void:
	Settings.use_memory()
	PlayerRegistry.host_clear()
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	_lore = LoreProgress.new()
	add_child_autofree(_lore)


func after_each() -> void:
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	PlayerRegistry.host_clear()
	Settings.use_memory()


func test_a_local_win_counts_once_per_match() -> void:
	PlayerRegistry.host_add_player(HOST, 0, 0)
	PlayerRegistry.host_add_player(HOST, 1, 1)
	_end_match(1)
	assert_eq(Settings.get_progress(Settings.WINS), 1)
	MatchState.host_announce(MatchState.Phase.MATCH_END, 1, 0, 0, 1)
	assert_eq(Settings.get_progress(Settings.WINS), 1, "la misma partida no cuenta dos veces")
	_back_to_lobby()
	_end_match(0)
	assert_eq(Settings.get_progress(Settings.WINS), 2, "la siguiente si")


func test_wins_of_other_pcs_and_draws_do_not_count() -> void:
	PlayerRegistry.host_add_player(HOST, 0, 0)
	PlayerRegistry.host_add_player(OTHER_PEER, 0, 1)
	_end_match(1)
	assert_eq(Settings.get_progress(Settings.WINS), 0, "gano el de otro PC")
	_back_to_lobby()
	_end_match(MatchState.NO_WINNER)
	assert_eq(Settings.get_progress(Settings.WINS), 0, "empate")
	_back_to_lobby()
	_end_match(0)
	assert_eq(Settings.get_progress(Settings.WINS), 1, "el de aqui si")


func test_the_tenth_win_unlocks_the_ending_when_back_in_the_lobby() -> void:
	PlayerRegistry.host_add_player(HOST, 0, 0)
	Settings.set_progress(Settings.WINS, LoreProgress.WINS_FOR_ENDING - 1)
	assert_false(LoreProgress.is_unlocked())
	watch_signals(_lore)
	_end_match(0)
	assert_true(LoreProgress.is_unlocked())
	assert_true(_lore.is_due())
	assert_signal_not_emitted(_lore, "ending_due", "no en mitad de los resultados")
	_back_to_lobby()
	assert_signal_emitted(_lore, "ending_due", "al volver al lobby")
	assert_false(_lore.is_due())
	Settings.set_progress(Settings.ENDING_SEEN, 1)
	_end_match(0)
	_back_to_lobby()
	assert_signal_emit_count(_lore, "ending_due", 1, "visto el final, no vuelve a salir solo")


func test_the_ending_puts_the_crown_back_and_it_is_stolen() -> void:
	var ending: EndingOverlay = EndingOverlay.new()
	add_child_autofree(ending)
	var scene: EndingOverlay.EndingScene = ending.get_scene()
	assert_eq(scene.duration, EndingOverlay.DURATION)
	assert_eq(scene.get_actor_count(), 2, "Rojo la trae y Amarillo se la lleva")
	var seated: Vector2 = scene.get_crown_point(EndingOverlay.EndingScene.PLACED_AT + 1.0)
	assert_almost_eq(
		seated.distance_to(EndingOverlay.EndingScene.SEAT),
		0.0,
		1.0,
		"la corona en su trono",
	)
	assert_false(
		scene.is_actor_visible(1, EndingOverlay.EndingScene.THIEF_AT - 0.5),
		"Amarillo aun no esta",
	)
	assert_true(
		scene.is_actor_visible(1, EndingOverlay.EndingScene.THIEF_AT + 0.1),
		"aparece de un Blink",
	)
	var stolen_at: float = EndingOverlay.EndingScene.THIEF_AT + 1.5
	var hand: Vector2 = ScenePose.get_near_hand(
		SpawnManager.CONFIG,
		scene.get_actor_pose(1, stolen_at),
	) * scene.figure_scale
	assert_almost_eq(scene.get_crown_point(stolen_at).distance_to(hand), 0.0, 1.0, "y se la lleva")


func test_skipping_the_ending_closes_it() -> void:
	var ending: EndingOverlay = EndingOverlay.new()
	add_child(ending)
	watch_signals(ending)
	ending.skip()
	assert_signal_emitted(ending, "closed")
	await wait_physics_frames(2)
	assert_false(is_instance_valid(ending))


func _end_match(winner: int) -> void:
	MatchState.host_announce(MatchState.Phase.MATCH_END, 1, 0, 0, winner)


func _back_to_lobby() -> void:
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
