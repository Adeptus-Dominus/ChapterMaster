// right here check for artifacts to be moved

if (capital_number == 0) {
    exit;
}
var c = 0;
var good = 0;
var capital_id;
var capital_list = full_ship_array(false, true, true);
for (var i = 0; i < array_length(capital_list); i++) {
    // Find the healthiest capital ship
    capital_id = capital_list[i];
    if (fetch_ship(capital_id).name == "") {
        continue;
    }
    if (fetch_ship(capital_id).hp > good) {
        c = capital_id;
        good = fetch_ship(capital_id).hp;
    }
}

if (good > 0) {
    var ships_list = full_ship_array(, true);
    var _art_keys = struct_get_names(obj_ini.artifact_map);
    for (var _i = 0; _i < array_length(_art_keys); _i++) {
        var arti = obj_ini.artifact_map[$ _art_keys[_i]];
        if (!arti.is_equipped() && array_contains(ships_list, arti.get_ship_id())) {
            arti.set_sid(c);
            arti.set_location_name(fetch_ship(c).name);
        }
    }
}
