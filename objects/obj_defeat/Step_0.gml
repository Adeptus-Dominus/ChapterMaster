if (fade > 0) {
    fade += -1;
}
if (goodbye > 0) {
    fadeout += 1;
}

if (fadeout == 1) {
    global.audio_manager.stop_music(2000);
}

if (fadeout == 60) {
    global.returned = 1;
    audio_stop_all();
    with (obj_ini) {
        instance_destroy();
    }
    room_goto(rm_main_menu);
}
