// Rosa's island dashboard in the NotchBar design (docs/ISLAND-DASHBOARD.md). Pure logic, tested in
// tests/js/notchhome.test.js.
.pragma library

// The open Home page at uiScale 1 (the NotchBar reference: about 46% of the screen wide and 41% tall;
// this is that on 1920x1080, a little shorter).
var WIDTH = 860;
var HEIGHT = 400;
var HEADER = 30;

// Lucide icons (ISC licence), lucide-react 0.525.0, 24x24 outline paths.
var ICONS = {
    home: "M15 21v-8a1 1 0 0 0-1-1h-4a1 1 0 0 0-1 1v8M3 10a2 2 0 0 1 .709-1.528l7-5.999a2 2 0 0 1 2.582 0l7 5.999A2 2 0 0 1 21 10v9a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z",
    settings: "M12.22 2h-.44a2 2 0 0 0-2 2v.18a2 2 0 0 1-1 1.73l-.43.25a2 2 0 0 1-2 0l-.15-.08a2 2 0 0 0-2.73.73l-.22.38a2 2 0 0 0 .73 2.73l.15.1a2 2 0 0 1 1 1.72v.51a2 2 0 0 1-1 1.74l-.15.09a2 2 0 0 0-.73 2.73l.22.38a2 2 0 0 0 2.73.73l.15-.08a2 2 0 0 1 2 0l.43.25a2 2 0 0 1 1 1.73V20a2 2 0 0 0 2 2h.44a2 2 0 0 0 2-2v-.18a2 2 0 0 1 1-1.73l.43-.25a2 2 0 0 1 2 0l.15.08a2 2 0 0 0 2.73-.73l.22-.39a2 2 0 0 0-.73-2.73l-.15-.08a2 2 0 0 1-1-1.74v-.5a2 2 0 0 1 1-1.74l.15-.09a2 2 0 0 0 .73-2.73l-.22-.38a2 2 0 0 0-2.73-.73l-.15.08a2 2 0 0 1-2 0l-.43-.25a2 2 0 0 1-1-1.73V4a2 2 0 0 0-2-2zM9 12a3 3 0 1 0 6 0a3 3 0 1 0 -6 0z",
    chevronLeft: "M15 18l-6-6 6-6"
};

function px(v, u) {
    return Math.round(v * (u > 0 ? u : 1));
}

// Battery pill text: "57%", or "" with no battery. UPower gives 0..1 or 0..100 depending on the device.
function batteryLabel(available, fraction) {
    if (!available) return "";
    var n = Number(fraction) || 0;
    var p = n <= 1 ? n * 100 : n;
    return Math.max(0, Math.min(100, Math.round(p))) + "%";
}
