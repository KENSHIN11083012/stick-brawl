# ADR-016. Un ataque nuevo por guardián, mortal en la fase 3

- **Fecha:** 2026-10-25 (sub-fase P8b, pull request #12); en `docs/DECISIONS.md`, ADR-010d
- **Estado:** Aceptada

## Contexto

Segunda parte del pedido de jefes mejorados (ADR-015): cada guardián del trono necesitaba un ataque nuevo, con aviso,
que pudiera costar la vida.

## Decisión

- Desde la fase 2, las vueltas impares del patrón son del ataque nuevo (`MechBoss.is_new_attack_at`):
  - lluvia de rocas del Portero (cuadros rojos en el suelo 900 ms antes);
  - tajo bajo de la Armadura (franja roja baja 700 ms antes; se esquiva saltando);
  - bomba gigante del Bufon (doble de radio, círculo rojo mientras vuela);
  - rayo de los ojos del Trono a la altura del pecho (línea roja 900 ms antes).
- En la fase 2 castiga como el ataque de siempre; en la fase 3 mata al tocarlo (`MechBoss.is_lethal_at`, que redefine
  `Trap.is_lethal_at`).
- El ataque de siempre nunca mata.

## Consecuencias

- Matar depende de la hora del toque: el PC de la víctima no predice el lanzamiento de un toque mortal y el anfitrión
  decide el KO con la hora del aviso (`MatchReferee.host_trap_ko`, `KoCause.TRAP`).
- El escudo no salva.
- `Protocol.VERSION` sube a 26.
- Lo comprueban `test_boss_attacks.gd` (9 pruebas), el escenario `boss_attacks` y el par de red
  `boss_attacks/lethal_client`.

## Alternativas descartadas

- `docs/DECISIONS.md` no registra alternativas para esta decisión.
