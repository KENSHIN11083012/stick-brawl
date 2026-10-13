# Teoría de Decisiones en Stick Brawl

Dónde y cómo aplica el juego los métodos de la asignatura **Teoría de Decisiones** (proyecto de aula). Sirve para la
sustentación: cada tema del programa tiene aquí lo que hace el juego con él, el archivo y la función donde está, y
los pasos para verlo funcionando.

Todo vive en `src/decision/` (más el panel, `src/ui/analysis_panel.gd`). **No hay bots**: el juego no decide por
ningún jugador. Lo que hace es *observar* la partida y aplicarle los métodos del curso en tiempo real. **Nada nuevo
viaja por la red** (`Protocol.VERSION` no cambia): cada proceso calcula con lo que ya tiene.

## 1. Cómo verlo (30 segundos)

1. `play.cmd` (o `host.cmd` y `join.cmd`), y empezar una partida de dos o más jugadores.
2. **F2** abre el panel de análisis; cada pulsación pasa a la página siguiente y la quinta lo cierra. Funciona en
   plena partida, en la pantalla de resultados y en la sala después (se queda con la última partida).

| Página | Qué enseña | Unidad |
|---|---|---|
| 1 | Cadena de Markov de las **acciones** de cada jugador: matriz de transición estimada mientras juega, predicción de la acción siguiente, acierto, predicción a 3 pasos y distribución a la larga | 4 |
| 2 | La **partida** como cadena de Markov absorbente: estado (vidas), transición (quién sufre el siguiente KO), **probabilidad de victoria** e historial KO a KO | 4 |
| 3 | El enfrentamiento **atacar / cubrirse / esperar** como juego de suma cero: matriz de pagos con los datos de la partida, dominadas, punto de silla, mezcla óptima, valor del juego y comparación con lo que jugó cada uno | 3 |
| 4 | La decisión de cada finalista con **Wald, Maximax, Hurwicz, Savage, Laplace, máxima posibilidad y Bayes**, valor de la información perfecta, probabilidades **a posteriori**, árbol de decisión, **utilidad** y equivalente cierto | 1 y 2 |

Además, en la pantalla de resultados sale una línea pequeña: *probabilidad de victoria antes del último KO*.

Sin nadie delante: `tools\run_scene.ps1 -Scenario decision -Seed 101 -Visual` (semillas 101 a 104: las cuatro
páginas; 105: los resultados). Las capturas quedan en `.out\shots\scene_decision_s10N_visual.png`.

## 2. Tema del programa → qué hace el juego → dónde → cómo verlo

| Tema | Qué hace el juego con él | Archivo y función | Cómo verlo | Test |
|---|---|---|---|---|
| **U1.** Planteamiento del problema | Alternativas = lo que puede jugar un jugador (atacar, cubrirse, esperar); estados = lo que hace el rival; pagos = daño neto medio medido en la partida | `decision_advice.gd` `analyze()`; `game_report.gd` `build()` | F2, página 4, cabecera de cada bloque | `test_game_report.gd` |
| U1. Criterio de pago máximo (maximin) | La alternativa cuyo peor pago es el mayor | `payoff_matrix.gd` `maximin_payoff()` (= `wald()`) | Página 4, fila "Wald" | `test_payoff_matrix.gd` |
| U1. Criterio de máxima posibilidad | Se mira solo lo que más hace el rival y se elige lo que mejor paga contra eso | `payoff_matrix.gd` `maximum_likelihood()` | Página 4, fila "Maxima posibilidad" | `test_payoff_matrix.gd` |
| U1. Regla de decisión de Bayes | Pago esperado de cada alternativa con el a priori = mezcla real del rival; coincide con la *mejor respuesta* del informe de juegos | `payoff_matrix.gd` `bayes()` | Página 4, fila "Bayes"; página 3, "mejor respuesta" | `test_payoff_matrix.gd`, `test_game_report.gd` |
| U1. Pago esperado con información perfecta y VEIP | Lo que valdría saber de antemano qué va a hacer el rival | `payoff_matrix.gd` `perfect_information()` | Página 4, "con informacion perfecta ... VEIP" | `test_payoff_matrix.gd` |
| U1. Probabilidades a posteriori | "Experimento": mirar qué hizo el rival en el cruce anterior. Verosimilitudes estimadas de la partida; a posteriori por Bayes | `bayes_posterior.gd` `compute()`, `update()`; `decision_advice.gd` `estimate_likelihood()` | Página 4, líneas "venia de ... [post. ...]" | `test_bayes_posterior.gd`, `test_game_report.gd` |
| U1. Árbol de probabilidad | Conjuntas, marginales de cada hallazgo y a posteriori | `bayes_posterior.gd` `compute()` (`joint`, `marginal`, `posterior`) | Página 4: el % entre paréntesis es la marginal | `test_bayes_posterior.gd` |
| U1. Árboles de decisión | Decidir si se mira o no → azar (qué se ve) → decisión (qué jugar) → azar (qué hace el rival) → pago; evaluación hacia atrás y trayectoria óptima | `decision_tree.gd` `evaluate()`; `decision_advice.gd` `build_tree()` | Página 4, "arbol de decision: valor ..." y su primera rama | `test_decision_tree.gd` (Goferbroke completo) |
| **U2.** Wald, Maximax, Hurwicz, Savage, Laplace | Los cinco, sobre la misma matriz, sin usar probabilidades | `payoff_matrix.gd` `wald()`, `maximax()`, `hurwicz()`, `savage()` (+ `regret_matrix()`), `laplace()`; `decide()` los despacha | Página 4, tabla de criterios | `test_payoff_matrix.gd` |
| U2. Función de utilidad | Utilidad exponencial con tolerancia al riesgo R; elección por utilidad esperada de un jugador con aversión (R = 10) y con propensión (R = −10), con el equivalente cierto | `utility_function.gd` `utility()`, `certainty_equivalent()`, `choose()` | Página 4, líneas "utilidad con aversion / propension" | `test_utility_function.gd` |
| U2. Curva de indiferencia monetaria | Probabilidad de indiferencia entre un pago seguro y la lotería "mejor pago / peor pago" (método de la lotería equivalente) | `utility_function.gd` `indifference_probability()`, `indifference_curve()` | Página 4, línea "indiferencia" (un punto de la curva) | `test_utility_function.gd` |
| **U3.** Juegos de suma cero | Atacar / cubrirse / esperar entre los dos finalistas; pago = daño neto del primero (lo que gana uno lo pierde el otro) | `encounter_log.gd` (los cruces), `game_report.gd` `build()` | Página 3, matriz | `test_encounter_log.gd`, `test_game_report.gd` |
| U3. Estrategias puras | Punto de silla: maximin = minimax | `zero_sum_game.gd` `find_saddle()` | Página 3, "PUNTO DE SILLA" | `test_zero_sum_game.gd` |
| U3. Estrategias mixtas | Mezcla óptima de cada jugador y valor del juego; comparación con la mezcla real | `zero_sum_game.gd` `solve()`, `solve_2x2()`, `row_guarantee()` | Página 3, "MEZCLA OPTIMA", "VALOR DEL JUEGO", "LO QUE JUGARON" | `test_zero_sum_game.gd` |
| U3. Estrategias dominadas | Eliminación iterada (estricta y débil) | `zero_sum_game.gd` `eliminate_dominated()` | Página 3, "DOMINADAS" | `test_zero_sum_game.gd` |
| **U4.** Cadenas de Markov | (a) las acciones de cada jugador; (b) la partida por vidas | `action_predictor.gd`; `match_chain.gd`; biblioteca `markov_chain.gd` | Páginas 1 y 2 | `test_action_predictor.gd`, `test_match_chain.gd`, `test_markov_chain.gd` |
| U4. Estimación de la matriz de transición | Conteos de cambios de acción con suavizado; conteos de KO con a priori | `markov_chain.gd` `estimate()`; `action_predictor.gd` `get_matrix()`; `match_chain.gd` `next_ko_distribution()` | Página 1, la tabla P; página 2, columna "sig. KO" | los tres de arriba |
| U4. Chapman-Kolmogorov (n pasos) | Qué hará el jugador dentro de 3 cambios de acción: fila de P³ | `markov_chain.gd` `n_step()`, `distribution_after()`; `action_predictor.gd` `get_distribution_after()` | Página 1, "en 3 cambios" | `test_markov_chain.gd` (`test_chapman_kolmogorov_equations`) |
| U4. Clasificación de estados | Absorbentes ("queda uno") y transitorios en la cadena de la partida; clases, recurrencia y periodo en la biblioteca | `markov_chain.gd` `classify()`; `match_chain.gd` `build()` | Página 2, "estados desde aqui: N (a absorbentes, t transitorios)" | `test_markov_chain.gd`, `test_match_chain.gd` |
| U4. Propiedades (estacionaria, absorción) | Distribución estacionaria de las acciones ("a la larga"); probabilidades de absorción = probabilidad de victoria; KO esperados que faltan | `markov_chain.gd` `stationary()`, `absorption()` | Página 1, "a la larga"; página 2, "P(victoria)" y "KO que se espera que falten" | `test_markov_chain.gd` |
| **Proyecto predictivo con cadenas de Markov** | Predice la acción siguiente de cada jugador y mide su acierto; predice quién gana y lo actualiza en cada KO | `decision_tracker.gd` | Página 1, "acierto: x de y"; página 2 y la línea de resultados | `test_decision_tracker.gd`, escenario `decision` |

## 3. Unidad 1: teoría de la decisión

Matriz de pagos `a[i][s]` (alternativa `i`, estado `s`) y probabilidades a priori `p[s]`.

- **Pago máximo (maximin):** `max_i min_s a[i][s]`.
- **Máxima posibilidad:** `s* = argmax p[s]`; se elige `argmax_i a[i][s*]`.
- **Regla de Bayes:** `VE[i] = Σ_s p[s]·a[i][s]`; se elige el mayor.
- **Información perfecta:** `PEIP = Σ_s p[s]·max_i a[i][s]`; `VEIP = PEIP − max_i VE[i]` (nunca negativo).
- **A posteriori:** con `P(f|s)` = verosimilitud del hallazgo `f`: conjunta `P(s,f) = p[s]·P(f|s)`, marginal
  `P(f) = Σ_s P(s,f)`, a posteriori `P(s|f) = P(s,f) / P(f)`. Pago esperado con el experimento:
  `Σ_f P(f)·max_i Σ_s P(s|f)·a[i][s]`; su valor es eso menos `max_i VE[i]`.
- **Árbol de decisión:** hoja = su pago; nodo de azar = `Σ p·(ganancia de la rama + valor del hijo)`; nodo de
  decisión = el mayor de `(ganancia de la rama + valor del hijo)`. La trayectoria óptima sigue la mejor rama de cada
  decisión.

En el juego: alternativas y estados son atacar / cubrirse / esperar; el a priori es la mezcla real del rival; el
"experimento" es mirar qué hizo el rival en el cruce anterior (verosimilitudes `P(venía de f | ahora juega s)`
estimadas con las parejas de cruces seguidos de la partida y suavizado de Laplace).

Ejemplo de los tests (Goferbroke, Hillier y Lieberman): Bayes perfora (100 frente a 90), VEIP = 142.5, con el
sondeo 153 (vale 53), árbol completo 123 con el coste de 30: "hacer el sondeo; si sale desfavorable vender, si
favorable perforar".

## 4. Unidad 2: incertidumbre y utilidad

- **Wald:** `max_i min_s a[i][s]`. **Maximax:** `max_i max_s a[i][s]`.
- **Hurwicz:** `max_i [α·max_s a[i][s] + (1−α)·min_s a[i][s]]`, con α = 0.5 en el panel.
- **Savage:** arrepentimiento `r[i][s] = max_k a[k][s] − a[i][s]`; `min_i max_s r[i][s]`.
- **Laplace:** `max_i (1/n)·Σ_s a[i][s]`.
- **Utilidad exponencial:** `U(x) = R·(1 − e^(−x/R))`. R > 0 aversión, R < 0 propensión, R = 0 neutral (`U(x) = x`).
  **Equivalente cierto:** `EC = −R·ln(1 − UE/R)` con `UE = Σ p·U(x)`. **Prima de riesgo:** `VE − EC`.
- **Curva de indiferencia:** para un pago seguro `x` entre el peor y el mejor resultado, la probabilidad `p` con la
  que da igual `x` que la lotería "mejor con p, peor con 1−p": `p = (U(x) − U(peor)) / (U(mejor) − U(peor))`.

Ejemplo de los tests: lotería "100 con 0.5, 0 con 0.5"; con R = 100, EC = 37.99 (prima 12.01); con R = −100,
EC = 62.01; neutral, 50.

## 5. Unidad 3: teoría de juegos

**El juego.** Dos jugadores; cada uno elige atacar, cubrirse o esperar. Un **cruce** (`encounter_log.gd`) se abre
cuando, estando a menos de 220 px y sin aturdir, alguno empieza a atacar o levanta el escudo (o cuando entra un golpe
entre los dos). Dura 1 s. La estrategia de cada uno es lo primero que hace en los 0.25 s iniciales (nada = esperar)
y el pago es el **daño neto** del primero (el que hace menos el que recibe) en ese segundo, que alcanza para que
cuente el castigo: el bloqueado pasa 0.5 s sin poder atacar y quien gastó el escudo en vano, 1 s sin él. Un segundo
entero los dos quietos a distancia de pelea cuenta como un cruce (esperar, esperar) de pago 0.

**La matriz.** `A[e1][e2]` = media del daño neto del primero en los cruces (e1, e2). Una casilla sin cruces lleva su
valor **nominal**, de los datos del juego (jab = 5 %), y va marcada con `*`:

| | rival ataca | rival se cubre | rival espera |
|---|---|---|---|
| atacar | 0 | −5 | +5 |
| cubrirse | +5 | 0 | −5 |
| esperar | −5 | +5 | 0 |

Nominalmente es un piedra-papel-tijera: sin punto de silla, mezcla óptima 1/3 de cada una, valor 0.

**Solución** (`zero_sum_game.gd`):
- *Dominadas:* una fila está dominada por otra que paga al menos lo mismo en todas las columnas; una columna, por
  otra que paga como mucho lo mismo en todas las filas. Se eliminan de una en una hasta que no queda ninguna.
- *Punto de silla:* casilla que es el mínimo de su fila y el máximo de su columna; existe si y solo si
  `max_f min_c = min_c max_f`.
- *2 × 2 sin silla* `[[a, b], [c, d]]`: `D = a − b − c + d`, `p = (d − c)/D`, `q = (d − b)/D`, `v = (ad − bc)/D`.
- *m × n:* si no hay silla se enumeran las submatrices cuadradas (teorema de Shapley y Snow: hay una solución óptima
  básica apoyada en una submatriz cuadrada M no singular con `v = 1/(1ᵀM⁻¹1)`, `x = v·1ᵀM⁻¹`, `y = v·M⁻¹1`), se
  resuelven esos dos sistemas lineales y se acepta la primera que cumple, en el juego **entero**, el certificado
  minimax: `min_c (xA)_c ≥ v` y `max_f (Ay)_f ≤ v`. Antes se suma una constante para que el valor sea positivo. Es
  exacto salvo redondeo y no necesita programación lineal; se limita a 6 estrategias por jugador (923 submatrices).
  Probado con los ejemplos de Hillier, piedra-papel-tijera (normal y con pesos), 80 juegos al azar de hasta 5 × 5
  que pasan el certificado y 60 juegos 2 × 2 contra la fórmula cerrada.

**Comparación.** Mezcla real = qué parte de sus cruces jugó cada estrategia. Con ella: `x̂Aŷ` (pago esperado),
`min_c (x̂A)_c` (lo que se aseguraba el primero: nunca más que el valor del juego), `max_f (Aŷ)_f` (lo más que dejaba
ganar el segundo) y la mejor respuesta pura de cada uno a la mezcla del otro.

**Más de dos jugadores.** Se llevan los cruces de todas las parejas, y el informe es el de los dos **finalistas**: el
ganador y el último eliminado (mientras la ronda no está decidida, los dos con más probabilidad de ganar).

## 6. Unidad 4: cadenas de Markov

**Acciones de un jugador** (`action_states.gd`, `action_predictor.gd`). Seis estados, con lo que cualquier proceso
ve de cualquier jugador (propio o títere): quieto, mover, aire, atacar, cubrir, aturdido. Es la cadena de los
*cambios* de acción: solo se anota una transición cuando el jugador pasa a hacer otra cosa (la diagonal vale 0), y
una acción tiene que durar 4 ticks para contar.

- Estimación: `P[a][b] = (cuenta[a][b] + 0.5) / (total de la fila a + 2.5)` fuera de la diagonal.
- Predicción a un paso: la acción más frecuente tras la actual. **Acierto** = predicciones acertadas / puntuadas (la
  predicción se hace al entrar en una acción, con lo aprendido hasta entonces, y se puntúa al salir; al azar sería
  el 20 %).
- A n pasos (Chapman-Kolmogorov): `P(n) = Pⁿ`, `P(m+n) = P(m)·P(n)`; el panel enseña la fila de `P³`.
- Estacionaria: `π = π·P`, `Σπ = 1` (sistema lineal).

**La partida** (`match_chain.gd`). Estado = vidas de cada jugador. Un paso = un KO. Estados con un solo jugador con
vidas: absorbentes; los demás: transitorios (las vidas solo bajan).

- Transición: el siguiente KO lo sufre `i` con `q_i = peso_i / Σ pesos de los vivos`, `peso_i = 2 + KO sufridos por i`
  (estimador por conteos con suavizado aditivo: al empezar todos pesan 2 y la partida está igualada).
- Probabilidad de victoria = probabilidad de absorción en "solo queda `i`": con Q (transitorios → transitorios) y R
  (transitorios → absorbentes), `N = (I − Q)⁻¹` (matriz fundamental), `B = N·R`, pasos esperados `t = N·1`. Con más
  de 32 estados se usa el análisis del primer paso, `b(s) = Σ q_i·b(s con una vida menos para i)`, que es el mismo
  sistema `(I − Q)B = R` resuelto por sustitución (es triangular). Los tests comprueban que los dos caminos dan lo
  mismo.
- A mano (1 contra 1 a 3 vidas): al empezar 0.5; si B sufre el primer KO, vidas (3, 2) y pesos (2, 3):
  `1 − (0.4⁴ + 4·0.6·0.4³) = 0.8208`; con (3, 1) y pesos (2, 4): `1 − (1/3)³ = 26/27`; con (2, 1) y pesos (3, 4):
  `1 − (3/7)² = 40/49`.
- Límite: la cadena no sabe del reloj. Si la ronda acaba por tiempo, se anota el resultado tal como fue.

Lo que entra (vidas) está en `MatchState` igual en todos los procesos y la cuenta es determinista: **host y clientes
obtienen el mismo historial** sin que viaje nada (lo comprueba el caso de red `decision/basic`). Las cadenas de
acciones y los cruces sí pueden diferir un poco entre procesos: a un jugador de otro PC se le ve con el retraso de
su títere.

## 7. Una partida de ejemplo (escenario `decision`, semilla 1)

Dos jugadores, Ana y Luis, a 3 vidas, movidos por guion. Siete cruces en la primera vida y cuatro KO (Luis, Ana,
Luis, Luis).

- **Predictor de acciones:** Ana 30 de 54 y Luis 28 de 50; en total 58 de 104 = **55.8 %** (al azar, 20 %).
- **Probabilidad de victoria de Ana:** 0.5 → 0.8208 → 0.5 → 0.8163 → 1 (las cuatro calculadas a mano). En los
  resultados: "probabilidad de victoria antes del ultimo KO: Ana 82 %  Luis 18 %".
- **Matriz de pagos** (Ana en filas; `*` nominal), 7 cruces y 6 casillas con datos:

  | | Luis ataca | Luis se cubre | Luis espera |
  |---|---|---|---|
  | atacar | 0 (1) | −5 (1) | +9 (2) |
  | cubrirse | +5 * | 0 * | −5 (1) |
  | esperar | −5 (1) | +5 * | 0 (1) |

  Sin dominadas ni punto de silla (maximin −5, minimax +5). **Mezcla óptima** de Ana (15, 23, 19)/57 = 26 % / 40 % /
  33 %; de Luis (19, 23, 15)/57; **valor del juego 20/57 = +0.35** para Ana (resuelto a mano: `xA = v` y `Ay = v`).
  Mezclas reales: Ana 57 % / 14 % / 29 % y Luis 29 % / 14 % / 57 %; con ellas Ana sacaba +2.12 de media esperada,
  pero su mezcla solo le aseguraba −1.43 (cedía 1.78 frente al óptimo).
- **Coste:** observar la partida, 13 µs por tick (un tick son 8333 µs); el panel cerrado, nada.

## 8. Lo que queda para el director de armas (sin hacer)

El **director de armas** es quien dará uso *activo* a las unidades 1 y 2: el anfitrión decidirá qué arma cae y dónde
con un criterio de decisión. No está hecho porque depende del tramo de armas (copia `weapons`), aún sin integrar. La
biblioteca ya está pensada para él; quien lo implemente no tiene que rediseñar nada.

**Dónde se engancha.** En `src/weapons/weapon_authority.gd`, `_host_step_spawner(now_ms)`: hoy llama a
`WeaponSpawner.pick_weapon(ContentDB.get_weapons())` (al azar según `spawn_weight`) y a
`WeaponSpawner.pick_drop_position(level, margen)` (una x al azar sobre suelo). El director sustituye esas dos
llamadas por una sola decisión y deja el resto igual (`host_spawn_weapon(arma, centro, hora)`). Solo decide el
anfitrión y el evento de aparición que ya existe lleva el arma y el sitio: **no hace falta ningún mensaje nuevo**.

**Archivo nuevo:** `src/decision/weapon_director.gd`, clase `WeaponDirector`, funciones puras (el azar, solo para
desempatar, con el `RandomNumberGenerator` con semilla que ya tiene `WeaponSpawner`).

**El problema de decisión.**
- *Alternativas* (filas): cada pareja (tipo de arma, zona). Zonas = los tramos de suelo de
  `WeaponSpawner.get_ground_spans(piezas, margen)` agrupados en izquierda / centro / derecha. Con 6 armas son 18.
- *Estados* (columnas): dónde estará la pelea cuando el arma toque el suelo (izquierda, centro, derecha) cruzado con
  cómo va la partida (igualada, o con un líder claro). El director no lo controla ni lo sabe.
- *Pagos*: "interés para la partida" de soltar esa arma en esa zona si se da ese estado; por ejemplo
  `potencia(arma) × cercanía(zona, pelea) × (+1 si queda más cerca del que va perdiendo, −1 si del líder)`, con
  `potencia` sacada de `WeaponData` (daño × cadencia × munición, normalizada) y "quién va perdiendo" de
  `DecisionTracker.get_win_probability()`.
- *Probabilidades a priori*: de una cadena de Markov de la **zona** en la que está cada jugador (los mismos
  `MarkovChain.estimate()` y `distribution_after()`; n = ticks hasta que el arma llega al suelo), combinadas con la
  probabilidad de victoria. *A posteriori* (`BayesPosterior.update()`) con un hallazgo como "acaba de haber un KO".

**Modo del director = criterio** (`PayoffMatrix.decide(criterio, pagos, probabilidades, alfa)`):

| Modo | Criterio | Carácter |
|---|---|---|
| justo (**por defecto**) | `BAYES` con el a priori de la cadena | la que más interés espera |
| prudente | `WALD` | que ni en el peor caso desequilibre |
| caótico | `MAXIMAX` | la jugada más espectacular posible |
| equilibrado | `HURWICZ`, α = 0.5 | entre los dos |
| sin arrepentirse | `SAVAGE` | minimiza lo que se lamentaría |
| a ciegas | `LAPLACE` | sin información sobre dónde estará la pelea |
| lo más probable | `MAXIMUM_LIKELIHOOD` | apuesta por la zona más probable |

Con función de utilidad (`UtilityFunction.choose(pagos, probabilidades, R)`) el director puede tener aversión al
riesgo (no regalar un rifle al líder) o propensión. `PayoffMatrix.perfect_information()` da el VEIP ("lo que valdría
saber dónde va a estar la pelea") para el panel. Y "soltar ahora o esperar al siguiente intento" es un árbol de dos
etapas para `DecisionTree.evaluate()`.

**Para el panel:** una quinta página con la matriz del último lanzamiento, el criterio usado, la alternativa elegida
y las que habrían elegido los demás criterios (`ReportText` y `AnalysisPanel` ya admiten añadir páginas).

**Tests que debe traer:** el director con una matriz hecha a mano por cada modo; que con el modo por defecto y
pagos iguales desempata con la semilla; y un escenario que compruebe que host y cliente ven la misma arma en el
mismo sitio (ya lo garantiza el evento de aparición).

## 9. Qué temas quedaron flojos (dicho claro)

- **Unidades 1 y 2 son hoy análisis, no decisión del juego.** Se calculan en vivo sobre los datos de la partida y se
  enseñan en el panel, pero el juego todavía no *actúa* según un criterio. Eso es el director de armas (sección 8).
- **Curva de indiferencia monetaria:** está en la biblioteca con sus tests y el panel enseña un punto de la curva,
  pero no hay "dinero" en el juego: el pago es daño neto. Es el tema más débil.
- **Árbol de probabilidad y árbol de decisión:** se calculan enteros, pero el panel solo enseña sus números (las
  marginales, las a posteriori, el valor y la primera rama), no el dibujo. `DecisionTree.describe()` da el árbol en
  texto si se quiere imprimir.
- **Clasificación de estados (periodicidad, clases recurrentes):** la biblioteca lo hace todo y está probado; en la
  partida solo aparecen absorbentes y transitorios, porque la cadena de las vidas no tiene ciclos.
- **La matriz del juego con pocos cruces** se parece a la nominal. En una partida real corta puede haber varias
  casillas con `*`; el panel lo dice.
- **El modelo de la probabilidad de victoria** solo cuenta KO (no el % de daño ni el reloj): es sencillo a propósito,
  para que se pueda hacer a mano en la sustentación.

## 10. Comprobación

- **Tests unitarios** (GUT, `tests\unit\`): `test_matrix_math`, `test_payoff_matrix`, `test_bayes_posterior`,
  `test_decision_tree`, `test_utility_function`, `test_zero_sum_game`, `test_markov_chain`, `test_action_predictor`,
  `test_match_chain`, `test_encounter_log`, `test_game_report`, `test_decision_tracker`, `test_analysis_panel`. Cada
  método lleva un ejemplo resuelto a mano (los números van en la cabecera del test) y sus casos límite: empates,
  matrices de una fila o de una columna y probabilidades que no suman 1 (error controlado: `valid = false` y un
  texto con el motivo; nada se cae ni escribe en el log).
- **Escenario `decision`** (M1, `tools\run_scene.ps1 -Scenario decision`): la partida de la sección 7 por el camino
  de verdad. Comprueba que las filas de las matrices suman 1, que la probabilidad de victoria está en [0, 1], suma 1
  y vale lo calculado a mano en cada KO (1 para el ganador en el KO final), la matriz de pagos entera y su solución,
  la línea de resultados, que el panel cerrado no trabaja y que abierto cabe entero en pantalla.
- **Caso de red** `decision/basic` y `decision/lag` (M2, `tools\run_net_pair.ps1 -Scenario decision -Case basic`):
  mismo historial de probabilidades, mismo ganador, mismos % y mismos golpes en el host y en el cliente; ninguna
  petición rechazada.
