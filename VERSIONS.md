# Versiones fijadas

No actualizar nada de esta tabla a mitad de una fase. `.tools\` no se versiona: se reconstruye con estas URL.

| Herramienta | Versión | Origen | Destino | SHA-256 |
|---|---|---|---|---|
| Godot (estándar, win64) | 4.7.2-stable (`4.7.2.stable.official.ed1daf0bf`) | https://github.com/godotengine/godot-builds/releases/download/4.7.2-stable/Godot_v4.7.2-stable_win64.exe.zip | `.tools\godot\Godot_v4.7.2-stable_win64.exe` | `AB1824F85BFD8E0E4128182C000C4003A3E042245B2967848D089B2A04B22424` |
| Godot, exe de consola | 4.7.2-stable | mismo zip | `.tools\godot\Godot_v4.7.2-stable_win64_console.exe` | `C8F0A6BC45A19B33541501E57F6F7CD972AB18453743266339D495CBBE846643` |
| GUT | 9.7.1 (tag `v9.7.1`) | https://github.com/bitwes/Gut/archive/refs/tags/v9.7.1.zip (solo `Gut-9.7.1/addons/gut/`) | `addons\gut\` (versionado) | zip: `14969AA46ADC84AA08CDD21B9F6D1A64ADDD92AE60B36F02D0521ED305AA4086` |
| GDScript-formatter | 0.27.0 | https://github.com/GDQuest/GDScript-formatter/releases/download/0.27.0/gdscript-formatter-0.27.0-windows-x86_64.exe.zip | `.tools\gdscript-formatter\gdscript-formatter.exe` (renombrado) | zip: `5DA94D9AE2D000B81EE8DE23F8E693EB15C0718FE72D4984174C7F153B5B4289`; exe: `5B579AD9161628387E9815BB4B10DBF5FF1B96FEC7ECB30748317190CBE23A73` |
| Rapier 2D (motor de físicas, ADR-002) | 0.36.0 | https://github.com/appsinacup/godot-rapier-physics/releases/download/v0.36.0/godot-rapier-2d-single.zip (55,781,083 bytes) | `addons\godot-rapier2d\` (versionado; de `bin\` solo `libgodot_rapier.windows.x86_64-pc-windows-msvc.dll`) | zip: `6C2C8EA8AC036AD9698CA511AB0117C873524D08D9F34E25C1873B71ACCF542A` |
| Plantillas de exportación de Godot (solo Windows se usa) | 4.7.2-stable | https://github.com/godotengine/godot-builds/releases/download/4.7.2-stable/Godot_v4.7.2-stable_export_templates.tpz (1 281 349 702 bytes; descarga aprobada por Erick el 2026-10-15) | `%APPDATA%\Godot\export_templates\4.7.2.stable\` (fuera del repo) | tpz: `F298490B8D44D934BE425A5A65A51BF15F422428B229A06A6E11D9FFEA248011` (SHA-512 comprobado contra `SHA512-SUMS.txt` de la release oficial) |
| EOSG (Epic Online Services para Godot, ADR-008) | 2.3.1 (15-sep-2026; EOS SDK 1.19.1.2) | https://github.com/3ddelano/epic-online-services-godot/releases/download/2.3.1/epic-online-services-godot-windows-56238973e2cd7ac9ac99ca14f88934465f0a8997.zip (12 596 288 bytes; descarga aprobada por Erick el 2026-10-18) | `addons\epic-online-services-godot\` (versionado; solo `eosg.gdextension`, `bin\windows\` sin el `.pdb`, `LICENSE.md` y `README.md`: ver ADR-008) | zip: `929D1FCB24C9F10834408F5C9FB80D76A6C942B2DEADFF553FF3F0FF57A30EE1` |
| butler (subir builds a itch.io, ADR-009; no va en la build) | 15.32.0 (`v15.32.0, built on Oct  5 2026`, ref `336f9541`) | https://broth.itch.zone/butler/windows-amd64/15.32.0/archive/default (`butler-windows-amd64.zip`, 10 857 018 bytes; descarga aprobada por Erick el 2026-10-19; `butler.exe` firmado por itch corp.) | `.tools\butler\` (fuera del repo: `butler.exe`, `7z.dll`, `c7zip.dll`) | zip: `5902C488B86BB3518CA00BF4E706D7687F229E3F0F28653CD943348EA9EC8878`; exe: `C3358DECBF3AC585833CE12B464C084D7049D51928FB57087A22A6FD2911BC98` |
| PlantUML (diagramas del documento del parcial; no va en la build) | 1.2025.4 | https://github.com/plantuml/plantuml/releases/download/v1.2025.4/plantuml-1.2025.4.jar (22 592 450 bytes; descarga aprobada por Erick el 2026-10-23; corre con Java 8) | `.tools\plantuml\plantuml-1.2025.4.jar` (fuera del repo) | jar: `26518E14A3A04100CD76C0D96CAB2D1171F36152215EDD9790A28D20268200C1` |
| GitHub CLI `gh` (crear releases; no va en la build) | 2.102.0 (30-sep-2026) | https://github.com/cli/cli/releases/download/v2.102.0/gh_2.102.0_windows_amd64.zip (15 512 013 bytes; descarga aprobada por Erick el 2026-10-23) | `.tools\gh\bin\gh.exe` (fuera del repo) | zip: `AE64E556ECC240B200F7EBA60D550E4BB60D78E860E69DD88C449405B86067F4` (coincide con `gh_2.102.0_checksums.txt` de la release) |

El zip de GUT es un "archive" de GitHub y sus bytes pueden cambiar: la referencia firme es el tag y `version="9.7.1"`
en `addons\gut\plugin.cfg`.

## Decisiones de versionado

- Sin Git LFS en v1 (arte por código, binarios pequeños). Revisar antes de la Fase 10.
- Repo solo local hasta que Erick pida un remoto.
