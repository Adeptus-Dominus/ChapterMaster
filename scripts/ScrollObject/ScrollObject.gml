/// @function ScrollObject
/// @desc Base item for anything rendered into a ScrollableContainer surface.
/// @param {Array<Real>} _source_rect [x1, y1, x2, y2] on the container surface.
/// @param {Struct} _context Data the item needs when it runs.
function ScrollObject(_source_rect, _context = {}) constructor {
    source_rect = _source_rect;
    context = _context;

    /// @desc True when any part of the item is inside the visible band of the container.
    /// @param {Real} _scroll_offset
    /// @param {Real} _view_height
    /// @returns {Bool}
    static is_visible = function(_scroll_offset, _view_height) {
        return source_rect[3] > _scroll_offset && source_rect[1] < _scroll_offset + _view_height;
    };

    /// @desc Draws the item into the surface currently set as the draw target.
    static draw_source = function() {};

    /// @desc Runs hover and click handling while the container is being drawn.
    /// @param {ScrollableContainer} _container
    static run = function(_container) {};
}

/// @function ColourBlock
/// @desc One palette swatch rendered into a ColourPicker surface. Owns its own
///       hover highlight and selection handling.
/// @param {Array<Real>} _source_rect [x1, y1, x2, y2] on the palette surface.
/// @param {Struct} _context Needs `picker`, `colour_index` and `colour`.
function ColourBlock(_source_rect, _context) : ScrollObject(_source_rect, _context) constructor {
    static draw_source = function() {
        draw_set_color(context.colour);
        draw_rectangle_array(source_rect, 0);
        draw_set_color(CM_GREEN_COLOR);
        draw_rectangle_array(source_rect, 1);
    };

    static run = function(_container) {
        var _screen_rect = _container.get_visible_screen_rect(source_rect);
        if (!scr_hit(_screen_rect)) {
            return;
        }

        var _picker = context.picker;

        draw_set_color(c_white);
        draw_set_alpha(0.2);
        draw_rectangle_array(_screen_rect, 0);
        draw_set_alpha(1);
        _picker.chosen = context.colour_index;

        if (!mouse_button_clicked()) {
            return;
        }

        if (_picker.markings_options.current_selection == 0) {
            _picker.count_destroy = true;
            return;
        }

        _picker.markings = true;
        _picker.base_colour = context.colour_index;
        _picker.box_size *= 3;
        var _sprite_args = {
            x: 12,
            y: 30,
            frame_width: _picker.box_size,
            frame_height: _picker.box_size,
        };
        var sub_key = "";
        var sprite_set = "";
        if (array_contains(["right_pauldron", "left_pauldron"], _picker.title)) {
            _sprite_args.x = 12;
            _sprite_args.y = 30;
            sub_key = "pauldron";
        } else if (array_contains(["right_leg_knee", "left_leg_knee"], _picker.title)) {
            sub_key = "knees";
        }
        sprite_set = get_marine_icon_set(_picker.markings_options.current_selection);
        if (is_struct(sprite_set)) {
            if (struct_exists(sprite_set, sub_key)) {
                _picker.create_texture_surface(sprite_set[$ sub_key], _sprite_args);
            }
        }
    };
}
