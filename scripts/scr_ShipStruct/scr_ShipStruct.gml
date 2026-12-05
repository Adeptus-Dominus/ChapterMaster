/// @param {Real} id Index into obj_ini.ship_data
/// @returns {Struct.ShipStruct}
function fetch_ship(id) {
    return obj_ini.ship_data[id];
}

/// @param {String} ship_name
/// @returns {Real} Ship index, or -1 when no ship matches
function get_ship_by_name(ship_name) {
    for (var i = 0; i < array_length(obj_ini.ship_data); i++) {
        var _ship = fetch_ship(i);
        if (ship_name == _ship.name) {
            return i;
        }
    }
    return -1;
}

/// @param {Real} pix_distance
/// @returns {Real}
function convert_to_kilometers(pix_distance) {
    return pix_distance / 50;
}

/// @param {Real} rate_dist
/// @returns {Real}
function per_step_to_kilometers(rate_dist) {
    return convert_to_kilometers(rate_dist * 60);
}

/// @param {Real} val
/// @returns {Real}
function fps_to_secs(val) {
    return val / 60;
}

/// @returns {Struct.TTRPG_stats} Highest ranked member of the supplied unit group, or undefined
function determine_highest_ranking(_units) {
    var _roles = role_hierarchy();
    var _best_unit = undefined;
    var _best_rank = array_length(_roles);

    for (var i = 0; i < array_length(_units); i++) {
        var _unit = _units[i];
        if (!is_struct(_unit)) {
            continue;
        }
        for (var r = 0; r < array_length(_roles); r++) {
            if (_roles[r] != _unit.role()) {
                continue;
            }
            if (r < _best_rank || (r == _best_rank && _unit.experience > _best_unit.experience)) {
                _best_unit = _unit;
                _best_rank = r;
            }
            break;
        }
    }

    if (is_struct(_best_unit)) {
        return _best_unit;
    }
    return array_length(_units) ? _units[0] : undefined;
}

/// @param {String} ship_class
/// @returns {Asset.GMSprite}
function ship_default_sprite(ship_class) {
    switch (ship_class) {
        case "Battle Barge":
            return spr_ship_bb;
        case "Strike Cruiser":
            return spr_ship_stri;
        case "Gladius":
            return spr_ship_glad;
        case "Hunter":
            return spr_ship_hunt;
        case "Gloriana":
        case "Slaughtersong":
            return spr_ship_song;
    }
    return spr_ship_glad;
}

/// @desc Class-based player ship. This replaces the old parallel ship arrays on obj_ini.
function ShipStruct(_class = "") constructor {
    class = _class;
    name = "";
    uid = scr_uuid_generate();
    owner = eFACTION.PLAYER;
    size = 1;
    location = "";
    conditions = "";
    sprite_index = spr_ship_glad;
    leadership = 100;

    crew_exp = 0;
    machine_spirit_exp = 0;
    features = [];
    turrets = [];
    weapons = [];
    occupants = [];

    capacity = 0;
    carrying = 0;
    hp = 0;
    max_hp = 0;
    acceleration = 0.008;
    max_speed = 20;
    turning_speed = 0.2;

    front_armour = 6;
    side_armour = 3;
    rear_armour = 1;

    shields = 0;
    shields_damage = 0;
    shields_recharge_rate = 0.2;
    shields_reboot_time = 20;

    engineer = "";
    left_broad_positions = [];
    right_broad_positions = [];
    forward_positions = [];
    captain = "";
    captain_data = false;

    minimum_tech_requirements = 8;
    tech_fulfilment = 0;
    tech_suppliers = [];
    docked = false;
    possible_dock = false;
    refittment_time = 0;
    minimum_tech = true;

    /// @returns {Real}
    static ship_hp_percentage = function() {
        if (max_hp <= 0) {
            return 0;
        }
        return (hp / max_hp) * 100;
    };

    static fetch_captain = function() {
        if (captain != "") {
            var _cap = fetch_unit_uid(captain);
            if (is_struct(_cap)) {
                captain_data = _cap;
                captain_data.captain = uid;
                return;
            }
        }
        determine_new_captain();
    };

    static has_space = function(space_needed){
    	return (carrying + space_needed) <= capacity;
    }

    static determine_new_captain = function(fetch_new_occupants = true) {
        var _candidates = fetch_new_occupants ? get_occupants() : occupants;
        var _new_cap = determine_highest_ranking(_candidates);
        if (is_struct(captain_data) && captain_data != _new_cap) {
            captain_data.captain = "";
        }
        if (is_struct(_new_cap)) {
            captain = _new_cap.uid;
            captain_data = _new_cap;
            captain_data.captain = uid;
        } else {
            captain = "";
            captain_data = false;
        }
    };

    /// @desc Counts forge points supplied by the ship's occupants.
    /// @param {Bool} fetch_new_occupants Set false when occupants were just refreshed.
    static calc_tech_fulfilment = function(fetch_new_occupants = true) {
        var _techs = fetch_new_occupants ? get_occupants() : occupants;
        tech_fulfilment = 0;
        tech_suppliers = [];
        for (var i = 0; i < array_length(_techs); i++) {
            var _unit = _techs[i];
            if (!is_struct(_unit)) {
                continue;
            }
            var _point_gen = _unit.forge_point_generation(false);
            if (_point_gen[0]) {
                tech_fulfilment += _point_gen[0];
                array_push(tech_suppliers, _unit);
            }
        }
        minimum_tech = tech_fulfilment >= minimum_tech_requirements;
    };

    static get_dock = function() {
        if (docked == false) {
            return false;
        }
        var _wanted_uid = docked;
        with (obj_star) {
            for (var planet = 1; planet <= planets; planet++) {
                var _features = p_feature[planet];
                for (var i = 0; i < array_length(_features); i++) {
                    if (_features[i].uid == _wanted_uid) {
                        return _features[i];
                    }
                }
            }
        }
        return false;
    };

    /// @desc Finds a dock at the ship's current system that can berth this ship.
    /// @returns {Struct.PlanetFeature|Bool}
    static dock_space = function() {
        possible_dock = false;
        if (location == "Warp" || location == "Lost") {
            if (docked != false) {
                var _old_dock = get_dock();
                if (_old_dock != false) {
                    _old_dock.space_taken -= size;
                }
                docked = false;
            }
            return false;
        }

        var _star = find_star_by_name(location);
        if (_star == noone) {
            return false;
        }

        if (docked != false) {
            if (is_struct(get_dock())) {
                return false;
            }
            docked = false;
        }

        for (var planet = 1; planet <= _star.planets; planet++) {
            var _docks = return_planet_features(_star.p_feature[planet], eP_FEATURES.SHIP_DOCK);
            for (var i = 0; i < array_length(_docks); i++) {
                var _dock = _docks[i];
                if (_dock.has_dock_space(size)) {
                    possible_dock = _dock;
                    possible_dock.planet = planet;
                    return possible_dock;
                }
            }
        }
        return false;
    };

    static update_ship_combat_data = function() {
        get_occupants();
        fetch_captain();
        calc_tech_fulfilment(false);
        dock_space();
    };

    static find_array_pos = function() {
        for (var i = 0; i < array_length(obj_ini.ship_data); i++) {
            if (obj_ini.ship_data[i].uid == uid) {
                return i;
            }
        }
        return -1;
    };

    static get_occupants = function() {
        var _ship_id = find_array_pos();
        occupants = collect_role_group("all", ["", 0, _ship_id]);
        return occupants;
    };

    static final_acceleration = function() {
        var _acel = acceleration;
        if (obj_controller.stc_bonus[6] == 3) {
            _acel *= 1.2;
        }
        return _acel;
    };

    static deceleration = function() {
        return final_acceleration() / 2;
    };

    static ship_self_heal = function() {
        if (hp < 0) {
            exit;
        }
        if (hp < max_hp) {
            hp = min(max_hp, hp + round(max_hp * 0.06));
        }
    };

    static progress_refit = function() {
        if (refittment_time > 0) {
            refittment_time--;
        }
    };

    static free_space = function() {
        return capacity - carrying;
    };

    static has_space = function(required = 1) {
        return free_space() >= required;
    };

    static calc_turn_speed = function() {
        var _final_speed = turning_speed;
        if (obj_controller.stc_bonus[5] == 3) {
            _final_speed *= 1.05;
        }
        if (!minimum_tech) {
            _final_speed *= 0.9;
        }
        return _final_speed;
    };

    static add_weapon_to_slot = function(weapon_name, override_data, slot) {
        var _data = variable_clone(override_data);
        _data.ship_position = slot.ship_position;
        _data.slot_size = slot.slot_size;
        if (!struct_exists(_data, "facing")) {
            _data.facing = slot.facing;
        }
        var _weapon = new ShipWeapon(weapon_name, _data);
        _weapon.ship = self;
        _weapon.slot = slot;
        array_push(weapons, _weapon);
        slot.weapon = _weapon;
        return _weapon;
    };

    /// @desc Replaces the weapon in a slot using the chapter's spare weapon inventory.
    /// @returns {Bool}
    static equip_weapon = function(slot, weapon_name, override_data = {}) {
        var _inventory = obj_ini.ship_weapon_inventory;
        if (!_inventory.has(weapon_name)) {
            return false;
        }
        if (_inventory.weapon_size(weapon_name) > slot.slot_size) {
            return false;
        }

        var _old_weapon = slot.weapon;
        if (_old_weapon != false) {
            for (var i = array_length(weapons) - 1; i >= 0; i--) {
                if (weapons[i] == _old_weapon) {
                    array_delete(weapons, i, 1);
                    break;
                }
            }
            _inventory.add(_old_weapon.name);
            slot.weapon = false;
        }

        var _new_weapon = add_weapon_to_slot(weapon_name, override_data, slot);
        _inventory.add(weapon_name, -1);
        refittment_time = max(refittment_time, max(1, _new_weapon.size));
        return true;
    };

    static weapon_slots = function() {
        var _slots = [];
        for (var i = 0; i < array_length(left_broad_positions); i++) {
            array_push(_slots, left_broad_positions[i]);
        }
        for (var i = 0; i < array_length(forward_positions); i++) {
            array_push(_slots, forward_positions[i]);
        }
        for (var i = 0; i < array_length(right_broad_positions); i++) {
            array_push(_slots, right_broad_positions[i]);
        }
        return _slots;
    };

    static draw_weapon_box = function(pos, corner) {
        var _coords = pos.ship_position;
        var _box_size = pos.slot_size * 3;
        var _draw_coords = [
            corner[0] + _coords[0] - _box_size,
            corner[1] + _coords[1] - _box_size,
            corner[0] + _coords[0] + _box_size,
            corner[1] + _coords[1] + _box_size,
        ];
        if (scr_hit(_draw_coords)) {
            draw_set_colour(c_green);
            var _re_equip = is_string(docked) ? "\nClick to equip new weapon" : "\nDock ship to re-equip";
            tooltip_draw($"Emplacement direction: {pos.facing}\nEmplacement size: {pos.slot_size}{_re_equip}");
            var _handler = obj_controller.fleet_manage_handler;
            _handler.weapon_slate.weapon = pos.weapon;
            _handler.weapon_slate.slot = pos;
            if (docked && point_and_click(_draw_coords)) {
                _handler.weapon_equip = true;
                _handler.wep_change_slot = pos;
                _handler.change_current_ship(find_array_pos());
                _handler.setup_weapon_selection_equip();
            }
        } else {
            draw_set_colour(c_blue);
        }
        draw_rectangle_array(_draw_coords, true);
        draw_set_colour(c_white);
    };

    static draw_ui_manage = function(x, y) {
        var _sprite = sprite_index;
        var _x_offset = sprite_get_xoffset(_sprite);
        var _y_offset = sprite_get_yoffset(_sprite);
        draw_sprite(_sprite, 0, x + 280, y + 210);
        var _draw_corner = [x + 280 - _x_offset, y + 210 - _y_offset];
        var _left_length = array_length(left_broad_positions);
        var _right_length = array_length(right_broad_positions);
        var _forward_length = array_length(forward_positions);
        var _iterations = max(_left_length, _right_length, _forward_length);

        if (possible_dock != false) {
            var _dock_button = draw_unit_buttons([x + 280 - (string_width("Dock Ship") / 2), y + 300], "Dock Ship");
            if (point_and_click(_dock_button)) {
                docked = possible_dock.uid;
                possible_dock.space_taken += size;
                possible_dock = false;
                for (var i = 0; i < array_length(obj_ini.ship_data); i++) {
                    var _other_ship = obj_ini.ship_data[i];
                    if (_other_ship.location == location) {
                        _other_ship.dock_space();
                    }
                }
            }
        } else if (docked != false) {
            var _undock_button = false;
            if (!refittment_time) {
                var _refit_string = "The ship is ready to move from docking";
                _undock_button = draw_unit_buttons([x + 280 - (string_width("Un-Dock Ship") / 2), y + 320], "Un-Dock Ship");
            } else {
                var _refit_string = $"The ship requires {refittment_time} to finish being outfitted for service";
            }

            draw_text(x + 280, y + 295, $"Ship currently docked at {location} {_refit_string}");

            if (_undock_button != false && point_and_click(_undock_button)) {
                var _dock = get_dock();
                if (_dock != false) {
                    _dock.space_taken -= size;
                    docked = false;
                    for (var i = 0; i < array_length(obj_ini.ship_data); i++) {
                        var _other_ship = obj_ini.ship_data[i];
                        if (_other_ship.location == location) {
                            _other_ship.dock_space();
                        }
                    }
                }
            }
        }

        draw_set_font(fnt_40k_30b);
        draw_set_halign(fa_left);
        var _h_scale = 0.6;
        draw_text_transformed(x + 30, y + 350, "Left Batteries", _h_scale, _h_scale, 0);
        draw_text_transformed(x + 200, y + 350, "Forward Batteries", _h_scale, _h_scale, 0);
        draw_text_transformed(x + 370, y + 350, "Right Batteries", _h_scale, _h_scale, 0);
        draw_set_font(fnt_40k_12);

        for (var i = 0; i < _iterations; i++) {
            if (i < _left_length) {
                var _pos = left_broad_positions[i];
                draw_weapon_box(_pos, _draw_corner);
                draw_text(x + 35, y + 370 + (10 * i), _pos.weapon == false ? "Empty" : _pos.weapon.name);
            }
            if (i < _forward_length) {
                var _pos = forward_positions[i];
                draw_weapon_box(_pos, _draw_corner);
                draw_text(x + 235, y + 370 + (10 * i), _pos.weapon == false ? "Empty" : _pos.weapon.name);
            }
            if (i < _right_length) {
                var _pos = right_broad_positions[i];
                draw_weapon_box(_pos, _draw_corner);
                draw_text(x + 435, y + 370 + (10 * i), _pos.weapon == false ? "Empty" : _pos.weapon.name);
            }
        }
    };

    /// @desc Removes methods and instance references so a ship can be JSON-serialised.
    /// @returns {Struct}
    static to_data = function() {
        var _data = {};
        var _names = struct_get_names(self);
        var _transient = [
            "weapons",
            "captain_data",
            "occupants",
            "tech_suppliers",
            "features",
            "possible_dock",
        ];
        for (var i = 0; i < array_length(_names); i++) {
            var _name = _names[i];
            var _value = self[$ _name];
            if (is_method(_value) || array_contains(_transient, _name)) {
                continue;
            }
            if (_name == "left_broad_positions" || _name == "right_broad_positions" || _name == "forward_positions") {
                _data[$ _name] = slot_array_to_data(_value);
            } else {
                _data[$ _name] = variable_clone(_value);
            }
        }

        var _weapon_data = [];
        for (var i = 0; i < array_length(weapons); i++) {
            array_push(_weapon_data, weapons[i].to_data());
        }
        _data.weapons = _weapon_data;
        return _data;
    };

    /// @param {Array<Struct>} _slots
    /// @returns {Array<Struct>}
    static slot_array_to_data = function(_slots) {
        var _data = [];
        for (var i = 0; i < array_length(_slots); i++) {
            var _source_slot = _slots[i];
            var _weapon_index = -1;
            if (_source_slot.weapon != false) {
                for (var w = 0; w < array_length(weapons); w++) {
                    if (weapons[w] == _source_slot.weapon) {
                        _weapon_index = w;
                        break;
                    }
                }
            }
            array_push(_data, {
                ship_position: variable_clone(_source_slot.ship_position),
                slot_size: _source_slot.slot_size,
                facing: _source_slot.facing,
                weapon_index: _weapon_index,
                weapon: false,
            });
        }
        return _data;
    };

    /// @param {Struct} _data
    static load_data = function(_data) {
        if (is_string(_data)) {
            _data = json_parse(_data);
        }
        weapons = [];
        if (struct_exists(_data, "weapons")) {
            for (var i = 0; i < array_length(_data.weapons); i++) {
                var _weapon_data = _data.weapons[i];
                if (is_struct(_weapon_data)) {
                    array_push(weapons, new ShipWeapon(_weapon_data.name, _weapon_data));
                }
            }
        }

        var _names = struct_get_names(_data);
        for (var i = 0; i < array_length(_names); i++) {
            var _name = _names[i];
            if (array_contains(["weapons", "captain_data", "occupants", "tech_suppliers", "features", "possible_dock"], _name)) {
                continue;
            }
            if (_name == "left_broad_positions" || _name == "right_broad_positions" || _name == "forward_positions") {
                self[$ _name] = load_slot_array(_data[$ _name]);
            } else {
                self[$ _name] = _data[$ _name];
            }
        }

        captain_data = false;
        if (struct_exists(_data, "captain") && _data.captain != "") {
            var _cap = fetch_unit_uid(_data.captain);
            if (is_struct(_cap)) {
                captain_data = _cap;
            }
        }
    };

    /// @param {Array<Struct>} _data
    /// @returns {Array<Struct>}
    static load_slot_array = function(_data) {
        var _slots = [];
        for (var i = 0; i < array_length(_data); i++) {
            var _slot = variable_clone(_data[i]);
            var _weapon = _slot.weapon;
            var _weapon_index = struct_exists(_slot, "weapon_index") ? _slot.weapon_index : -1;
            if (_weapon_index >= 0 && _weapon_index < array_length(weapons)) {
                _slot.weapon = weapons[_weapon_index];
                _slot.weapon.slot = _slot;
                _slot.weapon.ship = self;
            } else if (is_struct(_weapon)) {
                _slot.weapon = false;
                for (var w = 0; w < array_length(weapons); w++) {
                    if (weapons[w].name != _weapon.name) {
                        continue;
                    }
                    if (struct_exists(weapons[w], "ship_position") && struct_exists(_weapon, "ship_position") && array_equals(weapons[w].ship_position, _weapon.ship_position)) {
                        _slot.weapon = weapons[w];
                        break;
                    }
                }
                if (_slot.weapon == false) {
                    _slot.weapon = new ShipWeapon(_weapon.name, _weapon);
                    array_push(weapons, _slot.weapon);
                }
                _slot.weapon.slot = _slot;
                _slot.weapon.ship = self;
            } else {
                _slot.weapon = false;
            }
            if (struct_exists(_slot, "weapon_index")) {
                struct_remove(_slot, "weapon_index");
            }
            array_push(_slots, _slot);
        }
        return _slots;
    };
}
