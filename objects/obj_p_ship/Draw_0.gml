if (name != "") {
    var _hovered = point_distance(x, y, mouse_x, mouse_y) < 50;
    if (selected == 1 || _hovered) {
        draw_set_color(CM_GREEN_COLOR);
        draw_circle(x, y, (sprite_width / 2), 1);
        draw_circle(x, y, (sprite_width / 2) - 1, 1);
        draw_circle(x, y, (sprite_width / 2) + 1, 1);

        if (boarders > 0) {
            draw_set_color(c_red);
            draw_set_alpha(0.3);
            draw_circle(x, y, 400, 1);

            if (instance_exists(obj_en_ship)) {
                var e = instance_nearest(mouse_x, mouse_y, obj_en_ship);
                if (point_distance(mouse_x, mouse_y, e.x, e.y) <= 32) {
                    obj_cursor.board = 1;
                }
                if (point_distance(mouse_x, mouse_y, e.x, e.y) > 32) {
                    obj_cursor.board = 0;
                    obj_cursor.image_alpha = 1;
                }
            } else {
                obj_cursor.board = 0;
                obj_cursor.image_alpha = 1;
            }
        }

        draw_set_alpha(1);

        for (var i = 0; i < array_length(weapons); i++) {
            var _weapon = weapons[i];
            if (is_struct(_weapon)) {
                _weapon.draw_weapon_firing_arc();
            }
        }
    }

    shader_set(Ship_shader);
    shader_set_uniform_f_array(shader_get_uniform(Ship_shader, "main_colour"), ship_colour);
    //draw_sprite(sprite_index, 0, x, y);
    draw_self();

    shader_reset();
    draw_set_font(fnt_info);
    draw_set_halign(fa_center);

    if (boarders > 0) {
        var _marker_scale = ship_marker_scale();
        // draw_sprite(spr_force_icon,0,x-16,y+12);
        scr_image("ui/force", 1, x - 16 - (32 * _marker_scale), y + 12 - (32 * _marker_scale), 64 * _marker_scale, 64 * _marker_scale);

        draw_text_transformed_outline(x - 16, y + 12, boarders, _marker_scale, _marker_scale, 0,, c_white);
    }

    draw_ship_heathshields();

    if (master_present != 0) {
        draw_sprite_ext(spr_popup_select, 0, x, y, 2, 2, 0, c_white, 1);
    }
}
