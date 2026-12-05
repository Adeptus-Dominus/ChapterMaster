/// @param {Id.Instance.obj_p_fleet} fleet
/// @param {Id.Instance.obj_fleet} combat
function add_fleet_ships_to_combat(fleet, combat) {
    var _ships = fleet.full_ship_array();
    for (var i = 0; i < array_length(_ships); i++) {
        var _ship_id = _ships[i];
        var _ship = fetch_ship(_ship_id);
        if (_ship.hp <= 0 || _ship.name == "" || _ship.refittment_time > 0) {
            continue;
        }
        if (_ship.size >= 3) {
            combat.capital++;
        } else if (_ship.size == 2) {
            combat.frigate++;
        } else if (_ship.size == 1) {
            combat.escort++;
        }
        array_push(combat.ship_data, _ship);
        array_push(combat.ship_id, _ship_id);
    }

    combat.capital_max = combat.capital;
    combat.frigate_max = combat.frigate;
    combat.escort_max = combat.escort;
}

/// @param {Id.Instance.obj_fleet} combat
function sort_ships_into_columns(combat) {
    with (combat) {
        for (var i = 0; i < array_length(ship_data); i++) {
            var _ship = ship_data[i];
            if (_ship.size >= 3) {
                column_num[3]++;
            } else if (_ship.size == 2) {
                column_num[4]++;
            } else if (_ship.size == 1) {
                column_num[5]++;
            }
        }
    }
}

/// @self Asset.GMObject.obj_fleet
function player_fleet_ship_spawner() {
    var _x = 224;
    var _height = 0;
    var _size = 0;
    for (var col = 5; col > 0; col--) {
        if (col < 5) {
            _x -= column_width[col];
        }

        if (column_num[col] <= 0) {
            continue;
        }

        if (column[col] == "capital") {
            _height = 160;
            _size = 3;
        } else if (column[col] == "frigate" || column[col] == "Strike Cruiser") {
            _height = 96;
            _size = 2;
        } else {
            _height = 64;
            _size = 1;
        }

        var _total_height = max(column_num[col], 1) * _height;
        var _y = ((room_height / 2) - (_total_height / 2)) + 64;
        if (column_num[col] == 1) {
            _y += 20;
        }

        for (var i = 0; i < array_length(ship_data); i++) {
            var _ship = ship_data[i];
            var _matches = false;
            if (_size >= 3) {
                _matches = _ship.size >= 3;
            } else if (_size == 2) {
                _matches = _ship.size == 2 || _ship.class == "Strike Cruiser";
            } else {
                _matches = _ship.size == 1 || _ship.class == "Gladius" || _ship.class == "Hunter";
            }
            if (!_matches) {
                continue;
            }

            var _ship_instance = noone;
            if (_size >= 3) {
                _ship_instance = instance_create(_x, _y, obj_p_capital);
            } else if (_size == 2) {
                _ship_instance = instance_create(_x, _y, obj_p_cruiser);
            } else {
                _ship_instance = instance_create(_x, _y, obj_p_escort);
            }
            _y += _height;
            _ship_instance.ship_id = ship_id[i];
            with (_ship_instance) {
                setup_player_combat_ship();
            }
        }
    }
}

/// @self Asset.GMObject.obj_p_ship
function setup_player_combat_ship() {
    action = "";
    direction = 0;

    ship_data = fetch_ship(ship_id);
    weapons = ship_data.weapons;
    for (var i = 0; i < array_length(weapons); i++) {
        if (is_struct(weapons[i])) {
            weapons[i].ship = id;
            weapons[i].cooldown_timer = 0;
            weapons[i].target = noone;
        }
    }

    name = ship_data.name;
    class = ship_data.class;
    hp = ship_data.hp;
    maxhp = ship_data.max_hp;
    size = ship_data.size;
    conditions = ship_data.conditions;
    leadership = ship_data.leadership;
    turrets = array_length(ship_data.turrets);
    ship_colour = obj_controller.body_colour_replace;
    max_speed = ship_data.max_speed;
    turning_speed = ship_data.calc_turn_speed();
    speed_up = ship_data.final_acceleration();
    speed_down = ship_data.deceleration();
    front_armour = ship_data.front_armour;
    side_armour = ship_data.side_armour;
    rear_armour = ship_data.rear_armour;
    armour_other = side_armour;
    sprite_index = ship_data.sprite_index;

    var _shield_hp = ship_data.shields * 100;
    shields = new ShipShieldGenerator({
        shields: _shield_hp,
        maxshields: _shield_hp,
        recharge_rate: ship_data.shields_recharge_rate,
        shields_reboot_time: ship_data.shields_reboot_time,
        ship: id,
    });

    // STC Bonuses
    if (obj_controller.stc_bonus[5] == 5) {
        front_armour = round(front_armour * 1.1);
        side_armour = round(side_armour * 1.1);
    }
    if (obj_controller.stc_bonus[6] == 2) {
        front_armour = round(front_armour * 1.1);
        side_armour = round(side_armour * 1.1);
    }
    armour_other = side_armour;

    board_marine = [];
    boarders = 0;
    for (var co = 0; co <= obj_ini.companies; co++) {
        for (var i = 0; i < company_length(co); i++) {
            var unit = fetch_unit([co, i]);
            if (!is_struct(unit)) {
                continue;
            }
            if (unit.ship_location != ship_id) {
                continue;
            }
            if (unit.is_boarder && unit.hp() > (unit.max_health() / 10)) {
                array_push(board_marine, unit);
                boarders += 1;
            }
            if (co == 0 && master_present == 0 && i < 100) {
                if (unit.role() == obj_ini.player_role_data[eROLE.CHAPTERMASTER].role) {
                    master_present = 1;
                    obj_fleet.control = true;
                }
            }
        }
    }

    if (boarders > 0) {
        if (obj_controller.command_set[25] == 1) {
            board_capital = true;
        }
        if (obj_controller.command_set[26] == 1) {
            board_frigate = true;
        }
    }

    if (hp <= 0) {
        x = -1000;
        y = room_height / 2;
    }
}
