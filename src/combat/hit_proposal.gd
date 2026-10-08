class_name HitProposal
extends RefCounted
## Un golpe tal como lo ve el PC del atacante: "mi ataque numero `attack_seq` ha tocado a este jugador".
## Es solo una propuesta: quien decide si vale, cuanto dano hace y con que fuerza lanza es el host
## (sub-fase 4d), y quien aplica el lanzamiento es el PC de la victima.
## Hay como mucho una por (atacante, attack_seq, victima).

## Jugador que ataca y la vida en la que esta.
var attacker_id: int = -1
var attacker_life: int = 0
## Jugador golpeado y la vida que tenia su hurtbox (un golpe a una vida anterior no vale).
var victim_id: int = -1
var victim_life: int = 0
## Ataque usado (id de ContentDB).
var attack_id: int = AttackData.NO_ID
## Numero de ataque del atacante: sube 1 con cada ataque que dispara (16 bits).
var attack_seq: int = 0
## Punto del mundo donde da el golpe.
var hit_position: Vector2 = Vector2.ZERO
## Hacia donde miraba el atacante (+1 derecha, -1 izquierda): decide hacia donde sale la victima.
var facing: int = 1


func describe() -> String:
	return "P%d(L%d) -> P%d(L%d) ataque %d seq %d en (%.0f, %.0f) mirando %d" % [
		attacker_id,
		attacker_life,
		victim_id,
		victim_life,
		attack_id,
		attack_seq,
		hit_position.x,
		hit_position.y,
		facing,
	]
