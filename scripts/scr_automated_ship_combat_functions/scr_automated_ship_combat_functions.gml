/// @returns {Array<Real>} Point on a circle around the supplied origin
function point_on_circle(start_x, start_y, radius, angle) {
    return [
        start_x + lengthdir_x(radius, angle),
        start_y + lengthdir_y(radius, angle),
    ];
}

/// @desc Finds the nearest valid enemy for the current ship instance.
function find_ship_combat_target(primary_target_type = obj_en_ship, secondary_target_type = -1) {
    var _best_target = noone;
    var _best_distance = infinity;

    var _types = [];
    array_push(_types, primary_target_type);
    if (secondary_target_type != -1) {
        array_push(_types, secondary_target_type);
    }

    for (var t = 0; t < array_length(_types); t++) {
        var _type = _types[t];
        with (_type) {
            if ((hp <= 0) || (x < -1000) || (y < -1000)) {
                continue;
            }
            var _distance = point_distance(other.x, other.y, x, y);
            if (_distance < _best_distance) {
                _best_target = self;
                _best_distance = _distance;
            }
        }
    }

    target = _best_target;
}

/// @returns {Real} Maximum turn per step for the current ship.
function ship_combat_turn_rate() {
    return turning_speed * turn_bonus;
}

/// @returns {Real} Cruise speed for the current ship after difficulty or mutation modifiers.
function ship_combat_cruise_speed() {
    return max_speed * speed_bonus;
}

/// @desc Turns the current ship towards a point without exceeding its turn rate.
function ship_combat_turn_towards(_target_x, _target_y) {
    direction = turn_towards_point(direction, x, y, _target_x, _target_y, ship_combat_turn_rate());
}

/// @desc Accelerates or decelerates towards a desired speed while respecting stopping distance.
/// @param {Real} _desired_speed
function combat_acceleration_control(_desired_speed = max_speed) {
    var _goal_x = target.x;
    var _goal_y = target.y;
    if (draw_targets != false) {
        _goal_x = draw_targets[0];
        _goal_y = draw_targets[1];
    }

    var _distance = point_distance(x, y, _goal_x, _goal_y);
    var _braking_distance = max(0, _distance - closing_distance);
    var _deceleration = max(speed_down, 0.0001);
    var _safe_speed = sqrt(2 * _deceleration * _braking_distance);
    var _target_speed = min(_desired_speed, _safe_speed);

    if (speed < _target_speed) {
        speed = min(_target_speed, speed + speed_up);
    } else if (speed > _target_speed) {
        speed = max(_target_speed, speed - speed_down);
    }
}

/// @desc Runs the AI steering and throttle for the current ship.
function ship_combat_movement_update() {
    if (!instance_exists(target)) {
        speed = max(0, speed - speed_down);
        return;
    }

    is_targeted();
    target_distance = point_distance(x, y, target.x, target.y) - max(sprite_get_width(sprite_index), sprite_get_height(sprite_index));
    draw_targets = false;
    closing_distance = o_dist;

    var _cruise_speed = ship_combat_cruise_speed();

    switch (action) {
        case "broadside":
            broadside_movement();
            combat_acceleration_control(_cruise_speed * 0.55);
            break;
        case "flank":
            flank_behaviour();
            combat_acceleration_control(_cruise_speed * 0.85);
            break;
        case "swoop":
            ship_combat_turn_towards(target.x, target.y);
            if (target_distance <= o_dist && collision_line(x, y, x + lengthdir_x(o_dist, direction), y + lengthdir_y(o_dist, direction), target.object_index, 0, 1)) {
                action = "attack";
            }
            if (target_distance < 300) {
                action = "bank";
            }
            combat_acceleration_control(_cruise_speed * 0.8);
            break;
        case "bank":
            ship_combat_turn_towards(room_width, room_height / 2);
            if (target_distance > 700) {
                action = "attack";
            }
            combat_acceleration_control(_cruise_speed);
            break;
        default:
            default_target_movement();
            combat_acceleration_control(_cruise_speed);
            break;
    }
}

/// @desc Handles player-issued turn and move orders using the same physics as AI movement.
function ship_combat_manual_movement() {
    var _cruise_speed = ship_combat_cruise_speed();

    if (paction == "turn" || paction == "attack_turn") {
        ship_combat_turn_towards(target_x, target_y);
        target_distance = point_distance(x, y, target_x, target_y);

        if (speed > 0) {
            speed = max(0, speed - speed_down);
        }

        if (abs(angle_difference(direction, point_direction(x, y, target_x, target_y))) <= 2) {
            if (paction == "turn") {
                paction = "move";
            }
            if (paction == "attack_turn") {
                paction = "attack_move";
            }
        }
    }

    if (paction == "move" || paction == "attack_move") {
        ship_combat_turn_towards(target_x, target_y);
        target_distance = point_distance(x, y, target_x, target_y);

        if (paction == "attack_move" && instance_exists(target)) {
            target_distance = point_distance(x, y, target.x, target.y);
            if (target_distance <= o_dist) {
                paction = "";
                action = "attack";
            }
        }

        if (target_distance > 20) {
            var _safe_speed = min(_cruise_speed, sqrt(2 * speed_down * target_distance));
            if (speed < _safe_speed) {
                speed = min(_safe_speed, speed + speed_up);
            } else if (speed > _safe_speed) {
                speed = max(_safe_speed, speed - speed_down);
            }
        } else {
            if (speed > 0) {
                speed = max(0, speed - speed_down);
            }
            paction = "";
            action = "attack";
        }
    }
}

function ideal_broadside() {
    if (action != "broadside" || target == noone) {
        return;
    }

    var _orbit_radius = max(160, o_dist + 64);
    var _rear_angle = target.direction + 180;
    if (broadside_orbit_side == 0) {
        var _relative_angle = angle_difference(point_direction(target.x, target.y, x, y), _rear_angle);
        broadside_orbit_side = (_relative_angle >= 0) ? 1 : -1;
    }
    var _orbit_side = broadside_orbit_side;

    var _center_x = target.x + lengthdir_x(_orbit_radius * 0.35, _rear_angle);
    var _center_y = target.y + lengthdir_y(_orbit_radius * 0.35, _rear_angle);
    var _angle_from_center = point_direction(_center_x, _center_y, x, y);
    var _move_angle = _angle_from_center + (25 * _orbit_side);

    var _target_x = _center_x + lengthdir_x(_orbit_radius, _move_angle);
    var _target_y = _center_y + lengthdir_y(_orbit_radius, _move_angle);

    draw_targets = [_target_x, _target_y];
    target_distance = point_distance(x, y, _target_x, _target_y) - max(sprite_get_width(sprite_index), sprite_get_height(sprite_index));
    closing_distance = 0;
    ship_combat_turn_towards(_target_x, _target_y);
}

function broadside_movement() {
    ideal_broadside();
}

function return_longest_range_weapon(_weapons, facing = "none") {
    var _weapon = false;
    for (var i = 0; i < array_length(_weapons); i++) {
        if (!is_struct(_weapons[i])) {
            continue;
        }
        if (facing != "none" && _weapons[i].facing != facing) {
            continue;
        }
        if (_weapon == false || _weapons[i].range > _weapon.range) {
            _weapon = _weapons[i];
        }
    }
    return _weapon;
}

function flank_direction_move(main_weapon = false) {
    var _relative_direction = angle_difference(point_direction(target.x, target.y, x, y), target.direction);
    if (abs(_relative_direction) < 105) {
        if (main_weapon == false) {
            ship_rear_approach(_relative_direction);
        } else if (point_distance(x, y, target.x, target.y) < (main_weapon.range * 2) && abs(_relative_direction) <= main_weapon.firing_arc) {
            avoid_ship_weapon(main_weapon, _relative_direction);
        } else {
            ship_rear_approach(_relative_direction);
        }
    } else {
        default_target_movement();
    }
}

function avoid_ship_weapon(weapon, relative_direction) {
    var _avoid_angle = relative_direction > 0 ? target.direction + weapon.firing_arc : target.direction - weapon.firing_arc;
    var _target_x = x + lengthdir_x(weapon.range, _avoid_angle);
    var _target_y = y + lengthdir_y(weapon.range, _avoid_angle);
    draw_targets = [_target_x, _target_y];
    ship_combat_turn_towards(_target_x, _target_y);
}

function ship_rear_approach(relative_direction) {
    var _attack_angle = target.direction + (relative_direction > 0 ? 105 : -105);
    if (_attack_angle > 360) {
        _attack_angle -= 360;
    } else if (_attack_angle < 0) {
        _attack_angle += 360;
    }
    var _flank_margin = closing_distance * 2;
    var _target_lock = [
        target.x + lengthdir_x(_flank_margin, _attack_angle),
        target.y + lengthdir_y(_flank_margin, _attack_angle),
    ];
    draw_targets = _target_lock;
    ship_combat_turn_towards(_target_lock[0], _target_lock[1]);
    closing_distance = 0;
}

function get_out_of_weapon_firing_arc(weapon, weapon_owner) {
    var _relative_direction = angle_difference(point_direction(weapon_owner.x, weapon_owner.y, x, y), weapon_owner.direction);
    var _travel_direction = _relative_direction > 0 ? weapon_owner.direction + weapon.firing_arc + 90 : weapon_owner.direction - weapon.firing_arc - 90;
    var _target_lock = [
        x + lengthdir_x(1000, _travel_direction),
        y + lengthdir_y(1000, _travel_direction),
    ];
    ship_combat_turn_towards(_target_lock[0], _target_lock[1]);
    draw_targets = _target_lock;
}

function flank_behaviour() {
    var _normal_target = false;
    if (target != noone && action == "flank") {
        var _target_main_weapon = return_longest_range_weapon(target.weapons, "front");
        if (!under_fire) {
            if (!_target_main_weapon) {
                flank_direction_move();
            } else {
                var _relative_direction = angle_difference(point_direction(target.x, target.y, x, y), target.direction);
                if (abs(_relative_direction) <= _target_main_weapon.firing_arc) {
                    get_out_of_weapon_firing_arc(_target_main_weapon, target);
                } else {
                    flank_direction_move();
                }
            }
        } else {
            _normal_target = true;
        }
    }
    if (_normal_target) {
        default_target_movement();
    }
}

function default_target_movement() {
    if (target == noone) {
        return;
    }
    target_distance = point_distance(x, y, target.x, target.y) - max(sprite_get_width(sprite_index), sprite_get_height(sprite_index));
    ship_combat_turn_towards(target.x, target.y);
}

function destroy_ship_and_leave_husk() {
    image_alpha = 0.5;

    if (ai_type == "player" || owner != eFACTION.TYRANIDS) {
        var _husk = instance_create(x, y, obj_en_husk);
        _husk.sprite_index = sprite_index;
        _husk.direction = direction;
        _husk.image_angle = image_angle;
        _husk.depth = depth;
        _husk.image_speed = 0;
        repeat (choose(4, 5, 6)) {
            var _explosion = instance_create(x, y, obj_explosion);
            _explosion.image_xscale = 0.5;
            _explosion.image_yscale = 0.5;
            _explosion.x += random_range(sprite_width * 0.25, sprite_width * -0.25);
            _explosion.y += random_range(sprite_width * 0.25, sprite_width * -0.25);
        }
    } else {
        effect_create_above(ef_firework, x, y, 1, c_purple);
    }
    instance_destroy();
}

/// @desc Draws an arc of an ellipse (GMLscripts.com implementation).
function draw_arc(x1, y1, x2, y2, x3, y3, x4, y4, precision = 24) {
    if (precision == 0) {
        precision = 24;
    }
    var _resolution = 360 / min(max(4, 4 * (precision div 4)), 64);
    var _xm = (x1 + x2) / 2;
    var _ym = (y1 + y2) / 2;
    var _xr = abs(x2 - x1) / 2;
    var _yr = abs(y2 - y1) / 2;
    var _ratio = (_xr > 0) ? _yr / _xr : 0;
    var _start_angle = point_direction(0, 0, (x3 - _xm) * _ratio, y3 - _ym);
    var _end_angle = point_direction(0, 0, (x4 - _xm) * _ratio, y4 - _ym);
    if (_end_angle < _start_angle) {
        _end_angle += 360;
    }

    draw_primitive_begin(pr_linestrip);
    draw_vertex(_xm + lengthdir_x(_xr, _start_angle), _ym + lengthdir_y(_yr, _start_angle));
    for (var angle = _resolution * ((_start_angle div _resolution) + 1); angle < _end_angle; angle += _resolution) {
        draw_vertex(_xm + lengthdir_x(_xr, angle), _ym + lengthdir_y(_yr, angle));
    }
    draw_vertex(_xm + lengthdir_x(_xr, _end_angle), _ym + lengthdir_y(_yr, _end_angle));
    draw_primitive_end();
}

function is_targeted() {
    under_fire = false;
    for (var i = array_length(bullets_for) - 1; i >= 0; i--) {
        var _bullet = bullets_for[i];
        if (!instance_exists(_bullet)) {
            array_delete(bullets_for, i, 1);
        } else {
            under_fire = true;
            break;
        }
    }
}

function ship_shoot_weapons() {
    for (var i = 0; i < array_length(weapons); i++) {
        var _weapon = weapons[i];
        if (!is_struct(_weapon)) {
            continue;
        }
        _weapon.find_target();
        _weapon.fire();
    }
}
