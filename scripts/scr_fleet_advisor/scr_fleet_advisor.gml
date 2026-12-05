/// @desc Manages one weapon emplacement on a managed ship.
/// @param {Struct.ShipManageWrapper} _wrapper
/// @param {String} _slot_type
/// @param {Real} _slot_index
function WeaponManager(_wrapper, _slot_type, _slot_index) constructor {
    wrapper = _wrapper;
    slot_type = _slot_type;
    slot_index = _slot_index;
    slot = wrapper.ship[$ _slot_type][_slot_index];
    weapon = slot.weapon;
    is_docked = wrapper.is_docked;

    /// @returns {String}
    static label = function() {
        weapon = slot.weapon;
        return weapon == false ? "Empty" : weapon.name;
    };

    /// @param {Array<Real>} _corner
    static draw = function(_corner) {
        weapon = slot.weapon;
        var _coords = slot.ship_position;
        var _box_size = slot.slot_size * 3;
        var _draw_coords = [
            _corner[0] + _coords[0] - _box_size,
            _corner[1] + _coords[1] - _box_size,
            _corner[0] + _coords[0] + _box_size,
            _corner[1] + _coords[1] + _box_size,
        ];
        if (scr_hit(_draw_coords)) {
            draw_set_colour(c_green);
            var _re_equip = is_docked ? "\nClick to equip new weapon" : "\nDock ship to re-equip";
            tooltip_draw($"Emplacement direction: {slot.facing}\nEmplacement size: {slot.slot_size}{_re_equip}");
            var _handler = wrapper.handler;
            _handler.weapon_slate.weapon = weapon;
            _handler.weapon_slate.slot = slot;
            if (is_docked && point_and_click(_draw_coords)) {
                _handler.weapon_equip = true;
                _handler.wep_change_slot = slot;
                _handler.change_current_ship(wrapper.ship_id);
                _handler.setup_weapon_selection_equip();
            }
        } else {
            draw_set_colour(c_blue);
        }
        draw_rectangle_array(_draw_coords, true);
        draw_set_colour(c_white);
    };
}

/// @desc Holds the row data, view button and hit box for one ship in the fleet manager.
/// @param {Struct.FleetManageHandler} _handler
/// @param {Real} _ship_id
function ShipManageWrapper(_handler, _ship_id) constructor {
    handler = _handler;
    ship_id = _ship_id;
    ship = fetch_ship(_ship_id);
    row_y = 0;
    is_docked = is_string(ship.docked);
    weapon_managers = [];

    row = {
        name: "",
        class: "",
        location: "",
        hp: "",
        carrying: "",
    };

    goto_button = new SpriteButton({
        sprite: spr_view_small,
        scale_x: 1,
        scale_y: 1,
    });
    goto_button.bind_method = method(self, goto_fleet);

    hit_box = new Box({
        x1: 25,
        x2: 660,
        y1: 0,
        y2: 20,
    });

    dock_button = new UnitButtonObject({
        label: "Dock Ship",
    });
    dock_button.bind_method = method(self, dock_ship);

    undock_button = new UnitButtonObject({
        label: "Un-Dock Ship",
    });
    undock_button.bind_method = method(self, undock_ship);

    build_weapon_managers();
    refresh();

    static refresh = function() {
        ship = fetch_ship(ship_id);
        var _now_docked = is_string(ship.docked);
        if (_now_docked != is_docked) {
            is_docked = _now_docked;
            build_weapon_managers();
        }
        var _columns = handler.columns;
        row.name = string_truncate(ship.name, _columns.name.w - 6);
        row.class = ship.class;
        row.location = ship.location;
        row.hp = $"{round(ship.hp / max(1, ship.max_hp) * 100)}%";
        row.carrying = $"{ship.carrying}/{ship.capacity}";
    };

    static build_weapon_managers = function() {
        weapon_managers = [];
        var _slot_types = ["left_broad_positions", "forward_positions", "right_broad_positions"];
        for (var t = 0; t < array_length(_slot_types); t++) {
            var _slot_type = _slot_types[t];
            var _slots = ship[$ _slot_type];
            for (var i = 0; i < array_length(_slots); i++) {
                array_push(weapon_managers, new WeaponManager(self, _slot_type, i));
            }
        }
    };

    static dock_ship = function() {
        var _dock = ship.possible_dock;
        if (_dock == false) {
            return;
        }

        ship.docked = _dock.uid;
        _dock.space_taken += ship.size;
        ship.possible_dock = false;
        for (var i = 0; i < array_length(obj_ini.ship_data); i++) {
            var _other_ship = obj_ini.ship_data[i];
            if (_other_ship.location == ship.location) {
                _other_ship.dock_space();
            }
        }
        is_docked = true;
        build_weapon_managers();
    };

    static undock_ship = function() {
        var _dock = ship.get_dock();
        if (_dock == false) {
            return;
        }

        _dock.space_taken -= ship.size;
        ship.docked = false;
        for (var i = 0; i < array_length(obj_ini.ship_data); i++) {
            var _other_ship = obj_ini.ship_data[i];
            if (_other_ship.location == ship.location) {
                _other_ship.dock_space();
            }
        }
        is_docked = false;
        build_weapon_managers();
    };

    /// @param {Real} _x
    /// @param {Real} _y
    static draw_ui_manage = function(_x, _y) {
        var _sprite = ship.sprite_index;
        var _x_offset = sprite_get_xoffset(_sprite);
        var _y_offset = sprite_get_yoffset(_sprite);
        draw_sprite(_sprite, 0, _x + 280, _y + 210);
        var _draw_corner = [_x + 280 - _x_offset, _y + 210 - _y_offset];

        if (ship.possible_dock != false) {
            dock_button.x1 = _x + 280 - (dock_button.w / 2);
            dock_button.y1 = _y + 300;
            dock_button.draw();
        } else if (is_docked) {
            if (ship.refittment_time == 0) {
                undock_button.x1 = _x + 280 - (undock_button.w / 2);
                undock_button.y1 = _y + 320;
                undock_button.draw();
            }
            var _refit_string = (ship.refittment_time == 0) ? "The ship is ready to move from docking" : $"The ship requires {ship.refittment_time} to finish being outfitted for service";
            draw_text(_x + 280, _y + 295, $"Ship currently docked at {ship.location} {_refit_string}");
        }

        draw_set_font(fnt_40k_30b);
        draw_set_halign(fa_left);
        var _h_scale = 0.6;
        draw_text_transformed(_x + 30, _y + 350, "Left Batteries", _h_scale, _h_scale, 0);
        draw_text_transformed(_x + 200, _y + 350, "Forward Batteries", _h_scale, _h_scale, 0);
        draw_text_transformed(_x + 370, _y + 350, "Right Batteries", _h_scale, _h_scale, 0);
        draw_set_font(fnt_40k_12);

        for (var i = 0; i < array_length(weapon_managers); i++) {
            var _manager = weapon_managers[i];
            _manager.draw(_draw_corner);
            var _label_x = _x + 35;
            if (_manager.slot_type == "forward_positions") {
                _label_x = _x + 235;
            } else if (_manager.slot_type == "right_broad_positions") {
                _label_x = _x + 435;
            }
            draw_text(_label_x, _y + 370 + (10 * _manager.slot_index), _manager.label());
        }
    };

    static goto_fleet = function() {
        var _ship_index = ship_id;
        with (obj_p_fleet) {
            var _fleet_ships = full_ship_array();
            if (array_contains(_fleet_ships, _ship_index)) {
                obj_controller.x = x;
                obj_controller.y = y;
                obj_controller.menu = 0;
                with (obj_fleet_show) {
                    instance_destroy();
                }
                instance_create(x, y, obj_fleet_show);
            }
        }
    };

    /// @param {Real} _row_y
    static position_row = function(_row_y) {
        row_y = _row_y;
        var _columns = handler.columns;
        goto_button.x1 = _columns.location.x1 - 20;
        goto_button.y1 = row_y + 4;
        goto_button.update();
    };

    /// @param {Real} _offset_x
    /// @param {Real} _offset_y
    static check_hover = function(_offset_x, _offset_y) {
        hit_box.x1 = _offset_x + 25;
        hit_box.x2 = _offset_x + 660;
        hit_box.y1 = _offset_y + row_y;
        hit_box.y2 = hit_box.y1 + 20;

        if (hit_box.hit()) {
            handler.change_current_ship(ship_id);
            tooltip_draw($"Carrying ({ship.carrying}/{ship.capacity}): {handler.view_ship_occupants}");
        }
    };

    /// @param {Real} _row_y
    static draw_row = function(_row_y) {
        var _columns = handler.columns;
        var _order = ["name", "class", "location", "hp", "carrying"];
        for (var i = 0; i < array_length(_order); i++) {
            var _column = _columns[$ _order[i]];
            var _contents = row[$ _order[i]];
            draw_set_halign(_column.h_align);
            switch (_column.h_align) {
                case fa_right:
                    draw_text(_column.x2, _row_y, _contents);
                    break;
                case fa_center:
                    draw_text((_column.x1 + _column.x2) / 2, _row_y, _contents);
                    break;
                case fa_left:
                default:
                    draw_text(_column.x1, _row_y, _contents);
                    break;
            }
        }
    };
}

/// @desc Owns fleet manager state, slates, ship wrappers and fleet advisor drawing.
function FleetManageHandler() constructor {
    capitals = 0;
    frigates = 0;
    escorts = 0;
    ships_with_damage = false;
    heavy_damaged_ships = 0;
    most_damaged_ship = -1;

    view_ship = -1;
    view_ship_struct = false;
    view_ship_occupants = "";

    weapon_equip = false;
    weapon_options = [];
    wep_change_slot = false;

    ship_wrappers = [];
    visible_wrappers = [];
    fleet_list_surface = -1;
    last_ship_current = 0;

    row_height = 20;
    row_gap = 2;

    menu_adept = obj_controller.menu_adept;
    advisor_index = 7;
    bridge_title_y = 66;
    bridge_title = undefined;
    bridge_subtitle = undefined;

    columns = {};
    var _column_names = ["name", "class", "location", "hp", "carrying"];
    var _column_widths = [176, 154, 130, 44, 84];
    var _column_x = 40;
    for (var i = 0; i < array_length(_column_names); i++) {
        var _column_name = _column_names[i];
        columns[$ _column_name] = {
            w: _column_widths[i],
            x1: _column_x,
            x2: _column_x + _column_widths[i],
            y1: 80,
        };
        _column_x += _column_widths[i];
    }
    columns.name.text = "Name";
    columns.name.h_align = fa_left;
    columns.class.text = "Class";
    columns.class.h_align = fa_left;
    columns.location.text = "Location";
    columns.location.h_align = fa_left;
    columns.hp.text = "HP";
    columns.hp.h_align = fa_right;
    columns.carrying.text = "Carrying";
    columns.carrying.h_align = fa_right;

    ship_slate = new DataSlate();
    list_slate = new DataSlate();
    weapon_slate = new DataSlate();
    weapon_select_slate = new DataSlate();
    weapon_slate.weapon = false;
    weapon_slate.slot = false;

    setup();

/// @desc Builds counts, advisor text, header strings, wrappers and the initial fleet list surface.
/// @returns {Undefined}
static setup = function() {
    if (menu_adept == 1) {
        advisor_index = 1;
        bridge_title_y = 40;
    } else if (struct_exists(obj_ini.custom_advisors, "admiral")) {
        advisor_index = obj_ini.custom_advisors.admiral;
    }

    var _bridge_title_text = "Flagship Bridge";
    var _bridge_subtitle_text = (menu_adept == 1) ? $"Adept {obj_controller.adept_name}" : $"Master of the Fleet {obj_ini.lord_admiral_name}";
    var _previous_font = draw_get_font();
    draw_set_font(cjk_font(fnt_40k_30b));
    var _title_width = string_width(_bridge_title_text);
    var _subtitle_width = string_width(_bridge_subtitle_text);
    draw_set_font(_previous_font);

    bridge_title = new ReactiveString(_bridge_title_text, 0, 0, {
        font: fnt_40k_30b,
        colour: c_gray,
        halign: fa_left,
        max_width: _title_width,
        scale_text: true,
        with_outline: false,
    });
    bridge_subtitle = new ReactiveString(_bridge_subtitle_text, 0, 0, {
        font: fnt_40k_30b,
        colour: c_gray,
        halign: fa_left,
        max_width: _subtitle_width * 0.6,
        scale_text: true,
        with_outline: false,
    });

    for (var i = 0; i < array_length(obj_ini.ship_data); i++) {
        var _ship = fetch_ship(i);
        _ship.update_ship_combat_data();
        switch (_ship.size) {
            case 3:
                capitals++;
                break;
            case 2:
                frigates++;
                break;
            case 1:
                escorts++;
                break;
        }
    }

    var _most_damage = 100;
    for (var i = 0; i < array_length(obj_ini.ship_data); i++) {
        var _ship = fetch_ship(i);
        var _percent = _ship.ship_hp_percentage();
        if (_percent < 100 && !ships_with_damage) {
            ships_with_damage = true;
        }
        if (_percent < 25) {
            heavy_damaged_ships++;
        }
        if (_percent < _most_damage) {
            most_damaged_ship = i;
            _most_damage = _percent;
        }
    }

    obj_controller.ship_max = array_length(obj_ini.ship_data);
    obj_controller.ship_current = clamp(obj_controller.ship_current, 0, max(0, obj_controller.ship_max - 34));
    obj_controller.ship_see = 34;
    obj_controller.man_max = obj_controller.ship_max;
    obj_controller.man_current = 0;

    var _text = "Greetings, Chapter Master.\n\nYou requested a report?  Our fleet contains ";
    _text += $"{capitals} Capital Ships, {frigates} Frigates, and {escorts} Escorts";
    if (ships_with_damage == 0) {
        _text += ", none of which are damaged.";
    }
    if (_most_damage < 100) {
        _text += $".  Our most damaged vessel is the {fetch_ship(most_damaged_ship).name} - it has {round(_most_damage)}% Hull Integrity.";
    }
    if (heavy_damaged_ships == 2) {
        _text += "  Two of our ships are highly damaged.  You may wish to purchase a Repair License from the Sector Governor.";
    }
    if (heavy_damaged_ships > 2) {
        _text += "  Several of our ships are highly damaged.  It is advisable that you purchase a Repair License from the Sector Governor.";
    }
    _text += "\n\nHere are the current positions of our ships and their contents:";
    if (menu_adept == 1) {
        _text = string_replace(_text, "Our", "Your");
        _text = string_replace(_text, " our", " your");
        _text = string_replace(_text, "We", "You");
    }
    advisor_text = _text;

    ship_wrappers = array_create(array_length(obj_ini.ship_data), false);
    for (var i = 0; i < array_length(ship_wrappers); i++) {
        ship_wrappers[i] = new ShipManageWrapper(self, i);
    }

    tech_fulfilment_view = new SpriteButton({
        sprite: spr_view_small,
        scale_x: 1,
        scale_y: 1,
        tooltip_text: "Click to view marines currently contributing to fulfilling technical requirements",
    });
    tech_fulfilment_view.bind_method = method(self, view_tech_suppliers);

    list_slate.inside_method = method(self, draw_fleet_list);
    ship_slate.inside_method = method(self, draw_ship_slate);
    weapon_select_slate.inside_method = method(self, draw_weapon_select);
    weapon_slate.inside_method = method(self, draw_weapon_details);

    fleet_list_surface = surface_create(685, 752);
    refresh_fleet_surface();
};

static destroy = function() {
    if (surface_exists(fleet_list_surface)) {
        surface_free(fleet_list_surface);
    }
};

/// @desc Replaces the current ship shown in the ship slate.
/// @param {Real} _ship_id
static change_current_ship = function(_ship_id) {
    if (view_ship == _ship_id) {
        return;
    }
    view_ship = _ship_id;
    view_ship_struct = fetch_ship(_ship_id);
    view_ship_occupants = scr_ship_occupants(_ship_id);
};

static view_tech_suppliers = function() {
    var _ship = view_ship_struct;
    if (!is_struct(_ship)) {
        return;
    }
    var _select_data = {
        purpose: $"{_ship.name} technical suppliers",
        purpose_code: "ship_tech_suppliers",
        number: 0,
        ship: view_ship,
    };
    group_selection(_ship.tech_suppliers, _select_data);
};

static setup_weapon_selection_equip = function() {
    weapon_options = obj_ini.ship_weapon_inventory.weapons_for_slot(wep_change_slot.slot_size);
};

/// @desc Redraws the cached fleet list surface and prepares visible row wrappers.
static refresh_fleet_surface = function() {
    if (!surface_exists(fleet_list_surface)) {
        fleet_list_surface = surface_create(685, 752);
    }

    surface_set_target(fleet_list_surface);
    draw_clear_alpha(c_black, 0);
    draw_set_font(fnt_40k_14b);
    draw_set_color(c_white);

    var _column_order = ["name", "class", "location", "hp", "carrying"];
    for (var i = 0; i < array_length(_column_order); i++) {
        var _header_column = columns[$ _column_order[i]];
        var _header_y = _header_column.y1 - 2;
        var _header_x = _header_column.x1;
        switch (_header_column.h_align) {
            case fa_right:
                _header_x = _header_column.x2;
                break;
            case fa_center:
                _header_x = (_header_column.x1 + _header_column.x2) / 2;
                break;
            case fa_left:
            default:
                _header_x = _header_column.x1;
                break;
        }
        draw_set_halign(_header_column.h_align);
        draw_text(_header_x, _header_y, _header_column.text);
    }
    draw_set_halign(fa_left);

    visible_wrappers = [];
    var _first_row_y = columns.name.y1 + row_height;
    for (var i = obj_controller.ship_current; i < obj_controller.ship_current + 34; i++) {
        if (i >= array_length(ship_wrappers)) {
            continue;
        }

        var _wrapper = ship_wrappers[i];
        if (!is_struct(_wrapper)) {
            continue;
        }
        _wrapper.refresh();
        if (_wrapper.ship.name == "") {
            continue;
        }

        var _row_y = _first_row_y + ((i - obj_controller.ship_current) * (row_height + row_gap));
        _wrapper.position_row(_row_y);
        _wrapper.draw_row(_row_y);
        array_push(visible_wrappers, _wrapper);
    }

    surface_reset_target();
    last_ship_current = obj_controller.ship_current;
};

/// @desc Draws the cached fleet rows plus their live view buttons and hit boxes.
static draw_fleet_list = function() {
    draw_surface(fleet_list_surface, list_slate.XX, list_slate.YY);
    for (var i = 0; i < array_length(visible_wrappers); i++) {
        var _wrapper = visible_wrappers[i];
        _wrapper.goto_button.relative_x = list_slate.XX;
        _wrapper.goto_button.relative_y = list_slate.YY;
        _wrapper.goto_button.draw();
        _wrapper.check_hover(list_slate.XX, list_slate.YY);
    }
};

/// @desc Draws the selected ship management slate.
static draw_ship_slate = function() {
    var _xx = ship_slate.XX;
    var _center_x = (ship_slate.width / 2) + _xx;
    var _yy = ship_slate.YY;
    if (view_ship > -1 && is_struct(view_ship_struct)) {
        var _ship = view_ship_struct;
        draw_set_font(fnt_40k_30b);
        draw_set_halign(fa_center);
        draw_text_transformed(_xx + 280, _yy + 60, _ship.name, 0.75, 0.75, 0);
        draw_text_transformed(_xx + 280, _yy + 90, _ship.class, 0.5, 0.5, 0);
        if (is_struct(_ship.captain_data)) {
            draw_text_transformed(_xx + 280, _yy + 120, $"Current Captain: {_ship.captain_data.name_role()}", 0.5, 0.5, 0);
        } else {
            var _new_cap = draw_unit_buttons([_xx + 240, _yy + 120], "Choose Captain", [1, 1], 38144, fa_center, fnt_40k_14b);
            if (point_and_click(_new_cap)) {
                var _candidates = collect_role_group("all", ["", 0, view_ship]);
                var _select_data = {
                    purpose: "Ship Management",
                    purpose_code: "ship_captain",
                    number: 1,
                    system: 0,
                    feature: "none",
                    planet: 0,
                    ship: view_ship,
                    selections: [],
                };
                group_selection(_candidates, _select_data);
            }
        }

        draw_set_color(c_gray);
        draw_rectangle(_xx + 146, _yy + 492, _xx + 411, _yy + 634, 1);
        var ships = ["Battle Barge", "Strike Cruiser", "Gladius", "Hunter"];
        var ship_im = 0;
        for (var i = 0; i < array_length(ships); i++) {
            if (_ship.class == ships[i]) {
                ship_im = i;
                break;
            }
        }
        draw_set_color(c_white);
        draw_sprite(spr_ship_back_white, ship_im, _center_x - (sprite_get_width(spr_ship_back_white) / 2), _yy + 492);

        draw_set_color(c_gray);
        draw_set_font(fnt_40k_14);
        draw_set_halign(fa_left);

        if (_ship.tech_fulfilment < _ship.minimum_tech_requirements) {
            draw_set_color(CM_RED_COLOR);
        }
        draw_text_ext(_xx + 200, _yy + 450, $"Tech Fulfillment\n{_ship.tech_fulfilment}/{_ship.minimum_tech_requirements}", -1, 130);
        if (scr_hit(_xx + 200, _yy + 440, _xx + 330, _yy + 490)) {
            tooltip_draw("Ships without a minimum amount of technical capabilities onboard suffer greatly in combat situations and are prone to malfunctions, weapons jams, slower reload times and a range of other issues. Make sure ships have a contingent of techmarines or marines with high enough technical knowledge to fulfil a ship's needs and calm their machine spirits");
        }
        tech_fulfilment_view.x1 = _xx + 335;
        tech_fulfilment_view.y1 = _yy + 465;
        tech_fulfilment_view.update();
        tech_fulfilment_view.draw();

        draw_set_color(c_gray);
        draw_text_ext(_xx + 42, _yy + 450, $"Health: {round(_ship.ship_hp_percentage())}%", -1, 130);
        draw_text_ext(_xx + 42, _yy + 500, $"Shields: {_ship.shields}", -1, 130);
        draw_text_ext(_xx + 42, _yy + 550, $"Armour: {_ship.front_armour},{_ship.side_armour}, {_ship.rear_armour}", -1, 130);
        draw_text_ext(_xx + 42, _yy + 600, $"Turrets: {array_length(_ship.turrets)}", -1, 130);

        draw_text_ext(_xx + 426, _yy + 450, $"Max Speed: {convert_to_kilometers(_ship.max_speed)}km/s", -1, 130);
        draw_text_ext(_xx + 426, _yy + 500, $"Acceleration: {_ship.acceleration * 60}km/s/s", -1, 130);
        draw_text_ext(_xx + 426, _yy + 550, $"Turn Speed: {_ship.turning_speed * 60}degrees/s", -1, 130);

        draw_set_font(fnt_40k_12);
        draw_set_font(fnt_40k_14);

        var _wrapper = ship_wrappers[view_ship];
        if (is_struct(_wrapper)) {
            _wrapper.draw_ui_manage(_xx, _yy);
        }
    }
};

/// @desc Draws the weapon selection slate.
static draw_weapon_select = function() {
    var _xx = weapon_select_slate.XX;
    var _yy = weapon_select_slate.YY;
    var _slot = wep_change_slot;
    draw_set_font(fnt_40k_30b);
    draw_set_halign(fa_center);
    draw_text_transformed(_xx + 342, _yy + 25, "Select Weapon", 0.7, 0.7, 0);
    draw_set_font(fnt_40k_14);
    draw_set_halign(fa_left);
    draw_text(_xx + 20, _yy + 60, $"Emplacement: {_slot.facing}, size {_slot.slot_size}");

    if (array_length(weapon_options) == 0) {
        draw_text(_xx + 20, _yy + 95, "No spare weapons of a suitable size are in storage.");
    }
    for (var i = 0; i < array_length(weapon_options); i++) {
        var _option_y = _yy + 95 + (i * 34);
        var _option_label = $"{weapon_options[i]} ({obj_ini.ship_weapon_inventory.get(weapon_options[i])})";
        var _option_rect = draw_unit_buttons([_xx + 20, _option_y, _xx + 300, _option_y + 28], _option_label, [1, 1], c_gray, fa_left);
        if (point_and_click(_option_rect) && view_ship > -1) {
            var _ship = fetch_ship(view_ship);
            if (_ship.equip_weapon(_slot, weapon_options[i])) {
                weapon_equip = false;
                weapon_options = [];
                weapon_slate.weapon = _slot.weapon;
            }
        }
    }

    var _cancel_rect = draw_unit_buttons([_xx + 320, _yy + 95, _xx + 440, _yy + 123], "Cancel", [1, 1], c_red);
    if (point_and_click(_cancel_rect)) {
        weapon_equip = false;
    }
};

/// @desc Draws the weapon detail slate.
static draw_weapon_details = function() {
    var _weapon = weapon_slate.weapon;
    var _xx = weapon_slate.XX;
    var _yy = weapon_slate.YY;
    draw_set_halign(fa_center);
    draw_set_font(fnt_40k_30b);
    draw_text(_xx + 280 - (string_width(_weapon.name) / 2), _yy + 30, _weapon.name);
    draw_set_font(fnt_40k_14b);
    draw_set_halign(fa_left);
    draw_text(_xx + 50, _yy + 60, $"Range: {convert_to_kilometers(_weapon.range)}km");
    draw_text(_xx + 50, _yy + 90, $"Min range: {convert_to_kilometers(_weapon.minrange)}km");
    draw_text(_xx + 50, _yy + 120, $"Rate of fire: {1 / max(0.001, fps_to_secs(_weapon.cooldown))}/s");
    draw_text(_xx + 50, _yy + 150, $"Damage: {_weapon.dam}");
    draw_text(_xx + 50, _yy + 180, $"Firing Arc: {_weapon.firing_arc * 2} degrees");
    draw_text(_xx + 50, _yy + 210, $"Bullet Speed: {convert_to_kilometers(_weapon.bullet_speed)}km/s");
    draw_text(_xx + 50, _yy + 240, $"Base Accuracy: {_weapon.accuracy}%");
    draw_text(_xx + 50, _yy + 270, $"Size: {_weapon.size}");
    draw_text(_xx + 50, _yy + 300, $"Bombard value: {_weapon.bombard_value}");
};

/// @desc Draws the complete fleet manager screen.
static draw_fleet_advisor = function() {
    var xx = camera_get_view_x(view_camera[0]);
    var yy = camera_get_view_y(view_camera[0]);
    draw_sprite(spr_rock_bg, 0, xx, yy);

    scr_image("advisor/splash", advisor_index, xx + 16, yy + 43, 310, 828);

    bridge_title.x1 = xx + 352;
    bridge_title.y1 = yy + bridge_title_y;
    bridge_title.update();
    bridge_title.draw();
    bridge_subtitle.x1 = xx + 352;
    bridge_subtitle.y1 = yy + 100;
    bridge_subtitle.update();
    bridge_subtitle.draw();

    draw_set_halign(fa_left);
    draw_set_color(c_gray);
    draw_set_font(fnt_40k_14);
    draw_text_ext(xx + 352, yy + 130, advisor_text, -1, 536);

    draw_set_font(fnt_40k_30b);
    draw_set_halign(fa_center);
    draw_text_transformed(xx + 1262, yy + 40, "Fleet", 0.6, 0.6, 0);

    draw_set_font(fnt_40k_14);
    draw_set_halign(fa_left);

    if (!weapon_equip) {
        if (last_ship_current != obj_controller.ship_current) {
            refresh_fleet_surface();
        }
        list_slate.draw_with_dimensions(xx + 900, yy + 66, 685, 752);
    } else {
        weapon_select_slate.draw_with_dimensions(xx + 900, yy + 66, 685, 752);
    }

    ship_slate.draw_with_dimensions(xx + 342, yy + 66, 561, 752);

    if (weapon_slate.weapon != false) {
        weapon_slate.draw_with_dimensions(xx, yy + 66, 340, 400);
    }

    scr_scrollbar(1550, 100, 1577, 818, 34, obj_controller.ship_max, obj_controller.ship_current);
};

}
