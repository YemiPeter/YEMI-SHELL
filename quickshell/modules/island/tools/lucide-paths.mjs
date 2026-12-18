// Prints the `paths` entries of components/LineIcon.qml from Lucide's icon
// data (developer tool; not used at run time).
//   node modules/island/tools/lucide-paths.mjs <lucide-react>/dist/esm/icons
// Each Lucide icon is a list of SVG elements; this joins them into one path
// (circle and rect become arcs and lines) for QtQuick.Shapes' PathSvg.
import fs from "fs";

const dir = process.argv[2];
if (!dir) { console.error("usage: lucide-paths.mjs <lucide icons dir>"); process.exit(2); }

// LineIcon name -> Lucide file name. Add new icons here.
const ICONS = {
    music: "music", bell: "bell", stats: "chart-no-axes-column", timer: "timer", clipboard: "clipboard",
    calendar: "calendar", grid: "layout-grid", settings: "settings", pin: "pin", chevronUp: "chevron-up",
    pinOff: "pin-off", volumeLow: "volume", volumeHigh: "volume-2", volumeMute: "volume-x", lyrics: "message-square-quote"
};

const r = n => +(+n).toFixed(3);
const circle = (cx, cy, rad) => { cx = +cx; cy = +cy; rad = +rad;
    return `M${r(cx - rad)} ${r(cy)}a${rad} ${rad} 0 1 0 ${2 * rad} 0a${rad} ${rad} 0 1 0 ${-2 * rad} 0z`; };
function rect(a) {
    const x = +a.x, y = +a.y, w = +a.width, h = +a.height, k = +(a.rx || a.ry || 0);
    if (!k) return `M${x} ${y}h${w}v${h}h${-w}z`;
    return `M${x + k} ${y}h${w - 2 * k}a${k} ${k} 0 0 1 ${k} ${k}v${h - 2 * k}a${k} ${k} 0 0 1 ${-k} ${k}h${-(w - 2 * k)}a${k} ${k} 0 0 1 ${-k} ${-k}v${-(h - 2 * k)}a${k} ${k} 0 0 1 ${k} ${-k}z`;
}
// A path that starts with a relative "m" would continue from the previous
// element once joined: make its first move absolute, keep the rest relative.
const absStart = d => d.replace(/^m\s*(-?[\d.]+)[ ,]?(-?[\d.]+)\s*/, (_, x, y) => "M" + x + " " + y + "l");

for (const [name, file] of Object.entries(ICONS)) {
    const src = fs.readFileSync(`${dir}/${file}.js`, "utf8");
    const nodes = eval(src.match(/const __iconNode = (\[[\s\S]*?\]);/)[1]);
    const d = nodes.map(([t, a]) => t === "path" ? absStart(a.d) : t === "circle" ? circle(a.cx, a.cy, a.r)
        : t === "rect" ? rect(a) : t === "line" ? `M${a.x1} ${a.y1}L${a.x2} ${a.y2}`
        : t === "polyline" ? "M" + a.points : (() => { throw new Error(name + ": " + t); })()).join("");
    console.log(`        ${name}: "${d}",`);
}
