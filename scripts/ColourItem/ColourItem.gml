function fetch_marine_components_to_memory() {
    array_foreach(global.modular_drawing_items, function(_element, _index) {
        try {
            if (_element.position != "weapon" && sprite_exists(_element.sprite)) {
                sprite_prefetch(_element.sprite);
                if (struct_exists(_element, "overides")) {
                    var _override_areas = struct_get_names(_element.overides);
                    for (var i = 0; i < array_length(_override_areas); i++) {
                        var _override_val = _element.overides[$ _override_areas[i]];
                        if (is_struct(_override_val)) {
                            if (struct_exists(_override_val, "sprite") && sprite_exists(_override_val.sprite)) {
                                sprite_prefetch(_override_val.sprite);
                            }
                        } else if (sprite_exists(_override_val)) {
                            sprite_prefetch(_override_val);
                        }
                    }
                }
            }
            if (struct_exists(_element, "shadows")) {
                sprite_prefetch(_element.shadows);
            }
        } catch (_exception) {
            // Sprite prefetch failure logged but non-fatal
            LOGGER.debug($"Sprite prefetch failed for element at index {_index}: {_exception}");
        }
    });
}

function ColourItem(_xx, _yy) constructor {
    fetch_marine_components_to_memory();
    xx = _xx;
    yy = _yy;
    data_slate = new DataSlate();

    static active_role_liveries = function() {
        return active_game_ini().full_liveries;
    };

    static active_company_liveries = function() {
        return active_game_ini().company_liveries;
    };

    static spawn_struct_cols = function() {
        var _names = [
            "main_color",
            "secondary_color",
            "main_trim",
            "right_pauldron",
            "left_pauldron",
            "lens_color",
            "weapon_color",
        ];
        var _structure = {};
        var _obj = active_game_ini();

        for (var i = 0; i < array_length(_names); i++) {
            _structure[$ _names[i]] = variable_instance_exists(_obj, _names[i]) ? variable_instance_get(_obj, _names[i]) : 0;
        }

        return _structure;
    };

    static populate_truncated_liveries_array = function(struct_cols = undefined, col_special = 0) {
        var _struct_cols = is_undefined(struct_cols) ? spawn_struct_cols() : struct_cols;
        var _liveries = active_role_liveries();
        var _start_length = array_length(_liveries);
        if (_start_length < eROLE.MARINEEND) {
            map_colour = variable_clone(_liveries[0]);
            for (var i = array_length(_liveries); i < eROLE.MARINEEND; i++) {
                switch (i) {
                    case eROLE.LIBRARIAN:
                        array_push(_liveries, set_default_librarian(_struct_cols));
                        break;
                    case eROLE.CHAPLAIN:
                        array_push(_liveries, set_default_chaplain(_struct_cols));
                        break;
                    case eROLE.APOTHECARY:
                        array_push(_liveries, set_default_apothecary(_struct_cols));
                        break;
                    case eROLE.TECHMARINE:
                        array_push(_liveries, set_default_techmarines(_struct_cols));
                        break;
                    default:
                        array_push(_liveries, variable_clone(map_colour));
                        break;
                }
            }
            for (var i = 0; i < array_length(base_specs); i++) {
                role_set = base_specs[i];
                colour_specialists();
            }
        }
        for (var i = 0; i < eROLE.MARINEEND; i++) {
            if (!is_struct(_liveries[i])) {
                _liveries[i] = set_default_armour(_struct_cols, col_special);
            }
        }

        active_game_ini().full_liveries = _liveries;
    };

    static colour_specialists = function() {
        var _full_livs = active_role_liveries();
        var _role_change_set = [];
        switch (role_set) {
            case eROLE.LIBRARIAN:
                _role_change_set = lib_roles;
                break;
            case eROLE.CHAPLAIN:
                _role_change_set = chap_roles;
                break;
            case eROLE.APOTHECARY:
                _role_change_set = apoth_roles;
                break;
            case eROLE.TECHMARINE:
                _role_change_set = tech_roles;
                break;
        }

        for (var i = 0; i < array_length(_role_change_set); i++) {
            var _role = _role_change_set[i];
            if (_role == role_set || _full_livs[_role].is_changed) {
                continue;
            }
            _full_livs[_role] = variable_clone(_full_livs[role_set]);
            _full_livs[_role].is_changed = false;
        }
    };

    static base_specs = [
        eROLE.LIBRARIAN,
        eROLE.CHAPLAIN,
        eROLE.APOTHECARY,
        eROLE.TECHMARINE,
    ];

    static swap_role_set = function(type_start, type_end, override_role_val = noone) {
        var _full_livs = active_role_liveries();
        var _comp_livs = active_company_liveries();
        switch (type_start) {
            case 1:
                _full_livs[role_set] = variable_clone(map_colour);
                var _specs = base_specs;
                if (array_contains(_specs, role_set)) {
                    colour_specialists();
                }
                break;
            case 0:
                _full_livs[0] = variable_clone(map_colour);
                break;
            case 2:
                _comp_livs[role_set] = variable_clone(map_colour);
                break;
        }

        switch (type_end) {
            case 1:
                if (instance_exists(obj_creation) && override_role_val == noone) {
                    role_set = obj_creation.roles_radio.selection_val("role_id");
                } else if (override_role_val != noone) {
                    role_set = override_role_val;
                }
                role_set = role_set == noone ? 0 : role_set;
                map_colour = variable_clone(_full_livs[role_set]);
                break;
            case 0:
                role_set = 0;
                map_colour = variable_clone(_full_livs[0]);
                break;
            case 2:
                if (instance_exists(obj_creation)) {
                    role_set = obj_creation.buttons.company_liveries_choice.current_selection;
                }
                if (role_set == -1) {
                    role_set = 1;
                }
                map_colour = variable_clone(_comp_livs[role_set]);
                break;
        }
        shuffle_dummy();
        reset_image();
        destroy();
    };

    static scr_unit_draw_data = function(default_val = 0) {
        map_colour = {
            is_changed: false,
            block_company_colours: false,
            left_leg_lower: default_val,
            left_leg_upper: default_val,
            left_leg_knee: default_val,
            right_leg_lower: default_val,
            right_leg_upper: default_val,
            right_leg_knee: default_val,
            metallic_trim: default_val,
            right_trim: default_val,
            left_trim: default_val,
            left_chest: default_val,
            right_chest: default_val,
            left_thorax: default_val,
            right_thorax: default_val,
            left_pauldron: default_val,
            left_arm: default_val,
            left_hand: default_val,
            right_pauldron: default_val,
            right_arm: default_val,
            right_hand: default_val,
            left_head: default_val,
            right_head: default_val,
            left_muzzle: default_val,
            right_muzzle: default_val,
            eye_lense: default_val,
            right_backpack: default_val,
            left_backpack: default_val,
            weapon_primary: default_val,
            weapon_secondary: default_val,
            company_marks: default_val,
            company_marks_loc: default_val,
        };
        return map_colour;
    };

    role_set = 0;
    static image_location_maps = {
        left_leg_lower: [
            103,
            165,
            148,
            217,
        ],
        left_leg_upper: [
            83,
            107,
            119,
            134,
        ],
        left_leg_knee: [
            105,
            138,
            126,
            159,
        ],
        right_leg_lower: [
            15,
            165,
            57,
            218,
        ],
        right_leg_upper: [
            43,
            107,
            73,
            139,
        ],
        right_leg_knee: [
            35,
            138,
            58,
            160,
        ],
        metallic_trim: [
            70,
            53,
            100,
            70,
        ],
        right_trim: [
            -100,
            31,
            string_width("R Trim"),
            string_height("R Trim"),
        ],
        left_trim: [
            -150,
            31,
            string_width("L Trim"),
            string_height("L Trim"),
        ],
        left_chest: [
            84,
            72,
            108,
            92,
        ],
        right_chest: [
            50,
            73,
            82,
            103,
        ],
        left_thorax: 0,
        right_thorax: 0,
        weapon_primary: 0,
        weapon_secondary: 0,
        left_pauldron: [
            114,
            31,
            150,
            67,
        ],
        right_pauldron: [
            19,
            31,
            43,
            71,
        ],
        left_head: [
            81,
            15,
            94,
            30,
        ],
        right_head: [
            68,
            15,
            81,
            31,
        ],
        left_muzzle: [
            82,
            32,
            90,
            42,
        ],
        right_muzzle: [
            73,
            32,
            82,
            42,
        ],
        eye_lense: [
            40,
            -20,
            string_width("Lense"),
            string_height("Lense"),
        ],
        left_arm: [
            119,
            67,
            146,
            105,
        ],
        left_hand: [
            128,
            109,
            146,
            123,
        ],
        right_arm: [
            19,
            67,
            34,
            106,
        ],
        right_hand: [
            18,
            109,
            33,
            134,
        ],
        right_backpack: [
            32,
            17,
            60,
            38,
        ],
        left_backpack: [
            97,
            17,
            130,
            38,
        ],
        company_marks: [
            30,
            40,
            string_width("Company Marks"),
            string_height("Company Marks"),
        ],
    };

    static name_maps = {
        left_leg_lower: "Left Leg Lower",
        left_leg_upper: "Left Leg Upper",
        left_leg_knee: "Left Leg Knee",
        right_leg_lower: "Right Leg Lower",
        right_leg_upper: "Right Leg Upper",
        right_leg_knee: "Right Leg Knee",
        metallic_trim: "Metallic Trim",
        right_trim: "Right Trim",
        left_trim: "Left Trim",
        left_chest: "Left Chest",
        right_chest: "Right Chest",
        left_thorax: "Left Thorax",
        right_thorax: "Right Thorax",
        weapon_primary: "Weapon Primary",
        weapon_secondary: "Weapon Secondary",
        left_pauldron: "Left Pauldron",
        right_pauldron: "Right Pauldron",
        left_head: "Left Head",
        right_head: "Right Head",
        left_muzzle: "Left Muzzle",
        right_muzzle: "Right Muzzle",
        eye_lense: "Eye Lense",
        left_arm: "Left Arm",
        left_hand: "Left Hand",
        right_arm: "Right Arm",
        right_hand: "Right Hand",
        right_backpack: "Right Backpack",
        left_backpack: "Left Backpack",
        company_marks: "Company Marks",
    };

    var _radio_opts = [];
    var _names = struct_get_names(name_maps);
    for (var i = 0; i < array_length(_names); i++) {
        array_push(_radio_opts, {str1: name_maps[$ _names[i]], font: fnt_40k_14b, area_id: _names[i]});
    }
    colours_radio = new RadioSet(_radio_opts);

    livery_buttons = {
        right_trim: new UnitButtonObject({ label: "R Trim", font: fnt_40k_14b, color: c_gray }),
        eye_lense: new UnitButtonObject({ label: "Lenses", font: fnt_40k_14b, color: c_gray }),
        weapon_primary: new UnitButtonObject({ label: "Weapon\nPrimary", font: fnt_40k_14b, color: c_gray }),
        weapon_secondary: new UnitButtonObject({ label: "Weapon\nSecondary", font: fnt_40k_14b, color: c_gray }),
        left_trim: new UnitButtonObject({ label: "L Trim", font: fnt_40k_14b, color: c_gray }),
        freeze: new UnitButtonObject({
            label: "Freeze",
            font: fnt_40k_14b,
            tooltip: "LIVERY_FREEZE_TOOLTIP",
        }),
        shuffle: new UnitButtonObject({
            label: "Shuffle",
            font: fnt_40k_14b,
            tooltip: "LIVERY_SHUFFLE_TOOLTIP",
        }),
        company_marks: new UnitButtonObject({ label: "Company Marks", font: fnt_40k_14b, color: c_gray }),
    };

    static lower_left = [
        "left_leg_lower",
        "left_leg_upper",
        "left_leg_knee",
    ];

    static lower_right = [
        "right_leg_lower",
        "right_leg_upper",
        "right_leg_knee",
    ];

    static upper_left = [
        "left_chest",
        "left_arm",
        "left_hand",
        "left_backpack",
    ];

    static chest = [
        "left_chest",
        "right_chest",
    ];

    static upper_right = [
        "right_chest",
        "right_arm",
        "right_hand",
        "right_backpack",
    ];

    static legs = [
        "left_leg_lower",
        "left_leg_upper",
        "left_leg_knee",
        "right_leg_lower",
        "right_leg_upper",
        "right_leg_knee",
    ];

    static head_set = [
        "left_head",
        "right_head",
        "left_muzzle",
        "right_muzzle",
    ];

    static backpack = [
        "right_backpack",
        "left_backpack",
    ];

    static trim_all = [
        "right_trim",
        "left_trim",
        "metallic_trim",
    ];

    static full_body = array_join(lower_left, lower_right, upper_left, chest, upper_right, head_set);

    static set_pattern = function(col, pattern) {
        for (var i = 0; i < array_length(pattern); i++) {
            map_colour[$ pattern[i]] = col;
        }
    };

    static lib_roles = [
        eROLE.CODICIERY,
        eROLE.LEXICANUM,
        eROLE.LIBRARIAN,
        eROLE.LIBRARIANASPIRANT,
        eROLE.CHIEFLIBRARIAN,
    ];

    static chap_roles = [
        eROLE.CHAPLAIN,
        eROLE.MASTERCHAPLAIN,
        eROLE.CHAPLAINASPIRANT,
    ];

    static apoth_roles = [
        eROLE.MASTERAPOTHECARY,
        eROLE.APOTHECARY,
        eROLE.APOTHECARYASPIRANT,
    ];

    static tech_roles = [
        eROLE.FORGEMASTER,
        eROLE.TECHMARINE,
        eROLE.TECHMARINEASPIRANT,
    ];

    static setup_full_liveries_array = function(main_colours, armour_style) {
        scr_unit_draw_data();
        set_default_armour(main_colours, armour_style);
        var _full_liveries = array_create(eROLE.MARINEEND, variable_clone(map_colour));

        var _role_groups = [
            [
                lib_roles,
                set_default_librarian,
            ],
            [
                chap_roles,
                set_default_chaplain,
            ],
            [
                apoth_roles,
                set_default_apothecary,
            ],
            [
                tech_roles,
                set_default_techmarines,
            ],
        ];

        for (var i = 0; i < array_length(_role_groups); i++) {
            var _roles = _role_groups[i][0];
            var _setter = _role_groups[i][1];
            for (var j = 0; j < array_length(_roles); j++) {
                _full_liveries[_roles[j]] = variable_clone(_setter(main_colours));
            }
        }

        scr_unit_draw_data();
        set_default_armour(main_colours, armour_style);
        if (instance_exists(obj_creation)) {
            obj_creation.full_liveries = _full_liveries;
        } else {
            obj_ini.full_liveries = _full_liveries;
        }
    };

    static set_default_armour = function(struct_cols, armour_style = 0) {
        map_colour.right_pauldron = struct_cols.right_pauldron;
        map_colour.left_pauldron = struct_cols.left_pauldron;

        map_colour.eye_lense = struct_cols.lens_color;

        map_colour.weapon_primary = struct_cols.weapon_color;
        map_colour.weapon_secondary = struct_cols.weapon_color;
        set_pattern(struct_cols.main_trim, trim_all);
        switch (armour_style) {
            case 0: // Full body
                set_pattern(struct_cols.main_color, full_body);
                break;

            case 1: // Breastplate
                set_pattern(struct_cols.secondary_color, chest);
                set_pattern(struct_cols.main_color, head_set);
                set_pattern(struct_cols.main_color, legs);
                break;

            case 2: // Vertical
                set_pattern(struct_cols.secondary_color, upper_left);
                set_pattern(struct_cols.main_color, lower_right);
                set_pattern(struct_cols.main_color, upper_right);
                set_pattern(struct_cols.secondary_color, lower_left);
                set_pattern(struct_cols.main_color, head_set);
                break;

            case 3: // Quadrant
                set_pattern(struct_cols.secondary_color, upper_left);
                set_pattern(struct_cols.secondary_color, lower_right);
                set_pattern(struct_cols.main_color, upper_right);
                set_pattern(struct_cols.main_color, lower_left);
                set_pattern(struct_cols.main_color, head_set);
                break;
        }
        reset_image();
        return variable_clone(map_colour);
    };

    static set_default_techmarines = function(struct_cols) {
        set_pattern(eCOLORS.RED, full_body);
        map_colour.eye_lense = eCOLORS.GREEN;
        map_colour.right_pauldron = eCOLORS.RED;
        map_colour.left_pauldron = struct_cols.left_pauldron;
        map_colour.is_changed = true;
        return variable_clone(map_colour);
    };

    static set_default_apothecary = function(struct_cols) {
        set_pattern(eCOLORS.WHITE, full_body);
        map_colour.eye_lense = eCOLORS.RED;
        map_colour.right_pauldron = eCOLORS.WHITE;
        map_colour.left_pauldron = struct_cols.left_pauldron;
        map_colour.is_changed = true;
        return variable_clone(map_colour);
    };

    static set_default_chaplain = function(struct_cols) {
        set_pattern(eCOLORS.BLACK, full_body);
        map_colour.eye_lense = eCOLORS.RED;
        map_colour.right_pauldron = eCOLORS.BLACK;
        map_colour.left_pauldron = struct_cols.left_pauldron;
        map_colour.is_changed = true;
        return variable_clone(map_colour);
    };

    static set_default_librarian = function(struct_cols) {
        set_pattern(eCOLORS.DARK_ULTRAMARINE, full_body);
        map_colour.eye_lense = eCOLORS.CYAN;
        map_colour.right_pauldron = eCOLORS.DARK_ULTRAMARINE;
        map_colour.left_pauldron = struct_cols.left_pauldron;
        map_colour.is_changed = true;
        return variable_clone(map_colour);
    };

    colour_pick = false;
    dummy_marine = undefined;
    dummy_image = undefined;

    static reset_image = function() {
        if (is_struct(dummy_image)) {
            delete dummy_image;
            dummy_image = undefined;
        }
    };

    freeze_armour = false;

    static shuffle_dummy = function() {
        dummy_marine.update();
    };

    hover_pos = false;
    colour_return = false;

    static draw_base = function() {
        data_slate.inside_method = function() {
            if (hover_pos != false) {
                if (colour_return != false) {
                    if (colour_return[0] != hover_pos) {
                        map_colour[$ colour_return[0]] = colour_return[1];
                        colour_return = [
                            hover_pos,
                            map_colour[$ hover_pos],
                        ];
                        map_colour[$ hover_pos] = 0;
                        reset_image();
                    }
                } else {
                    colour_return = [
                        hover_pos,
                        map_colour[$ hover_pos],
                    ];
                    map_colour[$ hover_pos] = 0;
                    reset_image();
                }
            }
            if (is_struct(colour_pick)) {
                var _action = colour_pick.draw();
                if (_action == "destroy") {
                    colour_pick.destroy();
                    colour_pick = false;
                } else {
                    var _reset = false;
                    if (!is_array(colour_pick.chosen)) {
                        if (colour_pick.chosen != -1 && colour_pick.chosen != map_colour[$ colour_pick.area]) {
                            _reset = true;
                        }
                    } else {
                        if (!is_array(map_colour[$ colour_pick.area])) {
                            _reset = true;
                        } else if (!array_equals(map_colour[$ colour_pick.area], colour_pick.chosen)) {
                            _reset = true;
                            if (colour_pick.chosen[0] == "icon") {
                                if (is_struct(map_colour[$ colour_pick.area][1])) {
                                    var _comp_icon = map_colour[$ colour_pick.area][1].icon;
                                    if (_comp_icon == colour_pick.chosen[1].icon) {
                                        _reset = false;
                                    }
                                }
                            }
                        }
                    }
                    if (_reset) {
                        map_colour[$ colour_pick.area] = colour_pick.chosen;
                        map_colour.is_changed = true;
                        switch (obj_creation.livery_selection_options.current_selection) {
                            case 0:
                                obj_creation.full_liveries[0] = variable_clone(map_colour);
                                break;
                            case 1:
                                obj_creation.full_liveries[role_set] = variable_clone(map_colour);
                                break;
                            case 2:
                                obj_creation.company_liveries[role_set] = variable_clone(map_colour);
                                break;
                        }
                        delete dummy_image;
                        dummy_image = undefined;
                    }
                }
            }
            var _btns = livery_buttons;

            _btns.right_trim.x1 = xx - 90;
            _btns.right_trim.y1 = yy + 31;
            _btns.right_trim.draw(false);
            image_location_maps.right_trim = move_location_relative(
                [_btns.right_trim.x1, _btns.right_trim.y1, _btns.right_trim.x2, _btns.right_trim.y2], -xx, -yy);

            _btns.eye_lense.x1 = xx - 90;
            _btns.eye_lense.y1 = yy + image_location_maps.right_trim[3];
            _btns.eye_lense.draw(false);
            image_location_maps.eye_lense = move_location_relative(
                [_btns.eye_lense.x1, _btns.eye_lense.y1, _btns.eye_lense.x2, _btns.eye_lense.y2], -xx, -yy);

            _btns.weapon_primary.x1 = xx - 90;
            _btns.weapon_primary.y1 = yy + image_location_maps.eye_lense[3];
            _btns.weapon_primary.draw(false);
            image_location_maps.weapon_primary = move_location_relative(
                [_btns.weapon_primary.x1, _btns.weapon_primary.y1, _btns.weapon_primary.x2, _btns.weapon_primary.y2], -xx, -yy);

            _btns.weapon_secondary.x1 = xx - 90;
            _btns.weapon_secondary.y1 = yy + image_location_maps.weapon_primary[3];
            _btns.weapon_secondary.draw(false);
            image_location_maps.weapon_secondary = move_location_relative(
                [_btns.weapon_secondary.x1, _btns.weapon_secondary.y1, _btns.weapon_secondary.x2, _btns.weapon_secondary.y2], -xx, -yy);

            _btns.left_trim.x1 = xx + 150;
            _btns.left_trim.y1 = yy + 31;
            _btns.left_trim.draw(false);
            image_location_maps.left_trim = move_location_relative(
                [_btns.left_trim.x1, _btns.left_trim.y1, _btns.left_trim.x2, _btns.left_trim.y2], -xx, -yy);

            var _freeze = _btns.freeze;
            _freeze.x1 = xx + 150;
            _freeze.y1 = yy + image_location_maps.left_trim[3];
            _freeze.color = freeze_armour ? c_green : c_red;
            if (_freeze.draw(true)) {
                freeze_armour = !freeze_armour;
            }

            var _shuffle = _btns.shuffle;
            _shuffle.x1 = xx + 150;
            _shuffle.y1 = _freeze.y2;
            _shuffle.color = c_green;
            if (_shuffle.draw(true)) {
                freeze_armour = !freeze_armour;
                shuffle_dummy();
                reset_image();
            }

            _btns.company_marks.x1 = xx - 30;
            _btns.company_marks.y1 = yy - 40;
            _btns.company_marks.draw(false);
            image_location_maps.company_marks = move_location_relative(
                [_btns.company_marks.x1, _btns.company_marks.y1, _btns.company_marks.x2, _btns.company_marks.y2], -xx, -yy);
            if (dummy_marine ?? true) {
                dummy_marine = new DummyMarine();
            }
            if (!is_struct(dummy_image)) {
                dummy_image = dummy_marine.draw_unit_image();
            }
            dummy_image.draw(xx, yy - 20);
            hover_pos = false;
            var map_names = struct_get_names(image_location_maps);
            for (var i = 0; i < array_length(map_names); i++) {
                var _body_loc = map_names[i];
                var _body_loc_coords = image_location_maps[$ _body_loc];
                if (!is_array(_body_loc_coords)) {
                    continue;
                }
                var _rel_position = coord_relevative_positions(_body_loc_coords, xx, yy);
                if (scr_hit(_rel_position)) {
                    if (struct_exists(name_maps, _body_loc)) {
                        tooltip_draw(localize(name_maps[$ _body_loc]));
                    } else {
                        tooltip_draw(_body_loc);
                    }
                    hover_pos = _body_loc;
                }
                if (point_and_click(_rel_position)) {
                    new_colour_pick(_body_loc);
                }
            }
            if (colour_return != false) {
                if (hover_pos != colour_return[0]) {
                    map_colour[$ colour_return[0]] = colour_return[1];
                    colour_return = false;
                    reset_image();
                }
            }
        };
        data_slate.draw(0, 5, 0.45, 1);
    };

    static new_colour_pick = function(body_loc, x_pos = 20, y_pos = yy + 350, col_width = 350) {
        if (is_struct(colour_pick)) {
            colour_pick.destroy();
        }
        colour_pick = new ColourPicker(x_pos, y_pos, col_width);
        colour_pick.area = body_loc;
        colour_pick.title = body_loc;
    };

    /// @desc Releases the active colour picker and its surface.
    static destroy = function() {
        if (is_struct(colour_pick)) {
            colour_pick.destroy();
            colour_pick = false;
        }
    };
}
