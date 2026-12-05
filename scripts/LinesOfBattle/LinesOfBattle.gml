// Lines of battle group ships whose broadside coverage overlaps. Flankers use the
// group geometry to route around a whole formation instead of reacting ship by ship.

/// @desc Longest broadside range a ship can project onto one side.
/// @param {Id.Instance} _ship
/// @param {String} _side "left" or "right"
/// @returns {Real}
function ship_broadside_range_for(_ship, _side) {
    var _range = 0;
    for (var i = 0; i < array_length(_ship.weapons); i++) {
        var _weapon = _ship.weapons[i];
        if (!is_struct(_weapon) || _weapon.melee || _weapon.bombard_value > 0) {
            continue;
        }
        if (_weapon.facing != _side && _weapon.facing != "most") {
            continue;
        }
        _range = max(_range, _weapon.range);
    }
    return _range;
}

/// @desc Counts the guns on a ship that can fire at a point.
/// @param {Id.Instance} _ship
/// @param {Real} _x
/// @param {Real} _y
/// @returns {Real}
function ship_weapon_threat_at(_ship, _x, _y) {
    var _threat = 0;
    var _bearing = point_direction(_ship.x, _ship.y, _x, _y);
    var _distance = point_distance(_ship.x, _ship.y, _x, _y);

    for (var i = 0; i < array_length(_ship.weapons); i++) {
        var _weapon = _ship.weapons[i];
        if (!is_struct(_weapon) || _weapon.facing == "special") {
            continue;
        }
        if (_distance > _weapon.range || _distance < _weapon.minrange) {
            continue;
        }

        var _mount_direction = _ship.direction;
        var _arc = (_weapon.facing == "most") ? 180 : _weapon.firing_arc;
        if (_weapon.facing == "left") {
            _mount_direction -= 90;
        } else if (_weapon.facing == "right") {
            _mount_direction += 90;
        } else if (_weapon.facing == "rear") {
            _mount_direction -= 180;
        }

        if (abs(angle_difference(_bearing, _mount_direction)) <= _arc) {
            _threat++;
        }
    }
    return _threat;
}

/// @desc Whether two ships are close and parallel enough to share a battle line.
/// @param {Id.Instance} _a
/// @param {Id.Instance} _b
/// @returns {Bool}
function ships_share_battle_line(_ship_a, _ship_b) {
    if (!instance_exists(_ship_a) || !instance_exists(_ship_b)) {
        return false;
    }
    if (abs(angle_difference(_ship_a.direction, _ship_b.direction)) > 45) {
        return false;
    }

    var _range_a = max(ship_broadside_range_for(_ship_a, "left"), ship_broadside_range_for(_ship_a, "right"));
    var _range_b = max(ship_broadside_range_for(_ship_b, "left"), ship_broadside_range_for(_ship_b, "right"));
    var _link_distance = clamp(min(_range_a, _range_b) * 0.85, 180, 1000);

    return point_distance(_ship_a.x, _ship_a.y, _ship_b.x, _ship_b.y) <= _link_distance;
}

/// @desc Collects live combat ships belonging to the supplied object types.
/// @param {Array<Asset.GMObject>} _types
/// @returns {Array<Id.Instance>}
function collect_combat_ships(_types) {
    var _ships = [];
    for (var i = 0; i < array_length(_types); i++) {
        var _type = _types[i];
        with (_type) {
            if (hp <= 0 || x < -1000 || y < -1000) {
                continue;
            }
            array_push(_ships, id);
        }
    }
    return _ships;
}

/// @desc One chain of ships whose broadside arcs overlap.
/// @param {Array<Id.Instance>} _ships
function LineOfBattle(_ships) constructor {
    ships = _ships;
    sorted_ships = [];
    axis = 0;
    length = 0;
    centre_x = 0;
    centre_y = 0;
    end_a_x = 0;
    end_a_y = 0;
    end_b_x = 0;
    end_b_y = 0;
    max_broadside_range = 0;
    rear_normal = 0;

    refresh();

    static refresh = function() {
        var _valid = [];
        for (var i = 0; i < array_length(ships); i++) {
            var _ship = ships[i];
            if (instance_exists(_ship) && _ship.hp > 0) {
                array_push(_valid, _ship);
            }
        }
        ships = _valid;

        var _count = array_length(ships);
        if (_count == 0) {
            sorted_ships = [];
            length = 0;
            max_broadside_range = 0;
            return;
        }

        var _end_ship_a = ships[0];
        var _end_ship_b = ships[0];
        var _farthest = 0;
        for (var i = 0; i < _count; i++) {
            var _ship_a = ships[i];
            for (var j = i + 1; j < _count; j++) {
                var _ship_b = ships[j];
                var _distance = point_distance(_ship_a.x, _ship_a.y, _ship_b.x, _ship_b.y);
                if (_distance > _farthest) {
                    _farthest = _distance;
                    _end_ship_a = _ship_a;
                    _end_ship_b = _ship_b;
                }
            }
        }

        end_a_x = _end_ship_a.x;
        end_a_y = _end_ship_a.y;
        end_b_x = _end_ship_b.x;
        end_b_y = _end_ship_b.y;
        centre_x = (_end_ship_a.x + _end_ship_b.x) / 2;
        centre_y = (_end_ship_a.y + _end_ship_b.y) / 2;
        length = _farthest;
        axis = (_farthest <= 0) ? _end_ship_a.direction : point_direction(_end_ship_a.x, _end_ship_a.y, _end_ship_b.x, _end_ship_b.y);

        var _axis_x = lengthdir_x(1, axis);
        var _axis_y = lengthdir_y(1, axis);
        var _sorted = [];
        for (var i = 0; i < _count; i++) {
            array_push(_sorted, ships[i]);
        }
        for (var i = 1; i < _count; i++) {
            var _key = _sorted[i];
            var _key_t = ((_key.x - end_a_x) * _axis_x) + ((_key.y - end_a_y) * _axis_y);
            var j = i - 1;
            while (j >= 0) {
                var _compare = _sorted[j];
                var _compare_t = ((_compare.x - end_a_x) * _axis_x) + ((_compare.y - end_a_y) * _axis_y);
                if (_compare_t <= _key_t) {
                    break;
                }
                _sorted[j + 1] = _sorted[j];
                j--;
            }
            _sorted[j + 1] = _key;
        }
        sorted_ships = _sorted;

        max_broadside_range = 0;
        var _normal = axis + 90;
        var _normal_x = lengthdir_x(1, _normal);
        var _normal_y = lengthdir_y(1, _normal);
        var _forward_dot = 0;
        for (var i = 0; i < _count; i++) {
            var _ship = sorted_ships[i];
            var _left_range = ship_broadside_range_for(_ship, "left");
            var _right_range = ship_broadside_range_for(_ship, "right");
            max_broadside_range = max(max_broadside_range, _left_range, _right_range);
            _forward_dot += (lengthdir_x(1, _ship.direction) * _normal_x) + (lengthdir_y(1, _ship.direction) * _normal_y);
        }
        rear_normal = (_forward_dot >= 0) ? _normal + 180 : _normal;
    };

    /// @param {Id.Instance} _ship
    /// @returns {Bool}
    static has_ship = function(_ship) {
        for (var i = 0; i < array_length(ships); i++) {
            if (ships[i] == _ship) {
                return true;
            }
        }
        return false;
    };

    /// @returns {Real} Positive values are on the line's rear side.
    static side_of = function(_x, _y) {
        return ((_x - centre_x) * lengthdir_x(1, rear_normal)) + ((_y - centre_y) * lengthdir_y(1, rear_normal));
    };

    /// @returns {Real} Number of guns covering a point.
    static threat_at = function(_x, _y) {
        var _threat = 0;
        for (var i = 0; i < array_length(ships); i++) {
            _threat += ship_weapon_threat_at(ships[i], _x, _y);
        }
        return _threat;
    };

    /// @returns {Array<Struct>} Gaps between adjacent ships in the chain.
    static gap_candidates = function() {
        var _gaps = [];
        for (var i = 0; i < array_length(sorted_ships) - 1; i++) {
            var _first_ship = sorted_ships[i];
            var _second_ship = sorted_ships[i + 1];
            if (!instance_exists(_first_ship) || !instance_exists(_second_ship)) {
                continue;
            }
            array_push(_gaps, {
                x: (_first_ship.x + _second_ship.x) / 2,
                y: (_first_ship.y + _second_ship.y) / 2,
                width: point_distance(_first_ship.x, _first_ship.y, _second_ship.x, _second_ship.y),
                guard_size: max(_first_ship.size, _second_ship.size),
            });
        }
        return _gaps;
    };

    /// @desc Builds the two wide waypoints around the ends of the chain.
    /// @param {Real} _clearance
    /// @returns {Array<Struct>}
    static end_candidates = function(_clearance) {
        var _ends = [];
        var _count = array_length(sorted_ships);
        if (_count == 0) {
            return _ends;
        }

        var _reach = max_broadside_range + 200;
        var _side_offset = _clearance + 64;
        var _first = sorted_ships[0];
        var _last = sorted_ships[_count - 1];

        array_push(_ends, {
            x: end_a_x + lengthdir_x(_reach, axis + 180) + lengthdir_x(_side_offset, rear_normal),
            y: end_a_y + lengthdir_y(_reach, axis + 180) + lengthdir_y(_side_offset, rear_normal),
            guard_size: _first.size,
        });
        array_push(_ends, {
            x: end_b_x + lengthdir_x(_reach, axis) + lengthdir_x(_side_offset, rear_normal),
            y: end_b_y + lengthdir_y(_reach, axis) + lengthdir_y(_side_offset, rear_normal),
            guard_size: _last.size,
        });
        return _ends;
    };

    /// @desc Chooses a gap or line-end waypoint that gets a flanker to the rear side.
    /// @param {Id.Instance} _flanker
    /// @param {Id.Instance} _target
    /// @returns {Array<Real>|Bool}
    static flank_waypoint = function(_flanker, _target) {
        refresh();
        if (array_length(ships) < 2 || !instance_exists(_flanker) || !instance_exists(_target)) {
            return false;
        }

        var _clearance = max(96, _flanker.sprite_width * 0.6);
        if (side_of(_flanker.x, _flanker.y) > _clearance) {
            return false;
        }

        var _candidates = [];
        var _gaps = gap_candidates();
        for (var i = 0; i < array_length(_gaps); i++) {
            var _gap = _gaps[i];
            if (_gap.width < max(48, _flanker.sprite_width * 0.75)) {
                continue;
            }
            if (_gap.guard_size > _flanker.size + 1) {
                continue;
            }
            var _approach_angle = point_direction(_flanker.x, _flanker.y, _gap.x, _gap.y);
            var _exit_x = _gap.x + lengthdir_x(_clearance + 32, _approach_angle);
            var _exit_y = _gap.y + lengthdir_y(_clearance + 32, _approach_angle);
            array_push(_candidates, {
                x: _exit_x,
                y: _exit_y,
                guard_size: _gap.guard_size,
                threat: max(threat_at(_gap.x, _gap.y), threat_at(_exit_x, _exit_y)),
            });
        }

        var _ends = end_candidates(_clearance);
        for (var i = 0; i < array_length(_ends); i++) {
            var _end = _ends[i];
            array_push(_candidates, {
                x: _end.x,
                y: _end.y,
                guard_size: _end.guard_size,
                threat: threat_at(_end.x, _end.y),
            });
        }

        var _best = false;
        var _best_score = infinity;
        for (var i = 0; i < array_length(_candidates); i++) {
            var _candidate = _candidates[i];
            var _guard_delta = _candidate.guard_size - _flanker.size;
            var _guard_score = (_guard_delta > 0) ? _guard_delta * 900 : _guard_delta * 150;
            var _distance = point_distance(_flanker.x, _flanker.y, _candidate.x, _candidate.y);
            var _target_distance = point_distance(_candidate.x, _candidate.y, _target.x, _target.y);
            var _score = (_candidate.threat * 200) + _guard_score + (_distance * 0.5) + (_target_distance * 0.3);
            if (_score < _best_score) {
                _best = _candidate;
                _best_score = _score;
            }
        }

        if (_best == false) {
            return false;
        }
        return [_best.x, _best.y];
    };
}

/// @desc Groups ships into battle lines whose broadside arcs overlap.
/// @param {Array<Id.Instance>} _ships
function LinesOfBattle(_ships = []) constructor {
    ships = _ships;
    lines = [];

    build();

    static build = function() {
        lines = [];
        var _remaining = [];
        for (var i = 0; i < array_length(ships); i++) {
            var _ship = ships[i];
            if (instance_exists(_ship) && _ship.hp > 0) {
                array_push(_remaining, _ship);
            }
        }

        while (array_length(_remaining) > 0) {
            var _seed = _remaining[0];
            array_delete(_remaining, 0, 1);
            var _component = [_seed];
            var _index = 0;

            while (_index < array_length(_component)) {
                var _ship = _component[_index];
                for (var i = array_length(_remaining) - 1; i >= 0; i--) {
                    var _other = _remaining[i];
                    if (ships_share_battle_line(_ship, _other)) {
                        array_push(_component, _other);
                        array_delete(_remaining, i, 1);
                    }
                }
                _index++;
            }

            array_push(lines, new LineOfBattle(_component));
        }
    };

    /// @param {Id.Instance} _ship
    /// @returns {Struct.LineOfBattle|Bool}
    static line_of = function(_ship) {
        for (var i = 0; i < array_length(lines); i++) {
            if (lines[i].has_ship(_ship)) {
                return lines[i];
            }
        }
        return false;
    };

    /// @param {Id.Instance} _flanker
    /// @param {Id.Instance} _target
    /// @returns {Array<Real>|Bool}
    static flank_waypoint = function(_flanker, _target) {
        var _line = line_of(_target);
        if (!is_struct(_line)) {
            return false;
        }
        return _line.flank_waypoint(_flanker, _target);
    };
}

/// @desc Rebuilds both sides' lines of battle on the active combat fleet.
function rebuild_lines_of_battle() {
    if (!instance_exists(obj_fleet)) {
        return;
    }
    with (obj_fleet) {
        enemy_lines_of_battle = new LinesOfBattle(collect_combat_ships([obj_en_ship]));
        friendly_lines_of_battle = new LinesOfBattle(collect_combat_ships([obj_p_ship, obj_al_ship]));
    }
}

/// @desc Returns the line manager that contains the flanker's enemies.
/// @param {Id.Instance} _ship
/// @returns {Struct.LinesOfBattle|Bool}
function get_lines_of_battle(_ship) {
    if (!instance_exists(obj_fleet)) {
        return false;
    }
    if (_ship.ai_type == "player" || _ship.ai_type == "allies") {
        return obj_fleet.enemy_lines_of_battle;
    }
    return obj_fleet.friendly_lines_of_battle;
}
