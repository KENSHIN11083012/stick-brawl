# ADR-013. Pausa solo en partida local con el árbol en pausa

- **Fecha:** pendiente (se fija al construir la sub-fase P1)
- **Estado:** Propuesta

## Contexto

La guía del parcial pide pausa y reinicio en el nivel completo (Tabla 3) y una pantalla de pausa en el flujo
(sección 4). Hoy el build no tiene pausa: `MatchMenu` dice "La partida sigue: aqui no hay pausa"
(`src/ui/match_menu.gd`). El plan del proyecto prohibía `paused` durante la partida (`docs/PLAN.md:251-252`), y la
decisión D11 de `docs/DECISIONS.md` dice "Pausa: Solo offline; en online no hay pausa".

## Decisión (propuesta)

- En partida local (sin sesión de red), Esc o Start abren `MatchMenu` y pausan el árbol con `get_tree().paused`.
- `MatchMenu`, la interfaz y `GameFeel` siguen con `PROCESS_MODE_ALWAYS`; `DebugHarness` ya cuenta ticks en pausa.
- Se añade la opción `Reiniciar ronda` (partida local o anfitrión): todos a 0 % y con las vidas completas.
- En red no hay pausa, y el aviso del menú pasa a decir "En linea la partida no se pausa".

## Consecuencias (previstas)

- Contradice `docs/PLAN.md:251-252`; hay que anotarlo allí.
- Hay que comprobar que ningún cuerpo se mueve en pausa y que el movimiento vuelve al reanudar, con un escenario nuevo
  (el nombre `pause` ya lo usa la sonda del motor, `sc_pause.gd`).

## Alternativas descartadas

- Pausa también en red: va contra D11 y RN-17.
- Detener solo la física con `Engine.time_scale`: la regla del proyecto reserva `Engine.time_scale` a `GameFeel`.
