.pragma library
// YEMI-Shell: what the Settings window's Dynamic Island page offers (qi/yemi/settingspages/IslandSettings.qml; owner,
// 2026-12-26). Each look lists its choices in the island's own words, the default first; keys are the values the
// island reads (docs/FLAGS.md). Plain data here so Node can check it against Flags.qml (tests/js/islandsettings.test.js).

var MATERIALS = [{ key: "dynamic", label: "Dynamic" }, { key: "solid", label: "Solid" }];

var LOOKS = [
    { flag: "islandNotifLook", name: "Notifications", options: [{ key: "apps", label: "Apps" }, { key: "stacks", label: "Stacks" }] },
    { flag: "islandTrayLook", name: "File tray", options: [{ key: "big", label: "Big file" }, { key: "shelf", label: "Shelf" }, { key: "list", label: "List" }] },
    { flag: "islandSoundLook", name: "Sound sources", options: [{ key: "devices", label: "Devices" }, { key: "desk", label: "Desk" }, { key: "list", label: "List" }] },
    { flag: "islandClipLook", name: "Clipboard", options: [{ key: "board", label: "Board" }, { key: "row", label: "Row" }] },
    { flag: "islandLiveLook", name: "Live activities", options: [{ key: "list", label: "List" }, { key: "hero", label: "Big card" }] },
    { flag: "islandAwakeLook", name: "Stay awake", options: [{ key: "ruler", label: "Ruler" }, { key: "dial", label: "Dial" }, { key: "cup", label: "Cup" }] },
    { flag: "islandAiLook", name: "AI", options: [{ key: "sessions", label: "Sessions" }, { key: "agents", label: "Agents" }, { key: "today", label: "Today" }] },
    { flag: "islandCalendarLook", name: "Calendar", options: [{ key: "clean", label: "Clean" }, { key: "busy", label: "Busy" }, { key: "weeks", label: "Weeks" }, { key: "agenda", label: "Agenda" }] },
    { flag: "islandDisplayLook", name: "Display card", options: [{ key: "horizon", label: "Horizon" }, { key: "dial", label: "Dial" }, { key: "faders", label: "Faders" }] },
    { flag: "islandVolumeLook", name: "Volume card", options: [{ key: "wave", label: "Wave" }, { key: "dial", label: "Dial" }, { key: "faders", label: "Faders" }] },
    { flag: "islandWifiLook", name: "Wi-Fi card", options: [{ key: "radar", label: "Radar" }, { key: "list", label: "List" }, { key: "glow", label: "Glow" }] },
    { flag: "islandBluetoothLook", name: "Bluetooth card", options: [{ key: "device", label: "Device" }, { key: "list", label: "List" }, { key: "tiles", label: "Tiles" }] }
];

var NOTIF_POP = [{ key: "drop", label: "Drop" }, { key: "glance", label: "Glance" }, { key: "stack", label: "Stack" }];

var CARDS = [
    { flag: "islandDisplayCard", name: "Display" },
    { flag: "islandVolumeCard", name: "Volume" },
    { flag: "islandPowerCard", name: "Power" },
    { flag: "islandWifiCard", name: "Wi-Fi" },
    { flag: "islandBluetoothCard", name: "Bluetooth" }
];

// The chosen key, or the default (the first) when the setting holds something unknown.
function current(value, options) {
    for (var i = 0; i < options.length; i++) if (options[i].key === value) return value;
    return options.length ? options[0].key : "";
}
