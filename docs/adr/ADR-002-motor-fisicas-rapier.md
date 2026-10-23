# ADR-002. Motor de físicas 2D: Rapier 2D 0.36.0

- **Fecha:** 2026-10-07 (sub-fase 1e)
- **Estado:** Aceptada (confirmada por Erick Ocampo)

## Contexto

Cada jugador es un ragdoll de 11 cuerpos unidos por articulaciones, y un golpe fuerte lo lanza a hasta 2600 px/s. Las
articulaciones no se pueden separar más de 6 px (ADR-003). La regla del plan era usar el motor de Godot salvo que
fallara una prueba obligatoria tras dos sesiones de ajuste y la alternativa las pasara todas.

Se compararon, con la misma escena, el mismo `data/stickman_config.tres`, 120 Hz y 3 semillas por prueba, el motor de
Godot (A) y Rapier 2D 0.36.0 (B), un addon GDExtension con licencia MIT (appsinacup, s. f.; Dimforge, s. f.-a):

| Prueba | Umbral | A: Godot Physics | B: Rapier 2D |
|---|---|---|---|
| `ragdoll_drop`: caída de 150 px | pico ≤ 6 px | 1,5 a 4,4 px | 0,4 a 0,8 px |
| `pose_hold`: músculos sin gravedad | error ≤ 0,10 rad | 0,05 rad | 0,05 rad |
| `impulse_stress` contra pared, 1080 / 2600 px/s | pico ≤ 6 px | 1,5 a 1,8 / 5,2 a 5,7 px | 0,3 a 0,5 / < 1 px |
| `impulse_stress` contra el suelo a 45°, 1080 / 2600 px/s | pico ≤ 6 px | **3,6 a 10,0 / 12,9 a 38,8 px (falla)** | 0,3 a 0,6 / 0,7 a 1,0 px |
| `oneway`: subir, apoyarse y bajar (7 ciclos) | 7 de 7 | pasa | pasa |
| `perf4`: 4 stickmen y 12 cuerpos, 3600 ticks | media ≤ 1,5 ms; p99 ≤ 4 ms | 0,60 a 0,69 ms | 0,74 a 0,83 ms |

Dos sesiones de ajuste del motor de Godot (16, 32 y 64 iteraciones, `default_constraint_bias`, fricción, `Joint2D.bias`,
sin CCD, masas iguales) no dejaron los cuatro casos de `impulse_stress` por debajo de 6 px.

## Decisión

El juego usa Rapier 2D 0.36.0 (`2d/physics_engine="Rapier2D"` en `project.godot`). El addon va versionado en
`addons/godot-rapier2d/`, solo con la DLL de Windows x64, y no se actualiza.

## Consecuencias

- Dependencia de un addon en versión 0.x con publicaciones frecuentes: versión fijada en `VERSIONS.md`.
- Unos 20 % más de coste por tick (0,78 frente a 0,63 ms con la carga máxima; el presupuesto es de 8,33 ms).
- En reposo, el ragdoll flojo conserva unos 2 px/s de velocidad residual, que no se aprecia.
- Rapier hace chocar a dos cuerpos si cualquiera de los dos enmascara al otro. Regla del proyecto: lo estático lleva
  `collision_mask = 0`.
- `engine_probe` es el primer escenario del gate: si la DLL no carga, Godot usaría su motor sin avisar.
- Rapier exige Godot 4.7 o posterior (`compatibility_minimum = 4.7`), lo que condiciona ADR-011.

## Alternativas descartadas

- Godot Physics 2D, el motor por defecto: falla el choque oblicuo de `impulse_stress`.
- Ajustar el solver de Godot Physics: ninguna de las variantes probadas pasa.
