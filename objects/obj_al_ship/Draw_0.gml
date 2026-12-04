if (point_distance(x, y, mouse_x, mouse_y) < 50) {
    for (var i = 0; i < array_length(weapons); i++) {
        var _weapon = weapons[i];
        if (is_struct(_weapon)) {
            _weapon.draw_weapon_firing_arc(CM_GREEN_COLOR);
        }
    }
}

draw_self();

draw_set_font(fnt_info);
draw_set_halign(fa_center);

draw_ship_status_overlay(self, CM_GREEN_COLOR, COL_REQUISITION);
