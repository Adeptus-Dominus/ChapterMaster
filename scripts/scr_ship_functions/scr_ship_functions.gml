/// @desc Scale that keeps combat markers a constant screen size at every camera zoom.
/// @returns {Real}
function ship_marker_scale() {
    return obj_controller.scale_mod;
}

/// @param {Id.Instance.obj_p_ship} _ship
function draw_ship_status_overlay(_ship, _hp_color, _shield_color) {
    if (!instance_exists(_ship)) {
        return;
    }

    var _maxhp = _ship.maxhp;
    if (_maxhp <= 0) {
        return;
    }

    var _shields = 0;
    var _maxshields = 0;
    if (is_struct(_ship.shields)) {
        _shields = _ship.shields.shields;
        _maxshields = _ship.shields.maxshields;
    } else {
        _shields = _ship.shields;
        _maxshields = _ship.maxshields;
    }
    var _has_shields = _shields > 0 && _maxshields > 0;

    var _display_value = _has_shields ? (_shields / _maxshields) : (_ship.hp / _maxhp);
    var _color = _has_shields ? _shield_color : _hp_color;

    var _scale = ship_marker_scale();
    var _text = $"{floor(_display_value * 100)}%";

    draw_text_transformed_outline(_ship.x, _ship.y - _ship.sprite_height, _text, _scale, _scale, 0,, _color);
}

/// @desc Draws the ship's shield sprite when active, otherwise its hull percentage.
/// @self Asset.GMObject.obj_p_ship|Asset.GMObject.obj_en_ship|Asset.GMObject.obj_al_ship
function draw_ship_heathshields() {
    var _shield_generator = shields;
    var _has_shield_generator = is_struct(_shield_generator);

    if (_has_shield_generator) {
        _shield_generator.draw();
    }

    if (maxhp <= 0) {
        return;
    }

    var _shield_active = _has_shield_generator ? _shield_generator.active() : (is_numeric(shields) && shields > 0);
    if (_shield_active) {
        return;
    }

    var _marker_scale = ship_marker_scale();
    draw_set_color(c_white);
    draw_set_halign(fa_center);
    draw_text_transformed(x, y - (sprite_height / 2), $"{floor((hp / maxhp) * 100)}%", _marker_scale, _marker_scale, 0);
}
