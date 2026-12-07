/// @self Asset.GMObject.obj_star
function scr_enemy_ai_a() {
    var _garrison = noone;
    for (var i = 1; i <= planets; i++) {
        _garrison = get_garrison(i);
        _garrison.increase_time_on_planet();
        get_sabatours(i);
        get_planet_data(i);
    }
    // guardsmen hop from planet to planet
    // not sure we really need this as it's handled with tht navy fleet functions but fuck it updated it and leaving it fot the sec
    if (system_guard_total() > 0 && present_fleet[eFACTION.IMPERIUM]) {
        var _guard_planets = guard_find_planet_with_most_enemy_forces(self);

        if (_guard_planets[0] > 0 && _guard_planets[1] > 0) {
            var _next = _guard_planets[0];
            var _current = _guard_planets[1];
            p_guardsmen[_next] = p_guardsmen[_current];
            p_guardsmen[_current] = 0;
        }
    }

    if ((obj_controller.faction_defeated[10] > 0) && (obj_controller.faction_gender[10] == 2)) {
        for (var cur_planet = 1; cur_planet <= planets; cur_planet++) {
            if (array_length(p_feature[cur_planet]) != 0) {
                if ((planet_feature_bool(p_feature[cur_planet], eP_FEATURES.CHAOSWARBAND) == 1) && (p_chaos[cur_planet] <= 0)) {
                    delete_features(p_feature[cur_planet], eP_FEATURES.CHAOSWARBAND);
                }
            }
        }
    }

    // checking for inquisition dead world inspections here
    if (present_fleet[eFACTION.PLAYER] >= 0 && !present_fleet[eFACTION.INQUISITION]) {
        inquisitor_inspect_base();
    }

    var rand = 0;
    for (var _run = 1; _run <= planets; _run++) {
        ensure_no_planet_negatives(_run);
        var _planet_data = get_planet_data(_run);
        with (_planet_data) {
            planet_end_turn_combat();
        }
    } // end repeat here

    // quene player battles here

    // End quene player battles

    scr_star_ownership(true);

    // Restock PDF and military
    for (var i = 1; i <= planets; i++) {
        if (p_type[i] == "Daemon") {
            p_heresy[i] = 200;
            p_owner[i] = eFACTION.CHAOS;
        }

        if ((p_population[i] <= 0) && (p_large[i] == 0) && (p_chaos[i] == 0) && (p_traitors[i] == 0) && (p_tau[i] == 0) && (p_type[i] != "Daemon")) {
            p_heresy[i] = 0;
        }
        if ((p_population[i] < 1) && (p_large[i] == 1)) {
            p_population[i] = p_population[i] * 100000000;
            p_large[i] = 0;
        }

        if ((p_owner[i] == eFACTION.IMPERIUM) && (p_type[i] != "Dead") && (planets >= i) && (p_tyranids[i] == 0) && (p_chaos[i] == 0) && (p_traitors[i] == 0) && (p_eldar[i] == 0) && (p_tau[i] == 0)) {
            var military = 0;
            var pdf = 0;
            var contin = 0;
            var rando = floor(random(100)) + 1;

            if (p_population[i] >= 10000000) {
                military = p_population[i] / 470;
                pdf = floor(military * 0.75);
                military = floor(military * 0.25);
            }
            if ((p_population[i] >= 5000000) && (p_population[i] < 10000000)) {
                military = p_population[i] / 200;
                pdf = floor(military * 0.75);
                military = floor(military * 0.25);
            }
            if ((p_population[i] >= 100000) && (p_population[i] < 5000000)) {
                military = p_population[i] / 50;
                pdf = floor(military * 0.75);
                military = floor(military * 0.25);
            }
            if (p_large[i] == 1) {
                military = military * 1000000000;
                pdf *= 1000000000;
            }

            if ((p_large[i] == 0) && (rando < 50) && (military != 0) && (pdf != 0)) {
                if ((p_pdf[i] < pdf) && (rando < 50)) {
                    rando = 10;
                    contin = max(floor(p_pdf[i] * 1.02), 1000);
                    p_population[i] -= contin;
                    p_pdf[i] += contin;
                }
            }
            if ((p_large[i] == 1) && (rando < 50) && (military != 0) && (pdf != 0)) {
                if ((p_pdf[i] < pdf) && (rando < 50)) {
                    rando = 10;
                    contin = 0.01 * p_population[i];
                    p_pdf[i] += contin * 1250000;
                }
            }

            if (p_large[i] == 1) {
                military = floor(p_population[i] * 1250000);
                pdf = military * 3;
            }
            if ((p_population[i] < 100000) && (p_population[i] > 5) && (p_large[i] == 0)) {
                pdf = floor(p_population[i] / 25);
            }
            if ((p_population[i] < 2000) && (p_population[i] > 5) && (p_large[i] == 0)) {
                pdf = floor(p_population[i] / 10);
            }

            if ((p_large[i] == 0) && (rando < 3)) {
                if ((p_pdf[i] < pdf) && (rando < 3)) {
                    contin = max(floor(p_pdf[i] * 1.02), 1000);
                    p_population[i] -= contin;
                    p_pdf[i] += contin;
                }
            }
            if ((p_large[i] == 1) && (rando < 3)) {
                if ((p_pdf[i] < pdf) && (rando < 3)) {
                    contin = 0.01 * p_population[i];
                    p_pdf[i] += floor(contin * 1250000);
                }
            }
        }
    }
}
