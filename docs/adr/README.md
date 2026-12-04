# Registros de decisiones de arquitectura (ADR)

Cada archivo de esta carpeta registra una decisión de arquitectura de Super Stick Brawl con el formato de Nygard (2011):
título, estado, contexto, decisión, consecuencias y alternativas descartadas. Es la Tabla 23 de la guía del parcial y
el apartado 4.6 del documento (`docs/parcial/04b_analisis_diseno.md`).

Los ADR-001 a ADR-009 se tomaron mientras se construía el juego y están también, con sus mediciones completas, en
`docs/DECISIONS.md`. Los ADR-010 a ADR-013 recogen las decisiones del equipo para el parcial. Los ADR-014 a ADR-017 son
las decisiones de Erick en las sub-fases P7, P8a, P8b y P10; en `docs/DECISIONS.md` se llaman ADR-010b, ADR-010c,
ADR-010d y ADR-011, y aquí se numeran a continuación de los anteriores para que cada identificador sea único.
Los ADR-018 a ADR-020 son los nuevos de la versión 2.0.0 (parcial final).

| ID | Título | Fecha | Estado |
|---|---|---|---|
| [ADR-001](ADR-001-deteccion-errores-godot.md) | Cómo se detectan los errores de Godot por línea de comandos | 2026-10-07 | Aceptada |
| [ADR-002](ADR-002-motor-fisicas-rapier.md) | Motor de físicas 2D: Rapier 2D 0.36.0 | 2026-10-07 | Aceptada |
| [ADR-003](ADR-003-umbral-articulaciones-ragdoll.md) | Umbral de separación de articulaciones del ragdoll | 2026-10-07 | Aceptada |
| [ADR-004](ADR-004-musculos-pd-implicito.md) | Músculos y límites con PD implícito | 2026-10-07 | Aceptada |
| [ADR-005](ADR-005-ajustes-enet.md) | Ajustes obligatorios de ENet y de la red de Godot | 2026-10-07 | Aceptada |
| [ADR-006](ADR-006-deteccion-caidas.md) | Las caídas bruscas las detecta el juego, no solo ENet | 2026-10-07 | Aceptada |
| [ADR-007](ADR-007-reintento-pares-red.md) | Reintento de pares de red intermitentes en el gate | 2026-10-14 | Aceptada |
| [ADR-008](ADR-008-eos-eosg.md) | Epic Online Services con la parte nativa de EOSG | 2026-10-18 | Aceptada |
| [ADR-009](ADR-009-itch-butler.md) | Publicar en itch.io con butler | 2026-10-19 | Aceptada |
| [ADR-010](ADR-010-ragdoll-sin-characterbody2d.md) | Ragdoll activo con `RigidBody2D` y articulaciones en lugar de `CharacterBody2D` | 2026-10-23 (origen 2026-10-07) | Aceptada |
| [ADR-011](ADR-011-godot-4-7-2.md) | Godot 4.7.2 en lugar de 4.5 | 2026-10-23 (origen 2026-10-07) | Aceptada |
| [ADR-012](ADR-012-input-map-tecla-fisica.md) | Teclado leído del Input Map por tecla física | 2026-10-23 | Aceptada |
| [ADR-013](ADR-013-pausa-local.md) | Pausa solo en partida local con el árbol en pausa | 2026-10-23/24 | Aceptada |
| [ADR-014](ADR-014-trampas-mortales.md) | Las trampas pueden matar | 2026-10-24 | Aceptada |
| [ADR-015](ADR-015-fases-guardianes.md) | Los guardianes cambian de fase con el tiempo y castigan más | 2026-10-25 | Aceptada |
| [ADR-016](ADR-016-ataque-nuevo-guardianes.md) | Un ataque nuevo por guardián, mortal en la fase 3 | 2026-10-25 | Aceptada |
| [ADR-017](ADR-017-partidas-encadenadas.md) | Las partidas se encadenan sin volver a la sala | 2026-10-26 | Aceptada |
| [ADR-018](ADR-018-arte-por-codigo.md) | Arte definitivo dibujado por código, con dos fuentes libres y los iconos de Kenney | 2026-10-24/28 (registrado el 2026-12-04) | Aceptada |
| [ADR-019](ADR-019-alcance-sin-campana.md) | La versión 2.0.0 conserva la rotación de niveles y no añade campaña, progreso ni récords | 2026-12-04 | Aceptada por el equipo |
| [ADR-020](ADR-020-introduccion-primera-vez.md) | La introducción completa sale solo la primera vez; la historia se repite en el mural de la sala | 2026-12-04 | Aceptada por el equipo |

Todos los ADR están aceptados y ninguno está reemplazado. ADR-014 reemplaza una regla del plan, no un ADR: "una trampa
nunca mata por sí sola". Un ADR aceptado no se edita: si la decisión cambia, se escribe uno nuevo que lo reemplaza.

Referencia: Nygard, M. (2011, 15 de noviembre). *Documenting architecture decisions*. Cognitect.
https://cognitect.com/blog/2011/11/15/documenting-architecture-decisions
