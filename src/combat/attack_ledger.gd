class_name AttackLedger
extends RefCounted
## (Host) Lo que el host recuerda del ultimo ataque de cada jugador que dio un golpe valido: su
## numero de ataque, a quien golpeo ya y a que hora de red llego el primer golpe. Con eso responde
## dos preguntas de un golpe nuevo, sin tocar nada (check), y solo cuando el golpe se acepta lo
## apunta (record):
##   - repetido: el mismo (atacante, numero de ataque, victima) ya se acepto, o el numero de ataque
##     es anterior al ultimo (los mensajes llegan en orden: uno viejo solo puede ser un duplicado);
##   - demasiado rapido: es un ataque nuevo y desde el anterior ha pasado menos que el cooldown de
##     aquel (menos una tolerancia: el host mide con la hora a la que le llegan los golpes, no con la
##     hora a la que se dispararon).
## Un mismo ataque puede golpear a varias victimas: cada una cuenta una vez.
## Los numeros de ataque van de 1 a 65535 y dan la vuelta; cada vida del atacante empieza de nuevo
## en 1, por eso lo apuntado solo vale para la vida en la que se apunto.
## Logica pura: no lee la hora ni toca nodos.

enum Verdict {
	OK,
	DUPLICATE,
	TOO_FAST,
}

const SEQ_COUNT: int = Protocol.MAX_SEQ_16
## Un numero de ataque esta "por delante" de otro si le saca menos de media vuelta.
const SEQ_HALF: int = 0x8000

var _entries: Dictionary[int, Entry] = { }


## Que pasaria con este golpe. `tolerance_ms`: lo que se le perdona al cooldown.
func check(
	attacker_id: int,
	attacker_life: int,
	attack_seq: int,
	victim_id: int,
	now_ms: int,
	tolerance_ms: int,
) -> Verdict:
	var entry: Entry = _entries.get(attacker_id)
	if entry == null or entry.life != attacker_life:
		return Verdict.OK
	if attack_seq == entry.attack_seq:
		return Verdict.DUPLICATE if entry.victims.has(victim_id) else Verdict.OK
	if not is_ahead(attack_seq, entry.attack_seq):
		return Verdict.DUPLICATE
	if now_ms - entry.time_ms < entry.cooldown_ms - tolerance_ms:
		return Verdict.TOO_FAST
	return Verdict.OK


## Apunta un golpe aceptado. `cooldown_ms`: el del ataque usado (cuenta hasta el siguiente ataque).
func record(
	attacker_id: int,
	attacker_life: int,
	attack_seq: int,
	victim_id: int,
	cooldown_ms: int,
	now_ms: int,
) -> void:
	var entry: Entry = _entries.get(attacker_id)
	if entry == null or entry.life != attacker_life or entry.attack_seq != attack_seq:
		entry = Entry.new()
		entry.life = attacker_life
		entry.attack_seq = attack_seq
		entry.cooldown_ms = cooldown_ms
		entry.time_ms = now_ms
		_entries[attacker_id] = entry
	entry.victims[victim_id] = true


func forget(attacker_id: int) -> void:
	_entries.erase(attacker_id)


func clear() -> void:
	_entries.clear()


## Verdadero si `attack_seq` es posterior a `reference` contando la vuelta de 65535 a 1.
static func is_ahead(attack_seq: int, reference: int) -> bool:
	var forward: int = posmod(attack_seq - reference, SEQ_COUNT)
	return forward > 0 and forward < SEQ_HALF


class Entry:
	var life: int = 0
	var attack_seq: int = 0
	var cooldown_ms: int = 0
	## Hora de red a la que llego el primer golpe aceptado de este ataque.
	var time_ms: int = 0
	var victims: Dictionary[int, bool] = { }
