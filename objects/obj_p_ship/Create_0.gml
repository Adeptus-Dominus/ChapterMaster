ship_id = 0;
ai_type = "player";
master_present = 0;
o_dist = 0;
turning_speed = 0.2;
max_speed = 20;

selected = 0;
sel_x1 = 0;
sel_y1 = 0;

action = "";
paction = "";
action_dis = 0;
action_dir = 0;
action_fac = 0;
direction = 0;
target = noone;
if (instance_exists(obj_en_ship)) {
    target = instance_nearest(x, y, obj_en_ship);
}

target_l = noone;
target_r = noone;
target_x = 0;
target_y = 0;
draw_targets = false;
target_distance = 9999;
closing_distance = 0;
speed_up = 0.008;
speed_down = 0.004;
turn_bonus = 1;
speed_bonus = 1;
broadside_orbit_side = 0;
broadside_orbit_speed = 0;

turret_cool = 0;
shield_size = 0;

board_capital = false;
board_frigate = false;

name = "";
class = "";
hp = 0;
maxhp = 0;
size = 1;
conditions = "";
leadership = 100;
shields = 1;
maxshields = 1;
armour_front = 0;
armour_other = 0;
side_armour = 0;
rear_armour = 0;
weapons = [];
turrets = 0;
fighters = 0;
bombers = 0;
thunderhawks = 0;
boarders = 0;
board_cooldown = 0;

ship_data = false;
bullets_for = [];
under_fire = false;

board_marine = [];
