import QtQuick
import Quickshell
import Quickshell.Io
import "services"
import "lib/match.js" as Match
import "../../../singletons" as QsSingletons

// What the full-screen launcher shows (LauncherWindow.qml is its window): the search field, the apps or the wallpaper
// strip, the way it opens and closes, and starting an app. Written for YEMI-Shell around pibble's pages (GPL-3.0,
// github.com/kianblakley/pibble); the launch code is pibble's LauncherWindow.launch().
Item {
    id: view
    property bool wanted: false
    property bool walls: true
    property real motion: 1                   // 0: nothing moves
    readonly property bool shown: wanted || morph > 0.001      // stays until the closing fade has run
    onWantedChanged: {
        if (wanted) {
            input.text = "";
            input.forceActiveFocus();
        }
    }

    // ---------- launching (pibble) ----------
    property var launchEntry: null
    Process {
        id: appLaunch
        onExited: exitCode => {
            if (exitCode !== 0 && view.launchEntry)
                view.launchEntry.execute();
            view.launchEntry = null;
        }
    }
    function launch(entry) {
        if (!entry)
            return;
        Apps.recordLaunch(entry);
        QsSingletons.AppLaunches.tell(entry);
        view.launchEntry = entry;
        // gtk-launch in its own session with stdio on /dev/null, so the app
        // does not die when this Process's pipes close; its exit code
        // decides the fallback to the entry's own Exec.
        appLaunch.command = ["bash", "-c", 'command -v gtk-launch >/dev/null || exit 42; setsid -w gtk-launch "$1" >/dev/null 2>&1', "_", entry.id];
        appLaunch.running = true;
        LauncherState.close();
    }
    Connections {
        target: LauncherState
        enabled: view.wanted
        function onLaunchRequested(entry) { view.launch(entry); }
        function onAboutToOpen() { input.text = ""; }      // asked for again while it is open
    }

    // ---------- look: macOS Launchpad ----------
    // About a quarter second: the backdrop blurs and darkens in while the
    // content fades in and settles from slightly bigger to its size; closing
    // reverses it, quicker. No slide, no bounce (Hyprland's own layer
    // animation is off for this surface: hypr/modules/shell-layers.lua).
    property real morph: wanted ? 1 : 0
    Behavior on morph {
        NumberAnimation {
            duration: (view.wanted ? 260 : 180) * view.motion
            easing.type: view.wanted ? Easing.OutCubic : Easing.InCubic
        }
    }
    readonly property var pose: Match.launchpadPose(morph)

    Rectangle {
        id: frame
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, Settings.dimOpacity)
        opacity: view.morph

        MouseArea {
            anchors.fill: parent
            onClicked: LauncherState.close()
        }
    }

    Item {
        id: content
        anchors.fill: parent
        opacity: view.pose.opacity
        scale: view.pose.scale
        transformOrigin: Item.Center

        // Search field (typing goes here from the moment the window opens).
        Rectangle {
            id: searchBox
            z: 1
            objectName: "launcher-search"
            y: Math.round(view.height * 0.06 - height / 2)
            anchors.horizontalCenter: parent.horizontalCenter
            width: 330
            height: 34
            radius: 17
            color: Qt.alpha(QsSingletons.Look.stage, 0.8)
            border.color: QsSingletons.Look.rim
            border.width: 1

            MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: input.forceActiveFocus() }    // not "close"
            Text {
                x: 12
                anchors.verticalCenter: parent.verticalCenter
                text: "\u{f0349}"
                color: Theme.muted
                font.family: QsSingletons.Look.iconFont
                font.pixelSize: 16
            }
            Text {
                x: 36
                anchors.verticalCenter: parent.verticalCenter
                visible: input.text.length === 0
                text: LauncherState.pane === "walls" ? "Search wallpapers" : "Search"
                color: Theme.muted
                font.family: QsSingletons.Look.font
                font.pixelSize: 15
            }

            TextInput {
                id: input
                anchors.fill: parent
                anchors.leftMargin: 36
                anchors.rightMargin: 16
                verticalAlignment: TextInput.AlignVCenter
                color: Theme.fg
                font.family: QsSingletons.Look.font
                font.pixelSize: 15
                focus: true
                clip: true

                onTextChanged: {
                    LauncherState.query = text;
                    if (LauncherState.pane === "walls" && Settings.wallpaperStyle !== "grid")
                        LauncherState.jumpCarousel();
                }

                Keys.onPressed: event => {
                    switch (event.key) {
                    case Qt.Key_Escape:
                        LauncherState.close();
                        break;
                    case Qt.Key_Return:
                    case Qt.Key_Enter:
                        LauncherState.activate();
                        break;
                    case Qt.Key_Left:
                        LauncherState.navigate(-1, 0);
                        break;
                    case Qt.Key_Right:
                        LauncherState.navigate(1, 0);
                        break;
                    case Qt.Key_Up:
                        LauncherState.navigate(0, -1);
                        break;
                    case Qt.Key_Down:
                        LauncherState.navigate(0, 1);
                        break;
                    case Qt.Key_Tab:
                    case Qt.Key_Backtab:
                        break;  // no pages to cycle: launcher and picker are separate
                    default:
                        return;
                    }
                    event.accepted = true;
                }
            }
        }

        Item {
            id: pages
            anchors.top: parent.top
            anchors.topMargin: LauncherState.pane === "walls" ? 112 : 0
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right

            // Mouse wheel: turns the page of apps, once for a swipe on a touchpad however long it runs on; on the wallpaper
            // strip one move per notch. Clicks still reach the tiles.
            Timer { id: turned; interval: 300 }
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.NoButton
                property real acc: 0
                onWheel: wheel => {
                    const delta = wheel.angleDelta.y !== 0 ? wheel.angleDelta.y : -wheel.angleDelta.x;
                    if (LauncherState.pane === "apps" && turned.running) { turned.restart(); acc = 0; return; }
                    const r = Match.wheelSteps(acc, delta);
                    acc = r.acc;
                    if (LauncherState.pane === "apps") {
                        if (r.steps !== 0) { LauncherState.turnPage(r.steps > 0 ? 1 : -1); turned.restart(); }
                        return;
                    }
                    for (let i = 0; i < Math.abs(r.steps); i++)
                        LauncherState.navigate(0, r.steps > 0 ? 1 : -1);
                }
            }

            AppsPage {
                id: appsPage
                visible: LauncherState.pane === "apps"
                live: view.shown
                motion: view.motion
            }
            Loader {
                active: view.walls
                anchors.fill: parent
                visible: LauncherState.pane === "walls"
                sourceComponent: WallpapersPage {}
            }
        }
    }
}
