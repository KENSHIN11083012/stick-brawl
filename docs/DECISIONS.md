# Decisiones

Registro numerado. Una decisión cerrada no se reabre sin que Erick lo pida.

## Cerradas por Erick (2026-10-07)

| # | Decisión |
|---|---|
| C1 | Combate tipo Smash sobre ragdoll: daño en %, knockback creciente, 3 vidas, muerte al salir de pantalla |
| C2 | Online desde el inicio (entra en la Fase 2) |
| C3 | Solo PC Windows |
| C4 | Juego 2D; stickmen dibujados por código |
| C5 | Carpeta `C:\Users\erick\Documents\stick-brawl`; una sola rama `main` |
| C6 | Una habilidad única con cooldown por color de stickman; armas que caen del cielo |

## Valores por defecto (se aplican mientras Erick no diga otra cosa)

| # | Tema | Valor |
|---|---|---|
| D1 | Motor de físicas 2D | Lo decide la regla de la sub-fase 1e; Godot Physics gana si pasa todas las pruebas obligatorias |
| D2 | Colisión sólida entre cuerpos de jugadores distintos | No en v1; el contacto es solo por golpes |
| D3 | Ataques sin arma | Jab + golpe fuerte cargado |
| D4 | Recuperación | 1 salto aéreo, control aéreo al 60 % |
| D5 | Apuntado | Mando: stick derecho. Teclado: última dirección de movimiento. Sin ratón |
| D6 | Hit-stop | Visual y por personaje; cámara lenta solo en el KO final |
| D7 | Jugadores | Hasta 4 online; se pueden mezclar varios locales por PC |
| D8 | Unión a mitad de partida | No |
| D9 | Tiempo agotado | Gana quien tenga más vidas, luego menor %, luego empate |
| D10 | Desconexión de un cliente | Sus jugadores quedan eliminados; con 1 vivo termina la ronda |
| D11 | Pausa | Solo offline; en online no hay pausa |
| D12 | Puerto | 24565/UDP; pruebas automáticas ligadas a 127.0.0.1 |
| D13 | Repositorio | Solo local, sin remoto |
| D14 | Capturas con ventana | 1280×720, pocos segundos, solo al cerrar una sub-fase con cambio visible |
| D15 | Sin mandos disponibles | Soporte de mando probado con eventos sintéticos; prueba real aplazada |
| D16 | Sin segunda persona en el hito H3 | Se pasa con clumsy y 2 jugadores en un teclado; la prueba online real queda pendiente |
| D17 | Idioma de la interfaz | Español |
| D18 | Teclado | KB1 = WASD + F/G/H; KB2 = flechas + numérico 1/2/3 |
| D19 | Sustitutos | Blink → impulso aéreo si falla el teletransporte en 1e; plataformas atravesables fuera de v1 si fallan en 1e |

## Registro de decisiones técnicas (ADR)

Prevista: ADR-002 motor de físicas (1e).

### ADR-001 — Cómo se detectan los errores de Godot por línea de comandos (0d, 2026-10-07)

Medido con sondas temporales sobre Godot 4.7.2 en `--headless`:

| Caso | Exit code de Godot | Qué sale en el log | Quién lo marca rojo |
|---|---|---|---|
| GUT sin `--import` previo | **0** | `ERROR: Some GUT class_names have not been imported` | línea de error + falta `gut.xml` |
| Test que falla | 1 | `[Failed]` | exit + `failures` en `gut.xml` |
| Error de parseo en un script cargado en ejecución | **0** | `SCRIPT ERROR: Parse Error: …` y `ERROR: Failed to load script` | línea de error (y el harness sale con 2) |
| Error en ejecución (método sobre `null`) | el del vigilante (3) | `SCRIPT ERROR: Cannot call method … on a null value` | línea de error; la función se aborta y el escenario no termina |
| `push_error` con escenario que termina "bien" | **0** | `ERROR: …` | línea de error, aunque haya centinela `HARNESS_DONE ok` |
| Escena inexistente (`--scene`) | 1 | `ERROR: Failed loading scene` | exit + línea de error; **no** abre diálogo modal ni se cuelga |
| Proceso que no termina | — | — | timeout del wrapper: `taskkill /PID /T /F`, sin procesos vivos después |
| Escenario que no llama a `finish()` | 3 | `HARNESS_DONE fail: watchdog` | vigilante del harness a `max_ticks() + 600` |

Consecuencias:

- **El exit code de Godot no sirve como veredicto.** Verde = sin timeout **y** exit 0 **y** log existente **y** ninguna
  línea `^(SCRIPT ERROR|SHADER ERROR|ERROR):` **y** centinela (`HARNESS_DONE ok`, o `gut.xml` con tests ≥ 1 y fallos = 0).
- **`--import` no compila los scripts sin `class_name`**: pasa en verde con un error de parseo en `src/`.
  Lo cubre `tests/unit/test_scripts_compile.gd`, que carga todos los `.gd` de `src/`. Los de `tests/` fallan al correr GUT.
- `push_error` en código de juego hace fallar el gate: usarlo solo para errores reales, no como aviso.
- El lint usa comparación sensible a mayúsculas (`-cmatch`); si no, `input.x` casaría con la regla de `Input.`.

### ADR-003 — Umbral de separación de articulaciones del ragdoll (1c, 2026-10-07)

**Decisión de Erick:** pico ≤ 6 px, nunca más de 3 ticks seguidos por encima de 3 px, y ≤ 0.5 px en reposo.
Sustituye al "≤ 3 px" que el plan fijó sobre el papel.

Medido con Godot Physics 2D a 120 Hz, ragdoll pasivo cayendo 150 px sobre el suelo (impacto a ~575 px/s), 20 semillas:

- Pico entre 1.5 y 4.4 px, siempre en el tick del impacto (rodilla o codo) y durante 1 o 2 ticks; después vuelve a 0.
- En reposo: ≤ 0.014 px. Sin valores no finitos, sin contacto entre cuerpos propios, nadie bajo el suelo.
- No lo reducen: 32 iteraciones del solver en vez de 16, `default_constraint_bias` 0.4 en vez de 0.2, ni desactivar
  el CCD (resultado idéntico). Es el error de un tick del solver: a 575 px/s un cuerpo recorre 4.8 px por tick.

Consecuencias: el mismo criterio (6 px de pico) se usa en la prueba de knockback de 1i y en la matriz del spike 1e,
donde se mide también con Rapier 2D. Si Rapier lo baja de forma clara, cuenta como desempate, no como obligatorio.

### ADR-004 — Músculos y límites con PD implícito (1d, 2026-10-07)

**Problema.** El plan pedía un PD explícito (`τ = Kp·error − Kd·velocidad`) con ganancias normalizadas por la inercia
efectiva `I_eff` (el hueso más todo lo que cuelga de él) y daba por estable `S = ωn²·dt² + 4·ζ·ωn·dt ≤ 2`.
Medido en `pose_hold` (sin gravedad): el stickman diverge en menos de 1 s (37 rad/s de giro medio, articulaciones
separadas 380 px). La cuenta de estabilidad supone que el cuerpo que recibe el torque tiene inercia `I_eff`, pero su
inercia propia es mucho menor (muslo 90.7 frente a 696; pecho 363 frente a 3124) y las articulaciones de pivote no
acoplan la rotación: flotando o en el aire la ganancia real del lazo es hasta 8 veces la calculada.

**Decisión.** Mismas ganancias (`Kp = I_eff·ωn²`, `Kd = 2·ζ·I_eff·ωn`), pero el torque se resuelve de forma implícita
para un tick, usando como respuesta instantánea la inercia propia del cuerpo (más la del padre si recibe la reacción):

```
g      = (Kd·dt + Kp·dt²) · invI          invI = 1/I_hijo (+ 1/I_padre)
ω_fin  = (ω + Kp·error·dt·invI) / (1 + g)
τ      = (ω_fin − ω) / (dt · invI)
```

Con ganancias bajas equivale al PD clásico; con ganancias altas se convierte en un servo de velocidad con constante de
tiempo `2·ζ/ωn` (64 ms a 5 Hz). Es estable con cualquier ganancia (test con ×1, ×100 y ×10000).
El resorte de límite usa la misma fórmula con amortiguamiento crítico propio, activo solo fuera del rango.

**Resultado** (3 semillas, giro inicial aleatorio de hasta 6 rad/s por segmento): error medio 0.05 rad en el tick 120,
velocidad angular media 0.02 rad/s en reposo, 0.003 rad en la pose de pie, exceso máximo de límite 0.08 rad,
separación de articulaciones 0.42 px.

**Consecuencias.** `S` se conserva como comprobación de diseño (frecuencia alcanzable a 120 Hz), no como garantía de
estabilidad. Esto se parece al "plan B por velocidad angular" del plan, pero conserva la respuesta de PD cuando el
personaje está apoyado. `docs/TUNING.md` describe todavía la fórmula explícita en su bloque de código: manda este ADR.
