// Draws YEMI-Shell's stand-ins for Quickintosh's icon files (developer tool).
//   node qi/tools/qi-icons.mjs <lucide-react>/dist/esm/icons <assembled Quickintosh tree>
// Much of Quickintosh's assets/icons is Apple artwork (the Apple logo, System Settings tiles,
// SF Symbols renders, Finder, App Store, Mac and AirPods pictures), which is not ours to publish
// (docs/QUICKINTOSH-IMPORT.md). Their code loads these files by path, often built at run time,
// so this writes a Lucide glyph (ISC) at every path they ship: a coloured rounded tile for
// settings icons, a plain white glyph for the rest, PNG where theirs was PNG (via ImageMagick).
// Every file written is listed in qi/assets/icons/yemi-generated.txt (tests/test_qi_safety.py).
import fs from "fs";
import path from "path";
import { execFileSync } from "child_process";
import { fileURLToPath } from "url";

const [lucide, assembled] = process.argv.slice(2);
if (!lucide || !assembled) { console.error("usage: qi-icons.mjs <lucide icons dir> <assembled tree>"); process.exit(2); }
const qiIcons = path.join(path.dirname(fileURLToPath(import.meta.url)), "..", "assets", "icons");
const theirs = path.join(assembled, "assets", "icons");

// Their folders kept as they are (reviewed): Feather icons (MIT) in notch/, plain media glyphs,
// Material icons (Apache-2.0) in menu-actions/. Only the SF-style files in notch/ are redrawn.
const KEEP = /^(music|menu-actions)\//;
const NOTCH_REDRAW = ["battery-charging", "battery", "bell-off", "bell", "bluetooth", "camera-off", "camera",
    "headphones", "mic-off", "mic", "moon", "phone", "sun", "volume-2", "volume-x", "wifi-off", "wifi"];

// name (without extension) -> Lucide icon; first match wins.
const GLYPH_RULES = [
    [/battery-\d+-charging|^battery-charging$/, "battery-charging"], [/battery-000/, "battery"],
    [/battery-0[1-3]0/, "battery-low"], [/battery-0[4-6]0/, "battery-medium"], [/^battery/, "battery-full"],
    [/^zap$/, "zap"],
    [/wifi-off|wifi-off-clear/, "wifi-off"], [/nm-signal-0-|wifi-clear-0/, "wifi-zero"],
    [/nm-signal-33|wifi-clear-1/, "wifi-low"], [/nm-signal-66|wifi-clear-2/, "wifi-high"], [/wifi|nm-signal/, "wifi"],
    [/audio-volume-0|volume-x/, "volume-x"], [/audio-volume-1/, "volume"], [/audio-volume-2/, "volume-1"],
    [/volume/, "volume-2"],
    [/brightness-(off|low)/, "sun-dim"], [/brightness-medium/, "sun-medium"], [/brightness|^sun/, "sun"],
    [/bluetooth-off/, "bluetooth-off"], [/bluetooth/, "bluetooth"],
    [/airpods|headphones/, "headphones"], [/laptop|mbp/, "laptop"], [/computer|desktop|imac/, "monitor"],
    [/keyboard/, "keyboard"], [/mouse/, "mouse"], [/smartphone|phone/, "smartphone"], [/ethernet/, "ethernet-port"],
    [/link-error/, "circle-x"], [/airdrop/, "radio"], [/^ai$/, "sparkles"], [/^apps$/, "layout-grid"],
    [/app-store/, "shopping-bag"], [/arrow-counterclockwise/, "rotate-ccw"], [/arrow-right/, "arrow-right"],
    [/calculator/, "calculator"], [/^check$/, "check"], [/chevron-left/, "chevron-left"], [/chevron-right/, "chevron-right"],
    [/chevron-down/, "chevron-down"], [/control-?center/i, "sliders-horizontal"], [/warning/, "triangle-alert"],
    [/^dnd$|moon/, "moon"], [/bell-off/, "bell-off"], [/bell/, "bell"], [/finder|files/, "folder"],
    [/^icon$/, "app-window"], [/indicator/, "circle"], [/lock/, "lock"], [/process-fallback/, "cpu"],
    [/screenshare/, "screen-share"], [/region/, "scan"], [/^window$/, "app-window"], [/monitor/, "monitor"],
    [/search/, "search"], [/smiley/, "smile"], [/stageman/, "layers"], [/^users$/, "users"], [/user/, "user"],
    [/camera-off/, "camera-off"], [/camera/, "camera"], [/mic-off/, "mic-off"], [/^mic$/, "mic"],
    [/cloud-drizzle/, "cloud-drizzle"], [/cloud-lightning/, "cloud-lightning"], [/cloud-rain/, "cloud-rain"],
    [/cloud-snow/, "cloud-snow"], [/^clouds$/, "cloudy"], [/cloud-sun/, "cloud-sun"],
    [/^close$|^x(-bold)?$/, "x"], [/installer/, "download"], [/^quit$/, "log-out"], [/^reload$/, "rotate-cw"],
    [/caret-left/, "chevron-left"], [/^sleep$/, "moon"], [/^power$/, "power"], [/^mac$/, "laptop"], [/^settings$/, "settings"], [/maximize/, "maximize-2"], [/minimize/, "minus"],
    [/clipboard/, "clipboard"], [/actions/, "zap"], [/clock/, "clock"], [/systemTray/, "panel-top"],
];
// settings tiles: name -> [Lucide icon, colour]
const TILE_RULES = [
    [/accessib/, "accessibility", "#0A84FF"], [/appearance|theme|dark|light-?$/, "palette", "#3A3A3C"],
    [/battery|energy/, "battery-full", "#34C759"], [/bluetooth|bt/i, "bluetooth", "#0A84FF"],
    [/dialog|notif/, "bell", "#FF3B30"], [/display|monitor/, "monitor", "#0A84FF"], [/dock|desktop/, "app-window", "#5856D6"],
    [/about|empty/, "info", "#8E8E93"], [/airdrop|shar/, "share-2", "#0A84FF"], [/autostart|login/, "power", "#8E8E93"],
    [/datetime|clock/, "clock", "#8E8E93"], [/language/, "globe", "#0A84FF"], [/restore|backup|timemachine/, "rotate-ccw-clock", "#34C759"],
    [/softwareupdate|update/, "refresh-cw", "#8E8E93"], [/startvolume|volume|sound/, "volume-2", "#FF2D55"],
    [/storage/, "hard-drive", "#8E8E93"], [/equoracare|care/, "heart-pulse", "#FF2D55"], [/launchpad/, "layout-grid", "#5E5CE6"],
    [/lock/, "lock", "#48484A"], [/^ai$|assistant|intellig/, "sparkles", "#AF52DE"], [/search|spotlight/, "search", "#8E8E93"],
    [/menu.?bar/, "panel-top", "#0A84FF"], [/control/, "sliders-horizontal", "#8E8E93"], [/systemTray/, "inbox", "#8E8E93"],
    [/wifi/, "wifi", "#0A84FF"], [/network|vpn/, "globe", "#0A84FF"], [/notch|island/, "panels-top-left", "#1C1C1E"],
    [/osd/, "square-stack", "#8E8E93"], [/users|account|user/, "user", "#8E8E93"], [/wallpaper/, "image", "#32ADE6"],
    [/widget/, "layout-dashboard", "#0A84FF"], [/focus/, "moon", "#5E5CE6"], [/calculator/, "calculator", "#FF9500"],
    [/alarm/, "alarm-clock", "#FF9500"], [/stopwatch|timer/, "timer", "#FF9500"], [/music/, "music", "#FF2D55"],
    [/stage/, "layers", "#8E8E93"], [/workspace/, "columns-3", "#5856D6"], [/game/, "gamepad-2", "#34C759"],
    [/capture|screenshot/, "camera", "#8E8E93"], [/keyboard|shortcut/, "keyboard", "#8E8E93"], [/mouse/, "mouse", "#8E8E93"],
    [/trackpad/, "square", "#8E8E93"], [/printer/, "printer", "#8E8E93"], [/privacy|permission|password/, "hand", "#0A84FF"],
    [/default/, "app-window", "#8E8E93"], [/effects|compositor/, "sparkle", "#AF52DE"], [/general|settings/, "settings", "#8E8E93"],
    [/add/, "plus", "#8E8E93"], [/activity/, "activity", "#8E8E93"], [/weather/, "cloud-sun", "#0A84FF"],
    [/menu/, "menu", "#8E8E93"], [/controls/, "sliders-horizontal", "#8E8E93"], [/history/, "chevron-left", "#8E8E93"],
];

const attrs = a => Object.entries(a).filter(([k]) => k !== "key").map(([k, v]) => `${k}="${v}"`).join(" ");
function glyphOf(icon) {
    const file = `${lucide}/${icon}.mjs`;
    if (!fs.existsSync(file)) throw new Error("no Lucide icon " + icon);
    return eval(fs.readFileSync(file, "utf8").match(/const __iconNode = (\[[\s\S]*?\]);/)[1])
        .map(([t, a]) => `<${t} ${attrs(a)}/>`).join("");
}
const plain = (icon, width) => `<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="#fff" ` +
    `stroke-width="${width}" stroke-linecap="round" stroke-linejoin="round"><!-- Lucide ${icon}, ISC (see qi/NOTICE) -->${glyphOf(icon)}</svg>\n`;
const tile = (icon, colour) => `<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="0 0 256 256">` +
    `<!-- YEMI-Shell tile; glyph: Lucide ${icon}, ISC (see qi/NOTICE) --><rect width="256" height="256" rx="58" fill="${colour}"/>` +
    `<g transform="translate(52 52) scale(6.333)" fill="none" stroke="#fff" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">${glyphOf(icon)}</g></svg>\n`;

function list(dir, base = "") {
    return fs.readdirSync(dir, { withFileTypes: true }).flatMap(e => e.isDirectory() ? list(path.join(dir, e.name), base + e.name + "/")
        : /\.(svg|png)$/.test(e.name) ? [base + e.name] : []);
}
const targets = list(theirs).filter(p => !KEEP.test(p) && !p.startsWith("notch/"))
    .concat(NOTCH_REDRAW.map(n => "notch/" + n + ".svg"));
// Apple-derived pictures outside assets/icons (paths relative to assets/icons): tiles.
const EXTRA_TILES = {
    "../pngs/launchpad.png": ["layout-grid", "#5E5CE6"], "../pngs/ai.png": ["sparkles", "#AF52DE"],
    "../pngs/ai-full.png": ["sparkles", "#AF52DE"],
    "../appearance-previews/style-auto.png": ["cloud-sun", "#0A84FF"], "../appearance-previews/style-clear.png": ["cloud-sun", "#8E8E93"],
    "../appearance-previews/style-dark.png": ["cloud-sun", "#1C1C1E"], "../appearance-previews/style-tinted.png": ["cloud-sun", "#FF9500"],
    "../control-gallery/widget-battery.png": ["battery-full", "#34C759"], "../control-gallery/widget-bluetooth.png": ["bluetooth", "#0A84FF"],
    "../control-gallery/widget-calendar.png": ["calendar", "#FF3B30"], "../control-gallery/widget-image.png": ["image", "#32ADE6"],
    "../control-gallery/widget-lyricssticker.png": ["message-square-quote", "#FF2D55"], "../control-gallery/widget-media.png": ["music", "#FF2D55"],
    "../control-gallery/widget-notes.png": ["notebook-pen", "#FFCC00"], "../control-gallery/widget-quote.png": ["quote", "#8E8E93"],
    "../control-gallery/widget-stopwatch.png": ["timer", "#FF9500"], "../control-gallery/widget-storageinfo.png": ["hard-drive", "#8E8E93"],
    "../control-gallery/widget-systeminfo.png": ["cpu", "#5856D6"], "../control-gallery/widget-tasks.png": ["list-checks", "#0A84FF"],
    "../control-gallery/widget-textsticker.png": ["sticky-note", "#FFCC00"], "../control-gallery/widget-timer.png": ["timer", "#FF9500"],
    "../control-gallery/widget-volume.png": ["volume-2", "#FF2D55"], "../control-gallery/widget-weather.png": ["cloud-sun", "#0A84FF"],
    "../control-gallery/widget-worldclock.png": ["globe", "#0A84FF"]
};
const EXTRA_GLYPHS_TILES = [];
// Other Apple pictures their code loads by path (relative to assets/icons): plain glyphs.
const EXTRA_GLYPHS = { "yemi/trash-full.svg": "trash-2" };
// Places (dock folders and trash, cloud drives) their code loads from the MacTahoe theme by name:
// dock-style tiles under yemi/places/ (tahoedock themeIcon(), CloudProviderIcon; qi-yemi.py).
const PLACES = {
    "folder": ["folder", "#0A84FF"], "folders": ["folder-open", "#0A84FF"], "folder-download": ["folder-down", "#0A84FF"],
    "user-trash": ["trash-2", "#8E8E93"], "user-trash-full": ["trash-2", "#636366"], "folder-cloud": ["cloud", "#32ADE6"],
    "folder-dropbox": ["cloud", "#0061FE"], "folder-gdrive": ["cloud", "#34A853"], "folder-remote": ["folder-symlink", "#5856D6"]
};
for (const [name, [icon, colour]] of Object.entries(PLACES)) EXTRA_GLYPHS_TILES.push(["yemi/places/" + name + ".svg", icon, colour]);
const written = [];
for (const [rel, icon, colour] of EXTRA_GLYPHS_TILES) {
    const out = path.join(qiIcons, rel);
    fs.mkdirSync(path.dirname(out), { recursive: true });
    fs.writeFileSync(out, tile(icon, colour));
    written.push(rel);
}
for (const [rel, icon] of Object.entries(EXTRA_GLYPHS)) {
    const out = path.join(qiIcons, rel);
    fs.mkdirSync(path.dirname(out), { recursive: true });
    fs.writeFileSync(out, plain(icon, 2));
    written.push(rel);
}
for (const [rel, [icon, colour]] of Object.entries(EXTRA_TILES)) {
    const out = path.join(qiIcons, rel), tmp = out + ".tmp.svg";
    fs.mkdirSync(path.dirname(out), { recursive: true });
    fs.writeFileSync(tmp, tile(icon, colour));
    execFileSync("magick", ["-background", "none", "-density", "384", tmp, "-resize", "256x256", out]);
    fs.unlinkSync(tmp);
    written.push(rel);
}
for (const rel of targets) {
    const name = path.basename(rel).replace(/\.(svg|png)$/, "").replace(/^light-/, "");
    const isTile = /^settings(-png)?\//.test(rel) && !/history-chevron|-menubar$/.test(name);
    let svg;
    if (isTile) {
        const rule = TILE_RULES.find(([re]) => re.test(name)) || [null, "settings", "#8E8E93"];
        svg = tile(rule[1], rule[2]);
    } else {
        const rule = GLYPH_RULES.find(([re]) => re.test(name));
        svg = plain(rule ? rule[1] : "circle-question-mark", /-bold$/.test(name) ? 3 : 2);
    }
    const out = path.join(qiIcons, rel);
    fs.mkdirSync(path.dirname(out), { recursive: true });
    if (rel.endsWith(".png")) {
        const tmp = out + ".tmp.svg";
        fs.writeFileSync(tmp, svg);
        execFileSync("magick", ["-background", "none", "-density", "384", tmp, "-resize", isTile ? "256x256" : "128x128", out]);
        fs.unlinkSync(tmp);
    } else fs.writeFileSync(out, svg);
    written.push(rel);
}
fs.writeFileSync(path.join(qiIcons, "yemi-generated.txt"),
    "# Icons drawn by qi/tools/qi-icons.mjs from Lucide (ISC) at Quickintosh's paths. Not Quickintosh artwork.\n" +
    written.sort().join("\n") + "\n");
console.log("wrote", written.length, "icons");
