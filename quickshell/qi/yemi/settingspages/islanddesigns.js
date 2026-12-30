.pragma library
// YEMI-Shell: Settings → Dynamic Island, "Island designs" (owner's pick, 2026-12-27: a list that opens): every design with no
// edit key of its own, because there is no open card to put one on: what the closed island shows in each situation, and how
// a notification arrives. The open cards' designs are in notchdesign/carddesigns.js. First design = the default.
// Since 2026-12-30 everything the closed island shows has one design (the owner's; qi/yemi/notchshow), so those lines are only On or Off;
// whatever look was saved before, but "off", is On.
// Tested in tests/js/islanddesigns.test.js, which checks every key against the island's own lists.
//   mac    said in place of `when` in the Mac style, where the bar does it and the design counts for the island alone
//   kind   which sample FaceSample.qml draws;  off: may be turned off (setting "off")
var ROWS = [
    { kind: "clock", name: "Clock", when: "Nothing is going on", flag: "islandRestClock", off: true,
      designs: [["twotone", "On"]] },
    { kind: "timer", name: "Timer", when: "A timer is running", flag: "islandRestTimer", off: true,
      designs: [["ring", "On"]] },
    { kind: "stopwatch", name: "Stopwatch", when: "The stopwatch is running", flag: "islandRestStopwatch", off: true,
      designs: [["ring", "On"]] },
    { kind: "pomodoro", name: "Pomodoro", when: "A focus round or a break", flag: "islandRestPomodoro", off: true,
      designs: [["ring", "On"]] },
    { kind: "meeting", name: "Meeting soon", when: "A call is about to start", flag: "islandRestMeeting", off: true,
      designs: [["ring", "On"]] },
    { kind: "hot", name: "Running hot", when: "The processor is very warm", flag: "islandRestHot", off: true,
      designs: [["chip", "On"]] },
    { kind: "record", name: "Screen recording", when: "The screen is being recorded", flag: "islandRestRecord", off: true,
      designs: [["stop", "On"]] },
    { kind: "miccam", name: "Mic and camera", when: "An app is using them", flag: "islandRestMicCam", off: true,
      designs: [["who", "On"]] },
    { kind: "progress", name: "Something in progress", when: "A copy, a download or an update", flag: "islandRestProgress", off: true,
      designs: [["bits", "On"]] },
    { kind: "waiting", name: "Notifications waiting", when: "Some you have not seen yet", mac: "The bell on the bar shows these", flag: "islandRestWaiting", off: true,
      designs: [["apps", "On"]] },
    { kind: "dnd", name: "Do Not Disturb", when: "It is on", flag: "islandRestDnd", off: true,
      designs: [["sky", "On"]] },
    { kind: "awake", name: "Stay awake", when: "It is on", flag: "islandRestAwake", off: true,
      designs: [["cup", "On"]] },
    { kind: "notif", name: "New notification", when: "How one arrives", flag: "islandNotifPop", off: false,
      designs: [["drop", "Card"], ["glance", "One line"], ["stack", "Stack"]] }
];

// The design in use: "off", the saved one, or the default when it is unknown.
function current(row, saved) {
    if (row.off && saved === "off") return "off";
    for (var i = 0; i < row.designs.length; i++) if (row.designs[i][0] === saved) return saved;
    return row.designs[0][0];
}
function label(row, key) {
    if (key === "off") return "Off";
    for (var i = 0; i < row.designs.length; i++) if (row.designs[i][0] === key) return row.designs[i][1];
    return "";
}
// Tiles side by side in `width`: all of them when each keeps 130; else four go two and two, five three and two.
function columns(count, width) {
    var fit = Math.max(1, Math.floor((width + 8) / 138));
    if (count <= Math.min(4, fit)) return count;
    return count === 4 ? Math.min(2, fit) : Math.min(3, fit);
}
