image_angle = direction;

if (obj_fleet.start != 5) {
    exit;
}

if (mouse_check_button_pressed(mb_right) && (selected == 1) && (!instance_exists(obj_circular)) && obj_fleet.control) {
    var stahp = 0;
    var xx = camera_get_view_x(view_camera[0]);
    var yy = camera_get_view_y(view_camera[0]);

    if (obj_controller.zoomed == 0) {
        if (point_in_rectangle(mouse_x, mouse_y, xx + 12, yy + 436, xx + 48, yy + 480)) {
            stahp = 1;
        }
    } else if (obj_controller.zoomed == 1) {
        if (point_in_rectangle(mouse_x, mouse_y, xx + 24, yy + 872, xx + 90, yy + 960)) {
            stahp = 1;
        }
    }

    if (stahp == 0) {
        paction = "";
        instance_create(20, 20, obj_circular);
    }
}

var dist;

if (board_cooldown >= 0) {
    board_cooldown -= 1;
}

// Need to every couple of seconds check this
// with obj_en_ship if not big then disable, check nearest, and activate once more

if (instance_exists(target)) {
    if (((target.x < 3) && (target.y < 3)) || (target.hp < 0)) {
        target = noone;
    }
}
if ((!instance_exists(target)) || (target == noone)) {
    with (obj_en_ship) {
        if (((x < 3) && (y < 3)) || (hp <= 0)) {
            instance_deactivate_object(id);
        }
    }
    target = instance_nearest(x, y, obj_en_ship);
    instance_activate_object(obj_en_ship);
}
//if (!instance_exists(target)) then exit;

if (instance_exists(obj_en_ship)) {
    if (!instance_exists(target) && (instance_nearest(x, y, obj_en_ship).x > 500)) {
        target = instance_nearest(x, y, obj_en_ship);
    }

    if (!instance_exists(target)) {
        target = instance_nearest(x, y, obj_en_ship);
    }
}

if ((hp <= 0) && (x > -5000)) {
    if ((class == "Battle Barge") || (class == "Gloriana")) {
        obj_fleet.capital -= 1;
        obj_fleet.capital_lost += 1;
    }
    if (class == "Strike Cruiser") {
        obj_fleet.frigate -= 1;
        obj_fleet.frigate_lost += 1;
    }
    if (class == "Hunter") {
        obj_fleet.escort -= 1;
        obj_fleet.escort_lost += 1;
    }
    if (class == "Gladius") {
        obj_fleet.escort -= 1;
        obj_fleet.escort_lost += 1;
    }

    image_alpha = 0.5;
    if (obj_fleet.start != 0) {
        /*ex=instance_create(x,y,obj_explosion);
        ex.image_xscale=2;ex.image_yscale=2;
        ex.image_speed=0.75;*/

        var husk;
        husk = instance_create(x, y, obj_en_husk);
        husk.sprite_index = sprite_index;
        husk.direction = direction;
        husk.image_angle = image_angle;
        husk.depth = depth;
        husk.image_speed = 0;
        repeat (choose(4, 5, 6)) {
            var explo;
            explo = instance_create(x, y, obj_explosion);
            explo.image_xscale = 0.5;
            explo.image_yscale = 0.5;
            explo.x += random_range(sprite_width * 0.25, sprite_width * -0.25);
            explo.y += random_range(sprite_width * 0.25, sprite_width * -0.25);
        }
    }
    x = -7000;
    y = room_height / 2;
}
if ((hp > 0) && instance_exists(target)) {
    if ((class == "Apocalypse Class Battleship") || (class == "Gloriana")) {
        o_dist = 500;
        action = "attack";
    } else if (class == "Nemesis Class Fleet Carrier") {
        o_dist = 1000;
        action = "attack";
    } else if (class == "Avenger Class Grand Cruiser") {
        o_dist = 64;
        action = "broadside";
    } else if ((class == "Battle Barge") || (class == "Strike Cruiser")) {
        o_dist = 300;
        action = "attack";
    } else if ((class == "Hunter") || (class == "Gladius")) {
        o_dist = 64;
        action = "flank";
    }
    // if (class!="big") then flank!!!!

    dist = point_distance(x, y, target.x, target.y) - max(sprite_get_width(sprite_index), sprite_get_height(sprite_index));

    var ts = ship_data.calc_turn_speed();

    if ((paction != "move") && (paction != "attack_move") && (paction != "turn") && (paction != "attack_turn")) {
        if ((target != 0) && (action == "attack")) {
            direction = turn_towards_point(direction, x, y, target.x, target.y, ts / 2);
        }
        if ((target != 0) && (action == "broadside") && (dist > o_dist)) {
            if (y >= target.y) {
                dist = point_distance(x, y, target.x + lengthdir_x(64, target.direction - 180), target.y + lengthdir_y(128, target.direction - 90)) - max(sprite_get_width(sprite_index), sprite_get_height(sprite_index));
            }
            if (y < target.y) {
                dist = point_distance(x, y, target.x + lengthdir_x(64, target.direction - 180), target.y + lengthdir_y(128, target.direction + 90)) - max(sprite_get_width(sprite_index), sprite_get_height(sprite_index));
            }
            if ((y > target.y) && (dist > o_dist)) {
                direction = turn_towards_point(direction, x + lengthdir_x(64, target.direction - 180), y, target.x, target.y + lengthdir_y(128, target.direction - 90), ts);
            }
            if ((y < target.y) && (dist > o_dist)) {
                direction = turn_towards_point(direction, x + lengthdir_x(64, target.direction - 180), y, target.x, target.y + lengthdir_y(128, target.direction + 90), ts);
            }
        }
        if ((target != 0) && (action == "flank") && (dist > o_dist)) {
            if (y >= target.y) {
                dist = point_distance(x, y, target.x + lengthdir_x(64, target.direction - 180), target.y + lengthdir_y(128, target.direction - 90)) - max(sprite_get_width(sprite_index), sprite_get_height(sprite_index));
            }
            if (y < target.y) {
                dist = point_distance(x, y, target.x + lengthdir_x(64, target.direction - 180), target.y + lengthdir_y(128, target.direction + 90)) - max(sprite_get_width(sprite_index), sprite_get_height(sprite_index));
            }
            if ((y > target.y) && (dist > o_dist)) {
                direction = turn_towards_point(direction, x, y, target.x, target.y, ts);
            }
            if ((y < target.y) && (dist > o_dist)) {
                direction = turn_towards_point(direction, x, y, target.x, target.y, ts);
            }
        }
    }

    var speed_up = ship_data.final_acceleration();
    var speed_down = ship_data.deceleration();

    if ((paction == "turn") || (paction == "attack_turn")) {
        direction = turn_towards_point(direction, x, y, target_x, target_y, ts / 2);
        dist = point_distance(x, y, target_x, target_y);
        if (y > target_y) {
            direction = turn_towards_point(direction, x, y, target_x, target_y, ts);
        }
        if (y < target_y) {
            direction = turn_towards_point(direction, x, y, target_x, target_y, ts);
        }
        if (speed > 0) {
            speed -= speed_down;
        }

        if ((direction - point_direction(x, y, target_x, target_y) <= 2) && (direction - point_direction(x, y, target_x, target_y) >= -2)) {
            if (paction == "turn") {
                paction = "move";
            }
            if (paction == "attack_turn") {
                paction = "attack_move";
            }
        }
    }

    if ((paction != "move") && (paction != "turn") && (paction != "attack_move") && (paction != "attack_turn")) {
        if (action == "attack") {
            if ((dist > o_dist) && (speed < max_speed)) {
                speed += speed_up;
            }
            if ((dist < o_dist) && (speed > 0)) {
                speed -= speed_down;
            }
        }
        if (action == "broadside") {
            if ((dist > o_dist) && (speed < max_speed)) {
                speed += speed_up;
            }
            if ((dist < o_dist) && (speed > 0)) {
                speed -= speed_down;
            }
        }
        if (action == "flank") {
            // flank here
            if ((dist > o_dist) && (speed < max_speed)) {
                speed += speed_up;
            }
            if ((dist < o_dist) && (speed > 0)) {
                speed -= speed_down;
            }
        }
    }
    if ((paction == "move") || (paction == "attack_move")) {
        direction = turn_towards_point(direction, x, y, target_x, target_y, ts / 2);
        dist = point_distance(x, y, target_x, target_y);
        if (y > target_y) {
            direction = turn_towards_point(direction, x, y, target_x, target_y, ts);
        }
        if (y < target_y) {
            direction = turn_towards_point(direction, x, y, target_x, target_y, ts);
        }

        if ((paction == "attack_move") && instance_exists(obj_en_ship)) {
            if (!instance_exists(target)) {
                target = instance_nearest(x, y, obj_en_ship);
            }
            dist = point_distance(x, y, target.x, target.y);
            if (dist <= o_dist) {
                paction = "";
                action = "attack";
            }
        }

        if ((dist > 20) && (speed < max_speed)) {
            speed += speed_up;
        }
        if ((dist <= 20) && (speed > 0)) {
            paction = "";
            action = "attack";
        }
    }

    if (speed < 0) {
        speed = speed * 0.9;
    }
    if (turret_cool > 0) {
        turret_cool -= 1;
    }

    if ((turrets > 0) && instance_exists(obj_en_in) && (turret_cool == 0)) {
        dist = 9999;
        var targe = instance_nearest(x, y, obj_en_in);
        if (instance_exists(targe)) {
            dist = point_distance(x, y, targe.x, targe.y);
        }

        if ((dist > 64) && (dist < 300)) {
            var bull = instance_create(x, y, obj_p_round);
            bull.direction = point_direction(x, y, targe.x, targe.y);
            bull.speed = 20;
            bull.dam = 3;
            bull.image_xscale = 0.5;
            bull.image_yscale = 0.5;
            turret_cool = floor(60 / turrets);
            bull.direction += choose(random(3), 1 * -random(3));
        }
    }
    ship_shoot_weapons();
}

if (is_struct(shields)) {
    shields.step();
}

//Deploy boarding craft logic
if (instance_exists(obj_en_ship) && (boarders > 0) && (board_cooldown <= 0) && ((board_capital == true) || (board_frigate == true))) {
    for (var eh = 1; eh <= 2; eh++) {
        var te = 0;
        if ((eh == 1) && (board_capital == true)) {
            if (instance_exists(obj_en_capital)) {
                te = instance_nearest(x, y, obj_en_capital);
            }
        }
        if ((eh == 2) && (board_frigate == true)) {
            if (instance_exists(obj_en_cruiser)) {
                te = instance_nearest(x, y, obj_en_cruiser);
            }
        }
        if ((te != 0) && instance_exists(te)) {
            if (point_distance(x, y, te.x, te.y) <= 428) {
                create_boarding_craft(te);
            }
        }
    }
}
