/// @function UIContainer(_data)
/// @constructor
/// @category UI
/// @description Lays children out in a horizontal or vertical stack and resizes itself to fit them.
/// @param {Struct} _data Optional overrides, including flex_direction ("horizontal" or "vertical") and gap.
function UIContainer(_data = {}) : Box(_data) constructor {
    flex_direction = "horizontal";
    gap = 0;
    show_bounds = false;
    outline = true;
    children = [];

    /// @desc Positions every child along the flex axis and resizes the container around them.
    /// @param {Struct} _data Position or property overrides.
    /// @returns {Undefined}
    static update = function(_data = {}) {
        move_data_to_current_scope(_data);

        w = 0;
        h = 0;

        var _is_vertical = flex_direction == "vertical";
        var _children_count = array_length(children);
        for (var i = 0; i < _children_count; i++) {
            var _child = children[i];
            if (_is_vertical) {
                _child.update({x1: x1, y1: y1 + h});
                w = max(w, _child.w);
                h += _child.h;
                if (i < _children_count - 1) {
                    h += gap;
                }
            } else {
                _child.update({x1: x1 + w, y1: y1});
                h = max(h, _child.h);
                w += _child.w;
                if (i < _children_count - 1) {
                    w += gap;
                }
            }
        }

        x2 = x1 + w;
        y2 = y1 + h;
    };

    /// @desc Adds a child to the end of the container.
    /// @param {Struct|Id.Instance} _child The child element.
    /// @param {String} _local_id Optional identifier used for lookups.
    /// @returns {Undefined}
    static add = function(_child, _local_id = "") {
        _child.local_id = _local_id;
        array_push(children, _child);
    };

    /// @desc Draws the optional container bounds and every child.
    /// @returns {Undefined}
    static draw = function() {
        add_draw_return_values();
        if (show_bounds) {
            draw_set_color(colour);
            draw_rectangle(x1, y1, x2, y2, outline);
        }
        var _children_count = array_length(children);
        for (var i = 0; i < _children_count; i++) {
            children[i].draw();
        }
        pop_draw_return_values();
    };

    /// @desc Finds a direct child by its local id.
    /// @param {String} _local_id The id assigned in add().
    /// @returns {Struct|Id.Instance|Asset.GMObject} The child, or noone.
    static get_child = function(_local_id) {
        var _children_count = array_length(children);
        for (var i = 0; i < _children_count; i++) {
            if (children[i].local_id == _local_id) {
                return children[i];
            }
        }
        return noone;
    };

    /// @desc Updates a direct child by its local id.
    /// @param {String} _local_id The id assigned in add().
    /// @param {Struct} _update_data Properties to apply to the child.
    /// @returns {Undefined}
    static update_child = function(_local_id, _update_data) {
        var _children_count = array_length(children);
        for (var i = 0; i < _children_count; i++) {
            if (children[i].local_id == _local_id) {
                children[i].update(_update_data);
            }
        }
    };

    update(_data);
}
