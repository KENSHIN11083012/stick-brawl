# Anexo C. Pruebas unitarias seleccionadas (PU)

La @tab:pu recoge las 112 pruebas unitarias que se citan en el documento, con el requisito o la regla que verifica
cada una. Son una selección de las 2067 funciones `test_` de los 156 archivos de `tests/unit/` (GUT 9.7.1); todas
corren juntas en cada ejecución de `tools\run_tests.ps1` (6.2). La línea es la de la `func` en el archivo, en la
versión 2.0.0 (las de PU-01 a PU-108 se comprobaron: no cambiaron con la fase 10).

Tabla: Pruebas unitarias seleccionadas y lo que verifican {#tab:pu}

| ID | Archivo::función (línea) | Qué verifica | RF / RN / RNF | Resultado en v1.0.0 |
|---|---|---|---|---|
| PU-01 | `test_arena_lobby.gd::test_any_game_key_joins_its_half_of_the_keyboard` (:108) | En la sala, cualquier tecla de juego une al jugador de su mitad del teclado | RF-01 | Pasa |
| PU-02 | `test_arena_lobby.gd::test_leaving_needs_the_button_held` (:178) | Salir de la sala exige mantener el botón | RF-01 | Pasa |
| PU-03 | `test_player_registry.gd::test_fifth_player_is_rejected` (:38) | El quinto jugador se rechaza | RF-01, RN-09 | Pasa |
| PU-04 | `test_player_registry.gd::test_colors_are_unique_starting_at_the_preferred_one` (:53) | Los colores son únicos, empezando por el preferido | RF-03, RN-10 | Pasa |
| PU-05 | `test_level_select.gd::test_random_never_repeats_the_previous_level` (:52) | El modo aleatorio nunca repite el nivel anterior | RF-03, RF-32 | Pasa |
| PU-06 | `test_round_flow.gd::test_start_needs_two_players` (:73) | La partida necesita 2 jugadores para empezar | RF-04, RN-09 | Pasa |
| PU-07 | `test_match_state.gd::test_countdown_becomes_playing_when_the_clock_reaches_the_start` (:83) | `COUNTDOWN` pasa a `PLAYING` cuando el reloj llega a la hora de inicio | RF-04 | Pasa |
| PU-08 | `test_match_menu.gd::test_entries_for_the_host_and_for_a_client` (:97) | `MatchMenu` muestra `Seguir`, `Reiniciar ronda`, `Opciones` y `Salir al lobby` en partida local o al anfitrión, y `Seguir`, `Opciones` y `Salir de la partida` al cliente | RF-05, RF-07 | Pasa |
| PU-09 | `test_round_flow.gd::test_last_round_ends_the_match` (:183) | La última ronda lleva a `MATCH_END` | RF-08 | Pasa |
| PU-10 | `test_hud.gd::test_results_say_draw_when_the_rules_gave_no_winner` (:323) | Sin ganador, los resultados dicen `EMPATE` | RF-08, RN-07 | Pasa |
| PU-11 | `test_options.gd::test_changes_apply_at_once_and_are_saved_on_leaving` (:111) | Los cambios de Opciones se aplican al momento y se guardan al salir | RF-09, RF-43 | Pasa |
| PU-12 | `test_controls_screen.gd::test_button_cells_name_exactly_the_keys_the_providers_read` (:102) | Cada celda de `CONTROLES` nombra la tecla que lee el proveedor | RF-10 | Pasa |
| PU-13 | `test_cmd_args.gd::test_parses_key_value_and_flags` (:4) | `CmdArgs` lee `clave=valor` y banderas | RF-12 | Pasa |
| PU-14 | `test_knockback.gd::test_formula_matches_the_plan_table` (:16) | La fórmula de knockback da la tabla del plan (tolerancia 0,05) | RF-13, RN-03 | Pasa |
| PU-15 | `test_knockback.gd::test_low_knockback_is_only_a_flinch` (:166) | Un knockback bajo solo sacude, no lanza | RF-13, RN-03 | Pasa |
| PU-16 | `test_combat_authority.gd::test_five_jabs_add_up_to_exactly_25` (:104) | Cinco jabs suman exactamente 25,0 % | RF-13, RN-02 | Pasa |
| PU-17 | `test_match_rules.gd::test_defaults_are_the_ones_of_the_plan` (:7) | 3 vidas, 300 s, reaparición 1500 ms, invencible 2000 ms, respaldos 1000 y 3000 ms | RF-14, RN-01, RN-05, RN-07 | Pasa |
| PU-18 | `test_match_rules.gd::test_a_ko_takes_exactly_one_stock_and_never_goes_below_zero` (:16) | Un KO quita una vida y nunca baja de 0 | RF-14, RN-01 | Pasa |
| PU-19 | `test_match_rules.gd::test_ko_credit_goes_to_a_recent_attacker_only` (:155) | El KO se acredita al último atacante reciente, nunca a sí mismo | RF-14, RN-08 | Pasa |
| PU-20 | `test_match_referee.gd::test_valid_report_takes_one_stock_and_despawns` (:102) | Un aviso de KO válido quita una vida y hace desaparecer al jugador | RF-14, RN-04 | Pasa |
| PU-21 | `test_match_referee.gd::test_respawn_after_the_delay_far_from_the_others_and_invincible` (:163) | Reaparece a los 1,5 s, lejos de los demás e invencible | RF-14, RN-05 | Pasa |
| PU-22 | `test_combat_authority.gd::test_invincible_victim_is_not_hit` (:279) | Un jugador invencible no recibe golpes | RF-14, RN-05 | Pasa |
| PU-23 | `test_match_referee.gd::test_player_without_stocks_does_not_respawn` (:193) | Sin vidas no reaparece | RF-14, RN-01 | Pasa |
| PU-24 | `test_match_rules.gd::test_last_standing_wins_only_if_the_round_started_with_several` (:44) | El último en pie gana solo si la ronda empezó con varios | RF-15, RN-06 | Pasa |
| PU-25 | `test_match_referee.gd::test_last_one_standing_wins_after_a_short_pause` (:283) | El último en pie gana tras una pausa corta | RF-15, RN-06 | Pasa |
| PU-26 | `test_match_rules.gd::test_time_out_same_stocks_lower_percent_wins` (:63) | Tiempo agotado con las mismas vidas: gana el de menos % | RF-15, RN-07 | Pasa |
| PU-27 | `test_match_rules.gd::test_time_out_same_stocks_and_percent_is_a_draw` (:71) | Mismas vidas y mismo %: empate | RF-15, RN-07 | Pasa |
| PU-28 | `test_hud.gd::test_panel_follows_percent_stocks_and_name_at_once` (:200) | El panel del HUD sigue al momento el %, las vidas y el nombre | RF-16 | Pasa |
| PU-29 | `test_jump.gd::test_coyote_allows_a_ground_jump_shortly_after_leaving_a_ledge` (:26) | Margen de coyote tras dejar un borde | RF-17 | Pasa |
| PU-30 | `test_jump.gd::test_down_plus_jump_drops_through_a_oneway_platform` (:72) | Abajo + saltar atraviesa una plataforma atravesable | RF-17 | Pasa |
| PU-31 | `test_jump.gd::test_air_jumps_are_limited_per_flight_and_refill_on_landing` (:42) | Saltos aéreos limitados por vuelo y recargados al aterrizar | RF-18 | Pasa |
| PU-32 | `test_attack_controller.gd::test_hold_length_picks_the_attack` (:71) | Un toque da el jab; mantener `charge_ticks` da el golpe fuerte | RF-19 | Pasa |
| PU-33 | `test_combat_authority.gd::test_attack_faster_than_the_cooldown_is_discarded` (:269) | El anfitrión descarta ataques más rápidos que el enfriamiento | RF-19, RNF-14 | Pasa |
| PU-34 | `test_shield_controller.gd::test_shield_numbers_are_the_documented_defaults` (:19) | Escudo: 2, 120, 120 y 60 ticks y 100° | RF-20, RN-14 | Pasa |
| PU-35 | `test_shield.gd::test_a_frontal_hit_on_a_raised_shield_is_parried` (:298) | Un golpe de frente al escudo levantado queda bloqueado | RF-20, RN-14 | Pasa |
| PU-36 | `test_mouse_aim.gd::test_kb1_aims_from_its_player_to_the_cursor` (:169) | KB1 apunta del jugador al cursor | RF-21 | Pasa |
| PU-37 | `test_ability_ledger.gd::test_dash_has_the_plan_numbers` (:249) | Números de la Embestida (distancia, duración, enfriamiento, golpe de 10 %) | RF-22 | Pasa |
| PU-38 | `test_ability_authority.gd::test_second_use_before_the_cooldown_is_denied_and_answered` (:163) | El anfitrión deniega una habilidad antes de su enfriamiento y lo contesta | RF-22 a RF-25, RN-11, RNF-14 | Pasa |
| PU-39 | `test_ability_blink.gd::test_stops_at_the_last_free_position_before_a_wall` (:56) | El Blink para en el último sitio libre antes de una pared | RF-23 | Pasa |
| PU-40 | `test_ability_stomp.gd::test_grounded_or_low_stickman_cannot_start_the_dive` (:263) | En el suelo o demasiado bajo no hay pisotón | RF-24 | Pasa |
| PU-41 | `test_ability_shockwave.gd::test_shockwave_has_its_numbers` (:108) | Números de la Onda de choque | RF-25 | Pasa |
| PU-42 | `test_stickman_config.gd::test_built_stickman_has_eleven_bodies_and_ten_joints` (:68) | El stickman construido tiene 11 cuerpos y 10 articulaciones | RF-26 | Pasa |
| PU-43 | `test_weapon_spawner.gd::test_first_weapon_at_8_s_and_then_every_8_to_12_s` (:9) | Primera arma a los 8 s y luego cada 8-12 s | RF-27, RN-12 | Pasa |
| PU-44 | `test_weapon_holding.gd::test_two_requests_for_the_same_weapon_give_it_to_the_first` (:235) | Dos piden la misma arma: se la queda el primero | RF-27, RN-12 | Pasa |
| PU-45 | `test_weapon_holding.gd::test_throw_puts_the_weapon_back_in_the_world_flying_where_it_is_aimed` (:284) | El arma lanzada vuelve al mundo volando hacia donde se apunta | RF-27 | Pasa |
| PU-46 | `test_weapon_data.gd::test_pistol_has_the_plan_numbers` (:33) | Pistola: 15 balas, 6 %, 0,25 s, semiautomática | RF-28 | Pasa |
| PU-47 | `test_melee_weapons.gd::test_sword_and_spear_have_the_plan_numbers` (:84) | Espada 12 % (lanzada 14 %) y Lanza 8 % con más alcance | RF-29 | Pasa |
| PU-48 | `test_launchers.gd::test_a_grenade_explodes_when_its_fuse_ends` (:132) | La granada explota al acabar la mecha | RF-30 | Pasa |
| PU-49 | `test_weapon_director.gd::test_each_mode_picks_what_was_worked_out_by_hand` (:281) | Cada modo del director elige lo mismo que el ejemplo resuelto a mano | RF-31, RN-13 | Pasa |
| PU-50 | `test_settings.gd::test_weapon_director_mode_is_saved_clamped_and_defaults_to_bayes` (:310) | El modo del director se guarda, se acota y por defecto es Bayes | RF-31, RF-43, RN-13 | Pasa |
| PU-51 | `test_level_catalog.gd::test_every_map_is_well_written_valid_and_passes_the_audit` (:83) | Todos los mapas del catálogo son válidos y pasan la auditoría | RF-32 | Pasa |
| PU-52 | `test_trap_spikes.gd::test_valid_touch_opens_a_hit_without_attacker_for_exactly_thirty_five_percent` (:240) | Un toque válido de los pinchos abre un golpe sin atacante de exactamente 35 % | RF-33 | Pasa |
| PU-53 | `test_trap_lava.gd::test_lava_kills_whoever_touches_it` (:153) | La lava mata a quien la toca | RF-33 | Pasa |
| PU-54 | `test_trap_crates.gd::test_four_jabs_break_a_crate_and_everyone_gets_the_absolute_state` (:230) | Cuatro jabs rompen una caja y todos reciben el estado absoluto | RF-33 | Pasa |
| PU-55 | `test_mech_crusher.gd::test_it_warns_before_closing_and_hurts_only_when_narrow` (:95) | Las paredes avisan antes de cerrar y solo dañan cuando el hueco es estrecho | RF-34 | Pasa |
| PU-56 | `test_mech_ghost.gd::test_it_warns_by_blinking_before_it_goes` (:70) | La plataforma fantasma parpadea antes de irse | RF-34 | Pasa |
| PU-57 | `test_mech_platform.gd::test_a_rider_is_carried_from_where_the_platform_was` (:173) | Quien va encima de una plataforma móvil viaja con ella | RF-34 | Pasa |
| PU-58 | `test_mech_barrels.gd::test_a_lit_barrel_explodes_at_its_hour_and_lights_the_near_one` (:157) | Un barril encendido explota a su hora y enciende al cercano | RF-35 | Pasa |
| PU-59 | `test_bosses.gd::test_the_doorkeeper_warns_then_slams_and_waves_run_along_the_floor` (:37) | El Portero avisa, golpea y sus ondas corren por el suelo | RF-36 | Pasa |
| PU-60 | `test_bosses.gd::test_without_toughness_it_is_stunned_until_it_wakes_up` (:78) | Sin aguante, el guardián queda mareado hasta la hora de despertar | RF-36, RN-15 | Pasa |
| PU-61 | `test_bosses.gd::test_what_takes_toughness_away` (:94) | Qué le quita aguante a un guardián (y qué no) | RF-36, RN-15 | Pasa |
| PU-62 | `test_music_player.gd::test_phase_picks_the_track` (:33) | Cada fase de la partida elige su pista | RF-37 | Pasa |
| PU-63 | `test_sfx_player.gd::test_stickman_signals_become_sounds` (:191) | Las señales del stickman (salto, etc.) se convierten en sonidos | RF-38 | Pasa |
| PU-64 | `test_sfx_events.gd::test_every_trap_hit_has_its_sound_except_the_crusher` (:90) | Cada golpe de trampa tiene su sonido (salvo las paredes) | RF-38 | Pasa |
| PU-65 | `test_mute_scenes.gd::test_skipping_the_intro_closes_it` (:322) | Saltar la intro la cierra | RF-39 | Pasa |
| PU-66 | `test_mute_scenes.gd::test_lore_progress_is_stored` (:333) | `Settings` guarda el progreso del lore | RF-39, RF-42, RF-43 | Pasa |
| PU-67 | `test_crown_ceremony.gd::test_the_winner_raises_the_crown_and_puts_it_on` (:23) | En la ceremonia el ganador levanta la corona y se la pone | RF-40 | Pasa |
| PU-68 | `test_match_referee.gd::test_match_winner_gets_the_crown_and_wears_it` (:390) | El ganador de la partida recibe la corona y la lleva | RF-40, RN-19 | Pasa |
| PU-69 | `test_theme_story.gd::test_the_backdrop_shows_the_theme_of_the_level` (:24) | El fondo muestra el dibujo del tema del nivel | RF-41 | Pasa |
| PU-70 | `test_lore_ending.gd::test_the_tenth_win_unlocks_the_ending_when_back_in_the_lobby` (:51) | La décima victoria desbloquea el final al volver a la sala | RF-42, RN-18 | Pasa |
| PU-71 | `test_settings.gd::test_save_and_load_round_trip_for_every_setting` (:65) | Todos los ajustes se guardan y se leen igual | RF-43 | Pasa |
| PU-72 | `test_settings.gd::test_binary_garbage_gives_defaults` (:103) | Un archivo con basura binaria da los valores por defecto | RF-43, RNF-16 | Pasa |
| PU-73 | `test_lan_discovery.gd::test_searcher_finds_an_announced_lobby` (:226) | El buscador encuentra una partida anunciada en la red local | RF-44 | Pasa |
| PU-74 | `test_arena_rooms.gd::test_join_overlay_validates_address_and_port` (:181) | `JoinOverlay` valida la dirección y el puerto | RF-44 | Pasa |
| PU-75 | `test_eos_room.gd::test_codes_use_only_the_unambiguous_alphabet` (:13) | Los códigos de sala usan solo letras y números que no se confunden | RF-45 | Pasa |
| PU-76 | `test_eos_room.gd::test_net_manager_goes_back_to_enet_when_eos_cannot_start` (:69) | Si EOS no arranca, `NetManager` vuelve a ENet | RF-45 | Pasa |
| PU-77 | `test_silence_watch.gd::test_a_silent_peer_times_out_at_the_limit` (:35) | Un peer callado se da por caído al llegar al límite | RF-46, RNF-11 | Pasa |
| PU-78 | `test_connection_marks.gd::test_only_players_at_or_over_the_limit_are_marked` (:57) | Solo se marcan "sin señal" los jugadores que pasan el límite | RF-46 | Pasa |
| PU-79 | `test_lan_discovery.gd::test_only_open_lobbies_of_this_version_are_joinable` (:161) | Solo se ofrecen partidas abiertas de la misma versión | RF-46, RNF-13 | Pasa |
| PU-80 | `test_input_map_actions.gd::test_every_keyboard_action_is_declared_in_project_settings` (:32) | Las 18 acciones `kb1_*` y `kb2_*` existen en el Input Map | RF-47 | Pasa |
| PU-81 | `test_input_map_actions.gd::test_the_two_layouts_never_share_a_key` (:103) | KB1 y KB2 no comparten ninguna tecla | RF-47 | Pasa |
| PU-82 | `test_input_devices.gd::test_both_keyboards_move_at_the_same_time_without_mixing` (:159) | Los dos teclados mueven a la vez sin mezclarse | RF-47 | Pasa |
| PU-83 | `test_pad_calibration.gd::test_compensated_output_is_zero_at_rest` (:84) | Tras compensar el desvío, el stick en reposo da 0 | RF-47 | Pasa |
| PU-84 | `test_analysis_panel.gd::test_the_key_goes_through_the_pages_and_then_closes` (:261) | F2 recorre las páginas y después cierra el panel | RF-48 | Pasa |
| PU-85 | `test_slow_motion.gd::test_only_the_ko_that_decides_the_match_counts` (:96) | Solo el KO que decide la partida activa la cámara lenta | RF-50 | Pasa |
| PU-86 | `test_camera_framing.gd::test_four_players_at_the_corners_fit_with_margin` (:59) | Cuatro jugadores en las esquinas caben en cámara con margen | RF-50 | Pasa |
| PU-87 | `test_hit_feel.gd::test_a_heavy_hit_holds_both_views_flashes_and_shakes` (:185) | Un golpe fuerte congela a los dos, destella y sacude | RF-50 | Pasa |
| PU-88 | `test_fx_backdrop.gd::test_every_player_color_stands_out_on_every_backdrop_color` (:136) | Cada color de jugador contrasta con cada fondo | RNF-05 | Pasa |
| PU-89 | `test_scripts_compile.gd::test_all_source_scripts_compile` (:8) | Todos los `.gd` de `src/` compilan con los avisos como error | RNF-08 | Pasa |
| PU-90 | `test_decision_tracker.gd::test_results_line_shows_the_odds_before_the_last_ko` (:173) | La línea de resultados da la probabilidad de victoria antes del último KO (vacía si no hubo KO) | RF-48 | Pasa |
| PU-91 | `test_device_join.gd::test_pad_disconnect_frees_only_its_slot` (:249) | Al desconectar un mando solo se da de baja su jugador | RF-47 | Pasa |
| PU-92 | `test_fx_look.gd::test_overlay_ignores_mouse_and_focus_and_shows_banners` (:49) | El texto de `CountdownOverlay` muestra `¡YA!` al empezar y `FIN DE RONDA` en `ROUND_END`, sin tomar ratón ni foco | RF-04, RF-15 | Pasa |
| PU-93 | `test_pause_clock.gd::test_frozen_clock_does_not_advance` (:17) | Con la hora de la partida congelada (pausa), la hora no avanza | RF-06 | Pasa |
| PU-94 | `test_pause_clock.gd::test_no_pause_with_a_network_session` (:62) | Con una sesión de red (anfitrión o cliente) la hora no se congela: en red no hay pausa | RF-06, RN-17 | Pasa |
| PU-95 | `test_match_menu.gd::test_restarting_asks_once_and_tells` (:253) | `Reiniciar ronda` pide confirmar una vez (el foco en "No, seguir jugando"), avisa con `restart_confirmed` y cierra el menú | RF-07 | Pasa |
| PU-96 | `test_credits_screen.gd::test_names_the_team_and_every_third_party_piece_with_its_license` (:15) | La pantalla de créditos nombra a los tres integrantes y cada dependencia con su licencia | RF-11 | Pasa |
| PU-97 | `test_hit_detection.gd::test_stickman_has_a_hurtbox_on_every_segment` (:28) | El stickman tiene un `Hurtbox` en cada uno de sus 11 segmentos | RF-51 | Pasa |
| PU-98 | `test_hit_detection.gd::test_low_capsule_only_with_an_almost_horizontal_attack` (:97) | La cápsula baja del `Hitbox` (`LowShape`) solo se usa con un golpe casi horizontal | RF-51 | Pasa |
| PU-99 | `test_empty_gun_marker.gd::test_throw_hint_follows_the_device_of_each_player` (:28) | El aviso `SIN BALAS` nombra la tecla o el botón de lanzar del dispositivo de cada jugador | RF-52 | Pasa |
| PU-100 | `test_punch_body.gd::test_the_jab_tumbles_the_body` (:38) | El jab tumba el cuerpo hacia el golpe | RF-53 | Pasa |
| PU-101 | `test_run_body.gd::test_the_running_pose_leans_strides_and_swings_the_arms` (:119) | Corriendo, el cuerpo se inclina, da zancadas largas y abre los brazos | RF-53 | Pasa |
| PU-102 | `test_strike_trail.gd::test_only_an_active_strike_draws` (:16) | La media luna del golpe solo se dibuja mientras el golpe está activo | RF-54 | Pasa |
| PU-103 | `test_trap_lethal.gd::test_lava_lasers_and_crushers_kill_and_the_rest_do_not` (:24) | La lava, los láseres y las paredes que aplastan matan; las demás trampas castigan | RF-33, RF-34 | Pasa |
| PU-104 | `test_trap_lethal.gd::test_spikes_saw_and_pendulum_kill_from_eighty_percent_but_not_below_thirty` (:36) | Pinchos, sierra y bola de pinchos hacen 30 % o más; al 80 % lanzan como el golpe fuerte al 120 %, que saca del nivel, y al 30 % lanzan menos | RF-33, RF-34 | Pasa |
| PU-105 | `test_boss_stages.gd::test_three_stages_by_the_round_clock` (:77) | Los guardianes pasan por tres fases según la hora de la ronda (40 s y la primera vuelta desde 80 s) | RF-55, RF-36, RN-21 | Pasa |
| PU-106 | `test_boss_attacks.gd::test_only_the_new_attack_in_stage_three_kills` (:116) | Solo el ataque nuevo en la fase 3 mata; en la fase 2, o el de siempre, no | RF-55, RN-21 | Pasa |
| PU-107 | `test_crouch.gd::test_down_while_standing_still_crouches` (:31) | Con abajo, de pie y quieto, el jugador se agacha y no se mueve | RF-56 | Pasa |
| PU-108 | `test_chained_matches.gd::test_main_chains_when_playing_but_not_under_a_scenario` (:25) | `Main` enciende el encadenado de partidas al jugar y `Salir al lobby` pide volver a la sala | RF-57, RN-22 | Pasa |
| PU-109 | `test_theme_art.gd::test_each_scenery_is_dark_enough_to_see_every_player` (:95) | Ningún color del paisaje de cada tema pasa de la luminancia máxima ni baja del contraste mínimo con un jugador (versión 2.0.0) | RF-58, RNF-05 | Pasa |
| PU-110 | `test_fx_look.gd::test_fonts_ship_with_the_game` (:163) | Anton y Barlow van con el juego, con sus licencias, y no se piden al sistema (versión 2.0.0) | RF-59 | Pasa |
| PU-111 | `test_brand_art.gd::test_logo_replaces_the_title_text` (:35) | El menú y la introducción muestran el logo dibujado en lugar del rótulo de texto (versión 2.0.0) | RF-60, RF-39 | Pasa |
| PU-112 | `test_input_prompts.gd::test_table_cells_use_the_icons_of_their_keys` (:71) | Cada celda de la pantalla de controles usa los iconos de las teclas que nombra su texto (versión 2.0.0) | RF-61, RF-10 | Pasa |

Nota. "Pasa" = la prueba pasó en el gate completo de la versión 1.0.0 y en la ejecución de las pruebas GUT sobre la
versión 2.0.0 (`docs/pruebas/reporte_gut_v2.0.0.xml`, 6.2). PU-93 a PU-108 son de las sub-fases P1 a P10 del parcial
anterior y PU-109 a PU-112, de la fase 10.

# Anexo D. Casos de prueba funcionales (CP)

La @tab:cp-resumen recoge los 67 casos de prueba funcionales (los 63 de la versión 1.0.0 y CP-70 a CP-73, de la fase
10). Ninguno se ejecutó a mano: cada uno está cubierto por
pruebas automáticas que corren en el gate. Los escenarios se nombran como en las listas de `tools/gate.ps1`; su guion
está en `src/debug/scenarios/sc_<nombre>.gd`. M1 es un proceso sin ventana con `tools\run_scene.ps1` y M2, dos o tres
procesos en 127.0.0.1 con `tools\run_net_pair.ps1`. Las pruebas GUT están en `tests/unit/`. El formato completo de la
Tabla 26 de la guía está en 6.3 para tres casos de ejemplo.

Tabla: Casos de prueba funcionales {#tab:cp-resumen}

| ID | Nombre | RF / RNF / HU | Tipo y técnica | Prueba automática que lo cubre | Resultado en v1.0.0 |
|---|---|---|---|---|---|
| CP-01 | Unirse a la sala y salir | RF-01 / HU-01 | Funcional, regresión | Escenario `arena_lobby` (M1, semillas 1-3 y 101-105) | Pasa |
| CP-02 | Menú de la sala, opciones y controles solo con mando | RF-02, RF-09, RF-10, RNF-06 / HU-02 | Funcional | Escenario `ui_cycle` (M1, semillas 1 y 101-103) | Pasa |
| CP-03 | Elegir el nivel y jugar en él | RF-03 / HU-03 | Funcional, partición de equivalencia (aleatorio, en orden, fijo) | Escenarios `level_select` (M1, semillas 1 y 2; M2 `basic`) y `maps_smoke` (M2 `rotation`) | Pasa |
| CP-04 | Empezar la partida eliminando a un amigo | RF-04 / HU-04 | Funcional | Escenario `arena_lobby` (M1; paso "eliminar a un amigo para empezar") | Pasa |
| CP-05 | Fases de partida y carga sincronizada | RF-04, RNF-03 / HU-04 | Funcional en red, valores límite (tope de carga) | Escenario `match_flow` (M1; M2 `basic`, `late_join`, `load_timeout`) | Pasa |
| CP-06 | Menú de la partida de principio a fin | RF-05 / HU-05 | Funcional | Escenario `match_menu` (M1, semillas 1-3; M2 `basic`) | Pasa |
| CP-07 | Pausar la partida local | RF-06 / HU-06 | Funcional, partición de equivalencia (local frente a red), valores límite | Escenarios `pause_local` (M1, semilla 1) y `match_menu` (M1; M2 `basic`: en red no hay pausa); `test_pause_clock.gd` (5 pruebas) | Pasa |
| CP-08 | Reiniciar la ronda | RF-07 / HU-07 | Funcional | Escenario `pause_local` (M1, paso 3: todos a 0 % y con las vidas completas); `test_match_menu.gd::test_restarting_asks_once_and_tells` | Pasa |
| CP-09 | Resultados, corona y vuelta a la sala | RF-08, RF-15, RF-40 / HU-08 | Funcional, regresión | Escenarios `hud_crown` (M1, semillas 1-3) y `ui_cycle` (3 ciclos sala > partida > resultados > sala) | Pasa |
| CP-10 | Cambiar todos los ajustes y guardarlos | RF-09, RF-43 / HU-09 | Funcional | Escenario `options` (M1, semillas 1-3: cambiar y guardar, otro proceso los lee, la pantalla cabe) | Pasa |
| CP-11 | Pantalla de controles | RF-10 / HU-10 | Funcional | Escenario `controls_shot` (M1, semillas 1 y 2) | Pasa |
| CP-12 | Abrir la pantalla de créditos | RF-11 / HU-11 | Funcional | Escenario `credits` (M1, semillas 1 y 2: con teclado y con mando, todo el contenido y que todo quepa); `test_credits_screen.gd` (5 pruebas) | Pasa |
| CP-13 | Arranque por argumentos y menú clásico | RF-12 / HU-50 | Funcional | Escenarios `boot_local` (M1, semillas 1 y 2) y `lobby_flow` (M1; M2 `m3`) | Pasa |
| CP-14 | Tabla de knockback por % | RF-13 / HU-12 | Funcional, valores límite (flinch) | Escenario `knockback_sweep` (M1, semillas 1-3) | Pasa |
| CP-15 | Golpe validado por el anfitrión | RF-13, RNF-14 / HU-12 | Funcional en red | Escenario `hit_pipeline` (M1, semillas 1-4; M2 `client_attacks`, `host_attacks`, `m3`, `mute`, `lag`, `forge_late`, `place_late`) | Pasa |
| CP-16 | Zonas de muerte, vidas, reaparición y fin de partida | RF-14, RF-15 / HU-13, HU-14 | Funcional, regresión | Escenario `ko_stocks` (M1, semillas 1 y 2; M2 `client_victim`, `host_victim`, `m3`, `lag`, `lag_split`) | Pasa |
| CP-17 | HUD con 2, 3 y 4 jugadores | RF-16 / HU-15 | Funcional | Escenario `hud_crown` (M1, semillas 1-3; M2 `host_wins`, `client_wins`, `m3`) | Pasa |
| CP-18 | Correr y frenar | RF-17 / HU-16 | Funcional | Escenario `run` (M1, semillas 1-3) | Pasa |
| CP-19 | Salto, coyote, buffer y salto aéreo | RF-17, RF-18 / HU-16, HU-17 | Funcional | Escenario `jump` (M1, semilla 1) | Pasa |
| CP-20 | Plataformas atravesables | RF-17 / HU-16 | Funcional | Escenarios `oneway` y `oneway_stack` (M1, semillas 1-3) | Pasa |
| CP-21 | Jab y golpe fuerte | RF-19 / HU-18 | Funcional | Escenario `punch` (M1, semillas 1-3) | Pasa |
| CP-22 | Escudo de frente y por la espalda | RF-20 / HU-19 | Funcional, partición (frente / espalda) | Escenario `shield` (M1, semillas 1 y 2; M2 `host_attacks`, `client_attacks`, `lag`, `strong_late`, `stall_late`) | Pasa |
| CP-23 | Apuntado con ratón en 8 direcciones | RF-21 / HU-20 | Funcional | Escenario `aim_punch` (M1, semillas 1-3) | Pasa |
| CP-24 | Embestida y arco de enfriamiento | RF-22, RF-16 / HU-21 | Funcional | Escenario `ability_dash` (M1, semillas 1-4; M2 `user_host`, `user_client`, `lag`, `off`, `user_client_late`, `rival_late`) | Pasa |
| CP-25 | Blink | RF-23 / HU-22 | Funcional | Escenario `ability_blink` (M1, semillas 1-3; M2 `user_host`, `user_client`) | Pasa |
| CP-26 | Pisotón | RF-24 / HU-23 | Funcional | Escenario `ability_stomp` (M1, semillas 1-3; M2 `user_host`, `user_client`) | Pasa |
| CP-27 | Onda de choque | RF-25 / HU-24 | Funcional | Escenario `ability_shockwave` (M1, semillas 1-3; M2 `user_host`, `user_client`) | Pasa |
| CP-28 | Ragdoll estable bajo impactos | RF-26 / HU-25 | Funcional, estrés | Escenarios `engine_probe`, `ragdoll_drop` e `impulse_stress` (M1) | Pasa |
| CP-29 | Armas que caen, se recogen y se lanzan | RF-27 / HU-26 | Funcional | Escenarios `weapon_drops` y `weapon_pickup` (M1; M2) | Pasa |
| CP-30 | Armas de fuego | RF-28 / HU-27 | Funcional | Escenarios `pistol`, `guns` y `guns2` (M1, semillas 1-3; M2) | Pasa |
| CP-31 | Espada y lanza | RF-29 / HU-28 | Funcional, valores límite (alcance a 125 px) | Escenario `melee_weapons` (M1, semillas 1-3; M2) | Pasa |
| CP-32 | Lanzacohetes, lanzagranadas y propulsor | RF-30 / HU-29 | Funcional | Escenarios `rocket`, `grenade` y `thruster` (M1, semillas 1-3; M2) | Pasa |
| CP-33 | Director de armas en sus 8 modos | RF-31 / HU-30 | Funcional, partición por modo | Escenario `director` (M1, semillas 1-8, 12-18 y 101-103; M2 `basic`, `lag`) | Pasa |
| CP-34 | Todos los niveles y el catálogo de mapas | RF-32, RF-35, RNF-03 / HU-31 | Funcional, regresión | Escenarios `levels_all` (M1, semillas 1-3; recorre todos los `LevelLoader.LEVELS`, también el 0) y `maps_smoke` (M1, una semilla por tema: 101, 103, 104, 106, 108, 109 y 110) | Pasa |
| CP-35 | Trampas de los niveles 1 a 5, mortales y que castigan | RF-33 / HU-32, HU-56 | Funcional, partición (mortal / castiga) | Escenarios `trap_spikes`, `trap_lava`, `trap_saw`, `trap_laser` y `trap_crates` (M1, semillas 1 y 2; M2); `test_trap_lethal.gd` | Pasa |
| CP-36 | Mecánicas de mapa | RF-34, RF-35 / HU-33 | Funcional | Escenarios `mech_platform`, `mech_spin`, `mech_belt`, `mech_ghost`, `mech_crusher`, `mech_pillar`, `mech_sweep` y `mech_pendulum` (M1 en el nivel 200, `LevelLoader.LEVEL_MECH`; M2) | Pasa |
| CP-37 | Mecánicas físicas del nivel 201 | RF-35 / HU-34 | Funcional | Escenarios `mech_boxes`, `mech_barrels`, `mech_ice` y `mech_chains` (M1, semillas 1 y 2; M2) | Pasa |
| CP-38 | Guardián Portero en el nivel 160 | RF-36 / HU-35 | Funcional | Escenario `boss` (M1, semillas 1 y 2; M2 `striker_host`, `striker_client`, `lag`, `striker_host_late`) | Pasa |
| CP-40 | Música de la sala y de la ronda | RF-37 / HU-36 | Funcional | `test_music_player.gd` (9 pruebas: cada fase elige su pista, la música de la sala entra con un fundido, el volumen de Opciones manda en el bus `Music`) | Pasa |
| CP-41 | Sonidos de las acciones | RF-38 / HU-37 | Funcional | Escenario `sfx` (M1: qué sonido se pide y cuándo) | Pasa |
| CP-42 | Introducción muda y mural | RF-39, RF-41 / HU-38 | Funcional | Escenario `lore_intro` (M1, semilla 1: sin entrada mientras dura, se salta con una tecla, queda vista) | Pasa |
| CP-43 | Ceremonia de la corona | RF-40 / HU-39 | Funcional | Escenario `lore_ceremony` (M1, semillas 1 y 2) | Pasa |
| CP-44 | Fondo del tema de cada mapa | RF-41 / HU-40 | Funcional | Escenario `maps_smoke` (M1: "fondo del tema" en cada tema) | Pasa |
| CP-45 | Final oculto tras 10 victorias | RF-42 / HU-41 | Funcional | Escenario `lore_ending` (M1, semilla 1) | Pasa |
| CP-46 | Ajustes que sobreviven al reinicio | RF-43 / HU-09 | Funcional | Escenarios `options` semilla 2 (otro proceso encuentra lo guardado) y `ui_cycle` (paso 2, persistencia) | Pasa |
| CP-47 | Crear partida y unirse en red | RF-44 / HU-42 | Funcional en red | Escenarios `arena_online` (M2 `basic`, `m3`, `crates`, `no_host`, `in_progress`, `version`) y `arena_rooms` (M1) | Pasa |
| CP-48 | Buscar partida en la red local | RF-44, RNF-13 / HU-42 | Funcional en red | Escenario `arena_search` (M1, semillas 1 y 101; M2 `found`, `full`, `match`, `version`) | Pasa |
| CP-50 | Caídas, cierre del anfitrión y versión distinta | RF-46, RNF-11, RNF-13 / HU-44 | Funcional en red | Escenarios `net_smoke` (M2 `basic`, `version_mismatch`, `host_leaves`) y `net_drop` (M2 `client_killed`, `host_killed`) | Pasa |
| CP-51 | Cuatro jugadores locales y mandos | RF-47 / HU-45 | Funcional | Escenarios `input_router`, `device_join` y `pad_drift` (M1) | Pasa |
| CP-52 | Teclado leído del Input Map | RF-47 / HU-46 | Funcional | `test_input_map_actions.gd` (7 pruebas: las 18 acciones existen y sus teclas coinciden con las que leen los proveedores) | Pasa |
| CP-53 | Panel de análisis F2 | RF-48 / HU-47 | Funcional | Escenario `decision` (M1, semillas 1 y 101-105; M2 `basic`, `lag`) | Pasa |
| CP-54 | Ayuda en pantalla, F3 y teclas de prueba en el exportado | RF-49 / HU-48 | Funcional | Escenarios `boot_local` (semilla 2, como el juego exportado) y `ui_style` (M1) | Pasa |
| CP-55 | Cámara de grupo, golpes y cámara lenta final | RF-50 / HU-49 | Funcional | Escenarios `camera_group`, `hit_feel` y `final_slowmo` (M1; M2) | Pasa |
| CP-56 | Coste de la física con 4 stickmen | RNF-02 | Rendimiento | Escenario `perf4` (M1, semilla 1, corre solo) | Pasa |
| CP-60 | Títere frente a jugador real con mala red | RF-44, RNF-12 | Rendimiento en red | Escenario `net_sync` (M2 `basic`, `three`, `lag`, `three_lag`, `basic_late`) | Pasa |
| CP-61 | Gate completo: import, lint, formato, GUT, M1 y M2 | RNF-08, RNF-09, RNF-10 | Mantenibilidad, regresión | `tools\gate.ps1` completo, sin `-Only` ni `-SkipM2`; su última línea va en el commit | Pasa |
| CP-63 | Golpes en todo el cuerpo y a un rival tumbado | RF-51 / HU-51 | Funcional, partición (tumbado, brazo estirado, fuera de alcance, disparos) | Escenario `limb_hits` (M1, semillas 1 y 2); `test_hit_detection.gd` | Pasa |
| CP-64 | Aviso `SIN BALAS` | RF-52 / HU-52 | Funcional | Escenario `empty_gun` (M1, semilla 1: sale con la última bala, late con el clic en vacío, se va al lanzar el arma y nunca sale con la pistola dorada ni con la espada); `test_empty_gun_marker.gd` (4 pruebas) | Pasa |
| CP-65 | Cuerpo, golpe y carrera como el original | RF-53 / HU-53, HU-54 | Funcional, valores límite (inclinación del pecho, separación de los pies, ticks) | Escenarios `body_feel` (M1, semillas 1 y 2), `punch_body` (M1, semillas 1 y 2) y `run_body` (M1, semillas 1 y 2); `test_body_feel.gd`, `test_punch_body.gd` y `test_run_body.gd` | Pasa |
| CP-66 | Media luna del golpe y manchas de color | RF-54 / HU-55 | Funcional, valores límite (tope de partículas) | Escenario `strike_fx` (M1, semilla 1: la media luna sale solo con el golpe y se apaga en 0,1 s; las manchas caen y se van; cuatro KO a la vez no pasan del tope); `test_strike_trail.gd` (3 pruebas) | Pasa |
| CP-67 | Fases y ataque nuevo de los guardianes | RF-55, RF-36 / HU-57, HU-58 | Funcional en red, valores límite (daño de 25 a 30 %, al 30 % no sale y al 90 % sale del nivel) y partición (fase 2 / fase 3, ataque nuevo / de siempre) | Escenarios `boss_stages` (M1, semillas 1-4, una por guardián) y `boss_attacks` (M1, semillas 1-4; M2 `lethal_client`); `test_boss_stages.gd` (11 pruebas) y `test_boss_attacks.gd` (9 pruebas) | Pasa |
| CP-68 | Agacharse | RF-56 / HU-59 | Funcional, valores límite (bajada de la cadera, altura máxima del cuerpo) | Escenario `crouch_body` (M1, semillas 1 y 2: se agacha, vuelve al soltar y abajo + saltar sigue bajando de la plataforma); `test_crouch.gd` (5 pruebas) | Pasa |
| CP-69 | Partidas encadenadas | RF-57, RF-08 / HU-60 | Funcional | Escenario `chained_matches` (M1, semillas 1 y 2: la partida siguiente empieza en otro nivel sin pasar por la sala, cada jugador cerca de donde quedó, y `Salir al lobby` vuelve a la sala); `test_chained_matches.gd` (3 pruebas) | Pasa |
| CP-70 | Arte de cada tema | RF-58, RNF-05 / HU-61 | Funcional, partición de equivalencia (un tema por semilla) | Escenarios `theme_art` (M1, una semilla por tema) y `woods_art` (M1, semilla 1); `test_theme_art.gd`, `test_woods_art.gd` | Pasa |
| CP-71 | Fuentes del juego en menús y HUD | RF-59 / HU-62 | Funcional | Escenario `ui_style` (cada texto lleva la fuente de su variante); `test_fx_look.gd` | Pasa |
| CP-72 | Logo y hoja de siluetas de armas | RF-60 / HU-63 | Funcional | Escenario `brand_art` (M1: la hoja tiene las 19 armas y el logo cumple sus medidas); `test_brand_art.gd` | Pasa |
| CP-73 | Iconos de la pantalla de controles | RF-61, RF-10 / HU-64 | Funcional | Escenario `controls_icons` (M1: 23 celdas con iconos de 60 px, dentro de su celda y de la pantalla); `test_input_prompts.gd` | Pasa |

Nota. "Pasa" = todas las pruebas automáticas que cubren el caso pasaron en el gate completo de la versión 1.0.0 (6.2).
La numeración no incluye CP-39, CP-49, CP-57, CP-58, CP-59 ni CP-62: se retiraron del plan porque eran casos manuales
(el nivel completo en el build, la partida por internet, los FPS con el panel Debugger, el arranque en otro PC, el
playtesting con testers y la inspección de las credenciales) sin una prueba automática que los cubra. CP-63 a CP-69
cubren lo que añadieron las sub-fases P4 a P10.

# Anexo E. Matriz de trazabilidad

La @tab:trazabilidad tiene una fila por cada requisito funcional y no funcional (Tabla 30 de la guía). Cada fila va
del requisito a su historia o caso de uso, a su diseño en el capítulo 4 o en el GDD, a la escena o nodo y al script
y función que lo implementan, a sus pruebas unitarias y casos funcionales, y al resultado. El resumen de cobertura
está en 6.7 (@tab:cobertura).

Tabla: Matriz de trazabilidad {#tab:trazabilidad}

| Requisito | HU / CU | Diseño (diagrama, patrón, ADR) | Escena o nodo | Script y función | Prueba unitaria | Caso funcional | Resultado y versión |
|---|---|---|---|---|---|---|---|
| RF-01 | HU-01, CU-01 | @fig:flujo-pantallas; @fig:d6-arbol-main; composición (4.2) | `main.tscn` → `Main/ArenaLobby`, `Main/DeviceJoin`; `Main/World/LevelSlot/Arena` (`ArenaRoom`, `LobbyDoor`) | `main.gd` `open_menu` (:232); `device_join.gd` `_input_arena`; `arena_lobby.gd` `_sync_room`; `arena_room.gd`; `lobby_door.gd` | PU-01, PU-02, PU-03 | CP-01 | Pasa (v1.0.0 y v2.0.0) |
| RF-02 | HU-02 | @fig:flujo-pantallas; @fig:d3-wf-menu-principal | `Main/UI/LobbyMenu` | `lobby_menu.gd` `open` (:195), `_refresh_entries` (:283); `arena_lobby.gd` `_on_quit` (:1388) | — | CP-02 | Pasa (v1.0.0 y v2.0.0) |
| RF-03 | HU-03 | @fig:d3-wf-sala; datos como recurso (`LevelDef`) | `Main/ArenaLobby`, `Main/LobbyOptions`; `LevelPreview` sobre la caja `NIVEL` | `arena_lobby.gd` `_on_level_crate` (:990); `level_picker.gd` `pick` (:52); `PlayerRegistry.request_set_color`; `level_preview.gd` | PU-04, PU-05 | CP-03 | Pasa (v1.0.0 y v2.0.0) |
| RF-04 | HU-04, CU-01 | @fig:estados-juego; máquina de estados (4.2.1) | `Main/RoundFlow`, `Main/FxRig/Overlay` (`CountdownOverlay`) | `arena_lobby.gd` `host_eliminate` (:578), `_host_start_match` (:716), `_refresh_marks` (:923); `round_flow.gd` `host_start_match` (:148), `_step_loading` (:239) | PU-06, PU-07, PU-92 | CP-04, CP-05 | Pasa (v1.0.0 y v2.0.0) |
| RF-05 | HU-05, CU-09 | @fig:d5-estados-menu | `Main/UI/MatchMenu` | `match_menu.gd` `open` (:195), `close` (:206); `main.gd` `_on_match_menu_leave` (:695) | PU-08 | CP-06 | Pasa (v1.0.0 y v2.0.0) |
| RF-06 | HU-06, CU-09 | @fig:estados-juego; ADR-013 | `Main` (árbol en pausa), `Main/UI/MatchMenu`; autoload `NetManager` | `main.gd` `_apply_pause` (:679); `net_manager.gd` `set_clock_frozen` (:248) | PU-93, PU-94 | CP-07 | Pasa (v1.0.0 y v2.0.0) |
| RF-07 | HU-07, CU-09 | @fig:d5-estados-menu; ADR-013 | `Main/UI/MatchMenu`, `Main/RoundFlow` | `match_menu.gd` (señal `restart_confirmed`); `main.gd` `_on_match_menu_restart` (:687); `round_flow.gd` `host_restart_round` (:201) | PU-08, PU-95 | CP-08 | Pasa (v1.0.0 y v2.0.0) |
| RF-08 | HU-08, CU-01 | @fig:estados-juego; @fig:d5-sec-ko; @fig:d3-wf-resultados | `Main/UI/ResultsOverlay`, `Main/RoundFlow` | `results_overlay.gd` `_on_changed` (:219); `round_flow.gd` `_enter_lobby` (:348) | PU-09, PU-10 | CP-09, CP-69 | Pasa (v1.0.0 y v2.0.0) |
| RF-09 | HU-09, HU-30, CU-04 | @fig:d5-sec-opcion; @fig:d3-wf-opciones | `OptionsScreen` (`Options`) dentro de cada menú | `options.gd` `_step` (:296), `_save_if_dirty` (:320); `Settings.set_value` | PU-11 | CP-10, CP-02 | Pasa (v1.0.0 y v2.0.0) |
| RF-10 | HU-10, HU-46 | @fig:d3-wf-controles; ADR-012 | `ControlsScreen` dentro de `Options` | `controls_screen.gd`; `KeyboardInputProvider.get_action_keys` (:82) | PU-12 | CP-11, CP-02 | Pasa (v1.0.0 y v2.0.0) |
| RF-11 | HU-11, CU-10 | @fig:d3-wf-creditos | `Main/UI/LobbyMenu` (`CreditsScreen`) | `lobby_menu.gd` `_on_credits` (:414); `credits_screen.gd` `open` (:125) | PU-96 | CP-12 | Pasa (v1.0.0 y v2.0.0) |
| RF-12 | HU-50 | @fig:c4-componentes (`CmdArgs`); @fig:flujo-pantallas | `Main/UI/MainMenu`, `Main/UI/Lobby` | `main.gd` `start_from_args` (:208); `CmdArgs` | PU-13 | CP-13 | Pasa (v1.0.0 y v2.0.0) |
| RF-13 | HU-12, CU-01, CU-03 | @fig:d5-sec-golpe; @fig:d5-clases-jugador | `Main/CombatAuthority` | `knockback.gd` `compute` (:45), `resolve` (:98); `combat_authority.gd` `_host_commit` (:713) | PU-14, PU-15, PU-16 | CP-14, CP-15 | Pasa (v1.0.0 y v2.0.0) |
| RF-14 | HU-13, CU-01 | @fig:d5-sec-ko; @fig:estados-jugador (vida) | `Main/MatchReferee`, `Main/SpawnManager` | `match_referee.gd` `_report_own_kos` (:201), `_host_ko` (:302), `_host_respawn_due` (:446); `match_rules.gd` `pick_farthest_spawn` (:104) | PU-17, PU-18, PU-19, PU-20, PU-21, PU-22, PU-23 | CP-16 | Pasa (v1.0.0 y v2.0.0) |
| RF-15 | HU-08, HU-14, CU-01 | @fig:estados-juego; @fig:d5-sec-ko | `Main/MatchReferee`, `Main/RoundFlow` | `match_rules.gd` `pick_time_winner` (:64); `match_referee.gd` `host_step` (:359); `CountdownOverlay` (`TEXT_ROUND_END`) | PU-24, PU-25, PU-26, PU-27, PU-92 | CP-16, CP-09 | Pasa (v1.0.0 y v2.0.0) |
| RF-16 | HU-15, CU-01 | Observador (4.2.3); @fig:d3-wf-hud | `Main/UI/Hud`; `Main/AbilityAuthority/AbilityCooldownView` | `hud.gd` `rebuild` (:330), `_on_percent_changed` (:408), `_on_stocks_changed` (:404); `ability_cooldown_view.gd` | PU-28 | CP-17, CP-24 | Pasa (v1.0.0 y v2.0.0) |
| RF-17 | HU-16 | @fig:estados-jugador (salto); estrategia (4.2.5) | `Main/World/Players/P<id>_L<vida>` (`Stickman`) | `jump.gd` `update` (:30); `Locomotion` | PU-29, PU-30 | CP-18, CP-19, CP-20 | Pasa (v1.0.0 y v2.0.0) |
| RF-18 | HU-17 | @fig:estados-jugador (`AIR_JUMP`) | Igual | `jump.gd` `update` (:30); señal `Stickman.jumped(air)` | PU-31 | CP-19 | Pasa (v1.0.0 y v2.0.0) |
| RF-19 | HU-18, CU-03 | @fig:estados-jugador (ataque); @fig:d5-sec-golpe | Igual | `attack_controller.gd` `update` (:106), `_pick` (:401) | PU-32, PU-33 | CP-21 | Pasa (v1.0.0 y v2.0.0) |
| RF-20 | HU-19 | @fig:estados-jugador (escudo) | Igual (`ShieldView`) | `shield_controller.gd` `update` (:42); `Stickman.is_shield_blocking` (:607); `CombatAuthority._decide` (:833) | PU-34, PU-35 | CP-22 | Pasa (v1.0.0 y v2.0.0) |
| RF-21 | HU-20 | @fig:d5-clases-jugador (`InputRouter`); estrategia (4.2.5) | `Main/InputRouter` | `input_router.gd`; `KeyboardInputProvider.poll` (:114); `GamepadInputProvider.poll` (:36) | PU-36 | CP-23 | Pasa (v1.0.0 y v2.0.0) |
| RF-22 | HU-21, CU-02 | @fig:estados-jugador (habilidad); método plantilla (4.2.5) | `Main/AbilityAuthority` | `ability_dash.gd`; `ability_controller.gd` `_try_use` (:288); `AbilityAuthority.can_use_now` (:144) | PU-37, PU-38 | CP-24 | Pasa (v1.0.0 y v2.0.0) |
| RF-23 | HU-22 | @fig:d5-sec-blink; método plantilla (4.2.5) | Igual | `ability_blink.gd` `prepare` (:44), `start` (:62); `Stickman.teleport` (:1555) | PU-39, PU-38 | CP-25 | Pasa (v1.0.0 y v2.0.0) |
| RF-24 | HU-23 | @fig:estados-jugador (habilidad); método plantilla (4.2.5) | Igual | `ability_stomp.gd` | PU-40, PU-38 | CP-26 | Pasa (v1.0.0 y v2.0.0) |
| RF-25 | HU-24 | @fig:estados-jugador (habilidad); método plantilla (4.2.5) | Igual | `ability_shockwave.gd` | PU-41, PU-38 | CP-27 | Pasa (v1.0.0 y v2.0.0) |
| RF-26 | HU-25 | @fig:d6-arbol-stickman; ADR-002, ADR-003, ADR-004, ADR-010 | `P<id>_L<vida>` (11 `Segment`, 10 `PinJoint2D`) | `stickman.gd` `create` (:211); `StickmanBuilder.build_segments`, `build_joints` | PU-42 | CP-28 | Pasa (v1.0.0 y v2.0.0) |
| RF-27 | HU-26, CU-07 | @fig:actividad-core; @tab:capas (`pickup`) | `Main/WeaponAuthority`, `Main/World/Entities` | `weapon_authority.gd` `host_spawn_weapon` (:563), `request_pickup` (:666), `request_throw` (:647); `WeaponSpawner` | PU-43, PU-44, PU-45 | CP-29 | Pasa (v1.0.0 y v2.0.0) |
| RF-28 | HU-27, CU-07 | @fig:d5-clases-2 (`WeaponData`); datos como recurso | `Main/WeaponAuthority/ShotFx` | `weapon_authority.gd`; `Hitscan`; `data/weapons/*.tres` | PU-46 | CP-30 | Pasa (v1.0.0 y v2.0.0) |
| RF-29 | HU-28, CU-07 | @fig:d5-clases-2 (`WeaponData`); datos como recurso | `Main/WeaponAuthority` | `weapon_authority.gd` `host_can_use_attack` (:507); `WeaponData.melee_attack_id` | PU-47 | CP-31 | Pasa (v1.0.0 y v2.0.0) |
| RF-30 | HU-29, CU-07 | @fig:d5-clases-2 (`WeaponData`); datos como recurso | `Main/WeaponAuthority/ProjectileAuthority` | `ProjectileAuthority`; `Explosion` | PU-48 | CP-32 | Pasa (v1.0.0 y v2.0.0) |
| RF-31 | HU-30, CU-07, CU-11 | @fig:c4-componentes; @fig:actividad-core | `Main/WeaponAuthority/WeaponDirectorNode` | `weapon_director_node.gd` `host_attempt` (:125); `weapon_director.gd` `decide` (:166) | PU-49, PU-50 | CP-33 | Pasa (v1.0.0 y v2.0.0) |
| RF-32 | HU-31, CU-08 | @fig:d6-escenas; composición (4.2.4); datos como recurso (`LevelDef`) | `Main/World/LevelSlot/Level`; `src/levels/level_0N.tscn` | `level_loader.gd` `load_level` (:138), `make_level` (:99); `LevelBuilder.build`; `Level.validate` (:242) | PU-51, PU-05 | CP-34 | Pasa (v1.0.0 y v2.0.0) |
| RF-33 | HU-32, HU-56 | @fig:d5-clases-2 (`Trap`); método plantilla; ADR-014 | `…/Level/Trap<n>`, `Main/TrapAuthority` | `trap.gd` `is_lethal_at` (:193); `trap_lava.gd`; `trap_saw.gd`; `trap_laser.gd`; `trap_crate.gd`; `CrateAuthority`; `trap_authority.gd` `_host_lethal` (:520); `match_referee.gd` `host_trap_ko` (:291) | PU-52, PU-53, PU-54, PU-103, PU-104 | CP-35 | Pasa (v1.0.0 y v2.0.0) |
| RF-34 | HU-33, HU-56 | @fig:d5-clases-2 (`Trap`); método plantilla; ADR-014 | Igual | `mech_platform.gd`, `mech_conveyor.gd`, `mech_ghost.gd`, `mech_crusher.gd`, `mech_pillar.gd`, `mech_sweep_laser.gd`, `mech_pendulum.gd` | PU-55, PU-56, PU-57, PU-103, PU-104 | CP-36 | Pasa (v1.0.0 y v2.0.0) |
| RF-35 | HU-34 | @fig:d5-clases-2 (`MechProp`); @tab:capas | `src/levels/level_mech2.tscn`, `level_mech.tscn`, `level_test.tscn` | `mech_boxes.gd`, `mech_barrel.gd`, `mech_ice.gd`, `mech_chain.gd`, `mech_hang.gd`; `BoxAuthority`, `PropAuthority`; `LevelLoader.TEST_LEVELS` | PU-58 | CP-37, CP-36, CP-34 | Pasa (v1.0.0 y v2.0.0) |
| RF-36 | HU-35, CU-08 | @fig:estados-jefe; @fig:mapa-nivel | `…/Level/Trap<n>` (guardián), `Main/TrapAuthority/PropAuthority` | `mech_boss.gd` `is_active_at` (:215), `is_stunned_at` (:160); `prop_authority.gd` `host_damage` (:258), `host_wake_bosses` (:293) | PU-59, PU-60, PU-61, PU-105 | CP-38, CP-67 | Pasa (v1.0.0 y v2.0.0) |
| RF-37 | HU-36 | @fig:estados-juego (pista por fase); observador | `Main/MusicPlayer/Voice` | `music_player.gd` `track_for_phase` (:76); `MusicSynth` | PU-62 | CP-40 | Pasa (v1.0.0 y v2.0.0) |
| RF-38 | HU-37 | Observador (señales `jumped`, `player_despawned`) | `Main/SfxPlayer/Voice0` … `Voice11` | `sfx_player.gd` `play` (:181); `HitFeel`; `SfxLibrary`, `SfxGuns`, `SfxTraps`, `AbilitySfx` | PU-63, PU-64 | CP-41 | Pasa (v1.0.0 y v2.0.0) |
| RF-39 | HU-38 | @fig:flujo-pantallas; @fig:d3-wf-intro | `Main/UI/IntroOverlay` | `arena_lobby.gd` `should_show_intro` (:429), `show_intro` (:440), `_on_intro_closed` (:450); `intro_overlay.gd` `skip` (:704) | PU-65, PU-66 | CP-42 | Pasa (v1.0.0 y v2.0.0) |
| RF-40 | HU-39 | @fig:d5-sec-ko; @fig:d3-wf-resultados | `Main/UI/ResultsOverlay` (`CeremonySlot/Ceremony`); nodo `Crown` | `results_overlay.gd` `_start_ceremony` (:179); `match_referee.gd` `host_update_crown` (:507) | PU-67, PU-68 | CP-43, CP-09 | Pasa (v1.0.0 y v2.0.0) |
| RF-41 | HU-40 | @fig:d6-arbol-main (`Backdrop`) | `CrownLoop` (sala local); `Main/FxRig/Backdrop/ThemeStory` | `crown_loop.gd`; `theme_story.gd` | PU-69 | CP-44, CP-42 | Pasa (v1.0.0 y v2.0.0) |
| RF-42 | HU-41 | @fig:flujo-pantallas; @fig:d3-wf-final | `Main/UI/EndingOverlay`; `Main/ArenaLobby/LoreProgress` | `arena_lobby.gd` `show_ending` (:469), `_on_ending_crate` (:501); `LoreProgress` (señal `ending_due`) | PU-70, PU-66 | CP-45 | Pasa (v1.0.0 y v2.0.0) |
| RF-43 | HU-09, CU-04 | @fig:d5-sec-opcion; @tab:persistencia | `user://settings.cfg` | `settings.gd` `boot` (:144), `save` (:176), `reread` (:162) | PU-71, PU-72, PU-11, PU-50, PU-66 | CP-46, CP-10 | Pasa (v1.0.0 y v2.0.0) |
| RF-44 | HU-42, CU-05 | @fig:c4-contexto; @fig:d5-estados-red; ADR-005, ADR-006 | `Main/ArenaLobby/LanDiscovery`, `Main/UI/JoinOverlay` | `arena_lobby.gd` `_host_from_box` (:1288), `_search_from_box` (:1259), `_on_join_ip_crate` (:1038); `NetManager.host` (:154), `join` (:172); `RagdollRelay` y `StickmanPuppet` (títeres de los jugadores de otro PC) | PU-73, PU-74 | CP-47, CP-48, CP-60 | Pasa (v1.0.0 y v2.0.0) |
| RF-45 | HU-43, CU-06 | @fig:c4-contenedores; ADR-008 | `Main/ArenaLobby/EosRoom`, `Main/UI/CodeOverlay` | `arena_lobby.gd` `_on_internet_crate` (:1054); `EosRoom`, `EosService`, `EosTransport`; `NetManager.use_transport` (:190) | PU-75, PU-76 | — | Pasa (v1.0.0), con las pruebas unitarias; la partida entre dos redes la probó Erick a mano en la sub-fase 11c (H-04) |
| RF-46 | HU-44, CU-05 | @fig:d5-estados-red; ADR-006 | `Main/ConnectionMarks` | `net_manager.gd` `leave` (:198); `SilenceWatch`; `arena_lobby.gd` `_on_session_ended` (:672) | PU-77, PU-78, PU-79 | CP-50 | Pasa (v1.0.0 y v2.0.0) |
| RF-47 | HU-45, HU-46, CU-02 | @tab:input-map; estrategia (4.2.5); ADR-012 | `Main/InputRouter`, `Main/DeviceJoin`; `project.godot` `[input]` | `input_router.gd` `bind_device` (:109); `KeyboardInputProvider.get_action_keys` (:82), `poll` (:114); `GamepadInputProvider`; `PadCalibration`; `DeviceJoin` (mando desconectado) | PU-80, PU-81, PU-82, PU-83, PU-91 | CP-51, CP-52 | Pasa (v1.0.0 y v2.0.0) |
| RF-48 | HU-47, CU-11 | @fig:c4-componentes (`DecisionTracker`) | `Main/UI/AnalysisPanel`, `Main/DecisionTracker`, `Main/UI/ResultsOverlay` | `analysis_panel.gd`; `debug_input.gd` (`KEY_ANALYSIS`); `decision_tracker.gd` `get_results_line` (:208) | PU-84, PU-90 | CP-53 | Pasa (v1.0.0 y v2.0.0) |
| RF-49 | HU-48 | @fig:d6-arbol-main | `Main/UI/DebugOverlay`, `Main/UI/NetDebugOverlay` | `debug_overlay.gd` (`PLAYER_HELP`); `net_debug_overlay.gd`; `DebugInput.test_tools_enabled` | — | CP-54 | Pasa (v1.0.0 y v2.0.0) |
| RF-50 | HU-49 | @fig:c4-componentes; observador | `Main/CameraRig`, `Main/FxRig`, `Main/HitFeel`; autoload `GameFeel` | `camera_rig.gd`; `hit_feel.gd`; `game_feel.gd` | PU-85, PU-86, PU-87 | CP-55 | Pasa (v1.0.0 y v2.0.0) |
| RF-51 | HU-51 | @fig:d6-arbol-stickman; @tab:capas (`hitbox`, `hurtbox`) | `P<id>_L<vida>`: `Hitbox` con `Shape` y `LowShape`; 11 `Hurtbox` | `hurtbox.gd` (`SEGMENTS`); `hitbox.gd` `create` (:54); `Stickman.get_hitbox_low_drop` | PU-97, PU-98 | CP-63 | Pasa (v1.0.0 y v2.0.0) |
| RF-52 | HU-52 | @fig:c4-componentes (`WeaponAuthority`) | `EmptyGunMarker` (lo crea `WeaponAuthority`) | `empty_gun_marker.gd` `create` (:44); señal `WeaponAuthority.dry_fired`; `AmmoHud.FONT_SIZE_EMPTY` | PU-99 | CP-64 | Pasa (v1.0.0 y v2.0.0) |
| RF-53 | HU-53, HU-54 | @fig:estados-jugador; datos como recurso (`StickmanConfig`, `AttackData`) | `P<id>_L<vida>` (`Stickman`) | `stickman.gd` `_physics_process` (:259); `locomotion.gd` `update` (:20); `data/stickman_config.tres`; `data/attacks/jab.tres`, `strong_punch.tres` | PU-100, PU-101 | CP-65 | Pasa (v1.0.0 y v2.0.0) |
| RF-54 | HU-55 | Observador (4.2.3) | `Main/World/Fx` (`StrikeTrail`), `Main/FxRig` | `strike_trail.gd` `create` (:46); `FxParticles.KIND_SPLAT` | PU-102 | CP-66 | Pasa (v1.0.0 y v2.0.0) |
| RF-55 | HU-57, HU-58 | @fig:estados-jefe; ADR-015, ADR-016 | `…/Level/Trap<n>` (guardián), `Main/TrapAuthority` | `mech_boss.gd` `get_stage_at` (:88), `is_new_attack_at` (:143), `is_lethal_at` (:148); `trap_authority.gd` `_host_lethal` (:520) | PU-105, PU-106 | CP-67 | Pasa (v1.0.0 y v2.0.0) |
| RF-56 | HU-59 | @fig:estados-jugador (movimiento) | `P<id>_L<vida>` (`Stickman`) | `locomotion.gd` `update` (:20); `Stickman.is_crouching` (:471); `PoseLibrary.crouch` | PU-107 | CP-68 | Pasa (v1.0.0 y v2.0.0) |
| RF-57 | HU-60 | @fig:estados-juego; máquina de estados (4.2.1); ADR-017 | `Main/RoundFlow` | `round_flow.gd` `_chain_next_match` (:307), `get_carried_spawn` (:328); `main.gd` `_on_match_menu_leave` (:695) | PU-108 | CP-69 | Pasa (v1.0.0 y v2.0.0) |
| RF-58 | HU-61 | ADR-018; @tab:d3-arte-temas; estrategia (`LevelSkin` y sus pieles) | `…/Level` (plataformas) y `Main/FxRig/Backdrop` (paisaje) | `level_theme.gd` `make_skin`; `src/levels/skins/*_skin.gd`; `src/fx/*_backdrop.gd`; `theme_scenery.gd` | PU-109 | CP-70 | Pasa (v2.0.0) |
| RF-59 | HU-62 | ADR-018; GDD 2.6.3 | `Main/UI` (todas las pantallas) | `ui_theme.gd` `get_title_font`, `get_text_font`, `font_for`; `assets/fonts/` | PU-110 | CP-71 | Pasa (v2.0.0) |
| RF-60 | HU-63 | ADR-018 | `Main/UI/IntroOverlay` (final), menú clásico `MainMenu` | `logo_view.gd`; `weapon_sheet.gd` | PU-111 | CP-72 | Pasa (v2.0.0) |
| RF-61 | HU-64 | ADR-018; @fig:d3-wf-controles | `Options/ControlsScreen` | `input_prompts.gd`; `controls_screen.gd` `get_cell_icons` (:302); `assets/ui/input_prompts.png` | PU-112 | CP-73 | Pasa (v2.0.0) |
| RNF-01 | — | @fig:c4-contenedores (D3D12) | `main.tscn` con 4 jugadores en el nivel más ancho | `src/debug/scenarios/sc_fx_showcase.gd` (semilla 30, con ventana) | — | — | Medición fuera del gate: v1.0.0, media de 1,223 ms y p95 de 1,914 ms por frame (PC de referencia); v2.0.0, media de 11,355 ms (88 FPS), cumple el promedio y no el mínimo en una de tres corridas (equipo secundario, 6.4.1) |
| RNF-02 | — | ADR-002 | `main.tscn` | `src/debug/scenarios/sc_perf4.gd` | — | CP-56 | Pasa en el PC de referencia (v1.0.0 y gate de `91e964a`); falla en el equipo secundario (1,804 ms de media, 6.4.1) |
| RNF-03 | — | @fig:d6-escenas | `Main/World/LevelSlot` | `level_loader.gd` `load_level`; `sc_levels_all.gd`; `sc_match_flow.gd` | — | CP-34, CP-05 | Pasa (v1.0.0 y v2.0.0) |
| RNF-04 | — | @fig:flujo-pantallas | Build completo: sala, partida, resultados y vuelta a la sala | `sc_ui_cycle.gd`; `sc_arena_lobby.gd` | — | CP-01, CP-02, CP-04, CP-09 | Pasa (v1.0.0); además, las sesiones de juego de Erick (6.5) |
| RNF-05 | — | GDD 2.7.2 (paleta) | `Main/UI` | `src/ui/ui_theme.gd` | PU-88 | — | Pasa (v1.0.0 y v2.0.0) |
| RNF-06 | — | @fig:d5-estados-menu | `Main/UI/MatchMenu`, `Main/UI/LobbyMenu`, `Options` | `options.gd`, `match_menu.gd`, `lobby_menu.gd` | — | CP-02 | Pasa (v1.0.0 y v2.0.0) |
| RNF-07 | — | @fig:c4-contenedores | `super-stick-brawl.exe` | `tools/export.ps1`, `tools/smoke_build.ps1` | — | — | Sin prueba sobre los builds 1.0.0 y 2.0.0; la primera build (2026-10-15) arrancó en dos PCs (H-03) |
| RNF-08 | — | ADR-001 | `project.godot` (`[debug]`) | `tests/unit/test_scripts_compile.gd` | PU-89 | CP-61 | Pasa (v1.0.0 y v2.0.0) |
| RNF-09 | — | @tab:d7-lint | — | `tools/check_rules.ps1`, `tools/fmt.ps1` | — | CP-61 | Pasa (v1.0.0 y v2.0.0) |
| RNF-10 | — | ADR-001, ADR-007 | — | `tools/gate.ps1` | — | CP-61 | Pasa (v1.0.0 y v2.0.0) |
| RNF-11 | — | @fig:d5-estados-red; ADR-006 | Autoload `NetManager` | `silence_watch.gd` `advance`; `net_manager.gd` `_drop_silent_peers` | PU-77 | CP-50 | Pasa (v1.0.0 y v2.0.0) |
| RNF-12 | — | ADR-005 | `StickmanPuppet` | `puppet_driver.gd`; `interp_delay.gd`; `ragdoll_relay.gd` | — | CP-60 | Pasa (v1.0.0 y v2.0.0) |
| RNF-13 | — | @fig:d5-estados-red | Autoload `NetManager` | `net_manager.gd` `_handle_welcome` | PU-79 | CP-50, CP-48 | Pasa (v1.0.0 y v2.0.0) |
| RNF-14 | — | @fig:d5-sec-golpe; @fig:d5-sec-blink | `Main/CombatAuthority`, `Main/AbilityAuthority` | `combat_authority.gd` `_find_discard_reason`; `ability_authority.gd` `_find_denial` | PU-33, PU-38 | CP-15 | Pasa (v1.0.0 y v2.0.0) |
| RNF-15 | — | ADR-008 | `.gitignore` | `eos_service.gd` | — | — | Cumple por inspección del repositorio: `git ls-files data/eos` lista solo `data/eos/credentials.example.cfg` y `.gitignore:19` excluye `/data/eos/credentials.cfg` |
| RNF-16 | — | @tab:persistencia | `user://settings.cfg` | `settings.gd` `_parse_file`, `clean_text`, `sanitize` | PU-72 | — | Pasa (v1.0.0 y v2.0.0) |

Nota. Las rutas de script son relativas a la carpeta de su sistema en `src/` (por ejemplo, `match_menu.gd` es
`src/ui/match_menu.gd`). "Pasa (v1.0.0 y v2.0.0)" = las pruebas de la fila pasaron en el gate completo de la versión
1.0.0 y en el último gate completo sobre el código de la versión 2.0.0 (`91e964a`), y sus pruebas GUT, otra vez el
2026-12-04 (6.2). Las filas están en el orden de @tab:rf y @tab:rnf, sin requisitos omitidos.
