# Anexo F. Lista de chequeo de entrega

La @tab:d9-chequeo es la Tabla 34 de la guía, diligenciada con el estado del 2026-10-23. Se vuelve a revisar el día de
la entrega, sobre el commit y el tag que se entregan [PENDIENTE: revisión final antes de la hora límite].

Tabla: Lista de chequeo de entrega {#tab:d9-chequeo}

| N.º | Verificación | Cumple | Evidencia o lo que falta |
|---|---|---|---|
| 1 | El enlace al repositorio abre en una ventana privada del navegador, sin iniciar sesión | **No** | El repositorio `KENSHIN11083012/stick-brawl` es privado (`gh repo view`, 2026-10-23). [PENDIENTE: hacerlo público antes de la entrega; sin esto el parcial no se califica, guía §16.1] |
| 2 | Un clon nuevo del repositorio abre en Godot 4.5 y se ejecuta con F5 sin errores en el panel Debugger; `.godot/` no está en el repositorio | Parcial | `.godot/` está en `.gitignore` y no hay ningún archivo suyo en git. El proyecto usa Godot 4.7.2 y no abre en 4.5 (ADR-011, riesgo R-01). [PENDIENTE: aprobación escrita del docente; abrir un clon nuevo con F5 y revisar el Debugger] |
| 3 | La release v1.0.0 existe, tiene el build adjunto y apunta a un commit anterior a la hora límite | No | Existe la release intermedia `v0.2.0` con el zip. [PENDIENTE: tag y release `v1.0.0`] |
| 4 | El build exportado se ejecuta en un equipo sin Godot y contiene el nivel completo con los cinco elementos de la Tabla 3 | Parcial | El build 0.2.0 se probó a mano en dos PCs (H-03). Faltan la pausa y el reinicio (P1) y el `CharacterBody2D` está pendiente de aprobación (ADR-010). [PENDIENTE: CP-39 y CP-58 sobre v1.0.0] |
| 5 | El video demo está publicado y su enlace funciona | No | [PENDIENTE: video de 3 a 5 minutos en el nivel 160] |
| 6 | El PDF tiene portada completa, tabla de contenido, listas de tablas y figuras, los siete capítulos y referencias en APA 7 | Parcial | Están los siete capítulos, los preliminares, las referencias (61 entradas, todas citadas) y los anexos A a F; Word genera los índices. Faltan datos de la portada (número de grupo, enlaces a la release y al video) y el PDF final con su nombre |
| 7 | Se cumplen los mínimos de la Tabla 4 para el tamaño del grupo; el grupo de 3 indica qué ítems opcionales entrega | Parcial | Se cumplen los mínimos de cantidad (50 RF, 16 RNF, 20 RN, 50 HU, 11 CU, 15 riesgos, 4 iteraciones, 8 hitos, 92 PU, 62 CP, 12 lecciones). Faltan los 8 PR revisados, el tag v1.0.0 y los 5 testers. Ítems opcionales que entrega el grupo: C4 nivel 3 (@fig:c4-componentes), ADR (`docs/adr/`, 13), métricas de velocidad y burndown (7.4). El informe de rendimiento (6.4) está incompleto sin la medición de FPS |
| 8 | Todo RF y RNF tiene ID, prioridad, criterio de aceptación y origen; los RNF son medibles | Sí | Capítulo 3 (@tab:rf y @tab:rnf) |
| 9 | Los diagramas UML, de arquitectura y de escenas corresponden al código entregado, con los mismos nombres | Sí | Capítulo 4: 341 rutas y 935 nombres comprobados contra el código el 2026-10-23, sin problemas. [PENDIENTE: actualizar los diagramas de estados y de flujo con P1 y P2] |
| 10 | Las pruebas unitarias se ejecutan por línea de comandos y el reporte de la versión v1.0.0 está en `docs/` | Parcial | `tools\run_tests.ps1` (6.2). [PENDIENTE: reporte XML y captura de v1.0.0 en `docs/`] |
| 11 | Todos los casos funcionales tienen resultado y los fallidos tienen defecto asociado | No | 53 de 62 con resultado; ninguno fallido. [PENDIENTE: los 9 casos manuales] |
| 12 | La matriz de trazabilidad cubre todos los requisitos y toda funcionalidad observable del build | Sí | Anexo E: 66 de 66 requisitos con prueba; 60 con resultado aprobado (@tab:cobertura) |
| 13 | Lo planeado y no construido está en «Fuera de alcance» o en «Trabajo futuro», no en los requisitos | Parcial | Capítulo 1.1.6 y 7.5.5. RF-06, RF-07 y RF-11 (P1 y P2) figuran como requisitos Must pendientes: si no se construyen, hay que pasarlos a «Fuera de alcance» y quitarlos de la matriz |
| 14 | Todos los commits de `main` entraron por pull requests revisados por otro integrante y siguen Conventional Commits | No | Los commits siguen Conventional Commits (capítulo 5.3.3), pero los 149 de `main` entraron sin pull request (riesgo R-04). [PENDIENTE: PR revisados en I4] |
| 15 | Todos los recursos de terceros están en la tabla de licencias, en el README y en la pantalla de créditos | Parcial | Tabla de licencias del capítulo 2.7 y `README.md`. [PENDIENTE: pantalla de créditos (P2)] |
| 16 | El manual técnico fue seguido por una persona ajena al grupo, que obtuvo el build | No | [PENDIENTE: prueba del manual técnico de 7.2 en un PC limpio] |
| 17 | Cada integrante puede explicar cualquier parte del código y del documento | No comprobado | [PENDIENTE: preparación de la sustentación] |

Nota. "Parcial" = cumple una parte y la columna de evidencia dice lo que falta.
