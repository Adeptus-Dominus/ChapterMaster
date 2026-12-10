#macro SPLASH_MARGIN 40
#macro SPLASH_TITLE_HEIGHT 68
#macro SPLASH_CHAPTER_TITLE_SCALE 3.0
#macro SPLASH_COMPANY_TITLE_SCALE 1.6
#macro SPLASH_COMPANY_TITLE_HEIGHT 54
#macro SPLASH_SECTION_TITLE_SCALE 1.5
#macro SPLASH_SECTION_TITLE_HEIGHT 50
#macro SPLASH_DEPARTMENT_TITLE_SCALE 1.0
#macro SPLASH_DEPARTMENT_TITLE_HEIGHT 34
#macro SPLASH_CELL_W 57
#macro SPLASH_CELL_H 89
#macro SPLASH_UNIT_SCALE 0.32
#macro SPLASH_CAPTAIN_SCALE 0.42
#macro SPLASH_HEAD_SCALE 0.42
#macro SPLASH_MASTER_SCALE 1.28
#macro SPLASH_DREADNOUGHT_SCALE (SPLASH_UNIT_SCALE * 2.5)
#macro SPLASH_SQUAD_COLUMNS 5
#macro SPLASH_SQUAD_COLUMNS_PER_COMPANY 3
#macro SPLASH_SQUAD_COLUMN_GAP 20
#macro SPLASH_SPECIALIST_COLUMNS 4
#macro SPLASH_COMPANIES_PER_ROW 4
#macro SPLASH_COMPANY_GAP 24
#macro SPLASH_BLOCK_PAD 12
#macro SPLASH_SQUAD_GAP 12
#macro SPLASH_COMMAND_CAPTAIN_GAP 8
#macro SPLASH_SECTION_GAP 28
#macro SPLASH_SPECIALIST_GAP 16
#macro SPLASH_ICON_SIZE 150
#macro SPLASH_MAX_SURFACE 8192
#macro SPLASH_MAX_SCALE 1.6
#macro SPLASH_BACKGROUND #0b0d0c

/// @desc Renders every marine of the chapter, organised by company and squad, into a PNG splash.
/// @returns {String} Path to the saved image, or an empty string if the capture failed.
function chapter_splash_capture() {
    var _splash = new ChapterSplash();
    _splash.collect();
    _splash.build_layout();
    return _splash.save();
}

/// @desc Collects and lays out the chapter roster so it can be rendered as one image.
function ChapterSplash() constructor {
    chapter_master = undefined;
    specialist_groups = [];
    honour_guard = [];
    headquarters = [];
    companies = [];

    items = [];
    labels = [];

    design_width = 0;
    design_height = 0;
    layout_scale = 1;
    pixel_width = 0;
    pixel_height = 0;

    static collect = function() {
        var _headquarters = collect_company(0);

        chapter_master = _headquarters.get_from({role: eROLE.CHAPTERMASTER}, true, true).units[0];

        var _departments = [
            {
                key: SPECIALISTS_APOTHECARIES,
                label: localize("Apothecarion"),
                head_role: eROLE.MASTERAPOTHECARY,
            },
            {
                key: SPECIALISTS_CHAPLAINS,
                label: localize("Reclusium"),
                head_role: eROLE.MASTERCHAPLAIN,
            },
            {
                key: SPECIALISTS_LIBRARIANS,
                label: localize("Librarium"),
                head_role: eROLE.CHIEFLIBRARIAN,
            },
            {
                key: SPECIALISTS_TECHS,
                label: localize("Armamentarium"),
                head_role: eROLE.FORGEMASTER,
            },
        ];

        for (var i = 0; i < array_length(_departments); i++) {
            var _department = _departments[i];
            var _group = _headquarters.get_from({group: _department.key}, true, true);
            var _head = _group.get_from({role: _department.head_role}, true, true);
            array_push(specialist_groups, {
                label: _department.label,
                head: _head.units[0],
                members: _group.units,
            });
        }

        honour_guard = _headquarters.get_from({role: eROLE.HONOURGUARD}, true, true).units;
        headquarters = _headquarters.units;

        for (var company = 1; company <= obj_ini.companies; company++) {
            array_push(companies, collect_company_record(company));
        }
    };

    static collect_company_record = function(_company) {
        var _units = collect_company(_company);
        var _record = {
            index: _company,
            title: company_title(_company),
            captain: undefined,
            squads: [],
            dreadnoughts: [],
            remaining: [],
        };

        var _squad_uids = _units.count_squads("all", true);
        var _command_squads = [];
        var _other_squads = [];
        for (var i = 0; i < array_length(_squad_uids); i++) {
            if (fetch_squad(_squad_uids[i]).type == "command_squad") {
                array_push(_command_squads, _squad_uids[i]);
            } else {
                array_push(_other_squads, _squad_uids[i]);
            }
        }
        _squad_uids = array_concat(_command_squads, _other_squads);

        for (var i = 0; i < array_length(_squad_uids); i++) {
            var _squad = fetch_squad(_squad_uids[i]);
            _squad.update_fulfilment();
            _squad.determine_leader();

            var _is_command = _squad.type == "command_squad";
            var _squad_units = _units.get_from({squad: _squad_uids[i]}, true, true);
            var _leader = _squad.squad_leader;

            if (_is_command) {
                var _captains = _squad_units.get_from({role: eROLE.CAPTAIN}, true, true);
                if (_captains.number() > 0) {
                    _record.captain = _captains.units[0];
                    _leader = undefined;
                } else {
                    _record.captain = _leader;
                }
            }

            array_push(_record.squads, {
                uid: _squad_uids[i],
                type: _squad.type,
                leader: _is_command ? undefined : _leader,
                members: without_unit(_squad_units.units, _leader),
            });
        }

        if (!is_struct(_record.captain)) {
            var _captains = _units.get_from({role: eROLE.CAPTAIN}, true, true);
            _record.captain = _captains.units[0];
        }

        for (var i = 0; i < array_length(_units.units); i++) {
            var _unit = _units.units[i];
            if (_unit.has_role(eROLE.DREADNOUGHT) || _unit.is_dreadnought()) {
                array_push(_record.dreadnoughts, _unit);
            } else {
                array_push(_record.remaining, _unit);
            }
        }

        return _record;
    };

    static without_unit = function(_units, _unit) {
        if (!is_struct(_unit)) {
            return _units;
        }

        var _kept = [];
        for (var i = 0; i < array_length(_units); i++) {
            if (_units[i] != _unit) {
                array_push(_kept, _units[i]);
            }
        }
        return _kept;
    };

    static company_title = function(_company) {
        var _title = obj_ini.company_title[_company];
        if (is_string(_title) && _title != "") {
            return _title;
        }
        return localize("{0} Company", [int_to_roman(_company)]);
    };

    static add_item = function(_unit, _x, _y, _scale) {
        if (!is_struct(_unit)) {
            return;
        }
        array_push(items, {unit: _unit, x: _x, y: _y, scale: _scale});
    };

    static add_label = function(_text, _x, _y, _scale, _font, _colour = CM_GREEN_COLOR) {
        array_push(labels, {text: _text, x: _x, y: _y, scale: _scale, font: _font, colour: _colour});
    };

    static unit_offset_x = function(_scale) {
        return (SPLASH_CELL_W - UNIT_IMAGE_BODY_W * _scale) / 2;
    };

    static layout_unit_rows = function(_units, _x, _y, _columns) {
        var _count = array_length(_units);
        for (var i = 0; i < _count; i++) {
            var _row = i div _columns;
            var _column = i mod _columns;
            add_item(_units[i], _x + _column * SPLASH_CELL_W + unit_offset_x(SPLASH_UNIT_SCALE), _y + _row * SPLASH_CELL_H, SPLASH_UNIT_SCALE);
        }
        return ceil(_count / _columns) * SPLASH_CELL_H;
    };

    static layout_centered_rows = function(_units, _center_x, _y, _max_columns) {
        var _columns = min(array_length(_units), _max_columns);
        return layout_unit_rows(_units, _center_x - (_columns * SPLASH_CELL_W) / 2, _y, _columns);
    };

    static layout_specialist_column = function(_group, _x, _y) {
        var _column_width = SPLASH_SPECIALIST_COLUMNS * SPLASH_CELL_W;
        var _height = 0;

        add_label(_group.label, _x + _column_width / 2, _y, SPLASH_DEPARTMENT_TITLE_SCALE, fnt_40k_30b, c_gray);
        _height += SPLASH_DEPARTMENT_TITLE_HEIGHT;

        if (is_struct(_group.head)) {
            add_item(_group.head, _x + (_column_width - UNIT_IMAGE_BODY_W * SPLASH_HEAD_SCALE) / 2, _y + _height, SPLASH_HEAD_SCALE);
            _height += UNIT_IMAGE_BODY_H * SPLASH_HEAD_SCALE + 6;
        }

        var _member_count = array_length(_group.members);
        for (var i = 0; i < _member_count; i++) {
            var _row = i div SPLASH_SPECIALIST_COLUMNS;
            var _column = i mod SPLASH_SPECIALIST_COLUMNS;
            add_item(_group.members[i], _x + _column * SPLASH_CELL_W + unit_offset_x(SPLASH_UNIT_SCALE), _y + _height + _row * SPLASH_CELL_H, SPLASH_UNIT_SCALE);
        }
        _height += ceil(_member_count / SPLASH_SPECIALIST_COLUMNS) * SPLASH_CELL_H;

        return _height;
    };

    static squad_block_height = function(_squad) {
        var _leader_height = is_struct(_squad.leader) ? SPLASH_CELL_H : 0;
        var _member_rows = ceil(array_length(_squad.members) / SPLASH_SQUAD_COLUMNS);
        return _leader_height + _member_rows * SPLASH_CELL_H + SPLASH_SQUAD_GAP;
    };

    static layout_squad_block = function(_squad, _x, _y) {
        var _squad_width = SPLASH_SQUAD_COLUMNS * SPLASH_CELL_W;
        var _cursor = _y;

        if (is_struct(_squad.leader)) {
            add_item(_squad.leader, _x + (_squad_width - UNIT_IMAGE_BODY_W * SPLASH_UNIT_SCALE) / 2, _cursor, SPLASH_UNIT_SCALE);
            _cursor += SPLASH_CELL_H;
        }

        var _member_count = array_length(_squad.members);
        for (var m = 0; m < _member_count; m++) {
            var _row = m div SPLASH_SQUAD_COLUMNS;
            var _column = m mod SPLASH_SQUAD_COLUMNS;
            add_item(_squad.members[m], _x + _column * SPLASH_CELL_W + unit_offset_x(SPLASH_UNIT_SCALE), _cursor + _row * SPLASH_CELL_H, SPLASH_UNIT_SCALE);
        }
        _cursor += ceil(_member_count / SPLASH_SQUAD_COLUMNS) * SPLASH_CELL_H + SPLASH_SQUAD_GAP;

        return _cursor - _y;
    };

    static layout_squad_column = function(_squads, _x, _y) {
        var _cursor = _y;
        for (var i = 0; i < array_length(_squads); i++) {
            _cursor += layout_squad_block(_squads[i], _x, _cursor);
        }
        return _cursor - _y;
    };

    static layout_company = function(_company, _x, _y, _width) {
        add_label(_company.title, _x + _width / 2, _y, SPLASH_COMPANY_TITLE_SCALE, fnt_40k_30b);

        var _content_y = _y + SPLASH_COMPANY_TITLE_HEIGHT;
        var _squad_width = SPLASH_SQUAD_COLUMNS * SPLASH_CELL_W;
        var _squad_columns_width = _squad_width * SPLASH_SQUAD_COLUMNS_PER_COMPANY + SPLASH_SQUAD_COLUMN_GAP * (SPLASH_SQUAD_COLUMNS_PER_COMPANY - 1);
        var _start_x = _x + (_width - _squad_columns_width) / 2;

        var _command_squad = undefined;
        var _other_squads = [];
        for (var i = 0; i < array_length(_company.squads); i++) {
            var _squad = _company.squads[i];
            if (!is_struct(_command_squad) && _squad.type == "command_squad") {
                _command_squad = _squad;
            } else {
                array_push(_other_squads, _squad);
            }
        }

        var _middle_pre_height = 0;
        if (is_struct(_company.captain)) {
            _middle_pre_height += UNIT_IMAGE_BODY_H * SPLASH_CAPTAIN_SCALE + SPLASH_COMMAND_CAPTAIN_GAP;
        }
        if (is_struct(_command_squad)) {
            _middle_pre_height += squad_block_height(_command_squad);
        }
        for (var i = 0; i < array_length(_company.dreadnoughts); i++) {
            _middle_pre_height += UNIT_IMAGE_BODY_H * SPLASH_DREADNOUGHT_SCALE + SPLASH_SQUAD_GAP;
        }

        var _left_squads = [];
        var _middle_squads = [];
        var _right_squads = [];
        var _left_estimate = 0;
        var _middle_estimate = _middle_pre_height;
        var _right_estimate = 0;
        for (var i = 0; i < array_length(_other_squads); i++) {
            var _squad = _other_squads[i];
            var _squad_height = squad_block_height(_squad);
            if (_middle_estimate <= _left_estimate && _middle_estimate <= _right_estimate) {
                array_push(_middle_squads, _squad);
                _middle_estimate += _squad_height;
            } else if (_left_estimate <= _right_estimate) {
                array_push(_left_squads, _squad);
                _left_estimate += _squad_height;
            } else {
                array_push(_right_squads, _squad);
                _right_estimate += _squad_height;
            }
        }

        var _left_x = _start_x;
        var _middle_x = _left_x + _squad_width + SPLASH_SQUAD_COLUMN_GAP;
        var _right_x = _middle_x + _squad_width + SPLASH_SQUAD_COLUMN_GAP;

        var _left_height = layout_squad_column(_left_squads, _left_x, _content_y);
        var _right_height = layout_squad_column(_right_squads, _right_x, _content_y);

        var _middle_cursor = _content_y;
        if (is_struct(_company.captain)) {
            add_item(_company.captain, _middle_x + (_squad_width - UNIT_IMAGE_BODY_W * SPLASH_CAPTAIN_SCALE) / 2, _middle_cursor, SPLASH_CAPTAIN_SCALE);
            _middle_cursor += UNIT_IMAGE_BODY_H * SPLASH_CAPTAIN_SCALE + SPLASH_COMMAND_CAPTAIN_GAP;
        }
        if (is_struct(_command_squad)) {
            _middle_cursor += layout_squad_block(_command_squad, _middle_x, _middle_cursor);
        }
        for (var i = 0; i < array_length(_company.dreadnoughts); i++) {
            add_item(_company.dreadnoughts[i], _middle_x + (_squad_width - UNIT_IMAGE_BODY_W * SPLASH_DREADNOUGHT_SCALE) / 2, _middle_cursor, SPLASH_DREADNOUGHT_SCALE);
            _middle_cursor += UNIT_IMAGE_BODY_H * SPLASH_DREADNOUGHT_SCALE + SPLASH_SQUAD_GAP;
        }
        _middle_cursor += layout_squad_column(_middle_squads, _middle_x, _middle_cursor);
        var _middle_height = _middle_cursor - _content_y;

        var _content_height = max(_left_height, _middle_height, _right_height);
        var _bottom = _content_y + _content_height;
        if (array_length(_company.remaining) > 0) {
            var _columns = floor((_width - SPLASH_BLOCK_PAD * 2) / SPLASH_CELL_W);
            _bottom += SPLASH_SECTION_GAP;
            _bottom += layout_unit_rows(_company.remaining, _x + SPLASH_BLOCK_PAD, _bottom, _columns);
        }

        return _bottom - _y + SPLASH_BLOCK_PAD;
    };

    static build_layout = function() {
        items = [];
        labels = [];

        var _departments = [];
        for (var i = 0; i < array_length(specialist_groups); i++) {
            var _group = specialist_groups[i];
            if (is_struct(_group.head) || array_length(_group.members) > 0) {
                array_push(_departments, _group);
            }
        }

        var _specialist_column_width = SPLASH_SPECIALIST_COLUMNS * SPLASH_CELL_W;
        var _left_count = floor(array_length(_departments) / 2);
        var _right_count = array_length(_departments) - _left_count;
        var _left_width = _left_count > 0 ? _left_count * _specialist_column_width + (_left_count - 1) * SPLASH_SPECIALIST_GAP : 0;
        var _right_width = _right_count > 0 ? _right_count * _specialist_column_width + (_right_count - 1) * SPLASH_SPECIALIST_GAP : 0;
        var _left_gap = _left_count > 0 ? SPLASH_SPECIALIST_GAP : 0;
        var _right_gap = _right_count > 0 ? SPLASH_SPECIALIST_GAP : 0;

        var _master_width = UNIT_IMAGE_BODY_W * SPLASH_MASTER_SCALE;
        var _master_height = UNIT_IMAGE_BODY_H * SPLASH_MASTER_SCALE;
        var _top_width = _left_width + _master_width + _right_width + _left_gap + _right_gap;

        var _squad_width = SPLASH_SQUAD_COLUMNS * SPLASH_CELL_W;
        var _company_width = _squad_width * SPLASH_SQUAD_COLUMNS_PER_COMPANY + SPLASH_SQUAD_COLUMN_GAP * (SPLASH_SQUAD_COLUMNS_PER_COMPANY - 1) + SPLASH_BLOCK_PAD * 2;
        var _companies_width = SPLASH_COMPANIES_PER_ROW * _company_width + (SPLASH_COMPANIES_PER_ROW - 1) * SPLASH_COMPANY_GAP;

        design_width = max(_top_width, _companies_width) + SPLASH_MARGIN * 2;

        var _y = SPLASH_MARGIN;
        add_label(localize("{0} Chapter", [global.chapter_name]), design_width / 2, _y, SPLASH_CHAPTER_TITLE_SCALE, fnt_fancy);
        _y += SPLASH_TITLE_HEIGHT;

        var _top_y = _y;
        var _specialist_y = _top_y + 40;
        var _top_start_x = (design_width - _top_width) / 2;

        var _left_height = 0;
        var _column_x = _top_start_x;
        for (var i = 0; i < _left_count; i++) {
            _left_height = max(_left_height, layout_specialist_column(_departments[i], _column_x, _specialist_y));
            _column_x += _specialist_column_width + SPLASH_SPECIALIST_GAP;
        }

        var _master_x = _top_start_x + _left_width + _left_gap;
        add_item(chapter_master, _master_x, _top_y, SPLASH_MASTER_SCALE);

        var _right_height = 0;
        _column_x = _master_x + _master_width + _right_gap;
        for (var i = _left_count; i < array_length(_departments); i++) {
            _right_height = max(_right_height, layout_specialist_column(_departments[i], _column_x, _specialist_y));
            _column_x += _specialist_column_width + SPLASH_SPECIALIST_GAP;
        }

        var _specialist_height = _specialist_y - _top_y + max(_left_height, _right_height);
        _y = _top_y + max(_master_height, _specialist_height) + SPLASH_SECTION_GAP;

        if (array_length(honour_guard) > 0) {
            add_label(localize("Honour Guard"), design_width / 2, _y, SPLASH_SECTION_TITLE_SCALE, fnt_40k_30b, c_gray);
            _y += SPLASH_SECTION_TITLE_HEIGHT;
            _y += layout_centered_rows(honour_guard, design_width / 2, _y, 10);
            _y += SPLASH_SECTION_GAP;
        }

        if (array_length(headquarters) > 0) {
            add_label(localize("Headquarters"), design_width / 2, _y, SPLASH_SECTION_TITLE_SCALE, fnt_40k_30b, c_gray);
            _y += SPLASH_SECTION_TITLE_HEIGHT;
            _y += layout_centered_rows(headquarters, design_width / 2, _y, 10);
            _y += SPLASH_SECTION_GAP;
        }

        var _company_index = 0;
        var _first_row = true;
        while (_company_index < array_length(companies)) {
            if (!_first_row) {
                _y += SPLASH_COMPANY_GAP;
            }
            var _row_count = min(SPLASH_COMPANIES_PER_ROW, array_length(companies) - _company_index);
            var _row_width = _row_count * _company_width + (_row_count - 1) * SPLASH_COMPANY_GAP;
            var _row_x = (design_width - _row_width) / 2;
            var _row_height = 0;
            for (var i = 0; i < _row_count; i++) {
                var _company_x = _row_x + i * (_company_width + SPLASH_COMPANY_GAP);
                _row_height = max(_row_height, layout_company(companies[_company_index + i], _company_x, _y, _company_width));
            }
            _y += _row_height;
            _company_index += _row_count;
            _first_row = false;
        }

        design_height = _y + SPLASH_MARGIN;

        for (var i = 0; i < array_length(items); i++) {
            design_height = max(design_height, items[i].y + UNIT_IMAGE_BODY_H * items[i].scale + SPLASH_MARGIN);
        }

        layout_scale = min(SPLASH_MAX_SCALE, SPLASH_MAX_SURFACE / design_width, SPLASH_MAX_SURFACE / design_height);
        pixel_width = min(SPLASH_MAX_SURFACE, ceil(design_width * layout_scale));
        pixel_height = min(SPLASH_MAX_SURFACE, ceil(design_height * layout_scale));
    };

    static save = function() {
        var _surface = surface_create(pixel_width, pixel_height);
        if (!surface_exists(_surface)) {
            LOGGER.error($"Failed to create chapter splash surface ({pixel_width}x{pixel_height})");
            return "";
        }

        if (!surface_set_target(_surface)) {
            LOGGER.error($"Failed to target chapter splash surface ({pixel_width}x{pixel_height})");
            surface_free(_surface);
            return "";
        }

        try {
            draw_clear(SPLASH_BACKGROUND);

            var _background_width = sprite_get_width(spr_rock_bg);
            var _background_height = sprite_get_height(spr_rock_bg);
            for (var _bg_x = 0; _bg_x < pixel_width; _bg_x += _background_width) {
                for (var _bg_y = 0; _bg_y < pixel_height; _bg_y += _background_height) {
                    draw_sprite(spr_rock_bg, 0, _bg_x, _bg_y);
                }
            }

            if (sprite_exists(global.chapter_icon.sprite)) {
                var _icon_size = SPLASH_ICON_SIZE * layout_scale;
                var _icon_margin = SPLASH_MARGIN * layout_scale;
                draw_sprite_stretched(global.chapter_icon.sprite, 0, _icon_margin, _icon_margin, _icon_size, _icon_size);
                draw_sprite_stretched(global.chapter_icon.sprite, 0, pixel_width - _icon_margin - _icon_size, _icon_margin, _icon_size, _icon_size);
            }

            surface_reset_target();

            // Each capture is a runtime sprite; generating and freeing them one at a time keeps a full chapter out of texture memory.
            for (var i = 0; i < array_length(items); i++) {
                var _item = items[i];
                var _image = _item.unit.draw_unit_image();
                if (_image.unit_sprite != spr_none && sprite_exists(_image.unit_sprite)) {
                    surface_set_target(_surface);
                    _image.draw_enlarged(_item.x * layout_scale, _item.y * layout_scale, _item.scale * layout_scale);
                    surface_reset_target();
                }
                _image.destroy_image();
            }

            surface_set_target(_surface);
            for (var i = 0; i < array_length(labels); i++) {
                var _label = labels[i];
                draw_set_alpha(1);
                draw_set_font(cjk_font(_label.font));
                draw_set_halign(fa_center);
                draw_set_valign(fa_top);
                draw_set_color(_label.colour);
                draw_text_transformed(_label.x * layout_scale, _label.y * layout_scale, string_hash_to_newline(_label.text), _label.scale * layout_scale, _label.scale * layout_scale, 0);
            }
            surface_reset_target();
        } catch (_exception) {
            if (surface_get_target() == _surface) {
                surface_reset_target();
            }
            surface_free(_surface);
            ERROR_HANDLER.handle_exception(_exception);
            return "";
        }

        var _directory = working_directory + "/Screenshots";
        file_ensure_directory(_directory);
        var _base_name = _directory + $"/chapter_capture_{global.chapter_name}";
        var _path = "";
        for (var i = 0; i <= 1000; i++) {
            _path = _base_name + string(i) + ".png";
            if (!file_exists(_path)) {
                break;
            }
        }

        surface_save(_surface, _path);
        surface_free(_surface);

        if (file_exists(_path)) {
            LOGGER.debug($"Chapter image saved to: {_path}");
            return _path;
        }

        LOGGER.error($"Failed to save chapter image to: {_path}");
        return "";
    };
}