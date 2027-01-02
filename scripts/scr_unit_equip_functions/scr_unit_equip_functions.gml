// TODO: Merge all update function into one;
/// @self Struct.TTRPG_stats

#macro EQUIPMENT_UNCHANGED "no change"
#macro NO_ITEM_IN_ARMOURY "no_items"
#macro INVALID_ITEM "invalid item"

function qualities_are_same(_old_qual = "any", _new_qual = "standard") {
    return _new_qual == "any" || _new_qual == _old_qual;
}

function equipment_unchanged(_old_e_raw, _new_e, _new_is_arti, _old_qual, _new_qual) {
    var _old_is_arti = !is_string(_old_e_raw);
    if (_new_is_arti && _old_is_arti) {
        var _id = _new_e;
        if (_old_e_raw == _id) {
            return true;
        }
    } else if (!_old_is_arti && _old_e_raw == _new_e && qualities_are_same(_old_qual, _new_qual)) {
        return true;
    }
    return false;
}

function EquipOutcome(_success = true, _outcome_string = "success") constructor {
    success = _success;
    outcome = _outcome_string;
}

function scr_update_unit_armour(_new_armour, _from_armoury = true, _to_armoury = true, _quality = "any") {
    // Reject non-string, non-numeric values (e.g. undefined from choose_weighted edge case).
    if (!is_string(_new_armour) && !is_numeric(_new_armour)) {
        return new EquipOutcome(false, INVALID_ITEM);
    }

    var _is_artifact = !is_string(_new_armour);
    var _artifact_id = 0;
    var _old_armour = armour();
    var _unequipping = _new_armour == "";

    if (!_is_artifact && array_contains(global.armour_tag_sets, _new_armour)) {
        _new_armour = get_from_item_set(_new_armour, _from_armoury, _quality, _old_armour, armour_quality);
        if (_new_armour == EQUIPMENT_UNCHANGED || _new_armour == NO_ITEM_IN_ARMOURY) {
            return new EquipOutcome(false, _new_armour);
        }
    }

    if (equipment_unchanged(armour(true), _new_armour, _is_artifact, armour_quality, _quality)) {
        return new EquipOutcome(false, EQUIPMENT_UNCHANGED);
    }

    if (_is_artifact) {
        _artifact_id = _new_armour;
        var _arti = fetch_artifact(_artifact_id);
        _new_armour = _arti.get_type_name();
    }

    var _new_armour_data = gear_weapon_data("armour", _new_armour);
    var _old_armour_data = gear_weapon_data("armour", _old_armour);

    if (!is_struct(_new_armour_data) && !_unequipping) {
        return new EquipOutcome(false, INVALID_ITEM);
    }

    if (is_struct(_new_armour_data)) {
        var _require_carapace = _new_armour_data.has_tag("power_armour") || _new_armour_data.has_tag("terminator");
        if (_require_carapace && !get_body_data("black_carapace", "torso")) {
            return new EquipOutcome(false, "needs_carapace");
        }
    }

    if (_from_armoury && !_unequipping && !_is_artifact) {
        if (scr_item_count(_new_armour, _quality) > 0) {
            if (_new_armour_data.req_exp > experience) {
                return new EquipOutcome(false, "exp_low");
            }
            _quality = scr_add_item(_new_armour, -1, _quality);
            if (_quality == NO_ITEM_IN_ARMOURY) {
                return new EquipOutcome(false, NO_ITEM_IN_ARMOURY);
            }
            _quality = _quality != undefined ? _quality : "standard";
        } else {
            return new EquipOutcome(false, NO_ITEM_IN_ARMOURY);
        }
    } else {
        _quality = (_quality == "any") ? "standard" : _quality;
    }

    if (_old_armour != "") {
        if (!is_string(armour(true))) {
            var _old_arti = fetch_artifact(armour(true));
            _old_arti.clear_bearer();
        } else if (_to_armoury) {
            scr_add_item(_old_armour, 1, armour_quality);
        }
    }

    var portion = hp_portion();
    armour1 = _is_artifact ? _artifact_id : _new_armour;

    if (_is_artifact) {
        var _arti_struct = fetch_artifact(_artifact_id);
        _arti_struct.set_bearer(self);
        armour_quality = "artifact";
    } else {
        armour_quality = _quality;
    }
    var new_arm_data = get_armour_data();
    if (is_struct(new_arm_data)) {
        if (new_arm_data.has_tag("terminator")) {
            var _cur_mobility_data = gear_weapon_data("mobility", mobility_item());
            if (is_struct(_cur_mobility_data) && !_cur_mobility_data.has_tag("terminator") && !_cur_mobility_data.has_tag("terminator_only")) {
                update_mobility_item("");
            }
        }

        if (new_arm_data.has_tag("dreadnought")) {
            is_boarder = false;
            remove_from_squad();
            update_role(obj_ini.player_role_data[eROLE.DREADNOUGHT].role);
            update_gear("");
            update_mobility_item("");
            if (!is_struct(_old_armour_data) || !_old_armour_data.has_tag("dreadnought")) {
                update_health(max_health());
            }
        }
    }

    update_health(portion * max_health());
    get_unit_size(); // See if marine’s size changed

    return new EquipOutcome(true, "complete");
}

/// @self Struct.TTRPG_stats
function scr_update_unit_weapon_one(new_weapon, _from_armoury = true, _to_armoury = true, _quality = "any") {
    var _is_artifact = !is_string(new_weapon);
    var _artifact_id = 0;
    var change_wep = weapon_one();
    var _unequipping = new_weapon == "";

    if (_is_artifact) {
        _artifact_id = new_weapon;
        var _arti = fetch_artifact(_artifact_id);
        new_weapon = _arti.get_type_name();
    }

    if (!_is_artifact && array_contains(global.weapon_tag_sets, new_weapon)) {
        new_weapon = get_from_item_set(new_weapon, _from_armoury, _quality, change_wep, weapon_one_quality);
        if (new_weapon == EQUIPMENT_UNCHANGED || new_weapon == NO_ITEM_IN_ARMOURY) {
            return new EquipOutcome(false, new_weapon);
        }
    }

    if (equipment_unchanged(weapon_one(true), new_weapon, _is_artifact, weapon_one_quality, _quality)) {
        return new EquipOutcome(false, EQUIPMENT_UNCHANGED);
    }

    if (_from_armoury && !_unequipping && !_is_artifact) {
        var viability = weapon_viable(new_weapon, _quality);
        if (viability[0]) {
            _quality = viability[1];
        } else {
            return new EquipOutcome(false, viability[1]);
        }
    } else {
        _quality = (_quality == "any") ? "standard" : _quality;
    }

    if (change_wep != "") {
        if (!is_string(weapon_one(true))) {
            var _old_arti = fetch_artifact(weapon_one(true));
            _old_arti.clear_bearer();
        } else if (_to_armoury) {
            scr_add_item(change_wep, 1, weapon_one_quality);
        }
    }

    wep1 = _is_artifact ? _artifact_id : new_weapon;

    if (_is_artifact) {
        var _arti_struct = fetch_artifact(_artifact_id);
        _arti_struct.set_bearer(self);
        weapon_one_quality = "artifact";
    } else {
        weapon_one_quality = _quality;
    }

    return new EquipOutcome(true, "complete");
}

/// @self Struct.TTRPG_stats
function scr_update_unit_weapon_two(new_weapon, _from_armoury = true, _to_armoury = true, _quality = "any") {
    var _is_artifact = !is_string(new_weapon);
    var change_wep = weapon_two();
    var _unequipping = new_weapon == "";
    var _artifact_id = 0;

    if (_is_artifact) {
        _artifact_id = new_weapon;
        var _arti = fetch_artifact(_artifact_id);
        new_weapon = _arti.get_type_name();
    }

    if (!_is_artifact && array_contains(global.weapon_tag_sets, new_weapon)) {
        new_weapon = get_from_item_set(new_weapon, _from_armoury, _quality, change_wep, weapon_two_quality);
        if (new_weapon == EQUIPMENT_UNCHANGED || new_weapon == NO_ITEM_IN_ARMOURY) {
            return new EquipOutcome(false, new_weapon);
        }
    }

    if (equipment_unchanged(weapon_two(true), new_weapon, _is_artifact, weapon_two_quality, _quality)) {
        return new EquipOutcome(false, EQUIPMENT_UNCHANGED);
    }

    if (_from_armoury && !_unequipping && !_is_artifact) {
        var viability = weapon_viable(new_weapon, _quality);
        if (viability[0]) {
            _quality = viability[1];
        } else {
            return new EquipOutcome(false, viability[1]);
        }
    } else {
        _quality = (_quality == "any") ? "standard" : _quality;
    }

    if (change_wep != "") {
        if (!is_string(weapon_two(true))) {
            var _old_arti = fetch_artifact(weapon_two(true));
            _old_arti.clear_bearer();
        } else if (_to_armoury) {
            scr_add_item(change_wep, 1, weapon_two_quality);
        }
    }

    wep2 = _is_artifact ? _artifact_id : new_weapon;

    if (_is_artifact) {
        var _arti_struct = fetch_artifact(_artifact_id);
        _arti_struct.set_bearer(self);
        weapon_two_quality = "artifact";
    } else {
        weapon_two_quality = _quality;
    }

    return new EquipOutcome(true, "complete");
}

/// @self Struct.TTRPG_stats
function scr_update_unit_gear(new_gear, _from_armoury = true, _to_armoury = true, _quality = "any") {
    var _is_artifact = !is_string(new_gear);
    var change_gear = gear();
    var _unequipping = new_gear == "";

    var _artifact_id;
    if (_is_artifact) {
        _artifact_id = new_gear;
        var _arti = fetch_artifact(_artifact_id);
        new_gear = _arti.get_type_name();
    }

    if (equipment_unchanged(gear(true), new_gear, _is_artifact, gear_quality, _quality)) {
        return new EquipOutcome(false, EQUIPMENT_UNCHANGED);
    }

    if (_from_armoury && !_unequipping && !_is_artifact) {
        if (scr_item_count(new_gear, _quality) > 0) {
            var exp_require = gear_weapon_data("gear", new_gear, "req_exp", false, _quality);
            if (exp_require > experience) {
                return new EquipOutcome(false, "exp_low");
            }
            _quality = scr_add_item(new_gear, -1, _quality);
            if (_quality == NO_ITEM_IN_ARMOURY) {
                return new EquipOutcome(false, NO_ITEM_IN_ARMOURY);
            }
            _quality = (_quality != undefined) ? _quality : "standard";
        } else {
            return new EquipOutcome(false, NO_ITEM_IN_ARMOURY);
        }
    } else {
        _quality = (_quality == "any") ? "standard" : _quality;
    }

    if (change_gear != "") {
        if (!is_string(gear(true))) {
            var _old_arti = fetch_artifact(gear(true));
            _old_arti.clear_bearer();
        } else if (_to_armoury) {
            scr_add_item(change_gear, 1, gear_quality);
        }
    }

    var portion = hp_portion();
    gear1 = _is_artifact ? _artifact_id : new_gear;

    if (_is_artifact) {
        var _arti_struct = fetch_artifact(_artifact_id);
        _arti_struct.set_bearer(self);
        gear_quality = "artifact";
    } else {
        gear_quality = _quality;
    }

    update_health(portion * max_health());
    return new EquipOutcome(true, "complete");
}

// TODO: Expand restriction tag checking and error logging to other update functions;
/// @self Struct.TTRPG_stats
function scr_update_unit_mobility_item(new_mobility_item, _from_armoury = true, _to_armoury = true, _quality = "any") {
    var _is_artifact = !is_string(new_mobility_item);
    var _old_mobility_item = mobility_item();
    var _unequipping = new_mobility_item == "";

    var _artifact_id;
    if (_is_artifact) {
        _artifact_id = new_mobility_item;
        var _arti = fetch_artifact(_artifact_id);
        new_mobility_item = _arti.get_type_name();
    }

    if (equipment_unchanged(mobility_item(true), new_mobility_item, _is_artifact, mobility_item_quality, _quality)) {
        return new EquipOutcome(false, EQUIPMENT_UNCHANGED);
    }

    if (!_unequipping) {
        var _mobility_data = gear_weapon_data("mobility", new_mobility_item);
        if (!is_struct(_mobility_data)) {
            LOGGER.error($"Failed to equip {new_mobility_item} for {name()} - can't find the item in the item database!");
            return new EquipOutcome(false, EQUIPMENT_UNCHANGED);
        }

        var exp_require = _mobility_data.req_exp;
        if (exp_require > experience) {
            LOGGER.error($"Failed to equip {new_mobility_item} for {name()} - not enough EXP! ({experience}<{exp_require})");
            return new EquipOutcome(false, EQUIPMENT_UNCHANGED);
        }

        var _armour_data = get_armour_data();
        if (is_struct(_armour_data)) {
            if (_armour_data.has_tag("terminator") && !_mobility_data.has_tag("terminator") && !_mobility_data.has_tag("terminator_only")) {
                LOGGER.error($"Failed to equip {new_mobility_item} for {name()} - can't use with terminator armour! (Current: {armour()})");
                return new EquipOutcome(false, EQUIPMENT_UNCHANGED);
            } else if (!_armour_data.has_tag("terminator") && _mobility_data.has_tag("terminator_only")) {
                LOGGER.error($"Failed to equip {new_mobility_item} for {name()} - requires terminator armour! (Current: {armour()})");
                return new EquipOutcome(false, EQUIPMENT_UNCHANGED);
            }

            if (_mobility_data.has_tag("power_only") && !_armour_data.has_tag("power_armour")) {
                LOGGER.error($"Failed to equip {new_mobility_item} for {name()} - requires power armour! (Current: {armour()})");
                return new EquipOutcome(false, EQUIPMENT_UNCHANGED);
            }
        } else {
            if (_mobility_data.has_tag("terminator_only")) {
                LOGGER.error($"Failed to equip {new_mobility_item} for {name()} - requires terminator armour!");
                return new EquipOutcome(false, EQUIPMENT_UNCHANGED);
            }
        }
    }

    var same_quality = _quality == "any" || _quality == mobility_item_quality;
    if ((_old_mobility_item == new_mobility_item) && same_quality && !_is_artifact && is_string(mobility_item(true))) {
        return new EquipOutcome(false, EQUIPMENT_UNCHANGED);
    }

    // Have enough items check;
    if (_from_armoury && !_is_artifact && !_unequipping) {
        if (scr_item_count(new_mobility_item, _quality) > 0) {
            _quality = scr_add_item(new_mobility_item, -1, _quality);
            _quality = _quality != undefined ? _quality : "standard";
        } else {
            LOGGER.error($"Failed to equip {new_mobility_item} for {name()} - not enough items of {_quality} _quality!");
            return new EquipOutcome(false, NO_ITEM_IN_ARMOURY);
        }
    } else {
        _quality = _quality == "any" ? "standard" : _quality;
    }

    // Return old items to stockpile;
    if (_old_mobility_item != "") {
        if (!is_string(mobility_item(true))) {
            var _old_arti = fetch_artifact(mobility_item(true));
            _old_arti.clear_bearer();
        } else if (_to_armoury) {
            scr_add_item(_old_mobility_item, 1, mobility_item_quality);
        }
    }

    var portion = hp_portion();
    mobi1 = _is_artifact ? _artifact_id : new_mobility_item;

    if (_is_artifact) {
        var _arti_struct = fetch_artifact(_artifact_id);
        _arti_struct.set_bearer(self);
        mobility_item_quality = "artifact";
    } else {
        mobility_item_quality = _quality;
    }

    update_health(portion * max_health());
    get_unit_size();

    return new EquipOutcome(true, "complete");
}

/// @self Struct.TTRPG_stats
function alter_unit_equipment(update_equipment, _from_armoury = true, _to_armoury = true, _quality = "any", swap_artifacts = false) {
    var _outcome_desc = "";
    static no_equip = "Not enough equipment:";
    var _missing_items = "";
    var _success = true;
    var _getters = global.marine_equipment_getters;
    if (is_array(update_equipment)) {
        update_equipment = convert_equipment_array_into_struct(update_equipment);
    }
    // Slot order is fixed: armour must be applied before mobi so its validation sees the final armour.
    for (var i = 0; i < STANDARD_EQUIP_SLOT_COUNT; i++) {
        var _slot_key = global.unit_equip_slots[i];
        if (!struct_exists(update_equipment, _slot_key)) {
            continue;
        }
        var _item = update_equipment[$ _slot_key];
        var _tag_set_map = undefined;
        var _set = false;
        var _getter = method(self, self[$ _getters[i]]);
        var _current_item = _getter(true);
        if (!swap_artifacts && !is_string(_current_item)) {
            continue;
        }
        if (is_struct(_item) && is_instanceof(_item, TagSetItems)) {
            _tag_set_map = _item;
            _set = true;
            if (_tag_set_map.has_item(_current_item)) {
                continue;
            }
            _item = _tag_set_map.get_item_from_map();
        }
        var _outcome = "";
        switch (_slot_key) {
            case "wep1":
                _outcome = update_weapon_one(_item, _from_armoury, _to_armoury, _quality);
                break;
            case "wep2":
                _outcome = update_weapon_two(_item, _from_armoury, _to_armoury, _quality);
                break;
            case "armour":
                _outcome = update_armour(_item, _from_armoury, _to_armoury, _quality);
                break;
            case "gear":
                _outcome = update_gear(_item, _from_armoury, _to_armoury, _quality);
                break;
            case "mobi":
                _outcome = update_mobility_item(_item, _from_armoury, _to_armoury, _quality);
                break;
        }
        if (!_outcome.success) {
            if (_set) {
                _tag_set_map.item_map.add(_item);
            }
            if (_outcome.outcome == NO_ITEM_IN_ARMOURY) {
                _missing_items += $"{_missing_items == "" ? "" : ","} {localize(_item)}";
            }

            if (_success && _outcome.outcome != EQUIPMENT_UNCHANGED) {
                _success = false;
            }
        }
    }

    if (_missing_items != "") {
        _outcome_desc += localize(no_equip) + _missing_items;
    }
    var _final_outcome = {
        success: _success,
        description: _outcome_desc,
    };

    return _final_outcome;
}

/// @self Struct.TTRPG_stats
function unit_has_equipped(check_equippment) {
    var equip_areas = struct_get_names(check_equippment);
    var _has_equipped = true;
    for (var i = 0; i < array_length(equip_areas); i++) {
        switch (equip_areas[i]) {
            case "wep1":
                _has_equipped = weapon_one() == check_equippment.wep1;
                break;
            case "wep2":
                _has_equipped = weapon_two() == check_equippment.wep2;
                break;
            case "mobi":
                _has_equipped = mobility_item() == check_equippment.mobi;
                break;
            case "armour":
                _has_equipped = armour() == check_equippment.armour;
                break;
            case "gear":
                _has_equipped = gear() == check_equippment.gear;
                break;
        }
        if (!_has_equipped) {
            return false;
        }
    }
    return true;
}

/*function equipment_has_tag(tag, area){
	var tags = [];
	switch (area){
		case "wep1":
			tags = get_weapon_one_data("tags");
			break;
		case "wep2":
			tags = get_weapon_two_data("tags");
			break;
		case "mobi":
			tags = get_mobility_data("tags");
			break;
		case "armour":
			tags = get_armour_data("tags");
			break;
		case "gear":
			tags = get_gear_data("tags");
		break;
	}
	if (tags == false || !array_length(tags)){
		return false;
	} else {
		return array_contains(tags, tag);
	}
}*/

function scr_get_unit_equipment(as_UnitEquipment = true) {
    var armour_data = get_armour_data();
    var gear_data = get_gear_data();
    var mobility_data = get_mobility_data();
    var weapon_one_data = get_weapon_one_data();
    var weapon_two_data = get_weapon_two_data();
    var equip_data = {
        armour: armour_data,
        gear: gear_data,
        mobi: mobility_data,
        wep1: weapon_one_data,
        wep2: weapon_two_data,
    };
    if (as_UnitEquipment) {
        return new UnitEquipment(equip_data, self);
    } else {
        return equip_data;
    }
}

function convert_equipment_array_into_struct(array) {
    var _equipment = {};
    for (var i = 0; i < STANDARD_EQUIP_SLOT_COUNT; i++) {
        _equipment[$ global.unit_equip_slots[i]] = array[i];
    }
    return _equipment;
}

function convert_equipment_struct_into_array(struct) {
    var _equipment = array_create(STANDARD_EQUIP_SLOT_COUNT, "");
    for (var i = 0; i < STANDARD_EQUIP_SLOT_COUNT; i++) {
        var _slot = global.unit_equip_slots[i];
        if (struct_exists(struct, _slot)) {
            _equipment[i] = struct[$ _slot];
        }
    }
    return _equipment;
}

function UnitEquipment(equipment_set, _unit = noone) constructor {
    if (is_array(equipment_set)) {
        equipment = convert_equipment_array_into_struct(equipment_set);
    } else {
        self.equipment = equipment_set;
    }
    self.equipping_unit = _unit;
    var _slot_keys = global.unit_equip_slots;
    for (var i = 0; i < STANDARD_EQUIP_SLOT_COUNT; i++) {
        var _slot = _slot_keys[i];
        var _item = equipment[$ _slot_keys[i]];
        if (!is_struct(_item)) {
            equipment[$ _slot] = load_item_from_string(_item);
        }
    }

    static load_item_from_string = function(_item) {
        var _tag_set = is_item_set(_item);
        if (_tag_set == -1) {
            var _attempt_find = gear_weapon_data("any", _item);
            if (_attempt_find == false) {
                var _dp = _item != "" ? {name: _item} : undefined;
                return new EquipmentStruct(_dp, "");
            } else {
                return _attempt_find;
            }
        } else {
            return new TagSetItems(_tag_set);
        }
    };

    static update_arrays = function() {
        items = [
            equipment.wep1,
            equipment.wep2,
            equipment.armour,
            equipment.gear,
            equipment.mobi,
        ];

        item_names = [
            equipment.wep1.name,
            equipment.wep2.name,
            equipment.armour.name,
            equipment.gear.name,
            equipment.mobi.name,
        ];
    };

    update_arrays();

    present_items = [];

    static is_present = function(item_key) {
        return array_contains(present_items, item_key);
    };

    static slot_map = {
        "wep1": eEQUIPMENT_SLOT.WEAPON_ONE,
        "wep2": eEQUIPMENT_SLOT.WEAPON_TWO,
        "armour": eEQUIPMENT_SLOT.ARMOUR,
        "mobi": eEQUIPMENT_SLOT.MOBILITY,
        "gear": eEQUIPMENT_SLOT.GEAR,
    };

    static basic_map = function() {
        return {
            "wep1": item_names[eEQUIPMENT_SLOT.WEAPON_ONE],
            "wep2": item_names[eEQUIPMENT_SLOT.WEAPON_TWO],
            "armour": item_names[eEQUIPMENT_SLOT.ARMOUR],
            "mobi": item_names[eEQUIPMENT_SLOT.MOBILITY],
            "gear": item_names[eEQUIPMENT_SLOT.GEAR],
        };
    };

    static map_string_to_enum = function(slot) {
        slot = slot_map[$ slot];
        return slot;
    };

    static return_item_enum = function(slot) {
        if (is_string(slot)) {
            return map_string_to_enum(slot);
        }
        return slot;
    };

    static get_item = function(slot) {
        if (is_string(slot)) {
            return self.equipment[$ slot];
        } else {
            return items[slot];
        }
    };

    for (var i = 0; i < STANDARD_EQUIP_SLOT_COUNT; i++) {
        var _item = self.equipment[$ global.unit_equip_slots[i]];
        if (_item.name != "" && _item.name != ITEM_NAME_NONE) {
            array_push(present_items, global.unit_equip_slots[i]);
        }
    }

    static item_name = function(slot) {
        return get_item(slot).name;
    };

    static evaluate_item = function(slot, item) {
        return get_item(slot).evaluate(item);
    };

    static equipment_ReactiveString = function(slot) {
        var _enum_slot = return_item_enum(slot);

        var _display = global.unit_equip_slots_display[_enum_slot];
        var _item = items[_enum_slot];
        var _desc = _item.item_tooltip_desc_gen();

        var _quality = _item.quality;

        var _data = {
            tooltip: $"=={_display}==\n{_desc}",
            colour: quality_color(_quality),
            max_width: 187,
        };

        var _text = equipping_unit != noone ? equipping_unit.equipments_qual_string(slot, true) : _item.name;

        var _string = new ReactiveString(_text, 0, 0, _data);

        _string.slot = _enum_slot;
        _string.item = _item;
        return _string;
    };

    static set_attribute_string = function(attribute) {
        var _str = "";
        for (var i = 0; i < array_length(present_items); i++) {
            var _item = equipment[$ present_items[i]];
            var _m_string = _item.item_attribute_string(attribute);
            _str += _m_string != "" ? _m_string + "\n" : "";
        }
        return _str;
    };

    static has_equipped = function(slot = eEQUIPMENT_SLOT.ALL, item) {
        if (is_string(slot)) {
            slot = map_string_to_enum(slot);
        }
        if (slot > eEQUIPMENT_SLOT.ALL || slot < 0) {
            LOGGER.error($"{slot} out of bounds for enum eEQUIPMENT_SLOT");
            return false;
        }
        var _multi_items = is_array(item);

        if (slot == eEQUIPMENT_SLOT.ALL) {
            for (var i = 0; i < array_length(present_items); i++) {
                if (has_equipped(present_items[i], item)) {
                    return true;
                }
            }
        } else {
            if (_multi_items) {
                for (var i = 0; i < array_length(item); i++) {
                    if (is_struct(item[i])) {
                        if (evaluate_item(slot, item[i])) {
                            return true;
                        }
                    } else {
                        if (item[i] == item_names[slot]) {
                            return true;
                        }
                    }
                }
                return array_contains(item, item_names[slot]);
            } else {
                if (is_struct(item)) {
                    return evaluate_item(slot, item);
                } else {
                    return item_names[slot] == item;
                }
            }
        }
        return false;
    };

    static has_equipment_set = function(equipment_set) {
        var _found = true;
        for (var i = 0; i < array_length(present_items); i++) {
            var _slot_key = present_items[i];
            if (!struct_exists(equipment_set, _slot_key)) {
                continue;
            }

            var _wanted_data = equipment_set[$ _slot_key];
            if (!is_struct(_wanted_data)) {
                _wanted_data = {
                    name: _wanted_data,
                    required: true,
                };
                var _has_item = has_equipped(_slot_key, _wanted_data.name);
                if (!_has_item && _wanted_data.required) {
                    return false;
                }
            } else {
                if (!struct_exists(_wanted_data, "required")) {
                    _wanted_data.required = true;
                }
                var _has_item = has_equipped(_slot_key, _wanted_data);
                if (!_has_item && _wanted_data.required) {
                    return false;
                }
            }
        }
        return _found;
    };

    /// @param {Struct.EquipmentStruct} _armour_data
    /// @param {Struct.EquipmentStruct} _mobility_data
    /// @returns {Struct} { valid: bool, warning: string }
    function check_mobility_armour_compatibility() {
        var _result = {
            valid: true,
            warning: "",
        };
        var _armour_data = get_item("armour");
        var _mobility_data = get_item("mobi");
        if (is_present("armour") && is_present("mobi")) {
            if (_armour_data.has_tag("terminator") && !_mobility_data.has_tag("terminator") && !_mobility_data.has_tag("terminator_only")) {
                _result.valid = false;
                _result.warning = localize("Cannot use this with Terminator Armour.");
            } else if (!_armour_data.has_tag("terminator") && _mobility_data.has_tag("terminator_only")) {
                _result.valid = false;
                _result.warning = localize("Cannot use this without Terminator Armour.");
            } else if (_armour_data.has_tag("dreadnought") && !_mobility_data.has_tag("dreadnought") && !_mobility_data.has_tag("dreadnought_only")) {
                _result.valid = false;
                _result.warning = localize("Cannot use this with Dreadnought Armour.");
            } else if (!_armour_data.has_tag("dreadnought") && _mobility_data.has_tag("dreadnought_only")) {
                _result.valid = false;
                _result.warning = localize("Cannot use this without Dreadnought Armour.");
            }
        } else if (!is_present("armour") && is_present("mobi")) {
            if (_mobility_data.has_tag("terminator_only")) {
                _result.valid = false;
                _result.warning = localize("Cannot use this without Terminator Armour.");
            } else if (_mobility_data.has_tag("dreadnought_only")) {
                _result.valid = false;
                _result.warning = localize("Cannot use this without Dreadnought Armour.");
            }
        }

        return _result;
    }

    static check_item_is_equipable = function(slot) {
        var _key = global.unit_equip_slots[slot];
        if (!is_present(_key)) {
            equipment_found_and_valid[slot] = true;
            return;
        }
        var _marine_slot_getter = global.marine_equipment_getters[slot];

        var _found = 0;
        var _wanted_item = item_names[slot];
        if (_wanted_item == "Assortment") {
            equipment_found_and_valid[slot] = true;
            return;
        }
        var _item = get_item(slot);
        var _marines_without_exp = 0;
        equipment_found_and_valid[slot] = true;
        var _dread_warning_sorted = slot != eEQUIPMENT_SLOT.ARMOUR || get_item("armour").has_tag("dreadnought");

        var _is_set = is_instanceof(_item, TagSetItems);
        if (needed_count > 0) {
            var _check_array = [];
            if (check_group == noone) {
                _check_array = obj_controller.display_unit;
            } else if (is_instanceof(check_group, UnitGroup)) {
                _check_array = check_group.units;
            } else {
                _check_array = check_group;
            }
            for (var u = 0; u < array_length(_check_array); u++) {
                if (check_group == noone && (!obj_controller.man_sel[u] || obj_controller.man[u] != "man")) {
                    continue;
                }
                var _unit = _check_array[u];
                var _getter = method(_unit, _unit[$ _marine_slot_getter]);
                var _current_item = _getter();
                if (_is_set) {
                    if (_item.has_item(_current_item)) {
                        _found += 1;
                    }
                } else {
                    if (_current_item == _wanted_item) {
                        _found += 1;
                    }
                }

                if (_wanted_item == ITEM_NAME_NONE) {
                    _found += 1;
                }

                if (!_is_set && _item.req_exp > 0) {
                    if (_unit.experience < _item.req_exp) {
                        _marines_without_exp++;
                    }
                }
                if (!_dread_warning_sorted) {
                    if (_unit.is_dreadnought() && !_is_set && !_item.has_tag("dreadnought")) {
                        equipment_found_and_valid[slot] = false;
                        warning += localize("Marines may not exit Dreadnoughts.");
                        _dread_warning_sorted = true;
                    }
                }
            }
            if (_is_set) {
                _found += _item.total_in_inventory();
            } else {
                _found += scr_item_count(_wanted_item);
            }
        }

        if (_found < needed_count) {
            equipment_found_and_valid[slot] = false;
            warning += localize("Not enough {0}; {1} more are required.", [localize(_wanted_item), needed_count - _found]);
        }
        if (_marines_without_exp > 0) {
            equipment_found_and_valid[slot] = false;
            warning += localize("{0} units don't have exp for {1}: {2} required.", [_marines_without_exp, localize(_wanted_item), _item.req_exp]);
        }

        if (!_is_set) {
            var _check_tags = [
                "terminator",
                "dreadnought",
            ];
            for (var i = 0; i < array_length(_check_tags); i++) {
                var _tag = _check_tags[i];
                if (_item.has_tag($"{_tag}_only")) {
                    if (!get_item("armour").has_tag(_tag)) {
                        equipment_found_and_valid[slot] = false;
                        warning += localize("Cannot use {0} without {1} Armour.", [localize(_wanted_item), _tag]);
                    }
                }
            }
        }
    };

    static check_set_is_equipable = function(needed_count = 1, check_group = noone) {
        self.needed_count = needed_count;
        self.check_group = check_group;
        warning = "";
        equipment_found_and_valid = array_create(5, true);
        for (var i = 0; i < STANDARD_EQUIP_SLOT_COUNT; i++) {
            check_item_is_equipable(i);
        }

        var _mobi_check = check_mobility_armour_compatibility();
        if (!_mobi_check.valid) {
            warning += _mobi_check.warning;
            equipment_found_and_valid[eEQUIPMENT_SLOT.ARMOUR] = false;
            equipment_found_and_valid[eEQUIPMENT_SLOT.MOBILITY] = false;
        }

        return {
            warning,
            equipment_found_and_valid,
            allow_loadout: array_sum(equipment_found_and_valid) >= STANDARD_EQUIP_SLOT_COUNT,
        };
    };

    static start_allowable_weapons = function(slot) {
        var _allow = true;
        var _item = equipment[$ slot].name;
        var _normal_equipment = [
            "Combat Knife",
            "Chainsword",
            "Chainaxe",
            "Boarding Shield",
            "Bolt Pistol",
            "Bolter",
            "Flamer",
            "Sniper Rifle",
        ];
        _allow = array_contains(_normal_equipment, _item);

        if (veteran_level > 0 && !_allow) {
            var _special_equipment = [
                "Storm Bolter",
                "Meltagun",
                "Power Fist",
                "Power Sword",
                "Power Axe",
            ];
            _allow = array_contains(_special_equipment, _item);
        }

        if (!_allow) {
            final_gear[$ slot] = default_options[$ slot];
        }
        final_gear[$ slot] = _allow ? _item : default_options[$ slot];
    };

    static start_allowable_mobi = function() {
        var _allow = false;
        var _item = equipment.mobi.name;
        if (_item == "Jump Pack" && (veteran_level > 0 || role_id == eROLE.ASSAULT)) {
            if (!array_contains([eROLE.TERMINATOR, eROLE.DREADNOUGHT], role_id)) {
                _allow = true;
            }
        } else if (_item == "Bike" && (veteran_level > 0 || role_id == eROLE.ASSAULT)) {
            if (!array_contains([eROLE.TERMINATOR, eROLE.DREADNOUGHT], role_id)) {
                _allow = true;
            }
        } else if (_item == "Heavy Weapons Pack" && role_id == eROLE.DEVASTATOR) {
            _allow = true;
        } else if (_item == "Servo-arm" || _item == "Servo-harness") {
            if (is_specialist(role_id, SPECIALISTS_TECHS)) {
                _allow = true;
            }
        }

        final_gear.mobi = _allow ? _item : default_options.mobi;
    };

    static start_allowable_gear = function() {
        var _allow = false;
        var _item = equipment.gear.name;
        if (veteran_level == 5) {
            if (role_id == eROLE.CHAPLAIN && _item == "Rosarius") {
                _allow = true;
            } else if (role_id == eROLE.LIBRARIAN && _item == "Psychic Hood") {
                _allow = true;
            } else if (role_id == eROLE.APOTHECARY && _item == "Narthecium") {
                _allow = true;
            }
        }

        final_gear.gear = _allow ? _item : default_options.gear;
    };

    static start_allowance = function(role_id) {
        final_gear = {};
        veteran_level = 0;
        default_options = setup_default_gears()[role_id];
        self.role_id = role_id;
        if (role_id == eROLE.DREADNOUGHT) {
            return {};
        }
        if (array_contains([eROLE.SERGEANT, eROLE.VETERAN, eROLE.TERMINATOR], role_id)) {
            veteran_level = 1;
        } else if (array_contains([eROLE.VETERANSERGEANT, eROLE.ANCIENT, eROLE.CAPTAIN, eROLE.HONOURGUARD], role_id)) {
            veteran_level = 2;
        } else if (array_contains([eROLE.CHAPLAIN, eROLE.APOTHECARY, eROLE.LIBRARIAN, eROLE.TECHMARINE], role_id)) {
            veteran_level = 5;
        }

        start_allowable_weapons("wep1");
        start_allowable_weapons("wep2");
        start_allowable_mobi();
        start_allowable_gear();

        return final_gear;
    };
}
