import "../../../config" as QsConfig
import "../../../singletons" as QsSingletons
import QtQuick
import QtQuick.Layouts

/**
 * Mirrored VU-meter bars — verbatim port of iNiR's
 * modules/common/widgets/CavaVisualizer.qml, the `visualizerType: "bars"` half
 * of the VisualizerPlayer preset the pill card and the music panel render.
 *
 * Each of `barCount` bars averages its slice of the cava magnitudes, grows both
 * ways out of the row's centre, and swaps between colorLow/Med/High at iNiR's
 * 0.35/0.7 intensity thresholds.
 *
 * Deviations from the iNiR source, all deliberate:
 *  - `points` is `var` (iNiR: `list<real>`), matching the other visualizer
 *    widgets so CavaProcess.points binds without a list conversion.
 *  - colors resolve through this shell's iNiR colour-compat layer
 *    (config/Appearance.qml `colors.*`).
 *  - the bar Behaviours follow Flags.reduceMotion, this shell's equivalent of
 *    Appearance.animationsEnabled.
 *  - `smoothing` is kept for API parity with iNiR (the preset passes 2); iNiR's
 *    implementation averages per bar and never reads it.
 */
Item {
    id: root
    property var points: []
    property real maxVisualizerValue: 1000
    property int smoothing: 2
    property bool live: true
    property color colorLow: QsConfig.Appearance.colors.colSecondaryContainer
    property color colorMed: QsConfig.Appearance.colors.colPrimary
    property color colorHigh: QsConfig.Appearance.colors.colPrimary
    property int barCount: 50
    property real barSpacing: 2
    property real barMinHeight: 2
    property real barRadius: 3

    readonly property bool animationsEnabled: !QsSingletons.Flags.reduceMotion

    Row {
        id: barsRow
        anchors.fill: parent
        spacing: root.barSpacing

        Repeater {
            id: barsRepeater
            model: root.barCount

            Item {
                id: barWrapper
                required property int index
                width: (root.width - (root.barCount - 1) * root.barSpacing) / root.barCount
                height: root.height

                property real barValue: {
                    if (!root.live || root.points.length === 0) return 0;
                    const step = Math.max(1, Math.floor(root.points.length / root.barCount));
                    const start = index * step;
                    const end = Math.min(start + step, root.points.length);
                    let sum = 0;
                    let count = 0;
                    for (let i = start; i < end; i++) {
                        sum += root.points[i] || 0;
                        count++;
                    }
                    return count > 0 ? sum / count : 0;
                }

                property real normalizedValue: Math.min(1, barValue / root.maxVisualizerValue)
                property real barHeight: Math.max(root.barMinHeight, normalizedValue * (root.height / 2 - 2))
                property string intensity: normalizedValue > 0.7 ? "high" : normalizedValue > 0.35 ? "med" : "low"
                property color barColor: intensity === "high" ? root.colorHigh
                                       : intensity === "med" ? root.colorMed
                                       : root.colorLow

                Column {
                    anchors.centerIn: parent
                    spacing: 1

                    // Top bar (grows upward)
                    Rectangle {
                        width: barWrapper.width
                        height: barWrapper.barHeight
                        radius: root.barRadius
                        color: barWrapper.barColor
                        opacity: 0.9

                        Behavior on height {
                            enabled: root.animationsEnabled
                            NumberAnimation { duration: 80; easing.type: Easing.OutQuad }
                        }
                        Behavior on color {
                            enabled: root.animationsEnabled
                            ColorAnimation { duration: 100 }
                        }
                    }

                    // Bottom bar (grows downward, mirror)
                    Rectangle {
                        width: barWrapper.width
                        height: barWrapper.barHeight
                        radius: root.barRadius
                        color: barWrapper.barColor
                        opacity: 0.9

                        Behavior on height {
                            enabled: root.animationsEnabled
                            NumberAnimation { duration: 80; easing.type: Easing.OutQuad }
                        }
                        Behavior on color {
                            enabled: root.animationsEnabled
                            ColorAnimation { duration: 100 }
                        }
                    }
                }
            }
        }
    }
}
