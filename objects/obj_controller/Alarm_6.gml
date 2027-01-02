// Shows the selected units to land or raid a planet
if ((menu == eMENU.MANAGE) && (managing > 0)) {
    // TODO look to serialize the vars in here and in the rest of the code with a data structure.
    // marine types
    var cap = 0, apo = 0, chap = 0, bear = 0, tct = 0, assa = 0, dev = 0, sco = 0, hon = 0, ve = 0, ter = 0, oth = 0, drea = 0, vdrea = 0, codi = 0, lexi = 0, lib = 0, tech = 0, sgt = 0, vet_sgt = 0, champ = 0;
    // vehicle types
    var rhi = 0, pre = 0, lrad = 0, lspi = 0, whi = 0, unit;
    // non chapter units
    otha = 0;

    var manz = 0, vanz = 0, stahp = 0;
    sel_promoting = 1;
    for (var f = 0; f < array_length(display_unit); f++) {
        if (man_sel[f] == 1) {
            if (man[f] == "man") {
                unit = display_unit[f];
                if (ma_promote[f] == 0 && (!unit.IsSpecialist(SPECIALISTS_RANK_AND_FILE)) && (!unit.IsSpecialist(SPECIALISTS_SQUAD_LEADERS)) && (!unit.IsSpecialist(SPECIALISTS_VETERANS))) {
                    sel_promoting = -1;
                }
            }

            if ((ma_role[f] == "Ork Sniper") || (ma_role[f] == "Flash Git") || (ma_role[f] == "Crusader") || (ma_role[f] == "Skitarii")) {
                otha = 1;
            }
            if ((ma_role[f] == "Sister of Battle") || (ma_role[f] == "Sister Hospitaler") || (ma_role[f] == "Ranger")) {
                otha = 1;
            }
            if (otha > 0) {
                stahp = 1;
            }

            //TODO replace with index
            // sets up count for the marines
            if (man[f] == "man") {
                manz += 1;
                if (unit.role() == obj_ini.player_role_data[eROLE.CAPTAIN].role) {
                    cap += 1;
                } else if (unit.role() == obj_ini.player_role_data[eROLE.APOTHECARY].role) {
                    apo += 1;
                } else if (unit.role() == obj_ini.player_role_data[eROLE.CHAPLAIN].role) {
                    chap += 1;
                } else if (unit.role() == obj_ini.player_role_data[eROLE.LIBRARIAN].role) {
                    lib += 1;
                } else if (unit.role() == obj_ini.player_role_data[eROLE.TECHMARINE].role) {
                    tech += 1;
                } else if (unit.role() == obj_ini.player_role_data[eROLE.DREADNOUGHT].role) {
                    if (unit.has_trait("ancient")) {
                        vdrea++;
                    } else {
                        drea++;
                    }
                } else if (unit.role() == obj_ini.player_role_data[eROLE.ANCIENT].role) {
                    bear += 1;
                } else if (unit.role() == obj_ini.player_role_data[eROLE.TACTICAL].role) {
                    tct += 1;
                } else if (unit.role() == obj_ini.player_role_data[eROLE.ASSAULT].role) {
                    assa += 1;
                } else if (unit.role() == obj_ini.player_role_data[eROLE.DEVASTATOR].role) {
                    dev += 1;
                } else if (unit.role() == obj_ini.player_role_data[eROLE.SCOUT].role) {
                    sco += 1;
                } else if (unit.role() == obj_ini.player_role_data[eROLE.HONOURGUARD].role) {
                    hon += 1;
                } else if (unit.role() == obj_ini.player_role_data[eROLE.VETERAN].role) {
                    ve += 1;
                } else if (unit.role() == obj_ini.player_role_data[eROLE.TERMINATOR].role) {
                    ter += 1;
                } else if (unit.role() == obj_ini.player_role_data[eROLE.SERGEANT].role) {
                    sgt++;
                } else if (unit.role() == obj_ini.player_role_data[eROLE.VETERANSERGEANT].role) {
                    vet_sgt++;
                } else if (unit.role() == "Codiciery") {
                    codi += 1;
                } else if (unit.role() == "Lexicanum") {
                    lexi += 1;
                } else if (unit.role() == obj_ini.player_role_data[eROLE.CHAMPION].role) {
                    champ += 1;
                }
            }
            // sets up count for the vehicles
            // TODO This needs to be extended to accomodate the selection text like the man ones
            if (man[f] == "vehicle") {
                vanz += 1;
                if (ma_role[f] == "Land Raider") {
                    lrad += 1;
                }
                if (ma_role[f] == "Rhino") {
                    rhi += 1;
                }
                if (ma_role[f] == "Predator") {
                    pre += 1;
                }
                if (ma_role[f] == "Land Speeder") {
                    lspi += 1;
                }
                if (ma_role[f] == "Whirlwind") {
                    whi += 1;
                }
            }
        }
    }

    selecting_dudes = "";
    // Infantry text
    if (cap > 0) {
        selecting_dudes += string(cap) + " " + string(obj_ini.player_role_data[eROLE.CAPTAIN].role);
        if (cap > 1) {
            selecting_dudes += "s";
        }
        selecting_dudes += ", ";
    }
    if (chap > 0) {
        selecting_dudes += string(chap) + " " + string(obj_ini.player_role_data[eROLE.CHAPLAIN].role);
        if (chap > 1) {
            selecting_dudes += "s";
        }
        selecting_dudes += ", ";
    }
    if (champ > 0) {
        selecting_dudes += $"{champ} {obj_ini.player_role_data[eROLE.CHAMPION].role}";
        if (champ > 1) {
            selecting_dudes += "s";
        }
        selecting_dudes += ", ";
    }
    if (apo > 0) {
        selecting_dudes += string(apo) + " " + string(obj_ini.player_role_data[eROLE.APOTHECARY].role);
        if (apo > 1) {
            selecting_dudes += "s";
        }
        selecting_dudes += ", ";
    }
    if (lib > 0) {
        selecting_dudes += string(lib) + " " + string(obj_ini.player_role_data[eROLE.LIBRARIAN].role);
        if (lib > 1) {
            selecting_dudes += "s";
        }
        selecting_dudes += ", ";
    }
    if (codi > 0) {
        selecting_dudes += string(codi) + " Codiciery";
        if (codi > 1) {
            selecting_dudes += "s";
        }
        selecting_dudes += ", ";
    }
    if (lexi > 0) {
        selecting_dudes += string(lexi) + " Lexicanum";
        if (lexi > 1) {
            selecting_dudes += "s";
        }
        selecting_dudes += ", ";
    }
    if (bear > 0) {
        selecting_dudes += string(bear) + " " + string(obj_ini.player_role_data[eROLE.ANCIENT].role);
        if (bear > 1) {
            selecting_dudes += "s";
        }
        selecting_dudes += ", ";
    }
    if (hon > 0) {
        selecting_dudes += string(hon) + " " + string(obj_ini.player_role_data[eROLE.HONOURGUARD].role);
        if (hon > 1) {
            selecting_dudes += "s";
        }
        selecting_dudes += ", ";
    }
    if (tech > 0) {
        selecting_dudes += string(tech) + " " + string(obj_ini.player_role_data[eROLE.TECHMARINE].role);
        if (tech > 1) {
            selecting_dudes += "s";
        }
        selecting_dudes += ", ";
    }
    if (ter > 0) {
        selecting_dudes += string(ter) + " Terminator";
        if (ter > 1) {
            selecting_dudes += "s";
        }
        selecting_dudes += ", ";
    }
    if (ve > 0) {
        selecting_dudes += string(ve) + " " + string(obj_ini.player_role_data[eROLE.VETERAN].role);
        if (ve > 1) {
            selecting_dudes += "s";
        }
        selecting_dudes += ", ";
    }
    if (tct > 0) {
        selecting_dudes += string(tct) + " " + string(obj_ini.player_role_data[eROLE.TACTICAL].role);
        if (tct > 1) {
            selecting_dudes += "s";
        }
        selecting_dudes += ", ";
    }
    if (dev > 0) {
        selecting_dudes += string(dev) + " " + string(obj_ini.player_role_data[eROLE.DEVASTATOR].role);
        if (dev > 1) {
            selecting_dudes += "s";
        }
        selecting_dudes += ", ";
    }
    if (assa > 0) {
        selecting_dudes += string(assa) + " " + string(obj_ini.player_role_data[eROLE.ASSAULT].role);
        if (assa > 1) {
            selecting_dudes += "s";
        }
        selecting_dudes += ", ";
    }
    if (sco > 0) {
        selecting_dudes += string(sco) + " " + string(obj_ini.player_role_data[eROLE.SCOUT].role);
        if (sco > 1) {
            selecting_dudes += "s";
        }
        selecting_dudes += ", ";
    }
    if (drea > 0) {
        selecting_dudes += string(drea) + " " + string(obj_ini.player_role_data[eROLE.DREADNOUGHT].role);
        if (drea > 1) {
            selecting_dudes += "s";
        }
        selecting_dudes += ", ";
    }
    if (vdrea > 0) {
        selecting_dudes += string(vdrea) + " Venerable Dreadnought";
        if (vdrea > 1) {
            selecting_dudes += "s";
        }
        selecting_dudes += ", ";
    }
    if (sgt > 0) {
        selecting_dudes += string(sgt) + " " + string(obj_ini.player_role_data[eROLE.SERGEANT].role);
        if (sgt > 1) {
            selecting_dudes += "s";
        }
        selecting_dudes += ", ";
    }
    if (vet_sgt > 0) {
        selecting_dudes += string(vet_sgt) + " " + string(obj_ini.player_role_data[eROLE.VETERANSERGEANT].role);
        if (vet_sgt > 1) {
            selecting_dudes += "s";
        }
        selecting_dudes += ", ";
    }
    // Vehicle text
    if (lrad > 0) {
        selecting_dudes += string(lrad) + " Land Raider";
        if (lrad > 1) {
            selecting_dudes += "s";
        }
        selecting_dudes += ", ";
    }
    if (pre > 0) {
        selecting_dudes += string(pre) + " Predator";
        if (pre > 1) {
            selecting_dudes += "s";
        }
        selecting_dudes += ", ";
    }
    if (rhi > 0) {
        selecting_dudes += string(rhi) + " Rhino";
        if (rhi > 1) {
            selecting_dudes += "s";
        }
        selecting_dudes += ", ";
    }
    if (whi > 0) {
        selecting_dudes += string(whi) + " Whirlwind";
        if (whi > 1) {
            selecting_dudes += "s";
        }
        selecting_dudes += ", ";
    }
    if (lspi > 0) {
        selecting_dudes += string(lspi) + " Land Speeder";
        if (lspi > 1) {
            selecting_dudes += "s";
        }
        selecting_dudes += ", ";
    }

    if (string_length(selecting_dudes) > 0) {
        selecting_dudes = string_delete(selecting_dudes, string_length(selecting_dudes), 2);
    }

    if (man_size == 0) {
        selecting_location = "";
    }

    if ((vanz > 0) && (manz == 0) && (stahp == 0)) {
        sel_promoting = 1;
        alarm[6] = 15;
        exit;
    }
    if ((drea + vdrea) > 0) {
        sel_promoting = -1;
    }
    if (((cap + apo + chap + bear + tct + assa + dev + sco + hon + ve + ter + oth + lib + codi + lexi + tech) >= 1) && (sel_promoting != -1)) {
        sel_promoting = 1;
    }
    if ((manz > 0) && (vanz > 0)) {
        sel_promoting = -1;
    }
    if (man_size == 0) {
        sel_promoting = -1;
    }

    if ((lib > 0) && ((lexi + codi + cap + apo + chap + bear + tct + assa + dev + sco + hon + ve + ter + oth + drea + vdrea + tech) > 0)) {
        sel_promoting = -1;
    }
    if (lib > 1) {
        sel_promoting = -1;
    }
    if ((codi > 0) && ((lexi + lib + cap + apo + chap + bear + tct + assa + dev + sco + hon + ve + ter + oth + drea + vdrea + tech) > 0)) {
        sel_promoting = -1;
    }
    if (codi > 1) {
        sel_promoting = -1;
    }
    if ((lexi > 0) && ((codi + lib + cap + apo + chap + bear + tct + assa + dev + sco + hon + ve + ter + oth + drea + vdrea + tech) > 0)) {
        sel_promoting = -1;
    }
    if (lexi > 1) {
        sel_promoting = -1;
    }
    if ((apo > 0) && ((lib + lexi + codi + cap + chap + bear + tct + assa + dev + sco + hon + ve + ter + oth + drea + vdrea + tech) > 0)) {
        sel_promoting = -1;
    }
    if (apo > 1) {
        sel_promoting = -1;
    }
    if ((chap > 0) && ((lib + lexi + codi + cap + apo + bear + tct + assa + dev + sco + hon + ve + ter + oth + drea + vdrea + tech) > 0)) {
        sel_promoting = -1;
    }
    if (chap > 1) {
        sel_promoting = -1;
    }

    if (stahp > 0) {
        sel_promoting -= 1;
    }

    if (sel_promoting == -1) {
        sel_promoting = 0;
    }
    alarm[6] = 7;
} else {
    sel_promoting = 0;
}
