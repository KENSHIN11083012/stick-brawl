# ADR-009. Publicar en itch.io con butler

- **Fecha:** 2026-10-19 (sub-fase 11d)
- **Estado:** Aceptada (decisión de Erick Ocampo)

## Contexto

El juego necesita una página de descarga gratuita y una forma repetible de subir cada build, ligada a un commit
concreto.

## Decisión

El juego se publica en itch.io (gratis) con el nombre Super Stick Brawl. Las builds se suben con butler 15.32.0, la
herramienta oficial de itch.io (itch.io, s. f.), que vive en `.tools\butler\` (fuera del repositorio), mediante
`tools\publish_itch.ps1`. El script:

- solo sube un commit concreto: el repositorio sin cambios sin commit y una build posterior al último commit;
- sube al canal `windows`, con la versión `config/version` más el commit (por ejemplo `0.2.0+76e0963`);
- nunca pide ni escribe claves: la sesión de butler la abre Erick en el navegador (`butler login`).

## Consecuencias

- butler solo sube lo que cambia entre una build y otra.
- La página la crea y la gestiona Erick, en borrador hasta completar la lista de `docs/ITCH.md`.
- La versión del juego (`config/version`) es aparte de `Protocol.VERSION`, que solo cambia con la red.

## Alternativas descartadas

- Subir el zip a mano en la web de itch.io: no queda ligado a un commit ni se puede repetir igual.
