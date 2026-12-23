// YEMI-Shell: rosa's island Home in the NotchBar design (docs/ISLAND-DASHBOARD.md), steps 1-2: the top row.
//   Left:  the tab row on a slightly lighter capsule; the selected tab (Home) shows its name in a pill.
//   Right: the battery pill and the reveal arrow. Settings (opens the Settings window) and Stats (its
//          card comes in step 6) hide behind the arrow: they slide out one by one when the cursor
//          comes near that corner and tuck back in after it leaves; a click on the arrow pins them out.
// The body below the row is empty until steps 3 to 5 fill it. Rosa's dashboard (IslandDashboard.qml,
// patched by qi/tools/qi-yemi.py) loads this as its page 0 while Flags.islandDashboard is on.
import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Services.UPower
import "notchhome.js" as NH

Item {
    id: root

    // The Settings window took over: rosa closes the dashboard.
    signal settingsRequested()

    property real u: 1
    readonly property real rowH: NH.px(NH.HEADER, u)
    property string activeTab: "home"

    readonly property color capsule: "#141416"
    readonly property color selected: "#2a2a2e"
    readonly property color iconGrey: "#9b9ba1"
    readonly property string font: "Inter"

    readonly property var battery: UPower.displayDevice

    // ---- Step 2: smart reveal --------------------------------------------------------------
    // near: the cursor is in the zone around the right-hand corner (held a moment after it leaves).
    // pinned: the arrow was clicked. Both reset when the dashboard closes (this page hides).
    property bool near: false
    property bool pinned: false
    readonly property bool revealed: NH.revealed(pinned, near)
    // 0 (all tucked in) .. NH.HIDDEN.length (all out), driven by levelSweep; a closed dashboard jumps
    // straight back to 0 so it opens with the buttons already tucked in.
    property real revealLevel: 0
    onRevealedChanged: {
        levelSweep.stop();
        if (!root.visible) { revealLevel = NH.levelFor(revealed); return; }
        levelSweep.to = NH.levelFor(revealed);
        levelSweep.start();
    }
    NumberAnimation { id: levelSweep; target: root; property: "revealLevel"; duration: NH.sweepMs() }
    onVisibleChanged: if (!visible) { leaveDelay.stop(); levelSweep.stop(); pinned = false; near = false; revealLevel = 0 }
    Timer { id: leaveDelay; interval: NH.HIDE_DELAY; onTriggered: root.near = false }
    readonly property bool hasBattery: !!battery && battery.isLaptopBattery

    component Glyph: Shape {
        id: glyph
        property string name
        property color tint: "white"
        property real size: 14
        width: size
        height: size
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: glyph.tint
            strokeWidth: 2
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            scale: Qt.size(glyph.size / 24, glyph.size / 24)
            PathSvg { path: NH.ICONS[glyph.name] || "" }
        }
    }

    component RoundButton: Rectangle {
        id: button
        property string icon
        property string name
        property real glyphRotation: 0
        signal activated()
        objectName: name
        height: root.rowH
        width: height
        radius: height / 2
        color: hover.hovered ? root.selected : root.capsule
        Behavior on color { ColorAnimation { duration: 140 } }
        Glyph {
            anchors.centerIn: parent
            name: button.icon
            size: NH.px(14, root.u)
            tint: hover.hovered ? "white" : root.iconGrey
            rotation: button.glyphRotation
            Behavior on rotation { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        }
        HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: button.activated() }
    }

    // A button that hides behind the arrow: its slot opens to the button's width (plus the gap) when
    // the reveal level reaches it, and the button slides in from the arrow's side.
    component HiddenSlot: Item {
        id: slot
        property int order: 0
        property alias icon: slotButton.icon
        property alias name: slotButton.name
        signal activated()
        readonly property bool shown: NH.shownAt(root.revealLevel, order)
        objectName: name + "Slot"
        height: root.rowH
        width: shown ? root.rowH + NH.px(6, root.u) : 0
        clip: true
        Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        RoundButton {
            id: slotButton
            x: slot.shown ? 0 : NH.px(12, root.u)
            opacity: slot.shown ? 1 : 0
            enabled: slot.shown
            Behavior on x { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }
            Behavior on opacity { NumberAnimation { duration: 160 } }
            onActivated: slot.activated()
        }
    }

    // ---- Top row --------------------------------------------------------------------------
    Item {
        id: header
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: root.rowH

        // Tabs (left). Only Home for now; more come with later steps.
        Rectangle {
            objectName: "notchTabs"
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            height: root.rowH
            width: tabRow.implicitWidth + 2 * NH.px(3, root.u)
            radius: height / 2
            color: root.capsule

            Row {
                id: tabRow
                anchors.centerIn: parent
                spacing: NH.px(4, root.u)

                Rectangle {
                    objectName: "notchTabHome"
                    height: root.rowH - 2 * NH.px(3, root.u)
                    width: homeRow.implicitWidth + 2 * NH.px(11, root.u)
                    radius: height / 2
                    color: root.activeTab === "home" ? root.selected : "transparent"
                    Row {
                        id: homeRow
                        anchors.centerIn: parent
                        spacing: NH.px(6, root.u)
                        Glyph { anchors.verticalCenter: parent.verticalCenter; name: "home"; size: NH.px(14, root.u) }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Home"
                            color: "white"
                            font.family: root.font
                            font.pixelSize: NH.px(12.5, root.u)
                            font.weight: Font.DemiBold
                        }
                    }
                    TapHandler { onTapped: root.activeTab = "home" }
                }
            }
        }

        // The zone around the right-hand corner: the cursor in it brings the hidden buttons out.
        Item {
            id: nearZone
            objectName: "notchNearZone"
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: checks.width + NH.px(90, root.u)
            height: root.rowH + NH.px(28, root.u)
            HoverHandler {
                id: nearHover
                onHoveredChanged: {
                    if (hovered) { leaveDelay.stop(); root.near = true }
                    else leaveDelay.restart()
                }
            }
        }

        // Check buttons (right): battery pill, then the hidden ones, then the reveal arrow.
        Row {
            id: checks
            objectName: "notchChecks"
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 0

            Rectangle {
                objectName: "notchBattery"
                visible: root.hasBattery
                height: root.rowH
                anchors.verticalCenter: parent.verticalCenter
                width: batteryRow.implicitWidth + 2 * NH.px(11, root.u)
                radius: height / 2
                color: root.capsule
                Row {
                    id: batteryRow
                    anchors.centerIn: parent
                    spacing: NH.px(6, root.u)
                    Item {
                        anchors.verticalCenter: parent.verticalCenter
                        width: NH.px(21, root.u)
                        height: NH.px(11, root.u)
                        Rectangle {
                            id: cell
                            width: parent.width - NH.px(2, root.u)
                            height: parent.height
                            radius: NH.px(3, root.u)
                            color: "transparent"
                            border.width: Math.max(1, NH.px(1.2, root.u))
                            border.color: root.iconGrey
                            Rectangle {
                                readonly property real level: root.hasBattery ? Math.max(0, Math.min(1, root.battery.percentage > 1 ? root.battery.percentage / 100 : root.battery.percentage)) : 0
                                x: NH.px(2, root.u)
                                anchors.verticalCenter: parent.verticalCenter
                                height: parent.height - NH.px(4, root.u)
                                width: Math.max(0, (parent.width - NH.px(4, root.u)) * level)
                                radius: NH.px(1.5, root.u)
                                color: root.hasBattery && root.battery.state === UPowerDeviceState.Charging ? "#4ade80" : (level <= 0.15 ? "#f87171" : "white")
                            }
                        }
                        Rectangle {
                            anchors.left: cell.right
                            anchors.leftMargin: NH.px(0.5, root.u)
                            anchors.verticalCenter: parent.verticalCenter
                            width: NH.px(1.5, root.u)
                            height: NH.px(4, root.u)
                            radius: width / 2
                            color: root.iconGrey
                        }
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: NH.batteryLabel(root.hasBattery, root.hasBattery ? root.battery.percentage : 0)
                        color: "white"
                        font.family: root.font
                        font.pixelSize: NH.px(12, root.u)
                        font.weight: Font.DemiBold
                    }
                }
            }

            Item { width: NH.px(6, root.u); height: 1; visible: root.hasBattery }

            // Stats: CPU and memory; its card comes in step 6.
            HiddenSlot { order: 1; name: "notchStats"; icon: "stats" }

            // Settings: opens the Settings window (the shell's settings overview), not a card.
            HiddenSlot {
                order: 0
                name: "notchSettings"
                icon: "settings"
                onActivated: {
                    Quickshell.execDetached(["bash", Quickshell.shellDir + "/scripts/open-settings.sh"]);
                    root.settingsRequested();
                }
            }

            // Reveal arrow: points left while the buttons hide, turns to point right once they are out;
            // a click pins them out (or tucks them back in).
            RoundButton {
                id: arrow
                name: "notchReveal"
                icon: "chevronLeft"
                glyphRotation: root.revealed ? 180 : 0
                onActivated: root.pinned = !root.pinned
            }
        }
    }

    // ---- Body: empty until step 3 ------------------------------------------------------------
    Item {
        objectName: "notchBody"
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: header.bottom
        anchors.topMargin: NH.px(14, root.u)
        anchors.bottom: parent.bottom
    }
}
