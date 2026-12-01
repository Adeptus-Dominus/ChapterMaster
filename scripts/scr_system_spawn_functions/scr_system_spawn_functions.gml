global.planet_types = [
    "Dead",
    "Ice",
    "Temperate",
    "Feudal",
    "Shrine",
    "Agri",
    "Death",
    "Hive",
    "Forge",
    "Desert",
    "Lava",
];

enum ePLAYER_BASE {
    NONE = 0,
    HOME_WORLD = 1,
    FLEET_BASED = 2,
    PENITENT = 3,
}

function find_player_spawn_star() {
    var _chosen_star = noone;
    var _allowable = false;
    var _allowables = [
        "Temperate",
        "Feudal",
        "Agri",
        "Death",
        "Ice",
        "Desert",
        "Lava",
    ];
    for (var i = 0; i < 100; i++) {
        var x_loc = irandom_range(0 + (room_width / 2), room_width - (room_width / 2));
        var y_loc = irandom_range(0 + (room_height / 2), room_height - (room_height / 2));
        if (obj_ini.homeworld_relative_loc == 0) {
            if (irandom(1)) {
                y_loc = choose(0, room_height);
                x_loc = irandom(room_width);
            } else {
                x_loc = choose(0, room_width);
                y_loc = irandom(room_height);
            }
        }
        _chosen_star = instance_nearest(x_loc, y_loc, obj_star);
        if (instance_exists(_chosen_star)) {
            for (var p = 0; p < array_length(_chosen_star.p_type); p++) {
                if (array_contains(_allowables, _chosen_star.p_type[p])) {
                    _allowable = true;
                }
            }
        }
        if (_allowable) {
            break;
        }
        instance_deactivate_object(_chosen_star);
    }
    instance_activate_all();
    return _chosen_star;
}

/// @self Id.Instance.obj_star
/// @param {Real} home_planet
function player_home_planet(home_planet) {
    var _star_names = global.name_generator.name_sets.star;
    p_type[home_planet] = obj_ini.home_type;
    planet[home_planet] = 1;
    obj_ini.home_planet = home_planet;

    if (obj_ini.home_name != "random") {
        _star_names.AddUsedName(obj_ini.home_name);
        var _old_name_star = find_star_by_name(obj_ini.home_name);
        if (_old_name_star != noone) {
            _old_name_star.name = global.name_generator.GenerateFromSet("star", false);
        }
        name = obj_ini.home_name;
    }
    get_planet_data(home_planet).add_feature(eP_FEATURES.MONASTERY);
    p_owner[home_planet] = eFACTION.PLAYER;

    p_first[home_planet] = eFACTION.PLAYER; //monestary
    if (obj_ini.homeworld_rule != 1) {
        dispo[home_planet] = -5000;
    }

    if (obj_ini.home_type == "Shrine") {
        known[eFACTION.ECCLESIARCHY] = 1;
    }
    if (obj_ini.recruiting_type == "Shrine") {
        known[eFACTION.ECCLESIARCHY] = 1;
    }

    p_lasers[home_planet] = 8;
    p_silo[home_planet] = 100;
    p_defenses[home_planet] = 75;
    if (obj_ini.custom == eCHAPTER_TYPE.PREMADE) {
        p_lasers[home_planet] = 32;
        p_silo[home_planet] = 300;
        p_defenses[home_planet] = 225;
    }

    var _planet_types = global.planet_types;
    if (p_type[home_planet] == "random") {
        p_type[home_planet] = array_random_element(_planet_types);
    }
    if (global.chapter_name != "Lamenters") {
        obj_controller.recruiting_worlds += string(name) + " I|";
    }

    p_player[home_planet] = obj_ini.man_size;

    for (var co = 0; co <= obj_ini.companies; co++) {
        for (var i = 0; i < array_length(obj_ini.TTRPG[co]); i++) {
            var unit = fetch_unit([co, i]);
            if (!is_struct(unit)) {
                continue;
            }
            if (unit.location_string == name) {
                unit.planet_location = home_planet;
            }
        }
    }
}

/// @param {Real} recruit_planet
function set_player_recruit_planet(recruit_planet) {
    var _star_names = global.name_generator.name_sets.star;
    p_type[recruit_planet] = obj_ini.recruiting_type;
    if (obj_ini.fleet_type == ePLAYER_BASE.HOME_WORLD && obj_ini.recruit_relative_loc == 2) {
        // Possibly a temporary fix, Fleet-based Chapters use Homeworld names for the Recruiting stars for some reason
        if (obj_ini.recruiting_name != "random") {
            _star_names.AddUsedName(obj_ini.recruiting_name);
            if (find_star_by_name(obj_ini.recruiting_name) != noone) {
                find_star_by_name(obj_ini.recruiting_name).name = global.name_generator.GenerateFromSet("star", false);
            }
            name = obj_ini.recruiting_name;
        }
    } else {
        if (obj_ini.home_name != "random") {
            _star_names.AddUsedName(obj_ini.home_name);
            if (find_star_by_name(obj_ini.home_name) != noone) {
                find_star_by_name(obj_ini.home_name).name = global.name_generator.GenerateFromSet("star", false);
            }
            name = obj_ini.home_name;
        }
    }
    get_planet_data(recruit_planet).add_feature(eP_FEATURES.RECRUITING_WORLD); //recruiting world
    if (p_type[recruit_planet] == "random") {
        p_type[recruit_planet] = choose("Death", "Temperate", "Desert", "Ice", "Hive", "Feudal");
    }
    if (global.chapter_name != "Lamenters") {
        obj_controller.recruiting_worlds += string(name) + " II|";
    }
}

/// @desc Turns the chosen star into the player's home system, expanding it to the requested
/// planet count and placing the monastery and recruiting worlds.
/// @param {Id.Instance.obj_star} chosen_star Star to convert into the home system.
/// @returns {Undefined}
function set_player_homeworld_star(chosen_star) {
    with (chosen_star) {
        if (obj_ini.recruit_relative_loc == 1 && obj_ini.home_planet_count == 0) {
            obj_ini.home_planet_count++;
        }
        planets = obj_ini.home_planet_count + 1;

        for (var _slot = 1; _slot <= planets; _slot++) {
            if (p_owner[_slot] == eFACTION.NONE) {
                p_owner[_slot] = eFACTION.IMPERIUM;
                p_first[_slot] = eFACTION.IMPERIUM;
            }
        }

        var _home_planet = irandom_range(1, planets);

        player_home_planet(_home_planet);
        var _planet_types = global.planet_types;

        if (obj_ini.recruit_relative_loc == 1) {
            var _possible_planets = [];
            for (var i = 1; i <= planets; i++) {
                if (i != _home_planet) {
                    array_push(_possible_planets, i);
                    p_type[i] = array_random_element(_planet_types);
                }
            }
            var _recruit_star = array_random_element(_possible_planets);
            set_player_recruit_planet(_recruit_star);
        } else if (obj_ini.recruit_relative_loc == 0) {
            get_planet_data(_home_planet).add_feature(eP_FEATURES.RECRUITING_WORLD); //recruiting world
            for (var i = 1; i <= planets; i++) {
                if (i != _home_planet) {
                    p_type[i] = array_random_element(_planet_types);
                }
            }
            if (global.chapter_name != "Lamenters") {
                obj_controller.recruiting_worlds += string(name) + " II|";
            }
        } else if (obj_ini.recruit_relative_loc == 2) {
            create_recruit_system(distance_removed_star(chosen_star.x, chosen_star.y));
            for (var i = 1; i <= planets; i++) {
                if (i != _home_planet) {
                    p_type[i] = array_random_element(_planet_types);
                }
            }
        }
    }
}

function create_recruit_system(star) {
    with (star) {
        var _recruit_planet = irandom_range(1, planets);
        set_player_recruit_planet(_recruit_planet);
    }
}


function system_setup_main() {
    // Planet start population/fortification/station values live in datafiles/data/planet_data.json.
    for (var i = 1; i <= planets; i++) {
        var _p_d = get_planet_data(i);
        with (_p_d) {
            planet_data_game_start_data();
        }
    }

    for (var i = 1; i <= planets; i++) {
        p_guardsmen[i] = 0;
    }

    var fleet;
    var system_fleet = 0;
    var capital = 0;
    var frigate = 0;
    var escort = 0;
    // Create Imperium Fleet
    if (owner == eFACTION.IMPERIUM || owner == eFACTION.ORK || owner == eFACTION.MECHANICUS) {
        for (var g = 1; g <= planets; g++) {
            switch (p_type[g]) {
                case "Hive":
                    system_fleet += 4;
                    break;
                case "Forge":
                    system_fleet += 8;
                    break;
                case "Desert":
                case "Temperate":
                    system_fleet += 1;
                    break;
                case "Feudal":
                case "Ice":
                    system_fleet += 0.5;
                    break;
                case "Shrine":
                    system_fleet += 2;
                    break;
            }
        }

        frigate = round(system_fleet / 2);
        escort = round(system_fleet);

        if (capital < 0) {
            capital = 0;
        }
        if (frigate < 0) {
            frigate = 0;
        }
        if (escort < 0) {
            escort = 0;
        }

        if (system_fleet > 0) {
            // DISABLED FOR TESTING FLEET COMBAT
            fleet = create_enemy_fleet(x, y, eFACTION.IMPERIUM);

            fleet.capital_number = capital;
            fleet.frigate_number = frigate;
            fleet.escort_number = escort;

            // present_fleet[2]+=1;

            // Create ships here
            fleet.image_speed = 0;
            var ii = 0;
            ii += capital - 1;
            ii += round((frigate / 2));
            ii += round((escort / 4));
            if ((ii <= 1) && (capital + frigate + escort > 0)) {
                ii = 1;
            }
            fleet.image_index = ii;
        }
    }
    system_fleet = 1;
    capital = 0;
    frigate = 0;
    escort = 0;
    // Create Tau Fleet
    if (owner == eFACTION.TAU) {
        for (var i = 1; i <= planets; i++) {
            if (p_type[i] == "Desert") {
                system_fleet += 5;
            }
        }

        if (system_fleet >= 4) {
            capital = choose(1, 2, 2, 2, 3, 4);
            frigate = floor(random_range(5, 10));
            escort = floor(random_range(8, 14));
        }
        if ((system_fleet >= 1) && (system_fleet < 3)) {
            capital = choose(1, 2, 2);
            frigate = floor(random_range(4, 8));
            escort = floor(random_range(5, 12));
        }
        if (system_fleet > 0) {
            fleet = create_enemy_fleet(x, y, eFACTION.TAU);
            // Create ships here
            fleet.sprite_index = spr_fleet_tau;
            fleet.image_speed = 0;

            fleet.capital_number = capital;
            fleet.frigate_number = frigate;
            fleet.escort_number = escort;

            fleet.image_index = floor(capital + (frigate / 2) + (escort / 4));
        }

        for (var i = 1; i <= planets; i++) {
            if (p_type[i] != "Dead") {
                p_tau[i] = choose(1, 2, 3, 4);
            }
        }
        for (var i = 1; i <= planets; i++) {
            if (p_type[i] == "Desert" && p_tau[i] < 4) {
                p_tau[i] = 4;
            }
        }
        for (var i = 1; i <= planets; i++) {
            if (p_tau[i] > 0) {
                p_owner[i] = eFACTION.TAU;
                p_first[i] = eFACTION.TAU;

                switch (p_type[i]) {
                    case "Forge":
                    case "Hive":
                        p_tau[i] = choose(2, 3);
                        break;
                    case "Ice":
                        p_tau[i] = choose(1, 2);
                        break;
                    case "Temperate":
                    case "Desert":
                    case "Feudal":
                        p_tau[i] = choose(3, 3, 4, 4, 5);
                        break;
                }
            }
        }
        for (var i = 1; i <= planets; i++) {
            p_owner[i] = eFACTION.TAU;
            p_first[i] = eFACTION.TAU;
            p_influence[i][eFACTION.TAU] = 65 + irandom(15);
        }
    }
    // Create xenos and heretic start forces
    for (var i = 1; i <= planets; i++) {
        with (get_planet_data(i)) {
            planet_data_ai_enemy_start_forces();
        }
    }

    if (owner == eFACTION.GENESTEALER) {
        owner = eFACTION.TYRANIDS;
    }

    obj_controller.alarm[3] = 1;

    if ((choose(0, 1) == 1) && (planets > 0)) {
        var nostart = false;
        var aa = 0;
        var _ran_num = irandom_range(1, planets);

        if (instance_exists(obj_p_fleet)) {
            aa = instance_nearest(x, y, obj_p_fleet);
            if (point_distance(x, y, aa.x, aa.y) > 50) {
                nostart = true;
            }
        }
        if (!instance_exists(obj_p_fleet)) {
            nostart = true;
        }

        if (nostart) {
            with (get_planet_data(_ran_num)) {
                planet_data_setup_start_features();
            }
        }
    }

    var hyu = false;
    for (var i = 1; i <= planets; i++) {
        if (p_tyranids[i] >= 5) {
            p_guardsmen[i] = 0;
            p_pdf[i] = 0;
            p_population[i] = 0;
            hyu = true;
            p_owner[i] = eFACTION.TYRANIDS;
        }
        if ((p_first[i] <= eFACTION.ECCLESIARCHY) && (dispo[i] > -5000)) {
            dispo[i] = -20;
        }
    }
    if ((!hyu) && (owner == eFACTION.TYRANIDS)) {
        owner = eFACTION.IMPERIUM;
    }

    scr_star_ownership(false);

    if (p_owner[2] != eFACTION.PLAYER) {
        for (var i = 1; i <= planets; i++) {
            p_guardsmen[i] = 0;
        }
    }
}
