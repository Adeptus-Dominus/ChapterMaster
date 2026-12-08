/// @description Returns the active game controller either obj_controller or obj_creation
/// @returns {Id.Object}
function active_game_controller() {
    return instance_exists(obj_creation) ? obj_creation : obj_controller;
}

/// @description Returns the active game ini obj either obj_ini or obj_creation
/// @returns {Id.Instance}
function active_game_ini() {
    return instance_exists(obj_creation) ? obj_creation : obj_ini;
}

/// @description Cleans up the current game menu area to allow changing menus
/// @returns {Any}
function scr_menu_clear_up(specific_area_function) {
    var spec_func = specific_area_function;
    with (obj_controller) {
        var menu_action_allowed = !instance_exists(obj_saveload) && !instance_exists(obj_drop_select) && !instance_exists(obj_popup_dialogue) && !instance_exists(obj_ncombat);

        if (menu_action_allowed) {
            if (combat != 0 || instance_exists(obj_bomb_select) || scrollbar_engaged != 0 || instance_exists(obj_ingame_menu)) {
                exit;
            }

            if (instance_exists(obj_turn_end) && !obj_controller.complex_event && (!instance_exists(obj_temp_meeting)) && array_length(obj_turn_end.audience_stack) == 0) {
                if ((obj_turn_end.popups_end == 1) && (audience == 0) && (cooldown <= 0)) {
                    with (obj_turn_end) {
                        instance_destroy();
                    }
                }
            }
            if ((zoomed == 0) && (cooldown <= 0) && (menu >= eMENU.WELCOME_SCREEN1) && (menu <= eMENU.WELCOME_SCREEN4)) {
                if (mouse_y >= camera_get_view_y(view_camera[0]) + 27) {
                    cooldown = 8000;
                    if ((menu >= eMENU.WELCOME_SCREEN1) && (temp[65 + (menu - 2)] == "")) {
                        menu = eMENU.DEFAULT;
                        exit;
                    }
                    if ((menu < eMENU.WELCOME_SCREEN4) && (menu != eMENU.DEFAULT)) {
                        menu += 1;
                    }
                }
            }

            if (menu == eMENU.DEFAULT) {
                hide_banner = 0;
            }

            if (instance_exists(obj_temp_build)) {
                if (obj_temp_build.isnew) {
                    exit;
                }
            }
            return spec_func();
        }
    }
}

/// @description handles in game area and menu changes
/// @returns {bool}
function scr_change_menu(wanted_menu, specific_area_function = undefined) {
    if (instance_exists(obj_ncombat)) {
        instance_activate_all();
    }
    var continue_sequence = false;
    if (obj_controller.menu_lock) {
        return false;
    }
    if (wanted_menu == obj_controller.menu) {
        main_map_defaults();
        return true;
    }
    with (obj_controller) {
        main_map_defaults();
        continue_sequence = scr_menu_clear_up(function() {
            return true;
        });
        if (continue_sequence) {
            with (obj_fleet_select) {
                instance_destroy();
            }
            if (close_popups) {
                with (obj_popup) {
                    instance_destroy();
                }
            }
            close_popups = true;
            if (is_callable(specific_area_function)) {
                specific_area_function();
            }
        }
    }
}

/// @desc Returns the controller to the main map state.
/// @returns {Undefined}
function main_map_defaults() {
    with (obj_controller) {
        menu = eMENU.DEFAULT;
        menu_lock = false;
        hide_banner = 0;
        location_viewer.update_garrison_log();
        managing = 0;
        menu_adept = 0;
        view_squad = false;
        unit_profile = false;
        force_goodbye = 0;
        hide_banner = 0;
        diplomacy = 0;
        audience = 0;
        clear_diplo_choices();
        zoomed = 0;
        camera_moved_this_turn = true;
    }
}

function scr_in_game_help() {
    scr_change_menu(eMENU.GAME_HELP, function() {
        with (obj_controller) {
            if ((zoomed == 0) && (!instance_exists(obj_ingame_menu)) && (!instance_exists(obj_popup))) {
                set_zoom_to_default();
                if (menu != eMENU.GAME_HELP) {
                    menu = eMENU.GAME_HELP;
                    cooldown = 8000;
                    click = 1;
                    hide_banner = 0;
                    instance_activate_object(obj_event_log);
                    obj_event_log.top = 1;
                    obj_event_log.help = 1;
                }
            }
        }
    });
}

function scr_in_game_menu() {
    scr_change_menu(-1, function() {
        if ((!instance_exists(obj_ingame_menu)) && (!instance_exists(obj_popup)) && (!obj_controller.zoomed)) {
            // Main MENU
            set_zoom_to_default();
            instance_create(0, 0, obj_ingame_menu);
        }
    });
}

function basic_manage_settings() {
    with (obj_controller) {
        menu = eMENU.MANAGE;
        popup = 0;
        selected = 0;
        diplomacy = 0;
        allow_shortcuts = true;

        init_manage_buttons();
    }
}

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

    var _row_2 = management_objects.main_manage_buttons_row_2;
    _row_2.add(new UnitButtonObject({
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

function scr_toggle_manage() {
    scr_change_menu(eMENU.MANAGE, function() {
        with (obj_controller) {
            if (menu != eMENU.MANAGE) {
                set_zoom_to_default();
                hide_banner = 1;
                basic_manage_settings();
                scr_management(1);
            }
        }
    });
}

function scr_toggle_setting() {
    scr_change_menu(eMENU.SETTINGS, function() {
        with (obj_controller) {
            if (menu != eMENU.SETTINGS) {
                set_zoom_to_default();
                menu = eMENU.SETTINGS;
                popup = 0;
                selected = 0;
                hide_banner = 1;
                try {
                    setup_ui_chapter_settings();
                } catch (_exception) {
                    ERROR_HANDLER.handle_exception(_exception);
                    scr_toggle_setting();
                }
            } else if (settings) {
                menu = eMENU.SETTINGS;
                setup_ui_chapter_settings();
                cooldown = 8000;
                click = 1;
                settings = 0;
            }
        }
    });
}

function scr_toggle_apothecarion() {
    scr_change_menu(eMENU.APOTHECARION, function() {
        with (obj_controller) {
            set_zoom_to_default();
            menu_adept = 0;
            hide_banner = 1;
            menu_adept = is_undefined(get_department_head(eCHAPTER_DEPARTMENTS.APOTH));
            if (menu != eMENU.APOTHECARION) {
                menu = eMENU.APOTHECARION;

                temp[36] = scr_role_count(obj_ini.player_role_data[eROLE.APOTHECARY].role, "");
            }
        }
    });
}

function scr_toggle_reclu() {
    scr_change_menu(eMENU.RECLUSIAM, function() {
        with (obj_controller) {
            set_zoom_to_default();
            menu_adept = 0;
            hide_banner = 1;
            menu_adept = is_undefined(get_department_head(eCHAPTER_DEPARTMENTS.CHAP));
            if (menu != eMENU.RECLUSIAM) {
                var _active_roles = active_roles();
                menu = eMENU.RECLUSIAM;
                reclusiam_vars = {
                    chapter_chaplains: collect_role_group([SPECIALISTS_CHAPLAINS, true, true], "", false, {}, true),
                    spiritual_healers: scr_has_adv("Spiritual Healers"),
                    tech_chaplains: scr_has_adv("Tech-Cult Religion"),
                };

                if (reclusiam_vars.spiritual_healers) {
                    reclusiam_vars.chaplain_role = _active_roles[eROLE.APOTHECARY];
                } else if (reclusiam_vars.tech_chaplains) {
                    reclusiam_vars.chaplain_role = _active_roles[eROLE.TECHMARINE];
                } else {
                    reclusiam_vars.chaplain_role = _active_roles[eROLE.CHAPLAIN];
                }
                penitorium = 0;
                jailed_marines = [];

                // Get list of jailed marines
                var p = 0;
                for (var c = 0; c < 11; c++) {
                    for (var e = 0; e < array_length(obj_ini.TTRPG[c]); e++) {
                        var _unit = fetch_unit([c, e]);
                        if (_unit.god_status == 10) {
                            array_push(jailed_marines, _unit);
                        }
                    }
                }
            }
        }
    });
}

function scr_toggle_lib() {
    scr_change_menu(eMENU.LIBRARIUM, function() {
        with (obj_controller) {
            set_zoom_to_default();
            var xx = camera_get_view_x(view_camera[0]);
            var yy = camera_get_view_y(view_camera[0]);
            menu_adept = 0;
            hide_banner = 1;
            var _roles = active_roles();
            menu_adept = is_undefined(get_department_head(eCHAPTER_DEPARTMENTS.LIB));
            if (menu != eMENU.LIBRARIUM) {
                menu = eMENU.LIBRARIUM;
                temp[36] = scr_role_count(_roles[eROLE.LIBRARIAN], "");
                temp[37] = scr_role_count(_roles[eROLE.CODICIERY], "");
                temp[38] = scr_role_count(_roles[eROLE.LEXICANUM], "");
                artifact_equip = new ShutterButton();
                artifact_gift = new ShutterButton();
                artifact_destroy = new ShutterButton();
                artifact_namer = new TextBarArea(xx + 622, yy + 460, 350);
                set_chapter_arti_data();
                artifact_slate = new DataSlate({
                    set_width: true,
                    XX: 392,
                    YY: 500,
                    width: 460,
                    height: 240,
                });
            }
        }
    });
}

function scr_toggle_armamentarium() {
    scr_change_menu(eMENU.ARMAMENTARIUM, function() {
        with (obj_controller) {
            if (menu != eMENU.ARMAMENTARIUM) {
                set_zoom_to_default();
                menu_adept = is_undefined(get_department_head(eCHAPTER_DEPARTMENTS.FORGE));
                menu = eMENU.ARMAMENTARIUM;
                hide_banner = 1;
                armamentarium.refresh_catalog();
            }
        }
    });
}

function scr_toggle_recruiting() {
    scr_change_menu(eMENU.RECRUITING, function() {
        with (obj_controller) {
            if (menu != eMENU.RECRUITING) {
                set_zoom_to_default();
                set_up_recruitment_view();
                hide_banner = 1;
            }
        }
    });
}

function scr_toggle_fleet_area() {
    scr_change_menu(eMENU.FLEET, function() {
        with (obj_controller) {
            set_zoom_to_default();
            menu_adept = 0;
            if (menu != eMENU.FLEET) {
                hide_banner = 1;
                //TODO rewrite all this shit when fleets finally become OOP
                menu = eMENU.FLEET;

                cooldown = 8000;
                click = 1;
                for (var i = 37; i <= 41; i++) {
                    temp[i] = "";
                }

                for (var i = 101; i < 120; i++) {
                    temp[i] = "";
                }

                var _ship_index = 0;
                var _hp_percent = 0;
                var _total_ships = 0;
                var _crippled_ships = 0;
                temp[37] = 0;
                temp[38] = 0;
                temp[39] = 0;
                for (var i = 0; i < array_length(obj_ini.ship); i++) {
                    if (obj_ini.ship[i] != "") {
                        if (obj_ini.ship_size[i] == 3) {
                            temp[37]++;
                        }
                        if (obj_ini.ship_size[i] == 2) {
                            temp[38]++;
                        }
                        if (obj_ini.ship_size[i] == 1) {
                            temp[39]++;
                        }
                    }
                }

                temp[41] = "1";
                for (var i = 0; i < array_length(obj_ini.ship); i++) {
                    if ((_ship_index != 0) && (obj_ini.ship[i] != "")) {
                        if ((obj_ini.ship_hp[i] / obj_ini.ship_maxhp[i]) < _hp_percent) {
                            _ship_index = i;
                            _hp_percent = obj_ini.ship_hp[i] / obj_ini.ship_maxhp[i];
                        }
                    }
                    if ((_ship_index == 0) && (obj_ini.ship[i] != "")) {
                        _ship_index = i;
                        _hp_percent = obj_ini.ship_hp[i] / obj_ini.ship_maxhp[i];
                    }
                    if (obj_ini.ship[i] != "") {
                        _total_ships = i;
                    }
                    if ((obj_ini.ship[i] != "") && ((obj_ini.ship_hp[i] / obj_ini.ship_maxhp[i]) < 0.25)) {
                        _crippled_ships += 1;
                    }
                }
                if (_ship_index != 0) {
                    temp[40] = string(obj_ini.ship_class[_ship_index]) + " '" + string(obj_ini.ship[_ship_index]) + "'";
                    temp[41] = string(_hp_percent);
                    temp[42] = string(_crippled_ships);
                }
                man_max = _total_ships;
                man_current = 0;
            }
        }
    });
}

function scr_toggle_diplomacy() {
    scr_change_menu(eMENU.DIPLOMACY, function() {
        with (obj_controller) {
            if (menu != eMENU.DIPLOMACY) {
                set_zoom_to_default();
                set_up_diplomacy_buttons();
                menu = eMENU.DIPLOMACY;
                audience = 0;
                diplomacy = 0;
                hide_banner = 1;
                character_diplomacy = false;
                LOGGER.debug("set_diplo");
            }
        }
    });
}

function scr_toggle_event_log() {
    scr_change_menu(eMENU.EVENT_LOG, function() {
        with (obj_controller) {
            if (menu != eMENU.EVENT_LOG) {
                set_zoom_to_default();
                menu = eMENU.EVENT_LOG;

                hide_banner = 1;
                instance_activate_object(obj_event_log);
                obj_event_log.top = 1;
            }
        }
    });
}

function scr_end_turn() {
    if (instance_exists(obj_turn_end)) {
        return false;
    }
    scr_change_menu(-1, function() {
        with (obj_controller) {
            if ((menu == eMENU.DEFAULT) && (cooldown <= 0)) {
                if (location_viewer.hide_sequence == 0) {
                    location_viewer.hide_sequence++;
                }
                cooldown = 8;
                menu = eMENU.DEFAULT;

                if (!instance_exists(obj_turn_end)) {
                    obj_controller.menu = eMENU.DEFAULT;
                    obj_controller.zui = 0;
                    obj_controller.invis = false;

                    // Autosave every 10 turns
                    if (global.settings.autosave && obj_controller.turn % 10 == 0) {
                        scr_autosave();
                    }
                    obj_controller.end_turn_insights = {};
                    with (obj_turn_end) {
                        instance_destroy();
                    }
                    with (obj_star_event) {
                        instance_destroy();
                    }
                    global.audio_manager.play_sfx(SFX_END_TURN);

                    turn += 1;

                    if (instance_exists(obj_p_fleet)) {
                        wait_and_execute(1, function() {
                            with (obj_p_fleet) {
                                player_fleet_end_turn();
                            }
                        });
                    }
                    if (instance_exists(obj_en_fleet)) {
                        obj_en_fleet.alarm[1] = 1;
                    }
                    if (instance_exists(obj_crusade)) {
                        obj_crusade.alarm[0] = 2;
                    }

                    player_forge_data.player_forges = 0;
                    player_forge_data.vehicle_hanger = [];
                    income_handler.turn();
                    gene_tithe -= 1;

                    // Do that after the combats and all of that crap
                    with (obj_star) {
                        ai_a = 2;
                        ai_b = 3;
                        ai_c = 4;
                        ai_d = 5;
                        ai_e = 5;
                        if (p_type[1] == "Craftworld") {
                            instance_deactivate_object(id);
                        }
                    }
                    alarm[5] = 6;
                    instance_create(0, 0, obj_turn_end);
                    scr_turn_first();
                }
            }
        }
    });
}
