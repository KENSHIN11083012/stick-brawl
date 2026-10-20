# Lanza un host y sus clientes en esta maquina (127.0.0.1) con un escenario de red, espera a que
# terminen solos, mata lo que quede y da el veredicto. Corre en TIEMPO REAL: nunca --fixed-fps
# (desacopla la simulacion del reloj y cada proceso iria a su ritmo).
# Un caso puede pedir que se mate a uno de sus procesos a mitad (caida brusca): ver "Kill" mas abajo.
# Uso: powershell -NoProfile -ExecutionPolicy Bypass -File tools\run_net_pair.ps1 -Scenario net_smoke -Case basic
# -SimSeed <n>: semilla del simulador de mala red (--net-sim-seed); solo cuenta en los casos con --net-sim.
param(
    [Parameter(Mandatory = $true)][string]$Scenario,
    [string]$Case = 'basic',
    [int]$TimeoutSec = 60,
    [int]$SimSeed = 1,
    # SOLO PARA PROBAR gate.ps1 (ADR-007): falla sin lanzar Godot, dejando un log falso. Nunca se usa a mano:
    # exige ademas la variable de entorno SB_GATE_TEST_FAIL, que solo pone quien prueba el gate.
    [switch]$SimulateFail
)

. "$PSScriptRoot\_godot.ps1"
. "$PSScriptRoot\_traces.ps1"

# Limites del titere frente al stickman real, a la misma hora de red (ver _traces.ps1).
$syncLimits = @{ MaxMean = 2.0; MaxP95 = 6.0; MaxDelay = 150.0; MinSamples = 300 }
# Lo mismo con mala red simulada (50 ms +/-10 ms y 3 % de perdida en cada sentido).
$lagLimits = @{ MaxMean = 4.0; MaxP95 = 15.0; MaxDelay = 150.0; MinSamples = 300 }
$lagSim = '--net-sim=50,10,3'
# Una red aun peor, sin jitter ni perdida, para las variantes _late: 120 ms en cada sentido.
$strongLagSim = '--net-sim=120,0,0'
# Tres procesos con mala red: el titere de un cliente visto por OTRO cliente cruza dos tramos
# (cliente -> host -> cliente, ~115 ms). Su retraso de interpolacion se adapta y tiene limite propio.
# Los frames sin datos (<= 5 %, lo comprueba el escenario) se cuentan desde el primer frame de cada
# titere, sin calentamiento.
$lagRelayLimits = @{ MaxMean = 4.0; MaxP95 = 15.0; MaxDelay = 150.0; MaxDelayRelayed = 250.0; MinSamples = 300 }
# Un arma suelta dibujada en un cliente frente al cuerpo del host, a la misma hora de red y solo mientras
# cae (una caida dura alrededor de 1 s: pocas muestras por arma). Su estado viaja 15 veces por segundo,
# la mitad que el de los jugadores, asi que se dibuja un intervalo mas atras: con mala red el retraso
# es mayor que el de un titere.
$weaponLimits = @{ MaxMean = 4.0; MaxP95 = 12.0; MaxDelay = 150.0; MinSamples = 40 }
$weaponLagLimits = @{ MaxMean = 4.0; MaxP95 = 12.0; MaxDelay = 250.0; MinSamples = 40 }
# Armas en la mano: lo que decide el host (quien lleva cada arma, el %, los golpes) igual en todos.
$weaponCompare = @('percents', 'commit_log', 'holder_log', 'drop_log', 'safe_log', 'weapons', 'registry',
    'player_nodes', 'last_event_seq')
$weaponShow = @('contest_holder', 'held_aim_error_deg', 'held_aim_sample_early_ms', 'armed_flag_ms', 'grip_worst_px', 'grip_frames',
    'thrown_hit_move_px', 'orphan_distance_px', 'discards', 'pickups_requested', 'throws_requested',
    'weapons_after_peers_left')
# La pistola: municion, % y registros de disparos y golpes, iguales en todos.
$pistolCompare = @('percent_after_hits', 'percents', 'commit_log', 'ammo_log', 'shot_log', 'directions',
    'weapons', 'registry', 'player_nodes', 'last_event_seq')
$pistolShow = @('directions', 'aim_off_nominal_deg', 'tracer_delay_ms', 'mash_shots_per_second',
    'mash_shortest_interval_ticks', 'shots_triggered', 'dry_clicks', 'tracers_shown', 'discards', 'forged_sent')
# El director de armas: registros de apariciones, reposos y retiradas, iguales en el host y el cliente.
$directorCompare = @('spawn_log', 'rest_log', 'gone_log', 'weapons_in_lobby', 'registry', 'last_event_seq',
    'world_nodes', 'rejected_requests')
$directorShow = @('mode', 'first_choice', 'first_x', 'first_picks', 'first_situation', 'first_prior',
    'first_posterior', 'first_veip', 'first_certainty_equivalent', 'first_tree_path', 'decisions',
    'decisions_waited', 'decision_usec_max', 'decision_usec_avg', 'max_loose_seen')
# La uzi, la escopeta y el sniper: municion, % y registros de disparos (cada perdigon es uno) y golpes,
# iguales en todos.
$gunsCompare = @('percents', 'commit_log', 'ammo_log', 'shot_log', 'weapons', 'registry', 'player_nodes',
    'last_event_seq', 'cartridges', 'bullets', 'tracers_shown', 'flashes_shown', 'sniper_percent')
$gunsShow = @('burst_shots_per_second', 'burst_shortest_interval_ticks', 'burst_seen_per_second',
    'burst_seen_in_window', 'push_floor_px', 'push_platform', 'sight_wall_px', 'sight_wall_expected_px',
    'sight_open_px', 'shots_triggered', 'discards', 'forged_sent')
# Las armas de fuego de la segunda tanda: municion, % y registros de disparos (cada bala es una) y golpes,
# iguales en todos. No se compara lo que depende de los trazos dibujados en el PC del tirador.
$guns2Compare = @('percents', 'commit_log', 'ammo_log', 'shot_log', 'weapons', 'registry', 'player_nodes',
    'last_event_seq', 'cartridges', 'bullets', 'laser_object_rest')
$guns2Show = @('recoils', 'rate_ak47', 'gap_revolver', 'gap_m1', 'military_pellets_at_400', 'minigun_lift_px',
    'minigun_widest_deg', 'laser_launch_px', 'laser_object_push_px', 'blast_hits_opened', 'shots_triggered',
    'discards', 'forged_sent')
# La espada y la lanza: % y registros de golpes y de armas, iguales en todos.
$meleeCompare = @('percents', 'commit_log', 'holder_log', 'safe_log', 'weapons', 'registry', 'player_nodes',
    'last_event_seq')
$meleeShow = @('attack_ids', 'standing_error_px', 'combat_discards', 'forged_sent')

# Lo que tarda en estar todo en marcha antes de matar a un proceso (segundos desde el ultimo lanzado).
$killAfterSec = 4

# Medidas que comparan y ensenan los casos de ko_stocks (4f).
$koCompare = @('stocks_log', 'ko_log', 'winners', 'phase_log', 'registry', 'last_event_seq')
$koShow = @('respawn_delays_ms', 'spawn_margins_px', 'invincible_ms_from_spawn', 'invincible_flag_ms',
    'invincible_flag_tolerance_ms', 'invincible_min_alpha', 'invincible_discards', 'forced_ko_after_seen_ms',
    'forced_ko_after_throw_ms', 'silence_ko_ms', 'discards', 'leave_end_ms', 'stocks_after_leave',
    'ko_sounds', 'ko_bursts', 'reports_sent', 'ko_to_despawn_usec', 'ko_to_despawn_ticks')
# Y los de hud_crown (4g).
$hudCompare = @('names_final', 'hud_log', 'hud_final', 'winners', 'results_log', 'crown_log', 'phase_log',
    'registry', 'last_event_seq')
$hudShow = @('names', 'lobby_slots', 'timer_shown_s', 'timer_expected_s', 'timer_texts', 'crown_samples',
    'crown_max_error_px', 'crown_wearer_move_px', 'crown_wearer_rise_px', 'crown_after_leave',
    'percent_width_needed_px', 'percent_width_room_px', 'screen', 'hud_checks', 'title_font')
# Las armas con las reglas de partida (KO, invencibilidad): mismos registros en todos.
$rulesCompare = @('commit_log', 'holder_log', 'drop_log', 'gone_log', 'safe_log', 'shot_log', 'ko_log',
    'stocks', 'winner', 'registry')
$rulesShow = @('sword_after_ko', 'hits_refused_while_invincible', 'invincible_until_offset_ms',
    'weapons_at_round_end', 'weapons_in_lobby')

# Casos por escenario: argumentos extra de host y cliente, numero de clientes y codigo de salida esperado.
# Compare (opcional): medidas del escenario que deben valer lo mismo en todos los procesos.
# Traces (opcional): limites para cruzar las trazas de pose de todos los procesos.
# Kill (opcional): 'host' o 'client<n>'. Ese proceso recibe ademas --wait-kill (no termina nunca por su
#   cuenta) y el lanzador lo mata de golpe, por su PID, KillAfterSec segundos despues de lanzar al ultimo:
#   no debe dejar centinela. Los demas deben terminar con su veredicto normal, y las medidas de Compare
#   se comparan solo entre ellos.
# Show (opcional): medidas que se imprimen de cada proceso que termina, para leerlas sin abrir el volcado.
# TimeoutSec (opcional): tiempo maximo del caso, si necesita mas que el del parametro.
# ClientArgs<n> (opcional): argumentos extra solo para el cliente n (ademas de ClientArgs).
# CompareSkip (opcional): procesos ('client2'...) que no entran en Compare (no miden lo mismo).
# StartSync (opcional): ms. Cada proceso anota la hora de la maquina a la que empezo cada ronda
#   (playing_unix_ms) y el host la hora a la que debia empezar (start_unix_ms): no pueden diferir mas.
#   Todos los procesos corren en esta maquina, asi que su reloj es el mismo.
# HitLatency (opcional): ms. Cada proceso anota la hora de la maquina a la que propuso cada golpe
#   (proposal_unix_ms) y a la que aplico cada lanzamiento a una victima suya (applied_unix_ms), con la
#   misma clave "atacante:ataque". De la propuesta al lanzamiento no puede pasar mas.
# HitLatencyMin (opcional): ms. Y tampoco menos (para el caso en que el host espera su plazo).
# PuffLatency (opcional): ms. El host anota la hora de cada bocanada de humo de su atacante y el cliente
#   la de cada bocanada del titere: las mismas, y cada una no mas tarde que su retraso de interpolacion
#   mas esto.
$hitCompare = @('percent_after_jabs', 'percents', 'commit_log', 'registry', 'player_nodes', 'last_event_seq')
$hitShow = @('launches', 'reaction_ms', 'discards', 'commit_delays_ms', 'forged_sent')
# Medidas que comparan y ensenan los casos de las trampas (Fase 8).
$trapCompare = @('percents', 'commit_log', 'trap_log', 'level', 'trap_count', 'registry', 'last_event_seq')
$trapShow = @('launch', 'launch_speed', 'hitstun_ticks', 'touches_sent', 'touch_times_ms', 'touch_seen_late_ms',
    'b_gaps_ms', 'trap_hit_times_ms', 'trap_predictions',
    'trap_discards', 'touches_accepted', 'discards', 'peak_separation_px')
$lavaShow = @('launch_speeds', 'a_rise_px', 'a_lowest_y', 'a_life_changed', 'a_tenths', 'b_end', 'victim_stocks_lost',
    'a_commit_to_respawn_usec', 'a_commit_to_respawn_ticks')
# Trampas que cambian con el reloj: lo que dice su funcion en cada marca debe salir igual en todos.
$trackCompare = @('track', 'track_marks')
$trackShow = @('track_worst_late_ms', 'track_show_error_px', 'track_show_age_ms')
$sawShow = @('a_hits', 'a_first_pure_ms', 'a_last_pure_ms', 'a_touch_times_ms', 'a_first_touch_late_ms')
$laserShow = @('b_hits', 'b_touch_times_ms', 'b_first_touch_late_ms', 'c_hits', 'c_end_x')
# Las cajas no hacen dano: no hay golpes que cruzar (una medida vacia no se puede comparar).
$crateCompare = @('percents', 'level', 'trap_count', 'registry', 'last_event_seq', 'crate_log', 'crates')
$crateShow = @('run_into_px', 'b_end_x', 'strikes_sent', 'strikes_accepted', 'crate_discards', 'trap_discards',
    'peak_separation_px')
# Mecanicas de mapa (piezas que se mueven con el reloj de la ronda). 'mech_marks' es la huella de donde
# dice la funcion que esta cada pieza en cada marca: debe salir igual en todos los procesos.
$mechCompare = @('percents', 'level', 'trap_count', 'registry', 'last_event_seq', 'mech_marks')
$mechShow = @('mech_mark_first', 'mech_mark_last', 'mech_show_error_px', 'mech_show_age_ms', 'peak_separation_px',
    'trap_discards')
$platformShow = @('a_drag_px', 'a_height_error_px', 'a_ungrounded_ticks', 'a_seen_spread_x_px',
    'a_seen_spread_y_px', 'a_seen_height_error_px', 'a_seen_middle', 'b_run_right_advance_px',
    'b_run_left_advance_px', 'b_jump_rise_px', 'b_jump_landed_tick', 'c_drag_px', 'c_height_error_px',
    'c_ungrounded_ticks', 'c_seen_spread_x_px', 'c_seen_spread_y_px', 'c_seen_height_error_px', 'c_seen_middle',
    'd_jump_1_rise_px', 'd_jump_1_landed_tick', 'd_jump_2_rise_px', 'd_jump_2_landed_tick')
$spinShow = @('a_slip_px', 'a_off_ticks', 'a_seen_slip_px', 'a_seen_lift_px', 'b_slid_px', 'b_gone_at_60',
    'b_end_hip', 'c_slip_px', 'c_off_ticks', 'c_ground_speed_px_s', 'c_seen_slip_px', 'd_air_ticks',
    'd_landed_tick')
$beltShow = @('a_seen_speed_px_s', 'a_ground_speed_px_s', 'a_off_ticks', 'a_end_hip', 'b_speed_px_s',
    'c_speed_px_s')
$ghostShow = @('mech_solid_lag_ms', 'a_off_ticks', 'a_fall_delay_ms', 'a_end_hip', 'b_stood_inside_ticks',
    'b_peak_separation_px', 'b_end_hip', 'c_end_hip')
$crusherShow = @('a_hits', 'a_first_pure_phase_ms', 'a_first_touch_late_ms', 'b_hits', 'b_pushed_px', 'c_hits',
    'c_tenths')
$pillarShow = @('pillar_changes_sent', 'mech_worst_step_px', 'a_change_late_ms', 'b_change_late_ms',
    'c_change_late_ms', 'd_change_late_ms', 'a_depth_px', 'a_height_error_px', 'a_off_ticks',
    'a_seen_hip_height_px', 'a_seen_height_error_px', 'c_depth_before_px', 'd_depth_before_px', 'end_depth_px')
$sweepShow = @('launches', 'a_out_tenths', 'a_back_tenths', 'b_hits', 'b_tenths', 'b_first_pure_ms',
    'b_first_touch_late_ms')
$pendulumShow = @('a_hits', 'a_tenths', 'b_hits', 'b_tenths', 'b_first_pure_ms', 'b_first_touch_late_ms')
# Las armas explosivas (6d): %, municion y registros de disparos, finales de proyectil (explosiones) y
# golpes, iguales en todos. Lo que se dibuja frente a la trayectoria que anuncia el host, se ensena.
$rocketCompare = @('percents', 'commit_log', 'ammo_log', 'fired_log', 'end_log', 'weapons', 'registry',
    'player_nodes', 'last_event_seq', 'explosions_seen', 'flashes_shown')
$explosiveShow = @('edge_percent', 'mid_percent', 'self_percent', 'ground_percent', 'jump_percent', 'jump_rise_px',
    'path_error_px', 'end_overshoot_max_px', 'predicted_legs', 'predictions_confirmed', 'predictions_corrected',
    'prediction_error_max_px', 'prediction_error_max_ms', 'launches_requested', 'dry_clicks', 'discards',
    'forged_sent', 'blast_log')
$grenadeCompare = @('percents', 'commit_log', 'ammo_log', 'fired_log', 'bounce_log', 'end_log', 'weapons',
    'registry', 'player_nodes', 'last_event_seq', 'explosions_seen', 'flashes_shown', 'bounces_seen')
$grenadeShow = $explosiveShow + @('fuse_ticks_seen', 'first_shot_bounces', 'through_closest_px', 'drop_percent')
$thrusterCompare = @('percents', 'commit_log', 'ammo_log', 'fired_log', 'stuck_log', 'end_log', 'weapons',
    'registry', 'player_nodes', 'last_event_seq', 'explosions_seen', 'flashes_shown', 'stuck_seen', 'stocks')
$thrusterShow = $explosiveShow + @('one_percent', 'push_one_px', 'lift_rise_px', 'stack_push_px', 'stack_most_stuck',
    'stack_fired_ms', 'stack_stuck', 'stack_edge_ms', 'stack_ko_ms')
$explosiveCrateCompare = @('level', 'crates', 'crate_log', 'fired_log', 'end_log', 'registry', 'player_nodes',
    'last_event_seq', 'explosions_seen', 'flashes_shown')
$explosiveCrateShow = $explosiveShow + @('grenade_end_y', 'crates_damaged')
# Cajas fisicas (segunda tanda de mecanicas): lo que debe salir igual con todo quieto.
$boxCompare = @('percents', 'level', 'registry', 'last_event_seq', 'box_rest_log', 'box_gone_log',
    'boxes_final')
$boxShow = @('a_rest_ms', 'a_top_drift_px', 'b_rest_ms', 'b_moved', 'b_top_drop_px', 'b_strikes_accepted', 'c_drop_px',
    'c_seen_min_px', 'c_seen_max_px', 'c_seen_max_at_ms', 'c_seen_max_box_drop_px', 'c_off_ticks', 'd_field_moved', 'd_awake_peak', 'd_box_step_ms',
    'd_box_step_peak_ms', 'd_physics_step_ms', 'd_base_physics_step_ms', 'd_wall_tick_ms', 'd_base_wall_tick_ms',
    'box_rests', 'box_rest_error_px',
    'box_state_packets_sent', 'box_state_entries_sent', 'box_state_packets_received', 'box_state_malformed',
    'box_wakes', 'box_pushes', 'box_discards', 'peak_separation_px')
# Piezas con estado (barriles, hielo, cadenas): lo que debe salir igual.
$propCompare = @('percents', 'level', 'registry', 'last_event_seq', 'prop_log', 'props')
$barrelShow = @('a_explode_after_strike_ms', 'a_seen_lit_to_explode_ms', 'a_tenths', 'b_explode_after_shot_ms',
    'b_chain_ms', 'explosion_log', 'barrel_blast_log', 'prop_strikes_sent', 'prop_strikes_accepted', 'prop_discards',
    'peak_separation_px')
$iceShow = @('a_fall_ms', 'a_drop_px', 'b_block_toughness', 'slab_log', 'prop_strikes_accepted',
    'prop_strikes_without_effect', 'prop_discards', 'peak_separation_px')
$bossShow = @('b_wake_ms', 'c_woke_ms', 'boss_log', 'trap_hit_times_ms', 'prop_strikes_accepted', 'prop_discards',
    'peak_separation_px')
$chainShow = @('a_sway_px', 'b_drop_px', 'chain_log', 'hang_show_error_px', 'prop_discards', 'peak_separation_px')
$cases = @{
    # Golpes validados por el host. Atacante en el cliente y victima en el host: 5 jabs = 25.0 % en los
    # dos procesos, mismos golpes confirmados en el mismo orden, y las peticiones falsas descartadas.
    'hit_pipeline/client_attacks' = @{ Clients = 1; HostArgs = @('--attacker=1', '--victim=0')
        ClientArgs = @('--attacker=1', '--victim=0'); HostExit = 0; ClientExit = 0; TimeoutSec = 90
        Compare = $hitCompare; Show = $hitShow; HitLatency = 250 }
    # Al reves: ataca el jugador del host y la victima la simula el cliente.
    'hit_pipeline/host_attacks'   = @{ Clients = 1; HostArgs = @(); ClientArgs = @(); HostExit = 0; ClientExit = 0
        TimeoutSec = 90; Compare = $hitCompare; Show = $hitShow; HitLatency = 250 }
    # M3: el host con 2 jugadores y un cliente con 1. Ataca el segundo jugador del host al del cliente.
    'hit_pipeline/m3'             = @{ Clients = 1; HostArgs = @('--local-players=2', '--attacker=1', '--victim=2')
        ClientArgs = @('--attacker=1', '--victim=2'); HostExit = 0; ClientExit = 0; TimeoutSec = 90
        Compare = $hitCompare; Show = $hitShow; HitLatency = 250 }
    # El proceso de la victima (el cliente) no responde nunca: el host da cada golpe por bueno a los
    # 400 ms y la victima sale lanzada entonces. Un golpe a una victima que reaparece antes: VOID.
    'hit_pipeline/mute'           = @{ Clients = 1; HostArgs = @('--plan=mute'); ClientArgs = @('--plan=mute')
        HostExit = 0; ClientExit = 0; TimeoutSec = 90
        Compare = $hitCompare; Show = $hitShow; HitLatency = 600; HitLatencyMin = 340 }
    # Con mala red y dos clientes: ataca el jugador de un cliente al del otro (el camino mas largo:
    # cliente -> host -> cliente). Mismo % en los tres procesos y lanzamiento en <= 250 ms.
    'hit_pipeline/lag'            = @{ Clients = 2; HostArgs = @('--attacker=1', '--victim=2', $lagSim)
        ClientArgs = @('--attacker=1', '--victim=2', $lagSim); HostExit = 0; ClientExit = 0; TimeoutSec = 90
        Compare = $hitCompare; Show = $hitShow; HitLatency = 250 }
    # Regresion de una carrera del guion: el cliente (que ataca) envia las dos peticiones falsas de despues del
    # golpe fuerte tarde: la de "desde lejos" 60 ticks y la de "fuera de PLAYING" 200. El host no cierra la ronda
    # hasta haber rechazado la primera ni cuenta los descartes antes de haber rechazado la segunda.
    'hit_pipeline/forge_late'     = @{ Clients = 1; HostArgs = @('--attacker=1', '--victim=0')
        ClientArgs = @('--attacker=1', '--victim=0', '--far-late=60', '--phase-late=200'); HostExit = 0; ClientExit = 0; TimeoutSec = 90
        Compare = $hitCompare; Show = $hitShow; HitLatency = 250 }
    # Regresion de otra carrera del guion: con mala red y dos clientes, los dos colocan a sus jugadores 120 ticks
    # tarde para la peticion "desde lejos", que sale a su hora de siempre. Ahora se deja 1 s desde que se
    # colocan de verdad, cuando el host ya los ve lejos.
    'hit_pipeline/place_late'     = @{ Clients = 2; HostArgs = @('--attacker=1', '--victim=2', $lagSim)
        ClientArgs = @('--attacker=1', '--victim=2', '--place-late=120', $lagSim); HostExit = 0; ClientExit = 0; TimeoutSec = 90
        Compare = $hitCompare; Show = $hitShow; HitLatency = 250 }
    # Knockback en red: el host pone a la victima al 100 % y el atacante le da un golpe fuerte. La lanza el
    # proceso que la simula; el otro la ve volar en su titere, que debe seguirla con los limites de
    # siempre (los de net_sync) y verse aturdido el mismo tiempo. Atacante en el host y victima en el cliente.
    'knockback_net/host_attacks'  = @{ Clients = 1; HostArgs = @(); ClientArgs = @(); HostExit = 0; ClientExit = 0
        TimeoutSec = 90; Traces = $syncLimits
        Compare = @('percents', 'commit_log', 'registry', 'player_nodes', 'last_event_seq')
        Show = @('launch_speed', 'hitstun_ticks', 'stun_ticks', 'victim_distance_px', 'get_up_ticks',
            'peak_separation_px', 'puppet_distance_px', 'puppet_stun_ms', 'expected_stun_ms') }
    # Al reves: ataca el jugador del cliente y la victima la simula el host.
    'knockback_net/client_attacks' = @{ Clients = 1; HostArgs = @('--attacker=1', '--victim=0')
        ClientArgs = @('--attacker=1', '--victim=0'); HostExit = 0; ClientExit = 0
        TimeoutSec = 90; Traces = $syncLimits
        Compare = @('percents', 'commit_log', 'registry', 'player_nodes', 'last_event_seq')
        Show = @('launch_speed', 'hitstun_ticks', 'stun_ticks', 'victim_distance_px', 'get_up_ticks',
            'peak_separation_px', 'puppet_distance_px', 'puppet_stun_ms', 'expected_stun_ms') }
    # Menu y lobby con teclas y botones simulados (M3): el host entra con "Crear partida" y dos jugadores
    # (teclado y mando), el cliente con "Unirse por IP" y uno. Colores, listo, empezar y dos partidas
    # seguidas; en la primera cada dispositivo mueve solo a su stickman y los titeres le siguen. Despues
    # el cliente vuelve al menu (su hueco queda libre en el host en <= 1 s), entra otra vez, y se va el host.
    'lobby_flow/m3'              = @{ Clients = 1; HostArgs = @(); ClientArgs = @(); HostExit = 0; ClientExit = 0
        TimeoutSec = 120; Compare = @('registry', 'colors', 'phase_log', 'round_nodes', 'last_event_seq')
        Show = @('own_move_px', 'puppet_move_px', 'worst_other_move_px', 'worst_puppet_drift_px',
            'slot_free_ms', 'refusals', 'taken_color_denied', 'menu_reason') }
    # Regresion de una carrera del guion: al cliente le llegan las respuestas del host 300 ms tarde (solo lo
    # que recibe el cliente), mas que lo que esperaba a ciegas por un rechazo (250 ms). Espera a verlo.
    'lobby_flow/m3_late'         = @{ Clients = 1; HostArgs = @(); ClientArgs = @('--net-sim=300,0,0'); HostExit = 0; ClientExit = 0
        TimeoutSec = 150; Compare = @('registry', 'colors', 'phase_log', 'round_nodes', 'last_event_seq')
        Show = @('own_move_px', 'puppet_move_px', 'worst_other_move_px', 'worst_puppet_drift_px',
            'slot_free_ms', 'refusals', 'taken_color_denied', 'menu_reason') }
    # Fases de partida: una partida de 2 rondas, lobby, otra de 1 ronda, lobby. Los dos procesos pasan
    # por las mismas fases en el mismo orden y cada ronda empieza a la vez en los dos.
    'match_flow/basic'           = @{ Clients = 1; HostArgs = @('--plan=basic'); ClientArgs = @('--plan=basic')
        HostExit = 0; ClientExit = 0; TimeoutSec = 90; StartSync = 25
        Compare = @('phase_log', 'registry', 'round_nodes', 'last_event_seq')
        Show = @('start_error_ms', 'frozen_move_px', 'run_move_px', 'load_ms_max', 'world_nodes_in_lobby') }
    # Regresion de una carrera del guion: el cliente tarda 72 ticks (0.6 s) en mirar el lobby tras cada
    # partida, cuando el host ya ha vuelto a marcarse listo. "Nadie queda listo" se anota al llegar el
    # cambio del registro, no sondeando despues, asi que el cliente sigue y se juega la segunda partida.
    'match_flow/basic_late'      = @{ Clients = 1; HostArgs = @('--plan=basic')
        ClientArgs = @('--plan=basic', '--lobby-late=72'); HostExit = 0; ClientExit = 0; TimeoutSec = 90
        StartSync = 25; Compare = @('phase_log', 'registry', 'round_nodes', 'last_event_seq')
        Show = @('start_error_ms', 'frozen_move_px', 'run_move_px', 'load_ms_max', 'world_nodes_in_lobby') }
    # Lo mismo con mala red simulada: los eventos llegan igual y en orden, y el inicio sigue a la vez.
    'match_flow/lag'             = @{ Clients = 1; HostArgs = @('--plan=basic', $lagSim); ClientArgs = @('--plan=basic', $lagSim)
        HostExit = 0; ClientExit = 0; TimeoutSec = 90; StartSync = 40
        Compare = @('phase_log', 'registry', 'round_nodes', 'last_event_seq')
        Show = @('start_error_ms', 'frozen_move_px', 'run_move_px') }
    # Un tercer proceso intenta entrar durante LOADING, COUNTDOWN y PLAYING: rechazado las tres veces
    # con el motivo match_in_progress en <= 3 s, sin que cambie nada en los otros dos. Cuando el host
    # vuelve al lobby, entra. El cliente 1 avisa tarde de que cargo el nivel para que LOADING dure.
    'match_flow/late_join'       = @{ Clients = 2; HostArgs = @('--plan=late', '--start-players=2')
        ClientArgs = @('--plan=late'); ClientArgs1 = @('--report-delay=1500'); ClientArgs2 = @('--late')
        HostExit = 0; ClientExit = 0; TimeoutSec = 90
        Compare = @('registry', 'last_event_seq'); Show = @('refusal_ms', 'refused_joins', 'notice') }
    # Un cliente nunca avisa de que cargo el nivel: el host lo echa a los 10 s (+-1 s) con el motivo
    # load_timeout y la ronda se juega con los otros dos.
    'match_flow/load_timeout'    = @{ Clients = 2; HostArgs = @('--plan=timeout')
        ClientArgs = @('--plan=timeout'); ClientArgs2 = @('--never-report')
        HostExit = 0; ClientExit = 0; TimeoutSec = 90; StartSync = 25; CompareSkip = @('client2')
        Compare = @('phase_log', 'registry', 'round_nodes', 'last_event_seq')
        Show = @('loading_ms', 'load_timeouts', 'kicked_after_ms', 'end_reason', 'notice') }
    # Un cliente muere de golpe a mitad de partida: el host quita a su jugador en <= 6 s (lo comprueba
    # el escenario) y sigue hosteando; el cliente que queda acaba con el mismo registro y los mismos nodos.
    'net_drop/client_killed'     = @{ Clients = 2; HostArgs = @('--expect-drops=1')
        ClientArgs = @('--expect-drops=1', '--players=3'); HostExit = 0; ClientExit = 0
        Kill = 'client1'; KillAfterSec = $killAfterSec
        Compare = @('registry', 'player_nodes', 'last_event_seq'); Show = @('drop_detect_ms', 'mark_silence_ms') }
    # Muere el host: el cliente termina la sesion con host_closed en <= 10 s (lo comprueba el
    # escenario), se queda sin jugadores, vuelve al modo local y puede seguir jugando solo.
    'net_drop/host_killed'       = @{ Clients = 1; HostArgs = @()
        ClientArgs = @('--expect-end=host_closed', '--players=2'); HostExit = 0; ClientExit = 0
        Kill = 'host'; KillAfterSec = $killAfterSec
        Show = @('end_reason', 'host_loss_detect_ms', 'registry_after_loss', 'player_nodes_after_loss', 'mark_silence_ms') }
    # Partida manual (el camino de host.cmd y join.cmd, arrancado por Main): cada proceso maneja a su
    # jugador con teclas simuladas; el del cliente se sale del nivel y reaparece pidiendoselo al host.
    'net_play/basic'             = @{ Clients = 1; HostArgs = @(); ClientArgs = @(); HostExit = 0; ClientExit = 0
        Compare = @('registry', 'player_nodes', 'last_event_seq'); Show = @('respawn_wait_ticks') }
    # Regresion de una carrera del guion: el cliente se entera de cada rechazo 60 ticks (0.5 s) tarde, mas que
    # lo que esperaba a ciegas (30 ticks). Espera a verlos (con plazo).
    'net_play/basic_late'        = @{ Clients = 1; HostArgs = @(); ClientArgs = @('--denied-late=60'); HostExit = 0; ClientExit = 0
        Compare = @('registry', 'player_nodes', 'last_event_seq'); Show = @('respawn_wait_ticks') }
    # Lo mismo, pero el host muere: el cliente avisa en pantalla y sigue en una partida local.
    'net_play/host_killed'       = @{ Clients = 1; HostArgs = @(); ClientArgs = @('--expect-end=host_closed')
        HostExit = 0; ClientExit = 0; Kill = 'host'; KillAfterSec = $killAfterSec
        Show = @('end_reason', 'host_loss_detect_ms', 'notice', 'registry', 'player_nodes') }
    # join.cmd sin nadie hosteando: el "host" de este caso no escucha (--deaf). El cliente debe rendirse
    # en <= 10 s con el motivo connect_failed, avisar en pantalla y seguir en una partida local.
    'net_play/no_host'           = @{ Clients = 1; HostArgs = @('--deaf'); ClientArgs = @('--expect-end=connect_failed')
        HostExit = 0; ClientExit = 0
        Show = @('end_reason', 'connect_fail_ms', 'notice', 'registry', 'player_nodes') }
    # Ragdolls sincronizados: cada proceso mueve al suyo y ve a los demas como titeres.
    'net_sync/basic'             = @{ Clients = 1; HostArgs = @(); ClientArgs = @(); HostExit = 0; ClientExit = 0
        Traces = $syncLimits }
    # Regresion de una carrera del guion: el host mide 120 ticks (1 s) mas tarde de lo habitual, como un host
    # que va por detras. El cliente no se va por contar ticks: espera a que el host avise (archivo
    # compartido) de que ha medido.
    'net_sync/basic_late'        = @{ Clients = 1; HostArgs = @('--host-late=120'); ClientArgs = @(); HostExit = 0; ClientExit = 0
        Traces = $syncLimits }
    # Con dos clientes el host ademas reenvia los snapshots de cada uno al otro.
    'net_sync/three'             = @{ Clients = 2; HostArgs = @(); ClientArgs = @(); HostExit = 0; ClientExit = 0
        Traces = $syncLimits }
    # Con mala red simulada en host y cliente: el titere aguanta, los eventos llegan todos y en orden
    # (misma tabla, mismos nodos, mismo ultimo numero de evento) y el ping sale el doble del retraso.
    'net_sync/lag'               = @{ Clients = 1; HostArgs = @($lagSim); ClientArgs = @($lagSim); HostExit = 0; ClientExit = 0
        Traces = $lagLimits; Compare = @('registry', 'player_nodes', 'last_event_seq') }
    # Lo mismo con dos clientes: cada uno ve al otro a traves del host, con el doble de latencia.
    'net_sync/three_lag'         = @{ Clients = 2; HostArgs = @($lagSim); ClientArgs = @($lagSim); HostExit = 0; ClientExit = 0
        Traces = $lagRelayLimits; Compare = @('registry', 'player_nodes', 'last_event_seq') }
    # Registro de jugadores y aparicion: host y cliente deben acabar con la misma tabla y los mismos nodos.
    'net_spawn/basic'            = @{ Clients = 1; HostArgs = @(); ClientArgs = @(); HostExit = 0; ClientExit = 0
        Compare = @('registry', 'player_nodes') }
    # Unirse pulsando un boton, por el camino de host.cmd y join.cmd: el cliente entra con su teclado y
    # tres mandos simulados piden unirse; dos caben, al tercero lo rechaza el host (tabla llena) y uno de
    # los que entraron se va. Los dos procesos deben acabar con el mismo registro de 3 jugadores.
    'device_join/basic'          = @{ Clients = 1; HostArgs = @(); ClientArgs = @(); HostExit = 0; ClientExit = 0
        Compare = @('registry', 'player_nodes', 'last_event_seq'); Show = @('bindings', 'refused') }
    'net_smoke/basic'            = @{ Clients = 1; HostArgs = @(); ClientArgs = @(); HostExit = 0; ClientExit = 0 }
    # El cliente anuncia otra version de protocolo: debe irse solo con codigo 11 y el host seguir hosteando.
    'net_smoke/version_mismatch' = @{ Clients = 1; HostArgs = @('--expect-peers=0', '--hold-ticks=480')
        ClientArgs = @('--fake-protocol=999'); HostExit = 0; ClientExit = 11 }
    # El host se va primero: el cliente debe terminar con el motivo host_closed.
    'net_smoke/host_leaves'      = @{ Clients = 1; HostArgs = @('--host-leaves-first')
        ClientArgs = @('--expect-end=host_closed'); HostExit = 0; ClientExit = 0 }
    # Eleccion de nivel en el lobby: el host elige con arriba y abajo (teclado, stick y cruceta) y el
    # cliente ve cada cambio en <= 0.5 s; el cliente no puede elegir (aviso y DENIED); quien entra tarde
    # ve lo ya elegido; una partida con nivel fijo y cuatro al azar cargan el mismo nivel en los dos.
    'level_select/basic'         = @{ Clients = 1; HostArgs = @('--level-seed=7'); ClientArgs = @()
        HostExit = 0; ClientExit = 0; TimeoutSec = 120
        Compare = @('choice_on_join', 'choice_log', 'choice_log_after', 'level_log', 'registry', 'last_event_seq')
        Show = @('choice_delay_ms', 'choice_on_join_ms', 'client_notice', 'client_denied', 'denied_requests') }
    # Regresion de una carrera del guion: el cliente se queda parado 260 ms (un tiron) al ver el primer
    # cambio de despues de los medidos, y los dos siguientes del anfitrion (cada ~117 ms) le llegan juntos.
    # Cada cambio se apunta al llegar (senal del lobby), no sondeando cada tick, asi que no se pierde ninguno.
    'level_select/basic_late'    = @{ Clients = 1; HostArgs = @('--level-seed=7'); ClientArgs = @('--stall-ms=260')
        HostExit = 0; ClientExit = 0; TimeoutSec = 120
        Compare = @('choice_on_join', 'choice_log', 'choice_log_after', 'level_log', 'registry', 'last_event_seq')
        Show = @('choice_delay_ms', 'choice_on_join_ms', 'client_notice', 'client_denied', 'denied_requests') }
    # Regresion de otra carrera del guion: al cliente le llegan las respuestas del host 300 ms tarde, mas que
    # lo que esperaba a ciegas el rechazo de su peticion de nivel (250 ms). Espera a verlo.
    'level_select/denied_late'   = @{ Clients = 1; HostArgs = @('--level-seed=7'); ClientArgs = @('--net-sim=300,0,0')
        HostExit = 0; ClientExit = 0; TimeoutSec = 150
        Compare = @('choice_on_join', 'choice_log', 'choice_log_after', 'level_log', 'registry', 'last_event_seq')
        Show = @('choice_delay_ms', 'choice_on_join_ms', 'client_notice', 'client_denied', 'denied_requests') }
    # Menu de la partida (Esc o Start), uno por proceso: quien lo abre no mueve a su stickman aunque
    # mantenga "correr" y el otro proceso juega igual. "Salir al lobby" en el host lleva a los dos al
    # lobby en <= 2 s; "Salir de la partida" en el cliente libera su hueco en <= 1 s y el host sigue.
    'match_menu/basic'           = @{ Clients = 1; HostArgs = @(); ClientArgs = @(); HostExit = 0; ClientExit = 0
        TimeoutSec = 90
        Compare = @('registry', 'registry_in_lobby', 'phase_log_until_lobby', 'last_event_seq_in_lobby')
        Show = @('blocked_moves_px', 'own_moves_px', 'puppet_moves_px', 'puppet_drifts_px', 'lobby_ms',
            'slot_free_ms', 'host_move_after_quit_px', 'open_ticks', 'unfocused_ticks', 'end_reason') }
    # Escudo (bloquear): ataca el jugador del host y se defiende el del cliente. Tres golpes contra el
    # escudo (PARRIED, sin dano), uno con el escudo recien bajado y dos por la espalda (HIT). Mismo
    # registro de golpes y mismo % en los dos procesos; el cliente decide la defensa; el host ve el
    # escudo en el titere.
    'shield/host_attacks'        = @{ Clients = 1; HostArgs = @(); ClientArgs = @(); HostExit = 0; ClientExit = 0
        TimeoutSec = 90; Compare = @('percents', 'commit_log', 'registry', 'player_nodes', 'last_event_seq')
        Show = @('lock_ticks', 'shield_up_ticks', 'cooldown_ticks', 'drop_to_hit_ticks', 'parry_move_px',
            'puppet_late_ms', 'puppet_delay_ms', 'puppet_direction_error_deg', 'seen_landing_but_parried',
            'seen_blocked_but_hit', 'discards') }
    # Al reves: ataca el jugador del cliente y se defiende el del host.
    'shield/client_attacks'      = @{ Clients = 1; HostArgs = @('--attacker=1', '--defender=0')
        ClientArgs = @('--attacker=1', '--defender=0'); HostExit = 0; ClientExit = 0
        TimeoutSec = 90; Compare = @('percents', 'commit_log', 'registry', 'player_nodes', 'last_event_seq')
        Show = @('lock_ticks', 'shield_up_ticks', 'cooldown_ticks', 'drop_to_hit_ticks', 'parry_move_px',
            'puppet_late_ms', 'puppet_delay_ms', 'puppet_direction_error_deg', 'seen_landing_but_parried',
            'seen_blocked_but_hit', 'discards') }
    # Con mala red (50 ms, +-10, 3 % de perdida en cada sentido): la defensa la sigue decidiendo quien
    # se defiende, con lo que ve cuando le llega el golpe, y todos acaban con el mismo registro y el
    # mismo %. Se anota cuantas veces el atacante vio entrar un golpe que quedo bloqueado.
    'shield/lag'                 = @{ Clients = 1; HostArgs = @($lagSim); ClientArgs = @($lagSim)
        HostExit = 0; ClientExit = 0
        TimeoutSec = 90; Compare = @('percents', 'commit_log', 'registry', 'player_nodes', 'last_event_seq')
        Show = @('commit_log', 'lock_ticks', 'shield_up_ticks', 'cooldown_ticks', 'drop_to_hit_ticks',
            'parry_move_px', 'puppet_late_ms', 'puppet_delay_ms', 'seen_landing_but_parried',
            'seen_blocked_but_hit', 'discards') }
    # Regresion de una carrera del guion: el atacante (el host) pulsa el golpe fuerte del paso 5 80 ticks tarde, asi
    # que aturde a quien se defiende despues de la hora en que dejaba de machacar bloquear. Sigue machacando
    # (con plazo) hasta haber pulsado estando aturdido.
    'shield/strong_late'         = @{ Clients = 1; HostArgs = @('--strong-late=80'); ClientArgs = @(); HostExit = 0; ClientExit = 0
        TimeoutSec = 90; Compare = @('percents', 'commit_log', 'registry', 'player_nodes', 'last_event_seq')
        Show = @('lock_ticks', 'shield_up_ticks', 'cooldown_ticks', 'drop_to_hit_ticks', 'parry_move_px',
            'puppet_late_ms', 'puppet_delay_ms', 'puppet_direction_error_deg', 'seen_landing_but_parried',
            'seen_blocked_but_hit', 'discards') }
    # Regresion de otra carrera del guion: el host (que mira al que se defiende) se queda parado 500 ms justo
    # antes del ultimo cambio del escudo y los cambios del titere le llegan despues de la hora del final. Se
    # espera (con plazo) a tener los ultimos resultados antes de contarlos.
    'shield/stall_late'          = @{ Clients = 1; HostArgs = @('--stall-ms=500'); ClientArgs = @(); HostExit = 0; ClientExit = 0
        TimeoutSec = 90; Compare = @('percents', 'commit_log', 'registry', 'player_nodes', 'last_event_seq')
        Show = @('lock_ticks', 'shield_up_ticks', 'cooldown_ticks', 'drop_to_hit_ticks', 'parry_move_px',
            'puppet_late_ms', 'puppet_delay_ms', 'puppet_direction_error_deg', 'seen_landing_but_parried',
            'seen_blocked_but_hit', 'discards') }
    # Lo que se ve y se oye al golpear (HitFeel): 3 jabs, 2 ataques al aire, 3 golpes fuertes, peticiones
    # falsas y un golpe descartado. Los dos procesos cuentan las mismas chispas, sonidos, pausas y
    # sacudidas; el atacante (en el host) adelanta el contacto y no lo repite; y mientras la vista de la
    # victima esta clavada, su cuerpo (en el cliente) y su titere (en el host) siguen moviendose.
    'hit_feel/host_attacks'      = @{ Clients = 1; HostArgs = @(); ClientArgs = @(); HostExit = 0; ClientExit = 0
        TimeoutSec = 90
        Compare = @('fx_counts', 'percents', 'commit_log', 'registry', 'player_nodes', 'last_event_seq')
        Show = @('holds', 'victim_holds_ms', 'contact_latency_ticks', 'predicted', 'deduped', 'whooshes',
            'dropped_holds', 'fx_after_discarded') }
    # Lo mismo al reves (ataca el cliente, la victima es del host) y con mala red: el contacto adelantado
    # sigue saliendo en el mismo tick que la propuesta.
    'hit_feel/lag'               = @{ Clients = 1; HostArgs = @('--attacker=1', '--victim=0', $lagSim)
        ClientArgs = @('--attacker=1', '--victim=0', $lagSim); HostExit = 0; ClientExit = 0; TimeoutSec = 90
        Compare = @('fx_counts', 'percents', 'commit_log', 'registry', 'player_nodes', 'last_event_seq')
        Show = @('holds', 'victim_holds_ms', 'contact_latency_ticks', 'predicted', 'deduped', 'whooshes',
            'dropped_holds', 'fx_after_discarded') }
    # Humo de ataque en red: el jugador del host da 10 golpes (hacia 8 direcciones; los 3 ultimos, seguidos). El host ve
    # una bocanada por golpe en su stickman y el cliente una por golpe en el titere, en el puno de la
    # pose que muestra, como mucho (retraso de interpolacion + 100) ms despues que la del original.
    'attack_smoke/basic'         = @{ Clients = 1; HostArgs = @(); ClientArgs = @(); HostExit = 0; ClientExit = 0
        TimeoutSec = 90; PuffLatency = 100
        Compare = @('smoke_puffs', 'registry', 'player_nodes', 'last_event_seq')
        Show = @('attacks', 'puppet_delay_ms', 'puppet_direction_error_deg', 'worst_fist_error_px') }
    # Zonas de muerte, vidas y reaparicion (4f). Cinco partidas: vidas (KO avisado, invencibilidad, KO que
    # decide el host, eliminacion), tres por tiempo (mas vidas, menor %, empate) y una en la que el cliente
    # se va. Mismas vidas, mismos KO y mismos ganadores en todos. La victima, en el cliente.
    'ko_stocks/client_victim'    = @{ Clients = 1; HostArgs = @('--victim=1', '--attacker=0')
        ClientArgs = @('--victim=1', '--attacker=0'); HostExit = 0; ClientExit = 0; TimeoutSec = 180
        Compare = $koCompare; Show = $koShow }
    # La victima, en el host (y quien deja de enviar snapshots en la segunda partida es el atacante).
    'ko_stocks/host_victim'      = @{ Clients = 1; HostArgs = @('--victim=0', '--attacker=1')
        ClientArgs = @('--victim=0', '--attacker=1'); HostExit = 0; ClientExit = 0; TimeoutSec = 180
        Compare = $koCompare; Show = $koShow }
    # M3: el host con 2 jugadores y un cliente con 1. La victima es del host y le pega el del cliente; el
    # eliminado mira mientras los otros dos acaban.
    'ko_stocks/m3'               = @{ Clients = 1; HostArgs = @('--local-players=2', '--victim=1', '--attacker=2')
        ClientArgs = @('--victim=1', '--attacker=2'); HostExit = 0; ClientExit = 0; TimeoutSec = 180
        Compare = $koCompare; Show = $koShow }
    # Con mala red simulada, la victima en el cliente.
    'ko_stocks/lag'              = @{ Clients = 1; HostArgs = @('--victim=1', '--attacker=0', $lagSim)
        ClientArgs = @('--victim=1', '--attacker=0', $lagSim); HostExit = 0; ClientExit = 0; TimeoutSec = 180
        Compare = $koCompare; Show = $koShow }
    # Regresion de una carrera del guion: con esta semilla del simulador el KO que decide el host y la
    # desaparicion que le sigue (dos eventos seguidos) llegan al cliente en frames distintos
    # (ko_to_despawn_ticks > 0 en el segundo KO). El guion no puede tomar el nodo de la vida perdida
    # por "ya reaparecio" ni volver a avisar de ella.
    'ko_stocks/lag_split'        = @{ Clients = 1; HostArgs = @('--victim=1', '--attacker=0', $lagSim, '--net-sim-seed=6')
        ClientArgs = @('--victim=1', '--attacker=0', $lagSim, '--net-sim-seed=6'); HostExit = 0; ClientExit = 0
        TimeoutSec = 180; Compare = $koCompare; Show = $koShow }
    # HUD, nombres, resultado y corona (4g). Tres partidas: el HUD de cada proceso dice lo que dice el estado
    # replicado; quien gana lleva la corona en la partida siguiente; un empate la deja sin dueno; y si quien la
    # lleva se va, desaparece en todos. Gana el jugador del host (que al final quita a su jugador).
    'hud_crown/host_wins'        = @{ Clients = 1; HostArgs = @('--winner=0'); ClientArgs = @('--winner=0')
        HostExit = 0; ClientExit = 0; TimeoutSec = 150; Compare = $hudCompare; Show = $hudShow }
    # Gana el jugador del cliente, que entra con --name=Zoe y al final deja la sesion.
    'hud_crown/client_wins'      = @{ Clients = 1; HostArgs = @('--winner=1', '--expect-name=1:Zoe')
        ClientArgs = @('--winner=1', '--name=Zoe', '--expect-name=1:Zoe'); HostExit = 0; ClientExit = 0
        TimeoutSec = 150; Compare = $hudCompare; Show = $hudShow }
    # M3: el host con 2 jugadores y un cliente con 1. Gana el segundo jugador del host.
    'hud_crown/m3'               = @{ Clients = 1; HostArgs = @('--local-players=2', '--winner=1')
        ClientArgs = @('--winner=1', '--players=3'); HostExit = 0; ClientExit = 0
        TimeoutSec = 150; Compare = $hudCompare; Show = $hudShow }
    # Vestibulo jugable en red, por el camino de host.cmd y join.cmd: los dos procesos en la sala del
    # anfitrion (cada jugador simulado por su dueno, titere en el otro: trazas), las cajas (al cliente
    # se le niega la de nivel; su color cambia en los dos), el anfitrion elimina al jugador del cliente
    # a golpes y la partida empieza y acaba igual en los dos; al final el anfitrion cierra la partida
    # desde el menu y el cliente vuelve a su sala local, que dice por que.
    'arena_online/basic'         = @{ Clients = 1; HostArgs = @(); ClientArgs = @(); HostExit = 0; ClientExit = 0
        TimeoutSec = 150; Traces = $syncLimits
        Compare = @('registry', 'colors', 'player_nodes', 'phase_log', 'level_log', 'percents', 'ko_count',
            'last_event_seq')
        Show = @('jabs_landed', 'jab_attempts', 'client_level_text', 'end_reason', 'room_text',
            'local_registry', 'discards') }
    # M3: el anfitrion con 2 jugadores (teclado y mando) y un cliente con 1. Aqui pega el cliente (al
    # jugador de teclado del anfitrion) despues de enviar golpes falsos que el host descarta, y es el
    # cliente quien se va al final desde el menu.
    'arena_online/m3'            = @{ Clients = 1
        HostArgs = @('--local-players=2', '--attacker=2', '--victim=0', '--forge')
        ClientArgs = @('--local-players=2', '--attacker=2', '--victim=0', '--forge')
        HostExit = 0; ClientExit = 0; TimeoutSec = 150; Traces = $syncLimits
        Compare = @('registry', 'colors', 'player_nodes', 'phase_log', 'level_log', 'percents', 'ko_count',
            'last_event_seq')
        Show = @('jabs_landed', 'jab_attempts', 'forged_sent', 'discards', 'room_text', 'local_registry') }
    # De dos salas locales a una partida, por las cajas: el anfitrion se mete en CREAR PARTIDA y el
    # cliente golpea UNIRSE POR IP y escribe la direccion y el puerto. Su teclado entra solo en la
    # sala del anfitrion; despues se va desde el menu y vuelve a su sala local.
    'arena_online/crates'        = @{ Clients = 1; HostArgs = @('--plan=crates'); ClientArgs = @('--plan=crates')
        HostExit = 0; ClientExit = 0; TimeoutSec = 120
        Compare = @('registry', 'player_nodes', 'colors'); Show = @('typed_target', 'room_text', 'local_registry') }
    # Unirse por IP sin nadie escuchando (el "anfitrion" de este caso no hostea): el cliente vuelve a
    # su sala local con "no se pudo conectar" en menos de 9 s y su teclado entra otra vez solo.
    'arena_online/no_host'       = @{ Clients = 1; HostArgs = @('--plan=no_host'); ClientArgs = @('--plan=no_host')
        HostExit = 0; ClientExit = 0; TimeoutSec = 90
        Show = @('typed_target', 'connect_fail_ms', 'end_reason', 'room_text', 'local_registry') }
    # El anfitrion ya esta jugando cuando llega el cliente: rechazado, y su sala local dice por que.
    'arena_online/in_progress'   = @{ Clients = 1; HostArgs = @('--plan=in_progress')
        ClientArgs = @('--plan=in_progress'); HostExit = 0; ClientExit = 0; TimeoutSec = 90
        Show = @('end_reason', 'room_text', 'refused_joins') }
    # El cliente usa otra version del protocolo: no entra, y su sala local dice por que.
    'arena_online/version'       = @{ Clients = 1; HostArgs = @('--plan=version')
        ClientArgs = @('--plan=version', '--fake-protocol=999'); HostExit = 0; ClientExit = 0; TimeoutSec = 90
        Show = @('end_reason', 'room_text') }
    # Buscar partida en la red local (balizas UDP, aqui solo por 127.0.0.1): el anfitrion hostea por
    # el camino de host.cmd y el cliente, desde su sala local, se mete en la caja BUSCAR PARTIDA. La
    # encuentra y entra en menos de 2 s; mismo registro y mismos nodos en los dos.
    'arena_search/found'         = @{ Clients = 1; HostArgs = @('--plan=found'); ClientArgs = @('--plan=found')
        HostExit = 0; ClientExit = 0; TimeoutSec = 90
        Compare = @('registry', 'player_nodes', 'colors'); Show = @('found_ms', 'beacons_sent') }
    # Partidas que NO se ofrecen a quien busca. El anfitrion se anuncia igualmente (apano de prueba) y
    # el cliente ve sus balizas, las rechaza todas y acaba con "no se encontro ninguna partida":
    # la sala llena, una partida que ya ha empezado, y un cliente con otra version del protocolo.
    'arena_search/full'          = @{ Clients = 1; HostArgs = @('--plan=refused', '--why=full')
        ClientArgs = @('--plan=refused', '--why=full'); HostExit = 0; ClientExit = 0; TimeoutSec = 90
        Show = @('beacons_seen', 'beacons_rejected', 'room_text', 'beacons_sent') }
    'arena_search/match'         = @{ Clients = 1; HostArgs = @('--plan=refused', '--why=match')
        ClientArgs = @('--plan=refused', '--why=match'); HostExit = 0; ClientExit = 0; TimeoutSec = 90
        Show = @('beacons_seen', 'beacons_rejected', 'room_text', 'beacons_sent') }
    'arena_search/version'       = @{ Clients = 1; HostArgs = @('--plan=refused', '--why=version')
        ClientArgs = @('--plan=refused', '--why=version', '--fake-protocol=999'); HostExit = 0; ClientExit = 0
        TimeoutSec = 90; Show = @('beacons_seen', 'beacons_rejected', 'room_text', 'beacons_sent') }
    # Habilidades (Fase 7). Embestida (rojo): el que embiste es del host y el rival del cliente. El dueno
    # se mueve en el tick de la pulsacion; el host valida cada uso (cooldown, vida, color) y cuenta los
    # falsos; el golpe va por la cadena de siempre (+10.0 % exactos, escudo incluido). Misma lista de usos
    # y de golpes en los dos procesos, y la estela sale en el titere poco despues de que empiece a moverse.
    'ability_dash/user_host'     = @{ Clients = 1; HostArgs = @(); ClientArgs = @(); HostExit = 0; ClientExit = 0
        TimeoutSec = 90
        Compare = @('percents', 'commit_log', 'ability_log', 'ability_fx', 'registry', 'colors',
            'abilities_option', 'last_event_seq')
        Show = @('ground_first_tick_px', 'ground_distance_px', 'ground_upright_ticks', 'air_distance_px',
            'air_height_gain_px', 'cooldown_gap_ms', 'cooldown_gap_ticks', 'drift_ms', 'max_rebase_ms',
            'drift_denied', 'drift_shortest_gap_ms', 'launch_speed', 'trail_late_ms', 'trail_delay_ms',
            'denials', 'discards', 'peak_separation_px') }
    # Al reves: embiste el jugador del cliente y el rival es del host.
    'ability_dash/user_client'   = @{ Clients = 1; HostArgs = @('--user=1', '--rival=0')
        ClientArgs = @('--user=1', '--rival=0'); HostExit = 0; ClientExit = 0; TimeoutSec = 90
        Compare = @('percents', 'commit_log', 'ability_log', 'ability_fx', 'registry', 'colors',
            'abilities_option', 'last_event_seq')
        Show = @('ground_first_tick_px', 'ground_distance_px', 'ground_upright_ticks', 'air_distance_px',
            'air_height_gain_px', 'cooldown_gap_ms', 'cooldown_gap_ticks', 'drift_ms', 'max_rebase_ms',
            'drift_denied', 'drift_shortest_gap_ms', 'launch_speed', 'trail_late_ms', 'trail_delay_ms',
            'denials', 'discards', 'peak_separation_px') }
    # Lo mismo con mala red (50 ms, +-10, 3 % de perdida en cada sentido): el dueno sigue moviendose en el
    # tick de la pulsacion y ningun uso de quien juega bien se rechaza (diez seguidos con el cooldown justo).
    'ability_dash/lag'           = @{ Clients = 1; HostArgs = @('--user=1', '--rival=0', $lagSim)
        ClientArgs = @('--user=1', '--rival=0', $lagSim); HostExit = 0; ClientExit = 0; TimeoutSec = 90
        Compare = @('percents', 'commit_log', 'ability_log', 'ability_fx', 'registry', 'colors',
            'abilities_option', 'last_event_seq')
        Show = @('ground_first_tick_px', 'ground_distance_px', 'ground_upright_ticks', 'air_distance_px',
            'air_height_gain_px', 'cooldown_gap_ms', 'cooldown_gap_ticks', 'drift_ms', 'max_rebase_ms',
            'drift_denied', 'drift_shortest_gap_ms', 'launch_speed', 'trail_late_ms', 'trail_delay_ms',
            'denials', 'discards', 'peak_separation_px') }
    # Regresion de una carrera del guion: la peticion falsa de fuera de juego (paso I) sale del cliente 60 ticks
    # tarde, cuando el host ya habia esperado los suyos. El host espera a tener ese rechazo (con plazo).
    'ability_dash/user_client_late' = @{ Clients = 1; HostArgs = @('--user=1', '--rival=0')
        ClientArgs = @('--user=1', '--rival=0', '--forge-late=60'); HostExit = 0; ClientExit = 0; TimeoutSec = 90
        Compare = @('percents', 'commit_log', 'ability_log', 'ability_fx', 'registry', 'colors',
            'abilities_option', 'last_event_seq')
        Show = @('ground_first_tick_px', 'ground_distance_px', 'denials_received', 'forged_sent') }
    # Regresion de una carrera del guion: el cliente (el rival) lo coloca 90 ticks tarde cuando reaparece invencible
    # (paso R). Quien embiste espera (con plazo) a verlo en su sitio, ademas de los 60 ticks de siempre.
    'ability_dash/rival_late'    = @{ Clients = 1; HostArgs = @(); ClientArgs = @('--rival-late=90'); HostExit = 0; ClientExit = 0; TimeoutSec = 90
        Compare = @('percents', 'commit_log', 'ability_log', 'ability_fx', 'registry', 'colors',
            'abilities_option', 'last_event_seq')
        Show = @('ground_first_tick_px', 'ground_distance_px', 'denials_received', 'forged_sent') }
    # "Sin habilidades": el anfitrion las apaga en el lobby con su tecla, el cliente lo ve y no puede
    # cambiarlo; en la partida pulsar no mueve a nadie y una peticion falsa se rechaza.
    'ability_dash/off'           = @{ Clients = 1; HostArgs = @('--plan=off'); ClientArgs = @('--plan=off')
        HostExit = 0; ClientExit = 0; TimeoutSec = 90
        Compare = @('abilities_option', 'ability_fx', 'registry', 'colors', 'last_event_seq')
        Show = @('lobby_line', 'client_notice', 'off_move_px', 'off_uses', 'off_gated', 'off_requests',
            'denials', 'lobby_denied') }
    # Blink (amarillo): el que salta es del host. 200 px en 8 direcciones, nunca dentro de geometria, y en
    # el cliente su titere esta en el origen o en el destino, nunca a medio camino. Misma lista de usos.
    'ability_blink/user_host'    = @{ Clients = 1; HostArgs = @(); ClientArgs = @(); HostExit = 0; ClientExit = 0
        TimeoutSec = 90
        Compare = @('ability_log', 'ability_fx', 'registry', 'colors', 'last_event_seq')
        Show = @('ground_offset', 'air_along_px', 'air_aside_px', 'air_velocity_error', 'floor_offset',
            'slide_offset', 'wall_offset', 'blast_offset', 'cooldown_gap_ms', 'teleport_seq_jumps',
            'inside_floor_ticks', 'puppet_between_worst_px', 'puppet_appear_late_ms',
            'puppet_appear_delay_ms', 'denials', 'peak_separation_px') }
    # Al reves: salta el jugador del cliente y lo mira el host.
    'ability_blink/user_client'  = @{ Clients = 1; HostArgs = @('--user=1', '--rival=0')
        ClientArgs = @('--user=1', '--rival=0'); HostExit = 0; ClientExit = 0; TimeoutSec = 90
        Compare = @('ability_log', 'ability_fx', 'registry', 'colors', 'last_event_seq')
        Show = @('ground_offset', 'air_along_px', 'air_aside_px', 'air_velocity_error', 'floor_offset',
            'slide_offset', 'wall_offset', 'blast_offset', 'cooldown_gap_ms', 'teleport_seq_jumps',
            'inside_floor_ticks', 'puppet_between_worst_px', 'puppet_appear_late_ms',
            'puppet_appear_delay_ms', 'denials', 'peak_separation_px') }
    # Pisoton (verde): el que pisa es del host. Caida recta, aterriza de pie y la onda golpea al rival
    # cercano (+8.0 % exactos en los dos procesos, lanzado en el suyo); lejos, un piso mas arriba o debajo
    # de la plataforma donde se pisa, no. Misma lista de usos (cada pisoton y su impacto) y de golpes.
    'ability_stomp/user_host'    = @{ Clients = 1; HostArgs = @(); ClientArgs = @(); HostExit = 0; ClientExit = 0
        TimeoutSec = 90
        Compare = @('percents', 'commit_log', 'ability_log', 'ability_fx', 'registry', 'colors',
            'last_event_seq')
        Show = @('dive_speed_ticks', 'dive_drift_px', 'dive_landed', 'upright_ticks', 'hip_dip_px',
            'platform_land_y', 'cooldown_gap_ms', 'launch', 'fx_late_ms', 'fx_delay_ms', 'denials',
            'discards', 'peak_separation_px') }
    # Al reves: pisa el jugador del cliente y el rival es del host.
    'ability_stomp/user_client'  = @{ Clients = 1; HostArgs = @('--user=1', '--rival=0')
        ClientArgs = @('--user=1', '--rival=0'); HostExit = 0; ClientExit = 0; TimeoutSec = 90
        Compare = @('percents', 'commit_log', 'ability_log', 'ability_fx', 'registry', 'colors',
            'last_event_seq')
        Show = @('dive_speed_ticks', 'dive_drift_px', 'dive_landed', 'upright_ticks', 'hip_dip_px',
            'platform_land_y', 'cooldown_gap_ms', 'launch', 'fx_late_ms', 'fx_delay_ms', 'denials',
            'discards', 'peak_separation_px') }
    # Onda de choque (azul): el que empuja es del host. Cono hacia donde se apunta: dentro, +5.0 % exactos
    # en los dos procesos y lanzado a lo largo del apuntado en el del rival; fuera (detras, a 45 grados, a
    # 220 px), nada; el escudo de frente lo bloquea. Misma lista de usos y de golpes.
    'ability_shockwave/user_host' = @{ Clients = 1; HostArgs = @(); ClientArgs = @(); HostExit = 0; ClientExit = 0
        TimeoutSec = 90
        Compare = @('percents', 'commit_log', 'ability_log', 'ability_fx', 'registry', 'colors',
            'last_event_seq')
        Show = @('center_push_end_px', 'center_push_far_px', 'center_end_upright', 'edge_off_platform',
            'launch_speed', 'launch_angle_error_deg', 'cooldown_gap_ms', 'commits_after', 'fx_late_ms',
            'fx_delay_ms', 'denials', 'discards', 'peak_separation_px') }
    # Al reves: empuja el jugador del cliente y el rival es del host.
    'ability_shockwave/user_client' = @{ Clients = 1; HostArgs = @('--user=1', '--rival=0')
        ClientArgs = @('--user=1', '--rival=0'); HostExit = 0; ClientExit = 0; TimeoutSec = 90
        Compare = @('percents', 'commit_log', 'ability_log', 'ability_fx', 'registry', 'colors',
            'last_event_seq')
        Show = @('center_push_end_px', 'center_push_far_px', 'center_end_upright', 'edge_off_platform',
            'launch_speed', 'launch_angle_error_deg', 'cooldown_gap_ms', 'commits_after', 'fx_late_ms',
            'fx_delay_ms', 'denials', 'discards', 'peak_separation_px') }
    # Camara lenta del KO final (5d). Tres partidas: el KO que decide (una sola vez, y el KO normal de
    # antes no), por tiempo y cerrada a mano (ninguna de las dos). La victima en el cliente, en el host
    # y con mala red; en los dos procesos mismas cuentas, mismo ganador, sin snapshots ni peticiones
    # rechazados, los ticks a su ritmo, el reloj de red al de la maquina y el motor a 1.0 en el lobby.
    'final_slowmo/client_victim' = @{ Clients = 1; HostArgs = @('--victim=1'); ClientArgs = @('--victim=1')
        HostExit = 0; ClientExit = 0; TimeoutSec = 120
        Compare = @('slowmo_counts', 'slowmo_log', 'winners', 'phase_log', 'registry')
        Show = @('slowmo_counts', 'window_real_seconds', 'window_scale_min', 'window_physics_ticks',
            'window_wall_ms', 'window_tick_ratio', 'window_clock_step_max_ms', 'window_wall_vs_net_ms',
            'window_snapshots', 'window_rejected_snapshots', 'window_rejected_requests',
            'window_separation_max_px', 'scale_outside_bad_ticks') }
    'final_slowmo/host_victim'   = @{ Clients = 1; HostArgs = @('--victim=0'); ClientArgs = @('--victim=0')
        HostExit = 0; ClientExit = 0; TimeoutSec = 120
        Compare = @('slowmo_counts', 'slowmo_log', 'winners', 'phase_log', 'registry')
        Show = @('slowmo_counts', 'window_real_seconds', 'window_scale_min', 'window_physics_ticks',
            'window_wall_ms', 'window_tick_ratio', 'window_clock_step_max_ms', 'window_wall_vs_net_ms',
            'window_snapshots', 'window_rejected_snapshots', 'window_rejected_requests',
            'window_separation_max_px', 'scale_outside_bad_ticks') }
    # Regresion de una carrera del guion: la victima es del host y el cliente llega 6 ticks tarde a cada
    # KO, cuando el evento ya le ha llegado. Los KO que tocan los cuenta el guion (no los que el proceso
    # llevaba vistos al llegar), asi que no espera uno de mas.
    'final_slowmo/host_victim_late' = @{ Clients = 1; HostArgs = @('--victim=0')
        ClientArgs = @('--victim=0', '--late=6'); HostExit = 0; ClientExit = 0; TimeoutSec = 120
        Compare = @('slowmo_counts', 'slowmo_log', 'winners', 'phase_log', 'registry')
        Show = @('slowmo_counts', 'window_real_seconds', 'window_scale_min', 'window_physics_ticks',
            'window_wall_ms', 'window_tick_ratio') }
    'final_slowmo/lag'           = @{ Clients = 1; HostArgs = @('--victim=1', $lagSim)
        ClientArgs = @('--victim=1', $lagSim); HostExit = 0; ClientExit = 0; TimeoutSec = 120
        Compare = @('slowmo_counts', 'slowmo_log', 'winners', 'phase_log', 'registry')
        Show = @('slowmo_counts', 'window_real_seconds', 'window_scale_min', 'window_physics_ticks',
            'window_wall_ms', 'window_tick_ratio', 'window_clock_step_max_ms', 'window_wall_vs_net_ms',
            'window_snapshots', 'window_rejected_snapshots', 'window_rejected_requests',
            'window_separation_max_px', 'scale_outside_bad_ticks') }
    # Teoria de decisiones (docs/DECISIONES.md). Una partida guionizada a 3 vidas: A es del host y B del
    # cliente; siete cruces (golpes, escudo y castigos) y cuatro KO. En los dos procesos: el mismo historial
    # de probabilidad de victoria KO a KO (cada uno lo calcula con lo que ya lleva MatchState: no viaja),
    # el mismo ganador, los mismos % al primer KO y los mismos golpes repartidos en cruces; ninguna peticion
    # rechazada, ningun snapshot mal formado y ningun golpe ni aviso de KO descartado por el host.
    'decision/basic'             = @{ Clients = 1; HostArgs = @(); ClientArgs = @(); HostExit = 0; ClientExit = 0
        TimeoutSec = 150
        Compare = @('win_log', 'winners', 'percents_at_first_ko', 'hit_totals', 'phase_log', 'registry', 'names')
        Show = @('accuracy', 'transitions', 'crossings', 'payoff_matrix', 'game_value', 'results_line',
            'tracker_usec_per_tick', 'panel_page_ms_max', 'rejected_requests', 'rejected_snapshots_bad') }
    # Lo mismo con mala red: los titeres van con mas retraso (las cadenas de acciones y los cruces pueden
    # diferir de un proceso a otro), pero lo que debe ser igual lo sigue siendo.
    'decision/lag'               = @{ Clients = 1; HostArgs = @($lagSim); ClientArgs = @($lagSim); HostExit = 0
        ClientExit = 0; TimeoutSec = 150
        Compare = @('win_log', 'winners', 'percents_at_first_ko', 'hit_totals', 'phase_log', 'registry', 'names')
        Show = @('accuracy', 'transitions', 'crossings', 'payoff_matrix', 'game_value', 'results_line',
            'tracker_usec_per_tick', 'panel_page_ms_max', 'rejected_requests', 'rejected_snapshots_bad') }
    # Trampas de los niveles (Fase 8). Pinchos (nivel 4): la victima es del host y el otro jugador del
    # cliente. Quien simula a la victima detecta el toque y avisa; el host valida (cooldown, vida,
    # invencible, distancia) y abre un golpe sin atacante por la cadena de siempre: +15.0 % exactos, el
    # mismo % y los mismos registros en los dos procesos.
    'trap_spikes/victim_host'    = @{ Clients = 1; HostArgs = @(); ClientArgs = @(); HostExit = 0; ClientExit = 0
        TimeoutSec = 90; Compare = $trapCompare; Show = $trapShow }
    # Al reves: la victima es del cliente y el host solo valida.
    'trap_spikes/victim_client'  = @{ Clients = 1; HostArgs = @('--user=1', '--rival=0')
        ClientArgs = @('--user=1', '--rival=0'); HostExit = 0; ClientExit = 0; TimeoutSec = 90
        Compare = $trapCompare; Show = $trapShow }
    # Lava (nivel 5): la victima es del host. Cae a la lava y rebota recta hacia arriba tres veces
    # (+12.0 % cada una, exactos en los dos procesos) sin perder la vida; rebota y vuelve al islote; con
    # el escudo hacia abajo el golpe queda bloqueado.
    'trap_lava/victim_host'      = @{ Clients = 1; HostArgs = @(); ClientArgs = @(); HostExit = 0; ClientExit = 0
        TimeoutSec = 90; Compare = $trapCompare; Show = $trapShow + $lavaShow }
    # Al reves: la victima es del cliente.
    'trap_lava/victim_client'    = @{ Clients = 1; HostArgs = @('--user=1', '--rival=0')
        ClientArgs = @('--user=1', '--rival=0'); HostExit = 0; ClientExit = 0; TimeoutSec = 90
        Compare = $trapCompare; Show = $trapShow + $lavaShow }
    # Regresion de una carrera del guion: el cliente (que simula a la victima) llega 6 ticks tarde al
    # cierre del paso A, cuando el host ya la ha hecho reaparecer (otra vida, 0 %). Lo medido en A se
    # cierra en el instante en que se confirma el tercer golpe, asi que sale lo mismo: 36.0 %, sin
    # perder la vida.
    'trap_lava/victim_client_late' = @{ Clients = 1; HostArgs = @('--user=1', '--rival=0')
        ClientArgs = @('--user=1', '--rival=0', '--late=6'); HostExit = 0; ClientExit = 0; TimeoutSec = 90
        Compare = $trapCompare; Show = $trapShow + $lavaShow }
    # Con mala red (50 ms, +-10, 3 % de perdida en cada sentido), la victima en el cliente. En el gate desde
    # que el PC de la victima aplica el lanzamiento al tocar la lava (el host solo lo confirma): la cadera
    # baja hasta y = 156 y el primer rebote sube 196 px, como sin latencia. Antes el lanzamiento llegaba una
    # ida y vuelta tarde (108-133 ms): y = 216-231 y 130-141 px, sin cumplir "sube 150 px". Con -SimSeed 1,
    # 3 o 6 el HIT_COMMIT del tercer rebote y la reaparicion del guion llegan al cliente en el mismo frame
    # (a_commit_to_respawn_ticks = 0).
    'trap_lava/lag'              = @{ Clients = 1; HostArgs = @('--user=1', '--rival=0', $lagSim)
        ClientArgs = @('--user=1', '--rival=0', $lagSim); HostExit = 0; ClientExit = 0; TimeoutSec = 90
        Compare = $trapCompare; Show = $trapShow + $lavaShow }
    # Sierra (nivel 2): la victima es del host. La sierra se mueve y gira con el reloj de la ronda: en
    # cada marca de 250 ms los dos procesos calculan la misma posicion y el mismo giro ('track'), y el
    # nodo de cada uno ensena lo que dice su reloj. Junto a ella, +14.0 % exactos; abajo en el hueco,
    # golpes solo mientras pasa.
    'trap_saw/victim_host'       = @{ Clients = 1; HostArgs = @(); ClientArgs = @(); HostExit = 0; ClientExit = 0
        TimeoutSec = 90; Compare = $trapCompare + $trackCompare; Show = $trapShow + $trackShow + $sawShow }
    # Al reves: la victima es del cliente, que detecta con su reloj; el host valida con el suyo.
    'trap_saw/victim_client'     = @{ Clients = 1; HostArgs = @('--user=1', '--rival=0')
        ClientArgs = @('--user=1', '--rival=0'); HostExit = 0; ClientExit = 0; TimeoutSec = 90
        Compare = $trapCompare + $trackCompare; Show = $trapShow + $trackShow + $sawShow }
    # Laser (nivel 3): la victima es del host. El ciclo (apagado, aviso, encendido) sale del reloj de la
    # ronda: en cada marca de 100 ms los dos procesos dicen lo mismo ('track'). Dentro de la columna no
    # recibe nada hasta que se enciende, y entonces +10.0 % cada 0.25 s: cuatro golpes por rayo.
    'trap_laser/victim_host'     = @{ Clients = 1; HostArgs = @(); ClientArgs = @(); HostExit = 0; ClientExit = 0
        TimeoutSec = 90; Compare = $trapCompare + $trackCompare; Show = $trapShow + $trackShow + $laserShow }
    # Al reves: la victima es del cliente, que detecta con su reloj; el host comprueba con el suyo que el
    # laser estaba encendido a la hora del aviso.
    'trap_laser/victim_client'   = @{ Clients = 1; HostArgs = @('--user=1', '--rival=0')
        ClientArgs = @('--user=1', '--rival=0'); HostExit = 0; ClientExit = 0; TimeoutSec = 90
        Compare = $trapCompare + $trackCompare; Show = $trapShow + $trackShow + $laserShow }
    # Cajas rompibles (nivel 1): quien pega es del host. Las cajas son solidas en cada proceso y su
    # aguante lo decide el host: cuatro jabs = 15, 10, 5 y 0, la misma lista de cambios ('crate_log') y
    # las mismas cajas ('crates') en los dos procesos. No hacen dano: 0 % y ningun golpe.
    'trap_crates/puncher_host'   = @{ Clients = 1; HostArgs = @(); ClientArgs = @(); HostExit = 0; ClientExit = 0
        TimeoutSec = 90; Compare = $crateCompare; Show = $crateShow }
    # Al reves: pega el jugador del cliente, que avisa; el host decide y lo difunde.
    'trap_crates/puncher_client' = @{ Clients = 1; HostArgs = @('--user=1', '--rival=0')
        ClientArgs = @('--user=1', '--rival=0'); HostExit = 0; ClientExit = 0; TimeoutSec = 90
        Compare = $crateCompare; Show = $crateShow }
    # Armas que caen del cielo (6a1): dos rondas (60 s y 11 s). El host las suelta y las simula; el
    # cliente las dibuja con el estado que le llega. Mismo registro de apariciones (hora, numero,
    # tipo, x) y de reposos en los dos; el arma dibujada, a la misma hora de red, donde el cuerpo del host.
    'weapon_drops/basic'         = @{ Clients = 1; HostArgs = @(); ClientArgs = @(); HostExit = 0; ClientExit = 0
        TimeoutSec = 150; Traces = $weaponLimits
        Compare = @('spawn_log', 'rest_log', 'gone_log', 'weapons_in_lobby', 'registry', 'last_event_seq', 'world_nodes')
        Show = @('appear_error_ms', 'attempts_ms', 'settle_ticks', 'state_packets_sent', 'kink_packets_sent',
            'packets_while_all_resting', 'worst_rest_error_px', 'mirror_underrun_percent', 'mirror_delay_ms',
            'state_entries_early') }
    # Regresion de una carrera del guion: el cliente lee la hora de la ronda 30 ms por detras (un reloj de
    # red mal sincronizado), asi que el cierre que hace el host le llega antes de que su reloj llegue a la
    # hora. Es un cierre a su hora, no antes de tiempo: el cliente no aborta.
    'weapon_drops/basic_late'    = @{ Clients = 1; HostArgs = @(); ClientArgs = @('--clock-behind=30'); HostExit = 0; ClientExit = 0
        TimeoutSec = 150; Traces = $weaponLimits
        Compare = @('spawn_log', 'rest_log', 'gone_log', 'weapons_in_lobby', 'registry', 'last_event_seq', 'world_nodes')
        Show = @('appear_error_ms', 'attempts_ms', 'settle_ticks', 'state_packets_sent', 'kink_packets_sent',
            'packets_while_all_resting', 'worst_rest_error_px', 'mirror_underrun_percent', 'mirror_delay_ms',
            'state_entries_early') }
    # Lo mismo con mala red (50 ms, +-10, 3 % de perdida en cada sentido).
    'weapon_drops/lag'           = @{ Clients = 1; HostArgs = @($lagSim); ClientArgs = @($lagSim)
        HostExit = 0; ClientExit = 0
        TimeoutSec = 150; Traces = $weaponLagLimits
        Compare = @('spawn_log', 'rest_log', 'gone_log', 'weapons_in_lobby', 'registry', 'last_event_seq', 'world_nodes')
        Show = @('appear_error_ms', 'attempts_ms', 'settle_ticks', 'state_packets_sent', 'kink_packets_sent',
            'packets_while_all_resting', 'worst_rest_error_px', 'mirror_underrun_percent', 'mirror_delay_ms',
            'state_entries_early') }
    # Recoger, soltar y lanzar (6a2). Lanza el jugador del host y recibe el del cliente: un solo dueno
    # cuando los dos piden la misma arma, +9.0 % por el arma lanzada, escudo, 8 direcciones, reaparicion
    # del que la lleva, peticiones falsas, y el cliente se va con un arma en la mano.
    'weapon_pickup/host_throws'  = @{ Clients = 1; HostArgs = @(); ClientArgs = @(); HostExit = 0; ClientExit = 0
        TimeoutSec = 120; Compare = $weaponCompare; Show = $weaponShow }
    # Al reves: lanza el jugador del cliente y recibe el del host.
    'weapon_pickup/client_throws' = @{ Clients = 1; HostArgs = @('--thrower=1', '--victim=0')
        ClientArgs = @('--thrower=1', '--victim=0'); HostExit = 0; ClientExit = 0
        TimeoutSec = 120; Compare = $weaponCompare; Show = $weaponShow }
    # Regresion de una carrera del guion: el cliente llega 6 ticks tarde a la hora en que el host quita el
    # arma del paso A (el WEAPON_GONE ya le ha llegado). Quien se la quedo se mira en cuanto se ve y la
    # tabla en cuanto el arma deja de estar, asi que sale lo mismo.
    # Regresion de otra carrera del guion: el host llega 6 ticks tarde a la hora en que mide el arma en la
    # mano del paso E, cuando el lanzamiento del cliente (que la lanza a esa misma hora por su reloj) ya le
    # ha llegado. Se mide en cada tick hasta esa hora y vale la ultima vista en la mano.
    'weapon_pickup/client_throws_host_late' = @{ Clients = 1; HostArgs = @('--thrower=1', '--victim=0', '--host-late=6')
        ClientArgs = @('--thrower=1', '--victim=0'); HostExit = 0; ClientExit = 0
        TimeoutSec = 120; Compare = $weaponCompare; Show = $weaponShow }
    'weapon_pickup/client_throws_late' = @{ Clients = 1; HostArgs = @('--thrower=1', '--victim=0')
        ClientArgs = @('--thrower=1', '--victim=0', '--late=6'); HostExit = 0; ClientExit = 0
        TimeoutSec = 120; Compare = $weaponCompare; Show = $weaponShow }
    # Regresion de una carrera del guion: el cliente llega 6 ticks tarde a la hora en que los dos piden el
    # arma del paso A, cuando ya le ha llegado el WEAPON_PICKED del host. Su peticion sale igual (no depende
    # de lo que vea), asi que el host descarta una (NOT_LOOSE:1) como siempre.
    'weapon_pickup/contest_late' = @{ Clients = 1; HostArgs = @()
        ClientArgs = @('--contest-late=6'); HostExit = 0; ClientExit = 0
        TimeoutSec = 120; Compare = $weaponCompare; Show = $weaponShow }
    # M3: el host con 2 jugadores y un cliente con 1. Lanza el segundo jugador del host al del cliente.
    'weapon_pickup/m3'           = @{ Clients = 1; HostArgs = @('--local-players=2', '--thrower=1', '--victim=2')
        ClientArgs = @('--thrower=1', '--victim=2'); HostExit = 0; ClientExit = 0
        TimeoutSec = 120; Compare = $weaponCompare; Show = $weaponShow }
    # La pistola (6a3). Dispara el jugador del host al del cliente: 15 disparos vacian el cargador en los
    # dos procesos, 6.0 % por disparo que da, punteria en 8 direcciones, pared, escudo que devuelve la
    # bala al tirador y peticiones falsas descartadas.
    'pistol/host_shoots'         = @{ Clients = 1; HostArgs = @(); ClientArgs = @(); HostExit = 0; ClientExit = 0
        TimeoutSec = 150; Compare = $pistolCompare; Show = $pistolShow }
    # Al reves: dispara el jugador del cliente al del host.
    'pistol/client_shoots'       = @{ Clients = 1; HostArgs = @('--shooter=1', '--victim=0')
        ClientArgs = @('--shooter=1', '--victim=0'); HostExit = 0; ClientExit = 0
        TimeoutSec = 150; Compare = $pistolCompare; Show = $pistolShow }
    # M3: el host con 2 jugadores y un cliente con 1. Dispara el segundo jugador del host al del cliente.
    'pistol/m3'                  = @{ Clients = 1; HostArgs = @('--local-players=2', '--shooter=1', '--victim=2')
        ClientArgs = @('--shooter=1', '--victim=2'); HostExit = 0; ClientExit = 0
        TimeoutSec = 150; Compare = $pistolCompare; Show = $pistolShow }
    # Con mala red (50 ms, +-10, 3 % de perdida en cada sentido) y el tirador en el cliente. Al rival
    # se le ve mas tarde: se espera mas tras recolocarlo antes de dispararle (--settle-ms).
    'pistol/lag'                 = @{ Clients = 1; HostArgs = @('--shooter=1', '--victim=0', '--settle-ms=450', $lagSim)
        ClientArgs = @('--shooter=1', '--victim=0', '--settle-ms=450', $lagSim); HostExit = 0; ClientExit = 0
        TimeoutSec = 180; Compare = $pistolCompare; Show = $pistolShow }
    # Regresion de una carrera del guion: con mala red el cliente (el tirador) abre la recogida 112 ticks
    # tarde y pide la pistola casi al final de la ventana; su confirmacion llega despues de la hora en que
    # acaba. Cada proceso espera a ver quien la lleva (con plazo) en lugar de mirar a esa hora justa.
    'pistol/lag_late'            = @{ Clients = 1; HostArgs = @('--shooter=1', '--victim=0', '--settle-ms=450', $lagSim)
        ClientArgs = @('--shooter=1', '--victim=0', '--settle-ms=450', '--give-late=112', $lagSim); HostExit = 0; ClientExit = 0
        TimeoutSec = 180; Compare = $pistolCompare; Show = $pistolShow }
    # La uzi, la escopeta y el sniper (6c). Dispara el jugador del host al del cliente: racha de uzi de al
    # menos 10 disparos por segundo, un cartucho de escopeta son 6 perdigones y 18.0 %, empujon de al menos
    # 80 px al tirador, sniper 18.0 % y su linea de mira cortada por una pared.
    'guns/host_shoots'           = @{ Clients = 1; HostArgs = @(); ClientArgs = @(); HostExit = 0; ClientExit = 0
        TimeoutSec = 200; Compare = $gunsCompare; Show = $gunsShow }
    # Al reves: dispara el jugador del cliente al del host.
    'guns/client_shoots'         = @{ Clients = 1; HostArgs = @('--shooter=1', '--victim=0')
        ClientArgs = @('--shooter=1', '--victim=0'); HostExit = 0; ClientExit = 0
        TimeoutSec = 200; Compare = $gunsCompare; Show = $gunsShow }
    # Con mala red (50 ms, +-10, 3 % de perdida en cada sentido) y el tirador en el cliente. Al rival se le
    # ve mas tarde (--settle-ms) y los avisos de la uzi llegan a rachas (--rate-slack-ms).
    'guns/lag'                   = @{ Clients = 1; HostArgs = @('--shooter=1', '--victim=0', '--settle-ms=450', '--rate-slack-ms=500', $lagSim)
        ClientArgs = @('--shooter=1', '--victim=0', '--settle-ms=450', '--rate-slack-ms=500', $lagSim); HostExit = 0; ClientExit = 0
        TimeoutSec = 240; Compare = $gunsCompare; Show = $gunsShow }
    # Regresion de otras dos carreras del guion: el cliente (que no dispara) llega 6 ticks tarde a la hora en
    # que empieza la racha de la uzi y ademas se queda parado 600 ms al ver el disparo 26. La racha se marca
    # desde antes de que dispare nadie y los 30 avisos en 3 s se buscan en cualquier tramo de la racha.
    'guns/host_shoots_late'      = @{ Clients = 1; HostArgs = @(); ClientArgs = @('--late=6', '--stall-ms=600'); HostExit = 0; ClientExit = 0
        TimeoutSec = 180; Compare = $gunsCompare; Show = $gunsShow }
    # Regresion de una carrera del guion: igual que pistol/lag_late, con las armas de fuego.
    'guns/lag_late'              = @{ Clients = 1; HostArgs = @('--shooter=1', '--victim=0', '--settle-ms=450', '--rate-slack-ms=500', $lagSim)
        ClientArgs = @('--shooter=1', '--victim=0', '--settle-ms=450', '--rate-slack-ms=500', '--give-late=112', $lagSim); HostExit = 0; ClientExit = 0
        TimeoutSec = 240; Compare = $gunsCompare; Show = $gunsShow }
    # Las armas de fuego de la segunda tanda. Dispara el jugador del host al del cliente.
    'guns2/host_shoots'          = @{ Clients = 1; HostArgs = @(); ClientArgs = @(); HostExit = 0; ClientExit = 0
        TimeoutSec = 240; Compare = $guns2Compare; Show = $guns2Show }
    # Al reves: dispara el jugador del cliente al del host.
    'guns2/client_shoots'        = @{ Clients = 1; HostArgs = @('--shooter=1', '--victim=0')
        ClientArgs = @('--shooter=1', '--victim=0'); HostExit = 0; ClientExit = 0
        TimeoutSec = 240; Compare = $guns2Compare; Show = $guns2Show }
    # Con mala red (50 ms, +-10, 3 % de perdida en cada sentido) y el tirador en el cliente.
    'guns2/lag'                  = @{ Clients = 1; HostArgs = @('--shooter=1', '--victim=0', '--settle-ms=450', '--rate-slack-ms=500', $lagSim)
        ClientArgs = @('--shooter=1', '--victim=0', '--settle-ms=450', '--rate-slack-ms=500', $lagSim); HostExit = 0; ClientExit = 0
        TimeoutSec = 300; Compare = $guns2Compare; Show = $guns2Show }
    # Regresion de una carrera del guion: igual que guns/lag_late, con las armas de fuego de la segunda tanda.
    'guns2/lag_late'             = @{ Clients = 1; HostArgs = @('--shooter=1', '--victim=0', '--settle-ms=450', '--rate-slack-ms=500', $lagSim)
        ClientArgs = @('--shooter=1', '--victim=0', '--settle-ms=450', '--rate-slack-ms=500', '--give-late=112', $lagSim); HostExit = 0; ClientExit = 0
        TimeoutSec = 300; Compare = $guns2Compare; Show = $guns2Show }
    # La espada y la lanza (6b). Golpea el jugador del host al del cliente: 12.0 % y 8.0 % exactos, la
    # lanza llega a 125 px y la espada no, lanzadas 14.0 % y 9.0 %, escudo y peticiones falsas.
    'melee_weapons/host_attacks'   = @{ Clients = 1; HostArgs = @(); ClientArgs = @(); HostExit = 0; ClientExit = 0
        TimeoutSec = 120; Compare = $meleeCompare; Show = $meleeShow }
    # Al reves: golpea el jugador del cliente al del host.
    'melee_weapons/client_attacks' = @{ Clients = 1; HostArgs = @('--attacker=1', '--victim=0')
        ClientArgs = @('--attacker=1', '--victim=0'); HostExit = 0; ClientExit = 0
        TimeoutSec = 120; Compare = $meleeCompare; Show = $meleeShow }
    # M3: el host con 2 jugadores y un cliente con 1. Golpea el segundo jugador del host al del cliente.
    'melee_weapons/m3'             = @{ Clients = 1; HostArgs = @('--local-players=2', '--attacker=1', '--victim=2')
        ClientArgs = @('--attacker=1', '--victim=2'); HostExit = 0; ClientExit = 0
        TimeoutSec = 120; Compare = $meleeCompare; Show = $meleeShow }
    # Con mala red (50 ms, +-10, 3 % de perdida en cada sentido) y el atacante en el cliente.
    'melee_weapons/lag'            = @{ Clients = 1; HostArgs = @('--attacker=1', '--victim=0', '--settle-ms=450', $lagSim)
        ClientArgs = @('--attacker=1', '--victim=0', '--settle-ms=450', $lagSim); HostExit = 0; ClientExit = 0
        TimeoutSec = 150; Compare = $meleeCompare; Show = $meleeShow }
    # Regresion de una carrera del guion: igual que pistol/lag_late, con la espada y la lanza y 120 ms en cada
    # sentido (con 50 ms aun cabia en los 200 ms que el guion deja tras la ventana).
    'melee_weapons/lag_late'       = @{ Clients = 1; HostArgs = @('--attacker=1', '--victim=0', '--settle-ms=450', $strongLagSim)
        ClientArgs = @('--attacker=1', '--victim=0', '--settle-ms=450', '--give-late=118', $strongLagSim); HostExit = 0; ClientExit = 0
        TimeoutSec = 150; Compare = $meleeCompare; Show = $meleeShow }
    # Las armas con las reglas de partida: H pierde sus 2 vidas con un arma en la mano (se le cae las dos
    # veces) y, mientras es invencible, ni el disparo ni la pistola lanzada de S cuentan. H en el host.
    'weapon_rules/host_holder'     = @{ Clients = 1; HostArgs = @(); ClientArgs = @(); HostExit = 0; ClientExit = 0
        TimeoutSec = 120; Compare = $rulesCompare; Show = $rulesShow }
    # H en el cliente.
    'weapon_rules/client_holder'   = @{ Clients = 1; HostArgs = @('--holder=1', '--shooter=0')
        ClientArgs = @('--holder=1', '--shooter=0'); HostExit = 0; ClientExit = 0
        TimeoutSec = 120; Compare = $rulesCompare; Show = $rulesShow }
    # Regresion de una carrera del guion: sin margen de asentado (--settle-ms=0) el disparo del paso B sale
    # 100 ms despues de colocar a los jugadores, cuando el titere del otro proceso aun no ha llegado a su
    # sitio (tarda 130-150 ms). El guion espera a ver el titere en su sitio antes de disparar.
    'weapon_rules/host_holder_late' = @{ Clients = 1; HostArgs = @('--settle-ms=0'); ClientArgs = @('--settle-ms=0'); HostExit = 0; ClientExit = 0
        TimeoutSec = 120; Compare = $rulesCompare; Show = $rulesShow }
    # Con mala red (50 ms, +-10, 3 % de perdida en cada sentido), H en el cliente.
    'weapon_rules/lag'             = @{ Clients = 1; HostArgs = @('--holder=1', '--shooter=0', '--settle-ms=450', $lagSim)
        ClientArgs = @('--holder=1', '--shooter=0', '--settle-ms=450', $lagSim); HostExit = 0; ClientExit = 0
        TimeoutSec = 150; Compare = $rulesCompare; Show = $rulesShow }
    # Igual que pistol/lag_late, con las armas de las reglas de partida. Con este margen (el guion deja 200 ms
    # mas tras la ventana) el guion viejo todavia pasaba: es solo cobertura extra del mismo arreglo.
    'weapon_rules/lag_late'        = @{ Clients = 1; HostArgs = @('--holder=1', '--shooter=0', '--settle-ms=450', $lagSim)
        ClientArgs = @('--holder=1', '--shooter=0', '--settle-ms=450', '--give-late=112', $lagSim); HostExit = 0; ClientExit = 0
        TimeoutSec = 150; Compare = $rulesCompare; Show = $rulesShow }
    # Plataforma movil y ascensor (nivel de prueba de las mecanicas): quien se sube es del host. Donde
    # esta cada plataforma sale del reloj de la ronda: la misma huella de marcas en los dos procesos, y
    # el cuerpo de cada uno esta donde dice su reloj. El jugador viaja encima sin resbalar ni despegarse,
    # corre y salta; en el otro proceso su titere se ve encima de la plataforma ('*_seen_*').
    'mech_platform/rider_host'   = @{ Clients = 1; HostArgs = @(); ClientArgs = @(); HostExit = 0; ClientExit = 0
        TimeoutSec = 120; Compare = $mechCompare; Show = $mechShow + $platformShow }
    # Al reves: se sube el jugador del cliente y el host ve a su titere.
    'mech_platform/rider_client' = @{ Clients = 1; HostArgs = @('--user=1', '--rival=0')
        ClientArgs = @('--user=1', '--rival=0'); HostExit = 0; ClientExit = 0; TimeoutSec = 120
        Compare = $mechCompare; Show = $mechShow + $platformShow }
    # Plataforma giratoria: quien se sube es del host. El centro y el giro salen del reloj de la ronda (la
    # misma huella en los dos procesos). Con poca inclinacion sigue de pie girando con ella (y su titere
    # se ve en el mismo punto de la plataforma en el otro proceso); al inclinarse mas resbala y cae.
    'mech_spin/rider_host'       = @{ Clients = 1; HostArgs = @(); ClientArgs = @(); HostExit = 0; ClientExit = 0
        TimeoutSec = 100; Compare = $mechCompare; Show = $mechShow + $spinShow }
    # Al reves: se sube el jugador del cliente.
    'mech_spin/rider_client'     = @{ Clients = 1; HostArgs = @('--user=1', '--rival=0')
        ClientArgs = @('--user=1', '--rival=0'); HostExit = 0; ClientExit = 0; TimeoutSec = 100
        Compare = $mechCompare; Show = $mechShow + $spinShow }
    # Cinta transportadora: quien se sube es del host. La cinta se lo lleva a su velocidad (140 px/s) y en
    # el otro proceso su titere se ve viajar a la misma; corre en contra y a favor. Las marcas de la cinta
    # salen del reloj de la ronda (la misma huella en los dos procesos).
    'mech_belt/rider_host'       = @{ Clients = 1; HostArgs = @(); ClientArgs = @(); HostExit = 0; ClientExit = 0
        TimeoutSec = 90; Compare = $mechCompare; Show = $mechShow + $beltShow }
    # Al reves: se sube el jugador del cliente.
    'mech_belt/rider_client'     = @{ Clients = 1; HostArgs = @('--user=1', '--rival=0')
        ClientArgs = @('--user=1', '--rival=0'); HostExit = 0; ClientExit = 0; TimeoutSec = 90
        Compare = $mechCompare; Show = $mechShow + $beltShow }
    # Plataforma fantasma: quien se sube es del host. El ciclo (firme, aviso, fuera) sale del reloj de la
    # ronda: la misma huella en los dos procesos, y el choque va con el. Aguanta el aviso, cae cuando
    # desaparece, no expulsa a quien esta dentro cuando vuelve y se sube saltando a traves.
    'mech_ghost/rider_host'      = @{ Clients = 1; HostArgs = @(); ClientArgs = @(); HostExit = 0; ClientExit = 0
        TimeoutSec = 90; Compare = $mechCompare; Show = $mechShow + $ghostShow }
    # Al reves: se sube el jugador del cliente.
    'mech_ghost/rider_client'    = @{ Clients = 1; HostArgs = @('--user=1', '--rival=0')
        ClientArgs = @('--user=1', '--rival=0'); HostExit = 0; ClientExit = 0; TimeoutSec = 90
        Compare = $mechCompare; Show = $mechShow + $ghostShow }
    # Paredes que aplastan: la victima es del host. El hueco entre las paredes sale del reloj de la ronda
    # (la misma huella en los dos procesos). Al cerrarse sobre ella, +30.0 % exactos y lanzada hacia arriba:
    # el mismo %, los mismos golpes confirmados y la misma lista de golpes de trampa en los dos procesos.
    'mech_crusher/victim_host'   = @{ Clients = 1; HostArgs = @(); ClientArgs = @(); HostExit = 0; ClientExit = 0
        TimeoutSec = 100; Compare = $trapCompare + @('mech_marks'); Show = $trapShow + $mechShow + $crusherShow }
    # Al reves: la victima es del cliente, que detecta con su reloj; el host valida con el suyo.
    'mech_crusher/victim_client' = @{ Clients = 1; HostArgs = @('--user=1', '--rival=0')
        ClientArgs = @('--user=1', '--rival=0'); HostExit = 0; ClientExit = 0; TimeoutSec = 100
        Compare = $trapCompare + @('mech_marks'); Show = $trapShow + $mechShow + $crusherShow }
    # Pilar que se hunde: quien se sube es del host. Es la unica pieza con estado: el host decide cuando
    # baja y cuando sube (evento MECH_STATE) y los dos procesos acaban con la misma lista de cambios
    # ('pillar_log') y, con ella, la misma posicion del pilar en cada marca. El jugador baja con el sin
    # despegarse y en el otro proceso su titere se ve encima.
    'mech_pillar/rider_host'     = @{ Clients = 1; HostArgs = @(); ClientArgs = @(); HostExit = 0; ClientExit = 0
        TimeoutSec = 90; Compare = $mechCompare + @('pillar_log', 'pillar_changes')
        Show = $mechShow + $pillarShow }
    # Al reves: se sube el jugador del cliente; el host lo ve por su titere (con retraso) y decide.
    'mech_pillar/rider_client'   = @{ Clients = 1; HostArgs = @('--user=1', '--rival=0')
        ClientArgs = @('--user=1', '--rival=0'); HostExit = 0; ClientExit = 0; TimeoutSec = 90
        Compare = $mechCompare + @('pillar_log', 'pillar_changes'); Show = $mechShow + $pillarShow }
    # Laser de barrido: la victima es del host. El angulo del rayo sale del reloj de la ronda (la misma
    # huella en los dos procesos). +10.0 % exactos por golpe, empujada hacia donde barre el rayo; bajo el
    # emisor, un golpe por pasada. El mismo %, los mismos golpes y la misma lista de golpes de trampa.
    'mech_sweep/victim_host'     = @{ Clients = 1; HostArgs = @(); ClientArgs = @(); HostExit = 0; ClientExit = 0
        TimeoutSec = 90; Compare = $trapCompare + @('mech_marks'); Show = $trapShow + $mechShow + $sweepShow }
    # Al reves: la victima es del cliente, que detecta con su reloj; el host valida con el suyo.
    'mech_sweep/victim_client'   = @{ Clients = 1; HostArgs = @('--user=1', '--rival=0')
        ClientArgs = @('--user=1', '--rival=0'); HostExit = 0; ClientExit = 0; TimeoutSec = 90
        Compare = $trapCompare + @('mech_marks'); Show = $trapShow + $mechShow + $sweepShow }
    # Bola de pinchos en pendulo: la victima es del host. Donde esta la bola sale del reloj de la ronda (la
    # misma huella en los dos procesos). +20.0 % exactos, lanzada hacia donde va la bola; bajo el eje, un
    # golpe por pasada. El mismo %, los mismos golpes y la misma lista de golpes de trampa.
    'mech_pendulum/victim_host'  = @{ Clients = 1; HostArgs = @(); ClientArgs = @(); HostExit = 0; ClientExit = 0
        TimeoutSec = 90; Compare = $trapCompare + @('mech_marks'); Show = $trapShow + $mechShow + $pendulumShow }
    # Al reves: la victima es del cliente, que detecta con su reloj; el host valida con el suyo.
    'mech_pendulum/victim_client' = @{ Clients = 1; HostArgs = @('--user=1', '--rival=0')
        ClientArgs = @('--user=1', '--rival=0'); HostExit = 0; ClientExit = 0; TimeoutSec = 90
        Compare = $trapCompare + @('mech_marks'); Show = $trapShow + $mechShow + $pendulumShow }
    # Rotacion de mapas (catalogo de datos): el host juega cuatro partidas por rondas, cada una con una
    # regla (en orden sin el tema clasico; al azar dentro de Halloween; al azar entre todos con el bosque
    # fuera; un mapa concreto). En cada ronda los dos procesos cargan el nivel anunciado: la lista de
    # niveles anunciados, la de niveles cargados de verdad y las opciones vistas deben ser iguales.
    'maps_smoke/rotation'        = @{ Clients = 1; HostArgs = @('--level-seed=7'); ClientArgs = @()
        HostExit = 0; ClientExit = 0; TimeoutSec = 180
        Compare = @('level_log', 'loaded_log', 'options_log', 'registry', 'last_event_seq')
        Show = @('level_log', 'options_log', 'rounds', 'load_ms_max') }
    # Regresion de una carrera del guion: el cliente llega 6 ticks tarde a cada cierre de paso, cuando el
    # host ya ha hecho reaparecer a la victima (su % vuelve a 0). El % de cada golpe se apunta en el instante
    # en que se confirma (TrapScenario.tenths_at_commit), asi que sale lo mismo: 30.0 % por golpe.
    'mech_crusher/victim_host_late' = @{ Clients = 1; HostArgs = @(); ClientArgs = @('--late=6'); HostExit = 0
        ClientExit = 0; TimeoutSec = 100; Compare = $trapCompare + @('mech_marks')
        Show = $trapShow + $mechShow + $crusherShow }
    # El marco de proyectiles, la explosion y el lanzacohetes (6d). Dispara el jugador del host al del
    # cliente: explosion en el centro (16.0 %), en el borde y fuera del radio, pared, el tirador tambien
    # recibe, escudo, impacto directo, salto con cohete y peticiones falsas.
    'rocket/host_shoots'           = @{ Clients = 1; HostArgs = @(); ClientArgs = @(); HostExit = 0; ClientExit = 0
        TimeoutSec = 200; Compare = $rocketCompare; Show = $explosiveShow }
    # Al reves: dispara el jugador del cliente al del host.
    'rocket/client_shoots'         = @{ Clients = 1; HostArgs = @('--shooter=1', '--victim=0')
        ClientArgs = @('--shooter=1', '--victim=0'); HostExit = 0; ClientExit = 0
        TimeoutSec = 200; Compare = $rocketCompare; Show = $explosiveShow }
    # Con mala red (50 ms, +-10, 3 % de perdida en cada sentido) y el tirador en el cliente.
    'rocket/lag'                   = @{ Clients = 1; HostArgs = @('--shooter=1', '--victim=0', '--settle-ms=450', $lagSim)
        ClientArgs = @('--shooter=1', '--victim=0', '--settle-ms=450', $lagSim); HostExit = 0; ClientExit = 0
        TimeoutSec = 240; Compare = $rocketCompare; Show = $explosiveShow }
    # El lanzagranadas (6d). Dispara el jugador del host: la granada rebota, atraviesa al del cliente y
    # explota al acabar la mecha (180 +- 2 ticks en el host); dano segun la distancia y al propio tirador.
    'grenade/host_shoots'          = @{ Clients = 1; HostArgs = @(); ClientArgs = @(); HostExit = 0; ClientExit = 0
        TimeoutSec = 200; Compare = $grenadeCompare; Show = $grenadeShow }
    # Al reves: dispara el jugador del cliente.
    'grenade/client_shoots'        = @{ Clients = 1; HostArgs = @('--shooter=1', '--victim=0')
        ClientArgs = @('--shooter=1', '--victim=0'); HostExit = 0; ClientExit = 0
        TimeoutSec = 200; Compare = $grenadeCompare; Show = $grenadeShow }
    # Con mala red (50 ms, +-10, 3 % de perdida en cada sentido) y el tirador en el cliente: los rebotes
    # los calcula el cliente antes de que llegue el aviso del host, y deben coincidir.
    'grenade/lag'                  = @{ Clients = 1; HostArgs = @('--shooter=1', '--victim=0', '--settle-ms=450', $lagSim)
        ClientArgs = @('--shooter=1', '--victim=0', '--settle-ms=450', $lagSim); HostExit = 0; ClientExit = 0
        TimeoutSec = 240; Compare = $grenadeCompare; Show = $grenadeShow }
    # El propulsor (6d). Dispara el jugador del host al del cliente: se le pega, lo empuja y explota (2 %);
    # al suelo; por debajo de una plataforma lo levanta; cuatro seguidos lo sacan del nivel.
    'thruster/host_shoots'         = @{ Clients = 1; HostArgs = @(); ClientArgs = @(); HostExit = 0; ClientExit = 0
        TimeoutSec = 180; Compare = $thrusterCompare; Show = $thrusterShow }
    # Al reves: dispara el jugador del cliente al del host.
    'thruster/client_shoots'       = @{ Clients = 1; HostArgs = @('--shooter=1', '--victim=0')
        ClientArgs = @('--shooter=1', '--victim=0'); HostExit = 0; ClientExit = 0
        TimeoutSec = 180; Compare = $thrusterCompare; Show = $thrusterShow }
    # Con mala red (50 ms, +-10, 3 % de perdida en cada sentido) y el tirador en el cliente.
    'thruster/lag'                 = @{ Clients = 1; HostArgs = @('--shooter=1', '--victim=0', '--settle-ms=450', $lagSim)
        ClientArgs = @('--shooter=1', '--victim=0', '--settle-ms=450', $lagSim); HostExit = 0; ClientExit = 0
        TimeoutSec = 220; Compare = $thrusterCompare; Show = $thrusterShow }
    # Las explosivas contra las cajas rompibles del nivel 1 (6d): un cohete rompe una caja, la granada
    # posada sobre otra cae cuando se rompe y un propulsor le quita aguante a la tercera.
    'explosive_levels/crates'      = @{ Clients = 1; HostArgs = @(); ClientArgs = @(); HostExit = 0; ClientExit = 0
        TimeoutSec = 90; Compare = $explosiveCrateCompare; Show = $explosiveCrateShow }
    # El director de armas (docs/DECISIONES.md) en modo Bayes, con la partida desequilibrada. Decide el
    # host y el evento de aparicion ya lleva tipo y sitio: en los dos procesos, el mismo registro de
    # apariciones (hora, numero, tipo, x), de reposos y de armas quitadas; ninguna peticion rechazada.
    'director/basic'             = @{ Clients = 1; HostArgs = @('--director=bayes'); ClientArgs = @()
        HostExit = 0; ClientExit = 0; TimeoutSec = 180; Compare = $directorCompare; Show = $directorShow }
    # Lo mismo con mala red (50 ms, +-10, 3 % de perdida en cada sentido).
    'director/lag'               = @{ Clients = 1; HostArgs = @('--director=bayes', $lagSim); ClientArgs = @($lagSim)
        HostExit = 0; ClientExit = 0; TimeoutSec = 180; Compare = $directorCompare; Show = $directorShow }
    # El propulsor con mala red y el ultimo de los cuatro de T4 saliendo 40 ms tarde (como si su peticion
    # llegara tarde al host): la victima no se suelta hasta llevar los cuatro (regresion de una carrera del guion).
    'thruster/lag_late'            = @{ Clients = 1; HostArgs = @('--shooter=1', '--victim=0', '--settle-ms=450', '--late=5', $lagSim)
        ClientArgs = @('--shooter=1', '--victim=0', '--settle-ms=450', '--late=5', $lagSim); HostExit = 0; ClientExit = 0
        TimeoutSec = 220; Compare = $thrusterCompare; Show = $thrusterShow }
    # Cajas fisicas (nivel de prueba 201): quien pega es del host. Las simula el host y el cliente las
    # mueve con lo que llega por el canal de estado; cada reposo llega con la pose exacta.
    'mech_boxes/puncher_host'    = @{ Clients = 1; HostArgs = @(); ClientArgs = @(); HostExit = 0; ClientExit = 0
        TimeoutSec = 120; Compare = $boxCompare; Show = $boxShow }
    # Al reves: pega (y se sube a la caja) el jugador del cliente; su aviso de golpe va al host.
    'mech_boxes/puncher_client'  = @{ Clients = 1; HostArgs = @('--user=1', '--rival=0')
        ClientArgs = @('--user=1', '--rival=0'); HostExit = 0; ClientExit = 0; TimeoutSec = 120
        Compare = $boxCompare; Show = $boxShow }
    # Con mala red (50 ms, +-10, 3 % de perdida en cada sentido), quien pega en el cliente.
    'mech_boxes/lag'             = @{ Clients = 1; HostArgs = @('--user=1', '--rival=0', $lagSim)
        ClientArgs = @('--user=1', '--rival=0', $lagSim); HostExit = 0; ClientExit = 0; TimeoutSec = 120
        Compare = $boxCompare; Show = $boxShow }
    # El cliente llega 6 ticks tarde a cada paso: lo que se mide espera a que las cajas esten quietas.
    'mech_boxes/puncher_host_late' = @{ Clients = 1; HostArgs = @(); ClientArgs = @('--late=6'); HostExit = 0
        ClientExit = 0; TimeoutSec = 120; Compare = $boxCompare; Show = $boxShow }
    # Barriles explosivos (nivel de prueba 201): quien enciende es del host; la victima (pegada al barril)
    # es del cliente. Cada barril explota en los dos procesos a la hora de red que anuncio el host.
    'mech_barrels/lighter_host'  = @{ Clients = 1; HostArgs = @(); ClientArgs = @(); HostExit = 0; ClientExit = 0
        TimeoutSec = 100; Compare = $propCompare + @('explosion_log', 'commit_log'); Show = $barrelShow }
    # Al reves: enciende (jab y disparo) el jugador del cliente; la victima es del host.
    'mech_barrels/lighter_client' = @{ Clients = 1; HostArgs = @('--user=1', '--rival=0')
        ClientArgs = @('--user=1', '--rival=0'); HostExit = 0; ClientExit = 0; TimeoutSec = 100
        Compare = $propCompare + @('explosion_log', 'commit_log'); Show = $barrelShow }
    # Con mala red (50 ms, +-10, 3 % de perdida en cada sentido), quien enciende en el cliente.
    'mech_barrels/lag'           = @{ Clients = 1; HostArgs = @('--user=1', '--rival=0', $lagSim)
        ClientArgs = @('--user=1', '--rival=0', $lagSim); HostExit = 0; ClientExit = 0; TimeoutSec = 100
        Compare = $propCompare + @('explosion_log', 'commit_log'); Show = $barrelShow }
    # El cliente llega 6 ticks tarde a cada paso: el % se apunta al confirmarse el golpe.
    'mech_barrels/lighter_host_late' = @{ Clients = 1; HostArgs = @(); ClientArgs = @('--late=6'); HostExit = 0
        ClientExit = 0; TimeoutSec = 100; Compare = $propCompare + @('explosion_log', 'commit_log'); Show = $barrelShow }
    # Hielo rompible (nivel de prueba 201): quien rompe es del host; quien esta en la losa, del cliente.
    'mech_ice/breaker_host'      = @{ Clients = 1; HostArgs = @(); ClientArgs = @(); HostExit = 0; ClientExit = 0
        TimeoutSec = 90; Compare = $propCompare + @('slab_log'); Show = $iceShow }
    # Al reves: rompe el jugador del cliente; quien esta en la losa es del host.
    'mech_ice/breaker_client'    = @{ Clients = 1; HostArgs = @('--user=1', '--rival=0')
        ClientArgs = @('--user=1', '--rival=0'); HostExit = 0; ClientExit = 0; TimeoutSec = 90
        Compare = $propCompare + @('slab_log'); Show = $iceShow }
    # Con mala red (50 ms, +-10, 3 % de perdida en cada sentido), quien rompe en el cliente.
    'mech_ice/lag'               = @{ Clients = 1; HostArgs = @('--user=1', '--rival=0', $lagSim)
        ClientArgs = @('--user=1', '--rival=0', $lagSim); HostExit = 0; ClientExit = 0; TimeoutSec = 90
        Compare = $propCompare + @('slab_log'); Show = $iceShow }
    # El cliente llega 6 ticks tarde a cada paso.
    'mech_ice/breaker_host_late' = @{ Clients = 1; HostArgs = @(); ClientArgs = @('--late=6'); HostExit = 0
        ClientExit = 0; TimeoutSec = 90; Compare = $propCompare + @('slab_log'); Show = $iceShow }
    # Cadenas (nivel de prueba 201): quien dispara es del host; quien va en la plataforma, del cliente.
    'mech_chains/shooter_host'   = @{ Clients = 1; HostArgs = @(); ClientArgs = @(); HostExit = 0; ClientExit = 0
        TimeoutSec = 100; Compare = $propCompare + @('chain_log', 'mech_marks'); Show = $chainShow }
    # Al reves: dispara el jugador del cliente; quien va en la plataforma es del host.
    'mech_chains/shooter_client' = @{ Clients = 1; HostArgs = @('--user=1', '--rival=0')
        ClientArgs = @('--user=1', '--rival=0'); HostExit = 0; ClientExit = 0; TimeoutSec = 100
        Compare = $propCompare + @('chain_log', 'mech_marks'); Show = $chainShow }
    # Con mala red (50 ms, +-10, 3 % de perdida en cada sentido), quien dispara en el cliente.
    'mech_chains/lag'            = @{ Clients = 1; HostArgs = @('--user=1', '--rival=0', $lagSim)
        ClientArgs = @('--user=1', '--rival=0', $lagSim); HostExit = 0; ClientExit = 0; TimeoutSec = 100
        Compare = $propCompare + @('chain_log', 'mech_marks'); Show = $chainShow }
    # El cliente llega 6 ticks tarde a cada paso.
    'mech_chains/shooter_host_late' = @{ Clients = 1; HostArgs = @(); ClientArgs = @('--late=6'); HostExit = 0
        ClientExit = 0; TimeoutSec = 100; Compare = $propCompare + @('chain_log', 'mech_marks'); Show = $chainShow }
    # Guardianes del trono (La puerta del castillo, 160): quien toca la onda y marea al Portero es del host.
    'boss/striker_host'          = @{ Clients = 1; HostArgs = @(); ClientArgs = @(); HostExit = 0; ClientExit = 0
        TimeoutSec = 110; Compare = $propCompare + @('boss_log', 'trap_log', 'commit_log'); Show = $bossShow }
    # Al reves: quien toca y pega es del cliente (sus golpes los decide el host).
    'boss/striker_client'        = @{ Clients = 1; HostArgs = @('--user=1', '--rival=0')
        ClientArgs = @('--user=1', '--rival=0'); HostExit = 0; ClientExit = 0; TimeoutSec = 110
        Compare = $propCompare + @('boss_log', 'trap_log', 'commit_log'); Show = $bossShow }
    # Con mala red (50 ms, +-10, 3 % de perdida en cada sentido), quien pega en el cliente.
    'boss/lag'                   = @{ Clients = 1; HostArgs = @('--user=1', '--rival=0', $lagSim)
        ClientArgs = @('--user=1', '--rival=0', $lagSim); HostExit = 0; ClientExit = 0; TimeoutSec = 110
        Compare = $propCompare + @('boss_log', 'trap_log', 'commit_log'); Show = $bossShow }
    # El cliente llega 6 ticks tarde a cada paso.
    'boss/striker_host_late'     = @{ Clients = 1; HostArgs = @(); ClientArgs = @('--late=6'); HostExit = 0
        ClientExit = 0; TimeoutSec = 110; Compare = $propCompare + @('boss_log', 'trap_log', 'commit_log')
        Show = $bossShow }
}
$key = "$Scenario/$Case"
if (-not $cases.ContainsKey($key)) { Write-Output "No existe el caso $key"; exit 2 }
$spec = $cases[$key]
if ($spec.TimeoutSec -and $spec.TimeoutSec -gt $TimeoutSec) { $TimeoutSec = $spec.TimeoutSec }

$netDir = Join-Path (Get-OutDir) 'net'
New-Item -ItemType Directory -Force -Path $netDir | Out-Null
$label = "net_{0}_{1}" -f $Scenario, $Case
$ready = (Join-Path $netDir "$label.ready") -replace '\\', '/'
# Archivo que comparten los procesos del caso, para lo que no puede ir por la red (un proceso que aun
# no esta en la sesion necesita saber en que fase esta el host). Lo usa quien quiere; los demas lo ignoran.
$shared = (Join-Path $netDir "$label.shared") -replace '\\', '/'
# Fuera lo de la corrida anterior: un volcado viejo no debe poder pasar por uno nuevo.
Get-ChildItem -LiteralPath $netDir -Filter "$label.*" | Where-Object { $_.Extension -in '.ready', '.json', '.shared' } |
    Remove-Item -Force -ErrorAction SilentlyContinue
if ($SimulateFail) {
    # Fallo simulado para probar el gate: nada de Godot. Hace lo que haria una corrida de verdad con los
    # archivos del par (borra los de antes) y deja un log y un volcado falsos que el gate debe guardar.
    if (-not $env:SB_GATE_TEST_FAIL) {
        Write-Output 'NET FAIL: -SimulateFail solo se usa desde gate.ps1 con SB_GATE_TEST_FAIL (prueba del gate)'
        exit 2
    }
    $simLogDir = Join-Path (Get-OutDir) 'logs'
    New-Item -ItemType Directory -Force -Path $simLogDir | Out-Null
    Get-ChildItem -LiteralPath $simLogDir -Filter "$label.*" -File | Remove-Item -Force -ErrorAction SilentlyContinue
    Get-ChildItem -LiteralPath $netDir -Filter "$label.*" -File | Remove-Item -Force -ErrorAction SilentlyContinue
    Set-Content -LiteralPath (Join-Path $simLogDir "$label.host.log") -Encoding ASCII -Value @(
        "SIMULATED FAILURE (test of gate.ps1, no Godot was started) for $key at $((Get-Date).ToString('o'))")
    Set-Content -LiteralPath (Join-Path $netDir "$label.host.json") -Encoding ASCII -Value '{"simulated": true}'
    Write-Output "NET FAIL $key (SIMULADO por SB_GATE_TEST_FAIL: no se lanzo Godot)"
    exit 1
}
# Puerto alto al azar: dos corridas seguidas no chocan aunque el sistema tarde en liberar el anterior.
$port = Get-Random -Minimum 20000 -Maximum 29999
# --quit-after es solo red de seguridad (iteraciones del bucle a 120 por segundo).
$engineArgs = @('--headless', '--max-fps', '120', '--quit-after', "$($TimeoutSec * 120)")
$deadline = (Get-Date).AddSeconds($TimeoutSec)

$handles = @()
$expected = @()
$results = @()
$dumps = @()
$roles = @()
$victim = if ($spec.Kill) { [string]$spec.Kill } else { '' }
$killedIndex = -1
$killedAlive = $false
try {
    $hostOut = (Join-Path $netDir "$label.host.json") -replace '\\', '/'
    $dumps += $hostOut
    $hostArgs = $engineArgs + @('--', "--scenario=$Scenario", '--host', "--port=$port", '--bind=127.0.0.1',
        "--expect-peers=$($spec.Clients)", "--ready-file=$ready", "--shared-file=$shared", "--out=$hostOut",
        "--net-sim-seed=$SimSeed") + $spec.HostArgs
    if ($victim -eq 'host') { $hostArgs += '--wait-kill' }
    $handles += Start-Godot -Name "$label.host" -GodotArgs $hostArgs
    $expected += $spec.HostExit
    $roles += 'host'

    # Los clientes solo se lanzan cuando el host ya escucha.
    $waited = 0
    while ($waited -lt 150 -and -not (Test-Path -LiteralPath $ready)) { Start-Sleep -Milliseconds 100; $waited++ }
    if (Test-Path -LiteralPath $ready) {
        for ($i = 1; $i -le $spec.Clients; $i++) {
            $clientOut = (Join-Path $netDir "$label.client$i.json") -replace '\\', '/'
            $dumps += $clientOut
            $clientArgs = $engineArgs + @('--', "--scenario=$Scenario", '--join=127.0.0.1', "--port=$port",
                "--shared-file=$shared", "--out=$clientOut", "--net-sim-seed=$SimSeed") + $spec.ClientArgs
            if ($spec.ContainsKey("ClientArgs$i")) { $clientArgs += $spec["ClientArgs$i"] }
            if ($victim -eq "client$i") { $clientArgs += '--wait-kill' }
            $handles += Start-Godot -Name "$label.client$i" -GodotArgs $clientArgs
            $expected += $spec.ClientExit
            $roles += "client$i"
        }
        if ($victim) {
            # Caida brusca: sin despedida, como un cuelgue o un cable desenchufado. Solo por PID.
            $victimIndex = [array]::IndexOf($roles, $victim)
            if ($victimIndex -lt 0) {
                Write-Output "FAIL: el caso pide matar a '$victim' y no existe"
            } else {
                Start-Sleep -Seconds $spec.KillAfterSec
                $killedAlive = Stop-Godot -Handle $handles[$victimIndex]
                $killedIndex = $victimIndex
                Write-Output ("  matado a proposito a los {0} s: {1} (seguia vivo: {2})" -f $spec.KillAfterSec, $handles[$victimIndex].Name, $killedAlive)
            }
        }
    } else {
        Write-Output 'FAIL: el host no llego a escuchar en 15 s'
    }
} finally {
    for ($i = 0; $i -lt $handles.Count; $i++) {
        if ($i -eq $killedIndex) {
            $results += Complete-KilledGodot -Handle $handles[$i] -WasAlive $killedAlive
            continue
        }
        # Un proceso que debe salir con error termina con "HARNESS_DONE fail"; los demas, con "ok".
        $sentinel = if ($expected[$i] -eq 0) { 'HARNESS_DONE ok' } else { 'HARNESS_DONE fail' }
        $results += Complete-Godot -Handle $handles[$i] -Deadline $deadline -Sentinel $sentinel -ExpectedExit $expected[$i]
    }
}
# Si habia que matar a alguien y no se llego a hacer, el caso no ha probado nada.
if ($victim -and $killedIndex -lt 0) { Write-Output "FAIL: no se llego a matar a '$victim'" }
# Los volcados de quienes terminan por su cuenta (el proceso matado no deja ninguno).
$liveDumps = @()
for ($i = 0; $i -lt $dumps.Count; $i++) { if ($i -ne $killedIndex) { $liveDumps += $dumps[$i] } }

$failed = 0
if ($results.Count -ne ($spec.Clients + 1)) { $failed++ }
if ($victim -and $killedIndex -lt 0) { $failed++ }
foreach ($r in $results) {
    Write-GodotResult -Result $r
    if (Test-Path -LiteralPath $r.LogPath) {
        Select-String -LiteralPath $r.LogPath -Pattern '^(SCENARIO_RESULT|HARNESS_DONE)' | ForEach-Object { Write-Output "  $($_.Line)" }
    }
    if (-not $r.Ok) { $failed++ }
}
# Medidas sueltas de cada proceso que termino, para leerlas sin abrir el volcado.
if ($spec.Show) {
    foreach ($dump in $liveDumps) {
        if (-not (Test-Path -LiteralPath $dump)) { continue }
        $shown = (Get-Content -LiteralPath $dump -Raw | ConvertFrom-Json).metrics
        $parts = @()
        foreach ($metric in $spec.Show) {
            if (-not $shown.PSObject.Properties[$metric]) { continue }
            $shownValue = $shown.$metric
            # Una medida con varias (un objeto) se imprime entera; una lista, separada por comas.
            $shownItems = @($shownValue)
            $isObjectList = ($shownItems.Count -gt 0) -and ($shownItems[0] -is [System.Management.Automation.PSCustomObject])
            if ($isObjectList -and -not ($shownValue -is [System.Management.Automation.PSCustomObject])) {
                # Una lista de medidas con varias: una por linea, entre corchetes.
                $parts += ("{0} = [{1}]" -f $metric, (($shownItems | ForEach-Object { $_ | ConvertTo-Json -Compress }) -join ' '))
            } elseif ($shownValue -is [System.Management.Automation.PSCustomObject]) {
                $parts += ("{0} = {1}" -f $metric, ($shownValue | ConvertTo-Json -Compress))
            } else {
                $parts += ("{0} = {1}" -f $metric, (@($shownValue) -join ','))
            }
        }
        if ($parts.Count -gt 0) { Write-Output ("  {0}: {1}" -f [System.IO.Path]::GetFileName($dump), ($parts -join ' | ')) }
    }
}
# Lo que decide el host debe verse igual en todos los procesos (en los que quedan, si se mato a uno).
if ($spec.Compare -and $failed -eq 0) {
    $metricSets = @()
    for ($i = 0; $i -lt $dumps.Count; $i++) {
        if ($i -eq $killedIndex) { continue }
        if ($spec.CompareSkip -and ($spec.CompareSkip -contains $roles[$i])) { continue }
        $metricSets += (Get-Content -LiteralPath $dumps[$i] -Raw | ConvertFrom-Json).metrics
    }
    foreach ($metric in $spec.Compare) {
        $values = @($metricSets | ForEach-Object { [string]$_.$metric })
        $distinct = @($values | Select-Object -Unique)
        if ($distinct.Count -eq 1 -and $distinct[0] -ne '') {
            Write-Output "  igual en $($values.Count) procesos: $metric = $($distinct[0])"
        } else {
            Write-Output "FAIL: $metric difiere entre procesos: $($values -join ' | ')"
            $failed++
        }
    }
}
# Cada ronda debe haber empezado a la vez en todos los procesos: la hora de la maquina a la que cada
# uno paso a jugar, frente a la hora a la que el host dijo que empezaba.
if ($spec.StartSync -and $failed -eq 0) {
    $hostMetrics = (Get-Content -LiteralPath $dumps[0] -Raw | ConvertFrom-Json).metrics
    $wanted = @($hostMetrics.start_unix_ms)
    if ($wanted.Count -eq 0) { Write-Output 'FAIL: el host no anoto la hora de inicio de ninguna ronda'; $failed++ }
    $checked = 0
    for ($i = 0; $i -lt $dumps.Count; $i++) {
        if ($i -eq $killedIndex) { continue }
        $own = (Get-Content -LiteralPath $dumps[$i] -Raw | ConvertFrom-Json).metrics
        if (-not $own.PSObject.Properties['playing_unix_ms']) { continue }
        $times = @($own.playing_unix_ms)
        if ($times.Count -eq 0) { continue }
        if ($times.Count -ne $wanted.Count) {
            Write-Output ("FAIL: {0} jugo {1} rondas y el host anuncio {2}" -f $roles[$i], $times.Count, $wanted.Count)
            $failed++
            continue
        }
        $diffs = @()
        for ($n = 0; $n -lt $times.Count; $n++) { $diffs += [int]([long]$times[$n] - [long]$wanted[$n]) }
        $worst = ($diffs | ForEach-Object { [Math]::Abs($_) } | Measure-Object -Maximum).Maximum
        $checked++
        if ($worst -le $spec.StartSync) {
            Write-Output ("  inicio de ronda en {0}: {1} ms respecto a la hora fijada (max {2})" -f $roles[$i], ($diffs -join ', '), $spec.StartSync)
        } else {
            Write-Output ("FAIL: {0} empezo a {1} ms de la hora fijada (max {2})" -f $roles[$i], ($diffs -join ', '), $spec.StartSync)
            $failed++
        }
    }
    if ($checked -lt 2) { Write-Output 'FAIL: menos de 2 procesos anotaron el inicio de ronda'; $failed++ }
}
# De que un proceso propone un golpe a que el proceso de la victima la lanza: hora de la maquina de
# cada cosa, cada una anotada por el proceso que la hizo.
if ($spec.HitLatency -and $failed -eq 0) {
    $proposed = @{}
    $launched = @{}
    for ($i = 0; $i -lt $dumps.Count; $i++) {
        if ($i -eq $killedIndex) { continue }
        $own = (Get-Content -LiteralPath $dumps[$i] -Raw | ConvertFrom-Json).metrics
        if ($own.PSObject.Properties['proposal_unix_ms']) {
            foreach ($entry in @($own.proposal_unix_ms.PSObject.Properties)) { $proposed[$entry.Name] = [long]$entry.Value }
        }
        if ($own.PSObject.Properties['applied_unix_ms']) {
            foreach ($entry in @($own.applied_unix_ms.PSObject.Properties)) { $launched[$entry.Name] = [long]$entry.Value }
        }
    }
    $hitDelays = @()
    foreach ($hitKey in @($launched.Keys | Sort-Object)) {
        if (-not $proposed.ContainsKey($hitKey)) {
            Write-Output "FAIL: se lanzo a la victima por el golpe $hitKey y nadie anoto haberlo propuesto"
            $failed++
            continue
        }
        $hitDelays += [int]($launched[$hitKey] - $proposed[$hitKey])
    }
    $minDelay = if ($spec.HitLatencyMin) { $spec.HitLatencyMin } else { 0 }
    if ($hitDelays.Count -eq 0) {
        Write-Output 'FAIL: ningun proceso anoto un lanzamiento'
        $failed++
    } else {
        $worstDelay = ($hitDelays | Measure-Object -Maximum).Maximum
        $bestDelay = ($hitDelays | Measure-Object -Minimum).Minimum
        if ($worstDelay -le $spec.HitLatency -and $bestDelay -ge $minDelay) {
            Write-Output ("  de la propuesta al lanzamiento: {0} ms (entre {1} y {2})" -f ($hitDelays -join ', '), $minDelay, $spec.HitLatency)
        } else {
            Write-Output ("FAIL: de la propuesta al lanzamiento pasan {0} ms (debe estar entre {1} y {2})" -f ($hitDelays -join ', '), $minDelay, $spec.HitLatency)
            $failed++
        }
    }
}
# Humo de ataque: el host anota la hora de la maquina de cada bocanada de su stickman (puff_unix_ms) y
# cada cliente la de cada bocanada del titere (puppet_puff_unix_ms) con el retraso de interpolacion
# que llevaba (puppet_delay_ms). Las mismas, y la del titere no mas tarde que ese retraso + PuffLatency.
if ($spec.PuffLatency -and $failed -eq 0) {
    $hostPuffs = @((Get-Content -LiteralPath $dumps[0] -Raw | ConvertFrom-Json).metrics.puff_unix_ms)
    if ($hostPuffs.Count -eq 0) { Write-Output 'FAIL: el host no anoto ninguna bocanada de humo'; $failed++ }
    for ($i = 1; $i -lt $dumps.Count; $i++) {
        if ($i -eq $killedIndex) { continue }
        $own = (Get-Content -LiteralPath $dumps[$i] -Raw | ConvertFrom-Json).metrics
        $seen = @($own.puppet_puff_unix_ms)
        $delays = @($own.puppet_delay_ms)
        if ($seen.Count -ne $hostPuffs.Count -or $delays.Count -ne $seen.Count) {
            Write-Output ("FAIL: {0} vio {1} bocanadas en el titere y el host echo {2}" -f $roles[$i], $seen.Count, $hostPuffs.Count)
            $failed++
            continue
        }
        $lates = @()
        $over = 0
        for ($n = 0; $n -lt $seen.Count; $n++) {
            $late = [int]([long]$seen[$n] - [long]$hostPuffs[$n])
            $lates += $late
            if ($late -lt -20 -or $late -gt ([int]$delays[$n] + $spec.PuffLatency)) { $over++ }
        }
        if ($over -eq 0) {
            Write-Output ("  humo del titere en {0}: {1} ms despues del original (retraso de interpolacion {2} ms; max retraso + {3})" -f `
                    $roles[$i], ($lates -join ', '), ($delays -join ', '), $spec.PuffLatency)
        } else {
            Write-Output ("FAIL: humo del titere en {0}: {1} ms despues del original, {2} fuera de plazo (retraso de interpolacion {3} ms; max retraso + {4})" -f `
                    $roles[$i], ($lates -join ', '), $over, ($delays -join ', '), $spec.PuffLatency)
            $failed++
        }
    }
}
# Cada titere debe haber estado donde estaba el stickman real de otro proceso.
if ($spec.Traces -and $failed -eq 0) {
    $tracePaths = @($dumps | ForEach-Object { $_ -replace '\.json$', '.trace.json' })
    $limits = $spec.Traces
    $relayedDelay = if ($limits.ContainsKey('MaxDelayRelayed')) { $limits.MaxDelayRelayed } else { $limits.MaxDelay }
    $traceResult = Compare-Traces -Paths $tracePaths -MaxMean $limits.MaxMean -MaxP95 $limits.MaxP95 `
        -MaxDelay $limits.MaxDelay -MaxDelayRelayed $relayedDelay -MinSamples $limits.MinSamples
    $traceResult.Lines | ForEach-Object { Write-Output $_ }
    $failed += $traceResult.Failed
}
# No debe quedar vivo ninguno de los procesos lanzados.
$alive = @($handles | Where-Object { -not $_.Process.HasExited })
if ($alive.Count -gt 0) { Write-Output "FAIL: quedan $($alive.Count) procesos vivos"; $failed++ }

if ($failed -eq 0) { Write-Output "NET OK $key"; exit 0 }
Write-Output "NET FAIL $key"
exit 1
