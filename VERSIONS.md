# Versiones fijadas

No actualizar nada de esta tabla a mitad de una fase. `.tools\` no se versiona: se reconstruye con estas URL.

| Herramienta | Versión | Origen | Destino | SHA-256 |
|---|---|---|---|---|
| Godot (estándar, win64) | 4.7.2-stable (`4.7.2.stable.official.ed1daf0bf`) | https://github.com/godotengine/godot-builds/releases/download/4.7.2-stable/Godot_v4.7.2-stable_win64.exe.zip | `.tools\godot\Godot_v4.7.2-stable_win64.exe` | `AB1824F85BFD8E0E4128182C000C4003A3E042245B2967848D089B2A04B22424` |
| Godot, exe de consola | 4.7.2-stable | mismo zip | `.tools\godot\Godot_v4.7.2-stable_win64_console.exe` | `C8F0A6BC45A19B33541501E57F6F7CD972AB18453743266339D495CBBE846643` |

Pendientes de instalar: GUT 9.7.1 y GDScript-formatter 0.27.0 (sub-fase 0b), Rapier 2D 0.36.0 (solo sub-fase 1e).

## Decisiones de versionado

- Sin Git LFS en v1 (arte por código, binarios pequeños). Revisar antes de la Fase 10.
- Repo solo local hasta que Erick pida un remoto.
