function FleetsEnroute(x, y) constructor {
    fleets = [];
    self.x = x;
    self.y = y;

    static register_fleet = function(_fleet) {
        array_push(fleets, _fleet.id);
    };

    static clean = function() {
        for (var i = array_length(fleets) - 1; i >= 0; i--) {
            if (!instance_exists(fleets[i])) {
                array_delete(fleets, i, 1);
            }
        }
    };

    static remove = function(_fleet) {
        for (var i = 0; i < array_length(fleets); i++) {
            if (fleets[i] == _fleet) {
                array_delete(fleets, i, 1);
                break;
            }
        }
    };

    static save = function() {
        clean();
        var _save_data = [];
        for (var i = 0; i < array_length(fleets); i++) {
            if (fleets[i].object_index == obj_en_fleet) {
                array_push(_save_data, ["en", fleets[i].uid]);
            } else {
                array_push(_save_data, ["pl", fleets[i].uid]);
            }
        }
        return _save_data;
    };

    static load = function() {
        if (!struct_exists(self, "load_data")) {
            exit;
        }
        var _data = load_data;
        var _fleets = [];
        for (var i = 0; i < array_length(_data); i++) {
            var _fleet_inst = obj_p_fleet;
            if (_data[i][0] == "en") {
                _fleet_inst = obj_en_fleet;
            }
            with (_fleet_inst) {
                if (uid == _data[i][1]) {
                    array_push(_fleets, id);
                }
            }
        }
        fleets = _fleets;
        struct_remove(self, "load_data");
    };

    static navy_enemies = function() {
        clean();
        var _player_at_war = obj_controller.faction_status[eFACTION.IMPERIUM] == "War";
        for (var i = 0; i < array_length(fleets); i++) {
            if (fleets[i].owner > 5 || (fleets[i].owner == eFACTION.PLAYER && _player_at_war)) {
                return true;
            }
        }
        return false;
    };
}

function stars_with_help_requests() {
    var _stars = [];

    with (obj_star) {
        if (array_sum(p_halp)) {
            array_push(_stars, id);
        }
    }

    return _stars;
}

function scr_get_planet_with_feature(star, feature) {
    for (var i = 1; i <= star.planets; i++) {
        if (planet_feature_bool(star.p_feature[i], feature)) {
            return i;
        }
    }
    return -1;
}

/// takes details on on two planet populations if population 1 is bigger than population 2 returns true else returns false
/// needs both the literal pop number and the boolean for if it is a large population or not
function population_larger(large_pop1, pop1, large_pop2, pop2) {
    var _is_larger = false;

    if (!large_pop2 && large_pop1 && floor(pop2 / LARGE_PLANET_MOD) < pop1) {
        _is_larger = true;
    }
    if (large_pop2 && large_pop1 && pop2 < pop1) {
        _is_larger = true;
    }
    if (!large_pop2 && !large_pop1 && pop2 < (pop1 / LARGE_PLANET_MOD)) {
        _is_larger = true;
    }

    return _is_larger;
}

//TODO make an adaptive allies system
function NSystemSearchHelpers() constructor {
    static default_allies = [
        eFACTION.PLAYER,
        eFACTION.IMPERIUM,
        eFACTION.MECHANICUS,
        eFACTION.INQUISITION,
        eFACTION.ECCLESIARCHY,
    ];
}

global.SystemHelps = new NSystemSearchHelpers();

function fetch_faction_group(group = "imperium_default") {
    switch (group) {
        case "imperium_default":
            var imperium = [
                eFACTION.IMPERIUM,
                eFACTION.MECHANICUS,
                eFACTION.INQUISITION,
                eFACTION.ECCLESIARCHY,
            ];
            if (obj_controller.faction_status[eFACTION.IMPERIUM] != "War") {
                array_push(imperium, eFACTION.PLAYER);
            }
            break;
    }
    return [];
}

function scr_star_has_planet_with_feature(star, feature) {
    return scr_get_planet_with_feature(star, feature) != -1;
}

function scr_planet_owned_by_group(planet_id, group, star = noone) {
    if (star == noone) {
        return array_contains(group, p_owner[planet_id]);
    } else {
        var is_in_group = false;
        with (star) {
            is_in_group = scr_planet_owned_by_group(planet_id, group);
        }
        return is_in_group;
    }
}

function scr_is_planet_owned_by_allies(star, planet_id) {
    if (planet_id < 1) {
        //1 because weird indexing starting at 1 in this game
        return false;
    }
    if (array_contains(global.SystemHelps.default_allies, star.p_owner[planet_id])) {
        return true;
    } else if (star.dispo[planet_id] < -4000) {
        return true;
    }
    return false;
}

function scr_is_star_owned_by_allies(star) {
    return array_contains(global.SystemHelps.default_allies, star.owner);
}

function scr_get_planet_with_type(star, type) {
    for (var i = 1; i <= star.planets; i++) {
        if (star.p_type[i] == type) {
            return i;
        }
    }
    return -1;
}

function stars_with_faction_fleets(search_faction) {
    var _stars_with_fleets = {};
    with (obj_en_fleet) {
        if (owner != search_faction) {
            continue;
        }
        if (capital_number + frigate_number + escort_number <= 0) {
            instance_destroy();
            continue;
        }
        if (instance_exists(orbiting)) {
            if (struct_exists(_stars_with_fleets, orbiting.name)) {
                array_push(_stars_with_fleets[$ orbiting.name], id);
            } else {
                _stars_with_fleets[$ orbiting.name] = [id];
            }
        }
    }
    return _stars_with_fleets;
}

function planets_without_type(type, star = noone) {
    var return_planets = [];
    if (star == noone) {
        for (var i = 1; i <= planets; i++) {
            if (p_type[i] != type) {
                array_push(return_planets, i);
            }
        }
    } else {
        with (star) {
            return_planets = planets_without_type(type);
        }
    }
    return return_planets;
}

function scr_star_has_planet_with_type(star, type) {
    return scr_get_planet_with_type(star, type) != -1;
}

function scr_get_planet_with_owner(star, owner) {
    for (var i = 1; i <= star.planets; i++) {
        if (star.p_owner[i] == owner) {
            return i;
        }
    }
    return -1;
}

function scr_star_has_planet_with_owner(star, owner) {
    return scr_get_planet_with_owner(star, owner) != -1;
}

/// @returns {Array<Id.Instance.obj_star>} stars
function scr_get_stars(shuffled = false, ownership = [], types = []) {
    var stars = [];
    var _owner_sort = array_length(ownership);
    var _types_sort = array_length(types);
    with (obj_star) {
        var _add = true;
        if (_owner_sort || _types_sort) {
            if (_owner_sort && !array_contains(ownership, owner)) {
                _add = false;
            }
            if (_add && _types_sort) {
                for (var i = 1; i <= planets; i++) {
                    types = array_delete_value(types, p_type[i]);
                    if (!array_length(types)) {
                        break;
                    }
                }
                if (array_length(types)) {
                    _add = false;
                }
            }
        }
        if (_add) {
            array_push(stars, id);
        }
    }
    if (shuffled) {
        stars = array_shuffle(stars);
    }
    return stars;
}

function planet_imperium_ground_total(planet_check) {
    return p_guardsmen[planet_check] + p_pdf[planet_check] + p_sisters[planet_check] + p_player[planet_check];
}

/// @function find_star_by_name(search_name)
/// @description Searches all `obj_star` instances and returns the one with a matching name.
/// @param {String} search_name The name of the star to find.
/// @returns {Id.Instance.obj_star | noone} Returns the `obj_star` instance that matches `search_name`, or the 'noone' object reference if no matching star is found.
function find_star_by_name(search_name) {
    if (!instance_exists(obj_star)) {
        ERROR_HANDLER.assert_popup("Not a single instance of obj_star exists!");
        return noone;
    }

    with (obj_star) {
        if (name == search_name) {
            return id;
        }
    }

    return noone;
}

//use this to quickly make a loop through a stars planets in an unordered way
/// @function shuffled_planet_array()
/// @description
/// Returns an array of all planet indices in a random (unordered) order.
///
/// @returns {Array<Real>}
/// A shuffled array containing all planet indices from 1 to `planets`.
/// @self Asset.GMObject.obj_star
function shuffled_planet_array() {
    var _planets = [];
    for (var i = 1; i <= planets; i++) {
        array_push(_planets, i);
    }
    _planets = array_shuffle(_planets);
    return _planets;
}

/// @description Finds a star that is a certain distance away from the given coordinates, skipping over certain disallowed star types.
/// @param {Real} origional_x The x-coordinate to start searching from.
/// @param {Real} origional_y The y-coordinate to start searching from.
/// @param {Real} star_offset The number of nearest stars to skip before returning a result.
/// @param {Bool} disclude_hulk Placeholder flag to potentially exclude hulk-type stars (not yet used).
/// @param {Bool} disclude_elder If `true`, excludes stars owned by the `eFACTION.ELDAR` faction.
/// @param {Bool} disclude_deads If `true`, excludes any stars detected as dead via `is_dead_star()`.
/// @param {Bool} warp_concious Placeholder flag for future warp-lane aware selection logic (currently unused).
/// @returns {Instance} Returns the `obj_star` instance found after skipping the specified number of nearby stars, ignoring any that are disqualified by the exclusion conditions.
function distance_removed_star(origional_x, origional_y, star_offset = choose(2, 3), disclude_hulk = true, disclude_elder = true, disclude_deads = true, warp_concious = true) {
    var from = instance_nearest(origional_x, origional_y, obj_star);
    var _deactivated = [];
    for (var i = 0; i < star_offset; i++) {
        from = instance_nearest(origional_x, origional_y, obj_star);
        with (from) {
            array_push(_deactivated, id);
            instance_deactivate_object(id);
        }
        from = instance_nearest(origional_x, origional_y, obj_star);
        if (instance_exists(from)) {
            if (disclude_elder && from.owner == eFACTION.ELDAR) {
                i--;
                array_push(_deactivated, id);
                instance_deactivate_object(from);
                continue;
            }
            if (disclude_deads) {
                if (is_dead_star(from)) {
                    i--;
                    array_push(_deactivated, id);
                    instance_deactivate_object(from);
                    continue;
                }
            }
        }
    }
    for (var i = 0; i < array_length(_deactivated); i++) {
        instance_activate_object(_deactivated[i]);
    }

    //TODO finish this off to make the distance remove more concious of warp lanes
    /*if (warp_concious){
    	var options = [from];
    }*/
    return from;
}

function nearest_star_proper(xx, yy) {
    var cur_star = noone;
    for (var i = 0; i < 100; i++) {
        cur_star = instance_nearest(xx, yy, obj_star);
        if (!cur_star.craftworld && !cur_star.space_hulk) {
            instance_activate_object(obj_star);
            return cur_star;
        }
        instance_deactivate_object(cur_star);
    }
    return noone;
}

function nearest_star_with_ownership(xx, yy, ownership, start_star = noone, ignore_dead = true) {
    var nearest = noone;
    var _deactivated = [];
    var total_stars = instance_number(obj_star);
    var i = 0;
    if (!is_array(ownership)) {
        ownership = [ownership];
    }
    while (nearest == noone && i < total_stars) {
        i++;
        var cur_star = instance_nearest(xx, yy, obj_star);
        if (!instance_exists(cur_star)) {
            break;
        }
        if (start_star != noone) {
            if (start_star == cur_star || (ignore_dead && is_dead_star(cur_star))) {
                array_push(_deactivated, cur_star);
                instance_deactivate_object(cur_star);
                continue;
            }
        }
        if (array_contains(ownership, cur_star.owner)) {
            nearest = cur_star;
        } else {
            array_push(_deactivated, cur_star);
            instance_deactivate_object(cur_star);
        }
    }
    for (i = 0; i < array_length(_deactivated); i++) {
        instance_activate_object(_deactivated[i]);
    }
    return nearest;
}

function find_population_doners(doner_to = noone) {
    var pop_doner_options = [];
    with (obj_star) {
        if (id == doner_to) {
            continue;
        }
        for (var r = 1; r <= planets; r++) {
            if ((p_owner[r] == eFACTION.IMPERIUM) && (p_type[r] == "Hive") && (p_population[r] > 0) && p_large[r]) {
                array_push(pop_doner_options, [id, r]);
            }
        }
    }
    return pop_doner_options;
}

function planet_numeral_name(planet, star) {
    return $"{star.name} {int_to_roman(planet)}";
}

function new_star_event_marker(colour) {
    var bob = instance_create(x + 16, y - 24, obj_star_event);
    bob.image_alpha = 1;
    bob.image_speed = 1;
    bob.color = colour;
}

/// @desc Returns the element closest to (xx, yy). Pass _return_element = false to get its index instead.
/// @param {real} xx
/// @param {real} yy
/// @param {Array} list
/// @param {bool} _return_element
/// @returns {Struct|real}
function nearest_from_array(xx, yy, list, _return_element = true) {
    var _nearest = 0;
    var nearest_dist = point_distance(xx, yy, list[_nearest].x, list[_nearest].y);
    for (var i = 1; i < array_length(list); i++) {
        if (point_distance(xx, yy, list[i].x, list[i].y) < nearest_dist) {
            _nearest = i;
            nearest_dist = point_distance(xx, yy, list[i].x, list[i].y);
        }
    }
    return _return_element ? list[_nearest] : _nearest;
}

function is_dead_star(star = noone) {
    var dead_star = true;
    if (star == noone) {
        for (var i = 1; i <= planets; i++) {
            if (string_lower(p_type[i]) != "dead") {
                dead_star = false;
                break;
            }
        }
    } else {
        with (star) {
            dead_star = is_dead_star();
        }
    }
    return dead_star;
}

function scr_create_space_hulk(xx, yy) {
    var hulk = instance_create(xx, yy, obj_star);
    hulk.space_hulk = 1;
    hulk.p_type[1] = "Space Hulk";
    hulk.name = global.name_generator.GenerateComposite("hulk", true);
    return hulk;
}

function scr_faction_string_name(faction) {
    var _name = "";
    switch (faction) {
        case eFACTION.IMPERIUM:
            _name = "Imperium";
            break;
        case eFACTION.MECHANICUS:
            _name = "Mechanicus";
            break;
        case eFACTION.INQUISITION:
            _name = "Inquisition";
            break;
        case eFACTION.ECCLESIARCHY:
            _name = "Ecclesiarchy";
            break;
        case eFACTION.ELDAR:
            _name = "Eldar";
            break;
        case eFACTION.TAU:
            _name = "Tau";
            break;
    }
    return _name;
}

function meet_system_governors(system) {
    with (system) {
        for (var i = 1; i <= planets; i++) {
            if ((p_first[i] <= eFACTION.ECCLESIARCHY) && (dispo[i] > -30) && (dispo[i] < 0)) {
                dispo[i] = min(obj_ini.imperium_disposition, obj_controller.disposition[2]) + irandom(8) - 4;
            }
        }
    }
}

function scr_planet_image_numbers(p_type) {
    var image_map = [
        "",
        "Lava",
        "Lava",
        "Desert",
        "Forge",
        "Hive",
        "Death",
        "Agri",
        "Feudal",
        "Temperate",
        "Ice",
        "Dead",
        "Daemon",
        "Craftworld",
        "",
        "Space Hulk",
        "",
        "Shrine",
    ];
    for (var i = 0; i < array_length(image_map); i++) {
        if (image_map[i] == p_type) {
            return i;
        }
    }
    return 0;
}

/// @param {Id.Instance.obj_star} star
/// @param {Enum.eFACTION} faction
/// @param {Real} minimum_strength
function star_has_planet_with_forces(star, faction, minimum_strength = 1) {
    var found = false;
    with (star) {
        for (var p = 1; p <= planets && !found; p++) {
            found = planet_has_forces(star, p, faction, minimum_strength);
        }
    }
    return found;
}

/// @param {Id.Instance.obj_star} star
/// @param {Enum.eFACTION} faction
/// @param {Real} minimum_strength
/// @returns {Real} Planet index, or -1 if none matches
function find_planet_with_forces(star, faction, minimum_strength = 1) {
    for (var p = 1; p <= star.planets; p++) {
        if (planet_has_forces(star, p, faction, minimum_strength)) {
            return p;
        }
    }
    return -1;
}

/// @param {Id.Instance.obj_star} star
/// @param {Real} planet_id
/// @param {Enum.eFACTION} faction
/// @param {Real} minimum_strength
function planet_has_forces(star, planet_id, faction, minimum_strength = 1) {
    var found = false;
    switch (faction) {
        case eFACTION.TAU:
            found = star.p_tau[planet_id] >= minimum_strength;
            break;
        case eFACTION.TYRANIDS:
            found = star.p_tyranids[planet_id] >= minimum_strength;
            break;
        case eFACTION.ORK:
            found = star.p_orks[planet_id] >= minimum_strength;
            break;
        case eFACTION.CHAOS:
            found = star.p_chaos[planet_id] >= minimum_strength;
            break;
        case eFACTION.ELDAR:
            found = star.p_eldar[planet_id] >= minimum_strength;
            break;
        case eFACTION.GENESTEALER:
            found = star.p_tyranids[planet_id] >= minimum_strength;
            break;
        case eFACTION.HERETICS:
            found = star.p_traitors[planet_id] >= minimum_strength;
            break;
        case eFACTION.NECRONS:
            found = star.p_necrons[planet_id] >= minimum_strength;
            break;
        case "Demons": //special case for demon world mission
            found = star.p_demons[planet_id] >= minimum_strength;
            break;
    }
    return found;
}
