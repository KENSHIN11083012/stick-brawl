# ADR-012. Teclado leído del Input Map por tecla física

- **Fecha:** 2026-10-23 (sub-fase P3)
- **Estado:** Aceptada. Pendiente de entrar en `main` (rama `feat/p3-input-map`).

## Contexto

La guía del parcial pide que cada movimiento tenga su acción en el Input Map. Hasta la versión 0.2.0 las teclas eran
constantes de `KeyboardInputProvider`. Dos jugadores comparten el mismo teclado (KB1 y KB2), y en Godot 4.7 todo el
teclado es un solo dispositivo: `Input.is_action_pressed` no puede saber de quién es una pulsación.

## Decisión

- Se declaran 18 acciones en el Input Map (`project.godot`, sección `[input]`): `kb1_move_left`, `kb1_move_right`,
  `kb1_move_up`, `kb1_move_down`, `kb1_jump`, `kb1_attack`, `kb1_block`, `kb1_ability`, `kb1_throw` y las nueve
  `kb2_*` equivalentes, con las mismas teclas de antes, guardadas como `physical_keycode`.
- `KeyboardInputProvider` lee las teclas de cada acción con `InputMap.action_get_events` y mira cada tecla por
  separado con `Input.is_physical_key_pressed`.
- El mando sigue con las constantes de `GamepadInputProvider`.

## Consecuencias

- Las teclas se ven y se cambian en Project › Project Settings › Input Map, y no dependen de la distribución del
  teclado.
- `ControlsScreen` muestra lo que dice el Input Map.
- `tests/unit/test_input_map_actions.gd` comprueba que las 18 acciones existen y que sus teclas coinciden con las
  constantes por defecto.
- Sigue sin haber reasignación de teclas dentro del juego (fuera de alcance de la versión 1.0.0).

## Alternativas descartadas

- `Input.is_action_pressed`: mezcla a los dos jugadores del teclado.
- Dejar las teclas como constantes: no cumple la guía.
