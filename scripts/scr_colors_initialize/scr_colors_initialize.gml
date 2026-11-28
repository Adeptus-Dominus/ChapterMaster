enum eCOLORS {
    WHITE = 0,
    SILVER,
    FENRISIAN_GREY,
    GREY,
    CODEX_GREY,
    DARK_METAL,
    DARK_GREY,
    LIGHTER_BLACK,
    BLACK,
    RED,
    SANGUINE_RED = 10,
    DARK_RED,
    GOLD,
    ORANGE,
    BROWN,
    LIGHTBROWN,
    LIGHTESTBROWN,
    DEATHWING,
    BONE,
    YELLOW,
    DARK_GOLD = 20,
    COPPER,
    LIME,
    GREEN,
    FIREDRAKE_GREEN,
    LIGHT_CALIBAN_GREEN,
    CALIBAN_GREEN,
    DARK_GREEN,
    CYAN,
    TURQOISE,
    LIGHT_BLUE = 30,
    BLUE,
    ENCHANTED_BLUE,
    ULTRAMARINE,
    DARK_ULTRAMARINE,
    PURPLE,
    PINK,
    IMPERIAL_FISTS,
    RAPTORS_GREEN,
    SCREAMER_PINK,
}

function scr_colors_initialize() {
    var _colors_array = json_to_gamemaker(working_directory + "/data/colour_palette.json", json_parse);

    global.colors_count = array_length(_colors_array);
    for (var i = 0; i < global.colors_count; i++) {
        col[i] = _colors_array[i][0];
        col_r[i] = _colors_array[i][1];
        col_g[i] = _colors_array[i][2];
        col_b[i] = _colors_array[i][3];
    }
}

function get_shader_array(wanted_colour) {
    var _cols = [
        0,
        0,
        0,
    ];
    with (obj_controller) {
        _cols = [
            col_r[wanted_colour] / 255,
            col_g[wanted_colour] / 255,
            col_b[wanted_colour] / 255,
        ];
    }

    return _cols;
}

function get_colour_name(wanted_colour) {
    var _instance = instance_exists(obj_controller) ? obj_controller : obj_creation;
    var _cols = "";
    with (_instance) {
        _cols = col[clamp(wanted_colour, 0, array_length(col) - 1)];
    }

    return _cols;
}
