import qs.services
import "../../../config" as QsConfig
import "../../../singletons" as QsSingletons
import QtQuick
import QtQuick.Effects

/**
 * Filled audio waveform — verbatim port of iNiR's
 * modules/common/widgets/WaveVisualizer.qml, the `visualizerType: "wave"` half
 * of the VisualizerPlayer preset the pill card and the music panel render.
 *
 * Smoothed cava magnitudes close into an area hung off the bottom edge (0.9 of
 * the height), then pass through iNiR's desaturating MultiEffect glow.
 *
 * Deviations from the iNiR source, all deliberate:
 *  - `points`/`smoothPoints` are `var` (iNiR types them `list<var>`); a `var`
 *    list binds straight off CavaProcess.points and never trips on the empty
 *    default array.
 *  - the canvas does not anchor itself (iNiR fills its parent) — the host and
 *    the preset own the geometry here.
 *  - `fillOpacity` is a plain 0.3, iNiR's default for
 *    Config.options.appearance.cava.waveOpacity (30/100).
 *  - colors resolve through this shell's iNiR colour-compat layer
 *    (config/Appearance.qml `colors.*`).
 */
Canvas {
    id: root
    property var points: []
    property var smoothPoints: []
    property real maxVisualizerValue: 1000
    property int smoothing: 2
    property bool live: true
    property color color: QsSingletons.Theme.onGlow
    property real fillOpacity: 0.3

    onPointsChanged: () => { root.requestPaint() }
    onFillOpacityChanged: root.requestPaint()
    onColorChanged: root.requestPaint()

    onPaint: {
        var ctx = getContext("2d");
        ctx.clearRect(0, 0, width, height);

        var points = root.points;
        var maxVal = root.maxVisualizerValue || 1;
        var h = height;
        var w = width;
        var n = points.length;
        if (n < 2) return;

        var smoothWindow = root.smoothing;
        root.smoothPoints = [];
        for (var i = 0; i < n; ++i) {
            var sum = 0, count = 0;
            for (var j = -smoothWindow; j <= smoothWindow; ++j) {
                var idx = Math.max(0, Math.min(n - 1, i + j));
                sum += points[idx];
                count++;
            }
            root.smoothPoints.push(sum / count);
        }
        if (!root.live) root.smoothPoints.fill(0);

        ctx.beginPath();
        ctx.moveTo(0, h);
        for (var i = 0; i < n; ++i) {
            var x = i * w / (n - 1);
            var y = h - (root.smoothPoints[i] / maxVal) * h * 0.9;
            ctx.lineTo(x, y);
        }
        ctx.lineTo(w, h);
        ctx.closePath();

        ctx.fillStyle = Qt.rgba(root.color.r, root.color.g, root.color.b, root.fillOpacity);
        ctx.fill();
    }

    layer.enabled: QsConfig.Appearance.effectsEnabled
    layer.effect: MultiEffect {
        source: root
        saturation: 0.2
        blurEnabled: QsConfig.Appearance.effectsEnabled
        blurMax: 7
        blur: QsConfig.Appearance.effectsEnabled ? 1 : 0
    }
}
