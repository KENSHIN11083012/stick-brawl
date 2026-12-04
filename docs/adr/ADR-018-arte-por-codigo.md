# ADR-018. Arte definitivo dibujado por código, con dos fuentes libres y los iconos de Kenney

- **Fecha:** rumbo fijado el 2026-10-24; hecho en las sub-fases 10a a 10j (2026-10-27 y 2026-10-28, commits
  `60707fb` a `91e964a`); registrado el 2026-12-04 para la versión 2.0.0
- **Estado:** Aceptada

## Contexto

Hasta la versión 1.0.0 todos los temas usaban la misma piel lisa de plataforma y solo cambiaba el matiz del fondo, y
los títulos pedían Impact al sistema, que no está en todos los PCs. La fase 10 del plan (`docs/PLAN.md`, tabla
«Fases 5 a 11») era el arte definitivo, y el plan preveía packs de Kenney, jsfxr y una herramienta de imagen con IA
(`docs/PLAN.md:78-80`). El 2026-10-24 Erick fijó el rumbo: «todo por código, sin IA» (`docs/STATUS.md`, cabecera).
Los fondos tenían que seguir siendo oscuros, para que los cuatro colores de jugador mantuvieran un contraste de 3:1 o
más (RNF-05).

## Decisión

- Cada tema con mapas tiene una piel de plataforma (`src/levels/skins/*_skin.gd`, elegida por `LevelTheme.make_skin`)
  y un paisaje de fondo en capas con paralaje (`src/fx/*_backdrop.gd`, con lo común en `ThemeScenery`), dibujados por
  código y sin azar: el mismo mapa se ve siempre igual. La colisión no cambia. El tema `Clasico` se queda plano.
- Las fuentes Anton (títulos, botones y HUD) y Barlow SemiBold (ayudas y notas), con licencia SIL OFL 1.1, van con el
  juego en `assets/fonts/`. Anton lleva la caja vertical ajustada para que los menús quepan en 1080 px.
- La pantalla de controles usa 27 iconos de Kenney Input Prompts 1.5A (CC0), juntos en una sola imagen
  (`assets/ui/input_prompts.png`).
- El logo y la hoja de siluetas de armas se dibujan por código (`LogoView`, `WeaponSheet`).

## Consecuencias

- El juego se ve igual en cualquier PC y no depende de fuentes del sistema.
- Las licencias OFL y CC0 van en la carpeta `licenses` del zip, en la pantalla `CREDITOS` y en `CREDITS.md`
  (RF-11). No hay recursos generados con IA.
- Cada tema se midió al hacerlo: contraste de 3:1 o más con los 4 jugadores y p95 por frame entre 2,27 y 2,52 ms en
  el PC de referencia (`docs/STATUS.md`, cierre de la fase 10).
- Los temas Desierto, Invierno y Oeste no tienen arte porque no tienen mapas.
- Lo comprueban `test_woods_art.gd`, `test_brand_art.gd`, `test_input_prompts.gd`, `test_fx_look.gd` y los
  escenarios `woods_art`, `brand_art`, `controls_icons` y `ui_style`.

## Alternativas descartadas

- Imágenes generadas con IA (descartadas por el rumbo «sin IA»).
- Packs de texturas de terceros para los temas (el plan los preveía; se prefirió dibujar por código para mantener el
  estilo plano y el control del contraste).
- Seguir pidiendo Impact al sistema (no está en todos los PCs).
- Un PNG por icono de Kenney (27 archivos con su `.import`; se juntaron en una imagen).
