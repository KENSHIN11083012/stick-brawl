# Teoría de Decisiones en Super Stick Brawl

Dónde y cómo aplica el juego los métodos de la asignatura **Teoría de Decisiones** (proyecto de aula). Sirve para la
sustentación: cada tema del programa tiene aquí lo que hace el juego con él, el archivo y la función donde está, y
los pasos para verlo funcionando.

Todo vive en `src/decision/` (más el panel, `src/ui/analysis_panel.gd`) y, desde el **director de armas** (§8), en
`src/weapons/`. **No hay bots**: el juego no decide por ningún jugador. Lo que hace es *observar* la partida y
aplicarle los métodos del curso en tiempo real, y con una sola decisión *propia*: el anfitrión elige **qué arma cae
y dónde** con un criterio de decisión (unidades 1 y 2). **Nada nuevo viaja por la red** (`Protocol.VERSION` no
cambia): cada proceso calcula con lo que ya tiene, y la decisión del anfitrión ya viaja en el evento de aparición
del arma.

## 1. Cómo verlo (30 segundos)

1. `play.cmd` (o `host.cmd` y `join.cmd`), y empezar una partida de dos o más jugadores.
2. **F2** abre el panel de análisis; cada pulsación pasa a la página siguiente y la sexta lo cierra. Funciona en
   plena partida, en la pantalla de resultados y en la sala después (se queda con la última partida).

| Página | Qué enseña | Unidad |
|---|---|---|
| 1 | Cadena de Markov de las **acciones** de cada jugador: matriz de transición estimada mientras juega, predicción de la acción siguiente, acierto, predicción a 3 pasos y distribución a la larga | 4 |
| 2 | La **partida** como cadena de Markov absorbente: estado (vidas), transición (quién sufre el siguiente KO), **probabilidad de victoria** e historial KO a KO | 4 |
| 3 | El enfrentamiento **atacar / cubrirse / esperar** como juego de suma cero: matriz de pagos con los datos de la partida, dominadas, punto de silla, mezcla óptima, valor del juego y comparación con lo que jugó cada uno | 3 |
| 4 | La decisión de cada finalista con **Wald, Maximax, Hurwicz, Savage, Laplace, máxima posibilidad y Bayes**, valor de la información perfecta, probabilidades **a posteriori**, árbol de decisión, **utilidad** y equivalente cierto | 1 y 2 |
| 5 | **Director de armas**: la *última decisión real del anfitrión* sobre qué arma suelta y dónde (matriz alternativas × estados, a priori y a posteriori, los siete criterios, PEIP y VEIP, utilidad y equivalente cierto, árbol y trayectoria óptima) | 1, 2 y 4 |

Además, en la pantalla de resultados sale una línea pequeña: *probabilidad de victoria antes del último KO*.

Sin nadie delante: `tools\run_scene.ps1 -Scenario decision -Seed 101 -Visual` (semillas 101 a 104: las cuatro
primeras páginas; 105: los resultados). Las capturas quedan en `.out\shots\scene_decision_s10N_visual.png`.
La quinta página (director): `tools\run_scene.ps1 -Scenario director -Seed 101 -Visual` (semilla 101: Bayes; 102:
Wald; 103: modo Azar, sin decisión); captura en `.out\shots\scene_director_s10N_visual.png`. En una partida de
verdad: el anfitrión elige el modo en **Opciones** (selector «Director de armas»), juega, y a partir de los 8 s de la ronda
**F2 > página 5** enseña la última decisión (la primera arma cae a los 8 s, luego cada 8 a 12 s).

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

### Las unidades 1 y 2 como decisión del juego: el director de armas

Cada tema de abajo está **aplicado en una decisión real** del anfitrión (qué arma suelta y dónde, §8), no solo
calculado. Versión corta para la sustentación: *«esto funciona con base en este método»*.

| Tema del programa | Qué decide el director con él | Archivo y función | Cómo verlo | Test |
|---|---|---|---|---|
| **U1.** Planteamiento (alternativas, estados, pagos) | Alternativas = arma × zona del nivel; estados = igualada/domina uno × pelea de cerca/de lejos; pago = cuánto mejora la partida (§8.2) | `director_zones.gd` `build()`; `director_model.gd` `get_cell()`; `weapon_director.gd` `decide()` | F2, página 5, «MATRIZ DE PAGOS» | `test_weapon_director.gd` (`test_matrix_cells_by_hand`) |
| U1. Probabilidades a priori | De la cadena de Markov de la partida (vidas) y de la de acciones, más % y distancias | `director_model.gd` `get_prior()`, `get_state_factors()` | Página 5, columna «a priori» | `test_prior_and_posterior_by_hand` |
| U1. Probabilidades a posteriori (Bayes) | «Hubo golpes en los últimos 4 s» actualiza los estados | `director_model.gd` `get_posterior()` → `BayesPosterior.update()` | Página 5, columna «a posteriori» | `test_prior_and_posterior_by_hand` |
| U1. Regla de Bayes (modo por defecto) | Suelta la alternativa de mayor utilidad esperada | `weapon_director.gd` `decide()` → `PayoffMatrix.decide(BAYES)` | Opciones > Director de armas = Bayes | `test_each_mode_picks_what_was_worked_out_by_hand` |
| U1. Máxima posibilidad | Modo «Posibilidad»: se mira solo el estado más probable | `PayoffMatrix.maximum_likelihood()` | modo Posibilidad; fila «Max. posibilidad» | idem |
| U1. Pago máximo (maximin) | Modo «Wald» | `PayoffMatrix.wald()` | modo Wald; fila «Wald (pago maximo)» | idem |
| U1. PEIP y VEIP | Se calculan en cada decisión: lo que valdría saber el estado con certeza | `weapon_director.gd` `_describe_choice()` → `PayoffMatrix.perfect_information()` | Página 5, «PEIP» y «VEIP» | `test_perfect_information_by_hand` |
| U1. Árbol de decisión | «¿Suelto ya o espero?» → «¿qué y dónde?» → azar «estado» → azar «quién la coge»; evaluado hacia atrás, la trayectoria óptima es lo que hace | `director_tree.gd` `build()` → `DecisionTree.evaluate()` | Página 5, «ARBOL DE DECISION» y «TRAYECTORIA OPTIMA» | `test_tree_without_margin_is_just_now`, `test_tree_waits_only_when_the_information_is_worth_more_than_the_cost` |
| **U2.** Wald, Maximax, Hurwicz (α), Savage, Laplace | Los cinco son modos del director elegibles por el anfitrión, sin usar probabilidades | `PayoffMatrix.wald/maximax/hurwicz/savage/laplace()` vía `WeaponDirector.criterion_of()` | Opciones > Director de armas; página 5, tabla de criterios | `test_each_mode_picks_what_was_worked_out_by_hand`, `test_hand_made_matrix_for_every_mode` |
| U2. Función de utilidad y equivalente cierto | Los pagos pasan por `U(x) = R(1 − e^(−x/R))`; aversión al riesgo al ayudar al líder; se expone el equivalente cierto y la prima de riesgo | `UtilityFunction.utility()`, `certainty_equivalent()` desde `director_model.gd` `get_cell()` y `weapon_director.gd` | Página 5, «UTILIDAD U(x)» | `test_utility_is_nonlinear_and_certainty_equivalent_is_exposed` |
| **U4.** Cadenas de Markov (como entrada) | La probabilidad de victoria (`MatchChain`) decide quién va perdiendo y el a priori; la predicción de acciones (`ActionPredictor`) da la probabilidad de pelea | `weapon_director_node.gd` `build_situation()`, `_note_prediction()` | Página 5, «luego atacar 62 % pelea 40 %» | escenario `director` |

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

## 8. El director de armas (hecho): las unidades 1 y 2 como decisión real del juego

Hasta aquí todo era *análisis* (se calcula y se enseña). El **director de armas** es la parte *activa*: el anfitrión
decide **qué arma suelta y en qué zona** aplicando los métodos de la asignatura. Es la funcionalidad de la que se
puede decir «esto funciona con base en este método». Reglas del juego que **no cambian**: cuándo cae un arma (la
primera a los 8 s, luego cada 8 a 12 s, como mucho 3 sueltas), que nunca cae sobre una caja rompible ni sobre un
hueco, y que decide el anfitrión. El director solo elige *qué* y *dónde* (y, con el árbol, si adelanta o aplaza el
intento **dentro** de los 8 a 12 s que ya existían).

### 8.1 Dónde se engancha y cómo se elige

| Qué | Dónde |
|---|---|
| Enganche | `weapon_authority.gd` `_host_step_spawner()` → `_host_director_attempt()` → `weapon_director_node.gd` `host_attempt()` → `weapon_director.gd` `decide()`. Con el modo **Azar** no se llama a nada nuevo: se sortea como siempre. |
| Modo | **Opciones > «Director de armas (anfitrion)»** (selector arriba a la derecha, debajo del nombre; con el ratón: clic izquierdo = el siguiente, derecho = el anterior; `Settings.get_weapon_director()`, se guarda con las demás opciones): Azar, **Bayes (por defecto)**, Wald, Maximax, Hurwicz, Savage, Laplace, Posibilidad (máxima posibilidad). Solo cuenta en el PC del anfitrión; **no viaja por la red** (el cliente solo ve aparecer las armas). Por línea de comandos: `--director=wald` (o el número), `--director-alpha=0.3` (alfa de Hurwicz), `--director-risk=1.5` (tolerancia al riesgo R). |
| Escenarios | Con `--scenario` y sin `--director` el modo es **Azar**: los escenarios de armas de antes dan exactamente lo mismo. |
| Azar | Es el código de antes tal cual (`WeaponSpawner.pick_weapon` y `pick_drop_position`). El escenario `director` semilla 1 lo comprueba emulando el sorteo antiguo con la misma semilla: hora, tipo y x de las tres primeras armas coinciden. |
| Sin lista de armas | El director no conoce ninguna arma por nombre ni por id: lee de cada `WeaponData` el daño, la cadencia, el empuje y el alcance (`weapon_profile.gd`), y usa valores por defecto sensatos si falta un dato. Vale con cualquier conjunto (lo prueba `test_weapon_director.gd` con ids 10 a 29 inventados). |

### 8.2 El problema de decisión (unidad 1: planteamiento)

- **Alternativas** (filas de la matriz): cada pareja *(arma, zona)*. Las zonas **salen del nivel** (`director_zones.gd`),
  sin fijar nada por nivel: de los tramos de suelo donde puede caer un arma (sobre una pieza, lejos de los bordes y de
  las cajas) se buscan cinco puntos: **cerca del que pierde**, **centro**, **zona alta** (la pieza más alta), **lejos
  de todos** y **cerca del líder** (la mala opción, de contraste). Dos zonas que caen en el mismo punto cuentan una vez.
- **Estados de la naturaleza** (columnas, lo que el director no controla): cómo estará la partida cuando el arma toque
  el suelo y alguien la coja. Dos preguntas de sí/no que se cruzan dan **4 estados excluyentes**: *igualada* o *domina
  uno* × *pelea de cerca* o *de lejos* (`DirectorModel.State`).
- **Pagos**: cuánto *mejora la partida* soltar esa alternativa si se da ese estado. Medida explícita = **equilibrio
  entre jugadores + acción − repetición**:

```
Si el jugador i coge el arma, en el estado s:
  pi(i) = potencia(arma) x necesidad(s) x peso(i)  +  accion(arma, zona, s)  -  repeticion(arma)
  peso(i)      en [-1, 1]: +1 el que va peor, -1 el que va mejor (por su probabilidad de victoria de la cadena de Markov)
                 peso(i) = (media - p_i) / (0.5 x max(p_max - p_min, 0.4))
  necesidad(s) 0.25 si va igualada (da casi igual quién la coja);
               0.5 + 0.5 K si domina uno, con K = riesgo de KO del que pierde (abajo): ayudar al que está a punto de caer vale más
  accion       0.8 x encaje x (0.4 + 0.6 potencia) x acceso
                 encaje = 1 - |alcance del arma - alcance ideal|  (ideal 0.2 de cerca, 0.8 de lejos)
                 acceso = e^(-d / 700), d = distancia del jugador más cercano al punto donde cae
  repeticion   0.15 si es el tipo del último arma soltada + 0.25 por cada una igual que ya está suelta
Quién la coge: P(i) = L x primero(i) + (1 - L)/n,  primero(i) = e^(-d_i/250) / suma  (por distancia al punto de caída;
  cuesta más subir que bajar), L = 1 si la pelea es de lejos y 0.5 si es de cerca.
Celda de la matriz = suma sobre i de P(i) x U(pi(i))   (U = utilidad, §8.5)
```

  *Por qué esta medida*: «mejorar la partida» = que un arma ayude al que va perdiendo (equilibrio) y que sea útil donde
  se pelea (acción), sin repetir siempre lo mismo. Está en `director_model.gd` con cada constante comentada; las
  armas aportan solo `potencia` y `alcance` (`weapon_profile.gd`).

### 8.3 Probabilidades a priori y a posteriori (unidad 1; Markov, unidad 4)

Entradas que el host ya tiene: **vidas, % de daño, posiciones**, la **probabilidad de victoria** de cada jugador (la
cadena de Markov absorbente de la partida, `MatchChain`) y la **predicción de acciones** de cada uno (la cadena de
Markov de acciones, `ActionPredictor`: probabilidad de que dentro de 3 cambios de acción esté atacando, cubriéndose o
aturdido).

```
A priori:   D = (p_max - 1/n) / (1 - 1/n)            K = 1 / (1 + e^(-(% - 90)/30)) del que más % lleva
            P(domina) = 0.10 + 0.55 D + 0.25 K  (recortado a [0.05, 0.95])
            P(cerca)  = 0.5 / (1 + e^((d - 500)/150)) + 0.5 x (media de la probabilidad de pelea de Markov)
            P(estado) = producto (se suponen independientes)
A posteriori (Bayes): hallazgo = «hubo golpes en los últimos 4 s»; P(golpes | estado) = 0.75, 0.35, 0.85, 0.40
            (igualada-cerca, igualada-lejos, domina-cerca, domina-lejos); sin golpes se usa el complementario.
            P(s | hallazgo) = P(s) P(hallazgo | s) / suma     (BayesPosterior.update)
```

El riesgo de KO `K` hace no lineal el %: un 20 % pesa 0.09 y un 120 % pesa 0.73.

### 8.4 Los criterios (unidad 1: Bayes, máxima posibilidad, pago máximo; unidad 2: sin probabilidades)

El **modo** elige el criterio con el que se decide sobre la matriz (`PayoffMatrix.decide`):

| Modo | Criterio | Usa probabilidades | Carácter |
|---|---|---|---|
| Azar | (sorteo de siempre) | — | como antes |
| **Bayes** (defecto) | regla de Bayes: mayor utilidad esperada con las a posteriori | sí | el que más mejora espera |
| Wald | maximin = «criterio del pago máximo» | no | prudente: ni en el peor caso desequilibra |
| Maximax | mejor de los mejores | no | la jugada más espectacular |
| Hurwicz | α·mejor + (1−α)·peor, α = 0.5 | no | entre los dos |
| Savage | minimiza el arrepentimiento máximo | no | sin arrepentirse |
| Laplace | media (todos los estados igual de probables) | no | a ciegas |
| Posibilidad | máxima posibilidad: se mira solo el estado más probable | sí | apuesta por lo más probable |

**Siempre se calculan los siete criterios**, y el panel enseña lo que habría elegido cada uno. También el **pago
esperado con información perfecta (PEIP)** y su valor, el **VEIP** = PEIP − pago esperado de Bayes («lo que valdría
saber con certeza cómo va a estar la partida»), con `PayoffMatrix.perfect_information`. El azar con semilla del host
(`WeaponSpawner.roll`) solo desempata entre alternativas con la misma puntuación y mueve ±60 px el punto de caída.

### 8.5 Función de utilidad (unidad 2)

Los pagos pasan por la **utilidad exponencial** `U(x) = R(1 − e^(−x/R))` (`UtilityFunction`, `R` = tolerancia al
riesgo, 1.0 por defecto; `R = 0` es neutral): cóncava, así que un pago negativo (le toca al que va ganando) pesa más
que uno positivo del mismo tamaño → **aversión al riesgo al ayudar al líder**. Se expone el **equivalente cierto** de
la alternativa elegida (`UtilityFunction.certainty_equivalent` sobre todos los resultados posibles) y la **prima de
riesgo** = pago esperado − equivalente cierto.

### 8.6 El árbol de decisión (unidad 1)

`director_tree.gd`, evaluado hacia atrás con `DecisionTree.evaluate`. Decide **cuándo**; confirma **qué y dónde**:

```
[D] cuando
 |- ya ----------------------[D] que y donde (las 6 mejores candidatas: la mejor zona de cada arma)
 |                              (A) estado de la partida (a posteriori)
 |                                 (A) quién la coge primero (por distancia)  ->  pago = utilidad
 '- esperar (coste 0.05) -----(A) lo que se ve tras esperar 2 s: pelea de cerca / de lejos (fiabilidad 85 %, Bayes)
                                 [D] que y donde  (con las a posteriori de lo visto) -> (A) estado -> (A) quién -> pago
```

«Ya» vale lo mismo que Bayes. «Esperar» deja ver cómo es la pelea antes de elegir arma y zona (de cerca conviene la
espada; de lejos, un fusil) y cuesta 0.05 de tempo: se espera **solo si el valor de esa información (VEE) supera el
coste** y queda margen dentro de la ventana de 12 s del intento anterior (la primera arma de la ronda sale siempre a
los 8 s). La trayectoria óptima (`cuando -> ya`, `ya -> Rifle / cerca del que pierde`) es lo que el director hace.
En los modos sin probabilidades no hay árbol de azar que valga: suelta en cuanto se abre la ventana (el árbol se
calcula y se enseña igual). En Bayes la trayectoria decide también qué y dónde; en los demás modos decide el criterio
elegido y el árbol solo el *cuándo*.

### 8.7 La página 5 del panel (F2)

Dos bloques de texto: a la izquierda la **situación** (jugadores con vidas, % y probabilidad de victoria, acción
prevista por Markov), los **estados con su a priori y a posteriori** y la **matriz de pagos** (las mejores
alternativas y las que elige cada criterio, marcadas con su letra W X H S L P B; la elegida con `>`); a la derecha lo
que **elige cada criterio**, PEIP y VEIP, la utilidad con su equivalente cierto, y el **árbol** con su valor y su
trayectoria óptima. `director_text.gd`. Solo hay decisión en el PC del anfitrión; en un cliente la página lo dice.

### 8.8 Un ejemplo resuelto a mano

Nivel: suelo (y = 0, x −1000 a 1000) y una plataforma (x 300 a 600, y = −200). Armas inventadas «Cuchillo» (cuerpo a
cuerpo, alcance 100 px) y «Rifle» (de fuego, 2600 px), mismo golpe y cadencia: potencia 1/3 las dos, alcance
normalizado 0.064 y 1. Jugadores: J1 en x = −600, 100 %, probabilidad de victoria 0.2 (pierde); J2 en x = 500,
20 %, 0.8; pelea de Markov 0.5 los dos.

- A priori: D = 0.6, K = 0.583 → P(domina) = 0.576; separados 1100 px → P(cerca) = 0.259.
  Estados (IG-CERCA, IG-LEJOS, DOM-CERCA, DOM-LEJOS) = (0.110, 0.314, 0.149, 0.427). Sin golpes recientes,
  a posteriori = (0.054, 0.401, 0.044, 0.502).
- Una celda: Rifle en «cerca del que pierde», DOM-LEJOS: necesidad 0.791, acción 0.8·0.8·0.6·1 = 0.384; J1 la coge
  con 0.988 → pagos J1 0.648, J2 0.120 → celda **0.641**.
- Matriz (R = 0), las dos filas «cerca del que pierde»: Cuchillo 0.455 0.208 0.543 0.384; Rifle 0.137 0.465 0.225 0.641.
- Elección de cada criterio: **Wald** Cuchillo (peor pago 0.208), **Maximax** Rifle (0.641), **Hurwicz** Rifle
  (0.389), **Savage** Cuchillo (arrepentimiento 0.257), **Laplace** Cuchillo (0.398), **Posibilidad** Rifle (0.641),
  **Bayes** Rifle (0.525).
- Información perfecta: PEIP = 0.557, **VEIP = 0.031**.
- Con R = 1: utilidad esperada 0.400, **equivalente cierto 0.512**, prima de riesgo 0.014.
- Árbol: «ya» = 0.525; esperar vale lo mismo que ya (la pelea no cambia la elección) y cuesta 0.05 → `cuando -> ya`.
  Con otra situación (J1 en −150 con 60 %, J2 en 150 con 20 %, probabilidades 0.4 y 0.6) esperar da 0.329 frente a
  0.297: VEE = 0.082 > 0.05 → `cuando -> esperar`.

Todos estos números los comprueba `tests/unit/test_weapon_director.gd` (la cabecera trae la cuenta).

### 8.9 Coste y red

Una decisión (seis armas × cinco zonas × cuatro estados + árbol) se toma una vez cada 8 a 12 s; el escenario
`director` mide su coste en microsegundos y falla por encima de 12 ms. **No viaja nada nuevo**: el evento de aparición
ya lleva tipo y posición, así que el cliente ve aparecer las mismas armas en los mismos sitios y a las mismas horas
(casos de red `director/basic` y `director/lag`, 0 peticiones rechazadas). Si se quisiera que los clientes vieran el
modo elegido, cabría en el mensaje de opciones del lobby; hoy se guarda solo en el host.

## 9. Qué temas quedaron flojos (dicho claro)

- **Las unidades 1 y 2 ya son decisión del juego, pero con modelo de diseño.** El director aplica los métodos de
  verdad, y los números de entrada (`P(golpes | estado)`, los pesos de los pagos, las escalas de distancia) son
  **constantes de diseño razonadas, no aprendidas**: están todas en `director_model.gd`, comentadas, y se pueden
  retocar. Lo único que *aprende* es la cadena de Markov (victoria y acciones).
- **A posteriori con un solo hallazgo.** Solo «hubo golpes recientes»; es poco, pero es lo que el host observa sin
  coste. La verosimilitud es de diseño (0.75/0.35/0.85/0.40).
- **El árbol decide el cuándo; el qué y dónde solo en Bayes.** En los modos sin probabilidades el árbol se calcula y
  se enseña, pero decide el criterio y no se espera (un árbol de azar no tiene sentido sin probabilidades). Además
  esperar no vuelve a observar nada: al aplazar, el siguiente intento recalcula todo desde cero.
- **El tiempo del árbol es discreto:** «esperar» son 2 s fijos y el coste 0.05; en la práctica pocas veces compensa
  (hace falta que la pelea sea ambigua).
- **El cliente no ve la decisión.** La página 5 solo tiene datos en el PC del anfitrión (el modo no viaja). Si se
  quiere enseñar también en los clientes, cabe en el mensaje de opciones del lobby (hoy no se toca su formato).
- **Curva de indiferencia monetaria:** está en la biblioteca con sus tests y el panel (página 4) enseña un punto de la
  curva, pero no hay «dinero» en el juego: el pago es daño neto / mejora de la partida. Es el tema más débil.
- **Árbol de probabilidad y árbol de decisión:** se calculan enteros, pero el panel solo enseña sus números (las
  marginales, las a posteriori, el valor y la trayectoria), no el dibujo. `DecisionTree.describe()` da el árbol en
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
- **Tests del director** (`tests\unit\test_weapon_director.gd`, `test_analysis_panel.gd`): la cabecera trae un ejemplo
  resuelto a mano (matriz, a priori, a posteriori, lo que elige cada criterio, PEIP/VEIP, utilidad, árbol); una
  matriz 3 × 4 hecha a mano por modo; desempate con el azar con semilla; un conjunto de 20 armas inventadas
  (ids 10 a 29); nunca sobre una caja; casos límite (sin jugadores, uno solo, sin suelo, sin armas); y la página 5 del
  panel con 4 jugadores y cada modo cabe en el recuadro.
- **Escenario `director`** (M1, `tools\run_scene.ps1 -Scenario director -Seed N`): semilla 1, modo Azar = el sorteo de
  siempre (se emula con la misma semilla y coinciden hora, tipo y x); semillas 2 a 8, un modo cada una, con la
  partida desequilibrada: lo elegido coincide con el recálculo de los siete criterios y con lo calculado a mano, el
  arma anunciada es la decidida, nunca más de 3 sueltas, nunca sobre una caja, 8 s la primera y 8 a 12 s las
  siguientes, coste por decisión en microsegundos; semillas 101 a 103, capturas de la página 5.
- **Casos de red** `director/basic` y `director/lag` (M2): el cliente ve aparecer las mismas armas en los mismos
  sitios y a las mismas horas (`spawn_log`, `rest_log`, `gone_log`) y ninguna petición rechazada.
