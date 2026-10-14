class_name GunHost
extends RefCounted
## Lo que el host sabe y decide de las armas de fuego de la segunda tanda (rafaga, explosion de la bala,
## empuje a las armas sueltas). WeaponAuthority lo usa en el mismo sitio donde valida y anuncia cada
## disparo; aqui esta lo que no cabe en esa clase sin engordarla. Sin azar y sin nodos propios.
##
## Rafaga: la primera bala de una rafaga (orden 0) pasa por la cadencia y la municion como cualquier
## disparo y abre la rafaga; las siguientes (orden 1, 2...) solo valen en orden, antes de BURST_STALE_MS
## desde la anterior y mientras quede municion. La cadencia del arma cubre la rafaga entera.

## Lo mas que puede tardar la bala siguiente de una rafaga desde la anterior (ms). Mas que cualquier
## intervalo entre balas mas la latencia: pasado esto, una bala "de rafaga" suelta no vale.
const BURST_STALE_MS: int = 450

var _bursts: Dictionary[int, BurstState] = { }


func clear() -> void:
	_bursts.clear()


## Abre la rafaga del arma `weapon_id` con su primera bala: `ammo_left` es la municion que queda ya
## descontada esa bala.
func begin_burst(weapon_id: int, weapon: WeaponData, ammo_left: int, now_ms: int) -> void:
	if not weapon.is_burst():
		_bursts.erase(weapon_id)
		return
	var state: BurstState = BurstState.new()
	state.next_index = 1
	state.ammo_left = ammo_left
	state.last_ms = now_ms
	_bursts[weapon_id] = state


## Verdadero si la bala `index` de una rafaga (1 en adelante) de esa arma vale ahora: la rafaga esta
## abierta, es la que toca, no se ha pasado el plazo y queda municion (o el arma no la gasta).
func is_follow_up_valid(weapon_id: int, weapon: WeaponData, index: int, now_ms: int) -> bool:
	var state: BurstState = _bursts.get(weapon_id)
	if state == null or not weapon.is_burst() or index >= weapon.burst_count:
		return false
	if index != state.next_index or now_ms - state.last_ms > BURST_STALE_MS:
		return false
	return weapon.infinite_ammo or state.ammo_left > 0


## Da por aceptada la bala siguiente de la rafaga y devuelve la municion ABSOLUTA que queda tras ella.
func advance_burst(weapon_id: int, weapon: WeaponData, now_ms: int) -> int:
	var state: BurstState = _bursts.get(weapon_id)
	if state == null:
		return 0
	if not weapon.infinite_ammo:
		state.ammo_left -= 1
	state.next_index += 1
	state.last_ms = now_ms
	var left: int = state.ammo_left
	if state.next_index >= weapon.burst_count:
		_bursts.erase(weapon_id)
	return left


func has_open_burst(weapon_id: int) -> bool:
	return _bursts.has(weapon_id)


## (Host) La explosion diminuta de una bala que acaba en `point`: a cada jugador a `blast_radius` px o
## menos (el tirador tambien) le abre un golpe con los numeros de la explosion, hacia fuera del punto.
## `skip_id`: a quien ya dio la bala (no recibe la explosion encima). Devuelve cuantos golpes abrio.
static func host_blast(
	combat: CombatAuthority,
	players: SpawnManager,
	weapon: WeaponData,
	shooter_id: int,
	shot_seq: int,
	point: Vector2,
	skip_id: int,
) -> int:
	var opened: int = 0
	for player_id: int in range(Protocol.MAX_PLAYERS):
		if player_id == skip_id or players.get_player_node(player_id) == null:
			continue
		var center: Vector2 = players.get_player_center(player_id)
		if center.distance_to(point) > weapon.blast_radius:
			continue
		var spec: CombatAuthority.HitSpec = CombatAuthority.HitSpec.new()
		# Contra si mismo no hay golpe con atacante: se abre sin atacante.
		spec.attacker_id = shooter_id if player_id != shooter_id else -1
		spec.victim_id = player_id
		spec.victim_life = players.get_life_id(player_id)
		spec.source = Protocol.HitSource.SHOT
		spec.source_id = weapon.id
		spec.seq = shot_seq
		spec.facing = 1 if center.x >= point.x else -1
		spec.hit_position = point
		spec.damage = weapon.blast_damage
		spec.base_knockback = weapon.blast_base_knockback
		spec.knockback_growth = weapon.blast_knockback_growth
		spec.angle_degrees = weapon.blast_angle_degrees
		if combat.host_open_hit(spec) > 0:
			opened += 1
	return opened


## (Host) La primera arma suelta que cruza el camino de una bala de `origin` a `end`, o null. Las armas
## sueltas no paran la bala: solo se mira que la linea las toque.
static func find_loose_weapon(
	space: PhysicsDirectSpaceState2D,
	origin: Vector2,
	end: Vector2,
) -> LooseWeapon:
	if origin.is_equal_approx(end):
		return null
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
		origin,
		end,
		Layers.WEAPON_LOOSE,
	)
	var found: Dictionary = space.intersect_ray(query)
	if found.is_empty():
		return null
	var body: Node = found["collider"] as Node
	return body.get_parent() as LooseWeapon if body != null else null


## Estado de la rafaga abierta de un arma.
class BurstState:
	extends RefCounted

	## Orden de la bala que toca ahora (1 = la segunda).
	var next_index: int = 1
	## Municion que queda tras la ultima bala aceptada.
	var ammo_left: int = 0
	## Hora de red de la ultima bala aceptada.
	var last_ms: int = 0
