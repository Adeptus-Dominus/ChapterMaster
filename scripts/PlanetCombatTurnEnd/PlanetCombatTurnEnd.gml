

/// @self Struct.PlanetData
function PlanetCombatTurnEndMatrix(_p_data) constructor{

	planet_data = _p_data
	static sisters_targeting = { 
		target_order : [
			{
				faction : eFACTION.PLAYER,
				conditions : {
					player_war : true,
					planet_owned : false
				}
			}
			eFACTION.TYRANIDS,
			eFACTION.CHAOS,
			eFACTION.HERETICS,
			eFACTION.NECRONS,
			eFACTION.ORKS,
			eFACTION.TAU,
		],
		attack_pdf : {
			after : eFACTION.ORKS,
			when : [
				eFACTION.PLAYER,
				eFACTION.TAU
			]
		}
	}

	static ork_targeting = {
		target_order : [
			eFACTION.IMPERIUM
			eFACTION.PLAYER,
			eFACTION.SISTERS,
			eFACTION.CHAOS,
			eFACTION.HERETICS,
			eFACTION.ELDAR,
			eFACTION.TAU,
		],		
	}

	static heretic_targeting = {
		target_order : [
			eFACTION.PLAYER,
			{
				select : "largest",
				set : [
					eFACTION.SISTERS,
					eFACTION.ELDAR,
					eFACTION.TAU,
					eFACTION.IMPERIUM
				]
			},
			eFACTION.TYRANIDS
		],		
	}

	static chaos_targeting = {
		target_order : [
			eFACTION.PLAYER,
			{
				select : "largest",
				set : [
					eFACTION.SISTERS,
					eFACTION.ELDAR,
					eFACTION.TAU,
					eFACTION.IMPERIUM
				]
			},
			eFACTION.TYRANIDS
		],			
	}

	static tau_targeting = {
		eFACTION.TYRANIDS,
		{
			faction : eFACTION.PLAYER,
			conditions : {
				player_war : true,
				planet_owned : false
			}
		}
		eFACTION.SISTERS,
		eFACTION.IMPERIUM,
		{
			select : "largest",
			set : [
				eFACTION.ORKS
				eFACTION.CHAOS,
				eFACTION.HERETICS,
			]
		}
	}

	static tyranid_targeting = {
		target_order : [
			{
				select : "random",
				set : [
					eFACTION.SISTERS,
					eFACTION.ELDAR,
					eFACTION.TAU,
					eFACTION.IMPERIUM
					eFACTION.ORKS
					eFACTION.CHAOS,
					eFACTION.HERETICS,
					eFACTION.PLAYER,
					eFACTION.MECHANICUS
				]
			}	
		]
	}

	static necron_targeting = {
		target_order : [
			{
				select : "random",
				set : [
					eFACTION.SISTERS,
					eFACTION.ELDAR,
					eFACTION.TAU,
					eFACTION.IMPERIUM
					eFACTION.ORKS
					eFACTION.CHAOS,
					eFACTION.HERETICS,
					eFACTION.PLAYER,
					eFACTION.MECHANICUS
				]
			}	
		]
	}

	static _target_matrix = {
		eFACTION.SISTERS : sisters_targeting,
		eFACTION.ORKS : ork_targeting,
		eFACTION.HERETICS : heretic_targeting,
		eFACTION.CHAOS : chaos_targeting,
		eFACTION.TAU : tau_targeting,
		eFACTION.TYRANIDS : tyranid_targeting,
		eFACTION.NECRONS : necron_targeting,
	}

	static pdf_attack_calc(_matrix){
		if (array_contains(_matrix.when, planet_data.current_owner)){
			for (var f = 0; f<array_length(_matrix.when);f++){
				if (_matrix.when[f] == planet_data.current_owner){
					return planet_data.current_owner;
				}
			}
		}
		return eFACTION.NONE;
	}

	static validate_conditions = function(_conditions){
		if (struct_exists(conditions, "player_war") && conditions.player_war){
			if (obj_controller.faction_status[current_faction] == "War"){
				return true;
			}
		}
		if (struct_exists(_conditions, "planet_owned")){
			if (_conditions.planet_owned && planet_Data.current_owner == current_faction){
				return true;
			} else if (!_conditions.planet_owned && planet_Data.current_owner != current_faction){
				return true;
			}
		}
		return false;
	}

	static calc_attack_target(_faction){
		current_faction = _faction;
		var _targeting_matrix = _target_matrix[$ _faction];
		var _target = eFACTION.NONE;
		var _pdf_targeting = struct_exists(_targeting_matrix, "attack_pdf");
		for (var i = 0; i<array_length(_targeting_matrix.target_order);i++){
			var _targ = _targeting_matrix.target_order[i];
			if (is_struct(_targ)){
				if (struct_exists(_targ, "select")){
					switch(_targ.select){
						case "largest":
							var _outcome = planet_data.largest_force(_targ.set);
							if (_outcome.faction != eFACTION.NONE){
								_target = eFACTION.NONE;
							}
							break;
						case "random":
							var _set = variable_clone(_targ.set);
							_set = array_shuffle(_set);
							for (var f = 0;f<array_length(_set);f++){
								var _faction = _set[f];
								if (planet_data.planet_forces[_faction] > 0){
									_target = _faction;
								}
								break;
							}
					}
				}
				if (struct_exists(_targ, "faction")){
					_target = _targ.faction;
				}
				if (_target != eFACTION.NONE && struct_exists(_targ, "conditions")){
					var _result = validate_conditions(_targ.conditions);
					_target = _result ? _target : eFACTION.NONE;
				}
			} else if (planet_data.forces[_targ] > 0){
				_target = _targ;
				break;
			}
			if (_pdf_targeting && _targ == _targeting_matrix.attack_pdf.after){
				_target = pdf_attack_calc(_targeting_matrix.attack_pdf);
			}
			if (_target != eFACTION.NONE){
				break;
			}
		}
		return _target;
	}	
}

function planet_end_turn_combat
    var _garrison_force = garrisons.garrison_force;
    var _matrix = new PlanetCombatTurnEndMatrix();

    var stop = 0;
    ensure_no_planet_negatives(_run);

    var present_forces = [];
    for (var i = 0; i < array_length(planet_forces); i++) {
        if (planet_forces[i] > 0) {
            array_push(present_forces, i);
        }
    }

    if (array_length(present_forces) == 1 && !pdf) {
        // if there is only one faction with present forces the planet belongs ot that faction
        current_owner = present_forces[0];
        stop = 1;
        return;
    } else if ((planet_forces[eFACTION.PLAYER] <= 0) && (planet_forces[eFACTION.ORK] > 0)) {
        //orks prevail  over other factions
        if (current_owner == eFACTION.IMPERIUM || current_owner == eFACTION.ELDAR) {
            current_owner = eFACTION.ORK;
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

    var guard_attack = "";
    var pdf_attack = "";
    var ork_attack = "";
    var tau_attack = "";
    var heretics_attack = "";
    var chaos_attack = "";
    var tyranids_attack = "";
    var necrons_attack = "";
    var sisters_attack = "";

    var traitors_score = p_traitors[_run];
    var chaos_score = p_chaos[_run];
    var tyranids_score = planet_forces[eFACTION.TYRANIDS];
    var necrons_score = planet_forces[eFACTION.NECRONS];
    var sisters_score = planet_forces[eFACTION.SISTERS];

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

        if (guard_attack == "tyranids") {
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
            LOGGER.error($"= {");
            LOGGER.error($"_run = {_run}");
            ERROR_HANDLER.handle_exception(_exception);
        }
        pdf_attack = pdf_attack_matrix();
    }

    if ((planet_forces[eFACTION.SISTERS] > 0) && (stop != 1)) {
        // THEY MARCH FOR THE ECCLESIARCHY
        sisters_attack = _matrix.calc_attack_target(eFACTION.SISTERS);
    }

    if ((p_orks[_run] > 0) && (stop != 1)) {
        ork_attack = _matrix.calc_attack_target(eFACTION.ORKS);
    }

    if ((p_traitors[_run] > 0) && (stop != 1)) {
        heretics_attack = _matrix.calc_attack_target(eFACTION.HERETICS);
    }
    if ((p_chaos[_run] > 0) && (stop != 1)) {
        chaos_attack = _matrix.calc_attack_target(eFACTION.CHAOS);
    }

    if ((p_tau[_run] > 0) && (stop != 1) && (current_owner != eFACTION.TAU)) {
        // They don't own the planet, go ham
        tau_attack = _matrix.calc_attack_target(eFACTION.TAU);
    }

    if (((planet_forces[eFACTION.TYRANIDS] >= 0) || (guard_attack == "tyranids")) && (stop != 1)) {
        tyranids_attack = _matrix.calc_attack_target(eFACTION.TYRANIDS);
    }

    if ((planet_forces[eFACTION.NECRONS] > 0) && (stop != 1)) {
        necrons_attack = _matrix.calc_attack_target(eFACTION.NECRONS);
    }

    if (!stop) {
        // Start stop

        default_imperium_attack = guard_score > 0 && !((guard_score <= 0.5) && (pdf_score > 0)) ? "guard" : "pdf";

        if (ork_attack == "imp") {
            ork_attack = default_imperium_attack;
        }

        if (heretics_attack == "imp") {
            heretics_attack = default_imperium_attack;
        }

        if (chaos_attack == "imp") {
            chaos_attack = default_imperium_attack;
        }

        if (necrons_attack == "imp") {
            necrons_attack = default_imperium_attack;
        }

        if (tau_attack == "imp") {
            tau_attack = default_imperium_attack;
        }

        if ((sisters_attack == "imp") && (pdf_score > 0)) {
            sisters_attack = "pdf";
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
        if ((guard_score > 0) && (guard_attack != "") && (guard_score > 0.5)) {
            if (guard_attack == "ork") {
                tempor = choose(1, 2, 3, 4, 5, 6) * planet_forces[eFACTION.ORK];
            }
            if (guard_attack == "tau") {
                tempor = choose(1, 2, 3, 4, 5, 6) * planet_forces[eFACTION.TAU];
            }
            if (guard_attack == "traitors") {
                tempor = choose(1, 2, 3, 4, 5, 6) * traitors_score;
            }
            if (guard_attack == "chaos") {
                tempor = choose(2, 3, 4, 5, 6, 7) * chaos_score;
            }
            if (guard_attack == "tyranids") {
                tempor = choose(2, 3, 4, 5, 6, 7) * tyranids_score;
            }

            rand1 = choose(1, 2, 3, 4, 5) * guard_score;

            if ((guard_attack == "ork") && (planet_forces[eFACTION.ORK] > guard_score)) {
                rand1 = 0;
            }
            if ((guard_attack == "tau") && (planet_forces[eFACTION.TAU] > guard_score)) {
                rand1 = 0;
            }
            if ((guard_attack == "traitors") && (traitors_score > guard_score)) {
                rand1 = 0;
            }
            if ((guard_attack == "chaos") && (chaos_score > guard_score)) {
                rand1 = 0;
            }
            if ((guard_attack == "tyranids") && (tyranids_score > guard_score)) {
                rand1 = 0;
            }

            if (guard_attack == "pdf") {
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
                        var _cur_influ = p_influence[_run][eFACTION.TYRANIDS];
                        var _influence_reduction = _cur_influ * (pdf / _pdf_before);
                        adjust_influence(eFACTION.TYRANIDS, -min(_influence_reduction, _cur_influ - 3), _run, self);
                        if (p_influence[_run][eFACTION.TYRANIDS] < 20) {
                            delete_feature(eP_FEATURES.GENE_STEALER_CULT);
                        }
                    }
                }
                if ((pdf == 0) && pdf_with_player) {
                    if ((!has_feature(eP_FEATURES.MONASTERY)) && (p_player[_run] <= 0)) {
                        current_owner = eFACTION.IMPERIUM;
                        dispo[_run] = -50;
                    }
                }
            }
            if ((guard_attack != "pdf") && (rand1 > tempor)) {
                if (guard_attack == "ork") {
                    after_combat_ork_force -= 1;
                }
                if (guard_attack == "tau") {
                    after_combat_tau -= 1;
                }
                if (guard_attack == "traitors") {
                    after_combat_traitor -= 1;
                }
                if (guard_attack == "chaos") {
                    after_combat_chaos -= 1;
                }
                if (guard_attack == "tyranids") {
                    after_combat_tyranids -= 1;
                }
            }
        }

        // PDF attack
        if (((pdf_score > 0) && (pdf_attack != "")) || ((pdf_score > 1) && (guard_score < 0.5))) {
            if (pdf_attack == "ork") {
                tempor = planet_forces[eFACTION.ORK];
            }
            if (pdf_attack == "tau") {
                tempor = planet_forces[eFACTION.TAU];
            }
            if (pdf_attack == "traitors") {
                tempor = traitors_score;
            }
            if (pdf_attack == "chaos") {
                tempor = chaos_score;
            }
            if (pdf_attack == "guard") {
                tempor = guard_score;
            }
            if (pdf_attack == "tyranids") {
                tempor = tyranids_score;
            }
            if (pdf_attack == "sisters") {
                tempor = sisters_score;
            }

            rand1 = floor(random(pdf_score + tempor + 2));

            rand2 = choose(1, 1, 2);
            if ((pdf_attack == "ork") && (planet_forces[eFACTION.ORK] >= 3) && (pdf_score <= 2)) {
                rand2 = 1;
            }
            if ((pdf_attack == "traitors") && (traitors_score >= 6)) {
                rand2 = 1;
            }
            if ((pdf_attack == "chaos") && (chaos_score >= 3)) {
                rand2 = 1;
            }
            if ((pdf_attack == "tyranids") && (tyranids_score >= pdf_score)) {
                rand2 = 1;
            }
            if ((pdf_attack == "sisters") && (traitors_score >= 5)) {
                rand2 = 1;
            }

            if ((rand1 <= pdf_score) && (rand2 == 2)) {
                tempor -= 1;
            }
            if ((tempor == 1) && (pdf_score >= 6) && (rand2 == 2)) {
                tempor = 0;
            }

            if (pdf_attack == "ork") {
                after_combat_ork_force = tempor;
            }
            if (pdf_attack == "tau") {
                after_combat_tau = tempor;
            }
            if (pdf_attack == "traitors") {
                after_combat_traitor = tempor;
            }
            if (pdf_attack == "chaos") {
                after_combat_chaos = tempor;
            }
            if ((pdf_attack == "tyranids") && (tyranids_score >= 4)) {
                after_combat_tyranids = tempor;
            }
            if (pdf_attack == "sisters") {
                after_combat_sisters = tempor;
            }

            if (pdf_attack == "guard") {
                rand2 = (choose(1, 2, 3, 4, 5, 6) * guard_score) * choose(1, 1.25, 2);
                if (rand1 > rand2) {
                    if (pdf_score <= 3) {
                        set_guardsmen(floor(guardsmen * 0.7));
                    }
                    if (pdf_score >= 4) {
                        set_guardsmen(floor(guardsmen * 0.6));
                    }
                    if ((pdf_score >= 4) && (guardsmen < 15000)) {
                        set_guardsemen(0)
                    }
                    if ((pdf_score >= 3) && (guardsmen < 5000)) {
                        set_guardsemen(0)
                    }
                }
            }
        }

        // sisters attack
        if ((sisters_score > 0) && (sisters_attack != "") && (sisters_attack != "player")) {
            rand1 = choose(2, 3, 4, 5, 6) * sisters_score;

            if (sisters_attack == "tau") {
                rand2 = (choose(2, 3, 4, 5) * planet_forces[eFACTION.TAU]) * choose(1, 1.25);
                if (rand1 > rand2) {
                    after_combat_tau -= 1;
                }
            } else if (sisters_attack == "ork") {
                rand2 = (choose(2, 3, 4, 5) * planet_forces[eFACTION.ORK]) * choose(1, 1.25);
                if (rand1 > rand2) {
                    after_combat_ork_force -= 1;
                }
            } else if (sisters_attack == "traitors") {
                rand2 = (choose(1, 2, 3, 4, 5) * traitors_score) * choose(1, 1.25);
                if (rand1 > rand2) {
                    after_combat_traitor -= 1;
                }
            } else if (sisters_attack == "chaos") {
                rand2 = (choose(2, 3, 4, 5, 6) * chaos_score) * choose(1, 1.25);
                if (chaos_score == 6.1) {
                    rand2 = 999;
                }
                if (rand1 > rand2) {
                    after_combat_chaos -= 1;
                }
            } else if (sisters_attack == "necrons") {
                rand2 = (choose(4, 5, 6, 7) * necrons_score) * choose(1, 1.25);
                if (rand1 > rand2) {
                    after_combat_necrons -= 1;
                }
            } else if (sisters_attack == "tyranids") {
                rand2 = (choose(3, 4, 5, 6, 7) * tyranids_score) * choose(1, 1.25);
                if ((rand1 > rand2) && (tyranids_score >= 4)) {
                    after_combat_tyranids -= 1;
                }
            } else if (sisters_attack == "pdf") {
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
        if ((planet_forces[eFACTION.TAU] > 0) && (tau_attack != "") && (tau_attack != "player")) {
            rand1 = choose(1, 2, 3, 4, 5, 6) * planet_forces[eFACTION.TAU];

            if (tau_attack == "ork") {
                rand2 = (choose(1, 2, 3, 4, 5, 6) * planet_forces[eFACTION.ORK]) * choose(1, 1.25);
                if (rand1 > rand2) {
                    after_combat_ork_force -= 1;
                }
            } else if (tau_attack == "traitors") {
                rand2 = (choose(1, 2, 3, 4, 5, 6) * traitors_score) * choose(1, 1.25);
                if ((rand1 > rand2) && (traitors_score != 7)) {
                    after_combat_traitor -= 1;
                }
            } else if (tau_attack == "chaos") {
                rand2 = (choose(1, 2, 3, 4, 5, 6) * chaos_score) * choose(1, 1.25);
                if (chaos_score == 6.1) {
                    rand2 = 999;
                }
                if (rand1 > rand2) {
                    after_combat_chaos -= 1;
                }
            } else if (tau_attack == "guard") {
                rand2 = (choose(1, 2, 3, 4, 5, 6) * guard_score) * choose(1, 1.25);
                if (rand1 > rand2) {
                    if (planet_forces[eFACTION.TAU] <= 3) {
                        set_guardsmen(floor(guardsmen * 0.7));
                    }
                    if (planet_forces[eFACTION.TAU] >= 4) {
                        set_guardsmen(floor(guardsmen * 0.6));
                    }
                }
            } else if (tau_attack == "pdf") {
                rand2 = (choose(1, 2, 3, 4, 5, 6) * pdf_score) * choose(1, 1.25);
                if (rand1 > rand2) {
                    if (planet_forces[eFACTION.TAU] <= 3) {
                        pdf = floor(pdf * min(0.95, 0.7 + pdf_loss_reduction));
                    }
                    if (planet_forces[eFACTION.TAU] >= 4) {
                        pdf = floor(pdf * min(0.95, 0.55 + pdf_loss_reduction));
                    }
                }
            } else if (tau_attack == "sisters") {
                rand2 = (choose(1, 2, 3, 4, 5, 6) * sisters_score) * choose(1, 1.25);
                if (rand1 > rand2) {
                    after_combat_sisters -= 1;
                }
            }
        }

        // ork attack
        if ((planet_forces[eFACTION.ORK] > 0) && (ork_attack != "") && (ork_attack != "player")) {
            rand1 = choose(1, 2, 3, 4, 5, 6) * planet_forces[eFACTION.ORK];

            if (ork_attack == "tau") {
                rand2 = (choose(1, 2, 3, 4, 5, 6) * planet_forces[eFACTION.TAU]) * choose(1, 1.25);
                if (rand1 > rand2) {
                    after_combat_tau -= 1;
                }
            } else if (ork_attack == "traitors") {
                rand2 = (choose(1, 2, 3, 4, 5, 6, 7) * traitors_score) * choose(1, 1.25);
                if ((rand1 > rand2) && (traitors_score < 6)) {
                    after_combat_traitor -= 1;
                }
            } else if (ork_attack == "chaos") {
                rand2 = (choose(1, 2, 3, 4, 5, 6) * chaos_score) * choose(1, 1.25);
                if ((rand1 > rand2) && (chaos_score != 6)) {
                    after_combat_chaos -= 1;
                }
            } else if (ork_attack == "guard") {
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
                        set_guardsemen(0)
                        onc = 1;
                    }
                    if ((planet_forces[eFACTION.ORK] >= 3) && (guardsmen < 5000) && (onc == 0)) {
                        set_guardsemen(0)
                        onc = 1;
                    }
                }
            } else if (ork_attack == "pdf") {
                var pdf_random = choose(1, 2, 3, 4, 5, 6);
                rand2 = pdf_random * pdf_score;
                if (rand1 > rand2) {
                    pdf_defence_loss_to_orks();

                    if (_active_garrison) {
                        var tixt = $"Chapter Forces led by {garrisons.garrison_leader.name_role()} on {name} {scr_roman_numerals()[_run - 1]} were unable to secure PDF victory chapter support requested";
                        if (garrisons.garrison_sustain_damages("loose") > 0) {
                            tixt += $". {garrisons.garrison_sustain_damages("loose")} Marines Lost";
                        }
                        scr_alert("red", "owner", tixt, x, y);
                    }
                } else {
                    if (_active_garrison) {
                        var tixt = $"Chapter Forces led by {garrisons.garrison_leader.name_role()} on {name} {scr_roman_numerals()[_run - 1]} secure PDF victory";
                        if (garrisons.garrison_sustain_damages("win") > 0) {
                            tixt += $". {garrisons.garrison_sustain_damages("win")} Marines Lost";
                        }
                        scr_alert("green", "owner", tixt, x, y);
                    }
                }
                if ((pdf == 0) && (p_player[_run] <= 0)) {
                    var badd = 1;

                    if ((array_sum(p_pdf) == 0) && (array_sum(system.p_guardsmen, 0, 1, planets) <= 0)) {
                        badd = 2;
                    }

                    if (owner <= 5) {
                        if ((badd == 1) && (planet_forces[eFACTION.TYRANIDS] == 0) && (planet_forces[eFACTION.NECRONS] == 0) && (planet_forces[eFACTION.SISTERS] == 0)) {
                            scr_alert("red", "owner", name() + " has been overwhelmed by Orks!", x, y);
                            if (visited == 1) {
                                //visited variable check whether the star has been visisted or not 1 for true 0 for false
                                if (planet_type == "Forge") {
                                    add_disposition(5); // 10 Disposition decrease for the planet govrnor if it's overrun by orks
                                    obj_controller.disposition[eFACTION.MECHANICUS] -= 5;
                                } else if (has_feature(eP_FEATURES.SORORITAS_CATHEDRAL) || (planet_type == "Shrine")) {
                                    add_disposition(10); // diso[_run] is the disposition of the planet. where _run refer to the planet that is currently running the code.
                                    obj_controller.disposition[eFACTION.ECCLESIARCHY] -= 3;
                                } else {
                                    add_disposition(5);
                                }
                            }
                        } // diso[_run] is the disposition of the planet. where _run refer to the planet that is currently running the code.
                        if ((badd == 2) && (planet_forces[eFACTION.TYRANIDS] == 0) && (planet_forces[eFACTION.NECRONS] == 0) && (planet_forces[eFACTION.SISTERS] == 0)) {
                            scr_popup("System Lost", $"The {system.name} system has been ovewhelmed by Orks!", "orks", "");
                            scr_event_log("red", $"System {system.name} has been overwhelmed by Orkz.", name);
                        }
                    }
                }
            }
            if (ork_attack == "sisters") {
                rand2 = (choose(1, 2, 3, 4, 5, 6) * sisters_score) * choose(1, 1.25);
                if (rand1 > rand2) {
                    after_combat_sisters -= 1;
                }
            }
        }

        // traitors attack
        if ((traitors_score > 0) && (heretics_attack != "") && (heretics_attack != "player")) {
            rand1 = choose(1, 2, 3, 4, 5, 6, 7) * traitors_score;
            if (traitors_score == 6) {
                rand1 = choose(30, 36);
            } else if (traitors_score == 7) {
                rand1 = 999;
            }

            if (heretics_attack == "tau") {
                rand2 = (choose(1, 2, 3, 4, 5) * planet_forces[eFACTION.TAU]) * choose(1, 1.25);
                if (rand1 > rand2) {
                    after_combat_tau -= 1;
                }
            } else if (heretics_attack == "ork") {
                rand2 = (choose(1, 2, 3, 4, 5) * planet_forces[eFACTION.ORK]) * choose(1, 1.25);
                if (rand1 > rand2) {
                    after_combat_ork_force -= 1;
                }
            } else if (heretics_attack == "guard") {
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
                        set_guardsemen(0)
                    }
                    if ((traitors_score >= 3) && (guardsmen < 5000)) {
                        set_guardsemen(0)
                    }
                    if ((traitors_score >= 2) && (guardsmen < 1000)) {
                        set_guardsemen(0)
                    }
                    if ((traitors_score >= 1) && (guardsmen < 500)) {
                        set_guardsemen(0)
                    }
                }
            } else if (heretics_attack == "pdf") {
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
            } else if (heretics_attack == "sisters") {
                rand2 = (choose(1, 2, 3, 4, 5, 6, 7) * sisters_score) * choose(1, 1.25);
                if (rand1 > rand2) {
                    after_combat_sisters -= 1;
                }
            }
        }

        // CSM attack
        if ((chaos_score > 0) && (chaos_attack != "") && (chaos_attack != "player")) {
            rand1 = choose(2, 3, 4, 5, 6, 7) * chaos_score;
            if (chaos_score >= 5) {
                rand1 = choose(30, 36);
            }

            if (chaos_attack == "tau") {
                rand2 = (choose(1, 2, 3, 4, 5) * planet_forces[eFACTION.TAU]) * choose(1, 1.25);
                if (rand1 > rand2) {
                    after_combat_tau -= 1;
                }
            } else if (chaos_attack == "ork") {
                rand2 = (choose(1, 2, 3, 4, 5) * planet_forces[eFACTION.ORK]) * choose(1, 1.25);
                if (rand1 > rand2) {
                    after_combat_ork_force -= 1;
                }
            } else if (chaos_attack == "guard") {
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
                        set_guardsemen(0)
                    }
                    if ((chaos_score >= 3) && (guardsmen < 5000)) {
                        set_guardsemen(0)
                    }
                    if ((chaos_score >= 2) && (guardsmen < 1000)) {
                        set_guardsemen(0)
                    }
                    if ((chaos_score >= 1) && (guardsmen < 500)) {
                        set_guardsemen(0)
                    }
                }
            } else if (chaos_attack == "pdf") {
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
            } else if (chaos_attack == "sisters") {
                rand2 = (choose(2, 3, 4, 5, 6) * sisters_score) * choose(1, 1.25);
                if (rand1 > rand2) {
                    after_combat_sisters -= 1;
                }
            }
        }

        // Tyranids attack
        if (((tyranids_score > 4) || (guard_attack == "tyranids")) && (tyranids_attack != "") && (tyranids_attack != "player")) {
            rand1 = choose(3, 4, 5, 6, 7) * tyranids_score;
            if (tyranids_score >= 6) {
                rand1 = choose(30, 36);
            }

            if (tyranids_attack == "tau") {
                rand2 = (choose(1, 2, 3, 4, 5) * planet_forces[eFACTION.TAU]) * choose(1, 1.25);
                if (rand1 > rand2) {
                    after_combat_tau -= 1;
                }
            } else if (tyranids_attack == "ork") {
                rand2 = (choose(1, 2, 3, 4, 5) * planet_forces[eFACTION.ORK]) * choose(1, 1.25);
                if (rand1 > rand2) {
                    after_combat_ork_force -= 1;
                }
            } else if (tyranids_attack == "chaos") {
                rand2 = (choose(1, 2, 3, 4, 5) * chaos_score) * choose(1, 1.25);
                if (rand1 > rand2) {
                    after_combat_chaos -= 1;
                }
            } else if (tyranids_attack == "traitors") {
                rand2 = (choose(1, 2, 3, 4, 5) * traitors_score) * choose(1, 1.25);
                if ((rand1 > rand2) && (traitors_score != 7)) {
                    after_combat_traitor -= 1;
                }
            } else if (tyranids_attack == "imp") {
                if (pdf > 0) {
                    tyranids_attack = "pdf";
                }
                if (guardsmen > 0) {
                    tyranids_attack = "guard";
                }
            } else if (tyranids_attack == "guard") {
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
                        set_guardsemen(0)
                        onh = 1;
                    }
                    if ((tyranids_score >= 5) && (onh == 0)) {
                        edit_guardsmen(max(floor(guardsmen * 0.2), 2000000);
                        onh = 1;
                    }
                    if (guardsmen < 0) {
                        set_guardsemen(0)
                    }
                }
            } else if (tyranids_attack == "pdf") {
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
            } else if (tyranids_attack == "sisters") {
                rand2 = (choose(1, 2, 3, 4, 5) * sisters_score) * choose(1, 1.25);
                if (rand1 > rand2) {
                    after_combat_sisters -= 1;
                }
            }
        }

        // Necrons attack
        if ((necrons_score > 0) && (necrons_attack != "") && (necrons_attack != "player")) {
            rand1 = choose(3, 4, 5, 6, 7) * necrons_score;
            if (necrons_score >= 6) {
                rand1 = choose(30, 36);
            }

            if (necrons_attack == "tau") {
                rand2 = (choose(1, 2, 3, 4, 5) * planet_forces[eFACTION.TAU]) * choose(1, 1.25);
                if (rand1 > rand2) {
                    after_combat_tau -= 1;
                }
            } else if (necrons_attack == "ork") {
                rand2 = (choose(1, 2, 3, 4, 5) * planet_forces[eFACTION.ORK]) * choose(1, 1.25);
                if (rand1 > rand2) {
                    after_combat_ork_force -= 1;
                }
            } else if (necrons_attack == "chaos") {
                rand2 = (choose(1, 2, 3, 4, 5) * chaos_score) * choose(1, 1.25);
                if (rand1 > rand2) {
                    after_combat_chaos -= 1;
                }
            } else if (necrons_attack == "traitors") {
                rand2 = (choose(1, 2, 3, 4, 5) * traitors_score) * choose(1, 1.25);
                if ((rand1 > rand2) && (traitors_score != 7)) {
                    after_combat_chaos -= 1;
                }
            } else if (necrons_attack == "imp") {
                if (pdf > 0) {
                    necrons_attack = "pdf";
                }
                if (guardsmen > 0) {
                    necrons_attack = "guard";
                }
            } else if (necrons_attack == "guard") {
                rand2 = (choose(1, 2, 3, 4, 5) * guard_score) * choose(1, 1.25);
                if (rand1 > rand2) {
                    if (necrons_score <= 3) {
                        set_guardsmen(floor(guardsmen * 0.6));
                    } else if (necrons_score >= 6) {
                        set_guardsmen(floor(guardsmen * 0.2));
                    } else if (necrons_score >= 4) {
                        if (guardsmen < 15000) {
                            set_guardsemen(0)
                        } else {
                            set_guardsmen(floor(guardsmen * 0.5));
                        }
                    }
                }
            } else if (necrons_attack == "pdf") {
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

                if ((pdf == 0) && (p_player[_run] <= 0) && (planet_forces[eFACTION.NECRONS] > 0)) {
                    var _system_overrun = false;

                    if (!array_sum(p_pdf, 0, 1, planets) && !array_sum(system.p_guardsmen, 0, 1, planets)) {
                        _system_overrun = true;
                    }

                    if ((!_system_overrun) && (planet_forces[eFACTION.TYRANIDS] < 5) && (p_orks[_run] == 0) && (p_traitors[_run] == 0)) {
                        scr_alert("red", "owner", $"{name()} has been overwhelmed by Necrons!", x, y);
                        if (visited == 1) {
                            if (planet_type == "Forge") {
                                //visited variable check whether the star has been visisted or not 1 for true 0 for false
                                add_disposition(10); // 10 Disposition decrease for the planet govrnor if it's overrun by necrons
                                obj_controller.disposition[eFACTION.MECHANICUS] -= 10;
                            } else if (has_feature(eP_FEATURES.SORORITAS_CATHEDRAL) || (planet_type == "Shrine")) {
                                add_disposition(10); // 10 Disposition decrease for the planet govrnor if it's overrun by necrons
                                obj_controller.disposition[eFACTION.ECCLESIARCHY] -= 5;
                            } else {
                                add_disposition(10);
                            }
                        }
                    }

                    if (_system_overrun && planet_forces[eFACTION.TYRANIDS] < 5 && p_orks[_run] == 0 && p_traitors[_run] == 0) {
                        scr_popup("System Lost", $"The {name} system has been ovewhelmed by Necrons!", "necron_army", "");
                        scr_event_log("red", $"System {name} has been overwhelmed by Necrons.", name);
                    }
                }
            }
            if (necrons_attack == "sisters") {
                rand2 = (choose(1, 2, 3, 4, 5) * sisters_score) * choose(1, 1.25);
                if (rand1 > rand2) {
                    after_combat_sisters -= 1;
                }
            }
        }

        p_orks[_run] = after_combat_ork_force;
        p_tau[_run] = after_combat_tau;
        p_traitors[_run] = after_combat_traitor;
        p_chaos[_run] = after_combat_chaos;
        planet_forces[eFACTION.NECRONS] = after_combat_necrons;
        if (planet_forces[eFACTION.TYRANIDS] != after_combat_tyranids) {
            planet_forces[eFACTION.TYRANIDS] = after_combat_tyranids;
            if (has_feature(eP_FEATURES.GENE_STEALER_CULT)) {
                adjust_influence(eFACTION.TYRANIDS, -min(p_influence[_run][eFACTION.TYRANIDS] - 4, 5), _run, self);
                var _cult = get_features(eP_FEATURES.GENE_STEALER_CULT)[0];
                if (p_influence[_run][eFACTION.TYRANIDS] < 5) {
                    _cult.hiding = true;
                }
            }
        }

        planet_forces[eFACTION.SISTERS] = after_combat_sisters;

        // End stop
    }

    var planet_saved = (p_player[_run] + p_raided[_run] > 0) && (p_orks[_run] + planet_forces[eFACTION.TYRANIDS] + p_chaos[_run] + p_traitors[_run] + planet_forces[eFACTION.NECRONS] + p_tau[_run] <= 0);

    if (planet_saved) {
        var who_cleansed = "";
        var who_return = "";
        var make_alert = false;
        var planet_string = $"{name} {scr_roman(_run)}";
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
            delete_features(p_feature[_run], eP_FEATURES.GENE_STEALER_CULT);
            adjust_influence(eFACTION.TYRANIDS, -25, _run, self);
        }

        if (make_alert) {
            if (origional_owner == eFACTION.PLAYER) {
                current_owner = eFACTION.PLAYER;
                who_return = "your";
            } else if (origional_owner == eFACTION.MECHANICUS || planet_type == "Forge") {
                who_return = "mechanicus";
                obj_controller.disposition[3] += 10;
                current_owner = eFACTION.MECHANICUS;
            } else if (planet_type != "Dead") {
                who_return = "the governor";
                if (who_cleansed == "tau") {
                    who_return = "a more suitable governer";
                }
                current_owner = eFACTION.IMPERIUM;
            }
            scr_gov_disp(name, _run, 10);
            scr_event_log("", $"{who_cleansed} cleansed from {planet_string}", name);
            scr_alert("green", "owner", $"{who_cleansed} cleansed from {planet_string}. Control returned to {who_return}", x, y);
        }
    }

    if (p_raided[_run] > 0) {
        p_raided[_run] = 0;
    }
}