class_name Layers
extends RefCounted
## Capas de colision 2D como mascaras de bits. Los nombres coinciden con project.godot [layer_names].
##
## Regla valida para Godot Physics y para Rapier: lo estatico o solo-detectado lleva mask = 0;
## solo el lado que reacciona o detecta lleva mascara. Ver docs/PLAN.md seccion 5.2.

const WORLD_SOLID: int = 1 << 0
## Plataformas atravesables: sin one_way_collision. El ragdoll las enmascara siempre y atraviesa las
## que tocan con una excepcion de colision por plataforma (Stickman._update_oneway).
const WORLD_ONEWAY: int = 1 << 1
const BODY_P1: int = 1 << 2
const BODY_P2: int = 1 << 3
const BODY_P3: int = 1 << 4
const BODY_P4: int = 1 << 5
const WEAPON_LOOSE: int = 1 << 6
const PROJECTILE: int = 1 << 7
const HITBOX: int = 1 << 8
const HURTBOX: int = 1 << 9
const PICKUP: int = 1 << 10
const HAZARD: int = 1 << 11

const WORLD: int = WORLD_SOLID | WORLD_ONEWAY
const MAX_PLAYERS: int = 4


## Capa de los cuerpos del jugador `player_id` (0-3).
static func body(player_id: int) -> int:
	return BODY_P1 << clampi(player_id, 0, MAX_PLAYERS - 1)
