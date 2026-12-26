// YEMI-Shell: the island's Weather page, layout C (owner, 2026-12-25), in place of rosa's forecast page:
// the "now" card wears rosa's moving sky (WeatherAtmosphere: sun glare, drifting clouds, fog, snow, stars;
// the island adds its own falling rain, as rosa's rain backdrop picture is missing), with the next hours;
// four lifted detail tiles (feels like, humidity, wind, sun); the week as a list with cold-to-warm bars
// on one scale. Data: rosa's WeatherState (Open-Meteo). Sizes and words in notchweather.js.
import QtQuick
import QtQuick.Effects
import qs.qi.services
import "../../island-shelf"
import "../../ui/widgets/types" as WeatherVisual
import "../islandstyle.js" as ST
import "../notchwidgets" as NW
import "../notchhome/notchhome.js" as NH
import "../../../singletons" as QsSingletons
import "notchweather.js" as W

Item {
    id: root
    objectName: "notchWeather"
    property real u: 1
    readonly property var wantSize: W.size(u)
    readonly property color accent: QsSingletons.Theme.vermLit
    readonly property bool ready: WeatherState.available
    readonly property var days: WeatherState.forecast.slice(0, 7)
    readonly property var range: W.weekRange(days)
    property int nowMin: new Date().getHours() * 60 + new Date().getMinutes()
    Timer { interval: 60000; running: root.visible; repeat: true; onTriggered: root.nowMin = new Date().getHours() * 60 + new Date().getMinutes() }
    // rosa's page sits 16 px in; this evens the island's margin to 22 all round, like Home
    transform: Translate { y: NH.FRAME_NUDGE }

    component T: Text { color: ST.C.text; font.pixelSize: ST.T.md * root.u; font.features: { "tnum": 1 } }
    component Dim: T { color: ST.C.textDim }

    // ── now: the moving sky ───────────────────────────────────────
    Item {
        id: now
        objectName: "weatherNow"
        width: W.NOW_W * root.u; height: W.CARD_H * root.u
        RectangularShadow { anchors.fill: parent; radius: ST.R.card * root.u; offset.y: ST.SHADOW.card.y; blur: ST.SHADOW.card.blur; color: ST.C.shadow }
        WeatherVisual.WeatherAtmosphere {
            id: sky
            anchors.fill: parent
            cornerRadius: ST.R.card * root.u
            kind: root.ready ? WeatherState.kind : ""
            conditionCode: WeatherState.weatherCode
            daylight: WeatherState.isDay
        }
        RainStreaks { anchors.fill: parent; u: root.u; visible: root.ready && W.rainy(WeatherState.kind); count: W.streaks(WeatherState.weatherCode) }
        Column {
            x: 14 * root.u; y: 12 * root.u; spacing: 0
            Row { spacing: 6 * root.u
                T { text: "Weather"; color: "white"; font.weight: Font.DemiBold }
                T { text: root.ready ? WeatherState.description : "Not available"; color: "#d6e4f3" }
            }
            T { objectName: "weatherTemp"; text: root.ready ? Math.round(WeatherState.tempC) + "°" : "—°"; color: "white"
                font.pixelSize: 56 * root.u; font.weight: Font.Light }
            T { visible: root.ready && root.days.length > 0; color: "#eaf2fb"
                text: root.days.length ? "H " + root.days[0].tempMax + "°  L " + root.days[0].tempMin + "°  ·  Feels " + Math.round(WeatherState.feelsLikeC) + "°" : "" }
        }
        Row {
            objectName: "weatherHours"
            x: 8 * root.u; anchors.bottom: parent.bottom; anchors.bottomMargin: 12 * root.u
            Repeater {
                model: root.ready ? WeatherState.hourly.slice(0, 4) : []
                Column {
                    required property var modelData; required property int index
                    width: (W.NOW_W - 16) / 4 * root.u; spacing: 3 * root.u
                    T { anchors.horizontalCenter: parent.horizontalCenter; text: W.hourName(modelData.time, index); color: "#d6e4f3"; font.pixelSize: ST.T.sm * root.u }
                    ShelfWeatherIcon { anchors.horizontalCenter: parent.horizontalCenter; size: 18 * root.u; code: modelData.code; daylight: modelData.isDay !== false }
                    T { anchors.horizontalCenter: parent.horizontalCenter; text: Math.round(modelData.temp) + "°"; color: "white"; font.weight: Font.DemiBold }
                }
            }
        }
    }

    // ── four detail tiles ─────────────────────────────────────────
    readonly property var sun: W.sunTile(WeatherState.sunrise, WeatherState.sunset, nowMin)
    readonly property var tiles: [
        { key: "feels", icon: "\u{f050f}", title: "Feels like", big: root.ready ? Math.round(WeatherState.feelsLikeC) + "°" : "—",
          line: root.ready ? W.feelsWord(WeatherState.feelsLikeC, WeatherState.tempC) : "" },
        { key: "humidity", icon: "\u{f058c}", title: "Humidity", big: root.ready ? WeatherState.humidity + " %" : "—",
          line: root.ready ? W.humidityLine(WeatherState.tempC, WeatherState.humidity) : "" },
        { key: "wind", icon: "\u{f059d}", title: "Wind", big: root.ready ? String(Math.round(WeatherState.windSpeed)) : "—",
          line: root.ready ? "km/h · " + W.windWord(WeatherState.windSpeed) : "" },
        { key: "sun", icon: root.sun.title === "Sunset" ? "\u{f059b}" : "\u{f059c}", title: root.sun.title, big: root.sun.big, line: root.sun.line }
    ]
    Repeater {
        model: root.tiles
        NW.LiftCard {
            required property var modelData; required property int index
            objectName: "weatherTile-" + modelData.key
            u: root.u
            x: (W.NOW_W + W.GAP + (index % 2) * (W.TILE_W + W.GAP)) * root.u
            y: Math.floor(index / 2) * (W.TILE_H + W.GAP) * root.u
            width: W.TILE_W * root.u; height: W.TILE_H * root.u
            Row { x: 14 * root.u; y: 12 * root.u; spacing: 6 * root.u
                Text { text: modelData.icon; font.family: ST.ICON_FONT; font.pixelSize: 15 * root.u; color: root.accent; anchors.verticalCenter: parent.verticalCenter }
                Dim { text: modelData.title; anchors.verticalCenter: parent.verticalCenter } }
            T { x: 14 * root.u; y: 34 * root.u; text: modelData.big; font.pixelSize: ST.T.d2 * root.u; font.weight: Font.DemiBold }
            Dim { x: 14 * root.u; width: parent.width - 28 * root.u; anchors.bottom: parent.bottom; anchors.bottomMargin: 12 * root.u
                  text: modelData.line; font.pixelSize: ST.T.xs * root.u; elide: Text.ElideRight }
        }
    }

    // ── the week ──────────────────────────────────────────────────
    NW.LiftCard {
        objectName: "weatherWeek"
        u: root.u
        x: (W.NOW_W + 2 * W.TILE_W + 3 * W.GAP) * root.u
        width: W.WEEK_W * root.u; height: W.CARD_H * root.u
        Column {
            x: 12 * root.u; y: 10 * root.u; width: parent.width - 24 * root.u
            Repeater {
                model: root.days
                Item {
                    required property var modelData; required property int index
                    width: parent.width; height: (W.CARD_H - 20) / 7 * root.u
                    T { id: dn; width: 40 * root.u; anchors.verticalCenter: parent.verticalCenter; text: W.dayName(modelData.date, index)
                        color: index === 0 ? root.accent : ST.C.text; font.pixelSize: ST.T.sm * root.u; font.weight: index === 0 ? Font.DemiBold : Font.Normal }
                    ShelfWeatherIcon { id: di; x: dn.width; anchors.verticalCenter: parent.verticalCenter; size: 16 * root.u; code: modelData.code }
                    Dim { id: lo; x: di.x + 24 * root.u; width: 24 * root.u; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter
                          text: modelData.tempMin + "°"; font.pixelSize: ST.T.sm * root.u }
                    Item {
                        id: track
                        x: lo.x + lo.width + 6 * root.u; width: parent.width - x - 30 * root.u; height: 6 * root.u
                        anchors.verticalCenter: parent.verticalCenter
                        readonly property var b: W.bar(root.range, modelData.tempMin, modelData.tempMax)
                        Rectangle { anchors.fill: parent; radius: height / 2; color: QsSingletons.IslandTint.track }
                        Rectangle { x: parent.width * track.b.from; width: Math.max(height, parent.width * track.b.width); height: parent.height; radius: height / 2
                            gradient: Gradient { orientation: Gradient.Horizontal
                                GradientStop { position: 0; color: "#74c0fc" } GradientStop { position: 1; color: "#ffa94d" } } }
                    }
                    T { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: modelData.tempMax + "°"; font.pixelSize: ST.T.sm * root.u }
                }
            }
        }
        Dim { anchors.centerIn: parent; visible: root.days.length === 0; text: "No forecast yet" }
    }
}
