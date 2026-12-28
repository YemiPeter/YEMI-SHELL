.pragma library
// YEMI-Shell: Settings → Bar & Island (owner, 2026-12-28; docs/BAR.md): one category for the bar, the date and time and the
// island. Five tabs of tidy rows; whatever needs pictures or several choices is on a page of its own behind its row. This
// file says which rows and pages there are and in which desktop style; BarIslandTabs.qml gives every row its setting and
// BarIslandSub.qml draws the pages. Tests: tests/js/barisland.test.js.
// Waiting for the owner's design, so not here: the bar's left side (menu button, open apps, app name) and the menu.

var PAGE = "bar-island";
var MAC = ["quickintosh"], ISLANDS = ["quickintosh", "island"], ALL = ["quickintosh", "island", "pill"];

// A row: a switch, a link to a page, or something that asks first. styles: where it makes sense; needs: only while the page
// says it has this (see BarIslandTabs.qml).
function row(kind, id, name, note, styles, more) { return Object.assign({ kind: kind, id: id, name: name, note: note, styles: styles }, more); }
function sw(id, name, note, styles, more) { return row("switch", id, name, note, styles, more); }
function go(id, page, name, note, styles, more) { return row("link", id, name, note, styles, Object.assign({ page: page }, more)); }

var TABS = [
    { id: "bar", name: "Bar", sections: [
        { title: "Right side", rows: [
            sw("controls", "Controls", "Wi-Fi, Bluetooth, brightness, volume", MAC)] },
        { title: "The whole bar", rows: [
            sw("background", "Background", "Off leaves only the icons, buttons, date and time", MAC),
            sw("hide", "Hide when not in use", "Comes back at the top edge of the screen", MAC),
            go("colours", "bar-colours", "Colours", "Text, icons and what is behind them", MAC)] },
        { title: "Inside the panels", rows: [
            go("buttons", "bar-controls", "Buttons", "Which ones the controls show", MAC),
            sw("animated", "Animated buttons", "Off brings back the simple buttons and sliders", MAC)] }] },
    { id: "time", name: "Date and time", sections: [
        { title: "What it shows", rows: [
            sw("date", "Date", "Day and month", MAC, { needs: "barTime" }),
            sw("clock", "Clock", "Hours and minutes", MAC, { needs: "barTime" })] },
        { title: "How it looks", rows: [
            go("where", "bar-where", "Where it shows", "On the bar or on the island, never both", MAC),
            go("design", "bar-datetime", "Design", "The ways to show the date and time", MAC, { needs: "barTime" }),
            go("clockDesign", "island-designs", "Design", "The ways to show the date and time", MAC, { needs: "islandTime" }),
            go("font", "bar-font", "Font", "For the design you picked", MAC, { needs: "fonts" })] }] },
    { id: "island", name: "Island", sections: [
        { title: "Choose your island", rows: [
            sw("show", "Show the island", "Off leaves the middle of the screen empty", ISLANDS),
            go("shape", "island-shape", "Shape", "How it sits at the top of the screen", ISLANDS),
            go("screens", "island-shape", "Other screens", "Its shape on your other screens", ISLANDS, { needs: "screens" }),
            go("resting", "island-resting", "Resting look", "How it looks when closed", ISLANDS),
            go("face", "island-face", "Face", "Its eyes and mouth, and what they do", MAC),
            go("material", "island-material", "Material", "The bar uses the same one", MAC),
            go("materialAlone", "island-material", "Material", "What the island is made of", ["island"]),
            go("size", "island-size", "Open size", "Width and height when open", ISLANDS)] },
        { title: "When it is open", rows: [
            sw("hover", "Opens on hover", "Off: it opens when you press it", ISLANDS),
            go("designs", "island-designs", "Island designs", "A design for each feature", ISLANDS),
            go("cards", "island-cards", "Cards", "Which cards show, and their order", ISLANDS),
            go("animations", "island-animations", "Animations", "How it opens and closes", ISLANDS),
            go("weather", "weather", "Weather", "Your place, and its alerts", ISLANDS)] }] },
    { id: "popups", name: "Pop-ups and calls", sections: [
        { title: "Pop-ups", rows: [
            go("popups", "island-popups", "What pops up", "And how long it stays", ISLANDS),
            sw("workspace", "Workspace pop-up", "When you change workspace", ISLANDS),
            sw("icons", "Contextual icons", "Small icons beside the island", ISLANDS)] },
        { title: "Calls, battery and timer", rows: [
            go("calls", "island-calls", "Calls and privacy", "Call look, buttons, privacy dot", ISLANDS),
            sw("battery", "Battery next to the clock", "On the closed island", ISLANDS),
            sw("smart", "Smart battery", "Shows itself now and then, then hides again", ISLANDS),
            sw("red", "Red last 10 seconds", "When a timer is about to end", ISLANDS)] }] },
    { id: "advanced", name: "Advanced", sections: [
        { title: "Island", rows: [
            go("position", "island-position", "Position and exact size", "Move it, or set its closed size", ISLANDS),
            sw("swipe", "Swipe between pages", "On the open island", ISLANDS),
            sw("sounds", "Island sounds", "When something pops up", ISLANDS)] },
        { title: "Everything here", rows: [
            go("style", "desktop-style", "Desktop style", "Pill, single island or Mac", ISLANDS),
            go("styleOfPill", "desktop-style", "Desktop style", "The Pill has no island. Pick another style to set one up", ["pill"]),
            row("ask", "reset", "Reset the island", "Asks you before it changes anything", ISLANDS)] }] }
];

function has(list, x) { return !!list && list.indexOf(x) >= 0; }
// The tabs of a desktop style, without rows that make no sense there; have: what the page says it has.
function tabs(style, have) {
    return TABS.map(function (t) {
        return { id: t.id, name: t.name, sections: t.sections.map(function (s) {
            return { title: s.title, rows: s.rows.filter(function (r) { return has(r.styles, style) && (!r.needs || has(have, r.needs)); }) };
        }).filter(function (s) { return s.rows.length > 0; }) };
    }).filter(function (t) { return t.sections.length > 0; });
}

// The two pages this one replaces: their names still open the right tab.
var OLD = { menubar: "bar", TopBarPage: "bar", island: "island", RosaPage: "island" };
// The tab that holds a row, by its name (what the search gives) or id; a tab's own id or an old page's name works too. "" for none.
function tabOf(what, style, have) {
    var all = tabs(style, have), to = OLD[what] || what;
    var hit = all.filter(function (t) {
        return t.id === to || t.name === to || t.sections.some(function (s) { return s.title === to || s.rows.some(function (r) { return r.name === to || r.id === to; }); });
    })[0];
    return hit ? hit.id : "";
}
var last = "";                                   // the tab that was open: a page that closes and Back make a new one
function remember(tab) { last = tab; }
function start(all) { return all.some(function (t) { return t.id === last; }) ? last : all.length ? all[0].id : ""; }

// ── the pages, for the Settings app's list (services/SettingsCatalog.qml) ──
function page(id, title, styles, keywords, terms) {
    return { id: id, title: title, parent: PAGE, icon: "../yemi/settings/bar-island.svg", legacy: "../../../yemi/settingspages/BarIslandSub", styles: styles, keywords: keywords, terms: terms };
}
var PAGES = [
    { id: PAGE, title: "Bar & Island", icon: "../yemi/settings/bar-island.svg", legacy: "../../../yemi/settingspages/BarIslandPage", styles: ALL,
      keywords: "menu bar top bar dynamic island clock date pop-ups calls notifications controls", terms: [] },
    page("bar-controls", "Buttons in the controls", MAC, "bar controls panel wi-fi bluetooth volume brightness", ["Wi-Fi", "Bluetooth", "Display", "Volume", "Stay awake", "Quiet", "Battery"]),
    page("bar-colours", "Bar colours", MAC, "bar text icons colour color light dark", ["Follow the wallpaper", "Light", "Dark", "Your own colour"]),
    page("bar-where", "Where the date and time show", MAC, "clock date bar island", ["On the bar", "On the island"]),
    page("bar-datetime", "Date and time on the bar", MAC, "clock date time bar design pill", ["Two tones", "Flip tiles", "Thin", "Day badge", "Two pills", "No pill"]),
    page("bar-font", "Date and time font", MAC, "clock date letters font", ["Space Grotesk", "Oxanium", "Roboto Condensed", "JetBrains Mono"]),
    page("island-shape", "Island shape", ISLANDS, "island capsule notch screens", ["Capsule", "Notch", "Other screens"]),
    page("island-resting", "Resting look", ISLANDS, "island closed", ["Clean", "Glow"]),
    page("island-face", "Island face", MAC, "island eyes mouth expression script emoji", ["When this happens", "The face does this"]),
    page("island-material", "Material", ISLANDS, "island bar colour wallpaper solid black glass", ["Follows wallpaper", "Solid", "Fade", "Solid black"]),
    page("island-size", "Open size", ISLANDS, "island width height", ["Open width", "Open height"]),
    page("island-designs", "Island designs", ISLANDS, "island closed look music timer battery clock", ["Clock", "Music", "Timer", "Low battery", "Do Not Disturb"]),
    page("island-cards", "Cards", ISLANDS, "island widgets extensions order", ["Widgets page", "Extensions page"]),
    page("island-animations", "Animations", ISLANDS, "island motion calm", ["Full", "Calm", "Minimal"]),
    page("island-popups", "What pops up", ISLANDS, "island notifications volume wi-fi charging", ["Pop-ups", "How long they stay"]),
    page("island-calls", "Calls and privacy", ISLANDS, "island discord camera microphone", ["Where a call shows", "Incoming calls", "Call time", "Call buttons", "Privacy dot"]),
    page("island-position", "Position and exact size", ISLANDS, "island move closed", ["Position", "Show on screen", "Move sideways", "Closed height", "Smallest closed width"]),
    page("desktop-style", "Desktop style", ALL, "pill island mac", ["Pill", "Dynamic Island", "Mac"])
];
var ALIASES = { menubar: PAGE, TopBarPage: PAGE, island: PAGE, RosaPage: PAGE };
function catalog(imported) { return imported.concat(PAGES); }
function shows(p, style) { return !p.styles || has(p.styles, style); }
// What the search finds on a page: the rows it has in this style.
function terms(p, style) {
    if (p.id !== PAGE) return p.terms;
    var out = [];
    tabs(style, ["barTime", "fonts", "screens"]).forEach(function (t) {
        t.sections.forEach(function (s) { s.rows.forEach(function (r) { out.push(r.name); }); });
    });
    return out;
}

// ── small choices the pages write ──
var STYLES = [{ key: "pill", label: "Pill", hint: "The first YEMI-Shell: one pill at the top" },
              { key: "island", label: "Dynamic Island", hint: "Only the island, no bar" },
              { key: "quickintosh", label: "Mac", hint: "The whole desktop: bar, island, dock and widgets" }];
var COLOURS = [{ key: "auto", label: "Follow the wallpaper", short: "Wallpaper", hint: "Light or dark, by what is behind the bar" },
               { key: "light", label: "Light", short: "Light", hint: "For dark wallpapers" },
               { key: "dark", label: "Dark", short: "Dark", hint: "For light wallpapers; the button turns light too" },
               { key: "custom", label: "Your own colour", short: "Your own", hint: "One colour for the text and the icons" }];
var PLACES = [{ key: "bar", label: "On the bar", hint: "At its right side" },
              { key: "island", label: "On the island", hint: "On the closed island; the bar does not show them then" }];
var MATERIALS = [{ key: "dynamic", label: "Follows wallpaper", hint: "Dark, with a little of the wallpaper's colour" },
                 { key: "solid", label: "Solid", hint: "Its own dark grey" }];
function pick(list, key) { return list.filter(function (o) { return o.key === key; })[0] || list[0]; }

// The bar hides itself: on is "always", off is "never". The file may also hold the two finer ones the old page had: hidden
// only on the desktop counts as on, only in full screen as off.
function hides(menuBar) { var m = menuBar.hideMode || (menuBar.autoHide ? "always" : "never"); return m === "always" || m === "desktop"; }
function hideWrites(on) { return { hideMode: on ? "always" : "never", autoHide: on }; }

// The widgets page's cards: all of them in one order that stays put while they are switched and moved.
function order(strip, all) { return strip.concat(all.filter(function (k) { return strip.indexOf(k) < 0; })); }
function flip(list, strip, key) { return list.filter(function (k) { return k === key ? strip.indexOf(k) < 0 : strip.indexOf(k) >= 0; }); }
// Moves a card past the next one that shows (by: -1 up, 1 down); the list as it is when there is none.
function shift(list, strip, key, by) {
    var i = list.indexOf(key), j = i + by;
    while (j >= 0 && j < list.length && strip.indexOf(list[j]) < 0) j += by;
    if (i < 0 || j < 0 || j >= list.length) return list;
    var out = list.slice(); out.splice(i, 1); out.splice(j, 0, key);
    return out;
}
