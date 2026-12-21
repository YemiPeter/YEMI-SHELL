// YEMI-Shell: Open-Meteo (WMO) weather codes -> the wttr.in codes rosa's island expects, and
// rosa's rain/snow/glyph rules on those codes. Used by rosa/services/Weather.qml (the bridge to
// the shell's weather). Pure functions: tests/js/rosa-weather.test.js.
.pragma library

function wttr(wmo) {
    var c = Number(wmo);
    if (c === 0) return 113;                          // clear
    if (c === 1 || c === 2) return 116;               // mainly clear, partly cloudy
    if (c === 3) return 122;                          // overcast
    if (c === 45 || c === 48) return 248;             // fog
    if (c >= 51 && c <= 57) return 266;               // drizzle (incl. freezing)
    if (c === 61) return 296;                         // light rain
    if (c === 63) return 302;                         // rain
    if (c === 65) return 308;                         // heavy rain
    if (c === 66 || c === 67) return 311;             // freezing rain
    if (c === 71) return 326;                         // light snow
    if (c === 73 || c === 77) return 332;             // snow, snow grains
    if (c === 75) return 338;                         // heavy snow
    if (c === 80) return 353;                         // light showers
    if (c === 81) return 356;                         // showers
    if (c === 82) return 359;                         // violent showers
    if (c === 85) return 368;                         // light snow showers
    if (c === 86) return 371;                         // snow showers
    if (c === 95) return 389;                         // thunderstorm
    if (c === 96 || c === 99) return 395;             // thunderstorm with hail
    return 116;
}

function isSnow(c) {
    return c === 179 || c === 227 || c === 230 || (c >= 320 && c <= 338)
        || c === 350 || c === 368 || c === 371 || c === 374 || c === 377
        || c === 392 || c === 395;
}

function isRain(c) {
    return !isSnow(c) && c >= 176 && c <= 389 && c !== 248 && c !== 260;
}

function glyph(c, daylight) {
    if (c === 113) return daylight ? "󰖙" : "󰖔";
    if (c === 116 || c === 119) return daylight ? "󰖕" : "󰼱";
    if (c === 122 || c === 143) return "󰖐";
    if (c >= 176 && c <= 293) return "󰖗";
    if (c >= 296 && c <= 314) return "󰖖";
    if (c >= 317 && c <= 377) return "󰖘";
    if (c >= 386 && c <= 395) return "󰙾";
    if (c === 248 || c === 260) return "󰖑";
    return "󰖐";
}

// First rain or snow hour within three hours of now, from the shell's hourly forecast
// ({time: "YYYY-MM-DDTHH:MM", code: WMO}). Nothing when it is already raining or snowing.
// Open-Meteo gives no chance figure in that list, so a coming wet hour counts as 100.
function soon(hourly, now, currentCode) {
    var none = { kind: "", at: 0, chance: 0 };
    if (isRain(currentCode) || isSnow(currentCode)) return none;
    for (var i = 0; i < hourly.length; i++) {
        var h = hourly[i];
        var at = new Date(h.time).getTime();
        if (!(at + 3600000 > now) || at > now + 3 * 3600000) continue;
        var c = wttr(h.code);
        var kind = isSnow(c) ? "snow" : isRain(c) ? "rain" : "";
        if (kind !== "") return { kind: kind, at: Math.max(at, now), chance: 100 };
    }
    return none;
}
