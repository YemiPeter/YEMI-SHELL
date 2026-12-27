import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "services"
import "lib/match.js" as Match
import "../../../singletons" as QsSingletons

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
    // Own name so Hyprland can blur it and swap its bounce+slide layer
    // animation for a plain fade (hypr/modules/shell-layers.lua).
    WlrLayershell.namespace: "quickshell:launcher"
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
        QsSingletons.AppLaunches.tell(entry);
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

    // ---------- look: macOS Launchpad ----------
    // About a quarter second: the backdrop blurs and darkens in while the
    // content fades in and settles from slightly bigger to its size; closing
    // reverses it, quicker. No slide, no bounce (Hyprland's own layer
    // animation is off for this surface: hypr/modules/shell-layers.lua).
    property real morph: wanted ? 1 : 0
    Behavior on morph {
        NumberAnimation {
            duration: root.wanted ? 260 : 180
            easing.type: root.wanted ? Easing.OutCubic : Easing.InCubic
        }
    }
    readonly property var pose: Match.launchpadPose(morph)

    Rectangle {
        id: frame
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, Settings.dimOpacity)
        opacity: root.morph

        MouseArea {
            anchors.fill: parent
            onClicked: LauncherState.close()
        }
    }

    Item {
        id: content
        anchors.fill: parent
        opacity: root.pose.opacity
        scale: root.pose.scale
        transformOrigin: Item.Center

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
