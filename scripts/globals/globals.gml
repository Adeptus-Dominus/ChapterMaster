global.list_basic_power_armour = [
    "MK7 Aquila",
    "MK6 Corvus",
    "MK5 Heresy",
    "MK8 Errant",
    "MK4 Maximus",
    "MK3 Iron Armour",
    "Power Armour",
];

global.list_terminator_armour = [
    "Terminator Armour",
    "Tartaros",
    "Cataphractii",
];

// Faction display names, indexed by eFACTION. The English values double as the localization
// keys. faction_names_en is the pristine English source and is NEVER mutated; faction_names is
// the live display array rebuilt from it on each language change, so switching back to English
// restores the original English names (an in-place mutation would lose them). Reads like
// global.faction_names[eFACTION.X] pick up the current language without a localize() call
// during draw.
global.faction_names_en = [
    "",
    "Your Chapter",
    "Imperium of Man",
    "Adeptus Mechanicus",
    "Inquisition",
    "Ecclesiarchy",
    "Eldar",
    "Orks",
    "Tau Empire",
    "Tyranid Hive",
    "Chaos",
    "Heretics",
    "Genestealer Cults",
    "Necron Dynasties",
];

global.faction_names = global.faction_names_en;

// Chapter-stat rating labels shown on the creation screen, indexed 0..10 by stat value.
// Same pristine-English-source / live-localized-array pattern as faction_names so the draw
// path never allocates or translates per frame; refresh via LocalizationManager.refresh_locale_globals().
global.chapter_strength_ratings_en = [
    "",
    "Decimated",
    "Reduced",
    "Reduced",
    "Reduced",
    "Average",
    "Above Average",
    "Above Average",
    "Considerable",
    "Considerable",
    "Overwhelming",
];
global.chapter_cooperation_ratings_en = [
    "",
    "Antagonistic",
    "Uncooperative",
    "Uncooperative",
    "Uncooperative",
    "Neutral",
    "Trusted",
    "Trusted",
    "Trusted",
    "Trusted",
    "Exemplary",
];
global.chapter_geneseed_ratings_en = [
    "",
    "Abnormal",
    "Horrible",
    "Horrible",
    "Bad",
    "Bad",
    "Mediocre",
    "Mediocre",
    "Good",
    "Good",
    "Perfect",
];

global.chapter_strength_ratings = global.chapter_strength_ratings_en;
global.chapter_cooperation_ratings = global.chapter_cooperation_ratings_en;
global.chapter_geneseed_ratings = global.chapter_geneseed_ratings_en;

// Planet info screen labels, rebuilt on language change in refresh_locale_globals().
// Same pristine-English-source / live-localized-array pattern as faction_names so the
// draw path never allocates or translates per frame.
global.planet_forti_en = [
    "None",
    "Sparse",
    "Light",
    "Moderate",
    "Heavy",
    "Major",
    "Extreme",
];
global.presence_factions_en = [
    "Adeptas",
    "Orks",
    "Tau",
    "Tyranids",
    "Chaos",
    "Heretics",
    "Daemons",
    "Necrons",
];
global.presence_blurbs_en = [
    "Minima",
    "Parvus",
    "Moderatus",
    "Significus",
    "Enormicus",
    "Extremis",
];
global.planet_size_en = [
    "",
    "Small",
    "Medium",
    "Large",
];

global.planet_forti = global.planet_forti_en;
global.presence_factions = global.presence_factions_en;
global.presence_blurbs = global.presence_blurbs_en;
global.planet_size = global.planet_size_en;

global.xenos_factions = [
    eFACTION.ELDAR,
    eFACTION.ORK,
    eFACTION.TAU,
    eFACTION.TYRANIDS,
];

global.alliance_grades = [
    "Hated",
    "Hostile",
    "Suspicious",
    "Uneasy",
    "Neutral",
    "Allies",
    "Close Allies",
    "Battle Brothers",
];

global.chapter_name = "None";
global.game_seed = 0;
global.ui_click_lock = false;
global.base_component_surface = -1;

global.save_version = 0;
global.returned = 0;
global.debug = false;
global.load = 0;
global.cheat_req = false;
global.cheat_gene = false;
global.cheat_disp = false;
global.cheat_debug = false;
global.language = LANG_EN;

// Locale codes of shipped languages, and their display names in their own language.
global.available_languages = [
    LANG_EN,
    LANG_ZH,
    LANG_FR,
];
global.language_display_names = {};
global.language_display_names[$ LANG_EN] = "English";
global.language_display_names[$ LANG_ZH] = "中文";
global.language_display_names[$ LANG_FR] = "Français";

global.culture_styles = [
    "Greek",
    "Roman",
    "Knightly",
    "Gladiator",
    "Mongol",
    "Feral",
    "Flame Cult",
    "Mechanical Cult",
    "Prussian",
    "Cthonian",
    "Alpha",
    "Ultra",
    "Renaissance",
    "Blood",
    "Angelic",
    "Crusader",
    "Gothic",
    "Wolf Cult",
    "Runic",
];

global.force_strength_descriptions = [
    "None",
    "Minimal",
    "Sparse",
    "Moderate",
    "Numerous",
    "Very Numerous",
    "Overwhelming",
];

global.star_name_colors = [
    c_gray,
    c_white, // Player
    #7a7a7a, // Imperium
    #B22222, // Mechanicus
    c_white, // Inquisition
    c_white, // Ecclesiarchy
    #FF8000, // Eldar
    #009500, // Orks
    #FECB01, // Tau
    #AD5272, // Tyranids
    c_dkgray, // Chaos
    c_dkgray, // Heretics
    #AD5272, // why 12 is skipped in general, we will never know
    #80FF00, // Necrons
];

// Equipment slot keys, aligned with enum eEQUIPMENT_SLOT ordering.
global.unit_equip_slots = [
    "wep1",
    "wep2",
    "armour",
    "gear",
    "mobi",
    "all",
];

global.marine_equipment_getters = [
    "weapon_one",
    "weapon_two",
    "armour",
    "gear",
    "mobility_item",
]

global.role_data_keys = [
    "wep1",
    "wep2",
    "armour",
    "gear",
    "mobi",
    "role",
    "available_to_player",
];

// Human-readable labels for equipment slots.
global.unit_equip_slots_display = [
    "First Weapon",
    "Second Weapon",
    "Armour",
    "Gear",
    "Back/Mobility",
    "ALL",
];

// Ordered quality tiers for equipment.
global.equipment_qualities = [
    "shoddy",
    "standard",
    "master_crafted",
    "artifact",
];

global.equipment_tags = [
    {
        name : "Heavy Ranged",
        type : "weapon",
        tag : "heavy_ranged"
    },
    {
        name : STR_ANY_POWER_ARMOUR,
        type : "armour",
        tag :"power_armour"
    },
    {
        name : STR_ANY_TERMINATOR_ARMOUR, 
        type : "armour", 
        tag : "terminator"
    },
    {
        name : "Pistols", 
        type : "weapon",
        tag : "pistol"
    },
    {
        name : "Flame Weapons", 
        type : "weapon",
        tag : "flame"
    },
    {
        name : "Power Weapons", 
        type : "weapon",
        tag : "power"
    },
    {
        name : "Chain Weapons", 
        type : "weapon",
        tag : "chain"
    },
]

// Tag sets are derived from equipment_tags, so a new set only needs one entry there.
global.armour_tag_sets = [];
global.weapon_tag_sets = [];
for (var i = 0; i < array_length(global.equipment_tags); i++) {
    var _equipment_set = global.equipment_tags[i];
    switch (_equipment_set.type) {
        case "armour":
            array_push(global.armour_tag_sets, _equipment_set.name);
            break;
        case "weapon":
            array_push(global.weapon_tag_sets, _equipment_set.name);
            break;
    }
}

global.string_to_enum_roles_map = {
    none: eROLE.NONE,
    chapter_master: eROLE.CHAPTERMASTER,
    honour_guard: eROLE.HONOURGUARD,
    veteran: eROLE.VETERAN,
    terminator: eROLE.TERMINATOR,
    captain: eROLE.CAPTAIN,
    dreadnought: eROLE.DREADNOUGHT,
    champion: eROLE.CHAMPION,
    tactical: eROLE.TACTICAL,
    devastator: eROLE.DEVASTATOR,
    assault: eROLE.ASSAULT,
    ancient: eROLE.ANCIENT,
    scout: eROLE.SCOUT,
    chaplain: eROLE.CHAPLAIN,
    apothecary: eROLE.APOTHECARY,
    techmarine: eROLE.TECHMARINE,
    librarian: eROLE.LIBRARIAN,
    sergeant: eROLE.SERGEANT,
    veteran_sergeant: eROLE.VETERANSERGEANT,
    forgemaster: eROLE.FORGEMASTER,
    chief_librarian: eROLE.CHIEFLIBRARIAN,
    master_apothecary: eROLE.MASTERAPOTHECARY,
    master_chaplain: eROLE.MASTERCHAPLAIN,
    codiciery: eROLE.CODICIERY,
    lexicanum: eROLE.LEXICANUM,
    librarian_aspirant: eROLE.LIBRARIANASPIRANT,
    apothecary_aspirant: eROLE.APOTHECARYASPIRANT,
    chaplain_aspirant: eROLE.CHAPLAINASPIRANT,
    techmarine_aspirant: eROLE.TECHMARINEASPIRANT,
};
