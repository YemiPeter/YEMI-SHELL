pragma Singleton
import QtQuick
import Quickshell

// Fake of services/OnlineCalendars.qml: events from Online Accounts, set by the tests.
Singleton {
    property var events: []
    property var calendars: []
    property bool ok: true
    property string error: ""
    property int refreshes: 0
    property int accountsOpened: 0
    readonly property var writableCalendars: calendars.filter(c => c.writable === true)
    property var writes: []
    property bool writing: false
    property string lastError: ""
    signal written(bool ok, string error)
    function write(change) { writes = writes.concat([change]); written(true, ""); return true }
    function refresh() { refreshes++ }
    function openAccounts() { accountsOpened++ }
}
