extends GutTest
## El director de armas (WeaponDirector y lo que lo compone), sobre una situacion montada a mano.
##
## EJEMPLO RESUELTO A MANO (el que usan casi todas las pruebas)
## Nivel: suelo de x -1000 a 1000 con la superficie en y = 0, y una plataforma de x 300 a 600 con la
## superficie en y = -200. Con margen 40 los tramos donde puede caer un arma son
## [-960, 260], [340, 560] y [640, 960].
## Armas (inventadas, ids 10 y 11): "Cuchillo" cuerpo a cuerpo (dano 10, cada 60 ticks, alcance 100 px)
## y "Rifle" de fuego (dano 10, cada 60 ticks, alcance 2600 px). Mismo golpe y misma cadencia:
##   golpe 10, usos/s = 120 / 60 = 2, fuerza = 1; dps = 20; potencia = 0.5 x 20/60 + 0.5 x 10/30 = 1/3
##   alcance normalizado: cuchillo ln(100/80) / ln(2600/80) = 0.0641; rifle ln(2600/80) / ln(2600/80) = 1
## Jugadores: J1 en x = -600, 100 %, probabilidad de victoria 0.2 (va perdiendo); J2 en x = 500, 20 %,
## 0.8 (va ganando); los dos con probabilidad 0.5 de estar peleando dentro de 3 cambios (Markov).
##
## A priori:  D = (0.8 - 0.5) / 0.5 = 0.6;  K = max(riesgo(100 %) = 0.5826, riesgo(20 %) = 0.0885)
##            P(domina) = 0.10 + 0.55 x 0.6 + 0.25 x 0.5826 = 0.5756
##            d = 1100 px entre ellos -> cerca_pos = 1 / (1 + e^((1100-500)/150)) = 0.0179;
##            P(cerca) = 0.5 x 0.0179 + 0.5 x 0.5 = 0.2590
##            estados (IG-CERCA, IG-LEJOS, DOM-CERCA, DOM-LEJOS) = (0.1099, 0.3145, 0.1491, 0.4266)
## A posteriori sin golpes recientes (verosimilitud 1 - [0.75, 0.35, 0.85, 0.40] = [0.25, 0.65, 0.15, 0.60]):
##            (0.0539, 0.4006, 0.0438, 0.5017)
## Zonas: PIERDE x = -600; CENTRO 0; ALTA 340; LEJOS -45; LIDER 500 (sobre la plataforma).
## Una celda, a mano: Rifle en PIERDE, estado DOM-LEJOS. Necesidad = 0.5 + 0.5 x 0.5826 = 0.7913;
##   pesos: J1 +1, J2 -1. Accion = 0.8 x (1 - |1 - 0.8|) x (0.4 + 0.6/3) x 1 = 0.384 (J1 esta justo debajo).
##   Quien la coge: d(J1) = 0, d(J2) = 1100 -> P(J1) = 1 / (1 + e^-4.4) = 0.98786.
##   Pagos: J1 = 1/3 x 0.7913 + 0.384 = 0.6478; J2 = -0.2638 + 0.384 = 0.1202;
##   celda = 0.98786 x 0.6478 + 0.01214 x 0.1202 = 0.6414.
## Matriz (alternativa: IG-CERCA, IG-LEJOS, DOM-CERCA, DOM-LEJOS):
##   Cuchillo/PIERDE 0.4554 0.2081 0.5434 0.3841     Rifle/PIERDE 0.1367 0.4653 0.2247 0.6414
##   Cuchillo/CENTRO 0.1948 0.0456 0.1770 0.0100     Rifle/CENTRO 0.0388 0.1715 0.0210 0.1359
##   Cuchillo/ALTA   0.2132 0.0049 0.1362 -0.1492    Rifle/ALTA   0.0220 0.1592 -0.0550 0.0051
##   Cuchillo/LEJOS  0.1896 0.0565 0.1878 0.0529     Rifle/LEJOS  0.0432 0.1746 0.0414 0.1710
##   Cuchillo/LIDER  0.2239 0.0028 0.1401 -0.1648    Rifle/LIDER  0.0221 0.1657 -0.0617 -0.0019
## Que elige cada criterio (puntuacion):
##   Wald      Cuchillo/PIERDE (peor pago 0.2081)     Maximax  Rifle/PIERDE (0.6414)
##   Hurwicz   Rifle/PIERDE (0.5 x 0.6414 + 0.5 x 0.1367 = 0.3890)
##   Savage    Cuchillo/PIERDE (arrepentimiento maximo 0.2572)
##   Laplace   Cuchillo/PIERDE (media 0.3978)         Posibilidad (DOM-LEJOS) Rifle/PIERDE (0.6414)
##   Bayes     Rifle/PIERDE: 0.0539 x 0.1367 + 0.4006 x 0.4653 + 0.0438 x 0.2247 + 0.5017 x 0.6414 = 0.5254
## Informacion perfecta: PEIP = 0.5565, VEIP = 0.5565 - 0.5254 = 0.0311.
## Con R = 1 (utilidad exponencial): Bayes sigue en Rifle/PIERDE con utilidad esperada 0.4005; su
## equivalente cierto es 0.5117 y la prima de riesgo 0.5254 - 0.5117 = 0.0136.
##
## Arbol (candidatas Cuchillo/PIERDE 0.3244 y Rifle/PIERDE 0.5254): "ya" vale 0.5254. Esperar y ver si
## la pelea es de cerca o de lejos no cambia la eleccion (el rifle gana en las dos), asi que su valor
## de informacion es 0 y no compensa el coste de 0.05.
##
## SEGUNDA SITUACION (la pelea no esta clara): J1 en x -150, 60 %, 0.4; J2 en x 150, 20 %, 0.6; mismo
## combate 0.5. Si se ve pelea de cerca conviene el cuchillo y si es de lejos el rifle: esperar da
## 0.3286 (ya incluido el coste 0.05) frente a 0.2967 de soltar ya; VEE = 0.0818 > 0.05 -> esperar.
## Con Bayes elige Rifle/PIERDE (0.2967), con Wald, Maximax, Hurwicz, Savage y Laplace el cuchillo.

const TOLERANCE: float = 0.0006
const CUCHILLO: int = 10
const RIFLE: int = 11

var _pieces: Array[Level.Piece] = []


func before_each() -> void:
	_pieces = [
		_piece(Rect2(-1000.0, 0.0, 2000.0, 100.0)),
		_piece(Rect2(300.0, -200.0, 300.0, 30.0)),
	]


func _piece(rect: Rect2) -> Level.Piece:
	var piece: Level.Piece = Level.Piece.new()
	piece.rect = rect
	return piece


func _knife() -> WeaponData:
	var weapon: WeaponData = WeaponData.new()
	weapon.id = CUCHILLO
	weapon.display_name = "Cuchillo"
	weapon.kind = WeaponData.Kind.MELEE
	weapon.damage = 10.0
	weapon.fire_cooldown_ticks = 60
	weapon.body_size = Vector2(60.0, 10.0)
	return weapon


func _rifle() -> WeaponData:
	var weapon: WeaponData = WeaponData.new()
	weapon.id = RIFLE
	weapon.display_name = "Rifle"
	weapon.kind = WeaponData.Kind.HITSCAN
	weapon.ammo = 10
	weapon.damage = 10.0
	weapon.fire_cooldown_ticks = 60
	weapon.max_range = 2600.0
	weapon.body_size = Vector2(50.0, 10.0)
	return weapon


func _weapons() -> Array[WeaponData]:
	return [_knife(), _rifle()]


func _unbalanced() -> DirectorSituation:
	var situation: DirectorSituation = DirectorSituation.new()
	situation.pieces = _pieces
	situation.blast_rect = Rect2(-1500.0, -1200.0, 3000.0, 2000.0)
	situation.add_player(0, Vector2(-600.0, -56.0), 100.0, 3, 0.2, 0.5)
	situation.add_player(1, Vector2(500.0, -56.0), 20.0, 3, 0.8, 0.5)
	return situation


func _unclear() -> DirectorSituation:
	var situation: DirectorSituation = DirectorSituation.new()
	situation.pieces = _pieces
	situation.blast_rect = Rect2(-1500.0, -1200.0, 3000.0, 2000.0)
	situation.add_player(0, Vector2(-150.0, -56.0), 60.0, 3, 0.4, 0.5)
	situation.add_player(1, Vector2(150.0, -56.0), 20.0, 3, 0.6, 0.5)
	return situation


func _params(mode: int, tolerance: float = 0.0, alpha: float = 0.5) -> WeaponDirector.Params:
	var params: WeaponDirector.Params = WeaponDirector.Params.new()
	params.mode = mode
	params.tolerance = tolerance
	params.alpha = alpha
	return params


func _row(decision: WeaponDirector.Decision, weapon_id: int, zone: int) -> int:
	for row: int in decision.alt_weapon.size():
		if decision.alt_weapon[row] == weapon_id and decision.alt_zone[row] == zone:
			return row
	return -1


func _assert_row(
	decision: WeaponDirector.Decision,
	weapon_id: int,
	zone: int,
	expected: Array[float],
) -> void:
	var row: int = _row(decision, weapon_id, zone)
	assert_gt(row, -1, "existe la fila")
	for state: int in expected.size():
		assert_almost_eq(
			decision.utilities[row][state],
			expected[state],
			TOLERANCE,
			"arma %d zona %d estado %d" % [weapon_id, zone, state],
		)

# --- Perfiles y zonas ---


func test_profile_numbers_by_hand() -> void:
	var knife: WeaponProfile = WeaponProfile.of(_knife())
	var rifle: WeaponProfile = WeaponProfile.of(_rifle())
	assert_almost_eq(knife.power, 1.0 / 3.0, 0.0001)
	assert_almost_eq(rifle.power, 1.0 / 3.0, 0.0001)
	assert_almost_eq(knife.range_norm, 0.0641, 0.0005)
	assert_almost_eq(rifle.range_norm, 1.0, 0.0001)
	assert_eq(knife.margin, 40.0)


func test_profile_of_unknown_weapons_is_always_sensible() -> void:
	# Ids 10 a 29 inventados, con los datos justos o ninguno: nunca se cae y siempre sale algo usable.
	for id: int in range(10, 30):
		var weapon: WeaponData = WeaponData.new()
		weapon.id = id
		weapon.display_name = "Arma %d" % id
		weapon.kind = (id % WeaponData.Kind.size()) as WeaponData.Kind
		if id % 3 == 0:
			weapon.damage = float(id)
		if id % 4 == 0:
			weapon.max_range = 100.0 * id
		var profile: WeaponProfile = WeaponProfile.of(weapon)
		assert_between(profile.power, 0.0, 1.0, "potencia del arma %d" % id)
		assert_between(profile.range_norm, 0.0, 1.0, "alcance del arma %d" % id)
		assert_gt(profile.margin, 0.0)
	var none: WeaponProfile = WeaponProfile.of(null)
	assert_eq(none.power, WeaponProfile.DEFAULT_POWER)


func test_zones_come_from_the_level() -> void:
	var zones: Array[DirectorZones.Zone] = DirectorZones.build(_unbalanced(), 40.0)
	assert_eq(zones.size(), DirectorZones.COUNT)
	assert_almost_eq(zones[DirectorZones.Kind.NEAR_LOSER].x, -600.0, 0.01)
	assert_almost_eq(zones[DirectorZones.Kind.CENTER].x, 0.0, 0.01)
	assert_almost_eq(zones[DirectorZones.Kind.HIGH].x, 340.0, 0.01)
	assert_almost_eq(zones[DirectorZones.Kind.HIGH].landing_y, -200.0, 0.01)
	assert_almost_eq(zones[DirectorZones.Kind.FAR].x, -45.0, 0.01)
	assert_almost_eq(zones[DirectorZones.Kind.NEAR_LEADER].x, 500.0, 0.01)
	for zone: DirectorZones.Zone in zones:
		var total: float = 0.0
		for chance: float in zone.first:
			total += chance
		assert_almost_eq(total, 1.0, 0.000001, "quien llega primero suma 1")
	var near: DirectorZones.Zone = zones[DirectorZones.Kind.NEAR_LOSER]
	assert_gt(near.first[0], near.first[1], "el que pierde llega antes a lo suyo")


func test_never_on_a_crate_or_off_the_ground() -> void:
	var situation: DirectorSituation = _unbalanced()
	# Una caja justo donde el que pierde (x = -600): ni encima ni a menos del margen.
	situation.blocked = [Rect2(-680.0, -80.0, 160.0, 80.0)]
	var decision: WeaponDirector.Decision = WeaponDirector.decide(
		situation,
		_weapons(),
		_params(WeaponDirector.Mode.BAYES),
	)
	assert_true(decision.valid)
	var spans: Array[Vector2] = WeaponSpawner.get_free_spans(_pieces, 40.0, situation.blocked)
	for x: float in decision.alt_x:
		var inside: bool = false
		for span: Vector2 in spans:
			inside = inside or (x >= span.x - 0.01 and x <= span.y + 0.01)
		assert_true(inside, "x = %s dentro de un tramo libre" % x)
		assert_false(x > -720.0 and x < -480.0, "ni sobre la caja ni a menos del margen")

# --- Estados y probabilidades ---


func test_prior_and_posterior_by_hand() -> void:
	var situation: DirectorSituation = _unbalanced()
	var factors: Vector2 = DirectorModel.get_state_factors(situation)
	assert_almost_eq(factors.x, 0.5756, 0.0005)
	assert_almost_eq(factors.y, 0.2590, 0.0005)
	var prior: PackedFloat64Array = DirectorModel.get_prior(situation)
	var expected: Array[float] = [0.1099, 0.3145, 0.1491, 0.4266]
	var total: float = 0.0
	for state: int in 4:
		assert_almost_eq(prior[state], expected[state], 0.0005, "a priori %d" % state)
		total += prior[state]
	assert_almost_eq(total, 1.0, 0.000001)
	var quiet: PackedFloat64Array = DirectorModel.get_posterior(prior, false)
	var posterior_expected: Array[float] = [0.0539, 0.4006, 0.0438, 0.5017]
	for state: int in 4:
		assert_almost_eq(quiet[state], posterior_expected[state], 0.0005, "a posteriori %d" % state)
	var hit: PackedFloat64Array = DirectorModel.get_posterior(prior, true)
	assert_almost_eq(hit[3], 0.3483, 0.0005, "con golpes recientes sube la pelea de cerca")
	assert_gt(hit[2], quiet[2])
	# El teorema de Bayes a mano para el primer estado: 0.1099 x 0.25 / (suma) = 0.0539.
	assert_almost_eq(
		prior[0] * 0.25 / (prior[0] * 0.25 + prior[1] * 0.65 + prior[2] * 0.15 + prior[3] * 0.60),
		quiet[0],
		0.000001,
	)


func test_dominated_and_close_grow_with_the_evidence() -> void:
	var even: DirectorSituation = DirectorSituation.new()
	even.pieces = _pieces
	even.add_player(0, Vector2(-100.0, -56.0), 0.0, 3, 0.5, 0.1)
	even.add_player(1, Vector2(100.0, -56.0), 0.0, 3, 0.5, 0.1)
	var calm: Vector2 = DirectorModel.get_state_factors(even)
	var decided: Vector2 = DirectorModel.get_state_factors(_unbalanced())
	assert_lt(calm.x, decided.x, "con la partida igualada y sin % se domina menos")
	assert_lt(DirectorModel.ko_risk(20.0), 0.1)
	assert_gt(DirectorModel.ko_risk(120.0), 0.7)

# --- La matriz y los criterios ---


func test_matrix_cells_by_hand() -> void:
	var decision: WeaponDirector.Decision = WeaponDirector.decide(
		_unbalanced(),
		_weapons(),
		_params(WeaponDirector.Mode.BAYES),
	)
	assert_true(decision.valid, decision.error)
	assert_eq(decision.utilities.size(), 10, "2 armas x 5 zonas")
	assert_eq(decision.utilities[0].size(), 4, "4 estados")
	_assert_row(decision, RIFLE, DirectorZones.Kind.NEAR_LOSER, [0.1367, 0.4653, 0.2247, 0.6414])
	_assert_row(decision, CUCHILLO, DirectorZones.Kind.NEAR_LOSER, [0.4554, 0.2081, 0.5434, 0.3841])
	_assert_row(decision, CUCHILLO, DirectorZones.Kind.HIGH, [0.2132, 0.0049, 0.1362, -0.1492])
	_assert_row(decision, RIFLE, DirectorZones.Kind.NEAR_LEADER, [0.0221, 0.1657, -0.0617, -0.0019])
	# Con U(x) = x la matriz de utilidades y la lineal son la misma.
	for row: int in decision.utilities.size():
		for state: int in 4:
			assert_almost_eq(decision.utilities[row][state], decision.raw[row][state], 0.000001)


func test_each_mode_picks_what_was_worked_out_by_hand() -> void:
	var expected: Dictionary[int, int] = {
		WeaponDirector.Mode.WALD: CUCHILLO,
		WeaponDirector.Mode.MAXIMAX: RIFLE,
		WeaponDirector.Mode.HURWICZ: RIFLE,
		WeaponDirector.Mode.SAVAGE: CUCHILLO,
		WeaponDirector.Mode.LAPLACE: CUCHILLO,
		WeaponDirector.Mode.LIKELIHOOD: RIFLE,
		WeaponDirector.Mode.BAYES: RIFLE,
	}
	var scores: Dictionary[int, float] = {
		WeaponDirector.Mode.WALD: 0.2081,
		WeaponDirector.Mode.MAXIMAX: 0.6414,
		WeaponDirector.Mode.HURWICZ: 0.3890,
		WeaponDirector.Mode.SAVAGE: 0.2572,
		WeaponDirector.Mode.LAPLACE: 0.3978,
		WeaponDirector.Mode.LIKELIHOOD: 0.6414,
		WeaponDirector.Mode.BAYES: 0.5254,
	}
	for mode: int in expected:
		var decision: WeaponDirector.Decision = WeaponDirector.decide(
			_unbalanced(),
			_weapons(),
			_params(mode),
		)
		assert_true(decision.valid, decision.error)
		assert_eq(decision.weapon_id, expected[mode], WeaponDirector.get_mode_name(mode))
		assert_eq(
			decision.zone_kind,
			DirectorZones.Kind.NEAR_LOSER,
			WeaponDirector.get_mode_name(mode),
		)
		var chosen: PayoffMatrix.Choice = decision.choices[WeaponDirector.criterion_of(mode)]
		assert_almost_eq(chosen.value, scores[mode], TOLERANCE, WeaponDirector.get_mode_name(mode))
	# Todos los criterios se calculan siempre, sea cual sea el modo.
	var any: WeaponDirector.Decision = WeaponDirector.decide(
		_unbalanced(),
		_weapons(),
		_params(WeaponDirector.Mode.WALD),
	)
	assert_eq(any.choices.size(), WeaponDirector.CRITERION_COUNT)
	assert_eq(any.alt_weapon[any.picks[PayoffMatrix.Criterion.BAYES]], RIFLE)


func test_perfect_information_by_hand() -> void:
	var decision: WeaponDirector.Decision = WeaponDirector.decide(
		_unbalanced(),
		_weapons(),
		_params(WeaponDirector.Mode.BAYES),
	)
	assert_almost_eq(decision.eu_without, 0.5254, TOLERANCE)
	assert_almost_eq(decision.peip, 0.5565, TOLERANCE)
	assert_almost_eq(decision.veip, 0.0311, TOLERANCE)
	assert_true(decision.veip >= 0.0, "la informacion nunca vale menos que nada")


func test_utility_is_nonlinear_and_certainty_equivalent_is_exposed() -> void:
	var neutral: WeaponDirector.Decision = WeaponDirector.decide(
		_unbalanced(),
		_weapons(),
		_params(WeaponDirector.Mode.BAYES, 0.0),
	)
	var averse: WeaponDirector.Decision = WeaponDirector.decide(
		_unbalanced(),
		_weapons(),
		_params(WeaponDirector.Mode.BAYES, 1.0),
	)
	assert_eq(neutral.weapon_id, RIFLE)
	assert_eq(averse.weapon_id, RIFLE)
	assert_almost_eq(averse.expected_utility, 0.4005, TOLERANCE)
	assert_almost_eq(averse.expected_payoff, 0.5254, TOLERANCE)
	assert_almost_eq(averse.certainty_equivalent, 0.5117, TOLERANCE)
	assert_almost_eq(averse.risk_premium, 0.0136, TOLERANCE)
	assert_gt(
		averse.risk_premium,
		0.0,
		"con aversion el equivalente cierto queda por debajo del valor esperado",
	)
	assert_almost_eq(neutral.risk_premium, 0.0, 0.000001, "neutral: sin prima de riesgo")
	assert_almost_eq(neutral.certainty_equivalent, neutral.expected_payoff, 0.000001)
	var row: int = _row(averse, RIFLE, DirectorZones.Kind.NEAR_LOSER)
	var linear: float = averse.raw[row][3]
	assert_lt(averse.utilities[row][3], linear, "U(x) < x para x > 0 con aversion")


func test_repeating_a_weapon_costs() -> void:
	var situation: DirectorSituation = _unbalanced()
	situation.last_kind = RIFLE
	situation.loose_kinds = PackedInt32Array([RIFLE])
	for mode: int in [
		WeaponDirector.Mode.BAYES,
		WeaponDirector.Mode.MAXIMAX,
		WeaponDirector.Mode.WALD,
	]:
		var decision: WeaponDirector.Decision = WeaponDirector.decide(
			situation,
			_weapons(),
			_params(mode),
		)
		assert_eq(
			decision.weapon_id,
			CUCHILLO,
			"con un rifle suelto y recien caido se prefiere otra arma",
		)


func test_hand_made_matrix_for_every_mode() -> void:
	# Alternativas A, B, C (filas) x 4 estados con probabilidades (0.4, 0.3, 0.2, 0.1):
	#   A 6 2 3 1     B 4 5 4 3     C 9 0 2 0
	# Wald: minimos 1, 3, 0 -> B.  Maximax: 6, 5, 9 -> C.  Hurwicz 0.5: 3.5, 4, 4.5 -> C; con 0.2:
	# 2.0, 3.4, 1.8 -> B.  Savage: maximos por estado 9, 5, 4, 3; arrepentimientos maximos 3, 5, 5 -> A.
	# Laplace: 3, 4, 2.75 -> B.  Posibilidad: estado 1 (0.4): 6, 4, 9 -> C.
	# Bayes: 3.7, 4.2, 4.0 -> B.  PEIP = 0.4 x 9 + 0.3 x 5 + 0.2 x 4 + 0.1 x 3 = 6.2; VEIP = 2.0.
	var matrix: Array[PackedFloat64Array] = MatrixMath.from_rows(
		[[6, 2, 3, 1], [4, 5, 4, 3], [9, 0, 2, 0]],
	)
	var chances: PackedFloat64Array = PackedFloat64Array([0.4, 0.3, 0.2, 0.1])
	var cases: Array = [
		[WeaponDirector.Mode.WALD, 0.5, 1],
		[WeaponDirector.Mode.MAXIMAX, 0.5, 2],
		[WeaponDirector.Mode.HURWICZ, 0.5, 2],
		[WeaponDirector.Mode.HURWICZ, 0.2, 1],
		[WeaponDirector.Mode.SAVAGE, 0.5, 0],
		[WeaponDirector.Mode.LAPLACE, 0.5, 1],
		[WeaponDirector.Mode.LIKELIHOOD, 0.5, 2],
		[WeaponDirector.Mode.BAYES, 0.5, 1],
	]
	for item: Array in cases:
		var mode: int = item[0]
		var alpha: float = item[1]
		var expected: int = item[2]
		var decision: WeaponDirector.Decision = WeaponDirector.decide_matrix(
			matrix,
			chances,
			mode,
			alpha,
		)
		assert_true(decision.valid, decision.error)
		assert_eq(
			decision.best,
			expected,
			"%s alfa %s" % [WeaponDirector.get_mode_name(mode), alpha],
		)
	var info: WeaponDirector.Decision = WeaponDirector.decide_matrix(
		matrix,
		chances,
		WeaponDirector.Mode.BAYES,
	)
	assert_almost_eq(info.eu_without, 4.2, 0.000001)
	assert_almost_eq(info.peip, 6.2, 0.000001)
	assert_almost_eq(info.veip, 2.0, 0.000001)


func test_ties_are_broken_with_the_seeded_roll() -> void:
	# Dos filas iguales: la tirada del azar con semilla elige; sin tirada, la primera.
	var matrix: Array[PackedFloat64Array] = MatrixMath.from_rows([[1, 1], [1, 1], [0, 0]])
	var chances: PackedFloat64Array = PackedFloat64Array([0.5, 0.5])
	var low: Callable = func() -> float:
		return 0.0
	var high: Callable = func() -> float:
		return 0.99
	assert_eq(WeaponDirector.decide_matrix(matrix, chances, WeaponDirector.Mode.BAYES).best, 0)
	assert_eq(WeaponDirector.decide_matrix(matrix, chances, WeaponDirector.Mode.BAYES, 0.5, low).best, 0)
	assert_eq(WeaponDirector.decide_matrix(matrix, chances, WeaponDirector.Mode.BAYES, 0.5, high).best, 1)

# --- El arbol ---


func test_tree_without_margin_is_just_now() -> void:
	var decision: WeaponDirector.Decision = WeaponDirector.decide(
		_unbalanced(),
		_weapons(),
		_params(WeaponDirector.Mode.BAYES),
	)
	assert_true(decision.tree.evaluation.valid, decision.tree.evaluation.error)
	assert_false(decision.tree.can_wait)
	assert_false(decision.wait)
	assert_almost_eq(decision.tree.value_now, 0.5254, TOLERANCE)
	assert_almost_eq(decision.tree.value_now, decision.eu_without, 0.000001, "ya = regla de Bayes")
	assert_eq(decision.tree.evaluation.path[0], "cuando -> ya")
	assert_eq(decision.tree.evaluation.path[1], "ya -> Rifle / cerca del que pierde")


func test_tree_waits_only_when_the_information_is_worth_more_than_the_cost() -> void:
	var clear: DirectorSituation = _unbalanced()
	clear.slack_ms = 4000
	var no_gain: WeaponDirector.Decision = WeaponDirector.decide(
		clear,
		_weapons(),
		_params(WeaponDirector.Mode.BAYES),
	)
	assert_true(no_gain.tree.can_wait)
	assert_almost_eq(no_gain.tree.information_value, 0.0, 0.0001, "ver la pelea no cambia nada")
	assert_false(no_gain.wait)
	var vague: DirectorSituation = _unclear()
	vague.slack_ms = 4000
	var decision: WeaponDirector.Decision = WeaponDirector.decide(
		vague,
		_weapons(),
		_params(WeaponDirector.Mode.BAYES),
	)
	assert_true(decision.valid, decision.error)
	assert_almost_eq(decision.tree.value_now, 0.2967, TOLERANCE)
	assert_almost_eq(decision.tree.information_value, 0.0818, TOLERANCE)
	assert_almost_eq(decision.tree.value_wait, 0.3286, TOLERANCE)
	assert_true(decision.tree.wait, "VEE 0.0818 > coste 0.05")
	assert_true(decision.wait)
	assert_eq(decision.tree.evaluation.path[0], "cuando -> esperar")
	assert_almost_eq(decision.tree.evaluation.value, 0.3286, TOLERANCE, "valor de la raiz")
	# Sin probabilidades no hay arbol de azar que valga: no espera.
	var wald: WeaponDirector.Decision = WeaponDirector.decide(
		vague,
		_weapons(),
		_params(WeaponDirector.Mode.WALD),
	)
	assert_false(wald.wait)
	assert_eq(wald.weapon_id, CUCHILLO)
	# Y el cuchillo lo eligen todos los criterios menos Bayes y Posibilidad.
	var bayes: WeaponDirector.Decision = decision
	assert_eq(bayes.weapon_id, RIFLE)
	assert_almost_eq(bayes.eu_without, 0.2967, TOLERANCE)


func test_deciding_twice_gives_the_same_answer() -> void:
	var first: WeaponDirector.Decision = WeaponDirector.decide(
		_unclear(),
		_weapons(),
		_params(WeaponDirector.Mode.BAYES),
	)
	var second: WeaponDirector.Decision = WeaponDirector.decide(
		_unclear(),
		_weapons(),
		_params(WeaponDirector.Mode.BAYES),
	)
	assert_eq(first.best, second.best)
	assert_eq(first.x, second.x)

# --- Cualquier conjunto de armas, y casos limite ---


func test_works_with_a_made_up_set_of_weapons_ids_10_to_29() -> void:
	var weapons: Array[WeaponData] = []
	for id: int in range(10, 30):
		var weapon: WeaponData = WeaponData.new()
		weapon.id = id
		weapon.display_name = "Inventada %d" % id
		weapon.kind = (id % 3) as WeaponData.Kind
		weapon.spawn_weight = 1.0 if id != 17 else 0.0
		weapon.ammo = id
		weapon.damage = float(id % 7 + 2)
		weapon.fire_cooldown_ticks = 20 + id
		weapon.max_range = 300.0 * float(id % 5 + 1)
		weapon.body_size = Vector2(20.0 + float(id), 10.0)
		weapons.append(weapon)
	for mode: int in range(1, WeaponDirector.MODE_COUNT):
		var decision: WeaponDirector.Decision = WeaponDirector.decide(
			_unclear(),
			weapons,
			_params(mode, 1.0),
		)
		assert_true(decision.valid, "%s: %s" % [WeaponDirector.get_mode_name(mode), decision.error])
		assert_between(decision.weapon_id, 10, 29)
		assert_ne(decision.weapon_id, 17, "una arma de peso 0 no cae nunca")
		assert_eq(decision.utilities.size(), 19 * DirectorZones.COUNT)
		assert_lt(decision.usec, 50000, "unos pocos milisegundos como mucho")
		assert_true(decision.tree.evaluation.valid, decision.tree.evaluation.error)


func test_edge_cases_do_not_break() -> void:
	# Sin jugadores y con uno solo.
	var empty: DirectorSituation = DirectorSituation.new()
	empty.pieces = _pieces
	var alone: DirectorSituation = DirectorSituation.new()
	alone.pieces = _pieces
	alone.add_player(0, Vector2(0.0, -56.0), 0.0, 3, -1.0)
	for situation: DirectorSituation in [empty, alone]:
		var decision: WeaponDirector.Decision = WeaponDirector.decide(
			situation,
			_weapons(),
			_params(WeaponDirector.Mode.BAYES, 1.0),
		)
		assert_true(decision.valid, decision.error)
		var total: float = 0.0
		for chance: float in decision.prior:
			total += chance
		assert_almost_eq(total, 1.0, 0.000001)
	# Sin armas, y un nivel sin suelo.
	var no_weapons: Array[WeaponData] = []
	var none: WeaponDirector.Decision = WeaponDirector.decide(
		_unbalanced(),
		no_weapons,
		_params(WeaponDirector.Mode.BAYES),
	)
	assert_false(none.valid)
	assert_false(none.error.is_empty())
	var pit: DirectorSituation = _unbalanced()
	var narrow: Array[Level.Piece] = [_piece(Rect2(0.0, 0.0, 50.0, 20.0))]
	pit.pieces = narrow
	var no_ground: WeaponDirector.Decision = WeaponDirector.decide(
		pit,
		_weapons(),
		_params(WeaponDirector.Mode.BAYES),
	)
	assert_false(no_ground.valid, "una pieza mas estrecha que los margenes no tiene suelo")


func test_mode_names_and_parsing() -> void:
	assert_eq(WeaponDirector.MODE_NAMES.size(), WeaponDirector.MODE_COUNT)
	assert_eq(WeaponDirector.DEFAULT_MODE, WeaponDirector.Mode.BAYES)
	assert_eq(WeaponDirector.parse_mode("bayes"), WeaponDirector.Mode.BAYES)
	assert_eq(WeaponDirector.parse_mode("WALD"), WeaponDirector.Mode.WALD)
	assert_eq(WeaponDirector.parse_mode("0"), WeaponDirector.Mode.RANDOM)
	assert_eq(WeaponDirector.parse_mode("azar"), WeaponDirector.Mode.RANDOM)
	assert_eq(WeaponDirector.parse_mode("nada"), -1)
	assert_eq(WeaponDirector.parse_mode("99"), -1)
	assert_eq(WeaponDirector.get_mode_name(99), "?")


func test_jitter_stays_inside_its_span_and_bounces_off_the_edge() -> void:
	var spans: Array[Vector2] = [Vector2(100.0, 300.0), Vector2(500.0, 520.0)]
	# En el borde izquierdo: sin azar sobra a la izquierda y rebota hacia dentro (100 + 60 = 160).
	assert_almost_eq(DirectorZones.jitter(spans, 100.0, 0.0), 160.0, 0.0001)
	assert_almost_eq(DirectorZones.jitter(spans, 100.0, 0.5), 100.0, 0.0001)
	assert_almost_eq(DirectorZones.jitter(spans, 100.0, 0.75), 130.0, 0.0001)
	assert_almost_eq(DirectorZones.jitter(spans, 300.0, 1.0), 240.0, 0.0001)
	for step: int in 20:
		var unit: float = float(step) / 20.0
		for x: float in [100.0, 200.0, 300.0, 500.0, 510.0]:
			var moved: float = DirectorZones.jitter(spans, x, unit)
			var inside: bool = (
				(moved >= 100.0 and moved <= 300.0) or (moved >= 500.0 and moved <= 520.0)
			)
			assert_true(inside, "x %s unit %s -> %s" % [x, unit, moved])

# --- El perfil de las armas de verdad (las 19) ---


func test_every_real_weapon_has_a_sensible_profile() -> void:
	assert_eq(
		ContentDB.get_weapons().size(),
		19,
		"seis de la primera tanda, diez de fuego y tres explosivas",
	)
	var lines: PackedStringArray = PackedStringArray()
	for weapon: WeaponData in ContentDB.get_weapons():
		var profile: WeaponProfile = WeaponProfile.of(weapon)
		lines.append(
			"%d %s: potencia %.2f, alcance %.0f px (%.2f)"
			% [weapon.id, weapon.display_name, profile.power, profile.reach_px, profile.range_norm],
		)
		assert_between(profile.power, 0.05, 1.0, "%s: potencia" % weapon.display_name)
		assert_between(profile.range_norm, 0.0, 1.0, "%s: alcance" % weapon.display_name)
		assert_gt(profile.reach_px, 0.0, "%s: ningun arma es de alcance 0" % weapon.display_name)
		assert_gt(weapon.spawn_weight, 0.0, "%s: puede caer" % weapon.display_name)
	gut.p("\n".join(lines))


func test_a_launcher_reaches_as_far_as_its_projectile_flies() -> void:
	var rocket: WeaponProfile = WeaponProfile.of(
		ContentDB.get_weapon(ContentDB.WEAPON_ROCKET_LAUNCHER)
	)
	var grenade: WeaponProfile = WeaponProfile.of(
		ContentDB.get_weapon(ContentDB.WEAPON_GRENADE_LAUNCHER)
	)
	var thruster: WeaponProfile = WeaponProfile.of(ContentDB.get_weapon(ContentDB.WEAPON_THRUSTER))
	var sword: WeaponProfile = WeaponProfile.of(ContentDB.get_weapon(ContentDB.WEAPON_SWORD))
	var pistol: WeaponProfile = WeaponProfile.of(ContentDB.get_weapon(ContentDB.WEAPON_PISTOL))
	assert_eq(
		rocket.reach_px,
		WeaponProfile.REACH_MAX_PX,
		"el cohete vuela recto 3 s: de punta a punta",
	)
	assert_almost_eq(
		grenade.reach_px,
		760.0 * 760.0 / 980.0,
		1.0,
		"la granada: su tiro en arco mas largo",
	)
	assert_almost_eq(thruster.reach_px, 1000.0 * 1.25, 1.0, "el dardo: lo que vuela hasta su mecha")
	assert_ne(rocket.reach_px, WeaponProfile.DEFAULT_REACH_PX, "no el valor por defecto")
	assert_gt(grenade.range_norm, sword.range_norm, "un lanzador no es cuerpo a cuerpo")
	assert_lt(grenade.range_norm, pistol.range_norm, "y la granada llega menos que una bala")
	assert_gt(rocket.power, pistol.power, "una explosion de 16 % pega mas que una pistola")


func test_the_thruster_counts_for_its_push_not_for_its_damage() -> void:
	var thruster: WeaponData = ContentDB.get_weapon(ContentDB.WEAPON_THRUSTER)
	var with_push: WeaponProfile = WeaponProfile.of(thruster)
	var bare: WeaponData = thruster.duplicate() as WeaponData
	bare.projectile = thruster.projectile.duplicate() as ProjectileData
	bare.projectile.push_acceleration = 0.0
	var without_push: WeaponProfile = WeaponProfile.of(bare)
	assert_gt(with_push.power, without_push.power * 1.5, "el empuje casi dobla lo que vale")
	assert_gt(with_push.power, 0.3, "no es un arma floja aunque haga 2 %")
	assert_lt(with_push.power, 0.6, "ni de las mas fuertes")


func test_bursts_blasts_and_endless_ammo_are_in_the_profile() -> void:
	var m16: WeaponData = ContentDB.get_weapon(ContentDB.WEAPON_M16)
	var single: WeaponData = m16.duplicate() as WeaponData
	single.burst_count = 1
	assert_gt(
		WeaponProfile.of(m16).power,
		WeaponProfile.of(single).power * 1.5,
		"la rafaga de 3 cuenta como tres balas por pulsacion",
	)
	var gold: WeaponData = ContentDB.get_weapon(ContentDB.WEAPON_GOLD_PISTOL)
	var plain: WeaponData = gold.duplicate() as WeaponData
	plain.blast_damage = 0.0
	assert_gt(
		WeaponProfile.of(gold).power,
		WeaponProfile.of(plain).power,
		"la explosion de la bala suma",
	)
	assert_true(gold.infinite_ammo)
	assert_between(WeaponProfile.of(gold).power, 0.5, 1.0, "la pistola dorada es de las fuertes")
	assert_lt(gold.spawn_weight, 0.5, "y por eso cae poco")
	var minigun: WeaponProfile = WeaponProfile.of(ContentDB.get_weapon(ContentDB.WEAPON_MINIGUN))
	var uzi: WeaponProfile = WeaponProfile.of(ContentDB.get_weapon(ContentDB.WEAPON_UZI))
	assert_gt(minigun.power, uzi.power, "la minigun, a 30 balas por segundo, pega mas que la uzi")


func test_random_mode_draws_by_spawn_weight_over_all_the_weapons() -> void:
	var spawner: WeaponSpawner = WeaponSpawner.new()
	spawner.set_seed(77)
	var counts: Dictionary[int, int] = { }
	var total: float = 0.0
	for weapon: WeaponData in ContentDB.get_weapons():
		counts[weapon.id] = 0
		total += weapon.spawn_weight
	var draws: int = 20000
	for index: int in draws:
		counts[spawner.pick_weapon(ContentDB.get_weapons()).id] += 1
	for weapon: WeaponData in ContentDB.get_weapons():
		var expected: float = draws * weapon.spawn_weight / total
		assert_almost_eq(
			float(counts[weapon.id]),
			expected,
			expected * 0.2 + 30.0,
			"%s (peso %s) sale %d veces de %d"
			% [weapon.display_name, weapon.spawn_weight, counts[weapon.id], draws],
		)
	var gold: int = counts[ContentDB.WEAPON_GOLD_PISTOL]
	var pistol: int = counts[ContentDB.WEAPON_PISTOL]
	assert_lt(
		gold * 3,
		pistol,
		"la pistola dorada (0.25) cae menos de un tercio que la pistola (1)",
	)
