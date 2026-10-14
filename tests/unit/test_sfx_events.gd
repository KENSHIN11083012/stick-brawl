extends GutTest
## Que sonido pide cada evento de armas, trampas y mecanicas: el disparo de cada una de las 19 armas,
## la salida y la explosion de cada lanzador, el tajo y la estocada, el golpe de cada trampa y lo que
## suena cuando cambia una mecanica del reloj (laser, paredes, plataforma fantasma, pendulo). Los
## sonidos en si (pico, duracion, espectro) los prueba test_sfx_world; los eventos de verdad en una
## partida, los escenarios guns2, rocket, grenade, thruster, weapon_mix, hit_feel y los de trampas.

const EXPECTED_SHOTS: Dictionary[int, StringName] = {
	ContentDB.WEAPON_PISTOL: SfxLibrary.PISTOL_SHOT,
	ContentDB.WEAPON_UZI: SfxGuns.SHOT_UZI,
	ContentDB.WEAPON_SHOTGUN: SfxGuns.SHOT_SHOTGUN,
	ContentDB.WEAPON_SNIPER: SfxGuns.SHOT_SNIPER,
	ContentDB.WEAPON_REVOLVER: SfxGuns.SHOT_REVOLVER,
	ContentDB.WEAPON_DESERT_EAGLE: SfxGuns.SHOT_DEAGLE,
	ContentDB.WEAPON_AK47: SfxGuns.SHOT_AK,
	ContentDB.WEAPON_M1: SfxGuns.SHOT_M1,
	ContentDB.WEAPON_MILITARY_SHOTGUN: SfxGuns.SHOT_SHOTGUN_MILITARY,
	ContentDB.WEAPON_M16: SfxGuns.SHOT_M16,
	ContentDB.WEAPON_GOLD_PISTOL: SfxGuns.SHOT_GOLD,
	ContentDB.WEAPON_MINIGUN: SfxGuns.SHOT_MINIGUN,
	ContentDB.WEAPON_LASER: SfxGuns.SHOT_LASER,
	ContentDB.WEAPON_BOUNCER: SfxGuns.SHOT_BOUNCER,
}
const ZONE: Rect2 = Rect2(-100.0, -300.0, 200.0, 300.0)


func test_every_gun_has_its_own_shot_and_the_pistol_keeps_its_own() -> void:
	var seen: Dictionary[StringName, int] = { }
	for id: int in EXPECTED_SHOTS:
		var weapon: WeaponData = ContentDB.get_weapon(id)
		assert_eq(SfxGuns.get_shot_sound(weapon), EXPECTED_SHOTS[id], weapon.display_name)
		seen[SfxGuns.get_shot_sound(weapon)] = id
	assert_eq(seen.size(), EXPECTED_SHOTS.size(), "ninguna arma de fuego comparte disparo")
	assert_eq(EXPECTED_SHOTS.size(), SfxGuns.SHOT_NAMES.size(), "y SHOT_NAMES las lista todas")
	for sound: StringName in seen:
		assert_true(SfxGuns.SHOT_NAMES.has(sound), "%s esta en SHOT_NAMES" % sound)
	assert_eq(SfxGuns.get_shot_sound(null), SfxLibrary.PISTOL_SHOT, "sin arma, el de la pistola")


func test_every_weapon_of_the_catalog_is_accounted_for() -> void:
	# Cada arma de la lista de ContentDB es de fuego con su disparo, un cuerpo a cuerpo o un lanzador.
	for weapon: WeaponData in ContentDB.get_weapons():
		match weapon.kind:
			WeaponData.Kind.HITSCAN:
				assert_true(EXPECTED_SHOTS.has(weapon.id), "%s tiene disparo" % weapon.display_name)
			WeaponData.Kind.MELEE:
				assert_ne(
					SfxGuns.get_swing_sound(weapon),
					SfxLibrary.PUNCH_WHOOSH,
					weapon.display_name,
				)
			WeaponData.Kind.LAUNCHER:
				assert_not_null(weapon.projectile, weapon.display_name)
				assert_true(SfxGuns.NAMES.has(SfxGuns.get_launch_sound(weapon.projectile)))


func test_launchers_have_their_launch_and_their_explosion_size() -> void:
	var rocket: WeaponData = ContentDB.get_weapon(ContentDB.WEAPON_ROCKET_LAUNCHER)
	var grenade: WeaponData = ContentDB.get_weapon(ContentDB.WEAPON_GRENADE_LAUNCHER)
	var thruster: WeaponData = ContentDB.get_weapon(ContentDB.WEAPON_THRUSTER)
	var gold: WeaponData = ContentDB.get_weapon(ContentDB.WEAPON_GOLD_PISTOL)
	assert_eq(SfxGuns.get_launch_sound(rocket.projectile), SfxGuns.ROCKET_LAUNCH)
	assert_eq(SfxGuns.get_launch_sound(grenade.projectile), SfxGuns.GRENADE_LAUNCH)
	assert_eq(SfxGuns.get_launch_sound(thruster.projectile), SfxGuns.THRUSTER_LAUNCH)
	assert_eq(SfxGuns.get_explosion_sound(rocket.projectile.blast_radius), SfxGuns.EXPLOSION_BIG)
	assert_eq(SfxGuns.get_explosion_sound(grenade.projectile.blast_radius), SfxGuns.EXPLOSION_BIG)
	assert_eq(
		SfxGuns.get_explosion_sound(thruster.projectile.blast_radius),
		SfxGuns.EXPLOSION_SMALL,
	)
	assert_eq(
		SfxGuns.get_explosion_sound(gold.blast_radius),
		SfxGuns.EXPLOSION_SMALL,
		"bala dorada",
	)


func test_melee_weapons_have_their_own_swing_and_the_fist_keeps_the_whoosh() -> void:
	var sword: WeaponData = ContentDB.get_weapon(ContentDB.WEAPON_SWORD)
	var spear: WeaponData = ContentDB.get_weapon(ContentDB.WEAPON_SPEAR)
	var pistol: WeaponData = ContentDB.get_weapon(ContentDB.WEAPON_PISTOL)
	assert_eq(SfxGuns.get_swing_sound(sword), SfxGuns.SWORD_SWING)
	assert_eq(SfxGuns.get_swing_sound(spear), SfxGuns.SPEAR_THRUST)
	assert_eq(SfxGuns.get_swing_sound(null), SfxLibrary.PUNCH_WHOOSH, "sin arma, el punetazo")
	assert_eq(SfxGuns.get_swing_sound(pistol), SfxLibrary.PUNCH_WHOOSH, "una pistola no tajea")
	assert_eq(SfxGuns.get_swing_volume_db(sword, -12.0), SfxGuns.SWING_VOLUME_DB)
	assert_eq(SfxGuns.get_swing_volume_db(null, -12.0), -12.0)


func test_every_trap_hit_has_its_sound_except_the_crusher() -> void:
	assert_eq(SfxTraps.get_hit_sound(TrapAuthority.ATTACK_SPIKES), SfxTraps.SPIKES)
	assert_eq(SfxTraps.get_hit_sound(TrapAuthority.ATTACK_LAVA), SfxTraps.LAVA)
	assert_eq(SfxTraps.get_hit_sound(TrapAuthority.ATTACK_SAW), SfxTraps.SAW)
	assert_eq(SfxTraps.get_hit_sound(TrapAuthority.ATTACK_LASER), SfxTraps.LASER_HIT)
	assert_eq(SfxTraps.get_hit_sound(TrapAuthority.ATTACK_SWEEP_LASER), SfxTraps.LASER_HIT)
	assert_eq(SfxTraps.get_hit_sound(TrapAuthority.ATTACK_PENDULUM), SfxTraps.PENDULUM_HIT)
	assert_eq(
		SfxTraps.get_hit_sound(TrapAuthority.ATTACK_CRUSHER),
		&"",
		"las paredes suenan al cerrarse, no ademas al golpear",
	)
	assert_eq(SfxTraps.get_hit_sound(ContentDB.ATTACK_JAB), &"", "un puno no es una trampa")
	for kind: int in TrapAuthority.ATTACKS:
		var attack: AttackData = TrapAuthority.ATTACKS[kind]
		if kind != HazardAnchor.Kind.CRUSHER:
			assert_ne(SfxTraps.get_hit_sound(attack.id), &"", "trampa %d" % kind)


func test_the_laser_hums_once_when_it_turns_on() -> void:
	var laser: TrapLaser = autofree(TrapLaser.new()) as TrapLaser
	laser.setup(1, HazardAnchor.Kind.LASER, ZONE, null)
	var sfx: TrapSfx = autofree(TrapSfx.create(null, null)) as TrapSfx
	var nobody: PackedVector2Array = PackedVector2Array()
	var on_at: int = TrapLaser.OFF_MS + TrapLaser.WARNING_MS
	assert_eq(sfx.observe(laser, 100, nobody), &"", "la primera vez solo apunta")
	assert_eq(sfx.observe(laser, TrapLaser.OFF_MS + 50, nobody), &"", "el aviso no suena")
	assert_eq(sfx.observe(laser, on_at, nobody), SfxTraps.LASER_ON, "al encenderse")
	assert_eq(sfx.observe(laser, on_at + 400, nobody), &"", "encendido no vuelve a sonar")
	assert_eq(sfx.observe(laser, TrapLaser.CYCLE_MS + 10, nobody), &"", "al apagarse, tampoco")
	assert_eq(
		sfx.observe(laser, TrapLaser.CYCLE_MS + on_at, nobody),
		SfxTraps.LASER_ON,
		"el rayo siguiente",
	)
	assert_eq(TrapSfx.get_volume_db(SfxTraps.LASER_ON), SfxTraps.LASER_ON_VOLUME_DB)


func test_a_laser_that_is_already_on_when_the_round_starts_stays_quiet() -> void:
	var laser: TrapLaser = autofree(TrapLaser.new()) as TrapLaser
	laser.setup(1, HazardAnchor.Kind.LASER, ZONE, null)
	var sfx: TrapSfx = autofree(TrapSfx.create(null, null)) as TrapSfx
	var on_at: int = TrapLaser.OFF_MS + TrapLaser.WARNING_MS
	assert_eq(sfx.observe(laser, on_at + 100, PackedVector2Array()), &"")
	assert_eq(sfx.observe(laser, on_at + 200, PackedVector2Array()), &"")


func test_the_crushing_walls_thud_once_when_they_close() -> void:
	var crusher: MechCrusher = autofree(MechCrusher.new()) as MechCrusher
	crusher.setup(2, HazardAnchor.Kind.CRUSHER, ZONE, null)
	var sfx: TrapSfx = autofree(TrapSfx.create(null, null)) as TrapSfx
	var crush: MechCrush = crusher.crush
	var held_at: int = crush.open_ms + crush.warning_ms + crush.close_ms
	var nobody: PackedVector2Array = PackedVector2Array()
	assert_eq(sfx.observe(crusher, 100, nobody), &"")
	assert_eq(sfx.observe(crusher, crush.open_ms + 100, nobody), &"", "avisando no suena")
	assert_eq(
		sfx.observe(crusher, crush.open_ms + crush.warning_ms + 100, nobody),
		&"",
		"cerrandose, no",
	)
	assert_eq(sfx.observe(crusher, held_at, nobody), SfxTraps.CRUSH, "al cerrarse del todo")
	assert_eq(sfx.observe(crusher, held_at + 200, nobody), &"", "cerradas, una sola vez")
	assert_eq(sfx.observe(crusher, crush.get_cycle_ms() - 10, nobody), &"", "abriendose, nada")
	assert_eq(
		sfx.observe(crusher, crush.get_cycle_ms() + held_at, nobody),
		SfxTraps.CRUSH,
		"el ciclo siguiente",
	)


func test_the_ghost_platform_warns_softly_once_before_it_goes() -> void:
	var ghost: MechGhost = autofree(MechGhost.new()) as MechGhost
	ghost.setup(3, HazardAnchor.Kind.GHOST, ZONE, null)
	var sfx: TrapSfx = autofree(TrapSfx.create(null, null)) as TrapSfx
	var blink: MechBlink = ghost.blink
	var nobody: PackedVector2Array = PackedVector2Array()
	assert_eq(sfx.observe(ghost, 100, nobody), &"")
	assert_eq(sfx.observe(ghost, blink.solid_ms - 10, nobody), &"", "firme, nada")
	assert_eq(
		sfx.observe(ghost, blink.solid_ms, nobody),
		SfxTraps.GHOST_WARN,
		"al empezar el aviso",
	)
	assert_eq(sfx.observe(ghost, blink.solid_ms + 300, nobody), &"", "el aviso suena una sola vez")
	assert_eq(
		sfx.observe(ghost, blink.solid_ms + blink.warning_ms + 50, nobody),
		&"",
		"al irse, nada",
	)
	assert_eq(
		sfx.observe(ghost, blink.get_cycle_ms() + blink.solid_ms, nobody),
		SfxTraps.GHOST_WARN,
	)


func test_the_pendulum_whistles_only_for_someone_close() -> void:
	var pendulum: MechPendulum = autofree(MechPendulum.new()) as MechPendulum
	pendulum.setup(4, HazardAnchor.Kind.PENDULUM, ZONE, null)
	var sfx: TrapSfx = autofree(TrapSfx.create(null, null)) as TrapSfx
	var period: int = pendulum.swing.period_ms
	# Cruza el punto bajo a 1/4 y a 3/4 del periodo.
	var quarter: int = floori(float(period) * 0.25)
	var three_quarters: int = floori(float(period) * 0.75)
	var near: PackedVector2Array = PackedVector2Array(
		[pendulum.get_ball_at(float(quarter)) + Vector2(50.0, 0.0)]
	)
	var far: PackedVector2Array = PackedVector2Array(
		[pendulum.get_ball_at(float(quarter)) + Vector2(900.0, 0.0)]
	)
	assert_eq(sfx.observe(pendulum, quarter - 100, near), &"", "la primera vez solo apunta")
	assert_eq(
		sfx.observe(pendulum, quarter + 100, near),
		SfxTraps.PENDULUM_WHOOSH,
		"pasa cerca de alguien",
	)
	assert_eq(sfx.observe(pendulum, quarter + 300, near), &"", "una vez por pasada")
	assert_eq(sfx.observe(pendulum, three_quarters - 100, far), &"")
	assert_eq(sfx.observe(pendulum, three_quarters + 100, far), &"", "lejos de todos no suena")
	assert_eq(sfx.observe(pendulum, period + quarter - 100, far), &"")
	assert_eq(
		sfx.observe(pendulum, period + quarter + 100, PackedVector2Array()),
		&"",
		"sin nadie, nada",
	)
	assert_lt(TrapSfx.get_volume_db(SfxTraps.PENDULUM_WHOOSH), -3.0, "flojo")


func test_other_traps_make_no_sound_on_their_own() -> void:
	var spikes: Trap = autofree(Trap.new()) as Trap
	spikes.setup(5, HazardAnchor.Kind.SPIKES, ZONE, null)
	var sfx: TrapSfx = autofree(TrapSfx.create(null, null)) as TrapSfx
	for elapsed: int in [0, 1000, 5000, 9000]:
		assert_eq(sfx.observe(spikes, elapsed, PackedVector2Array()), &"")


func test_the_ghost_and_laser_do_not_confuse_their_memories() -> void:
	# Cada trampa recuerda su propio estado (por numero): dos a la vez no se pisan.
	var laser: TrapLaser = autofree(TrapLaser.new()) as TrapLaser
	laser.setup(1, HazardAnchor.Kind.LASER, ZONE, null)
	var ghost: MechGhost = autofree(MechGhost.new()) as MechGhost
	ghost.setup(2, HazardAnchor.Kind.GHOST, ZONE, null)
	var sfx: TrapSfx = autofree(TrapSfx.create(null, null)) as TrapSfx
	var nobody: PackedVector2Array = PackedVector2Array()
	assert_eq(sfx.observe(laser, 100, nobody), &"")
	assert_eq(sfx.observe(ghost, 100, nobody), &"")
	var heard: PackedStringArray = PackedStringArray()
	for elapsed: int in range(100, 12000, 50):
		for trap: Trap in [laser, ghost]:
			var sound: StringName = sfx.observe(trap, elapsed, nobody)
			if sound != &"":
				heard.append("%s@%d" % [sound, elapsed])
	assert_eq(
		heard.size(),
		5,
		"en 12 s: tres rayos y dos avisos de plataforma (%s)" % ", ".join(heard),
	)


func test_far_mechanics_are_quieter_and_then_silent() -> void:
	assert_eq(TrapSfx.get_distance_db(0.0), 0.0)
	assert_eq(TrapSfx.get_distance_db(TrapSfx.HEARD_FULL_PX), 0.0, "cerca, entero")
	assert_almost_eq(
		TrapSfx.get_distance_db((TrapSfx.HEARD_FULL_PX + TrapSfx.HEARD_FAR_PX) * 0.5),
		TrapSfx.HEARD_FAR_DB * 0.5,
		0.001,
		"a mitad de camino, a mitad de bajada",
	)
	assert_eq(TrapSfx.get_distance_db(TrapSfx.HEARD_FAR_PX), -INF, "lejos no se oye")
	assert_eq(TrapSfx.get_distance_db(9999.0), -INF)
	var centers: PackedVector2Array = PackedVector2Array([Vector2(0.0, 0.0), Vector2(300.0, 400.0)])
	assert_almost_eq(TrapSfx.get_nearest_distance(Vector2(300.0, 100.0), centers), 300.0, 0.001)
	assert_eq(
		TrapSfx.get_nearest_distance(Vector2.ZERO, PackedVector2Array()),
		INF,
		"sin jugadores",
	)
	var previous: float = 0.0
	for distance: int in range(0, 1600, 50):
		var db: float = TrapSfx.get_distance_db(float(distance))
		assert_lte(db, previous, "no sube al alejarse (%d px)" % distance)
		previous = db
