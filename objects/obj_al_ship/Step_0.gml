// Manages space combat, checks if ships are destroyed and does the targeting and pointing of the ship
image_angle = direction;

if (obj_fleet.start != 5) {
    exit;
}
// Need to every couple of seconds check this
// with obj_en_ship if not big then disable, check nearest, and activate once more
if (instance_exists(obj_en_ship)) {
    target = instance_nearest(x, y, obj_en_ship);
}
if (!instance_exists(target)) {
    exit;
}

if (is_struct(shields)) {
    shields.step();
}

var bull = noone;
var ok = 0;
var targe = noone;
var dist = 9999;
var front = 0;
var right = 0;
var left = 0;
var rear = 0;
var facing = "";
var ammo = 0;
var range = 0;
var dam = 0;
o_dist = 0;
var gud = 0;

if (owner != eFACTION.ELDAR) {
    if ((class == "Daemon") && (image_alpha < 1)) {
        image_alpha += 0.006;
    }

    // Check if ship is destroyed
    if (hp <= 0) {
        for (var wh = 1; wh <= 5; wh++) {
            if (obj_fleet.enemy[wh] == owner) {
                gud = wh;
            }
        }

        if ((class == "Gorbag's Revenge" || (class == "Dethdeala") || (class == "Kroolboy") || (class == "Desecrator")) || (class == "Custodian")) {
            obj_fleet.en_capital_lost[gud] += 1;
        } else if ((class == "Battlekroozer") || (class == "Daemon") || (class == "Avenger Class Grand Cruiser") || (class == "Carnage") || (class == "Emissary") || (class == "Protector")) {
            obj_fleet.en_frigate_lost[gud] += 1;
        } else if ((class == "Ravager") || (class == "Iconoclast") || (class == "Warden") || (class == "Castellan")) {
            obj_fleet.en_escort_lost[gud] += 1;
        } else if (class == "Leviathan") {
            obj_fleet.en_capital_lost[gud] += 1;
        } else if (class == "Razorfiend") {
            obj_fleet.en_frigate_lost[gud] += 1;
        } else if ((class == "Stalker") || (class == "Prowler") || (class == "Sword Class Frigate")) {
            obj_fleet.en_escort_lost[gud] += 1;
        }

        image_alpha = 0.5;

        if (owner != eFACTION.TYRANIDS) {
            var husk = instance_create(x, y, obj_en_husk);
            husk.sprite_index = sprite_index;
            husk.direction = direction;
            husk.image_angle = image_angle;
            husk.depth = depth;
            husk.image_speed = 0;
            for (var i = 0; i < choose(4, 5, 6); i++) {
                var explo = instance_create(x, y, obj_explosion);
                explo.image_xscale = 0.5;
                explo.image_yscale = 0.5;
                explo.x += random_range(sprite_width * 0.25, sprite_width * -0.25);
                explo.y += random_range(sprite_width * 0.25, sprite_width * -0.25);
            }
        }
        if (owner == eFACTION.TYRANIDS) {
            effect_create_depth(depth - 1, ef_firework, x, y, 1, c_purple);
        }
        instance_destroy();
    }
    // While ship is alive, attack
    if ((hp > 0) && instance_exists(obj_en_ship)) {
        // TODO on another PR we need to redo how combat works, currently its just "attack" perhaps we can have more precise choise based AI with
        // simpler patterns?
        if (class == "Apocalypse Class Battleship") {
            o_dist = 500;
            action = "attack";
        }
        if (class == "Nemesis Class Fleet Carrier") {
            o_dist = 1000;
            action = "attack";
        }
        if (class == "Leviathan") {
            o_dist = 160;
            action = "attack";
        }
        if ((class == "Battle Barge") || (class == "Custodian")) {
            o_dist = 300;
            action = "attack";
        }
        if (class == "Desecrator") {
            o_dist = 300;
            action = "attack";
        }
        if (class == "Razorfiend") {
            o_dist = 100;
            action = "attack";
        }
        if ((class == "Dethdeala") || (class == "Protector") || (class == "Emissary")) {
            o_dist = 200;
            action = "attack";
        }
        if (class == "Gorbag's Revenge") {
            o_dist = 200;
            action = "attack";
        }
        if ((class == "Kroolboy") || (class == "Slamblasta")) {
            o_dist = 200;
            action = "attack";
        }
        if (class == "Battlekroozer") {
            o_dist = 200;
            action = "attack";
        }
        if ((class == "Avenger") || (class == "Carnage") || (class == "Daemon")) {
            o_dist = 200;
            action = "attack";
        }
        if ((class == "Ravager") || (class == "Iconoclast") || (class == "Castellan") || (class == "Warden")) {
            o_dist = 300;
            action = "attack";
        }
        if ((class == "Stalker") || (class == "Sword Class Frigate")) {
            o_dist = 100;
            action = "attack";
        }
        if (class == "Prowler") {
            o_dist = 100;
            action = "attack";
        }
        if (class == "Avenger Class Grand Cruiser") {
            o_dist = 48;
            action = "broadside";
        }
        if (size == 1) {
            action = "flank";
        }
        // if (class!="big") then flank!!!!

        ship_combat_movement_update();

        // Weapon reloads
        if (turret_cool > 0) {
            turret_cool -= 1;
        }

        dist = 9999;
        // Turret targetting
        if ((turrets > 0) && instance_exists(obj_en_in) && (turret_cool == 0)) {
            targe = instance_nearest(x, y, obj_en_in);
            if (instance_exists(targe)) {
                dist = point_distance(x, y, targe.x, targe.y);
            }
            if ((dist > 64) && (dist < 300)) {
                bull = instance_create(x, y, obj_al_round);
                bull.direction = point_direction(x, y, targe.x, targe.y);
                if (owner == eFACTION.TYRANIDS) {
                    bull.sprite_index = spr_glob;
                }
                bull.speed = 20;
                bull.dam = 3;
                bull.image_xscale = 0.5;
                bull.image_yscale = 0.5;
                turret_cool = floor(60 / turrets);
                bull.direction += choose(random(10), 1 * -random(10));
            }
        }
        dist = 9999;

        // TODO we could implement facing with stronger shields or other stuff
        front = 0;
        right = 0;
        left = 0;
        rear = 0;

        target_l = instance_nearest(x + lengthdir_x(64, direction + 90), y + lengthdir_y(64, direction + 90), obj_en_ship);
        target_r = instance_nearest(x + lengthdir_x(64, direction + 270), y + lengthdir_y(64, direction + 270), obj_en_ship);

        if (collision_line(x, y, x + lengthdir_x(2000, direction), y + lengthdir_y(2000, direction), obj_en_ship, 0, 1)) {
            front = 1;
        }

        ship_shoot_weapons();
    }
}
// Checks if the enemy fleet is Eldar
if (owner == eFACTION.ELDAR) {
    if (hp <= 0) {
        for (var wh = 1; wh <= 5; wh++) {
            if (obj_fleet.enemy[wh] == owner) {
                gud = wh;
            }
        }

        if (class == "Void Stalker") {
            obj_fleet.en_capital_lost[gud] += 1;
        }
        if (class == "Shadow Class") {
            obj_fleet.en_frigate_lost[gud] += 1;
        }
        if ((class == "Hellebore") || (class == "Aconite")) {
            obj_fleet.en_escort_lost[gud] += 1;
        }

        image_alpha = 0.5;

        var husk = instance_create(x, y, obj_en_husk);
        husk.sprite_index = sprite_index;
        husk.direction = direction;
        husk.image_angle = image_angle;
        husk.depth = depth;
        husk.image_speed = 0;

        for (var i = 0; i < choose(4, 5, 6); i++) {
            var explo = instance_create(x, y, obj_explosion);
            explo.image_xscale = 0.5;
            explo.image_yscale = 0.5;
            explo.x += random_range(sprite_width * 0.25, sprite_width * -0.25);
            explo.y += random_range(sprite_width * 0.25, sprite_width * -0.25);
        }
        instance_destroy();
    }
    if ((hp > 0) && instance_exists(obj_en_ship)) {
        if (class == "Void Stalker") {
            o_dist = 300;
            action = "swoop";
        }
        if (class == "Shadow Class") {
            o_dist = 200;
            action = "swoop";
        }
        if ((class == "Hellebore") || (class == "Aconite")) {
            o_dist = 200;
            action = "swoop";
        }

        ship_combat_movement_update();

        if ((y < -2000) || (y > room_height + 2000) || (x < -2000) || (x > room_width + 2000)) {
            hp = -50;
        }
        if (turret_cool > 0) {
            turret_cool -= 1;
        }

        dist = 9999;

        if ((turrets > 0) && instance_exists(obj_en_in) && (turret_cool == 0)) {
            targe = instance_nearest(x, y, obj_en_in);
            if (instance_exists(targe)) {
                dist = point_distance(x, y, targe.x, targe.y);
            }

            if ((dist > 64) && (dist < 300)) {
                bull = instance_create(x, y, obj_al_round);
                bull.direction = point_direction(x, y, targe.x, targe.y);
                if (owner == eFACTION.TYRANIDS) {
                    bull.sprite_index = spr_glob;
                }
                if ((owner == eFACTION.TAU) || (owner == eFACTION.ELDAR)) {
                    bull.sprite_index = spr_pulse;
                }
                bull.speed = 20;
                bull.dam = 3;
                bull.image_xscale = 0.5;
                bull.image_yscale = 0.5;
                turret_cool = floor(60 / turrets);
                bull.direction += choose(random(10), 1 * -random(10));
            }
        }
        dist = 9999;

        front = 0;
        right = 0;
        left = 0;
        rear = 0;

        target_l = instance_nearest(x + lengthdir_x(64, direction + 90), y + lengthdir_y(64, direction + 90), obj_en_ship);
        target_r = instance_nearest(x + lengthdir_x(64, direction + 270), y + lengthdir_y(64, direction + 270), obj_en_ship);

        if (collision_line(x, y, x + lengthdir_x(2000, direction), y + lengthdir_y(2000, direction), obj_en_ship, 0, 1)) {
            front = 1;
        }

        ship_shoot_weapons();
    }
}
