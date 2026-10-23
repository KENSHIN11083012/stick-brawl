# ADR-011. Godot 4.7.2 en lugar de 4.5

- **Fecha:** origen 2026-10-07 (commit `2097a68`, "chore: initialize godot 4.7.2 project"); ratificada por el equipo
  el 2026-10-23
- **Estado:** Aceptada. Pendiente de la aprobación escrita del docente.

## Contexto

La guía del parcial pide Godot 4.5 o una de sus versiones 4.5.x. El proyecto empezó con Godot 4.7.2 y depende de
Rapier 2D 0.36.0 (ADR-002; appsinacup, s. f.), cuyo `addons/godot-rapier2d/godot-rapier2d.gdextension` declara
`compatibility_minimum = 4.7`.

## Decisión

Se mantiene Godot 4.7.2-stable (`4.7.2.stable.official.ed1daf0bf`), con plantillas de exportación de la misma versión.
Las versiones y los hashes de descarga están en `VERSIONS.md`; `project.godot` declara
`config/features=PackedStringArray("4.7", "Forward Plus")`.

## Consecuencias

- El proyecto no abre bien en Godot 4.5: Rapier no carga y el juego usaría el motor de física de Godot sin avisar.
  Por eso `engine_probe` es el primer escenario del gate.
- Riesgo R-01: la guía dice que un proyecto que no abre en Godot 4.5 no se califica. Se mitiga con este ADR y con la
  aprobación escrita del docente antes de la entrega.

## Alternativas descartadas

- Bajar a Godot 4.5: obliga a cambiar de motor de física, contra ADR-002, y a repetir todas las mediciones.
- Una versión antigua de Rapier compatible con 4.5: no está probada en el proyecto y no hay garantía de que pase las
  pruebas de ADR-002.
