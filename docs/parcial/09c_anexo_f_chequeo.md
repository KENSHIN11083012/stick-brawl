# Anexo F. Lista de chequeo de entrega

La @tab:d9-chequeo es la Tabla 34 de la guía, diligenciada sobre la versión 1.0.0 (tag `v1.0.0`) y este documento.

Tabla: Lista de chequeo de entrega {#tab:d9-chequeo}

| N.º | Verificación | Cumple | Evidencia |
|---|---|---|---|
| 1 | El enlace al repositorio abre en una ventana privada del navegador, sin iniciar sesión | No | El repositorio [KENSHIN11083012/stick-brawl](https://github.com/KENSHIN11083012/stick-brawl) figuraba como privado al revisar esta lista (`gh repo view`, 2026-10-26) |
| 2 | Un clon nuevo del repositorio abre en Godot 4.5 y se ejecuta con F5 sin errores en el panel Debugger; `.godot/` no está en el repositorio | Parcial | El proyecto usa Godot 4.7.2 y no abre en 4.5, porque Rapier 2D 0.36.0 exige Godot 4.7 (ADR-011, riesgo R-01). Con Godot 4.7.2, el gate de la versión importa el proyecto y corre todas sus pruebas sin líneas de error (6.2). `.godot/` está en `.gitignore` y ningún archivo suyo está en git |
| 3 | La release v1.0.0 existe y tiene el build adjunto | Sí | [Release v1.0.0](https://github.com/KENSHIN11083012/stick-brawl/releases/tag/v1.0.0) con `super-stick-brawl-win64.zip` (51,3 MB, SHA-256 `2d8fba6cf818b2cb64e27ad8dbb85c8f984a0b9777a48ce6949b993b1ceb7c66`); el mismo build se descarga en [itch.io](https://kenshin1108.itch.io/super-stick-brawl) |
| 4 | El build exportado se ejecuta en un equipo sin Godot y contiene el nivel completo con los cinco elementos de la Tabla 3 | Parcial | El build 1.0.0 contiene el nivel completo (mapa 160) con la historia, los movimientos especiales, la física, la dinámica (con pausa y reinicio) y la música y el sonido, que muestra el video demo. La primera build arrancó en dos PCs sin Godot (H-03); la prueba del build 1.0.0 en otro PC es trabajo futuro (capítulo 7) |
| 5 | El video demo está publicado y su enlace funciona | Sí | Tráiler de 3:19 en [Google Drive](https://drive.google.com/drive/folders/1CuGu0njepjeZ6Ck2Ate70r9dbvsa9eUs?usp=sharing); cubre los cinco elementos de la Tabla 3 de la guía |
| 6 | El PDF tiene portada completa, tabla de contenido, listas de tablas y figuras, los siete capítulos y referencias en APA 7 | Sí | Portada, preliminares, los siete capítulos, las referencias en APA 7 y los anexos A a F; Word genera la tabla de contenido y las listas de tablas y figuras |
| 7 | Se cumplen los mínimos de la Tabla 4 para el tamaño del grupo; el grupo de 3 indica qué ítems opcionales entrega | Parcial | Se cumplen los mínimos de cantidad de requisitos, historias, casos de uso, riesgos, iteraciones, hitos, pruebas unitarias (108 citadas, 2042 en el gate) y casos funcionales (63). No se cumplen los pull requests revisados por otro integrante (fila 14) ni las sesiones con testers externos (6.5). Ítems opcionales que entrega el grupo: C4 nivel 3 (@fig:c4-componentes), ADR (17, @tab:adr) y métricas de velocidad y burndown (capítulo 7). El informe de rendimiento (6.4) no incluye mediciones con el panel Debugger |
| 8 | Todo RF y RNF tiene ID, prioridad, criterio de aceptación y origen; los RNF son medibles | Sí | Capítulo 3 (@tab:rf y @tab:rnf) |
| 9 | Los diagramas UML, de arquitectura y de escenas corresponden al código entregado, con los mismos nombres | Sí | Los 40 diagramas de `docs/diagramas/` se comprobaron contra el código de la versión 1.0.0: pausa, `Reiniciar ronda`, créditos, fases y ataque nuevo de los guardianes, 11 `Hurtbox`, agacharse y partidas encadenadas |
| 10 | Las pruebas unitarias se ejecutan por línea de comandos y el reporte de la versión v1.0.0 está en `docs/` | Parcial | Se ejecutan con `tools\run_tests.ps1` (6.2), que deja el reporte JUnit en `.out\gut.xml`; esa carpeta no se versiona. El resultado de la versión está en la línea `Gate:` (6.2) |
| 11 | Todos los casos funcionales tienen resultado y los fallidos tienen defecto asociado | Sí | Los 63 casos pasan en la versión 1.0.0; ninguno falla (Anexo D) |
| 12 | La matriz de trazabilidad cubre todos los requisitos y toda funcionalidad observable del build | Sí | Anexo E: una fila por cada uno de los 73 requisitos; 70 con una prueba automática aprobada en la versión 1.0.0 (@tab:cobertura) |
| 13 | Lo planeado y no construido está en «Fuera de alcance» o en «Trabajo futuro», no en los requisitos | Sí | El arte definitivo (fase 10 del plan) y la prueba del build de itch.io en otro PC (fase 11) están en el trabajo futuro (capítulo 7) |
| 14 | Todos los commits de `main` entraron por pull requests revisados por otro integrante y siguen Conventional Commits | No | Los commits siguen Conventional Commits (capítulo 5). Las sub-fases del parcial entraron por 14 pull requests (#1 a #14), integrados el 2026-10-26 sin revisión de otro integrante; los commits anteriores entraron sin pull request (riesgo R-04) |
| 15 | Todos los recursos de terceros están en la tabla de licencias, en el README y en la pantalla de créditos | Sí | Tabla de licencias del capítulo 2, `README.md`, `CREDITS.md` y la pantalla `Creditos` (`CreditsScreen`, sub-fase P2); la licencia de Godot viaja en el zip (`licenses/godot-LICENSE.txt`) |
| 16 | El manual técnico fue seguido por una persona ajena al grupo, que obtuvo el build | No | No hubo una prueba del manual técnico con una persona ajena al grupo |
| 17 | Cada integrante puede explicar cualquier parte del código y del documento | — | Se comprueba en la sustentación |

Nota. "Parcial" = cumple una parte y la columna de evidencia dice cuál. La entrega del PDF en la plataforma la hace el
equipo.
