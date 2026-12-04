function return_lost_ships_chance() {
    for (var i = 0; i < array_length(obj_ini.ship_data); i++) {
        if (fetch_ship(i).location == "Lost") {
            if (roll_dice_chapter(1, 100, "high") > 97) {
                return_lost_ship();
            }
        }
    }
}

function return_lost_ship() {
    var _return_id = get_valid_player_ship("Lost");
    if (_return_id != -1) {
        var _ship = fetch_ship(_return_id);
        var _lost_fleet = noone;
        with (obj_p_fleet) {
            if (action == "Lost") {
                _lost_fleet = id;
                break;
            }
        }
        var _star = instance_find(obj_star, irandom(instance_number(obj_star) - 1));
        var _new_fleet = create_player_fleet(_star.x, _star.y);
        _ship.location = _star.name;
        if (_lost_fleet != noone) {
            find_and_move_ship_between_fleets(_lost_fleet, _new_fleet, _return_id);
            if (player_fleet_ship_count(_lost_fleet) == 0) {
                with (_lost_fleet) {
                    instance_destroy();
                }
            }
        } else {
            add_ship_to_fleet(_return_id, _new_fleet);
        }

        var _return_defect = roll_dice_chapter(1, 100, "high");
        var _text = $"The ship {_ship.name} has returned to real space and is now orbiting the {_star.name} system\n";

        static unit_effects = {
            "geller_fail": function(unit) {
                unit.edit_corruption(max(0, irandom_range(20, 120) - unit.piety));
            },
        };
        if (_return_defect < 90) {
            var _units = collect_role_group("all", [_star.name, 0, _return_id], false, {}, true);
            _units.shuffle();
            var _bool_units = bool(_units.number());

            if (_return_defect > 80) {
                _ship.hp *= random_range(0.2, 0.8);
                _text += "Reports indicate it has suffered damage as a result of its time in the warp";
            } else if (_return_defect > 70) {
                var _techs = _units.get_from({group: SPECIALISTS_TECHS});
                if (bool(_techs.number())) {
                    _techs.kill_percent(100);
                }
            } else if (_return_defect > 60) {
                if (_bool_units) {
                    _text += "While in the warp the geller fields temporarily went down leaving the ships crew to face the horror of the warp";
                    _units.for_each(unit_effects.geller_fail);
                }
            } else if (_return_defect > 50) {
                if (_units.number() > 1) {
                    _text += "The ship was stuck in the warp for many years so many that even the resolve of the marines began to breakdown, there was a mutiny as many marines thought they would be best to try their luck as renegades in the warp. Those who remained loyal to you prevailed but their geneseed was burnt for fear of corruption";
                    _units.kill_percent(50, true, false);
                }
            } else if (_return_defect > 40) {
                if (_bool_units) {
                    _text += "The ship is empty, what happened to the original crew is a mystery";
                    _units.kill_percent(100, false, false);
                }
            } else if (_return_defect > 20) {
                _text += $"The fate of your ship {_ship.name} has now become clear\n A Chaos fleet has warped into the {_star.name} system with your once prized ship now a part of it";
                if (_bool_units) {
                    _text += "You must assume the worst for your crew";
                    _units.kill_percent(100, false, false);
                }

                scr_kill_ship(_return_id);
                var _chaos_fleet = spawn_chaos_fleet_at_system(_star);
                var fleet_strength = floor(((100 - roll_dice_chapter(1, 100, "low")) / 10) + 3);
                distribute_strength_to_fleet(fleet_strength, _chaos_fleet);
                with (_new_fleet) {
                    instance_destroy();
                }
            } else {
                _text += $"The fate of your ship {_ship.name} has now become clear. While it did not survive its travels through the warp and tore itself apart somewhere in the {_star.name} system.";
                scr_kill_ship(_return_id);
                if (player_fleet_ship_count(_new_fleet) == 0) {
                    with (_new_fleet) {
                        instance_destroy();
                    }
                }
                if (_units.number() > 0) {
                    _text += "Some of your astartes may have been able to jetison and survive the ships destruction";
                }
            }
        }
        scr_popup("Ship Returns", _text, "lost_warp", "");
        if (_lost_fleet != noone) {
            if (!player_fleet_ship_count(_lost_fleet)) {
                with (_lost_fleet) {
                    instance_destroy();
                }
            }
        }
    }
}

function get_player_ships(location = "", name = "") {
    var _ships = [];
    for (var i = 0; i < array_length(obj_ini.ship_data); i++) {
        var _ship = fetch_ship(i);
        if (_ship.name == "") {
            continue;
        }
        if (name != "" && _ship.name != name) {
            continue;
        }
        if (location == "" || _ship.location == location) {
            array_push(_ships, i);
        }
    }
    return _ships;
}

function new_player_ship_defaults(ship_class) {
    with (obj_ini) {
        array_push(ship_data, new ShipStruct(ship_class));
    }
    return array_length(obj_ini.ship_data) - 1;
}

function get_valid_player_ship(location = "", name = "") {
    for (var i = 0; i < array_length(obj_ini.ship_data); i++) {
        var _ship = fetch_ship(i);
        if (_ship.name == "") {
            continue;
        }
        if (name != "" && _ship.name != name) {
            continue;
        }
        if (location == "" || _ship.location == location) {
            return i;
        }
    }
    return -1;
}

function loose_ship_to_warp_event() {
    var eligible_fleets = [];
    with (obj_p_fleet) {
        if (action == "move") {
            array_push(eligible_fleets, id);
        }
    }

    if (array_length(eligible_fleets) == 0) {
        exit;
    }

    var _fleet = array_random_element(eligible_fleets);
    var _ships = _fleet.full_ship_array();
    var _ship_index = array_random_element(_ships);

    var text = "The ";
    text += $"{ship_class_name(_ship_index)} has been lost to the miasma of the warp.";

    var marine_count = scr_count_marines_on_ship(_ship_index);
    if (marine_count > 0) {
        text += $"  {marine_count} Battle Brothers were onboard.";
    }
    scr_event_log("red", text);
    var _lost_ship_fleet = noone;
    with (obj_p_fleet) {
        if (action == "Lost") {
            _lost_ship_fleet = id;
        }
    }
    if (_lost_ship_fleet == noone) {
        _lost_ship_fleet = create_player_fleet(-500, -500);
    }

    find_and_move_ship_between_fleets(_fleet, _lost_ship_fleet, _ship_index);
    with (_lost_ship_fleet) {
        set_fleet_location("Lost");
    }

    var unit;
    for (var company = 0; company <= obj_ini.companies; company++) {
        for (var marine = 0; marine < array_length(obj_ini.TTRPG[company]); marine++) {
            unit = fetch_unit([company, marine]);
            if (!is_struct(unit)) {
                continue;
            }
            if (unit.ship_location == _ship_index) {
                unit.location_string = "Lost";
            }
        }
        for (var vehicle = 1; vehicle <= 100; vehicle++) {
            if (obj_ini.veh_lid[company][vehicle] == _ship_index) {
                obj_ini.veh_loc[company][vehicle] = "Lost";
            }
        }
    }

    _lost_ship_fleet.action = "Lost";
    _lost_ship_fleet.beyond_engagement = false;
    fleet_unregister_from_star(_lost_ship_fleet);
    _lost_ship_fleet.alarm[1] = 2;

    scr_popup("Ship Lost", text, "lost_warp", "");

    if (player_fleet_ship_count(_fleet) == 0) {
        with (_fleet) {
            instance_destroy();
        }
    }
}

function new_player_ship(type, start_loc = "home", new_name = "") {
    var index = new_player_ship_defaults(type);
    var _names = [];
    for (var i = 0; i < array_length(obj_ini.ship_data); i++) {
        array_push(_names, fetch_ship(i).name);
    }

    for (var k = 0; k <= 200; k++) {
        if (new_name == "") {
            new_name = global.name_generator.GenerateFromSet("imperial_ship");
            if (array_contains(_names, new_name)) {
                new_name = "";
            }
        } else {
            break;
        }
    }

    if (start_loc == "home") {
        start_loc = obj_ini.home_name;
    }

    var _struct = obj_ini.ship_data[index];
    _struct.location = start_loc;
    _struct.name = new_name;
    _struct.class = type;
    _struct.sprite_index = ship_default_sprite(type);

    if (string_count("Battle Barge", type) > 0) {
        with (_struct) {
            left_broad_positions = [
                {ship_position: [162, 36], slot_size: 2, weapon: false, facing: "left"},
                {ship_position: [173, 36], slot_size: 2, weapon: false, facing: "left"},
                {ship_position: [185, 36], slot_size: 2, weapon: false, facing: "left"},
                {ship_position: [197, 36], slot_size: 2, weapon: false, facing: "left"},
                {ship_position: [210, 36], slot_size: 2, weapon: false, facing: "left"},
                {ship_position: [222, 36], slot_size: 2, weapon: false, facing: "left"},
            ];
            right_broad_positions = [
                {ship_position: [162, 75], slot_size: 2, weapon: false, facing: "right"},
                {ship_position: [173, 75], slot_size: 2, weapon: false, facing: "right"},
                {ship_position: [185, 75], slot_size: 2, weapon: false, facing: "right"},
                {ship_position: [197, 75], slot_size: 2, weapon: false, facing: "right"},
                {ship_position: [210, 75], slot_size: 2, weapon: false, facing: "right"},
                {ship_position: [222, 75], slot_size: 2, weapon: false, facing: "right"},
            ];
            for (var i = 0; i < array_length(left_broad_positions); i++) {
                add_weapon_to_slot("Macro Cannon", {}, left_broad_positions[i]);
                add_weapon_to_slot("Macro Cannon", {}, right_broad_positions[i]);
            }
            forward_positions = [
                {ship_position: [88, 6], slot_size: 3, weapon: false, facing: "front"},
                {ship_position: [88, 106], slot_size: 3, weapon: false, facing: "front"},
                {ship_position: [281, 90], slot_size: 3, weapon: false, facing: "front"},
                {ship_position: [281, 19], slot_size: 3, weapon: false, facing: "front"},
                {ship_position: [283, 56], slot_size: 4, weapon: false, facing: "front"},
            ];
            for (var i = 0; i < array_length(forward_positions); i++) {
                if (forward_positions[i].slot_size == 3) {
                    add_weapon_to_slot("Torpedoes", {}, forward_positions[i]);
                } else {
                    add_weapon_to_slot("Macro Bombardment Cannons", {}, forward_positions[i]);
                }
            }
            add_weapon_to_ship("Thunderhawk Launch Bays");
            size = 3;
            capacity = 600;
            turning_speed = 0.2;
            max_speed = 20;
            hp = 1200;
            max_hp = 1200;
            side_armour = 6;
            rear_armour = 3;
            shields = 1;
            minimum_tech_requirements = 20;
            turrets = [{}, {}, {}];
        }
    }

    if (string_count("Strike Cruiser", type) > 0) {
        with (_struct) {
            left_broad_positions = [
                {ship_position: [56, 37], slot_size: 2, weapon: false, facing: "left"},
                {ship_position: [65, 37], slot_size: 2, weapon: false, facing: "left"},
                {ship_position: [74, 37], slot_size: 2, weapon: false, facing: "left"},
                {ship_position: [83, 37], slot_size: 2, weapon: false, facing: "left"},
            ];
            right_broad_positions = [
                {ship_position: [56, 37], slot_size: 2, weapon: false, facing: "right"},
                {ship_position: [65, 37], slot_size: 2, weapon: false, facing: "right"},
                {ship_position: [74, 37], slot_size: 2, weapon: false, facing: "right"},
                {ship_position: [83, 37], slot_size: 2, weapon: false, facing: "right"},
            ];
            for (var i = 0; i < array_length(left_broad_positions); i++) {
                add_weapon_to_slot("Macro Cannon", {}, left_broad_positions[i]);
                add_weapon_to_slot("Macro Cannon", {}, right_broad_positions[i]);
            }
            add_weapon_to_ship("Thunderhawk Launch Bays");
            add_weapon_to_ship("Bombardment Cannons");
            size = 2;
            capacity = 250;
            turning_speed = 0.25;
            max_speed = 25;
            hp = 600;
            max_hp = 600;
            front_armour = 6;
            side_armour = 4;
            rear_armour = 3;
            shields = 6;
            minimum_tech_requirements = 14;
            turrets = [{}];
        }
    }

    if (string_count("Gladius", type) > 0) {
        with (_struct) {
            add_weapon_to_ship("Macro Cannon");
            turrets = [{}];
            hp = 200;
            max_hp = 200;
            capacity = 30;
            turning_speed = 0.3;
            max_speed = 30;
            front_armour = 5;
            side_armour = 4;
            rear_armour = 1;
            shields = 1;
            minimum_tech_requirements = 6;
        }
    }

    if (string_count("Hunter", type) > 0) {
        with (_struct) {
            add_weapon_to_ship("Torpedoes");
            add_weapon_to_ship("Macro Cannon");
            turrets = [{}];
            hp = 200;
            max_hp = 200;
            capacity = 25;
            turning_speed = 0.4;
            max_speed = 38;
            front_armour = 4;
            side_armour = 3;
            rear_armour = 1;
            shields = 1;
            minimum_tech_requirements = 8;
        }
    }

    if (string_count("Gloriana", type) > 0) {
        with (_struct) {
            add_weapon_to_ship("Lance Battery", {facing: "right"});
            add_weapon_to_ship("Lance Battery", {facing: "left"});
            add_weapon_to_ship("Lance Battery", {facing: "front"});
            add_weapon_to_ship("Plasma Cannon");
            add_weapon_to_ship("Macro Bombardment Cannons");
            turrets = [{}, {}, {}, {}, {}, {}, {}, {}];
            hp = 2400;
            max_hp = 2400;
            size = 3;
            capacity = 800;
            turning_speed = 0.23;
            max_speed = 23;
            front_armour = 6;
            side_armour = 8;
            rear_armour = 2;
            shields = 24;
        }
    }

    return index;
}

function ship_class_name(index) {
    var _ship = fetch_ship(index);
    return $"{_ship.class} '{_ship.name}'";
}

function player_ships_class(index) {
    var _escorts = [
        "Escort",
        "Hunter",
        "Gladius",
    ];
    var _capitals = [
        "Gloriana",
        "Battle Barge",
        "Capital",
    ];
    var _frigates = [
        "Strike Cruiser",
        "Frigate",
    ];
    var _ship_name_class = fetch_ship(index).class;
    if (array_contains(_escorts, _ship_name_class)) {
        return "escort";
    } else if (array_contains(_capitals, _ship_name_class)) {
        return "capital";
    } else if (array_contains(_frigates, _ship_name_class)) {
        return "frigate";
    }
    return _ship_name_class;
}

function ship_bombard_score(ship_id) {
    var _bomb_score = 0;
    var _weapons = fetch_ship(ship_id).weapons;
    for (var i = 0; i < array_length(_weapons); i++) {
        if (is_struct(_weapons[i])) {
            _bomb_score += _weapons[i].bombard_value;
        }
    }
    return _bomb_score;
}
