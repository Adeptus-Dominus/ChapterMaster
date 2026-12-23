function scr_thought() {
    var fv, fv1;
    fv = "";
    fv1 = floor(random(47)) + 1;

    var _thought_key = "THOUGHT_" + (fv1 < 10 ? "0" : "") + string(fv1);
    fv = localize(_thought_key);

    fv1 = floor(random(50000)) + 1;
    if (fv1 == 135) {
        fv = choose(localize("THOUGHT_DUKE_BET"), localize("THOUGHT_DUKE_LOVE"));
    }

    return fv;
}
