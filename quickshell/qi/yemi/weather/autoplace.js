.pragma library
// YEMI-Shell: the weather place from the internet connection (owner, 2026-12-23).
// With no place typed in Settings > Weather, WeatherState asks ipinfo.io where this connection is
// (rough: city level, from the public IP address; the address is sent, as with any web request) and
// fetches Open-Meteo's weather for those coordinates. Asked again every few hours, so a new network
// or a trip is picked up. Tests: quickshell/tests/js/autoplace.test.js.

var URL = "https://ipinfo.io/json";

// How long a detected place is trusted before asking again.
var MAX_AGE_MS = 3 * 3600000;

// ipinfo's answer -> { loc: "lat,lon", city } or null when it holds no usable place.
function fromIpInfo(text) {
    var j;
    try { j = JSON.parse(String(text || "")); } catch (e) { return null; }
    if (!j || typeof j !== "object" || Array.isArray(j)) return null;
    var parts = String(j.loc || "").split(",");
    if (parts.length !== 2 || parts[0].trim() === "" || parts[1].trim() === "") return null;
    var lat = Number(parts[0]), lon = Number(parts[1]);
    if (!isFinite(lat) || !isFinite(lon) || Math.abs(lat) > 90 || Math.abs(lon) > 180) return null;
    return { loc: lat + "," + lon, city: String(j.city || j.region || "") };
}

// Ask again? Yes with no place yet, or when the last answer is older than MAX_AGE_MS.
function needsLocate(loc, locatedAt, now) {
    return !loc || now - locatedAt > MAX_AGE_MS;
}
