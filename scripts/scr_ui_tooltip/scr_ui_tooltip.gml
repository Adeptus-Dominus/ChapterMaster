/// @desc Handles tooltip logics around the main play screen
/// @returns {Undefined}
function scr_ui_tooltip() {
    if ((selected != noone) && (!instance_exists(selected))) {
        selected = noone;
    }

    var tooltip = "";

    // Requisition income tooltip
    if (scr_hit(5, 10, 137, 38)) {
        tooltip = income_handler.income_tooltip();

        if (tooltip != "") {
            tooltip_draw(tooltip);
        }
    }

    // Current Loyalty tooltip
    if (scr_hit(247, 10, 328, 38)) {
        for (var i = 1; i <= 20; i++) {
            if (loyal_num[i] > 1) {
                tooltip += string(loyal[i]) + ": -" + string(loyal_num[i]) + "#";
            }
        }

        if (tooltip != "") {
            tooltip_draw(tooltip);
        } else {
            tooltip_draw("Loyalty");
        }
    }

    // Stored Gene-Seed tooltip
    if (scr_hit(373, 10, 443, 38)) {
        tooltip = "Gene-Seed#" + obj_controller.apothecary_string;
        tooltip_draw(tooltip);
    }
    // Current Astartes tooltip
    if (scr_hit(478, 3, 552, 38)) {
        tooltip = "Astartes (Normal/Command)#" + string(obj_controller.marines);
        tooltip_draw(tooltip);
    }
    // Turn tooltip
    if ((menu == eMENU.DEFAULT) && (diplomacy <= 0)) {
        if (scr_hit(1435, 40, 1580, 267)) {
            tooltip = $"Turn :{obj_controller.turn}";
            tooltip_draw(tooltip);
        }
    }
    // Forge Points income tooltip
    if (scr_hit(153, 10, 241, 38)) {
        tooltip_draw(obj_controller.forge_string);
    }

    // Penitence/Blood Debt tooltip
    if (scr_hit(923, 10, 1060, 38) && (penitent == 1)) {
        var bd_decay_rate = min(0, (((penitent_turn + 1) * (penitent_turn + 1)) - 512) * -1);

        if (obj_controller.blood_debt == 1) {
            tooltip = "Blood Spilled: " + string(penitent_current);
            tooltip += "#Blood Debt: " + string(penitent_max);
            tooltip += "#Decay Rate: " + string(bd_decay_rate);

            tooltip += "##Attacking enemies, Raiding enemies, and losing Astartes will lower your Chapter's Blood Debt.  Over time it decays.  Bombarding enemies will prevent decay.";
        }
        if (obj_controller.blood_debt == 0) {
            tooltip = "Current Penitence: " + string(penitent_current);
            tooltip += "#Required Penitence: " + string(penitent_max);

            tooltip += "##Penitence will be gained slowly over time.  After the timer runs out your Chapter will no longer be considered Penitent.";
        }

        if (tooltip != "") {
            tooltip_draw(tooltip);
        }
    }
}
