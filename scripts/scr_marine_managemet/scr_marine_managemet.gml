function init_manage_buttons() {
    management_objects = {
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