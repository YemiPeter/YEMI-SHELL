.pragma library
// YEMI-Shell: which island cards have more than one design, and the setting each design is kept in (owner, 2026-12-26:
// switch a card's design on the island itself). One table, so the island's edit key and any later list in
// Settings read the same names. First design = the card's default. Tested in tests/js/carddesigns.test.js, which
// also checks every key against the card's own list.
// The month calendar is not here: it has its own key for this, on the card.
//   page   the island page (IslandDashboard.qml); page 13 holds several cards, told apart by kind
var CARDS = [
    { card: "notifications", page: 4, flag: "islandNotifLook", designs: [["apps", "Apps"], ["stacks", "Stacks"]] },
    { card: "tray", page: 6, flag: "islandTrayLook", designs: [["big", "Big file"], ["shelf", "Shelf"], ["list", "List"]] },
    { card: "clipboard", page: 7, flag: "islandClipLook", designs: [["board", "Board"], ["row", "Row"]] },
    { card: "ai", page: 9, flag: "islandAiLook", designs: [["sessions", "Sessions"], ["agents", "Agents"], ["today", "Today"]] },
    { card: "sound", page: 10, flag: "islandSoundLook", designs: [["devices", "Devices"], ["desk", "Desk"], ["list", "List"]] },
    { card: "live", page: 11, flag: "islandLiveLook", designs: [["list", "List"], ["hero", "Big card"]] },
    { card: "awake", page: 12, flag: "islandAwakeLook", designs: [["ruler", "Ruler"], ["dial", "Dial"], ["cup", "Cup"]] },
    { card: "display", page: 13, kind: "display", flag: "islandDisplayLook", designs: [["horizon", "Horizon"], ["dial", "Dial"], ["faders", "Faders"]] },
    { card: "volume", page: 13, kind: "volume", flag: "islandVolumeLook", designs: [["wave", "Wave"], ["dial", "Dial"], ["faders", "Faders"]] },
    { card: "wifi", page: 13, kind: "wifi", flag: "islandWifiLook", designs: [["radar", "Radar"], ["list", "List"], ["glow", "Glow"]] },
    { card: "bluetooth", page: 13, kind: "bluetooth", flag: "islandBluetoothLook", designs: [["device", "Device"], ["list", "List"], ["tiles", "Tiles"]] }
];

// The card an open page shows, or null when it has one design only.
function cardFor(page, kind) {
    for (var i = 0; i < CARDS.length; i++)
        if (CARDS[i].page === page && (!CARDS[i].kind || CARDS[i].kind === kind)) return CARDS[i];
    return null;
}

// The design in use: the saved one, or the default when it is unknown.
function current(card, saved) {
    if (!card) return "";
    for (var i = 0; i < card.designs.length; i++) if (card.designs[i][0] === saved) return saved;
    return card.designs[0][0];
}
