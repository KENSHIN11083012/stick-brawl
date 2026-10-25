extends GutTest
## Trampas que castigan (sub-fase P7): cuales matan al tocarlas y cuanto lanzan las demas. Lo que mata
## de verdad, con la partida, lo prueban test_trap_lava, test_trap_laser y los escenarios de trampas.
##
## "Saca del nivel" se mide contra el golpe fuerte: lanzado al 120 % ya saca del nivel a un rival que
## esta en el centro de la plataforma (docs/TUNING.md, 4e). Una trampa que lanza tanto como eso saca
## del nivel; una que lanza menos, no.

const KILLS_FROM: float = 80.0
const SURVIVES_BELOW: float = 30.0
const STRONG_KILLS_AT: float = 120.0
const PUNISHING: Array[int] = [
	HazardAnchor.Kind.SPIKES,
	HazardAnchor.Kind.SAW,
	HazardAnchor.Kind.PENDULUM,
]


func _speed(attack: AttackData, percent_before: float) -> float:
	var kb: float = attack.compute_knockback(percent_before + attack.damage)
	return Knockback.get_launch_speed(kb, SpawnManager.CONFIG.max_launch_speed)


func test_lava_lasers_and_crushers_kill_and_the_rest_do_not() -> void:
	for kind: int in [
		HazardAnchor.Kind.LAVA,
		HazardAnchor.Kind.LASER,
		HazardAnchor.Kind.SWEEP_LASER,
		HazardAnchor.Kind.CRUSHER,
	]:
		assert_true(Trap.LETHAL_KINDS.has(kind), "%d mata" % kind)
	for kind: int in PUNISHING:
		assert_false(Trap.LETHAL_KINDS.has(kind), "%d no mata: castiga" % kind)


func test_spikes_saw_and_pendulum_kill_from_eighty_percent_but_not_below_thirty() -> void:
	var strong: float = _speed(ContentDB.get_attack(ContentDB.ATTACK_STRONG_PUNCH), STRONG_KILLS_AT)
	for kind: int in PUNISHING:
		var attack: AttackData = TrapAuthority.ATTACKS[kind]
		assert_gte(attack.damage, 30.0, "%s hace mucho dano" % attack.display_name)
		assert_gte(
			_speed(attack, KILLS_FROM),
			strong,
			"%s al %.0f %% lanza como el golpe fuerte al %.0f %%"
			% [attack.display_name, KILLS_FROM, STRONG_KILLS_AT],
		)
		assert_lt(
			_speed(attack, SURVIVES_BELOW),
			strong,
			"%s al %.0f %% aun no saca del nivel" % [attack.display_name, SURVIVES_BELOW],
		)


func test_bosses_hit_as_before() -> void:
	var damages: Dictionary[int, float] = {
		HazardAnchor.Kind.BOSS_DOORKEEPER: 16.0,
		HazardAnchor.Kind.BOSS_ARMOUR: 14.0,
	}
	for kind: int in damages:
		if TrapAuthority.ATTACKS.has(kind):
			assert_eq(TrapAuthority.ATTACKS[kind].damage, damages[kind])
