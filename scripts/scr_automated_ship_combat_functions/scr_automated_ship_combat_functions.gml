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

/// @desc Returns the shortest maximum range among the broadside guns able to fire on a side.
/// @param {String} _side "left" or "right"
/// @returns {Real} Range in pixels, or 0 when the ship has no broadside guns on that side.
function ship_broadside_range(_side) {
    var _range = infinity;
    for (var i = 0; i < array_length(weapons); i++) {
        var _weapon = weapons[i];
        if (!is_struct(_weapon) || _weapon.melee || _weapon.bombard_value > 0) {
            continue;
        }
        if (_weapon.facing != _side && _weapon.facing != "most") {
            continue;
        }
        _range = min(_range, _weapon.range);
    }
    return (_range == infinity) ? 0 : _range;
}

/// @desc Finds the nearest hostile ship on the opposite side of the primary target.
/// @param {Id.Instance} _primary
/// @returns {Id.Instance} The secondary ship, or noone.
function find_opposite_broadside_ship(_primary) {
    var _types = [];
    if (ai_type == "player" || ai_type == "allies") {
        array_push(_types, obj_en_ship);
    } else {
        array_push(_types, obj_p_ship);
        array_push(_types, obj_al_ship);
    }

    var _primary_bearing = point_direction(x, y, _primary.x, _primary.y);
    var _ship_direction = direction;
    var _best_ship = noone;
    var _best_distance = infinity;

    for (var i = 0; i < array_length(_types); i++) {
        var _type = _types[i];
        with (_type) {
            if (id == _primary || hp <= 0 || x < -1000 || y < -1000) {
                continue;
            }
            var _distance = point_distance(other.x, other.y, x, y);
            if (_distance >= _best_distance) {
                continue;
            }
            var _bearing = point_direction(other.x, other.y, x, y);
            if (abs(angle_difference(_bearing, _ship_direction)) > 90) {
                continue;
            }
            if (abs(angle_difference(_primary_bearing, _bearing)) < 120) {
                continue;
            }
            _best_ship = id;
            _best_distance = _distance;
        }
    }
    return _best_ship;
}

/// @desc Builds a crossing waypoint between two ships so both broadsides can bear.
/// @param {Id.Instance} _primary
/// @param {Id.Instance} _secondary
/// @param {Real} _left_range
/// @param {Real} _right_range
/// @returns {Array<Real>|Bool} Waypoint, or false when the gap cannot be crossed in range.
function broadside_needle_waypoint(_primary, _secondary, _left_range, _right_range) {
    var _gap_x = _secondary.x - _primary.x;
    var _gap_y = _secondary.y - _primary.y;
    var _gap_sq = sqr(_gap_x) + sqr(_gap_y);
    if (_gap_sq <= 0) {
        return false;
    }

    var _gap = sqrt(_gap_sq);
    var _projection = ((x - _primary.x) * _gap_x + (y - _primary.y) * _gap_y) / _gap_sq;
    if (_projection <= 0.05 || _projection >= 0.95) {
        return false;
    }

    var _line_distance = abs((x - _primary.x) * _gap_y - (y - _primary.y) * _gap_x) / _gap;
    var _start_x = _primary.x + _gap_x * _projection;
    var _start_y = _primary.y + _gap_y * _projection;
    var _crossing_angle;
    if (_line_distance < 32) {
        var _gap_angle = point_direction(_primary.x, _primary.y, _secondary.x, _secondary.y);
        var _perp_right = _gap_angle + 90;
        var _perp_left = _gap_angle - 90;
        if (abs(angle_difference(direction, _perp_right)) <= abs(angle_difference(direction, _perp_left))) {
            _crossing_angle = _perp_right;
        } else {
            _crossing_angle = _perp_left;
        }
    } else {
        _crossing_angle = point_direction(x, y, _start_x, _start_y);
    }

    var _primary_bearing = point_direction(_start_x, _start_y, _primary.x, _primary.y);
    var _primary_on_right = angle_difference(_primary_bearing, _crossing_angle) >= 0;
    var _primary_range = _primary_on_right ? _right_range : _left_range;
    var _secondary_range = _primary_on_right ? _left_range : _right_range;

    var _t_min = max(0, 1 - (_secondary_range * 0.9) / _gap);
    var _t_max = min(1, (_primary_range * 0.9) / _gap);
    if (_t_min > _t_max) {
        return false;
    }

    var _t = clamp(_projection, _t_min, _t_max);
    var _needle_x = _primary.x + _gap_x * _t;
    var _needle_y = _primary.y + _gap_y * _t;

    if (_line_distance < 32) {
        return [
            x + lengthdir_x(240, _crossing_angle),
            y + lengthdir_y(240, _crossing_angle),
        ];
    }

    _crossing_angle = point_direction(x, y, _needle_x, _needle_y);
    return [
        _needle_x + lengthdir_x(240, _crossing_angle),
        _needle_y + lengthdir_y(240, _crossing_angle),
    ];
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
            combat_acceleration_control(broadside_orbit_speed);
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

    if (broadside_orbit_side == 0) {
        var _target_side = angle_difference(point_direction(x, y, target.x, target.y), direction);
        broadside_orbit_side = (_target_side >= 0) ? 1 : -1;
    }

    var _primary_side = (broadside_orbit_side > 0) ? "right" : "left";
    var _secondary_side = (broadside_orbit_side > 0) ? "left" : "right";
    var _primary_range = ship_broadside_range(_primary_side);
    var _secondary_range = ship_broadside_range(_secondary_side);

    // If only one side is armed, put the target on that side.
    if (_primary_range == 0 && _secondary_range > 0) {
        broadside_orbit_side *= -1;
        var _swap_side = _primary_side;
        _primary_side = _secondary_side;
        _secondary_side = _swap_side;
        var _swap_range = _primary_range;
        _primary_range = _secondary_range;
        _secondary_range = _swap_range;
    }

    if (_primary_range > 0 && _secondary_range > 0) {
        var _other_ship = find_opposite_broadside_ship(target);
        if (_other_ship != noone) {
            var _left_range = (_primary_side == "left") ? _primary_range : _secondary_range;
            var _right_range = (_primary_side == "right") ? _primary_range : _secondary_range;
            var _needle = broadside_needle_waypoint(target, _other_ship, _left_range, _right_range);
            if (_needle != false) {
                draw_targets = _needle;
                target_distance = point_distance(x, y, _needle[0], _needle[1]);
                closing_distance = 0;
                broadside_orbit_speed = ship_combat_cruise_speed() * 0.55;
                ship_combat_turn_towards(_needle[0], _needle[1]);
                return;
            }
        }
    }

    // Orbit the target at the shortest broadside range so every gun on the engaged side can bear.
    var _orbit_radius = max(160, _primary_range * 0.9);
    var _angle_from_target = point_direction(target.x, target.y, x, y);
    var _move_angle = _angle_from_target + (25 * broadside_orbit_side);

    var _target_x = target.x + lengthdir_x(_orbit_radius, _move_angle);
    var _target_y = target.y + lengthdir_y(_orbit_radius, _move_angle);

    // Keep the closing rate inside the ship's turn radius for the current orbit.
    var _turn_limited_speed = (ship_combat_turn_rate() * pi / 180) * point_distance(x, y, target.x, target.y);
    broadside_orbit_speed = min(ship_combat_cruise_speed() * 0.55, _turn_limited_speed);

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

function flank_direction_move() {
    var _relative_direction = angle_difference(point_direction(target.x, target.y, x, y), target.direction);
    ship_rear_approach(_relative_direction);
}

function avoid_ship_weapon(weapon, relative_direction) {
    var _avoid_angle = relative_direction > 0 ? target.direction + weapon.firing_arc : target.direction - weapon.firing_arc;
    var _target_x = x + lengthdir_x(weapon.range, _avoid_angle);
    var _target_y = y + lengthdir_y(weapon.range, _avoid_angle);
    draw_targets = [_target_x, _target_y];
    ship_combat_turn_towards(_target_x, _target_y);
}

function ship_rear_approach(relative_direction) {
    var _side = sign(relative_direction);
    if (_side == 0) {
        _side = 1;
    }
    var _attack_angle = target.direction + _side * clamp(abs(relative_direction), 120, 180);
    var _rear_distance = max(o_dist + 64, 160);
    var _target_lock = [
        target.x + lengthdir_x(_rear_distance, _attack_angle),
        target.y + lengthdir_y(_rear_distance, _attack_angle),
    ];
    draw_targets = _target_lock;
    ship_combat_turn_towards(_target_lock[0], _target_lock[1]);
    closing_distance = 0;
}

/// @desc Finds the target weapon currently covering this ship, front or broadside.
/// @param {Id.Instance} _target
/// @returns {Struct.ShipWeapon|Bool}
function find_threatening_weapon(_target) {
    if (!instance_exists(_target)) {
        return false;
    }

    var _bearing = point_direction(_target.x, _target.y, x, y);
    var _distance = point_distance(_target.x, _target.y, x, y);
    var _threat = false;

    for (var i = 0; i < array_length(_target.weapons); i++) {
        var _weapon = _target.weapons[i];
        if (!is_struct(_weapon) || _weapon.facing == "special") {
            continue;
        }
        if (_distance > _weapon.range || _distance < _weapon.minrange) {
            continue;
        }

        var _arc = (_weapon.facing == "most") ? 180 : _weapon.firing_arc;
        if (abs(angle_difference(_bearing, _weapon.weapon_direction())) > _arc) {
            continue;
        }

        if (_threat == false || _weapon.range > _threat.range) {
            _threat = _weapon;
        }
    }
    return _threat;
}

function get_out_of_weapon_firing_arc(weapon, weapon_owner) {
    var _mount_direction = weapon.weapon_direction();
    var _arc = (weapon.facing == "most") ? 180 : weapon.firing_arc;
    var _relative_direction = angle_difference(point_direction(weapon_owner.x, weapon_owner.y, x, y), _mount_direction);
    var _travel_direction = _relative_direction > 0 ? _mount_direction + _arc + 90 : _mount_direction - _arc - 90;
    var _target_lock = [
        x + lengthdir_x(1000, _travel_direction),
        y + lengthdir_y(1000, _travel_direction),
    ];
    ship_combat_turn_towards(_target_lock[0], _target_lock[1]);
    draw_targets = _target_lock;
}

function flank_behaviour() {
    if (target == noone || action != "flank") {
        return;
    }

    var _lines = get_lines_of_battle(self);
    if (is_struct(_lines)) {
        var _line_waypoint = _lines.flank_waypoint(self, target);
        if (_line_waypoint != false) {
            draw_targets = _line_waypoint;
            target_distance = point_distance(x, y, _line_waypoint[0], _line_waypoint[1]);
            closing_distance = 0;
            ship_combat_turn_towards(_line_waypoint[0], _line_waypoint[1]);
            return;
        }
    }

    if (under_fire) {
        default_target_movement();
        return;
    }

    var _threat_weapon = find_threatening_weapon(target);
    if (_threat_weapon != false) {
        get_out_of_weapon_firing_arc(_threat_weapon, target);
        return;
    }

    flank_direction_move();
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
