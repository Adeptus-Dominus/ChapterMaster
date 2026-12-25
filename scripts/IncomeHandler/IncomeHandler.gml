/// @description Formats an income value with an explicit sign.
/// @param {Real} _value The income value.
/// @returns {String} The formatted value.
function income_value_string(_value) {
    return _value > 0 ? $"+{_value}" : string(_value);
}

function IncomeHandler() constructor {
    static set_to_default = function() {
        base = 32;
        monastery = 0;
        tribute = new CountingMap();
        controlled_planet = new CountingMap();
        local_trade = new CountingMap();
        fleet_trade = new CountingMap();
        specialist_training = 0;
        income_leader = 0;
        fleet_upkeep = new CountingMap();
        income_last = 0;
    };

    set_to_default();
    income = 0;
    compile_income();

    static homeworld_income = function() {
        monastery = 8;
        var _player_base = obj_ini.sector_handler.player_base_location(true);
        var _local_trade = local_trade;
        var _controlled_planet = controlled_planet;
        with (obj_star) {
            if (id == _player_base) {
                continue;
            }
            var _distance_to_player_home = object_distance(self, _player_base);
            var _connected = determine_warp_join(_player_base, id);
            var _states = obj_controller.faction_status;
            // Nearby star system

            for (var i = 1; i <= planets; i++) {
                var _planet = get_planet_data(i, false);
                if (_planet.current_owner >= eFACTION.ELDAR || _states[_planet.current_owner] == "War") {
                    continue;
                }
                if (_distance_to_player_home <= 180) {
                    var _income = _planet.type_data("income_home");
                    if (_income > 0) {
                        _controlled_planet.add(_planet.planet_type, _income);
                    }
                } else if ((_player_base.owner == eFACTION.PLAYER) && (_distance_to_player_home > 180) && _connected) {
                    var _income = _planet.type_data("income_trade_network");
                    if (_income > 0) {
                        _local_trade.add(_planet.planet_type, _income);
                    }
                }
            }
        }
    };

    static income_logic = function() {
        set_to_default();
        obj_controller.tau_stars = 0;
        var _player_base = obj_ini.sector_handler.player_base_location(false);
        var _tribute = tribute;
        with (obj_star) {
            if (owner == eFACTION.TAU) {
                obj_controller.tau_stars += 1;
            }
            for (var i = 1; i <= planets; i++) {
                //all planet_datas get updated here then use caches for rest of logic
                var _planet = get_planet_data(i, true);
                if (_planet.player_disposition < 100 || id == _player_base && obj_ini.sector_handler.player_base_planet == i) {
                    continue;
                }
                var _income = _planet.type_data("income_tribute");
                if (_income > 0) {
                    _tribute.add(_planet.planet_type, _income);
                }
            }
        }
        if (obj_ini.fleet_type == ePLAYER_BASE.HOME_WORLD) {
            // Bonus for having a fortress monastery
            homeworld_income();
        }

        var _fleet_upkeep = fleet_upkeep;
        with (obj_p_fleet) {
            _fleet_upkeep.add("Capital Ships", capital_number);
            _fleet_upkeep.add("Frigates", frigate_number / 2);
            _fleet_upkeep.add("Escorts", escort_number / 10);
        }

        if (obj_controller.faction_status[eFACTION.MECHANICUS] != "War") {
            //TODO a whole innline check count for techs here is another nneedless huge whole roster search that slows down turn endlogic
            var _chapter_tech_count = scr_role_count(obj_ini.player_role_data[eROLE.TECHMARINE].role, "");
            if (_chapter_tech_count >= ((obj_controller.disposition[eFACTION.MECHANICUS] / 2) + 5)) {
                obj_controller.training_techmarine = 0;
            }
        }

        if (obj_controller.training_apothecary > 0) {
            specialist_training -= global.apothecary_training_costs[obj_controller.training_apothecary];
        }

        if (obj_controller.training_chaplain > 0) {
            specialist_training -= global.chaplain_training_costs[obj_controller.training_chaplain];
        }

        if (obj_controller.training_psyker > 0) {
            specialist_training -= global.psyker_training_costs[obj_controller.training_psyker];
        }

        if (obj_controller.training_techmarine > 0) {
            specialist_training -= global.techmarine_training_costs[obj_controller.training_techmarine];
        }

        if (instance_exists(obj_turn_end)) {
            obj_controller.tau_messenger += 1;
        }

        var _fleet_trade = fleet_trade;
        with (obj_p_fleet) {
            var _orbiting = fleet_is_orbiting();
            if (_orbiting != noone) {
                for (var i = 1; i <= _orbiting.planets; i++) {
                    var _planet = _orbiting.get_planet_data(i, false);
                    if (_planet.current_owner >= eFACTION.ELDAR || obj_controller.faction_status[_planet.current_owner] == "War") {
                        continue;
                    }
                    var _income = _planet.type_data("income_fleet_trade");
                    if (obj_ini.fleet_type == ePLAYER_BASE.HOME_WORLD) {
                        _income /= 2;
                    }
                    if (_income > 0) {
                        // Fleet trade is paid per ship, so each type contributes its count
                        _fleet_trade.add("Capital Ships", _income * capital_number);
                        _fleet_trade.add("Frigates", _income * (frigate_number / 4));
                        //_fleet_trade.add("Escorts", _income * escort_number);
                    }
                }
            }
        }

        compile_income();
        if (obj_controller.born_leader > 0) {
            income_leader = round(income / 10);
            income += income_leader;
        }

        income = floor(income);
        income_last = income;
    };

    static compile_income = function() {
        income = base;
        income += monastery;
        income += controlled_planet.total;
        income += local_trade.total;
        income += fleet_trade.total;
        income += tribute.total;
        income += specialist_training;
        income += income_leader;
        income -= fleet_upkeep.total;
    };

    static income_tooltip = function() {
        var _tooltip = localize("Requisition Points");
        _tooltip += "#" + localize("Base Income: {0}", [income_value_string(base)]);

        if (monastery > 0) {
            _tooltip += "#" + localize("Fortress Monastery Bonus: {0}", [income_value_string(monastery)]);
        }

        if (!controlled_planet.is_empty()) {
            _tooltip += "#" + localize("Nearby System Trade: {0}", [income_value_string(controlled_planet.total)]);
            _tooltip += controlled_planet.get_custom_string(function(_key, _count) {
                var _localized_world = localize(_key + " Worlds");
                return "#" + localize("Nearby {0}: {1}", [_localized_world, income_value_string(_count)]);
            });
        }

        if (!local_trade.is_empty()) {
            _tooltip += "#" + localize("Trade Network: {0}", [income_value_string(local_trade.total)]);
            _tooltip += local_trade.get_custom_string(function(_key, _count) {
                var _localized_world = localize(_key + " Worlds");
                return "#" + localize("- {0}: {1}", [_localized_world, income_value_string(_count)]);
            });
        }

        if (!fleet_trade.is_empty()) {
            _tooltip += "#" + localize("Fleet Trade: {0}", [income_value_string(fleet_trade.total)]);
            _tooltip += fleet_trade.get_custom_string(function(_key, _count) {
                var _localized_key = localize(_key);
                return "#" + localize("- {0}: {1}", [_localized_key, income_value_string(_count)]);
            });
        }

        if (!tribute.is_empty()) {
            _tooltip += "#" + localize("Planet Tithes: {0}", [income_value_string(tribute.total)]);
            _tooltip += tribute.get_custom_string(function(_key, _count) {
                var _localized_world = localize(_key + " Worlds");
                return "#" + localize("- {0}: {1}", [_localized_world, income_value_string(_count)]);
            });
        }

        if (specialist_training != 0) {
            _tooltip += "#" + localize("Specialist Training: {0}", [income_value_string(specialist_training)]);
        }

        if (!fleet_upkeep.is_empty()) {
            _tooltip += "#" + localize("Fleet Maintenance: {0}", [income_value_string(-fleet_upkeep.total)]);
            _tooltip += fleet_upkeep.get_custom_string(function(_key, _count) {
                var _localized_key = localize(_key);
                return "#" + localize("- {0}: {1}", [_localized_key, income_value_string(-_count)]);
            });
        }

        if (income_leader != 0) {
            _tooltip += "#" + localize("Leader Bonus: {0}", [income_value_string(income_leader)]);
        }

        _tooltip += "#" + localize("Total Income: {0}", [income_value_string(income)]);
        return _tooltip;
    };

    method_bound_tooltip = method(self, self.income_tooltip);
    static requisition_gui_icon = new LabeledIcon(spr_new_resource, "", 14, 16);
    requisition_gui_icon.update({colour: COL_REQUISITION, tooltip: method_bound_tooltip});

    static draw_requisition_gui = function() {
        requisition_gui_icon.update({"text": $"{obj_controller.requisition} {string_plus_minus(income_last)}{string(income_last)}"});
        requisition_gui_icon.draw();
    };

    static recalculate_income = function() {
        try {
            income_logic();
        } catch (_exception) {
            ERROR_HANDLER.handle_exception(_exception);
        }
    };

    static turn = function() {
        obj_controller.requisition += income;
        recalculate_income();
    };
}
