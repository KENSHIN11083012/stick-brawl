# ADR-017. Las partidas se encadenan sin volver a la sala

- **Fecha:** 2026-10-26 (sub-fase P10, pull request #14); en `docs/DECISIONS.md`, ADR-011
- **Estado:** Aceptada

## Contexto

Pedido de Erick: "partidas que se encadenan al siguiente nivel sin volver al menú, con cada jugador apareciendo cerca de
donde quedó".

## Decisión

- Al acabar una partida (`MATCH_END`, con los resultados y la ceremonia de siempre), el anfitrión no vuelve a la sala:
  empieza la partida siguiente en el nivel siguiente (el de la regla de la sala o, sin ella, el siguiente de la lista)
  con los mismos jugadores.
- Cada uno aparece en el punto de aparición libre más cerca de su sitio a lo ancho del nivel anterior
  (`RoundFlow.get_carried_spawn`).
- Se vuelve a la sala si quedan menos jugadores de los necesarios o si alguien lo pide con `Salir al lobby`
  (`host_end_match` con `to_lobby`).

## Consecuencias

- Lo decide el anfitrión y los clientes siguen lo que anuncia, así que el protocolo no cambia.
- `RoundFlow.chain_matches` lo enciende `Main` al jugar; con `--scenario` queda apagado salvo que el escenario lo
  encienda, porque 24 escenarios esperan volver a la sala.
- El final oculto, que sale al volver a la sala, sale cuando se vuelve a ella.
- Lo comprueban `test_chained_matches.gd` (3 pruebas) y el escenario `chained_matches`.

## Alternativas descartadas

- `docs/DECISIONS.md` no registra alternativas para esta decisión.
