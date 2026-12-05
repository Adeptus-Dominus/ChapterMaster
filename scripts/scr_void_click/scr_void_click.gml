function scr_void_click() {
    var _good = true;

    var _xx = camera_get_view_x(view_camera[0]);
    var _yy = camera_get_view_y(view_camera[0]);

    var _scale = obj_controller.scale_mod;
    if (obj_controller.cooldown > 0) {
        return false;
    }
    if (obj_controller.menu != eMENU.DEFAULT) {
        return false;
    }
    if (!obj_controller.zoomed) {
        if (mouse_y < _yy + (62 * _scale)) {
            return false;
        }
        if (mouse_y > _yy + (830 * _scale)) {
            return false;
        }
    }

    var _viewer = obj_controller.location_viewer;
    if (!_viewer.hidden() && _viewer.entered()) {
        return false;
    }
    
    if (instance_exists(obj_fleet_select)) {
        if (obj_fleet_select.currently_entered) {
            return false;
        }
    } else if (instance_exists(obj_star_select)) {
        if (obj_controller.selecting_planet > 0) {
            var _shutters = obj_star_select.shutters;
            for (var i = 0; i < array_length(_shutters); i++) {
                if (_shutters[i].hit()) {
                    return false;
                }
            }
        }
    } 

    var _sec_handler = obj_ini.sector_handler;
    if (_sec_handler.helpful_places_drawable()){
        if (_sec_handler.helpful_places.entered()){
            return false;
        }
    }

    if (obj_controller.popup == 3) {
        // Prevent hitting through the planet select
        if (scr_hit(_xx + (27 * _scale), _yy + (165 * _scale), _xx + (347 * _scale), _yy + (459 * _scale)) == true) {
            _good = false;
        }
        if (obj_controller.selecting_planet > 0) {
            if (scr_hit(_xx + (27 * _scale), _yy + (165 * _scale), _xx + (728 * _scale), _yy + (459 * _scale)) == true) {
                _good = false;
            } // The area with the planetary info
        }
    }

    if ((obj_controller.menu == 60) && scr_hit(_xx + (27 * _scale), _yy + (165 * _scale), _xx + (651 * _scale), _yy + (597 * _scale))) {
        _good = false;
    } // Build menu

    return _good;
}
