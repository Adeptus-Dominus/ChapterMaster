function scr_management(argument0) {
    // argument0        1: overview         10+: that chapter -10
    // Creates the company blocks in the main management screen and assigns text to them

    // Variable creation
    var chapter_name = global.chapter_name;

    if (argument0 == 1) {
        with (obj_managment_panel) {
            instance_destroy();
        }

        var pane;
        var _command_company = collect_company(0);

        var _spirit_healers = scr_has_adv("Spiritual Healers");
        var _tech_chaplains = scr_has_adv("Tech-Cult Religion");
        if (!_spirit_healers && !_tech_chaplains) {
            pane = instance_create(475, 180 - 48, obj_managment_panel);
            pane.company = 0;
            pane.manage = 14;
            pane.header = 2;
            pane.title = localize("RECLUSIUM");

            var _reclusium_units = _command_company.get_from({group: [SPECIALISTS_CHAPLAINS, true, true]}, true, true);

            _reclusium_units = _reclusium_units.index_roles();

            pane.line = array_join(pane.line, _reclusium_units.create_plural_strings_array());
        }

        pane = instance_create(275, 180 - 48, obj_managment_panel);
        pane.company = 0;
        pane.manage = 12;
        pane.header = 2;
        pane.title = localize("APOTHECARIUM");
        if (_spirit_healers) {
            pane.title = localize("APOTHECARIUM") + "/" + localize("RECLUSIUM");
        }

        var _apothecary_units = _command_company.get_from({group: [SPECIALISTS_APOTHECARIES, true, true]}, true, true);

        _apothecary_units = _apothecary_units.index_roles();

        pane.line = array_join(pane.line, _apothecary_units.create_plural_strings_array());

        pane = instance_create(925, 180 - 48, obj_managment_panel);
        pane.company = 0;
        pane.manage = 15;
        pane.header = 2;
        pane.title = localize("ARMOURY");
        if (_tech_chaplains) {
            pane.title = localize("ARMOURY") + "/" + localize("RECLUSIUM");
        }
        var _armoury_units = _command_company.get_from({group: [SPECIALISTS_TECHS, true, true]}, true, true);

        _armoury_units = _armoury_units.index_roles();

        pane.line = array_join(pane.line, _armoury_units.create_plural_strings_array());

        pane = instance_create(925, 180 - 48, obj_managment_panel);
        pane = instance_create(1125, 180 - 48, obj_managment_panel);
        pane.company = 0;
        pane.manage = 13;
        pane.header = 2;
        pane.title = localize("LIBRARIUM");

        var _lib_units = _command_company.get_from({group: [SPECIALISTS_LIBRARIANS, true, true]}, true, true);

        _lib_units = _lib_units.index_roles();

        pane.line = array_join(pane.line, _lib_units.create_plural_strings_array());

        pane = instance_create(700, 180 - 48, obj_managment_panel);
        pane.company = 0;
        pane.manage = 11;
        pane.header = 3;
        pane.title = localize("HEADQUARTERS");

        var _command_units = _command_company.index_roles();

        pane.line = array_join(pane.line, _command_units.create_plural_strings_array());

        // Coordinates declaration and text initiation
        var xx = 25;
        var yy = 352;

        // Creates the first 10 companies using roman numerals
        for (var company = 1; company <= 10; company++) {
            var t = string_upper(scr_convert_company_to_string(company));

            pane = instance_create(xx, yy, obj_managment_panel);
            pane.company = company;
            pane.manage = company;
            pane.header = 1;
            pane.title = t;

            var _company_group = collect_company(company).index_roles();

            pane.line = array_join(pane.line, _company_group.create_plural_strings_array());

            var num = array_create(5, 0);
            var nam = [
                "Land Raider",
                "Predator",
                "Rhino",
                "Land Speeder",
                "Whirlwind",
            ];
            // Vehicles
            for (var i = 0; i < array_length(obj_ini.veh_role[company]); i++) {
                for (var s = 0; s < array_length(nam); s++) {
                    if (obj_ini.veh_role[company][i] == nam[s]) {
                        num[s]++;
                    }
                }
            }

            for (var d = 0; d < 5; d++) {
                if (num[d] > 0) {
                    var _vehicle_name = localize(nam[d]);
                    if (d == 1) {
                        array_push(pane.line, {str1: _vehicle_name, bold: true, italic: false});
                    } else {
                        var _vehicle_count_name = _vehicle_name;
                        if (variable_global_exists("localization_manager") && !global.localization_manager.needs_cjk) {
                            _vehicle_count_name = string_plural(_vehicle_count_name, num[d]);
                        }
                        array_push(pane.line, _vehicle_name, localize("{0} {1}", [num[d], _vehicle_count_name]));
                    }
                }
            }
            xx += 156;
        }
    }
}
