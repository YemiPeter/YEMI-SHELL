.pragma library
// YEMI-Shell: the island's Weather page, layout C (owner, 2026-12-25): rosa's weather on the island's one
// design. A "now" card with rosa's moving sky (sun glare, drifting clouds, fog, rain, snow, stars) and the
// next hours; four detail tiles (feels like, humidity, wind, sun); the week as a list with cold-to-warm bars.
// Plain logic here so Node can test it (tests/js/notchweather.test.js).

// Sizes on the island (scale 1): the body, and the three columns inside rosa's 22 px margin.
var WIDTH = 800;
var HEIGHT = 300;
var MARGIN = 44;
var GAP = 10;
var NOW_W = 240;          // the sky card
var TILE_W = 140;         // one detail tile (two columns of them)
var CARD_H = HEIGHT - MARGIN;
var TILE_H = (CARD_H - GAP) / 2;
var WEEK_W = WIDTH - MARGIN - NOW_W - 2 * TILE_W - 3 * GAP;   // what is left: the week list
var HOURS = 4;            // hours under the temperature
var DAYS = 7;

function size(scale) {
    var k = scale > 0 ? scale : 1;
    return { width: Math.round(WIDTH * k), height: Math.round(HEIGHT * k) };
}

// Dew point (°C) from the temperature and the relative humidity (Magnus formula); null without data.
function dewPoint(t, rh) {
    if (!(rh > 0) || typeof t !== "number" || isNaN(t)) return null;
    var a = 17.62, b = 243.12;
    var g = Math.log(rh / 100) + a * t / (b + t);
    return Math.round(b * g / (a - g));
}
function humidityLine(t, rh) {
    var d = dewPoint(t, rh);
    return d === null ? "" : "Dew point " + d + "°";
}

// Wind (km/h) in words, on the Beaufort scale's first steps.
function windWord(kmh) {
    var v = Math.max(0, kmh || 0);
    return v < 2 ? "calm" : v < 6 ? "light air" : v < 12 ? "light breeze" : v < 20 ? "gentle breeze"
         : v < 29 ? "moderate breeze" : v < 39 ? "fresh breeze" : v < 50 ? "strong breeze" : v < 62 ? "near gale" : "gale";
}

// Feels like against the real temperature.
function feelsWord(feels, temp) {
    var d = Math.round(feels) - Math.round(temp);
    return d >= 2 ? "Warmer than it reads" : d <= -2 ? "Colder than it reads" : "Same as it reads";
}

// The next sun event: sunset while the sun is up, else sunrise. Times are "HH:MM"; now is minutes since midnight.
function minutes(hhmm) {
    var m = /^(\d{1,2}):(\d{2})/.exec(String(hhmm || ""));
    return m ? Number(m[1]) * 60 + Number(m[2]) : -1;
}
function sunTile(sunrise, sunset, nowMin) {
    var r = minutes(sunrise), s = minutes(sunset);
    if (r < 0 || s < 0) return { title: "Sun", big: "—", line: "" };
    var up = nowMin >= r && nowMin < s;
    return up ? { title: "Sunset", big: sunset.slice(0, 5), line: "Sunrise " + sunrise.slice(0, 5) }
              : { title: "Sunrise", big: sunrise.slice(0, 5), line: "Sunset " + sunset.slice(0, 5) };
}

// The week's coldest and warmest, so every bar sits on one scale.
function weekRange(days) {
    var lo = Infinity, hi = -Infinity;
    (days || []).forEach(function (d) { if (d.tempMin < lo) lo = d.tempMin; if (d.tempMax > hi) hi = d.tempMax; });
    if (lo === Infinity) return { lo: 0, hi: 1 };
    if (hi <= lo) hi = lo + 1;
    return { lo: lo, hi: hi };
}
// Where a day's bar starts and how long it is, as parts of the track (0..1).
function bar(range, min, max) {
    var span = range.hi - range.lo;
    var a = Math.max(0, Math.min(1, (min - range.lo) / span));
    var b = Math.max(0, Math.min(1, (max - range.lo) / span));
    return { from: a, width: Math.max(0.04, b - a) };
}

var DOW = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];
// "Today" for the first day, else the short weekday of a "YYYY-MM-DD" date.
function dayName(date, index) {
    if (index === 0) return "Today";
    var m = /^(\d{4})-(\d{2})-(\d{2})/.exec(String(date || ""));
    if (!m) return "";
    return DOW[new Date(Number(m[1]), Number(m[2]) - 1, Number(m[3]), 12).getDay()];
}
// "Now" for the first hour, else the hour of an ISO time ("2026-12-25T14:00" -> "14").
function hourName(time, index) {
    if (index === 0) return "Now";
    var m = /T(\d{2})/.exec(String(time || ""));
    return m ? m[1] : "";
}

// Rain falling on the sky card (rosa's rain backdrop picture is missing, so the island draws its own).
function rainy(kind) { return kind === "rain" || kind === "storm"; }
// How many streaks: drizzle a few, a downpour many (WMO codes).
function streaks(code) {
    if ([51, 53, 55, 56, 57].indexOf(code) >= 0) return 14;     // drizzle
    if ([65, 67, 82, 95, 96, 99].indexOf(code) >= 0) return 40; // heavy, storm
    return 26;
}
