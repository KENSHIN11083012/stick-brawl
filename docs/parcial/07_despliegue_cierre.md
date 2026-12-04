# 7. Despliegue y cierre

Este capítulo reúne lo necesario para usar, reconstruir y continuar Super Stick Brawl: el manual de usuario, el manual
técnico, las notas de las versiones 1.0.0 y 2.0.0, las métricas de proceso con las contribuciones de cada integrante y
la retrospectiva, comparada con la del parcial anterior, con las lecciones aprendidas y el trabajo futuro. Los textos
corresponden al build v2.0.0, que juega igual que el v1.0.0 y se ve con el arte de la fase 10.

## 7.1 Manual de usuario

### 7.1.1 Qué es el juego

Super Stick Brawl es un juego de lucha de plataformas para 2 a 4 jugadores. Cada jugador maneja un muñeco de palo con
física: tropieza, sale volando y cae como un muñeco de verdad. Cada golpe sube el porcentaje de daño del rival y, cuanto
más alto, más lejos sale. Si lo sacas de la pantalla, pierde una vida. Gana el último que conserve vidas.

### 7.1.2 Requisitos del equipo

Tabla: Requisitos del equipo para jugar {#tab:d9-requisitos}

| Elemento | Requisito |
|---|---|
| Sistema operativo | Windows 10 u 11 de 64 bits |
| Gráfica | Compatible con DirectX 12 |
| Controles | Teclado y ratón; opcionalmente, un segundo jugador en el mismo teclado y hasta 4 mandos |
| Red (opcional) | Red local para jugar en la misma casa; conexión a internet para jugar con código de sala |
| Espacio | Unos 52 MB para el zip de la versión 2.0.0 (51,3 MB el de la 1.0.0), más lo que ocupa descomprimido |

### 7.1.3 Descarga y ejecución

1. Descarga el juego desde la página de itch.io ([https://kenshin1108.itch.io/super-stick-brawl](https://kenshin1108.itch.io/super-stick-brawl))
   o el zip de la release v2.0.0 del repositorio
   ([https://github.com/KENSHIN11083012/stick-brawl/releases/tag/v2.0.0](https://github.com/KENSHIN11083012/stick-brawl/releases/tag/v2.0.0)).
2. Descomprime el zip en una carpeta (no hace falta instalar nada ni tener Godot).
3. Abre `super-stick-brawl.exe`.
4. La primera vez que crees o te unas a una partida en red, Windows pide permiso en el Firewall: marca las redes
   privadas y públicas y acepta.

La primera vez que se abre el juego se ve una introducción muda de unos 16 segundos; se puede saltar con cualquier
botón. Las siguientes veces el juego abre directamente en la sala, donde el mural de la pared repite la historia en
pequeño.

### 7.1.4 Controles

Tabla: Controles del juego {#tab:d9-controles}

| Acción | Teclado 1 (con ratón) | Teclado 2 | Mando |
|---|---|---|---|
| Moverse | A / D (W y S arriba y abajo) | Flechas | Stick izquierdo o cruceta |
| Apuntar | Ratón | Dirección en la que te mueves | Stick derecho |
| Saltar (y doble salto en el aire) | W o Espacio | Flecha arriba o Ctrl | A |
| Agacharse (de pie y quieto) | Mantener S | Mantener flecha abajo | Mantener abajo |
| Bajar de una plataforma | Abajo y saltar | Abajo y saltar | Abajo y A |
| Atacar: toque = golpe rápido; mantener y soltar = golpe fuerte | Clic izquierdo | C | X |
| Escudo | Clic derecho | V | B |
| Lanzar el arma | F | B | RB |
| Habilidad de tu color | Q | N | Y |
| Menú (en partida local, también pausa) | Esc | — | Start |

La tabla completa también está dentro del juego, en `Opciones` > `Controles` (@tab:controles del capítulo 2). Para
agacharse hay que mantener abajo 15 ticks (0,125 s): así, abajo y saltar sigue bajando de una plataforma.

### 7.1.5 Cómo se juega

1. **Entrar.** El juego abre en la sala de entrada. Cada jugador se une moviéndose o pulsando un botón de su teclado o
   mando. Para salir de la sala, mantén Tab (teclado 1), Retroceso (teclado 2) o Back (mando).
2. **Elegir.** Golpea la caja `COLOR` para cambiar de color: el color decide tu habilidad (rojo: Embestida, amarillo:
   Blink, verde: Pisoton, azul: Onda de choque). Quien hace de anfitrión golpea la caja `NIVEL` para elegir el mapa.
3. **Empezar.** Con 2 jugadores o más, lleva a un amigo al 50 % de daño: la partida empieza tras la cuenta atrás
   `3`, `2`, `1`, `¡YA!`.
4. **Pelear.** Golpea, carga golpes fuertes, usa tu habilidad y recoge las armas que caen del cielo. Cuando tu arma de
   fuego se queda sin balas, aparece `SIN BALAS` sobre tu cabeza con la tecla para lanzarla. Cuidado con las trampas:
   la lava, los láseres y las paredes que aplastan matan al tocarlas, y los pinchos y las sierras quitan mucho %. En
   los mapas de jefes, el guardián acelera a los 40 s y a los 80 s; desde los 40 s lanza un ataque nuevo, avisado en
   rojo, que a partir de los 80 s mata al tocarlo. Si sales de la pantalla pierdes una vida y reapareces a los 1,5 s
   con 2 s de invencibilidad.
5. **Ganar.** Cada jugador tiene 3 vidas y la ronda dura como mucho 5 minutos. Gana el último que conserve vidas; si se
   acaba el tiempo, gana quien tenga más vidas y, si empatan, el que tenga menos %.
6. **Seguir jugando.** Después de los resultados empieza la siguiente partida en el nivel siguiente, con los mismos
   jugadores, y cada uno aparece cerca de donde quedó. Para volver a la sala, elige `Salir al lobby` en el menú de la
   partida; también se vuelve a la sala si no quedan jugadores suficientes.

### 7.1.6 Pantallas y HUD

- **Sala de entrada** (@fig:d3-wf-sala): la sala `LOCAL` y, cruzando la puerta, la sala `ONLINE` con las cajas
  `CREAR PARTIDA`, `BUSCAR PARTIDA`, `UNIRSE POR IP` e `INTERNET`.
- **Menú de la sala** (Esc o Start, @fig:d3-wf-menu-principal): `Seguir`, `Opciones`, `Creditos`, `Salir de la sala` y
  `Salir del juego`; en una sesión de red, además, `Cerrar la partida` (anfitrión) o `Salir de la partida` (cliente).
- **Opciones** (@fig:d3-wf-opciones): volúmenes, pantalla completa, sincronización vertical, sacudida de pantalla,
  ayuda en pantalla, brillo, zona muerta y calibración del mando, controles y nombre del jugador.
- **HUD de la partida** (@fig:d3-wf-hud): abajo, un panel por jugador con su color, nombre, un punto por cada vida, su
  % (de blanco a rojo según sube) y la línea de su habilidad; arriba, el reloj, que parpadea en rojo los últimos 10 s.
  El contador de balas se pone en rojo y más grande cuando el arma está vacía.
- **Menú de la partida** (Esc o Start, @fig:d3-wf-menu-partida): `Seguir`, `Reiniciar ronda` (en la partida local o
  para el anfitrión), `Opciones` y `Salir al lobby` (o `Salir de la partida` si te uniste a otro PC). En una partida
  en este PC el menú la pone en pausa y dice `Partida en pausa`; en red la partida sigue y el menú dice
  `En linea la partida no se pausa`. `Reiniciar ronda` y las salidas piden confirmar una vez.
- **Resultados** (@fig:d3-wf-resultados): `GANADOR` con su ceremonia de la corona, `EMPATE` o `FIN DE LA PARTIDA`.
- **Créditos** (menú de la sala > `Creditos`, @fig:d3-wf-creditos): el equipo, el motor y las bibliotecas con su
  licencia, la fuente, el arte y el sonido hechos por código y el uso de IA en el desarrollo. Se cierra con `Volver`,
  Enter, Esc o B.

### 7.1.7 Jugar en red

- **En la misma red:** un jugador golpea `CREAR PARTIDA`; los demás, `BUSCAR PARTIDA` (busca durante 4 s) o
  `UNIRSE POR IP` con la dirección que muestra el anfitrión y el puerto 24565.
- **Por internet:** un jugador golpea `INTERNET` y elige `Crear partida`: aparece un código de 6 letras y números.
  Los demás eligen `Unirse` y escriben ese código. No hace falta cuenta de Epic ni abrir puertos.
- En red no hay pausa: el menú se abre, pero la partida sigue.

### 7.1.8 Qué se guarda

El juego no guarda partidas, ni niveles desbloqueados, ni puntuaciones: no tiene campaña ni tabla de récords. Guarda
solo los ajustes de `Opciones`, el nombre, la calibración de los mandos y el
progreso de la historia (si viste la introducción y las victorias) en `%APPDATA%\stick-brawl\settings.cfg` (Godot
Engine, s. f.-n). Se guarda solo: al cerrar `Opciones`, al calibrar un mando y cuando gana un jugador de este PC. Si el
archivo se borra o se estropea, el juego arranca con los valores de fábrica.

### 7.1.9 Problemas frecuentes

Tabla: Problemas frecuentes y solución {#tab:d9-problemas}

| Problema | Solución |
|---|---|
| El juego no abre o se cierra al empezar | Comprueba que la gráfica admite DirectX 12 y actualiza su controlador. Descomprime el zip entero: el `.exe` necesita los archivos `.pck` y `.dll` que lo acompañan |
| No encuentro la partida de mi amigo en la red local | Acepta el aviso del Firewall de Windows (redes privadas y públicas). Si sigue sin aparecer, usa `UNIRSE POR IP` con la dirección que muestra el anfitrión |
| "Otra versión" al unirme | Los dos PCs deben tener la misma versión del juego: un build 0.2.0 no se une a uno 1.0.0 |
| La caja `INTERNET` dice `SIN EOS` | Ese build no trae los servicios de Epic: usa la red local o la IP |
| Mi muñeco se mueve solo con el mando | Suelta los sticks y elige `Opciones` > `Calibrar mando`; si sigue, sube la `Zona muerta del mando` |
| Mi muñeco se agacha al querer bajar de una plataforma | Pulsa saltar enseguida después de abajo: el agachado solo llega si mantienes abajo 0,125 s |
| Molesta el texto de ayuda de arriba | `Opciones` > `Ayuda en pantalla` > `No` |
| La pantalla tiembla demasiado | `Opciones` > `Sacudida de pantalla`, más bajo |

### 7.1.10 Créditos

Hecho por Erick Ocampo, Daniel Arteaga y Andres Rodriguez con Godot Engine (MIT), Godot Rapier Physics 2D (MIT, con
Rapier y Salva bajo Apache 2.0), EOSG (MIT) y el EOS SDK de Epic Games. Todo el arte, la música y los sonidos los
genera el juego por código. El detalle está en la pantalla `CREDITOS` del juego, en `CREDITS.md` y en la carpeta
`licenses` del zip, y en el capítulo 2.7.

## 7.2 Manual técnico

Este manual es para un desarrollador que recibe el proyecto. Los comandos se ejecutan en PowerShell desde la carpeta del
repositorio; los scripts de `tools\` se lanzan siempre con
`powershell -NoProfile -ExecutionPolicy Bypass -File tools\<script>.ps1`, porque la política de ejecución de Windows
bloquea los `.ps1` sueltos.

### 7.2.1 Clonar el repositorio

```powershell
git clone https://github.com/KENSHIN11083012/stick-brawl.git
cd stick-brawl
```

`.godot/`, `.tools/` y `.out/` no están en el repositorio (`.gitignore`): el primero lo crea Godot y los otros dos se
preparan en el paso siguiente.

### 7.2.2 Instalar Godot y las plantillas de exportación

Las versiones exactas, con su origen y su SHA-256, están en `VERSIONS.md` (@tab:config del capítulo 5). Hay que
comprobar el hash de cada descarga.

1. Descargar Godot 4.7.2-stable para Windows de 64 bits y dejar los dos ejecutables, sin renombrarlos, en
   `.tools\godot\`: `Godot_v4.7.2-stable_win64.exe` (editor) y `Godot_v4.7.2-stable_win64_console.exe` (consola, la
   que usan los scripts).
2. Instalar las plantillas de exportación de la misma versión en Editor › Manage Export Templates… (o descomprimir
   `Godot_v4.7.2-stable_export_templates.tpz` en `%APPDATA%\Godot\export_templates\4.7.2.stable\`) (Godot Engine,
   s. f.-c).
3. Descargar GDScript-formatter 0.27.0 en `.tools\gdscript-formatter\gdscript-formatter.exe` (solo para el gate).
4. Opcional, para publicar: butler 15.32.0 en `.tools\butler\` y GitHub CLI (`gh`).

El proyecto no abre en Godot 4.5 porque Rapier 2D 0.36.0 exige Godot 4.7 (ADR-011).

### 7.2.3 Abrir el proyecto

1. Abrir `.tools\godot\Godot_v4.7.2-stable_win64.exe` (o `edit.cmd`). En el Project Manager, `Import` y elegir el
   `project.godot` de la carpeta del repositorio.
2. La primera importación crea `.godot/`. Por línea de comandos se hace con `tools\import.ps1`, que también crea los
   `.uid` que falten (se versionan).
3. F5 ejecuta el juego desde la escena principal, `src/game/main.tscn`. Para lanzarlo sin el editor: `play.cmd`
   (`--quick` salta la sala y `--level=<id>` elige el mapa); para probar en red en un solo PC: `host.cmd` y `join.cmd`.

### 7.2.4 Complementos

Tabla: Complementos del proyecto y su activación {#tab:d9-complementos}

| Complemento | Carpeta | Tipo | Activación |
|---|---|---|---|
| Godot Rapier Physics 2D 0.36.0 | `addons/godot-rapier2d/` | GDExtension | No hace falta activarlo: Godot lo carga solo, y `project.godot` lo elige como motor (`2d/physics_engine="Rapier2D"`) |
| EOSG 2.3.1 (solo la parte nativa) | `addons/epic-online-services-godot/` | GDExtension | Se carga solo. No se activa ningún plugin del editor (ADR-008) |
| GUT 9.7.1 | `addons/gut/` | Plugin del editor | Para las pruebas por línea de comandos no hace falta. Para usar el panel GUT del editor, activarlo en Project › Project Settings › Plugins |

**Credenciales de Epic Online Services.** La partida por internet necesita `data/eos/credentials.cfg`, que no está en el
repositorio. Se copia `data/eos/credentials.example.cfg` con ese nombre y se rellena con los datos del producto en el
Epic Developer Portal. Sin ese archivo el juego funciona igual y la caja `INTERNET` dice `SIN EOS`.

### 7.2.5 Ejecutar las pruebas

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools\run_tests.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File tools\run_scene.ps1 -Scenario perf4 -Seconds 32
powershell -NoProfile -ExecutionPolicy Bypass -File tools\gate.ps1
```

- `run_tests.ps1` corre las 2042 pruebas GUT y deja el reporte JUnit en `.out\gut.xml`.
- `run_scene.ps1` corre un escenario (`src/debug/scenarios/sc_<nombre>.gd`) y muestra su veredicto.
- `gate.ps1` encadena import, lint, formato, GUT, los 112 escenarios M1 (290 corridas) y los 177 pares de red M2. Su
  última línea (`Gate: …`) va en el mensaje de cada commit de código. Con `-SkipM2` se salta la parte de red.

Una corrida es verde solo si no hay tiempo agotado, Godot sale con 0, el log existe, no hay líneas `ERROR:` y aparece el
centinela (ADR-001). No hay que lanzar Godot a mano ni matar procesos por nombre. `perf4` mide con el reloj de la
máquina: el gate completo se corre en el PC de referencia y sin otras cargas (DT-03).

### 7.2.6 Exportar el build

- **Desde el editor:** Project › Export…, preset `Windows Desktop` (ya configurado en `export_presets.cfg`), y
  `Export Project…`. El preset excluye `tests/`, `tools/`, `docs/` y `addons/gut/`.
- **Por línea de comandos:** `tools\export.ps1` exporta a `.out\build\` y deja el zip
  `.out\build\super-stick-brawl-win64.zip` (exe, pck, las DLL, `CREDITS.md` y las licencias de Godot, Rapier y EOSG en
  `licenses/`). Después, `tools\smoke_build.ps1` comprueba que el build exportado arranca y se une a un anfitrión.

### 7.2.7 Publicar una versión

1. Subir `config/version` en `project.godot` y `application/file_version` y `application/product_version` en
   `export_presets.cfg`, y añadir la sección de la versión a `CHANGELOG.md`.
2. Con el gate en verde y todo en `main`, crear el tag anotado y la release con el zip (GitHub, s. f.-b):

   ```powershell
   git tag -a v2.0.0 -m "Super Stick Brawl 2.0.0"
   git push origin v2.0.0
   gh release create v2.0.0 .out\build\super-stick-brawl-win64.zip --title "Super Stick Brawl 2.0.0" --notes-file <notas>
   ```

3. Subir el build a itch.io con `tools\publish_itch.ps1 -Target <usuario>/super-stick-brawl` (ADR-009; detalle en
   `docs/ITCH.md`).

### 7.2.8 Grabar escenarios en video

El video demo se montó con tomas del propio juego. `tools\run_scene.ps1 -Scenario <nombre> -Movie <ruta.avi>` graba la
ventana de un escenario con su sonido mediante Movie Maker de Godot, a 60 cuadros por segundo y con la hora del juego
contada en ticks (Godot Engine, s. f.-p). Dos escenarios existen para eso y corren también en el gate:

- `trailer_ending`: el final oculto completo; se cierra solo.
- `trailer_brawl`: una partida local de cuatro jugadores controlados por guion en el mapa que dice `--seed`, con sus
  KO, golpes fuertes y habilidades.

`tests/unit/test_sfx_export.gd` deja además los bucles de música en `.out\sfx\` para la mezcla. Los videos y los
archivos de montaje van en `.out\`, que no se versiona.

### 7.2.9 Validación del manual técnico

La guía pide que una persona ajena al grupo siga este manual y obtenga el mismo build, y que su nombre, la fecha y el
resultado queden en un anexo (sección 14.2). **No se hizo**: nadie ajeno al grupo ha seguido el manual (desviación
D-11, hallazgo G1-09). Lo comprobado es que los pasos funcionan en los dos equipos del proyecto: el de referencia, donde
se hicieron la release 1.0.0 y la build de la fase 10, y el secundario, donde el 2026-12-04 se corrieron
`tools\import.ps1`, `tools\run_tests.ps1`, `tools\run_scene.ps1` y `tools\gate.ps1` (6.2 y 6.4.1). El plan es que
la persona que lo valide siga 7.2.1 a 7.2.6 en un PC sin el proyecto y compare el SHA-256 de su zip con el de la
release.

## 7.3 Notas de versión

`CHANGELOG.md`, en la raíz del repositorio, sigue el formato de Keep a Changelog (Keep a Changelog, s. f.) con una
sección por versión: 0.1.0 (2026-10-19), 0.2.0 (2026-10-21), 1.0.0 (2026-10-26) y 2.0.0 (2026-12-04). La guía pide
reproducir las notas de v1.1.0, v1.2.0 y v2.0.0; las dos intermedias no existen (desviación D-12), así que se
reproducen las de la versión 2.0.0, la que se entrega, y se conservan las de la 1.0.0.

**[2.0.0] - 2026-12-04**

**Añadido**

- Plataformas y paisaje de fondo propios, dibujados por código, en los siete temas con mapas: madera y bosque, chapa y fábrica, piedra y castillo, paneles y laboratorio, basalto y volcán, cripta y cementerio, y salón del trono (10a a 10g, ADR-018).
- Fuentes Anton y Barlow SemiBold incluidas en el juego, con su licencia SIL OFL 1.1 en el zip (10h).
- Logo dibujado por código en el menú y al final de la introducción, y hoja de siluetas de las 19 armas (10i).
- Iconos de teclas, ratón y mando (Kenney Input Prompts, CC0) en la pantalla `CONTROLES` (10j).
- Documento del parcial final (versión 2.0), ADR-018 a ADR-020, mediciones de rendimiento en `docs/rendimiento/` y reporte de pruebas en `docs/pruebas/`.

**Cambiado**

- Los títulos ya no piden Impact al sistema: se ven igual en cualquier PC.
- La pantalla de créditos nombra las fuentes Anton, Barlow y Open Sans y los iconos de Kenney.
- El repositorio es público.
- `config/version` y la versión del `.exe` pasan a 2.0.0. `Protocol.VERSION` sigue en 26: un build 1.0.0 y uno 2.0.0 juegan juntos.

**Corregido**

- Nada: la versión 2.0.0 no corrige defectos del juego.

Limitaciones conocidas de la versión 2.0.0: las de la versión 1.0.0 (abajo), salvo la del arte provisional, y además:

- No hay campaña de tres niveles, botón `Continuar`, progreso de niveles guardado ni tabla de puntuaciones (1.9, D-03 a D-06).
- La introducción completa sale solo la primera vez que se abre el juego (D-02).
- El build no se ha probado en un PC sin Godot ni lo ha reconstruido una persona ajena al grupo (D-11).

Notas de la versión 1.0.0 (parcial anterior):

**[1.0.0] - 2026-10-26**

**Añadido**

- Pausa en la partida local: Esc o Start abren el menú de la partida y la detienen; en red la partida sigue (P1, ADR-013).
- `Reiniciar ronda` en el menú de la partida, para la partida local o el anfitrión: todos al 0 % y con las vidas completas, en el mismo nivel (P1).
- Entrada `Creditos` en el menú de la sala y pantalla de créditos con el equipo, cada dependencia con su licencia, la fuente, el arte y el sonido hechos por código y el uso de IA. La licencia de Godot va en el zip, en `licenses/` (P2).
- Las 18 acciones de los dos teclados en el Input Map (`kb1_*` y `kb2_*`), leídas por tecla física (P3, ADR-012).
- Aviso `SIN BALAS` sobre la cabeza del jugador con un arma de fuego vacía, con la tecla o el botón para lanzarla (P5).
- Media luna blanca que sigue al puño en cada golpe y manchas del color del golpeado (P6b).
- Fases de los guardianes del trono según la hora de la ronda (0-40 s, 40-80 s y desde 80 s), cada una más rápida, con ojos y aura del color de la fase, destello y rugido al cambiar y avisos en rojo de lo que va a golpear (P8a, ADR-015).
- Un ataque nuevo por guardián desde la fase 2 (lluvia de rocas del Portero, tajo bajo de la Armadura, bomba gigante del Bufón y rayo de los ojos del Trono), que en la fase 3 mata al tocarlo (P8b, ADR-016).
- Agacharse: de pie, quieto y con abajo mantenido, el stickman baja la cadera 32 px; el tajo alto de la Armadura le pasa por encima (P9).
- Partidas encadenadas: tras los resultados empieza la siguiente partida en el nivel siguiente con los mismos jugadores, y cada uno aparece cerca de donde quedó; `Salir al lobby` vuelve a la sala (P10, ADR-017).
- Herramientas del video demo: `tools\run_scene.ps1 -Movie` y los escenarios `trailer_ending` y `trailer_brawl`.

**Cambiado**

- Los golpes y las balas alcanzan los 11 segmentos del cuerpo, no solo cabeza, pecho y cadera, y un golpe horizontal alcanza a un rival tumbado (P4).
- El cuerpo se mueve como el del referente: de pie recto y quieto, giro libre en el aire, aterrizaje más hondo y golpes que hacen girar el cuerpo entero (P6a); el puñetazo inclina todo el cuerpo (P6c); al correr va inclinado, con zancadas largas, los brazos abiertos y polvo a cada paso (P6d).
- La lava, el láser, el láser de barrido y las paredes que aplastan matan al tocarlos; los pinchos quitan 35 %, la sierra 30 % y la bola de pinchos 40 % (P7, ADR-014).
- Los guardianes castigan más (25 a 30 % por golpe) y su golpe aturde como el de un jugador (P8a).
- La pantalla `CONTROLES` muestra las teclas que dice el Input Map y explica cómo agacharse.
- El contador de balas del HUD se pone en rojo y más grande con el arma vacía (P5).
- `Protocol.VERSION` 26: un build 0.2.0 no puede unirse a una partida 1.0.0.

**Corregido**

- La espada de la Armadura Vacía pasaba por encima de un stickman de pie y no daba a nadie (P8a).
- El cliente que dejaba la partida leía que volvía al menú principal; ahora dice que vuelve a su sala (P1).
- `CREDITS.md` incluye la licencia Apache 2.0 de Rapier y Salva y las fuentes OFL de GUT (P2).

Limitaciones conocidas de la versión 1.0.0:

- Solo Windows de 64 bits con DirectX 12; no hay versión web ni de Linux. El zip no se ha probado todavía en un PC
  distinto del de desarrollo (DT-06).
- En red no hay pausa ni migración de anfitrión: si el anfitrión se va, la partida termina para todos.
- No se pueden reasignar las teclas dentro del juego.
- Defectos abiertos: la escopeta apenas empuja al rival (DF-02), la granada atraviesa a los jugadores (DF-03) y la
  espada no ataca en el aire (DF-04).
- Las credenciales de cliente de EOS van dentro del juego y se pueden extraer (ADR-008).
- El arte es provisional: el arte definitivo es la fase 10 del plan (hecho en la versión 2.0.0).
- El resto de la deuda técnica está en el capítulo 5.5.

## 7.4 Métricas de proceso

### 7.4.1 Velocidad por iteración

Las historias de usuario se estimaron en puntos a partir de lo que se construyó en cada iteración (estimación
retrospectiva, capítulo 1.5); en I1 a I3 no hubo compromiso previo, así que los puntos comprometidos son los
terminados. En I4 se comprometieron las cuatro historias del parcial (14 puntos) y se terminaron 14 historias (66
puntos): las cuatro y HU-51 a HU-60, que se añadieron en la iteración con los pedidos de Erick tras jugar cada
sub-fase. En I5 se terminaron HU-61 a HU-64 (26 puntos), sin compromiso previo, e I6 no tuvo historias. El backlog
total es de 64 historias y 348 puntos.

Tabla: Velocidad por iteración {#tab:velocidad}

| Iteración | Fechas (días calendario) | Puntos comprometidos | Puntos terminados | Historias terminadas | Commits | Velocidad (puntos por día) |
|---|---|---|---|---|---|---|
| I1 | 2026-10-07 a 2026-10-08 (2 días) | 111 | 111 | 24 | 55 | 55,5 |
| I2 | 2026-10-12 a 2026-10-16 (5 días) | 92 | 92 | 14 | 67 | 18,4 |
| I3 | 2026-10-17 a 2026-10-21 (5 días) | 53 | 53 | 8 | 26 | 10,6 |
| I4 | 2026-10-23 a 2026-10-26 (4 días) | 14 | 66 | 14 (HU-06, HU-07, HU-11, HU-46 y HU-51 a HU-60) | 36 | 16,5 |
| I5 | 2026-10-27 a 2026-10-28 (2 días) | 26 (sin compromiso previo) | 26 | 4 (HU-61 a HU-64) | 16 (con `110effb`, del 2026-10-26) | 13,0 |
| I6 | 2026-12-04 (1 día) | 0 | 0 | 0 | 7 | 0 |
| Total | 19 días con commits | 296 | 348 | 64 | 207 | 18,3 |

Nota. Puntos del backlog del capítulo 3; commits de `git log` sobre `main` hasta `a383a78` para I1 a I4, y desde el
tag `v1.0.0` para I5 e I6 (los 16 commits posteriores a `v1.0.0` se cuentan en I5, aunque `110effb` es del día 20, y
los 7 de I6 son cuatro de Erick, el del documento 2.0, el de los pasos de la release, el de esta actualización y el
de la versión 2.0.0, y tres de Daniel Arteaga). Los 36 commits de I4 incluyen los 14 de merge de los
pull requests. El total de la tabla (202) no cuenta los 12 commits que entraron en `main` entre `a383a78` y el tag
`v1.0.0` el mismo 2026-10-26 (la rama `docs/parcial` del documento 1.0, su merge y la release 1.0.0): con ellos, `main`
tiene 219 commits al cerrar la versión 2.0.0 (`git rev-list --count main`). El total de puntos comprometidos (270) es menor que el de terminados
(322) porque los 52 puntos de HU-51 a HU-60 no estaban comprometidos al empezar I4.

### 7.4.2 Burndown

La @fig:burndown muestra los puntos que quedaban al final de cada iteración frente a la línea ideal, que reparte los
348 puntos del backlog de la versión 2.0.0 por igual entre las 6 iteraciones.

![Burndown del proyecto: puntos de historia restantes por iteración](../diagramas/burndown.png){#fig:burndown}

Nota. Elaboración propia con `tools/docs/burndown_chart.py`. Datos en `docs/diagramas/burndown.csv` (DIAG-33): quedaban
348 puntos al empezar, y 237, 145, 92, 26, 0 y 0 al final de I1 a I6. En la versión 1.0 del documento el burndown
tenía 322 puntos y 4 iteraciones; los 26 puntos de HU-61 a HU-64 son los de la fase 10.

Análisis:

- **El ritmo fue muy alto al principio y bajó después.** En I1 se terminó el 34 % del backlog en 2 días: el núcleo
  (ragdoll, red, combate y sala) se hizo con agentes de IA trabajando en paralelo, y cada historia era grande. La
  velocidad bajó de 55,5 a 18,4 y a 10,6 puntos por día porque las historias de I2 e I3 (armas, mapas, red por
  internet, narrativa) tenían más ajustes a ojo y más pruebas de red, que corren en tiempo real.
- **La línea real va siempre por debajo de la ideal:** el proyecto iba adelantado sobre un reparto uniforme. Al cerrar
  I3 quedaban 66 puntos, los de la iteración del parcial, y al cerrar I4 no queda ninguno.
- **I5 cierra el backlog y I6 no tiene historias.** I5 terminó los 26 puntos del arte en 2 días (13 puntos por día),
  con sub-fases pequeñas y repetitivas (un tema por sub-fase). I6 es solo documentación, mediciones y release, que no
  son historias, y por eso la línea real queda plana en 0.
- **I4 sube respecto de I3.** La velocidad pasa a 16,5 puntos por día: las historias de P4 a P10 (HU-51 a HU-60, 52
  puntos) cambiaban sistemas que ya existían, cada una en su rama y con su gate.
- **Lo que no muestra el burndown:** los puntos son retrospectivos, así que el gráfico mide lo que se hizo, no la
  precisión de una planificación previa. HU-51 a HU-60 se añadieron durante I4, así que el alcance creció en la última
  iteración. El video demo, el documento y la release no son historias del backlog y no aparecen.

### 7.4.3 Contribuciones por integrante

La @tab:contribuciones sigue la Tabla 35 de la guía del parcial final: primero el proyecto entero y después lo que
cuenta para el parcial final, lo posterior al tag `v1.0.0`.

Tabla: Contribuciones por integrante {#tab:contribuciones}

| Integrante | Rol | Periodo | Commits | PR creados | PR revisados | Iteraciones con commits | HU terminadas (puntos) |
|---|---|---|---|---|---|---|---|
| Erick Ocampo (`KENSHIN11083012`) | Líder técnico y desarrollo | Proyecto completo | 216 en `main` (201 y 15 de merge) | 14 | 0 | I1 a I6 | 64 (348) |
| Erick Ocampo (`KENSHIN11083012`) | Líder técnico y desarrollo | Después de `v1.0.0` | 20 (16 en I5 y 4 en I6) | 0 | 0 | I5, I6 | 4 (26) |
| Daniel Arteaga (`AntionART`) | Calidad y pruebas | Proyecto completo y después de `v1.0.0` | 3 (`7956742`, `a329887`, `de9ed92`, en I6) | 0 | 0 | I6 | 0 |
| Andres Rodriguez | Diseño y documentación | Proyecto completo y después de `v1.0.0` | 0 | 0 | 0 | Ninguna | 0 |

Nota. Commits contados con `git shortlog -sn` y `git log --merges` (Git, s. f.) sobre `main` el 2026-12-04, contando
el commit de la versión 2.0.0, que se hace después de esta actualización del documento; pull requests y revisiones,
con `gh pr list --state all` (GitHub, s. f.-c). Los 15 de merge son los 14 de los pull requests de I4 y uno de la
rama `docs/parcial`. Los commits de Erick hasta `ff5a8ba` llevan la línea `Co-Authored-By` de un agente de IA (Claude
Opus 5.5 o Claude Fable 5.1); los siguientes, por decisión de Erick, ya no la llevan, y los de Daniel tampoco. El uso
de IA en el proyecto se declara en 2.7.6 y 1.3.2.

**Por qué la participación en git es tan desigual.** El proyecto lo desarrolló Erick Ocampo dirigiendo agentes de IA,
con la regla "una sola rama, nunca crear ramas" de `CLAUDE.md`. En I4 el trabajo pasó a ramas y pull requests (5.3.2),
pero todos los commits y los 14 pull requests son de `KENSHIN11083012` y se integraron sin revisión. Después de
`v1.0.0` no hubo pull requests: la fase 10 y la versión 2.0.0 se hicieron directamente en `main` (5.3.6). Daniel Arteaga tiene tres commits del 2026-12-04, hechos directamente en `main` y sin pull request, con mensajes que no siguen Conventional Commits: `7956742` añade una línea con «^^» al final del `README.md`, `a329887` añade la frase «Suena muy lindo todo.» y dos líneas vacías al final de `CREDITS.md`, y `de9ed92` añade dos líneas vacías a `.gitattributes`.
Andres Rodriguez no tiene commits, pull requests ni revisiones. Para un integrante sin actividad, la guía del parcial
final prevé 0,0 en el componente de build y sustentación (sección 17.6), y a cada integrante le pide al menos tres
pull requests propios y tres revisiones; no se cumple para ninguno de los tres (desviación D-13, hallazgos G1-03 y
G1-04).

### 7.4.4 Métricas de las iteraciones de los parciales

En I5, en 2 días, entraron en `main` las 10 sub-fases de la fase 10, cada una con su gate completo en verde y sin
pull request. Las pruebas crecieron de 2042 a 2067 en GUT (25 más) y de 290 a 299 corridas M1 (9 más: `woods_art`,
`theme_art` con una semilla por tema, `brand_art` y `controls_icons`); los pares M2 siguieron en 177. Dos gates
necesitaron repetir un par intermitente (10a y 10e) y el de la 10a falló tres veces por la carga del PC antes del
verde. En I6 no se cambió código del juego: se repitieron las pruebas GUT (2067 de 2067), se midió el rendimiento
(6.4.1) y el gate del equipo secundario paró en `perf4` (6.2).

En I4, en 4 días, entraron en `main` 14 sub-fases, cada una con su pull request y su gate completo en verde. Las
pruebas crecieron de 1961 a 2042 en GUT (81 más), de 262 a 290 corridas M1 (28 más) y de 176 a 177 pares M2. Cada
sub-fase añadió al menos un escenario o una prueba GUT propios, y ninguna quitó un escenario del gate. `Protocol.VERSION`
subió tres veces (24, 25 y 26), en P7, P8a y P8b.

Algunas sub-fases necesitaron varios gates antes del verde: P6a, seis (cada fallo destapó un efecto del cambio en el
cuerpo: el retroceso de la escopeta, el propulsor, las trampas, el brazo apuntado, la ráfaga de jabs en red y un valor
de prueba olvidado); P6c y P9, tres; P6d y P10, dos. En P6c y P6d los umbrales que cambiaron los aprobó Erick, y en
P9 se corrigieron dos umbrales del plan que estaban mal calculados (`docs/STATUS.md`, secciones de cada sub-fase).

## 7.5 Retrospectiva y lecciones aprendidas

### 7.5.1 Qué funcionó

- **El gate en cada commit.** 139 de los 170 commits de `main` que no son de merge llevan su línea `Gate:`. Las
  pruebas pasaron de 6 a 2042 (GUT), de 1 a 290 corridas M1 y de 0 a 177 pares de red, y cada escenario nuevo se quedó
  en el gate como prueba de regresión.
- **Medir antes de decidir.** El motor de física (ADR-002), el umbral de las articulaciones (ADR-003) y la detección de
  caídas (ADR-006) se decidieron con mediciones y umbrales, y no hubo que volver atrás.
- **Un solo código para local y red.** La partida local es su propio anfitrión, así que cada prueba local prueba
  también la lógica del anfitrión; la red por internet (EOS) llegó en dos sub-fases y funcionó en la primera prueba
  entre dos redes (H-04).
- **Jugar cada sub-fase y compararla con el referente.** Las sesiones de juego de Erick en I4 dieron hallazgos
  concretos que se convirtieron en sub-fases: el puñetazo no parecía del original porque el cuerpo no acompañaba (P6c,
  que Erick aprobó); correr era "totalmente diferente al original" (P6d; tras el cambio, Erick: "ya me parece bien, me
  gusta cómo quedó"); y pidió jefes más castigadores con fases por tiempo (P8a, P8b), agacharse (P9) y encadenar
  partidas (P10).
- **Ramas encadenadas.** Catorce sub-fases, cada una con su rama, su pull request y su gate, se integraron en `main` en
  orden, en un solo paso.
- **Ritmo de entrega.** Tres versiones publicadas (0.1.0, 0.2.0 y 1.0.0) en 20 días.

### 7.5.2 Qué no funcionó

- **Las pruebas de red intermitentes** (R-05, DF-26): del 2026-10-14 al 2026-10-19 hubo gates repetidos por carreras de
  las propias pruebas, hasta el reintento acotado de ADR-007; en I4 volvieron a salir dos intermitentes y se corrigió
  un tercero.
- **Una prueba que depende de la máquina** (R-06, DF-27): `perf4` falló en el equipo secundario con 1,745 ms y pasa en
  el de referencia con 0,83 ms.
- **Los registros del repositorio se quedaron atrás** (R-07, DT-18): `docs/PROTOCOL.md`, `docs/ITCH.md` y otros
  textos siguen con datos viejos ("56 mapas", `Protocol.VERSION` 7), y `docs/DECISIONS.md` numera sus últimas
  decisiones con números que `docs/adr/` usa para otras.
- **Revisión entre integrantes** (R-04): hubo ramas y pull requests, pero ninguna revisión registrada y un solo autor
  en git.
- **Sin pruebas con personas ajenas al equipo** (R-08): no hubo sesiones con testers externos; el playtesting fue el
  de Erick. Los defectos de su primera prueba del build (DF-02 a DF-04, del 2026-10-15) siguen abiertos.
- **El primer tráiler.** A Erick le pareció aburrido: casi todo pasaba en el nivel de pruebas. Se rehízo tres veces
  hasta la versión final de 3:19, con una pelea de cuatro en mapas con tema, las habilidades de cerca y la física en
  plena pelea.
- **Cortes de trabajo por la cuota de los agentes** (R-12): con más de 3 agentes a la vez la sesión se cortaba.

### 7.5.3 Qué haríamos distinto

- Trabajar con ramas y pull requests desde el primer día, con cada integrante como autor y como revisor, y exigir la
  revisión antes de integrar.
- Probar el build exportado en otro PC y con mandos reales desde la primera semana, no solo con entrada simulada.
- Hacer sesiones cortas de prueba con personas externas en cada iteración, no al final.
- Grabar el referente y el juego en las mismas condiciones antes de cambiar la sensación de juego, y medir ahí los
  umbrales de las pruebas.
- Hacer un primer montaje corto del video demo pronto y validarlo con quien decide el gusto.
- Actualizar los documentos de diseño en el mismo commit que el código.
- Separar las pruebas de rendimiento del gate de cada commit, o medirlas con métricas que no dependan de la carga.

### 7.5.4 Comparación con el parcial anterior

La guía del parcial final pide comparar el proceso de las dos entregas. La @tab:d9-comparacion lo hace con los
hallazgos de la revisión del parcial anterior como referencia.

Tabla: Proceso del parcial anterior frente al del parcial final {#tab:d9-comparacion}

| Aspecto | Parcial anterior (I1 a I4, versión 1.0.0) | Parcial final (I5 e I6, versión 2.0.0) | Qué cambió |
|---|---|---|---|
| Repositorio | Privado: la revisión lo encontró con error 404 (G1-01) | Público | Resuelto |
| Ramas y pull requests | 14 pull requests en I4, integrados juntos y sin revisión (G1-04) | Ningún pull request; todo en `main` | Empeoró: se volvió a la rama única |
| Autores en git | Uno (G1-03) | Uno | Igual |
| Iteraciones | Cuatro, con fechas sacadas del historial | Dos (I5 de 2 días e I6 de 1 día), con 36 días sin commits entre ellas | Menos iteraciones que las cuatro que pide la guía (D-14) |
| Estimación | Retrospectiva salvo 4 historias de I4 (G1-07) | Retrospectiva | Igual |
| Gate en cada commit | Sí | Sí en I5; en I6 el gate del equipo secundario para en `perf4` | Igual en el juego |
| Playtesting | Solo Erick (G1-05) | Partidas informales sin registro, en el salón y en familia | Hubo jugadores externos, pero sin evidencia que la guía pueda aceptar |
| Rendimiento | Una corrida por escenario, sin el Profiler (G1-06) | 2 escenarios × 3 mediciones con la sincronización vertical declarada, sin optimización | Mejoró la medición; falta la optimización (D-08) |
| Documento | Versión 1.0 sin control de cambios | Versión 2.0 con control de cambios, capítulo 8 y desviaciones declaradas (1.9) | Mejoró |
| Producto | Juego completo con arte provisional | El mismo juego con el arte definitivo | Mejoró el aspecto; ninguna mecánica nueva |

En resumen, el parcial final mejoró lo que dependía del documento y de las mediciones (control de cambios, rendimiento
2 × 3, desviaciones declaradas, repositorio público), pero no lo que dependía del trabajo en equipo en el repositorio:
sigue habiendo un solo autor, no hubo pull requests revisados ni iteraciones planeadas, y las pruebas con usuarios no
dejaron evidencia.

### 7.5.5 Lecciones aprendidas

Tabla: Lecciones aprendidas {#tab:d9-lecciones}

| ID | Área | Situación (qué ocurrió) | Impacto en el proyecto | Recomendación |
|---|---|---|---|---|
| LA-01 | Física | Godot Physics separaba las articulaciones 13-39 px en un choque oblicuo a 2600 px/s (límite 6); una prueba A/B con umbrales numéricos llevó a Rapier 2D el primer día | El ragdoll aguanta; ~20 % más de coste por tick | Medir con umbrales antes de elegir el motor de física |
| LA-02 | Pruebas | El código de salida de Godot no sirve como veredicto: un error de parseo o un `push_error` salen con 0 | Sin un criterio propio habría falsos verdes | Exigir log sin `ERROR:`, centinela y `gut.xml` |
| LA-03 | Red | Con los ajustes por defecto de ENet el anfitrión recibía 121 de 152 snapshots y el títere se congelaba | Corrección de la red el primer día | Probar con dos procesos desde la primera sub-fase de red (M2) |
| LA-04 | Pruebas de red | Los pares M2 fallaban por carreras del guion, no del juego (con N = 130 y p = 1 %, solo el 27 % de gates limpios) | Gates repetidos (R-05) | Esperar condiciones observables, variantes `_late` y reintento acotado |
| LA-05 | Rendimiento | `perf4` dio 1,14 ms con 6 procesos de Godot y 1,68-1,87 ms con 12-16; el 2026-10-23 falló con 1,745 ms en el Ryzen 3 PRO 4350G y pasó con 0,83 ms en el de referencia | Gates rojos que no son del juego | Medir en máquina en silencio o con métricas que no dependan de la carga |
| LA-06 | Build | Las teclas de prueba K, R, F6 y F7 funcionaban en el juego exportado, también en red | Se podía volar en una partida online | Separar las herramientas de depuración con `OS.is_debug_build()` y probar el exportado pronto |
| LA-07 | Proceso | Los documentos de plan no se actualizaron con el código (`docs/PLAN.md` §9, `docs/PROTOCOL.md`, "56 mapas") | Incoherencias que la guía penaliza (R-07) | Actualizar la documentación en el mismo commit que el código |
| LA-08 | Herramientas | `git worktree remove` siguió el enlace `.tools` y borró el formateador de `main` | Restauración y procedimiento nuevo | Procedimiento fijo de borrado de copias |
| LA-09 | Entrada | El mando real de Erick tenía un desvío de −0,88 en X en reposo: se unía y corría solo | Calibración del reposo (`PadCalibration`) | Probar pronto con hardware real; los eventos sintéticos no bastan |
| LA-10 | Red local | En un PC con WSL la sala mostraba la IP del adaptador virtual y los broadcast no cruzaban de cable a Wi-Fi | Unirse fallaba (DF-08, DF-09) | Saltar adaptadores virtuales y preguntar directamente a la red /24 |
| LA-11 | Motor | Una constante `Array[PackedStringArray]` con literales cuelga Godot 4.7.2 al recorrerla | Cuelgue del motor (DF-22) | Evitar construcciones poco usadas del motor y aislar el caso en una prueba |
| LA-12 | Narrativa | La intro de L1 "se partía por la mitad" y se rehízo en tres rondas con el visto bueno de Erick | Un día más de trabajo (`7000834`) | Validar pronto con quien decide el gusto |
| LA-13 | Sensación de juego | Un análisis con IA (Gemini) de un video que alternaba ventanas del juego y del referente acertó en el puñetazo, pero no en el reposo ni en el salto: en esos tramos el muñeco estaba pegando. Revisado fotograma a fotograma, solo el puñetazo se cambió (P6c) | Se evitó cambiar el reposo y el salto con datos equivocados; la comparación se descartó el 2026-10-26 | Comparar con el referente fotograma a fotograma y con tomas grabadas para eso |
| LA-14 | Pruebas | Algunos umbrales del plan de una sub-fase estaban mal calculados: 12 ticks para tumbarse en el golpe cuando el referente mide 16 (P6c), y 20 px de bajada en 30 ticks al agacharse cuando la caída libre ya baja 23 (P9) | Gates rojos que no eran del juego; en P6c el umbral se cambió con el OK de Erick y en P9 se corrigió el cálculo | Medir el referente o el caso límite antes de fijar el umbral |
| LA-15 | Comunicación | El primer tráiler, casi todo en el nivel de pruebas, le pareció aburrido a Erick; se rehízo tres veces hasta la versión de 3:19 | Cuatro montajes del video demo | Enseñar pronto un montaje corto con tomas del juego real |
| LA-16 | Proceso (parcial final) | La revisión del parcial anterior no pudo abrir el repositorio porque era privado (G1-01) | Entrega no calificable mientras no fue público | Comprobar cada enlace en una ventana privada antes de entregar, y que lo haga otra persona |
| LA-17 | Equipo (parcial final) | Después de v1.0.0 se volvió a trabajar solo en `main`, sin pull requests ni revisiones, y dos integrantes siguen sin actividad en el repositorio (G1-03, G1-04) | Riesgo de 0,0 en build y sustentación para esos integrantes (R-17) | Repartir desde el inicio tareas reales en el repositorio para cada integrante, con pull request y revisión cruzada obligatoria |
| LA-18 | Pruebas con usuarios (parcial final) | Hubo partidas con compañeros y familia, pero sin protocolo, hojas ni SUS (G1-05) | No cuentan como playtesting y no dan hallazgos trazables | Llevar las hojas de sesión impresas a cualquier partida con gente externa; una sesión sin hoja es una sesión perdida |
| LA-19 | Alcance (parcial final) | La guía del parcial final añadió requisitos de un juego de un jugador (campaña, récords, guardado de progreso) que el diseño no tiene | Varios requisitos de la Tabla 4 quedan como desviaciones (1.9) | Leer la guía nueva al empezar el periodo y decidir pronto si se construye o se justifica, en lugar de dejarlo para el día de la entrega |
| LA-20 | Medición (parcial final) | Las mediciones de la versión 2.0.0 se hicieron en el equipo secundario, donde `perf4` falla por el procesador | Resultados peores que en el PC de referencia y un gate que no queda en verde en este equipo | Hacer las mediciones de entrega en el equipo de referencia declarado en el plan de pruebas, o declarar el equipo usado como se hace aquí |

Nota. Fuente de cada lección: el ADR, el defecto, el commit o la sección de `docs/STATUS.md` que se cita en ella.

### 7.5.6 Trabajo futuro

Queda fuera de la versión 2.0.0 (ver "Fuera de alcance" en el capítulo 1, los requisitos Won't del capítulo 3 y las
desviaciones de 1.9):

- Un recorrido por los cuatro mapas de Jefes en orden, con desbloqueo, puntaje y una tabla local de récords guardada en
  `user://`, que cubriría los requisitos de la Tabla 4 que el juego no tiene (D-03 a D-06; ADR-019).
- Una opción para volver a ver la introducción desde el menú (D-02; ADR-020).
- Una ronda de playtesting formal con cinco testers externos, con las hojas y el SUS del Anexo D de la guía (D-10).
- Pull requests revisados por los tres integrantes, `main` protegida y releases intermedias (D-12, D-13, D-15).
- La optimización del dibujo para gráficos integrados (glow y MSAA) con sus mediciones de después (D-08).
- Integración continua con las pruebas GUT (DT-23).
- El icono dentro del `.exe` (DT-05). El arte definitivo, que estaba en esta lista en la versión 1.0, se hizo en la
  versión 2.0.0.
- Probar el build descargado de itch.io en un PC que no sea el de desarrollo (fase 11 del plan), y con ello el
  arranque sin `D3D12Core.dll` (DT-06).
- Revisión de los pull requests por otro integrante antes de integrarlos.
- Sesiones de juego con testers externos y probar con más modelos de mando.
- Reasignar las teclas dentro del juego.
- Pausa en red y migración de anfitrión; unirse a mitad de partida y reconexión.
- Bots para jugar solo; modo por rondas; equipos.
- Los mapas de los temas Desierto, Invierno y Oeste con las mecánicas físicas (cajas, barriles, hielo y cadenas), que
  hoy solo se usan en el nivel de prueba 201.
- Corregir los defectos abiertos (DF-02, DF-03 y DF-04) y pagar la deuda técnica del capítulo 5.5, empezando por la
  separación de quien va encima de una caja que cae en un cliente (DT-01) y los registros desactualizados del
  repositorio (DT-18).
- Versión para Linux y, si se mantiene Godot, versión web.
- Nombres propios para las armas.
