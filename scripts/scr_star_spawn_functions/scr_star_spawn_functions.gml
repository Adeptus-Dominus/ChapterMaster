/// @self Struct.PlanetData
function planet_data_game_start_data() {
    planet_data_setup_population();

    // Sets military on planet
    if (population >= 10000000) {
        var military = population / 470;
        set_guardsmen(floor(military * 0.25));
        set_pdf(floor(military * 0.75));
    }
    if ((population >= 5000000) && (population < 10000000)) {
        var military = population / 200;
        set_guardsmen(floor(military * 0.25));
        set_pdf(floor(military * 0.75));
    }
    if ((population >= 100000) && (population < 5000000)) {
        var military = population / 50;
        set_guardsmen(floor(military * 0.25));
        set_pdf(floor(military * 0.75));
    }
    if ((population < 100000) && (population > 5) && (large_population == 0)) {
        set_pdf(floor(population / 25));
    }
    if ((population < 2000) && (population > 5) && (large_population == 0)) {
        set_pdf(floor(population / 10));
    }
    if (large_population == 1) {
        set_guardsmen(floor(population * 1250000));
        set_pdf(guardsmen * 3);
    }

    if ((population < 1000000) && (large_population == 0)) {
        system.p_pop[planet] = string(population);
    }
    if ((population > 999999) && (large_population == 0) && (population < 1000000000)) {
        system.p_pop[planet] = string(population / 1000000) + "M";
    }
    if (large_population == 1) {
        system.p_pop[planet] = string(population) + "B";
    }

    if (is_craftworld == 1) {
        set_guardsmen(0);
        set_pdf(0);
        system.p_eldar[planet] = 6;
        system.owner = eFACTION.ELDAR;
        system.p_owner[1] = eFACTION.ELDAR;
        system.warp_lanes = [];
        system.x2 = 0;
    }

    planet_data_setup_dock();
}

/// @self Struct.PlanetData
function planet_data_setup_dock() {
    if (has_feature(eP_FEATURES.SHIP_DOCK)) {
        return;
    }

    var _size = 0;
    switch (planet_type) {
        case "Forge":
            _size = 3;
            break;
        case "Hive":
        case "Temperate":
        case "Shrine":
            if (irandom(1) == 0) {
                _size = choose(1, 2);
            }
            break;
        case "Feudal":
        case "Desert":
        case "Agri":
        case "Ice":
            if (irandom(3) == 0) {
                _size = 1;
            }
            break;
        case "Lava":
            if (irandom(4) == 0) {
                _size = 1;
            }
            break;
    }

    if (_size > 0) {
        add_feature(eP_FEATURES.SHIP_DOCK, {size: _size});
    }
}

/// @self Struct.PlanetData
function planet_data_setup_population() {
    var _data = type_data();
    set_max_population(_data.max_population);
    set_large_population(_data.population_start_large);
    var _range_func = large_population ? random_range : irandom_range;
    set_population(_range_func(_data.min_start_population, _data.max_population));
    set_fortification_level(irandom_range(_data.fortified_min_start, _data.fortified_max_start));
    set_star_station(irandom_range(_data.planet_station_start_min, _data.planet_station_start_max));
}

/// @self Struct.PlanetData
function planet_data_setup_start_features() {
    if (array_length(features) > 0 || current_owner == eFACTION.PLAYER) {
        return;
    }

    var ranb = 0;
    var goo = 0;
    for (var j = 0; j < 10; j++) {
        if ((goo == 0) && (irandom(9) < 2)) {
            ranb = floor(random(6)) + 1;

            switch (system.name) {
                case "Vulvis Major":
                    ranb = 1;
                    break;
                case "Necron Assrape":
                    ranb = 2;
                    break;
                case "Morrowynd":
                    ranb = 5;
                    break;
            }

            switch (ranb) {
                case 1:
                    add_feature(eP_FEATURES.SORORITAS_CATHEDRAL);
                    if (corruption > 10) {
                        set_corruption(corruption - 10);
                    }
                    var _sisters = edit_forces(eFACTION.ECCLESIARCHY, choose(2, 2, 3));
                    alter_influence(eFACTION.ECCLESIARCHY, (_sisters * 10) - irandom(3));
                    goo = 1;
                    break;
                case 2:
                    if ((planet_type != "Hive") && (planet_type != "Lava")) {
                        add_feature(eP_FEATURES.NECRON_TOMB);
                        goo = 1;
                    }
                    break;
                case 3:
                    add_feature(eP_FEATURES.ARTIFACT);
                    goo = 1;
                    break;
                case 4:
                    add_feature(eP_FEATURES.STC_FRAGMENT);
                    goo = 1;
                    break;
                case 5:
                    if ((planet_type != "Ice") && (planet_type != "Dead") && (planet_type != "Feudal")) {
                        goo = 1;
                        add_feature(eP_FEATURES.ANCIENT_RUINS);
                    }
                    break;
                // Alternative spawn for Necron Tomb, probably needs merging with the other method.
                case 6:
                    if ((planet_type == "Ice") || (planet_type == "Dead")) {
                        add_feature(eP_FEATURES.NECRON_TOMB);
                        goo = 1;
                    }
                    break;
                case 7:
                    if ((planet_type == "Dead") || (planet_type == "Desert")) {
                        var randum = floor(random(100)) + 1;
                        if (randum <= 25) {
                            add_feature(eP_FEATURES.CAVE_NETWORK);
                            goo = 1;
                        }
                    }
                    break;
            }
        }
    }
}

/// @self Struct.PlanetData
function planet_data_ai_enemy_start_forces() {
    if (system.owner == eFACTION.TYRANIDS) {
        if (population > 0) {
            edit_forces(eFACTION.TYRANIDS, 1);
            if ((planet_type == "Forge") || (planet_type == "Hive")) {
                edit_forces(eFACTION.TYRANIDS, choose(4, 5, 5));
            }
        }
    } else if (system.owner == eFACTION.GENESTEALER) {
        if (population > 0) {
            var new_cult = add_feature(eP_FEATURES.GENE_STEALER_CULT);
            new_cult.cult_age = irandom(300);
            alter_influence(eFACTION.TYRANIDS, (new_cult.cult_age / 10 + irandom(30)) - population_influences[eFACTION.TYRANIDS]);
            edit_forces(eFACTION.TYRANIDS, min(3, floor(population_influences[eFACTION.TYRANIDS] / 15)));
            if (planet_forces[eFACTION.TYRANIDS] != 0) {
                new_cult.hiding = false;
            }
        }
        set_new_owner(eFACTION.IMPERIUM);
    } else if (system.owner == eFACTION.ORK) {
        if (population > 0) {
            edit_forces(eFACTION.ORK, choose(1, 2, 3, 3, 4, 5));
            if ((planet_type == "Forge") || (planet_type == "Hive")) {
                edit_forces(eFACTION.ORK, choose(4, 5));
            }
        }
    }

    if ((current_owner == eFACTION.TAU) && (guardsmen > 0)) {
        edit_pdf(guardsmen);
        set_guardsmen(0);
    }
    if ((planet_type == "Shrine") && (current_owner != eFACTION.PLAYER) && (origional_owner != eFACTION.PLAYER)) {
        set_new_owner(eFACTION.ECCLESIARCHY);
        system.p_first[planet] = eFACTION.ECCLESIARCHY;
        edit_forces(eFACTION.ECCLESIARCHY, 4);
        alter_influence(eFACTION.ECCLESIARCHY, (planet_forces[eFACTION.ECCLESIARCHY] * 10) - irandom(5));
    }

    if ((system.name == "Kim Jong") && (system.owner == eFACTION.CHAOS)) {
        if (planet_type != "Dead") {
            set_corruption(100);
            edit_forces(eFACTION.HERETICS, 2);
        }
    }
}
