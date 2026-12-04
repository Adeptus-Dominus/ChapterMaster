if ((hp < maxhp) && (ship_id != 0)) {
    obj_fleet.ships_damaged += 1;
    var _ship = fetch_ship(ship_id);
    _ship.hp = hp;
    _ship.weapons = weapons;

    if (hp <= 0) {
        // Combat loss is resolved by scr_ini_ship_cleanup from hp.
    }

    if ((ship_id == 1) && (obj_ini.fleet_type == ePLAYER_BASE.HOME_WORLD) && (_ship.class == "Battle Barge")) {
        if (obj_controller.und_gene_vaults == 0) {
            obj_controller.gene_seed = 0;
            destroy_all_gene_slaves(false);
        }
        if (obj_controller.und_gene_vaults > 0) {
            obj_controller.gene_seed -= floor(obj_controller.gene_seed / 10);
        }
    }
}
