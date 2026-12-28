pragma Singleton
pragma ComponentBehavior: Bound
// From Quickintosh (GPL-3.0-or-later), services/AlarmState.qml @ assembled-from-e73d11fadafc; see qi/NOTICE.

import QtQuick
import Quickshell
import Quickshell.Io
import "../yemi/alarm/alarms.js" as Alarms // YEMI-Shell: alarms

Singleton {
    id: root

    reloadableId: "alarmState"

    readonly property string filePath: Quickshell.env("HOME") + "/.config/quickintosh/core/alarms.json"
    property alias alarms: alarmAdapter.list

    property string firingAlarmId: ""

    FileView {
        id: alarmFileView
        path: root.filePath
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoadFailed: function(error) {
            if (error === FileViewError.FileNotFound) writeAdapter()
        }

        JsonAdapter {
            id: alarmAdapter
            property list<var> list: []
        }
    }

    function addAlarm(hour, minute, label, repeatDays) {
        var list = root.alarms.slice()
        list.push({
            id: "alarm_" + Date.now(),
            hour: hour,
            minute: minute,
            label: label || "",
            repeatDays: repeatDays || [],
            enabled: true
        })
        root.alarms = list
    }

    function removeAlarm(id) {
        root.alarms = root.alarms.filter(function(a) { return a.id !== id })
    }

    function setAlarmEnabled(id, enabled) {
        var list = root.alarms.slice()
        for (var i = 0; i < list.length; i++) {
            if (list[i].id === id) {
                list[i] = Object.assign({}, list[i], { enabled: enabled })
                root.alarms = list
                return
            }
        }
    }

    function dismissFiringAlarm() {
        root.firingAlarmId = ""
    }

    function snoozeFiringAlarm(minutes) {
        root.firingAlarmId = ""
        var now = new Date()
        now.setMinutes(now.getMinutes() + (minutes || 9))
        root.alarms = root.alarms.concat([{ id: "snooze_" + Date.now(), hour: now.getHours(), minute: now.getMinutes(), label: "", repeatDays: [], enabled: true, snoozed: true }])
    }

    // YEMI-Shell: from the last look to now, so none is skipped (the first look covers this whole minute)
    property double _lastLook: 0
    function _checkAlarms(at) {
        var now = at || Date.now()
        var from = root._lastLook || now - now % 60000 - 1
        root._lastLook = now
        var due = Alarms.due(root.alarms, from, now)
        for (var i = 0; i < due.length; i++) {
            root.firingAlarmId = due[i].id
            if (due[i].snoozed) root.removeAlarm(due[i].id)
            else if (due[i].repeatDays.length === 0) root.setAlarmEnabled(due[i].id, false)
        }
    }

    readonly property bool ringing: root.firingAlarmId !== ""
    onRingingChanged: _alarmSoundProc.running = root.ringing
    Timer { interval: Alarms.RING_FOR; running: root.ringing; onTriggered: root.dismissFiringAlarm() }
    Timer { id: _ringAgain; interval: 700; onTriggered: if (root.ringing) _alarmSoundProc.running = true }
    Process {
        id: _alarmSoundProc
        command: ["sh", "-c",
            "if command -v canberra-gtk-play >/dev/null 2>&1; then exec canberra-gtk-play -i alarm-clock-elapsed; fi; " +
            "exec paplay /usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga"]
        onExited: if (root.ringing) _ringAgain.restart()
    }

    Timer {
        interval: 5000
        running: true
        repeat: true
        onTriggered: root._checkAlarms()
    }

    Component.onCompleted: root._checkAlarms()
}
