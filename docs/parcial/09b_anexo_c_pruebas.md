# Anexo C. Pruebas unitarias seleccionadas (PU)

<!-- Generado desde docs/parcial/_ids.md (§9, §10, §4.3, §5.1). Para cambiarlo, cambiar el registro y regenerar. -->

La @tab:pu recoge las 92 pruebas unitarias que se citan en el documento, con el requisito o la regla que verifica cada
una. Son una selección de las 1968 funciones `test_` de los 140 archivos de `tests/unit/` (GUT 9.7.1); todas corren
juntas en cada ejecución de `tools\run_tests.ps1` (6.2). La línea es la de la `func` en el archivo.

Tabla: Pruebas unitarias seleccionadas y lo que verifican {#tab:pu}

| ID | Archivo::función (línea) | Qué verifica | RF / RN / RNF | Estado |
|---|---|---|---|---|
| PU-01 | `test_arena_lobby.gd::test_any_game_key_joins_its_half_of_the_keyboard` (:108) | En la sala, cualquier tecla de juego une al jugador de su mitad del teclado | RF-01 | Pasa (gate `7000834`) |
| PU-02 | `test_arena_lobby.gd::test_leaving_needs_the_button_held` (:178) | Salir de la sala exige mantener el botón | RF-01 | Pasa (gate `7000834`) |
| PU-03 | `test_player_registry.gd::test_fifth_player_is_rejected` (:38) | El quinto jugador se rechaza | RF-01, RN-09 | Pasa (gate `7000834`) |
| PU-04 | `test_player_registry.gd::test_colors_are_unique_starting_at_the_preferred_one` (:53) | Los colores son únicos, empezando por el preferido | RF-03, RN-10 | Pasa (gate `7000834`) |
| PU-05 | `test_level_select.gd::test_random_never_repeats_the_previous_level` (:52) | El modo aleatorio nunca repite el nivel anterior | RF-03, RF-32 | Pasa (gate `7000834`) |
| PU-06 | `test_round_flow.gd::test_start_needs_two_players` (:73) | La partida necesita 2 jugadores para empezar | RF-04, RN-09 | Pasa (gate `7000834`) |
| PU-07 | `test_match_state.gd::test_countdown_becomes_playing_when_the_clock_reaches_the_start` (:83) | `COUNTDOWN` pasa a `PLAYING` cuando el reloj llega a la hora de inicio | RF-04 | Pasa (gate `7000834`) |
| PU-08 | `test_match_menu.gd::test_entries_for_the_host_and_for_a_client` (:94) | `MatchMenu` muestra `Salir al lobby` al anfitrión y `Salir de la partida` al cliente | RF-05 | Pasa (gate `7000834`) |
| PU-09 | `test_round_flow.gd::test_last_round_ends_the_match` (:183) | La última ronda lleva a `MATCH_END` | RF-08 | Pasa (gate `7000834`) |
| PU-10 | `test_hud.gd::test_results_say_draw_when_the_rules_gave_no_winner` (:323) | Sin ganador, los resultados dicen `EMPATE` | RF-08, RN-07 | Pasa (gate `7000834`) |
| PU-11 | `test_options.gd::test_changes_apply_at_once_and_are_saved_on_leaving` (:111) | Los cambios de Opciones se aplican al momento y se guardan al salir | RF-09, RF-43 | Pasa (gate `7000834`) |
| PU-12 | `test_controls_screen.gd::test_button_cells_name_exactly_the_keys_the_providers_read` (:102) | Cada celda de `CONTROLES` nombra la tecla que lee el proveedor | RF-10 | Pasa (gate `7000834`) |
| PU-13 | `test_cmd_args.gd::test_parses_key_value_and_flags` (:4) | `CmdArgs` lee `clave=valor` y banderas | RF-12 | Pasa (gate `7000834`) |
| PU-14 | `test_knockback.gd::test_formula_matches_the_plan_table` (:16) | La fórmula de knockback da la tabla del plan (tolerancia 0,05) | RF-13, RN-03 | Pasa (gate `7000834`) |
| PU-15 | `test_knockback.gd::test_low_knockback_is_only_a_flinch` (:166) | Un knockback bajo solo sacude, no lanza | RF-13, RN-03 | Pasa (gate `7000834`) |
| PU-16 | `test_combat_authority.gd::test_five_jabs_add_up_to_exactly_25` (:104) | Cinco jabs suman exactamente 25,0 % | RF-13, RN-02 | Pasa (gate `7000834`) |
| PU-17 | `test_match_rules.gd::test_defaults_are_the_ones_of_the_plan` (:7) | 3 vidas, 300 s, reaparición 1500 ms, invencible 2000 ms, respaldos 1000 y 3000 ms | RF-14, RN-01, RN-05, RN-07 | Pasa (gate `7000834`) |
| PU-18 | `test_match_rules.gd::test_a_ko_takes_exactly_one_stock_and_never_goes_below_zero` (:16) | Un KO quita una vida y nunca baja de 0 | RF-14, RN-01 | Pasa (gate `7000834`) |
| PU-19 | `test_match_rules.gd::test_ko_credit_goes_to_a_recent_attacker_only` (:155) | El KO se acredita al último atacante reciente, nunca a sí mismo | RF-14, RN-08 | Pasa (gate `7000834`) |
| PU-20 | `test_match_referee.gd::test_valid_report_takes_one_stock_and_despawns` (:102) | Un aviso de KO válido quita una vida y hace desaparecer al jugador | RF-14, RN-04 | Pasa (gate `7000834`) |
| PU-21 | `test_match_referee.gd::test_respawn_after_the_delay_far_from_the_others_and_invincible` (:163) | Reaparece a los 1,5 s, lejos de los demás e invencible | RF-14, RN-05 | Pasa (gate `7000834`) |
| PU-22 | `test_combat_authority.gd::test_invincible_victim_is_not_hit` (:279) | Un jugador invencible no recibe golpes | RF-14, RN-05 | Pasa (gate `7000834`) |
| PU-23 | `test_match_referee.gd::test_player_without_stocks_does_not_respawn` (:193) | Sin vidas no reaparece | RF-14, RN-01 | Pasa (gate `7000834`) |
| PU-24 | `test_match_rules.gd::test_last_standing_wins_only_if_the_round_started_with_several` (:44) | El último en pie gana solo si la ronda empezó con varios | RF-15, RN-06 | Pasa (gate `7000834`) |
| PU-25 | `test_match_referee.gd::test_last_one_standing_wins_after_a_short_pause` (:283) | El último en pie gana tras una pausa corta | RF-15, RN-06 | Pasa (gate `7000834`) |
| PU-26 | `test_match_rules.gd::test_time_out_same_stocks_lower_percent_wins` (:63) | Tiempo agotado con las mismas vidas: gana el de menos % | RF-15, RN-07 | Pasa (gate `7000834`) |
| PU-27 | `test_match_rules.gd::test_time_out_same_stocks_and_percent_is_a_draw` (:71) | Mismas vidas y mismo %: empate | RF-15, RN-07 | Pasa (gate `7000834`) |
| PU-28 | `test_hud.gd::test_panel_follows_percent_stocks_and_name_at_once` (:200) | El panel del HUD sigue al momento el %, las vidas y el nombre | RF-16 | Pasa (gate `7000834`) |
| PU-29 | `test_jump.gd::test_coyote_allows_a_ground_jump_shortly_after_leaving_a_ledge` (:26) | Margen de coyote tras dejar un borde | RF-17 | Pasa (gate `7000834`) |
| PU-30 | `test_jump.gd::test_down_plus_jump_drops_through_a_oneway_platform` (:72) | Abajo + saltar atraviesa una plataforma atravesable | RF-17 | Pasa (gate `7000834`) |
| PU-31 | `test_jump.gd::test_air_jumps_are_limited_per_flight_and_refill_on_landing` (:42) | Saltos aéreos limitados por vuelo y recargados al aterrizar | RF-18 | Pasa (gate `7000834`) |
| PU-32 | `test_attack_controller.gd::test_hold_length_picks_the_attack` (:71) | Un toque da el jab; mantener `charge_ticks` da el golpe fuerte | RF-19 | Pasa (gate `7000834`) |
| PU-33 | `test_combat_authority.gd::test_attack_faster_than_the_cooldown_is_discarded` (:269) | El anfitrión descarta ataques más rápidos que el enfriamiento | RF-19, RNF-14 | Pasa (gate `7000834`) |
| PU-34 | `test_shield_controller.gd::test_shield_numbers_are_the_documented_defaults` (:19) | Escudo: 2, 120, 120 y 60 ticks y 100° | RF-20, RN-14 | Pasa (gate `7000834`) |
| PU-35 | `test_shield.gd::test_a_frontal_hit_on_a_raised_shield_is_parried` (:298) | Un golpe de frente al escudo levantado queda bloqueado | RF-20, RN-14 | Pasa (gate `7000834`) |
| PU-36 | `test_mouse_aim.gd::test_kb1_aims_from_its_player_to_the_cursor` (:169) | KB1 apunta del jugador al cursor | RF-21 | Pasa (gate `7000834`) |
| PU-37 | `test_ability_ledger.gd::test_dash_has_the_plan_numbers` (:249) | Números de la Embestida (distancia, duración, enfriamiento, golpe de 10 %) | RF-22 | Pasa (gate `7000834`) |
| PU-38 | `test_ability_authority.gd::test_second_use_before_the_cooldown_is_denied_and_answered` (:163) | El anfitrión deniega una habilidad antes de su enfriamiento y lo contesta | RF-22 a RF-25, RN-11, RNF-14 | Pasa (gate `7000834`) |
| PU-39 | `test_ability_blink.gd::test_stops_at_the_last_free_position_before_a_wall` (:56) | El Blink para en el último sitio libre antes de una pared | RF-23 | Pasa (gate `7000834`) |
| PU-40 | `test_ability_stomp.gd::test_grounded_or_low_stickman_cannot_start_the_dive` (:263) | En el suelo o demasiado bajo no hay pisotón | RF-24 | Pasa (gate `7000834`) |
| PU-41 | `test_ability_shockwave.gd::test_shockwave_has_its_numbers` (:108) | Números de la Onda de choque | RF-25 | Pasa (gate `7000834`) |
| PU-42 | `test_stickman_config.gd::test_built_stickman_has_eleven_bodies_and_ten_joints` (:68) | El stickman construido tiene 11 cuerpos y 10 articulaciones | RF-26 | Pasa (gate `7000834`) |
| PU-43 | `test_weapon_spawner.gd::test_first_weapon_at_8_s_and_then_every_8_to_12_s` (:9) | Primera arma a los 8 s y luego cada 8-12 s | RF-27, RN-12 | Pasa (gate `7000834`) |
| PU-44 | `test_weapon_holding.gd::test_two_requests_for_the_same_weapon_give_it_to_the_first` (:235) | Dos piden la misma arma: se la queda el primero | RF-27, RN-12 | Pasa (gate `7000834`) |
| PU-45 | `test_weapon_holding.gd::test_throw_puts_the_weapon_back_in_the_world_flying_where_it_is_aimed` (:284) | El arma lanzada vuelve al mundo volando hacia donde se apunta | RF-27 | Pasa (gate `7000834`) |
| PU-46 | `test_weapon_data.gd::test_pistol_has_the_plan_numbers` (:33) | Pistola: 15 balas, 6 %, 0,25 s, semiautomática | RF-28 | Pasa (gate `7000834`) |
| PU-47 | `test_melee_weapons.gd::test_sword_and_spear_have_the_plan_numbers` (:84) | Espada 12 % (lanzada 14 %) y Lanza 8 % con más alcance | RF-29 | Pasa (gate `7000834`) |
| PU-48 | `test_launchers.gd::test_a_grenade_explodes_when_its_fuse_ends` (:132) | La granada explota al acabar la mecha | RF-30 | Pasa (gate `7000834`) |
| PU-49 | `test_weapon_director.gd::test_each_mode_picks_what_was_worked_out_by_hand` (:281) | Cada modo del director elige lo mismo que el ejemplo resuelto a mano | RF-31, RN-13 | Pasa (gate `7000834`) |
| PU-50 | `test_settings.gd::test_weapon_director_mode_is_saved_clamped_and_defaults_to_bayes` (:310) | El modo del director se guarda, se acota y por defecto es Bayes | RF-31, RF-43, RN-13 | Pasa (gate `7000834`) |
| PU-51 | `test_level_catalog.gd::test_every_map_is_well_written_valid_and_passes_the_audit` (:83) | Todos los mapas del catálogo son válidos y pasan la auditoría | RF-32 | Pasa (gate `7000834`) |
| PU-52 | `test_trap_spikes.gd::test_valid_touch_opens_a_hit_without_attacker_for_exactly_fifteen_percent` (:240) | Los pinchos dan un golpe sin atacante de exactamente 15 % | RF-33, RN-16 | Pasa (gate `7000834`) |
| PU-53 | `test_trap_lava.gd::test_lava_burns_exactly_twelve_percent_and_launches_straight_up` (:140) | La lava da 12 % y lanza recto hacia arriba | RF-33, RN-16 | Pasa (gate `7000834`) |
| PU-54 | `test_trap_crates.gd::test_four_jabs_break_a_crate_and_everyone_gets_the_absolute_state` (:230) | Cuatro jabs rompen una caja y todos reciben el estado absoluto | RF-33 | Pasa (gate `7000834`) |
| PU-55 | `test_mech_crusher.gd::test_it_warns_before_closing_and_hurts_only_when_narrow` (:95) | Las paredes avisan antes de cerrar y solo dañan cuando el hueco es estrecho | RF-34 | Pasa (gate `7000834`) |
| PU-56 | `test_mech_ghost.gd::test_it_warns_by_blinking_before_it_goes` (:70) | La plataforma fantasma parpadea antes de irse | RF-34 | Pasa (gate `7000834`) |
| PU-57 | `test_mech_platform.gd::test_a_rider_is_carried_from_where_the_platform_was` (:173) | Quien va encima de una plataforma móvil viaja con ella | RF-34 | Pasa (gate `7000834`) |
| PU-58 | `test_mech_barrels.gd::test_a_lit_barrel_explodes_at_its_hour_and_lights_the_near_one` (:157) | Un barril encendido explota a su hora y enciende al cercano | RF-35 | Pasa (gate `7000834`) |
| PU-59 | `test_bosses.gd::test_the_doorkeeper_warns_then_slams_and_waves_run_along_the_floor` (:37) | El Portero avisa, golpea y sus ondas corren por el suelo | RF-36 | Pasa (gate `7000834`) |
| PU-60 | `test_bosses.gd::test_without_toughness_it_is_stunned_until_it_wakes_up` (:78) | Sin aguante, el guardián queda mareado hasta la hora de despertar | RF-36, RN-15 | Pasa (gate `7000834`) |
| PU-61 | `test_bosses.gd::test_what_takes_toughness_away` (:94) | Qué le quita aguante a un guardián (y qué no) | RF-36, RN-15 | Pasa (gate `7000834`) |
| PU-62 | `test_music_player.gd::test_phase_picks_the_track` (:33) | Cada fase de la partida elige su pista | RF-37 | Pasa (gate `7000834`) |
| PU-63 | `test_sfx_player.gd::test_stickman_signals_become_sounds` (:191) | Las señales del stickman (salto, etc.) se convierten en sonidos | RF-38 | Pasa (gate `7000834`) |
| PU-64 | `test_sfx_events.gd::test_every_trap_hit_has_its_sound_except_the_crusher` (:90) | Cada golpe de trampa tiene su sonido (salvo las paredes) | RF-38 | Pasa (gate `7000834`) |
| PU-65 | `test_mute_scenes.gd::test_skipping_the_intro_closes_it` (:322) | Saltar la intro la cierra | RF-39 | Pasa (gate `7000834`) |
| PU-66 | `test_mute_scenes.gd::test_lore_progress_is_stored` (:333) | `Settings` guarda el progreso del lore | RF-39, RF-42, RF-43 | Pasa (gate `7000834`) |
| PU-67 | `test_crown_ceremony.gd::test_the_winner_raises_the_crown_and_puts_it_on` (:23) | En la ceremonia el ganador levanta la corona y se la pone | RF-40 | Pasa (gate `7000834`) |
| PU-68 | `test_match_referee.gd::test_match_winner_gets_the_crown_and_wears_it` (:390) | El ganador de la partida recibe la corona y la lleva | RF-40, RN-19 | Pasa (gate `7000834`) |
| PU-69 | `test_theme_story.gd::test_the_backdrop_shows_the_theme_of_the_level` (:24) | El fondo muestra el dibujo del tema del nivel | RF-41 | Pasa (gate `7000834`) |
| PU-70 | `test_lore_ending.gd::test_the_tenth_win_unlocks_the_ending_when_back_in_the_lobby` (:51) | La décima victoria desbloquea el final al volver a la sala | RF-42, RN-18 | Pasa (gate `7000834`) |
| PU-71 | `test_settings.gd::test_save_and_load_round_trip_for_every_setting` (:65) | Todos los ajustes se guardan y se leen igual | RF-43 | Pasa (gate `7000834`) |
| PU-72 | `test_settings.gd::test_binary_garbage_gives_defaults` (:103) | Un archivo con basura binaria da los valores por defecto | RF-43, RNF-16 | Pasa (gate `7000834`) |
| PU-73 | `test_lan_discovery.gd::test_searcher_finds_an_announced_lobby` (:226) | El buscador encuentra una partida anunciada en la red local | RF-44 | Pasa (gate `7000834`) |
| PU-74 | `test_arena_rooms.gd::test_join_overlay_validates_address_and_port` (:181) | `JoinOverlay` valida la dirección y el puerto | RF-44 | Pasa (gate `7000834`) |
| PU-75 | `test_eos_room.gd::test_codes_use_only_the_unambiguous_alphabet` (:13) | Los códigos de sala usan solo letras y números que no se confunden | RF-45 | Pasa (gate `7000834`) |
| PU-76 | `test_eos_room.gd::test_net_manager_goes_back_to_enet_when_eos_cannot_start` (:69) | Si EOS no arranca, `NetManager` vuelve a ENet | RF-45 | Pasa (gate `7000834`) |
| PU-77 | `test_silence_watch.gd::test_a_silent_peer_times_out_at_the_limit` (:35) | Un peer callado se da por caído al llegar al límite | RF-46, RNF-11 | Pasa (gate `7000834`) |
| PU-78 | `test_connection_marks.gd::test_only_players_at_or_over_the_limit_are_marked` (:57) | Solo se marcan "sin señal" los jugadores que pasan el límite | RF-46 | Pasa (gate `7000834`) |
| PU-79 | `test_lan_discovery.gd::test_only_open_lobbies_of_this_version_are_joinable` (:161) | Solo se ofrecen partidas abiertas de la misma versión | RF-46, RNF-13 | Pasa (gate `7000834`) |
| PU-80 | `test_input_map_actions.gd::test_every_keyboard_action_is_declared_in_project_settings` (:32) | Las 18 acciones `kb1_*` y `kb2_*` existen en el Input Map | RF-47 | Pasa (`.out/gut.xml` 2026-10-23 13:16); sin commit (P3) |
| PU-81 | `test_input_map_actions.gd::test_the_two_layouts_never_share_a_key` (:103) | KB1 y KB2 no comparten ninguna tecla | RF-47 | Pasa (`.out/gut.xml` 2026-10-23 13:16); sin commit (P3) |
| PU-82 | `test_input_devices.gd::test_both_keyboards_move_at_the_same_time_without_mixing` (:159) | Los dos teclados mueven a la vez sin mezclarse | RF-47 | Pasa (gate `7000834`) |
| PU-83 | `test_pad_calibration.gd::test_compensated_output_is_zero_at_rest` (:84) | Tras compensar el desvío, el stick en reposo da 0 | RF-47 | Pasa (gate `7000834`) |
| PU-84 | `test_analysis_panel.gd::test_the_key_goes_through_the_pages_and_then_closes` (:261) | F2 recorre las páginas y después cierra el panel | RF-48 | Pasa (gate `7000834`) |
| PU-85 | `test_slow_motion.gd::test_only_the_ko_that_decides_the_match_counts` (:96) | Solo el KO que decide la partida activa la cámara lenta | RF-50 | Pasa (gate `7000834`) |
| PU-86 | `test_camera_framing.gd::test_four_players_at_the_corners_fit_with_margin` (:59) | Cuatro jugadores en las esquinas caben en cámara con margen | RF-50 | Pasa (gate `7000834`) |
| PU-87 | `test_hit_feel.gd::test_a_heavy_hit_holds_both_views_flashes_and_shakes` (:180) | Un golpe fuerte congela a los dos, destella y sacude | RF-50 | Pasa (gate `7000834`) |
| PU-88 | `test_fx_backdrop.gd::test_every_player_color_stands_out_on_every_backdrop_color` (:136) | Cada color de jugador contrasta con cada fondo | RNF-05 | Pasa (gate `7000834`) |
| PU-89 | `test_scripts_compile.gd::test_all_source_scripts_compile` (:8) | Todos los `.gd` de `src/` compilan con los avisos como error | RNF-08 | Pasa (gate `7000834`) |
| PU-90 | `test_decision_tracker.gd::test_results_line_shows_the_odds_before_the_last_ko` (:173) | La línea de resultados da la probabilidad de victoria antes del último KO (vacía si no hubo KO) | RF-48 | Pasa (gate `7000834`) |
| PU-91 | `test_device_join.gd::test_pad_disconnect_frees_only_its_slot` (:249) | Al desconectar un mando solo se da de baja su jugador | RF-47 | Pasa (gate `7000834`) |
| PU-92 | `test_fx_look.gd::test_overlay_ignores_mouse_and_focus_and_shows_banners` (:49) | El texto de `CountdownOverlay` muestra `¡YA!` al empezar y `FIN DE RONDA` en `ROUND_END`, sin tomar ratón ni foco | RF-04, RF-15 | Pasa (gate `7000834`) |

Nota. "Pasa (gate `7000834`)" = pasó en el último gate completo en verde (`gut 1961/1961`, 2026-10-21, versión
0.2.0). PU-80 y PU-81 son de la sub-fase P3 (rama `feat/p3-input-map`) y pasaron en la corrida del 2026-10-23
(`tests="1968" failures="0"`). [PENDIENTE: ejecutar todas sobre el tag `v1.0.0` y guardar el reporte en `docs/`].

# Anexo D. Casos de prueba funcionales (CP)

La @tab:cp-resumen recoge los 62 casos de prueba funcionales. Los automáticos son escenarios
`src/debug/scenarios/sc_<nombre>.gd` que corren en el gate: M1 en un proceso sin ventana con
`tools\run_scene.ps1` y M2 con dos o tres procesos en 127.0.0.1 con `tools\run_net_pair.ps1`. Los manuales se
ejecutan sobre el build exportado. El formato completo de la Tabla 26 de la guía está en 6.3 para tres casos de
ejemplo.

Tabla: Casos de prueba funcionales {#tab:cp-resumen}

| ID | Nombre | RF / RNF / HU | Tipo y técnica | Cómo se ejecuta | Estado, versión y fecha |
|---|---|---|---|---|---|
| CP-01 | Unirse a la sala y salir | RF-01 / HU-01 | Funcional, regresión | Automático: `sc_arena_lobby` (M1, semillas 1-3 y 101-105) | Pasa, gate commit 7000834 2026-10-21 |
| CP-02 | Menú de la sala, opciones y controles solo con mando | RF-02, RF-09, RF-10, RNF-06 / HU-02 | Funcional | Automático: `sc_ui_cycle` (M1, semillas 1 y 101-103) | Pasa, gate commit 7000834 2026-10-21 |
| CP-03 | Elegir el nivel y jugar en él | RF-03 / HU-03 | Funcional, partición de equivalencia (aleatorio, en orden, fijo) | Automático: `sc_level_select` (M1, semillas 1 y 2); `sc_maps_smoke` caso `rotation` (M2) | Pasa, gate commit 7000834 2026-10-21 |
| CP-04 | Empezar la partida eliminando a un amigo | RF-04 / HU-04 | Funcional | Automático: `sc_arena_lobby` (M1; paso "eliminar a un amigo para empezar") | Pasa, gate commit 7000834 2026-10-21 |
| CP-05 | Fases de partida y carga sincronizada | RF-04, RNF-03 / HU-04 | Funcional en red, valores límite (tope de carga) | Automático: `sc_match_flow` (M1; M2 `basic`, `late_join`, `load_timeout`) | Pasa, gate commit 7000834 2026-10-21 |
| CP-06 | Menú de la partida de principio a fin | RF-05 / HU-05 | Funcional | Automático: `sc_match_menu` (M1, semillas 1-3; M2 `basic`) | Pasa, gate commit 7000834 2026-10-21 |
| CP-07 | Pausar la partida local | RF-06 / HU-06 | Aceptación | Manual en el build: partida local, Esc en `PLAYING`, comprobar que nada se mueve y que `Seguir` reanuda; en red, comprobar que no pausa | [PENDIENTE: ejecutar en v1.0.0] (P1) |
| CP-08 | Reiniciar la ronda | RF-07 / HU-07 | Aceptación | Manual en el build: menú de partida local > `Reiniciar ronda` | [PENDIENTE: ejecutar en v1.0.0] (P1) |
| CP-09 | Resultados, corona y vuelta a la sala | RF-08, RF-15, RF-40 / HU-08 | Funcional, regresión | Automático: `sc_hud_crown` (M1, semillas 1-3) y `sc_ui_cycle` (3 ciclos sala > partida > resultados > sala) | Pasa, gate commit 7000834 2026-10-21 |
| CP-10 | Cambiar todos los ajustes y guardarlos | RF-09, RF-43 / HU-09 | Funcional | Automático: `sc_options` (M1, semillas 1-3: cambiar y guardar, otro proceso los lee, la pantalla cabe) | Pasa, gate commit 7000834 2026-10-21 |
| CP-11 | Pantalla de controles | RF-10 / HU-10 | Funcional | Automático: `sc_controls_shot` (M1, semillas 1 y 2) | Pasa, gate commit 7000834 2026-10-21 |
| CP-12 | Abrir la pantalla de créditos | RF-11 / HU-11 | Aceptación | Manual en el build: menú principal > `Créditos` | [PENDIENTE: ejecutar en v1.0.0] (P2) |
| CP-13 | Arranque por argumentos y menú clásico | RF-12 / HU-50 | Funcional | Automático: `sc_boot_local` (M1, semillas 1 y 2) y `sc_lobby_flow` (M1; M2 `m3`) | Pasa, gate commit 7000834 2026-10-21 |
| CP-14 | Tabla de knockback por % | RF-13 / HU-12 | Funcional, valores límite (flinch) | Automático: `sc_knockback_sweep` (M1, semillas 1-3) | Pasa, gate commit 7000834 2026-10-21 |
| CP-15 | Golpe validado por el anfitrión | RF-13, RNF-14 / HU-12 | Funcional en red | Automático: `sc_hit_pipeline` (M1, semillas 1-4; M2 `client_attacks`, `host_attacks`, `m3`, `lag`, `forge_late`…) | Pasa, gate commit 7000834 2026-10-21 |
| CP-16 | Zonas de muerte, vidas, reaparición y fin de partida | RF-14, RF-15 / HU-13, HU-14 | Funcional, regresión | Automático: `sc_ko_stocks` (M1, semillas 1 y 2; M2 `client_victim`, `host_victim`, `m3`, `lag`) | Pasa, gate commit 7000834 2026-10-21 |
| CP-17 | HUD con 2, 3 y 4 jugadores | RF-16 / HU-15 | Funcional | Automático: `sc_hud_crown` (M1, semillas 1-3; M2 `host_wins`, `client_wins`, `m3`) | Pasa, gate commit 7000834 2026-10-21 |
| CP-18 | Correr y frenar | RF-17 / HU-16 | Funcional | Automático: `sc_run` (M1, semillas 1-3) | Pasa, gate commit 7000834 2026-10-21 |
| CP-19 | Salto, coyote, buffer y salto aéreo | RF-17, RF-18 / HU-16, HU-17 | Funcional | Automático: `sc_jump` (M1, semilla 1) | Pasa, gate commit 7000834 2026-10-21 |
| CP-20 | Plataformas atravesables | RF-17 / HU-16 | Funcional | Automático: `sc_oneway` y `sc_oneway_stack` (M1, semillas 1-3) | Pasa, gate commit 7000834 2026-10-21 |
| CP-21 | Jab y golpe fuerte | RF-19 / HU-18 | Funcional | Automático: `sc_punch` (M1, semillas 1-3) | Pasa, gate commit 7000834 2026-10-21 |
| CP-22 | Escudo de frente y por la espalda | RF-20 / HU-19 | Funcional, partición (frente / espalda) | Automático: `sc_shield` (M1, semillas 1 y 2; M2 `host_attacks`, `client_attacks`, `lag`) | Pasa, gate commit 7000834 2026-10-21 |
| CP-23 | Apuntado con ratón en 8 direcciones | RF-21 / HU-20 | Funcional | Automático: `sc_aim_punch` (M1, semillas 1-3) | Pasa, gate commit 7000834 2026-10-21 |
| CP-24 | Embestida y arco de enfriamiento | RF-22, RF-16 / HU-21 | Funcional | Automático: `sc_ability_dash` (M1, semillas 1-4, con `_check_cooldown_view`; M2 `user_host`, `user_client`, `lag`, `off`) | Pasa, gate commit 7000834 2026-10-21 |
| CP-25 | Blink | RF-23 / HU-22 | Funcional | Automático: `sc_ability_blink` (M1, semillas 1-3; M2 `user_host`, `user_client`) | Pasa, gate commit 7000834 2026-10-21 |
| CP-26 | Pisotón | RF-24 / HU-23 | Funcional | Automático: `sc_ability_stomp` (M1, semillas 1-3; M2) | Pasa, gate commit 7000834 2026-10-21 |
| CP-27 | Onda de choque | RF-25 / HU-24 | Funcional | Automático: `sc_ability_shockwave` (M1, semillas 1-3; M2) | Pasa, gate commit 7000834 2026-10-21 |
| CP-28 | Ragdoll estable bajo impactos | RF-26 / HU-25 | Funcional, estrés | Automático: `sc_engine_probe`, `sc_ragdoll_drop` y `sc_impulse_stress` (M1) | Pasa, gate commit 7000834 2026-10-21 |
| CP-29 | Armas que caen, se recogen y se lanzan | RF-27 / HU-26 | Funcional | Automático: `sc_weapon_drops` y `sc_weapon_pickup` (M1; M2) | Pasa, gate commit 7000834 2026-10-21 |
| CP-30 | Armas de fuego | RF-28 / HU-27 | Funcional | Automático: `sc_pistol`, `sc_guns` y `sc_guns2` (M1, semillas 1-3; M2) | Pasa, gate commit 7000834 2026-10-21 |
| CP-31 | Espada y lanza | RF-29 / HU-28 | Funcional, valores límite (alcance a 125 px) | Automático: `sc_melee_weapons` (M1, semillas 1-3; M2) | Pasa, gate commit 7000834 2026-10-21 |
| CP-32 | Lanzacohetes, lanzagranadas y propulsor | RF-30 / HU-29 | Funcional | Automático: `sc_rocket`, `sc_grenade` y `sc_thruster` (M1, semillas 1-3; M2) | Pasa, gate commit 7000834 2026-10-21 |
| CP-33 | Director de armas en sus 8 modos | RF-31 / HU-30 | Funcional, partición por modo | Automático: `sc_director` (M1, semillas 1-8, 12-18, 101-103; M2 `basic`, `lag`) | Pasa, gate commit 7000834 2026-10-21 |
| CP-34 | Todos los niveles y el catálogo de mapas | RF-32, RF-35, RNF-03 / HU-31 | Funcional, regresión | Automático: `sc_levels_all` (M1, semillas 1-3; recorre todos los `LevelLoader.LEVELS`, también el 0) y `sc_maps_smoke` (M1, una semilla por tema: 101, 103, 104, 106, 108, 109, 110) | Pasa, gate commit 7000834 2026-10-21 |
| CP-35 | Trampas de los niveles 1 a 5 | RF-33 / HU-32 | Funcional | Automático: `sc_trap_spikes`, `sc_trap_lava`, `sc_trap_saw`, `sc_trap_laser` y `sc_trap_crates` (M1, semillas 1 y 2; M2) | Pasa, gate commit 7000834 2026-10-21 |
| CP-36 | Mecánicas de mapa | RF-34, RF-35 / HU-33 | Funcional | Automático: `sc_mech_platform`, `sc_mech_spin`, `sc_mech_belt`, `sc_mech_ghost`, `sc_mech_crusher`, `sc_mech_pillar`, `sc_mech_sweep` y `sc_mech_pendulum` (M1 en el nivel 200, `LevelLoader.LEVEL_MECH`; M2) | Pasa, gate commit 7000834 2026-10-21 |
| CP-37 | Mecánicas físicas del nivel 201 | RF-35 / HU-34 | Funcional | Automático: `sc_mech_boxes`, `sc_mech_barrels`, `sc_mech_ice` y `sc_mech_chains` (M1, semillas 1 y 2; M2) | Pasa, gate commit 7000834 2026-10-21 |
| CP-38 | Guardián Portero en el nivel 160 | RF-36 / HU-35 | Funcional | Automático: `sc_boss` (M1, semillas 1 y 2; M2 `striker_host`, `striker_client`, `lag`, `striker_host_late`) | Pasa, gate commit 7000834 2026-10-21 |
| CP-39 | Nivel completo 160 de principio a fin en el build | RF-32, RF-36, RF-37 a RF-40, RF-06, RF-07, RF-11 / HU-35 | Aceptación (Tabla 3) | Manual en el exportado: primer arranque con intro, sala, menú, créditos, partida en 160 con música y sonidos, pausa y reinicio, victoria y derrota, ceremonia y vuelta a la sala | [PENDIENTE: ejecutar en v1.0.0] |
| CP-40 | Música de la sala y de la ronda | RF-37 / HU-36 | Aceptación | Manual en el build: escuchar `lobby` en la sala y `play` al empezar la ronda (los escenarios corren sin música salvo `--music`, `music_player.gd:20-23`) | [PENDIENTE: ejecutar en v1.0.0] |
| CP-41 | Sonidos de las acciones | RF-38 / HU-37 | Funcional y aceptación | Automático: `sc_sfx` (M1, qué se pide y cuándo). Manual: escucharlos en el build [PENDIENTE] | Pasa, gate commit 7000834 2026-10-21 (parte automática) |
| CP-42 | Introducción muda y mural | RF-39, RF-41 / HU-38 | Funcional | Automático: `sc_lore_intro` (M1, semilla 1: sin entrada mientras dura, se salta con una tecla, queda vista) | Pasa, gate commit 7000834 2026-10-21 |
| CP-43 | Ceremonia de la corona | RF-40 / HU-39 | Funcional | Automático: `sc_lore_ceremony` (M1, semillas 1 y 2) | Pasa, gate commit 7000834 2026-10-21 |
| CP-44 | Fondo del tema de cada mapa | RF-41 / HU-40 | Funcional | Automático: `sc_maps_smoke` (M1: "fondo del tema" en cada tema) | Pasa, gate commit 7000834 2026-10-21 |
| CP-45 | Final oculto tras 10 victorias | RF-42 / HU-41 | Funcional | Automático: `sc_lore_ending` (M1, semilla 1) | Pasa, gate commit 7000834 2026-10-21 |
| CP-46 | Ajustes que sobreviven al reinicio | RF-43 / HU-09 | Funcional | Automático: `sc_options` semilla 2 (otro proceso encuentra lo guardado) y `sc_ui_cycle` (paso 2, persistencia) | Pasa, gate commit 7000834 2026-10-21 |
| CP-47 | Crear partida y unirse en red | RF-44 / HU-42 | Funcional en red | Automático: `sc_arena_online` (M2 `basic`, `m3`, `crates`, `no_host`, `in_progress`, `version`) y `sc_arena_rooms` (M1) | Pasa, gate commit 7000834 2026-10-21 |
| CP-48 | Buscar partida en la red local | RF-44, RNF-13 / HU-42 | Funcional en red | Automático: `sc_arena_search` (M1, semillas 1 y 101; M2 `found`, `full`, `match`, `version`) | Pasa, gate commit 7000834 2026-10-21 |
| CP-49 | Partida por internet con código | RF-45 / HU-43 | Aceptación | Manual: `sc_eos_room` (fuera del gate: necesita internet y `data/eos/credentials.cfg`) y dos PCs en redes distintas con el build. Antecedente: prueba de Erick del 2026-10-19 (`a4be7e9`) | [PENDIENTE: ejecutar en v1.0.0] |
| CP-50 | Caídas, cierre del anfitrión y versión distinta | RF-46, RNF-11, RNF-13 / HU-44 | Funcional en red | Automático: `sc_net_smoke` (M2 `basic`, `version_mismatch`, `host_leaves`) y `sc_net_drop` (M2 `client_killed`, `host_killed`) | Pasa, gate commit 7000834 2026-10-21 |
| CP-51 | Cuatro jugadores locales y mandos | RF-47 / HU-45 | Funcional | Automático: `sc_input_router`, `sc_device_join` y `sc_pad_drift` (M1) | Pasa, gate commit 7000834 2026-10-21 |
| CP-52 | Teclado leído del Input Map | RF-47 / HU-46 | Funcional | GUT `tests/unit/test_input_map_actions.gd` (7 pruebas) y revisión de Project Settings > Input Map en el editor | Pasa en `.out/gut.xml` 2026-10-23 13:16, sin commit; [PENDIENTE: gate verde con P3 y ejecutar en v1.0.0] |
| CP-53 | Panel de análisis F2 | RF-48 / HU-47 | Funcional | Automático: `sc_decision` (M1, semillas 1 y 101-105; M2 `basic`, `lag`) | Pasa, gate commit 7000834 2026-10-21 |
| CP-54 | Ayuda en pantalla, F3 y teclas de prueba en el exportado | RF-49 / HU-48 | Funcional | Automático: `sc_boot_local` (semilla 2 como el juego exportado) y `sc_ui_style` (M1) | Pasa, gate commit 7000834 2026-10-21 |
| CP-55 | Cámara de grupo, golpes y cámara lenta final | RF-50 / HU-49 | Funcional | Automático: `sc_camera_group`, `sc_hit_feel` y `sc_final_slowmo` (M1; M2) | Pasa, gate commit 7000834 2026-10-21 |
| CP-56 | Coste de la física con 4 stickmen | RNF-02 | Rendimiento | Automático: `sc_perf4` (M1, semilla 1, corre solo) | Pasa, gate commit 7000834 2026-10-21; falló el 2026-10-23 13:16 con media 1,745 ms (DF-27) |
| CP-57 | FPS en el nivel completo | RNF-01 | Rendimiento | Manual: monitor FPS del panel Debugger, nivel 160 con 4 jugadores, 3 repeticiones | [PENDIENTE: ejecutar en v1.0.0] |
| CP-58 | Prueba de humo del exportado | RNF-07 | Instalación | `tools\smoke_build.ps1` (no va en el gate; último verde el 2026-10-18, `docs/STATUS.md:4361-4362`) y arranque en otro PC | [PENDIENTE: ejecutar en v1.0.0] |
| CP-59 | Usabilidad con testers externos | RNF-04 | Usabilidad | Manual: 5 testers, tareas y cuestionario SUS | [PENDIENTE: ejecutar en v1.0.0] |
| CP-60 | Títere frente a jugador real con mala red | RF-44, RNF-12 | Rendimiento en red | Automático: `sc_net_sync` (M2 `basic`, `three`, `lag`, `three_lag`, `basic_late`) | Pasa, gate commit 7000834 2026-10-21 |
| CP-61 | Gate completo: import, lint, formato, GUT, M1 y M2 | RNF-08, RNF-09, RNF-10 | Mantenibilidad, regresión | Automático: `tools\gate.ps1` sin `-Only` ni `-SkipM2`; su última línea va en el commit (`tools/gate.ps1:21-22`, `:40`) | Pasa, gate commit 7000834 2026-10-21 (`Gate: import OK \| lint OK \| fmt OK \| gut 1961/1961 \| M1 262/262 \| M2 176/176`, igual en `76e0963`); el del árbol con P3 (2026-10-23 13:16) falló en `perf4` (DF-27). [PENDIENTE: gate verde sobre v1.0.0] |
| CP-62 | Credenciales de EOS fuera del repositorio | RNF-15 | Seguridad, inspección | Manual: `git ls-files data/eos` debe listar solo `data/eos/credentials.example.cfg`; `.gitignore` debe contener `/data/eos/credentials.cfg` | Pasa en el árbol de trabajo el 2026-10-23 (`git ls-files data/eos` → `data/eos/credentials.example.cfg`; `.gitignore:19`). [PENDIENTE: repetir sobre el tag v1.0.0] |

Nota. "Pasa, gate commit 7000834 2026-10-21" = el escenario pasó en el último gate completo en verde (versión
0.2.0). Los casos manuales y la repetición de todos sobre el build v1.0.0, con quién los ejecuta y su evidencia
E-xx, quedan [PENDIENTE: ejecutar en v1.0.0].

# Anexo E. Matriz de trazabilidad

La @tab:trazabilidad tiene una fila por cada requisito funcional y no funcional (Tabla 30 de la guía). Cada fila va
del requisito a su historia o caso de uso, a su diseño en el capítulo 4 o en el GDD, a la escena o nodo y al script
y función que lo implementan, a sus pruebas unitarias y casos funcionales, y al resultado. El resumen de cobertura
está en 6.7 (@tab:cobertura).

Tabla: Matriz de trazabilidad {#tab:trazabilidad}

| Requisito | HU / CU | Diseño (diagrama, patrón, ADR) | Escena o nodo | Script y función | Prueba unitaria | Caso funcional | Resultado y versión |
|---|---|---|---|---|---|---|---|
| RF-01 | HU-01, CU-01 | @fig:flujo-pantallas; @fig:d6-arbol-main; composición (4.2) | `main.tscn` → `Main/ArenaLobby`, `Main/DeviceJoin`; `Main/World/LevelSlot/Arena` (`ArenaRoom`, `LobbyDoor`) | `main.gd` `open_menu` (:218); `device_join.gd` `_input_arena`; `arena_lobby.gd` `_sync_room`; `arena_room.gd`; `lobby_door.gd` | PU-01, PU-02, PU-03 | CP-01 | Pasa (gate de `7000834`, versión 0.2.0, 2026-10-21) [PENDIENTE: repetir en v1.0.0] |
| RF-02 | HU-02 | @fig:flujo-pantallas; @fig:d3-wf-menu-principal | `Main/UI/LobbyMenu` | `lobby_menu.gd` `open` (:184), `_refresh_entries` (:264); `arena_lobby.gd` `_on_quit` (:1388) | — | CP-02 | Pasa (gate de `7000834`, versión 0.2.0, 2026-10-21) [PENDIENTE: repetir en v1.0.0] |
| RF-03 | HU-03 | @fig:d3-wf-sala; datos como recurso (`LevelDef`) | `Main/ArenaLobby`, `Main/LobbyOptions`; `LevelPreview` sobre la caja `NIVEL` | `arena_lobby.gd` `_on_level_crate` (:990); `level_picker.gd` `pick` (:52); `PlayerRegistry.request_set_color`; `level_preview.gd` | PU-04, PU-05 | CP-03 | Pasa (gate de `7000834`, versión 0.2.0, 2026-10-21) [PENDIENTE: repetir en v1.0.0] |
| RF-04 | HU-04, CU-01 | @fig:estados-juego; máquina de estados (4.2.1) | `Main/RoundFlow`, `Main/FxRig/Overlay` (`CountdownOverlay`) | `arena_lobby.gd` `host_eliminate` (:578), `_host_start_match` (:716); `round_flow.gd` `host_start_match` (:129), `_step_loading` (:200); `arena_lobby.gd` `_refresh_marks` (:923) | PU-06, PU-07, PU-92 | CP-04, CP-05 | Pasa (gate de `7000834`, versión 0.2.0, 2026-10-21) [PENDIENTE: repetir en v1.0.0] |
| RF-05 | HU-05, CU-09 | @fig:d5-estados-menu | `Main/UI/MatchMenu` | `match_menu.gd` `open` (:170), `close` (:181); `main.gd` `_on_match_menu_leave` (:658) | PU-08 | CP-06 | Pasa (gate de `7000834`, versión 0.2.0, 2026-10-21) [PENDIENTE: repetir en v1.0.0] |
| RF-06 | HU-06, CU-09 | @fig:estados-juego (PAUSA, P1); ADR-013 | [PENDIENTE: P1] | [PENDIENTE: P1] | [PENDIENTE: P1] | CP-07, CP-39 | [PENDIENTE: construir y ejecutar en v1.0.0] |
| RF-07 | HU-07, CU-09 | @fig:d5-estados-menu (P1); ADR-013 | [PENDIENTE: P1] | [PENDIENTE: P1] | [PENDIENTE: P1] | CP-08, CP-39 | [PENDIENTE: construir y ejecutar en v1.0.0] |
| RF-08 | HU-08, CU-01 | @fig:estados-juego; @fig:d5-sec-ko; @fig:d3-wf-resultados | `Main/UI/ResultsOverlay` | `results_overlay.gd` `_on_changed` (:219); `round_flow.gd` `_enter_lobby` (:253) | PU-09, PU-10 | CP-09 | Pasa (gate de `7000834`, versión 0.2.0, 2026-10-21) [PENDIENTE: repetir en v1.0.0] |
| RF-09 | HU-09, HU-30, CU-04 | @fig:d5-sec-opcion; @fig:d3-wf-opciones | `OptionsScreen` (`Options`) dentro de cada menú | `options.gd` `_step` (:296), `_save_if_dirty` (:320); `Settings.set_value` | PU-11 | CP-10, CP-02 | Pasa (gate de `7000834`, versión 0.2.0, 2026-10-21) [PENDIENTE: repetir en v1.0.0] |
| RF-10 | HU-10, HU-46 | @fig:d3-wf-controles; ADR-012 | `ControlsScreen` dentro de `Options` | `controls_screen.gd`; `KeyboardInputProvider.get_action_keys` (:82) | PU-12 | CP-11, CP-02 | Pasa (gate de `7000834`, versión 0.2.0, 2026-10-21) [PENDIENTE: repetir en v1.0.0] |
| RF-11 | HU-11, CU-10 | @fig:d3-wf-creditos (P2) | [PENDIENTE: P2] | [PENDIENTE: P2] | [PENDIENTE: P2] | CP-12, CP-39 | [PENDIENTE: construir y ejecutar en v1.0.0] |
| RF-12 | HU-50 | @fig:c4-componentes (`CmdArgs`); @fig:flujo-pantallas | `Main/UI/MainMenu`, `Main/UI/Lobby` | `main.gd` `start_from_args` (:194); `CmdArgs` | PU-13 | CP-13 | Pasa (gate de `7000834`, versión 0.2.0, 2026-10-21) [PENDIENTE: repetir en v1.0.0] |
| RF-13 | HU-12, CU-01, CU-03 | @fig:d5-sec-golpe; @fig:d5-clases-jugador | `Main/CombatAuthority` | `knockback.gd` `compute` (:45), `resolve` (:98); `combat_authority.gd` `_host_commit` (:713) | PU-14, PU-15, PU-16 | CP-14, CP-15 | Pasa (gate de `7000834`, versión 0.2.0, 2026-10-21) [PENDIENTE: repetir en v1.0.0] |
| RF-14 | HU-13, CU-01 | @fig:d5-sec-ko; @fig:estados-jugador (vida) | `Main/MatchReferee`, `Main/SpawnManager` | `match_referee.gd` `_report_own_kos` (:201), `_host_ko` (:291), `_host_respawn_due` (:435); `match_rules.gd` `pick_farthest_spawn` (:101) | PU-17, PU-18, PU-19, PU-20, PU-21, PU-22, PU-23 | CP-16 | Pasa (gate de `7000834`, versión 0.2.0, 2026-10-21) [PENDIENTE: repetir en v1.0.0] |
| RF-15 | HU-08, HU-14, CU-01 | @fig:estados-juego; @fig:d5-sec-ko | `Main/MatchReferee`, `Main/RoundFlow` | `match_rules.gd` `pick_time_winner` (:61); `match_referee.gd` `host_step` (:348); `CountdownOverlay` (`TEXT_ROUND_END`) | PU-24, PU-25, PU-26, PU-27, PU-92 | CP-16, CP-09 | Pasa (gate de `7000834`, versión 0.2.0, 2026-10-21) [PENDIENTE: repetir en v1.0.0] |
| RF-16 | HU-15, CU-01 | Observador (4.2.3); @fig:d3-wf-hud | `Main/UI/Hud`; `Main/AbilityAuthority/AbilityCooldownView` | `hud.gd` `rebuild` (:330), `_on_percent_changed` (:408), `_on_stocks_changed` (:404); `ability_cooldown_view.gd` | PU-28 | CP-17, CP-24 | Pasa (gate de `7000834`, versión 0.2.0, 2026-10-21) [PENDIENTE: repetir en v1.0.0] |
| RF-17 | HU-16 | @fig:estados-jugador (salto); estrategia (4.2.5) | `Main/World/Players/P<id>_L<vida>` (`Stickman`) | `jump.gd` `update` (:30); `Locomotion` | PU-29, PU-30 | CP-18, CP-19, CP-20 | Pasa (gate de `7000834`, versión 0.2.0, 2026-10-21) [PENDIENTE: repetir en v1.0.0] |
| RF-18 | HU-17 | @fig:estados-jugador (`AIR_JUMP`) | Igual | `jump.gd` `update` (:30); señal `Stickman.jumped(air)` | PU-31 | CP-19 | Pasa (gate de `7000834`, versión 0.2.0, 2026-10-21) [PENDIENTE: repetir en v1.0.0] |
| RF-19 | HU-18, CU-03 | @fig:estados-jugador (ataque); @fig:d5-sec-golpe | Igual | `attack_controller.gd` `update` (:104), `_pick` (:358) | PU-32, PU-33 | CP-21 | Pasa (gate de `7000834`, versión 0.2.0, 2026-10-21) [PENDIENTE: repetir en v1.0.0] |
| RF-20 | HU-19 | @fig:estados-jugador (escudo) | Igual (`ShieldView`) | `shield_controller.gd` `update` (:42); `Stickman.is_shield_blocking` (:531); `CombatAuthority._decide` (:833) | PU-34, PU-35 | CP-22 | Pasa (gate de `7000834`, versión 0.2.0, 2026-10-21) [PENDIENTE: repetir en v1.0.0] |
| RF-21 | HU-20 | @fig:d5-clases-jugador (`InputRouter`); estrategia (4.2.5) | `Main/InputRouter` | `input_router.gd`; `KeyboardInputProvider.poll` (:114); `GamepadInputProvider.poll` (:36) | PU-36 | CP-23 | Pasa (gate de `7000834`, versión 0.2.0, 2026-10-21) [PENDIENTE: repetir en v1.0.0] |
| RF-22 | HU-21, CU-02 | @fig:estados-jugador (habilidad); método plantilla (4.2.5) | `Main/AbilityAuthority` | `ability_dash.gd`; `ability_controller.gd` `_try_use` (:288); `AbilityAuthority.can_use_now` (:144) | PU-37, PU-38 | CP-24 | Pasa (gate de `7000834`, versión 0.2.0, 2026-10-21) [PENDIENTE: repetir en v1.0.0] |
| RF-23 | HU-22 | @fig:d5-sec-blink; método plantilla (4.2.5) | Igual | `ability_blink.gd` `prepare` (:44), `start` (:62); `Stickman.teleport` (:1398) | PU-39, PU-38 | CP-25 | Pasa (gate de `7000834`, versión 0.2.0, 2026-10-21) [PENDIENTE: repetir en v1.0.0] |
| RF-24 | HU-23 | @fig:estados-jugador (habilidad); método plantilla (4.2.5) | Igual | `ability_stomp.gd` | PU-40, PU-38 | CP-26 | Pasa (gate de `7000834`, versión 0.2.0, 2026-10-21) [PENDIENTE: repetir en v1.0.0] |
| RF-25 | HU-24 | @fig:estados-jugador (habilidad); método plantilla (4.2.5) | Igual | `ability_shockwave.gd` | PU-41, PU-38 | CP-27 | Pasa (gate de `7000834`, versión 0.2.0, 2026-10-21) [PENDIENTE: repetir en v1.0.0] |
| RF-26 | HU-25 | @fig:d6-arbol-stickman; ADR-002, ADR-003, ADR-004, ADR-010 | `P<id>_L<vida>` (11 `Segment`, 10 `PinJoint2D`) | `stickman.gd` `create` (:185); `StickmanBuilder.build_segments`, `build_joints` | PU-42 | CP-28 | Pasa (gate de `7000834`, versión 0.2.0, 2026-10-21) [PENDIENTE: repetir en v1.0.0] |
| RF-27 | HU-26, CU-07 | @fig:actividad-core; @tab:capas (`pickup`) | `Main/WeaponAuthority`, `Main/World/Entities` | `weapon_authority.gd` `host_spawn_weapon` (:561), `request_pickup` (:664), `request_throw` (:645); `WeaponSpawner` | PU-43, PU-44, PU-45 | CP-29 | Pasa (gate de `7000834`, versión 0.2.0, 2026-10-21) [PENDIENTE: repetir en v1.0.0] |
| RF-28 | HU-27, CU-07 | @fig:d5-clases-2 (`WeaponData`); datos como recurso | `Main/WeaponAuthority/ShotFx` | `weapon_authority.gd`; `Hitscan`; `data/weapons/*.tres` | PU-46 | CP-30 | Pasa (gate de `7000834`, versión 0.2.0, 2026-10-21) [PENDIENTE: repetir en v1.0.0] |
| RF-29 | HU-28, CU-07 | @fig:d5-clases-2 (`WeaponData`); datos como recurso | `Main/WeaponAuthority` | `weapon_authority.gd` `host_can_use_attack` (:505); `WeaponData.melee_attack_id` | PU-47 | CP-31 | Pasa (gate de `7000834`, versión 0.2.0, 2026-10-21) [PENDIENTE: repetir en v1.0.0] |
| RF-30 | HU-29, CU-07 | @fig:d5-clases-2 (`WeaponData`); datos como recurso | `Main/WeaponAuthority/ProjectileAuthority` | `ProjectileAuthority`; `Explosion` | PU-48 | CP-32 | Pasa (gate de `7000834`, versión 0.2.0, 2026-10-21) [PENDIENTE: repetir en v1.0.0] |
| RF-31 | HU-30, CU-07, CU-11 | @fig:c4-componentes; @fig:actividad-core | `Main/WeaponAuthority/WeaponDirectorNode` | `weapon_director_node.gd` `host_attempt` (:125); `weapon_director.gd` `decide` (:166) | PU-49, PU-50 | CP-33 | Pasa (gate de `7000834`, versión 0.2.0, 2026-10-21) [PENDIENTE: repetir en v1.0.0] |
| RF-32 | HU-31, CU-08 | @fig:d6-escenas; composición (4.2.4); datos como recurso (`LevelDef`) | `Main/World/LevelSlot/Level`; `src/levels/level_0N.tscn` | `level_loader.gd` `load_level` (:138), `make_level` (:99); `LevelBuilder.build`; `Level.validate` (:242) | PU-51, PU-05 | CP-34, CP-39 | Pasa lo automático (gate de `7000834`); [PENDIENTE: CP-39 en v1.0.0] |
| RF-33 | HU-32 | @fig:d5-clases-2 (`Trap`); método plantilla | `…/Level/Trap<n>`, `Main/TrapAuthority` | `trap.gd`; `trap_lava.gd`; `trap_saw.gd`; `trap_laser.gd`; `trap_crate.gd`; `CrateAuthority` | PU-52, PU-53, PU-54 | CP-35 | Pasa (gate de `7000834`, versión 0.2.0, 2026-10-21) [PENDIENTE: repetir en v1.0.0] |
| RF-34 | HU-33 | @fig:d5-clases-2 (`Trap`); método plantilla | Igual | `mech_platform.gd`, `mech_conveyor.gd`, `mech_ghost.gd`, `mech_crusher.gd`, `mech_pillar.gd`, `mech_sweep_laser.gd`, `mech_pendulum.gd` | PU-55, PU-56, PU-57 | CP-36 | Pasa (gate de `7000834`, versión 0.2.0, 2026-10-21) [PENDIENTE: repetir en v1.0.0] |
| RF-35 | HU-34 | @fig:d5-clases-2 (`MechProp`); @tab:capas | `src/levels/level_mech2.tscn`, `level_mech.tscn`, `level_test.tscn` | `mech_boxes.gd`, `mech_barrel.gd`, `mech_ice.gd`, `mech_chain.gd`, `mech_hang.gd`; `BoxAuthority`, `PropAuthority`; `LevelLoader.TEST_LEVELS` | PU-58 | CP-37, CP-36, CP-34 | Pasa (gate de `7000834`, versión 0.2.0, 2026-10-21) [PENDIENTE: repetir en v1.0.0] |
| RF-36 | HU-35, CU-08 | @fig:estados-jefe; @fig:mapa-nivel | `…/Level/Trap<n>` (guardián), `Main/TrapAuthority/PropAuthority` | `mech_boss.gd` `is_active_at` (:101), `is_stunned_at` (:46); `prop_authority.gd` `host_damage` (:257), `host_wake_bosses` (:293) | PU-59, PU-60, PU-61 | CP-38, CP-39 | Pasa lo automático (gate de `7000834`); [PENDIENTE: CP-39 en v1.0.0] |
| RF-37 | HU-36 | @fig:estados-juego (pista por fase); observador | `Main/MusicPlayer/Voice` | `music_player.gd` `track_for_phase` (:76); `MusicSynth` | PU-62 | CP-40, CP-39 | Pasa lo automático (gate de `7000834`); [PENDIENTE: CP-40, CP-39 en v1.0.0] |
| RF-38 | HU-37 | Observador (señales `jumped`, `player_despawned`) | `Main/SfxPlayer/Voice0` … `Voice11` | `sfx_player.gd` `play` (:181); `HitFeel`; `SfxLibrary`, `SfxGuns`, `SfxTraps`, `AbilitySfx` | PU-63, PU-64 | CP-41, CP-39 | Pasa lo automático (gate de `7000834`); [PENDIENTE: CP-39 en v1.0.0] |
| RF-39 | HU-38 | @fig:flujo-pantallas; @fig:d3-wf-intro | `Main/UI/IntroOverlay` | `arena_lobby.gd` `should_show_intro` (:429), `show_intro` (:440), `_on_intro_closed` (:450); `intro_overlay.gd` `skip` (:704) | PU-65, PU-66 | CP-42, CP-39 | Pasa lo automático (gate de `7000834`); [PENDIENTE: CP-39 en v1.0.0] |
| RF-40 | HU-39 | @fig:d5-sec-ko; @fig:d3-wf-resultados | `Main/UI/ResultsOverlay` (`CeremonySlot/Ceremony`); nodo `Crown` | `results_overlay.gd` `_start_ceremony` (:179); `match_referee.gd` `host_update_crown` (:496) | PU-67, PU-68 | CP-43, CP-09, CP-39 | Pasa lo automático (gate de `7000834`); [PENDIENTE: CP-39 en v1.0.0] |
| RF-41 | HU-40 | @fig:d6-arbol-main (`Backdrop`) | `CrownLoop` (sala local); `Main/FxRig/Backdrop/ThemeStory` | `crown_loop.gd`; `theme_story.gd` | PU-69 | CP-44, CP-42 | Pasa (gate de `7000834`, versión 0.2.0, 2026-10-21) [PENDIENTE: repetir en v1.0.0] |
| RF-42 | HU-41 | @fig:flujo-pantallas; @fig:d3-wf-final | `Main/UI/EndingOverlay`; `Main/ArenaLobby/LoreProgress` | `arena_lobby.gd` `show_ending` (:469), `_on_ending_crate` (:501); `LoreProgress` (señal `ending_due`) | PU-70, PU-66 | CP-45 | Pasa (gate de `7000834`, versión 0.2.0, 2026-10-21) [PENDIENTE: repetir en v1.0.0] |
| RF-43 | HU-09, CU-04 | @fig:d5-sec-opcion; @tab:persistencia | `user://settings.cfg` | `settings.gd` `boot` (:144), `save` (:176), `reread` (:162) | PU-71, PU-72, PU-11, PU-50, PU-66 | CP-46, CP-10 | Pasa (gate de `7000834`, versión 0.2.0, 2026-10-21) [PENDIENTE: repetir en v1.0.0] |
| RF-44 | HU-42, CU-05 | @fig:c4-contexto; @fig:d5-estados-red; ADR-005, ADR-006 | `Main/ArenaLobby/LanDiscovery`, `Main/UI/JoinOverlay` | `arena_lobby.gd` `_host_from_box` (:1288), `_search_from_box` (:1259), `_on_join_ip_crate` (:1038); `NetManager.host` (:149), `join` (:166); `RagdollRelay` y `StickmanPuppet` (títeres de los jugadores de otro PC) | PU-73, PU-74 | CP-47, CP-48, CP-60 | Pasa (gate de `7000834`, versión 0.2.0, 2026-10-21) [PENDIENTE: repetir en v1.0.0] |
| RF-45 | HU-43, CU-06 | @fig:c4-contenedores; ADR-008 | `Main/ArenaLobby/EosRoom`, `Main/UI/CodeOverlay` | `arena_lobby.gd` `_on_internet_crate` (:1054); `EosRoom`, `EosService`, `EosTransport`; `NetManager.use_transport` (:183) | PU-75, PU-76 | CP-49 | Pasa lo automático (gate de `7000834`); [PENDIENTE: CP-49 en v1.0.0] |
| RF-46 | HU-44, CU-05 | @fig:d5-estados-red; ADR-006 | `Main/ConnectionMarks` | `net_manager.gd` `leave` (:191); `SilenceWatch`; `arena_lobby.gd` `_on_session_ended` (:672) | PU-77, PU-78, PU-79 | CP-50 | Pasa (gate de `7000834`, versión 0.2.0, 2026-10-21) [PENDIENTE: repetir en v1.0.0] |
| RF-47 | HU-45, HU-46, CU-02 | @tab:input-map; estrategia (4.2.5); ADR-012 | `Main/InputRouter`, `Main/DeviceJoin`; `project.godot` `[input]` | `input_router.gd` `bind_device` (:109); `KeyboardInputProvider.get_action_keys` (:82), `poll` (:114); `GamepadInputProvider`; `PadCalibration`; `DeviceJoin` (mando desconectado) | PU-80, PU-81, PU-82, PU-83, PU-91 | CP-51, CP-52 | Pasa (gate de `7000834`, versión 0.2.0, 2026-10-21) [PENDIENTE: repetir en v1.0.0] |
| RF-48 | HU-47, CU-11 | @fig:c4-componentes (`DecisionTracker`) | `Main/UI/AnalysisPanel`, `Main/DecisionTracker`, `Main/UI/ResultsOverlay` | `analysis_panel.gd`; `debug_input.gd` (`KEY_ANALYSIS`); `decision_tracker.gd` `get_results_line` (:208) | PU-84, PU-90 | CP-53 | Pasa (gate de `7000834`, versión 0.2.0, 2026-10-21) [PENDIENTE: repetir en v1.0.0] |
| RF-49 | HU-48 | @fig:d6-arbol-main | `Main/UI/DebugOverlay`, `Main/UI/NetDebugOverlay` | `debug_overlay.gd` (`PLAYER_HELP`); `net_debug_overlay.gd`; `DebugInput.test_tools_enabled` | — | CP-54 | Pasa (gate de `7000834`, versión 0.2.0, 2026-10-21) [PENDIENTE: repetir en v1.0.0] |
| RF-50 | HU-49 | @fig:c4-componentes; observador | `Main/CameraRig`, `Main/FxRig`, `Main/HitFeel`; autoload `GameFeel` | `camera_rig.gd`; `hit_feel.gd`; `game_feel.gd` | PU-85, PU-86, PU-87 | CP-55 | Pasa (gate de `7000834`, versión 0.2.0, 2026-10-21) [PENDIENTE: repetir en v1.0.0] |
| RNF-01 | — | @fig:c4-contenedores (D3D12) | `main.tscn` con el mapa 160 (`data/maps/boss/la_puerta_del_castillo.tres`) | Panel Debugger > Monitors (FPS) | — | CP-57 | [PENDIENTE: CP-57 en v1.0.0] |
| RNF-02 | — | ADR-002 | `main.tscn` | `src/debug/scenarios/sc_perf4.gd` | — | CP-56 | Pasa (gate de `7000834`, versión 0.2.0, 2026-10-21) [PENDIENTE: repetir en v1.0.0] |
| RNF-03 | — | @fig:d6-escenas | `Main/World/LevelSlot` | `level_loader.gd` `load_level`; `sc_levels_all.gd` | — | CP-34, CP-05 | Pasa (gate de `7000834`, versión 0.2.0, 2026-10-21) [PENDIENTE: repetir en v1.0.0] |
| RNF-04 | — | @fig:flujo-pantallas | Build completo | — | — | CP-59 | [PENDIENTE: CP-59 en v1.0.0] |
| RNF-05 | — | GDD 2.7.2 (paleta) | `Main/UI` | `src/ui/ui_theme.gd` | PU-88 | — | Pasa (gate de `7000834`, versión 0.2.0, 2026-10-21) [PENDIENTE: repetir en v1.0.0] |
| RNF-06 | — | @fig:d5-estados-menu | `Main/UI/MatchMenu`, `Main/UI/LobbyMenu`, `Options` | `options.gd`, `match_menu.gd`, `lobby_menu.gd` | — | CP-02 | Pasa (gate de `7000834`, versión 0.2.0, 2026-10-21) [PENDIENTE: repetir en v1.0.0] |
| RNF-07 | — | @fig:c4-contenedores | `super-stick-brawl.exe` | `tools/export.ps1`, `tools/smoke_build.ps1` | — | CP-58 | [PENDIENTE: CP-58 en v1.0.0] |
| RNF-08 | — | ADR-001 | `project.godot` (`[debug]`) | `tests/unit/test_scripts_compile.gd` | PU-89 | CP-61 | Pasa (gate de `7000834`, versión 0.2.0, 2026-10-21) [PENDIENTE: repetir en v1.0.0] |
| RNF-09 | — | @tab:d7-lint | — | `tools/check_rules.ps1`, `tools/fmt.ps1` | — | CP-61 | Pasa (gate de `7000834`, versión 0.2.0, 2026-10-21) [PENDIENTE: repetir en v1.0.0] |
| RNF-10 | — | ADR-001, ADR-007 | — | `tools/gate.ps1` | — | CP-61 | Pasa (gate de `7000834`, versión 0.2.0, 2026-10-21) [PENDIENTE: repetir en v1.0.0] |
| RNF-11 | — | @fig:d5-estados-red; ADR-006 | Autoload `NetManager` | `silence_watch.gd` `advance`; `net_manager.gd` `_drop_silent_peers` | PU-77 | CP-50 | Pasa (gate de `7000834`, versión 0.2.0, 2026-10-21) [PENDIENTE: repetir en v1.0.0] |
| RNF-12 | — | ADR-005 | `StickmanPuppet` | `puppet_driver.gd`; `interp_delay.gd`; `ragdoll_relay.gd` | — | CP-60 | Pasa (gate de `7000834`, versión 0.2.0, 2026-10-21) [PENDIENTE: repetir en v1.0.0] |
| RNF-13 | — | @fig:d5-estados-red | Autoload `NetManager` | `net_manager.gd` `_handle_welcome` | PU-79 | CP-50, CP-48 | Pasa (gate de `7000834`, versión 0.2.0, 2026-10-21) [PENDIENTE: repetir en v1.0.0] |
| RNF-14 | — | @fig:d5-sec-golpe; @fig:d5-sec-blink | `Main/CombatAuthority`, `Main/AbilityAuthority` | `combat_authority.gd` `_find_discard_reason`; `ability_authority.gd` `_find_denial` | PU-33, PU-38 | CP-15 | Pasa (gate de `7000834`, versión 0.2.0, 2026-10-21) [PENDIENTE: repetir en v1.0.0] |
| RNF-15 | — | ADR-008 | `.gitignore` | `eos_service.gd` | — | CP-62 | Pasa (gate de `7000834`, versión 0.2.0, 2026-10-21) [PENDIENTE: repetir en v1.0.0] |
| RNF-16 | — | @tab:persistencia | `user://settings.cfg` | `settings.gd` `_parse_file`, `clean_text`, `sanitize` | PU-72 | — | Pasa (gate de `7000834`, versión 0.2.0, 2026-10-21) [PENDIENTE: repetir en v1.0.0] |

Nota. Las rutas de script son relativas a la carpeta de su sistema en `src/` (por ejemplo, `match_menu.gd` es
`src/ui/match_menu.gd`). RF-06, RF-07 y RF-11 son de las sub-fases P1 y P2, sin construir el 2026-10-23.
