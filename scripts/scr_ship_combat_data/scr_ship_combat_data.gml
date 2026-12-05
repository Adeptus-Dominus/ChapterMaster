global.ship_weapons_stats = {
    "Lance Battery": {
        size: 3,
        range: 1200,
        dam: 18,
        cooldown: 60,
        facing: "front",
        firing_arc: 20,
        bullet_speed: 40,
        accuracy: 85,
        img: spr_ground_las,
        explosion_sprite: spr_explosion3,
    },
    "Plasma Cannon": {
        size: 3,
        img: spr_ground_plasma,
        draw_scale: 3,
        bullet_speed: 15,
        dam: 30,
        firing_arc: 3,
        bombard_value: 4,
        explosion_sprite: spr_explosion_plas,
    },
    "Nova Cannon": {
        size: 4,
        range: 1500,
        dam: 34,
        facing: "front",
        minrange: 300,
        cooldown: 120,
        draw_scale: 2,
    },
    "Macro Cannon": {
        facing: "front",
        dam: 4.5,
        firing_arc: 5,
        accuracy: 70,
        explosion_sprite: spr_explosion2,
        range: 450,
    },
    "Weapons Battery": {
        facing: "front",
        cooldown: 20,
        dam: 18,
        firing_arc: 5,
        explosion_sprite: spr_explosion2,
    },
    "Light Weapons Battery": {
        facing: "front",
        range: 300,
        cooldown: 30,
        dam: 8,
        firing_arc: 8,
        explosion_sprite: spr_explosion2,
    },
    "Gunz Battery": {
        facing: "front",
        range: 300,
        cooldown: 30,
        dam: 8,
        firing_arc: 15,
        explosion_sprite: spr_explosion2,
    },
    "Heavy Gunz": {
        facing: "front",
        dam: 12,
        range: 200,
        cooldown: 40,
    },
    "Bombardment Cannon": {
        size: 3,
        facing: "front",
        dam: 12,
        range: 2000,
        cooldown: 120,
        firing_arc: 4,
        bombard_value: 1,
    },
    "Bombardment Cannons": {
        size: 3,
        facing: "front",
        dam: 12,
        range: 2000,
        cooldown: 120,
        firing_arc: 4,
        bombard_value: 1,
    },
    "Macro Bombardment Cannons": {
        size: 4,
        facing: "front",
        dam: 50,
        range: 600,
        cooldown: 2000,
        firing_arc: 3,
        bombard_value: 2,
    },
    "Torpedoes": {
        size: 3,
        dam: 12,
        range: 2000,
        cooldown: 90,
        ammo: 3,
        bullet_speed: 10,
        barrel_count: 1,
        img: spr_torpedo,
        draw_scale: 3,
        bombard_value: 1,
    },
    "Torpedo Tubes": {
        size: 3,
        dam: 12,
        range: 2000,
        cooldown: 90,
        ammo: 3,
        bullet_speed: 10,
        barrel_count: 1,
        img: spr_torpedo,
        draw_scale: 3,
        bombard_value: 1,
    },
    "Interceptor Launch Bays": {
        facing: "special",
        range: 9999,
        ammo: 6,
        cooldown: 120,
    },
    "Thunderhawk Launch Bays": {
        facing: "special",
        range: 9999,
        ammo: 6,
        cooldown: 120,
    },
    "Fighta Bommerz": {
        facing: "special",
        range: 9999,
        ammo: 8,
        cooldown: 90,
    },
    "Eldar Launch Bay": {
        facing: "special",
        range: 9999,
        ammo: 4,
        cooldown: 90,
    },
    "Manta Launch Bay": {
        facing: "special",
        range: 9999,
        ammo: 4,
        cooldown: 90,
    },
    "Pulsar Lances": {
        facing: "front",
        dam: 10,
        range: 800,
        cooldown: 10,
        img: spr_ground_las,
        explosion_sprite: spr_explosion_plas,
    },
    "Pyro-Acid Battery": {
        facing: "most",
        dam: 8,
        range: 300,
        img: spr_glob,
        draw_scale: 2,
    },
    "Feeder Tendrils": {
        facing: "most",
        dam: 8,
        range: 100,
        firing_arc: 50,
        melee: true,
    },
    "Bio-Plasma Discharge": {
        range: 200,
        cooldown: 60,
        dam: 6,
        explosion_sprite: spr_explosion3,
    },
    "Massive Claws": {
        facing: "most",
        dam: 20,
        range: 64,
        cooldown: 60,
        melee: true,
    },
    "Launch Glands": {
        facing: "special",
        range: 9999,
        ammo: 20,
        cooldown: 120,
    },
    "Gravitic launcher": {
        dam: 12,
        range: 400,
        minrange: 200,
        cooldown: 30,
        draw_scale: 2,
    },
    "Railgun Battery": {
        facing: "front",
        dam: 12,
        range: 450,
        cooldown: 30,
        img: spr_railgun,
        explosion_sprite: spr_explosion_plas,
    },
    "Ion Cannons": {
        facing: "front",
        dam: 8,
        range: 300,
        cooldown: 15,
        img: spr_pulse,
        explosion_sprite: spr_explosion_plas,
    },
    "Lightning Arc": {
        facing: "most",
        dam: 20,
        range: 300,
        cooldown: 15,
        damage_type: "shields",
    },
    "Star Pulse Generator": {
        dam: 0,
        range: 220,
        cooldown: 210,
        img: spr_pulse,
        bullet_speed: 20,
        explosion_sprite: spr_explosion_plas,
    },
    "Gauss Particle Whip": {
        dam: 30,
        range: 450,
        cooldown: 90,
        melee: true,
    },
};

/// @param {String} facing
/// @returns {Real} World direction for the weapon mount
function facing_weapon_angle(facing) {
    var _direction = direction;
    switch (facing) {
        case "right":
            _direction += 90;
            break;
        case "left":
            _direction -= 90;
            break;
        case "rear":
            _direction -= 180;
            break;
        default:
            break;
    }
    if (_direction > 360) {
        _direction -= 360;
    } else if (_direction < 0) {
        _direction += 360;
    }
    return _direction;
}

/// @desc Runtime shield generator used by combat ship instances.
function ShipShieldGenerator(_data) constructor {
    move_data_to_current_scope(_data);
    if (!struct_exists(self, "maxshields")) {
        maxshields = shields;
    }
    if (!struct_exists(self, "recharge_rate")) {
        recharge_rate = 0.2;
    }
    if (!struct_exists(self, "shields_reboot_time")) {
        shields_reboot_time = 20;
    }
    destroyed = false;
    disabled = false;
    disabled_timer = 0;
    shield_sprite = spr_ship_shields;
    x_scale = 1;
    y_scale = 1;

    if (instance_exists(ship)) {
        var _ship_sprite = ship.sprite_index;
        if (_ship_sprite != -1) {
            x_scale = sprite_get_width(_ship_sprite) / sprite_get_width(shield_sprite);
            y_scale = sprite_get_height(_ship_sprite) / sprite_get_height(shield_sprite);
        }
    }

    static active = function() {
        return (shields > 0) && !destroyed && !disabled;
    };

    static take_damage = function(_damage) {
        shields -= _damage;
        if (shields <= 0) {
            shields = 0;
            disabled = true;
            disabled_timer = 0;
        }
    };

    static step = function() {
        if (destroyed) {
            return;
        }
        if (disabled) {
            disabled_timer++;
            if (disabled_timer >= shields_reboot_time) {
                disabled_timer = 0;
                disabled = false;
            } else {
                return;
            }
        }
        if (shields < maxshields) {
            shields = min(maxshields, shields + recharge_rate);
        }
    };

    static draw = function() {
        if (!active()) {
            return;
        }
        draw_sprite_ext(shield_sprite, 0, ship.x, ship.y, x_scale, y_scale, ship.direction, c_white, 1);
        draw_set_color(c_white);
        var _marker_scale = ship_marker_scale();
        draw_text_transformed(ship.x, ship.y - ship.sprite_height, $"{(shields / maxshields) * 100}%", _marker_scale, _marker_scale, 0);
    };
}

/// @desc Sets the variables and methods shared by player, enemy and allied combat ships.
/// @self Asset.GMObject.obj_p_ship|Asset.GMObject.obj_en_ship|Asset.GMObject.obj_al_ship
function setup_common_ship_combat() {
    ship_id = 0;
    action = "";
    direction = 0;
    target_l = noone;
    target_r = noone;
    target = noone;
    draw_targets = false;
    bullets_for = [];
    under_fire = false;
    target_distance = 9999;
    closing_distance = 0;
    ideal_range = {
        front: 0,
        left: 0,
        right: 0,
    };
    // Captain integration placeholder: -1 keeps distance, +1 closes aggressively.
    captain_range_bias = 0;

    turret_cool = 0;
    shield_size = 0;

    name = "";
    class = "";
    size = 1;
    hp = 0;
    maxhp = 0;
    conditions = "";
    leadership = 0;
    shields = 1;
    maxshields = 1;
    armour_front = 0;
    armour_other = 0;
    side_armour = 0;
    rear_armour = 0;
    weapons = [];
    turrets = 0;

    max_speed = 20;
    turning_speed = 0.2;
    speed_up = 0.008;
    speed_down = 0.004;
    turn_bonus = 1;
    speed_bonus = 1;
    broadside_orbit_side = 0;
    broadside_orbit_speed = 0;

    /// @param {String} _side "left" or "right"
    /// @returns {Real}
    broadside_range_for = method(self, function(_side) {
        return weapon_range_for(_side).longest;
    });

    /// @desc Counts the guns on this ship that can fire at a point.
    /// @param {Real} _x
    /// @param {Real} _y
    /// @returns {Real}
    guns_able_to_target_point = method(self, function(_x, _y) {
        var _threat = 0;
        var _bearing = point_direction(x, y, _x, _y);
        var _distance = point_distance(x, y, _x, _y);

        for (var i = 0; i < array_length(weapons); i++) {
            var _weapon = weapons[i];
            if (!is_struct(_weapon) || _weapon.facing == "special") {
                continue;
            }
            if (_distance > _weapon.range || _distance < _weapon.minrange) {
                continue;
            }

            var _mount_direction = direction;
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
    });

    /// @desc Returns the shortest, longest and minimum ranges of the guns able to fire on a facing.
    /// @param {String} _facing "front", "left" or "right"
    /// @returns {Struct}
    weapon_range_for = method(self, function(_facing) {
        var _shortest = infinity;
        var _longest = 0;
        var _min_range = 0;

        for (var i = 0; i < array_length(weapons); i++) {
            var _weapon = weapons[i];
            if (!is_struct(_weapon) || _weapon.melee || _weapon.bombard_value > 0) {
                continue;
            }
            if (_weapon.facing == "special" || _weapon.facing == "rear") {
                continue;
            }
            if (_weapon.facing != _facing && _weapon.facing != "most") {
                continue;
            }

            _shortest = min(_shortest, _weapon.range);
            _longest = max(_longest, _weapon.range);
            _min_range = max(_min_range, _weapon.minrange);
        }

        return {
            shortest: (_shortest == infinity) ? 0 : _shortest,
            longest: _longest,
            min_range: _min_range,
        };
    });

    /// @desc Longest direct-fire range this ship can bring to bear.
    /// @returns {Real}
    max_weapon_range = method(self, function() {
        var _range = 0;
        for (var i = 0; i < array_length(weapons); i++) {
            var _weapon = weapons[i];
            if (!is_struct(_weapon) || _weapon.melee || _weapon.bombard_value > 0) {
                continue;
            }
            if (_weapon.facing == "special") {
                continue;
            }
            _range = max(_range, _weapon.range);
        }
        return _range;
    });

    /// @desc Preferred distance for a facing, accounting for the target's range.
    /// @param {String} _facing
    /// @param {Real} _target_range
    /// @returns {Real}
    ideal_range_for = method(self, function(_facing, _target_range) {
        var _bounds = weapon_range_for(_facing);
        if (_bounds.longest <= 0) {
            return 0;
        }

        var _range_advantage = _bounds.longest / max(1, _target_range);
        var _range;
        if (_target_range > _bounds.longest) {
            _range = _bounds.shortest * 0.8;
        } else if (_range_advantage >= 1.2) {
            _range = _bounds.longest * 0.9;
        } else {
            _range = _bounds.shortest * 0.9;
        }

        // Placeholder for captain behaviour: positive closes, negative keeps distance.
        _range *= 1 - (captain_range_bias * 0.15);

        var _minimum = max(64, _bounds.min_range + 32);
        var _maximum = _bounds.longest * 0.98;
        return clamp(_range, _minimum, _maximum);
    });

    /// @desc Recalculates ideal range points for the current target.
    /// @param {Id.Instance} _target
    update_ideal_range = method(self, function(_target) {
        var _target_range = 0;
        if (instance_exists(_target)) {
            _target_range = _target.max_weapon_range();
        }

        ideal_range.front = ideal_range_for("front", _target_range);
        ideal_range.left = ideal_range_for("left", _target_range);
        ideal_range.right = ideal_range_for("right", _target_range);
    });

    /// @desc Returns the ideal range for the current firing direction. Rear is never used.
    /// @returns {Real}
    current_ideal_range = method(self, function() {
        var _range = ideal_range.front;
        if (action == "broadside") {
            _range = (broadside_orbit_side > 0) ? ideal_range.right : ideal_range.left;
        }

        if (_range <= 0) {
            _range = max(ideal_range.front, ideal_range.left, ideal_range.right);
        }
        return _range;
    });
}

/// @desc Builds a runtime weapon array and stats for an enemy or allied combat ship.
function assign_ship_stats() {
    weapons = [];
    turrets = 0;
    capacity = 0;
    carrying = 0;
    conditions = "";
    rear_armour = 1;
    shields_recharge_rate = 0.2;
    shields_reboot_time = 20;
    max_speed = 20;
    turning_speed = 0.2;

    if (class == "Apocalypse Class Battleship") {
        sprite_index = spr_ship_apoc;
        size = 3;
        hp = 1200;
        maxhp = 1200;
        shields = 400;
        leadership = 90;
        front_armour = 6;
        side_armour = 5;
        turrets = 4;
        capacity = 150;
        max_speed = 20;
        turning_speed = 0.23;
        add_weapon_to_ship("Lance Battery", {facing: "left"});
        add_weapon_to_ship("Lance Battery", {facing: "right"});
        add_weapon_to_ship("Nova Cannon");
        add_weapon_to_ship("Weapons Battery");
    }

    if (class == "Nemesis Class Fleet Carrier") {
        sprite_index = spr_ship_nem;
        size = 3;
        hp = 1000;
        maxhp = 1000;
        shields = 400;
        leadership = 85;
        front_armour = 5;
        side_armour = 5;
        turrets = 5;
        capacity = 100;
        carrying = 24;
        max_speed = 20;
        add_weapon_to_ship("Interceptor Launch Bays");
        add_weapon_to_ship("Interceptor Launch Bays");
        add_weapon_to_ship("Lance Battery");
    }

    if (class == "Avenger Class Grand Cruiser") {
        sprite_index = spr_ship_aven;
        size = 2;
        hp = 1000;
        maxhp = 1000;
        shields = 300;
        leadership = 85;
        front_armour = 5;
        side_armour = 5;
        turrets = 3;
        capacity = 50;
        add_weapon_to_ship("Lance Battery", {cooldown: 30});
        add_weapon_to_ship("Lance Battery", {cooldown: 25, facing: "left"});
        add_weapon_to_ship("Lance Battery", {cooldown: 25, facing: "right"});
    }

    if (class == "Sword Class Frigate") {
        sprite_index = spr_ship_sword;
        size = 1;
        hp = 100;
        maxhp = 100;
        shields = 100;
        leadership = 80;
        front_armour = 5;
        side_armour = 5;
        turrets = 2;
        capacity = 50;
        add_weapon_to_ship("Weapons Battery", {range: 300});
    }

    if (class == "Void Stalker") {
        sprite_index = spr_ship_void;
        size = 3;
        hp = 1000;
        maxhp = 1000;
        shields = 300;
        leadership = 100;
        front_armour = 5;
        side_armour = 4;
        turrets = 4;
        capacity = 150;
        add_weapon_to_ship("Weapons Battery");
        add_weapon_to_ship("Eldar Launch Bay");
        add_weapon_to_ship("Pulsar Lances");
    }

    if (class == "Shadow Class") {
        sprite_index = spr_ship_shadow;
        size = 3;
        hp = 600;
        maxhp = 600;
        shields = 200;
        leadership = 90;
        front_armour = 5;
        side_armour = 4;
        turrets = 3;
        capacity = 100;
        add_weapon_to_ship("Torpedoes");
        add_weapon_to_ship("Light Weapons Battery", {range: 450});
    }

    if (class == "Hellebore") {
        sprite_index = spr_ship_hellebore;
        size = 1;
        hp = 200;
        maxhp = 200;
        shields = 200;
        leadership = 90;
        front_armour = 5;
        side_armour = 4;
        turrets = 2;
        capacity = 50;
        add_weapon_to_ship("Light Weapons Battery", {range: 450, cooldown: 20, facing: "front"});
        add_weapon_to_ship("Light Weapons Battery", {range: 450});
        add_weapon_to_ship("Eldar Launch Bay", {ammo: 1});
    }

    if (class == "Aconite") {
        sprite_index = spr_ship_aconite;
        size = 1;
        hp = 200;
        maxhp = 200;
        shields = 200;
        leadership = 90;
        front_armour = 5;
        side_armour = 4;
        turrets = 2;
        capacity = 50;
        add_weapon_to_ship("Light Weapons Battery", {range: 450});
    }

    if (class == "Dethdeala") {
        sprite_index = spr_ship_deth;
        size = 3;
        hp = 1200;
        maxhp = 1200;
        shields = 200;
        leadership = 100;
        front_armour = 6;
        side_armour = 5;
        turrets = 3;
        capacity = 250;
        add_weapon_to_ship("Gunz Battery", {facing: "left"});
        add_weapon_to_ship("Gunz Battery", {facing: "right"});
        add_weapon_to_ship("Bombardment Cannon");
        add_weapon_to_ship("Heavy Gunz");
        add_weapon_to_ship("Fighta Bommerz");
    }

    if (class == "Gorbag's Revenge") {
        sprite_index = spr_ship_gorbag;
        size = 3;
        hp = 1200;
        maxhp = 1200;
        shields = 200;
        leadership = 100;
        front_armour = 6;
        side_armour = 5;
        turrets = 3;
        capacity = 250;
        add_weapon_to_ship("Gunz Battery");
        add_weapon_to_ship("Torpedoes", {dam: 12, range: 300, cooldown: 120});
        add_weapon_to_ship("Fighta Bommerz", {ammo: 3});
        add_weapon_to_ship("Fighta Bommerz", {ammo: 3});
    }

    if ((class == "Kroolboy") || (class == "Slamblasta")) {
        size = 3;
        sprite_index = (class == "Kroolboy") ? spr_ship_krool : spr_ship_slam;
        hp = 1200;
        maxhp = 1200;
        shields = 200;
        leadership = 100;
        front_armour = 6;
        side_armour = 5;
        turrets = 3;
        capacity = 250;
        add_weapon_to_ship("Fighta Bommerz", {ammo: 12, cooldown: 120});
        add_weapon_to_ship("Gunz Battery");
        add_weapon_to_ship("Heavy Gunz");
    } else if (class == "Battlekroozer") {
        sprite_index = spr_ship_kroozer;
        size = 2;
        hp = 800;
        maxhp = 800;
        shields = 200;
        leadership = 100;
        front_armour = 5;
        side_armour = 5;
        turrets = 3;
        capacity = 250;
        add_weapon_to_ship("Gunz Battery", {range: 450});
        add_weapon_to_ship("Heavy Gunz", {facing: "left"});
        add_weapon_to_ship("Heavy Gunz", {facing: "right"});
        add_weapon_to_ship("Fighta Bommerz");
        add_weapon_to_ship("Fighta Bommerz");
    } else if (class == "Ravager") {
        sprite_index = spr_ship_ravager;
        size = 1;
        hp = 100;
        maxhp = 100;
        shields = 100;
        leadership = 80;
        front_armour = 3;
        side_armour = 3;
        turrets = 2;
        capacity = 50;
        add_weapon_to_ship("Gunz Battery");
        add_weapon_to_ship("Torpedoes", {range: 300, cooldown: 120, barrel_count: 2});
    }

    if (class == "Custodian") {
        sprite_index = spr_ship_custodian;
        size = 3;
        hp = 1000;
        maxhp = 1000;
        shields = 200;
        leadership = 100;
        front_armour = 6;
        side_armour = 5;
        turrets = 5;
        capacity = 1000;
        add_weapon_to_ship("Gravitic launcher");
        add_weapon_to_ship("Railgun Battery");
        add_weapon_to_ship("Ion Cannons");
        add_weapon_to_ship("Manta Launch Bay");
    } else if (class == "Protector") {
        sprite_index = spr_ship_protector;
        size = 2;
        hp = 600;
        maxhp = 600;
        shields = 200;
        leadership = 90;
        front_armour = 6;
        side_armour = 5;
        turrets = 3;
        capacity = 250;
        add_weapon_to_ship("Gravitic launcher");
        add_weapon_to_ship("Railgun Battery");
        add_weapon_to_ship("Ion Cannons");
        add_weapon_to_ship("Manta Launch Bay", {ammo: 2});
    } else if (class == "Emissary") {
        sprite_index = spr_ship_emissary;
        size = 2;
        hp = 400;
        maxhp = 400;
        shields = 100;
        leadership = 100;
        front_armour = 6;
        side_armour = 5;
        turrets = 2;
        capacity = 100;
        add_weapon_to_ship("Gravitic launcher");
        add_weapon_to_ship("Railgun Battery");
        add_weapon_to_ship("Ion Cannons");
        add_weapon_to_ship("Manta Launch Bay", {ammo: 1});
    } else if (class == "Warden") {
        sprite_index = spr_ship_warden;
        size = 1;
        hp = 100;
        maxhp = 100;
        shields = 100;
        leadership = 80;
        front_armour = 5;
        side_armour = 4;
        turrets = 1;
        capacity = 50;
        add_weapon_to_ship("Ion Cannons", {cooldown: 50});
        add_weapon_to_ship("Railgun Battery", {cooldown: 60, range: 300});
    } else if (class == "Castellan") {
        sprite_index = spr_ship_castellan;
        size = 1;
        hp = 100;
        maxhp = 100;
        shields = 100;
        leadership = 80;
        front_armour = 5;
        side_armour = 4;
        turrets = 2;
        capacity = 50;
        add_weapon_to_ship("Gravitic launcher");
        add_weapon_to_ship("Railgun Battery", {cooldown: 40, range: 300});
    }

    if (class == "Desecrator") {
        sprite_index = spr_ship_dese;
        size = 3;
        hp = 1200;
        maxhp = 1200;
        shields = 400;
        leadership = 90;
        front_armour = 7;
        side_armour = 5;
        turrets = 4;
        capacity = 150;
        add_weapon_to_ship("Lance Battery", {facing: "left"});
        add_weapon_to_ship("Lance Battery", {facing: "right"});
        add_weapon_to_ship("Weapons Battery");
        add_weapon_to_ship("Torpedoes", {cooldown: 120});
        add_weapon_to_ship("Fighta Bommerz");
    }

    if (class == "Avenger") {
        sprite_index = spr_ship_veng;
        size = 2;
        hp = 1000;
        maxhp = 1000;
        shields = 300;
        leadership = 85;
        front_armour = 5;
        side_armour = 5;
        turrets = 3;
        capacity = 50;
        add_weapon_to_ship("Lance Battery", {facing: "left"});
        add_weapon_to_ship("Lance Battery", {facing: "right"});
    }

    if ((class == "Carnage") || (class == "Daemon")) {
        sprite_index = (class == "Daemon") ? spr_ship_daemon : spr_ship_carnage;
        size = 2;
        hp = 1000;
        maxhp = 1000;
        shields = 300;
        leadership = 85;
        front_armour = 5;
        side_armour = 5;
        turrets = 3;
        capacity = 50;
        add_weapon_to_ship("Lance Battery");
        add_weapon_to_ship("Light Weapons Battery", {dam: 12, facing: "left", cooldown: 45});
        add_weapon_to_ship("Light Weapons Battery", {dam: 12, facing: "right", cooldown: 45});
        if (class == "Daemon") {
            image_alpha = 0.5;
        }
    }

    if (class == "Iconoclast") {
        sprite_index = spr_ship_icono;
        size = 1;
        hp = 100;
        maxhp = 100;
        shields = 100;
        leadership = 80;
        front_armour = 7;
        side_armour = 4;
        turrets = 2;
        capacity = 50;
        add_weapon_to_ship("Light Weapons Battery");
    }

    if (owner == eFACTION.TYRANIDS) {
        set_nid_ships();
    }

    if (class == "Cairn Class") {
        sprite_index = spr_ship_cairn;
        size = 3;
        hp = 1100;
        maxhp = 1100;
        shields = 550;
        leadership = 100;
        front_armour = 5;
        side_armour = 5;
        turrets = 5;
        capacity = 800;
        add_weapon_to_ship("Lightning Arc");
        add_weapon_to_ship("Star Pulse Generator");
        add_weapon_to_ship("Gauss Particle Whip");
    }

    if (class == "Reaper Class") {
        sprite_index = spr_ship_reaper;
        size = 3;
        hp = 900;
        maxhp = 900;
        shields = 450;
        leadership = 100;
        front_armour = 5;
        side_armour = 5;
        turrets = 4;
        capacity = 500;
        add_weapon_to_ship("Lightning Arc");
        add_weapon_to_ship("Star Pulse Generator");
        add_weapon_to_ship("Gauss Particle Whip");
    }

    if (class == "Shroud Class") {
        size = 2;
        sprite_index = spr_ship_shroud;
        hp = 400;
        maxhp = 400;
        shields = 200;
        leadership = 100;
        front_armour = 5;
        side_armour = 5;
        turrets = 2;
        capacity = 250;
        add_weapon_to_ship("Lightning Arc", {dam: 10});
    }

    if (class == "Jackal Class") {
        size = 2;
        sprite_index = spr_ship_jackal;
        hp = 100;
        maxhp = 100;
        shields = 100;
        leadership = 100;
        front_armour = 4;
        side_armour = 4;
        turrets = 2;
        capacity = 25;
        add_weapon_to_ship("Lightning Arc", {dam: 10, range: 250});
    }

    if (class == "Dirge Class") {
        size = 2;
        sprite_index = spr_ship_dirge;
        hp = 100;
        maxhp = 100;
        shields = 100;
        leadership = 100;
        front_armour = 4;
        side_armour = 4;
        turrets = 2;
        capacity = 25;
        add_weapon_to_ship("Lightning Arc", {dam: 10, range: 250});
    }

    if (owner == eFACTION.TYRANIDS) {
        for (var i = 1; i <= 2; i++) {
            if (obj_fleet.en_mutation[i] == "Spore Clouds") {
                shields += 100;
            }
            if (obj_fleet.en_mutation[i] == "Health") {
                hp = floor(hp * 1.1);
                maxhp = hp;
            }
            if (obj_fleet.en_mutation[i] == "Armour") {
                front_armour += 1;
            }
            if (obj_fleet.en_mutation[i] == "Speed") {
                speed_bonus *= 1.1;
            }
            if (obj_fleet.en_mutation[i] == "Turn") {
                turn_bonus = 1.2;
            }
            if (obj_fleet.en_mutation[i] == "Turret") {
                turrets += 1;
            }
        }
    }

    if (owner != eFACTION.ELDAR &&  owner != eFACTION.NECRONS){
        hp /= 2;
        maxhp = hp;
        shields = shields / 2;
    }

    armour_other = side_armour;
    shields = new ShipShieldGenerator({
        shields: shields,
        maxshields: shields,
        recharge_rate: shields_recharge_rate,
        shields_reboot_time: shields_reboot_time,
        ship: id,
    });
}

function set_nid_ships() {
    if (class == "Leviathan") {
        sprite_index = spr_ship_leviathan;
        size = 3;
        hp = 1000;
        maxhp = 1000;
        shields = 300;
        leadership = 100;
        front_armour = 7;
        side_armour = 5;
        turrets = 3;
        capacity = 0;
        add_weapon_to_ship("Feeder Tendrils", {dam: 12, range: 160});
        add_weapon_to_ship("Bio-Plasma Discharge", {dam: 10, range: 260, cooldown: 10, facing: "most"});
        add_weapon_to_ship("Pyro-Acid Battery", {dam: 18, range: 500, cooldown: 40, facing: "front"});
        add_weapon_to_ship("Launch Glands");
    } else if (class == "Razorfiend") {
        sprite_index = spr_ship_razorfiend;
        size = 2;
        hp = 600;
        maxhp = 600;
        shields = 200;
        leadership = 100;
        front_armour = 5;
        side_armour = 4;
        turrets = 2;
        capacity = 0;
        add_weapon_to_ship("Pyro-Acid Battery", {dam: 12, facing: "front"});
        add_weapon_to_ship("Feeder Tendrils");
        add_weapon_to_ship("Massive Claws");
    } else if (class == "Stalker") {
        sprite_index = spr_ship_stalker;
        size = 1;
        hp = 100;
        maxhp = 100;
        shields = 100;
        leadership = 100;
        front_armour = 5;
        side_armour = 4;
        turrets = 0;
        capacity = 0;
        max_speed = 20;
        add_weapon_to_ship("Pyro-Acid Battery", {cooldown: 60});
        add_weapon_to_ship("Feeder Tendrils", {cooldown: 20});
        add_weapon_to_ship("Bio-Plasma Discharge");
    } else if (class == "Prowler") {
        sprite_index = spr_ship_prowler;
        size = 1;
        hp = 100;
        maxhp = 100;
        shields = 100;
        leadership = 100;
        front_armour = 5;
        side_armour = 4;
        turrets = 0;
        capacity = 0;
        max_speed = 14;
        add_weapon_to_ship("Pyro-Acid Battery");
        add_weapon_to_ship("Feeder Tendrils");
    }
}
