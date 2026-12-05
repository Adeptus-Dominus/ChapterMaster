if (capital_number > 0) {
    var minhp = 0;
    var maxhp = 0;
    for (var i = 0; i < array_length(capital); i++) {
        if ((capital[i] != "") && (capital_num[i] > -1) && (capital_num[i] < array_length(obj_ini.ship_data))) {
            var _ship_id = capital_num[i];
            minhp += fetch_ship(_ship_id).hp;
            maxhp += fetch_ship(_ship_id).max_hp;
        }
    }
    if (maxhp > 0) {
        capital_health = round((minhp / maxhp) * 100);
    } else {
        capital_health = 0;
    }
}

if (frigate_number > 0) {
    var minhp = 0;
    var maxhp = 0;
    for (var i = 0; i < array_length(frigate); i++) {
        if (frigate[i] != "" && frigate_num[i] > -1 && frigate_num[i] < array_length(obj_ini.ship_data)) {
            var _ship_id = frigate_num[i];
            minhp += fetch_ship(_ship_id).hp;
            maxhp += fetch_ship(_ship_id).max_hp;
        }
    }
    if (maxhp > 0) {
        frigate_health = round((minhp / maxhp) * 100);
    } else {
        frigate_health = 0;
    }
}

if (escort_number > 0) {
    var minhp = 0;
    var maxhp = 0;
    for (var i = 0; i < array_length(escort); i++) {
        if ((escort[i] != "") && (escort_num[i] > -1) && (escort_num[i] < array_length(obj_ini.ship_data))) {
            var _ship_id = escort_num[i];
            minhp += fetch_ship(_ship_id).hp;
            maxhp += fetch_ship(_ship_id).max_hp;
        }
    }
    if (maxhp > 0) {
        escort_health = round((minhp / maxhp) * 100);
    } else {
        escort_health = 0;
    }
}
