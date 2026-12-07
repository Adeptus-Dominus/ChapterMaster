/// @self Struct.PlanetData
function PlanetCombatTurnEndMatrix(_p_data) constructor {
    planet_data = _p_data;

    static sisters_targeting = {
        target_order : [
            {
                faction : eFACTION.PLAYER,
                conditions : {
                    player_war : true,
                    attacker_owns_planet : true,
                },
            },
            eFACTION.CHAOS,
            eFACTION.TYRANIDS,
            eFACTION.HERETICS,
            eFACTION.NECRONS,
            eFACTION.ORK,
            eFACTION.TAU,
        ],
        attack_pdf : {
            after : eFACTION.ORK,
            when : [
                eFACTION.PLAYER,
                eFACTION.TAU,
            ],
        },
    };

    static ork_targeting = {
        target_order : [
            {
                select : "random",
                set : [
                    eFACTION.IMPERIUM,
                    eFACTION.ECCLESIARCHY,
                    eFACTION.CHAOS,
                    eFACTION.HERETICS,
                    eFACTION.ELDAR,
                    eFACTION.TAU,
                ],
            },
            eFACTION.PLAYER,
        ],
    };

    static heretic_targeting = {
        target_order : [
            eFACTION.IMPERIUM,
            {
                select : "largest",
                set : [
                    eFACTION.ECCLESIARCHY,
                    eFACTION.ELDAR,
                    eFACTION.TAU,
                    eFACTION.ORK,
                ],
            },
            eFACTION.TYRANIDS,
            eFACTION.PLAYER,
        ],
    };

    static chaos_targeting = {
        target_order : [
            eFACTION.PLAYER,
            eFACTION.IMPERIUM,
            {
                select : "largest",
                set : [
                    eFACTION.ECCLESIARCHY,
                    eFACTION.ELDAR,
                    eFACTION.TAU,
                    eFACTION.ORK,
                ],
            },
            eFACTION.TYRANIDS,
        ],
    };

    static tau_targeting = {
        target_order : [
            eFACTION.TYRANIDS,
            {
                faction : eFACTION.PLAYER,
                conditions : {
                    player_war : true,
                    attacker_owns_planet : false,
                },
            },
            eFACTION.ECCLESIARCHY,
            eFACTION.IMPERIUM,
            {
                select : "largest",
                set : [
                    eFACTION.ORK,
                    eFACTION.CHAOS,
                    eFACTION.HERETICS,
                ],
            },
        ],
    };

    static tyranid_targeting = {
        target_order : [
            {
                select : "random",
                set : [
                    eFACTION.ECCLESIARCHY,
                    eFACTION.ELDAR,
                    eFACTION.TAU,
                    eFACTION.IMPERIUM,
                    eFACTION.ORK,
                    eFACTION.CHAOS,
                    eFACTION.HERETICS,
                    eFACTION.PLAYER,
                    eFACTION.MECHANICUS,
                ],
            },
        ],
    };

    static necron_targeting = {
        target_order : [
            {
                select : "random",
                set : [
                    eFACTION.ECCLESIARCHY,
                    eFACTION.ELDAR,
                    eFACTION.TAU,
                    eFACTION.IMPERIUM,
                    eFACTION.ORK,
                    eFACTION.CHAOS,
                    eFACTION.HERETICS,
                    eFACTION.PLAYER,
                    eFACTION.MECHANICUS,
                ],
            },
        ],
    };

    static _target_matrix = array_create(eFACTION._COUNT);
    _target_matrix[eFACTION.ECCLESIARCHY] = sisters_targeting;
    _target_matrix[eFACTION.ORK] = ork_targeting;
    _target_matrix[eFACTION.HERETICS] = heretic_targeting;
    _target_matrix[eFACTION.CHAOS] = chaos_targeting;
    _target_matrix[eFACTION.TAU] = tau_targeting;
    _target_matrix[eFACTION.TYRANIDS] = tyranid_targeting;
    _target_matrix[eFACTION.NECRONS] = necron_targeting;

    static pdf_attack_calc = function(_attacker, _matrix) {
        if (planet_data.pdf <= 0) {
            return eFACTION.NONE;
        }
        if (!array_contains(_matrix.when, planet_data.current_owner)) {
            return eFACTION.NONE;
        }
        if (planet_data.current_owner == eFACTION.PLAYER && obj_controller.faction_status[_attacker] != "War") {
            return eFACTION.NONE;
        }
        return eCOMBAT_TARGET.PDF;
    };

    static validate_conditions = function(_attacker, _target, _conditions) {
        if (struct_exists(_conditions, "player_war")) {
            var _at_war = obj_controller.faction_status[_attacker] == "War";
            if (_at_war != _conditions.player_war) {
                return false;
            }
        }
        if (struct_exists(_conditions, "planet_owned")) {
            var _target_owns_planet = planet_data.current_owner == _target;
            if (_target_owns_planet != _conditions.planet_owned) {
                return false;
            }
        }
        // Separate from planet_owned so a condition can ask about the attacker's ownership.
        if (struct_exists(_conditions, "attacker_owns_planet")) {
            var _attacker_owns_planet = planet_data.current_owner == _attacker;
            if (_attacker_owns_planet != _conditions.attacker_owns_planet) {
                return false;
            }
        }
        return true;
    };

    static calc_attack_target = function(_faction) {
        var _targeting_matrix = _target_matrix[_faction];
        var _target = eFACTION.NONE;
        var _pdf_targeting = struct_exists(_targeting_matrix, "attack_pdf");
        var _target_order = _targeting_matrix.target_order;

        for (var i = 0; i < array_length(_target_order); i++) {
            var _targ = _target_order[i];

            if (is_struct(_targ)) {
                if (struct_exists(_targ, "select")) {
                    switch (_targ.select) {
                        case "largest":
                            _target = planet_data.largest_force(_targ.set).faction;
                            break;
                        case "random":
                            var _set = variable_clone(_targ.set);
                            _set = array_shuffle(_set);
                            for (var f = 0; f < array_length(_set); f++) {
                                var _candidate = _set[f];
                                if (planet_data.planet_forces[_candidate] > 0) {
                                    _target = _candidate;
                                    break;
                                }
                            }
                            break;
                        case "owner":
                            var _owner = planet_data.current_owner;
                            if (_owner != eFACTION.NONE && planet_data.planet_forces[_owner] > 0) {
                                _target = _owner;
                            }
                            break;
                    }
                } else if (struct_exists(_targ, "faction")) {
                    _target = _targ.faction;
                }

                if (_target != eFACTION.NONE && struct_exists(_targ, "conditions")) {
                    if (!validate_conditions(_faction, _target, _targ.conditions)) {
                        _target = eFACTION.NONE;
                    }
                }

                if (_target != eFACTION.NONE && _target != eCOMBAT_TARGET.PDF && planet_data.planet_forces[_target] <= 0) {
                    _target = eFACTION.NONE;
                }
            } else if (planet_data.planet_forces[_targ] > 0) {
                _target = _targ;
            }

            if (_pdf_targeting && _targ == _targeting_matrix.attack_pdf.after) {
                var _pdf_target = pdf_attack_calc(_faction, _targeting_matrix.attack_pdf);
                if (_pdf_target != eFACTION.NONE) {
                    _target = _pdf_target;
                }
            }

            if (_target != eFACTION.NONE) {
                break;
            }
        }

        // The player can use a friendly PDF as cover. Chaos always targets the player directly.
        if (_target == eFACTION.PLAYER && _faction != eFACTION.CHAOS && planet_data.pdf_will_support_player()) {
            _target = eCOMBAT_TARGET.PDF;
        }

        return _target;
    };
}

/// @desc Runs the end-turn automated combat for the planet in the current PlanetData scope.
/// @self Struct.PlanetData
function planet_end_turn_combat() {
    var _garrison_force = garrisons.garrison_force;
    var _matrix = new PlanetCombatTurnEndMatrix(self);

    var stop = 0;

    var present_forces = [];
    for (var i = 0; i < array_length(planet_forces); i++) {
        if (planet_forces[i] > 0) {
            array_push(present_forces, i);
        }
    }

    if (array_length(present_forces) == 1 && !pdf) {
        // if there is only one faction with present forces the planet belongs ot that faction
        set_new_owner(present_forces[0]);
        stop = 1;
        return;
    } else if ((planet_forces[eFACTION.PLAYER] <= 0) && (planet_forces[eFACTION.ORK] > 0)) {
        //orks prevail  over other factions
        if (current_owner == eFACTION.IMPERIUM || current_owner == eFACTION.ELDAR) {
            set_new_owner(eFACTION.ORK);
        }
    }
    if (!stop) {
        stop = continue_to_planet_battle(stop);
        if (stop) {
            return;
        }
    }
    var guard_score = 0;
    var pdf_score = 0;

    var guard_attack = eFACTION.NONE;
    var pdf_attack = eFACTION.NONE;
    var ork_attack = eFACTION.NONE;
    var tau_attack = eFACTION.NONE;
    var heretics_attack = eFACTION.NONE;
    var chaos_attack = eFACTION.NONE;
    var tyranids_attack = eFACTION.NONE;
    var necrons_attack = eFACTION.NONE;
    var sisters_attack = eFACTION.NONE;

    var traitors_score = planet_forces[eFACTION.HERETICS];
    var chaos_score = chaos_forces;
    var tyranids_score = planet_forces[eFACTION.TYRANIDS];
    var necrons_score = planet_forces[eFACTION.NECRONS];
    var sisters_score = planet_forces[eFACTION.ECCLESIARCHY];

    if ((planet_forces[eFACTION.TYRANIDS] > 0) && (stop != 1) && (current_owner != eFACTION.TYRANIDS)) {
        if (planet_forces[eFACTION.TYRANIDS] >= 5) {
            tyranids_score = 7;
        }
    }
    var pdf_with_player = pdf_will_support_player();
    var pdf_loss_reduction = pdf_loss_reduction_calc(); //redues man loss from battle loss if higher defences

    if (!stop) {
        guard_score = guard_score_calc();
    }
    if ((guardsmen > 0) && (stop != 1)) {
        guard_score = guard_score_calc();
        guard_attack = guard_attack_matrix();

        if (guard_attack == eFACTION.TYRANIDS) {
            tyranids_score = planet_forces[eFACTION.TYRANIDS];
        }
        // Tend to prioritize traitors > Orks > Tau
        // Eldar don't get into pitched battles so nyuck nyuck nyuck
    }
    if (pdf > 0 && !stop) {
        try {
            if (pdf_with_player && _garrison_force) {
                //if player supports give garrisons bonus
                pdf_score = determine_pdf_defence(pdf, garrisons, fortification_level)[0];
            } else {
                pdf_score = determine_pdf_defence(pdf,, fortification_level)[0];
            }
        } catch (_exception) {
            LOGGER.error($"planet_data = {planet_data}");
            LOGGER.error($"planet = {planet}");
            ERROR_HANDLER.handle_exception(_exception);
        }
        pdf_attack = pdf_attack_matrix();
    }

    if ((planet_forces[eFACTION.ECCLESIARCHY] > 0) && (stop != 1)) {
        // THEY MARCH FOR THE ECCLESIARCHY
        sisters_attack = _matrix.calc_attack_target(eFACTION.ECCLESIARCHY);
    }

    if ((planet_forces[eFACTION.ORK] > 0) && (stop != 1)) {
        ork_attack = _matrix.calc_attack_target(eFACTION.ORK);
    }

    if ((planet_forces[eFACTION.HERETICS] > 0) && (stop != 1)) {
        heretics_attack = _matrix.calc_attack_target(eFACTION.HERETICS);
    }
    if ((chaos_forces > 0) && (stop != 1)) {
        chaos_attack = _matrix.calc_attack_target(eFACTION.CHAOS);
    }

    if ((planet_forces[eFACTION.TAU] > 0) && (stop != 1)) {
        tau_attack = _matrix.calc_attack_target(eFACTION.TAU);
    }

    if (((planet_forces[eFACTION.TYRANIDS] >= 3) || (guard_attack == eFACTION.TYRANIDS)) && (stop != 1)) {
        tyranids_attack = _matrix.calc_attack_target(eFACTION.TYRANIDS);
    }

    if ((planet_forces[eFACTION.NECRONS] > 0) && (stop != 1)) {
        necrons_attack = _matrix.calc_attack_target(eFACTION.NECRONS);
    }

    if (!stop) {
        // Start stop

        var default_imperium_attack = guard_score > 0 && !((guard_score <= 0.5) && (pdf_score > 0)) ? eCOMBAT_TARGET.GUARD : eCOMBAT_TARGET.PDF;

        if (ork_attack == eFACTION.IMPERIUM) {
            ork_attack = default_imperium_attack;
        }

        if (heretics_attack == eFACTION.IMPERIUM) {
            heretics_attack = default_imperium_attack;
        }

        if (chaos_attack == eFACTION.IMPERIUM) {
            chaos_attack = default_imperium_attack;
        }

        if (tyranids_attack == eFACTION.IMPERIUM) {
            tyranids_attack = default_imperium_attack;
        }

        if (necrons_attack == eFACTION.IMPERIUM) {
            necrons_attack = default_imperium_attack;
        }

        if (tau_attack == eFACTION.IMPERIUM) {
            tau_attack = default_imperium_attack;
        }

        if ((sisters_attack == eFACTION.IMPERIUM) && (pdf_score > 0)) {
            sisters_attack = eCOMBAT_TARGET.PDF;
        }

        var after_combat_ork_force = planet_forces[eFACTION.ORK];
        var after_combat_tau = planet_forces[eFACTION.TAU];
        var after_combat_traitor = traitors_score;
        var after_combat_chaos = chaos_score;
        if (chaos_score == 6.1) {
            chaos_score = 8;
        }
        var after_combat_necrons = necrons_score;
        var after_combat_tyranids = tyranids_score;
        var after_combat_sisters = sisters_score;
        var tempor = 0;
        var rand1 = 0;
        var rand2 = 0;
        var _active_garrison = pdf_with_player && garrisons.viable_garrison > 0;
        // Guard attack
        if ((guard_score > 0) && (guard_attack != eFACTION.NONE) && (guard_score > 0.5)) {
            if (guard_attack == eFACTION.ORK) {
                tempor = choose(1, 2, 3, 4, 5, 6) * planet_forces[eFACTION.ORK];
            }
            if (guard_attack == eFACTION.TAU) {
                tempor = choose(1, 2, 3, 4, 5, 6) * planet_forces[eFACTION.TAU];
            }
            if (guard_attack == eFACTION.HERETICS) {
                tempor = choose(1, 2, 3, 4, 5, 6) * traitors_score;
            }
            if (guard_attack == eFACTION.CHAOS) {
                tempor = choose(2, 3, 4, 5, 6, 7) * chaos_score;
            }
            if (guard_attack == eFACTION.TYRANIDS) {
                tempor = choose(2, 3, 4, 5, 6, 7) * tyranids_score;
            }

            rand1 = choose(1, 2, 3, 4, 5) * guard_score;

            if ((guard_attack == eFACTION.ORK) && (planet_forces[eFACTION.ORK] > guard_score)) {
                rand1 = 0;
            }
            if ((guard_attack == eFACTION.TAU) && (planet_forces[eFACTION.TAU] > guard_score)) {
                rand1 = 0;
            }
            if ((guard_attack == eFACTION.HERETICS) && (traitors_score > guard_score)) {
                rand1 = 0;
            }
            if ((guard_attack == eFACTION.CHAOS) && (chaos_score > guard_score)) {
                rand1 = 0;
            }
            if ((guard_attack == eFACTION.TYRANIDS) && (tyranids_score > guard_score)) {
                rand1 = 0;
            }

            if (guard_attack == eCOMBAT_TARGET.PDF) {
                var pdf_mod = irandom(5) + 1;
                if (pdf_with_player) {
                    pdf_mod = irandom_range(1, 6 + garrisons.total_garrison * 0.1);
                }
                rand1 = (choose(3, 4, 5, 6) * guard_score) * choose(1, 1.25, 1.25);
                rand2 = (pdf_mod * pdf_score) * choose(1, 1.25);
                if (rand1 > rand2) {
                    var _pdf_before = pdf;
                    if (guard_score <= 3) {
                        pdf = floor(pdf * min(0.95, 0.7 + pdf_loss_reduction));
                    }
                    if (guard_score >= 4) {
                        pdf = floor(pdf * min(0.95, 0.55 + pdf_loss_reduction));
                    }
                    if ((guard_score >= 4) && (pdf < 30000)) {
                        pdf *= min(0.95, 1 + pdf_loss_reduction);
                    }
                    if ((guard_score >= 3) && (pdf < 10000)) {
                        pdf *= min(0.95, 0 + pdf_loss_reduction);
                    }
                    if ((guard_score >= 2) && (pdf < 2000)) {
                        pdf = 0;
                    }
                    if ((guard_score >= 1) && (pdf < 200)) {
                        pdf = 0;
                    }
                    if (population_influences[eFACTION.TYRANIDS] > 50 && has_feature(eP_FEATURES.GENE_STEALER_CULT)) {
                        var _cur_influ = population_influences[eFACTION.TYRANIDS];
                        var _influence_reduction = _cur_influ * (pdf / _pdf_before);
                        alter_influence(eFACTION.TYRANIDS, -min(_influence_reduction, _cur_influ - 3));
                        if (population_influences[eFACTION.TYRANIDS] < 20) {
                            delete_feature(eP_FEATURES.GENE_STEALER_CULT);
                        }
                    }
                }
                if ((pdf == 0) && pdf_with_player) {
                    if ((!has_feature(eP_FEATURES.MONASTERY)) && (player_forces <= 0)) {
                        set_new_owner(eFACTION.IMPERIUM);
                        set_player_disposition(-50);
                    }
                }
            }
            if ((guard_attack != eCOMBAT_TARGET.PDF) && (rand1 > tempor)) {
                if (guard_attack == eFACTION.ORK) {
                    after_combat_ork_force -= 1;
                }
                if (guard_attack == eFACTION.TAU) {
                    after_combat_tau -= 1;
                }
                if (guard_attack == eFACTION.HERETICS) {
                    after_combat_traitor -= 1;
                }
                if (guard_attack == eFACTION.CHAOS) {
                    after_combat_chaos -= 1;
                }
                if (guard_attack == eFACTION.TYRANIDS) {
                    after_combat_tyranids -= 1;
                }
            }
        }

        // PDF attack
        if (((pdf_score > 0) && (pdf_attack != eFACTION.NONE)) || ((pdf_score > 1) && (guard_score < 0.5))) {
            if (pdf_attack == eFACTION.ORK) {
                tempor = planet_forces[eFACTION.ORK];
            }
            if (pdf_attack == eFACTION.TAU) {
                tempor = planet_forces[eFACTION.TAU];
            }
            if (pdf_attack == eFACTION.HERETICS) {
                tempor = traitors_score;
            }
            if (pdf_attack == eFACTION.CHAOS) {
                tempor = chaos_score;
            }
            if (pdf_attack == eCOMBAT_TARGET.GUARD) {
                tempor = guard_score;
            }
            if (pdf_attack == eFACTION.TYRANIDS) {
                tempor = tyranids_score;
            }
            if (pdf_attack == eFACTION.ECCLESIARCHY) {
                tempor = sisters_score;
            }

            rand1 = floor(random(pdf_score + tempor + 2));

            rand2 = choose(1, 1, 2);
            if ((pdf_attack == eFACTION.ORK) && (planet_forces[eFACTION.ORK] >= 3) && (pdf_score <= 2)) {
                rand2 = 1;
            }
            if ((pdf_attack == eFACTION.HERETICS) && (traitors_score >= 6)) {
                rand2 = 1;
            }
            if ((pdf_attack == eFACTION.CHAOS) && (chaos_score >= 3)) {
                rand2 = 1;
            }
            if ((pdf_attack == eFACTION.TYRANIDS) && (tyranids_score >= pdf_score)) {
                rand2 = 1;
            }
            if ((pdf_attack == eFACTION.ECCLESIARCHY) && (traitors_score >= 5)) {
                rand2 = 1;
            }

            if ((rand1 <= pdf_score) && (rand2 == 2)) {
                tempor -= 1;
            }
            if ((tempor == 1) && (pdf_score >= 6) && (rand2 == 2)) {
                tempor = 0;
            }

            if (pdf_attack == eFACTION.ORK) {
                after_combat_ork_force = tempor;
            }
            if (pdf_attack == eFACTION.TAU) {
                after_combat_tau = tempor;
            }
            if (pdf_attack == eFACTION.HERETICS) {
                after_combat_traitor = tempor;
            }
            if (pdf_attack == eFACTION.CHAOS) {
                after_combat_chaos = tempor;
            }
            if ((pdf_attack == eFACTION.TYRANIDS) && (tyranids_score >= 4)) {
                after_combat_tyranids = tempor;
            }
            if (pdf_attack == eFACTION.ECCLESIARCHY) {
                after_combat_sisters = tempor;
            }

            if (pdf_attack == eCOMBAT_TARGET.GUARD) {
                rand2 = (choose(1, 2, 3, 4, 5, 6) * guard_score) * choose(1, 1.25, 2);
                if (rand1 > rand2) {
                    if (pdf_score <= 3) {
                        set_guardsmen(floor(guardsmen * 0.7));
                    }
                    if (pdf_score >= 4) {
                        set_guardsmen(floor(guardsmen * 0.6));
                    }
                    if ((pdf_score >= 4) && (guardsmen < 15000)) {
                        set_guardsmen(0);
                    }
                    if ((pdf_score >= 3) && (guardsmen < 5000)) {
                        set_guardsmen(0);
                    }
                }
            }
        }

        // sisters attack
        if ((sisters_score > 0) && (sisters_attack != eFACTION.NONE) && (sisters_attack != eFACTION.PLAYER)) {
            rand1 = choose(2, 3, 4, 5, 6) * sisters_score;

            if (sisters_attack == eFACTION.TAU) {
                rand2 = (choose(2, 3, 4, 5) * planet_forces[eFACTION.TAU]) * choose(1, 1.25);
                if (rand1 > rand2) {
                    after_combat_tau -= 1;
                }
            } else if (sisters_attack == eFACTION.ORK) {
                rand2 = (choose(2, 3, 4, 5) * planet_forces[eFACTION.ORK]) * choose(1, 1.25);
                if (rand1 > rand2) {
                    after_combat_ork_force -= 1;
                }
            } else if (sisters_attack == eFACTION.HERETICS) {
                rand2 = (choose(1, 2, 3, 4, 5) * traitors_score) * choose(1, 1.25);
                if (rand1 > rand2) {
                    after_combat_traitor -= 1;
                }
            } else if (sisters_attack == eFACTION.CHAOS) {
                rand2 = (choose(2, 3, 4, 5, 6) * chaos_score) * choose(1, 1.25);
                if (chaos_score == 6.1) {
                    rand2 = 999;
                }
                if (rand1 > rand2) {
                    after_combat_chaos -= 1;
                }
            } else if (sisters_attack == eFACTION.NECRONS) {
                rand2 = (choose(4, 5, 6, 7) * necrons_score) * choose(1, 1.25);
                if (rand1 > rand2) {
                    after_combat_necrons -= 1;
                }
            } else if (sisters_attack == eFACTION.TYRANIDS) {
                rand2 = (choose(3, 4, 5, 6, 7) * tyranids_score) * choose(1, 1.25);
                if ((rand1 > rand2) && (tyranids_score >= 4)) {
                    after_combat_tyranids -= 1;
                }
            } else if (sisters_attack == eCOMBAT_TARGET.PDF) {
                rand2 = (choose(1, 2, 3, 4, 5) * pdf_score) * choose(1, 1.25);
                if (rand1 > rand2) {
                    if (chaos_score >= 6) {
                        pdf = 0;
                    }
                    if (chaos_score <= 3) {
                        pdf = floor(pdf * min(0.95, 0.75 + pdf_loss_reduction));
                    }
                    if (chaos_score >= 4) {
                        pdf = floor(pdf * min(0.95, 0.65 + pdf_loss_reduction));
                    }
                    if ((chaos_score >= 4) && (pdf < 60000)) {
                        pdf = 0;
                    }
                    if ((chaos_score >= 3) && (pdf < 20000)) {
                        pdf = 0;
                    }
                    if ((chaos_score >= 2) && (pdf < 3000)) {
                        pdf = 0;
                    }
                    if ((chaos_score >= 1) && (pdf < 1000)) {
                        pdf = 0;
                    }
                }
            }
        }

        // Tau attack
        if ((planet_forces[eFACTION.TAU] > 0) && (tau_attack != eFACTION.NONE) && (tau_attack != eFACTION.PLAYER)) {
            rand1 = choose(1, 2, 3, 4, 5, 6) * planet_forces[eFACTION.TAU];

            if (tau_attack == eFACTION.ORK) {
                rand2 = (choose(1, 2, 3, 4, 5, 6) * planet_forces[eFACTION.ORK]) * choose(1, 1.25);
                if (rand1 > rand2) {
                    after_combat_ork_force -= 1;
                }
            } else if (tau_attack == eFACTION.HERETICS) {
                rand2 = (choose(1, 2, 3, 4, 5, 6) * traitors_score) * choose(1, 1.25);
                if ((rand1 > rand2) && (traitors_score != 7)) {
                    after_combat_traitor -= 1;
                }
            } else if (tau_attack == eFACTION.CHAOS) {
                rand2 = (choose(1, 2, 3, 4, 5, 6) * chaos_score) * choose(1, 1.25);
                if (chaos_score == 6.1) {
                    rand2 = 999;
                }
                if (rand1 > rand2) {
                    after_combat_chaos -= 1;
                }
            } else if (tau_attack == eCOMBAT_TARGET.GUARD) {
                rand2 = (choose(1, 2, 3, 4, 5, 6) * guard_score) * choose(1, 1.25);
                if (rand1 > rand2) {
                    if (planet_forces[eFACTION.TAU] <= 3) {
                        set_guardsmen(floor(guardsmen * 0.7));
                    }
                    if (planet_forces[eFACTION.TAU] >= 4) {
                        set_guardsmen(floor(guardsmen * 0.6));
                    }
                }
            } else if (tau_attack == eCOMBAT_TARGET.PDF) {
                rand2 = (choose(1, 2, 3, 4, 5, 6) * pdf_score) * choose(1, 1.25);
                if (rand1 > rand2) {
                    if (planet_forces[eFACTION.TAU] <= 3) {
                        pdf = floor(pdf * min(0.95, 0.7 + pdf_loss_reduction));
                    }
                    if (planet_forces[eFACTION.TAU] >= 4) {
                        pdf = floor(pdf * min(0.95, 0.55 + pdf_loss_reduction));
                    }
                }
            } else if (tau_attack == eFACTION.ECCLESIARCHY) {
                rand2 = (choose(1, 2, 3, 4, 5, 6) * sisters_score) * choose(1, 1.25);
                if (rand1 > rand2) {
                    after_combat_sisters -= 1;
                }
            }
        }

        // ork attack
        if ((planet_forces[eFACTION.ORK] > 0) && (ork_attack != eFACTION.NONE) && (ork_attack != eFACTION.PLAYER)) {
            rand1 = choose(1, 2, 3, 4, 5, 6) * planet_forces[eFACTION.ORK];

            if (ork_attack == eFACTION.TAU) {
                rand2 = (choose(1, 2, 3, 4, 5, 6) * planet_forces[eFACTION.TAU]) * choose(1, 1.25);
                if (rand1 > rand2) {
                    after_combat_tau -= 1;
                }
            } else if (ork_attack == eFACTION.HERETICS) {
                rand2 = (choose(1, 2, 3, 4, 5, 6, 7) * traitors_score) * choose(1, 1.25);
                if ((rand1 > rand2) && (traitors_score < 6)) {
                    after_combat_traitor -= 1;
                }
            } else if (ork_attack == eFACTION.CHAOS) {
                rand2 = (choose(1, 2, 3, 4, 5, 6) * chaos_score) * choose(1, 1.25);
                if ((rand1 > rand2) && (chaos_score != 6)) {
                    after_combat_chaos -= 1;
                }
            } else if (ork_attack == eCOMBAT_TARGET.GUARD) {
                var onc = 0;
                rand2 = (choose(1, 2, 3, 4, 5, 6) * guard_score) * choose(1, 1.25);
                if (rand1 > rand2) {
                    if ((planet_forces[eFACTION.ORK] <= 3) && (onc == 0)) {
                        set_guardsmen(floor(guardsmen * min(0.95, 0.7 + pdf_loss_reduction)));
                        onc = 1;
                    }
                    if ((planet_forces[eFACTION.ORK] >= 4) && (onc == 0)) {
                        set_guardsmen(floor(guardsmen * min(0.95, 0.55 + pdf_loss_reduction)));
                        onc = 1;
                    }
                    if ((planet_forces[eFACTION.ORK] >= 4) && (guardsmen < 15000) && (onc == 0)) {
                        set_guardsmen(0);
                        onc = 1;
                    }
                    if ((planet_forces[eFACTION.ORK] >= 3) && (guardsmen < 5000) && (onc == 0)) {
                        set_guardsmen(0);
                        onc = 1;
                    }
                }
            } else if (ork_attack == eCOMBAT_TARGET.PDF) {
                var pdf_random = choose(1, 2, 3, 4, 5, 6);
                rand2 = pdf_random * pdf_score;
                if (rand1 > rand2) {
                    pdf_defence_loss_to_orks();

                    if (_active_garrison) {
                        var tixt = $"Chapter Forces led by {garrisons.garrison_leader.name_role()} on {system.name} {scr_roman_numerals()[planet - 1]} were unable to secure PDF victory chapter support requested";
                        if (garrisons.garrison_sustain_damages("loose") > 0) {
                            tixt += $". {garrisons.garrison_sustain_damages("loose")} Marines Lost";
                        }
                        scr_alert("red", "owner", tixt, x, y);
                    }
                } else {
                    if (_active_garrison) {
                        var tixt = $"Chapter Forces led by {garrisons.garrison_leader.name_role()} on {system.name} {scr_roman_numerals()[planet - 1]} secure PDF victory";
                        if (garrisons.garrison_sustain_damages("win") > 0) {
                            tixt += $". {garrisons.garrison_sustain_damages("win")} Marines Lost";
                        }
                        scr_alert("green", "owner", tixt, x, y);
                    }
                }
                if ((pdf == 0) && (player_forces <= 0)) {
                    var badd = 1;
                    set_pdf(pdf);

                    if ((array_sum(system.p_pdf) == 0) && (array_sum(system.p_guardsmen, 0, 1, system.planets) <= 0)) {
                        badd = 2;
                    }

                    if (current_owner <= eFACTION.ECCLESIARCHY) {
                        if ((badd == 1) && (planet_forces[eFACTION.TYRANIDS] == 0) && (planet_forces[eFACTION.NECRONS] == 0) && (planet_forces[eFACTION.ECCLESIARCHY] == 0)) {
                            scr_alert("red", "owner", name() + " has been overwhelmed by Orks!", x, y);
                            if (system.visited == 1) {
                                //visited variable check whether the star has been visisted or not 1 for true 0 for false
                                if (planet_type == "Forge") {
                                    set_player_disposition(player_disposition - 5); // Disposition penalty for the governor when Orks overrun the planet
                                    obj_controller.disposition[eFACTION.MECHANICUS] -= 5;
                                } else if (has_feature(eP_FEATURES.SORORITAS_CATHEDRAL) || (planet_type == "Shrine")) {
                                    set_player_disposition(player_disposition - 10);
                                    obj_controller.disposition[eFACTION.ECCLESIARCHY] -= 3;
                                } else {
                                    set_player_disposition(player_disposition - 5);
                                }
                            }
                        } // diso[planet] is the disposition of the planet. where planet refer to the planet that is currently running the code.
                        if ((badd == 2) && (planet_forces[eFACTION.TYRANIDS] == 0) && (planet_forces[eFACTION.NECRONS] == 0) && (planet_forces[eFACTION.ECCLESIARCHY] == 0)) {
                            scr_popup("System Lost", $"The {system.name} system has been ovewhelmed by Orks!", "orks", "");
                            scr_event_log("red", $"System {system.name} has been overwhelmed by Orkz.", system.name);
                        }
                    }
                }
            }
            if (ork_attack == eFACTION.ECCLESIARCHY) {
                rand2 = (choose(1, 2, 3, 4, 5, 6) * sisters_score) * choose(1, 1.25);
                if (rand1 > rand2) {
                    after_combat_sisters -= 1;
                }
            }
        }

        // traitors attack
        if ((traitors_score > 0) && (heretics_attack != eFACTION.NONE) && (heretics_attack != eFACTION.PLAYER)) {
            rand1 = choose(1, 2, 3, 4, 5, 6, 7) * traitors_score;
            if (traitors_score == 6) {
                rand1 = choose(30, 36);
            } else if (traitors_score == 7) {
                rand1 = 999;
            }

            if (heretics_attack == eFACTION.TAU) {
                rand2 = (choose(1, 2, 3, 4, 5) * planet_forces[eFACTION.TAU]) * choose(1, 1.25);
                if (rand1 > rand2) {
                    after_combat_tau -= 1;
                }
            } else if (heretics_attack == eFACTION.ORK) {
                rand2 = (choose(1, 2, 3, 4, 5) * planet_forces[eFACTION.ORK]) * choose(1, 1.25);
                if (rand1 > rand2) {
                    after_combat_ork_force -= 1;
                }
            } else if (heretics_attack == eCOMBAT_TARGET.GUARD) {
                rand2 = (choose(1, 2, 3, 4, 5) * guard_score) * choose(1, 1.25);
                if (rand1 > rand2) {
                    if (traitors_score <= 3) {
                        set_guardsmen(floor(guardsmen * 0.7));
                    }
                    if (traitors_score >= 4) {
                        set_guardsmen(floor(guardsmen * 0.6));
                    }
                    if (traitors_score >= 6) {
                        set_guardsmen(floor(guardsmen * 0.3));
                    }
                    if ((traitors_score >= 4) && (guardsmen < 15000)) {
                        set_guardsmen(0);
                    }
                    if ((traitors_score >= 3) && (guardsmen < 5000)) {
                        set_guardsmen(0);
                    }
                    if ((traitors_score >= 2) && (guardsmen < 1000)) {
                        set_guardsmen(0);
                    }
                    if ((traitors_score >= 1) && (guardsmen < 500)) {
                        set_guardsmen(0);
                    }
                }
            } else if (heretics_attack == eCOMBAT_TARGET.PDF) {
                rand2 = (choose(1, 2, 3, 4, 5) * pdf_score) * choose(1, 1.25);
                if (rand1 > rand2) {
                    if (traitors_score >= 6) {
                        pdf = 0;
                    }
                    if (traitors_score <= 3) {
                        pdf = floor(pdf * min(0.95, 0.75 + pdf_loss_reduction));
                    }
                    if (traitors_score >= 4) {
                        pdf = floor(pdf * min(0.95, 0.55 + pdf_loss_reduction));
                    }
                    if ((traitors_score >= 4) && (pdf < 60000)) {
                        pdf = 0;
                    }
                    if ((traitors_score >= 3) && (pdf < 20000)) {
                        pdf = 0;
                    }
                    if ((traitors_score >= 2) && (pdf < 3000)) {
                        pdf = 0;
                    }
                    if ((traitors_score >= 1) && (pdf < 1000)) {
                        pdf = 0;
                    }
                }
            } else if (heretics_attack == eFACTION.ECCLESIARCHY) {
                rand2 = (choose(1, 2, 3, 4, 5, 6, 7) * sisters_score) * choose(1, 1.25);
                if (rand1 > rand2) {
                    after_combat_sisters -= 1;
                }
            }
        }

        // CSM attack
        if ((chaos_score > 0) && (chaos_attack != eFACTION.NONE) && (chaos_attack != eFACTION.PLAYER)) {
            rand1 = choose(2, 3, 4, 5, 6, 7) * chaos_score;
            if (chaos_score >= 5) {
                rand1 = choose(30, 36);
            }

            if (chaos_attack == eFACTION.TAU) {
                rand2 = (choose(1, 2, 3, 4, 5) * planet_forces[eFACTION.TAU]) * choose(1, 1.25);
                if (rand1 > rand2) {
                    after_combat_tau -= 1;
                }
            } else if (chaos_attack == eFACTION.ORK) {
                rand2 = (choose(1, 2, 3, 4, 5) * planet_forces[eFACTION.ORK]) * choose(1, 1.25);
                if (rand1 > rand2) {
                    after_combat_ork_force -= 1;
                }
            } else if (chaos_attack == eCOMBAT_TARGET.GUARD) {
                rand2 = (choose(1, 2, 3, 4, 5) * guard_score) * choose(1, 1.25);
                if (rand1 > rand2) {
                    if (chaos_score <= 3) {
                        set_guardsmen(floor(guardsmen * 0.7));
                    }
                    if (chaos_score >= 4) {
                        set_guardsmen(floor(guardsmen * 0.6));
                    }
                    if (chaos_score >= 6) {
                        set_guardsmen(floor(guardsmen * 0.3));
                    }
                    if ((chaos_score >= 4) && (guardsmen < 15000)) {
                        set_guardsmen(0);
                    }
                    if ((chaos_score >= 3) && (guardsmen < 5000)) {
                        set_guardsmen(0);
                    }
                    if ((chaos_score >= 2) && (guardsmen < 1000)) {
                        set_guardsmen(0);
                    }
                    if ((chaos_score >= 1) && (guardsmen < 500)) {
                        set_guardsmen(0);
                    }
                }
            } else if (chaos_attack == eCOMBAT_TARGET.PDF) {
                rand2 = (choose(1, 2, 3, 4, 5) * pdf_score) * choose(1, 1.25);
                if (rand1 > rand2) {
                    if (chaos_score >= 6) {
                        pdf = 0;
                    }
                    if (chaos_score <= 3) {
                        pdf = floor(pdf * min(0.95, 0.75 + pdf_loss_reduction));
                    }
                    if (chaos_score >= 4) {
                        pdf = floor(pdf * min(0.95, 0.55 + pdf_loss_reduction));
                    }
                    if ((chaos_score >= 4) && (pdf < 60000)) {
                        pdf = 0;
                    }
                    if ((chaos_score >= 3) && (pdf < 20000)) {
                        pdf = 0;
                    }
                    if ((chaos_score >= 2) && (pdf < 3000)) {
                        pdf = 0;
                    }
                    if ((chaos_score >= 1) && (pdf < 1000)) {
                        pdf = 0;
                    }
                }
            } else if (chaos_attack == eFACTION.ECCLESIARCHY) {
                rand2 = (choose(2, 3, 4, 5, 6) * sisters_score) * choose(1, 1.25);
                if (rand1 > rand2) {
                    after_combat_sisters -= 1;
                }
            }
        }

        // Tyranids attack
        if (((tyranids_score >= 3) || (guard_attack == eFACTION.TYRANIDS)) && (tyranids_attack != eFACTION.NONE) && (tyranids_attack != eFACTION.PLAYER)) {
            rand1 = choose(3, 4, 5, 6, 7) * tyranids_score;
            if (tyranids_score >= 6) {
                rand1 = choose(30, 36);
            }

            if (tyranids_attack == eFACTION.TAU) {
                rand2 = (choose(1, 2, 3, 4, 5) * planet_forces[eFACTION.TAU]) * choose(1, 1.25);
                if (rand1 > rand2) {
                    after_combat_tau -= 1;
                }
            } else if (tyranids_attack == eFACTION.ORK) {
                rand2 = (choose(1, 2, 3, 4, 5) * planet_forces[eFACTION.ORK]) * choose(1, 1.25);
                if (rand1 > rand2) {
                    after_combat_ork_force -= 1;
                }
            } else if (tyranids_attack == eFACTION.CHAOS) {
                rand2 = (choose(1, 2, 3, 4, 5) * chaos_score) * choose(1, 1.25);
                if (rand1 > rand2) {
                    after_combat_chaos -= 1;
                }
            } else if (tyranids_attack == eFACTION.HERETICS) {
                rand2 = (choose(1, 2, 3, 4, 5) * traitors_score) * choose(1, 1.25);
                if ((rand1 > rand2) && (traitors_score != 7)) {
                    after_combat_traitor -= 1;
                }
            } else if (tyranids_attack == eCOMBAT_TARGET.GUARD) {
                rand1 = (choose(1, 2, 3, 4, 5, 6, 7) * tyranids_score) * choose(1, 1.25);
                rand2 = (choose(1, 2, 3, 4, 5) * guard_score) * choose(1, 1.25);
                if (rand1 > rand2) {
                    var onh = 0;
                    if ((tyranids_score == 1) && (onh == 0)) {
                        edit_guardsmen(2000);
                        onh = 1;
                    }
                    if ((tyranids_score == 2) && (onh == 0)) {
                        edit_guardsmen(30000);
                        onh = 1;
                    }
                    if ((tyranids_score == 3) && (onh == 0)) {
                        edit_guardsmen(100000);
                        onh = 1;
                    }
                    if ((tyranids_score == 4) && (onh == 0)) {
                        edit_guardsmen(500000);
                        onh = 1;
                    }
                    if ((tyranids_score >= 4) && (onh == 0) && (guardsmen <= 15000)) {
                        set_guardsmen(0);
                        onh = 1;
                    }
                    if ((tyranids_score >= 5) && (onh == 0)) {
                        edit_guardsmen(-max(floor(guardsmen * 0.2), 2000000));
                        onh = 1;
                    }
                    if (guardsmen < 0) {
                        set_guardsmen(0);
                    }
                }
            } else if (tyranids_attack == eCOMBAT_TARGET.PDF) {
                rand2 = (choose(1, 2, 3, 4, 5) * pdf_score) * choose(1, 1.25);
                if (rand1 > rand2) {
                    if (tyranids_score >= 6) {
                        pdf = 0;
                    }
                    if (tyranids_score <= 3) {
                        pdf = floor(pdf * min(0.95, 0.4 + pdf_loss_reduction));
                    }
                    if (tyranids_score >= 4) {
                        pdf = floor(pdf * min(0.95, 0.2 + pdf_loss_reduction));
                    }
                    if ((tyranids_score >= 4) && (pdf < 60000)) {
                        pdf = 0;
                    }
                }
            } else if (tyranids_attack == eFACTION.ECCLESIARCHY) {
                rand2 = (choose(1, 2, 3, 4, 5) * sisters_score) * choose(1, 1.25);
                if (rand1 > rand2) {
                    after_combat_sisters -= 1;
                }
            }
        }

        // Necrons attack
        if ((necrons_score > 0) && (necrons_attack != eFACTION.NONE) && (necrons_attack != eFACTION.PLAYER)) {
            rand1 = choose(3, 4, 5, 6, 7) * necrons_score;
            if (necrons_score >= 6) {
                rand1 = choose(30, 36);
            }

            if (necrons_attack == eFACTION.TAU) {
                rand2 = (choose(1, 2, 3, 4, 5) * planet_forces[eFACTION.TAU]) * choose(1, 1.25);
                if (rand1 > rand2) {
                    after_combat_tau -= 1;
                }
            } else if (necrons_attack == eFACTION.ORK) {
                rand2 = (choose(1, 2, 3, 4, 5) * planet_forces[eFACTION.ORK]) * choose(1, 1.25);
                if (rand1 > rand2) {
                    after_combat_ork_force -= 1;
                }
            } else if (necrons_attack == eFACTION.CHAOS) {
                rand2 = (choose(1, 2, 3, 4, 5) * chaos_score) * choose(1, 1.25);
                if (rand1 > rand2) {
                    after_combat_chaos -= 1;
                }
            } else if (necrons_attack == eFACTION.HERETICS) {
                rand2 = (choose(1, 2, 3, 4, 5) * traitors_score) * choose(1, 1.25);
                if ((rand1 > rand2) && (traitors_score != 7)) {
                    after_combat_traitor -= 1;
                }
            } else if (necrons_attack == eCOMBAT_TARGET.GUARD) {
                rand2 = (choose(1, 2, 3, 4, 5) * guard_score) * choose(1, 1.25);
                if (rand1 > rand2) {
                    if (necrons_score <= 3) {
                        set_guardsmen(floor(guardsmen * 0.6));
                    } else if (necrons_score >= 6) {
                        set_guardsmen(floor(guardsmen * 0.2));
                    } else if (necrons_score >= 4) {
                        if (guardsmen < 15000) {
                            set_guardsmen(0);
                        } else {
                            set_guardsmen(floor(guardsmen * 0.5));
                        }
                    }
                }
            } else if (necrons_attack == eCOMBAT_TARGET.PDF) {
                rand2 = (choose(1, 2, 3, 4, 5) * pdf_score) * choose(1, 1.25);
                if (rand1 > rand2) {
                    if (necrons_score >= 6) {
                        pdf = 0;
                    }
                    if (necrons_score <= 3) {
                        pdf = floor(pdf * min(0.95, 0.4 + pdf_loss_reduction));
                    }
                    if (necrons_score >= 4) {
                        pdf = floor(pdf * min(0.95, 0.2 + pdf_loss_reduction));
                    }
                    if ((necrons_score >= 4) && (pdf < 60000)) {
                        pdf = 0;
                    }
                }

                if ((pdf == 0) && (player_forces <= 0) && (planet_forces[eFACTION.NECRONS] > 0)) {
                    var _system_overrun = false;
                    set_pdf(pdf);

                    if (!array_sum(system.p_pdf, 0, 1, system.planets) && !array_sum(system.p_guardsmen, 0, 1, system.planets)) {
                        _system_overrun = true;
                    }

                    if ((!_system_overrun) && (planet_forces[eFACTION.TYRANIDS] < 5) && (planet_forces[eFACTION.ORK] == 0) && (planet_forces[eFACTION.HERETICS] == 0)) {
                        scr_alert("red", "owner", $"{name()} has been overwhelmed by Necrons!", x, y);
                        if (system.visited == 1) {
                            if (planet_type == "Forge") {
                                //visited variable check whether the star has been visisted or not 1 for true 0 for false
                                set_player_disposition(player_disposition - 10); // Disposition penalty for the governor when Necrons overrun the planet
                                obj_controller.disposition[eFACTION.MECHANICUS] -= 10;
                            } else if (has_feature(eP_FEATURES.SORORITAS_CATHEDRAL) || (planet_type == "Shrine")) {
                                set_player_disposition(player_disposition - 10);
                                obj_controller.disposition[eFACTION.ECCLESIARCHY] -= 5;
                            } else {
                                set_player_disposition(player_disposition - 10);
                            }
                        }
                    }

                    if (_system_overrun && planet_forces[eFACTION.TYRANIDS] < 5 && planet_forces[eFACTION.ORK] == 0 && planet_forces[eFACTION.HERETICS] == 0) {
                        scr_popup("System Lost", $"The {system.name} system has been ovewhelmed by Necrons!", "necron_army", "");
                        scr_event_log("red", $"System {system.name} has been overwhelmed by Necrons.", system.name);
                    }
                }
            }
            if (necrons_attack == eFACTION.ECCLESIARCHY) {
                rand2 = (choose(1, 2, 3, 4, 5) * sisters_score) * choose(1, 1.25);
                if (rand1 > rand2) {
                    after_combat_sisters -= 1;
                }
            }
        }

        edit_forces(eFACTION.ORK, after_combat_ork_force);
        edit_forces(eFACTION.TAU, after_combat_tau);
        edit_forces(eFACTION.HERETICS, after_combat_traitor);
        chaos_forces = after_combat_chaos;
        system.p_chaos[planet] = chaos_forces;
        planet_forces[eFACTION.CHAOS] = chaos_forces + deamons;
        edit_forces(eFACTION.NECRONS, after_combat_necrons);
        if (planet_forces[eFACTION.TYRANIDS] != after_combat_tyranids) {
            edit_forces(eFACTION.TYRANIDS, after_combat_tyranids);
            if (has_feature(eP_FEATURES.GENE_STEALER_CULT)) {
                alter_influence(eFACTION.TYRANIDS, -min(population_influences[eFACTION.TYRANIDS] - 4, 5));
                var _cult = get_features(eP_FEATURES.GENE_STEALER_CULT)[0];
                if (population_influences[eFACTION.TYRANIDS] < 5) {
                    _cult.hiding = true;
                }
            }
        }

        edit_forces(eFACTION.ECCLESIARCHY, after_combat_sisters);

        // End stop
    }

    set_pdf(pdf);

    var planet_saved = (player_forces + raided_this_turn > 0) && (planet_forces[eFACTION.ORK] + planet_forces[eFACTION.TYRANIDS] + chaos_forces + planet_forces[eFACTION.HERETICS] + planet_forces[eFACTION.NECRONS] + planet_forces[eFACTION.TAU] <= 0);

    if (planet_saved) {
        var who_cleansed = "";
        var who_return = "";
        var make_alert = false;
        var planet_string = name();
        if (current_owner == eFACTION.ORK) {
            who_cleansed = "Orks";
            make_alert = true;
        } else if (current_owner == eFACTION.TAU && pdf == 0) {
            who_cleansed = "Tau";
            make_alert = true;
        } else if (current_owner == eFACTION.TYRANIDS) {
            who_cleansed = "Tyranids";
            make_alert = true;
        } else if (current_owner == eFACTION.NECRONS) {
            who_cleansed = "Necrons";
            make_alert = true;
        } else if (current_owner == eFACTION.CHAOS) {
            who_cleansed = "Chaos";
            make_alert = true;
        } else if (has_feature(eP_FEATURES.GENE_STEALER_CULT)) {
            who_cleansed = "Gene Stealer Cult";
            make_alert = true;
            delete_feature(eP_FEATURES.GENE_STEALER_CULT);
            alter_influence(eFACTION.TYRANIDS, -25);
        }

        if (make_alert) {
            if (origional_owner == eFACTION.PLAYER) {
                set_new_owner(eFACTION.PLAYER);
                who_return = "your";
            } else if (origional_owner == eFACTION.MECHANICUS || planet_type == "Forge") {
                who_return = "mechanicus";
                obj_controller.disposition[eFACTION.MECHANICUS] += 10;
                set_new_owner(eFACTION.MECHANICUS);
            } else if (planet_type != "Dead") {
                who_return = "the governor";
                if (who_cleansed == "Tau") {
                    who_return = "a more suitable governer";
                }
                set_new_owner(eFACTION.IMPERIUM);
            }
            scr_gov_disp(system.name, planet, 10);
            scr_event_log("", $"{who_cleansed} cleansed from {planet_string}", system.name);
            scr_alert("green", "owner", $"{who_cleansed} cleansed from {planet_string}. Control returned to {who_return}", x, y);
        }
    }

    if (raided_this_turn > 0) {
        raided_this_turn = 0;
        system.p_raided[planet] = 0;
    }
}