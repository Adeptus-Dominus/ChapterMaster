function IncomeHandler(){


	static set_to_default = function(){
		base = 32;
		monestary = 0;
		fleet_trade = 0;
		tribute = new CountingMap();
		controlled_planet = new CountingMap();
		local_trade = new CountingMap();
		fleet_trade = new CountingMap();
		specialist_training = 0;
		income_leader = 0;
		fleet_upkeep = new CountingMap()
	}
	income = 0;

	static homeworld_income = function(){
		monestary = 8;
		var _player_base = obj_ini.sector_handler.player_base_location(true);
		var _local_trade = local_trade;
		var _controlled_planet = controlled_planet;
        with (obj_star){
        	if (id == _player_base){
        		continue;
        	}
            var _distance_to_player_home = point_distance(x, y, _player_base.x, _player_base.y);

            // Nearby star system
            if ((_distance_to_player_home > 10) && (_distance_to_player_home <= 180)) {
                for (var i = 1; i <= planets; i++) {
                	var _planet = get_planet_data(i, true);
                	var _income = _planet.type_data("income_home");
                	if (_income > 0){
                		_controlled_planet.add(_planet.planet_type, _income);
                	}
                }
            }
            var connected = determine_warp_join(_player_base, id);
            if ((_player_base.owner == eFACTION.PLAYER) && (_distance_to_player_home > 180) && connected) {
                for (var i = 1; i <= planets; i++) {
                	var _planet = get_planet_data(i, false);
                	var _income = _planet.type_data("income_trade_network");
                	if (_income > 0){
                		_local_trade.add(_planet.planet_type, _income);
                	}
                }
            }
        }
	}
	static income_logic = function(){
        set_to_default();

        var _player_base = obj_ini.sector_handler.player_base_location(false);
        if (obj_ini.fleet_type == ePLAYER_BASE.HOME_WORLD) {
            //bonus for having a fortress monestary
            homeworld_income();

        }

        var _fleet_upkeep = fleet_upkeep;
        with (obj_p_fleet) {
        	_fleet_upkeep.add("capital", capital_number)
        	_fleet_upkeep.add("frigate", frigate_number / 2)
        	_fleet_upkeep.add("escort", escort_number / 10)
        }


        if (faction_status[eFACTION.MECHANICUS] != "War") {
            var _chapter_tech_count = scr_role_count(obj_ini.player_role_data[eROLE.TECHMARINE].role, "");
            if (_chapter_tech_count >= ((disposition[3] / 2) + 5)) {
                obj_controller.training_techmarine = 0;
            }
        }

        if (obj_controller.training_apothecary > 0){
            specialist_training -= global.apothecary_training_costs[obj_controller.training_apothecary];
        }

        if (obj_controller.training_chaplain > 0){
            specialist_training -= global.chaplain_training_costs[obj_controller.training_chaplain];
        }

        if (obj_controller.training_psyker > 0){
            specialist_training -= global.psyker_training_costs[obj_controller.training_psyker];
        }

        if (obj_controller.training_techmarine > 0){
            specialist_training -= global.techmarine_training_costs[obj_controller.training_techmarine];
        }

        tau_stars = 0;
        if (instance_exists(obj_turn_end)) {
            tau_messenger += 1;
        }

        with (obj_star) {
            if (owner == eFACTION.TAU) {
                obj_controller.tau_stars += 1;
            }
            if (id != _player_base) {
                for (var i = 1; i <= planets; i++) {
                	var _planet = get_planet_data(i, false);
                	if (_planet.player_disposition < 100){
                		continue;
                	}
                	var _income = _planet.type_data("income_tribute");
                	if (_income > 0){
                		local_trade.add(_planet.planet_type, _income);
                	}
                }
            }
        }

        var _fleet_trade = fleet_trade
        with (obj_p_fleet) {
        	var _orbiting = fleet_is_orbiting();
            if (_orbiting != noone) {
                for (var i = 1; i <= planets; i++) {
                	var _planet = _orbiting.get_planet_data(i, false);
                    if ((_planet.current_owner == eFACTION.IMPERIUM) || (_planet.current_owner == eFACTION.MECHANICUS)) {
	                	var _planet = get_planet_data(i, false);
	                	var _income = _planet.type_data("income_fleet_trade");
	                	if (obj_ini.fleet_type == ePLAYER_BASE.HOME_WORLD){
	                		_income /= 2
	                	}
	                	if (_income > 0){
	                		_fleet_trade.add(_planet.planet_type, _income);
	                	}
                    }
                }
            }
        }
        income_last = income;
		if (obj_controller.born_leader > 0) {
		    income_leader = round(_income / 10);
		}
		compile_income();

	}
	static compile_income(){
		income = 0;
		income += base
		income += monestary
		income += fleet_trade
		income += tribute
		income += controlled_planet.total;
		income += local_trade.total;
		income += fleet_trade.total;
		income += specialist_training;
		income += income_leader;
		income += fleet_upkeep.total;
	}

	static income_tooltip(){

	}
	static recalculate_income = function(){
	    try {
	    	income_logic();
	        // This tells the controller to give moolah if it is the end of the turn
	    } catch (_exception){
	        ERROR_HANDLER.handle_exception(_exception);
	    }		
	}

	static turn = function(){
		obj_controller.requisition += income;
		recalculate_income();
	}
}