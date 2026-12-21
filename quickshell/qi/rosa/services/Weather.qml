pragma Singleton
// YEMI-Shell bridge for rosa's Weather. Theirs fetched wttr.in with its own place and ignored the
// shell's; this reads the shell's weather (qi/services/WeatherState: Open-Meteo, the place set in
// Flags.islandWeatherPlace) and gives rosa what it reads, with Open-Meteo's WMO weather codes
// turned into the wttr.in codes rosa's glyphs and rain/snow rules expect. No fetching here.
import QtQuick
import Quickshell
import qs.qi.services as Native
import qs.qi.rosa.services
import "../design"
import "WeatherCodes.js" as Codes

Singleton {
    id: root

    // rosa holds the service while a card shows weather; the shell's service fetches on its own.
    property int watchers: 0
    function hold()    { root.watchers++ }
    function release() { root.watchers = Math.max(0, root.watchers - 1) }
    function refresh(force) { if (force) Native.WeatherState.reload() }

    readonly property bool enabled: Prefs.weatherEnabled
    readonly property bool ready: Native.WeatherState.available
    readonly property string error: ""
    readonly property real temp: Native.WeatherState.tempC
    readonly property real feels: Native.WeatherState.feelsLikeC
    readonly property int humidity: Native.WeatherState.humidity
    readonly property real wind: Native.WeatherState.windSpeed
    readonly property string text: Native.WeatherState.description
    readonly property string city: Native.WeatherState.city
    readonly property int code: Codes.wttr(Native.WeatherState.weatherCode)
    readonly property bool day: Native.WeatherState.isDay
    readonly property var forecast: (Native.WeatherState.forecast || []).slice(0, 3).map(d =>
        ({ date: d.date, min: d.tempMin, max: d.tempMax, code: Codes.wttr(d.code) }))

    // Rain or snow coming in the next three hours (rosa's "soon" activity).
    readonly property var soon: Codes.soon(Native.WeatherState.hourly || [], Date.now(), code)
    readonly property string soonKind: soon.kind
    readonly property real soonAt: soon.at
    readonly property int soonChance: soon.chance

    function isSnow(c) { return Codes.isSnow(c) }
    function isRain(c) { return Codes.isRain(c) }
    function glyphFor(c, daylight) { return Codes.glyph(c, daylight) }
    readonly property string glyph: Codes.glyph(code, day)
    readonly property color tint: {
        if (!root.day) return Colors.accentAlt;
        if (root.code === 113) return Colors.warn;
        if (root.code >= 386) return Colors.bad;
        if (root.code >= 176) return Colors.accentAlt;
        return Colors.fgDim;
    }
}
