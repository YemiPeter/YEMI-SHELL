// YEMI-Shell: the bar beside the island in the Mac style (owner, 2026-12-28; docs/BAR.md). On the left the open apps,
// on the right the controls button, the bell, and the date and time. Its size is in bar.js. The bar that was here before (logo, app menus, tray, a button for each thing) is kept in quickshell/attic/old-bar.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.qi.services
import qs.qi.rosa.services as Rosa
import "../../../services" as QsServices
import "../../../singletons" as QsSingletons
import "../barclock" as BarClock
import "bar.js" as B
import "bell.js" as BellJs

Item {
    id: bar
    property var hostWindow: null
    property var model: null                  // BarModel, shared with the controls panel
    property var apps: QsServices.RunningApps // the open apps
    property bool overviewVisible: false
    readonly property var screen: hostWindow ? hostWindow.screen : null
    readonly property color ink: TopBarStyle.colorFor(screen, "right")
    // the open island may take the whole strip: the bar steps aside for it
    readonly property bool islandOver: ShellConfig.options.topbar.notchVisible && Rosa.IslandConfig.s("enabled") && Rosa.IslandConfig.s("barTakeover")
        && !!screen && Rosa.IslandBus.expandedScreens[screen.name] === true
    readonly property bool away: islandOver || overviewVisible
    // Can the bar be read? "": no, it is hidden, or a full-screen app covers it; "behind": in a moment, the open island or the
    // overview is in front of it; else "seen". What the button has to say depends on it (services/BarSpeech.qml).
    readonly property string sight: !screen || y <= -height || PrivacyPresentation.fullscreen(screen.name) ? "" : away ? "behind" : "seen"
    readonly property string screenName: screen ? screen.name : ""
    onSightChanged: tell()
    onScreenNameChanged: tell()
    Component.onCompleted: tell()
    Component.onDestruction: { QsServices.BarSpeech.bar(told, ""); QsServices.BarControls.place(told, null) }
    property string told: ""
    function tell() { if (told !== screenName) QsServices.BarSpeech.bar(told, ""); told = screenName; QsServices.BarSpeech.bar(told, sight) }
    // where the two buttons are, for the drawer they pull out (services/BarControls.qml); nowhere under a full-screen app
    readonly property var spots: screen && !PrivacyPresentation.fullscreen(screen.name) ? {
        controls: controls.visible ? [right.x + controls.x, right.x + controls.x + controls.width] : null,
        board: date.visible ? [right.x + pair.x + date.x + date.side, right.x + pair.x + date.x + date.width - date.side] : null,
        edge: right.x + right.width - (date.visible ? date.side : 0) } : null
    onSpotsChanged: QsServices.BarControls.place(screenName, spots)
    // the charging battery stands still when nobody has been there for a while, and while the bar is away or hidden
    IdleMonitor { id: nobody; enabled: !!bar.model && bar.model.battery.charging; timeout: 90; respectInhibitors: true }
    implicitHeight: B.ZONE
    anchors { top: parent.top; left: parent.left; right: parent.right }

    BarApps {
        objectName: "bar-apps"
        x: B.SIDE; y: B.TOP
        shown: QsSingletons.Flags.barAppIcons
        apps: bar.apps; barInk: TopBarStyle.colorFor(bar.screen, "left"); mode: TopBarStyle.colorMode
        room: B.room(bar.width)
        enabled: !bar.islandOver
        opacity: bar.away ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: ShellMotion.duration(180); easing.type: Easing.OutCubic } }
        onPressed: QsServices.BarControls.close()
    }
    Row {
        id: right
        objectName: "bar-right"
        anchors { right: parent.right; rightMargin: B.SIDE }
        y: B.TOP; height: B.HEIGHT; spacing: B.GAP
        enabled: !bar.islandOver
        opacity: bar.away ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: ShellMotion.duration(180); easing.type: Easing.OutCubic } }

        ControlsButton {
            id: controls
            objectName: "bar-controls"
            visible: QsSingletons.Flags.barControls
            model: bar.model; barInk: bar.ink; mode: TopBarStyle.colorMode
            moving: ShellMotion.motionScale > 0 && !nobody.isIdle && !bar.away && bar.y > -bar.height
            readonly property bool asked: QsServices.BarControls.controls && !!bar.screen && QsServices.BarControls.screen === bar.screen.name
            warm: QsServices.BarControls.controlsWarm
            open: asked || QsServices.BarControls.controlsOut && QsServices.BarControls.screen === bar.screenName      // also while its drawer still closes
            saying: QsServices.BarSpeech.now
            hurry: QsServices.BarSpeech.list.length > 1
            onSaid: item => QsServices.BarSpeech.over(item)
            onPressed: {
                const about = saying && !asked ? saying.at : "";
                QsServices.BarSpeech.done();
                if (about) QsServices.BarControls.open(bar.screenName, about); else QsServices.BarControls.toggle(bar.screenName);
            }
        }
        // the bell and the date stand together, 3 px apart; without a bell the date is alone
        Row {
            id: pair
            height: B.HEIGHT
            BarBell {
                id: bell
                objectName: "bar-bell"
                count: Waiting.count
                barInk: bar.ink; mode: TopBarStyle.colorMode
                moving: ShellMotion.motionScale > 0 && !bar.away && bar.y > -bar.height
                gap: date.visible ? BellJs.gap(clock.design) : 0
                z: 1                          // it stands over the empty edge of the date
                onPressed: QsServices.BarControls.toggleBoard(bar.screenName)      // the calendar and the notifications, as the date
                Connections { target: Waiting; function onRang() { bell.ring() } }
            }
            Item {
                id: date
                objectName: "menubar-date"
                width: clock.implicitWidth + 2 * BellJs.EDGE; height: B.HEIGHT
                readonly property bool day: ShellConfig.options.topbar.clockTextVisible
                readonly property bool time: ShellConfig.options.topbar.clockVisible
                // gone while the island shows them
                visible: (day || time) && !(QsSingletons.Flags.islandShowsTime && ShellConfig.options.topbar.notchVisible)
                readonly property bool plain: clock.design === "plain"
                readonly property real side: plain ? 0 : BellJs.EDGE       // empty beside its pill
                // its drawer is out: the date and its drawer are one piece, whatever the design of the date
                readonly property bool open: (QsServices.BarControls.board || QsServices.BarControls.boardOut) && !!bar.screen && QsServices.BarControls.screen === bar.screen.name

                Rectangle {
                    objectName: "date-pill"
                    x: date.side; width: parent.width - 2 * date.side; height: parent.height; radius: height / 2; color: QsSingletons.Look.drawer(QsServices.BarControls.boardWarm)
                    opacity: date.open ? 1 : 0; visible: opacity > 0
                    Behavior on opacity { NumberAnimation { duration: ShellMotion.duration(120) } }
                }

                SystemClock { id: tick; precision: SystemClock.Minutes }
                BarClock.BarClock {
                    id: clock
                    anchors.centerIn: parent
                    look: QsSingletons.Flags.barClock; font: QsSingletons.Flags.barClockFont
                    now: tick.date; showDate: parent.day; showTime: parent.time; locale: Qt.locale(I18n.localeName)
                    color: date.open ? QsSingletons.Look.text : bar.ink; backed: !date.open
                    opacity: press.containsMouse && !date.open ? 0.7 : 1
                    Behavior on opacity { NumberAnimation { duration: ShellMotion.duration(180); easing.type: Easing.OutCubic } }
                }
                MouseArea {
                    id: press
                    anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: QsServices.BarControls.toggleBoard(bar.screenName)
                }
            }
        }
    }
}
