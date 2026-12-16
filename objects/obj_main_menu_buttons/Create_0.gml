fade_val = 0;
fade_target = 0;
target_room = -1;
is_quitting = false;

lang_sprites_lang = "";
lang_buttons_sprite = -1;
lang_back_sprite = -1;

buttons = [];

if (room_get_name(room) == "rm_creation") {
    array_push(buttons, {
        label: "BACK",
        sprite: spr_mm_butts_small,
        subimg: 1,
        x: x,
        y: y + 25,
        w: sprite_get_width(spr_mm_butts_small) * 2,
        h: sprite_get_height(spr_mm_butts_small) * 2,
        hover: 0,
        action: function() {
            start_room_transition(rm_main_menu);
        },
    });
} else {
    var _labels = [
        "NEW GAME",
        "LOAD",
        "SETTINGS",
        "EXIT",
    ];
    for (var i = 0; i < 4; i++) {
        var _button_data = {
            label: _labels[i],
            sprite: spr_mm_butts,
            subimg: i,
            x: 580,
            y: 500 + (i * 44),
            w: 198 * 2.2,
            h: 20 * 2.2,
            hover: 0,
            action: undefined,
        };
        array_push(buttons, _button_data);
    }

    buttons[0].action = function() {
        start_room_transition(rm_creation);
    };
    buttons[1].action = function() {
        if (instance_exists(obj_saveload)) {
            return;
        }

        var _pop = instance_create_depth(0, 0, -100, obj_saveload);
        _pop.menu = 2;

        var _vx = camera_get_view_x(view_camera[0]);
        var _vy = camera_get_view_y(view_camera[0]);

        var _b = instance_create_depth(_vx + 707, _vy + 830, -20010, obj_new_button);
        _b.button_text = "Back";
        _b.target = eIN_GAME_MENU_EFFECT.CLOSE_SAVELOAD;
        _b.scaling = 1.5;
        _b.button_id = 1;
    };
    buttons[2].action = function() {
        instance_create_depth(0, 0, -100, obj_ingame_menu);
    };
    buttons[3].action = function() {
        is_quitting = true;
        fade_target = 1;
    };
}

lang_sprites_lang = global.language;
lang_buttons_sprite = lang_sheet_sprite("mm_butts.png", 4);
lang_back_sprite = lang_sheet_sprite("mm_butts_small.png", 2);
