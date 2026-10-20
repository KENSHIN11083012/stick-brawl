class_name LoreProgress
extends Node
## Lo que lleva este PC del lore (docs/LORE.md): cuenta las partidas que gana un jugador de este PC (una por
## partida, al entrar en MATCH_END con ganador; Settings.WINS) y, al llegar a WINS_FOR_ENDING sin haber visto el
## final, avisa con `ending_due` cuando se vuelve al lobby para que se vea (ArenaLobby lo muestra). Desde
## entonces el final se puede volver a ver con la corona de la sala local (is_unlocked).
##
## En partida local todos los jugadores son de este PC: cuenta cualquier partida con ganador. En red cuenta
## solo si gano uno de los de aqui. Una partida cerrada a mano o en empate no cuenta.

signal ending_due

const WINS_FOR_ENDING: int = 10

var _counted: bool = false
var _due: bool = false


func _ready() -> void:
	MatchState.phase_changed.connect(_on_phase_changed)


## Verdadero si el final ya se puede ver (10 victorias, o ya se vio alguna vez).
static func is_unlocked() -> bool:
	return (
		Settings.get_progress(Settings.WINS) >= WINS_FOR_ENDING
		or Settings.get_progress(Settings.ENDING_SEEN) != 0
	)


## Hay un final pendiente de ensenar al volver al lobby.
func is_due() -> bool:
	return _due


func _on_phase_changed(phase: int, _previous: int) -> void:
	if phase == MatchState.Phase.MATCH_END:
		_count_win()
	elif phase == MatchState.Phase.LOBBY:
		_counted = false
		if _due:
			_due = false
			ending_due.emit()


func _count_win() -> void:
	if _counted:
		return
	var winner: int = MatchState.winner_id
	if winner == MatchState.NO_WINNER or not PlayerRegistry.is_joined(winner):
		return
	if not PlayerRegistry.is_local(winner):
		return
	_counted = true
	var wins: int = Settings.get_progress(Settings.WINS) + 1
	Settings.set_progress(Settings.WINS, wins)
	Settings.save()
	if wins >= WINS_FOR_ENDING and Settings.get_progress(Settings.ENDING_SEEN) == 0:
		_due = true
