// Records or nullifies the association between a vehicle and its last ship
function set_vehicle_last_ship(vehic_array, empty = false) {
    var _last_ship_data = {
        uid: "",
        name: "",
    };
    if (!empty) {
        var vehic_ini = obj_ini.veh_lid[vehic_array[0]][vehic_array[1]];
        if (vehic_ini > -1) {
            _last_ship_data = {
                uid: fetch_ship(vehic_ini).uid,
                name: fetch_ship(vehic_ini).name,
            };
        }
    }
    obj_ini.last_ship[vehic_array[0]][vehic_array[1]] = _last_ship_data;
}
