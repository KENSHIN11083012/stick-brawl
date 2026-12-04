# Super Stick Brawl

Juego de lucha de plataformas 2D para 2 a 4 jugadores, con muñecos de palo con física (ragdoll), daño en %, vidas,
armas que caen del cielo y una habilidad por color. Se juega en el mismo PC (dos teclados y mandos), en la red local o
por internet con un código de sala.

Proyecto de Diseño Multimedia y Videojuegos (Ingeniería de Software, semestre IX, Fundación de Estudios Superiores
Comfanorte, FESC). Docente: Yeison Sanabria Ascanio. Versión 1.0.0 en el parcial anterior y versión 2.0.0 en el parcial
final.

## Grupo

Grupo 1, de 3 integrantes:

| Integrante | Rol |
|---|---|
| Erick Ocampo | Líder técnico y desarrollo |
| Daniel Arteaga | Calidad y pruebas |
| Andres Rodriguez | Diseño y documentación |

## Enlaces

- Release v2.0.0 (parcial final) con el build de Windows: https://github.com/KENSHIN11083012/stick-brawl/releases/tag/v2.0.0
- Release v1.0.0 (parcial anterior): https://github.com/KENSHIN11083012/stick-brawl/releases/tag/v1.0.0
- Descarga en itch.io: https://kenshin1108.itch.io/super-stick-brawl
- Video demo: https://drive.google.com/drive/folders/1CuGu0njepjeZ6Ck2Ate70r9dbvsa9eUs?usp=sharing
- Tablero: no hay tablero en una herramienta pública; el flujo de trabajo está en `docs/STATUS.md`
- Documento del parcial final (versión 2.0): `docs/ParcialFinal_Grupo1_SuperStickBrawl.pdf`
- Documento del parcial anterior (versión 1.0): `docs/Parcial_SuperStickBrawl.pdf`

## Versiones

| Elemento | Versión |
|---|---|
| Godot Engine | 4.7.2-stable (no abre en 4.5: ver `docs/adr/ADR-011-godot-4-7-2.md`) |
| Plantillas de exportación | 4.7.2-stable |
| Motor de física 2D | Godot Rapier Physics 2D 0.36.0 (`addons/godot-rapier2d/`) |
| Pruebas | GUT 9.7.1 (`addons/gut/`) |
| Juego | ver `config/version` en `project.godot` y `CHANGELOG.md` |

Versiones, orígenes y SHA-256 de todo lo que hay que descargar: `VERSIONS.md`.

## Abrir y ejecutar

1. Clonar el repositorio.
2. Descargar Godot 4.7.2-stable para Windows de 64 bits y dejar sus dos ejecutables, sin renombrar, en
   `.tools\godot\` (`Godot_v4.7.2-stable_win64.exe` y `Godot_v4.7.2-stable_win64_console.exe`).
3. Abrir el editor, `Import` en el Project Manager y elegir `project.godot`. F5 ejecuta el juego.

Sin el editor: `play.cmd` abre el juego en la sala de entrada; `host.cmd` y `join.cmd` abren un anfitrión y un cliente
en el mismo PC. La partida por internet necesita `data/eos/credentials.cfg` (plantilla en
`data/eos/credentials.example.cfg`); sin ese archivo todo lo demás funciona.

El manual técnico completo (plantillas, complementos, exportación y publicación) está en el capítulo 7.2 del documento
(`docs/parcial/07_despliegue_cierre.md`).

## Ejecutar las pruebas

Los scripts de `tools\` se lanzan así (la política de ejecución de Windows bloquea los `.ps1` sueltos):

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools\run_tests.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File tools\gate.ps1
```

- `run_tests.ps1`: las pruebas unitarias de `tests/unit/` con GUT; deja el reporte JUnit en `.out\gut.xml`. El de la
  versión 2.0.0 está en `docs/pruebas/reporte_gut_v2.0.0.xml`.
- `gate.ps1`: import, lint, formato, pruebas unitarias, escenarios (M1) y pares de red en 127.0.0.1 (M2). Ningún commit
  entra sin el gate en verde.

## Estructura

| Carpeta | Contenido |
|---|---|
| `src/` | Escenas y scripts del juego, por funcionalidad (`game`, `stickman`, `combat`, `net`, `ui`, `levels`…) |
| `data/` | Recursos de datos `.tres`: ataques, armas, habilidades, mapas |
| `tests/unit/` | Pruebas unitarias GUT |
| `addons/` | Rapier 2D, EOSG y GUT |
| `tools/` | Scripts de import, pruebas, gate, exportación y publicación |
| `assets/` | Fuentes Anton y Barlow (`assets/fonts/`) e iconos de Kenney (`assets/ui/`), con sus licencias en `licenses/` |
| `docs/` | Documento del parcial (`docs/parcial/`), diagramas (`docs/diagramas/`), ADR (`docs/adr/`), mediciones de rendimiento (`docs/rendimiento/`) y reporte de pruebas (`docs/pruebas/`) |

## Créditos

- Godot Engine 4.7.2 (MIT), de Juan Linietsky, Ariel Manzur y los colaboradores de Godot.
- Godot Rapier Physics 2D 0.36.0 (MIT), de appsinacup y colaboradores, sobre Rapier de Dimforge (Apache 2.0).
- EOSG 2.3.1 (MIT), de Delano Lourenco, con el EOS SDK 1.19.1.2 de Epic Games (licencia del EOS SDK) y
  `xaudio2_9redist.dll` de Microsoft.
- GUT 9.7.1 (MIT), de Butch Wesley (solo desarrollo; no va en el build).
- Fuentes Anton 2.116 (© 2020 The Anton Project Authors) y Barlow SemiBold 1.408 (© 2017 The Barlow Project
  Authors), SIL OFL 1.1; y la fuente por defecto de Godot, Open Sans (SIL OFL 1.1).
- Iconos de teclas y mando: Input Prompts 1.5A de Kenney (www.kenney.nl), CC0 1.0.
- El resto del arte, la música y los efectos de sonido los genera el juego por código.
- Desarrollo asistido por agentes de IA (Claude, de Anthropic); ver el capítulo 2.7.6 del documento.

Detalle de licencias: `CREDITS.md`.

^^
