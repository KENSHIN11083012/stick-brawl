# ADR-014. Las trampas pueden matar

- **Fecha:** 2026-10-24 (sub-fase P7, pull request #8); en `docs/DECISIONS.md`, ADR-010b
- **Estado:** Aceptada

## Contexto

Caer en una trampa castigaba muy poco (10 a 15 %), y en el juego de referencia casi todas las trampas matan. El plan
decía que "una trampa nunca mata por sí sola".

## Decisión

Decisión de Erick, un término medio ("mixto"):

- La lava, los dos láseres y las paredes que aplastan matan al tocarlos (`Trap.LETHAL_KINDS`).
- Los pinchos, la sierra y la bola de pinchos hacen 35, 30 y 40 % y lanzan más, de modo que sacan del nivel a partir
  de un 80 % aproximado y nunca con menos del 30 %.
- El PC de la víctima detecta el toque pero no predice el lanzamiento; el anfitrión lo valida y decide el KO
  (`MatchReferee.host_trap_ko`, causa `KoCause.TRAP`).

## Consecuencias

- `Protocol.VERSION` sube a 24.
- El KO se acredita a quien golpeó a la víctima hace poco, como cualquier KO.
- El escudo no salva de una trampa mortal.
- Las paredes avisan antes de cerrarse: los dientes parpadean en rojo y tiemblan, y el hueco se marca en rojo.
- Lo comprueban `test_trap_lethal.gd` y los escenarios de trampas del gate.
- Reemplaza una regla del plan, no un ADR: "una trampa nunca mata por sí sola".

## Alternativas descartadas

- Mantener la regla del plan, en la que ninguna trampa mata.
- Que todas maten, como en el juego de referencia.
