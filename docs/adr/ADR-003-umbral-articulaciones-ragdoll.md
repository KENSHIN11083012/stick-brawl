# ADR-003. Umbral de separación de articulaciones del ragdoll

- **Fecha:** 2026-10-07 (sub-fase 1c)
- **Estado:** Aceptada (decisión de Erick Ocampo)

## Contexto

El plan fijaba sobre el papel que las articulaciones del ragdoll no se separaran más de 3 px. Medido con el motor de
Godot a 120 Hz, con un ragdoll flojo que cae 150 px (impacto a unos 575 px/s) y 20 semillas:

- El pico va de 1,5 a 4,4 px, siempre en el tick del impacto (rodilla o codo) y durante 1 o 2 ticks.
- En reposo, 0,014 px o menos.
- No lo reducen 32 iteraciones del solver en vez de 16, `default_constraint_bias` 0,4 en vez de 0,2 ni quitar el CCD.
  Es el error de un tick del solver: a 575 px/s un cuerpo recorre 4,8 px por tick.

## Decisión

Pico de 6 px como mucho, nunca más de 3 ticks seguidos por encima de 3 px, y 0,5 px como mucho en reposo.

## Consecuencias

- El mismo criterio vale para la prueba de knockback y para elegir el motor de física (ADR-002).
- Con Rapier 2D, lanzado a 2600 px/s contra una pared o el suelo, el pico varía entre 1 y 5,8 px según la semilla
  (más de 70 corridas). Se cumple, con menos del 20 % de margen en el caso extremo. A 1080 px/s el pico es de 1,4 px
  o menos.

## Alternativas descartadas

- Mantener 3 px: no se cumple con ningún ajuste del solver.
