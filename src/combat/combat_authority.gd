class_name CombatAuthority
extends Node
## Recoge las propuestas de golpe de los stickmen que simula este proceso (Stickman.hit_proposed).
## Es el sitio donde ira el arbitraje del host: en la sub-fase 4d cada propuesta saldra como peticion
## REQ_HIT, el host la validara y calculara dano y knockback, y el dueno de la victima lo aplicara.
##
## TEMPORAL (solo hasta 4d): en partida local, sin red, la propuesta se aplica aqui mismo sobre la
## victima, como si estuviera al TEMP_VICTIM_PERCENT por ciento, para que los golpes se vean al
## jugar. No hay dano ni vidas todavia. Con red no se aplica nada: las propuestas solo se cuentan.

## Un stickman de este proceso ha tocado a otro jugador con un ataque.
signal hit_proposed(proposal: HitProposal)

## TEMPORAL: % que se le supone a la victima antes de cada golpe mientras no existe el dano.
const TEMP_VICTIM_PERCENT: float = 50.0

## Propuestas vistas desde que arranco el proceso.
var proposals_seen: int = 0
## TEMPORAL: propuestas aplicadas aqui mismo (solo en partida local).
var local_hits_applied: int = 0

## TEMPORAL: propuestas a la espera del siguiente tick de fisica de este nodo. Llegan en mitad del
## reparto de avisos del motor de fisicas, y ahi no se tocan cuerpos.
var _pending: Array[HitProposal] = []

@onready var _spawner: SpawnManager = get_node("../SpawnManager") as SpawnManager


func _ready() -> void:
	_spawner.player_spawned.connect(_on_player_spawned)


func _physics_process(_delta: float) -> void:
	if _pending.is_empty():
		return
	var batch: Array[HitProposal] = _pending.duplicate()
	_pending.clear()
	for proposal: HitProposal in batch:
		_apply_local_hit(proposal)


func _on_player_spawned(_player_id: int, node: Node2D) -> void:
	var stickman: Stickman = node as Stickman
	if stickman != null:
		stickman.hit_proposed.connect(_on_hit_proposed)


func _on_hit_proposed(proposal: HitProposal) -> void:
	proposals_seen += 1
	hit_proposed.emit(proposal)
	if not NetManager.is_online():
		_pending.append(proposal)


## TEMPORAL (lo sustituye la cadena REQ_HIT / EV_HIT de 4d): aplica el golpe directamente a la
## victima, que en partida local siempre es un stickman simulado por este proceso.
func _apply_local_hit(proposal: HitProposal) -> void:
	var attack: AttackData = ContentDB.get_attack(proposal.attack_id)
	var victim: Stickman = _spawner.get_stickman(proposal.victim_id)
	if attack == null or victim == null:
		return
	if _spawner.get_life_id(proposal.victim_id) != proposal.victim_life:
		return
	var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)
	var kb: float = attack.compute_knockback(TEMP_VICTIM_PERCENT + attack.damage)
	var result: Knockback.Result = Knockback.resolve(
		kb,
		attack.angle_degrees,
		proposal.facing,
		SpawnManager.CONFIG.max_launch_speed,
		gravity,
	)
	victim.apply_knockback(result.velocity, result.hitstun_seconds, proposal.hit_position)
	local_hits_applied += 1
