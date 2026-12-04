global.ship_weapon_defaults = {
    range: 600,
    facing: "front",
    cooldown: 30,
    minrange: 0,
    dam: 0,
    firing_arc: 12.5,
    ship: 0,
    ammo: -1,
    bullet_speed: 20,
    bullet_obj: obj_en_round,
    img: spr_round,
    damage_type: "full",
    draw_scale: 0.75,
    barrel_count: 1,
    melee: false,
    accuracy: 98,
    condition: "fully_functional",
    explosion_sprite: spr_explosion,
    bombard_value: 0,
    size: 2,
};

/// @desc Short-lived animated explosion owned by obj_fleet.
function ShipWeaponExplosion(_explosion_sprite, _x, _y, _scale = 1) constructor {
    x = _x;
    y = _y;
    scale = _scale;
    bang_sprite = _explosion_sprite;
    animation_frames = sprite_get_number(bang_sprite);
    current_index = 0;

    static draw = function() {
        draw_sprite_ext(bang_sprite, floor(current_index), x, y, scale / 2, scale / 2, 0, c_white, 1);
        current_index += 0.2;
        return floor(current_index) < animation_frames;
    };

    if (instance_exists(obj_fleet)) {
        array_push(obj_fleet.explosions, self);
    }
}

/// @desc A ship-mounted weapon. Stats come from the global weapon table, then overrides.
function ShipWeapon(_weapon_name, _override_data = {}) constructor {
    move_data_to_current_scope(global.ship_weapon_defaults, false);
    if (struct_exists(global.ship_weapons_stats, _weapon_name)) {
        move_data_to_current_scope(global.ship_weapons_stats[$ _weapon_name]);
    }
    move_data_to_current_scope(_override_data);

    name = _weapon_name;
    cooldown_timer = 0;
    target = noone;
    slot = false;

    /// @returns {Real}
    static weapon_direction = function() {
        if (!instance_exists(ship)) {
            return 0;
        }
        var _facing = facing;
        with (ship) {
            return facing_weapon_angle(_facing);
        }
    };

    static create_projectile = function() {
        if (!instance_exists(ship) || !instance_exists(target)) {
            return;
        }

        var _bullet_obj = bullet_obj;
        if (_bullet_obj == obj_en_round) {
            if (ship.ai_type == "player") {
                _bullet_obj = obj_p_round;
            } else if (ship.ai_type == "allies") {
                _bullet_obj = obj_al_round;
            }
        }

        var _direction = point_direction(x, y, target.x, target.y);
        if (accuracy < 100) {
            _direction += (100 - accuracy) * random_range(-0.5, 0.5);
        }

        var _perpendicular = _direction + 90;
        var _barrel_count = max(1, barrel_count);
        for (var i = 0; i < _barrel_count; i++) {
            var _offset = (i - ((_barrel_count - 1) / 2)) * 12;
            var _bullet_x = x + lengthdir_x(_offset, _perpendicular);
            var _bullet_y = y + lengthdir_y(_offset, _perpendicular);
            var _bullet = instance_create(_bullet_x, _bullet_y, _bullet_obj);
            _bullet.speed = bullet_speed;
            _bullet.dam = dam;
            _bullet.direction = _direction;
            _bullet.image_xscale = draw_scale;
            _bullet.image_yscale = draw_scale;
            _bullet.sprite_index = img;
            _bullet.explosion_sprite = explosion_sprite;
            _bullet.target = target;
            _bullet.target_x = target.x;
            _bullet.target_y = target.y;
            if (variable_instance_exists(target, "bullets_for")) {
                array_push(target.bullets_for, _bullet.id);
            }
        }
    };

    static fire = function() {
        if (cooldown_timer > 0) {
            cooldown_timer--;
        }
        if (cooldown_timer > 0 || !instance_exists(target)) {
            return;
        }
        if (ammo != -1 && ammo <= 0) {
            return;
        }

        if (ammo > 0) {
            ammo--;
        }
        cooldown_timer = cooldown;

        if (facing == "special") {
            launch_flyers();
            return;
        }

        if (melee) {
            ship_take_damage(target, dam, ship.x, ship.y, explosion_sprite, draw_scale);
            return;
        }

        create_projectile();
    };

    static launch_flyers = function() {
        if (!instance_exists(ship)) {
            return;
        }
        var _flyer;
        if (ship.ai_type == "player") {
            _flyer = instance_create(ship.x, ship.y, obj_p_th);
        } else if (ship.ai_type == "allies") {
            _flyer = instance_create(ship.x, ship.y, obj_al_in);
            _flyer.owner = ship.owner;
        } else {
            _flyer = instance_create(ship.x, ship.y, obj_en_in);
            _flyer.owner = ship.owner;
        }
        _flyer.direction = ship.direction;
    };

    static calc_gun_position = function() {
        if (!instance_exists(ship)) {
            return;
        }
        if (struct_exists(self, "ship_position")) {
            var _ship_sprite = ship.sprite_index;
            var _x_offset = sprite_get_xoffset(_ship_sprite);
            var _y_offset = sprite_get_yoffset(_ship_sprite);
            var _distance = point_distance(_x_offset, _y_offset, ship_position[0], ship_position[1]);
            var _relative_direction = point_direction(_x_offset, _y_offset, ship_position[0], ship_position[1]);
            x = ship.x + lengthdir_x(_distance, ship.direction + _relative_direction);
            y = ship.y + lengthdir_y(_distance, ship.direction + _relative_direction);
        } else {
            x = ship.x;
            y = ship.y;
        }
    };

    static find_target = function() {
        if (!instance_exists(ship)) {
            return;
        }
        calc_gun_position();

        var _shoot_angle = weapon_direction();
        var _arc = (facing == "most" || facing == "special") ? 180 : firing_arc;
        var _weapon_range = range;
        var _weapon_minrange = minrange;
        var _gun_x = x;
        var _gun_y = y;
        var _best_target = noone;
        var _best_distance = infinity;

        var _target_types = [];
        if (ship.ai_type == "player" || ship.ai_type == "allies") {
            array_push(_target_types, obj_en_ship);
        } else {
            array_push(_target_types, obj_p_ship);
            array_push(_target_types, obj_al_ship);
        }

        for (var t = 0; t < array_length(_target_types); t++) {
            var _target_type = _target_types[t];
            with (_target_type) {
                if ((hp <= 0) || (x < -1000) || (y < -1000)) {
                    continue;
                }
                var _distance = point_distance(_gun_x, _gun_y, x, y);
                if (_distance > _weapon_range || _distance < _weapon_minrange || _distance >= _best_distance) {
                    continue;
                }
                var _relative_direction = point_direction(_gun_x, _gun_y, x, y);
                if (abs(angle_difference(_relative_direction, _shoot_angle)) <= _arc) {
                    _best_target = self;
                    _best_distance = _distance;
                }
            }
        }

        target = _best_target;
    };

    static draw_weapon_firing_arc = function(arc_col = CM_GREEN_COLOR) {
        if (!instance_exists(ship)) {
            return;
        }
        var _tangent_direction = weapon_direction();
        var _max_distance = range;
        calc_gun_position();

        var _arc = (facing == "most") ? 110 : firing_arc;
        draw_set_color(arc_col);

        var _start_x = x + lengthdir_x(_max_distance, _tangent_direction - _arc);
        var _start_y = y + lengthdir_y(_max_distance, _tangent_direction - _arc);
        var _end_x = x + lengthdir_x(_max_distance, _tangent_direction + _arc);
        var _end_y = y + lengthdir_y(_max_distance, _tangent_direction + _arc);

        draw_arc(x - _max_distance, y - _max_distance, x + _max_distance, y + _max_distance, _start_x, _start_y, _end_x, _end_y);
        draw_line(x, y, _start_x, _start_y);
        draw_line(x, y, _end_x, _end_y);

        if (minrange > 0) {
            draw_set_color(c_red);
            _start_x = x + lengthdir_x(minrange, _tangent_direction - _arc);
            _start_y = y + lengthdir_y(minrange, _tangent_direction - _arc);
            _end_x = x + lengthdir_x(minrange, _tangent_direction + _arc);
            _end_y = y + lengthdir_y(minrange, _tangent_direction + _arc);
            draw_arc(x - _max_distance, y - _max_distance, x + _max_distance, y + _max_distance, _start_x, _start_y, _end_x, _end_y);
            draw_line(x, y, _start_x, _start_y);
            draw_line(x, y, _end_x, _end_y);
        }
    };

    /// @returns {Struct} Plain struct without methods or instance references
    static to_data = function() {
        var _data = {};
        var _names = struct_get_names(self);
        for (var i = 0; i < array_length(_names); i++) {
            var _name = _names[i];
            var _value = self[$ _name];
            if (is_method(_value) || _name == "ship" || _name == "target" || _name == "slot") {
                continue;
            }
            _data[$ _name] = variable_clone(_value);
        }
        return _data;
    };
}

/// @desc Adds a weapon to the current ship instance or ShipStruct.
function add_weapon_to_ship(_weapon_name, _override_data = {}) {
    if (instance_exists(obj_fleet) && !is_struct(self)) {
        _override_data.ship = id;
    }
    var _weapon = new ShipWeapon(_weapon_name, _override_data);
    array_push(weapons, _weapon);
    return _weapon;
}

/// @desc Spare weapons available to the chapter. These are used when re-equipping docked ships.
/// @returns {Struct}
function default_ship_weapon_inventory() {
    return {
        "Macro Cannon": 12,
        "Weapons Battery": 4,
        "Light Weapons Battery": 4,
        "Torpedoes": 4,
        "Bombardment Cannons": 2,
        "Macro Bombardment Cannons": 1,
        "Lance Battery": 2,
        "Plasma Cannon": 1,
        "Nova Cannon": 1,
        "Thunderhawk Launch Bays": 1,
    };
}

function initialise_ship_weapon_inventory() {
    obj_ini.ship_weapon_inventory = default_ship_weapon_inventory();
}

/// @param {String} weapon_name
/// @returns {Real}
function ship_weapon_inventory_count(weapon_name) {
    if (!struct_exists(obj_ini.ship_weapon_inventory, weapon_name)) {
        return 0;
    }
    return obj_ini.ship_weapon_inventory[$ weapon_name];
}

/// @param {String} weapon_name
/// @param {Real} count
function ship_weapon_inventory_add(weapon_name, count = 1) {
    obj_ini.ship_weapon_inventory[$ weapon_name] = ship_weapon_inventory_count(weapon_name) + count;
}

/// @param {String} weapon_name
/// @param {Real} count
/// @returns {Bool}
function ship_weapon_inventory_has(weapon_name, count = 1) {
    return ship_weapon_inventory_count(weapon_name) >= count;
}

/// @param {String} weapon_name
/// @param {Real} count
/// @returns {Bool}
function ship_weapon_inventory_remove(weapon_name, count = 1) {
    var _current = ship_weapon_inventory_count(weapon_name);
    if (_current < count) {
        return false;
    }
    obj_ini.ship_weapon_inventory[$ weapon_name] = _current - count;
    return true;
}

/// @param {String} weapon_name
/// @returns {Real}
function ship_weapon_inventory_weapon_size(weapon_name) {
    if (struct_exists(global.ship_weapons_stats, weapon_name)) {
        var _weapon_data = global.ship_weapons_stats[$ weapon_name];
        if (struct_exists(_weapon_data, "size")) {
            return _weapon_data.size;
        }
    }
    return global.ship_weapon_defaults.size;
}

/// @param {Real} slot_size
/// @returns {Array<String>}
function ship_weapon_inventory_list(slot_size = 99) {
    var _weapon_names = struct_get_names(obj_ini.ship_weapon_inventory);
    var _available = [];
    for (var i = 0; i < array_length(_weapon_names); i++) {
        var _weapon_name = _weapon_names[i];
        if (ship_weapon_inventory_count(_weapon_name) <= 0) {
            continue;
        }
        if (ship_weapon_inventory_weapon_size(_weapon_name) > slot_size) {
            continue;
        }
        array_push(_available, _weapon_name);
    }
    return _available;
}

/// @desc Applies damage from a projectile or melee weapon to a ship instance.
function ship_take_damage(_ship, _damage, _source_x, _source_y, _explosion_sprite = spr_explosion, _scale = 1) {
    if (!instance_exists(_ship)) {
        return;
    }

    var _shield = _ship.shields;
    if (is_struct(_shield) && _shield.active()) {
        _shield.take_damage(_damage);
    } else {
        var _relative_direction = point_direction(_ship.x, _ship.y, _source_x, _source_y);
        var _armour = _ship.front_armour;
        if ((_relative_direction > 135) && (_relative_direction < 225)) {
            _armour = _ship.rear_armour;
        } else if ((_relative_direction <= 135) && (_relative_direction >= 45)) {
            _armour = _ship.side_armour;
        } else if ((_relative_direction <= 315) && (_relative_direction >= 225)) {
            _armour = _ship.side_armour;
        }

        if (_armour < _damage) {
            _ship.hp -= (_damage - _armour);
        } else {
            _ship.hp -= 1;
        }
    }

    if (instance_exists(obj_fleet)) {
        new ShipWeaponExplosion(_explosion_sprite, _source_x, _source_y, _scale);
    }
}

function round_collision_with_ship() {
    var _explosion = variable_instance_exists(self, "explosion_sprite") ? explosion_sprite : spr_explosion;
    ship_take_damage(other, dam, x, y, _explosion, image_xscale);
    instance_destroy();
}

function round_step_logic() {
    image_angle = direction;

    if ((x < -1000) || (x > room_width + 1000) || (y < -1000) || (y > room_height + 1000)) {
        instance_destroy();
        return;
    }

    if (dam > 4) {
        return;
    }

    var _explosion = variable_instance_exists(self, "explosion_sprite") ? explosion_sprite : spr_explosion;

    if (object_index == obj_en_round) {
        if (instance_exists(obj_p_small)) {
            var _target = instance_nearest(x, y, obj_p_small);
            if (point_distance(x, y, _target.x, _target.y) < 6) {
                _target.hp -= (dam - 1);
                new ShipWeaponExplosion(_explosion, x, y, image_xscale);
            }
        }
        if (instance_exists(obj_al_in)) {
            _target = instance_nearest(x, y, obj_al_in);
            if (point_distance(x, y, _target.x, _target.y) < 6) {
                _target.hp -= (dam - 1);
                new ShipWeaponExplosion(_explosion, x, y, image_xscale);
            }
        }
    } else {
        if (instance_exists(obj_en_in)) {
            _target = instance_nearest(x, y, obj_en_in);
            if (point_distance(x, y, _target.x, _target.y) < 6) {
                _target.hp -= (dam - 1);
                new ShipWeaponExplosion(_explosion, x, y, image_xscale);
                instance_destroy();
            }
        }
    }
}
