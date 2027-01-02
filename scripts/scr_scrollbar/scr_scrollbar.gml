function scr_scrollbar(argument0, argument1, argument2, argument3, argument4, argument5, argument6) {
    // argument0 : x1
    // argument1: y1
    // argument2: x2
    // argument3: y2
    // argument4: see_size
    // argument5: total maximum value
    // argument6: current_position

    if ((argument5 != 0) && (argument5 > argument4)) {
        var x1 = 0;
        var x2 = 0;
        var y1 = 0;
        var y2 = 0;
        var temp1 = 0;
        var temp2 = 0;

        var xx = camera_get_view_x(view_camera[0]);
        var yy = camera_get_view_y(view_camera[0]);

        var siz1 = argument3 - argument1; // know the size of the total scroll area
        var siz2 = (argument4 / argument5) * siz1; // know the relative size of the bar
        var siz3 = (argument6 / argument5) * siz1; // know the pre-space before the bar is drawn

        if ((!instance_exists(obj_controller)) && instance_exists(obj_creation)) {
            var checka = 0;
            if ((!mouse_button_held(mb_left)) && (obj_creation.scrollbar_engaged == 1)) {
                obj_creation.scrollbar_engaged = 0;
            }
            if (mouse_button_held(mb_left) && (mouse_x >= xx + argument0) && (mouse_y >= yy + argument1) && (mouse_x < xx + argument2) && (mouse_y < yy + argument3)) {
                obj_creation.scrollbar_engaged = 1;
            }

            checka = 1;

            if ((obj_creation.scrollbar_engaged == 1) && (checka > 0)) {
                var click_y, center, ratio, ss, tmv, cp;
                ratio = 0;
                ss = 0;
                tmv = 0;
                cp = 0;

                click_y = device_mouse_y_to_gui(0);

                center = click_y - (siz2 / 2);

                if (center < argument1) {
                    center = argument1;
                }
                if (center > argument3 - siz2) {
                    center = argument3 - siz2;
                }

                ratio = (center - argument1) / (argument3 - argument1);

                draw_rectangle(xx + argument0, yy + center, xx + argument2, yy + center + siz2, 0);
                exit;
            }

            if (argument5 < argument4) {
                siz3 = 0;
                siz2 = siz1;
            }

            draw_rectangle(xx + argument0, yy + argument1 + siz3, xx + argument2, yy + argument1 + siz3 + siz2, 0);
        }

        if (instance_exists(obj_controller)) {
            var checka = 0;
            if ((!mouse_button_held(mb_left)) && (obj_controller.scrollbar_engaged == 1)) {
                obj_controller.scrollbar_engaged = 0;
            }
            if (mouse_button_held(mb_left) && (mouse_x >= xx + argument0) && (mouse_y >= yy + argument1) && (mouse_x < xx + argument2) && (mouse_y < yy + argument3)) {
                obj_controller.scrollbar_engaged = 1;
            }

            if ((obj_controller.managing > 0 || obj_controller.managing == -1) && (obj_controller.man_max - MANAGE_MAN_SEE > 0)) {
                checka = 1;
            }
            if (instance_exists(obj_popup) && obj_controller.man_max - MANAGE_MAN_SEE > 0) {
                checka = 1;
            }

            if ((obj_controller.scrollbar_engaged == 1) && (checka > 0)) {
                var click_y, center, ratio, ss, tmv, cp;
                ratio = 0;
                ss = 0;
                tmv = 0;
                cp = 0;

                click_y = device_mouse_y_to_gui(0);

                center = click_y - (siz2 / 2);

                if (center < argument1) {
                    center = argument1;
                }
                if (center > argument3 - siz2) {
                    center = argument3 - siz2;
                }

                ratio = (center - argument1) / (argument3 - argument1);

                // draw_set_font(fnt_large);draw_set_color(c_red);draw_text(view_xview[0]+320,view_yview[0]+240,ratio);
                // draw_set_color(CM_GREEN_COLOR);

                if (checka == 1) {
                    // Update ship scroll position (used by fleet advisor and load ship menus)
                    obj_controller.ship_current = floor(obj_controller.ship_max * ratio);
                    if (obj_controller.ship_current > (obj_controller.ship_max - MANAGE_MAN_SEE)) {
                        obj_controller.ship_current = obj_controller.ship_max - MANAGE_MAN_SEE;
                    }
                    if (obj_controller.ship_current < 0) {
                        obj_controller.ship_current = 0;
                    }
                    // Update marine scroll position (used by company management menu)
                    obj_controller.man_current = floor(obj_controller.man_max * ratio);
                    if (obj_controller.man_current > (obj_controller.man_max - MANAGE_MAN_SEE)) {
                        obj_controller.man_current = obj_controller.man_max - MANAGE_MAN_SEE;
                    }
                    if (obj_controller.man_current < 0) {
                        obj_controller.man_current = 0;
                    }
                }

                draw_rectangle(xx + argument0, yy + center, xx + argument2, yy + center + siz2, 0);
                exit;
            }

            if (argument5 < argument4) {
                siz3 = 0;
                siz2 = siz1;
            }

            draw_rectangle(xx + argument0, yy + argument1 + siz3, xx + argument2, yy + argument1 + siz3 + siz2, 0);
        }
    }
}

function ScrollableContainer(_width, _height) constructor {
    surface = -1;
    surface_width = 0;
    surface_height = 0;
    owns_surface = true;

    width = _width;
    height = _height;

    scroll_offset = 0;
    scroll_step = 0;
    scrollbar_width = 20;
    dragging = false;
    drag_offset = 0;

    pos_x = 0;
    pos_y = 0;

    scroll_objects = [];

    static start_draw_to_surface = function(_height) {
        if (!surface_exists(surface)) {
            surface = surface_create(width, _height);
            surface_width = surface_get_width(surface);
            surface_height = surface_get_height(surface);
        }
        surface_set_target(surface);
        draw_clear_alpha(c_black, 0);
    };

    /// @desc Uses a surface owned by the caller. cleanup() will never free it.
    /// @param {Real} _surface
    static set_surface = function(_surface) {
        surface = _surface;
        owns_surface = false;
        if (surface_exists(surface)) {
            surface_width = surface_get_width(surface);
            surface_height = surface_get_height(surface);
        } else {
            surface_width = 0;
            surface_height = 0;
        }
    };

    /// @desc Items iterated in draw(); each runs only while inside the visible band.
    /// @param {Array<ScrollObject>} _objects
    static set_scroll_objects = function(_objects) {
        scroll_objects = _objects;
    };

    mouse_binds = [];

    static add_scroll_mouse_binds = function(pre_offset_coords, bind_method) {
        array_push(mouse_binds, pre_offset_coords);
    };

    children = [];

    static add_children = function(pre_offset_coords, object, method, arguments) {
        array_push(children, {object, pre_offset_coords, method, arguments});
    };

    static stop_draw_to_surface = function() {
        surface_reset_target();
    };

    static cleanup = function() {
        if (!owns_surface || !surface_exists(surface)) {
            return;
        }
        surface_clear_and_free(surface);
        surface = -1;
    };

    static resize = function(_width, _height) {
        width = _width;
        height = _height;
    };

    /// @desc True when the surface is taller than the visible viewport.
    /// @returns {Bool}
    static is_scrollable = function() {
        return surface_exists(surface) && surface_height > height;
    };

    /// @desc Height of the visible viewport, or of the surface when it is shorter.
    /// @returns {Real}
    static get_view_height = function() {
        return min(height, surface_height);
    };

    /// @desc Maps a source rect to screen space, clipped to the viewport.
    /// @param {Array<Real>} _source_rect
    /// @returns {Array<Real>}
    static get_visible_screen_rect = function(_source_rect) {
        return [
            pos_x + _source_rect[0],
            max(pos_y + _source_rect[1] - scroll_offset, pos_y),
            pos_x + _source_rect[2],
            min(pos_y + _source_rect[3] - scroll_offset, pos_y + height),
        ];
    };

    static update = function() {
        if (!is_scrollable()) {
            scroll_offset = 0;
            dragging = false;
            return;
        }

        var _max_offset = surface_height - height;
        var grip_height = max((height / surface_height) * height, 32);
        var scroll_area = height - grip_height;
        var grip_y = (scroll_offset / _max_offset) * scroll_area;

        var grip_x1 = pos_x + width - scrollbar_width;
        var grip_x2 = pos_x + width;
        var grip_y1 = pos_y + grip_y;
        var grip_y2 = grip_y1 + grip_height;

        var _mouse_y = return_mouse_consts()[1];

        // Dragging
        if (mouse_check_button(mb_left)) {
            if (dragging) {
                var new_grip_y = clamp(_mouse_y - pos_y - drag_offset, 0, scroll_area);
                scroll_offset = (new_grip_y / scroll_area) * _max_offset;
            } else if (scr_hit(grip_x1, grip_y1, grip_x2, grip_y2)) {
                dragging = true;
                drag_offset = _mouse_y - grip_y1;
            }
        } else {
            dragging = false;
        }

        // Mouse wheel, only while the cursor is over this container
        if (scr_hit(pos_x, pos_y, pos_x + width, pos_y + height)) {
            var _scroll_speed = scroll_step > 0 ? scroll_step : surface_height * 0.05;
            if (mouse_wheel_up()) {
                scroll_offset -= _scroll_speed;
            } else if (mouse_wheel_down()) {
                scroll_offset += _scroll_speed;
            }
        }

        scroll_offset = clamp(scroll_offset, 0, _max_offset);
    };

    static draw = function(_x, _y) {
        pos_x = _x;
        pos_y = _y;

        if (!surface_exists(surface)) {
            return;
        }

        update(); // Self-manages mouse & scroll logic

        draw_surface_part(surface, 0, scroll_offset, width - scrollbar_width, get_view_height(), pos_x, pos_y);

        for (var i = 0, l = array_length(scroll_objects); i < l; i++) {
            var _object = scroll_objects[i];
            if (_object.is_visible(scroll_offset, get_view_height())) {
                _object.run(self);
            }
        }

        if (!is_scrollable()) {
            draw_set_color(c_white);
            return;
        }

        var grip_height = max((height / surface_height) * height, 32);
        var scroll_area = height - grip_height;
        var grip_y = (scroll_offset / (surface_height - height)) * scroll_area;

        // Draw scrollbar background
        draw_set_color(c_black);
        draw_rectangle(pos_x + width - scrollbar_width, pos_y, pos_x + width, pos_y + height, false);

        // Draw scrollbar grip
        draw_set_color(CM_GREEN_COLOR);
        draw_rectangle(pos_x + width - scrollbar_width, pos_y + grip_y, pos_x + width, pos_y + grip_y + grip_height, false);

        draw_set_color(c_white); // Reset color after
    };

    static get_scroll_offset = function() {
        return scroll_offset;
    };

    static reset_scroll_offset = function() {
        scroll_offset = 0;
    };
}
