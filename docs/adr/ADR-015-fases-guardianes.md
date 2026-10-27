# ADR-015. Los guardianes cambian de fase con el tiempo y castigan más

- **Fecha:** 2026-10-25 (sub-fase P8a, pull request #9); en `docs/DECISIONS.md`, ADR-010c
- **Estado:** Aceptada

## Contexto

Erick pidió jefes mejorados: más castigo y fases según el tiempo. El pedido se partió en dos sub-fases, también por
decisión suya: P8a (fases, castigo y avisos) y P8b (ataque nuevo, ADR-016).

## Decisión

- Los guardianes del tema Jefes (mapas 160 a 163) pasan por tres fases según la hora de la ronda: de 0 a 40 s, de 40 a
  80 s y desde 80 s (`MechBoss.get_stage_at`, `MechGuardian.stage_ms` = 40000).
- Cada fase va más rápida (la vuelta dura 1, 0,85 y 0,7 veces `period_ms`), lleva los ojos y un aura del color de la
  fase y se anuncia con un destello y un rugido.
- Sus golpes castigan de 25 a 30 % y no matan al tocarlos: sacan del nivel desde un 75 % aproximado y nunca con menos
  del 30 %.
- Mientras avisa, cada guardián marca en rojo dónde va a pegar.

## Consecuencias

- Todo sigue siendo función pura de la hora de la ronda (`get_stage_at`, `get_turn_at`): el anfitrión y los clientes
  calculan lo mismo sin enviar nada.
- `Protocol.VERSION` sube a 25 porque una build anterior calcularía otro patrón.
- Una fase empieza con la primera vuelta que arranca a partir de su hora, así que la fase 3 puede llegar una vuelta más
  tarde (a los 80,8 s con 4000 ms).
- Los avisos duran lo mismo en todas las fases.
- El golpe de un guardián aturde como el de un jugador (hasta 1,2 s).

## Alternativas descartadas

- Aturdir con el tope de 0,3 s de las trampas fijas: con ese tope nadie lanzado de lado salía del nivel.
