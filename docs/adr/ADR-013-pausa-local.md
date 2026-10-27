# ADR-013. Pausa solo en partida local con el árbol en pausa

- **Fecha:** 2026-10-23/24 (sub-fase P1, commit `07e82af`, pull request #2)
- **Estado:** Aceptada

## Contexto

La guía del parcial pide pausa y reinicio en el nivel completo (Tabla 3) y una pantalla de pausa en el flujo
(sección 4). Hasta la versión 0.2.0, `MatchMenu` decía "La partida sigue: aqui no hay pausa"
(`src/ui/match_menu.gd`). El plan del proyecto prohibía `paused` durante la partida (`docs/PLAN.md:251-252`), y la
decisión D11 de `docs/DECISIONS.md` dice "Pausa: Solo offline; en online no hay pausa".

## Decisión

- En una partida en este PC, sin sesión de red, Esc o Start abren `MatchMenu` y `Main._apply_pause` pone el árbol en
  pausa (`get_tree().paused`) y congela la hora de la partida (`NetManager.set_clock_frozen`), porque el reloj de la
  ronda, las reapariciones, los enfriamientos y las trampas se calculan con ella.
- El menú, los sonidos, la música, `NetManager`, `GameFeel` y `DebugHarness` siguen (`PROCESS_MODE_ALWAYS`).
- Se añade `Reiniciar ronda` (partida local o anfitrión), con confirmación: `RoundFlow.host_restart_round` vuelve a
  anunciar `LOADING` con la misma ronda y el mismo nivel, y todos empiezan con 0 % y las vidas completas.
- En red no hay pausa y el menú dice "En linea la partida no se pausa".

## Consecuencias

- `docs/PLAN.md` anota el cambio junto a la regla que lo prohibía, que sigue valiendo para el *hit-stop* y para las
  partidas en red.
- F2 y F3 se leen con la señal `physics_frame` del árbol para que funcionen también en pausa.
- Lo comprueban `tests/unit/test_pause_clock.gd` (5 pruebas) y el escenario `pause_local`: con la pausa, ningún cuerpo
  se mueve más de 1 px en 240 ticks y la hora no avanza; al seguir, el jugador vuelve a moverse en 2 ticks o menos;
  `Reiniciar ronda` deja a todos con 0 % y las vidas completas.

## Alternativas descartadas

- Pausa también en red: va contra D11 y RN-17.
- Detener solo la física con `Engine.time_scale`: la regla del proyecto reserva `Engine.time_scale` a `GameFeel`.
- Pausar el árbol sin congelar la hora de la partida: al seguir saltarían el reloj de la ronda, las reapariciones, los
  enfriamientos y las trampas.
