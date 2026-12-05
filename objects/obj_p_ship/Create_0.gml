setup_common_ship_combat();

ai_type = "player";
master_present = 0;

selected = 0;
sel_x1 = 0;
sel_y1 = 0;

paction = "";
action_dis = 0;
action_dir = 0;
action_fac = 0;
if (instance_exists(obj_en_ship)) {
    target = instance_nearest(x, y, obj_en_ship);
}

target_x = 0;
target_y = 0;

board_capital = false;
board_frigate = false;

leadership = 100;

fighters = 0;
bombers = 0;
thunderhawks = 0;
boarders = 0;
board_cooldown = 0;

ship_data = false;

board_marine = [];
