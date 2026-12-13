pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import "Singletons"

/**
 * UPDATES sub-surface: reads the installed commit from ~/YEMI-SHELL, checks
 * origin/main for newer work via check-update.sh, and fast-forwards in place
 * all without a terminal. The check script runs every 30 minutes in the
 * background so the pill badge stays current. Reached from the settings index
 * and morphs back to it on an empty click or the back chevron.
 *
 * The check compares local HEAD against origin/HEAD by SHA via check-update.sh;
 * an inequality means an update is available and reveals the update button.
 * Updating runs a plain `pull --ff-only` that fails safely on a dirty tree or
 * conflict; nothing here ever discards or resets, since this is a live machine.
 * After a successful pull, the shell is restarted via `qs ipc call reload`.
 */
SettingsSurface {
    id: root

    backSurface: "settings"
    implicitHeight: content.implicitHeight
    rows: []

    readonly property string repoDir: Quickshell.env("HOME") + "/YEMI-SHELL"
    readonly property string checkScript: (Quickshell.env("RICE_HOME") || (Quickshell.env("HOME") + "/.config")) + "/quickshell/scripts/check-update.sh"

    property string version: ""
    property string status: ""
    property bool checking: false
    property bool behind: false
    property bool updating: false
    property bool checked: false
    property int behindCount: 0

    readonly property string statusKind: updating ? "updating"
        : checking ? "checking"
        : behind ? "behind"
        : status.indexOf("updated") === 0 ? "updated"
        : status.indexOf("failed") >= 0 ? "fail"
        : checked ? "ok"
        : "idle"

    readonly property bool spinning: checking || updating

    readonly property string badgeIcon: statusKind === "behind" ? "arrow-up"
        : statusKind === "fail" ? "close"
        : "check"

    readonly property color badgeTint: statusKind === "fail" ? Theme.dim
        : (statusKind === "checking" || statusKind === "updating" || statusKind === "idle") ? Theme.subtle
        : Theme.vermLit

    readonly property string headline: statusKind === "updating" ? "Updating…"
        : statusKind === "checking" ? "Checking…"
        : statusKind === "behind" ? "Update available"
        : statusKind === "updated" ? "Updated"
        : statusKind === "fail" ? "Check failed"
        : statusKind === "ok" ? "Up to date"
        : "Installed"

    // ---- background auto-check timer (every 30 min) ----
    Timer {
        id: autoCheckTimer
        interval: 30 * 60 * 1000  // 30 minutes
        repeat: true
        running: root.active
        triggeredOnStart: true
        onTriggered: {
            if (!root.checking && !root.updating) {
                startCheck();
            }
        }
    }

    onActiveChanged: {
        if (active) {
            verProc.running = true;
            autoCheckTimer.start();
        } else {
            focusRowItem = null;
            kbIndex = -1;
            autoCheckTimer.stop();
        }
    }

    // ---- read installed commit from YEMI-SHELL ----
    Process {
        id: verProc
        command: ["sh", "-c", "git -C \"" + root.repoDir + "\" log -1 --format='%h %cs'"]
        stdout: StdioCollector {
            onStreamFinished: root.version = this.text.trim()
        }
    }

    // ---- check for updates via check-update.sh ----
    Process {
        id: checkProc
        command: ["sh", root.checkScript]
        property string out: ""
        stdout: StdioCollector {
            onStreamFinished: checkProc.out = this.text.trim()
        }
        onExited: function (exitCode) {
            root.checking = false;
            var line = checkProc.out;
            checkProc.out = "";
            if (exitCode !== 0 || line.length === 0) {
                root.behind = false;
                root.status = "check failed (offline?)";
                return;
            }
            if (line === "up-to-date") {
                root.behind = false;
                root.checked = true;
                root.status = "";
                return;
            }
            if (line === "update-available") {
                root.behindCount = 1;
                root.behind = true;
                root.checked = true;
                root.status = "";
                return;
            }
            root.behind = false;
            root.status = "unexpected: " + line;
        }
    }

    // ---- pull updates from YEMI-SHELL and restart shell ----
    Process {
        id: pullProc
        command: ["sh", "-c",
            "git -C \"" + root.repoDir + "\" pull --ff-only && (qs ipc call reload 2>/dev/null || quickshell reload 2>/dev/null || true)"]
        property string err: ""
        stdout: StdioCollector {}
        stderr: StdioCollector {
            onStreamFinished: pullProc.err = this.text.trim()
        }
        onExited: function (exitCode) {
            root.updating = false;
            var e = pullProc.err;
            pullProc.err = "";
            if (exitCode === 0) {
                root.behind = false;
                root.status = "updated · restarting…";
                verProc.running = true;
            } else {
                root.status = e.length > 0 ? e.split("\n")[0] : "update failed";
            }
        }
    }

    function startCheck() {
        if (root.checking || root.updating)
            return;
        root.checking = true;
        root.behind = false;
        root.status = "";
        checkProc.running = true;
    }

    function startUpdate() {
        if (root.updating)
            return;
        root.updating = true;
        root.status = "";
        pullProc.running = true;
    }

    Column {
        id: content
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: 0

        SettingsHeader {
            s: root.s
            title: "UPDATES"
            showBack: true
        }

        Item { width: 1; height: 14 * root.s }

        Row {
            anchors.left: parent.left
            anchors.leftMargin: 14 * root.s
            spacing: 12 * root.s

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 34 * root.s
                height: 34 * root.s
                radius: width / 2
                color: Qt.alpha(root.badgeTint, 0.16)

                GlyphIcon {
                    anchors.centerIn: parent
                    visible: !root.spinning
                    width: 17 * root.s
                    height: 17 * root.s
                    name: root.badgeIcon
                    color: root.badgeTint
                    stroke: 2.2
                }

                GlyphIcon {
                    anchors.centerIn: parent
                    visible: root.spinning
                    width: 16 * root.s
                    height: 16 * root.s
                    name: "reboot"
                    color: root.badgeTint
                    stroke: 2

                    RotationAnimation on rotation {
                        running: root.spinning
                        loops: Animation.Infinite
                        from: 0
                        to: 360
                        duration: 900
                    }
                }
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2 * root.s

                Text {
                    text: root.headline
                    color: Theme.cream
                    font.family: Theme.font
                    font.pixelSize: 14.5 * root.s
                    font.weight: Font.Bold
                }
                Text {
                    visible: root.version.length > 0
                    text: root.version.replace(" ", " · ")
                    color: Theme.faint
                    font.family: Theme.font
                    font.pixelSize: 10.5 * root.s
                    font.weight: Font.Medium
                    font.features: { "tnum": 1 }
                }
            }
        }

        Item { width: 1; height: 15 * root.s }

        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 12 * root.s
            anchors.rightMargin: 12 * root.s
            height: 1
            color: Theme.hair
        }

        Item { width: 1; height: 15 * root.s }

        Column {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 12 * root.s
            anchors.rightMargin: 12 * root.s
            spacing: 9 * root.s

            Rectangle {
                id: updateBtn
                width: parent.width
                height: 38 * root.s
                radius: 10 * root.s
                visible: root.behind
                color: Qt.alpha(Theme.vermLit, updateHover.hovered ? 0.30 : 0.20)
                border.width: 1
                border.color: Qt.alpha(Theme.vermLit, 0.55)
                opacity: root.updating ? 0.55 : 1
                Behavior on color { ColorAnimation { duration: Motion.fast } }
                Behavior on opacity { NumberAnimation { duration: Motion.fast } }

                HoverHandler {
                    id: updateHover
                    enabled: !root.updating
                }

                MouseArea {
                    anchors.fill: parent
                    enabled: !root.updating
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.startUpdate()
                }

                Text {
                    anchors.centerIn: parent
                    text: root.updating ? "Updating…" : "Update now"
                    color: Theme.bright
                    font.family: Theme.font
                    font.pixelSize: 12 * root.s
                    font.weight: Font.DemiBold
                }
            }

            Rectangle {
                id: checkBtn
                width: parent.width
                height: 38 * root.s
                radius: 10 * root.s
                color: checkHover.hovered ? Theme.frameBg : Theme.tileBg
                border.width: 1
                border.color: Theme.border
                opacity: root.checking || root.updating ? 0.55 : 1
                Behavior on color { ColorAnimation { duration: Motion.fast } }
                Behavior on opacity { NumberAnimation { duration: Motion.fast } }

                HoverHandler {
                    id: checkHover
                    enabled: !root.checking && !root.updating
                }

                MouseArea {
                    anchors.fill: parent
                    enabled: !root.checking && !root.updating
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.startCheck()
                }

                Text {
                    anchors.centerIn: parent
                    text: root.checking ? "Checking…" : "Check for updates"
                    color: Theme.cream
                    font.family: Theme.font
                    font.pixelSize: 12 * root.s
                    font.weight: Font.DemiBold
                }
            }

            Text {
                width: parent.width
                visible: root.status.length > 0
                text: root.status
                color: Theme.subtle
                font.family: Theme.font
                font.pixelSize: 10.5 * root.s
                font.weight: Font.Medium
                wrapMode: Text.WordWrap
                lineHeight: 1.2
            }
        }
    }
}
