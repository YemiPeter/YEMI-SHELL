// Writes the Settings sidebar tiles (qi/assets/icons/yemi/settings/<page>.svg):
// a coloured rounded square with a white Lucide glyph (ISC, see qi/NOTICE).
// Quickintosh's own tiles copy Apple's System Settings icons, which are not ours
// to publish (docs/QUICKINTOSH-IMPORT.md), so we draw our own. Developer tool:
//   node qi/tools/settings-icons.mjs <lucide-react>/dist/esm/icons
import fs from "fs";
import path from "path";
import { fileURLToPath } from "url";

const dir = process.argv[2];
if (!dir) { console.error("usage: settings-icons.mjs <lucide icons dir>"); process.exit(2); }
const out = path.join(path.dirname(fileURLToPath(import.meta.url)), "..", "assets", "icons", "yemi", "settings");

// page id -> [Lucide icon, tile colour]. Add a row when a page is added to the catalog.
const TILES = {
    general: ["settings", "#8E8E93"], appearance: ["palette", "#3A3A3C"], wallpaper: ["image", "#32ADE6"],
    desktop: ["app-window", "#5856D6"], controlcenter: ["toggle-right", "#8E8E93"], widgets: ["layout-dashboard", "#0A84FF"],
    weather: ["cloud-sun", "#0A84FF"], island: ["panels-top-left", "#1C1C1E"], notifications: ["bell", "#FF3B30"],
    sound: ["volume-2", "#FF2D55"], "sound-advanced": ["volume-1", "#FF2D55"], focus: ["moon", "#5E5CE6"],
    lock: ["lock", "#48484A"], "auto-lock": ["lock-keyhole", "#48484A"], wifi: ["wifi", "#0A84FF"],
    bluetooth: ["bluetooth", "#0A84FF"], battery: ["battery-full", "#34C759"], energy: ["zap", "#34C759"],
    about: ["info", "#8E8E93"]
};

// Plain white glyphs the settings window and its controls load (Quickintosh's are SF Symbols
// renders or Breeze copies): path under qi/assets/icons -> Lucide icon.
const GLYPHS = {
    "search.svg": "search", "chevron-left.svg": "chevron-left", "chevron-right.svg": "chevron-right",
    "x.svg": "x", "lock.svg": "lock", "yemi/history-chevron.svg": "chevron-left",
    "yemi/wifi/nm-signal-0-symbolic.svg": "wifi-zero", "yemi/wifi/nm-signal-33-symbolic.svg": "wifi-low",
    "yemi/wifi/nm-signal-66-symbolic.svg": "wifi-high", "yemi/wifi/nm-signal-100-symbolic.svg": "wifi",
    "yemi/connections/airpods-pro.svg": "headphones", "yemi/connections/bluetooth.svg": "bluetooth",
    "yemi/connections/computer-laptop.svg": "laptop", "yemi/connections/computer.svg": "monitor",
    "yemi/connections/ethernet.svg": "ethernet-port", "yemi/connections/keyboard.svg": "keyboard",
    "yemi/connections/link-error.svg": "circle-x", "yemi/connections/mouse.svg": "mouse",
    "yemi/connections/smartphone.svg": "smartphone",
    "chevron-left-bold.svg": ["chevron-left", 3], "chevron-right-bold.svg": ["chevron-right", 3],
    "yemi/expand-more.svg": "chevron-down", "yemi/battery/empty.svg": "battery",
    "yemi/battery/low.svg": "battery-low", "yemi/battery/medium.svg": "battery-medium", "yemi/battery/full.svg": "battery-full",
    "yemi/review/chevron.svg": "chevron-right", "yemi/review/volume.svg": "volume-2", "yemi/review/volume-muted.svg": "volume-x",
    "yemi/review/microphone.svg": "mic", "yemi/review/mic-off.svg": "mic-off", "yemi/review/link.svg": "link"
};
const icons = path.join(out, "..", "..");

const attrs = a => Object.entries(a).filter(([k]) => k !== "key").map(([k, v]) => `${k}="${v}"`).join(" ");
fs.mkdirSync(out, { recursive: true });
const glyphOf = icon => eval(fs.readFileSync(`${dir}/${icon}.mjs`, "utf8").match(/const __iconNode = (\[[\s\S]*?\]);/)[1])
    .map(([t, a]) => `<${t} ${attrs(a)}/>`).join("");
for (const [file, entry] of Object.entries(GLYPHS)) {
    const [icon, width] = Array.isArray(entry) ? entry : [entry, 2];
    const target = path.join(icons, file);
    fs.mkdirSync(path.dirname(target), { recursive: true });
    fs.writeFileSync(target, `<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="#fff" ` +
        `stroke-width="${width}" stroke-linecap="round" stroke-linejoin="round"><!-- Lucide ${icon}, ISC (see qi/NOTICE) -->${glyphOf(icon)}</svg>\n`);
    console.log("wrote", file);
}
for (const [page, [icon, colour]] of Object.entries(TILES)) {
    const src = fs.readFileSync(`${dir}/${icon}.mjs`, "utf8");
    const nodes = eval(src.match(/const __iconNode = (\[[\s\S]*?\]);/)[1]);
    const glyph = nodes.map(([t, a]) => `<${t} ${attrs(a)}/>`).join("");
    fs.writeFileSync(path.join(out, page + ".svg"),
        `<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="0 0 256 256">` +
        `<!-- YEMI-Shell settings tile; glyph: Lucide ${icon}, ISC (see qi/NOTICE) -->` +
        `<rect width="256" height="256" rx="58" fill="${colour}"/>` +
        `<g transform="translate(52 52) scale(6.333)" fill="none" stroke="#fff" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">${glyph}</g></svg>\n`);
    console.log("wrote", page);
}
