class_name Hurtbox
extends Area2D
## Zona de un jugador que puede recibir golpes. Cada jugador tiene una por segmento (los 11: cabeza,
## pecho, cadera, brazos y piernas), con la misma forma que el cuerpo de ese segmento, tanto en el stickman simulado (cuelgan de sus cuerpos)
## como en el titere (las coloca la pose que llega por red).
##
## Solo se deja detectar: capa `hurtbox`, mascara 0 y sin `monitoring`. Quien detecta es el hitbox del
## atacante (Rapier detecta si cualquiera de los dos enmascara al otro, por eso aqui la mascara es 0).
## Nunca se desactiva: la invencibilidad sera una marca del host, no un hurtbox apagado.

## Segmento que cubre cada hurtbox, en este orden (el de Segment.Id: cabeza, pecho y cadera primero).
## Todo el cuerpo recibe golpes y balas; el dano no depende de donde den.
const SEGMENTS: Array[int] = [
	Segment.Id.HEAD,
	Segment.Id.CHEST,
	Segment.Id.HIP,
	Segment.Id.UPPER_ARM_NEAR,
	Segment.Id.FOREARM_NEAR,
	Segment.Id.UPPER_ARM_FAR,
	Segment.Id.FOREARM_FAR,
	Segment.Id.THIGH_NEAR,
	Segment.Id.SHIN_NEAR,
	Segment.Id.THIGH_FAR,
	Segment.Id.SHIN_FAR,
]

## Jugador al que pertenece (0-3).
var player_id: int = -1
## Vida de ese jugador a la que pertenece este nodo (cada aparicion es un nodo nuevo).
var life_id: int = 0
## Segmento que cubre (Segment.Id).
var segment_id: int = Segment.Id.HIP

## Nodo del jugador (Stickman o StickmanPuppet) del que cuelga.
var _player_node: Node = null


## Crea el hurtbox del segmento `p_segment_id` de un jugador. Hay que colgarlo despues.
static func create(
	config: StickmanConfig,
	p_segment_id: int,
	p_player_id: int,
	player_node: Node,
) -> Hurtbox:
	var hurtbox: Hurtbox = Hurtbox.new()
	hurtbox.name = "Hurtbox%s" % Segment.NAMES[p_segment_id]
	hurtbox.player_id = p_player_id
	hurtbox.segment_id = p_segment_id
	hurtbox._player_node = player_node
	hurtbox.collision_layer = Layers.HURTBOX
	hurtbox.collision_mask = 0
	hurtbox.monitoring = false
	hurtbox.monitorable = true
	var shape_node: CollisionShape2D = CollisionShape2D.new()
	shape_node.name = "Shape"
	shape_node.shape = _make_shape(config, p_segment_id)
	hurtbox.add_child(shape_node)
	return hurtbox


## Los hurtbox de un jugador (uno por segmento), en el orden de SEGMENTS, sin colgar de nada todavia.
static func create_set(
	config: StickmanConfig,
	p_player_id: int,
	player_node: Node,
) -> Array[Hurtbox]:
	var boxes: Array[Hurtbox] = []
	for id: int in SEGMENTS:
		boxes.append(create(config, id, p_player_id, player_node))
	return boxes


## Falso si el jugador de este hurtbox ya esta saliendo del juego (su nodo se esta liberando o ya no
## esta en el arbol): a ese no se le propone ningun golpe.
func is_targetable() -> bool:
	return (
		is_inside_tree() and not is_queued_for_deletion() and is_instance_valid(_player_node)
		and _player_node.is_inside_tree() and not _player_node.is_queued_for_deletion()
	)


static func _make_shape(config: StickmanConfig, id: int) -> Shape2D:
	if id == Segment.Id.HEAD:
		var circle: CircleShape2D = CircleShape2D.new()
		circle.radius = config.radii[id]
		return circle
	var capsule: CapsuleShape2D = CapsuleShape2D.new()
	capsule.radius = config.radii[id]
	capsule.height = config.capsule_heights[id]
	return capsule
