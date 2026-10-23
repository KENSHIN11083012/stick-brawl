# ADR-001. Cómo se detectan los errores de Godot por línea de comandos

- **Fecha:** 2026-10-07 (sub-fase 0d)
- **Estado:** Aceptada

## Contexto

Las pruebas automáticas (GUT) y los escenarios del juego corren Godot 4.7.2 sin ventana (`--headless`) desde los
scripts de `tools/`. Hacía falta saber qué cuenta como "verde". Se midió con sondas temporales:

| Caso | Código de salida de Godot | Qué sale en el log |
|---|---|---|
| GUT sin `--import` previo | 0 | `ERROR: Some GUT class_names have not been imported` |
| Prueba que falla | 1 | `[Failed]` |
| Error de parseo en un script cargado en ejecución | 0 | `SCRIPT ERROR: Parse Error: …` |
| Error en ejecución (método sobre `null`) | 3 (vigilante) | `SCRIPT ERROR: Cannot call method … on a null value` |
| `push_error` con escenario que termina bien | 0 | `ERROR: …` |
| Escena inexistente (`--scene`) | 1 | `ERROR: Failed loading scene` |
| Escenario que no llama a `finish()` | 3 | `HARNESS_DONE fail: watchdog` |

El código de salida de Godot no sirve como veredicto: da 0 en varios casos de error.

## Decisión

Una corrida es verde solo si se cumplen las cinco condiciones: no hay tiempo agotado, el código de salida es 0, el log
existe, no hay ninguna línea `^(SCRIPT ERROR|SHADER ERROR|ERROR):` y aparece el centinela esperado (`HARNESS_DONE ok`,
o `gut.xml` con al menos una prueba y 0 fallos).

Como el import no compila los scripts sin `class_name`, la prueba `tests/unit/test_scripts_compile.gd` carga todos los
`.gd` de `src/`.

## Consecuencias

- Todos los scripts de `tools/` (`run_tests.ps1`, `run_scene.ps1`, `run_net_pair.ps1`, `gate.ps1`) aplican el mismo
  veredicto.
- `push_error` en el código del juego hace fallar el gate: se usa solo para errores reales, no como aviso.
- El lint distingue mayúsculas de minúsculas (`-cmatch`); si no, `input.x` casaría con la regla de `Input.`.

## Alternativas descartadas

- Fiarse del código de salida de Godot: da 0 con errores de parseo, `push_error` y clases de GUT sin importar.
