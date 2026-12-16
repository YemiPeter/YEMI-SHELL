pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import "Singletons"

/**
 * UPDATES sub-surface. Updates follow release tags (v*), not the tip of main.
 * scripts/check-update.sh shows the installed version (git describe) and
 * compares it with the newest release tag on origin; the check runs every 30
 * minutes while the screen is open. "Update to <tag>" runs
 * scripts/apply-update.sh, which fast-forwards to that tag and refuses rather
 * than overwrite local commits or edits. When the repo is the live config the
 * shell then restarts through scripts/reload-shell.sh; when it is a separate
 * clone, the screen says to run its install.sh. Reached from the settings index
 * and morphs back to it on an empty click or the back chevron.
 */
SettingsSurface {
    id: root

    backSurface: "settings"
    implicitHeight: content.implicitHeight
    rows: []

    readonly property string scriptsDir: (Quickshell.env("RICE_HOME") || (Quickshell.env("HOME") + "/.config")) + "/quickshell/scripts"
    readonly property string checkScript: scriptsDir + "/check-update.sh"
    readonly property string applyScript: scriptsDir + "/apply-update.sh"
    readonly property string reloadScript: scriptsDir + "/reload-shell.sh"

    /// Newest release tag on origin (set by a check), shown on the button.
    property string latestTag: ""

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

    // ---- read the installed version (git describe) ----
    Process {
        id: verProc
        command: ["bash", root.checkScript, "version"]
        stdout: StdioCollector {
            onStreamFinished: root.version = this.text.trim()
        }
    }

    // ---- check for updates via check-update.sh ----
    Process {
        id: checkProc
        command: ["bash", root.checkScript, "check"]
        property string out: ""
        stdout: StdioCollector {
            onStreamFinished: checkProc.out = this.text.trim()
        }
        onExited: function (exitCode) {
            root.checking = false;
            var line = checkProc.out;
            checkProc.out = "";
            if (exitCode === 2) {
                root.behind = false;
                root.status = "check failed: not installed from a git checkout";
                return;
            }
            if (exitCode !== 0 || line.length === 0) {
                root.behind = false;
                root.status = "check failed (offline?)";
                return;
            }
            // "<kind> <release tag>"
            var sp = line.indexOf(" ");
            var kind = sp < 0 ? line : line.substring(0, sp);
            root.latestTag = sp < 0 ? "" : line.substring(sp + 1).trim();
            if (kind === "up-to-date" || kind === "no-tags") {
                root.behind = false;
                root.checked = true;
                root.status = kind === "no-tags" ? "No releases published yet." : "";
                return;
            }
            if (kind === "update-available") {
                root.behindCount = 1;
                root.behind = true;
                root.checked = true;
                root.status = "Latest release: " + root.latestTag;
                return;
            }
            root.behind = false;
            root.status = "unexpected: " + line;
        }
    }

    // ---- move to the newest release tag (apply-update.sh), then reload ----
    Process {
        id: pullProc
        command: ["bash", root.applyScript]
        property string out: ""
        property string err: ""
        stdout: StdioCollector {
            onStreamFinished: pullProc.out = this.text.trim()
        }
        stderr: StdioCollector {
            onStreamFinished: pullProc.err = this.text.trim()
        }
        onExited: function (exitCode) {
            root.updating = false;
            var o = pullProc.out.split(" ");
            var e = pullProc.err;
            pullProc.out = "";
            pullProc.err = "";
            if (exitCode !== 0) {
                root.status = e.length > 0 ? e.split("\n")[0] : "update failed";
                return;
            }
            root.behind = false;
            verProc.running = true;
            if (o[0] === "updated") {
                root.status = "updated to " + o[1] + " · restarting…";
                reloadProc.running = true;
            } else if (o[0] === "updated-not-installed") {
                // The repo is a separate clone of the shell: it has the new
                // release, but the running config is a copy of it.
                root.status = "updated " + o[1] + " in " + o[2] + ". Run its install.sh to apply.";
            } else {
                root.status = "already up to date";
            }
        }
    }

    // Detached, because reload-shell.sh stops this very shell.
    Process {
        id: reloadProc
        command: ["setsid", "-f", "bash", "-c", "sleep 1.5; exec bash \"$1\"", "_", root.reloadScript]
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
                    text: root.updating ? "Updating…" : (root.latestTag.length > 0 ? "Update to " + root.latestTag : "Update now")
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
