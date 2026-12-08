LOGGER.debug("Creating obj_ini");

// normal stuff
specials = 0;
firsts = 0;
seconds = 0;
thirds = 0;
fourths = 0;
fifths = 0;
sixths = 0;
sevenths = 0;
eighths = 0;
ninths = 0;
tenths = 0;
commands = 0;

heh1 = 0;
heh2 = 0;
player_role_data = [];
default_role_data = [];

companies = 10;
progenitor = ePROGENITOR.NONE;
aspirant_trial = 0;
custom_advisors = {};

//default sector name to prevent potential crash
sector_name = "Terra Nova";
//default
load_to_ships = [
    2,
    0,
    0,
];
if (instance_exists(obj_creation)) {
    load_to_ships = obj_creation.load_to_ships;
}

penitent = 0;
penitent_max = 0;
penitent_current = 0;
penitent_end = 0;
man_size = 0;
home_planet = 2;

// Equipment- maybe the bikes should go here or something?          yes they should
equipment = {};

/// @type {Struct<Struct.ArtifactStruct>}
artifact_map = {};

squads = {};

// Ship Init

/// @type {Array<Struct.ShipStruct>}
ship_data = [];
/// @type {Struct.ShipWeaponInventory}
ship_weapon_inventory = new ShipWeaponInventory();
flagship = 0;

// Vehicle Init

var _max_companies = 11;
var _max_vehicles = 205;

last_ship = array_create_2d(_max_companies, _max_vehicles, {uid: "", name: ""});

veh_race = array_create_2d(_max_companies, _max_vehicles, 0);
veh_hp = array_create_2d(_max_companies, _max_vehicles, 100);
veh_chaos = array_create_2d(_max_companies, _max_vehicles, 0);
veh_lid = array_create_2d(_max_companies, _max_vehicles, -1);
veh_wid = array_create_2d(_max_companies, _max_vehicles, 2);
veh_uid = array_create_2d(_max_companies, _max_vehicles, 0);

veh_loc = array_create_2d(_max_companies, _max_vehicles, "");
veh_role = array_create_2d(_max_companies, _max_vehicles, "");
veh_wep1 = array_create_2d(_max_companies, _max_vehicles, "");
veh_wep2 = array_create_2d(_max_companies, _max_vehicles, "");
veh_wep3 = array_create_2d(_max_companies, _max_vehicles, "");
veh_upgrade = array_create_2d(_max_companies, _max_vehicles, "");
veh_acc = array_create_2d(_max_companies, _max_vehicles, "");

// Unit Init
/// @type {Array<Array<Struct.TTRPG_stats>>}
TTRPG = array_create(11, []);

company_spawn_buffs = [];
role_spawn_buffs = {};
previous_forge_masters = [];
recruit_trial = 0;
recruiting_type = "Death";
sector_handler = new SectorHandler();

gene_slaves = [];

adv = [];
dis = [];

chapter_data = new ChapterGameData();

if (instance_exists(obj_creation)) {
    custom = obj_creation.custom;
}

if (global.load == -1) {
    scr_initialize_custom();
}

#region save/load serialization

/// Called from save function to take all object variables and convert them to a json savable format and return it
serialize = function() {
    var _marines = array_create(0);
    for (var _coy = 0; _coy <= obj_ini.companies; _coy++) {
        for (var _mar = 0; _mar < array_length(obj_ini.TTRPG[_coy]); _mar++) {
            var _marine_json = jsonify_marine_struct(_coy, _mar, false);
            array_push(_marines, _marine_json);
        }
    }

    var _artifact_list = [];
    var _artifact_names = struct_get_names(artifact_map);
    var _artifact_len = array_length(_artifact_names);
    for (var k = 0; k < _artifact_len; k++) {
        var _artifact_name = _artifact_names[k];
        var _artifact = artifact_map[$ _artifact_name];
        array_push(_artifact_list, _artifact.to_json());
    }

    var _squad_copies = variable_clone(squads);

    var _squad_keys = struct_get_names(_squad_copies);
    for (var i = 0; i < array_length(_squad_keys); i++) {
        var _squad = _squad_copies[$ _squad_keys[i]];

        for (var s = 0; s < array_length(_squad.members); s++) {
            if (is_struct(_squad.members[s])) {
                _squad.members[s] = _squad.members[s].uid;
            }
        }
    }

    var _ship_data = [];
    for (var i = 0; i < array_length(ship_data); i++) {
        array_push(_ship_data, ship_data[i].to_data());
    }
    var _ship_weapon_inventory = ship_weapon_inventory.to_data();

    var save_data = {
        obj: object_get_name(object_index),
        x,
        y,
        custom_advisors,
        full_liveries,
        company_liveries,
        complex_livery_data,
        squad_types,
        artifact_list: _artifact_list,
        marine_structs: _marines,
        squad_structs: _squad_copies,
        equipment,
        gene_slaves, // squads // marines,
        chapter_data,
        chapter_squad_arrangement,
        player_role_data,
        ship_data: _ship_data,
        ship_weapon_inventory: _ship_weapon_inventory,
        sector_handler: sector_handler.save(),
    };

    if (variable_instance_exists(self, "last_ship")) {
        save_data.last_ship = last_ship;
    }

    var excluded_from_save = [
        "temp",
        "serialize",
        "deserialize",
        "role_spawn_buffs",
        "TTRPG",
        "squads",
        "squad_structs",
        "squad_types",
        "marines",
        "last_ship",
        "chapter_data",
        "chapter_squad_arrangement",
        "artifact_map",
        "sector_handler",
        "ship_data",
        "ship_weapon_inventory",
        "ship",
        "ship_id",
        "ship_uid",
        "ship_owner",
        "ship_class",
        "ship_size",
        "ship_leadership",
        "ship_hp",
        "ship_maxhp",
        "ship_location",
        "ship_shields",
        "ship_conditions",
        "ship_speed",
        "ship_turning",
        "ship_front_armour",
        "ship_other_armour",
        "ship_weapons",
        "ship_wep",
        "ship_wep_facing",
        "ship_wep_condition",
        "ship_capacity",
        "ship_carrying",
        "ship_contents",
        "ship_turrets",
        "ship_lost",
    ];

    copy_serializable_fields(id, save_data, excluded_from_save);

    save_data.company_lengths = [];
    for (var _coy = 0; _coy <= companies; _coy++) {
        array_push(save_data.company_lengths, company_length(_coy));
    }

    return save_data;
};

deserialize = function(save_data) {
    var exclusions = [
        "complex_livery_data",
        "full_liveries",
        "company_liveries",
        "squad_types",
        "marine_structs",
        "squad_structs",
        "chapter_data",
        "artifact", // old format arrays - skip auto-set
        "artifact_tags",
        "artifact_identified",
        "artifact_condition",
        "artifact_quality",
        "artifact_loc",
        "artifact_sid",
        "artifact_equipped",
        "artifact_struct",
        "artifact_list",
        "sector_handler",
        "company_lengths",
        "player_role_data",
        "ship_data",
        "ship_weapon_inventory",
        "ship_structs",
        "ship",
        "ship_id",
        "ship_uid",
        "ship_owner",
        "ship_class",
        "ship_size",
        "ship_leadership",
        "ship_hp",
        "ship_maxhp",
        "ship_location",
        "ship_shields",
        "ship_conditions",
        "ship_speed",
        "ship_turning",
        "ship_front_armour",
        "ship_other_armour",
        "ship_weapons",
        "ship_wep",
        "ship_wep_facing",
        "ship_wep_condition",
        "ship_capacity",
        "ship_carrying",
        "ship_contents",
        "ship_turrets",
        "ship_lost",
    ]; // skip automatic setting of certain vars, handle explicitly later

    // Automatic var setting
    var _all_names = struct_get_names(save_data);

    if (!array_contains(_all_names, "chapter_squad_arrangement")) {
        chapter_squad_arrangement = json_to_gamemaker(working_directory + $"main/squads/company_squad_builds.json", json_parse);
    }

    for (var i = 0; i < array_length(_all_names); i++) {
        var _var_name = _all_names[i];
        if (array_contains(exclusions, _var_name)) {
            continue;
        }

        var loaded_value = struct_get(save_data, _var_name);
        try {
            variable_instance_set(id, _var_name, loaded_value);
        } catch (e) {
            LOGGER.exception("Deserialization failed", e);
        }
    }

    // Set explicit vars here
    var livery_picker = new ColourItem(0, 0);
    livery_picker.scr_unit_draw_data();
    if (struct_exists(save_data, "full_liveries")) {
        variable_instance_set(id, "full_liveries", save_data.full_liveries);
    } else {
        variable_instance_set(id, "full_liveries", array_create(eROLE.MARINEEND, variable_clone(livery_picker.map_colour)));
    }
    livery_picker.populate_truncated_liveries_array();

    livery_picker.scr_unit_draw_data(-1);
    if (struct_exists(save_data, "company_liveries")) {
        variable_instance_set(id, "company_liveries", save_data.company_liveries);
    } else {
        variable_instance_set(id, "company_liveries", array_create(11, variable_clone(livery_picker.map_colour)));
    }

    livery_picker.scr_unit_draw_data();

    if (struct_exists(save_data, "complex_livery_data")) {
        variable_instance_set(id, "complex_livery_data", save_data.complex_livery_data);
    }
    if (struct_exists(save_data, "squad_types")) {
        variable_instance_set(id, "squad_types", save_data.squad_types);
    }

    if (struct_exists(save_data, "player_role_data")) {
        var _defaults = setup_default_gears();
        var _save = save_data.player_role_data;
        for (var i = 0; i < array_length(_save); i++) {
            if (!is_struct(_save[i])) {
                continue;
            }
            var _required_names = global.role_data_keys;
            for (var k = 0; k < array_length(_required_names); k++) {
                var _name = _required_names[k];
                if (struct_exists(_save[i], _name)) {
                    _defaults[i][$ _name] = _save[i][$ _name];
                }
            }
        }
        player_role_data = _defaults;
    }

    ship_data = [];
    if (struct_exists(save_data, "ship_data")) {
        for (var i = 0; i < array_length(save_data.ship_data); i++) {
            var _ship = new ShipStruct();
            _ship.load_data(save_data.ship_data[i]);
            array_push(ship_data, _ship);
        }
    } else if (struct_exists(save_data, "ship_structs")) {
        for (var i = 0; i < array_length(save_data.ship_structs); i++) {
            var _ship = new ShipStruct();
            _ship.load_data(save_data.ship_structs[i]);
            array_push(ship_data, _ship);
        }
    } else if (struct_exists(save_data, "ship")) {
        // Legacy parallel-array save migration.
        for (var i = 0; i < array_length(save_data.ship); i++) {
            if (save_data.ship[i] == "") {
                continue;
            }
            var _ship = new ShipStruct(save_data.ship_class[i]);
            _ship.name = save_data.ship[i];
            _ship.uid = string(save_data.ship_uid[i]);
            _ship.owner = save_data.ship_owner[i];
            _ship.size = save_data.ship_size[i];
            _ship.leadership = save_data.ship_leadership[i];
            _ship.hp = save_data.ship_hp[i];
            _ship.max_hp = save_data.ship_maxhp[i];
            _ship.location = save_data.ship_location[i];
            _ship.shields = save_data.ship_shields[i];
            _ship.conditions = save_data.ship_conditions[i];
            _ship.max_speed = save_data.ship_speed[i];
            _ship.turning_speed = save_data.ship_turning[i] / 60;
            _ship.front_armour = save_data.ship_front_armour[i];
            _ship.side_armour = save_data.ship_other_armour[i];
            _ship.capacity = save_data.ship_capacity[i];
            _ship.carrying = save_data.ship_carrying[i];
            _ship.turrets = array_create(save_data.ship_turrets[i], {});
            _ship.sprite_index = ship_default_sprite(_ship.class);
            for (var w = 0; w < array_length(save_data.ship_wep[i]); w++) {
                if (save_data.ship_wep[i][w] == "") {
                    continue;
                }
                array_push(_ship.weapons, new ShipWeapon(save_data.ship_wep[i][w], {
                    facing: save_data.ship_wep_facing[i][w],
                    condition: save_data.ship_wep_condition[i][w],
                }));
            }
            array_push(ship_data, _ship);
        }
    }

    if (struct_exists(save_data, "ship_weapon_inventory")) {
        ship_weapon_inventory = new ShipWeaponInventory(save_data.ship_weapon_inventory);
    } else {
        ship_weapon_inventory = new ShipWeaponInventory();
    }

    var _marine_structs = save_data[$ "marine_structs"];

    function load_marine_struct(company, marine, struct) {
        TTRPG[company][marine] = new TTRPG_stats("chapter", company, marine, "blank");
        TTRPG[company][marine].load_json_data(struct);
    }

    var _company_lengths = struct_exists(save_data, "company_lengths") ? save_data.company_lengths : array_create(companies + 1, 501);
    for (var _coy = 0; _coy <= companies; _coy++) {
        for (var _mar = 0; _mar < _company_lengths[_coy]; _mar++) {
            TTRPG[_coy][_mar] = undefined;
        }
    }

    if (is_array(_marine_structs)) {
        var _m_ar_len = array_length(_marine_structs);
        for (var m = 0; m < _m_ar_len; m++) {
            var _marine_json = _marine_structs[m];
            var _coy = _marine_json.company;
            var _mar = _marine_json.marine_number;
            load_marine_struct(_coy, _mar, _marine_json);
        }
    }

    var _squad_structs = save_data[$ "squad_structs"];
    if (is_struct(_squad_structs)) {
        squads = {};
        var _squad_uids = struct_get_names(_squad_structs);
        var _squad_count = array_length(_squad_uids);
        for (var i = 0; i < _squad_count; i++) {
            var _squad_uid = _squad_uids[i];
            var _data = _squad_structs[$ _squad_uid];
            var _squad = new UnitSquad();
            try {
                _squad.load(_data);
            } catch (e) {
                LOGGER.exception("Failed to load squad " + _squad_uid, e);
            }
        }
    }

    artifact_map = {};
    if (struct_exists(save_data, "artifact_list")) {
        try {
            load_artifact_list(save_data.artifact_list);
        } catch (e) {
            LOGGER.exception("Failed to load artifact list", e);
        }
    }

    if (struct_exists(save_data, "gene_slaves")) {
        variable_instance_set(id, "gene_slaves", save_data.gene_slaves);
    }

    if (struct_exists(save_data, "chapter_data")) {
        chapter_data = new ChapterGameData(save_data.chapter_data);
    }

    if (struct_exists(save_data, "sector_handler")) {
        with (obj_ini.sector_handler) {
            move_data_to_current_scope(save_data.sector_handler);
        }
    }
};

#endregion
