# ADR-010. Ragdoll activo con RigidBody2D y articulaciones en lugar de CharacterBody2D

- **Fecha:** origen 2026-10-07 (decisión C1, ADR-003 y ADR-004); ratificada por el equipo el 2026-10-23
- **Estado:** Aceptada. Pendiente de la aprobación escrita del docente.

## Contexto

La Tabla 3 de la guía del parcial pide, para el elemento Física, cuerpos `CharacterBody2D` con `move_and_slide()` y,
además, cuerpos rígidos con los que se interactúa, áreas que alteran el movimiento o articulaciones. La seña del juego
es el ragdoll blando: los luchadores tropiezan, salen volando y caen como muñecos. Así se decidió desde el principio
(decisión C1 de `docs/DECISIONS.md`: "Combate tipo Smash sobre ragdoll").

## Decisión

Cada jugador son 11 `Segment` (`extends RigidBody2D`, `src/stickman/segment.gd`) unidos por 10 `PinJoint2D`, movidos
por músculos (ADR-004) sobre Rapier 2D (ADR-002). No se añade ningún `CharacterBody2D`.

El elemento Física se cumple con:

- cuerpos rígidos con los que se interactúa: los 11 `Segment` de cada jugador y el cuerpo `RigidBody2D` de las armas
  sueltas (`LooseWeapon`); además, las cajas físicas de los mapas, que el anfitrión simula con cuerpos del
  `PhysicsServer2D` (`BoxAuthority`) y los demás PCs dibujan con `AnimatableBody2D` (`MechBoxes`);
- áreas que detectan golpes y recogidas: `Hitbox`, `Hurtbox` y `PickupArea`;
- articulaciones: los 10 `PinJoint2D` de cada jugador;
- las capas y máscaras de colisión documentadas en el apartado 4.4.5 del documento.

## Consecuencias

- El movimiento sale de fuerzas sobre los cuerpos, no de `move_and_slide()`. Eso da el estilo del juego, pero obliga a
  afinar músculos, equilibrio y locomoción (`docs/TUNING.md`).
- Riesgo R-02: el docente puede dar el elemento Física por incompleto. Se mitiga con este ADR y con su aprobación
  escrita antes de la entrega.

## Alternativas descartadas

- Un `CharacterBody2D` que mueve al jugador con un ragdoll solo visual: se pierde la física de los golpes y los
  lanzamientos, que es el centro del juego.
- Un `CharacterBody2D` añadido solo para cumplir la guía, sin uso real: la guía no cuenta lo que no tiene efecto en el
  juego.
