add_draw_return_values();

shader_set(light_dark_shader);
var u_highlight = shader_get_uniform(light_dark_shader, "highlight");

for (var i = 0; i < array_length(buttons); i++) {
    var b = buttons[i];

    var alpha = 1.0;
    if (instance_exists(obj_main_menu)) {
        alpha = obj_main_menu.title_alpha;
    }

    shader_set_uniform_f(u_highlight, 1 + (b.hover / 10));

    var _spr = b.sprite;
    if (b.sprite == spr_mm_butts && lang_buttons_sprite > 0) {
        _spr = lang_buttons_sprite;
    } else if (b.sprite == spr_mm_butts_small && lang_back_sprite > 0) {
        _spr = lang_back_sprite;
    }
    // Keep the on-screen button size anchored to the original sprite
    // the localized sheet was authored at.
    var _base_scale = (b.sprite == spr_mm_butts) ? 2.2 : 2.0;
    var _scale = _base_scale * (sprite_get_width(b.sprite) / sprite_get_width(_spr));
    draw_sprite_ext(_spr, b.subimg, b.x, b.y, _scale, _scale, 0, c_white, alpha);
}
shader_reset();

if (fade_val > 0) {
    draw_set_alpha(fade_val);
    draw_set_color(c_black);
    draw_rectangle(0, 0, room_width, room_height, false);
}
pop_draw_return_values();
