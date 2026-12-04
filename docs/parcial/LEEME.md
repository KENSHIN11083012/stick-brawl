# Documento del parcial: cómo se escribe y cómo se arma

Fuente del PDF del parcial final, `ParcialFinal_Grupo1_SuperStickBrawl.pdf` (versión 2.0; la 1.0 es `Parcial_SuperStickBrawl.pdf`). Cada capítulo de la guía del docente es un archivo Markdown de
esta carpeta; `tools/build_docs.ps1` los convierte en un `.docx` (Word actualiza la tabla de contenido y las listas
de tablas y figuras) y lo exporta a PDF en `docs/`.

```
powershell -NoProfile -ExecutionPolicy Bypass -File tools\build_docs.ps1 -Name ParcialFinal_Grupo1_SuperStickBrawl
```

## Archivos y orden

| Archivo | Contenido |
|---|---|
| `portada.md` | Datos de la portada, una línea `clave: valor` (`integrante:` se repite) |
| `00_preliminares.md` | Glosario de términos y siglas (la tabla de contenido y las listas las pone el script) |
| `01_inicio_planeacion.md` | Capítulo 1. Inicio y planeación |
| `02_gdd.md`, `02b_gdd.md` | Capítulo 2. Diseño del juego (GDD) |
| `03_requisitos.md`, `03b_requisitos.md` | Capítulo 3. Requisitos |
| `04_analisis_diseno.md`, `04b_analisis_diseno.md` | Capítulo 4. Análisis y diseño |
| `05_construccion.md` | Capítulo 5. Construcción |
| `06_calidad_pruebas.md` | Capítulo 6. Calidad y pruebas |
| `07_despliegue_cierre.md` | Capítulo 7. Despliegue y cierre |
| `08_retroalimentacion.md` | Capítulo 8. Respuesta a la retroalimentación y registro de verificación (versión 2.0) |
| `control_cambios.md` | Control de cambios del documento; el conversor lo pone después de la portada y antes de los índices |
| `09_referencias.md` | Referencias (APA 7) |
| `09a_anexo_a_historias.md`, `09b_anexo_c_pruebas.md`, `09c_anexo_f_chequeo.md` | Anexos A a F |

Diagramas: fuente PlantUML en `docs/diagramas/<nombre>.puml`; el script genera `<nombre>.png` al lado.
ADR: `docs/adr/ADR-0NN-<slug>.md` (formato de Nygard).

## Markdown que entiende el conversor

- Títulos: `#` capítulo (empieza página), `##`, `###`, `####`. Los números se escriben a mano:
  `# 3. Requisitos`, `## 3.2 Requisitos funcionales`, `### 3.2.1 ...`. El glosario y las referencias no llevan número.
- Párrafos separados por una línea en blanco. `**negrita**`, `*cursiva*` (con asteriscos; el guion bajo no es
  cursiva, para no romper `snake_case`), `` `codigo` ``, `[texto](https://...)`.
- `[PENDIENTE: ...]` y `[DESCONOCIDO: ...]` salen resaltados en amarillo: datos que debe completar el equipo.
- Listas: `- elemento`, `  - segundo nivel`, `1. numerada`.
- Tabla (APA 7: número en negrita y título en cursiva encima). La línea del título va justo antes de la tabla:

  ```
  Tabla: Registro de interesados {#tab:interesados}

  | Interesado | Rol | Influencia |
  |---|---|---|
  | Docente | Cliente y patrocinador | A |
  ```

  Dentro de una celda: `<br>` = salto de línea, `\|` = barra literal.
- Figura: `![Diagrama de contexto (C4, nivel 1)](../diagramas/c4_contexto.png){#fig:c4-contexto}` en su propia línea.
- Nota de tabla o figura: un párrafo que empieza por `Nota.` justo después.
- Referencias cruzadas: `@tab:interesados` se convierte en "Tabla 7"; `@fig:c4-contexto` en "Figura 3".
  Las etiquetas son únicas en todo el documento.
- Código: bloque con tres comillas invertidas y el lenguaje (`gdscript`, `ini`, `powershell`).
- `\newpage` en su propia línea fuerza un salto de página.
- Comentarios `<!-- ... -->` no salen en el documento.

## Reglas de contenido

- El documento describe el juego entregado: cada nombre de escena, nodo, script, función, señal, acción del Input
  Map y propiedad se escribe igual que en el repositorio, y existe.
- Nada inventado: cada dato se comprueba en el repositorio (código, git, `docs/STATUS.md`, `docs/DECISIONS.md`).
- Citas en el texto y referencias en APA 7, en español.
