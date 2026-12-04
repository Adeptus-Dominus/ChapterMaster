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

function combat_acceleration_control() {
    var _travel_distance = draw_targets == false ? target_distance : point_distance(x, y, draw_targets[0], draw_targets[1]);
    if (start_slowing_telemetry(_travel_distance, speed_down)) {
        speed -= speed_down;
    } else {
        speed += speed_up;
    }
}

function ideal_broadside() {
    if (action == "broadside" && target != noone) {
        var _enemy_points_left = 0;
        var _enemy_points_right = 0;
        var _ship_x = x;
        var _ship_y = y;
        with (obj_en_ship) {
            var _relative_direction = point_direction(_ship_x, _ship_y, x, y);
            if (_relative_direction > 270) {
                _enemy_points_right += size;
            } else if (_relative_direction < 90) {
                _enemy_points_left += size;
            }
        }
        var _break_direction = (_enemy_points_right > _enemy_points_left) ? 90 : 270;
        draw_targets = point_on_circle(target.x, target.y, 450, _break_direction);
        ship_turn_towards_point(draw_targets[0], draw_targets[1]);
    }
}

function broadside_movement() {
    if (target == noone || action != "broadside" || target_distance <= closing_distance) {
        return;
    }
    var _target_x = target.x + lengthdir_x(64, target.direction - 180);
    if (y >= target.y) {
        target_distance = point_distance(x, y, _target_x, target.y + lengthdir_y(128, target.direction - 90)) - max(sprite_get_width(sprite_index), sprite_get_height(sprite_index));
        if (target_distance > closing_distance) {
            direction = turn_towards_point(direction, x + lengthdir_x(64, target.direction - 180), y, target.x, target.y + lengthdir_y(128, target.direction - 90), 0.2);
        }
    } else {
        target_distance = point_distance(x, y, _target_x, target.y + lengthdir_y(128, target.direction + 90)) - max(sprite_get_width(sprite_index), sprite_get_height(sprite_index));
        if (target_distance > closing_distance) {
            direction = turn_towards_point(direction, x + lengthdir_x(64, target.direction - 180), y, target.x, target.y + lengthdir_y(128, target.direction + 90), 0.2);
        }
    }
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
    var _relative_direction = point_direction(target.x, target.y, x, y) - target.direction;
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
    ship_turn_towards_point(_target_x, _target_y);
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
    ship_turn_towards_point(_target_lock[0], _target_lock[1]);
    closing_distance = 0;
}

function get_out_of_weapon_firing_arc(weapon, weapon_owner) {
    var _relative_direction = point_direction(weapon_owner.x, weapon_owner.y, x, y) - weapon_owner.direction;
    var _travel_direction = _relative_direction > 0 ? weapon_owner.direction + weapon.firing_arc + 90 : weapon_owner.direction - weapon.firing_arc - 90;
    var _target_lock = [
        x + lengthdir_x(1000, _travel_direction),
        y + lengthdir_y(1000, _travel_direction),
    ];
    ship_turn_towards_point(_target_lock[0], _target_lock[1]);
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
                var _relative_direction = point_direction(target.x, target.y, x, y) - target.direction;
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
    if (y >= target.y) {
        target_distance = point_distance(x, y, target.x + lengthdir_x(64, target.direction - 180), target.y + lengthdir_y(128, target.direction - 90)) - max(sprite_get_width(sprite_index), sprite_get_height(sprite_index));
    } else {
        target_distance = point_distance(x, y, target.x + lengthdir_x(64, target.direction - 180), target.y + lengthdir_y(128, target.direction + 90)) - max(sprite_get_width(sprite_index), sprite_get_height(sprite_index));
    }

    if (target_distance > closing_distance) {
        direction = turn_towards_point(direction, x, y, target.x, target.y, turning_speed);
    }
}

function start_slowing_telemetry(distance_to_target, deceleration) {
    if (speed <= 0) {
        return false;
    }
    var _time_to_stop = speed / deceleration;
    var _distance_travelled_while_slowing = (speed * _time_to_stop) + (0.5 * deceleration * sqr(_time_to_stop));
    return (distance_to_target - _distance_travelled_while_slowing) < closing_distance;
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
