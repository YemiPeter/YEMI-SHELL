import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "services"
import "lib/match.js" as Match
import "../theme" as IslandTheme

// The island style's full-screen launcher (Super+Space) and wallpaper
// picker (Super+W), in the spirit of macOS Launchpad. One window, one page
// at a time (LauncherState.pane), no Tab between them. Written for
// YEMI-Shell around pibble's pages (GPL-3.0, github.com/kianblakley/pibble);
// the launch code is pibble's LauncherWindow.launch().
PanelWindow {
    id: root

    required property var modelData
    screen: modelData

    readonly property bool wanted: LauncherState.shown
        && (LauncherState.screenName === "" || LauncherState.screenName === modelData.name)
    // Stays mapped while the closing fade runs.
    visible: wanted || morph > 0.001

    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    // "quickshell": the shell's Hyprland blur rule frosts the wallpaper
    // behind the see-through backdrop.
    WlrLayershell.namespace: "quickshell"
    WlrLayershell.keyboardFocus: wanted ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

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
            if (exitCode !== 0 && root.launchEntry)
                root.launchEntry.execute();
            root.launchEntry = null;
        }
    }
    function launch(entry) {
        if (!entry)
            return;
        Apps.recordLaunch(entry);
        root.launchEntry = entry;
        // gtk-launch in its own session with stdio on /dev/null, so the app
        // does not die when this Process's pipes close; its exit code
        // decides the fallback to the entry's own Exec.
        appLaunch.command = ["bash", "-c", 'command -v gtk-launch >/dev/null || exit 42; setsid -w gtk-launch "$1" >/dev/null 2>&1', "_", entry.id];
        appLaunch.running = true;
        LauncherState.close();
    }
    Connections {
        target: LauncherState
        enabled: root.wanted
        function onLaunchRequested(entry) { root.launch(entry); }
    }

    // ---------- look: the island morphs into the full-screen window ----------
    // 0 = the island's rounded box at the top centre, 1 = the whole screen
    // (owner's choice, docs/ISLAND.md item 5). Closing runs it backwards.
    property real morph: wanted ? 1 : 0
    Behavior on morph {
        NumberAnimation {
            duration: root.wanted ? 460 : 320
            easing.type: root.wanted ? Easing.OutCubic : Easing.InCubic
        }
    }
    readonly property var islandBox: ({
        x: (width - IslandTheme.Theme.idleWidth) / 2,
        y: IslandTheme.Theme.topMargin,
        w: IslandTheme.Theme.idleWidth,
        h: IslandTheme.Theme.compactHeight,
        r: IslandTheme.Theme.compactHeight / 2
    })
    readonly property var box: Match.morphRect(morph, width, height, islandBox)

    Rectangle {
        id: frame
        x: root.box.x
        y: root.box.y
        width: root.box.w
        height: root.box.h
        radius: root.box.r
        clip: true
        // From the island's own fill to the dimmed full-screen backdrop.
        readonly property color from: IslandTheme.Theme.island
        color: Qt.rgba(from.r * (1 - root.morph), from.g * (1 - root.morph), from.b * (1 - root.morph),
                       from.a + (Settings.dimOpacity - from.a) * root.morph)

        MouseArea {
            anchors.fill: parent
            onClicked: LauncherState.close()
        }

        Item {
            id: content
            // Laid out at full screen size and held still while the box around
            // it grows, so the box reveals it rather than stretching it.
            x: -frame.x
            y: -frame.y
            width: root.width
            height: root.height
            opacity: Math.max(0, (root.morph - 0.45) / 0.55)

            // Search field (typing goes here from the moment the window opens).
            Rectangle {
                id: searchBox
                anchors.top: parent.top
                anchors.topMargin: 72
                anchors.horizontalCenter: parent.horizontalCenter
                width: 360
                height: 40
                radius: 20
                color: Qt.rgba(1, 1, 1, 0.10)
                border.color: Qt.rgba(1, 1, 1, 0.16)
                border.width: 1

                Text {
                    anchors.centerIn: parent
                    visible: input.text.length === 0
                    text: LauncherState.pane === "walls" ? "Search wallpapers" : "Search apps"
                    color: Theme.muted
                    font.family: Theme.fontFamily
                    font.pixelSize: 15
                }

                TextInput {
                    id: input
                    anchors.fill: parent
                    anchors.leftMargin: 18
                    anchors.rightMargin: 18
                    verticalAlignment: TextInput.AlignVCenter
                    horizontalAlignment: TextInput.AlignHCenter
                    color: Theme.fg
                    font.family: Theme.fontFamily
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
                anchors.top: searchBox.bottom
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.right: parent.right

                // Mouse wheel moves the selection (apps grid or wallpaper strip),
                // one move per notch; clicks still reach the tiles.
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.NoButton
                    property real acc: 0
                    onWheel: wheel => {
                        const delta = wheel.angleDelta.y !== 0 ? wheel.angleDelta.y : -wheel.angleDelta.x;
                        const r = Match.wheelSteps(acc, delta);
                        acc = r.acc;
                        for (let i = 0; i < Math.abs(r.steps); i++)
                            LauncherState.navigate(0, r.steps > 0 ? 1 : -1);
                    }
                }

                AppsPage {
                    id: appsPage
                    visible: LauncherState.pane === "apps"
                }
                WallpapersPage {
                    id: wallpapersPage
                    visible: LauncherState.pane === "walls"
                }
            }
        }
    }
}
