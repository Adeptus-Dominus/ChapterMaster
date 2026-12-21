/// @self Asset.GMObject.obj_controller
function reset_selection_equipment() {
    for (var f = 0; f < array_length(display_unit); f++) {
        // If come across a man, set vih to 1
        if ((man[f] == "man") && (man_sel[f] == 1)) {
            if (is_struct(display_unit[f])) {
                var _unit = display_unit[f];
                _unit.set_default_equipment();
            }
        }
    }
}

/// @self Asset.GMObject.obj_controller
function toggle_selection_borders() {
    for (var p = 0; p < array_length(display_unit); p++) {
        if ((man_sel[p] == 1) && (man[p] == "man")) {
            if (is_struct(display_unit[p])) {
                var _unit = display_unit[p];
                if ((_unit.ship_location > -1) && _unit.controllable()) {
                    _unit.is_boarder = !_unit.is_boarder;
                }
            }
        }
    }
}

/// @self Asset.GMObject.obj_controller
function add_bionics_selection() {
    if (scr_item_count("Bionics") <= 0) {
        return;
    }

    for (var i = 0, _len = array_length(display_unit); i < _len; i++) {
        /// @type {Struct.TTRPG_stats}
        var _unit = display_unit[i];

        if (man_sel[i] == 0 || !is_struct(_unit)) {
            continue;
        }

        if (!_unit.controllable()) {
            continue;
        }

        if (_unit.is_dreadnought()) {
            continue;
        }

        _unit.add_bionics();
        ma_health[i] = _unit.hp();
        ma_health_string[i] = $"{round((_unit.hp() / _unit.max_health()) * 100)}% HP";
    }
}

/// @self Asset.GMObject.obj_controller
function jail_selection() {
    for (var f = 0; f < array_length(display_unit); f++) {
        if (man[f] != "man" || !man_sel[f]) {
            continue;
        }
        _unit = display_unit[f];
        if (_unit.controllable()) {
            if (is_struct(display_unit[f]) && !_unit.in_jail()) {
                display_unit[f].god_status += 10;
                ma_god[f] += 10;
                man_sel[f] = 0;
            }
        }
    }
    management_objects.refresh_manage = true;
    sel_loading = -1;
    unload = 0;
    alarm[6] = 7;
}

/// @self Asset.GMObject.obj_controller
function exit_adhoc_manage() {
    scr_toggle_manage();
    if (struct_exists(selection_data, "system") && instance_exists(selection_data.system)) {
        selection_data.system.alarm[3] = 2;
    }
}

/// @self Asset.GMObject.obj_controller
function update_adhoc_manage() {
    location_viewer.update_garrison_log();
    var _selection = [];
    var _sys_name = "";
    var _ships = -1;
    var _planets = 0;
    if (struct_exists(selection_data, "system") && instance_exists(selection_data.system)) {
        var _sys = selection_data.system;
        if (_sys.object_index == obj_star && struct_exists(location_viewer.garrison_log, _sys.name)) {
            _sys_name = selection_data.system.name;
        }
    }

    if (struct_exists(selection_data, "ships")) {
        _ships = selection_data.ships;
    }

    if (struct_exists(selection_data, "planets")) {
        _planets = selection_data.planets;
    }

    _selection = collect_role_group("all", [_sys_name, _planets, _ships]);

    if (array_length(_selection)) {
        group_selection(_selection, selection_data);
    } else {
        exit_adhoc_manage();
    }
}

function update_general_manage_view() {
    with (obj_controller) {
        if (managing > 0) {
            if ((managing <= 10) && (managing != 0)) {
                scr_company_view(managing);
            }
            if ((managing > 10) || (managing == 0)) {
                scr_special_view(managing);
            }
            new_company_struct();
            cooldown = 10;
            sel_loading = -1;
            unload = 0;
            alarm[6] = 30;
        } else if (managing == -1) {
            update_adhoc_manage();
        }
    }
}


/// @self Asset.GMObject.obj_controller
function load_selection() {
    if (man_size > 0 && !location_out_of_player_control(selecting_location)) {
        scr_company_load(selecting_location);
        menu = eMENU.GAME_HELP;
        top = 1;
    }
}

/// @self Asset.GMObject.obj_controller
function unload_selection() {
    if (man_size <= 0 || obj_controller.selecting_ship < 0){
        exit;
    }
    if (instance_exists(obj_star_select) || location_out_of_player_control(selecting_location)){
        exit;
    }
    if (selecting_location == "Warp"){
        exit;
    }

    cooldown = 8000;
    var _unload_star = find_star_by_name(selecting_location);
    if (_unload_star == noone || _unload_star.space_hulk) {
        exit;
    }
    for (var t = 0; t < array_length(display_unit); t++) {
        if (man_sel[t] == 1) {
            var _unit = display_unit[t];
            if (is_array(_unit)) {
                set_vehicle_last_ship(_unit);
            } else {
                _unit.set_last_ship();
            }
        }
    }
    var _select_instance = instance_create(_unload_star.x, _unload_star.y, obj_star_select);
    _select_instance.loading = 1;
    // selecting location is the ship right now; get it's orbit location
    _select_instance.loading_name = selecting_location;
    _select_instance.depth = self.depth - 50;
    // sel_uid=obj_ini.ship_uid[selecting_ship];
    scr_company_load(obj_ini.ship_location[selecting_ship]);

}

/// @self Asset.GMObject.obj_controller
function add_tag_to_selection(new_tag) {
    for (var f = 0; f < array_length(display_unit); f++) {
        // If come across a man, set vih to 1
        if ((man[f] != "man") || !man_sel[f]) {
            continue;
        }
        if (is_struct(display_unit[f])) {
            var _unit = display_unit[f];
            _unit[$ new_tag] = !_unit[$ new_tag];
        }
    }
}

function init_manage_buttons() {
    management_objects = {
        refresh_manage : false,
        squad_toggle: new UnitButtonObject({
            style: "pixel",
            label: "Squad View",
            tooltip: "Click here or press S to toggle Squad View.",
        }),
        profile_toggle: new UnitButtonObject({
            style: "pixel",
            label: "Show Profile",
            tooltip: "Click here or press P to show unit profile.",
        }),
        bio_toggle: new UnitButtonObject({
            style: "pixel",
            label: "Show Bio",
            tooltip: "Click here or press B to Toggle Unit Biography.",
        }),
        capture_image: new UnitButtonObject({
            style: "pixel",
            label: "Capture Image",
            tooltip: "Click to create a local png of the given marine in the game folder.",
            bind_scope : obj_controller
        }),
        capture_company: new UnitButtonObject({
            style: "pixel",
            label: "Capture Chapter",
            tooltip: "Click to render the whole chapter to a png in the game folder. The game may pause while it renders.",
        }),
        chapter_organization: new ReactiveString("", 800, 74, {
            font: fnt_40k_30b,
            halign: fa_center,
            colour: c_gray,
        }),
        company_namer: new TextBarArea(800, 98, 600, false),

        main_manage_buttons_row_1: new UIContainer({gap: 4}),
        main_manage_buttons_row_2: new UIContainer({gap: 4}),

        return_to_chapter_splash  : new SpriteButton({
            sprite : spr_arrow,
            scale_x:2.0,
            scale_y:2.0,
            bind_method: function(){
                man_size = 0;
                man_current = 0;
                menu = eMENU.MANAGE;
            },
            bind_scope : obj_controller
        })
    };

    management_objects.capture_image.bind_method = function(){
        // Capture the sprite frame as PNG
        var spr = obj_controller.unit_manage_image.unit_sprite;
        var _unit = obj_controller.unit_focus; //unit struct
        if (sprite_exists(spr)) {
            var w = sprite_get_width(spr);
            var h = sprite_get_height(spr);

            // create surface and draw sprite frame 0
            var surf = surface_create(w, h);
            surface_set_target(surf);
            draw_clear_alpha(c_black, 0);
            draw_sprite(spr, 0, 0, 0);
            surface_reset_target();

            // save to local game folder
            var main_dir = working_directory + "/Screenshots";
            file_ensure_directory(main_dir);
            var base_name = main_dir + $"/marine_capture_{_unit.name()}_id{_unit.marine_number}_co{_unit.company}";
            var extension = ".png";
            var index = 0;
            var path;

            for (var i = 0; i <= 1000; i++) {
                // safety limit
                path = base_name + string(index) + extension;
                if (!file_exists(path)) {
                    break;
                }
                index++;
            }
            surface_save(surf, path);

            // cleanup
            surface_free(surf);

            if (file_exists(path)) {
                LOGGER.debug("Marine image saved to: " + path);
            } else {
                LOGGER.error("Failed to save marine image to: " + path);
            }
        }
    }

    var _row_1 = management_objects.main_manage_buttons_row_1;
    _row_1.add(new UnitButtonObject({
        label: "Re-equip",
        tooltip: "Press Shift E",
        bind_method: set_up_equip_popup,
        bind_scope: obj_controller,
        keystroke: {
            hold: [vk_shift],
            press: [ord("E")],
        },
    }), "re_equip");
    _row_1.add(new UnitButtonObject({
        label: "Promote",
        tooltip: "Press Shift P",
        bind_method: setup_promotion_popup,
        bind_scope: obj_controller,
        keystroke: {
            hold: [vk_shift],
            press: [ord("P")],
        },
    }), "promote");
    _row_1.add(new UnitButtonObject({
        label: "Jail",
        tooltip: "Press Shift J",
        bind_method: jail_selection,
        bind_scope: obj_controller,
        keystroke: {
            hold: [vk_shift],
            press: [ord("J")],
        },
    }), "jail");

    var _bind_add_bionics = function() {
        add_bionics_selection();
        if (is_struct(obj_controller.unit_focus)) {
            reset_manage_unit_constants(obj_controller.unit_focus);
        }
    };
    _row_1.add(new UnitButtonObject({
        label: "Add Bionics",
        tooltip: "Press Shift B",
        bind_method: _bind_add_bionics,
        bind_scope: obj_controller,
        keystroke: {
            hold: [vk_shift],
            press: [ord("B")],
        },
    }), "add_bionics");

    _row_1.add(new UnitButtonObject({
        label: "Set Boarder",
        tooltip: "Press Shift Q",
        bind_method: toggle_selection_borders,
        bind_scope: obj_controller,
        keystroke: {
            hold: [vk_shift],
            press: [ord("Q")],
        },
    }), "set_boarder");

    var _bind_reset = function() {
        reset_selection_equipment();
        if (is_struct(obj_controller.unit_focus)) {
            reset_manage_unit_constants(obj_controller.unit_focus);
        }
    };

    var _row_2 = management_objects.main_manage_buttons_row_2;

    _row_2.add(new UnitButtonObject({
        label: "Reset",
        tooltip: "Press Shift R",
        bind_method: _bind_reset,
        bind_scope: obj_controller,
        keystroke: {
            hold: [vk_shift],
            press: [ord("R")],
        },
    }), "reset");
    _row_2.add(new UnitButtonObject({
        label: "Transfer",
        tooltip: "Press Shift T",
        bind_method: set_up_transfer_popup,
        bind_scope: obj_controller,
        keystroke: {
            hold: [vk_shift],
            press: [ord("T")],
        },
    }), "transfer");
    _row_2.add(new UnitButtonObject({
        label: "Move Ship",
        tooltip: "Press Shift M",
        bind_method: load_selection,
        bind_scope: obj_controller,
        keystroke: {
            hold: [vk_shift],
            press: [ord("M")],
        },
    }), "move_ship");

    var _bind_manage_tags = function() {
        if (!instance_exists(obj_popup)) {
            set_up_tag_manager();
        } else if (obj_popup.type == ePOPUP_TYPE.ADD_TAGS) {
            instance_destroy(obj_popup);
        }
    };
    _row_2.add(new UnitButtonObject({
        label: "Manage Tags",
        tooltip: "Press Shift F",
        bind_method: _bind_manage_tags,
        bind_scope: obj_controller,
        keystroke: {
            hold: [vk_shift],
            press: [ord("F")],
        },
    }), "manage_tags");

    var _bind_load_unload = function() {
        if (obj_controller.selecting_ship == -1) {
            load_selection();
        } else {
            unload_selection();
        }
    };
    var _bind_reload = function() {
        scr_company_load(selecting_location);
        load_marines_into_ship(selecting_location, sh_ide, display_unit, true);
    };

    var _load_reload_stack = new UIContainer({
        flex_direction: "vertical",
        gap: 4,
    });
    _load_reload_stack.add(new UnitButtonObject({
        label: "Load",
        tooltip: "Press Shift L",
        bind_method: _bind_load_unload,
        bind_scope: obj_controller,
        keystroke: {
            hold: [vk_shift],
            press: [ord("L")],
        },

    }), "load_unload");
    _load_reload_stack.add(new UnitButtonObject({
        label: "Reload",
        bind_method: _bind_reload,
        bind_scope: obj_controller,
    }), "reload");
    _row_2.add(_load_reload_stack, "load_reload");
}


