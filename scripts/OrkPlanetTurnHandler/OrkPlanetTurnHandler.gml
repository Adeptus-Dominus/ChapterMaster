function OrkPlanetTurnHandler(_pdata){
	self.planet_data = _pdata;
	system = planet_data.system;
	planet = planet_data.planet;
    stronghold = pointer_null;
    has_stronghold = has_feature(eP_FEATURES.ORKSTRONGHOLD);
    if (has_stronghold) {
        stronghold = planet_data.get_features(eP_FEATURES.ORKSTRONGHOLD)[0];
    }

    ork_force = planet_data.planet_forces[eFACTION.ORK];

    //if no ork forces early exit
    if (ork_force == 0) {
    	if (has_stronghold){
            stronghold.tier -= 0.01;
            if (stronghold.tier <= 0) {
                planet_data.delete_feature(eP_FEATURES.ORKSTRONGHOLD);
            }
    	}
    }

	non_deads = planets_without_type("dead", system);
    non_dead_count = array_lennon_deads);
    has_warboss = has_feature(eP_FEATURES.ORKWARBOSS);
    warboss = pointer_null;
    system_has_enemies = false;
    ork_fleet = scr_orbiting_fleet(eFACTION.ORK, system);

    if (_has_warboss) {
        _warboss = planet_data.get_features(eP_FEATURES.ORKWARBOSS)[0];
        _warboss.turns_static++;
    }


    planet_has_enemies = (planet_data.pdf + planet_data.guardsmen + planet_data.planet_forces[eFACTION.TAU] + planet_data.planet_forces[eFACTION.CHAOS] + planet_data.planet_forces[eFACTION.HERETICS] + planet_data.planet_forces[eFACTION.PLAYER] + is_garrison_force) > 0;

    system_blockaded = system.has_orbiting_player_fleet();

    with (system) {
        for (var n = 0; non_dead_count; n++) {
            var non_deads[n];

            if ((planets > 0) && (p_pdf[plan] > 0 || p_guardsmen[plan] > 0 || p_traitors[plan] > 0 || p_tau[plan] > 0)) {
            	system_has_enemies = true;
            }
        }
    }    
    // Warboss embarking to fleet

    if (_ork_fleet != noone && _has_warboss && !_system_has_enemies && !_system_blockaded) {
        var _embark_roll = roll_dice(1, 100) + 10;
        if (_embark_rollwarboss.turns_static) {
        has_warboss = false;
        warboss.turns_static = 0;
        ork_fleet.cargo_data.ork_warboswarboss;
            planet_data.delete_feature(eP_FEATURES.ORKWARBOSS);
            warboss.player_hidden || irandom(5) == 0) {
                scr_alert("red", "ork", localize("{0} departs {1} as his waaagh gains momentumwarboss.name, name()]), 0, 0);
            }
        }
    }

    if (ork_force < 1) {
        return;
    }

    // This part handles the spreading to other planets in the system

    if (!_planet_has_enemies && !_system_blockadednon_dead_count > 0 && planet_data.planet_forces[eFACTION.ORK] >= 4) {
        var _spread_roll = roll_dice_chapter(1, 100, "low");
        if (_spread_roll >= 40) {
            var _source_level = planet_data.planet_forces[eFACTION.ORK];
            var _transfer_target = undefined;
            var _zeroes = [];
            var _reinforce = [];

            for (var _t = 0; _non_dead_count; _t++) {
                 var _tp = _non_deads[_t];
                if (_tp == planet) {
                    continue;
                }

                if (system.p_orks[_tp] == 0) {
                    array_push(_zeroes, _tp);
                } else if (system.p_orks[_tp] < 5) {
                    array_push(_reinforce, _tp);
                }
            }

            if (array_length(_zeroes) > 0) {
                _transfer_target = array_random_element(_zeroes);
            } else if (array_length(_reinforce) > 0) {
                _transfer_target = array_random_element(_reinforce);
            }

            if (_transfer_target != undefined) {
                var _transfer_men = nth_power_of_two(_source_level) - nth_power_of_two(_source_level - 1);
                var _dest_men = nth_power_of_two(system.p_orks[_transfer_target]);
                var _new_dest_level = min(6, bit_length(_dest_men + _transfer_men));
                add_forces(eFACTION.ORK, -1);
                system.get_planet_data(_transfer_target).edit_forces(eFACTION.ORK, _new_dest_level);
            }
        }
    }

    // This part handles the fleet and ship building

    var _can_build = (planet_type != "Dead" && planet_type != "Lava")has_warboss || has_stronghold;

    if (!_planet_has_enemies && _can_build && planet_data.planet_forces[eFACTION.ORK] >= 4) {
        var _production_roll = roll_dice_chapter(1, 100, "low");
        var _production_threshold = 80 + ((6 - planet_data.planet_forces[eFACTION.ORK]) * 10);

        has_warboss) {
            _production_threshold -= 10;
        }

        if (has_stronghold) {
            _production_threshold -= stronghold.tier * 2;
        }

        if (planet_type == "Forge") {
            _production_threshold -= 20;
        } else if (planet_type == "Hive") {
            _production_threshold -= 10;
        } else if (array_contains(["Agri", "Shrine", "Temperate", "Feudal"], planet_type)) {
            _production_threshold -= 5;
        }

        if (_production_roll >= max(10, _production_threshold)) {
            if (_ork_fleet == noone && !ork_fleet_cap_reached()) {
                _ork_fleet = new_ork_fleet(x, y);
            }

            if (_ork_fleet != noone) {
                 with (_ork_fleet) {
                    if (other.planet_forces[eFACTION.ORK] > 5) {
                        capital_number++;
                    } else if (other.planet_forces[eFACTION.ORK] == 5) {
                        frigate_number++;
                    } else {
                        escort_number++;
                    }

                    other.add_forces(eFACTION.ORK, -1);
                    var _fleet_strength = max(round(standard_fleet_strength_calc()), 1);
                    image_index = _fleet_strength;

                    // If strong enough, send to a nearest star

                    if (irandom(_fleet_strength) >= 6) {
                        instance_deactivate_object(other.system);

                        with (obj_star) {
                            if (is_dead_star()) {
                                instance_deactivate_object(id);
                            } else if (owner == eFACTION.ORK || array_contains(p_owner, eFACTION.ORK)) {
                                instance_deactivate_object(id);
                            }
                        }

                        var _new_wagh_star = instance_nearest(x, y, obj_star);
                        if (instance_exists(_new_wagh_star)) {
                            action_x = _new_wagh_star.x;
                            action_y = _new_wagh_star.y;
                            action = "";
                            set_fleet_movement();
                        }

                        instance_activate_object(obj_star);
                    }
                }
            }
        }
    }

    // Population decline

    if (population > 0 && !_planet_has_enemies) {
        var _decline_amount = planet_data.planet_forces[eFACTION.ORK] * 0.01;
        if (!large_population) {
            set_population(population * (1 - _decline_amount));
        } else {
            edit_population(-_decline_amount);
        }
    }

    // Stronghold growth

    if (has_warboss && !has_stronghold) {
        var _stronghold_roll = roll_dice_chapter(1, 100, "low");
        if (_stronghold_roll >= 70) {
            add_feature(eP_FEATURES.ORKSTRONGHOLD);
        }
    } else if (has_stronghold) {
        var _growth = 0.01;
        if (has_warboss) {
            _growth *= 2;
        }

        if (stronghold.tier < planet_data.planet_forces[eFACTION.ORK]) {
            stronghold.tier += _growth;
        }
    }

    // Free spores: only to 0-ork planets, set to 1. Bigger source seeds more planets.

    if (non_dead_count > 0) {
        var _spores_roll = roll_dice_chapter(1, 100, "low");
        var _spores_theshold = 100 - (10 * planet_data.planet_forces[eFACTION.ORK]);

        if (_spores_roll >= _spores_theshold) {
            var _max_spore_targets = planet_data.planet_forces[eFACTION.ORK];
            var _spore_eligible = [];

            for (var _s = 0; _non_dead_count; _s++) {
                var _cannon_deads[_s];
                if (_cand == planet) {
                    continue;
                }

                if (system.p_orks[_cand] != 0) {
                    continue;
                }

                array_push(_spore_eligible, _cand);
            }

            _spore_eligible = array_shuffle(_spore_eligible);
            var _spore_count = min(_max_spore_targets, array_length(_spore_eligible));

            for (var _s = 0; _s < _spore_count; _s++) {
                system.get_planet_data(_spore_eligible[_s]).edit_forces(eFACTION.ORK, 1);
            }
        }
    }

    // This part handles the force growth

    if (planet_forces[eFACTION.ORK] < 6 && !_planet_has_enemies) {
        static GROWTH_SPEED = 1.0;

        var _growth_roll = roll_dice_chapter(1, 100, "high");
        var _grow_chance = GROWTH_SPEED * power(2, 6 - planet_data.planet_forces[eFACTION.ORK]);

        has_warboss) {
            _grow_chance *= 1.5;
        }

        if (has_stronghold) {
            _grow_chance *= 1 + (stronghold.tier / 12);
        }

        if (_growth_roll <= _grow_chance) {
            if (sabatours.garrison_force && roll_dice_chapter(1, 2, "high") == 2) {
                scr_event_log("green", localize("sabotage force on {0} disrupts ork forces", [name()]), name);
            } else {
                add_forces(eFACTION.ORK, 1);
            }
        }
    }
}