# Anexo F. Lista de chequeo de entrega

La @tab:d9-chequeo es la Tabla 40 de la guía del parcial final, diligenciada sobre la versión 2.0.0 (tag `v2.0.0`) y
la versión 2.0 de este documento. La lista de la versión 1.0 (Tabla 34 del parcial anterior) se conserva en el PDF de
esa versión (`docs/Parcial_SuperStickBrawl.pdf`).

Tabla: Lista de chequeo de entrega del parcial final {#tab:d9-chequeo}

| N.º | Verificación | Cumple | Evidencia |
|---|---|---|---|
| 1 | Los enlaces al repositorio, la release, el build, el video y el tablero abren en una ventana privada, sin iniciar sesión, y los verificó un integrante distinto del que los publicó | Parcial | El repositorio es público (API de GitHub, 2026-12-04), la release `v2.0.0` y el video tienen enlace público (registro de verificación, filas 1, 3 y 4). No hay tablero en una herramienta pública (D-16). Los comprobó el autor, no otro integrante |
| 2 | Un clon nuevo del repositorio abre en Godot 4.5 y se ejecuta con F5 sin errores; `.godot/` no está en el repositorio | Parcial | Abre en Godot 4.7.2, no en 4.5: desviación D-01, aceptada por el docente (ADR-011). `.godot/` está en `.gitignore` (5.3.5) |
| 3 | Los tags v1.0.0, v1.1.0, v1.2.0 y v2.0.0 están publicados en el remoto; la release v2.0.0 tiene el build adjunto y apunta a un commit anterior a la hora límite | Parcial | `v1.0.0` y `v2.0.0` publicados, `v2.0.0` con el zip. No hay `v1.1.0` ni `v1.2.0` (D-12) |
| 4 | El build exportado se ejecuta en un equipo sin Godot y tiene los tres niveles con los elementos de las Tablas 3 y 4 | Parcial | El build tiene 60 niveles con los elementos de la Tabla 3 (con la física sin `CharacterBody2D`, D-01) y parte de la Tabla 4 (sin campaña, `Continuar` ni puntuaciones: D-03 a D-06). No se ha probado en un equipo sin Godot (G1-08) |
| 5 | El juego guarda y recupera el progreso, los volúmenes y las puntuaciones al cerrarlo y volver a abrirlo, e inicia sin errores si se borra el archivo de guardado | Parcial | Guarda y recupera los volúmenes, los demás ajustes y el progreso narrativo en `user://settings.cfg`, y arranca con los valores por defecto si el archivo falta o está dañado (RNF-16, PU-72). No hay progreso de niveles ni puntuaciones (D-05, D-06). El archivo se llama `settings.cfg`, no `partida.cfg` |
| 6 | La historia se ve al iniciar una partida nueva, aunque el juego ya se haya abierto antes, y el video la muestra | Parcial | La introducción completa sale solo la primera vez; después la historia está en el mural de la sala, la ceremonia y los fondos (D-02, ADR-020). El video muestra la introducción y el final oculto |
| 7 | El PDF tiene portada completa, control de cambios, tabla de contenido, listas de tablas y figuras, los ocho capítulos y referencias en APA 7, sin «[PENDIENTE]» ni campos rotos | Sí | Portada con versión 2.0 y enlaces, control de cambios (@tab:control-cambios), índices generados por Word, capítulos 1 a 8, referencias y anexos A a F |
| 8 | Se cumplen los mínimos de la Tabla 5 para el tamaño del grupo; el grupo de 3 indica qué ítems bonificables entrega | Parcial | Se cumplen: 61 RF, 16 RNF, 22 RN, 64 HU, 12 CU, C4 de 3 niveles, 5 secuencias, 5 máquinas de estados, 20 ADR (3 nuevos), 112 pruebas citadas de 2067, 67 casos, 2 escenarios × 3, 20 lecciones y todos los hallazgos respondidos. No se cumplen: 9 PR revisados, 3 tags nuevos, 3 PR y 3 revisiones por integrante, 1 ronda de playtesting con 5 externos, 4 iteraciones (1.9). No se entrega ningún ítem bonificable (1.8) |
| 9 | Las estimaciones de cada iteración tienen fecha anterior a los commits que las implementan | No | Estimación retrospectiva (1.5, D-14; G1-07) |
| 10 | Cada integrante tiene commits, al menos tres pull requests propios y al menos tres revisiones de pull requests de otros; ningún pull request se fusionó sin revisión | No | Erick Ocampo es autor de todos los commits salvo tres de Daniel Arteaga (`7956742`, `a329887`, `de9ed92`); Andres Rodriguez no tiene ninguno; ningún pull request después de `v1.0.0`; los 14 de I4, sin revisión (@tab:contribuciones; D-13) |
| 11 | Todos los commits de `main` y todos los títulos de pull request siguen Conventional Commits; `main` está protegida y hay captura de la regla | Parcial | Los commits de Erick y los títulos de los 14 pull requests siguen la convención; los tres de Daniel Arteaga no (5.3.3, 5.3.6). `main` no está protegida (D-15) |
| 12 | Los ADR y las fuentes de los diagramas citados en el documento están en `docs/` | Sí | `docs/adr/` (ADR-001 a ADR-020) y `docs/diagramas/*.puml` |
| 13 | Las pruebas unitarias se ejecutan por línea de comandos y el reporte de la versión v2.0.0 está en `docs/` | Sí | `tools\run_tests.ps1`; `docs/pruebas/reporte_gut_v2.0.0.xml` (2067 de 2067) |
| 14 | El informe de rendimiento tiene dos escenarios con tres mediciones antes y después de la optimización, con el estado de V-Sync declarado | Parcial | Dos escenarios con tres mediciones y la sincronización vertical declarada (@tab:rendimiento-2x3). No hay optimización ni mediciones de después (D-08) |
| 15 | Cada ronda de playtesting tuvo cinco testers externos, con protocolo, SUS y hallazgos enlazados a pull requests; la evidencia está en `docs/playtesting/` | No | Solo partidas informales sin registro (6.5; D-10). No existe `docs/playtesting/` |
| 16 | La matriz de trazabilidad cubre todos los requisitos de la versión 2.0.0 en el mismo orden de las tablas de requisitos | Sí | Anexo E: 77 filas (RF-01 a RF-61 y RNF-01 a RNF-16), en el orden de @tab:rf y @tab:rnf (@tab:cobertura) |
| 17 | Todos los recursos de terceros tienen licencia confirmada y están en la tabla de licencias, en el README y en la pantalla de créditos | Sí | @tab:licencias, `CREDITS.md`, `README.md` y la pantalla `CREDITOS`; ninguna licencia por confirmar |
| 18 | El manual técnico fue seguido por una persona ajena al grupo, que obtuvo el build | No | No se hizo (7.2.9; D-11) |
| 19 | Cada hallazgo del Anexo A tiene respuesta en el capítulo 8, y cada afirmación del registro de verificación tiene evidencia abierta por otro integrante | Parcial | Los diez hallazgos tienen respuesta (@tab:retroalimentacion). El registro de verificación lo comprobó el autor, no otro integrante (@tab:verificacion) |
| 20 | Cada integrante puede explicar cualquier parte del código y del documento | — | Se comprueba en la sustentación |

Nota. "Parcial" = cumple una parte y la columna de evidencia dice cuál. La guía pide que la lista se firme; las firmas
de los integrantes van en la copia impresa o en la entrega de la plataforma.

Firmas de los integrantes:

Erick Ocampo: ______________________

Daniel Arteaga: ______________________

Andres Rodriguez: ______________________
