# 8. Respuesta a la retroalimentación y verificación de afirmaciones

Este capítulo es nuevo en la versión 2.0 del documento. Responde cada hallazgo de la revisión del parcial anterior y
lista cada afirmación del documento sobre el proceso o el repositorio con la evidencia que se puede abrir. Se
redactó al final, con el repositorio en su estado de entrega. Donde no hay evidencia, se dice; no se presenta como
resuelto nada que no lo esté.

## 8.1 Respuesta a la retroalimentación

La @tab:retroalimentacion copia los hallazgos del grupo 1 (Anexo A de la guía del parcial final, Tabla 44), conserva
su ID y añade la acción tomada, la evidencia y el estado. Los estados son los de la guía: resuelto (con evidencia),
parcialmente resuelto (con lo que falta) y no resuelto (con causa y plan).

Tabla: Respuesta a la retroalimentación del parcial anterior {#tab:retroalimentacion}

| ID | Hallazgo del parcial anterior (Anexo A) | Criterio | Acción tomada | Evidencia (enlace o ruta) | Estado |
|---|---|---|---|---|---|
| G1-01 | El repositorio y la release respondían con error 404 sin iniciar sesión; la entrega quedó no calificable mientras no fuera pública | Repositorio | Erick Ocampo hizo público el repositorio antes de la entrega del parcial final, sin reescribir el historial y conservando el tag `v1.0.0` | [https://github.com/KENSHIN11083012/stick-brawl](https://github.com/KENSHIN11083012/stick-brawl); API de GitHub: `"visibility": "public"` (2026-12-04); releases en [https://github.com/KENSHIN11083012/stick-brawl/releases](https://github.com/KENSHIN11083012/stick-brawl/releases) | Resuelto |
| G1-02 | El video estaba en una carpeta de Drive que pedía iniciar sesión, y no mostraba la historia: la introducción solo aparece la primera vez que se abre el juego | D2, B1 | Video: la carpeta de Drive se compartió con enlace público. Historia: el juego no se cambió; la introducción sigue saliendo la primera vez y la historia se repite en el mural de cada vuelta a la sala, en la ceremonia y en los fondos. La decisión y su justificación están en ADR-020 y en la desviación D-02. El video es el de la versión 1.0.0, que muestra la introducción y el final oculto | Enlace del video en la portada; `docs/adr/ADR-020-introduccion-primera-vez.md`; sección 1.9 (D-02) | Parcialmente resuelto: falta que la introducción salga en cada partida nueva; queda a criterio del docente si el mural y la ceremonia bastan |
| G1-03 | Un solo integrante figura como autor de los commits; los demás no tienen commits, pull requests ni revisiones | D5 | Daniel Arteaga hizo tres commits el 2026-12-04 (`7956742`, `a329887`, `de9ed92`), directamente en `main` y sin pull request: una línea con «^^» en el `README.md`, una frase y líneas vacías en `CREDITS.md` y líneas vacías en `.gitattributes`. Andres Rodriguez, ninguno | @tab:contribuciones; `git shortlog -sn main` | No resuelto: hay un segundo autor en git, pero sin pull requests ni revisiones y con cambios mínimos. Causa: el desarrollo y la documentación los hizo Erick con agentes de IA. Plan: tareas con pull request para cada integrante (LA-17) |
| G1-04 | Los catorce pull requests se integraron en el mismo momento y sin revisión de otro integrante | D5 | Ninguna: después de `v1.0.0` no se abrieron pull requests y todo entró en `main` | `gh pr list --state all` (14, todos de I4); @tab:d7-post-v1 | No resuelto. Causa: se volvió a la regla de la rama única. Plan: `main` protegida con una aprobación y revisión cruzada (DT-24) |
| G1-05 | No hubo playtesting con testers externos; se exigían cinco, con protocolo, SUS y hallazgos | D6 | Hubo partidas informales con compañeros del salón y con la familia de Erick, de a 4 jugadores en local y en línea, pero sin protocolo, hojas, SUS ni registro | Sección 6.5 | No resuelto. Causa: las sesiones no se planificaron como pruebas y no dejaron evidencia. Plan: una ronda formal con las plantillas del Anexo D de la guía (D-10, LA-18) |
| G1-06 | El rendimiento no se midió con el Profiler ni con los monitores del Debugger: una sola corrida en un escenario | D6 | Dos escenarios con tres mediciones cada uno, con la sincronización vertical declarada, leyendo los monitores de `Performance` desde los escenarios; análisis del cuello de botella (GPU integrada). No hubo optimización ni mediciones de después | @tab:rendimiento-2x3; `docs/rendimiento/` (6 JSON y una captura) | Parcialmente resuelto: falta la optimización con pull request `perf` (D-08) |
| G1-07 | La estimación en puntos se hizo después de construir, sin compromiso previo | D1 | Ninguna: las historias de la fase 10 (HU-61 a HU-64) también se estimaron después | 1.3.7 y 1.5.2 | No resuelto. Causa: la fase 10 se aprobó como lista de sub-fases sin puntos. Plan: estimar en la planeación de cada iteración, con acta en `docs/planeacion/` (D-14) |
| G1-08 | RNF-07 quedó sin prueba sobre la versión entregada | D7 | Ninguna: el build no se ha probado en un PC sin Godot | @tab:trazabilidad, fila RNF-07 | No resuelto. Causa: no hubo un segundo PC disponible para la prueba. Plan: descargar el zip de la release en un PC sin Godot y anotar el resultado (DT-06) |
| G1-09 | El manual técnico no lo siguió una persona ajena al grupo | D8 | Ninguna | 7.2.9 | No resuelto. Causa: no se hizo antes de la entrega. Plan: que una persona externa siga 7.2.1 a 7.2.6 y compare el SHA-256 del zip (D-11) |
| G1-10 | En la sustentación hubo demoras al recorrer la trazabilidad y respuestas con imprecisiones | B2, B3 | La matriz de trazabilidad tiene en cada fila la ruta del script y la función con su línea, y las pruebas con su nombre de archivo, para abrirlas en vivo; los requisitos nuevos (RF-58 a RF-61) siguen el mismo formato | @tab:trazabilidad; @tab:pu | Parcialmente resuelto: la preparación de cada integrante para la defensa no se puede evidenciar en el documento |

Nota. Los criterios son los de la rúbrica del parcial anterior; en el parcial final se evalúan con los criterios
equivalentes de la sección 19 de la guía. La guía pide además atender los errores que se repitieron en el curso:
falta de playtesting externo (G1-05), enlaces privados al repositorio o al video (G1-01 y G1-02) y pull requests
integrados sin revisión (G1-04).

## 8.2 Registro de verificación de afirmaciones

La @tab:verificacion lista las afirmaciones del documento sobre el proceso o el repositorio con su evidencia. La guía
pide que un integrante distinto del autor de cada afirmación abra la evidencia sin sesión iniciada y firme la
verificación. Todas las afirmaciones las redactó Erick Ocampo (con agentes de IA), y las comprobó él mismo el
2026-12-04 con git, con la API de GitHub o abriendo el archivo; **ningún otro integrante las ha verificado**, y así se
declara en la columna «Verificó». Las afirmaciones sin evidencia no se dejan como si existieran: se escriben como
vacíos declarados.

Tabla: Registro de verificación de afirmaciones {#tab:verificacion}

| N.º | Afirmación del documento (sección) | Evidencia (enlace o ruta) | Verificó | Estado |
|---|---|---|---|---|
| 1 | El repositorio es público y abre sin iniciar sesión (1.1.1, 5.3.6) | [https://github.com/KENSHIN11083012/stick-brawl](https://github.com/KENSHIN11083012/stick-brawl); `gh api repos/KENSHIN11083012/stick-brawl` → `"visibility": "public"` | Erick Ocampo (autor); sin verificación de otro integrante | Comprobada por el autor |
| 2 | El tag `v1.0.0` se conserva y apunta a `3e5fa84`, ancestro de `main` (5.3.6) | `git rev-parse v1.0.0^{commit}`; `git merge-base --is-ancestor v1.0.0 main`; release `v1.0.0` en la página de releases | Erick Ocampo (autor) | Comprobada por el autor |
| 3 | Release `v2.0.0` con el zip del build de Windows (5.3.4, H-09) | [https://github.com/KENSHIN11083012/stick-brawl/releases/tag/v2.0.0](https://github.com/KENSHIN11083012/stick-brawl/releases/tag/v2.0.0) | Erick Ocampo (autor) | Comprobada por el autor al publicar la release |
| 4 | El video demo se abre con un enlace público (portada) | [https://drive.google.com/drive/folders/1CuGu0njepjeZ6Ck2Ate70r9dbvsa9eUs?usp=sharing](https://drive.google.com/drive/folders/1CuGu0njepjeZ6Ck2Ate70r9dbvsa9eUs?usp=sharing) | Erick Ocampo (autor) | Comprobada por el autor |
| 5 | Veinte ADR en `docs/adr/`, tres nuevos para la versión 2.0.0 (4.6) | `docs/adr/ADR-001-deteccion-errores-godot.md` a `docs/adr/ADR-020-introduccion-primera-vez.md`; índice en `docs/adr/README.md` | Erick Ocampo (autor) | Comprobada por el autor |
| 6 | Las fuentes de los diagramas están en el repositorio, también la nueva del cambio de nivel (4.3) | `docs/diagramas/*.puml` (`sec_cambio_nivel.puml`, `edt.puml`, `gantt.puml`…); `docs/diagramas/burndown.csv` | Erick Ocampo (autor) | Comprobada por el autor |
| 7 | Las pruebas GUT dieron 2067 de 2067 sobre el código de la versión 2.0.0 (6.2) | `docs/pruebas/reporte_gut_v2.0.0.xml` (`tests="2067" failures="0"`) | Erick Ocampo (autor) | Comprobada por el autor |
| 8 | El último gate completo en verde sobre el código del juego de la versión 2.0.0 es el de `91e964a` (6.2, 6.3) | `git log -1 --format=%B 91e964a` (línea `Gate:`); `git diff --name-only 91e964a a3985e3` (solo `docs/`) | Erick Ocampo (autor) | Comprobada por el autor |
| 9 | El gate del equipo secundario paró en `perf4` el 2026-12-04 (6.2) | `.out\failures\20261204-163539_perf4_s1\` (no versionado); línea `Gate: FAIL en M1 perf4 seed 1 \| import OK \| lint OK \| fmt OK \| gut 2067/2067` | Erick Ocampo (autor) | Comprobada por el autor; los logs no están en el repositorio |
| 10 | Rendimiento: 2 escenarios × 3 mediciones con la sincronización vertical declarada (6.4.1) | `docs/rendimiento/perf4_run1.json` a `perf4_run3.json`, `fx_showcase_run1.json` a `fx_showcase_run3.json`, `fx_showcase_s30.png` | Erick Ocampo (autor) | Comprobada por el autor |
| 11 | No hubo optimización ni pull request `perf` (6.4.1, D-08) | — (vacío declarado) | — | Vacío declarado |
| 12 | Los 14 pull requests de I4 se integraron sin revisión y no hubo pull requests después de `v1.0.0` (5.3.6, G1-04) | `gh pr list --state all --json number,reviews` | Erick Ocampo (autor) | Comprobada por el autor |
| 13 | `main` no tiene regla de protección (5.3.6, D-15) | `gh api repos/KENSHIN11083012/stick-brawl/branches/main/protection` → «Branch not protected» | Erick Ocampo (autor) | Comprobada por el autor |
| 14 | Después de `v1.0.0`, los commits de Erick siguen Conventional Commits y hay tres commits de otro integrante (Daniel Arteaga: `7956742`, `a329887`, `de9ed92`), que no la siguen (5.3.6, 7.4.3) | `git log v1.0.0..main --format='%an %s'` | Erick Ocampo (autor) | Comprobada por el autor |
| 15 | Licencias de los recursos de terceros en el repositorio, en el zip y en la pantalla de créditos (2.7.5) | `licenses/` (`OFL-Anton.txt`, `OFL-Barlow.txt`, `Kenney-Input-Prompts.txt`); `CREDITS.md`; `src/ui/credits_screen.gd` | Erick Ocampo (autor) | Comprobada por el autor |
| 16 | El PDF de cada versión del documento está en `docs/` con su commit (control de cambios) | `docs/Parcial_SuperStickBrawl.pdf` (versión 1.0, `3e5fa84`); `docs/ParcialFinal_Grupo1_SuperStickBrawl.pdf` (versión 2.0) | Erick Ocampo (autor) | Comprobada por el autor |
| 17 | El docente aceptó Godot 4.7.2 y el ragdoll sin `CharacterBody2D` (1.1.7, D-01) | Aceptación comunicada por el docente al grupo; no hay un documento en el repositorio | — | Sin evidencia en el repositorio; la puede confirmar el propio docente |
| 18 | Hubo partidas informales con jugadores externos (6.5) | — (no se registraron) | — | Vacío declarado: no se presenta como ronda de playtesting |
| 19 | Actas de planeación de las iteraciones del parcial final (1.3.7) | — (no existen) | — | Vacío declarado (D-14) |
| 20 | Validación externa del manual técnico (7.2.9) | — (no se hizo) | — | Vacío declarado (D-11) |
| 21 | Captura de la regla de protección de `main` (5.3.6) | — (no hay regla) | — | Vacío declarado (D-15) |

Nota. La columna «Verificó» se deja con el nombre del autor porque nadie más hizo la comprobación; la guía pide la firma
de otro integrante, y eso no se cumple. Las evidencias que son comandos se pueden repetir sobre un clon del
repositorio público (Anexo H de la guía).
