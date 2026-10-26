# Decisiones

Registro numerado. Una decisión cerrada no se reabre sin que Erick lo pida.

## Cerradas por Erick (2026-10-07)

| # | Decisión |
|---|---|
| C1 | Combate tipo Smash sobre ragdoll: daño en %, knockback creciente, 3 vidas, muerte al salir de pantalla |
| C2 | Online desde el inicio (entra en la Fase 2) |
| C3 | Solo PC Windows |
| C4 | Juego 2D; stickmen dibujados por código |
| C5 | Carpeta `C:\Users\erick\Documents\stick-brawl`; una sola rama `main` |
| C6 | Una habilidad única con cooldown por color de stickman; armas que caen del cielo |

## Valores por defecto (se aplican mientras Erick no diga otra cosa)

| # | Tema | Valor |
|---|---|---|
| D1 | Motor de físicas 2D | Lo decide la regla de la sub-fase 1e; Godot Physics gana si pasa todas las pruebas obligatorias |
| D2 | Colisión sólida entre cuerpos de jugadores distintos | No en v1; el contacto es solo por golpes |
| D3 | Ataques sin arma | Jab + golpe fuerte cargado |
| D4 | Recuperación | 1 salto aéreo, control aéreo al 60 % |
| D5 | Apuntado | Mando: stick derecho. Teclado: última dirección de movimiento. Sin ratón |
| D6 | Hit-stop | Visual y por personaje; cámara lenta solo en el KO final |
| D7 | Jugadores | Hasta 4 online; se pueden mezclar varios locales por PC |
| D8 | Unión a mitad de partida | No |
| D9 | Tiempo agotado | Gana quien tenga más vidas, luego menor %, luego empate |
| D10 | Desconexión de un cliente | Sus jugadores quedan eliminados; con 1 vivo termina la ronda |
| D11 | Pausa | Solo offline; en online no hay pausa |
| D12 | Puerto | 24565/UDP; pruebas automáticas ligadas a 127.0.0.1 |
| D13 | Repositorio | Solo local, sin remoto |
| D14 | Capturas con ventana | 1280×720, pocos segundos, solo al cerrar una sub-fase con cambio visible |
| D15 | Sin mandos disponibles | Soporte de mando probado con eventos sintéticos; prueba real aplazada |
| D16 | Sin segunda persona en el hito H3 | Se pasa con clumsy y 2 jugadores en un teclado; la prueba online real queda pendiente |
| D17 | Idioma de la interfaz | Español |
| D18 | Teclado | KB1 = WASD + F/G/H; KB2 = flechas + numérico 1/2/3 |
| D19 | Sustitutos | Blink → impulso aéreo si falla el teletransporte en 1e; plataformas atravesables fuera de v1 si fallan en 1e |

## Registro de decisiones técnicas (ADR)

Prevista: ADR-002 motor de físicas (1e).

### ADR-001 — Cómo se detectan los errores de Godot por línea de comandos (0d, 2026-10-07)

Medido con sondas temporales sobre Godot 4.7.2 en `--headless`:

| Caso | Exit code de Godot | Qué sale en el log | Quién lo marca rojo |
|---|---|---|---|
| GUT sin `--import` previo | **0** | `ERROR: Some GUT class_names have not been imported` | línea de error + falta `gut.xml` |
| Test que falla | 1 | `[Failed]` | exit + `failures` en `gut.xml` |
| Error de parseo en un script cargado en ejecución | **0** | `SCRIPT ERROR: Parse Error: …` y `ERROR: Failed to load script` | línea de error (y el harness sale con 2) |
| Error en ejecución (método sobre `null`) | el del vigilante (3) | `SCRIPT ERROR: Cannot call method … on a null value` | línea de error; la función se aborta y el escenario no termina |
| `push_error` con escenario que termina "bien" | **0** | `ERROR: …` | línea de error, aunque haya centinela `HARNESS_DONE ok` |
| Escena inexistente (`--scene`) | 1 | `ERROR: Failed loading scene` | exit + línea de error; **no** abre diálogo modal ni se cuelga |
| Proceso que no termina | — | — | timeout del wrapper: `taskkill /PID /T /F`, sin procesos vivos después |
| Escenario que no llama a `finish()` | 3 | `HARNESS_DONE fail: watchdog` | vigilante del harness a `max_ticks() + 600` |

Consecuencias:

- **El exit code de Godot no sirve como veredicto.** Verde = sin timeout **y** exit 0 **y** log existente **y** ninguna
  línea `^(SCRIPT ERROR|SHADER ERROR|ERROR):` **y** centinela (`HARNESS_DONE ok`, o `gut.xml` con tests ≥ 1 y fallos = 0).
- **`--import` no compila los scripts sin `class_name`**: pasa en verde con un error de parseo en `src/`.
  Lo cubre `tests/unit/test_scripts_compile.gd`, que carga todos los `.gd` de `src/`. Los de `tests/` fallan al correr GUT.
- `push_error` en código de juego hace fallar el gate: usarlo solo para errores reales, no como aviso.
- El lint usa comparación sensible a mayúsculas (`-cmatch`); si no, `input.x` casaría con la regla de `Input.`.

### ADR-003 — Umbral de separación de articulaciones del ragdoll (1c, 2026-10-07)

**Decisión de Erick:** pico ≤ 6 px, nunca más de 3 ticks seguidos por encima de 3 px, y ≤ 0.5 px en reposo.
Sustituye al "≤ 3 px" que el plan fijó sobre el papel.

Medido con Godot Physics 2D a 120 Hz, ragdoll pasivo cayendo 150 px sobre el suelo (impacto a ~575 px/s), 20 semillas:

- Pico entre 1.5 y 4.4 px, siempre en el tick del impacto (rodilla o codo) y durante 1 o 2 ticks; después vuelve a 0.
- En reposo: ≤ 0.014 px. Sin valores no finitos, sin contacto entre cuerpos propios, nadie bajo el suelo.
- No lo reducen: 32 iteraciones del solver en vez de 16, `default_constraint_bias` 0.4 en vez de 0.2, ni desactivar
  el CCD (resultado idéntico). Es el error de un tick del solver: a 575 px/s un cuerpo recorre 4.8 px por tick.

Consecuencias: el mismo criterio (6 px de pico) se usa en la prueba de knockback de 1i y en la matriz del spike 1e,
donde se mide también con Rapier 2D. Si Rapier lo baja de forma clara, cuenta como desempate, no como obligatorio.

**Anexo de 1i (2026-10-07), con Rapier 2D.** En el escenario `knockback`, lanzado al tope de velocidad (2600 px/s)
contra una pared o contra el suelo, el pico varía entre 1 y 5.8 px según la semilla (más de 70 corridas, siempre
por debajo de 6). No depende de forma clara de las iteraciones del solver, del extra de impacto, del giro ni de
bajar el tope a 1800–2200 px/s. A 1080 px/s el pico es ≤ 1.4 px. El criterio se cumple, pero con menos del 20 % de
margen en el caso extremo; pendiente de que Erick diga si prefiere subir el umbral de ese caso a 8 px.

### ADR-004 — Músculos y límites con PD implícito (1d, 2026-10-07)

**Problema.** El plan pedía un PD explícito (`τ = Kp·error − Kd·velocidad`) con ganancias normalizadas por la inercia
efectiva `I_eff` (el hueso más todo lo que cuelga de él) y daba por estable `S = ωn²·dt² + 4·ζ·ωn·dt ≤ 2`.
Medido en `pose_hold` (sin gravedad): el stickman diverge en menos de 1 s (37 rad/s de giro medio, articulaciones
separadas 380 px). La cuenta de estabilidad supone que el cuerpo que recibe el torque tiene inercia `I_eff`, pero su
inercia propia es mucho menor (muslo 90.7 frente a 696; pecho 363 frente a 3124) y las articulaciones de pivote no
acoplan la rotación: flotando o en el aire la ganancia real del lazo es hasta 8 veces la calculada.

**Decisión.** Mismas ganancias (`Kp = I_eff·ωn²`, `Kd = 2·ζ·I_eff·ωn`), pero el torque se resuelve de forma implícita
para un tick, usando como respuesta instantánea la inercia propia del cuerpo (más la del padre si recibe la reacción):

```
g      = (Kd·dt + Kp·dt²) · invI          invI = 1/I_hijo (+ 1/I_padre)
ω_fin  = (ω + Kp·error·dt·invI) / (1 + g)
τ      = (ω_fin − ω) / (dt · invI)
```

Con ganancias bajas equivale al PD clásico; con ganancias altas se convierte en un servo de velocidad con constante de
tiempo `2·ζ/ωn` (64 ms a 5 Hz). Es estable con cualquier ganancia (test con ×1, ×100 y ×10000).
El resorte de límite usa la misma fórmula con amortiguamiento crítico propio, activo solo fuera del rango.

**Resultado** (3 semillas, giro inicial aleatorio de hasta 6 rad/s por segmento): error medio 0.05 rad en el tick 120,
velocidad angular media 0.02 rad/s en reposo, 0.003 rad en la pose de pie, exceso máximo de límite 0.08 rad,
separación de articulaciones 0.42 px.

**Consecuencias.** `S` se conserva como comprobación de diseño (frecuencia alcanzable a 120 Hz), no como garantía de
estabilidad. Esto se parece al "plan B por velocidad angular" del plan, pero conserva la respuesta de PD cuando el
personaje está apoyado. `docs/TUNING.md` describe todavía la fórmula explícita en su bloque de código: manda este ADR.

### ADR-002 — Motor de físicas 2D: Rapier 2D 0.36.0 (1e, 2026-10-07)

**Decisión (confirmada por Erick):** el juego usa **Rapier 2D 0.36.0** (`physics/2d/physics_engine="Rapier2D"` en
`project.godot`). El addon va versionado en `addons/godot-rapier2d/` con solo el DLL de Windows x64 (12 MB).

Misma escena, mismo `data/stickman_config.tres`, 120 Hz, 3 semillas por prueba. A = Godot Physics 2D (por defecto),
B = Rapier 2D 0.36.0 (addon GDExtension, MIT). El motor se alterna con `tools/set_physics.ps1` (`override.cfg`).

| Prueba | Umbral | A: Godot Physics | B: Rapier 2D |
|---|---|---|---|
| `engine_probe`: corre el motor configurado | coincide | sí | sí (`PHYSICS ENGINE 2D: Rapier2D v0.36.0`) |
| `ragdoll_drop`: caída de 150 px, flojo | pico ≤ 6 px, reposo ≤ 0.5 | pico 1.5–4.4 px; reposo 0.01 | pico 0.4–0.8 px; reposo 0.01 (queda vibrando a ~2 px/s) |
| `pose_hold`: músculos sin gravedad | error ≤ 0.10 rad | 0.05 rad; articulaciones 0.42 px | 0.05 rad; articulaciones 0.02 px |
| `impulse_stress` pared a 1080 / 2600 px/s | pico ≤ 6 px | 1.5–1.8 / 5.2–5.7 px | 0.3–0.5 / < 1 px |
| `impulse_stress` suelo a 45° a 1080 / 2600 px/s | pico ≤ 6 px | **3.6–10.0 / 12.9–38.8 px (FALLA)**; un cuerpo llega a 3064 px/s | 0.3–0.6 / 0.7–1.0 px |
| `impulse_stress`: nadie atraviesa, tope de velocidad, lanzamiento exacto | 0 muestras; ≤ 3250 px/s; 97–101 % | pasa | pasa |
| `area_events`: hitbox a 1200 px/s contra hurtbox, y rayo contra áreas | 20 de 20 exactas ×2; rayo 2 de 2 | pasa | pasa |
| `respawn` × 50 | sin tirón, sin nodos de más, coste estable | pasa; 0.72 px; ~213 µs/tick | pasa; 0.40 px; ~236 µs/tick |
| `oneway`: subir a través, apoyarse, dejarse caer (7 ciclos) | 7 de 7 y 7 de 7 | pasa; 3.2–3.5 px | pasa; 0.4–0.6 px |

**Ajuste de Godot Physics para el choque oblicuo (2 sesiones, sin éxito).** Pico en px por semilla, casos
pared 1080 / pared 2600 / suelo 1080 / suelo 2600:

| Variante | Semilla 1 | Semilla 2 | Semilla 3 |
|---|---|---|---|
| base (16 iteraciones) | 1.6 / 5.2 / 8.5 / 38.8 | 1.8 / 5.2 / 10.0 / 12.9 | 1.5 / 5.7 / 3.6 / 34.6 |
| 32 iteraciones | 1.5 / 5.2 / 13.0 / 46.7 | 1.5 / 5.2 / 13.4 / 17.4 | 1.3 / 5.7 / 3.0 / 41.6 |
| 64 iteraciones | 1.5 / 5.2 / 13.8 / 44.9 | 1.5 / 5.2 / 12.6 / 21.3 | 1.3 / 5.7 / 2.8 / 38.1 |
| `default_constraint_bias` 0.5 | 1.9 / 5.2 / 9.0 / 39.0 | 1.4 / 5.2 / 10.1 / 11.3 | 1.4 / 5.8 / 3.7 / 34.6 |
| fricción 0.1 en todos los cuerpos | 2.4 / 7.0 / 8.7 / 38.9 | 2.3 / 6.9 / 10.1 / 9.1 | 2.3 / 8.2 / 7.4 / 34.7 |
| `Joint2D.bias` 0.9 | 2.2 / 5.7 / 9.5 / 39.5 | 2.4 / 5.7 / 10.1 / 10.3 | 2.6 / 6.3 / 3.8 / 34.6 |
| sin CCD (o CCD por forma: idéntico) | 6.7 / 17.1 / 2.6 / 6.0 | 8.1 / 15.9 / 1.4 / 9.6 | 6.2 / 15.1 / 5.3 / 9.8 |
| masas iguales (1.0) | 1.9 / 5.0 / 5.3 / 24.6 | 2.0 / 5.0 / 6.4 / 8.1 | 2.3 / 5.5 / 3.6 / 19.6 |

Ninguna variante deja los cuatro casos por debajo de 6 px.

**Segunda tanda (1e2).**

| Prueba | Umbral | A: Godot Physics | B: Rapier 2D |
|---|---|---|---|
| `pause`: 1 s de pausa en plena caída | sin moverse; misma velocidad; articulaciones ≤ 1 px | pasa (0 px; 0 px) | pasa (0 px; 0 px) |
| `teleport`: 6 saltos de 200 px, parado y a 300 px/s | error ≤ 8 px; articulaciones ≤ 6 px | pasa (0.01 px; 0.02 px) | pasa (0.01 px; 0 px) |
| `perf4`: 4 stickmen + 12 cuerpos, 3600 ticks | media ≤ 1.5 ms; p99 ≤ 4 ms | 0.60–0.69 ms; p99 0.9–1.1; articulaciones hasta 4.6 px | 0.74–0.83 ms; p99 1.0–1.4; articulaciones hasta 1.3 px |

**Lectura.** Regla del plan: Rapier solo si Godot Physics falla una prueba obligatoria tras 2 sesiones de ajuste y Rapier
las pasa todas. Godot Physics falla `impulse_stress` (el caso del knockback) y Rapier pasa las doce pruebas → Rapier 2D.

**Costes aceptados.**
- Dependencia de un addon de terceros en versión 0.x con publicaciones frecuentes: versión fijada y versionada en el
  repo; no se actualiza a mitad de fase. Si hubiera que volver a Godot Physics, `tools/set_physics.ps1 -Engine
  GodotPhysics2D` permite medirlo sin tocar el proyecto.
- ~20 % más de coste por tick (0.78 frente a 0.63 ms con la carga máxima; el presupuesto son 8.33 ms).
- En reposo el ragdoll flojo conserva ~2 px/s de velocidad residual (0.02 px por tick): no se aprecia en pantalla.
- Rapier evalúa las máscaras por par (colisiona si cualquiera de los dos enmascara al otro): las capas ya se diseñaron
  para eso (`docs/PLAN.md` 5.2). `physics/2d/solver/*` de Godot no le afecta; sus ajustes están en `physics/rapier/*`.
- Blink (teletransporte) es viable: se mantiene en el plan.

`engine_probe` es el primer escenario del gate: si el DLL no carga, Godot usaría su motor integrado sin avisar.

Notas: (1) la prueba de plataformas falló al principio en A por un fallo del escenario, no del motor: a 400 px/s el
cuerpo penetra ~3 px en el tick del primer contacto y la regla "todo el cuerpo por encima" apagaba la plataforma; se
arregló con histéresis (soltar solo a más de 24 px por debajo). Rapier no penetra. (2) Reasignar `collision_mask` en
cada tick no hace falta; `set_oneway_enabled` solo actúa al cambiar.

### ADR-005 — Ajustes obligatorios de ENet y de la red de Godot (2e1, 2026-10-07)

Tres comportamientos por defecto rompían la sincronización de ragdolls. Los tres se midieron con sondas en
`net_sync` y quedan fijados en `src/net/transports/enet_transport.gd` y `src/autoload/net_manager.gd`.

1. **El servidor ENet se crea sin número de canales** (`create_server(port, max_clients)`; el cliente igual).
   En Godot 4.7.2, pasar el número de canales hace que el servidor anuncie un ancho de banda de entrada de unos pocos
   bytes por segundo. Cada cliente, durante el segundo siguiente a conectarse, limita sus paquetes no fiables a ~1 de
   cada 32 (`PEER_PACKET_THROTTLE_LIMIT` = 1). Medido: el host recibía 121 de 152 snapshots y el títere se quedaba
   104 frames congelado. Sin el argumento, ENet reserva el máximo de canales y el límite no baja de 32.
2. **Limitador de paquetes no fiables de ENet desactivado** (`throttle_configure(5000, 32, 0)` en cada conexión).
   ENet descarta paquetes no fiables cuando el tiempo de ida y vuelta empeora; en localhost ese tiempo oscila entre 0 y
   8 ms con cada frame y el limitador ya había bajado a 30 antes de recibir tráfico. A 30 paquetes de 75 B por
   segundo no hay nada que proteger.
3. **`SceneMultiplayer.server_relay = false`** y `NetManager` no envía a peers cuya conexión ya está cerrada
   (`Transport.is_peer_connected`). Con el reenvío automático, si dos clientes se van en el mismo instante el host
   intenta avisar al segundo de la salida del primero y Godot registra `Unable to send packet on channel 0`.
   Consecuencia: un cliente solo conoce al host (peer 1); todo lo demás lo reenvía el juego, como ya decía el diseño.

No cambiar ninguno de los tres sin repetir `net_sync/basic` y `net_sync/three` varias veces seguidas.

### ADR-006 — Las caídas bruscas las detecta el juego, no solo ENet (2f, 2026-10-07)

**Problema.** El plan pide que, si un cliente muere sin despedirse, el host lo quite en ≤ 6 s. Solo con el tiempo de
espera de ENet (límite 32, 3000-8000 ms, fijado en 2a) se midió, matando el proceso con `taskkill` en localhost:
host que pierde a un cliente 5.76-5.90 s (4 ejecuciones); cliente que pierde al host 5.40-5.92 s (4 ejecuciones).
Pasa, pero con un 2-4 % de margen. Y no es casualidad: ENet reintenta un paquete fiable doblando la espera y solo
corta en uno de esos reintentos (el sexto, a 63 veces su tiempo de reenvío, que sale del ping medido; o el
siguiente si aún no pasaron 3 s). Según ese tiempo de reenvío, el corte cae en cualquier punto entre 3 y más de
6.5 s. (Esto último es lectura del código de ENet, no una medida: solo se midió el caso de localhost.)

**Decisión.** `NetManager` lleva su propia cuenta (`SilenceWatch`): 4 s sin recibir nada de un peer = caído. En
una sesión siempre hay tráfico (ping cada 0.5 s en cada sentido), así que 4 s son ocho pings seguidos sin llegar.
Vale igual para cualquier transporte futuro (Steam, EOS). Los ajustes de ENet no se tocan y siguen de respaldo.
Medido después: 3.99-4.00 s en los dos sentidos (10 ejecuciones), un 33 % por debajo del límite.

Junto a esto, un tope de 8 s para conectar (`CONNECT_TIMEOUT_MS`): sin él, `join` contra una dirección donde nadie
escucha seguía "conectando" pasados 10 s (medido; no se esperó a ver cuánto más tardaba ENet en rendirse).

**Costes aceptados.** Un proceso que se quede parado más de 4 s en plena partida (carga larga, depurador) pierde la
sesión; con ENet solo ya la perdía a los pocos segundos. Quien se queda parado no expulsa a los demás al volver (su
propio parón no cuenta como silencio ajeno). `host_closed` no distingue "cerró" de "dejó de responder".

### ADR-007 — Reintento de pares de red intermitentes en el gate (decisión de Erick, 2026-10-14)

**Problema.** Los pares de red del gate (M2) corren en tiempo real, uno tras otro, y el gate se paraba en el primer
fallo. Con ~130 pares (más de una hora en serie), un par que falla de vez en cuando por una carrera de la propia
prueba (no del juego) tira el gate entero. Si cada par falla por azar con probabilidad p, un gate limpio sale con
probabilidad P = (1 − p)^N: con N = 130 pares y p = 1 % es 0.99^130 ≈ 27 %; con p = 0.5 %, ≈ 52 %. Hoy pasó seis
veces seguidas y en las seis el par pasaba al repetirlo. Además, repetir el par sobrescribía sus logs
(`.out\logs\net_<escenario>_<caso>.*` y `.out\net\…`) y así se perdieron los de un fallo.

**Decisión.** Solo para M2 (import, lint, formato, GUT y M1 son deterministas y siguen parando al primer fallo, sin
reintentos):

1. M2 no se para en el primer fallo: corre todos los pares y anota los que fallan.
2. Antes de repetir nada, los logs de cada par fallido (todo `net_<escenario>_<caso>.*` en `.out\logs\` y
   `.out\net\`, más la salida del lanzador) se guardan en `.out\failures\<fecha-hora>_<escenario>_<caso>\`. Los
   fallos de M1 guardan sus logs igual, aunque no se reintentan.
3. Al terminar M2, cada par fallido se repite 5 veces seguidas, solo (M2 es serie y no hay nada en paralelo). Si
   alguna de las 5 falla es un **fallo real** (el gate falla; los logs de cada repetición fallida se guardan también).
   Si pasan las 5 es un **intermitente**: cuenta como OK, pero la línea final lo nombra.
4. Tope: más de 2 intermitentes en un mismo gate y el gate falla igualmente (`demasiados intermitentes`).
   Corolario: si en la primera pasada fallan más de 2 pares, el gate ya es FAIL pase lo que pase (o alguno es real,
   o hay más de 2 intermitentes), así que no se repite nada: se guardan los logs de cada fallo y acaba con
   `Gate: FAIL en M2: <n> pares fallan en la primera pasada (sin repetir) | …`. Con 1 o 2 fallos iniciales, todo igual.
5. La línea final sigue siendo la última y la que va en los commits. Sin intermitentes es idéntica a la de antes
   (`Gate: import OK | lint OK | fmt OK | gut N/N | M1 x/x | M2 y/y`); con ellos acaba en
   `M2 y/y (intermitentes: escenario/caso 5/5, …)`; con un fallo real, `Gate: FAIL en M2 escenario/caso (falla al
   repetir: k de 5) | …`.
6. Cada intermitente y cada fallo real quedan con sus tiempos en `.out\gate_times.txt` y en el resumen acumulativo
   `.out\failures\resumen.txt`.

**Por qué no esconde nada.** Los intermitentes se nombran en la línea final y quedan en el resumen con sus logs; un
par que falla de verdad (o que falla aunque sea una de las 5 repeticiones) tira el gate; y con más de 2 en un mismo
gate también, porque un puñado de pares inestables a la vez ya no es "mala suerte" sino un problema por mirar.
Los umbrales de las pruebas no se tocan.

**Costes aceptados.** Un gate con fallos reales tarda más (5 repeticiones por par fallido, hasta 90-180 s cada
una). Un fallo del juego que ocurra de verdad una vez de cada seis ejecuciones pasaría 5 repeticiones el 40 % de
las veces y saldría como intermitente (de ahí el nombre en la línea final y el tope de 2). Para probar el propio
gate sin tocar el juego, `run_net_pair.ps1 -SimulateFail` y la variable `SB_GATE_TEST_FAIL` (ver la cabecera de
`tools\gate.ps1`).

## ADR-008: Epic Online Services con la parte nativa de EOSG (2026-10-18, sub-fase 11b)

**Decisión de Erick (2026-10-18):** el juego por internet va por **EOS** (gratis), no por Steam (100 USD).

**Qué se trae.** EOSG 2.3.1 (MIT, 3ddelano; la 2.3.1 arregla la carga en Godot 4.7), **solo la parte nativa**:
`eosg.gdextension`, `bin/windows/` (la librería de EOSG, `EOSSDK-Win64-Shipping.dll` y `xaudio2_9redist.dll`; sin el
`.pdb` de 11 MB), `LICENSE.md` y `README.md`. **No** se traen `eos.gd`, `heos/*.gd`, `runtime.gd` ni el plugin del
editor: el plugin registra 10 autoloads (uno de ellos llama a EOS en cada frame) y `eos.gd` (140 KB, sin tipos) usa
el autoload `EOSGRuntime` 218 veces, así que sin ellos no compila y el import escribiría errores en cada corrida.

**Cómo se usa.** `src/net/transports/eos_service.gd` habla con el singleton nativo `IEOS` por su nombre (regla 11 de
la Fase 11: ninguna referencia estática a clases del addon) y le pasa objetos propios, tipados, con las mismas
propiedades que las clases de opciones de `eos.gd`. Solo se toca el SDK si alguien llama a `start()`: el juego, las
pruebas y el gate van igual que sin EOS. Entrada anónima con el Device ID del PC (EOS Connect): el jugador no
necesita cuenta de Epic.

**Credenciales.** `data/eos/credentials.cfg` (no se versiona; plantilla `credentials.example.cfg`), las escribe
Erick con los datos de su producto en el Epic Developer Portal. Se exporta dentro de la build: un juego cliente de
EOS lleva su Client ID (política Peer2Peer, sin permisos de servidor).

**Costes aceptados.** La build crece unos 21 MB (la DLL del SDK). Al actualizar EOSG hay que volver a mirar los
nombres de las propiedades de las opciones en su `eos.gd`. Publicar con EOS pide cumplir las pautas de Epic y tener
una política de privacidad (antes de la 11d).

## ADR-009: publicar en itch.io con butler (2026-10-19, sub-fase 11d)

**Decisión de Erick (2026-10-18/19):** el juego se publica en **itch.io** (gratis) con el nombre Super Stick Brawl.

**Cómo.** Las builds se suben con **butler 15.32.0**, la herramienta oficial de itch.io (`.tools\butler\`, fuera del
repo), mediante `tools\publish_itch.ps1`, que solo sube un commit concreto (repo sin cambios sin commit y build
posterior al último commit), al canal `windows`, con la versión `config/version` + el commit. La sesión de butler
la abre Erick (`butler login`, en el navegador); el script nunca pide ni escribe claves. butler sube solo lo que
cambia entre builds.

**La página** la crea y gestiona Erick, en borrador hasta completar la lista de `docs/ITCH.md` (marcas, política de
privacidad para EOS, sandbox de desarrollo en Epic). El texto de la página y el borrador de la política de
privacidad (`docs/PRIVACIDAD.md`) están en el repo.

**Versión.** La primera build publicada es la **0.1.0** (`config/version`); `Protocol.VERSION` (20) es aparte y solo
cambia con la red.

## ADR-010b: las trampas pueden matar (2026-10-24, sub-fase P7)

**Decisión de Erick (2026-10-24):** caer en una trampa castigaba muy poco (10-15 %). En el original casi todas matan.
Eligió un término medio ("mixto"): **la lava, los dos láseres y las paredes que aplastan matan al tocarlos**; los
pinchos, la sierra y la bola de pinchos hacen mucho más daño (35, 30 y 40 %) y lanzan más, de modo que sacan del nivel
a partir del ~80 % y no con menos del 30 %. Los jefes del lore no cambian aquí (van en P8).

**Sustituye** a lo que decía el plan (5.6/5.7 y `trap.gd`): "una trampa nunca mata por sí sola".

**Cómo.** El PC de la víctima detecta el toque como siempre, pero no lo predice; el host lo valida y decide el KO
(`MatchReferee.host_trap_ko`, causa `KoCause.TRAP`, `Protocol.VERSION` 24). El KO se acredita a quien golpeó a la
víctima hace poco, como cualquier KO. El escudo no salva de una trampa mortal. Las paredes avisan antes de cerrarse:
los dientes parpadean en rojo y tiemblan, y el hueco se marca en rojo.

## ADR-010c: los guardianes cambian de fase con el tiempo y castigan más (2026-10-25, sub-fase P8a)

**Decisión de Erick (2026-10-24):** los jefes del lore (tema Jefes, 160-163) tienen **tres fases según la hora de la
ronda: 0-40 s, 40-80 s y de 80 s en adelante**. Cada fase va más rápida (la vuelta del patrón dura 1, 0,85 y 0,7
veces `period_ms`), lleva los ojos y un aura del color de la fase (naranja, rojo) y el cambio se anuncia con un
destello y un rugido. Sus golpes castigan mucho más (25-30 %) pero **no matan al tocarlos**: sacan del nivel desde
~75 % y nunca con menos del 30 %. Lo mortal llega en P8b, con un ataque nuevo por guardian que mata en la fase 3.
P8 se partió en dos (P8a fases y castigo, P8b ataques nuevos), también por decisión de Erick.

**Cómo.** Todo sigue siendo función pura de la hora de la ronda (`MechBoss.get_stage_at`, `get_turn_at`): el host y
los clientes calculan lo mismo sin enviar nada; `Protocol.VERSION` 25 porque una build vieja calcularía otro patrón.
Una fase nueva empieza con la primera vuelta que arranca a partir de los 40 s (o los 80 s): ninguna vuelta se corta
a medias, así que la fase 3 puede llegar hasta una vuelta más tarde (con 4000 ms, a los 80,8 s). Los avisos duran
lo mismo en todas las fases (solo se acorta la espera entre ataques) y, mientras avisa, cada guardian marca en rojo
dónde va a pegar. El golpe de un guardian aturde como el de un jugador (la fórmula, hasta 1,2 s), no con el tope
de 0,3 s de las trampas fijas: con ese tope nadie lanzado de lado salía del nivel.

## ADR-010d: un ataque nuevo por guardián, mortal en la fase 3 (2026-10-25, sub-fase P8b)

**Decisión de Erick (2026-10-24/25):** cada guardián del trono tiene un ataque nuevo con aviso. Desde la fase 2
(ADR-010c) las vueltas del patrón alternan el ataque de siempre y el nuevo; en la fase 2 el nuevo castiga como el
de siempre (25-30 %) y en la **fase 3 mata al tocarlo**, como la lava (P7). El de siempre nunca mata.

| Guardián | Ataque nuevo | Aviso | Cómo se esquiva |
|---|---|---|---|
| Portero | lluvia de rocas: tres rocas caen del techo en sitios fijos | cuadros rojos en el suelo 900 ms antes | apartarse |
| Armadura | tajo bajo: la espada vuela a ras de suelo | franja roja baja 700 ms antes | saltando |
| Bufón | bomba gigante: una sola, con el doble de radio | círculo rojo grande mientras vuela (900 ms) | alejarse |
| Trono | rayo de los ojos a la altura del pecho, a los dos lados | línea roja 900 ms antes | saltando o en una plataforma |

**Cómo.** Sigue siendo función pura de la hora de la ronda: las vueltas impares desde la fase 2 son del ataque
nuevo (`MechBoss.is_new_attack_at`) y matar depende de la hora del toque (`Trap.is_lethal_at`): el PC de la víctima
no predice el lanzamiento de un toque mortal y el host decide el KO con la hora del aviso (`MatchReferee.host_trap_ko`,
`KoCause.TRAP`). El escudo no salva. `Protocol.VERSION` 26.

## ADR-011: las partidas se encadenan sin volver a la sala (2026-10-26, sub-fase P10)

**Pedido de Erick (lista de P6a):** "partidas que se encadenan al siguiente nivel sin volver al menú, con cada
jugador apareciendo cerca de donde quedó".

**Cómo.** Al acabar una partida (MATCH_END, con los resultados y la ceremonia de siempre) el host no vuelve a la sala:
empieza la siguiente partida en el nivel siguiente (el de la regla del lobby; sin ella, el siguiente de la lista) con
los mismos jugadores. Cada uno aparece en el punto de aparición libre más cerca de su sitio a lo ancho del nivel
anterior (`RoundFlow.get_carried_spawn`). Se vuelve a la sala si quedan menos jugadores de los necesarios o si alguien lo
pide con "Salir al lobby" (`host_end_match` con `to_lobby`). Lo decide el host: los clientes siguen lo que anuncia.

**Alcance.** `RoundFlow.chain_matches` lo enciende Main al jugar; con `--scenario` queda apagado salvo que el escenario
lo encienda (24 escenarios esperan volver a la sala). Consecuencia: el final oculto, que sale "al volver al lobby",
sale cuando se sale a la sala.
